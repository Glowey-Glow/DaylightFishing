-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- No hooks on the game's functions (2026-12-08): the fade watcher (Core.lua fader) is woken by what
-- the game announces on its own callback registries, as it was by the old hooks on StaticPopup_Show,
-- the bag functions, ChatEdit_/ChatFrameUtil Activate/DeactivateChat and JumpOrAscendStart. run.py's
-- STUBS stand in for the game: each of those functions announces what the client's does
-- (PopupEventManager "PopupOpened", EventRegistry "ContainerFrame.OpenBag" / "...OpenAllBags" /
-- "ChatFrame.OnEditBoxFocusGained" / "...FocusLost"), and record every hooksecurefunc (HOOKS) and
-- the file that made each frame (MADE_BY).
-- Run by run.py after the plugin's files have loaded and login has fired. Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end

local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.Toggle) == "function")
if not (type(F) == "table" and F.Toggle) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end

-- 1. No hooksecurefunc on the game's functions or tables from Fishing's own files.
-- (A file of Fishing's own: not the library, not a stand-in, not a test.)
local function Own(file)
	return file:sub(1, 1) == "@" and not file:find("^@Libs") and not file:find("fakedui.lua", 1, true)
		and not file:find("wow.lua", 1, true) and not file:find("test_", 1, true)
end
local GAME_TABLES = { [_G] = "_G", [ChatFrameUtil] = "ChatFrameUtil" }
local ours = {}
for _, h in ipairs(HOOKS) do
	local file = h[3] or ""
	if Own(file) then
		if type(h[1]) == "string" then
			ours[#ours + 1] = h[1] .. " (" .. file .. ")"
		elseif GAME_TABLES[h[1]] then
			ours[#ours + 1] = GAME_TABLES[h[1]] .. "." .. tostring(h[2]) .. " (" .. file .. ")"
		end
	end
end
Check("no hooksecurefunc on the game's functions", #ours == 0, table.concat(ours, ", "))

-- 2. Each game signal wakes the fade watcher while Fishing Mode is on.
local POLE_ID = 6256
local oldInv, oldInstant = GetInventoryItemID, C_Item.GetItemInfoInstant
GetInventoryItemID = function(_, slot) if slot == 16 then return POLE_ID end end
C_Item.GetItemInfoInstant = function(item)
	if item == POLE_ID then return POLE_ID, "", "", "", "", 2, 20 end
	return oldInstant(item)
end
F.Toggle(true)
Check("Fishing Mode on", F.IsActive and F.IsActive())

-- The watchers: Core.lua's frames that run an OnUpdate (the fader is one of them).
local function Watchers()
	local list = {}
	for f, file in pairs(MADE_BY) do
		if file == "@Core.lua" and f.GetScript and f:GetScript("OnUpdate") then
			list[#list + 1] = f
		end
	end
	return list
end
local watchers = Watchers()
Check("the fade watcher is there", #watchers > 0)
local function Rest()
	for _, f in ipairs(watchers) do f:Hide() end
end
local function Woken()
	for _, f in ipairs(watchers) do
		if f:IsShown() then return true end
	end
	return false
end

local signals = {
	{ "a popup", function() StaticPopup_Show("TEST") end },
	{ "one bag", function() ToggleBackpack() end },
	{ "all bags", function() OpenAllBags() end },
	{ "a chat box opening", function() ChatEdit_ActivateChat({}) end },
	{ "a chat box closing", function() ChatEdit_DeactivateChat({}) end },
	{ "a chat box opening (ChatFrameUtil)", function() ChatFrameUtil.ActivateChat({}) end },
}
local woke = 0
for _, s in ipairs(signals) do
	Rest()
	Check("watcher rests before " .. s[1], not Woken())
	s[2]()
	Check(s[1] .. " wakes the fade watcher", Woken())
	if Woken() then woke = woke + 1 end
end

-- (The cast binds the right mouse button for the line: the client's override bindings.)
SetOverrideBinding = SetOverrideBinding or function() end
SetOverrideBindingClick = SetOverrideBindingClick or function() end
ClearOverrideBindings = ClearOverrideBindings or function() end
-- A jump breaks the line: the client runs JumpOrAscendStart, then the channel ends in the air.
local spell = 7620
Fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", spell)
Fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", spell)
Rest()
local oldFalling = IsFalling
IsFalling = function() return true end
JumpOrAscendStart()
Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", spell)
IsFalling = oldFalling
Check("a cast broken by a jump wakes the fade watcher", Woken())
if Woken() then woke = woke + 1 end

-- Off: nothing wakes it (fader.Wake only runs while Fishing Mode is on).
F.Toggle(false)
Rest()
StaticPopup_Show("TEST")
OpenAllBags()
Check("Fishing Mode off: a popup or the bags leave the watcher resting", not Woken())

GetInventoryItemID, C_Item.GetItemInfoInstant = oldInv, oldInstant
Note(string.format("%d of %d signals wake the watcher; game hooks: %s", woke, #signals + 1,
	#ours == 0 and "none" or table.concat(ours, ", ")))
return fails, report
