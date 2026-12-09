-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Input is never kept from the game: after the fishing key is picked (or the box is closed any
-- way, a fight included) no shown frame of ours takes keys or controller buttons, and the fishing
-- key is bound (an override binding, Core.lua UpdateBinding) only while Fishing Mode is on, never
-- changed in a fight (the game blocks SetOverrideBinding* / ClearOverrideBindings there).
-- Run by run.py after the plugin's files have loaded and login has fired. Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end

local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.SetKey) == "function")
if not (type(F) == "table" and F.SetKey) then return fails, report end

-- (The fake Daylight UI doesn't announce its login: the plugin's Login handler runs here.)
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end

-- ---- stand-ins that record what the client would do ----
COMBAT = false
InCombatLockdown = function() return COMBAT == true end
local BLOCKED = {}
local function Protected(name)
	if COMBAT then BLOCKED[#BLOCKED + 1] = name return true end
end
local binds = {}   -- owner -> key -> action
SetOverrideBinding = function(owner, _, key, action)
	if Protected("SetOverrideBinding " .. tostring(key)) then return end
	binds[owner] = binds[owner] or {}
	binds[owner][key] = action
end
SetOverrideBindingClick = function(owner, _, key, button, mouse)
	if Protected("SetOverrideBindingClick " .. tostring(key)) then return end
	binds[owner] = binds[owner] or {}
	binds[owner][key] = "CLICK " .. tostring(button) .. ":" .. tostring(mouse or "LeftButton")
end
ClearOverrideBindings = function(owner)
	if Protected("ClearOverrideBindings") then return end
	binds[owner] = nil
end
local function BoundTo(key)
	for _, keys in pairs(binds) do
		if keys[key] then return keys[key] end
	end
	return nil
end

-- Keyboard and controller capture on frames (the client's defaults: off, and no propagation).
local takers = {}
local probe = CreateFrame("Frame")
local mt = getmetatable(probe)
local oldIndex = mt.__index
local own = {
	EnableKeyboard = function(s, on) rawset(s, "__kbd", on and true or false) takers[s] = true end,
	IsKeyboardEnabled = function(s) return rawget(s, "__kbd") == true end,
	SetPropagateKeyboardInput = function(s, on)
		if Protected("SetPropagateKeyboardInput") then return end
		rawset(s, "__prop", on and true or false)
	end,
	GetPropagateKeyboardInput = function(s) return rawget(s, "__prop") == true end,
	EnableGamePadButton = function(s, on) rawset(s, "__pad", on and true or false) takers[s] = true end,
	IsGamePadButtonEnabled = function(s) return rawget(s, "__pad") == true end,
}
mt.__index = function(self, k)
	if own[k] then return own[k] end
	return oldIndex(self, k)
end
-- A shown frame that takes keys and lets none through: the game gets no key at all.
local function KeysKept()
	for f in pairs(takers) do
		if f:IsVisible() and rawget(f, "__kbd") and not rawget(f, "__prop") then return f:GetName() or "a frame" end
	end
	return nil
end
local function PadKept()
	for f in pairs(takers) do
		if f:IsVisible() and rawget(f, "__pad") then return f:GetName() or "a frame" end
	end
	return nil
end
local function Key()
	local DUI = _G.DaylightUI
	if DUI and DUI.Get then return DUI:Get("DaylightFishing", "key") end
	local s = _G.DaylightFishingSettings
	return s and s.values and s.values.key
end

local kb
local function Open()
	F.SetKey()
	kb = _G.DaylightFishingKeyBox
	return kb
end

-- 1. Open: the box takes the keys (so a key picked does nothing else).
Open()
Check("key box made", kb ~= nil)
if not kb then return fails, report end
Check("open: the box takes keys", KeysKept() == "DaylightFishingKeyBox", KeysKept())

-- 2. A key picked: saved, the box gone, every key back with the game.
kb:GetScript("OnKeyDown")(kb, "F")
Check("pick F: saved", Key() == "F", Key())
Check("pick F: box closed", not kb:IsShown())
Check("pick F: no frame keeps the keys", KeysKept() == nil, KeysKept())
Check("pick F: no frame keeps controller buttons", PadKept() == nil, PadKept())
Check("pick F: Fishing Mode off, F not bound", BoundTo("F") == nil, BoundTo("F"))

-- 3. Escape: nothing saved, every key back.
Open()
kb:GetScript("OnKeyDown")(kb, "ESCAPE")
Check("escape: key kept", Key() == "F", Key())
Check("escape: no frame keeps the keys", KeysKept() == nil, KeysKept())

-- 4. A controller button picked.
Open()
kb:GetScript("OnGamePadButtonDown")(kb, "PADRSHOULDER")
Check("pad pick: saved", Key() == "PADRSHOULDER", Key())
Check("pad pick: no frame keeps controller buttons", PadKept() == nil, PadKept())
Check("pad pick: no frame keeps the keys", KeysKept() == nil, KeysKept())
kb:GetScript("OnKeyDown")(kb, "F")   -- (the box is shut: nothing happens)
Open()
kb:GetScript("OnKeyDown")(kb, "F")
Check("back to F", Key() == "F", Key())

-- 5. A modifier alone: the box stays open (a message), then a real key closes it.
Open()
kb:GetScript("OnKeyDown")(kb, "LSHIFT")
Check("shift alone: box still open", kb:IsShown())
kb:GetScript("OnKeyDown")(kb, "G")
Check("then G: saved and closed", Key() == "G" and not kb:IsShown(), Key())
Open()
kb:GetScript("OnKeyDown")(kb, "F")

-- 6. A fight starting with the box open: the box closes, the fight's keys (movement, action
-- bars) reach the game. (PLAYER_REGEN_DISABLED comes just before the lockdown.)
Open()
Fire("PLAYER_REGEN_DISABLED")
COMBAT = true
Check("fight: box closed", not kb:IsShown())
Check("fight: no frame keeps the keys", KeysKept() == nil, KeysKept())
Check("fight: no frame keeps controller buttons", PadKept() == nil, PadKept())
local handler = kb:GetScript("OnKeyDown")
if kb:IsShown() then handler(kb, "W") end
Check("fight: W not taken as the key", Key() == "F", Key())
COMBAT = false
Fire("PLAYER_REGEN_ENABLED")
Check("after the fight: box stays shut (no key taken by surprise)", not kb:IsShown())
Check("after the fight: no frame keeps the keys", KeysKept() == nil, KeysKept())

-- 7. In a fight the box can't open.
COMBAT = true
F.SetKey()
Check("in a fight: box doesn't open", not kb:IsShown())
COMBAT = false

-- 8. Fishing Mode: the key casts only while it's on.
local POLE_ID = 6256
local oldInv, oldInstant = GetInventoryItemID, C_Item.GetItemInfoInstant
GetInventoryItemID = function(_, slot) if slot == 16 then return POLE_ID end end
C_Item.GetItemInfoInstant = function(item)
	if item == POLE_ID then return POLE_ID, "", "", "", "", 2, 20 end
	return oldInstant(item)
end
F.Toggle(true)
Check("Fishing Mode on", F.IsActive and F.IsActive())
Check("on: F casts", BoundTo("F") == "CLICK DaylightFishingCast:LeftButton", BoundTo("F"))
-- The key changed while it's on: the old one is let go.
Open()
kb:GetScript("OnKeyDown")(kb, "G")
Check("on, key now G: G casts", BoundTo("G") == "CLICK DaylightFishingCast:LeftButton", BoundTo("G"))
Check("on, key now G: F is free", BoundTo("F") == nil, BoundTo("F"))
Check("on, key now G: no frame keeps the keys", KeysKept() == nil, KeysKept())
-- A fight: Fishing Mode ends, the key is let go, nothing protected tried in the lockdown.
Fire("PLAYER_REGEN_DISABLED")
COMBAT = true
Check("fight: Fishing Mode off", not F.IsActive())
Check("fight: G free", BoundTo("G") == nil, BoundTo("G"))
COMBAT = false
Fire("PLAYER_REGEN_ENABLED")
Check("after the fight: G still free", BoundTo("G") == nil, BoundTo("G"))
-- Back on, then off by hand.
F.Toggle(true)
Check("on again: G casts", BoundTo("G") ~= nil, BoundTo("G"))
F.Toggle(false)
Check("off: G free", BoundTo("G") == nil, BoundTo("G"))
-- Clear: no key bound at all, Fishing Mode on or off.
Open()
kb:GetScript("OnKeyDown")(kb, "F")
F.Toggle(true)
Open()
if kb.clear and kb.clear:GetScript("OnClick") then kb.clear:GetScript("OnClick")(kb.clear) end
Check("cleared: nothing bound", next(binds) == nil or (BoundTo("F") == nil and BoundTo("G") == nil))
Check("cleared: no frame keeps the keys", KeysKept() == nil, KeysKept())
F.Toggle(false)
Open()
kb:GetScript("OnKeyDown")(kb, "SPACE")
-- Daylight UI's right-click fishing (QoL fishClick binds the right mouse button for a press) is
-- held off while Fishing Mode runs, and given back as it ends: one fishing system takes the presses.
if MODE == "dui" then
	local function ClickHeld()
		for _, h in ipairs(FAKE.holds or {}) do
			if h.scope == "QoL" and h.path == "fishClick" and h.on then return h end
		end
	end
	F.Toggle(false)
	Check("dui: right-click fishing not held while Fishing Mode is off", ClickHeld() == nil)
	F.Toggle(true)
	local h = ClickHeld()
	Check("dui: Fishing Mode on holds Daylight UI's right-click fishing off", h ~= nil and h.value == false)
	F.Toggle(false)
	Check("dui: Fishing Mode off gives it back", ClickHeld() == nil)
	F.Toggle(true)
	Fire("PLAYER_REGEN_DISABLED")
	COMBAT = true
	Check("dui: a fight ends Fishing Mode and gives it back", ClickHeld() == nil)
	COMBAT = false
	Fire("PLAYER_REGEN_ENABLED")
	F.Toggle(false)
end
GetInventoryItemID, C_Item.GetItemInfoInstant = oldInv, oldInstant

Check("nothing protected tried in a fight", #BLOCKED == 0, table.concat(BLOCKED, ", "))
Note(#fails == 0 and "all input paths clear" or (#fails .. " problems"))
return fails, report
