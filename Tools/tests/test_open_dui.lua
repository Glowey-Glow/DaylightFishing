-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Open Catches and Clams' settings on Daylight UI's REAL options window (run.py's check_real_dui,
-- after test_whatsnew_dui.lua in the same run): the Fishing page shows the Open Catches and Clams
-- and Open Button Outside Fishing Mode rows (found by their keys, shown, with their labels); the
-- second is disabled while Open Catches and Clams is off (as Daylight UI reads it, and its row).
local D = DaylightUI
local ns = NSOF.DaylightFishing
local Guide, L = ns.Guide, ns.L
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function texts(f)
	local t = {}
	for _, r in ipairs({ f:GetRegions() }) do if r.GetText and r:GetText() then t[#t + 1] = r:GetText() end end
	for _, c in ipairs({ f:GetChildren() }) do for _, r in ipairs({ c:GetRegions() }) do if r.GetText and r:GetText() then t[#t + 1] = r:GetText() end end end
	return table.concat(t, "|")
end
local errBefore = #ERRORS
Guide.OpenOption("fishing", "openCatches")
Advance(1.5)
local page = D.OptionsPanel.Current()
check("the options open on Fishing's page", D.OptionsPanel.IsShown() == true and type(page) == "string" and page:find("^DaylightFishing%.") ~= nil, page)
local r1 = Guide.OptionRow("openCatches")
local r2 = Guide.OptionRow("openPrompt")
check("Open Catches and Clams: a shown row", r1 ~= nil and r1:IsVisible())
check("its label reads Open Catches and Clams", r1 ~= nil and texts(r1):find(L["Open Catches and Clams"], 1, true) ~= nil, r1 and texts(r1))
check("Open Button Outside Fishing Mode: a shown row", r2 ~= nil and r2:IsVisible())
check("its label reads Open Button Outside Fishing Mode", r2 ~= nil and texts(r2):find(L["Open Button Outside Fishing Mode"], 1, true) ~= nil, r2 and texts(r2))
local info = D.API.SettingInfo("DaylightFishing", "openPrompt")
check("Open Catches and Clams on: Open Button Outside Fishing Mode live", type(info) == "table" and not info.disabled and r2 and not r2.disabled)
D:Set("DaylightFishing", "openCatches", false)
Advance(1)
Guide.OpenOption("fishing", "openPrompt")
Advance(1.5)
info = D.API.SettingInfo("DaylightFishing", "openPrompt")
r2 = Guide.OptionRow("openPrompt")
check("Open Catches and Clams off: Open Button Outside Fishing Mode disabled", type(info) == "table" and info.disabled == true,
	info and tostring(info.disabled))
check("Open Catches and Clams off: its row grayed", r2 ~= nil and r2.disabled == true, r2 and tostring(r2.disabled))
D:Set("DaylightFishing", "openCatches", true)
Advance(1)
D.OptionsPanel.Toggle()
Advance(1.5)
local errs = {} for i = errBefore + 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
