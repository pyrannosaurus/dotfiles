-- The repository a review is for: where it is, its branches, and what changed
local run = require('config.review.run')
local git, out, sha, fail = run.git, run.out, run.sha, run.fail

local M = {}

-- The repository of the current file, or of the current folder
function M.find()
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

function M.current_branch(repo)
    local result = git(repo.top, 'symbolic-ref', '--quiet', '--short', 'HEAD')
    return result.code == 0 and out(result) or nil
end

-- A branch name without the remote in front, e.g. origin/main -> main
function M.short(repo, branch)
    return (branch:gsub('^' .. vim.pesc(repo.remote or '') .. '/', ''))
end

function M.default_branch(repo)
    if repo.remote then
        local result = git(repo.top, 'symbolic-ref', '--short', 'refs/remotes/' .. repo.remote .. '/HEAD')
        if result.code == 0 then
            return M.short(repo, out(result))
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
function M.resolve(repo, name)
    name = name or M.default_branch(repo)
    if repo.remote then
        local short = M.short(repo, name)
        local tracking = repo.remote .. '/' .. short
        local fetched = git(repo.top, 'fetch', '--no-tags', '--quiet', repo.remote,
            '+refs/heads/' .. short .. ':refs/remotes/' .. tracking)
        if sha(repo.top, tracking) then
            if fetched.code ~= 0 then
                run.notify("couldn't fetch " .. short .. ' (' .. run.explain(fetched.stderr)
                    .. '), so using the copy from the last fetch', vim.log.levels.WARN)
            end
            return tracking
        end
    end
    if sha(repo.top, name) then
        return name
    end
    fail('no branch called ' .. name)
end

-- Whether head changes anything since it split off from base, the way a PR
-- counts changes. Without head, your files, including uncommitted and new ones.
-- nil if the two have no history in common
function M.changes(dir, base, head)
    local merge_base = git(dir, 'merge-base', base, head or 'HEAD')
    if merge_base.code ~= 0 then
        return nil
    end
    local args = { 'diff', '--quiet', out(merge_base), head }
    if git(dir, unpack(args)).code ~= 0 then
        return true
    end
    return not head and out(git(dir, 'ls-files', '--others', '--exclude-standard')) ~= ''
end

return M
