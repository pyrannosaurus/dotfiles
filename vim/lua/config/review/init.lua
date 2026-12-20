-- Review changes the way GitHub shows a PR, using diffview-plus.
--   Space g m: your current branch against the default branch, including
--              uncommitted changes and new files. These are your real files.
--   Space g r: pick an open PR (needs gh) or another branch. It opens in its own
--              git worktree, so your checkout is never touched, and is removed
--              when you close the review unless you changed something there.
-- The right side is the real file on disk, so go to definition and references
-- work. README.md lists the keys. The other files in this folder:
--   run.lua       running git and gh, errors, file helpers
--   repo.lua      the repository, its branches, and what changed
--   worktree.lua  creating, updating and removing review worktrees
--   viewed.lua    viewed marks
--   pick.lua      the list of PRs and branches
local run = require('config.review.run')
local repos = require('config.review.repo')
local worktree = require('config.review.worktree')
local viewed = require('config.review.viewed')
local pick = require('config.review.pick')
local notify, fail = run.notify, run.fail

local ok_dv, diffview = pcall(require, 'diffview')

local M = {}

-- Open reviews by tabpage: { kind = 'mine'|'worktree', path, key, ... }
local reviews = {}
-- Checkouts with "my changes" open, so new files are listed for them
local mine_roots = {}

-- Return to the last used tab when one closes, e.g. after gd opened one
vim.o.tabclose = 'uselast'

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
        return fail("couldn't open the diff")
    end
    vim.cmd.tcd(vim.fn.fnameescape(review.path))
    reviews[view.tabpage] = review
    -- Each refresh, like after you save a file, rechecks the marks
    view.emitter:on('files_updated', function()
        pcall(viewed.restore, review, view)
    end)
    pcall(viewed.restore, review, view)
end

local function open_worktree(repo, t)
    local review, rev = worktree.prepare(repo, t)
    if review then
        open(review, rev)
    end
end

local function open_mine(repo, base)
    local base_name = repos.resolve(repo, base)
    local changed = repos.changes(repo.top, base_name)
    if changed == nil then
        fail('this branch has no history in common with ' .. base_name)
    elseif not changed then
        return notify('no changes compared to ' .. base_name)
    end
    local branch = repos.current_branch(repo) or run.out(run.git(repo.top, 'rev-parse', '--short', 'HEAD'))
    open({ kind = 'mine', path = repo.top, branch = branch, key = repo.common .. ' mine ' .. branch },
        base_name .. '...HEAD')
end

local function open_pr(repo, pr)
    -- The remote that has the PR, which is upstream rather than origin in a fork
    local owner_repo = pr.url:match('^https?://[^/]+/([^/]+/[^/]+)/pull/')
    local remote = pr.url:match('^(https?://[^/]+/[^/]+/[^/]+)/pull/') .. '.git'
    for _, line in ipairs(vim.split(run.out(run.git(repo.top, 'remote', '-v')), '\n')) do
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

local function open_branch(repo, branch, base)
    if branch == repos.current_branch(repo) then
        return open_mine(repo, base)
    end
    local head = run.sha(repo.top, 'refs/heads/' .. branch) or run.sha(repo.top, repos.resolve(repo, branch))
    local base_name = repos.resolve(repo, base)
    local short = repos.short(repo, branch)
    open_worktree(repo, {
        id = 'branch-' .. short:gsub('[^%w._-]', '-'),
        label = branch,
        branch = short,
        head = head,
        base = run.sha(repo.top, base_name),
    })
end

-- What the commands run: in the background, one at a time
local function command(fn)
    return run.start(function(...)
        if not ok_dv then
            fail("diffview-plus isn't installed. Run :PlugInstall")
        end
        fn(...)
    end)
end

-- Your current branch as a PR would show it, including uncommitted changes
M.mine = command(function(base)
    open_mine(repos.find(), base)
end)

-- :Review           pick a PR or branch
-- :Review 123       PR 123
-- :Review branch    a branch, against the default branch or the one after it
M.review = command(function(target, base)
    local repo = repos.find()
    if not target then
        return pick.pick(pick.items(repo), command(function(item)
            if item.pr then
                open_pr(repo, item.pr)
            else
                open_branch(repo, item.branch)
            end
        end))
    end
    local number = target:match('^#?(%d+)$')
    if number then
        local pr, problem = run.gh(repo.top, { 'pr', 'view', number, '--json', pick.pr_fields })
        if not pr then
            fail(problem)
        end
        open_pr(repo, pr)
    else
        open_branch(repo, target, base)
    end
end)

function M.mark_viewed()
    viewed.toggle((current()))
end

M.open_in_browser = run.task(function()
    local _, review = current()
    if not review then
        return notify('not in a review')
    end
    local url = review.url
    if not url then
        -- A branch or your own changes may have a PR already
        local args = { 'pr', 'view', '--json', 'url' }
        if review.kind == 'worktree' then
            table.insert(args, 3, review.branch)
        end
        local pr = run.gh(review.path, args)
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

local function complete_branches(lead)
    local listed = vim.fn.systemlist({ 'git', 'for-each-ref', '--format=%(refname:short)', 'refs/heads', 'refs/remotes' })
    return vim.tbl_filter(function(b) return vim.startswith(b, lead) end, listed)
end

vim.api.nvim_create_user_command('Review', function(opts) M.review(opts.fargs[1], opts.fargs[2]) end,
    { nargs = '*', complete = complete_branches, desc = 'Review a PR or branch' })
vim.api.nvim_create_user_command('ReviewMine', function(opts) M.mine(opts.fargs[1]) end,
    { nargs = '?', complete = complete_branches, desc = 'Review your changes' })

if not ok_dv then
    return M
end

-- --- diffview-plus setup ---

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
                if review.kind == 'worktree' then
                    run.task(worktree.clean_up)(review)
                end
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
        pcall(viewed.save, review, view)
    end
end)

-- Quitting Neovim with a review open still removes its worktree
vim.api.nvim_create_autocmd('VimLeavePre', {
    group = vim.api.nvim_create_augroup('ReviewCleanUp', {}),
    callback = function()
        for _, review in pairs(reviews) do
            if review.kind == 'worktree' then
                pcall(worktree.clean_up, review)
            end
        end
    end,
})

return M
