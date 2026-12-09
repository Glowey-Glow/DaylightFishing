-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The bait pick (Core.lua Fishing.OpenBaitPick): right-click a bait in the fishing menu, in
-- hat_world.lua's world, standalone and on the fake Daylight UI. Fishing 60; Nightcrawlers (6530)
-- and Camper's Lure (291005) in the bags; Apply Bait bound to F.
--  * left-click still uses the bait (the secure macro runs); right-click runs no secure action
--    ("type2" = "", the game's ATTRIBUTE_NOOP) and opens the pick above the button;
--  * the pick: Best (Auto) first, then every bait best first (10); the ones not usable now dimmed;
--    the current pick (Best) ringed;
--  * hover: the bait's name and "+50 Fishing, 10 min"; one not in the bags says so;
--  * a click on Nightcrawlers: the pick closes, Bait to Use is Nightcrawlers, the Apply Bait mark
--    and macro move to it; opened again, its ring moved;
--  * Escape (the game's CloseSpecialWindows over UISpecialFrames) and a click elsewhere
--    (GLOBAL_MOUSE_DOWN) close it; so does Fishing Mode ending;
--  * in a fight: it doesn't open, one chat line, no secure attribute touched.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.OpenBaitPick) == "function")
if not (type(F) == "table" and F.OpenBaitPick) then return fails, report end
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

-- The macros the game's secure buttons run, by the clicked mouse button (SecureTemplates.lua:
-- "type2"/"macrotext2" before "type"/"macrotext"; "" is no action).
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

WORLD.fishing = 60
WORLD.inv[1] = nil
for i = 1, WORLD.size do WORLD.bags[0][i] = nil end
WORLD.bags[0][1], WORLD.bags[0][2], WORLD.bags[0][3] = 6530, 6530, 291005
FAKE_BINDINGS[F.BAIT_BINDING] = "F"
SetOpt("baitToUse", "auto")
F.Toggle(true)
RunTimers(1)
local _, shown = F.TourParts()
local crawl
for _, b in ipairs(shown or {}) do if b.itemID == 6530 then crawl = b end end
Check("Nightcrawlers in the menu", crawl ~= nil)
if not crawl then return fails, report end

-- Left-click: the bait goes on, as before. Right-click: no secure action, the pick opens.
RAN = {}
crawl:Click("LeftButton")
Check("left-click: the bait's macro runs", RAN[1] and RAN[1]:find("/use item:6530", 1, true) ~= nil, RAN[1])
RAN = {}
crawl:Click("RightButton")
RunTimers(0.1)
local pick = _G.DaylightFishingBaitPick
Check("right-click: no secure action", #RAN == 0, RAN[1])
Check("right-click: the pick opens", pick ~= nil and pick:IsShown())
if not (pick and pick:IsShown()) then return fails, report end

local function PickButtons()
	local list = {}
	for _, c in ipairs({ pick:GetChildren() }) do
		if c:IsShown() and c.ring then list[#list + 1] = c end
	end
	table.sort(list, function(a, b)
		local _, _, _, ax = a:GetPoint(1)
		local _, _, _, bx = b:GetPoint(1)
		return (ax or 0) < (bx or 0)
	end)
	return list
end
local function Ringed(b) return b.ring[1]:IsShown() end
local buttons = PickButtons()
Check("the pick: Best (Auto) and 9 baits", #buttons == 10, #buttons)
Check("the pick: Best (Auto) first", buttons[1] and buttons[1].bait == nil)
Check("the pick: best bait next (Fish Attractor)", buttons[2] and buttons[2].bait and buttons[2].bait.id == 6533)
local byId = {}
for _, b in ipairs(buttons) do if b.bait then byId[b.bait.id] = b end end
Check("the pick: Best ringed", buttons[1] and Ringed(buttons[1]))
Check("the pick: a bait in the bags is not dimmed", byId[6530] and (byId[6530].icon:GetAlpha() or 1) == 1)
Check("the pick: a bait not in the bags is dimmed", byId[6532] and byId[6532].icon:GetAlpha() == 0.45, byId[6532] and byId[6532].icon:GetAlpha())

-- Hover.
local lines = {}
local oldAdd = GameTooltip.AddLine
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
local function Hover(b)
	for i = #lines, 1, -1 do lines[i] = nil end
	b:GetScript("OnEnter")(b)
	return table.concat(lines, "\n")
end
local tip = Hover(byId[6530])
Check("hover: the name (short while not loaded)", tip:find(L["Nightcrawlers"], 1, true) ~= nil, tip)
Check("hover: +50 Fishing, 10 min", tip:find(L["+%d Fishing, %d min"]:format(50, 10), 1, true) ~= nil, tip)
tip = Hover(byId[6532])
Check("hover: not in bags", tip:find(L["Not in bags."], 1, true) ~= nil, tip)
tip = Hover(byId[6533])
Check("hover: the skill it needs", tip:find(L["Needs Fishing %d."]:format(100), 1, true) ~= nil, tip)
tip = Hover(buttons[1])
Check("hover: Best (Auto)", tip:find(L["Best (Auto)"], 1, true) ~= nil, tip)
GameTooltip.AddLine = oldAdd

-- A pick.
byId[6530]:Click("LeftButton")
RunTimers(1)
Check("pick: it closes", not pick:IsShown())
Check("pick: Bait to Use is Nightcrawlers", tonumber(GetOpt("baitToUse")) == 6530, tostring(GetOpt("baitToUse")))
_, shown = F.TourParts()
local marked
for _, b in ipairs(shown) do if b.keyText:IsShown() then marked = b end end
Check("pick: the Apply Bait mark moved to it", marked and marked.itemID == 6530, marked and marked.itemID)
local key = _G.DaylightFishingBait
Check("pick: the Apply Bait macro uses it", key and tostring(key:GetAttribute("macrotext")):find("item:6530", 1, true) ~= nil)
crawl:Click("RightButton")
RunTimers(0.1)
buttons = PickButtons()
for _, b in ipairs(buttons) do if b.bait then byId[b.bait.id] = b end end
Check("opened again: the ring moved to Nightcrawlers", Ringed(byId[6530]) and not Ringed(buttons[1]))

-- Escape, then a click elsewhere, then Fishing Mode ending.
local listed = false
for _, name in pairs(UISpecialFrames) do if name == "DaylightFishingBaitPick" then listed = true end end
Check("Escape: listed in UISpecialFrames", listed)
for _, name in pairs(UISpecialFrames) do   -- (the game's CloseSpecialWindows)
	local f = _G[name]
	if f and f:IsShown() then f:Hide() end
end
Check("Escape: closed", not pick:IsShown())
crawl:Click("RightButton")
RunTimers(0.1)
Check("opened again", pick:IsShown())
Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
Check("a click elsewhere: closed", not pick:IsShown())
crawl:Click("RightButton")
RunTimers(0.1)
crawl:Click("RightButton")
Check("right-click on the same bait again: closed", not pick:IsShown())
crawl:Click("RightButton")
RunTimers(0.1)
F.Toggle(false)
RunTimers(1)
Check("Fishing Mode off: closed", not pick:IsShown())

-- In a fight.
F.Toggle(true)
RunTimers(1)
local attrs = {}
for k, v in pairs(crawl.__attr or {}) do attrs[k] = v end
WORLD.combat = true
WORLD.prints = {}
RAN = {}
crawl:Click("RightButton")
crawl:Click("RightButton")
Check("fight: doesn't open", not pick:IsShown())
local said = 0
for _, line in ipairs(WORLD.prints) do if line:find(L["The bait pick can't open in a fight."], 1, true) then said = said + 1 end end
Check("fight: said once", said == 1, said)
local same = true
for k, v in pairs(crawl.__attr or {}) do if attrs[k] ~= v then same = false end end
for k, v in pairs(attrs) do if (crawl.__attr or {})[k] ~= v then same = false end end
Check("fight: no secure attribute touched, no action", same and #RAN == 0)
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(1)

SetOpt("baitToUse", "auto")
if F.IsActive() then F.Toggle(false) end
RunTimers(1)
FAKE_BINDINGS[F.BAIT_BINDING] = nil
report[#report + 1] = #fails == 0 and "bait pick" or (#fails .. " problems")
return fails, report
