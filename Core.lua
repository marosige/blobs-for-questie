-- Blobs for Questie
-- Declutters Questie's map. It only decides what Questie's own icons do: the icons, their tooltips
-- and their look all stay Questie's. Questie's files are never modified; the minimap only if asked (see Minimap).
--   * Zone map: far away quest objectives are replaced by soft blobs that follow their spawn points.
--     Near the player and near the mouse cursor the plain Questie icons show instead.
--   * Continent / world map: one small blob per zone, no icons.
--   * Available quests, quests started by a drop and icons of neighbouring zones / dungeon interiors
--     can be hidden as well. Turn-in (?) icons are never touched.
local ADDON_NAME, ns = ...

local QQ = {}
ns.QQ = QQ
_G.BlobsForQuestie = QQ
local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
QQ.version = (getMeta and getMeta(ADDON_NAME, "Version")) or "?"   -- from the .toc

local floor, ceil, max, min, sqrt = math.floor, math.ceil, math.max, math.min, math.sqrt
local format = string.format
local pairs, ipairs, type, tostring, tonumber = pairs, ipairs, type, tostring, tonumber


local DEFAULTS = {
    enabled = true,
    showPanel = true,      -- the map buttons
    questTab = true,       -- our tab beside the quest log
    revealAll = false,     -- show the objectives' plain Questie icons everywhere (the near settings do not matter for them then)
    showNearPlayer = true, -- show the plain Questie icons near the character (the blob stays under them)
    objPlayer = 10,        -- % of the map width around the character
    showNearMouse = true,  -- ... and around the mouse cursor on the map
    objMouse = 10,         -- % of the map width around the mouse cursor
    hoverShow = true,      -- pointing at an icon: that objective shows its icons in every blob
    shiftFocus = true,     -- Shift while pointing (icon on the map, quest in the log): only that objective / quest shows
    shiftClick = true,     -- Shift + click on an objective / turn-in icon opens that quest's details in the quest log
    logDetails = true,     -- a quest's details open in the quest log: only that quest shows on the map
    panelCollapsed = false, -- the map buttons are folded to the arrow and the addon switch
    hideFarAvail = false,  -- available quests show only near the character or the mouse, as objectives do; off = always shown
    blobAlpha = 0.30,      -- strength of the blobs
    hideItemStarts = false, -- hide the available quests that start from an item dropped by a monster or object
    hidePvPQuests = false, -- hide the available PvP quests
    hideRepeatable = false, -- hide the available repeatable quests
    hideDungeonAvail = false, -- hide the available dungeon and raid quests
    hideSpecialAvail = false, -- hide the available "side errands, donations [60]" (see isSpecialQuest)
    colorAvail = true,     -- the ! and ? get an outline in the quest-title colour of their difficulty (see Markers)
    markForever = true,    -- a small infinity badge on the ! and ? of quests that are new in WoW Classic Forever
    blobsWorld = true,     -- blobs on the continent / world maps
    minimapBlobs = false,  -- the same rules (and blobs) on the minimap
    groupMode = "all",     -- "quest" (one blob per quest objective; the name is kept for saved settings), "all" (one unified blob) or "color" (one unified blob per color)
    colorMode = "level",   -- blob colour: "single" (one colour), "level" (heat map of the quest levels) or "kind" (kill / loot / other)
    lootByDrop = true,     -- "kind" colours: loot changes to its low-rate color where the drop rate is low
    colorAll = { 0.10, 0.28, 0.70 },   -- the "single" colour (dark blue, like the game's own quest blobs)
    -- the "kind" colours. Loot by drop rate like a traffic light: loot = good (80% and up, green), lootMid (55-80%,
    -- yellow), lootMidLow (40-55%, orange), lootLow = poor (under 40%, red); kill blue and other white, never read as a rate
    -- party = quests only a party member has (the party chat colour, in every colour mode, fainter)
    colors = { kill = { 0.15, 0.55, 0.95 }, loot = { 0.20, 0.75, 0.25 }, lootMid = { 0.98, 0.84, 0.12 }, lootMidLow = { 0.97, 0.50, 0.08 },
        lootLow = { 0.86, 0.14, 0.14 }, other = { 0.95, 0.95, 0.95 }, party = { 0.667, 0.667, 1.00 } },
    hideDungeonQuests = true,    -- hide quest icons drawn at dungeon entrances for things inside the dungeon
    hideOtherZones = true, -- zone map: hide the Questie icons of neighbouring zones
}

local S = { continent = false }

local OBJECTIVE_TYPES = { monster = true, object = true, item = true, event = true }

local function say(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff55ccffBlobs for Questie|r: " .. tostring(msg))
end

local lastError
local function reportError(err)
    err = tostring(err)
    if err ~= lastError then
        lastError = err
        say("error: " .. err)
    end
end

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function copyColors(src)
    local t = {}
    for k, c in pairs(src) do t[k] = { c[1], c[2], c[3] } end
    return t
end
local function copyDefault(k, v)
    if k == "colors" then return copyColors(v) end
    if k == "colorAll" then return { v[1], v[2], v[3] } end
    return v
end

local function isColor(c)
    return type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number"
end

-- Missing or broken values (hand-edited file, older version) fall back to the defaults.
local function initDB()
    BlobsForQuestieDB = type(BlobsForQuestieDB) == "table" and BlobsForQuestieDB or {}
    ns.DB = BlobsForQuestieDB
    local oldMerge = ns.DB.mergeBlobs   -- before the three grouping modes: merged or not
    for k in pairs(ns.DB) do
        if DEFAULTS[k] == nil and k ~= "minimap" then ns.DB[k] = nil end
    end
    for k, v in pairs(DEFAULTS) do
        if type(ns.DB[k]) ~= type(v) then ns.DB[k] = copyDefault(k, v) end
    end
    if ns.DB.colorMode ~= "single" and ns.DB.colorMode ~= "level" and ns.DB.colorMode ~= "kind" then ns.DB.colorMode = DEFAULTS.colorMode end
    -- earlier default kind colours (never changed by the player) move to the current ones
    local OLD = {
        kill = { { 0.60, 0.32, 0.95 }, { 0.80, 0.22, 0.22 }, { 0.62, 0.30, 0.92 } },                          -- last: purple until 1.0.1
        loot = { { 0.28, 0.52, 1.00 }, { 0.20, 0.45, 0.92 }, { 0.10, 0.62, 0.98 }, { 0.98, 0.84, 0.12 } },   -- last: yellow until 1.0.1
        lootMid = { { 0.98, 0.52, 0.10 } },                                                                  -- orange until 1.0.1
        lootLow = { { 0.60, 0.15, 0.85 } },
        other = { { 0.25, 0.80, 0.65 }, { 0.22, 0.68, 0.32 }, { 0.15, 0.55, 0.95 } },                       -- green until 1.0.1, then blue
        party = { { 0.70, 0.45, 1.00 } },                                                                    -- violet in a 1.2.3 test build
    }
    for k, list in pairs(OLD) do
        local c = ns.DB.colors[k]
        for _, o in ipairs(list) do
            if isColor(c) and math.abs(c[1] - o[1]) < 0.01 and math.abs(c[2] - o[2]) < 0.01 and math.abs(c[3] - o[3]) < 0.01 then ns.DB.colors[k] = nil end
        end
    end
    for k, c in pairs(DEFAULTS.colors) do
        if not isColor(ns.DB.colors[k]) then ns.DB.colors[k] = { c[1], c[2], c[3] } end
    end
    if ns.DB.groupMode ~= "quest" and ns.DB.groupMode ~= "all" and ns.DB.groupMode ~= "color" then
        ns.DB.groupMode = (oldMerge == false) and "quest" or "all"
    end
    if not isColor(ns.DB.colorAll) then ns.DB.colorAll = copyDefault("colorAll", DEFAULTS.colorAll) end
    ns.DB.objPlayer = min(max(floor(ns.DB.objPlayer), 1), 40)
    ns.DB.objMouse = min(max(floor(ns.DB.objMouse), 1), 40)
    ns.DB.blobAlpha = min(max(ns.DB.blobAlpha, 0.1), 0.8)
    if type(ns.DB.minimap) ~= "table" then ns.DB.minimap = { hide = false, minimapPos = 215 } end
end

-- 1 = kill, 2 = loot, 3 = everything else
local function classOf(icon)
    if Questie and icon == Questie.ICON_TYPE_SLAY then return 1 end
    if Questie and icon == Questie.ICON_TYPE_LOOT then return 2 end
    return 3
end

local function kindIcon(kind)
    if not Questie then return nil end
    if kind == 1 then return Questie.ICON_TYPE_SLAY end
    if kind == 2 then return Questie.ICON_TYPE_LOOT end
    if kind == 4 then return Questie.ICON_TYPE_AVAILABLE end
    return Questie.ICON_TYPE_INTERACT or Questie.ICON_TYPE_EVENT
end

local function objKey(d)
    return tostring(d.Id) .. ":" .. tostring(d.ObjectiveIndex)
end

-- an objective of a quest only a party member has (Questie draws those too, at half strength). A quest you have too
-- (Questie adds the objectives you finished and a party member still needs) keeps your own colours.
local function isParty(d)
    if not (type(d) == "table" and type(d.ObjectiveData) == "table" and d.ObjectiveData.IsPartyObjective) then return false end
    if type(d.Id) == "number" and C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(d.Id) then return false end
    return true
end

local function yardsPerFrac(map)
    QQ._ypf = QQ._ypf or {}
    local v = QQ._ypf[map]
    if v == nil then
        v = false
        if ns.HBD and ns.HBD.GetWorldCoordinatesFromZone then
            local x1, y1 = ns.HBD:GetWorldCoordinatesFromZone(0.4, 0.5, map)
            local x2, y2 = ns.HBD:GetWorldCoordinatesFromZone(0.6, 0.5, map)
            if type(x1) == "number" and type(x2) == "number" then
                local d = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 0.2
                if d > 0 then v = d end
            end
        end
        if not v and ns.HBD and ns.HBD.GetZoneDistance then
            local d = ns.HBD:GetZoneDistance(map, 0.4, 0.5, map, 0.6, 0.5)
            if type(d) == "number" and d > 0 then v = d / 0.2 end
        end
        QQ._ypf[map] = v
    end
    return v or nil
end

-- distances are % of the map width; yards only for the distance from the character
local function mapYards(pct)
    return pct / 100 * (S.ypf or 3000)
end

local function updateState()
    S.pmap, S.px, S.py, S.pwx, S.pwy, S.pinst = nil, nil, nil, nil, nil, nil
    local x, y, m = ns.HBD:GetPlayerZonePosition()
    if x and y and m then S.px, S.py, S.pmap = x, y, m end
    if ns.HBD.GetPlayerWorldPosition then
        local wx, wy, inst = ns.HBD:GetPlayerWorldPosition()
        if type(wx) == "number" and type(wy) == "number" then S.pwx, S.pwy, S.pinst = wx, wy, inst end
    end
    S.viewMap = nil
    S.continent = false
    S.ypf = nil
    if WorldMapFrame and WorldMapFrame.GetMapID then
        local id = WorldMapFrame:GetMapID()
        S.viewMap = id
        if id then
            S.ypf = yardsPerFrac(id)
            local info = C_Map.GetMapInfo(id)
            if info and info.mapType and info.mapType <= 2 then S.continent = true end   -- cosmic, world, continent
        end
    end
end

-- yards from a world position to the nearest part of an objective mob's patrol route (nil = no route here).
-- Icons of one mob share the route table, so the answer for the last position is remembered per table.
local routeCache = setmetatable({}, { __mode = "k" })
local function routeYards(f, px, py, pinst)
    local d = f.data
    local paths = d and d.Type ~= "available" and d.waypointPaths
    if type(paths) ~= "table" or not px then return nil end
    local c = routeCache[paths]
    if c and c.px == px and c.py == py and c.inst == pinst then return c.d end
    local best
    for _, path in ipairs(paths) do
        local pts = type(path) == "table" and path.world
        if type(pts) == "table" and path.instanceId == pinst then
            for i = 1, #pts - 1 do
                local a, b = pts[i], pts[i + 1]
                local vx, vy = b.x - a.x, b.y - a.y
                local len = vx * vx + vy * vy
                local t = len > 0 and ((px - a.x) * vx + (py - a.y) * vy) / len or 0
                if t < 0 then t = 0 elseif t > 1 then t = 1 end
                local dx, dy = a.x + vx * t - px, a.y + vy * t - py
                local q = dx * dx + dy * dy
                if not best or q < best then best = q end
            end
        end
    end
    best = best and sqrt(best) or nil
    if not c then c = {}; routeCache[paths] = c end   -- reused: the minimap asks every tick
    c.px, c.py, c.inst, c.d = px, py, pinst, best
    return best
end

-- yards from the player; icon positions never change, so their world position is worked out once
local function spotYards(f)
    if not S.pmap or not f.UiMapID or not f.x or not f.y then return nil end
    if S.pwx and ns.HBD.GetWorldCoordinatesFromZone then
        -- Questie recycles icon frames: forget the cached position when the frame got a new place
        if f._qqwx ~= nil and (f._qqpx ~= f.x or f._qqpy ~= f.y or f._qqpm ~= f.UiMapID) then f._qqwx = nil end
        local wx = f._qqwx
        if wx == nil then
            f._qqpx, f._qqpy, f._qqpm = f.x, f.y, f.UiMapID
            local a, b, inst = ns.HBD:GetWorldCoordinatesFromZone(f.x / 100, f.y / 100, f.UiMapID)
            if type(a) == "number" and type(b) == "number" then
                f._qqwx, f._qqwy, f._qqinst = a, b, inst
            else
                f._qqwx = false
            end
            wx = f._qqwx
        end
        if wx == false or f._qqinst ~= S.pinst then return nil end
        local dx, dy = wx - S.pwx, f._qqwy - S.pwy
        return sqrt(dx * dx + dy * dy)
    end
    return ns.HBD:GetZoneDistance(S.pmap, S.px, S.py, f.UiMapID, f.x / 100, f.y / 100)
end

-- how near the player is to an icon: to its spot, or to any part of its patrol route
local function distYards(f)
    local spot = spotYards(f)
    local route = routeYards(f, S.pwx, S.pwy, S.pinst)
    if route and (not spot or route < spot) then return route end
    return spot
end

---------------------------------------------------------------------------
-- Showing / hiding Questie's icons
---------------------------------------------------------------------------

-- yards around the character inside which the plain icons show (-1 = never)
local function playerYards()
    if not ns.DB.showNearPlayer then return -1 end
    return mapYards(ns.DB.objPlayer)
end

-- Available quests follow the objective rules: hidden unless near the player or the mouse.
-- dungeon and raid quests (Questie's own quest tags), remembered per quest
local instanceQuest = {}
local function isInstanceQuest(id)
    if type(id) ~= "number" then return false end
    local v = instanceQuest[id]
    if v == nil then
        v = false
        local ok, QDB = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
        if ok and QDB and QDB.IsDungeonQuest then
            local ok2, a = pcall(QDB.IsDungeonQuest, id)
            local ok3, b = pcall(QDB.IsRaidQuest or function() return false end, id)
            v = (ok2 and a) or (ok3 and b) or false
        end
        instanceQuest[id] = v
    end
    return v
end

-- "Side errands, donations [60]": marked level 60, yet open from level 40 or lower: cloth donations, work orders, holiday and
-- other side errands. They are no real level 60 content, and no quests of the character's level either.
local function isSpecialQuest(q)
    local lv, req = q and q.level, q and q.requiredLevel
    return type(lv) == "number" and type(req) == "number" and lv >= 60 and req <= 40
end

local function availForced(d)
    if not d or d.Type ~= "available" then return false end
    if ns.DB.hideItemStarts and (d.StarterType == "itemFromMonster" or d.StarterType == "itemFromObject") then return true end
    if ns.DB.hidePvPQuests and d.Icon == (Questie and Questie.ICON_TYPE_PVPQUEST or 15) then return true end
    if ns.DB.hideRepeatable and d.QuestData and d.QuestData.IsRepeatable then return true end
    if ns.DB.hideDungeonAvail and isInstanceQuest(d.Id) then return true end
    if ns.DB.hideSpecialAvail and isSpecialQuest(d.QuestData) then return true end
    return false
end

-- Quest difficulty colours: the game's own (the colour of a quest title), with the same level steps.
local function greenRange()
    local gr
    if GetQuestGreenRange then gr = GetQuestGreenRange()
    elseif C_QuestLog and C_QuestLog.GetTrivialRange then gr = C_QuestLog.GetTrivialRange() end
    return type(gr) == "number" and gr > 0 and gr or 8
end
local QCOL_FALLBACK = {
    impossible = { 1.00, 0.10, 0.10 }, verydifficult = { 1.00, 0.50, 0.25 }, difficult = { 1.00, 1.00, 0.00 },
    standard = { 0.25, 0.75, 0.25 }, trivial = { 0.50, 0.50, 0.50 },
}
local qcol = {}
local function questKey(diff)   -- diff = quest level - player level
    if diff >= 5 then return "impossible"
    elseif diff >= 3 then return "verydifficult"
    elseif diff >= -2 then return "difficult"
    elseif -diff <= greenRange() then return "standard" end
    return "trivial"
end
local function keyColor(key)   -- the colour of a difficulty key ("trivial" .. "impossible")
    local c = qcol[key]
    if not c then
        local t = QuestDifficultyColors and QuestDifficultyColors[key]
        c = (type(t) == "table" and type(t.r) == "number") and { t.r, t.g, t.b } or QCOL_FALLBACK[key] or QCOL_FALLBACK.difficult
        qcol[key] = c
    end
    return c
end
local function questColor(diff) return keyColor(questKey(diff)) end
local function levelBand(d, plevel)   -- the difficulty key of a quest icon (nil = level unknown)
    local q = d.QuestData
    local lv = q and q.level
    if type(lv) ~= "number" then return nil end
    if lv <= 0 then return "difficult" end   -- scaling quests
    return questKey(lv - plevel)
end

local function availHide(f)
    if availForced(f.data) then return true end
    if not ns.DB.hideFarAvail then return false end
    if S.continent then return true end
    if f._qqHide ~= nil then return f._qqHide end   -- the scan decided (blob membership)
    if f._qqCur then return false end               -- the mouse cursor is close to it
    if not S.pmap then return false end
    local dist = distYards(f)
    return dist == nil or dist > playerYards()
end

-- Icons of things inside a dungeon are drawn by Questie at the dungeon's entrance on the outdoor map.
-- Anything sitting exactly on an entrance is such an icon; a quest giver standing outside is not.
local entrances
local function entranceTable()
    if entrances then return entrances end
    local zdb = QuestieLoader and QuestieLoader:ImportModule("ZoneDB")
    if not (zdb and zdb.GetDungeons and zdb.GetUiMapIdByAreaId) then return {} end
    local ok, dungeons = pcall(zdb.GetDungeons, zdb)
    if not ok or type(dungeons) ~= "table" then return {} end   -- Questie's zone data is not loaded yet: ask again later
    local t = {}
    for _, d in pairs(dungeons) do
        local locs = type(d) == "table" and d[4]
        if type(locs) == "table" then
            for _, loc in ipairs(locs) do
                local okm, map = pcall(zdb.GetUiMapIdByAreaId, zdb, loc[1])
                if okm and map and loc[2] and loc[3] then
                    local l = t[map]
                    if not l then l = {}; t[map] = l end
                    l[#l + 1] = { loc[2], loc[3] }
                end
            end
        end
    end
    entrances = t
    return entrances
end

local function dungeonHide(f)
    if not ns.DB.hideDungeonQuests then return false end
    local d = f.data
    if not d or d.Type == "manual" or not f.UiMapID or not f.x or not f.y then return false end
    local l = entranceTable()[f.UiMapID]
    if not l then return false end
    for _, e in ipairs(l) do
        if math.abs(e[1] - f.x) < 0.15 and math.abs(e[2] - f.y) < 0.15 then return true end
    end
    return false
end

-- While something is in focus, the quest givers (available) and turn-in icons hide too; only the focused
-- quest's own turn-in stays. Returns nil when nothing is focused.
local function focusHide(f)
    local d = f.data
    if not d or not (QQ.focusQuest or QQ.focusKey) then return nil end
    if d.Type == "manual" then return true end   -- Questie's town icons step aside as well
    if d.Type ~= "available" and d.Type ~= "complete" then return nil end
    if QQ.focusQuest then return d.Id ~= QQ.focusQuest end
    return true
end

-- Cities lie beside their zone in Blizzard's map tree, so they are listed by hand: city map -> the zone map where
-- its icons stay visible. Every other map is a neighbouring zone.
local CITY_IN = {
    [1453] = 1429,   -- Stormwind City     in Elwynn Forest
    [1455] = 1426,   -- Ironforge          in Dun Morogh
    [1457] = 1438,   -- Darnassus          in Teldrassil
    [1454] = 1411,   -- Orgrimmar          in Durotar
    [1456] = 1412,   -- Thunder Bluff      in Mulgore
    [1458] = 1420,   -- Undercity          in Tirisfal Glades
    [1954] = 1941,   -- Silvermoon City    in Eversong Woods
    [1947] = 1943,   -- The Exodar         in Azuremyst Isle
}
ns.CITY_IN = CITY_IN
function ns.insideView(f)
    local v = S.viewMap
    local map = f and f.UiMapID
    if not map or not v then return false end
    return map == v or CITY_IN[map] == v
end

-- what the hooks use between two scans
-- Questie's "Show on map" (tracker, Journey) pulses a quest's icons for a moment and hides all the others meanwhile.
-- The pulsed icons stand in a blob as often as not, hidden by us: they show until the pulse is over.
local FLASH_SECONDS = 2   -- Questie pulses twice, about 1.6 s in all
local flashUntil = setmetatable({}, { __mode = "k" })
local function flashing(f)
    local t = flashUntil[f]
    if not t then return false end
    if (GetTime and GetTime() or 0) < t then return true end
    flashUntil[f] = nil
    return false
end

local function wantHide(f)
    local d = f.data
    if not d then return false end
    if flashing(f) then return false end
    if not f.miniMapIcon and focusHide(f) then return true end
    if ns.DB.hideOtherZones and not S.continent and S.viewMap and not ns.insideView(f) then return true end
    if dungeonHide(f) then return true end
    if d.Type == "available" then return availHide(f) end
    if OBJECTIVE_TYPES[d.Type] then
        if f._qqHide ~= nil then return f._qqHide end
        if S.continent then return true end
        if ns.DB.revealAll then return false end   -- "Show quest objectives: Everywhere", as the scan decides
        local dist = distYards(f)
        return dist == nil or dist > playerYards()
    end
    return false
end

-- Questie's own opinion (finished objective, unexplored area...): not ours to override.
-- (f.hidden alone says nothing: Questie also hides icons because OUR ShouldBeHidden said so.)
-- The original ShouldBeHidden does several database lookups, so the answer is cached per frame;
-- scans ask for a fresh one, the hover queue reuses it.
local function questieHides(f, fresh)
    local d = f.data
    if not d then return true end   -- no icon on the frame (Questie's pool gives one its data when it is drawn): not ours
    if d.Type == "manual" then
        -- town icons follow only Questie's map switches; Questie never asks ShouldBeHidden for them
        local p = Questie and Questie.db and Questie.db.profile
        return p and (p.enabled == false or p.enableMapIcons == false) or false
    end
    if fresh or f._qqQH == nil then
        f._qqQH = (f._qqOrig and f:_qqOrig() and true or false)
    end
    return f._qqQH
end

local function isHidden(f)
    return f.hidden or f._qqAlpha ~= nil
end

-- Icons are hidden with alpha 0 and no mouse: instant, and Questie's own state is not touched.
-- Icons that carry waypoint paths still use Questie's FakeHide so their path lines go away too.
local function applyHide(f, hide, fresh)
    if hide and flashing(f) then return end
    if questieHides(f, fresh) then return end
    local paths = f.data and f.data.waypointPaths
    local viaQuestie = paths and paths[1]
    if hide then
        if viaQuestie then
            if not f.hidden then f:FakeHide() end
        elseif f._qqAlpha == nil and not f.hidden then
            local a = f:GetAlpha()
            f._qqAlpha = type(a) == "number" and a or 1
            f:SetAlpha(0)
            f:EnableMouse(false)
        end
        f._qqHid = true
    else
        if f.hidden then f:FakeShow() end
        if f._qqAlpha ~= nil then
            f:SetAlpha(f._qqAlpha)
            f:EnableMouse(true)
            f._qqAlpha = nil
        end
        f._qqHid = nil
    end
end

-- Before Questie's MapIconFlash picks the icons to pulse: those hidden by us show until the pulse is over, a scan
-- afterwards hides them again. Before, not after: Questie pulses only icons it sees shown, and the ones with a patrol
-- route we hide with its own FakeHide.
local function flashShow(frames)
    if type(frames) ~= "table" or not (ns.DB and ns.DB.enabled) then return end
    local t = (GetTime and GetTime() or 0) + FLASH_SECONDS
    local any = false
    for _, f in pairs(frames) do
        if type(f) == "table" and f.data and not f.miniMapIcon and (f._qqAlpha ~= nil or (f.hidden and f._qqHid))
            and not questieHides(f, true) then
            flashUntil[f] = t
            applyHide(f, false)
            any = true
        end
    end
    if any and C_Timer and C_Timer.After then
        C_Timer.After(FLASH_SECONDS + 0.1, function() if ns.safeScan then ns.safeScan() end end)
    end
end

-- Quest details next to the map, the map staying on the one being looked at.
-- The game moves the map to the quest's own map when it fills the details, fills them again on every quest log
-- update, and closes them when the map is another one. Moving the map back each time never ends. Instead the filled
-- panel is told it names no quest: then the game neither fills it again nor closes it, and the map is moved back
-- once. Its buttons need the quest, so it is named again while the mouse is on one of them.
local held = {}   -- quest, map: the details held on a map

-- one move back to the held map, with no quest named while the game reacts to it
local function detach(df)
    df.questID, df.questMapID = nil, nil
    local ok, err = pcall(WorldMapFrame.SetMapID, WorldMapFrame, held.map)
    if not ok then reportError("keeping the map: " .. tostring(err)) end
    df.returnMapID = held.map   -- Back stays here too
end

local function onButton(df)
    local list = GetMouseFoci and GetMouseFoci()
    local focus = type(list) == "table" and list[1] or (GetMouseFocus and GetMouseFocus()) or nil
    if not (focus and focus.IsObjectType and focus:IsObjectType("Button")) then return false end
    for _ = 1, 8 do
        if focus == df then return true end
        focus = focus.GetParent and focus:GetParent() or nil
        if not focus then break end
    end
    return false
end

local holder
local function hold(df, quest, map)
    if not holder then
        holder = CreateFrame("Frame", nil, df)   -- runs only while the details are shown
        holder:SetScript("OnHide", function() held.quest = nil end)
        holder:SetScript("OnUpdate", function()
            if not held.quest then return end
            if df.questID and df.questID ~= held.quest then held.quest = nil return end   -- another quest
            if df.questMapID then detach(df) end   -- the game filled the panel again (a click on a button)
            df.questID = onButton(df) and held.quest or nil
        end)
    end
    held.quest, held.map = quest, map
    detach(df)
end

local function openDetails(questId, map)
    if not QuestMapFrame_OpenToQuestDetails then return end
    held.quest = nil
    QQ.detailsFromClick = questId   -- the turn-in move (see Layer) is for details opened in the log itself
    local ok, err = pcall(QuestMapFrame_OpenToQuestDetails, questId)
    if not ok then reportError("opening the quest details: " .. tostring(err)) return end
    local df = QuestMapFrame and QuestMapFrame.DetailsFrame
    if df and map and WorldMapFrame:GetMapID() ~= map then hold(df, questId, map) end
end

-- Questie draws a coloured glow behind objective icons. On a blob it is one background too many: the blob is enough.
-- Questie shows the glow again on every redraw, so its Show is hooked. That goes for the white glow of a quest pointed
-- at in the quest log or the tracker as well (Questie's SetHoverHighlight): blob and glow together were far too
-- strong. Questie's larger icon for that quest stays, so its icons still stand out.
local noGlow = {}   -- icons whose glow we took away
local function setGlow(f, off)
    local g = f.glowTexture
    if type(g) ~= "table" then return end
    if off then
        if not f._qqGlowHook then
            f._qqGlowHook = true
            hooksecurefunc(g, "Show", function(self)
                if noGlow[f] then self:Hide() end
            end)
        end
        noGlow[f] = true
        g:Hide()
    elseif noGlow[f] then
        noGlow[f] = nil
        if f.data and f.BaseOnShow then f:BaseOnShow() end   -- Questie decides again whether it glows
    end
end

local function restoreMiniGlow()
    for f in pairs(noGlow) do
        if f.miniMapIcon then setGlow(f, false) end
    end
end

-- Questie recycles its icon frames: Unload hands a frame back to its pool, and the pool gives the next icon
-- drawn on it a new OnShow script and its alpha back. What we kept on the frame belonged to the old icon.
local forgetHooks = {}   -- other files forget what they keep per frame here (the minimap)
local function forgetFrame(f)
    noGlow[f] = nil
    if f._qqAlpha ~= nil then f:SetAlpha(f._qqAlpha); f:EnableMouse(true) end
    f._qqAlpha, f._qqHid, f._qqHide, f._qqQH, f._qqCur, f._qqwx, f._qqtv = nil, nil, nil, nil, nil, nil, nil
    f._qqQueued = nil   -- a hide still waiting in the queue (see Layer) was for the old icon
    -- Unload keeps the frame's data until the frame is drawn again: blob items tell the icon by this count instead
    f._qqGen = (f._qqGen or 0) + 1
    flashUntil[f] = nil
    f._qqShowHook = nil   -- Unload cleared the OnShow script, and our hook with it
    for _, fn in ipairs(forgetHooks) do fn(f) end
    QQ.unloads = (QQ.unloads or 0) + 1   -- the map ticker rescans once Questie has redrawn icons
end

local function hookUnload(f)
    if f._qqUnloadHook or type(f.Unload) ~= "function" then return end
    f._qqUnloadHook = true
    hooksecurefunc(f, "Unload", function(self)
        if not self._needsUnload then forgetFrame(self) end   -- _needsUnload: still in Questie's draw queue, unloaded later
    end)
end

-- If Questie / HereBeDragons shows an icon we want hidden, hide it again right away. Town icons too: Questie shows
-- them all again (an area explored, its icons switched on) without asking anyone, and the ones with a patrol route
-- are hidden with Questie's FakeHide (see applyHide), which that undoes.
local function hookShow(f)
    if f._qqShowHook then return end
    f._qqShowHook = true
    f:HookScript("OnShow", function(self)
        if self._qqAlpha ~= nil then self:SetAlpha(0) end
        if ns.DB and ns.DB.enabled and S.viewMap and not self.hidden and self._qqAlpha == nil and not self.miniMapIcon
            and self.FakeHide and self.data and wantHide(self) then
            applyHide(self, true)
        end
    end)
end

local function hookFrame(f)
    if not f._qqHooked then
        f._qqHooked = true
        f._qqOrig = f.ShouldBeHidden
        f.ShouldBeHidden = function(self)
            local qh = (self._qqOrig and self:_qqOrig()) and true or false
            if not self.miniMapIcon then
                -- Questie asks on its own as well (tracker focus, a quest hidden or shown again, an area explored) and
                -- hides or shows the icon by the answer. When its own opinion changed, the map ticker rescans: until
                -- then our last decision (made while Questie hid the icon) would stand.
                if self._qqQH ~= nil and self._qqQH ~= qh then QQ.questieFlips = (QQ.questieFlips or 0) + 1 end
                self._qqQH = qh
            end
            if qh then return true end
            if self.miniMapIcon then return false end   -- the minimap has rules of its own (see Minimap)
            if ns.DB and ns.DB.enabled and S.viewMap and wantHide(self) then
                self._qqHid = true   -- Questie hides it now because of us: a scan (or /blob off) may show it again
                return true
            end
            return false
        end
        hookUnload(f)
    end
    hookShow(f)
end

local function eachFrame(fn)
    for _, names in pairs(ns.QuestieMap.questIdFrames) do
        for _, name in pairs(names) do
            local f = _G[name]
            if f and f.data and not f.miniMapIcon and f.UiMapID and f.x and f.y and f.FakeHide and f.FakeShow then
                fn(f, f.data)
            end
        end
    end
end

-- Questie's town icons (flight masters, innkeepers, trainers...): manualFrames[type][npc or object id] = { frame names }
local function eachManual(fn)
    local mf = ns.QuestieMap and ns.QuestieMap.manualFrames
    if type(mf) ~= "table" then return end
    for _, byId in pairs(mf) do
        if type(byId) == "table" then
            for _, names in pairs(byId) do
                if type(names) == "table" then
                    for _, name in pairs(names) do
                        local f = _G[name]
                        if f then fn(f) end
                    end
                end
            end
        end
    end
end

-- Shift + click on an objective / turn-in icon: open that quest's details in the quest log.
-- The click is watched globally and the icon is found by where the mouse is, not by an OnClick on the icon: whatever
-- is drawn over the icon and takes the mouse does not swallow the click.
local function clickableObjective(f)
    local d = type(f) == "table" and f.data
    return type(d) == "table" and not f.miniMapIcon and type(d.Id) == "number" and d.QuestData ~= nil
        and d.Type ~= "available" and d.Type ~= "manual"
end

local function inside(frame, parent)
    for _ = 1, 20 do
        if type(frame) ~= "table" then return false end
        if frame == parent then return true end
        frame = frame.GetParent and frame:GetParent() or nil
    end
    return false
end

local function iconUnderMouse()
    local sc = WorldMapFrame and WorldMapFrame.ScrollContainer
    if not (sc and sc:IsMouseOver()) then return nil end
    local focus
    if GetMouseFoci then
        local list = GetMouseFoci()
        focus = type(list) == "table" and list[1] or nil
    elseif GetMouseFocus then
        focus = GetMouseFocus()
    end
    if focus and not inside(focus, sc) then return nil end   -- a window or a button over the map
    local d = type(focus) == "table" and focus.data
    -- Questie has a Shift + click of its own on these (hide the quest, remove the icon)
    if type(d) == "table" and (d.Type == "available" or d.Type == "manual") then return nil end
    if clickableObjective(focus) then return focus end
    local best, level
    eachFrame(function(f)
        if clickableObjective(f) and not isHidden(f) and f:IsVisible() and f:IsMouseOver() then
            local lv = f:GetFrameLevel() or 0
            if not best or lv > level then best, level = f, lv end
        end
    end)
    return best
end

local press = {}
local function onMouse(_, event, button)
    if button ~= "LeftButton" or not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
    local x, y = GetCursorPosition()
    if event == "GLOBAL_MOUSE_DOWN" then
        press.x, press.y, press.map = x, y, WorldMapFrame:GetMapID()
        return
    end
    local px, py, map = press.x, press.y, press.map
    press.x, press.y, press.map = nil, nil, nil
    if not (ns.DB and ns.DB.enabled and ns.DB.shiftClick and IsShiftKeyDown and IsShiftKeyDown()) then return end
    if not px or (x - px) ^ 2 + (y - py) ^ 2 > 64 then return end   -- the map was dragged
    if ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then return end   -- Questie links the quest there
    if InCombatLockdown and InCombatLockdown() then return end
    local f = iconUnderMouse()
    if not f then return end
    local d = f.data
    if C_QuestLog and C_QuestLog.IsOnQuest and not C_QuestLog.IsOnQuest(d.Id) then
        -- Questie also draws the objectives of party members: no details to open, so say why
        local name = d.QuestData.name or ("quest " .. d.Id)
        local party = isParty(d)
        say(name .. " is not in your quest log" .. (party and " (a party member's quest)." or "."))
        return
    end
    -- after the click is done with: opening the quest log can move the map under the mouse
    local id = d.Id
    C_Timer.After(0, function() openDetails(id, map) end)
end

local clicks = CreateFrame("Frame")
clicks:RegisterEvent("GLOBAL_MOUSE_DOWN")
clicks:RegisterEvent("GLOBAL_MOUSE_UP")
clicks:SetScript("OnEvent", function(...)
    local ok, err = pcall(onMouse, ...)
    if not ok then reportError("Shift + click: " .. tostring(err)) end
end)

local function restoreFrame(f)
    if ns.unmark then ns.unmark(f) end
    setGlow(f, false)
    if f._qqHid or f._qqHide ~= nil then
        f._qqHide = nil
        f._qqHid = nil
        if f.hidden and not questieHides(f, true) then f:FakeShow() end
        if f._qqAlpha ~= nil then f:SetAlpha(f._qqAlpha); f:EnableMouse(true); f._qqAlpha = nil end
    end
end

local function restoreAll()
    for _, names in pairs(ns.QuestieMap and ns.QuestieMap.questIdFrames or {}) do
        for _, name in pairs(names) do
            local f = _G[name]
            if f then restoreFrame(f) end
        end
    end
    eachManual(restoreFrame)
    QQ.blobs = nil
    if ns.heat then
        ns.heat._dsig = nil
        ns.heat:Hide()
    end
end


ns.DEFAULTS = DEFAULTS
ns.S = S
ns.OBJECTIVE_TYPES = OBJECTIVE_TYPES
ns.say = say
ns.reportError = reportError
ns.copyDefault = copyDefault
ns.initDB = initDB
ns.classOf = classOf
ns.kindIcon = kindIcon
ns.objKey = objKey
ns.isParty = isParty
ns.updateState = updateState
ns.distYards = distYards
ns.routeYards = routeYards
ns.playerYards = playerYards
ns.availForced = availForced
ns.greenRange = greenRange
ns.questKey = questKey
ns.questColor = questColor
ns.keyColor = keyColor
ns.levelBand = levelBand
ns.availHide = availHide
ns.dungeonHide = dungeonHide
ns.wantHide = wantHide
ns.questieHides = questieHides
ns.isHidden = isHidden
ns.applyHide = applyHide
ns.flashShow = flashShow
ns.hookFrame = hookFrame
ns.setGlow = setGlow
ns.restoreMiniGlow = restoreMiniGlow
ns.hookUnload = hookUnload
ns.hookShow = hookShow
ns.forgetHooks = forgetHooks
ns.eachFrame = eachFrame
ns.eachManual = eachManual
ns.restoreAll = restoreAll
