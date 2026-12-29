-- Places the stock radar cores and custom cores on the radar track. See README.md and docs/EXPORTS.md.
-- From RedM-Native-UI by Senexis (https://github.com/Senexis/RedM-Native-UI), GPL v3, see native/LICENSE.md.
-- Changed for ez_bridge, 25 Dec 2026: test commands (/attr...) and the demo removed, exports prefixed with 'Meters',
-- custom0-3 in their own row above the stock cores (UPPER_CORES here, 'top' of their slots in the .ymt), and every core in
-- one line while there is no round map (isLine).
local exports = NativeExports('Meters')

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
local AddInt = native('DatabindingAddDataInt')
local AddFloat = native('DatabindingAddDataFloat')
local AddBool = native('DatabindingAddDataBool')
local AddHash = native('DatabindingAddDataHash')
local WriteInt = native('DatabindingWriteDataInt')
local WriteFloat = native('DatabindingWriteDataFloat')
local WriteBool = native('DatabindingWriteDataBool')
local WriteHash = native('DatabindingWriteDataHashString')

-- Core name (API) -> datastore container, in the stock order around the radar.
local STOCK_CORES = {
    { name = 'health', container = 'Health' },
    { name = 'stamina', container = 'Stamina' },
    { name = 'deadeye', container = 'Deadeye' },
    { name = 'horse_stamina', container = 'HorseStamina' },
    { name = 'horse_health', container = 'HorseHealth' },
}
local CUSTOM_CORES = 5 -- custom0 .. custom4, as many as the widget in stream/ has
local UPPER_CORES = 4 -- custom0 .. custom3 are in the row above the stock cores, custom4 is on the stock track

-- Track positions the widget has; POSITION.HIDDEN takes a core off the track.
local POSITION = { HIDDEN = -1, FIRST = 0, LAST = 9 }

-- Compass or no radar: one line. The .ymt has custom0-3 in it at slot 2 to 5 for position 0 to 3, slot = position after that.
local LINE_FIRST_UPPER, LINE_SHIFTED = 2, 5
local isLine = false

-- Core state is a fill level, frame core_state_0..15.
local CORE_EMPTY, CORE_FULL = 0, 15

local OVERPOWER_STATE = { TIER_1 = 0, TIER_2 = 1, TIER_3 = 2 }

local root = nil
local cores = {} -- name -> { container, custom, visible, entries and current values }
local order = {} -- names, front of the track first

for _, core in ipairs(STOCK_CORES) do
    cores[core.name] = { container = core.container, custom = false, visible = true }
    order[#order + 1] = core.name
end
for i = 0, CUSTOM_CORES - 1 do
    local name = 'custom' .. i
    cores[name] = { container = 'Custom' .. i, custom = true, visible = false, upper = i < UPPER_CORES }
    order[#order + 1] = name
end

local function hash(value)
    if type(value) == 'string' then return joaat(value) end
    return math.floor(tonumber(value) or 0)
end

---Returns the child container `name` of `parent` (at `path`), reusing one left by an earlier run.
---@param parent integer parent container
---@param path string full path of the child, for the lookup
---@param name string child name
local function child(parent, path, name)
    local found = GetContainerPath(path)
    if found and found ~= 0 and IsEntryValid(found) then return found end
    return AddContainer(parent, name)
end

local function buildCustom(core, container, path)
    local e = {}
    e.coreTxd = AddHash(container, 'coreTxd', joaat('rpg_core_health'))
    e.normalizedValue = AddFloat(container, 'normalizedValue', 1.0)
    e.unlockedMaxAsState = AddInt(container, 'unlockedMaxAsState', 10)
    e.isMeterDepleted = AddBool(container, 'isMeterDepleted', false)
    e.isMeterDecreasing = AddBool(container, 'isMeterDecreasing', false)
    e.isMeterIncreasing = AddBool(container, 'isMeterIncreasing', false)
    e.isCoreDecreasing = AddBool(container, 'isCoreDecreasing', false)
    e.isCoreIncreasing = AddBool(container, 'isCoreIncreasing', false)
    e.overpowered = AddBool(container, 'overpowered', false)
    e.overpoweredState = AddInt(container, 'overpoweredState', OVERPOWER_STATE.TIER_1)
    e.overpowerAboutToExpire = AddBool(container, 'overpowerAboutToExpire', false)
    e.overpowerTookDamage = AddBool(container, 'overpowerTookDamage', false)
    e.coreColor = AddHash(container, 'coreColor', joaat('COLOR_WHITE'))
    e.ringColor = AddHash(container, 'ringColor', joaat('COLOR_WHITE'))
    e.state = AddInt(child(container, path .. '.Status', 'Status'), 'state', CORE_FULL)

    local preview = child(container, path .. '.ItemPreview', 'ItemPreview')
    AddBool(preview, 'active', false)
    AddFloat(preview, 'value', 0.0)
    AddInt(preview, 'overpowered', 0)
    AddInt(child(preview, path .. '.ItemPreview.Status', 'Status'), 'state', CORE_FULL)

    core.e = e
    core.meter, core.length, core.state = 1.0, 10, CORE_FULL
end

---Position to write for a custom0-3 core that belongs in slot `slot` of the line
local function linePosition(slot)
    return slot <= LINE_SHIFTED and slot - LINE_FIRST_UPPER or slot
end

---Every visible core in one line, in `order`
local function layoutLine()
    local slot = POSITION.FIRST
    for _, name in ipairs(order) do
        local core = cores[name]
        local position = POSITION.HIDDEN
        if core.upper then slot = math.max(slot, core.visible and LINE_FIRST_UPPER or slot) end
        if core.visible and slot <= POSITION.LAST then
            position = core.upper and linePosition(slot) or slot
            slot = slot + 1
        end
        core.position = position
        WriteInt(core.positionEntry, position)
    end
end

---Writes every core's track position: its rank among the visible cores of its row in `order`, or hidden.
local function layout()
    if not root then return end
    if isLine then return layoutLine() end
    local nextPosition = { [true] = POSITION.FIRST, [false] = POSITION.FIRST } -- upper row, stock track
    for _, name in ipairs(order) do
        local core = cores[name]
        local position = POSITION.HIDDEN
        local upper = core.upper == true
        if core.visible and nextPosition[upper] <= POSITION.LAST then
            position = nextPosition[upper]
            nextPosition[upper] = position + 1
        end
        core.position = position
        WriteInt(core.positionEntry, position)
    end
end

local function init()
    if root and IsEntryValid(root) then return end
    -- A container left by an earlier run is reused: the HUD stays bound to it and would not bind to a new one.
    -- Adding a value under an existing name resets it and returns a handle the HUD follows.
    root = GetContainerPath('HudAttributeStatusMeters')
    if not (root and root ~= 0 and IsEntryValid(root)) then root = AddContainerPath('', 'HudAttributeStatusMeters') end
    if not (root and root ~= 0 and IsEntryValid(root)) then
        root = nil
        return
    end
    for _, name in ipairs(order) do
        local core = cores[name]
        local path = 'HudAttributeStatusMeters.' .. core.container
        local container = child(root, path, core.container)
        core.positionEntry = AddInt(container, 'position', POSITION.HIDDEN)
        if core.custom then buildCustom(core, container, path) end
    end
    layout()
end

local function get(name, customOnly)
    init()
    local core = cores[name]
    if not core then error(('unknown core %q'):format(tostring(name)), 3) end
    if customOnly and not core.custom then
        error(('%q is a stock core; only custom cores take this'):format(name), 3)
    end
    return core
end

-- The background flashes trigger on a bool going true; drop it again next frame so the next change retriggers.
local function pulse(entry)
    WriteBool(entry, true)
    SetTimeout(100, function()
        if IsEntryValid(entry) then WriteBool(entry, false) end
    end)
end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- core.meter is the fill as a fraction of the track; the widget wants a fraction of the whole circle.
local function writeMeter(core)
    WriteFloat(core.e.normalizedValue, core.meter * core.length / 10.0)
    WriteBool(core.e.isMeterDepleted, false) -- stock hides the ring when depleted; keep an empty ring visible
end

local function setOrder(names)
    local seen, list = {}, {}
    for _, name in ipairs(names or {}) do
        if cores[name] and not seen[name] then
            seen[name] = true
            list[#list + 1] = name
        end
    end
    for _, name in ipairs(order) do -- cores left out keep their relative order behind the listed ones
        if not seen[name] then list[#list + 1] = name end
    end
    order = list
    init()
    layout()
end

local function getOrder()
    local list = {}
    for i, name in ipairs(order) do
        list[i] = name
    end
    return list
end

local function setVisible(name, visible)
    local core = get(name)
    core.visible = visible and true or false
    layout()
end

local function setMeter(name, percent)
    local core = get(name, true)
    local v = clamp((tonumber(percent) or 0) / 100.0, 0.0, 1.0)
    if v == core.meter then return end
    pulse(v < core.meter and core.e.isMeterDecreasing or core.e.isMeterIncreasing)
    core.meter = v
    writeMeter(core)
end

local function setRingLength(name, tenths)
    local core = get(name, true)
    local n = clamp(math.floor(tonumber(tenths) or 10), 1, 10)
    if n == core.length then return end
    core.length = n
    WriteInt(core.e.unlockedMaxAsState, n)
    writeMeter(core)
end

local function setCoreState(name, state)
    local core = get(name, true)
    local s = clamp(math.floor(tonumber(state) or CORE_EMPTY), CORE_EMPTY, CORE_FULL)
    if s == core.state then return end
    pulse(s < core.state and core.e.isCoreDecreasing or core.e.isCoreIncreasing)
    core.state = s
    WriteInt(core.e.state, s)
end

local function setCore(name, percent)
    setCoreState(name, math.floor(clamp(tonumber(percent) or 0, 0, 100) / 100.0 * CORE_FULL + 0.5))
end

local function setCoreColor(name, color) WriteHash(get(name, true).e.coreColor, hash(color)) end

local function setRingColor(name, color) WriteHash(get(name, true).e.ringColor, hash(color)) end

-- Custom core dictionaries are not in the HUD's resource bundle, so the script requests them (docs/NOTES.md).
local requested = {}

local function setCoreTexture(name, txd)
    local core = get(name, true)
    if type(txd) == 'string' and not requested[txd] then
        requested[txd] = true
        RequestStreamedTextureDict(txd, false)
    end
    WriteHash(core.e.coreTxd, hash(txd))
end

exports('SetOrder', setOrder)
exports('GetOrder', getOrder)
exports('SetVisible', setVisible)
exports('SetMeter', setMeter)
exports('SetCore', setCore)
exports('SetCoreState', setCoreState)
exports('SetRingLength', setRingLength)
exports('SetCoreColor', setCoreColor)
exports('SetRingColor', setRingColor)
exports('SetCoreTexture', setCoreTexture)

CreateThread(function()
    init()
    while true do
        local radar = GetMinimapType()
        local line = radar == 0 or radar == 3 -- 0 = off, 3 = compass
        if line ~= isLine then
            isLine = line
            layout()
        end
        Wait(100)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    -- The UI keeps the last values of removed entries, so put the stock layout back and leave the container for
    -- the next start to reuse.
    if root and IsEntryValid(root) then
        for i, core in ipairs(STOCK_CORES) do
            WriteInt(cores[core.name].positionEntry, i - 1)
        end
        for name, core in pairs(cores) do
            if core.custom then WriteInt(core.positionEntry, POSITION.HIDDEN) end
        end
    end
    for txd in pairs(requested) do
        SetStreamedTextureDictAsNoLongerNeeded(txd)
    end
end)
