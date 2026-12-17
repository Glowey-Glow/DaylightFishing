-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Auto Reapply (Core.lua Fishing.SyncCast, the bait pick's switch, Fishing.SyncComet), in
-- hat_world.lua's world, standalone and on the fake Daylight UI. Fishing 60; Nightcrawlers (6530)
-- and Camper's Lure (291005, the best) in the bags; no lure on the pole:
--  * off: the cast button casts ("/cast ...");
--  * on, no lure: the cast button (the fishing key clicks it) holds the bait's macro and reads
--    "Bait"; a press runs it; the lure coming on (UNIT_INVENTORY_CHANGED) gives the cast back; the
--    lure running out (the bait timer, no event) puts the bait back on the button;
--  * in a fight nothing swaps; it follows as the fight ends;
--  * the bait pick (right-click a bait) holds its switch, Reapply When It Runs Out: a click turns
--    the setting off and on, nothing said in the chat, and the comet (API.GlowAround "comet", on the
--    bait's overlay) comes and goes with it; shift-right-click does no more than a right-click and
--    no bait's tooltip names it (UX-05);
--  * the comet moves with the pick, and goes when Fishing Mode ends.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.SyncCast) == "function" and type(F.OpenBaitPick) == "function")
if not (type(F) == "table" and F.SyncCast and F.OpenBaitPick) then return fails, report end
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
-- The glow calls, on the API table Core.lua reads.
local DUIT = NS.DUI or DaylightUI
local API = NS.API or (DUIT and DUIT.API)
local GLOW = {}
local oldGlow = API.GlowAround
API.GlowAround = function(frame, on, opts)
	GLOW[frame] = on ~= false and (opts and opts.style or "?") or nil
	return true
end

WORLD.fishing, WORLD.lure, WORLD.lureEnd, WORLD.inv[1] = 60, 0, 0, nil
for i = 1, WORLD.size do WORLD.bags[0][i] = nil end
WORLD.bags[0][1], WORLD.bags[0][2], WORLD.bags[0][3] = 6530, 6530, 291005
SetOpt("baitToUse", "auto")
SetOpt("autoReapply", false)
F.Toggle(true)
RunTimers(1)
local _, _, cast = F.TourParts()
local function Macro() return tostring(cast:GetAttribute("macrotext")) end
-- The word under the cast button, without the key before it ("SPACE · Bait": Core.lua cast.Say).
local function State()
	local t = tostring(cast.state:GetText() or "")
	local key = select(4, F.TourParts())
	if key then t = t:gsub("^" .. key:gsub("%p", "%%%0") .. " · ", "") end
	return t
end
Check("off: the cast button casts", Macro():find("^/cast ") ~= nil, Macro())

SetOpt("autoReapply", true)
Check("on, no lure: the cast button puts the best bait on", Macro():find("/use item:291005", 1, true) ~= nil and Macro():find("/use 16", 1, true) ~= nil, Macro())
Check("on, no lure: it reads Bait", State() == L["Bait"], cast.state:GetText())
-- (The fishing key is a click on this button: UpdateBinding's SetOverrideBindingClick.)
local RAN = {}
local secure = SecureAction
SecureAction = function(s, btn)
	local a = s.__attr or {}
	if (a.type == "macro") then RAN[#RAN + 1] = a.macrotext end
	return secure(s, btn)
end
cast:Click("LeftButton")
SecureAction = secure
Check("a press runs the bait's macro", RAN[1] and RAN[1]:find("/use item:291005", 1, true) ~= nil, RAN[1])
WORLD.lure, WORLD.lureEnd = 60, GetTime() + 300
Fire("UNIT_INVENTORY_CHANGED", "player")
RunTimers(1)
Check("lure on: the cast is back", Macro():find("^/cast ") ~= nil and State() == L["Cast"], Macro())
RunTimers(310)
Check("lure ran out (the bait timer): the bait is back on the button", Macro():find("/use item:291005", 1, true) ~= nil, Macro())

-- A fight: nothing swaps; after it, it follows.
WORLD.combat = true
WORLD.lure, WORLD.lureEnd = 60, GetTime() + 300
Fire("UNIT_INVENTORY_CHANGED", "player")
RunTimers(1)
Check("fight: the button keeps what it had", Macro():find("/use item:291005", 1, true) ~= nil, Macro())
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(1)
Check("fight over: the cast is back", Macro():find("^/cast ") ~= nil, Macro())
WORLD.lure, WORLD.lureEnd = 0, 0
Fire("UNIT_INVENTORY_CHANGED", "player")
RunTimers(1)

-- The selected bait (Camper's Lure, the best), its comet, shift-right-click.
local menu = _G.DaylightFishingMenu
local _, shown = F.TourParts()
local camp, crawl
for _, b in ipairs(shown) do
	if b.itemID == 291005 then camp = b elseif b.itemID == 6530 then crawl = b end
end
Check("the selected bait is Camper's Lure", menu.selected == camp)
Check("the comet on it, Daylight's comet style", camp and GLOW[camp.top] == "comet" and F.CometOn() == camp.top)
local lines = {}
local oldAdd = GameTooltip.AddLine
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
camp:GetScript("OnEnter")(camp)
crawl:GetScript("OnEnter")(crawl)
Check("no bait's tooltip names a shift-right-click", not table.concat(lines, "\n"):find("Shift", 1, true), table.concat(lines, " | "))
GameTooltip.AddLine = oldAdd

-- Shift-right-click: the pick, as a right-click; the setting stays.
local oldShift = IsShiftKeyDown
IsShiftKeyDown = function() return true end
WORLD.prints = {}
camp:Click("RightButton")
RunTimers(0.1)
IsShiftKeyDown = oldShift
local pick = _G.DaylightFishingBaitPick
Check("shift-right-click: the bait pick opens", pick ~= nil and pick:IsShown())
Check("shift-right-click: the setting unchanged", GetOpt("autoReapply") == true, tostring(GetOpt("autoReapply")))
-- The pick's switch.
local sw = pick and pick.switch
Check("the pick: its switch shows, labeled", sw ~= nil and sw:IsShown() and pick.switchText:GetText() == L["Reapply When It Runs Out"],
	pick and pick.switchText and pick.switchText:GetText())
Check("the pick: the switch reads on", sw ~= nil and sw.on == true)
Check("the pick: as wide as its words", pick ~= nil and pick:GetWidth() >= sw:GetWidth() + 6 + pick.switchText:GetStringWidth(),
	pick and pick:GetWidth())
if sw then sw:Click("LeftButton") RunTimers(1) end
Check("switch: Auto Reapply off", GetOpt("autoReapply") == false, tostring(GetOpt("autoReapply")))
Check("switch: it reads off", sw ~= nil and sw.on == false)
Check("switch: the comet goes", GLOW[camp.top] == nil and F.CometOn() == nil)
Check("switch: the cast casts again", Macro():find("^/cast ") ~= nil, Macro())
if sw then sw:Click("LeftButton") RunTimers(1) end
Check("switch again: on, comet back", GetOpt("autoReapply") == true and GLOW[camp.top] == "comet")
Check("nothing said in the chat", #WORLD.prints == 0, table.concat(WORLD.prints, " / "))
if pick then pick:Hide() end
camp:Click("RightButton")
RunTimers(0.1)
Check("plain right-click: the bait pick opens", pick and pick:IsShown())
if pick then pick:Hide() end
Check("plain right-click: the setting unchanged", GetOpt("autoReapply") == true)

-- The pick changes: the comet moves.
SetOpt("baitToUse", 6530)
Check("pick Nightcrawlers: the comet moves to it", F.CometOn() == crawl.top and GLOW[crawl.top] == "comet" and GLOW[camp.top] == nil)
Check("pick Nightcrawlers: the cast button holds it", Macro():find("/use item:6530", 1, true) ~= nil, Macro())

F.Toggle(false)
RunTimers(1)
Check("Fishing Mode off: the comet goes", F.CometOn() == nil and GLOW[crawl.top] == nil)

SetOpt("autoReapply", false)
SetOpt("baitToUse", "auto")
API.GlowAround = oldGlow
report[#report + 1] = #fails == 0 and "auto reapply" or (#fails .. " problems")
return fails, report
