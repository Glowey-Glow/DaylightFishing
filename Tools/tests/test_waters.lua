-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The Fishing Guide (Waters.lua, Data/WatersData.lua), in hat_world.lua's world, standalone and on
-- the fake Daylight UI; the map calls stand in with the client's own UiMap table (run.py: UIMAP).
-- Part 1, the Here strip in the menu's bottom row:
--  A  Stranglethorn Vale (EG Link: 328 catches): three icons, the most caught first, each with its
--     share: Oily Blackmouth 24%, Firefin Snapper 14%, Iron Bound Trunk 14%. Hover: the item and
--     "80 of 328 catches here. Pools included."; the strip's own hover carries the credit.
--  B  Hillsbrad Foothills (34): the icons, no share; "Few Records" in the hover, not the row (1.14.1).
--  C  Westfall (no records): "No Records", no icon. A zone change is followed (ZONE_CHANGED_NEW_AREA).
--  D  Elwynn Forest (EG Link 19) after 60 logged catches: the log's numbers (it holds more), with
--     a share, and its hover says Logged.
--  E  The menu's size is the same with the strip as without; the strip sits right of the catch
--     count inside the menu; nothing of it runs on a timer or OnUpdate.
-- Part 2, the Fishing Guide panel (WatersGuide.lua):
--  F  The strip's click opens it: a child of the menu (full alpha while the UI fades), left of it.
--  G  Stranglethorn Vale at level 33: "Stranglethorn Vale · Quests Level 37-44", the skill and level;
--     Caught Here: 328 Catches, six items with shares, the seven under 5% as Rare icons, Pools included.
--  H  For Level 33: Hillsbrad Foothills, Swamp of Sorrows, Alterac Mountains (same continent, records
--     first, then the nearest band); a click sets a waypoint at the zone's recorded spot. The Barrens
--     at 15: Kalimdor only. Level 2: "No zones for this level."; level 60: three. No capital ever.
--     20 logged casts in Alterac Mountains with getaways put it first.
--  I  Logged Here from 20 logged casts at the band, as counts.
--  J  Pools (Classic Data): nothing without Glowey's Recipes' gathering data; with it (the real
--     DaylightRecipes_GatherData files, loaded through C_AddOns.LoadAddOn): Stranglethorn Vale's pools
--     by their main fish; an ItemTree row ("t" key) never shown.
--  K  Classic Zone Skill: off by default, no line; on: "every bite lands at Fishing 225" (Classic's 130).
--  L  Next Rank: Expert Fishing - Up to 225; a click opens the trainer box.
--  M  The footer's credit and its hover (the full line).
--  N  Controller: the cursor starts on the first For Level zone; Fishing Guide Always On is a setting
--     (off by default).
--  O  The tour: the Here, Fishing Guide and Classic Zone Skill steps; the last opens More on its row.
--  P  Never taller than the screen at Menu Size 1.6; no timer or OnUpdate.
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
	local function Mine() local i = debug.getinfo(3, "S") return i and (i.source == "@Waters.lua" or i.source == "@WatersGuide.lua") end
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
Check("A: no Here word in the row (1.14.1)", not strip.label:IsShown())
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
Check("B: no note in the row (1.14.1)", not strip.note:IsShown(), strip.note:GetText())
strip:GetScript("OnEnter")(strip)
Check("B: the hover says Few Records", Tip():find(L["Few Records"], 1, true) ~= nil, Tip())
GameTooltip:Hide()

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

-- ============================== Part 2: the panel ==============================
local G = W.Guide
Check("WatersGuide.lua loaded", type(G) == "table" and type(G.Draw) == "function")
if type(G) ~= "table" then return fails, report end
CUR_MAP = 1434
WORLD.level = 33
Fire("PLAYER_LEVEL_UP", 33)
C_AddOns.DoesAddOnExist = function() return false end
local GATHER = [[E:\daylight\DaylightRecipes\DaylightRecipes_Data\DaylightRecipes_GatherData\]]
-- F
strip:GetScript("OnMouseUp")(strip, "LeftButton")
RunTimers(0.5)
local panel = G.panel
Check("F: the strip's click opens the Fishing Guide", panel ~= nil and panel:IsShown())
if not panel then return fails, report end
Check("F: a child of the menu", panel:GetParent() == menu)
-- (Full alpha while the UI fades: it is the menu's child, and the menu ignores its parent's alpha,
-- Core.lua BuildMenu menu:SetIgnoreParentAlpha(true); the harness has no alpha inheritance to test.)
local point, rel, relPoint = panel:GetPoint(1)
Check("F: left of the menu", point == "TOPRIGHT" and rel == menu and relPoint == "TOPLEFT", tostring(point) .. " " .. tostring(relPoint))
Check("F: its title", Plain(panel.title:GetText()) == L["Fishing Guide"])
-- G
Check("G: the zone and its quest band", Plain(panel.zone:GetText()) == L["%s · Quests Level %d-%d"]:format("Stranglethorn Vale", 37, 44), panel.zone:GetText())
Check("G: the skill and level", Plain(panel.skill:GetText()) == L["Fishing %d · Level %d"]:format(60, 33), panel.skill:GetText())
Check("G: 328 Catches", Plain(panel.caughtCount:GetText()) == L["%d Catches"]:format(328), panel.caughtCount:GetText())
local rows = {}
for _, r in ipairs(panel.items) do if r:IsShown() then rows[#rows + 1] = r.id .. "=" .. r.value:GetText() end end
Check("G: six items with shares", table.concat(rows, " ") == "6358=24% 6359=14% 21150=14% 6362=14% 21153=10% 3820=10%", table.concat(rows, " "))
local rare = {}
for _, b in ipairs(panel.rare.icons) do if b:IsShown() then rare[#rare + 1] = b.id end end
Check("G: under 5% as Rare icons", panel.rare:IsShown() and table.concat(rare, " ") == "4603 21151 21228 13422 6355 16969 21164", table.concat(rare, " "))
Check("G: Pools included.", panel.note:IsShown() and Plain(panel.note:GetText()) == L["Pools included."])
-- H
local function Zones()
	local out = {}
	for _, r in ipairs(panel.zones) do if r:IsShown() then out[#out + 1] = r.entry.zone end end
	return table.concat(out, " ")
end
Check("H: For Level 33", Plain(panel.levelHead:GetText()) == L["For Level %d"]:format(33))
Check("H: Hillsbrad, Swamp of Sorrows, Alterac Mountains", Zones() == "1424 1435 1416", Zones())
Check("H: Hillsbrad's band and records", Plain(panel.zones[1].band:GetText()) == L["Level %d-%d"]:format(27, 36)
	and Plain(panel.zones[1].sub:GetText()) == L["Few Records"], panel.zones[1].sub:GetText())
Check("H: Alterac: No Records", Plain(panel.zones[3].sub:GetText()) == L["No Records"])
local pinned
TomTom = { AddWaypoint = function(_, map, x, y, opts) pinned = { map, x, y, opts and opts.title } end }
panel.zones[1]:GetScript("OnClick")(panel.zones[1])
Check("H: a click sets a waypoint at the recorded spot", pinned and pinned[1] == 1424 and math.abs(pinned[2] - 0.507) < 0.001
	and math.abs(pinned[3] - 0.673) < 0.001 and pinned[4] == "Hillsbrad Foothills", pinned and table.concat({ tostring(pinned[1]), tostring(pinned[2]), tostring(pinned[3]) }, " "))
pinned = nil
panel.zones[3]:GetScript("OnClick")(panel.zones[3])
Check("H: no recorded spot: the zone's middle", pinned and pinned[1] == 1416 and pinned[2] == 0.5 and pinned[3] == 0.5)
TomTom = nil
local CAPITALS = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
local function Level(n)
	WORLD.level = n
	Fire("PLAYER_LEVEL_UP", n)
end
CUR_MAP = 1413
Level(15)
local kal = true
for _, r in ipairs(panel.zones) do
	if r:IsShown() and NS.WatersData.continent[r.entry.zone] ~= 1414 then kal = false end
end
Check("H: The Barrens at 15: Kalimdor only", kal and Zones() ~= "", Zones())
Level(2)
Check("H: level 2: no zones", Zones() == "" and panel.empty:IsShown() and Plain(panel.empty:GetText()) == L["No zones for this level."], Zones())
Level(60)
local three, capital = Zones(), false
for _, r in ipairs(panel.zones) do if r:IsShown() and CAPITALS[r.entry.zone] then capital = true end end
Check("H: level 60: three zones, no capital", select(2, three:gsub("%d+", "")) == 3 and not capital, three)
CUR_MAP = 1434
Level(33)
-- (20 logged casts in Alterac Mountains at this band, 2 got away: it comes first.)
local function Logged(map, casts, away)
	CUR_MAP = map
	Fire("ZONE_CHANGED")
	for i = 1, casts do
		Fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", 7620)
		Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
		if i <= away then
			Fire("UI_ERROR_MESSAGE", 0, ERR_FISH_ESCAPED or "Your fish got away!")
		else
			LOOT = { { 6358, 1 } }
			Fire("LOOT_READY", false)
			Fire("LOOT_CLOSED")
		end
	end
	RunTimers(3)
end
ERR_FISH_ESCAPED = ERR_FISH_ESCAPED or "Your fish got away!"
-- I (before): under 20 logged casts here, no Logged Here.
Logged(1434, 19, 1)
Check("I: under 20 casts: no Logged Here", not panel.loggedHead:IsShown())
Logged(1434, 1, 0)
Check("I: at 20 casts: Logged Here", panel.loggedHead:IsShown() and Plain(panel.loggedHead:GetText()) == L["Logged Here (Fishing %d-%d)"]:format(50, 74)
	and Plain(panel.logged:GetText()) == L["Caught %d · Got Away %d"]:format(19, 1), panel.logged:GetText())
Logged(1416, 20, 2)
CUR_MAP = 1434
Fire("ZONE_CHANGED")
Check("H: logged getaways put Alterac Mountains first", Zones():find("^1416") ~= nil, Zones())
Check("H: its counts on the row", Plain(panel.zones[1].sub:GetText()) == L["Caught %d · Got Away %d"]:format(18, 2), panel.zones[1].sub:GetText())
-- J
Check("J: no Classic data: no pools", not panel.poolsHead:IsShown())
local gatherFile = io and io.open and io.open(GATHER .. "Gather.lua", "rb")
if gatherFile then
	local gather = gatherFile:read("*a")
	gatherFile:close()
	local exportFile = io.open(GATHER .. "Export.lua", "rb")
	local export = exportFile:read("*a")
	exportFile:close()
	local loads = 0
	C_AddOns.DoesAddOnExist = function(name) return name == "DaylightRecipes_GatherData" end
	-- (A load that fails with no answer from the game is tried again; after that, loaded once.)
	local failed = false
	C_AddOns.LoadAddOn = function(name)
		if name ~= "DaylightRecipes_GatherData" then return false, "MISSING" end
		if not failed then failed = true error("not now") end
		loads = loads + 1
		local gns = {}
		assert(loadstring(gather))(name, gns)
		assert(loadstring(export))(name, gns)
		return true
	end
	G.Draw()
	Check("J: the first load failed with no answer", failed and loads == 0, loads)
	G.Draw()
	local pools = {}
	for _, r in ipairs(panel.pools) do if r:IsShown() then pools[#pools + 1] = r.id end end
	Check("J: Pools (Classic Data)", panel.poolsHead:IsShown() and Plain(panel.poolsHead:GetText()) == L["Pools (Classic Data)"])
	Check("J: Stranglethorn Vale's pools by their main fish", table.concat(pools, " ") == "19807 6358 6359", table.concat(pools, " "))
	Check("J: loaded once", loads == 1, loads)
	panel.pools[2]:GetScript("OnEnter")(panel.pools[2])
	Check("J: hover: what the pool gives, labeled Classic", Tip():find(L["Classic Data: what this pool gives in Classic."], 1, true) ~= nil, Tip())
	GameTooltip:Hide()
	-- (An ItemTree row: never read.)
	local T = DaylightRecipesGatherData.tables
	T.GatherNodes[999999] = { false, "t1434", 356, "X" }
	T.GatherZones[1434].nodes[999999] = { 1, "" }
	T.GatherLoot["t1434"] = { 12345, 50, 1 }
	local ok = true
	for _, p in ipairs(G.Pools(1434)) do if p.item == 12345 then ok = false end end
	Check("J: an ItemTree row never shown", ok)
	-- K
	Check("K: Classic Zone Skill off by default", NS.Parts.Get("classicSkill") == false and not panel.classic:IsShown())
	-- (No G.Draw() here: the setting change itself redraws the open guide, Core.lua SettingChanged.)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, "classicSkill", true) else GloweyHost.impl.Set(ADDON_NAME, "classicSkill", true) end
	RunTimers(1)
	Check("K: on: the Classic line", panel.classic:IsShown() and Plain(panel.classic:GetText()) == L["Classic Data: every bite lands at Fishing %d."]:format(225), panel.classic:GetText())
	-- (1.14.1: the number in the game's gathering colors against Fishing with its bonus, as Glowey's
	-- Recipes colors fishing: red under it, orange, yellow at +25, green at +50, gray at +100.)
	local function Hue(t) return (tostring(t or ""):match("|c(%x%x%x%x%x%x%x%x)225|r")) end
	local function HexOf(r, g, b) return ("ff%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)) end
	local was, wasGear = WORLD.fishing, WORLD.gear
	local hues = {}
	for _, at in ipairs({ { 200, 0 }, { 230, 0 }, { 200, 55 }, { 280, 0 }, { 300, 30 } }) do
		WORLD.fishing, WORLD.gear = at[1], at[2]
		Fire("SKILL_LINES_CHANGED")
		hues[#hues + 1] = Hue(panel.classic:GetText()) or "none"
	end
	WORLD.fishing, WORLD.gear = was, wasGear
	Fire("SKILL_LINES_CHANGED")
	local want = { HexOf(NS.Host.Color("BAD")), HexOf(1, 0.5, 0.25), HexOf(1, 1, 0), HexOf(0.25, 0.75, 0.25), HexOf(0.5, 0.5, 0.5) }
	-- (The harness has no DIFFICULTY_COLOR globals unless run.py gives them: read what the code reads.)
	for i, name in ipairs({ false, "DIFFICULT_DIFFICULTY_COLOR", "FAIR_DIFFICULTY_COLOR", "EASY_DIFFICULTY_COLOR", "TRIVIAL_DIFFICULTY_COLOR" }) do
		local t = name and rawget(_G, name)
		if type(t) == "table" and t.r then want[i] = HexOf(t.r, t.g, t.b) end
	end
	Check("K: the number's color by skill (200 red, 230 orange, 200+55 yellow: the bonus counts, 280 green, 300+30 gray)",
		table.concat(hues, " ") == table.concat(want, " "), table.concat(hues, " ") .. " / " .. table.concat(want, " "))
	-- The menu's top row: "Zone 225", colored the same; the skill row's hover carries the Classic line.
	Check("K: the menu shows Zone 225", Plain(menu.skillMax:GetText()) == L["Zone %s"]:format("225"), menu.skillMax:GetText())
	Check("K: the menu's number colored as the guide's", Hue(menu.skillMax:GetText()) ~= nil and Hue(menu.skillMax:GetText()) == Hue(panel.classic:GetText()),
		tostring(menu.skillMax:GetText()))
	menu.skillButton:GetScript("OnEnter")(menu.skillButton)
	Check("K: the skill hover has the Classic line", Tip():find(L["Classic Data: every bite lands at Fishing %d."]:format(225), 1, true) ~= nil, Tip())
	GameTooltip:Hide()
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, "classicSkill", false) else GloweyHost.impl.Set(ADDON_NAME, "classicSkill", false) end
	RunTimers(1)
	Check("K: off: the Classic line gone", not panel.classic:IsShown())
	Check("K: off: no Zone on the menu", (menu.skillMax:GetText() or "") == "", menu.skillMax:GetText())
	-- (Log Catches off in a zone with no records: the open guide's note follows, no manual draw.)
	CUR_MAP = 1436
	Fire("ZONE_CHANGED")
	Check("K: Westfall: catches here are logged", panel.note:IsShown() and Plain(panel.note:GetText()) == L["No records here yet. Catches here are logged."], panel.note:GetText())
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, "logCatches", false) else GloweyHost.impl.Set(ADDON_NAME, "logCatches", false) end
	RunTimers(1)
	Check("K: Log Catches off: the note follows", panel.note:IsShown() and Plain(panel.note:GetText()) == L["No records here yet."], panel.note:GetText())
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, "logCatches", true) else GloweyHost.impl.Set(ADDON_NAME, "logCatches", true) end
	RunTimers(1)
	CUR_MAP = 1434
	Fire("ZONE_CHANGED")
	DaylightRecipesGatherData = nil
else
	Check("J: Glowey's Recipes' gathering data on this machine", false, GATHER)
end
-- L
Check("L: Next Rank: Expert", Plain(panel.rank.title:GetText()) == L["Expert Fishing - Up to %d"]:format(225), panel.rank.title:GetText())
Check("L: what it takes, from Core (HowText)", (panel.rank.how:GetText() or ""):find("Heming", 1, true) ~= nil, panel.rank.how:GetText())
panel.rank:GetScript("OnClick")(panel.rank)
RunTimers(0.5)
Check("L: a click opens the trainer box", _G.DaylightFishingTrainers and _G.DaylightFishingTrainers:IsShown())
if _G.DaylightFishingTrainers then _G.DaylightFishingTrainers:Hide() end
-- M
Check("M: the footer's credit", panel.footer:IsShown() and Plain(panel.footer.text:GetText()) == L["Data from Efficient Games, CC BY 4.0."])
TIP = {}
panel.footer:GetScript("OnEnter")(panel.footer)
Check("M: hover: the full credit", Tip():find(NS.WatersData.credit, 1, true) ~= nil, Tip())
GameTooltip:Hide()
-- N
Check("N: the cursor starts on the first zone", panel.padFirst == nil or panel.padFirst() == panel.zones[1])
Check("N: Fishing Guide Always On, off by default", NS.Parts.Get("padGuideBox") == false)
-- P
if MODE == "dui" then DaylightUI:Set(ADDON_NAME, "menuScale", 1.6) else GloweyHost.impl.Set(ADDON_NAME, "menuScale", 1.6) end
RunTimers(1)
G.Draw()
local tall = panel:GetHeight() * panel:GetScale() * menu:GetEffectiveScale()
local screen = UIParent:GetHeight() * UIParent:GetEffectiveScale()
Check("P: never taller than the screen", tall <= screen + 0.5, ("%.0f / %.0f"):format(tall, screen))
if MODE == "dui" then DaylightUI:Set(ADDON_NAME, "menuScale", 1) else GloweyHost.impl.Set(ADDON_NAME, "menuScale", 1) end
RunTimers(1)
Check("P: no OnUpdate on the panel", panel:GetScript("OnUpdate") == nil)
Check("P: no timer asked by the Fishing Guide", ticks == 0, ticks)
-- O: the tour's steps.
local steps = NS.FishingTour and NS.FishingTour.steps or {}
local byTitle = {}
for _, st in ipairs(steps) do byTitle[st.title] = st end
Check("O: the Here step", byTitle[L["Here"]] ~= nil)
local gs = byTitle[L["Fishing Guide"]]
Check("O: the Fishing Guide step", gs ~= nil)
if gs then
	panel:Hide()
	gs.open()
	RunTimers(0.5)
	Check("O: it opens the panel and lights it", panel:IsShown() and gs.target() == panel)
	gs.close()
	Check("O: and closes it", not panel:IsShown())
end
local cs = byTitle[L["Classic Zone Skill"]]
Check("O: the Classic Zone Skill step", cs ~= nil and cs.options == true)
if cs and MODE == "standalone" then
	-- (Laid out by the anchors: the row is lit only inside the settings window's view.)
	REAL_GEOMETRY = true
	cs.open()
	RunTimers(0.5)
	local t = cs.target()
	REAL_GEOMETRY = false
	Check("O: it shows the Classic Zone Skill row on More", type(t) == "table" and t[1] and t[1]:IsVisible())
	if NS.Guide.CloseOptions then NS.Guide.CloseOptions() end
	RunTimers(1)
end
Note("the Fishing Guide")

F.Toggle(false)
RunTimers(2)
Note(#fails == 0 and "the Here strip" or (#fails .. " problems"))
return fails, report
