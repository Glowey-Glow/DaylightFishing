-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The key rows on Daylight UI's REAL options window (run.py's check_real_dui): Open Catch on the
-- Fishing Menu card (found by its label, shown, reading the key or Not Set), Apply Bait the same;
-- a click on the row's button opens the key box for it, a key pressed binds it and the row reads it
-- (UPDATE_BINDINGS); Clear unbinds; Open Catch is grayed while Open Catches and Clams is off; the
-- plugin asks for API 1.9 (API.GlowAround) and Daylight UI took it.
local D = DaylightUI
local ns = NSOF.DaylightFishing
local Guide, L = ns.Guide, ns.L
local F = _G.DaylightFishing
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local errBefore = #ERRORS
local OPEN, BAIT = "CLICK DaylightFishingOpen:LeftButton", "CLICK DaylightFishingBait:LeftButton"

-- The game's bindings (FAKE_BINDINGS: GetBindingKey's action -> key, run.py STUBS).
local BIND = {}
local old = { SetBinding = SetBinding, GetBindingAction = GetBindingAction, SaveBindings = SaveBindings }
SetBinding = function(key, action)
	local was = BIND[key]
	if was and FAKE_BINDINGS[was] == key then FAKE_BINDINGS[was] = nil end
	BIND[key] = action
	if action then FAKE_BINDINGS[action] = key end
	C_Timer.After(0, function() Fire("UPDATE_BINDINGS") end)
	return true
end
GetBindingAction = function(key) return BIND[key] or "" end
SaveBindings = function() end
FAKE_BINDINGS[OPEN], FAKE_BINDINGS[BAIT] = nil, nil

local P = D.Plugins and D.Plugins.list and D.Plugins.list.DaylightFishing
check("Daylight UI took the plugin, needs API 1.9", type(P) == "table" and not P.off and P.needs[1] == 1 and P.needs[2] == 9,
	P and P.needs and (P.needs[1] .. "." .. P.needs[2]))

local function Row(label, near)
	Guide.OpenOption("fishing", near)
	Advance(1.5)
	return Guide.OptionRow(nil, label)
end
local function RowText(r) return r and r.control and r.control.text and Plain(r.control.text:GetText()) end

for _, p in ipairs({ { L["Open Catch"], "openPrompt" }, { L["Apply Bait"], "baitToUse" } }) do
	local r = Row(p[1], p[2])
	check(p[1] .. ": a shown row", r ~= nil and r:IsVisible())
	check(p[1] .. ": reads Not Set", RowText(r) == L["Not Set"], RowText(r))
end

local r = Row(L["Open Catch"], "openPrompt")
if r and r.control then
	r.control:Click("LeftButton")
	Advance(0.5)
	local kb = _G.DaylightFishingKeyBox
	check("a click opens the key box for Open Catch", kb ~= nil and kb:IsShown() and Plain(kb.head:GetText()) == L["Open Catch"],
		kb and kb.head:GetText())
	if kb and kb:IsShown() then
		kb:GetScript("OnKeyDown")(kb, "F")
		Advance(1)
		check("F: bound", FAKE_BINDINGS[OPEN] == "F", tostring(FAKE_BINDINGS[OPEN]))
		r = Row(L["Open Catch"], "openPrompt")
		check("F: the row reads F", RowText(r) == "F", RowText(r))
		F.BindKey(OPEN, L["Open Catch"])
		Advance(0.5)
		kb.clear:Click("LeftButton")
		Advance(1)
		r = Row(L["Open Catch"], "openPrompt")
		check("Clear: unbound, the row reads Not Set", FAKE_BINDINGS[OPEN] == nil and RowText(r) == L["Not Set"], RowText(r))
	end
end

-- Open Catch grayed while Open Catches and Clams is off.
D:Set("DaylightFishing", "openCatches", false)
Advance(1)
r = Row(L["Open Catch"], "openPrompt")
check("Open Catches and Clams off: Open Catch grayed", r ~= nil and r.disabled == true, r and tostring(r.disabled))
D:Set("DaylightFishing", "openCatches", true)
Advance(1)
r = Row(L["Open Catch"], "openPrompt")
check("Open Catches and Clams on: Open Catch live", r ~= nil and not r.disabled, r and tostring(r.disabled))

D.OptionsPanel.Toggle()
Advance(1.5)
for k, v in pairs(old) do _G[k] = v end
FAKE_BINDINGS[OPEN], FAKE_BINDINGS[BAIT] = nil, nil
local errs = {} for i = errBefore + 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
