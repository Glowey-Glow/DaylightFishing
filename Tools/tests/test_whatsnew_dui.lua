-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The 1.12.0 What's New tour (FishingGuide.lua) on Daylight UI's REAL options code (run.py's
-- check_real_dui: the installed Daylight UI, stand_in.lua, then this addon): the options steps
-- (Buttons Show the State: autoMode's page, the Start Fishing and Cast and Hook
-- rows; Fishing Menu Settings: Move the Menu and the catchPopup row) open the Fishing page, light
-- shown rows, and the options close after them; the engine walks the tour from What's New; with
-- Daylight UI's motion on (a closing window fades, here it never ends) the options stay closed after
-- Done on the last step and after a skip on or after them, and options open before the tour come
-- back on their page.
Login()
Advance(3)
if _G.DaylightUIInstaller then _G.DaylightUIInstaller:Hide() end
Advance(0.5)
local D = DaylightUI
-- (Motion off first: a window closes at once, as it ends up after its fade in the game.)
D.Motion.On = function() return false end
local ns = NSOF.DaylightFishing
local Guide = ns.Guide
local L = ns.L
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function visible(t)
	if type(t) ~= "table" then return false end
	if t.GetObjectType then return t:IsVisible() == true end
	if #t == 0 then return false end
	for _, f in ipairs(t) do if not (f.IsVisible and f:IsVisible()) then return false end end
	return true
end
-- The tour's card (Guide.lua's: a frame with a key band, Next and the count).
local function find(f, seen)
	if type(f) ~= "table" or seen[f] then return nil end
	seen[f] = true
	if rawget(f, "key") and rawget(f, "next") and rawget(f, "count") then return f end
	for _, k in ipairs(rawget(f, "__kids") or {}) do local c = find(k, seen) if c then return c end end
	return nil
end
local function TourCard() return find(UIParent, {}) end
local function optionsOpen() return D.OptionsPanel.IsShown() == true end

check("on Daylight UI (not standalone)", ns.standalone ~= true and Guide ~= nil)
local entry
for _, n in ipairs(ns.GuideSpec.news) do if n.version == "1.12.0" then entry = n end end
check("newest news 1.15.0, then 1.14.1, 1.14.0, 1.13.0, 1.12.0", ns.GuideSpec.news[1].version == "1.15.0" and ns.GuideSpec.news[2].version == "1.14.1"
	and ns.GuideSpec.news[3].version == "1.14.0" and ns.GuideSpec.news[4].version == "1.13.0" and ns.GuideSpec.news[5] == entry)
local steps = entry.tour.steps
check("the 1.12.0 tour has 5 steps", #steps == 5, #steps)

-- Each options step alone: open() shows the Fishing page and lights shown rows; close(nil) closes.
local byTitle = {}
for _, s in ipairs(steps) do byTitle[s.title] = s end
local function alone(title, want)
	local s = byTitle[title]
	local okO, errO = pcall(s.open)
	Advance(1.5)
	local page = D.OptionsPanel.Current()
	check(title .. ": open() shows the options", okO and optionsOpen(), errO)
	check(title .. ": on Fishing's page", type(page) == "string" and page:find("^DaylightFishing%.") ~= nil, page)
	local okT, tgt = pcall(s.target)
	check(title .. ": target() lights " .. want .. " shown rows", okT and visible(tgt) and #tgt == want,
		okT and type(tgt) == "table" and #tgt or tostring(tgt))
	local okC, errC = pcall(s.close, nil)
	Advance(1.5)
	check(title .. ": close() at the end closes the options", okC and not optionsOpen(), errC)
	return tgt
end
local rows4 = alone(L["Buttons Show the State"], 2)
local rows5 = alone(L["Fishing Menu Settings"], 2)
-- (Step 5's second row is the catchPopup setting itself, found by its key.)
local pf = D.OptionsPanel.PageFrame and D.OptionsPanel.PageFrame()
check("step 5 lights the catchPopup row", type(rows5) == "table" and pf ~= nil and select(2, pf.Find("catchPopup")) == rows5[2])
local function texts(f)
	local t = {}
	for _, r in ipairs({ f:GetRegions() }) do if r.GetText and r:GetText() then t[#t + 1] = r:GetText() end end
	for _, c in ipairs({ f:GetChildren() }) do for _, r in ipairs({ c:GetRegions() }) do if r.GetText and r:GetText() then t[#t + 1] = r:GetText() end end end
	return table.concat(t, "|")
end
-- (Read after close(): the window is hidden, so by the rows' own texts.)
check("step 4's rows are Start Fishing and Cast and Hook", type(rows4) == "table"
	and texts(rows4[1]):find(L["Start Fishing"], 1, true) == 1 and texts(rows4[2]):find(L["Cast and Hook"], 1, true) == 1,
	type(rows4) == "table" and (texts(rows4[1]) .. " // " .. texts(rows4[2])))
-- Step 4 then 5: the options stay open from one to the next.
byTitle[L["Buttons Show the State"]].open()
Advance(1.5)
byTitle[L["Buttons Show the State"]].close(byTitle[L["Fishing Menu Settings"]])
Advance(0.5)
check("step 4 to 5: the options stay open", optionsOpen())
byTitle[L["Fishing Menu Settings"]].close(nil)
Advance(1.5)
check("after step 5: closed", not optionsOpen())

-- The engine from What's New, motion off then on.
local G = _G.DaylightFishingDB and _G.DaylightFishingDB.guide
local function start()
	-- (Hidden until it stays hidden: the welcome waiting behind it (GloweyLib Guide MINOR 7) shows in
	-- the setup window a frame after it hides, where the old 5 s retry only did so by its timing.)
	for _ = 1, 3 do
		if _G.DaylightUIInstaller and _G.DaylightUIInstaller:IsShown() then _G.DaylightUIInstaller:Hide() end
		Advance(0.1)
	end
	-- (As after an update from 1.11: every newer version listed, 1.12.0's tour among them. News(true)
	-- lists only the newest 3 (GloweyLib Guide NEWS_MAX), which since 1.14.1 leaves 1.12.0 out.)
	local db = _G.DaylightFishingDB and _G.DaylightFishingDB.guide
	if db then db.newsSeen = "1.11.0" end
	Guide.News(false)
	Advance(0.5)
	local okR = Guide.Run(Guide.NEWS_TOUR, false) == true
	Advance(1.5)
	return okR
end
local function walk()
	local n = 0
	while Guide.Running() and n < 10 do
		n = n + 1
		Guide.Next()
		Advance(1.5)
	end
	return n
end
check("What's New starts the tour", start(), G and G.newsSeen)
local cards = walk()
check("the tour walked and ended", not Guide.Running() and cards >= 4, cards)
check("after it: no options", not optionsOpen())
local menu = _G.DaylightFishing.TourParts()
check("after it: the menu preview hidden", not (menu and menu:IsShown()))

D.Motion.On = function() return true end
for _, mode in ipairs({ "Done", "Skip on step 5", "Skip on step 4" }) do
	check(mode .. ": tour starts (motion on)", start())
	local stops = mode == "Skip on step 4" and 1 or 2
	-- (Up to the options steps: the last two of the run.)
	local n, title = 0, nil
	while Guide.Running() and n < 10 do
		local card = TourCard()
		title = card and card:IsShown() and card.title:GetText()
		if title == L["Buttons Show the State"] then break end
		n = n + 1
		Guide.Next()
		Advance(1.5)
	end
	check(mode .. ": reached step 4 on the options", title == L["Buttons Show the State"] and optionsOpen(), title)
	if stops == 2 then Guide.Next() Advance(1.5) end
	if mode == "Done" then Guide.Next() else Guide.Skip() end
	Advance(1.5)
	check(mode .. ": ended", not Guide.Running())
	check(mode .. ": the options stay closed (motion on)", not optionsOpen())
end
-- Open before the tour: open again after it, on the page they were on.
D.OptionsPanel.Show("home")
Advance(0.5)
local before = D.OptionsPanel.Current()
check("options open before the tour", optionsOpen() and start())
walk()
Advance(1.5)
check("open again after the tour, on their page", optionsOpen() and D.OptionsPanel.Current() == before,
	tostring(D.OptionsPanel.Current()) .. " / " .. tostring(before))
D.OptionsPanel.Toggle()
D.Motion.On = function() return false end
Advance(0.5)

-- The Fishing tour's Settings step names the way to the settings as the rail draws it: under
-- "Plugins", the section's own label (Daylight UI 3.0.1 and later: the RegisterPlugin title, each
-- plugin in its own section). Before 2026-12-17 it said "Plugins > Fishing", a label the rail never shows.
do
	local settings
	for _, s in ipairs(ns.FishingTour.steps) do if s.title == L["Settings"] then settings = s end end
	local okK, key = pcall(settings.key)
	local rail = D.OptionsNav.LabelOf("DaylightFishing.fishing")
	local want = string.format(L["Find them in Daylight UI's options: %s."], "Plugins > " .. tostring(rail))
	check("Settings step: the rail's own label (" .. tostring(rail) .. ")", okK and key == want and rail == "Glowey's Fishing",
		tostring(key))
end

local errs = {} for i = 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
