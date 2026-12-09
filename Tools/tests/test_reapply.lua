-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Auto Reapply (Core.lua Fishing.SyncCast, Fishing.ToggleReapply, Fishing.SyncComet), in
-- hat_world.lua's world, standalone and on the fake Daylight UI. Fishing 60; Nightcrawlers (6530)
-- and Camper's Lure (291005, the best) in the bags; no lure on the pole:
--  * off: the cast button casts ("/cast ...");
--  * on, no lure: the cast button (the fishing key clicks it) holds the bait's macro and reads
--    "Bait"; a press runs it; the lure coming on (UNIT_INVENTORY_CHANGED) gives the cast back; the
--    lure running out (the bait timer, no event) puts the bait back on the button;
--  * in a fight nothing swaps; it follows as the fight ends;
--  * shift-right-click on the selected bait toggles the setting (said once each), and the comet
--    (API.GlowAround "comet", on the bait's overlay) comes and goes with it; plain right-click still
--    opens the bait pick; the hint is in that bait's tooltip only;
--  * the comet moves with the pick, and goes when Fishing Mode ends.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.SyncCast) == "function" and type(F.ToggleReapply) == "function")
if not (type(F) == "table" and F.SyncCast and F.ToggleReapply) then return fails, report end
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
Check("off: the cast button casts", Macro():find("^/cast ") ~= nil, Macro())

SetOpt("autoReapply", true)
Check("on, no lure: the cast button puts the best bait on", Macro():find("/use item:291005", 1, true) ~= nil and Macro():find("/use 16", 1, true) ~= nil, Macro())
Check("on, no lure: it reads Bait", cast.state:GetText() == L["Bait"], cast.state:GetText())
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
Check("lure on: the cast is back", Macro():find("^/cast ") ~= nil and cast.state:GetText() == L["Cast"], Macro())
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
local hint = L["Shift-right-click: %s on or off."]:sub(1, 18)
camp:GetScript("OnEnter")(camp)
Check("the hint in the selected bait's tooltip", table.concat(lines, "\n"):find(hint, 1, true) ~= nil, table.concat(lines, " | "))
lines = {}
crawl:GetScript("OnEnter")(crawl)
Check("no hint on another bait", table.concat(lines, "\n"):find(hint, 1, true) == nil)
GameTooltip.AddLine = oldAdd

local oldShift = IsShiftKeyDown
IsShiftKeyDown = function() return true end
WORLD.prints = {}
camp:Click("RightButton")
RunTimers(1)
Check("shift-right-click: Auto Reapply off", GetOpt("autoReapply") == false, tostring(GetOpt("autoReapply")))
Check("shift-right-click: the comet goes", GLOW[camp.top] == nil and F.CometOn() == nil)
Check("shift-right-click: the cast casts again", Macro():find("^/cast ") ~= nil, Macro())
local pick = _G.DaylightFishingBaitPick
Check("shift-right-click: no bait pick", not (pick and pick:IsShown()))
camp:Click("RightButton")
RunTimers(1)
Check("shift-right-click again: on, comet back", GetOpt("autoReapply") == true and GLOW[camp.top] == "comet")
local said = {}
for _, line in ipairs(WORLD.prints) do said[#said + 1] = line end
Check("said once each: Off, then On", #said == 2 and said[1]:find(L["Off"], 1, true) and said[2]:find(L["On"], 1, true), table.concat(said, " / "))
IsShiftKeyDown = oldShift
camp:Click("RightButton")
RunTimers(0.1)
pick = _G.DaylightFishingBaitPick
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

-- The row on the options page (standalone: Glowey's own settings window).
local G = NS.Guide
if MODE ~= "standalone" then
	report[#report + 1] = "options row: on the real Daylight UI (test_hat_dui.lua)"
elseif G and G.OpenOption and G.OptionRow then
	G.OpenOption("fishing", "autoReapply")
	RunTimers(2)
	local r = G.OptionRow("autoReapply", L["Auto Reapply"])
	Check("Auto Reapply: a shown row on the Fishing page", r ~= nil and r:IsVisible())
	if G.CloseOptions then G.CloseOptions() end
	RunTimers(2)
end

SetOpt("autoReapply", false)
SetOpt("baitToUse", "auto")
API.GlowAround = oldGlow
report[#report + 1] = #fails == 0 and "auto reapply" or (#fails .. " problems")
return fails, report
