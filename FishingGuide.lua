-- Glowey's Fishing's welcome, what's new and tour (the engine: Guide.lua). Loaded before Core.lua,
-- so its options can show the Help card; everything of Core.lua's is looked up when it's needed,
-- through the DaylightFishing table.
-- luacheck: read globals UnitChannelInfo
local _, ns = ...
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

-- What changed, newest first: shown once after an update ("What's new" in the options shows them again).
local NEWS = {
	{ version = "1.9.0", lines = {
		L["Works without Daylight UI: its settings are in Glowey's settings (/glowey), in Glowey's look or Blizzard Style. With Daylight UI it follows its language, look and scale."],
	} },
	{ version = "1.8.0", lines = {
		L["Controller support: the catch list, the trainer box, the tours and Set Fishing Key work with a controller."],
		L["For controller players: Catch List Always On and Trainer Box Always On keep them open while you fish, without taking the cursor."],
	} },
	{ version = "1.7.0", lines = {
		L["Weapon Swap on the menu: the weapons that go back on when Fishing Mode ends."],
		L["Stay faded while moving (on to start): walking about keeps the UI faded."],
		L["While faded, Polestar's target faces, Daylight UI's portraits and the tooltips of windows out of sight stay hidden."],
	} },
	{ version = "1.6.14", lines = {
		L["On the first start you pick your fishing key, before the welcome."],
	} },
	{ version = "1.6.12", lines = {
		L["A short tour of Fishing Mode, the first time it turns on. Retake Tour in the options shows it again."],
		L["A note like this one after each update, with what changed."],
		L["Tells you when a newer version is out (once a session; switch it off under Updates)."],
	} },
	{ version = "1.6.11", lines = {
		L["A fight puts your one-hand weapon and your shield back on together, right as it starts."],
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
	intro = L["Fishing Mode puts your pole on, sets the sound for fishing and gives you one key to cast and hook. Turn it on from the Fishing Mode data text or /fish."],
	takes = function()
		return {
			L["Your weapons, while Fishing Mode is on: your best fishing pole goes on, and your weapons come back when it ends."],
			L["Sound, soft interact and auto loot, while Fishing Mode is on: set back as they were when it ends."],
			L["One key, while you fish: it casts, then hooks the fish. Pick it with Set Fishing Key."],
			L["Fights: a fight ends Fishing Mode and puts your weapons back on."],
		}
	end,
	tour = "fishing",
	news = NEWS,
	-- (2026-11-16: everyone gets the welcome and the tour once more with this release.)
	reset = "2026-11-16",
}
Guide.Setup(ns.GuideSpec)

-- Where the settings are in Daylight UI's options: with two or more of Glowey's plugins, their pages
-- fold under one "Glowey's" entry on the rail (GloweyLib Hub.lua), else "Fishing" is its own entry.
local function SettingsPath()
	local Hub = ns.Hub
	if Hub and Hub.Active and Hub.Active(ns.DUI) then return L["Plugins > Glowey's > Fishing"] end
	return L["Plugins > Fishing"]
end

-- Each step's "key": the one thing to do or remember, drawn under the text in its own band
-- (Guide.lua). The text around it doesn't say it again.
Guide.AddTour("fishing", {
	-- (The menu shows for the tour even with Fishing Mode off, and goes again after.)
	start = function() local F = Fishing() if F and F.TourPreview then F.TourPreview(true) end end,
	finished = function() local F = Fishing() if F and F.TourPreview then F.TourPreview(false) end end,
	steps = {
	{ title = L["Fishing Mode"],
	  text = function()
		if Active() then
			return L["This is Fishing Mode: your pole is in hand and the sound is set for fishing. When it ends, your weapons go back on."]
		end
		return L["Turn Fishing Mode on from the Fishing Mode data text or the Fishing Mode macro: your pole goes on and this menu shows under your character."]
	  end,
	  key = function()
		if Active() then return L["Turn Fishing Mode off with the X, the data text or /fish."] end
		return L["Type /fish to turn Fishing Mode on or off."]
	  end,
	  part = function() local menu = Parts() return menu end },
	{ title = L["Baits"],
	  text = L["The time a bait has left shows at the top right of the menu. Put Best Bait On, in the game's Key Bindings (AddOns), does it with one key."],
	  key = L["Click a bait to put it on your fishing pole."],
	  part = function()
		local menu, baits = Parts()
		if #baits > 0 then return baits end
		return menu
	  end },
	{ title = L["One Key"],
	  text = function()
		local _, _, _, key = Parts()
		if key then
			return L["When the bobber splashes, press the same key again to hook the fish."]
		end
		return L["Click this button to cast."]
	  end,
	  key = function()
		local _, _, _, key = Parts()
		if key and Active() then
			return string.format(L["Press %s to cast: the tour goes on once you do."], key)
		elseif key then
			return string.format(L["While Fishing Mode is on, %s casts."], key)
		end
		return L["Pick one key to cast and hook with Set Fishing Key in the options."]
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
	{ title = L["Skill and Catch"],
	  text = L["The bar on top shows your fishing skill, and the count at the bottom your catch this session."],
	  key = L["Click either one: where to train next, or the list of your catch."],
	  part = function() local menu = Parts() return menu end },
	{ title = L["Fights"],
	  text = L["Your weapons go back on at once, shield and all."],
	  key = L["A fight ends Fishing Mode: turn it on again once the fight is over."] },
	{ title = L["Settings"],
	  text = function()
		return string.format(L["Your key, the sound and a Fishing Mode macro are all in the settings. %s there shows this tour again."], Pop(L["Retake Tour"]))
	  end,
	  key = function()
		if ns.standalone then
			return string.format(L["Find them in Glowey's settings: %s."], "/glowey")
		end
		return string.format(L["Find them in Daylight UI's options: %s."], SettingsPath())
	  end },
} })
