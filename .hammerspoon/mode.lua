-- Window mode: ⌃⌘W enters, Esc or ⌃⌘W exits. Every ⌃⌘ shortcut also works
-- inside the mode without the ⌃⌘.
local M = {}

local ctrlCmd = {"ctrl", "cmd"}

M.modal = hs.hotkey.modal.new(ctrlCmd, "w")

local function withCtrlCmd(mods)
    local all = {table.unpack(ctrlCmd)}
    for _, mod in ipairs(mods) do
        table.insert(all, mod)
    end
    return all
end

-- Binds fn to ⌃⌘ + mods + key globally, and to mods + key in window mode
function M.bind(mods, key, fn)
    hs.hotkey.bind(withCtrlCmd(mods), key, fn)
    M.modal:bind(mods, key, fn)
end

local alertId = nil

function M.modal:entered()
    -- At the top edge so it doesn't push the cheat sheet down
    alertId = hs.alert.show("Window Mode", { atScreenEdge = 1 }, hs.screen.mainScreen(), "indefinite")
end

function M.modal:exited()
    if alertId then
        hs.alert.closeSpecific(alertId)
        alertId = nil
    end
end

M.modal:bind(ctrlCmd, "w", function() M.modal:exit() end)

return M
