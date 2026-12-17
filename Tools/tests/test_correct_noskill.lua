-- luacheck: ignore 111 112 113 121 122 131 142 143
-- Correctness probe (research 2026-12-16, "correct"): Fishing not learned (never, or unlearned).
-- The Fishing Pole (6256) asks no skill to wear (ItemSparse 6256: RequiredSkill 0, RequiredLevel 0),
-- so a character without Fishing can hold one. Fishing Mode should not take over the screen, the
-- sound and the key for a spell the character doesn't have.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end
local F = _G.DaylightFishing
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
if F.IsActive() then F.Toggle(false) RunTimers(2) end
WORLD.fishing = nil
WORLD.inv[16] = 2002
WORLD.bags[0][1] = POLE_ID
WORLD.prints = {}
RunTimers(1)
-- 1. A pole put on by hand (Auto Mode, on by default).
C_Item.EquipItemByName(POLE_ID, 16)
RunTimers(2)
Note("no Fishing, pole put on by hand: Fishing Mode " .. tostring(F.IsActive()))
Check("no Fishing: putting a pole on doesn't start Fishing Mode", not F.IsActive())
if F.IsActive() then F.Toggle(false) RunTimers(2) end
-- 2. /fish (or the key, or the minimap button).
WORLD.prints = {}
F.Toggle(true)
RunTimers(2)
Note("no Fishing, /fish: Fishing Mode " .. tostring(F.IsActive()) .. "; chat: " .. table.concat(WORLD.prints, " | "))
Check("no Fishing: /fish doesn't start Fishing Mode (it says why)", not F.IsActive())
if F.IsActive() then F.Toggle(false) RunTimers(2) end
WORLD.fishing = 60
return fails, report
