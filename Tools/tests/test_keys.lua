-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The key rows (Core.lua Fishing.KeyRow / Fishing.BindKey, the fishing key's box set for a key
-- binding): Open Catch on the Fishing Menu card after the Open rows, Apply Bait after Bait to Use,
-- standalone and on the fake Daylight UI. The game's bindings are stood in for here (SetBinding,
-- GetBindingAction, GetBindingName, SaveBindings; UPDATE_BINDINGS a moment after each change, as
-- the client fires it):
--  * each row shows the key bound now, or "Not Set" (standalone: Glowey's own settings window;
--    on Daylight UI's real one: test_keys_dui.lua);
--  * a click opens the fishing key's box for that binding (its name on top, no Space button);
--  * a key pressed binds it and saves the bindings; the row follows (UPDATE_BINDINGS);
--  * a key taken from another action: bound here, and the chat names the action;
--  * Shift alone waits; Shift then a key binds the chord;
--  * Clear unbinds; a key bound elsewhere (Key Bindings) shows on the row;
--  * in a fight the box doesn't open, said once;
--  * Open Catch is grayed while Open Catches and Clams is off;
--  * Set Fishing Key still opens the box for the fishing key.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.BindKey) == "function" and type(F.KeyRow) == "function",
	F and tostring(F.BindKey))
if not (type(F) == "table" and F.BindKey) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local L = NS.L
local standalone = MODE == "standalone"
local function SetOpt(key, value)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, key, value) else GloweyHost.impl.Set(ADDON_NAME, key, value) end
	RunTimers(1)
end
local OPEN, BAIT = "CLICK DaylightFishingOpen:LeftButton", F.BAIT_BINDING
Check("the two bindings", F.OPEN_BINDING == OPEN and BAIT == "CLICK DaylightFishingBait:LeftButton")

-- The game's bindings: key -> action; FAKE_BINDINGS (run.py) is GetBindingKey's action -> key.
local BIND, saved = {}, 0
local old = { SetBinding = SetBinding, GetBindingAction = GetBindingAction, GetBindingName = GetBindingName,
	SaveBindings = SaveBindings, GetCurrentBindingSet = GetCurrentBindingSet, InCombatLockdown = InCombatLockdown,
	IsShiftKeyDown = IsShiftKeyDown, Chord = CreateKeyChordStringUsingMetaKeyState, AddMessage = DEFAULT_CHAT_FRAME.AddMessage }
SetBinding = function(key, action)
	local was = BIND[key]
	if was and FAKE_BINDINGS[was] == key then FAKE_BINDINGS[was] = nil end
	BIND[key] = action
	if action then FAKE_BINDINGS[action] = key end
	C_Timer.After(0, function() Fire("UPDATE_BINDINGS") end)
	return true
end
GetBindingAction = function(key) return BIND[key] or "" end
GetBindingName = function(action) if action == "JUMP" then return "Jump" end return _G["BINDING_NAME_" .. action] or action end
SaveBindings = function() saved = saved + 1 end
GetCurrentBindingSet = function() return 1 end
CreateKeyChordStringUsingMetaKeyState = nil
local chat = {}
DEFAULT_CHAT_FRAME.AddMessage = function(_, msg) chat[#chat + 1] = tostring(msg) end
local function Said(text)
	local n = 0
	for _, line in ipairs(chat) do
		local plain = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		if plain:find(text, 1, true) then n = n + 1 end
	end
	return n
end
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
FAKE_BINDINGS[OPEN], FAKE_BINDINGS[BAIT] = nil, nil
Fire("UPDATE_BINDINGS")
RunTimers(1)

-- The rows (standalone: Glowey's own settings window, found by their labels).
local G = NS.Guide
local function Row(label, near)
	if not standalone then return nil end
	G.OpenOption("fishing", near)
	RunTimers(2)
	return G.OptionRow(nil, label)
end
local function RowText(r)
	if not (r and r.button) then return nil end
	local t = r.button.text and r.button.text.GetText and r.button.text:GetText() or r.button:GetText()
	return Plain(t)
end
local openRow, baitRow
if standalone then
	openRow = Row(L["Open Catch"], "openPrompt")
	Check("Open Catch: a shown row on the Fishing page", openRow ~= nil and openRow:IsVisible())
	Check("Open Catch: reads Not Set", RowText(openRow) == L["Not Set"], RowText(openRow))
	baitRow = Row(L["Apply Bait"], "baitToUse")
	Check("Apply Bait: a shown row on the Fishing page", baitRow ~= nil and baitRow:IsVisible())
	Check("Apply Bait: reads Not Set", RowText(baitRow) == L["Not Set"], RowText(baitRow))
else
	report[#report + 1] = "rows: on the real Daylight UI (test_keys_dui.lua)"
end
Check("BoundKeyText: Not Set with no key", F.BoundKeyText(OPEN) == L["Not Set"], F.BoundKeyText(OPEN))

local function Open(action, label, row)
	if row and row.button then row.button:Click("LeftButton") else F.BindKey(action, label) end
	RunTimers(0.5)
	return _G.DaylightFishingKeyBox
end
local function Press(kb, key) kb:GetScript("OnKeyDown")(kb, key) RunTimers(1) end

-- A click opens the box for Open Catch; F binds it.
local kb = Open(OPEN, L["Open Catch"], openRow)
Check("a click opens the key box", kb ~= nil and kb:IsShown())
if not (kb and kb:IsShown()) then return fails, report end
Check("the box names Open Catch", Plain(kb.head:GetText()) == L["Open Catch"], kb.head:GetText())
Check("no Space button for a binding", not kb.space:IsShown())
Check("the box: Now Not Set", Plain(kb.now:GetText()) == L["Now: %s"]:format(L["Not Set"]), kb.now:GetText())
Check("no Clear with no key", not kb.clear:IsShown())
chat = {}
Press(kb, "F")
Check("F: the box closes", not kb:IsShown())
Check("F: Open Catch bound to F", FAKE_BINDINGS[OPEN] == "F" and BIND.F == OPEN, tostring(FAKE_BINDINGS[OPEN]))
Check("F: the bindings saved", saved >= 1, saved)
Check("F: said in the chat", Said(L["%s: %s"]:format(L["Open Catch"], "F")) == 1, table.concat(chat, " / "))
if standalone then
	openRow = Row(L["Open Catch"], "openPrompt")
	Check("F: the row reads F", RowText(openRow) == "F", RowText(openRow))
end

-- A key another action has: taken, and the chat names it.
BIND.G, FAKE_BINDINGS.JUMP = "JUMP", "G"
chat = {}
kb = Open(BAIT, L["Apply Bait"], standalone and Row(L["Apply Bait"], "baitToUse") or nil)
Check("Apply Bait: the box names it", Plain(kb.head:GetText()) == L["Apply Bait"], kb.head:GetText())
Press(kb, "G")
Check("taken: Apply Bait bound to G", FAKE_BINDINGS[BAIT] == "G" and BIND.G == BAIT, tostring(FAKE_BINDINGS[BAIT]))
Check("taken: Jump lost it", FAKE_BINDINGS.JUMP == nil)
Check("taken: the chat warns, naming Jump", Said(L["Taken from %s."]:format("Jump")) == 1, table.concat(chat, " / "))

-- Shift alone waits; Shift and H bind the chord.
kb = Open(BAIT, L["Apply Bait"])
IsShiftKeyDown = function() return true end
Press(kb, "LSHIFT")
Check("Shift alone: the box waits", kb:IsShown() and FAKE_BINDINGS[BAIT] == "G")
Press(kb, "H")
IsShiftKeyDown = old.IsShiftKeyDown
Check("Shift-H: the chord bound", FAKE_BINDINGS[BAIT] == "SHIFT-H" and not kb:IsShown(), tostring(FAKE_BINDINGS[BAIT]))
Check("Shift-H: G let go", BIND.G == nil)

-- Clear unbinds.
kb = Open(OPEN, L["Open Catch"])
Check("bound: Clear shows", kb.clear:IsShown())
chat = {}
kb.clear:Click("LeftButton")
RunTimers(1)
Check("Clear: Open Catch unbound", FAKE_BINDINGS[OPEN] == nil and BIND.F == nil, tostring(FAKE_BINDINGS[OPEN]))
Check("Clear: said Not Set", Said(L["%s: %s"]:format(L["Open Catch"], L["Not Set"])) == 1, table.concat(chat, " / "))
Check("Clear: the box closes", not kb:IsShown())
if standalone then
	openRow = Row(L["Open Catch"], "openPrompt")
	Check("Clear: the row reads Not Set", RowText(openRow) == L["Not Set"], RowText(openRow))
end

-- A key bound in the game's Key Bindings window: the open page follows (UPDATE_BINDINGS).
if standalone then
	openRow = Row(L["Open Catch"], "openPrompt")
	FAKE_BINDINGS[OPEN] = "K"
	Fire("UPDATE_BINDINGS")
	RunTimers(1)
	Check("bound elsewhere: the open row reads K", RowText(openRow) == "K", RowText(openRow))
	FAKE_BINDINGS[OPEN] = nil
	Fire("UPDATE_BINDINGS")
	RunTimers(1)
	Check("unbound elsewhere: Not Set again", RowText(openRow) == L["Not Set"], RowText(openRow))
end

-- In a fight: the box doesn't open, said once.
InCombatLockdown = function() return true end
chat = {}
kb = Open(OPEN, L["Open Catch"], standalone and openRow or nil)
Check("fight: no key box", not kb:IsShown())
Check("fight: said once", Said(L["Keys can't be set in a fight."]) == 1, table.concat(chat, " / "))
InCombatLockdown = old.InCombatLockdown

-- Open Catch grayed while Open Catches and Clams is off.
if standalone then
	SetOpt("openCatches", false)
	openRow = Row(L["Open Catch"], "openPrompt")
	Check("Open Catches and Clams off: Open Catch grayed", openRow and openRow:GetAlpha() < 1, openRow and openRow:GetAlpha())
	SetOpt("openCatches", true)
	openRow = Row(L["Open Catch"], "openPrompt")
	Check("Open Catches and Clams on: Open Catch live", openRow and openRow:GetAlpha() == 1, openRow and openRow:GetAlpha())
	if G.CloseOptions then G.CloseOptions() end
	RunTimers(2)
end

-- Set Fishing Key: the same box, for the fishing key again.
F.SetKey()
RunTimers(0.5)
Check("Set Fishing Key: the box names the fishing key", kb:IsShown() and Plain(kb.head:GetText()) == L["Fishing Key"], kb.head:GetText())
Check("Set Fishing Key: Space is there", kb.space:IsShown())
kb:GetScript("OnKeyDown")(kb, "ESCAPE")
RunTimers(0.5)

-- Back as it was.
for _, k in ipairs({ "SetBinding", "GetBindingAction", "GetBindingName", "SaveBindings", "GetCurrentBindingSet", "InCombatLockdown", "IsShiftKeyDown" }) do
	_G[k] = old[k]
end
CreateKeyChordStringUsingMetaKeyState = old.Chord
DEFAULT_CHAT_FRAME.AddMessage = old.AddMessage
FAKE_BINDINGS[OPEN], FAKE_BINDINGS[BAIT], FAKE_BINDINGS.JUMP = nil, nil, nil
report[#report + 1] = #fails == 0 and "key rows" or (#fails .. " problems")
return fails, report
