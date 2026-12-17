-- Glowey's Fishing: the waters. Kept out of Core.lua (near Lua 5.1's 200 locals in its main
-- function); reaches Core through ns.Parts, and Core calls in with one line each.
--   Log Catches (setting "logCatches", on by default): while Fishing Mode is on, each cast, catch and
--     lost bite is counted for the zone it was cast in and the Fishing skill band it was cast at, in
--     the account's saved variables (DaylightFishingDB.waters). Counts and item numbers only: no
--     names, GUIDs, realms, times or places finer than the zone, so the log can later be shared as
--     it is (the anonymous record of data-return/FINDINGS.md section 3 reads this shape):
--       waters = { v = 1, z = { [uiMap] = { [band] = { c = casts, k = catches, e = got away,
--                  h = not hooked, i = { [itemID] = count } } } } }
--     uiMap: the zone's map (the player's best map, or the zone map above it: C_Map.GetMapInfo's
--     parentMapID walk, as MapUtil.GetMapParentInfo does it, Blizzard_FrameXMLUtil MapUtil.lua:13).
--     band: (skill + bonus) rounded down to 25 (GetProfessionInfo's rank and rankModifier, Core.lua
--     FishingSkill). "Got away" is the game's ERR_FISH_ESCAPED only; ERR_FISH_NOT_HOOKED is kept
--     apart (which of the two a low skill causes is not known: never shown). At most 40 item
--     numbers a band (more items still count as catches). A log of another version is left as it
--     is and not written to. Cleared only by Clear Log (with a confirm).
--   Calls from Core.lua: Waters.Cast() as the line goes out (UNIT_SPELLCAST_CHANNEL_START, Fishing
--   Mode on), Waters.Took(items) for a fishing loot (counted once: Core's TakeCatch), and
--   Waters.Lost(escaped) for the game's got-away messages (UI_ERROR_MESSAGE / UI_INFO_MESSAGE).
-- Events and calls only: no timer, no OnUpdate.
local _, ns = ...
local P = ns.Parts
if not P then return end

local Waters = { VERSION = 1, ITEM_CAP = 40, BAND = 25 }
ns.Waters = Waters

-- Enum.UIMapType (MapConstantsDocumentation.lua): Continent 2, Zone 3; read as they're needed.
local function MapType(name, n)
	local E = Enum and Enum.UIMapType
	return E and E[name] or n
end

-- ---------------------------------------------------------------------------------------------
-- Where and at what skill
-- ---------------------------------------------------------------------------------------------

-- The map's details (C_Map.GetMapInfo: UiMapDetails mapID, name, mapType, parentMapID), or nil.
local function Info(map)
	if not (map and C_Map and C_Map.GetMapInfo) then return nil end
	local ok, info = pcall(C_Map.GetMapInfo, map)
	if ok and type(info) == "table" then return info end
	return nil
end
Waters.Info = Info

-- The first map of a type at or above a map (MapUtil.GetMapParentInfo's walk), or nil.
function Waters.Above(map, kind)
	local info, guard = Info(map), 0
	while info and guard < 12 do
		if info.mapType == kind then return info.mapID or map, info end
		guard = guard + 1
		if not info.parentMapID or info.parentMapID == 0 then break end
		map = info.parentMapID
		info = Info(map)
	end
	return nil
end

-- The zone the player is in: its zone map, else the player's best map itself; nil when the game has
-- no map here (an instance without one).
function Waters.Zone()
	local best = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	if not best then return nil end
	return Waters.Above(best, MapType("Zone", 3)) or best
end

-- The continent a zone map is on (else its parent map: Zephras Isle hangs from Azeroth).
function Waters.Continent(map)
	local c = Waters.Above(map, MapType("Continent", 2))
	if c then return c end
	local info = Info(map)
	return info and info.parentMapID or nil
end

-- The Fishing skill band now: (skill + bonus) rounded down to 25; nil when Fishing isn't learned.
function Waters.Band()
	local rank, _, mod = P.Skill()
	if type(rank) ~= "number" then return nil end
	return math.floor((rank + (tonumber(mod) or 0)) / Waters.BAND) * Waters.BAND
end

-- ---------------------------------------------------------------------------------------------
-- The log
-- ---------------------------------------------------------------------------------------------

-- The log, made when first written (write = true); nil when there's none yet, or it is of another
-- version (left as it is).
function Waters.Log(write)
	local db = P.DB()
	if type(db) ~= "table" then return nil end
	local w = db.waters
	if w == nil then
		if not write then return nil end
		w = { v = Waters.VERSION, z = {} }
		db.waters = w
	end
	if type(w) ~= "table" or w.v ~= Waters.VERSION then return nil end
	if type(w.z) ~= "table" then
		if not write then return nil end
		w.z = {}
	end
	return w
end

local function Bucket(zone, band)
	local w = Waters.Log(true)
	if not w then return nil end
	local z = w.z[zone]
	if type(z) ~= "table" then z = {} w.z[zone] = z end
	local b = z[band]
	if type(b) ~= "table" then b = { c = 0, k = 0, e = 0, h = 0, i = {} } z[band] = b end
	if type(b.i) ~= "table" then b.i = {} end
	return b
end

-- The cast now out: { zone, band } while it isn't settled (a catch or a lost bite), else nil.
local open

function Waters.On()
	return P.Get("logCatches") ~= false
end

-- The line went out (Fishing Mode on).
function Waters.Cast()
	open = nil
	if not (Waters.On() and P.Active()) then return end
	local zone, band = Waters.Zone(), Waters.Band()
	if not (zone and band) then return end
	local b = Bucket(zone, band)
	if not b then return end
	b.c = (b.c or 0) + 1
	open = { zone = zone, band = band }
end

-- A fishing loot (Core.lua TakeCatch, once a loot): its items { { id = itemID, count = n } }.
function Waters.Took(items)
	local cast = open
	open = nil
	if not (cast and Waters.On() and P.Active()) then return end
	local b = Bucket(cast.zone, cast.band)
	if not b then return end
	b.k = (b.k or 0) + 1
	local kinds = 0
	for _ in pairs(b.i) do kinds = kinds + 1 end
	for _, item in ipairs(type(items) == "table" and items or {}) do
		local id = tonumber(item.id)
		if id and id > 0 and id == math.floor(id) then
			if b.i[id] then
				b.i[id] = b.i[id] + (tonumber(item.count) or 1)
			elseif kinds < Waters.ITEM_CAP then
				b.i[id] = tonumber(item.count) or 1
				kinds = kinds + 1
			end
		end
	end
	if Waters.Logged then Waters.Logged() end
end

-- The game's got-away message for the cast out: escaped (ERR_FISH_ESCAPED) or not hooked.
function Waters.Lost(escaped)
	local cast = open
	open = nil
	if not (cast and Waters.On()) then return end
	local b = Bucket(cast.zone, cast.band)
	if not b then return end
	if escaped then b.e = (b.e or 0) + 1 else b.h = (b.h or 0) + 1 end
	if Waters.Logged then Waters.Logged() end
end

-- Clear Log (its options row, after the confirm).
function Waters.Clear()
	open = nil
	local db = P.DB()
	if type(db) ~= "table" then return end
	local w = db.waters
	if w ~= nil and not (type(w) == "table" and w.v == Waters.VERSION) then return end
	db.waters = { v = Waters.VERSION, z = {} }
	if Waters.Logged then Waters.Logged() end
end

-- A zone's logged counts at a band: { c, k, e, h, i } (a copy), or nil.
function Waters.LoggedAt(zone, band)
	local w = Waters.Log(false)
	local z = w and w.z[zone]
	local b = type(z) == "table" and z[band] or nil
	if type(b) ~= "table" then return nil end
	local items = {}
	for id, n in pairs(type(b.i) == "table" and b.i or {}) do items[id] = n end
	return { c = b.c or 0, k = b.k or 0, e = b.e or 0, h = b.h or 0, i = items }
end
