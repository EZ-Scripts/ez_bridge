-- Tells other scripts when this script shows a jo_libs web prompt (prompt-nui) at the bottom right.
-- The game can't see those prompts, so ez_hud uses this to move its money and ID out of the way.
--
-- Load it as the first client script of a script that uses prompt-nui: '@ez_bridge/client/prompts.lua'
-- It sends a local event, only when something changes: "ez_bridge:promptShown" (resource, shown)
-- Without jo_libs it does nothing.

local promptNui = jo and jo.promptNui
if not promptNui then return end

local POSITION = "bottom-right"

local createGroup = promptNui.createGroup
local isHooked, isShown = false, false

local function setShown(shown)
    if shown == isShown then return end
    isShown = shown
    TriggerEvent("ez_bridge:promptShown", GetCurrentResourceName(), shown)
end

--- Every prompt group shares one class, so hooking it once covers them all
local function hookClass(class)
    local display, hide = class.display, class.hide

    function class:display(...)
        display(self, ...)
        if self.visible then setShown(self.position == POSITION) end
    end

    function class:hide(...)
        hide(self, ...)
        if not promptNui.isDisplayed() then setShown(false) end -- another group can still be up
    end
end

function promptNui.createGroup(...)
    local group = createGroup(...)
    if not isHooked then
        isHooked = true
        hookClass(getmetatable(group).__index)
    end
    return group
end
