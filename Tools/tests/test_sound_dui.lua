-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Sound While Fishing on Daylight UI's REAL options window (run.py's check_real_dui): Set Effects,
-- Set Music and Set Ambience are shown switch rows, each followed by its volume slider; Daylight UI
-- reads each slider with 1% steps; with a switch turned off (Set the Sound for Fishing on), its own
-- slider is disabled, as Daylight UI reads it and as its row draws it, and the other two stay live.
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
Guide.OpenOption("more", "setSfx")
Advance(1.5)
for _, p in ipairs({ { "setSfx", "Set Effects", "sfxVolume" }, { "setMusic", "Set Music", "musicVolume" },
		{ "setAmbience", "Set Ambience", "ambienceVolume" } }) do
	local r = Guide.OptionRow(p[1])
	check(p[2] .. ": a shown row", r ~= nil and r:IsVisible())
	check(p[2] .. ": its label", r ~= nil and texts(r):find(L[p[2]], 1, true) ~= nil, r and texts(r))
	local sw = D.API.SettingInfo("DaylightFishing", p[1])
	check(p[2] .. ": a switch, its hover text", type(sw) == "table" and sw.type == "toggle" and sw.desc == L["Off: the game's own volume."], sw and sw.desc)
	local sl = D.API.SettingInfo("DaylightFishing", p[3])
	check(p[3] .. ": a slider in 1% steps, not hidden", type(sl) == "table" and sl.type == "slider" and sl.step == 0.01 and not sl.hidden, sl and sl.step)
	check(p[3] .. ": its row shown", Guide.OptionRow(p[3]) ~= nil and Guide.OptionRow(p[3]):IsVisible())
end
-- Each switch off in turn: its slider disabled (API.SettingInfo and the drawn row), the others live.
D:Set("DaylightFishing", "sound", true)
local PAIRS = { { "setSfx", "sfxVolume" }, { "setMusic", "musicVolume" }, { "setAmbience", "ambienceVolume" } }
for _, p in ipairs(PAIRS) do
	D:Set("DaylightFishing", p[1], false)
	Advance(1)
	Guide.OpenOption(p[2] == "sound" and "fishing" or "more", p[2])
	Advance(1.5)
	local info = D.API.SettingInfo("DaylightFishing", p[2])
	local row = Guide.OptionRow(p[2])
	check(p[1] .. " off: " .. p[2] .. " disabled", type(info) == "table" and info.disabled == true, info and tostring(info.disabled))
	check(p[1] .. " off: " .. p[2] .. "'s row grayed", row ~= nil and row.disabled == true, row and tostring(row.disabled))
	for _, q in ipairs(PAIRS) do
		if q[2] ~= p[2] then
			local other = D.API.SettingInfo("DaylightFishing", q[2])
			check(p[1] .. " off: " .. q[2] .. " live", type(other) == "table" and not other.disabled, other and tostring(other.disabled))
		end
	end
	D:Set("DaylightFishing", p[1], true)
	Advance(1)
	info = D.API.SettingInfo("DaylightFishing", p[2])
	check(p[1] .. " on again: " .. p[2] .. " live", type(info) == "table" and not info.disabled)
end
D.OptionsPanel.Toggle()
Advance(1.5)
local errs = {} for i = errBefore + 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
