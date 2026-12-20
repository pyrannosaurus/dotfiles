-- The git worktree a PR or branch review opens in, so your checkout is never
-- touched. Removed when the review closes, unless you changed something there
local run = require('config.review.run')
local changes = require('config.review.repo').changes
local git, out, sha, must, notify, fail = run.git, run.out, run.sha, run.must, run.notify, run.fail

local M = {}

local data_dir = vim.fn.stdpath('data') .. '/reviews'
-- Linked from your checkout, so definitions in libraries resolve
local deps = { 'node_modules', '.venv', 'venv' }

-- The commit checked out when the review was opened or last updated
local function checked_out(path)
    return vim.trim(run.read(path .. '.head') or '')
end

local function status(path)
    local result = git(path, 'status', '--porcelain=v1', '-z', '--untracked-files=all')
    if result.code ~= 0 then
        return nil
    end
    local entries = {}
    for _, entry in ipairs(vim.split(result.stdout, '\0', { trimempty = true })) do
        local code, file = entry:sub(1, 2), entry:sub(4)
        -- The dependency links aren't changes
        if not (code == '??' and run.is_link(path .. '/' .. file)) then
            entries[#entries + 1] = entry
        end
    end
    return entries
end

-- Whether you edited, added or committed anything in a review's worktree
local function has_changes(path)
    if out(git(path, 'rev-parse', 'HEAD')) ~= checked_out(path) then
        return true
    end
    local entries = status(path)
    if not entries or #entries > 0 then
        return true
    end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].modified and run.inside(vim.api.nvim_buf_get_name(buf), path) then
            return true
        end
    end
    return false
end

-- Links each project's dependencies from your checkout, including projects in
-- subfolders. Returns every link, including ones made last time
local function link_deps(main, path)
    local dirs = { [''] = true }
    local listed = git(path, 'ls-files', '--', '*package.json', '*pyproject.toml', '*requirements.txt')
    for _, file in ipairs(vim.split(out(listed), '\n', { trimempty = true })) do
        local dir = vim.fs.dirname(file)
        dirs[dir == '.' and '' or dir .. '/'] = true
    end
    local links = {}
    for dir in pairs(dirs) do
        for _, name in ipairs(deps) do
            local src, dst = main .. '/' .. dir .. name, path .. '/' .. dir .. name
            if not vim.uv.fs_lstat(dst) and vim.fn.isdirectory(src) == 1
                and vim.fn.isdirectory(path .. '/' .. dir) == 1 then
                vim.uv.fs_symlink(src, dst)
            end
            if run.is_link(dst) then
                links[#links + 1] = dst
            end
        end
    end
    return links
end

local function delete_refs(main, id)
    for _, ref in ipairs({ 'head', 'base' }) do
        git(main, 'update-ref', '-d', 'refs/review/' .. id .. '/' .. ref)
    end
end

-- Fetches or saves what to review, then creates or updates its worktree.
-- t: { id, label, url, branch, fetch = { remote, head, base } } or { id, label, branch, head, base }
-- Returns the review and the range to show, or nil if there's nothing to review
function M.prepare(repo, t)
    local name = vim.fn.fnamemodify(repo.main, ':t') .. '-' .. vim.fn.sha256(repo.common):sub(1, 8)
    local path = data_dir .. '/' .. name .. '/' .. t.id
    local head_ref = 'refs/review/' .. t.id .. '/head'
    local base_ref = 'refs/review/' .. t.id .. '/base'

    if t.fetch then
        notify('fetching ' .. t.label .. '...')
        must(git(repo.main, 'fetch', '--no-tags', '--quiet', t.fetch.remote,
            '+' .. t.fetch.head .. ':' .. head_ref, '+' .. t.fetch.base .. ':' .. base_ref),
            "couldn't fetch " .. t.label)
    else
        must(git(repo.main, 'update-ref', head_ref, t.head), "couldn't save " .. t.label)
        must(git(repo.main, 'update-ref', base_ref, t.base), "couldn't save the base of " .. t.label)
    end
    local changed = changes(repo.main, base_ref, head_ref)
    if changed == nil then
        fail(t.label .. ' has no history in common with its base')
    elseif not changed then
        if not vim.uv.fs_lstat(path) then
            delete_refs(repo.main, t.id)
        end
        return notify('no changes in ' .. t.label .. ' compared to its base')
    end

    local new = sha(repo.main, head_ref)
    local registered = git(path, 'rev-parse', '--show-toplevel')
    if registered.code == 0 and vim.fn.resolve(out(registered)) == vim.fn.resolve(path) then
        if has_changes(path) then
            notify('this review has your changes in it, so it shows the version from when you made them. '
                .. 'It is in ' .. path, vim.log.levels.WARN)
        elseif checked_out(path) ~= new then
            must(git(path, 'checkout', '--quiet', '--detach', new), "couldn't update " .. t.label)
            run.write(path .. '.head', new)
        end
    else
        git(repo.main, 'worktree', 'prune')
        if vim.uv.fs_lstat(path) then
            fail(path .. ' is in the way. Remove it and try again')
        end
        vim.fn.mkdir(vim.fs.dirname(path), 'p')
        must(git(repo.main, 'worktree', 'add', '--quiet', '--detach', path, new),
            "couldn't check out " .. t.label)
        run.write(path .. '.head', new)
    end

    return {
        kind = 'worktree',
        path = path,
        main = repo.main,
        id = t.id,
        url = t.url,
        branch = t.branch,
        key = repo.common .. ' ' .. t.id,
        links = link_deps(repo.main, path),
    }, base_ref:gsub('^refs/', '') .. '...HEAD'
end

-- Removes a review's worktree, unless you changed something in it
function M.clean_up(review)
    local path = review.path
    if has_changes(path) then
        notify('kept ' .. path .. ', since it has your changes. :Review the same thing again to continue',
            vim.log.levels.WARN)
        return
    end
    for _, client in ipairs(vim.lsp.get_clients()) do
        if client.root_dir and run.inside(client.root_dir, path) then
            client:stop()
        end
    end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if run.inside(vim.api.nvim_buf_get_name(buf), path) then
            pcall(vim.api.nvim_buf_delete, buf, { force = true })
        end
    end
    -- Only the links: removing the worktree would otherwise empty your real node_modules
    for _, link in ipairs(review.links or {}) do
        if run.is_link(link) then
            os.remove(link)
        end
    end
    local removed = git(review.main, 'worktree', 'remove', '--force', path)
    if removed.code ~= 0 then
        notify("couldn't remove " .. path .. ': ' .. run.first_line(removed.stderr), vim.log.levels.WARN)
        return
    end
    os.remove(path .. '.head')
    delete_refs(review.main, review.id)
end

return M
