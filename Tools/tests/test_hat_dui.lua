-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Wear Fishing Hat and Auto Reapply on Daylight UI's REAL options window (run.py's check_real_dui): a shown switch row
-- on the Fishing page's Fishing Mode card, with its label; Daylight UI reads it as a toggle, on by
-- default, not hidden, with its hover text.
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
Guide.OpenOption("fishing", "wearHat")
Advance(1.5)
local r = Guide.OptionRow("wearHat")
check("Wear Fishing Hat: a shown row", r ~= nil and r:IsVisible())
check("Wear Fishing Hat: its label", r ~= nil and texts(r):find(L["Wear Fishing Hat"], 1, true) ~= nil, r and texts(r))
local info = D.API.SettingInfo("DaylightFishing", "wearHat")
check("a toggle, not hidden", type(info) == "table" and info.type == "toggle" and not info.hidden, info and info.type)
check("its hover text", type(info) == "table" and info.desc == L["Puts a fishing hat on with the pole; the replaced one goes back after."], info and info.desc)
check("on by default", D.API.GetSetting and D.API.GetSetting("DaylightFishing", "wearHat") == true)
-- Auto Reapply, on the Fishing Menu card after Bait to Use.
Guide.OpenOption("fishing", "autoReapply")
Advance(1.5)
r = Guide.OptionRow("autoReapply")
check("Auto Reapply: a shown row", r ~= nil and r:IsVisible())
check("Auto Reapply: its label", r ~= nil and texts(r):find(L["Auto Reapply"], 1, true) ~= nil, r and texts(r))
info = D.API.SettingInfo("DaylightFishing", "autoReapply")
check("Auto Reapply: a toggle, not hidden, its hover text", type(info) == "table" and info.type == "toggle" and not info.hidden
	and info.desc == L["When the lure runs out, the next cast press puts the bait back on."], info and info.desc)
check("Auto Reapply: off by default", D.API.GetSetting("DaylightFishing", "autoReapply") == false)
D.OptionsPanel.Toggle()
Advance(1.5)
local errs = {} for i = errBefore + 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
