-- The list Space g r shows: open PRs (from gh), then other branches
local run = require('config.review.run')
local repos = require('config.review.repo')

local M = {}

M.pr_fields = 'number,title,author,baseRefName,baseRefOid,headRefName,state,url,isDraft'

-- Titles come from other people, so no control characters reach the screen
local function clean(text)
    return (tostring(text or ''):gsub('%c', ' '))
end

-- Open PRs, then local branches that have no PR and aren't the current or
-- default branch. Without gh, remote branches too
function M.items(repo)
    local items = {}
    local prs, problem = run.gh(repo.top, { 'pr', 'list', '--limit', '100', '--json', M.pr_fields })
    for _, pr in ipairs(prs or {}) do
        items[#items + 1] = {
            pr = pr,
            label = ('#%d  %s  (%s%s)'):format(pr.number, clean(pr.title),
                clean(pr.author and pr.author.login), pr.isDraft and ', draft' or ''),
        }
    end
    if problem then
        run.notify(problem .. '. Showing branches instead', vim.log.levels.WARN)
    end
    local ok_default, default = pcall(repos.default_branch, repo)
    local skip = { [repos.current_branch(repo) or ''] = true, [ok_default and default or ''] = true }
    for _, pr in ipairs(prs or {}) do
        skip[pr.headRefName] = true
    end
    local refs = { 'refs/heads' }
    if problem and repo.remote then
        refs[2] = 'refs/remotes/' .. repo.remote
    end
    local listed = run.git(repo.top, 'for-each-ref', '--sort=-committerdate', '--format=%(refname:short)', unpack(refs))
    for _, branch in ipairs(vim.split(run.out(listed), '\n', { trimempty = true })) do
        local short = repos.short(repo, branch)
        if not skip[short] and not branch:match('/HEAD$') and branch ~= repo.remote then
            skip[short] = true
            items[#items + 1] = { branch = branch, label = 'branch  ' .. branch }
        end
    end
    if #items == 0 then
        run.fail('no open PRs or other branches')
    end
    return items
end

-- Shows the items in fzf, or Neovim's own list if fzf isn't installed
function M.pick(items, on_pick)
    local function choose(index)
        local item = items[tonumber(index)]
        if item then
            on_pick(item)
        end
    end
    if vim.fn.exists('*fzf#run') == 1 and vim.fn.executable('fzf') == 1 then
        local lines = {}
        for i, item in ipairs(items) do
            lines[i] = i .. '\t' .. item.label
        end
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

return M
