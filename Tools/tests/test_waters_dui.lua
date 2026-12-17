-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The Fishing Guide on Daylight UI's REAL code (run.py's check_real_dui):
--  * More shows its rows: Classic Zone Skill (Fishing Guide), Log Catches and Clear Log (Catch Log),
--    Fishing Guide Always On (For Controller Only), each found by key or label, shown, with its label;
--  * the menu shown (as for the tour), its Here strip is there and the Fishing Guide opens from it,
--    drawn in Daylight UI's look with its title, and closes with its X; no Lua error throughout.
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
for _, want in ipairs({ { "classicSkill", L["Classic Zone Skill"] }, { "logCatches", L["Log Catches"] },
		{ nil, L["Clear Log"] }, { "padGuideBox", L["Fishing Guide Always On"] } }) do
	Guide.OpenOption("more", want[1] or "logCatches")
	Advance(1)
	local r = Guide.OptionRow(want[1], want[2])
	check(want[2] .. ": a shown row on More", r ~= nil and r:IsVisible())
	check(want[2] .. ": its label", r ~= nil and texts(r):find(want[2], 1, true) ~= nil, r and texts(r))
end
local info = D.API.SettingInfo and D.API.SettingInfo("DaylightFishing", "classicSkill")
check("Classic Zone Skill: off by default", D:Get("DaylightFishing", "classicSkill") == false)
check("Classic Zone Skill: a switch Daylight UI reads", type(info) == "table" and not info.hidden, info and tostring(info.hidden))
D.OptionsPanel.Toggle()
Advance(1.5)
-- The menu (as the tour shows it), the strip and the panel.
local F = _G.DaylightFishing
F.Preview("tour", true)
Advance(1)
local W = ns.Waters
local strip = W and W.strip
check("the Here strip on the menu", strip ~= nil and strip:IsVisible())
if strip then
	strip:GetScript("OnMouseUp")(strip, "LeftButton")
	Advance(0.5)
end
local panel = W and W.Guide and W.Guide.panel
check("the Fishing Guide opens from it", panel ~= nil and panel:IsShown())
check("its title", panel ~= nil and panel.title:GetText() ~= nil and panel.title:GetText():find(L["Fishing Guide"], 1, true) ~= nil)
check("its credit", panel ~= nil and panel.footer:IsShown())
if panel then
	panel.close:Click()
	Advance(0.5)
	check("its X closes it", not panel:IsShown())
end
F.Preview("tour", false)
Advance(1)
local errs = {} for i = errBefore + 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
