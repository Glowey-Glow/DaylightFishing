-- Glowey's Fishing's welcome, what's new and tour (the engine: Guide.lua). Loaded before Core.lua,
-- so its options can show the Help card; everything of Core.lua's is looked up when it's needed,
-- through the DaylightFishing table.
-- luacheck: read globals UnitChannelInfo
local ADDON, ns = ...
local Guide = ns.Guide
if not Guide then return end
local L = ns.L
local Pop = Guide.Pop

local function Fishing() return _G.DaylightFishing end
local function Active() local F = Fishing() return F and F.IsActive and F.IsActive() end
local function Parts()
	local F = Fishing()
	if not (F and F.TourParts) then return nil, {}, nil, nil end
	return F.TourParts()
end
-- One part of the menu on screen (Core.lua Fishing.TourPart), or nil.
local function Part(name)
	local F = Fishing()
	local f = F and F.TourPart and F.TourPart(name) or nil
	-- (The Here strip and the Fishing Guide: Waters.lua.)
	if not f and ns.Waters and ns.Waters.Part then f = ns.Waters.Part(name) end
	return f
end

-- A card's text, with "Sample" on a line of its own while the part it lights shows one
-- (TourSample.lua; the menu and the Fishing Guide say it themselves).
local function Marked(name, text)
	return function()
		local words = type(text) == "function" and text() or text
		local F = Fishing()
		if F and F.Sampled and F.Sampled(name) then return words .. "\n" .. Pop(L["Sample"]) end
		return words
	end
end

-- What's New tour helpers (Guide.lua MINOR 4): the baits shown on the menu (else the menu), the
-- bait the Apply Bait key marks (Core.lua Fishing.MarkBestBait), and an options row.
local function BaitsOrMenu()
	local menu, baits = Parts()
	if #baits > 0 then return baits end
	return menu
end
local function MarkedBait()
	local _, baits = Parts()
	for _, b in ipairs(baits) do
		if b.keyText and b.keyText:IsShown() then return b end
	end
	return nil
end
local function BaitKeyBound()
	local F = Fishing()
	return GetBindingKey ~= nil and F ~= nil and F.BAIT_BINDING ~= nil and GetBindingKey(F.BAIT_BINDING) ~= nil
end
-- Whether a setting is on (on unless saved off: every one asked here is on by default).
local function On(key)
	local P = ns.Parts
	return not (P and P.Get) or P.Get(key) ~= false
end
-- Whether f lies inside area (top to bottom), both on screen.
local function Inside(f, area)
	local t, b, at, ab = f:GetTop(), f:GetBottom(), area:GetTop(), area:GetBottom()
	return t ~= nil and b ~= nil and at ~= nil and ab ~= nil and t <= at + 1 and b >= ab - 1
end
-- The rows (by saved key, else by label) on the options page; nil when none is on screen. Daylight
-- UI has scrolled to the step's setting (Guide.OpenOption); Glowey's settings window opens at the
-- page's top, so it is scrolled here to the first row, and only rows inside it are lit.
local function Rows(list)
	local out = {}
	for _, r in ipairs(list) do
		local row = Guide.OptionRow(r[1], r[2])
		if row then out[#out + 1] = row end
	end
	local w = ns.standalone and _G.GloweyOptions or nil
	local sc, body = w and w.scroll, w and w.body
	if out[1] and sc and body then
		local all = true
		for _, row in ipairs(out) do all = all and Inside(row, sc) end
		local top, rt = body:GetTop(), out[1]:GetTop()
		if not all and top and rt then
			local most = math.max(0, (body:GetHeight() or 0) - (sc:GetHeight() or 0))
			sc:SetVerticalScroll(math.max(0, math.min(most, top - rt - 12)))
		end
		for i = #out, 1, -1 do
			if not Inside(out[i], sc) then table.remove(out, i) end
		end
	end
	return #out > 0 and out or nil
end
-- The Fishing Mode step's words, by what the settings make true: how it starts (Turn On with a Pole
-- Equipped, Equip Fishing Pole, Show the Fishing Menu), or what it does while on (Set the Sound for
-- Fishing, Re-Equip Weapons). Nothing true left to say: the key point alone.
local function ModeText()
	if Active() then
		local sound, back = On("sound"), On("restoreWeapons")
		if sound and back then return L["Pole in hand, sound set for fishing. Weapons go back on when it ends."] end
		if sound then return L["Pole in hand, sound set for fishing."] end
		return back and L["Weapons go back on when Fishing Mode ends or a fight starts."] or ""
	end
	local auto, equip, shown = On("autoMode"), On("equipPole"), On("showMenu")
	if auto and equip and shown then
		return L["Start with /fish or by equipping a pole: the pole goes on and this menu shows under the character."]
	end
	local t = {}
	if equip then
		if auto then t[#t + 1] = L["/fish or equip a pole."] end
		t[#t + 1] = L["Equips the best fishing pole in bags."]
	else
		t[#t + 1] = L["Equip a fishing pole first."]
		if auto then t[#t + 1] = L["Pole on: Fishing Mode on. Pole off: Fishing Mode off."] end
	end
	if shown then t[#t + 1] = L["Baits and the cast button, under the character."] end
	return table.concat(t, " ")
end
-- The Fishing Guide open before its step (the player's own, or Fishing Guide Always On): it stays.
local guideWasOpen = false
-- (Options open from one step to the next; closed after the last step that shows them.)
local function CloseUnlessNext(nextStep)
	if not (nextStep and nextStep.options) then Guide.CloseOptions() end
end

-- 1.12.0's lines, with the keywords in the accent (Guide.Pop): made as the file loads and again at
-- login, when the look's accent is known (the same table, refilled).
local news112 = {}
local function NewsLines()
	for k in pairs(news112) do news112[k] = nil end
	local lines = {
		string.format(L["Key bindings: %s and %s (Key Bindings > AddOns)."], Pop(L["Start or Stop Fishing"]), Pop(L["Apply Bait"])),
		string.format(L["%s marks its bait on the menu: the key and a blue ring."], Pop(L["Apply Bait"])),
		string.format(L["%s in the options: unlock and drag the menu."], Pop(L["Move the Menu"])),
		string.format(L["Renamed: %s (was Catch Popup, now under Fishing Menu) and %s (was Soft Interact)."], Pop(L["Show Each Catch"]), Pop(L["Hook Without Clicking the Bobber"])),
		string.format(L["Buttons in the settings show the state: %s or %s, and the fishing key's name."], Pop(L["Start"]), Pop(L["Stop"])),
		L["Chevrons on the menu mark what opens more: the trainer box and the catch list."],
		L["Bait time in whole minutes; the last minute in the warning color."],
	}
	for k, line in ipairs(lines) do news112[k] = line end
	return news112
end
-- 1.13.0's lines, the same way.
local news113 = {}
local function NewsLines113()
	for k in pairs(news113) do news113[k] = nil end
	local lines = {
		string.format(L["%s: one press opens a fished clam, chest or trunk."], Pop(L["Open Catches"])),
		string.format(L["%s: pick the bait, or right-click a bait on the menu."], Pop(L["Bait to Use"])),
		string.format(L["%s puts the bait back on at the next cast after the lure runs out."], Pop(L["Auto Reapply"])),
		string.format(L["Food button on the menu. %s eats at the next cast after Well Fed runs out."], Pop(L["Auto Eat"])),
		string.format(L["%s puts a fishing hat on in Fishing Mode."], Pop(L["Wear Fishing Hat"])),
		string.format(L["Keys for %s and %s: set them in the options."], Pop(L["Open Catches"]), Pop(L["Apply Bait"])),
		L["Effects, music and ambience: a switch and a volume each."],
		L["Skill row: the skill with gear, lure and food on, in the accent color."],
		L["Thin bars under the bait and the Food button: lure and Well Fed time left."],
	}
	for k, line in ipairs(lines) do news113[k] = line end
	return news113
end
-- 1.14.1's lines, the same way.
local news1141 = {}
local function NewsLines1141()
	for k in pairs(news1141) do news1141[k] = nil end
	local lines = {
		string.format(L["%s: the zone's skill on the menu's top row, in the gathering colors."], Pop(L["Classic Zone Skill"])),
		L["Menu's bottom row: icons only, clear of the labels above."],
	}
	for k, line in ipairs(lines) do news1141[k] = line end
	return news1141
end
-- 1.15.0's line, the same way: the tour's sample (TourSample.lua).
local news115 = {}
local function NewsLines115()
	news115[1] = string.format(L["%s: shows a marked sample for a missing skill, bait, food or catch."], Pop(L["Retake Tour"]))
	return news115
end
-- 1.14.0's lines, the same way.
local news114 = {}
local function NewsLines114()
	for k in pairs(news114) do news114[k] = nil end
	local lines = {
		string.format(L["%s on the menu's bottom row: the zone's three most caught items."], Pop(L["Here"])),
		string.format(L["%s: click %s. The zone's catches, zones for the level and the next rank."], Pop(L["Fishing Guide"]), Pop(L["Here"])),
		string.format(L["%s: casts, catches and getaways per zone, counts only."], Pop(L["Catch Log"])),
		string.format(L["Options: two pages, %s (basics and four keys) and %s."], Pop(ns.GameText("PROFESSIONS_FISHING", L["Fishing"])), Pop(L["More"])),
		string.format(L["%s and %s: switches in the bait and food picks."], Pop(L["Reapply When It Runs Out"]), Pop(L["Eat When Well Fed Ends"])),
		L["Game windows (map, vendors, trainers) bring the UI back while open. Dying ends Fishing Mode."],
		L["Data from Efficient Games, CC BY 4.0."],
	}
	for k, line in ipairs(lines) do news114[k] = line end
	return news114
end
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		NewsLines()
		NewsLines113()
		NewsLines114()
		NewsLines1141()
		NewsLines115()
		-- (The welcome's line with the fishing key's own name: the settings are read by now.)
		local P = ns.Parts
		local key = P and P.KeyText and P.KeyText()
		if ns.GuideSpec and key then
			ns.GuideSpec.intro = string.format(L["/fish or equip a pole. %s casts, %s again hooks."], key, key)
		end
	end)
end

-- What changed, newest first: shown once after an update ("What's new" in the options shows them again).
local NEWS = {
	{ version = "1.15.0", lines = NewsLines115() },
	{ version = "1.14.1", lines = NewsLines1141() },
	{ version = "1.14.0", lines = NewsLines114() },
	{ version = "1.13.0", lines = NewsLines113() },
	{ version = "1.12.0", lines = NewsLines(),
	  -- (The menu shows for the tour, Fishing Mode on or not, and goes again after: Fishing.TourPreview.)
	  tour = {
		start = function() local F = Fishing() if F and F.TourPreview then F.TourPreview(true) end end,
		finished = function() local F = Fishing() if F and F.TourPreview then F.TourPreview(false) end end,
		steps = {
		{ title = L["New Key Bindings"],
		  text = Marked("baits", function()
			return string.format(L["%s and %s, for keys or controller buttons."], Pop(L["Start or Stop Fishing"]), Pop(L["Apply Bait"]))
		  end),
		  key = L["Bind them in Key Bindings > AddOns."],
		  target = BaitsOrMenu },
		{ title = L["Marked Bait"],
		  when = BaitKeyBound,
		  text = Marked("baits", function()
			return string.format(L["%s uses the bait with the key in its corner and a blue ring."], Pop(L["Apply Bait"]))
		  end),
		  key = L["Fishing Mode off, no bait or a fight: the chat says why."],
		  target = MarkedBait },
		{ title = L["Chevrons"],
		  text = function()
			return string.format(L["A chevron marks what opens more: %s opens the trainer box, the catch count the catch list."], Pop(L["Fishing"]))
		  end,
		  key = L["Click a label with a chevron to open it."],
		  target = function() local menu = Parts() return menu end },
		{ title = L["Buttons Show the State"], options = true,
		  open = function() Guide.OpenOption("fishing", "autoMode") end,
		  text = function()
			return string.format(L["The buttons say what a click does now: %s or %s."], Pop(L["Start"]), Pop(L["Stop"]))
		  end,
		  key = function() return string.format(L["%s names the key in use."], L["Cast and Hook"]) end,
		  target = function()
			return Rows({ { nil, L["Start Fishing"] }, { nil, L["Cast and Hook"] } })
		  end,
		  close = CloseUnlessNext },
		{ title = L["Fishing Menu Settings"], options = true,
		  open = function() Guide.OpenOption("more", "catchPopup") end,
		  text = function()
			return string.format(L["%s unlocks the menu to drag. %s moved here from %s."], Pop(L["Move the Menu"]), Pop(L["Show Each Catch"]), L["Quiet Screen"])
		  end,
		  key = function() return string.format(L["Drag the handle, then click %s."], L["Lock"]) end,
		  target = function()
			return Rows({ { nil, L["Move the Menu"] }, { "catchPopup", L["Show Each Catch"] } })
		  end,
		  close = CloseUnlessNext },
	} } },
	{ version = "1.9.0", lines = {
		L["Works without Daylight UI: settings in /glowey, in Glowey's look or Blizzard Style. With Daylight UI: its language, look and scale."],
	} },
	{ version = "1.8.0", lines = {
		L["Controller support: catch list, trainer box, tours and Set Fishing Key."],
		L["Controller: Catch List Always On and Trainer Box Always On keep them open while fishing, cursor left free."],
	} },
	{ version = "1.7.0", lines = {
		L["Weapon Swap on the menu: the weapons that go back on when Fishing Mode ends."],
		L["Stay Faded While Moving (on by default)."],
		L["While faded, Polestar target faces, Daylight UI portraits and tooltips of hidden windows stay hidden."],
	} },
	{ version = "1.6.14", lines = {
		L["First start: pick the fishing key before the welcome."],
	} },
	{ version = "1.6.12", lines = {
		L["A short tour the first time Fishing Mode turns on. Retake Tour in the options replays it."],
		L["This note after each update, with the changes."],
		L["Newer version alert (once a session; off under Updates)."],
	} },
	{ version = "1.6.11", lines = {
		L["A fight puts the one-hand weapon and shield back on together, at once."],
	} },
}

-- (Kept on ns: Core.lua reads wasExisting, which the guide sets on it, for its first-start key pick.)
ns.GuideSpec = {
	name = "Glowey's Fishing",
	db = function() return _G.DaylightFishingDB end,
	-- (A player from before the guide: anything saved besides the guide's own.)
	existing = function()
		local db = _G.DaylightFishingDB
		if type(db) ~= "table" then return false end
		for k in pairs(db) do
			if k ~= "guide" and k ~= "updateCheck" then return true end
		end
		return false
	end,
	-- (One line: how to start, and the key. The key's name is put in at login: Intro, below.)
	intro = L["/fish or equip a pole."],
	-- (The welcome is that one line: no "What it takes over" list. GloweyLib Guide MINOR 7.)
	showTakes = false,
	tour = "fishing",
	news = NEWS,
	-- (2026-11-16: everyone gets the welcome and the tour once more with this release.)
	reset = "2026-11-16",
}
Guide.Setup(ns.GuideSpec)

-- Where the settings are in Daylight UI's options, asked when the text is drawn: GloweyLib Hub's Path
-- gives the rail's own words ("Plugins > Glowey's Fishing" on Daylight UI 3.0.1 and later, where each
-- plugin has its own section under its title; "Plugins > Glowey's > Fishing" while an older one folds
-- Glowey's plugins), nil without Daylight UI (then Glowey's own window: /glowey).
local function SettingsPath()
	local Hub = ns.Hub
	local path = Hub and Hub.Path and Hub.Path(ADDON)
	return type(path) == "string" and path ~= "" and path or nil
end

-- Each step's "key": the one thing to do or remember, drawn under the text in its own band
-- (Guide.lua). The text around it doesn't say it again.
-- (Kept on ns: the tests walk its steps, test_waters.lua.)
ns.FishingTour = {
	-- (The menu shows for the tour even with Fishing Mode off, and goes again after.)
	start = function() local F = Fishing() if F and F.TourPreview then F.TourPreview(true) end end,
	finished = function() local F = Fishing() if F and F.TourPreview then F.TourPreview(false) end end,
	steps = {
	{ title = L["Fishing Mode"],
	  text = ModeText,
	  key = function()
		if Active() then return L["Turn Fishing Mode off with the X or /fish."] end
		return L["/fish turns Fishing Mode on or off."]
	  end,
	  part = function() local menu = Parts() return menu end },
	{ title = L["Skill"],
	  text = Marked("skill", L["The skill, its rank's cap and, in the accent color, the skill with gear, bait and food."]),
	  key = L["Click it: where to train next."],
	  part = function() return Part("skill") end },
	{ title = L["Food"],
	  when = function() return Part("food") ~= nil end,
	  text = Marked("food", function()
		return string.format(L["Right-click: pick the food, and %s."], Pop(L["Eat When Well Fed Ends"]))
	  end),
	  key = L["Click: eat it."],
	  part = function() return Part("food") end },
	{ title = L["Baits"],
	  text = Marked("baits", function()
		return string.format(L["Time left under the bait on. Right-click: pick the bait, and %s."], Pop(L["Reapply When It Runs Out"]))
	  end),
	  key = L["Click a bait to put it on the pole."],
	  part = function()
		local menu, baits = Parts()
		if #baits > 0 then return baits end
		return menu
	  end },
	{ title = L["One Key"],
	  text = Marked("cast", function()
		local _, _, _, key = Parts()
		-- (Hook Without Clicking the Bobber off: the key only casts, Core.lua UpdateBinding.)
		if key and On("softInteract") then
			return L["Bobber splashes: press the same key to hook."]
		end
		return L["Click this button to cast."]
	  end),
	  key = function()
		local _, _, _, key = Parts()
		if key and Active() then
			return string.format(L["Press %s to cast and go on."], key)
		elseif key then
			return string.format(L["In Fishing Mode, %s casts."], key)
		end
		return string.format(L["%s in the options: fish with one key."], Pop(L["Cast and Hook"]))
	  end,
	  -- (Trying it only with Fishing Mode on: the pole in hand and the key bound.)
	  through = Active,
	  -- (A channel's name can come back secret in a fight: a secret is a name all the same.)
	  done = function()
		if not (Active() and UnitChannelInfo) then return false end
		local name = UnitChannelInfo("player")
		if issecretvalue and issecretvalue(name) then return true end
		return name ~= nil
	  end,
	  part = function() local _, _, cast = Parts() return cast end },
	{ title = L["Open Catches"],
	  when = function() return Part("open") ~= nil end,
	  text = Marked("open", L["A fished clam, chest or trunk: click to open one."]),
	  key = L["One press opens one catch."],
	  part = function() return Part("open") end },
	{ title = L["Weapon Swap"],
	  when = function() return Part("weapons") ~= nil end,
	  text = Marked("weapons", L["Goes back on when Fishing Mode ends."]),
	  key = L["Fights: end Fishing Mode and put weapons back on."],
	  part = function() return Part("weapons") end },
	{ title = L["Caught"],
	  text = Marked("caught", L["This session's catches."]),
	  key = L["Click: catch list"],
	  part = function() return Part("caught") end },
	{ title = L["Here"],
	  when = function() return Part("here") ~= nil end,
	  text = Marked("here", L["What is caught in this zone, the most first, with its share of the catches."]),
	  key = L["Click it: the Fishing Guide."],
	  part = function() return Part("here") end },
	{ title = L["Fishing Guide"],
	  when = function() return Part("here") ~= nil end,
	  -- (The panel opens for this step and closes after it, unless it was open already: Waters.lua /
	  -- WatersGuide.lua.)
	  open = function()
		guideWasOpen = Part("guide") ~= nil
		if ns.Waters and ns.Waters.Open then ns.Waters.Open(true) end
	  end,
	  close = function()
		if not guideWasOpen and ns.Waters and ns.Waters.Open then ns.Waters.Open(false) end
	  end,
	  text = L["This zone's catches and quest levels, zones for the level, and the next rank."],
	  key = L["Click a zone: waypoint."],
	  target = function() return Part("guide") end },
	{ title = L["Fights"],
	  -- (Re-Equip Weapons off: they don't, so the key point alone.)
	  text = function() return On("restoreWeapons") and L["Weapons go back on at once, shield and all."] or "" end,
	  key = L["A fight ends Fishing Mode: turn it on again after."] },
	{ title = L["Classic Zone Skill"], options = true,
	  open = function() Guide.OpenOption("more", "classicSkill") end,
	  text = L["Off by default. On: the Fishing Guide adds the zone's skill from Classic data."],
	  -- (On already: nothing to turn on.)
	  key = function() return not (ns.Parts and ns.Parts.Get("classicSkill") == true) and L["Turn it on here."] or nil end,
	  target = function() return Rows({ { "classicSkill", L["Classic Zone Skill"] } }) end,
	  close = CloseUnlessNext },
	{ title = L["Settings"],
	  text = function()
		return string.format(L["%s: the basics and the four keys. %s: the rest. %s there replays this tour."],
			Pop(L["Fishing"]), Pop(L["More"]), Pop(L["Retake Tour"]))
	  end,
	  key = function()
		local path = not ns.standalone and SettingsPath()
		if path then return string.format(L["Find them in Daylight UI's options: %s."], path) end
		return string.format(L["Find them in Glowey's settings: %s."], "/glowey")
	  end },
} }
Guide.AddTour("fishing", ns.FishingTour)
