-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Bait to Use on Daylight UI's REAL options window (run.py's check_real_dui, after
-- test_open_dui.lua in the same run): the Fishing page shows the Bait to Use row (found by its key,
-- shown, with its label and its choice Best (Auto)), and Daylight UI's own read of the row
-- (API.SettingInfo) lists Best (Auto) first and every bait after, not hidden; the real dropdown
-- opens with all 10 choices on shown rows, and a click on one saves Bait to Use.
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

-- The real dropdown (Options/Widgets.lua W.dropdown, W.OpenMenu): the row's box clicked opens the
-- shared list; every choice on a shown row (W.MenuRow, up to W.MENU_MAX_ROWS = 12 before it
-- scrolls) with its text; a row clicked saves the pick and closes the list.
local function DropdownPick(key, wantN, pickIndex)
	local W = D.Widgets
	local row = Guide.OptionRow(key)
	local box = row and row.control
	check(key .. ": the row's dropdown box", box ~= nil and box.dropdown == true)
	if not box then return end
	box:Click("LeftButton")
	Advance(0.5)
	check(key .. ": a click opens the list", W.menuOwner == box, tostring(W.menuOwner))
	local info = D.API.SettingInfo("DaylightFishing", key)
	local ch = type(info) == "table" and info.choices or {}
	local plain = function(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
	local shown, same = 0, true
	for i = 1, W.MENU_MAX_ROWS + 1 do
		local r = W.MenuRow(i)
		if r and r:IsVisible() then
			shown = shown + 1
			if not (ch[i] and r.key == ch[i].key and plain(r.text:GetText()) == plain(ch[i].text)) then
				same = false
			end
		end
	end
	check(key .. ": all " .. wantN .. " choices on shown rows (under the 12 that fit)", shown == wantN and wantN <= W.MENU_MAX_ROWS, shown)
	check(key .. ": each row reads its choice, in order", same)
	local pick = W.MenuRow(pickIndex)
	local want = pick and pick.key
	if pick then pick:Click("LeftButton") end
	Advance(0.5)
	check(key .. ": a row clicked saves it", want ~= nil and D.API.GetSetting("DaylightFishing", key) == want,
		tostring(want) .. " / " .. tostring(D.API.GetSetting("DaylightFishing", key)))
	check(key .. ": the list closes", W.menuOwner == nil)
	check(key .. ": the box reads the pick", plain(box.text:GetText()) == plain(ch[pickIndex] and ch[pickIndex].text), box.text:GetText())
	D:Set("DaylightFishing", key, "auto")
	Advance(0.5)
end
local errBefore = #ERRORS
Guide.OpenOption("fishing", "baitToUse")
Advance(1.5)
local page = D.OptionsPanel.Current()
check("the options open on Fishing's page", D.OptionsPanel.IsShown() == true and type(page) == "string" and page:find("^DaylightFishing%.") ~= nil, page)
local r = Guide.OptionRow("baitToUse")
check("Bait to Use: a shown row", r ~= nil and r:IsVisible())
check("its label reads Bait to Use", r ~= nil and texts(r):find(L["Bait to Use"], 1, true) ~= nil, r and texts(r))
check("its choice reads Best (Auto)", r ~= nil and texts(r):find(L["Best (Auto)"], 1, true) ~= nil, r and texts(r))
local info = D.API and D.API.SettingInfo and D.API.SettingInfo("DaylightFishing", "baitToUse")
local ch = type(info) == "table" and info.choices or {}
check("Daylight UI reads the row: a dropdown, not hidden", type(info) == "table" and info.type == "dropdown" and not info.hidden, info and info.type)
check("Best (Auto) first, then the 9 baits", #ch == 10 and ch[1].key == "auto" and ch[1].text == L["Best (Auto)"], #ch)
DropdownPick("baitToUse", 10, 4)
check("its hover text names the Apply Bait key", type(info) == "table" and type(info.desc) == "string" and info.desc:find(L["Apply Bait"], 1, true) ~= nil, info and info.desc)
D.OptionsPanel.Toggle()
Advance(1.5)
local errs = {} for i = errBefore + 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
