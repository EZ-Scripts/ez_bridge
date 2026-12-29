-- Fills the pause menu Help pages (tiles, cards, articles) from the help tree.
-- See README.md and docs/DATA.md.
-- From RedM-Native-UI by Senexis (https://github.com/Senexis/RedM-Native-UI), GPL v3, see native/LICENSE.md.
-- Changed for ez_bridge, 25 Dec 2026: the debug command and the demo removed, exports prefixed with 'Help', export
-- HelpOpen added (opens the pages without the pause menu), UI events only read every frame while a menu is open.
local exports = NativeExports('Help')

local RESOURCE = GetCurrentResourceName()
local ROOT_NAME = 'AppHelpMenu'

local function native(...)
    for _, name in ipairs({ ... }) do
        if type(_G[name]) == 'function' then return _G[name] end
    end
    error(('none of these natives exist: %s'):format(table.concat({ ... }, ', ')))
end

local function optional(...)
    local ok, fn = pcall(native, ...)
    return ok and fn or nil
end

local IsEntryValid = native('DatabindingIsEntryValid')
local GetContainerPath = native('DatabindingGetDataContainerFromPath')
local AddContainerPath = native('DatabindingAddDataContainerFromPath')
local AddContainer = native('DatabindingAddDataContainer')
local AddString = native('DatabindingAddDataString')
local AddBool = native('DatabindingAddDataBool')
local WriteBool = native('DatabindingWriteDataBool')
local AddInt = native('DatabindingAddDataInt')
local AddHash = optional('DatabindingAddDataHash', '_DatabindingAddDataHash')
local StringFromHash = optional('GetStringFromHashKey')
local WriteString = native('DatabindingWriteDataString', '_DatabindingWriteDataString')
local WriteInt = native('DatabindingWriteDataInt')
local ReadIntFromParent = native('DatabindingReadDataIntFromParent', 'DatabindingReadIntFromParent')
local RemoveEntry = native('DatabindingRemoveDataEntry')
local AddList = native('DatabindingAddUiItemList', '_DatabindingAddUiItemList')
local InsertItem = native(
    'DatabindingInsertUiItemToListFromContextStringAlias',
    '_DatabindingInsertUiItemToListFromContextStringAlias'
)
local ClearList = native('DatabindingClearBindingArray', '_DatabindingClearBindingArray')
local UiIsPending = native('EventsUiIsPending')
local UiPopMessage = native('EventsUiPopMessage')
local LaunchWithEntry = native('LaunchUiappWithEntry')
local IsAppRunning = native('IsUiappRunningByHash')

local function u32(n) return n & 0xFFFFFFFF end
local function hash(s) return u32(joaat(s)) end

local CHANNEL = joaat('SCRIPT_HELP')
local NEW_PAGE = {
    [hash('HELP_INDEX')] = 'index',
    [hash('HELP_SUBCATEGORIES')] = 'subcategories',
    [hash('HELP_ARTICLES')] = 'articles',
    [hash('HELP_ARTICLES_DIRECT')] = 'direct',
}
local EVENT_SELECTED = 0xB841988C
local EVENT_UNFOCUSED = 0xDA4D50F6 -- item_unfocused: says nothing about what is focused now
local PAGE_EVENT = hash('HELP_INDEX_PAGE') -- Q/E on the tile page (the menu_filter tab control)
local COLUMNS = 3 -- tile columns per page (the layout templates of the index screen)

local debug = false
local function log(fmt, ...)
    if debug then print(('[%s] ' .. fmt):format(RESOURCE, ...)) end
end

-- tree

local function copy(v)
    if type(v) ~= 'table' then return v end
    local t = {}
    for k, x in pairs(v) do
        t[k] = copy(x)
    end
    return t
end

local tree -- the help tree (docs/DATA.md)
local byId = {} -- id -> page
local where = {} -- id -> { list = table holding it, parent = parent page or nil }
local byHash = {} -- u32 joaat(id) -> id
local directPage

local function reindex()
    byId, where, byHash = {}, {}, {}
    local function walk(list, parent)
        for _, page in ipairs(list) do
            if page.spacer then
                -- a spacer only takes up a tile slot
            elseif type(page.id) ~= 'string' or page.id == '' then
                log('a help page has no id; it is skipped')
            else
                if byId[page.id] then log('duplicate help page id %s', page.id) end
                byId[page.id], where[page.id], byHash[hash(page.id)] = page, { list = list, parent = parent }, page.id
                if page.subcategories then walk(page.subcategories, page) end
            end
        end
    end
    tree.tiles = tree.tiles or {}
    walk(tree.tiles, nil)
end

local function setTree(t)
    tree = copy(t)
    reindex()
end
setTree(HelpData)

-- datastore

local ds -- { root, tooltip = {container, fields}, index/subcategories/articles = {container, fields, data, lists} }
local shown, shownId = nil, nil -- page kind on screen and the page id it shows
local built = {} -- kind -> page id it was built for (rebuilt only when this changes or data does)
local tilePage = 0 -- tile page shown (0-based)
local tilePages = 1 -- number of tile pages
local tilePageOf = {} -- tile id -> its page (0-based)
local selected = {} -- 'index' -> last focused / selected tile, 'subcategories' -> last card
local picked = nil -- last selected tile or card (the page the next articles page is for)

local function newSection(root, name, lists)
    local c = AddContainer(root, name)
    local s = { container = c, fields = {}, data = AddContainer(c, 'Data'), lists = {} }
    if type(lists) == 'table' then
        s.slots = {}
        for i, name in ipairs(lists) do
            s.lists[i] = AddList(c, name)
            s.slots[name] = s.lists[i]
        end
    elseif lists == 1 then
        s.lists[1] = AddList(c, 'Items')
    else
        for i = 1, lists do
            s.lists[i] = AddList(c, ('Column%d'):format(i - 1))
        end
    end
    return s
end

-- Text of a label key or hash, or nil when the game has none.
local function labelText(key)
    if type(key) == 'number' then
        key = u32(key)
    else
        key = hash(tostring(key))
    end
    local s = StringFromHash and StringFromHash(key)
    return (type(s) == 'string' and s ~= '' and s ~= 'NULL') and s or nil
end

-- One prompt container <Scope>.Prompts.<Input> with all six keys (docs/PROMPTS.md); `spec` wins over the defaults `d`.
local function addPrompt(parent, input, spec, d)
    spec = type(spec) == 'table' and spec or {}
    local function pick(k)
        if spec[k] ~= nil then return spec[k] end
        return d[k]
    end
    local c = AddContainer(parent, input)
    local key, raw = spec.label, spec.labelRaw
    if key == nil or key == '' then key = d.label end
    local text = (raw ~= nil and raw ~= '') and tostring(raw) or labelText(key) or tostring(key)
    AddString(c, 'labelRaw', text)
    if type(key) == 'number' and AddHash then
        AddHash(c, 'label', u32(key))
    else
        AddString(c, 'label', tostring(key))
    end
    AddBool(c, 'visible', pick('visible') ~= false)
    AddBool(c, 'enabled', pick('enabled') == true)
    AddString(c, 'link', pick('link') or '')
    AddString(c, 'event', pick('event') or '')
end

local function init()
    if ds and IsEntryValid(ds.root) then return true end
    local old = GetContainerPath(ROOT_NAME)
    if old and old ~= 0 and IsEntryValid(old) then RemoveEntry(old) end
    local root = AddContainerPath('', ROOT_NAME)
    if not (root and IsEntryValid(root)) then
        log('could not create ScriptDatastoreRoot.%s', ROOT_NAME)
        return false
    end
    ds = {
        root = root,
        tooltip = { container = AddContainer(root, 'Tooltip'), fields = {} },
        index = newSection(root, 'Index', { 'Pages' }),
        subcategories = newSection(root, 'Subcategories', 1),
        articles = newSection(root, 'Articles', 3),
    }
    ds.openDirect = AddBool(root, 'openDirect', false) -- the pause flow checks it (help_direct_check)
    ds.tooltip.locked = AddBool(ds.tooltip.container, 'locked', false)
    ds.index.pageCount = AddInt(ds.index.container, 'pageCount', 1)
    ds.index.pageIndex = AddInt(ds.index.container, 'pageIndex', 0)
    ds.index.paged = AddBool(ds.index.container, 'paged', false) -- shows the Q/E filter and the page pips
    -- one entry, written in place: the filter keeps the entry it bound first, a re-added one is never seen
    ds.index.pageText = AddString(ds.index.container, 'pageText', '1 of 1')
    -- screen prompts: back on each page
    for _, name in ipairs({ 'index', 'subcategories', 'articles' }) do
        addPrompt(AddContainer(ds[name].container, 'Prompts'), 'Back', nil, {
            label = 'IB_BACK',
            enabled = true,
            link = 'back',
            event = 'HELP_BACK',
        })
    end
    built = {}
    return true
end

-- Adds `name` (label key) or `name..'Raw'` (literal text) to container c, whichever the data has.
-- Returns true if any text was given.
local function addText(c, name, key, raw)
    if raw ~= nil and raw ~= '' then
        AddString(c, name .. 'Raw', tostring(raw))
        return true
    elseif key ~= nil and key ~= '' then
        AddString(c, name, key)
        return true
    end
    return false
end

-- A persistent text (page title, tooltip): only one of the two fields may exist at a time, so the UI shows the one
-- that was written last. Both are removed and the one in use is added again.
local function setText(s, name, key, raw)
    for _, n in ipairs({ name, name .. 'Raw' }) do
        local e = s.fields[n]
        if e and IsEntryValid(e) then RemoveEntry(e) end
        s.fields[n] = nil
    end
    if raw ~= nil and raw ~= '' then
        s.fields[name .. 'Raw'] = AddString(s.container, name .. 'Raw', tostring(raw))
    else
        s.fields[name] = AddString(s.container, name, key or '')
    end
end

local PRELOADED =
    { pm_tiles_help = true, pm_tiles_help_mp = true, help_standalone_mp = true, pausemenu_textures = true }
local requested = {}
local function requestTxd(txd)
    if not txd or txd == '' or requested[txd] or PRELOADED[txd] then return end
    requested[txd] = true
    if txd:sub(1, 5):upper() == 'HELP_' then return end -- the help flow preloads the game's own dictionaries
    if not HasStreamedTextureDictLoaded(txd) then RequestStreamedTextureDict(txd, false) end
end

local function clear(s)
    for _, list in ipairs(s.lists) do
        ClearList(list)
    end
    if IsEntryValid(s.data) then RemoveEntry(s.data) end
    s.data = AddContainer(s.container, 'Data')
end

-- One tile / card container `name` in `parent`. Index tiles (`slot` true) say `empty` for an empty layout slot;
-- cards keep `spacer`.
local function addTile(parent, name, page, link, slot)
    local c = AddContainer(parent, name)
    AddString(c, 'id', page.id or '')
    addText(c, 'label', page.label, page.labelRaw)
    addText(c, 'description', page.description, page.descriptionRaw)
    if page.txd and page.texture then
        requestTxd(page.txd)
        AddString(c, 'textureTxd', page.txd)
        AddString(c, 'textureName', page.texture)
    end
    if slot then
        AddBool(c, 'empty', page.spacer == true) -- an empty layout slot: the UI hides and disables the tile
    else
        AddBool(c, 'spacer', page.spacer == true) -- the UI hides the card
    end
    AddBool(c, 'isLocked', page.locked == true) -- the lock look (the prompt's own gate is Prompts.Accept.enabled)
    -- accept: select, its sound and prompt (locked tiles and spacers cannot be selected)
    addPrompt(AddContainer(c, 'Prompts'), 'Accept', type(page.prompts) == 'table' and page.prompts.accept or nil, {
        label = 'IB_SELECT',
        enabled = page.locked ~= true and not page.spacer,
        link = link,
        event = page.id or '',
    })
    return c
end

-- Page titles go through the game's pause_title widget, which shows colour / markup tags as text: strip them
-- from raw titles (a page without a title uses its label, which may well be coloured).
local function setTitle(s, key, raw)
    if raw then raw = raw:gsub('~[^~]*~', '') end
    setText(s, 'title', key, raw)
end

local function titleOf(page)
    if not page then return 'PM_SCR_HELP', nil end
    if page.title or page.titleRaw then return page.title, page.titleRaw end
    return page.label, page.labelRaw
end

local function setTooltip(page)
    WriteBool(ds.tooltip.locked, page ~= nil and page.locked == true)
    if page then
        if page.locked and (page.lockTooltip or page.lockTooltipRaw) then
            setText(ds.tooltip, 'label', page.lockTooltip, page.lockTooltipRaw)
        elseif page.tooltip or page.tooltipRaw then
            setText(ds.tooltip, 'label', page.tooltip, page.tooltipRaw)
        else
            setText(ds.tooltip, 'label', page.label, page.labelRaw)
        end
    else
        setText(ds.tooltip, 'label', tree.tooltip or 'PM_TIP_GENERAL', tree.tooltipRaw)
    end
end

local builders = {}

-- Packs the visible tiles into pages of COLUMNS columns (docs/NOTES.md, Tile page); fills tilePageOf (tile id -> page).
local function layoutTiles()
    local pages = {}
    local page, col, used -- col 1..COLUMNS; used: slots taken in that column (0, 1 = top, 2 = full)
    local function newPage()
        page = { cols = {} }
        pages[#pages + 1] = page
        col, used = 1, 0
    end
    local function nextColumn()
        col, used = col + 1, 0
        if col > COLUMNS then newPage() end
    end
    local function place(slot, tile)
        page.cols[col] = page.cols[col] or {}
        page.cols[col][slot] = tile
        if tile.id then tilePageOf[tile.id] = #pages - 1 end
    end
    tilePageOf = {}
    newPage()
    for _, tile in ipairs(tree.tiles) do
        if (tile.id or tile.spacer) and tile.visible ~= false then
            local empty = col == 1 and used == 0
            if tile.breakBefore == 'page' and not empty then
                newPage()
            elseif tile.breakBefore == 'column' and used > 0 then
                nextColumn()
            end
            if tile.size == 'large' then
                if used > 0 then nextColumn() end
                place('large', tile)
                nextColumn()
            elseif used == 0 then
                place('top', tile)
                used = 1
            else
                place('bottom', tile)
                nextColumn()
            end
        end
    end
    if #pages > 1 and next(pages[#pages].cols) == nil then pages[#pages] = nil end -- nothing after the last break
    return pages
end

function builders.index()
    local s = ds.index
    setTitle(s, tree.title or 'PM_SCR_HELP', tree.titleRaw)
    local pages = layoutTiles()
    tilePages = #pages
    tilePage = math.min(math.max(tilePage, 0), tilePages - 1)
    clear(s)
    WriteInt(s.pageCount, tilePages)
    WriteInt(s.pageIndex, tilePage)
    WriteBool(s.paged, tilePages > 1)
    local pageText = ('%d of %d'):format(tilePage + 1, tilePages) -- next to the Q/E icons
    WriteString(s.pageText, pageText)
    -- One created page; its key picks the static layout, slots Tile<n> / Span<n> (docs/NOTES.md, Tile page).
    -- row memory points at the empty row.
    local cols = pages[tilePage + 1].cols
    local shape = ''
    for col = 1, COLUMNS do
        shape = shape .. ((cols[col] and cols[col].large) and '1' or '2')
    end
    local c = AddContainer(s.data, 'Page')
    local n, tiles, first = 0, 0, nil
    local EMPTY = { spacer = true }
    local function real(tile)
        if tile and tile.id and not tile.spacer then return tile end
    end
    local function put(name, tile)
        addTile(
            c,
            ('%s%d'):format(name, n),
            tile or EMPTY,
            tile and (tile.subcategories and 'to_subcategories' or 'to_articles') or '',
            true
        )
    end
    local function slot(tile, span)
        if tile then
            tiles = tiles + 1
            first = first or tile.id
        end
        if span ~= nil then put('Span', span and tile or nil) end
        put('Tile', not span and tile or nil)
        n = n + 1
    end
    for col = 1, COLUMNS do
        local column = cols[col] or {}
        if shape:sub(col, col) == '1' then
            slot(real(column.large), nil)
        else
            local top, bottom = real(column.top), real(column.bottom)
            slot(top, top ~= nil and bottom == nil)
            slot(bottom, bottom ~= nil and top == nil)
        end
    end
    InsertItem(s.slots.Pages, 0, 'LAYOUT_' .. shape, c)
    -- tooltip of the tile that has (or, after Q/E, gets) focus straight away, not the default for a frame
    if not (selected.index and tilePageOf[selected.index] == tilePage) then selected.index = first end
    setTooltip(byId[selected.index])
    log('tile page %d of %d (layout %s, %d tiles)', tilePage + 1, tilePages, shape, tiles)
end

function builders.subcategories(id)
    local s, page = ds.subcategories, byId[id]
    setTitle(s, titleOf(page))
    clear(s)
    local n = 0
    for _, card in ipairs(page and page.subcategories or {}) do
        if card.id and card.visible ~= false then
            if card.subcategories then log('card %s has subcategories; cards can only open articles', card.id) end
            n = n + 1
            InsertItem(s.lists[1], n - 1, 'itemEntry', addTile(s.data, ('Tile%d'):format(n), card, 'to_articles'))
        end
    end
end

function builders.articles(id)
    local s, page = ds.articles, byId[id]
    setTitle(s, titleOf(page))
    clear(s)
    local n = 0
    for col = 1, 3 do
        for row, a in ipairs(page and page.articles and page.articles[col] or {}) do
            n = n + 1
            local c = AddContainer(s.data, ('Article%d'):format(n))
            AddBool(c, 'hasLabel', addText(c, 'label', a.label, a.labelRaw))
            addText(c, 'description', a.description, a.descriptionRaw)
            local image = a.txd and a.texture and a.txd ~= '' and a.texture ~= ''
            if image then
                requestTxd(a.txd)
                AddString(c, 'textureTxd', a.txd)
                AddString(c, 'textureName', a.texture)
            end
            InsertItem(s.lists[col], row - 1, image and 'articleEntryWithImage' or 'articleEntry', c)
        end
    end
end

local function show(kind, id, force)
    if not init() then return end
    shown, shownId = kind, id
    if not force and built[kind] == (id or true) then return end
    log('building %s %s', kind, tostring(id))
    builders[kind](id)
    built[kind] = id or true
end

-- UI events

local function firstWith(field)
    for _, page in ipairs(tree.tiles) do
        if page.id and page[field] then return page.id end
    end
end

-- A page shows the tile or card the player selected, not the page an event seemed to come from: events are filed
-- by what the item is (a tile, or a card under a tile), since the flow's NEW_PAGE timing varies.
local function levelOf(id)
    local w = where[id]
    return (w and w.parent) and 'subcategories' or 'index'
end

local function targetOf(id)
    local page = byId[id]
    if levelOf(id) == 'index' and page and page.subcategories then return 'subcategories' end
    return 'articles'
end

local clearOpenDirect -- defined with HelpOpen below

local function newPage(kind)
    clearOpenDirect() -- we are in, the next pause menu is a normal one again
    local id
    if kind == 'index' then
        selected.subcategories = nil
    elseif kind == 'subcategories' then
        id = selected.index
        if not (id and byId[id] and byId[id].subcategories) then id = firstWith('subcategories') end
    elseif kind == 'articles' then
        id = picked
        if not (id and byId[id] and targetOf(id) == 'articles') then id = selected.subcategories or selected.index end
    else -- direct
        kind = 'articles'
        id = directPage or built.articles
        if not (id and byId[id]) then id = firstWith('articles') end
    end
    log('NEW_PAGE %s -> %s', kind, tostring(id))
    TriggerEvent('script_help_articles:newPage', kind, id)
    show(kind, id)
    -- a page that comes back keeps its focused item, which sends no new focus event: restore its tooltip
    if kind == 'index' then
        setTooltip(byId[selected.index])
    elseif kind == 'subcategories' then
        local card = selected.subcategories
        setTooltip(byId[(card and where[card] and where[card].parent == byId[id]) and card or id])
    end
end

local function onEvent(kind, item, param)
    local page = NEW_PAGE[param]
    if page then
        newPage(page)
        return
    end
    if param == PAGE_EVENT then
        -- the tab control writes the new tab to Index.pageIndex (two-way binding). Rebuild in this frame if it is
        -- there already, so the focus events of the replaced list that follow are seen as stale; else retry next frame.
        local function apply(when)
            if not init() then return true end
            local stored = ReadIntFromParent(ds.index.container, 'pageIndex')
            log('tile page event (%s): item %d, pageIndex %d, page %d', when, item, stored, tilePage)
            if stored ~= tilePage and stored >= 0 and stored < tilePages then
                tilePage = stored
                selected.index = nil -- focus goes to the page's first tile (DefaultFocusOnTabChange)
                show('index', nil, true)
                return true
            end
            return false
        end
        if not apply('now') then
            CreateThread(function()
                Wait(0)
                apply('next frame')
            end)
        end
        return
    end
    local id = byHash[param]
    if not id then
        log('event 0x%08X item %d param 0x%08X', kind, item, param)
        return
    end
    if kind == EVENT_UNFOCUSED then return end
    local level = levelOf(id)
    if level == 'index' and tilePageOf[id] and tilePageOf[id] ~= tilePage then
        log('ignored %s: not on tile page %d (left over from the page before)', id, tilePage + 1)
        return
    end
    selected[level] = id
    if level == 'index' then
        local card = selected.subcategories
        if card and where[card] and where[card].parent ~= byId[id] then selected.subcategories = nil end
    end
    if kind == EVENT_SELECTED and byId[id] and byId[id].locked then
        log('ignored select of locked %s', id) -- its select is disabled in the UI; never open it
        return
    end
    if kind == EVENT_SELECTED then
        -- build the page it opens now, so it is ready whichever arrives first: this event or the page's NEW_PAGE
        picked = id
        log('selected %s (%s) -> %s', id, level, targetOf(id))
        if init() then show(targetOf(id), id) end
    else
        log('focused %s (%s)', id, level)
    end
    if init() then setTooltip(byId[id]) end
end

-- Names for hashes seen in UI events (event types and parameters), for the event log.
local EVENT_NAMES = {}
for _, n in ipairs({
    'ITEM_FOCUSED',
    'ITEM_SELECTED',
    'ITEM_UNFOCUSED',
    'ITEM_HOVERED',
    'ITEM_UNHOVERED',
    'NEW_PAGE',
    'PAGE_CLOSED',
    'FOCUS_GAINED',
    'FOCUS_LOST',
    'PRE_ACCEPT',
    'ACCEPT',
    'BACK',
    'BUTTON_PRESSED',
    'LIST_ITEM_FOCUSED',
    'LIST_ITEM_SELECTED',
}) do
    EVENT_NAMES[hash(n)] = n
end
EVENT_NAMES[0x984750E7], EVENT_NAMES[EVENT_SELECTED] = 'ITEM_FOCUSED', 'ITEM_SELECTED'
EVENT_NAMES[PAGE_EVENT] = 'HELP_INDEX_PAGE'
EVENT_NAMES[hash('HELP_BACK')] = 'HELP_BACK'
EVENT_NAMES[0xD4E9057D] = 'TAB_PAGE_DECREMENT' -- types the tab control sends
EVENT_NAMES[0x29EB385C] = 'TAB_PAGE_INCREMENT'

local function hashName(h)
    local name = EVENT_NAMES[h] or byHash[h]
    if not name then
        for k, page in pairs(NEW_PAGE) do
            if k == h then name = 'HELP_' .. page:upper() end
        end
    end
    return name and ('0x%08X (%s)'):format(h, name) or ('0x%08X'):format(h)
end

-- RedM has no DataView global; the event buffer is a string.blob read with blob_unpack (as native-lib does).
local function int32(blob, offset) return (blob:blob_unpack(offset + 1, '<i4')) end

-- With /help_articles_debug on, every SCRIPT_HELP event is printed in full. UI_SCRIPT_EVENT is 32 bytes:
-- 0x00 event type (hash), 0x08 int parameter (item), 0x10 hash parameter, 0x18 datastore entry parameter.
local function logEvent(msg)
    local kind, item, param = u32(int32(msg, 0)), int32(msg, 8), u32(int32(msg, 16))
    if not debug then return kind, item, param end
    local slots = {}
    for i = 0, 3 do
        slots[#slots + 1] = ('[%d]=%08X%08X'):format(i, u32(int32(msg, i * 8 + 4)), u32(int32(msg, i * 8)))
    end
    print(
        ('[%s] UI event SCRIPT_HELP: type %s, item %d, param %s | page %s | %s'):format(
            RESOURCE,
            hashName(kind),
            item,
            hashName(param),
            tostring(shown),
            table.concat(slots, ' ')
        )
    )
    return kind, item, param
end

-- opening the pages on their own

local PAUSE_APP = joaat('pause_menu') -- hosts the Help pages
local LAUNCH_TIMEOUT = 3000 -- ms
local LAUNCH_TRIES, LAUNCH_RETRY = 10, 100 -- a script that blocks the pause menu can still be in the way for a moment

local isOpen = false -- opened with HelpOpen, from the launch until it has closed

local function isRunning()
    local running = IsAppRunning(PAUSE_APP)
    return running == true or running == 1
end

local function isMenuOpen() return isOpen or isRunning() end

local function setOpenDirect(value)
    if ds and IsEntryValid(ds.openDirect) then WriteBool(ds.openDirect, value) end
end

function clearOpenDirect() setOpenDirect(false) end

-- The local event is for scripts that block the game's pause menu: they have to leave it alone while this is true
local function setOpen(value)
    isOpen = value
    TriggerEvent('ez_bridge:helpOpen', value)
end

local function launch()
    local result
    for _ = 1, LAUNCH_TRIES do
        Wait(LAUNCH_RETRY)
        result = LaunchWithEntry('pause_menu', 'SCRIPT_HELP')
        if result == 0 or result == false or result == nil then return true end
    end
    print(('[%s] the Help pages could not be opened (%s): the game is using a pause menu without them. Close RedM and open it again'):format(
        RESOURCE,
        tostring(result)
    ))
    return false
end

exports('Open', function()
    if isMenuOpen() or not init() then return false end
    setOpenDirect(true)
    setOpen(true)
    CreateThread(function()
        if launch() then
            local deadline = GetGameTimer() + LAUNCH_TIMEOUT
            while not isRunning() and GetGameTimer() < deadline do Wait(50) end
            while isRunning() do Wait(50) end
        end
        clearOpenDirect()
        setOpen(false)
    end)
    return true
end)

CreateThread(function()
    local msg = string.blob(32) -- the native writes the event (UI_SCRIPT_EVENT, four 8-byte fields) into this buffer
    while true do
        while UiIsPending(CHANNEL) do
            -- EVENTS_UI_PEEK_MESSAGE through InvokeNative: the generated wrapper takes the buffer as an int pointer
            local read = Citizen.InvokeNative(0x90237103F27F7937, CHANNEL, msg)
            if read == true or read == 1 then
                onEvent(logEvent(msg))
            else
                log('UI event SCRIPT_HELP pending but could not be read')
            end
            UiPopMessage(CHANNEL)
        end
        Wait(isMenuOpen() and 0 or 100)
    end
end)

-- exports

local function changed()
    reindex()
    built = {}
    if shown then show(shown, shownId, true) end
end

local function getPage(id, level)
    if type(id) ~= 'string' or id == '' then error('page id must be a non-empty string', level + 1) end
    local page = byId[id]
    if not page then error(('unknown help page %s'):format(id), level + 1) end
    return page
end

local function checkPage(page, level)
    if type(page) ~= 'table' then error('page must be a table', level + 1) end
    if page.spacer then return end -- a spacer tile has no id
    if type(page.id) ~= 'string' or page.id == '' then error('page.id must be a non-empty string', level + 1) end
end

exports('SetHelp', function(t)
    if type(t) ~= 'table' then error('the help tree must be a table', 2) end
    setTree(t)
    changed()
end)
exports('GetHelp', function() return copy(tree) end)
exports('ResetHelp', function()
    setTree(HelpData)
    changed()
end)

exports('AddPage', function(page, parentId, position)
    checkPage(page, 2)
    if page.id and byId[page.id] then error(('help page %s already exists'):format(page.id), 2) end
    local list
    if parentId then
        local parent = getPage(parentId, 2)
        parent.subcategories = parent.subcategories or {}
        list = parent.subcategories
    else
        list = tree.tiles
    end
    table.insert(list, math.max(1, math.min(tonumber(position) or (#list + 1), #list + 1)), copy(page))
    changed()
end)

exports('SetPage', function(id, page)
    local old = getPage(id, 2)
    if type(page) ~= 'table' then error('page must be a table', 2) end
    page = copy(page)
    page.id = id
    local list = where[id].list
    for i, p in ipairs(list) do
        if p == old then
            list[i] = page
            break
        end
    end
    changed()
end)

exports('UpdatePage', function(id, fields)
    local page = getPage(id, 2)
    if type(fields) ~= 'table' then error('fields must be a table', 2) end
    for k, v in pairs(fields) do
        if k ~= 'id' then page[k] = copy(v) end
    end
    changed()
end)

exports('RemovePage', function(id)
    local page = getPage(id, 2)
    local list = where[id].list
    for i, p in ipairs(list) do
        if p == page then
            table.remove(list, i)
            break
        end
    end
    changed()
end)

exports('GetPage', function(id) return copy(byId[id]) end)
exports('GetPages', function()
    local t = {}
    for id in pairs(byId) do
        t[#t + 1] = id
    end
    table.sort(t)
    return t
end)

exports('AddArticle', function(id, column, article, position)
    local page = getPage(id, 2)
    column = tonumber(column) or 1
    if column < 1 or column > 3 then error('column must be 1, 2 or 3', 2) end
    page.articles = page.articles or {}
    for i = 1, 3 do
        page.articles[i] = page.articles[i] or {}
    end
    local list = page.articles[column]
    table.insert(list, math.max(1, math.min(tonumber(position) or (#list + 1), #list + 1)), copy(article))
    changed()
end)

exports('SetDirectPage', function(id) directPage = id end)
exports('GetCurrent', function() return { page = shown, id = shownId } end)
exports('Refresh', changed)

-- misc

AddEventHandler('onResourceStop', function(name)
    if name ~= RESOURCE then return end
    if ds and IsEntryValid(ds.root) then RemoveEntry(ds.root) end
end)

CreateThread(function()
    Wait(0)
    if init() then show('index', nil) end
    shown = nil
end)
