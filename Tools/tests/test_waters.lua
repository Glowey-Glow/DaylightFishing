-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The Fishing Guide (Waters.lua, Data/WatersData.lua), in hat_world.lua's world, standalone and on
-- the fake Daylight UI; the map calls stand in with the client's own UiMap table (run.py: UIMAP).
-- Part 1, the Here strip in the menu's bottom row:
--  A  Stranglethorn Vale (EG Link: 328 catches): three icons, the most caught first, each with its
--     share: Oily Blackmouth 24%, Firefin Snapper 14%, Iron Bound Trunk 14%. Hover: the item and
--     "80 of 328 catches here. Pools included."; the strip's own hover carries the credit.
--  B  Hillsbrad Foothills (34): the icons, no share, "Few Records".
--  C  Westfall (no records): "No Records", no icon. A zone change is followed (ZONE_CHANGED_NEW_AREA).
--  D  Elwynn Forest (EG Link 19) after 60 logged catches: the log's numbers (it holds more), with
--     a share, and its hover says Logged.
--  E  The menu's size is the same with the strip as without; the strip sits right of the catch
--     count inside the menu; nothing of it runs on a timer or OnUpdate.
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
Check("Waters.lua loaded", type(W) == "table" and type(W.Place) == "function")
Check("the data loaded", type(NS.WatersData) == "table" and NS.WatersData.zones and NS.WatersData.zones[1434] ~= nil)
if not (type(W) == "table" and W.Place and NS.WatersData) then return fails, report end
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- The maps (the client's UiMap rows), the game's enums, the key bindings and the loot window.
CUR_MAP = 1434
C_Map.GetBestMapForUnit = function() return CUR_MAP end
C_Map.GetMapInfo = function(id)
	local r = UIMAP and UIMAP[id]
	if not r then return nil end
	return { mapID = id, name = r[1], mapType = r[2], parentMapID = r[3], flags = 0 }
end
Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 }
SetOverrideBinding = SetOverrideBinding or function() end
SetOverrideBindingClick = SetOverrideBindingClick or function() end
ClearOverrideBindings = ClearOverrideBindings or function() end
LOOT = {}
IsFishingLoot = function() return true end
GetNumLootItems = function() return #LOOT end
GetLootSlotType = function() return Enum.LootSlotType and Enum.LootSlotType.Item or 1 end
GetLootSlotLink = function(i) return LOOT[i] and LINK(LOOT[i][1]) end
GetLootSlotInfo = function(i) return 134400, "Item " .. LOOT[i][1], LOOT[i][2] end
C_Item.GetItemIconByID = function(id) return "icon:" .. tostring(id) end
-- (The tooltip's lines, as the game would show them.)
TIP = {}
GameTooltip.AddLine = function(_, text) TIP[#TIP + 1] = Plain(text) end
GameTooltip.SetText = function(_, text) TIP = { Plain(text) } end
GameTooltip.SetItemByID = function(_, id) TIP = { "item:" .. tostring(id) } end
local function Tip() return table.concat(TIP, " | ") end
-- (Every OnUpdate set and every C_Timer asked from here on, by Waters.lua.)
local ticks = 0
do
	local after, newTicker, newTimer = C_Timer.After, C_Timer.NewTicker, C_Timer.NewTimer
	local function Mine() local i = debug.getinfo(3, "S") return i and i.source == "@Waters.lua" end
	C_Timer.After = function(...) if Mine() then ticks = ticks + 1 end return after(...) end
	C_Timer.NewTicker = function(...) if Mine() then ticks = ticks + 1 end return newTicker(...) end
	C_Timer.NewTimer = function(...) if Mine() then ticks = ticks + 1 end return newTimer(...) end
end

WORLD.inv[16] = POLE_ID
F.Toggle(true)
RunTimers(1)
local menu = F.TourParts()
local strip = W.strip
Check("the strip made with the menu", strip ~= nil and strip:IsVisible())
if not strip then return fails, report end
local function Shown()
	local out = {}
	for _, b in ipairs(strip.icons) do
		if b:IsShown() then out[#out + 1] = tostring(b.id) .. (b.pct:IsShown() and ("=" .. b.pct:GetText()) or "") end
	end
	return table.concat(out, " ")
end

-- A
Check("A: Here", Plain(strip.label:GetText()) == L["Here"])
Check("A: Stranglethorn Vale: three icons with shares", Shown() == "6358=24% 6359=14% 21150=14%", Shown())
Check("A: no note at 50+", not strip.note:IsShown())
Check("A: the icon's texture is the item's", strip.icons[1].icon:GetTexture() == "icon:6358", strip.icons[1].icon:GetTexture())
strip.icons[1]:GetScript("OnEnter")(strip.icons[1])
Check("A: hover: the item, then x of n", Tip():find("item:6358", 1, true) == 1
	and Tip():find(L["%d of %d catches here. Pools included."]:format(80, 328), 1, true) ~= nil, Tip())
strip:GetScript("OnEnter")(strip)
Check("A: the strip's hover carries the credit", Tip():find(L["Data from Efficient Games, CC BY 4.0."], 1, true) ~= nil, Tip())
GameTooltip:Hide()

-- B
CUR_MAP = 1424
Fire("ZONE_CHANGED_NEW_AREA")
Check("B: Hillsbrad Foothills: icons without shares", Shown() == "21071 6361 6358", Shown())
Check("B: Few Records", strip.note:IsShown() and strip.note:GetText() == L["Few Records"], strip.note:GetText())

-- C
CUR_MAP = 1436
Fire("ZONE_CHANGED_NEW_AREA")
Check("C: Westfall: no icon", Shown() == "", Shown())
Check("C: No Records", strip.note:IsShown() and strip.note:GetText() == L["No Records"], strip.note:GetText())
strip:GetScript("OnEnter")(strip)
Check("C: its hover: catches here are logged", Tip():find(L["No records here yet. Catches here are logged."], 1, true) ~= nil, Tip())
GameTooltip:Hide()

-- D: 60 logged catches in Elwynn Forest (EG Link has 19 there).
CUR_MAP = 1429
Fire("ZONE_CHANGED")
for i = 1, 60 do
	Fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", 7620)
	Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
	LOOT = { { i <= 45 and 6291 or 6289, 1 } }
	Fire("LOOT_READY", false)
	Fire("LOOT_CLOSED")
end
RunTimers(3)
Check("D: Elwynn Forest: the log's numbers", Shown() == "6291=75% 6289=25%", Shown())
strip.icons[1]:GetScript("OnEnter")(strip.icons[1])
Check("D: hover: logged", Tip():find(L["%d of %d logged catches here."]:format(45, 60), 1, true) ~= nil
	and Tip():find(L["Logged"], 1, true) ~= nil, Tip())
GameTooltip:Hide()

-- E
CUR_MAP = 1434
Fire("ZONE_CHANGED")
local withH = math.floor(menu:GetHeight() + 0.5)
local withW = math.floor(menu:GetWidth() + 0.5)
local saved = NS.Waters
NS.Waters = nil
strip:Hide()
NS.Parts.Relayout()
local withoutH, withoutW = math.floor(menu:GetHeight() + 0.5), math.floor(menu:GetWidth() + 0.5)
NS.Waters = saved
NS.Parts.Relayout()
Check("E: the menu's size is the same with the strip", withH == withoutH and withW == withoutW,
	withH .. "x" .. withW .. " / " .. withoutH .. "x" .. withoutW)
-- (In the menu's own units: the catch count from PAD, the strip to PAD from the right; the harness's
-- text is 7 px a letter, the real fonts are measured by run.py check_here_fit.)
local PAD = NS.Parts.PAD
local catchRight = PAD + menu.catch:GetWidth()
local stripLeft = menu:GetWidth() - PAD - strip:GetWidth()
Check("E: the strip right of the catch count, inside the menu", stripLeft >= catchRight + 4 and strip:GetWidth() > 0,
	stripLeft .. " / " .. catchRight)
Check("E: no OnUpdate on the strip", strip:GetScript("OnUpdate") == nil)
Check("E: no timer asked by Waters.lua", ticks == 0, ticks)

F.Toggle(false)
RunTimers(2)
Note(#fails == 0 and "the Here strip" or (#fails .. " problems"))
return fails, report
