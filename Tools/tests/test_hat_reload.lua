-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Wear Fishing Hat across a /reload and a disconnect (run.py check_hat_reload, hat_world.lua).
--  PHASE "before":     the helmet (1001) on, the hat (259846) in the bags; Fishing Mode on: the hat
--                      goes on. Hands back the saved variables and the world (SAVED_OUT).
--  PHASE "reload":     the addon loaded fresh on them: Fishing Mode comes back (the pole in hand) with
--                      the hat still on and the helmet still owed; Fishing Mode off: the helmet is back.
--  PHASE "disconnect": the same, with the pole put away meanwhile: Fishing Mode doesn't come back, and
--                      the helmet goes back on at login.
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.Toggle) == "function")
if not (type(F) == "table" and F.Toggle) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local HELM, HAT = 1001, 259846
local function Char()
	local _, c = next(DaylightFishingDB.chars or {})
	return c
end

local function Dump(v)
	if type(v) == "table" then
		local out = {}
		for k, x in pairs(v) do
			if type(x) ~= "function" then
				out[#out + 1] = "[" .. Dump(k) .. "] = " .. Dump(x)
			end
		end
		return "{ " .. table.concat(out, ", ") .. " }"
	elseif type(v) == "string" then
		return string.format("%q", v)
	end
	return tostring(v)
end

if PHASE == "before" then
	WORLD.inv[1] = HELM
	WORLD.bags[0][1] = HAT
	F.Toggle(true)
	RunTimers(1)
	Check("before: the hat is on", WORLD.inv[1] == HAT, WORLD.inv[1])
	Check("before: the helmet is owed", Char() and type(Char().hat) == "table")
	WORLD.equips, WORLD.prints = {}, {}
	SAVED_OUT = "DaylightFishingDB = " .. Dump(DaylightFishingDB) .. "\nWORLD = " .. Dump(WORLD)
	report[#report + 1] = "Fishing Mode on, hat on, saved"
elseif PHASE == "reload" then
	Check("reload: Fishing Mode is back", F.IsActive())
	Check("reload: the hat still on", WORLD.inv[1] == HAT, WORLD.inv[1])
	Check("reload: the helmet still owed", Char() and type(Char().hat) == "table" and ID_OF(Char().hat.was) == HELM)
	F.Toggle(false)
	RunTimers(1)
	Check("reload, then Fishing Mode off: the helmet is back on", WORLD.inv[1] == HELM, WORLD.inv[1])
	Check("reload, then off: nothing owed", Char().hat == nil)
	report[#report + 1] = "helmet back after a /reload"
else
	RunTimers(1)
	Check("disconnect: Fishing Mode doesn't come back without the pole", not F.IsActive())
	Check("disconnect: the helmet is back on at login", WORLD.inv[1] == HELM, WORLD.inv[1])
	Check("disconnect: nothing owed", Char() and Char().hat == nil)
	report[#report + 1] = "helmet back at login"
end
return fails, report
