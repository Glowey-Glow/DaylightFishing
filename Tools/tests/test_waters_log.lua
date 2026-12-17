-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Log Catches (Waters.lua), in hat_world.lua's world, standalone and on the fake Daylight UI. The
-- map calls stand in with the client's own UiMap table (run.py: UIMAP, from the game's data).
--  A  On by default; the row is on More (Catch Log), with Clear Log (asks first).
--  B  In Fishing Mode, in Stranglethorn Vale at Fishing 60 + 0: a cast counts once; its loot counts
--     one catch and its items once, though the game sends LOOT_READY and LOOT_OPENED both.
--  C  "Your fish got away" (ERR_FISH_ESCAPED) counts as got away; "not hooked" (ERR_FISH_NOT_HOOKED)
--     apart; a second message for the same cast counts nothing.
--  D  The band follows the skill: Fishing 80 (+25 from a lure) logs at 100. A sub-zone map logs
--     under its zone map.
--  E  Nothing logged with Fishing Mode off, or with Log Catches off.
--  F  The log is account-wide (DaylightFishingDB.waters), numbers only: no string anywhere in it.
--  G  At most 40 item numbers a band; more items still count as catches.
--  H  A log of another version is left as it is (not written, not wiped); Clear Log empties ours.
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(s) report[#report + 1] = s end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.Toggle) == "function")
if type(F) ~= "table" then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local L = NS.L
local W = NS.Waters
Check("Waters.lua loaded", type(W) == "table" and type(W.Cast) == "function")
if type(W) ~= "table" then return fails, report end
local function GetOpt(key)
	if MODE == "dui" then return DaylightUI:Get(ADDON_NAME, key) end
	return GloweyHost.impl.Get(ADDON_NAME, key)
end
local function SetOpt(key, value)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, key, value) else GloweyHost.impl.Set(ADDON_NAME, key, value) end
	RunTimers(1)
end

-- The maps: the client's UiMap rows (run.py), the player in CUR_MAP.
Check("the client's map table", type(UIMAP) == "table" and UIMAP[1434] ~= nil)
CUR_MAP = 1434
C_Map.GetBestMapForUnit = function() return CUR_MAP end
C_Map.GetMapInfo = function(id)
	local r = UIMAP and UIMAP[id]
	if not r then return nil end
	return { mapID = id, name = r[1], mapType = r[2], parentMapID = r[3], flags = 0 }
end
-- (The game's enums, MapConstantsDocumentation.lua / LootConstants: the harness has none.)
Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 }
ERR_FISH_ESCAPED = ERR_FISH_ESCAPED or "Your fish got away!"
ERR_FISH_NOT_HOOKED = ERR_FISH_NOT_HOOKED or "No fish are hooked."

-- (The key bindings Core sets as the line goes out: not the subject here.)
SetOverrideBinding = SetOverrideBinding or function() end
SetOverrideBindingClick = SetOverrideBindingClick or function() end
ClearOverrideBindings = ClearOverrideBindings or function() end

-- A fishing loot window: LOOT = { { id, count }, ... }.
LOOT = {}
IsFishingLoot = function() return true end
GetNumLootItems = function() return #LOOT end
GetLootSlotType = function() return Enum.LootSlotType and Enum.LootSlotType.Item or 1 end
GetLootSlotLink = function(i) return LOOT[i] and LINK(LOOT[i][1]) end
GetLootSlotInfo = function(i) return 134400, "Item " .. LOOT[i][1], LOOT[i][2] end

local function Cast()
	Fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
	Fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", 7620)
	RunTimers(0.2)
end
local function Catch(items)
	Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
	LOOT = items
	Fire("LOOT_READY", false)
	Fire("LOOT_OPENED", false)
	Fire("LOOT_CLOSED")
	RunTimers(3)
end
local function Error(msg)
	Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
	Fire("UI_ERROR_MESSAGE", 0, msg)
	Fire("UI_ERROR_MESSAGE", 0, msg)
	RunTimers(3)
end
local function Bucket(zone, band)
	local w = DaylightFishingDB.waters
	return w and w.z and w.z[zone] and w.z[zone][band]
end

-- A
Check("A: Log Catches on by default", GetOpt("logCatches") == true, tostring(GetOpt("logCatches")))
local O = NS.Options
local more = O and O.pages and O.pages[2]
local logRow, clearRow
for _, g in ipairs(more and more.groups or {}) do
	for _, it in ipairs(g.items or {}) do
		if it.key == "logCatches" then logRow = it end
		if it.type == "button" and it.label == L["Clear Log"] then clearRow = it end
	end
end
Check("A: Log Catches row on More", logRow ~= nil and logRow.label == L["Log Catches"])
Check("A: Clear Log row on More, asks first", clearRow ~= nil and clearRow.confirm == true)
if MODE == "standalone" and NS.Guide and NS.Guide.OpenOption and NS.Guide.OptionRow then
	NS.Guide.OpenOption("more", "logCatches")
	RunTimers(0.5)
	local r1 = NS.Guide.OptionRow("logCatches", L["Log Catches"])
	local r2 = NS.Guide.OptionRow(nil, L["Clear Log"])
	Check("A: both rows shown in Glowey's settings", r1 and r1:IsVisible() and r2 and r2:IsVisible())
	if NS.Guide.CloseOptions then NS.Guide.CloseOptions() end
	RunTimers(1)
end

-- E (Fishing Mode off): nothing.
Cast()
Catch({ { 6358, 1 } })
Check("E: nothing logged with Fishing Mode off", DaylightFishingDB.waters == nil or Bucket(1434, 50) == nil)

-- B
WORLD.inv[16] = POLE_ID
F.Toggle(true)
RunTimers(1)
Check("B: Fishing Mode on", F.IsActive())
Cast()
local b = Bucket(1434, 50)
Check("B: a cast counts once in Stranglethorn Vale, band 50", b ~= nil and b.c == 1, b and b.c)
Catch({ { 6358, 1 }, { 6359, 2 } })
b = Bucket(1434, 50)
Check("B: one catch for LOOT_READY + LOOT_OPENED", b and b.k == 1, b and b.k)
Check("B: its items once", b and b.i[6358] == 1 and b.i[6359] == 2, b and (tostring(b.i[6358]) .. "/" .. tostring(b.i[6359])))

-- C
Cast()
Error(ERR_FISH_ESCAPED)
b = Bucket(1434, 50)
Check("C: got away (ERR_FISH_ESCAPED), once", b and b.e == 1 and b.h == 0, b and (b.e .. "/" .. b.h))
Cast()
Error(ERR_FISH_NOT_HOOKED)
b = Bucket(1434, 50)
Check("C: not hooked kept apart, once", b and b.e == 1 and b.h == 1 and b.c == 3, b and (b.c .. "/" .. b.e .. "/" .. b.h))

-- D: the band, a sub map.
WORLD.fishing, WORLD.lure, WORLD.lureEnd = 80, 25, GetTime() + 600
Fire("SKILL_LINES_CHANGED")
CUR_MAP = 1434
Cast()
Catch({ { 6358, 1 } })
local b2 = Bucket(1434, 100)
Check("D: Fishing 80 + 25 logs at band 100", b2 and b2.c == 1 and b2.k == 1, b2 and b2.c)
WORLD.lureEnd = 0
-- (A map under a zone in the client's table: a child of type 4-6 under The Barrens, if any.)
local sub
for id, r in pairs(UIMAP or {}) do if r[3] == 1413 and r[2] >= 4 then sub = id break end end
if sub then
	CUR_MAP = sub
	Cast()
	Catch({ { 6522, 1 } })
	local b3 = Bucket(1413, 75)
	Check("D: a map under The Barrens logs under The Barrens", b3 and b3.k == 1, sub)
	CUR_MAP = 1434
end

-- G: the item cap.
local many = {}
for i = 1, 45 do many[i] = { 1000 + i, 1 } end
Cast()
Catch(many)
b2 = Bucket(1434, 75)
local kinds = 0
for _ in pairs(b2 and b2.i or {}) do kinds = kinds + 1 end
Check("G: at most 40 item numbers a band", kinds == 40, kinds)
Check("G: the catch still counts", b2 and b2.k == 1, b2 and b2.k)

-- E: Log Catches off.
SetOpt("logCatches", false)
local before = Bucket(1434, 75).c
Cast()
Catch({ { 6358, 1 } })
Check("E: nothing logged with Log Catches off", Bucket(1434, 75).c == before and Bucket(1434, 75).k == 1)
SetOpt("logCatches", true)

-- F: account-wide, numbers only.
local strings = {}
local function Walk(t, path)
	for k, v in pairs(t) do
		if type(v) == "string" then strings[#strings + 1] = path .. "." .. tostring(k) end
		if type(k) == "string" and not (path == "" and (k == "v" or k == "z")) and not ({ c = 1, k = 1, e = 1, h = 1, i = 1 })[k] then
			strings[#strings + 1] = path .. "[" .. k .. "]"
		end
		if type(v) == "table" then Walk(v, path .. "." .. tostring(k)) end
	end
end
Walk(DaylightFishingDB.waters or {}, "")
Check("F: in the account's saved variables", type(DaylightFishingDB.waters) == "table" and DaylightFishingDB.waters.v == 1)
Check("F: numbers only, no string anywhere", #strings == 0, table.concat(strings, ", "))
for _, c in pairs(DaylightFishingDB.chars or {}) do
	Check("F: nothing in the character's part", c.waters == nil)
end

-- H
local kept = DaylightFishingDB.waters
DaylightFishingDB.waters = { v = 2, something = { 1, 2, 3 } }
Cast()
Catch({ { 6358, 1 } })
W.Clear()
Check("H: another version's log left as it is", DaylightFishingDB.waters.v == 2 and DaylightFishingDB.waters.something ~= nil
	and DaylightFishingDB.waters.z == nil)
DaylightFishingDB.waters = kept
W.Clear()
Check("H: Clear Log empties the log", type(DaylightFishingDB.waters) == "table" and DaylightFishingDB.waters.v == 1
	and next(DaylightFishingDB.waters.z) == nil)
if clearRow and clearRow.func then
	Cast()
	Catch({ { 6358, 1 } })
	clearRow.func()
	Check("H: the Clear Log row clears", next(DaylightFishingDB.waters.z) == nil)
end
F.Toggle(false)
RunTimers(2)
Note(#fails == 0 and "catch log" or (#fails .. " problems"))
return fails, report
