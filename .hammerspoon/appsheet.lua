local mode = require("mode")

-- Shows the current app's own shortcuts. Don't rename this file to ksheet.lua:
-- macOS ignores case, so loadSpoon("KSheet") would load it instead of the Spoon
hs.loadSpoon("KSheet")

local isOpen = false
local escape = nil

local function close()
    spoon.KSheet:hide()
    escape:disable()
    isOpen = false
end

-- Only enabled while the sheet is open, so Esc isn't stolen from apps
escape = hs.hotkey.new({}, "escape", close)

mode.bind({"shift"}, "/", function()
    if isOpen then
        close()
    else
        spoon.KSheet:show()
        escape:enable()
        isOpen = true
    end
end)
