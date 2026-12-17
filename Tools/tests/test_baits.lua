-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Baits as the client has them (export 1.60.1.71309: ItemXItemEffect -> SpellEffect 54 ->
-- SpellItemEnchantment "Fishing Lure", ItemSparse.RequiredSkillRank for skill 356):
--  * Camper's Lure (291005, +60, Fishing 50) and "Secret" Bait (268880, +25) are baits: they show
--    in the menu (the old list didn't have them).
--  * A bait your Fishing skill is still too low for (Aquadynamic Fish Attractor 6533 asks 100) is
--    never the best: at skill 60 the marked bait and Apply Bait's macro are Camper's Lure.
--  * The bait left on the pole is read from C_PaperDollInfo.GetTemporaryEnchantmentInfo, so it
--    shows with the deprecated GetWeaponEnchantInfo global gone (loadDeprecationFallbacks off).
-- Run by run.py after the plugin's files have loaded and login has fired. Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end

local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.TourParts) == "function")
if not (type(F) == "table" and F.TourParts) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end

local oldProf, oldInfo, oldWeapon = GetProfessions, GetProfessionInfo, GetWeaponEnchantInfo
local oldTemp = C_PaperDollInfo.GetTemporaryEnchantmentInfo
local oldInv, oldInstant = GetInventoryItemID, C_Item.GetItemInfoInstant
GetProfessions = function() return nil, nil, nil, 7 end
GetProfessionInfo = function() return "Fishing", 136245, 60, 150 end   -- Fishing 60 of 150
GetWeaponEnchantInfo = nil                                              -- fallbacks off
C_PaperDollInfo.GetTemporaryEnchantmentInfo = function(slot)
	if slot == 16 then return { enchantID = 8773, remainingTimeMs = 290000, chargesRemaining = 0, hasExpirationTime = true } end
end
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

F.Toggle(true)
RunTimers(1)
F.Preview("test_baits", true)
RunTimers(1)
local _, shown = F.TourParts()
local ids = {}
for i, b in ipairs(shown or {}) do ids[i] = b.itemID end
Note("baits shown: " .. table.concat(ids, ", "))
local function Has(id) for _, v in ipairs(ids) do if v == id then return true end end return false end
Check("Camper's Lure shows in the menu", Has(291005), table.concat(ids, ","))
Check("\"Secret\" Bait shows in the menu", Has(268880), table.concat(ids, ","))
Check("Fish Attractor still shows (owned, skill too low)", Has(6533), table.concat(ids, ","))
local best = shown and shown[#shown]
Check("best bait at Fishing 60 is Camper's Lure", best and best.itemID == 291005, best and best.itemID)
Check("the marked bait wears the key F", best and best.keyText and best.keyText:GetText() == "F",
	best and best.keyText and best.keyText:GetText())
for _, b in ipairs(shown or {}) do
	if b.itemID == 6533 then
		Check("Fish Attractor is not the marked one", not (b.keyText:IsShown() and b.keyText:GetText() == "F"))
	end
end
local key = _G.DaylightFishingBait
local macro = key and key:GetAttribute("macrotext")
Check("Apply Bait uses Camper's Lure", type(macro) == "string" and macro:find("item:291005", 1, true) ~= nil, macro)

-- Skill 100: the Attractor is usable and best.
GetProfessionInfo = function() return "Fishing", 136245, 100, 150 end
Fire("BAG_UPDATE_DELAYED")
F.Preview("test_baits", false)
F.Preview("test_baits", true)
RunTimers(1)
local menu
menu, shown = F.TourParts()
best = shown and shown[#shown]
Check("at Fishing 100 the best is the Fish Attractor", best and best.itemID == 6533, best and best.itemID)
macro = key and key:GetAttribute("macrotext")
Check("Apply Bait uses the Fish Attractor at 100", type(macro) == "string" and macro:find("item:6533", 1, true) ~= nil, macro)

-- The bait's time left, from C_PaperDollInfo (290 s), counted down by the game under the chosen bait
-- (menu.lure: a Cooldown's own numbers, "4:50").
local lure = menu and menu.lure
local left = lure and lure.ends and (lure.ends - GetTime()) or nil
Check("bait time shows without GetWeaponEnchantInfo", lure and lure:IsShown() and left and math.abs(left - 290) < 2, left)

F.Preview("test_baits", false)
F.Toggle(false)
RunTimers(1)
GetProfessions, GetProfessionInfo, GetWeaponEnchantInfo = oldProf, oldInfo, oldWeapon
C_PaperDollInfo.GetTemporaryEnchantmentInfo = oldTemp
GetInventoryItemID, C_Item.GetItemInfoInstant = oldInv, oldInstant
FAKE_BAITS[6533], FAKE_BAITS[6530], FAKE_BAITS[291005], FAKE_BAITS[268880] = nil, nil, nil, nil
FAKE_BINDINGS[F.BAIT_BINDING] = nil
Note(#fails == 0 and "baits as the client has them" or (#fails .. " problems"))
return fails, report
