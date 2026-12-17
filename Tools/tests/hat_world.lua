-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- A small game world for Wear Fishing Hat, the skill's boosted number and the bait pick (run.py
-- check_world / check_hat_reload): loaded after the harness's stand-ins and before the addon's
-- files, so the addon reads these calls from the start. One backpack (bag 0) of WORLD.size slots;
-- the gear slots in WORLD.inv; equipping swaps a bag item onto its slot as the game does, and the
-- game's PLAYER_EQUIPMENT_CHANGED comes a moment later (C_Timer). Armor never changes in a fight
-- (the game refuses it): an equip asked in one is recorded in WORLD.refused; nor while dead or a
-- ghost (the game's "You can't do that when you're dead.", ERR_PLAYER_DEAD, GlobalStrings): refused
-- and recorded the same way (UnitIsDeadOrGhost("player"), as the test sets it). Fishing's rank and
-- its bonus: WORLD.fishing (nil: not learned), WORLD.cap, WORLD.gear (worn +Fishing) and a lure
-- on the pole until WORLD.lureEnd (+WORLD.lure), and Well Fed's (+WORLD.food), as GetProfessionInfo's
-- rankModifier.
WORLD = WORLD or { inv = { [16] = 6256 }, bags = { [0] = {} }, size = 16, equips = {}, refused = {},
	combat = false, fishing = 60, cap = 150, gear = 0, lure = 0, lureEnd = 0, level = 60, prints = {} }
POLE_ID = 6256

local function IdOf(item)
	if type(item) == "number" then return item end
	return tonumber(tostring(item or ""):match("item:(%d+)"))
end
ID_OF = IdOf
function LINK(id) return "|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[Item " .. id .. "]|h|r" end

GetInventoryItemID = function(_, slot) return WORLD.inv[slot] end
GetInventoryItemLink = function(_, slot) local id = WORLD.inv[slot] return id and LINK(id) or nil end
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and WORLD.size or 0 end
C_Container.GetContainerItemID = function(bag, slot) return bag == 0 and WORLD.bags[0][slot] or nil end
C_Container.GetContainerItemLink = function(bag, slot)
	local id = bag == 0 and WORLD.bags[0][slot] or nil
	return id and LINK(id) or nil
end
C_Container.GetContainerItemInfo = function() return { isLocked = false } end
C_Container.GetContainerNumFreeSlots = function(bag)
	if bag ~= 0 then return 0, 0 end
	local n = 0
	for i = 1, WORLD.size do if WORLD.bags[0][i] == nil then n = n + 1 end end
	return n, 0
end
function BAG_HAS(id)
	for i = 1, WORLD.size do if WORLD.bags[0][i] == id then return i end end
end
function BAG_PUT(id)
	for i = 1, WORLD.size do if WORLD.bags[0][i] == nil then WORLD.bags[0][i] = id return i end end
end
function BAG_TAKE(id)
	local i = BAG_HAS(id)
	if i then WORLD.bags[0][i] = nil end
	return i
end
-- (Bags, then the counts a test sets in FAKE_BAITS.)
C_Item.GetItemCount = function(item)
	local id = IdOf(item)
	local n = 0
	for i = 1, WORLD.size do if WORLD.bags[0][i] == id then n = n + 1 end end
	return n + (FAKE_BAITS and FAKE_BAITS[id] or 0)
end
GetItemCount = C_Item.GetItemCount
C_Item.GetItemInfoInstant = function(item)
	local id = IdOf(item)
	if not id then return nil end
	if id == POLE_ID then return id, "", "", "INVTYPE_2HWEAPON", "", 2, 20 end
	return id, "", "", "INVTYPE_HEAD", "", 4, 1
end
local function Changed(slot)
	C_Timer.After(0.05, function() Fire("PLAYER_EQUIPMENT_CHANGED", slot, WORLD.inv[slot] ~= nil) end)
end
C_Item.EquipItemByName = function(item, slot)
	local id = IdOf(item)
	WORLD.equips[#WORLD.equips + 1] = { id = id, slot = slot, combat = WORLD.combat }
	slot = slot or (id == POLE_ID and 16 or 1)
	if (WORLD.combat and slot ~= 16 and slot ~= 17) or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
		WORLD.refused[#WORLD.refused + 1] = id
		return
	end
	-- (WORLD.poleDelay: the pole lands in hand that many seconds after the ask, as a slow server
	-- answer would have it; test_safety.lua F.)
	local function Swap()
		local at = BAG_HAS(id)
		if not at then return end
		local old = WORLD.inv[slot]
		WORLD.inv[slot] = id
		WORLD.bags[0][at] = old
		Changed(slot)
	end
	if id == POLE_ID and (WORLD.poleDelay or 0) > 0 then
		C_Timer.After(WORLD.poleDelay, Swap)
		return
	end
	Swap()
end
EquipItemByName = C_Item.EquipItemByName
function PickupInventoryItem(slot) WORLD.cursor = { slot = slot } end
local function PutDown()
	local c = WORLD.cursor
	WORLD.cursor = nil
	if not (c and WORLD.inv[c.slot]) then return end
	if not BAG_PUT(WORLD.inv[c.slot]) then return end
	WORLD.inv[c.slot] = nil
	Changed(c.slot)
end
function PutItemInBackpack() PutDown() end
function PutItemInBag() PutDown() end
function GetCursorInfo() return WORLD.cursor and "item" or nil end
function ClearCursor() WORLD.cursor = nil end
InCombatLockdown = function() return WORLD.combat == true end
UnitAffectingCombat = function() return WORLD.combat == true end
UnitLevel = function() return WORLD.level end
local function LureOn() return GetTime() < (WORLD.lureEnd or 0) end
GetProfessions = function() if WORLD.fishing then return nil, nil, nil, 7 end end
GetProfessionInfo = function()
	return "Fishing", 136245, WORLD.fishing, WORLD.cap, 1, 0, 356, (WORLD.gear or 0) + (LureOn() and WORLD.lure or 0) + (WORLD.food or 0)
end
C_PaperDollInfo.GetTemporaryEnchantmentInfo = function()
	if LureOn() then return { remainingTimeMs = (WORLD.lureEnd - GetTime()) * 1000 } end
	return nil
end
-- The chat lines Glowey's Fishing prints.
DEFAULT_CHAT_FRAME = DEFAULT_CHAT_FRAME or CreateFrame("Frame")
DEFAULT_CHAT_FRAME.AddMessage = function(_, msg) WORLD.prints[#WORLD.prints + 1] = tostring(msg) end
