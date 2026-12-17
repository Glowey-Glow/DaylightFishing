-- luacheck: ignore 111 112 113 121 122 131 142 143
-- Correctness probe (research 2026-12-16, label "correct"; in the suite since the redesign's phase 2,
-- windows opened through ShowUIPanel as the client does): an NPC window opened while the UI is
-- faded (Fade the UI on, Fade To 0 = the defaults, "Stay faded while moving" on) must be seen.
-- Also: dying outside a fight (a fall, drowning) leaves Fishing Mode on and the UI faded.
-- Runs in hat_world.lua's world (pole in hand). Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end
local F = _G.DaylightFishing
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
-- (No tour while testing the fade: WantFade rests while one runs.)
if NS.Guide and NS.Guide.Running and NS.Guide.Running() then pcall(NS.Guide.Close) end
-- Frames step: every shown Core.lua OnUpdate gets `n` frames of 0.1 s, the clock moves too.
local function Step(n)
	for _ = 1, n do
		NOW = NOW + 0.1
		RunTimers(0)
		for f, file in pairs(MADE_BY) do
			local s = f.GetScript and f:GetScript("OnUpdate")
			if s and f:IsShown() and file == "@Core.lua" then s(f, 0.1) end
		end
	end
end
local function UIAlpha() return UIParent:GetAlpha() or 1 end

F.Toggle(true)
RunTimers(1)
Check("Fishing Mode on", F.IsActive())
-- (v1.13.2 offered its tour on the first Fishing Mode: closed, the quiet screen rests while one runs.)
if NS.Guide and NS.Guide.Running and NS.Guide.Running() then pcall(NS.Guide.Close) RunTimers(1) end
Step(60)
Note(string.format("UI alpha after standing still 6 s: %.2f", UIAlpha()))
Check("the UI faded (the setup this probe needs)", UIAlpha() < 0.05, UIAlpha())

-- 0. Standing still, faded: the world map (M) or the game menu (Escape) opens.
for _, name in ipairs({ "WorldMapFrame", "GameMenuFrame", "CharacterFrame" }) do
	local w = CreateFrame("Frame", name, UIParent)
	w:Hide()
	w.SetIgnoreParentAlpha = function(s, v) s.__ign = v end
	-- (Opened as the client opens them: ShowUIPanel, run.py's stand-in announces it as the game does.)
	ShowUIPanel(w)
	if name == "GameMenuFrame" and EventRegistry then EventRegistry:TriggerEvent("GameMenuFrame.Shown") end
	Step(10)
	local a = w.__ign and 1 or UIAlpha()
	Note(string.format("%s opened while faded: alpha %.2f", name, a))
	Check(name .. " opened while faded is seen", a > 0.9, string.format("%.2f", a))
	HideUIPanel(w)
	Step(5)
end

-- 1. Walk to a vendor (moving: stays faded with Stay Faded While Moving on), talk to it.
local speed = 7
GetUnitSpeed = function() return speed end
Fire("PLAYER_STARTED_MOVING")
Step(10)
speed = 0
Fire("PLAYER_STOPPED_MOVING")
local merchant = CreateFrame("Frame", "MerchantFrame", UIParent)
merchant:Hide()
merchant.SetIgnoreParentAlpha = function(s, v) s.__ign = v end
merchant.IsIgnoringParentAlpha = function(s) return s.__ign == true end
merchant:Show()
-- (What the client sends as a vendor window opens on Forever: both are in its event list.)
Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5)
Fire("MERCHANT_SHOW")
Step(40)  -- (4 s at the vendor: browsing)
Note("merchant ign=" .. tostring(merchant.__ign) .. " ui=" .. UIAlpha())
local seen = merchant.__ign and 1 or UIAlpha()
Note(string.format("vendor window's alpha on screen: %.2f", seen))
Check("a vendor window opened while faded is seen", seen > 0.9, string.format("%.2f", seen))
merchant:Hide()
Fire("MERCHANT_CLOSED")
Step(40)

-- 2. Dying outside a fight (fall, drowning): Fishing Mode and the fade stay.
local dead = true
UnitIsDeadOrGhost = function() return dead end
UnitIsDead = function() return dead end
UnitIsGhost = function() return dead end
Fire("PLAYER_DEAD")
Step(10)
Note(string.format("dead: Fishing Mode %s, UI alpha %.2f", tostring(F.IsActive()), UIAlpha()))
Check("dying ends Fishing Mode or brings the UI back", (not F.IsActive()) or UIAlpha() > 0.9,
	string.format("active=%s alpha=%.2f", tostring(F.IsActive()), UIAlpha()))
-- a ghost running back
speed = 7
Fire("PLAYER_STARTED_MOVING")
Step(20)
Note(string.format("ghost running: UI alpha %.2f", UIAlpha()))
dead = false
speed = 0
if F.IsActive() then F.Toggle(false) end
RunTimers(2)
return fails, report
