-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Safety (Safety.lua, Core.lua Enter / Login), in hat_world.lua's small world, standalone and on the
-- fake Daylight UI. run.py starts it with a settings file holding Mastercraft's old switch and
-- another plugin's guide busy (SAFETY_SAVED), so v1.13.2's first-run key box keeps asking again.
--  A  A /reload in Fishing Mode before the Fishing skill can be read: Fishing Mode doesn't start
--     without it; it starts once the skill lines come (SKILL_LINES_CHANGED). Still not learned
--     then: it stays off and is given up (nothing owed is kept "on").
--  C  Dying outside a fight (a fall, drowning): Fishing Mode ends, the UI is back, the weapons go
--     back on.
--  E  No function of the plugin's own files schedules itself again with C_Timer.After (the
--     no-polling rule; v1.13.2's first-run key box did, every 5 s for 10 minutes).
--  N1 Mastercraft's old "mastercraftFights" switch is gone from the plugin's settings file.
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end

local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.Toggle) == "function")
if not (type(F) == "table" and F.Toggle) then return fails, report end

-- E: every C_Timer.After from here on, with the function that asked for it.
local OWN = { ["@Core.lua"] = true, ["@Safety.lua"] = true, ["@Options.lua"] = true, ["@Food.lua"] = true,
	["@Open.lua"] = true, ["@FishingGuide.lua"] = true, ["@Clashes.lua"] = true }
local selfCalls = {}
do
	local after = C_Timer.After
	C_Timer.After = function(d, fn)
		local info = debug.getinfo(2, "Sf")
		if info and OWN[info.source] and info.func == fn then
			selfCalls[#selfCalls + 1] = info.source .. ":" .. tostring(info.linedefined)
		end
		return after(d, fn)
	end
end

local function Login()
	if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") else GloweyHost.impl.Fire("Login") end
	RunTimers(1)
end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local function Char()
	local _, c = next(DaylightFishingDB.chars or {})
	return c
end

-- N1
local own = _G.DaylightFishingSettings
Check("N1: Mastercraft's old switch dropped from the settings file",
	not (type(own) == "table" and type(own.values) == "table" and own.values.mastercraftFights ~= nil))

-- A: Fishing Mode was on at the /reload (char.active), the pole in hand, the skill not readable yet.
if F.IsActive() then F.Toggle(false) RunTimers(2) end
WORLD.inv[16] = POLE_ID
Char().active = true
WORLD.fishing = nil
WORLD.prints = {}
Login()
Note("reload, skill not read yet: Fishing Mode " .. tostring(F.IsActive()))
Check("A: no Fishing Mode before the skill can be read", not F.IsActive())
Check("A: no chat line while waiting", #WORLD.prints == 0, table.concat(WORLD.prints, " | "))
WORLD.fishing = 60
Fire("SKILL_LINES_CHANGED")
RunTimers(1)
Check("A: the skill lines came, Fishing learned: Fishing Mode back on", F.IsActive())
Check("A: ... and it stays on for the next skill line", (function() Fire("SKILL_LINES_CHANGED") RunTimers(1) return F.IsActive() end)())
F.Toggle(false)
RunTimers(2)
-- The same with Fishing not learned (unlearned): given up once the skill lines came.
Char().active = true
WORLD.inv[16] = POLE_ID
WORLD.fishing = nil
Login()
Fire("SKILL_LINES_CHANGED")
RunTimers(1)
Check("A: not learned: Fishing Mode stays off", not F.IsActive())
Check("A: not learned: nothing left marked on", Char().active == nil, tostring(Char().active))
WORLD.fishing = 60

-- C: dying outside a fight. Weapons in hand, the pole in the bags: Fishing Mode equips it.
WORLD.inv[16] = 2002
for i = 1, WORLD.size do WORLD.bags[0][i] = nil end
WORLD.bags[0][1] = POLE_ID
RunTimers(1)
F.Toggle(true)
RunTimers(2)
Check("C: Fishing Mode on, the pole in hand", F.IsActive() and WORLD.inv[16] == POLE_ID, tostring(WORLD.inv[16]))
-- (The quiet screen's watcher, a frame's OnUpdate: run here frame by frame, 0.1 s each, with the clock.)
local function Step(n)
	for _ = 1, n do
		NOW = NOW + 0.1
		RunTimers(0)
		for f, file in pairs(MADE_BY) do
			local fn = f.GetScript and f:GetScript("OnUpdate")
			if fn and f:IsShown() and file == "@Core.lua" then fn(f, 0.1) end
		end
	end
end
if NS.Guide and NS.Guide.Running and NS.Guide.Running() then pcall(NS.Guide.Stop) end
GetUnitSpeed = function() return 0 end
Step(60)
Check("C: the UI faded (standing still, Fade the UI on)", (UIParent:GetAlpha() or 1) < 0.05, UIParent:GetAlpha())
local dead = true
UnitIsDeadOrGhost = function() return dead end
Fire("PLAYER_DEAD")
RunTimers(2)
Note("dead: Fishing Mode " .. tostring(F.IsActive()) .. ", UI alpha " .. tostring(UIParent:GetAlpha()))
Check("C: dying ends Fishing Mode", not F.IsActive())
Check("C: the UI is back", (UIParent:GetAlpha() or 0) > 0.99, UIParent:GetAlpha())
Check("C: the weapon is back in hand", WORLD.inv[16] == 2002, tostring(WORLD.inv[16]))
dead = false
UnitIsDeadOrGhost = function() return false end

-- E
RunTimers(60)
Check("E: nothing of the plugin's schedules itself again", #selfCalls == 0, #selfCalls .. " times, " .. tostring(selfCalls[1]))
Note("self-scheduling calls: " .. #selfCalls)
return fails, report
