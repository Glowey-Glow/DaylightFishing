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
	intro = L["Fishing Mode: pole on, sound set for fishing, one key to cast and hook. Turn it on with the Fishing Mode data text or /fish."],
	takes = function()
		return {
			L["Weapons: the best fishing pole goes on; weapons return when Fishing Mode ends."],
			L["Sound, soft interact and auto loot: restored when Fishing Mode ends."],
			L["One key: casts, then hooks. Pick it with Set Fishing Key."],
			L["Fights: end Fishing Mode and put weapons back on."],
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
			return L["Pole in hand, sound set for fishing. Weapons go back on when it ends."]
		end
		return L["Turn it on with the Fishing Mode data text or macro: the pole goes on and this menu shows under the character."]
	  end,
	  key = function()
		if Active() then return L["Turn Fishing Mode off with the X, the data text or /fish."] end
		return L["/fish turns Fishing Mode on or off."]
	  end,
	  part = function() local menu = Parts() return menu end },
	{ title = L["Baits"],
	  text = function()
		return string.format(L["Bait time left: top right of the menu. %s (Key Bindings > AddOns) does it with one key."], Pop(L["Put Best Bait On"]))
	  end,
	  key = L["Click a bait to put it on the pole."],
	  part = function()
		local menu, baits = Parts()
		if #baits > 0 then return baits end
		return menu
	  end },
	{ title = L["One Key"],
	  text = function()
		local _, _, _, key = Parts()
		if key then
			return L["Bobber splashes: press the same key to hook."]
		end
		return L["Click this button to cast."]
	  end,
	  key = function()
		local _, _, _, key = Parts()
		if key and Active() then
			return string.format(L["Press %s to cast and go on."], key)
		elseif key then
			return string.format(L["In Fishing Mode, %s casts."], key)
		end
		return L["Set Fishing Key in the options: one key to cast and hook."]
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
	  text = L["Top bar: fishing skill. Bottom count: this session's catch."],
	  key = L["Click either: where to train next, or the catch list."],
	  part = function() local menu = Parts() return menu end },
	{ title = L["Fights"],
	  text = L["Weapons go back on at once, shield and all."],
	  key = L["A fight ends Fishing Mode: turn it on again after."] },
	{ title = L["Settings"],
	  text = function()
		return string.format(L["Key, sound and the Fishing Mode macro are in the settings. %s there replays this tour."], Pop(L["Retake Tour"]))
	  end,
	  key = function()
		if ns.standalone then
			return string.format(L["Find them in Glowey's settings: %s."], "/glowey")
		end
		return string.format(L["Find them in Daylight UI's options: %s."], SettingsPath())
	  end },
} })
