-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Food to Use and Auto Eat on Daylight UI's REAL options window (run.py's check_real_dui): shown rows
-- on the Fishing page's Fishing Menu card with their labels; Daylight UI reads Food to Use as a
-- dropdown (Best (Auto) first, then the 6 foods) and Auto Eat as a toggle, off by default, neither
-- hidden, with their hover texts; the real dropdown opens with all 7 choices on shown rows, and a
-- click on one saves Food to Use.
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
Guide.OpenOption("fishing", "foodToUse")
Advance(1.5)
local r = Guide.OptionRow("foodToUse")
check("Food to Use: a shown row", r ~= nil and r:IsVisible())
check("Food to Use: its label", r ~= nil and texts(r):find(L["Food to Use"], 1, true) ~= nil, r and texts(r))
check("Food to Use: its choice reads Best (Auto)", r ~= nil and texts(r):find(L["Best (Auto)"], 1, true) ~= nil, r and texts(r))
local info = D.API.SettingInfo("DaylightFishing", "foodToUse")
local ch = type(info) == "table" and info.choices or {}
check("Food to Use: a dropdown, not hidden", type(info) == "table" and info.type == "dropdown" and not info.hidden, info and info.type)
check("Food to Use: Best (Auto) first, then the 6 foods", #ch == 7 and ch[1].key == "auto", #ch)
DropdownPick("foodToUse", 7, 3)
check("Food to Use: its hover text", type(info) == "table" and type(info.desc) == "string" and info.desc:find(L["Food"], 1, true) ~= nil, info and info.desc)
Guide.OpenOption("fishing", "autoEat")
Advance(1.5)
r = Guide.OptionRow("autoEat")
check("Auto Eat: a shown row", r ~= nil and r:IsVisible())
check("Auto Eat: its label", r ~= nil and texts(r):find(L["Auto Eat"], 1, true) ~= nil, r and texts(r))
info = D.API.SettingInfo("DaylightFishing", "autoEat")
check("Auto Eat: a toggle, not hidden, its hover text", type(info) == "table" and info.type == "toggle" and not info.hidden
	and info.desc == L["When Well Fed runs out, the next cast press eats the food."], info and info.desc)
check("Auto Eat: off by default", D.API.GetSetting("DaylightFishing", "autoEat") == false)
D.OptionsPanel.Toggle()
Advance(1.5)
local errs = {} for i = errBefore + 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
