local mode = require("mode")

-- Both wrap around, so with two monitors they toggle between them

mode.bind({}, "o", function()
    local target = hs.screen.mainScreen():next()
    -- orderedWindows is front to back, so this picks the frontmost one there
    for _, win in ipairs(hs.window.orderedWindows()) do
        if win:screen() == target then
            win:focus()
            return
        end
    end
end)

-- Keeps the window's proportions, so a left half stays a left half
mode.bind({"shift"}, "o", function()
    local win = hs.window.focusedWindow()
    if win then
        win:moveToScreen(win:screen():next())
    end
end)
