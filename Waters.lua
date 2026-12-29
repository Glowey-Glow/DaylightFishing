-- Glowey's Fishing: the waters. Kept out of Core.lua (near Lua 5.1's 200 locals in its main
-- function); reaches Core through ns.Parts, and Core calls in with one line each.
--   Log Catches (setting "logCatches", on by default): while Fishing Mode is on, each cast, catch and
--     lost bite is counted for the zone it was cast in and the Fishing skill band it was cast at, in
--     the account's saved variables (DaylightFishingDB.waters). Counts and item numbers only, no
--     names, GUIDs, realms or times. Nothing finer than the zone:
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

-- The zone the menu and the Fishing Guide show, and true for a sample: the player's, or in a tour the
-- sample's where the zone (or a place without a map) has too few catches for a share
-- (TourSample.lua). Only for showing: the log's zone is Zone's.
function Waters.Shown()
	local zone = Waters.Zone()
	local S = ns.Sample
	if S.on then
		local rec = zone and Waters.Here(zone)
		if not rec or rec.n < Waters.ENOUGH then return S.ZONE, true end
	end
	return zone, false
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

-- ---------------------------------------------------------------------------------------------
-- What is caught here: EG Link's recorded loot windows (Data/WatersData.lua, CC BY 4.0) or the
-- player's own log, whichever holds more catches for the zone; never the two mixed.
-- ---------------------------------------------------------------------------------------------

Waters.ENOUGH = 50   -- catches before any % is shown (owner, 2026-12-16)
Waters.RARE = 0.05   -- under this share an item folds into the Rare strip (the Fishing Guide)

local function Data() return type(ns.WatersData) == "table" and ns.WatersData or nil end
Waters.Data = Data

-- The zone's records: { from = "eg" or "log", n = catches, items = { { id, count }, ... } most first },
-- or nil when neither has any. The log's count is the item's quantity (a fish comes one a catch).
function Waters.Here(zone)
	local D = Data()
	local eg = D and D.zones and D.zones[zone]
	local w = Waters.Log(false)
	local z = w and w.z[zone]
	local k, counts = 0, {}
	if type(z) == "table" then
		for _, b in pairs(z) do
			if type(b) == "table" then
				k = k + (tonumber(b.k) or 0)
				for id, n in pairs(type(b.i) == "table" and b.i or {}) do counts[id] = (counts[id] or 0) + n end
			end
		end
	end
	if eg and (eg.n or 0) >= k then
		local items = {}
		for i, it in ipairs(eg.items or {}) do items[i] = { it[1], it[2] } end
		return { from = "eg", n = eg.n or 0, items = items }
	end
	if k > 0 then
		local items = {}
		for id, n in pairs(counts) do items[#items + 1] = { id, math.min(n, k) } end
		table.sort(items, function(a, b)
			if a[2] ~= b[2] then return a[2] > b[2] end
			return a[1] < b[1]
		end)
		return { from = "log", n = k, items = items }
	end
	return nil
end

-- An item's share as the strip and the guide show it: "24%".
function Waters.Percent(count, n)
	if not n or n <= 0 then return "" end
	return ("%d%%"):format(math.floor(count * 100 / n + 0.5))
end

-- The line under an item's tooltip: how many of the catches here held it.
function Waters.CountLine(rec, count)
	local L = ns.L
	if rec.from == "eg" then return L["%d of %d catches here. Pools included."]:format(count, rec.n) end
	return L["%d of %d logged catches here."]:format(count, rec.n)
end

-- ---------------------------------------------------------------------------------------------
-- The Here strip: the bottom row of the fishing menu, right of the catch count (the menu's size
-- never changes for it: it holds secure buttons). Text and textures only once made.
--   n >= 50:        [i] 24%  [i] 14%  [i] 14%  >
--   under 50:       [i] [i] [i]  >          (hover: Few Records)
--   none:           No Records  >
-- (1.14.1: the word "Here" lives in the hover's title only; the row stays short, clear of the
-- Weapon Swap label above it.)
-- ---------------------------------------------------------------------------------------------

local strip
local ICON, GAP = 14, 6

local function Api() return ns.API or (ns.DUI and ns.DUI.API) or (_G.DaylightUI and _G.DaylightUI.API) end

local function ItemTip(self)
	local L = ns.L
	if not self.id then return end
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:SetItemByID(self.id)
	local r, g, b = ns.Host.Color("TEXT")
	GameTooltip:AddLine(Waters.CountLine(self.rec, self.count), r, g, b, true)
	if self.rec.from == "log" then GameTooltip:AddLine(L["Logged"], ns.Host.Color("LABEL")) end
	if strip.sample then ns.Sample.Tip() end
	GameTooltip:Show()
end

local function StripTip(self)
	local L = ns.L
	if strip.sample then return ns.Host.Tip(self, L["Here"], L["Sample"], nil, "ANCHOR_TOP") end
	local rec, line = strip.rec
	if rec and rec.from == "eg" then
		line = L["%d catches recorded here. Pools included."]:format(rec.n)
	elseif rec then
		line = L["%d catches logged here."]:format(rec.n)
	elseif Waters.On() then
		line = L["No records here yet. Catches here are logged."]
	else
		line = L["No records here yet."]
	end
	if rec and rec.n < Waters.ENOUGH then line = { L["Few Records"], line } end
	-- (EG Link's records carry their credit: CC BY 4.0.)
	local text = line
	if rec and rec.from == "eg" then
		text = type(line) == "table" and { line[1], line[2] } or { line }
		text[#text + 1] = L["Data from Efficient Games, CC BY 4.0."]
	end
	ns.Host.Tip(self, L["Here"], text, Waters.StripHint and Waters.StripHint() or nil, "ANCHOR_TOP")
end

local function Build(menu)
	local API = Api()
	local PAD = P.PAD or 10
	strip = CreateFrame("Frame", nil, menu)
	strip:SetSize(40, ICON)
	strip:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -PAD, 9)
	strip:EnableMouse(true)
	strip:SetScript("OnEnter", StripTip)
	strip:SetScript("OnLeave", function() GameTooltip:Hide() end)
	strip.label = API.Text(strip, "tiny", "LEFT")
	strip.label:SetText(ns.L["Here"])
	ns.Host.Ink(strip.label, "LABEL")
	strip.note = API.Text(strip, "tiny", "LEFT")
	ns.Host.Ink(strip.note, "OFF")
	strip.icons = {}
	for i = 1, 3 do
		local b = CreateFrame("Button", nil, strip)
		b:SetSize(ICON, ICON)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints()
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.pct = API.Text(strip, "tiny", "LEFT")
		ns.Host.Ink(b.pct, "VALUE")
		b:SetScript("OnEnter", ItemTip)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		strip.icons[i] = b
	end
	if Waters.BuildMore then Waters.BuildMore(strip) end
	Waters.strip = strip
end

-- The strip drawn for the zone the player is in now. Text, textures and its own width only.
function Waters.Draw()
	if not strip then return end
	local zone, sample = Waters.Shown()
	local rec = Waters.Here(zone)
	strip.rec, strip.sample = rec, sample
	local x = 0
	strip.label:Hide()
	local shown = rec and math.min(3, #rec.items) or 0
	local enough = rec and rec.n >= Waters.ENOUGH
	for i, b in ipairs(strip.icons) do
		local it = i <= shown and rec.items[i] or nil
		if it then
			b.id, b.count, b.rec = it[1], it[2], rec
			b.icon:SetTexture(C_Item.GetItemIconByID(it[1]) or 134400)
			b:ClearAllPoints()
			b:SetPoint("LEFT", strip, "LEFT", x, 0)
			b:Show()
			x = x + ICON + 2
			if enough then
				b.pct:SetText(Waters.Percent(it[2], rec.n))
				b.pct:ClearAllPoints()
				b.pct:SetPoint("LEFT", strip, "LEFT", x, 0)
				b.pct:Show()
				x = x + math.ceil(b.pct:GetStringWidth()) + GAP
			else
				b.pct:Hide()
				x = x + 2
			end
		else
			b.id = nil
			b:Hide()
			b.pct:Hide()
		end
	end
	if shown == 0 then
		strip.note:SetText(ns.L["No Records"])
		strip.note:ClearAllPoints()
		strip.note:SetPoint("LEFT", strip, "LEFT", 0, 0)
		strip.note:Show()
		x = math.ceil(strip.note:GetStringWidth())
	elseif not enough then
		strip.note:Hide()
		x = x - 2
	else
		strip.note:Hide()
		x = x - GAP
	end
	if Waters.DrawMore then x = Waters.DrawMore(strip, x) end
	strip:SetWidth(math.max(1, x))
end

-- Core.lua UpdateMenu: the strip made (once) and drawn into the menu's bottom row.
function Waters.Place(menu)
	if not menu then return end
	if not strip then Build(menu) end
	strip:SetShown(true)
	Waters.Draw()
end

-- A part for the tour (FishingGuide.lua): "here", the strip; nil when it isn't on screen.
function Waters.Part(name)
	if name == "here" and strip and strip:IsVisible() then return strip end
	return nil
end

-- Logged a cast, catch or lost bite: the strip (and the guide) follow.
function Waters.Logged()
	if strip and strip:IsVisible() then Waters.Draw() end
	if Waters.Refresh then Waters.Refresh() end
end

-- Zone changes, heard only while Fishing Mode is on (Waters.Sync, from Core's Fishing.Changed):
-- ZONE_CHANGED, ZONE_CHANGED_INDOORS, ZONE_CHANGED_NEW_AREA (Blizzard_Minimap minimap.lua:373-375),
-- the skill (the log's band) and the level (the Fishing Guide).
local events = CreateFrame("Frame")
Waters.WATCH = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP" }
function Waters.Sync()
	local on = P.Active() == true
	for _, e in ipairs(Waters.WATCH) do
		if on then pcall(events.RegisterEvent, events, e) else pcall(events.UnregisterEvent, events, e) end
	end
	if on and strip and strip:IsVisible() then Waters.Draw() end
	if Waters.Refresh then Waters.Refresh() end
end
events:SetScript("OnEvent", function()
	if strip and strip:IsVisible() then Waters.Draw() end
	if Waters.Refresh then Waters.Refresh() end
end)
