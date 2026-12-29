-- The game's own prompts at the bottom right (title above, keys below), the same ones ez_stores uses.
--
-- Load it as the first client script: '@ez_bridge/client/nativeprompts.lua'
--
--   local group = EzPrompts.createGroup("Oil well")
--   local prompt = group:addPrompt("G", "Drill")          -- press
--   group:addPrompt("F", "Leave", 1000)                   -- hold for 1000 ms
--   group:display()  group:hide()                         -- one group shows at a time in each script
--   if EzPrompts.isCompleted(group, "G") then ... end     -- true once per press
--
-- Keys are names from the list below, or a control hash. Always give a group a title: the game (and ez_hud, which
-- moves its money out of the way) only sees prompts that have one.

EzPrompts = {}

local CONTROLS = {
    A = 0x7065027D, B = 0x4CC0E2FE, C = 0x9959A6F0, D = 0xB4E465B5, E = 0xCEFD9220, F = 0xB2F377E8, G = 0x760A9C6F,
    H = 0x24978A28, I = 0xC1989F95, J = 0xF3830D8E, L = 0x80F28E95, M = 0xE31C6A41, N = 0x4BC9DABB, O = 0xF1301666,
    P = 0xD82E0BD2, Q = 0xDE794E3E, R = 0xE30CD707, S = 0xD27782E3, U = 0xD8F73058, V = 0x7F8D09B8, W = 0x8FD015D8,
    X = 0x8CC9CD42, Z = 0x26E9DC00,
    ENTER = 0xC7B5340A, BACKSPACE = 0x156F7119, DELETE = 0x4AF4D473, SPACE = 0xD9D0E1C0, TAB = 0xB238FE0B,
    SHIFT = 0x8FFC75D6, CTRL = 0xDB096B85, ALT = 0x8AAA0AD4,
    UP = 0x6319DB71, DOWN = 0x05CA7C52, LEFT = 0xA65EBAB4, RIGHT = 0xDEB34313,
}

local handles = {}       -- every prompt made, deleted when the script stops
local current            -- the group on screen
local completed = {}     -- [control] = { readAt }: pressed, not handled yet
local held = {}          -- [control] = true from a press until the key is let go, so one press counts once
local loopRunning = false

local function toControl(key)
    if type(key) == "number" then return key end
    local control = CONTROLS[tostring(key):upper()]
    if not control then
        print(("^1[%s] No game control for the prompt key '%s', using G^0"):format(GetCurrentResourceName(), tostring(key)))
        control = CONTROLS.G
    end
    return control
end

local function gameText(text)
    if not text or text == "" then text = " " end
    return CreateVarString(10, "LITERAL_STRING", text)
end

--- Natives give back 1 / false or true / false depending on how they're called
local function isTrue(value) return value == true or value == 1 end

-- * ==================================================
-- * PRICES: written behind the label ("Buy & place  ($5, 2x Wood)")
-- * ==================================================

local function amountText(amount)
    amount = tonumber(amount) or 0
    return amount % 1 == 0 and ("%d"):format(math.floor(amount)) or ("%.2f"):format(amount)
end

local function itemLabel(cost)
    if cost.label then return cost.label end
    local ok, withData = pcall(function()
        return jo.framework:addItemDataToPrice({ item = cost.item, quantity = cost.quantity })
    end)
    return ok and withData and withData.label or cost.item
end

local function addCostText(parts, cost)
    if type(cost) == "number" then cost = { money = cost } end
    if type(cost) ~= "table" then return end
    if cost.money then parts[#parts + 1] = "$" .. amountText(cost.money) end
    if cost.gold then parts[#parts + 1] = amountText(cost.gold) .. " gold" end
    if cost.rol then parts[#parts + 1] = amountText(cost.rol) .. " rol" end
    if cost.item then parts[#parts + 1] = ("%sx %s"):format(amountText(cost.quantity or 1), itemLabel(cost)) end
    for _, inner in ipairs(cost.costs or cost) do addCostText(parts, inner) end
end

local function priceText(price)
    if not price then return nil end
    local parts = {}
    addCostText(parts, price)
    return #parts > 0 and table.concat(parts, ", ") or nil
end

-- * ==================================================
-- * PROMPT
-- * ==================================================

local Prompt = {}
Prompt.__index = Prompt

function Prompt:refreshText()
    local text = self.price and ("%s  (%s)"):format(self.label, self.price) or self.label
    if text == self.text then return end
    self.text = text
    PromptSetText(self.handle, gameText(text))
end

function Prompt:getLabel() return self.label end

function Prompt:setLabel(label)
    self.label = label or ""
    self:refreshText()
end

--- price: a number, a jo_libs price, { money = 5 }, { item = "wood", quantity = 2 }, a list of those, or false
function Prompt:setPrice(price)
    self.price = priceText(price)
    self:refreshText()
end

function Prompt:isVisible() return self.visible end

--- A hidden prompt can't be pressed either
function Prompt:setVisible(visible)
    visible = visible and true or false
    if self.visible == visible then return end
    self.visible = visible
    PromptSetVisible(self.handle, visible)
    self:setEnabled(visible)
end

function Prompt:setEnabled(enabled)
    if self.enabled == enabled then return end
    self.enabled = enabled
    PromptSetEnabled(self.handle, enabled)
end

function Prompt:isDone()
    if self.holdTime then return isTrue(PromptHasHoldModeCompleted(self.handle)) end
    return isTrue(Citizen.InvokeNative(0xC92AC953F0A982AE, self.handle)) -- _UI_PROMPT_HAS_STANDARD_MODE_COMPLETED
end

-- * ==================================================
-- * GROUP
-- * ==================================================

local Group = {}
Group.__index = Group

--- key: "G", "ENTER"... or a control hash. holdTime: ms to hold the key, nil or false for a press
function Group:addPrompt(key, label, holdTime)
    local handle = PromptRegisterBegin()
    local prompt = setmetatable({
        handle = handle, control = toControl(key), label = label or "", visible = true, enabled = true,
        holdTime = holdTime and holdTime > 0 and holdTime or nil,
    }, Prompt)
    PromptSetControlAction(handle, prompt.control)
    prompt:refreshText()
    PromptSetEnabled(handle, true)
    PromptSetVisible(handle, true)
    if prompt.holdTime then
        PromptSetHoldMode(handle, prompt.holdTime)
    else
        PromptSetStandardMode(handle, true)
    end
    PromptSetGroup(handle, self.id, 0)
    PromptRegisterEnd(handle)
    self.prompts[#self.prompts + 1] = prompt
    handles[#handles + 1] = handle
    return prompt
end

function Group:setTitle(title) self.title = title end

function Group:isVisible() return current == self end

-- ° Nothing over the pause menu, the map or a black screen
local function isScreenBusy()
    return isTrue(IsPauseMenuActive()) or isTrue(IsUiappActiveByHash(joaat("MAP"))) or isTrue(IsScreenFadedOut())
end

--- A key that was pressed counts again once it's let go
local function releaseKeys(prompts)
    for control in pairs(held) do
        local down = isTrue(IsControlPressed(0, control)) or isTrue(IsDisabledControlPressed(0, control))
        for _, prompt in ipairs(prompts) do
            if not down and prompt.control == control and prompt.enabled and prompt:isDone() then down = true end
        end
        if not down then held[control] = nil end
    end
end

local function tick(group)
    Citizen.InvokeNative(0xC65A45D4453C2627, group.id, gameText(group.title), 0, 1) -- _UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME
    releaseKeys(group.prompts)
    for _, prompt in ipairs(group.prompts) do
        if prompt.visible then
            if not held[prompt.control] then
                prompt:setEnabled(true)
                if prompt:isDone() then
                    held[prompt.control] = true
                    completed[prompt.control] = {}
                end
            end
            -- A finished hold stays full until the prompt is switched off and on again
            if prompt.holdTime and held[prompt.control] then prompt:setEnabled(false) end
        end
    end
end

local function startLoop()
    if loopRunning then return end
    loopRunning = true
    CreateThread(function()
        while current do
            if isScreenBusy() then completed = {} else tick(current) end
            Wait(0)
        end
        loopRunning = false
    end)
end

--- Shows this group in place of the one that was up
function Group:display()
    if current ~= self then completed = {} end
    current = self
    startLoop()
end

function Group:hide()
    if current ~= self then return end
    current = nil
    completed = {}
end

-- * ==================================================
-- * MODULE
-- * ==================================================

function EzPrompts.createGroup(title)
    return setmetatable({ id = GetRandomIntInRange(0, 0xffffff), title = title, prompts = {} }, Group)
end

--- Was the key pressed (or held long enough) while this group is up. True once per press, for every check in that frame
function EzPrompts.isCompleted(group, key)
    if current ~= group then return false end
    local press = completed[toControl(key)]
    if not press then return false end
    local now = GetGameTimer()
    press.readAt = press.readAt or now
    return press.readAt == now
end

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end
    current = nil
    for _, handle in ipairs(handles) do PromptDelete(handle) end
end)
