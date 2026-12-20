-- Viewed marks, saved with a fingerprint of each file, so a file that changes
-- after you mark it shows up as not viewed again, like on GitHub
local run = require('config.review.run')

local M = {}

local viewed_file = vim.fn.stdpath('data') .. '/reviews/viewed.json'

local function load()
    local ok, data = pcall(vim.json.decode, run.read(viewed_file) or '{}')
    return ok and type(data) == 'table' and data or {}
end

local function fingerprint(path)
    local text = run.read(path)
    -- sha256() can't take text with NUL bytes, which binary files have
    return text and vim.fn.sha256((text:gsub('%z', '\\0'))) or 'missing'
end

function M.save(review, view)
    local files = {}
    for _, file in ipairs(view.panel:get_selected_files()) do
        files[file.path] = fingerprint(review.path .. '/' .. file.path)
    end
    local data = load()
    data[review.key] = next(files) and { time = os.time(), files = files } or nil
    -- Forget reviews nobody has opened for three months
    for key, entry in pairs(data) do
        if type(entry) ~= 'table' or (entry.time or 0) < os.time() - 90 * 86400 then
            data[key] = nil
        end
    end
    run.write(viewed_file, vim.json.encode(data))
end

-- Marks the files that are unchanged since you marked them, and unmarks the rest
function M.restore(review, view)
    local saved = (load()[review.key] or {}).files or {}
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

-- Marks the file as viewed and moves to the next one that isn't, or unmarks it
function M.toggle(view)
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
    run.notify('all files viewed')
end

return M
