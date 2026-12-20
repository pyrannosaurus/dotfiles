-- Running git and gh for reviews without freezing Neovim, turning their errors
-- into short messages, and small file helpers
local M = {}

local busy = false

function M.notify(msg, level)
    vim.notify('Review: ' .. msg, level or vim.log.levels.INFO)
end

-- Errors meant for the user, as opposed to bugs
function M.fail(msg)
    error({ review = msg }, 0)
end

local function report(err, co)
    if type(err) == 'table' and err.review then
        M.notify(err.review, vim.log.levels.ERROR)
    else
        M.notify(co and debug.traceback(co, tostring(err)) or tostring(err), vim.log.levels.ERROR)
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
function M.task(fn)
    return function(...)
        resume(coroutine.create(fn), ...)
    end
end

-- Like task, but one at a time: pressing the key again while a review is
-- opening says so instead of starting a second one
function M.start(fn)
    return M.task(function(...)
        if busy then
            M.fail('already opening one')
        end
        busy = true
        fn(...)
        busy = false
    end)
end

-- Never ask for passwords: a prompt would hang, since there's no terminal
local env = {
    GIT_TERMINAL_PROMPT = '0',
    GH_PROMPT_DISABLED = '1',
    SSH_ASKPASS = '/usr/bin/false',
    SSH_ASKPASS_REQUIRE = 'force',
}

-- Runs a command. Inside a task it waits in the background, otherwise it blocks
function M.run(cmd, cwd, timeout)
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
function M.git(dir, ...)
    return M.run({ 'git', '-c', 'core.hooksPath=/dev/null', '-C', dir, ... })
end

function M.out(result)
    return vim.trim(result.stdout or '')
end

function M.first_line(text)
    return (vim.trim(text or ''):match('[^\n]*'))
end

-- Git's own message when it would have asked for a password is cryptic
function M.explain(stderr)
    stderr = stderr or ''
    if stderr:match('askpass') or stderr:match('terminal prompts disabled') or stderr:match('Permission denied') then
        return 'git needs a password or key passphrase. Check that git fetch works in a terminal'
    end
    return M.first_line(stderr)
end

-- The command's output, or a short error naming what failed
function M.must(result, what)
    if result.code ~= 0 then
        M.fail(what .. ': ' .. M.explain(result.stderr))
    end
    return M.out(result)
end

function M.sha(dir, rev)
    local result = M.git(dir, 'rev-parse', '--verify', '--quiet', rev .. '^{commit}')
    return result.code == 0 and M.out(result) or nil
end

-- gh's JSON answer, or nil and why not
function M.gh(dir, args)
    if vim.fn.executable('gh') == 0 then
        return nil, 'gh is not installed (brew install gh)'
    end
    local result = M.run(vim.list_extend({ 'gh' }, args), dir, 30)
    if result.code ~= 0 then
        return nil, 'gh: ' .. M.first_line(result.stderr)
    end
    local ok, data = pcall(vim.json.decode, result.stdout)
    return ok and data or nil, not ok and 'unexpected answer from gh' or nil
end

function M.read(path)
    local f = io.open(path, 'rb')
    if not f then
        return nil
    end
    local text = f:read('*a')
    f:close()
    return text
end

function M.write(path, text)
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    local f = assert(io.open(path, 'wb'))
    f:write(text)
    f:close()
end

function M.is_link(path)
    local stat = vim.uv.fs_lstat(path)
    return stat ~= nil and stat.type == 'link'
end

function M.inside(path, dir)
    path, dir = vim.fn.resolve(path), vim.fn.resolve(dir)
    return path == dir or vim.startswith(path, dir .. '/')
end

return M
