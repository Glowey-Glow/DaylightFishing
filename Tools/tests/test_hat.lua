-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Wear Fishing Hat (Core.lua Hat.Wear / Hat.Restore / Hat.Changed, the "wearHat" setting), in
-- hat_world.lua's small world, standalone and on the fake Daylight UI. A helmet (1001) on, the
-- Wide-Brimmed Fishing Hat (259846) in the bags, the pole in hand, Fishing 60:
--  * Fishing Mode on: the hat goes on, the helmet is owed (saved per character); it shows as a bait;
--  * Fishing Mode off: the helmet is back, nothing owed;
--  * no fishing hat in the bags, Fishing not learned, or the switch off: the head is left alone;
--  * a fight: Fishing Mode ends, no head equip is asked in the fight; the helmet goes back as it ends;
--  * a head item put on by hand in Fishing Mode stays at the end, and becomes the one owed;
--  * a bare head before: the hat goes into the bags; with them full it stays on, said once;
--  * the helmet gone (sold) by the end: the hat stays, quietly;
--  * the Worn Fishing Hat (7996) waits for level 15;
--  * the hats with passive Fishing (ItemSparse stat 117: Lucky 19972, Worn 7996) go on before the
--    Wide-Brimmed one (259846: no Fishing stat, only an on-use +25 lure), which goes on only when
--    neither passive hat can;
--  * Wear Fishing Hat turned on in Fishing Mode: the hat goes on at once; off: the replaced head
--    item comes back at once; in a fight, nothing changes on the head until it ends;
--  * standalone: the Wear Fishing Hat row shows on the Fishing page (on Daylight UI: test_hat_dui.lua).
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end

local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.Toggle) == "function")
if not (type(F) == "table" and F.Toggle) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local L = NS.L

local function SetOpt(key, value)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, key, value) else GloweyHost.impl.Set(ADDON_NAME, key, value) end
	RunTimers(1)
end
local function Char()
	local _, c = next(DaylightFishingDB.chars or {})
	return c
end
local HELM, HAT, OTHER = 1001, 259846, 2002

-- A fresh start: the helmet on, the bags as given.
local function Reset(head, bag)
	if F.IsActive() then F.Toggle(false) RunTimers(2) end
	WORLD.combat = false
	WORLD.inv[1] = head
	for i = 1, WORLD.size do WORLD.bags[0][i] = nil end
	for i, id in ipairs(bag or {}) do WORLD.bags[0][i] = id end
	WORLD.equips, WORLD.refused, WORLD.prints = {}, {}, {}
	WORLD.fishing, WORLD.level = 60, 60
	local c = Char()
	if c then c.hat = nil end
	RunTimers(1)
end
local function HeadAsked()
	local n = 0
	for _, e in ipairs(WORLD.equips) do if e.slot == 1 then n = n + 1 end end
	return n
end

-- 1. On and off.
Reset(HELM, { HAT })
F.Toggle(true)
RunTimers(1)
local c = Char()
Check("on: the fishing hat is worn", WORLD.inv[1] == HAT, WORLD.inv[1])
Check("on: the helmet is in the bags", BAG_HAS(HELM) ~= nil)
Check("on: the helmet is owed, saved per character", c and type(c.hat) == "table" and ID_OF(c.hat.was) == HELM,
	c and c.hat and tostring(c.hat.was))
local _, shown = F.TourParts()
local hatBait = false
for _, b in ipairs(shown or {}) do if b.itemID == HAT then hatBait = true end end
Check("on: the worn hat shows as a bait in the menu", hatBait)
F.Toggle(false)
RunTimers(1)
Check("off: the helmet is back on", WORLD.inv[1] == HELM, WORLD.inv[1])
Check("off: the hat is back in the bags", BAG_HAS(HAT) ~= nil)
Check("off: nothing owed", c and c.hat == nil)

-- 2. Nothing to do.
Reset(HELM, {})
F.Toggle(true) RunTimers(1)
Check("no hat in bags: the head is left alone", WORLD.inv[1] == HELM and HeadAsked() == 0)
F.Toggle(false) RunTimers(1)
Check("no hat in bags: still the helmet after", WORLD.inv[1] == HELM and HeadAsked() == 0)

Reset(HELM, { HAT })
WORLD.fishing = nil
F.Toggle(true) RunTimers(1)
Check("Fishing not learned: the head is left alone", WORLD.inv[1] == HELM and HeadAsked() == 0)
F.Toggle(false) RunTimers(1)

Reset(HELM, { HAT })
SetOpt("wearHat", false)
F.Toggle(true) RunTimers(1)
Check("switch off: the head is left alone", WORLD.inv[1] == HELM and HeadAsked() == 0)
F.Toggle(false) RunTimers(1)
SetOpt("wearHat", true)

-- 3. A fight ends Fishing Mode: nothing on the head changes in it, the helmet goes back after.
Reset(HELM, { HAT })
F.Toggle(true) RunTimers(1)
WORLD.equips = {}
WORLD.combat = true
Fire("PLAYER_REGEN_DISABLED")
RunTimers(2)
Check("fight: Fishing Mode ends", not F.IsActive())
Check("fight: no head equip asked in the fight", HeadAsked() == 0 and #WORLD.refused == 0, #WORLD.refused)
Check("fight: the hat stays on during it", WORLD.inv[1] == HAT, WORLD.inv[1])
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(2)
Check("fight over: the helmet is back on", WORLD.inv[1] == HELM, WORLD.inv[1])

-- 4. A head item put on by hand in Fishing Mode is respected, and remembered.
Reset(HELM, { HAT, OTHER })
F.Toggle(true) RunTimers(1)
C_Item.EquipItemByName(OTHER, 1)   -- (the player, a gear set, another addon)
RunTimers(1)
c = Char()
Check("hand swap: the new head item is the one owed", c and c.hat and ID_OF(c.hat.was) == OTHER, c and c.hat and tostring(c.hat.was))
WORLD.equips = {}
F.Toggle(false) RunTimers(1)
Check("hand swap: it stays on after, nothing put over it", WORLD.inv[1] == OTHER and HeadAsked() == 0, WORLD.inv[1])
-- ... and the fishing hat put back on by hand: the hand-picked one comes back.
Reset(HELM, { HAT, OTHER })
F.Toggle(true) RunTimers(1)
C_Item.EquipItemByName(OTHER, 1) RunTimers(1)
C_Item.EquipItemByName(HAT, 1) RunTimers(1)
F.Toggle(false) RunTimers(1)
Check("hand swap, then the hat again: the hand-picked one comes back", WORLD.inv[1] == OTHER, WORLD.inv[1])

-- 5. A bare head before.
Reset(nil, { HAT })
F.Toggle(true) RunTimers(1)
Check("bare head: the hat goes on", WORLD.inv[1] == HAT)
F.Toggle(false) RunTimers(1)
Check("bare head: the hat goes back into the bags", WORLD.inv[1] == nil and BAG_HAS(HAT) ~= nil, WORLD.inv[1])
Reset(nil, { HAT })
F.Toggle(true) RunTimers(1)
for i = 1, WORLD.size do WORLD.bags[0][i] = WORLD.bags[0][i] or 9000 + i end   -- the bags fill up
F.Toggle(false) RunTimers(1)
local said = 0
for _, line in ipairs(WORLD.prints) do if line:find(L["No bag space: the fishing hat stays on."], 1, true) then said = said + 1 end end
Check("bags full: the hat stays on", WORLD.inv[1] == HAT)
Check("bags full: said once", said == 1, said)
Check("bags full: nothing owed after", Char().hat == nil)

-- 6. The helmet sold meanwhile: the hat stays, no chat line, nothing owed.
Reset(HELM, { HAT })
F.Toggle(true) RunTimers(1)
BAG_TAKE(HELM)
WORLD.prints = {}
F.Toggle(false) RunTimers(1)
Check("helmet gone: the hat stays on, quietly", WORLD.inv[1] == HAT and #WORLD.prints == 0, #WORLD.prints)
Check("helmet gone: nothing owed", Char().hat == nil)

-- 7. The Worn Fishing Hat asks level 15 (ItemSparse 7996 RequiredLevel).
Reset(HELM, { 7996 })
WORLD.level = 12
F.Toggle(true) RunTimers(1)
Check("Worn Fishing Hat at level 12: not put on", WORLD.inv[1] == HELM)
F.Toggle(false) RunTimers(1)
WORLD.level = 60
F.Toggle(true) RunTimers(1)
Check("Worn Fishing Hat at level 60: put on", WORLD.inv[1] == 7996)
F.Toggle(false) RunTimers(1)
Check("Worn Fishing Hat: the helmet back", WORLD.inv[1] == HELM)

-- 7b. The order: a passive Fishing hat first, the Wide-Brimmed one only when none can go on.
Reset(HELM, { HAT, 19972 })
F.Toggle(true) RunTimers(1)
Check("Wide-Brimmed and Lucky in the bags: the Lucky Fishing Hat", WORLD.inv[1] == 19972, WORLD.inv[1])
F.Toggle(false) RunTimers(1)
Reset(HELM, { HAT, 7996 })
F.Toggle(true) RunTimers(1)
Check("Wide-Brimmed and Worn, level 60: the Worn Fishing Hat", WORLD.inv[1] == 7996, WORLD.inv[1])
F.Toggle(false) RunTimers(1)
Reset(HELM, { HAT, 7996, 19972 })
F.Toggle(true) RunTimers(1)
Check("all three: the Lucky Fishing Hat", WORLD.inv[1] == 19972, WORLD.inv[1])
F.Toggle(false) RunTimers(1)
Reset(HELM, { HAT, 7996 })
WORLD.level = 12
F.Toggle(true) RunTimers(1)
Check("Wide-Brimmed and Worn, level 12: the Wide-Brimmed one (no passive hat wearable)", WORLD.inv[1] == HAT, WORLD.inv[1])
F.Toggle(false) RunTimers(1)
WORLD.level = 60

-- 7c. Wear Fishing Hat turned on or off while Fishing Mode is on: at once, out of a fight.
Reset(HELM, { HAT })
SetOpt("wearHat", false)
F.Toggle(true) RunTimers(1)
Check("switch off: no hat", WORLD.inv[1] == HELM)
SetOpt("wearHat", true)
RunTimers(1)
Check("turned on in Fishing Mode: the hat goes on now", WORLD.inv[1] == HAT, WORLD.inv[1])
SetOpt("wearHat", false)
RunTimers(1)
Check("turned off in Fishing Mode: the helmet comes back now", WORLD.inv[1] == HELM and F.IsActive(), WORLD.inv[1])
Check("turned off: nothing owed after Fishing Mode", (function() F.Toggle(false) RunTimers(1) return WORLD.inv[1] == HELM end)(), WORLD.inv[1])
-- In a fight (the stand-in's lockdown, Fishing Mode still on): nothing on the head until it ends.
Reset(HELM, { HAT })
SetOpt("wearHat", false)
F.Toggle(true) RunTimers(1)
WORLD.equips, WORLD.refused = {}, {}
WORLD.combat = true
SetOpt("wearHat", true)
RunTimers(1)
Check("turned on in a fight: no head equip asked", HeadAsked() == 0 and #WORLD.refused == 0 and WORLD.inv[1] == HELM, HeadAsked())
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(1)
Check("the fight over, Fishing Mode on: the hat goes on", not F.IsActive() or WORLD.inv[1] == HAT, WORLD.inv[1])
F.Toggle(false) RunTimers(1)
Check("and the helmet back at the end", WORLD.inv[1] == HELM, WORLD.inv[1])
SetOpt("wearHat", true)

-- 8. The row on the options page (standalone: Glowey's own settings window).
local G = NS.Guide
if MODE ~= "standalone" then
	Note("options row: on the real Daylight UI (test_hat_dui.lua)")
elseif G and G.OpenOption and G.OptionRow then
	G.OpenOption("fishing", "wearHat")
	RunTimers(2)
	local r = G.OptionRow("wearHat", L["Wear Fishing Hat"])
	Check("Wear Fishing Hat: a shown row on the Fishing page", r ~= nil and r:IsVisible())
	if G.CloseOptions then G.CloseOptions() end
	RunTimers(2)
else
	Check("Guide.OpenOption / OptionRow present", false)
end

Reset(HELM, {})
Note(#fails == 0 and "wear fishing hat" or (#fails .. " problems"))
return fails, report
