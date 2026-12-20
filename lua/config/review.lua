-- Review changes the way GitHub shows a PR, using diffview-plus.
--   Space g m: your current branch against the default branch, including
--              uncommitted changes and new files. These are your real files.
--   Space g r: pick an open PR (needs gh) or another branch. It opens in its own
--              git worktree, so your checkout is never touched, and is removed
--              when you close the review unless you changed something there.
-- The right side is the real file on disk, so go to definition and references
-- work. README.md lists the keys
local M = {}

local ok_dv, diffview = pcall(require, 'diffview')
local data_dir = vim.fn.stdpath('data') .. '/reviews'
local viewed_file = data_dir .. '/viewed.json'
local deps = { 'node_modules', '.venv', 'venv' }

-- Open reviews by tabpage: { kind = 'mine'|'worktree', path, main, id, key, url, links }
local reviews = {}
-- Checkouts with "my changes" open, so new files are listed for them
local mine_roots = {}
local busy = false

-- Return to the last used tab when one closes, e.g. after gd opened one
vim.o.tabclose = 'uselast'

local function notify(msg, level)
    vim.notify('Review: ' .. msg, level or vim.log.levels.INFO)
end

-- Errors meant for the user, as opposed to bugs
local function fail(msg)
    error({ review = msg }, 0)
end

local function report(err, co)
    if type(err) == 'table' and err.review then
        notify(err.review, vim.log.levels.ERROR)
    else
        notify(co and debug.traceback(co, tostring(err)) or tostring(err), vim.log.levels.ERROR)
    end
end

local function resume(co, ...)
    local ok, err = coroutine.resume(co, ...)
    if not ok then
        busy = false
        report(err, co)
    end
end

-- Runs fn as a task, so the commands in it don't freeze Neovim
local function task(fn)
    return function(...)
        resume(coroutine.create(fn), ...)
    end
end

-- Never ask for passwords: a prompt would hang, since there's no terminal
local env = {
    GIT_TERMINAL_PROMPT = '0',
    GH_PROMPT_DISABLED = '1',
    SSH_ASKPASS = '/usr/bin/false',
    SSH_ASKPASS_REQUIRE = 'force',
}

-- Runs a command. Inside a task it waits in the background, otherwise it blocks
local function run(cmd, cwd, timeout)
    local co = coroutine.running()
    local opts = { cwd = cwd, text = true, env = env, timeout = (timeout or 120) * 1000 }
    local on_exit = co and function(result)
        vim.schedule(function() resume(co, result) end)
    end
    local ok, proc = pcall(vim.system, cmd, opts, on_exit)
    if not ok then
        return { code = 127, stdout = '', stderr = cmd[1] .. ' is not installed' }
    end
    if co then
        return coroutine.yield()
    end
    return proc:wait()
end

-- core.hooksPath: a PR's own git hooks never run
local function git(dir, ...)
    return run({ 'git', '-c', 'core.hooksPath=/dev/null', '-C', dir, ... }, nil)
end

local function out(result)
    return vim.trim(result.stdout or '')
end

local function first_line(text)
    return (vim.trim(text or ''):match('[^\n]*'))
end

-- Git's own message when it would have asked for a password is cryptic
local function explain(stderr)
    if stderr:match('askpass') or stderr:match('terminal prompts disabled') or stderr:match('Permission denied') then
        return 'git needs a password or key passphrase. Check that git fetch works in a terminal'
    end
    return first_line(stderr)
end

local function must(result, what)
    if result.code ~= 0 then
        fail(what .. ': ' .. explain(result.stderr or ''))
    end
    return out(result)
end

local function sha(dir, rev)
    local result = git(dir, 'rev-parse', '--verify', '--quiet', rev .. '^{commit}')
    return result.code == 0 and out(result) or nil
end

local function read(path)
    local f = io.open(path, 'rb')
    if not f then
        return nil
    end
    local text = f:read('*a')
    f:close()
    return text
end

local function write(path, text)
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    local f = assert(io.open(path, 'wb'))
    f:write(text)
    f:close()
end

local function is_link(path)
    local stat = vim.uv.fs_lstat(path)
    return stat ~= nil and stat.type == 'link'
end

local function inside(path, dir)
    path, dir = vim.fn.resolve(path), vim.fn.resolve(dir)
    return path == dir or vim.startswith(path, dir .. '/')
end

-- --- Repositories and branches ---

local function find_repo()
    local name = vim.api.nvim_buf_get_name(0)
    local dir = vim.fn.getcwd()
    if name ~= '' and vim.bo.buftype == '' then
        local parent = vim.fs.dirname(vim.fn.resolve(name))
        if vim.fn.isdirectory(parent) == 1 then
            dir = parent
        end
    end
    local result = git(dir, 'rev-parse', '--path-format=absolute', '--show-toplevel', '--git-common-dir')
    if result.code ~= 0 then
        fail('not in a git repository')
    end
    local top, common = unpack(vim.split(out(result), '\n'))
    -- The main checkout, even when run from inside a review
    local main = out(git(top, 'worktree', 'list', '--porcelain')):match('^worktree ([^\n]+)')
    local remotes = vim.split(out(git(top, 'remote')), '\n', { trimempty = true })
    local remote = vim.tbl_contains(remotes, 'origin') and 'origin' or remotes[1]
    return { top = top, main = main or top, common = common, remote = remote }
end

local function current_branch(repo)
    local result = git(repo.top, 'symbolic-ref', '--quiet', '--short', 'HEAD')
    return result.code == 0 and out(result) or nil
end

local function default_branch(repo)
    if repo.remote then
        local result = git(repo.top, 'symbolic-ref', '--short', 'refs/remotes/' .. repo.remote .. '/HEAD')
        if result.code == 0 then
            return (out(result):gsub('^' .. vim.pesc(repo.remote) .. '/', ''))
        end
    end
    for _, name in ipairs({ 'main', 'master' }) do
        if (repo.remote and sha(repo.top, repo.remote .. '/' .. name)) or sha(repo.top, 'refs/heads/' .. name) then
            return name
        end
    end
    fail('no main or master branch. Name the one to compare with, e.g. :ReviewMine develop')
end

-- Fetches a branch so it's current, and returns the name to use for it. Falls
-- back to the last fetched copy, or to anything git understands, like HEAD~3
local function resolve(repo, name)
    name = name or default_branch(repo)
    if repo.remote then
        local short = name:gsub('^' .. vim.pesc(repo.remote) .. '/', '')
        local tracking = repo.remote .. '/' .. short
        local fetched = git(repo.top, 'fetch', '--no-tags', '--quiet', repo.remote,
            '+refs/heads/' .. short .. ':refs/remotes/' .. tracking)
        if sha(repo.top, tracking) then
            if fetched.code ~= 0 then
                notify("couldn't fetch " .. short .. ' (' .. explain(fetched.stderr or '') .. '), so using the copy from the last fetch',
                    vim.log.levels.WARN)
            end
            return tracking
        end
    end
    if sha(repo.top, name) then
        return name
    end
    fail('no branch called ' .. name)
end

-- --- Viewed marks ---
-- Saved with a fingerprint of each file, so a file that changes after you mark
-- it shows up as not viewed again, like on GitHub

local function load_viewed()
    local ok, data = pcall(vim.json.decode, read(viewed_file) or '{}')
    return ok and type(data) == 'table' and data or {}
end

local function fingerprint(path)
    local text = read(path)
    -- sha256() can't take text with NUL bytes, which binary files have
    return text and vim.fn.sha256((text:gsub('%z', '\\0'))) or 'missing'
end

local function save_viewed(review, view)
    local files = {}
    for _, file in ipairs(view.panel:get_selected_files()) do
        files[file.path] = fingerprint(review.path .. '/' .. file.path)
    end
    local data = load_viewed()
    data[review.key] = next(files) and { time = os.time(), files = files } or nil
    -- Forget reviews nobody has opened for three months
    for key, entry in pairs(data) do
        if type(entry) ~= 'table' or (entry.time or 0) < os.time() - 90 * 86400 then
            data[key] = nil
        end
    end
    write(viewed_file, vim.json.encode(data))
end

local function restore_viewed(review, view)
    local saved = (load_viewed()[review.key] or {}).files or {}
    local keep, drop = {}, {}
    for _, file in view.panel.files:iter() do
        local mark = saved[file.path]
        if mark then
            local list = mark == fingerprint(review.path .. '/' .. file.path) and keep or drop
            list[#list + 1] = file.path
        end
    end
    local selections = require('diffview.api.selections')
    selections.select(keep, { view = view })
    selections.deselect(drop, { view = view })
end

-- --- Opening and closing ---

local function current()
    local ok, lib = pcall(require, 'diffview.lib')
    local view = ok and lib.get_current_view() or nil
    return view, view and reviews[view.tabpage]
end

local function open(review, rev)
    if review.kind == 'mine' then
        mine_roots[review.path] = true
    end
    diffview.open({ rev, '--imply-local', '--untracked-files=' .. (review.kind == 'mine' and 'true' or 'no') },
        review.path)
    local view = current()
    if not view or not view.panel or not view.panel.files then
        fail("couldn't open the diff")
    end
    vim.cmd.tcd(vim.fn.fnameescape(review.path))
    reviews[view.tabpage] = review
    review.view = view
    -- Each refresh, like after you save a file, rechecks the marks
    view.emitter:on('files_updated', function()
        pcall(restore_viewed, review, view)
    end)
    pcall(restore_viewed, review, view)
end

local function worktree_status(path)
    local result = git(path, 'status', '--porcelain=v1', '-z', '--untracked-files=all')
    if result.code ~= 0 then
        return nil
    end
    local changes = {}
    for _, entry in ipairs(vim.split(result.stdout, '\0', { trimempty = true })) do
        local code, file = entry:sub(1, 2), entry:sub(4)
        -- The dependency links aren't changes
        if not (code == '??' and is_link(path .. '/' .. file)) then
            changes[#changes + 1] = entry
        end
    end
    return changes
end

-- Whether you edited, added or committed anything in a review's worktree
local function has_changes(path)
    local checked_out = vim.trim(read(path .. '.head') or '')
    if out(git(path, 'rev-parse', 'HEAD')) ~= checked_out then
        return true
    end
    local changes = worktree_status(path)
    if not changes or #changes > 0 then
        return true
    end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].modified and inside(vim.api.nvim_buf_get_name(buf), path) then
            return true
        end
    end
    return false
end

-- Links node_modules and virtualenvs from your checkout, so definitions in
-- libraries resolve. Returns every link, including ones made last time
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
            if is_link(dst) then
                links[#links + 1] = dst
            end
        end
    end
    return links
end

-- t: { id, label, url, fetch = { remote, head, base } } or { id, label, head, base }
local function open_worktree(repo, t)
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
    local new = sha(repo.main, head_ref)
    if git(repo.main, 'merge-base', base_ref, head_ref).code ~= 0 then
        fail(t.label .. ' has no history in common with its base')
    end
    if git(repo.main, 'diff', '--quiet', base_ref .. '...' .. head_ref).code == 0 then
        if not vim.uv.fs_lstat(path) then
            for _, ref in ipairs({ head_ref, base_ref }) do
                git(repo.main, 'update-ref', '-d', ref)
            end
        end
        return notify('no changes in ' .. t.label .. ' compared to its base')
    end

    local registered = git(path, 'rev-parse', '--show-toplevel')
    if registered.code == 0 and vim.fn.resolve(out(registered)) == vim.fn.resolve(path) then
        if has_changes(path) then
            notify('this review has your changes in it, so it shows the version from when you made them. '
                .. 'It is in ' .. path, vim.log.levels.WARN)
        elseif vim.trim(read(path .. '.head') or '') ~= new then
            must(git(path, 'checkout', '--quiet', '--detach', new), "couldn't update " .. t.label)
            write(path .. '.head', new)
        end
    else
        git(repo.main, 'worktree', 'prune')
        if vim.uv.fs_lstat(path) then
            fail(path .. ' is in the way. Remove it and try again')
        end
        vim.fn.mkdir(vim.fs.dirname(path), 'p')
        must(git(repo.main, 'worktree', 'add', '--quiet', '--detach', path, new),
            "couldn't check out " .. t.label)
        write(path .. '.head', new)
    end

    open({
        kind = 'worktree',
        path = path,
        main = repo.main,
        id = t.id,
        url = t.url,
        branch = t.branch,
        key = repo.common .. ' ' .. t.id,
        links = link_deps(repo.main, path),
    }, base_ref:gsub('^refs/', '') .. '...HEAD')
end

-- Removes a review's worktree, unless you changed something in it
local function clean_up(review)
    if review.kind ~= 'worktree' then
        return
    end
    local path = review.path
    if has_changes(path) then
        notify('kept ' .. path .. ', since it has your changes. :Review the same thing again to continue',
            vim.log.levels.WARN)
        return
    end
    for _, client in ipairs(vim.lsp.get_clients()) do
        if client.root_dir and inside(client.root_dir, path) then
            client:stop()
        end
    end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if inside(vim.api.nvim_buf_get_name(buf), path) then
            pcall(vim.api.nvim_buf_delete, buf, { force = true })
        end
    end
    -- Only the links: remove would otherwise empty your real node_modules
    for _, link in ipairs(review.links or {}) do
        if is_link(link) then
            os.remove(link)
        end
    end
    local removed = git(review.main, 'worktree', 'remove', '--force', path)
    if removed.code ~= 0 then
        notify("couldn't remove " .. path .. ': ' .. first_line(removed.stderr), vim.log.levels.WARN)
        return
    end
    os.remove(path .. '.head')
    for _, ref in ipairs({ 'head', 'base' }) do
        git(review.main, 'update-ref', '-d', 'refs/review/' .. review.id .. '/' .. ref)
    end
end

-- --- Commands ---

local function gh(repo, args)
    if vim.fn.executable('gh') == 0 then
        return nil, 'gh is not installed (brew install gh)'
    end
    local result = run(vim.list_extend({ 'gh' }, args), repo.top, 30)
    if result.code ~= 0 then
        return nil, 'gh: ' .. first_line(result.stderr)
    end
    local ok, data = pcall(vim.json.decode, result.stdout)
    return ok and data or nil, not ok and 'unexpected answer from gh' or nil
end

local pr_fields = 'number,title,author,baseRefName,baseRefOid,headRefName,state,url,isDraft'

local function open_pr(repo, pr)
    -- The remote that has the PR, which is upstream rather than origin in a fork
    local owner_repo = pr.url:match('^https?://[^/]+/([^/]+/[^/]+)/pull/')
    local remote = pr.url:match('^(https?://[^/]+/[^/]+/[^/]+)/pull/') .. '.git'
    for _, line in ipairs(vim.split(out(git(repo.top, 'remote', '-v')), '\n')) do
        local name, url = line:match('^(%S+)%s+(%S+)')
        if url and owner_repo and url:lower():gsub('%.git$', ''):sub(-#owner_repo) == owner_repo:lower() then
            remote = name
            break
        end
    end
    -- A merged or closed PR is compared with its base as it was then
    local base = pr.state == 'OPEN' and 'refs/heads/' .. pr.baseRefName or pr.baseRefOid
    open_worktree(repo, {
        id = 'pr-' .. pr.number,
        label = '#' .. pr.number,
        url = pr.url,
        fetch = { remote = remote, head = 'refs/pull/' .. pr.number .. '/head', base = base },
    })
end

local function open_mine(repo, base)
    local base_name = resolve(repo, base)
    local merge_base = git(repo.top, 'merge-base', base_name, 'HEAD')
    if merge_base.code ~= 0 then
        fail('this branch has no history in common with ' .. base_name)
    end
    local untracked = out(git(repo.top, 'ls-files', '--others', '--exclude-standard'))
    if git(repo.top, 'diff', '--quiet', out(merge_base)).code == 0 and untracked == '' then
        notify('no changes compared to ' .. base_name)
        return
    end
    local branch = current_branch(repo) or out(git(repo.top, 'rev-parse', '--short', 'HEAD'))
    open({ kind = 'mine', path = repo.top, branch = branch, key = repo.common .. ' mine ' .. branch },
        base_name .. '...HEAD')
end

local function open_branch(repo, branch, base)
    if branch == current_branch(repo) then
        return open_mine(repo, base)
    end
    local head = sha(repo.top, 'refs/heads/' .. branch) or sha(repo.top, resolve(repo, branch))
    local base_name = resolve(repo, base)
    local short = branch:gsub('^' .. vim.pesc(repo.remote or '') .. '/', '')
    open_worktree(repo, {
        id = 'branch-' .. short:gsub('[^%w._-]', '-'),
        label = branch,
        branch = short,
        head = head,
        base = sha(repo.top, base_name),
    })
end

local function pick(items, on_pick)
    local lines = {}
    for i, item in ipairs(items) do
        lines[i] = i .. '\t' .. item.label
    end
    local function choose(index)
        local item = items[tonumber(index)]
        if item then
            task(function() on_pick(item) end)()
        end
    end
    if vim.fn.exists('*fzf#run') == 1 and vim.fn.executable('fzf') == 1 then
        vim.fn['fzf#run'](vim.fn['fzf#wrap']('review', {
            source = lines,
            options = { '--delimiter', '\t', '--with-nth', '2..', '--no-multi', '--prompt', 'Review> ' },
            ['sink*'] = function(chosen)
                choose(chosen[#chosen] and chosen[#chosen]:match('^(%d+)\t'))
            end,
        }))
    else
        vim.ui.select(items, {
            prompt = 'Review',
            format_item = function(item) return item.label end,
        }, function(_, index) choose(index) end)
    end
end

local function clean(text)
    return (tostring(text or ''):gsub('%c', ' '))
end

local function list_and_pick(repo)
    local items = {}
    local prs, problem = gh(repo, { 'pr', 'list', '--limit', '100', '--json', pr_fields })
    for _, pr in ipairs(prs or {}) do
        items[#items + 1] = {
            pr = pr,
            label = ('#%d  %s  (%s%s)'):format(pr.number, clean(pr.title),
                clean(pr.author and pr.author.login), pr.isDraft and ', draft' or ''),
        }
    end
    if problem then
        notify(problem .. '. Showing branches instead', vim.log.levels.WARN)
    end
    local here = current_branch(repo)
    local ok_default, default = pcall(default_branch, repo)
    local skip = { [here or ''] = true, [ok_default and default or ''] = true }
    local refs = { 'refs/heads' }
    if problem and repo.remote then
        refs[2] = 'refs/remotes/' .. repo.remote
    end
    local seen = {}
    for _, pr in ipairs(prs or {}) do
        seen[pr.headRefName] = true
    end
    local listed = git(repo.top, 'for-each-ref', '--sort=-committerdate', '--format=%(refname:short)', unpack(refs))
    for _, branch in ipairs(vim.split(out(listed), '\n', { trimempty = true })) do
        local short = branch:gsub('^' .. vim.pesc(repo.remote or '') .. '/', '')
        if not skip[short] and not seen[short] and not branch:match('/HEAD$') and branch ~= repo.remote then
            seen[short] = true
            items[#items + 1] = { branch = branch, label = 'branch  ' .. branch }
        end
    end
    if #items == 0 then
        fail('no open PRs or other branches')
    end
    pick(items, function(item)
        if busy then
            fail('already opening one')
        end
        busy = true
        if item.pr then
            open_pr(repo, item.pr)
        else
            open_branch(repo, item.branch)
        end
        busy = false
    end)
end

local function start(fn)
    return task(function(...)
        if not ok_dv then
            fail("diffview-plus isn't installed. Run :PlugInstall")
        end
        if busy then
            fail('already opening one')
        end
        busy = true
        fn(...)
        busy = false
    end)
end

-- Your current branch as a PR would show it, including uncommitted changes
M.mine = start(function(base)
    open_mine(find_repo(), base)
end)

-- :Review           pick a PR or branch
-- :Review 123       PR 123
-- :Review branch    a branch, against the default branch or the one after it
M.review = start(function(target, base)
    local repo = find_repo()
    if not target then
        busy = false
        return list_and_pick(repo)
    end
    local number = target:match('^#?(%d+)$')
    if number then
        local pr, problem = gh(repo, { 'pr', 'view', number, '--json', pr_fields })
        if not pr then
            fail(problem)
        end
        open_pr(repo, pr)
    else
        open_branch(repo, target, base)
    end
end)

-- Marks the file as viewed and moves to the next one that isn't, or unmarks it
function M.mark_viewed()
    local view = current()
    local file = view and view.panel and view.panel.selected_files and view:infer_cur_file()
    if not file then
        return
    end
    local panel = view.panel
    local selections = require('diffview.api.selections')
    if panel:is_selected(file) then
        return selections.deselect({ file.path }, { kind = file.kind, view = view })
    end
    local files = panel:ordered_file_list()
    local at = 0
    for i, f in ipairs(files) do
        if f == file then
            at = i
        end
    end
    selections.select({ file.path }, { kind = file.kind, view = view })
    for i = 1, #files do
        local nxt = files[(at + i - 1) % #files + 1]
        if not panel:is_selected(nxt) then
            return view:set_file(nxt, false, true)
        end
    end
    notify('all files viewed')
end

M.open_in_browser = task(function()
    local _, review = current()
    if not review then
        return notify('not in a review')
    end
    local url = review.url
    if not url then
        local args = { 'pr', 'view', '--json', 'url' }
        if review.kind == 'worktree' then
            table.insert(args, 3, review.branch)
        end
        local pr = gh({ top = review.path }, args)
        url = pr and pr.url
    end
    if not url then
        return notify('no PR for this yet')
    end
    vim.ui.open(url)
end)

-- Closes the review, or a tab that gd opened from one
function M.close()
    if current() then
        diffview.close()
    elseif vim.t.review_jump then
        vim.cmd.tabclose()
    end
end

-- gd, grr and the rest open in a new tab during a review, so the diff stays put
local function jump_in_tab(list)
    local dir = vim.fn.getcwd()
    vim.cmd.tabnew()
    vim.bo.bufhidden = 'wipe'
    vim.t.review_jump = true
    vim.cmd.tcd(vim.fn.fnameescape(dir))
    local item = list.items[1]
    vim.cmd.edit(vim.fn.fnameescape(item.filename or vim.api.nvim_buf_get_name(item.bufnr)))
    pcall(vim.api.nvim_win_set_cursor, 0, { item.lnum, math.max(item.col - 1, 0) })
    vim.cmd('normal! zvzz')
    if #list.items > 1 then
        vim.fn.setqflist({}, ' ', { title = list.title, items = list.items })
        vim.cmd('botright copen')
    end
end

function M.lsp(fn, takes_context)
    return function()
        local opts = current() and { on_list = jump_in_tab } or nil
        if takes_context then
            fn(nil, opts)
        else
            fn(opts)
        end
    end
end

if not ok_dv then
    vim.api.nvim_create_user_command('Review', function() M.review() end, { nargs = '*' })
    vim.api.nvim_create_user_command('ReviewMine', function() M.mine() end, { nargs = '?' })
    return M
end

-- New files aren't listed when comparing a commit with your files, but a PR
-- would include them, so list them for "my changes"
local ok_git, git_adapter = pcall(require, 'diffview.vcs.adapters.git')
if ok_git and git_adapter.GitAdapter then
    local show_untracked = git_adapter.GitAdapter.show_untracked
    git_adapter.GitAdapter.show_untracked = function(self, opt)
        if opt and opt.revs and self.ctx and mine_roots[self.ctx.toplevel] then
            opt = vim.tbl_extend('force', opt, { revs = false })
        end
        return show_untracked(self, opt)
    end
end

local actions = require('diffview.actions')
-- Turns off a default key
local function off(lhs)
    return { 'n', lhs, false }
end
local conflict_keys = {}
for _, key in ipairs({ 'o', 't', 'b', 'a', 'O', 'T', 'B', 'A' }) do
    conflict_keys[#conflict_keys + 1] = off('<leader>c' .. key)
end
local shared_keys = {
    -- Tab is the same key as Ctrl-i (jump forward) in a terminal
    off('<tab>'), off('<s-tab>'), off('<leader>e'), off('<leader>b'),
    { 'n', ']f', actions.select_next_entry, { desc = 'Next file' } },
    { 'n', '[f', actions.select_prev_entry, { desc = 'Previous file' } },
    { 'n', 'gf', actions.goto_file_tab, { desc = 'Open the file in a new tab' } },
    { 'n', '<leader>T', actions.toggle_files, { desc = 'Show or hide the file list' } },
    { 'n', '<leader>gv', M.mark_viewed, { desc = 'Mark viewed, next file' } },
}

diffview.setup({
    use_icons = false,
    enhanced_diff_hl = true,
    -- Plain characters, since the defaults need a Nerd Font
    signs = { fold_closed = '+', fold_open = '-' },
    view = { winfixbuf = true },
    hooks = {
        -- Above each side: what it is and the file's path, instead of Diffview's internal name
        diff_buf_win_enter = function(_, winid, ctx)
            local view = current()
            local entry = view and view.cur_entry
            if entry and (ctx.symbol == 'a' or ctx.symbol == 'b') then
                local before = ctx.symbol == 'a'
                local path = before and entry.oldpath or entry.path
                vim.wo[winid][0].winbar = ' ' .. (before and 'Before: ' or 'After: ') .. path:gsub('%%', '%%%%')
            end
        end,
        view_closed = function(view)
            local review = reviews[view.tabpage]
            reviews[view.tabpage] = nil
            if review then
                mine_roots[review.path] = nil
                task(clean_up)(review)
            end
        end,
    },
    keymaps = {
        view = vim.list_extend(vim.deepcopy(shared_keys), conflict_keys),
        diff1 = vim.deepcopy(conflict_keys),
        diff3 = vim.deepcopy(conflict_keys),
        diff4 = vim.deepcopy(conflict_keys),
        -- Also no staging or restoring files, so one key can't change your work
        file_panel = vim.list_extend(vim.list_extend(vim.deepcopy(shared_keys), conflict_keys), {
            off('-'), off('s'), off('S'), off('U'), off('X'),
        }),
    },
})

DiffviewGlobal.emitter:on('selection_changed', function(_, view)
    local review = view and reviews[view.tabpage]
    if review then
        pcall(save_viewed, review, view)
    end
end)

-- Quitting Neovim with a review open still removes its worktree
vim.api.nvim_create_autocmd('VimLeavePre', {
    group = vim.api.nvim_create_augroup('ReviewCleanUp', {}),
    callback = function()
        for _, review in pairs(reviews) do
            pcall(clean_up, review)
        end
    end,
})

local function complete_branches(lead)
    local listed = vim.fn.systemlist({ 'git', 'for-each-ref', '--format=%(refname:short)', 'refs/heads', 'refs/remotes' })
    return vim.tbl_filter(function(b) return vim.startswith(b, lead) end, listed)
end

vim.api.nvim_create_user_command('Review', function(opts) M.review(opts.fargs[1], opts.fargs[2]) end,
    { nargs = '*', complete = complete_branches, desc = 'Review a PR or branch' })
vim.api.nvim_create_user_command('ReviewMine', function(opts) M.mine(opts.fargs[1]) end,
    { nargs = '?', complete = complete_branches, desc = 'Review your changes' })

return M
