-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The fishing menu's skill row with the bonus on (Core.lua FishingSkill's rankModifier, UpdateSkill,
-- Fishing.SkillTooltip), in hat_world.lua's world, standalone and on the fake Daylight UI. Fishing
-- 60 of 150:
--  * no bonus: "60 / 150", nothing after it;
--  * +100 from gear (SKILL_LINES_CHANGED): "60 / 150 (160)", the "(160)" in the accent color;
--  * a lure on (+25, UNIT_INVENTORY_CHANGED): the number follows; the lure running out: back to the
--    gear's bonus by the bait timer, no event needed;
--  * the skill's tooltip: "Fishing 60, +100 from gear, lure and food: 160";
--  * Well Fed (+18, Food.lua's UNIT_AURA, no other event): the number follows, and back as it goes;
--  * a hat with a skill bonus put on (PLAYER_EQUIPMENT_CHANGED slot 1): the number follows.
-- (The row's fit in every language and font: run.py check_skill_fit.)
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.Toggle) == "function")
if not (type(F) == "table" and F.Toggle) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local L = NS.L

WORLD.fishing, WORLD.cap, WORLD.gear, WORLD.lure, WORLD.lureEnd = 60, 150, 0, 0, 0
F.Toggle(true)
RunTimers(1)
local menu = _G.DaylightFishingMenu
Check("the menu is there", menu and menu.skillText ~= nil)
if not (menu and menu.skillText) then return fails, report end
-- (One row: "Fishing  60 / 150 (160)": the numbers after the name.)
local function Shown() return (tostring(menu.skillText:GetText() or ""):gsub("^[^%d]*", "")) end
local function Plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

Check("no bonus: 60 / 150", Shown() == "60 / 150", Shown())

WORLD.gear = 100
Fire("SKILL_LINES_CHANGED")
RunTimers(1)
Check("gear +100: 60 / 150 (160)", Plain(Shown()) == "60 / 150 (160)", Shown())
local r, g, b = (NS.API or (NS.DUI and NS.DUI.API) or DaylightUI.API).Accent()
local hex = string.format("|cff%02x%02x%02x(160)|r", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
Check("the boosted number in the accent color", Shown():find(hex, 1, true) ~= nil, Shown() .. " vs " .. hex)

WORLD.lure, WORLD.lureEnd = 25, GetTime() + 90
Fire("UNIT_INVENTORY_CHANGED", "player")
RunTimers(1)
Check("lure +25 on: (185)", Plain(Shown()) == "60 / 150 (185)", Shown())
RunTimers(100)
Check("the lure ran out: back to (160), by the bait timer", Plain(Shown()) == "60 / 150 (160)", Shown())

-- The tooltip.
local lines = {}
local oldAdd = GameTooltip.AddLine
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
F.SkillTooltip(menu.skillButton)
GameTooltip.AddLine = oldAdd
local want = L["Fishing %d, +%d from gear, lure and food: %d"]:format(60, 100, 160)
Check("tooltip: the boosted skill", table.concat(lines, "\n"):find(want, 1, true) ~= nil, table.concat(lines, " | "))

WORLD.gear = 0
Fire("SKILL_LINES_CHANGED")
RunTimers(1)
Check("bonus gone: no number after", Shown() == "60 / 150", Shown())
lines = {}
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
F.SkillTooltip(menu.skillButton)
GameTooltip.AddLine = oldAdd
local noBoost = true
for _, l in ipairs(lines) do if l:find(": 60", 1, true) then noBoost = false end end
Check("tooltip with no bonus: no boost line", noBoost, table.concat(lines, " | "))

-- Well Fed (spell 1249521, +18 from Spinefin Halibut): only UNIT_AURA comes (Food.lua), no skill event.
local oldAura = C_UnitAuras.GetPlayerAuraBySpellID
local fed
C_UnitAuras.GetPlayerAuraBySpellID = function(id)
	if id == 1249521 and fed then return { spellId = 1249521, auraInstanceID = 9, expirationTime = GetTime() + 900, duration = 900 } end
	return nil
end
fed, WORLD.food = true, 18
Fire("UNIT_AURA", "player", {})
RunTimers(0.1)
Check("Well Fed +18: (78), on UNIT_AURA alone", Plain(Shown()) == "60 / 150 (78)", Shown())
lines = {}
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
F.SkillTooltip(menu.skillButton)
GameTooltip.AddLine = oldAdd
want = L["Fishing %d, +%d from gear, lure and food: %d"]:format(60, 18, 78)
Check("Well Fed: the tooltip counts the food", table.concat(lines, " | "):find(want, 1, true) ~= nil, table.concat(lines, " | "))
fed, WORLD.food = false, 0
Fire("UNIT_AURA", "player", {})
RunTimers(0.1)
Check("Well Fed gone: no number after", Shown() == "60 / 150", Shown())
C_UnitAuras.GetPlayerAuraBySpellID = oldAura

-- A hat with a skill bonus (the Lucky Fishing Hat, 19972) put on: the head's change redraws it.
WORLD.bags[0][1] = 19972
C_Item.EquipItemByName(19972, 1)
WORLD.gear = 5
RunTimers(1)
Check("hat put on: the number follows", Plain(Shown()) == "60 / 150 (65)", Shown())

-- Journeyman Fishing asks level 10 (players' trainer windows, EG Link spell 7731): at Fishing 55 of 75 and
-- level 8 the tooltip says so and nothing says Ready to learn; at level 10 it is ready.
local function TipNow()
	local got = {}
	GameTooltip.AddLine = function(_, text) got[#got + 1] = tostring(text) end
	F.SkillTooltip(menu.skillButton)
	GameTooltip.AddLine = oldAdd
	return table.concat(got, " | ")
end
WORLD.bags[0][1], WORLD.gear, WORLD.fishing, WORLD.cap, WORLD.level = nil, 0, 55, 75, 8
Fire("SKILL_LINES_CHANGED")
RunTimers(1)
local tip = TipNow()
Check("Journeyman at level 8: Needs level 10", tip:find(L["Needs level %d."]:format(10), 1, true) ~= nil, tip)
Check("and not ready to learn", tip:find(L["Ready to learn."], 1, true) == nil, tip)
WORLD.level = 10
tip = TipNow()
Check("at level 10: ready to learn", tip:find(L["Ready to learn."], 1, true) ~= nil, tip)
WORLD.fishing, WORLD.cap, WORLD.level = 60, 150, 60

F.Toggle(false)
RunTimers(1)
WORLD.gear, WORLD.lure, WORLD.lureEnd = 0, 0, 0
report[#report + 1] = #fails == 0 and "skill boost" or (#fails .. " problems")
return fails, report
