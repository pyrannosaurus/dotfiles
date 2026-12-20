local mode = require("mode")

local appHotKeys = {
    s = "Safari",
    t = "iTerm",
    m = "Messages",
    [","] = "System Settings",
}

for key, appName in pairs(appHotKeys) do
    mode.bind({}, key, function()
        hs.application.launchOrFocus(appName)
    end)
end

return appHotKeys
