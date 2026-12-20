hs.window.animationDuration = 0

local mode = require("mode")
local modules = {
    "focus",
    "tiling",
    "monitors",
    "apps",
    "cheatsheet",
    "appsheet",
}

-- ipairs goes through the list in order, so modules load top to bottom
for _, name in ipairs(modules) do
    require(name)
end

mode.bind({}, "r", function()
    hs.reload()
end)

hs.alert.show("Hammerspoon config loaded")
