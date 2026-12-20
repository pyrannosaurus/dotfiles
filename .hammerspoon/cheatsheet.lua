local mode = require("mode")
local focusDirections = require("focus")
local tileLayouts = require("tiling")
local appHotKeys = require("apps")

local CTRL_CMD = "⌃⌘"
local SHIFT = "⇧"

-- One aligned shortcut line: ⌃⌘ always first, then ⇧ (if any) with the key.
-- utf8.len because the symbols are multi-byte and string.format pads by bytes
local function line(key, desc, shift)
    local label = (shift and SHIFT or "") .. key:upper()
    local pad = string.rep(" ", 4 - utf8.len(label))
    return "  " .. CTRL_CMD .. " " .. label .. pad .. desc
end

local function formatSection(title, tbl, shift)
    local entries = {}
    for key, val in pairs(tbl) do
        -- apps map key -> app name; focus and tiling map key -> { name = ... }
        local name = type(val) == "table" and val.name or val
        table.insert(entries, line(key, name, shift))
    end
    table.sort(entries)
    return title .. "\n" .. table.concat(entries, "\n")
end

-- Built once; ⌃⌘R reloads the config if shortcuts change
local text = table.concat({
    "Hammerspoon Shortcuts",
    formatSection("Apps", appHotKeys),
    formatSection("Focus", focusDirections),
    formatSection("Tile", tileLayouts, true),
    "Monitors\n" .. line("o", "Focus Next Monitor") .. "\n" .. line("o", "Move Window to Next Monitor", true),
    "Window Mode (" .. CTRL_CMD .. " W, Esc to exit)\n  Any " .. CTRL_CMD .. " shortcut without the " .. CTRL_CMD,
    "Meta\n" .. line("r", "Reload Config") .. "\n" .. line("/", "Toggle Cheat Sheet") .. "\n" .. line("/", "Current App's Shortcuts", true),
}, "\n\n")

-- At the bottom edge so it grows upward instead of running off the screen
local style = { textFont = "Menlo", textSize = 14, radius = 10, atScreenEdge = 2 }

local cheatSheetId = nil
local cheatSheetEscape = nil

local function closeCheatSheet()
    if cheatSheetId then
        hs.alert.closeSpecific(cheatSheetId)
        cheatSheetId = nil
    end
    cheatSheetEscape:disable()
end

-- Esc closes the cheat sheet and exits window mode in one press
local function dismiss()
    closeCheatSheet()
    mode.modal:exit()
end

-- Only enabled while the cheat sheet is open, so Esc isn't stolen from apps
cheatSheetEscape = hs.hotkey.new({}, "escape", dismiss)
mode.modal:bind({}, "escape", dismiss)

mode.bind({}, "/", function()
    if cheatSheetId then
        closeCheatSheet()
    else
        cheatSheetId = hs.alert.show(text, style, hs.screen.mainScreen(), "indefinite")
        cheatSheetEscape:enable()
    end
end)
