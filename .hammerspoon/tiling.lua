local mode = require("mode")

-- Shared keys: if you change these, update the table in README.md and the other configs
local tileLayouts = {
    h = { name = "Left Half",    unit = { x = 0.0, y = 0.0, w = 0.5, h = 1.0 } },
    l = { name = "Right Half",   unit = { x = 0.5, y = 0.0, w = 0.5, h = 1.0 } },
    j = { name = "Bottom Half",  unit = { x = 0.0, y = 0.5, w = 1.0, h = 0.5 } },
    k = { name = "Top Half",     unit = { x = 0.0, y = 0.0, w = 1.0, h = 0.5 } },
    u = { name = "Top Left",     unit = { x = 0.0, y = 0.0, w = 0.5, h = 0.5 } },
    i = { name = "Top Right",    unit = { x = 0.5, y = 0.0, w = 0.5, h = 0.5 } },
    n = { name = "Bottom Left",  unit = { x = 0.0, y = 0.5, w = 0.5, h = 0.5 } },
    m = { name = "Bottom Right", unit = { x = 0.5, y = 0.5, w = 0.5, h = 0.5 } },
    f = { name = "Maximize",     unit = { x = 0.0, y = 0.0, w = 1.0, h = 1.0 } },
}

-- Shift means "change the window's size/position"
for key, layout in pairs(tileLayouts) do
    mode.bind({"shift"}, key, function()
        local win = hs.window.focusedWindow()
        if win then
            win:move(layout.unit)
        end
    end)
end

return tileLayouts
