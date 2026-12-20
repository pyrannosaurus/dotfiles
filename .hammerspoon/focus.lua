local mode = require("mode")

-- Shared keys: if you change these, update the table in README.md and the other configs
local focusDirections = {
    h = { name = "Left",  method = "focusWindowWest" },
    j = { name = "Down",  method = "focusWindowSouth" },
    k = { name = "Up",    method = "focusWindowNorth" },
    l = { name = "Right", method = "focusWindowEast" },
}

for key, direction in pairs(focusDirections) do
    mode.bind({}, key, function()
        local win = hs.window.focusedWindow()
        if win then
            -- Same as win:focusWindowWest(nil, true, true), etc. (nil, true, true):
            -- skip windows hidden behind the current one, and only consider
            -- windows within 45° of the direction
            win[direction.method](win, nil, true, true)
        end
    end)
end

return focusDirections
