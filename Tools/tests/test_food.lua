-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Fishing food (Food.lua: the Food button, Food to Use, Auto Eat, the timer bars), in hat_world.lua's
-- world, standalone and on the fake Daylight UI. Level 60, Fishing 60; Nightcrawlers (6530) x2 and
-- Camper's Lure (291005) in the bags, Rockscale Cod (4594) x2 and Spinefin Halibut (8957):
--  * the food list is the client's (1.60.1.71309): six foods, their +Fishing, level, spell, Well Fed 1249521;
--  * the Food button is first in the row, the baits still all there after it; left-click eats the
--    best food ("/use item:<id>"), right-click runs nothing secure and opens the food pick (Best
--    and the 6 foods, the ones not in the bags dimmed, the pick ringed, the hover with the name,
--    "+N Fishing, 15 min"); a pick sets Food to Use and closes it; a click elsewhere closes it;
--    in a fight it doesn't open (said once);
--  * Auto Eat: with Well Fed gone the cast button eats (and reads Eat), while the meal is eaten
--    it waits (Eating, an empty macro), with Well Fed back it casts; in a fight nothing swaps;
--  * with Auto Reapply on too: the lure first, then the food, then the cast;
--  * the food pick holds its switch, Eat When Well Fed Ends: a click turns Auto Eat off and on,
--    nothing said, the comet on the Food button follows; shift-right-click is a right-click (UX-05);
--  * the bars: under the Food button (Well Fed) and the selected bait (the lure), each the button's
--    width, draining with the time (the OnUpdate fallback, and the game's duration objects when
--    StatusBar:SetTimerDuration is there), hidden when the buff goes;
--  * no food in the bags: the button stays, dimmed, says so, eats nothing; the baits stay;
--  * Fishing Mode off: UNIT_AURA no longer heard (a Well Fed change runs nothing);
--  * Food to Use's names: one not loaded yet is asked for, and its ITEM_DATA_LOAD_RESULT draws the
--    open options page again (Bait to Use's loader, Core.lua);
--  * the rows on the options page (standalone; on the real Daylight UI: test_food_dui.lua).
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local F = _G.DaylightFishing
local Food = NS.Food
Check("plugin loaded with Food.lua", type(F) == "table" and type(Food) == "table" and type(F.OpenPick) == "function")
if not (type(F) == "table" and type(Food) == "table" and F.OpenPick) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local L = NS.L
local function SetOpt(key, value)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, key, value) else GloweyHost.impl.Set(ADDON_NAME, key, value) end
	RunTimers(1)
end
local function GetOpt(key)
	if MODE == "dui" then return DaylightUI:Get(ADDON_NAME, key) end
	return GloweyHost.impl.Get(ADDON_NAME, key)
end

-- The food list: exactly what the client's data proves (Food.lua's header names the tables).
local WANT = {
	{ 6316, 3, 5, 1249502 }, { 5476, 5, 5, 1249505 }, { 4593, 8, 15, 1249508 },
	{ 4594, 12, 25, 1249511 }, { 8957, 18, 45, 1249514 }, { 13930, 18, 35, 1249514 },
}
local same = #Food.FOODS == #WANT
for i, w in ipairs(WANT) do
	local f = Food.FOODS[i]
	if not (f and f.id == w[1] and f.bonus == w[2] and f.level == w[3] and f.spell == w[4]) then same = false end
end
Check("the food list from the data (6 foods, +Fishing, level, spell)", same)
Check("Well Fed is spell 1249521", Food.WELL_FED == 1249521)

-- The player's auras (C_UnitAuras.GetPlayerAuraBySpellID / GetAuraDuration, as the client's).
local AURAS = {}
C_UnitAuras.GetPlayerAuraBySpellID = function(id) return AURAS[id] end
local DURS = {}
C_UnitAuras.GetAuraDuration = function(_, id) DURS[#DURS + 1] = id return { aura = id } end
local function WellFed(on)
	AURAS[1249521] = on and { spellId = 1249521, auraInstanceID = 77, expirationTime = GetTime() + 900, duration = 900 } or nil
	Fire("UNIT_AURA", "player", {})
	RunTimers(0.1)
end

-- The secure macros run, by mouse button.
local RAN = {}
do
	local secure = SecureAction
	SecureAction = function(s, btn)
		local a = s.__attr or {}
		local n = (btn == "RightButton" and "2") or (btn == "MiddleButton" and "3") or "1"
		local kind = a["type" .. n]
		if kind == nil then kind = a.type end
		if kind == "macro" then
			local text = a["macrotext" .. n]
			if text == nil then text = a.macrotext end
			RAN[#RAN + 1] = text
		end
		return secure(s, btn)
	end
end
local DUIT = NS.DUI or DaylightUI
local API = NS.API or (DUIT and DUIT.API)
local GLOW = {}
local oldGlow = API.GlowAround
API.GlowAround = function(frame, on, opts)
	GLOW[frame] = on ~= false and (opts and opts.style or "?") or nil
	return true
end

WORLD.fishing, WORLD.level, WORLD.lure, WORLD.lureEnd, WORLD.inv[1] = 60, 60, 60, 0, nil
for i = 1, WORLD.size do WORLD.bags[0][i] = nil end
WORLD.bags[0][1], WORLD.bags[0][2], WORLD.bags[0][3] = 6530, 6530, 291005
WORLD.bags[0][4], WORLD.bags[0][5], WORLD.bags[0][6] = 4594, 4594, 8957
SetOpt("baitToUse", "auto")
SetOpt("foodToUse", "auto")
SetOpt("autoReapply", false)
SetOpt("autoEat", false)
F.Toggle(true)
RunTimers(1)
local menu, shown, cast = F.TourParts()
local food = _G.DaylightFishingFood
local function Macro() return tostring(cast:GetAttribute("macrotext")) end
-- The word under the cast button, without the key before it ("SPACE · Eat": Core.lua cast.Say).
local function State()
	local t = tostring(cast.state:GetText() or "")
	local key = F.TourParts and select(4, F.TourParts())
	if key then t = t:gsub("^" .. key:gsub("%p", "%%%0") .. " · ", "") end
	return t
end
Check("the Food button shows", food ~= nil and food:IsShown())
if not (food and food:IsShown()) then return fails, report end
local function X(b) local _, _, _, x = b:GetPoint(1) return x or 0 end
local ids, first = {}, true
for _, b in ipairs(shown) do
	ids[b.itemID] = true
	if X(b) <= X(food) then first = false end
end
Check("the Food button first in the row", first)
Check("the baits all still there after it", #shown == 2 and ids[6530] and ids[291005], #shown)
Check("it shows the best food (Spinefin Halibut)", food.food and food.food.id == 8957 and food.shownID == 8957)
Check("its macro eats it", tostring(food:GetAttribute("macrotext")) == "/use item:8957", food:GetAttribute("macrotext"))

-- Left-click eats; right-click picks.
RAN = {}
food:Click("LeftButton")
Check("left-click: eats the food (one item use, no cast)", RAN[1] == "/use item:8957", RAN[1])
RAN = {}
food:Click("RightButton")
RunTimers(0.1)
local pick = _G.DaylightFishingBaitPick
Check("right-click: no secure action", #RAN == 0, RAN[1])
Check("right-click: the food pick opens", pick ~= nil and pick:IsShown())
if not (pick and pick:IsShown()) then return fails, report end
local function PickButtons()
	local list = {}
	for _, c in ipairs({ pick:GetChildren() }) do if c:IsShown() and c.ring then list[#list + 1] = c end end
	table.sort(list, function(a, b) return X(a) < X(b) end)
	return list
end
local buttons = PickButtons()
local byId = {}
for _, b in ipairs(buttons) do if b.entry then byId[b.entry.id] = b end end
Check("the pick: Best (Auto) and the 6 foods", #buttons == 7 and buttons[1].entry == nil, #buttons)
Check("the pick: best food first after Best (Filet of Redgill)", buttons[2] and buttons[2].entry and buttons[2].entry.id == 13930)
Check("the pick: Best ringed", buttons[1].ring[1]:IsShown())
Check("the pick: a food in the bags not dimmed", byId[4594] and byId[4594].icon:GetAlpha() == 1)
Check("the pick: a food not in the bags dimmed", byId[5476] and byId[5476].icon:GetAlpha() == 0.45)
local lines = {}
local oldAdd = GameTooltip.AddLine
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
local function Hover(b)
	for i = #lines, 1, -1 do lines[i] = nil end
	b:GetScript("OnEnter")(b)
	return table.concat(lines, "\n")
end
local tip = Hover(byId[4594])
Check("hover: the name", tip:find(L["Rockscale Cod"], 1, true) ~= nil, tip)
Check("hover: +12 Fishing, 15 min", tip:find(L["+%d Fishing, %d min"]:format(12, 15), 1, true) ~= nil, tip)
tip = Hover(byId[5476])
Check("hover: not in bags", tip:find(L["Not in bags."], 1, true) ~= nil, tip)
GameTooltip.AddLine = oldAdd
byId[4594]:Click("LeftButton")
RunTimers(1)
Check("a pick: it closes", not pick:IsShown())
Check("a pick: Food to Use is Rockscale Cod", tonumber(GetOpt("foodToUse")) == 4594, tostring(GetOpt("foodToUse")))
Check("a pick: the button eats it", tostring(food:GetAttribute("macrotext")) == "/use item:4594" and food.shownID == 4594)
food:Click("RightButton")
RunTimers(0.1)
buttons = PickButtons()
for _, b in ipairs(buttons) do if b.entry then byId[b.entry.id] = b end end
Check("opened again: the ring on Rockscale Cod", byId[4594].ring[1]:IsShown() and not buttons[1].ring[1]:IsShown())
Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
Check("a click elsewhere: closed", not pick:IsShown())

-- In a fight: no pick, said once.
WORLD.combat = true
WORLD.prints = {}
food:Click("RightButton")
food:Click("RightButton")
Check("fight: the food pick doesn't open", not pick:IsShown())
local said = 0
for _, line in ipairs(WORLD.prints) do if line:find(L["The food pick can't open in a fight."], 1, true) then said = said + 1 end end
Check("fight: said once", said == 1, said)
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(1)

-- Auto Eat.
Check("Auto Eat off: the cast button casts", Macro():find("^/cast ") ~= nil, Macro())
SetOpt("autoEat", true)
Check("Auto Eat on, no Well Fed: the cast button eats the food", Macro() == "/use item:4594", Macro())
Check("Auto Eat: it reads Eat", State() == L["Eat"], cast.state:GetText())
Check("Auto Eat: the key named before it", cast.state:GetText() == L["%s · %s"]:format(select(4, F.TourParts()) or "?", L["Eat"]), cast.state:GetText())
RAN = {}
cast:Click("LeftButton")
Check("a press only eats (no cast in it)", RAN[1] == "/use item:4594" and not RAN[1]:find("/cast", 1, true), RAN[1])
AURAS[1249511] = { spellId = 1249511, auraInstanceID = 70 }
Fire("UNIT_AURA", "player", {})
RunTimers(0.1)
Check("eating: the press waits (empty macro, Eating)", Macro() == "" and State() == L["Eating"], Macro())
AURAS[1249511] = nil
WellFed(true)
Check("Well Fed: the cast is back", Macro():find("^/cast ") ~= nil and State() == L["Cast"], Macro())
WellFed(false)
Check("Well Fed gone: the food is back on the button", Macro() == "/use item:4594", Macro())
WORLD.combat = true
WellFed(true)
Check("fight: nothing swaps", Macro() == "/use item:4594", Macro())
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(1)
Check("fight over: it follows (cast)", Macro():find("^/cast ") ~= nil, Macro())
WellFed(false)

-- With Auto Reapply: the lure first, then the food, then the cast.
SetOpt("autoReapply", true)
Check("both on, no lure, no Well Fed: the lure first", Macro():find("/use item:291005", 1, true) ~= nil and State() == L["Bait"], Macro())
WORLD.lureEnd = GetTime() + 600
Fire("UNIT_INVENTORY_CHANGED", "player")
RunTimers(0.1)
Check("lure on: then the food", Macro() == "/use item:4594", Macro())
WellFed(true)
Check("both up: the cast", Macro():find("^/cast ") ~= nil, Macro())
SetOpt("autoReapply", false)

-- The food pick's switch: Auto Eat off and on, the comet; shift-right-click is a right-click.
Check("Auto Eat on: the comet on the Food button", GLOW[food.top] == "comet" and Food.CometOn() == food.top)
local oldShift = IsShiftKeyDown
IsShiftKeyDown = function() return true end
WORLD.prints = {}
food:Click("RightButton")
RunTimers(0.1)
IsShiftKeyDown = oldShift
Check("shift-right-click: the food pick opens", pick:IsShown())
Check("shift-right-click: Auto Eat unchanged", GetOpt("autoEat") == true, tostring(GetOpt("autoEat")))
local sw = pick.switch
Check("the pick: its switch, labeled", sw ~= nil and sw:IsShown() and pick.switchText:GetText() == L["Eat When Well Fed Ends"],
	pick.switchText and pick.switchText:GetText())
if sw then sw:Click("LeftButton") RunTimers(1) end
Check("switch: Auto Eat off", GetOpt("autoEat") == false, tostring(GetOpt("autoEat")))
Check("switch: the comet goes", GLOW[food.top] == nil and Food.CometOn() == nil)
if sw then sw:Click("LeftButton") RunTimers(1) end
Check("switch again: on, the comet back", GetOpt("autoEat") == true and GLOW[food.top] == "comet")
Check("nothing said in the chat", #WORLD.prints == 0, table.concat(WORLD.prints, " / "))
pick:Hide()
local tipLines = {}
local oldTipAdd = GameTooltip.AddLine
GameTooltip.AddLine = function(_, text) tipLines[#tipLines + 1] = tostring(text) end
food:GetScript("OnEnter")(food)
GameTooltip.AddLine = oldTipAdd
Check("the Food button's tooltip names no shift-right-click", not table.concat(tipLines, "\n"):find("Shift", 1, true), table.concat(tipLines, " | "))

-- The bars, first without the game's duration objects (the OnUpdate fallback): this harness's
-- objects answer any method, so the bars are told they have no SetTimerDuration.
local lureBar, foodBar = Food.Bars()
Check("both bars made", lureBar ~= nil and foodBar ~= nil)
if not (lureBar and foodBar) then return fails, report end
lureBar.SetTimerDuration, foodBar.SetTimerDuration = false, false
WellFed(false)
WellFed(true)
WORLD.lureEnd = GetTime() + 600
Fire("UNIT_INVENTORY_CHANGED", "player")
RunTimers(0.1)
Check("Well Fed: a bar under the Food button", foodBar:IsShown() and select(2, foodBar:GetPoint(1)) == food)
-- (The real geometry, from the anchors, for the sizes and the room under the row.)
REAL_GEOMETRY = true
Check("its width is the button's", math.abs((foodBar:GetWidth() or 0) - food:GetWidth()) < 0.01, foodBar:GetWidth())
Check("its height 2-3 px", foodBar:GetHeight() >= 2 and foodBar:GetHeight() <= 3, foodBar:GetHeight())
Check("the lure's bar under the selected bait", lureBar:IsShown() and select(2, lureBar:GetPoint(1)) == menu.selected)
Check("its width is the bait's", menu.selected and math.abs((lureBar:GetWidth() or 0) - menu.selected:GetWidth()) < 0.01, lureBar:GetWidth())
-- (Under the row: below the buttons, above the catch line, inside the menu; the line's own bar sits under the catch line.)
Check("the bar clears the catch line", foodBar:GetBottom() > menu.catch:GetTop() and foodBar:GetTop() < food:GetBottom()
	and foodBar:GetBottom() > menu:GetBottom(), (foodBar:GetBottom() or 0) .. " / " .. (menu.catch:GetTop() or 0))
REAL_GEOMETRY = false
local _, max = foodBar:GetMinMaxValues()
Check("full at the start", math.abs(foodBar:GetValue() - 900) < 1 and max == 900, foodBar:GetValue())
local before = lureBar:GetValue()
RunTimers(300)
foodBar:GetScript("OnUpdate")(foodBar, 0.016)
Check("drains with the time (300 s later: 600 left)", math.abs(foodBar:GetValue() - 600) < 1, foodBar:GetValue())
lureBar:GetScript("OnUpdate")(lureBar, 0.016)
Check("the lure's bar drains", math.abs(lureBar:GetValue() - (before - 300)) < 1, before .. " -> " .. lureBar:GetValue())
WellFed(false)
Check("Well Fed gone: its bar hides", not foodBar:IsShown())
RunTimers(600)
Check("lure gone: its bar hides", not lureBar:IsShown())
local stopped = foodBar:GetScript("OnUpdate") == nil and lureBar:GetScript("OnUpdate") == nil
Check("no OnUpdate left running", stopped)

-- The game's own duration objects, when the status bar has SetTimerDuration.
local timed = {}
for _, bar in ipairs({ lureBar, foodBar }) do
	bar.SetTimerDuration = function(self, d, _, dir) timed[self] = { d = d, dir = dir } end
end
local oldDU = C_DurationUtil
C_DurationUtil = { CreateDuration = function()
	return { SetTimeFromEnd = function(s, e, t) s.ends, s.total = e, t end }
end }
DURS = {}
WellFed(true)
Check("duration object: Well Fed's from C_UnitAuras.GetAuraDuration", timed[foodBar] and timed[foodBar].d.aura == 77 and DURS[1] == 77)
Check("duration object: no OnUpdate on it", foodBar:GetScript("OnUpdate") == nil and foodBar:IsShown())
WORLD.lureEnd = GetTime() + 300
Fire("UNIT_INVENTORY_CHANGED", "player")
RunTimers(0.1)
local t = timed[lureBar]
Check("duration object: the lure's end and full length", t and math.abs(t.d.ends - (GetTime() + 300)) < 1 and t.d.total >= 300, t and t.d.total)
Check("duration object: drains (RemainingTime)", t and t.dir == (Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1))
C_DurationUtil = oldDU
lureBar.SetTimerDuration, foodBar.SetTimerDuration = nil, nil
WellFed(false)

-- No food in the bags: the button stays, dimmed, says so, eats nothing; the baits stay.
WORLD.bags[0][4], WORLD.bags[0][5], WORLD.bags[0][6] = nil, nil, nil
Fire("BAG_UPDATE_DELAYED")
RunTimers(1)
_, shown = F.TourParts()
Check("no food: the button still shows", food:IsShown())
Check("no food: dimmed", food.icon:GetAlpha() == 0.45)
Check("no food: eats nothing", food:GetAttribute("type") == nil and food.food == nil)
Check("no food: the baits stay", #shown == 2)
Check("no food: Auto Eat leaves the cast alone", Macro():find("^/cast ") ~= nil, Macro())
lines = {}
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
food:GetScript("OnEnter")(food)
GameTooltip.AddLine = oldAdd
Check("no food: the hover says so", table.concat(lines, "\n"):find(L["No fishing food in bags."], 1, true) ~= nil, table.concat(lines, " | "))

F.Toggle(false)
RunTimers(1)
Check("Fishing Mode off: the comet goes", Food.CometOn() == nil and GLOW[food.top] == nil)
-- Fishing Mode off: UNIT_AURA isn't heard any more (Food.Sync unregisters it): a Well Fed change
-- runs nothing (no SyncCast, no skill row).
do
	local syncs, oldSync = 0, F.SyncCast
	F.SyncCast = function(...) syncs = syncs + 1 return oldSync(...) end
	local skills, oldSkill = 0, NS.Parts.UpdateSkill
	NS.Parts.UpdateSkill = function(...) skills = skills + 1 return oldSkill(...) end
	WellFed(true)
	WellFed(false)
	F.SyncCast, NS.Parts.UpdateSkill = oldSync, oldSkill
	Check("Fishing Mode off: UNIT_AURA runs nothing", syncs == 0 and skills == 0, syncs .. "/" .. skills)
end

-- Food to Use's names not loaded yet: asked for, and the open options page drawn again as one comes.
do
	local oldName = C_Item.GetItemNameByID
	local names = {}
	C_Item.GetItemNameByID = function(id) return names[id] end
	local refreshed, oldRefresh = 0, NS.Host.RefreshOptions
	NS.Host.RefreshOptions = function(...) refreshed = refreshed + 1 if oldRefresh then return oldRefresh(...) end end
	local values = Food.Fill()
	Check("names not loaded: the short form", values[8957] == L["Spinefin Halibut"], values[8957])
	names[8957] = "Spinefin Halibut"
	Fire("ITEM_DATA_LOAD_RESULT", 8957, true)
	RunTimers(0.1)
	Check("a name comes (ITEM_DATA_LOAD_RESULT): the options drawn again", refreshed >= 1, refreshed)
	values = Food.Fill()
	Check("the loaded name shows", values[8957] == "Spinefin Halibut", values[8957])
	C_Item.GetItemNameByID, NS.Host.RefreshOptions = oldName, oldRefresh
	Food.Fill()
end

SetOpt("autoEat", false)
SetOpt("foodToUse", "auto")
API.GlowAround = oldGlow
report[#report + 1] = #fails == 0 and "food" or (#fails .. " problems")
return fails, report
