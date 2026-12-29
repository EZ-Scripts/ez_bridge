-- The rank bar at the top left of the weapon wheel. See README.md.
-- From RedM-Native-UI by Senexis (https://github.com/Senexis/RedM-Native-UI), GPL v3, see native/LICENSE.md.
-- Changed for ez_bridge, 25 Dec 2026: only the rank bar is here. The script items for the wheel slots, the plain backgrounds
-- and every command (/rankbar, /rankdemo, /horseinfo, /wheel...) are out, and the bar hides when ez_bridge stops.
local exports = NativeExports('Wheel')

local function native(...)
    for _, name in ipairs({ ... }) do
        if type(_G[name]) == 'function' then return _G[name] end
    end
    error(('none of these natives exist: %s'):format(table.concat({ ... }, ', ')))
end

local IsEntryValid = native('DatabindingIsEntryValid')
local GetContainerPath = native('DatabindingGetDataContainerFromPath')
local AddContainerPath = native('DatabindingAddDataContainerFromPath')
local AddContainer = native('DatabindingAddDataContainer')

local ADD = {
    int = native('DatabindingAddDataInt'),
    bool = native('DatabindingAddDataBool'),
    hash = native('DatabindingAddDataHash'),
    string = native('DatabindingAddDataString'),
}
local WRITE = {
    int = native('DatabindingWriteDataInt'),
    bool = native('DatabindingWriteDataBool'),
    hash = native('DatabindingWriteDataHashString'),
    string = native('DatabindingWriteDataString'),
}

local STOCK = 'mp_rank_bar'          -- the game's own container
local ROOT, OURS = 'HudQuickSelect', 'RankBar' -- what the streamed wheel reads on top of it

-- Name in SetRankBar -> field, type, true = ours (else the game's)
local FIELDS = {
    rankText = { 'rank_text', 'string' },
    header = { 'rank_header_text', 'string' },
    headerAlpha = { 'rank_header_text_alpha', 'int' },
    xpMin = { 'xp_bar_minimum', 'int' },
    xpMax = { 'xp_bar_maximum', 'int' },
    xpValue = { 'xp_bar_value', 'int' },
    shieldCustom = { 'rankShieldCustom', 'bool', true },
    shieldTxd = { 'rankShieldTxd', 'hash', true },
    shieldTexture = { 'rankShieldTexture', 'hash', true },
}

local function isValid(handle) return handle ~= nil and handle ~= 0 and IsEntryValid(handle) end

local function convert(kind, value)
    if kind == 'int' then return math.floor(tonumber(value) or 0) end
    if kind == 'bool' then return value and true or false end
    if kind == 'hash' then return (type(value) == 'string' and joaat(value) or tonumber(value) or 0) & 0xFFFFFFFF end
    return tostring(value)
end

---A container, reused when it exists: the wheel stays bound to it.
local function container(path, parent, name)
    local found = GetContainerPath(path)
    if isValid(found) then return found end
    local made = parent and AddContainer(parent, name) or AddContainerPath('', name)
    if not isValid(made) then error(('no %s container'):format(path)) end
    return made
end

---Write rank bar values, only the ones given. The bar shows while xpMax is above 0.
---@param values { rankText: string|number?, header: string?, headerAlpha: integer?, xpMin: integer?, xpMax: integer?, xpValue: integer?, shieldCustom: boolean?, shieldTxd: string|integer?, shieldTexture: string|integer? }
local function setRankBar(values)
    for key, value in pairs(values) do
        local field = FIELDS[key]
        if not field then error(('%q is not a rank bar value'):format(tostring(key))) end
        local name, kind, isOurs = field[1], field[2], field[3]
        local path = isOurs and ('%s.%s'):format(ROOT, OURS) or STOCK
        local entry = GetContainerPath(('%s.%s'):format(path, name))
        if isValid(entry) then
            WRITE[kind](entry, convert(kind, value))
        else
            local parent = isOurs and container(path, container(ROOT, nil, ROOT), OURS) or container(STOCK, nil, STOCK)
            ADD[kind](parent, name, convert(kind, value))
        end
    end
end

exports('SetRankBar', setRankBar)

-- Hidden until a script fills it. Made now, so the wheel finds the value when it opens
setRankBar({ xpMax = 0, headerAlpha = 100 })

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then setRankBar({ xpMax = 0 }) end
end)
