-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Bait to Use (Core.lua Fishing.ChosenBait, the "baitToUse" setting), standalone and on the fake
-- Daylight UI. Fishing 60; in the bags: Aquadynamic Fish Attractor (6533, needs 100), Nightcrawlers
-- (6530), Camper's Lure (291005, the best usable) and "Secret" Bait (268880); Apply Bait bound to F.
--  * Best (Auto): the key's macro and the marked bait are Camper's Lure, as before; no note;
--  * Nightcrawlers picked: the macro and the mark are Nightcrawlers;
--  * Bright Baubles picked (not in bags): Camper's Lure, and its tooltip says "not in bags";
--  * the Fish Attractor picked (skill 60 < 100): Camper's Lure, and its tooltip says "skill too low";
--  * the Wide-Brimmed Fishing Hat: offered and used ("/use 1") only while worn, never from the bags;
--    Best (Auto) takes it over Shiny Bauble / "Secret" Bait, not over Nightcrawlers; picked but not
--    worn: the best, and the tooltip says "not worn";
--  * a pick changed in a fight leaves the macro as it was; the fight's end sets it;
--  * the choices: Best (Auto) first, then every bait best first; a name not loaded yet, or too wide
--    for the closed box, shows our short form (its full name in the hover text); a bait above the
--    skill is gray and the hover text says the skill it needs; every choice fits the box;
--  * standalone: the Bait to Use row shows on the Fishing page. (On Daylight UI: its real options
--    window, test_baitpick_dui.lua.)
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end

local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.ChosenBait) == "function" and type(F.BaitChoices) == "function")
if not (type(F) == "table" and F.ChosenBait and F.BaitChoices) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local L = NS.L

local function SetOpt(key, value)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, key, value) else GloweyHost.impl.Set(ADDON_NAME, key, value) end
	RunTimers(1)
end

local oldProf, oldInfo = GetProfessions, GetProfessionInfo
local oldInv, oldInstant = GetInventoryItemID, C_Item.GetItemInfoInstant
local oldName = C_Item.GetItemNameByID
local oldCombat = InCombatLockdown
InCombatLockdown = function() return COMBAT == true end
GetProfessions = function() return nil, nil, nil, 7 end
GetProfessionInfo = function() return "Fishing", 136245, 60, 150 end   -- Fishing 60 of 150
local POLE_ID = 6256
GetInventoryItemID = function(_, slot) if slot == 16 then return POLE_ID end end
C_Item.GetItemInfoInstant = function(item)
	if item == POLE_ID then return POLE_ID, "", "", "", "", 2, 20 end
	return oldInstant(item)
end
FAKE_BAITS[6533] = 2     -- Aquadynamic Fish Attractor (+100, Fishing 100)
FAKE_BAITS[6530] = 4     -- Nightcrawlers (+50, Fishing 50)
FAKE_BAITS[291005] = 1   -- Camper's Lure (+60, Fishing 50)
FAKE_BAITS[268880] = 3   -- "Secret" Bait (+25)
FAKE_BINDINGS[F.BAIT_BINDING] = "F"

-- The tooltip's lines, as a hover on the marked bait shows them.
local lines = {}
local oldAdd, oldSetItem = GameTooltip.AddLine, GameTooltip.SetItemByID
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
GameTooltip.SetItemByID = function() end

F.Toggle(true)
RunTimers(1)
F.Preview("test_baitpick", true)
RunTimers(1)
local key = _G.DaylightFishingBait

local function Marked()
	local _, shown = F.TourParts()
	for _, b in ipairs(shown or {}) do
		if b.keyText:IsShown() and b.keyText:GetText() == "F" then return b end
	end
end
local function Macro() return key and key:GetAttribute("macrotext") or "" end
local function Uses(id) return Macro():find("item:" .. id .. "\n", 1, true) ~= nil end
local function Tip(b)
	for i = #lines, 1, -1 do lines[i] = nil end
	local enter = b and b:GetScript("OnEnter")
	if enter then enter(b) end
	return table.concat(lines, "\n")
end
local MISSING = L["%s: not in bags, using Best."]:gsub("%%s", "")
local SKILL = L["%s: Fishing skill too low, using Best."]:gsub("%%s", "")

-- Best (Auto): as before.
SetOpt("baitToUse", "auto")
local m = Marked()
Check("Best (Auto): the key uses Camper's Lure", Uses(291005), Macro())
Check("Best (Auto): Camper's Lure is marked", m and m.itemID == 291005, m and m.itemID)
local tip = Tip(m)
Check("Best (Auto): no fallback note", not tip:find(MISSING, 1, true) and not tip:find(SKILL, 1, true), tip)

-- Nightcrawlers picked: used.
SetOpt("baitToUse", 6530)
m = Marked()
Check("Nightcrawlers picked: the key uses it", Uses(6530), Macro())
Check("Nightcrawlers picked: it is marked", m and m.itemID == 6530, m and m.itemID)
tip = Tip(m)
Check("Nightcrawlers picked: no fallback note", not tip:find(MISSING, 1, true) and not tip:find(SKILL, 1, true), tip)

-- Bright Baubles picked, none in bags: the best, said once.
SetOpt("baitToUse", 6532)
m = Marked()
Check("not in bags: the key uses Camper's Lure", Uses(291005), Macro())
Check("not in bags: Camper's Lure is marked", m and m.itemID == 291005, m and m.itemID)
tip = Tip(m)
local _, n = tip:gsub(MISSING:gsub("%p", "%%%0"), "")
Check("not in bags: the tooltip says so once", n == 1, tip)

-- The Fish Attractor picked at Fishing 60: the best, said once.
SetOpt("baitToUse", 6533)
m = Marked()
Check("skill too low: the key uses Camper's Lure", Uses(291005), Macro())
Check("skill too low: Camper's Lure is marked", m and m.itemID == 291005, m and m.itemID)
tip = Tip(m)
_, n = tip:gsub(SKILL:gsub("%p", "%%%0"), "")
Check("skill too low: the tooltip says so once", n == 1, tip)
-- At Fishing 100 the same pick is taken.
GetProfessionInfo = function() return "Fishing", 136245, 100, 150 end
F.SyncBaitKey()
Check("skill reached: the key uses the Fish Attractor", Uses(6533), Macro())
GetProfessionInfo = function() return "Fishing", 136245, 60, 150 end
F.SyncBaitKey()

-- In a fight: the macro waits for the fight's end.
COMBAT = true
SetOpt("baitToUse", 6530)
Check("in a fight: the macro is left as it was", Uses(291005), Macro())
COMBAT = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(1)
Check("after the fight: the key uses Nightcrawlers", Uses(6530), Macro())

-- The Wide-Brimmed Fishing Hat (259846): a +25 lure used from the head slot ("/use 1"), offered
-- only while worn; one in the bags is never used (a use from the bags would put it on).
local HAT = 259846
local worn = false
GetInventoryItemID = function(_, slot)
	if slot == 16 then return POLE_ID end
	if slot == 1 and worn then return HAT end
end
local function Wear(on)
	worn = on
	Fire("PLAYER_EQUIPMENT_CHANGED", 1, not on)
	RunTimers(1)
end
local function Button(id)
	local _, shown = F.TourParts()
	for _, b in ipairs(shown or {}) do if b.itemID == id then return b end end
end
local function UsesHat() return Macro():find("/use [nocombat] 1\n", 1, true) ~= nil end
local NOTWORN = L["%s: not worn, using Best."]:gsub("%%s", "")
SetOpt("baitToUse", "auto")
-- In the bags only: not offered, not used.
FAKE_BAITS[HAT] = 1
Wear(false)
Check("hat in bags: not in the menu", Button(HAT) == nil)
Check("hat in bags: the key doesn't use it", not UsesHat() and not Macro():find(tostring(HAT), 1, true) and Uses(291005), Macro())
-- Worn, with only Shiny Bauble and "Secret" Bait (+25 both) besides: Best (Auto) takes the hat.
FAKE_BAITS[6533], FAKE_BAITS[6530], FAKE_BAITS[291005] = nil, nil, nil
FAKE_BAITS[6529] = 5
Wear(true)
local hb = Button(HAT)
Check("hat worn: in the menu", hb ~= nil)
Check("hat worn: the menu's button uses the head slot, then the pole", hb and hb:GetAttribute("macrotext") == "/use 1\n/use 16", hb and hb:GetAttribute("macrotext"))
Check("hat worn: no count on its button", hb and (hb.count:GetText() or "") == "", hb and hb.count:GetText())
Check("Best (Auto): the worn hat over Shiny Bauble and \"Secret\" Bait", UsesHat(), Macro())
m = Marked()
Check("Best (Auto): the hat is marked", m and m.itemID == HAT, m and m.itemID)
-- Nightcrawlers (+50) in the bags: Best (Auto) takes them over the hat.
FAKE_BAITS[6530] = 4
Fire("BAG_UPDATE_DELAYED")
RunTimers(1)
Check("Best (Auto): Nightcrawlers over the worn hat", Uses(6530), Macro())
-- The hat picked: used while worn, over a better bait.
SetOpt("baitToUse", HAT)
Check("hat picked and worn: the key uses it", UsesHat(), Macro())
m = Marked()
tip = Tip(m)
Check("hat picked and worn: marked, no note", m and m.itemID == HAT and not tip:find(NOTWORN, 1, true), tip)
-- Picked but taken off (still in the bags): the best, and the tooltip says "not worn" once.
Wear(false)
Check("hat picked, not worn: the key uses Nightcrawlers", Uses(6530), Macro())
m = Marked()
Check("hat picked, not worn: Nightcrawlers are marked", m and m.itemID == 6530, m and m.itemID)
tip = Tip(m)
_, n = tip:gsub(NOTWORN:gsub("%p", "%%%0"), "")
Check("hat picked, not worn: the tooltip says not worn once", n == 1 and not tip:find(MISSING, 1, true), tip)
SetOpt("baitToUse", "auto")
FAKE_BAITS[HAT], FAKE_BAITS[6529], FAKE_BAITS[6530] = nil, nil, nil
GetInventoryItemID = function(_, slot) if slot == 16 then return POLE_ID end end
FAKE_BAITS[6533], FAKE_BAITS[6530], FAKE_BAITS[291005] = 2, 4, 1
Fire("BAG_UPDATE_DELAYED")
RunTimers(1)

-- The choices. (The stand-in measures 7 px a byte: a name over 15 letters doesn't fit the box.)
local names = {}
C_Item.GetItemNameByID = function(id) return names[id] end
local function Bare(t) return (tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local values, order = F.BaitChoices()
Check("choices: Best (Auto) first", order[1] == "auto" and values.auto == L["Best (Auto)"], tostring(order[1]) .. "=" .. tostring(values.auto))
Check("choices: every bait, best first", #order == 10 and order[2] == 6533 and order[10] == 6529, table.concat(order, ","))
Check("choices: a name not loaded shows the short form", values[6530] == L["Nightcrawlers"], values[6530])
Check("choices: a bait above the skill is gray, no words added", values[6533] ~= Bare(values[6533]) and Bare(values[6533]) == L["Fish Attractor"], values[6533])
Check("choices: a usable bait is not gray", values[291005] == Bare(values[291005]), values[291005])
names[6530] = "Nightcrawlers"
names[6533] = "Aquadynamic Fish Attractor"
Fire("ITEM_DATA_LOAD_RESULT", 6530, true)
values = F.BaitChoices()
Check("choices: a loaded name that fits shows whole", values[6530] == "Nightcrawlers", values[6530])
Check("choices: a loaded name too wide shows the short form", Bare(values[6533]) == L["Fish Attractor"], values[6533])
local desc = F.BaitDesc() or ""
Check("hover text: the full name of the short one", desc:find(L["%s: %s"]:format(L["Fish Attractor"], "Aquadynamic Fish Attractor"), 1, true) ~= nil, desc)
Check("choices: the fishing hat, after the +50s, before the +25 baits", (function()
	local at = {}
	for i, k in ipairs(order) do at[k] = i end
	return at[259846] and at[259846] > at[6811] and at[259846] < at[268880]
end)(), table.concat(order, ","))
names[259846] = "Wide-Brimmed Fishing Hat"
values = F.BaitChoices()
Check("choices: the fishing hat in short", Bare(values[259846]) == L["Fishing Hat"], values[259846])
Check("hover text: the skill the gray ones need", desc:find(" 100.", 1, true) ~= nil and not desc:find("50", 1, true), desc)
-- (Every short form and Best (Auto), in all six languages, measured in the real fonts: run.py check_fit.)
-- At Fishing 100 nothing is gray, and the hover text says no skill.
GetProfessionInfo = function() return "Fishing", 136245, 100, 150 end
values = F.BaitChoices()
local grays = 0
for _, k in ipairs(order) do if values[k] ~= Bare(values[k]) then grays = grays + 1 end end
Check("at Fishing 100: no gray choice", grays == 0, grays)
desc = F.BaitDesc() or ""
Check("at Fishing 100: the hover text names no skill", not desc:find("Gray", 1, true) and desc:find(L["Apply Bait"], 1, true) ~= nil, desc)
GetProfessionInfo = function() return "Fishing", 136245, 60, 150 end

-- The row on the options page (standalone: Glowey's own settings window).
local G = NS.Guide
if MODE ~= "standalone" then
	Note("options row: on the real Daylight UI (test_baitpick_dui.lua)")
elseif G and G.OpenOption and G.OptionRow then
	G.OpenOption("fishing", "baitToUse")
	RunTimers(2)
	local r = G.OptionRow("baitToUse", L["Bait to Use"])
	Check("Bait to Use: a shown row on the Fishing page", r ~= nil and r:IsVisible())
	if G.CloseOptions then G.CloseOptions() end
	RunTimers(2)
else
	Check("Guide.OpenOption / OptionRow present", false)
end

-- Back as it was.
SetOpt("baitToUse", "auto")
F.Preview("test_baitpick", false)
F.Toggle(false)
RunTimers(1)
GameTooltip.AddLine, GameTooltip.SetItemByID = oldAdd, oldSetItem
GetProfessions, GetProfessionInfo = oldProf, oldInfo
GetInventoryItemID, C_Item.GetItemInfoInstant = oldInv, oldInstant
C_Item.GetItemNameByID = oldName
InCombatLockdown = oldCombat
COMBAT = nil
FAKE_BAITS[6533], FAKE_BAITS[6530], FAKE_BAITS[291005], FAKE_BAITS[268880] = nil, nil, nil, nil
FAKE_BINDINGS[F.BAIT_BINDING] = nil
Note(#fails == 0 and "bait to use" or (#fails .. " problems"))
return fails, report
