-- Money wallet for the streamed money displays. See README.md.
-- From RedM-Native-UI by Senexis (https://github.com/Senexis/RedM-Native-UI), GPL v3, see native/LICENSE.md.
-- Changed for ez_bridge, 25 Dec 2026: every command removed (/cash, /gold, /tokens, /wallet...), exports MoneySet,
-- MoneySetId, MoneySetPlace and MoneySetVisible added in their place, the game's counter at the top right switched off, and
-- one of our own (PAN_EzMoney) added to the MP HUD screen, shown while hudVisible is true.
local exports = NativeExports('Money')

-- Native names vary between native DB versions, so each one is looked up from a
-- list of known names. A missing native is reported by name instead of crashing.
local function native(...)
    for _, name in ipairs({ ... }) do
        if type(_G[name]) == 'function' then return _G[name] end
    end
    error(('none of these natives exist: %s'):format(table.concat({ ... }, ', ')))
end

local IsEntryValid = native('DatabindingIsEntryValid')
local GetContainerPath = native('DatabindingGetDataContainerFromPath')
local AddContainerPath = native('DatabindingAddDataContainerFromPath')
local AddInt = native('DatabindingAddDataInt')
local ReadIntFromParent = native('DatabindingReadDataIntFromParent', 'DatabindingReadIntFromParent')
local WriteIntFromParent = native('DatabindingWriteDataIntFromParent', 'DatabindingWriteIntFromParent')
local AddBool = native('DatabindingAddDataBool')
local AddString = native('DatabindingAddDataString')
local WriteString = native('DatabindingWriteDataString', '_DatabindingWriteDataString')
local WriteBoolFromParent = native('DatabindingWriteDataBoolFromParent', 'DatabindingWriteBoolFromParent')

local CONTAINER = 'HudMoney' -- ScriptDatastoreRoot.HudMoney, what the .ymt reads

-- Every value in the container, with what it starts as
local INTS = {
    cashBalance = 0, -- in cents
    goldBalance = 0, -- in cents
    roleTokenBalance = 0,
    goldCash = 0, -- the cash of our gold counter, always 0 (masked off)
    -- Room for the gold in the row, 0 = none. Steps of 4, same as in the .ymt
    goldWidth = 0,
    goldLeft = -1040,
    -- Place of the row, same as in the .ymt: right 4, bottom 0, size 0.7
    rowLeft = 308,
    rowTop = 944,
    rowWidth = 728,
    rowHeight = 28,
}
local BOOLS = { hudVisible = false, goldVisible = false, roleTokenVisible = true }
local ID_TEXT = 'idText'

-- Names MoneySetVisible takes -> value in the container
local PARTS = { hud = 'hudVisible', gold = 'goldVisible', tokens = 'roleTokenVisible' }

local MAX_INT = 2147483647
local DEFAULT = { right = 4, bottom = 0, size = 0.7 }
local MIN_SIZE, MAX_SIZE = 0.4, 1.5
local ROW = { width = 1040, height = 40 } -- PAN_EzMoneyRow in the .ymt, at size 1.0
local AREA = { width = 1040, height = 972 } -- CANVAS_EzMoney: bottom right of the game's safe area, 972 = its full height

local wallet = nil -- container handle
local idEntry = nil -- handle of the text beside the money

-- Gold sits between the cash and the ID: a second game counter of which a mask only shows the gold (CANVAS_EzGold). The row
-- has to know how wide it is. The game gives every digit the same room, also the narrow 1
local GOLD = {
    oneDigit = 95, -- 0.00 to 9.99, with the icon and the gap to the cash
    perDigit = 21, -- each digit more before the cents
    step = 4, max = 480,
    rollMs = 1500, -- how long to keep the room for the old amount while the digits roll
}
local goldVisible = false
local goldChange = 0 -- counts changes, so only the last one's timer does something

local function isValid(handle)
    return handle and handle ~= 0 and IsEntryValid(handle)
end

local function clamp(value, low, high) return math.max(low, math.min(high, value)) end

local function round(value) return math.floor(value + 0.5) end

---The HudMoney container. One left by an earlier run is reused, the HUD stays bound to it.
---@return integer handle
local function getWallet()
    if isValid(wallet) then return wallet end

    wallet = GetContainerPath(CONTAINER)
    if isValid(wallet) then return wallet end

    wallet = AddContainerPath('', CONTAINER)
    if not isValid(wallet) then
        wallet = nil
        error('no HudMoney container')
    end
    for name, value in pairs(INTS) do AddInt(wallet, name, value) end
    for name, value in pairs(BOOLS) do AddBool(wallet, name, value) end
    idEntry = AddString(wallet, ID_TEXT, '')
    return wallet
end

---@param amount integer in cents
---@return integer width of the gold in the row
local function goldWidth(amount)
    local width = GOLD.oneDigit + (#('%d'):format(amount // 100) - 1) * GOLD.perDigit
    return math.min(GOLD.max, round(width / GOLD.step) * GOLD.step)
end

local function placeGold(visible, width)
    local container = getWallet()
    width = visible and width or 0
    WriteIntFromParent(container, 'goldWidth', width)
    WriteIntFromParent(container, 'goldLeft', width - 1040)
    WriteBoolFromParent(container, 'goldVisible', visible)
end

---Make room for the gold, or none so the cash moves up to the ID. When the amount changed, that waits until the digits rolled
---@param old integer? amount before the change
local function updateGold(old)
    goldChange = goldChange + 1
    local change = goldChange
    local amount = ReadIntFromParent(getWallet(), 'goldBalance') or 0
    if not old then return placeGold(goldVisible, goldWidth(amount)) end

    placeGold(goldVisible, math.max(goldWidth(old), goldWidth(amount)))
    SetTimeout(GOLD.rollMs, function()
        if change == goldChange then placeGold(goldVisible, goldWidth(amount)) end
    end)
end

---Set the balances. The digits roll when one changes.
---@param values { cash: number?, gold: number?, tokens: number? } cash and gold as shown (12.5 = $12.50)
---@return boolean changed
local function set(values)
    local container = getWallet()
    local changed = false

    local function write(name, amount, scale)
        amount = tonumber(amount)
        if not amount then return end
        local value = clamp(round(amount * scale), 0, MAX_INT)
        local old = ReadIntFromParent(container, name)
        if old == value then return end
        WriteIntFromParent(container, name, value)
        changed = true
        if name == 'goldBalance' then updateGold(old) end
    end

    write('cashBalance', values.cash, 100)
    write('goldBalance', values.gold, 100)
    write('roleTokenBalance', values.tokens, 1)
    return changed
end

---Show or hide the whole counter, or gold or tokens on it. Cash can't be hidden on its own. Without gold the cash moves up
---to the ID.
---@param part 'hud'|'gold'|'tokens'
---@param visible boolean
local function setVisible(part, visible)
    local name = PARTS[part]
    if not name then error(('%q is not hud, gold or tokens'):format(tostring(part))) end
    visible = visible and true or false
    if part == 'gold' then
        if visible == goldVisible then return end
        goldVisible = visible
        if visible then return updateGold(ReadIntFromParent(getWallet(), 'goldBalance')) end
        goldChange = goldChange + 1
        local change = goldChange
        SetTimeout(GOLD.rollMs, function() -- let it roll to 0 first
            if change == goldChange then placeGold(false) end
        end)
        return
    end
    WriteBoolFromParent(getWallet(), name, visible)
end

---Text to the right of the money, e.g. 'ID 12'.
---@param text string|number|nil empty or nil: none
local function setId(text)
    local container = getWallet()
    if not isValid(idEntry) then idEntry = AddString(container, ID_TEXT, '') end
    WriteString(idEntry, text and tostring(text) or '')
end

---Place and size of the row (money and ID). Measured from the bottom right corner of the game's safe area, which counts
---as 972 high whatever the resolution. The game cuts off anything outside it, so nothing goes below 0.
---@param right number? from that corner to the end of the row
---@param bottom number? from that corner to the bottom of the row
---@param size number? 1.0 = the game's own size
local function setPlace(right, bottom, size)
    local container = getWallet()
    right = math.max(0, tonumber(right) or DEFAULT.right)
    bottom = math.max(0, tonumber(bottom) or DEFAULT.bottom)
    size = clamp(tonumber(size) or DEFAULT.size, MIN_SIZE, MAX_SIZE)
    local width, height = ROW.width * size, ROW.height * size

    -- The dictionaries in the .ymt only hold these ranges, in these steps
    local function write(name, value, low, high, step)
        WriteIntFromParent(container, name, clamp(round(value / step) * step, low, high))
    end

    write('rowWidth', width, 400, 1600, 4)
    write('rowHeight', height, 12, 64, 1)
    write('rowLeft', AREA.width - right - width, -560, 1040, 4)
    write('rowTop', AREA.height - bottom - height, 0, 972, 4)
end

exports('Set', set)
exports('SetId', setId)
exports('SetPlace', setPlace)
exports('SetVisible', setVisible)

-- Make the container now, so the HUD finds it when it loads
getWallet()

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() or not isValid(wallet) then return end
    WriteBoolFromParent(wallet, 'hudVisible', false) -- the HUD stays loaded, don't leave the counter on it
end)
