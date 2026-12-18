-- Glowey's Fishing: its options, two pages (Daylight UI's options under Plugins, or /glowey without
-- it). Kept out of Core.lua (at Lua 5.1's 200 locals in its main function); reaches Core through
-- ns.Parts and the DaylightFishing table.
--   Fishing: what a player sets on day one. Basics (start, the pole, the menu, the fade, the sound)
--     and Keys (each of the four keys, set in the same key box: Core.lua Fishing.SetKey / KeyRow).
--   More: the rest, by part.
-- Bait to Use, Food to Use, Auto Reapply and Auto Eat are set in the bait and food pick windows
-- (right-click a bait or the Food button: Core.lua Fishing.OpenPick). No setting key changed:
-- only rows moved and labels renamed.
local ADDON, ns = ...
local P = ns.Parts
if not P then return end
local L = ns.L
local DUI = ns.DUI or _G.DaylightUI   -- (ns.DUI: Host.lua; the global only in the offline tests)
local Fishing = _G.DaylightFishing
local Pop = P.Pop

local function NotSound(get) return get("sound") == false end
-- A volume slider: grayed while Set the Sound for Fishing or its own switch is off.
local function NotSlider(key) return function(get) return get("sound") == false or get(key) == false end end
-- Rows about Daylight UI's own look and frames: not there without it (Host.lua). Without it the
-- menu's opacity is the Glowey window opacity (General in /glowey).
local function NoDaylight() return ns.standalone == true end
local function NoFade(get) return get("fadeUI") == false end
local function NoOpen(get) return get("openCatches") == false end

local fishing = { id = "fishing", label = ns.GameText("PROFESSIONS_FISHING", L["Fishing"]),
	desc = L["Start: /fish or equip a pole."],
	groups = {
		{ label = L["Basics"], items = {
			-- (A function text is read again each time the page is drawn: Fishing.Changed redraws it
			-- as Fishing Mode starts or stops.)
			{ type = "button", label = L["Start Fishing"], func = function() Fishing.Toggle() end,
			  text = function() return P.Active() and L["Stop"] or L["Start"] end },
			{ type = "toggle", key = "autoMode", label = L["Turn On with a Pole Equipped"],
			  desc = L["Pole on: Fishing Mode on. Pole off: Fishing Mode off."] },
			{ type = "toggle", key = "equipPole", label = L["Equip Fishing Pole"],
			  desc = L["Equips the best fishing pole in bags."] },
			{ type = "toggle", key = "showMenu", label = L["Show the Fishing Menu"],
			  desc = L["Baits and the cast button, under the character."] },
			{ type = "toggle", key = "fadeUI", label = L["Fade the UI"],
			  desc = L["All but the fishing menu fades. Back while chatting, looting by hand or fighting, and when Fishing Mode ends."] },
			{ type = "toggle", key = "sound", label = L["Set the Sound for Fishing"],
			  desc = L["Effects up for the splash; music and ambience down. Restored when Fishing Mode ends."] },
		} },
		-- (Each in the same key box. The three bindings are in Key Bindings > AddOns too.)
		{ label = L["Keys"], items = {
			{ type = "button", label = L["Cast and Hook"], func = function() Fishing.SetKey() end,
			  text = function() return P.KeyText() or L["Not Set"] end,
			  desc = L["Casts and hooks in Fishing Mode."] },
			Fishing.KeyRow(Fishing.BAIT_BINDING, L["Apply Bait"], L["Puts %s on the pole."]:format(Pop(L["Bait to Use"]))),
			Fishing.KeyRow(Fishing.OPEN_BINDING, L["Open Catches"], L["One press opens one catch."], NoOpen),
			Fishing.KeyRow(Fishing.TOGGLE_BINDING, L["Start or Stop Fishing"], L["Fishing Mode on or off, anywhere."]),
		} },
	} }

local more = { id = "more", label = L["More"],
	desc = L["Gear, menu, fade, sound and controller."],
	groups = {
		{ label = L["Gear"], items = {
			{ type = "toggle", key = "restoreWeapons", label = L["Re-Equip Weapons"],
			  desc = L["Weapons go back on when Fishing Mode ends or a fight starts."] },
			-- (Hat.Wear / Hat.Restore: its own round trip, not tied to Re-Equip Weapons.)
			{ type = "toggle", key = "wearHat", label = L["Wear Fishing Hat"],
			  desc = L["Puts a fishing hat on with the pole; the replaced one goes back after."] },
		} },
		{ label = L["Menu"], items = {
			-- (Unlock / Lock: Fishing.MoveMenu; the page is drawn again on UnlockChanged.)
			{ type = "button", label = L["Move the Menu"], func = function() Fishing.MoveMenu() end,
			  text = function() return Fishing.Unlocked() and L["Lock"] or L["Unlock"] end,
			  desc = L["Drag the handle, then click %s."]:format(Pop(L["Lock"])) },
			{ type = "slider", key = "menuScale", label = L["Menu Size"], min = 0.7, max = 1.6, step = 0.05, unit = "%" },
			-- (A note beside the fishing menu, not part of the quiet screen's fade.)
			{ type = "toggle", key = "catchPopup", label = L["Show Each Catch"],
			  desc = L["After each cast, left of the menu: %s with the catch, or %s."]:format(Pop(L["Caught"]), Pop(L["Fish Got Away"])) },
			-- (Open.lua: one press opens one; never by itself.)
			{ type = "toggle", key = "openCatches", label = L["Open Catches"],
			  desc = L["Fished clams, chests and trunks: one press opens each."] },
			{ type = "toggle", key = "openPrompt", label = L["Open Catches Outside Fishing Mode"],
			  desc = L["Its own window while Fishing Mode is off. %s moves it."]:format(Pop(L["Move the Menu"])),
			  disabled = NoOpen },
			{ type = "button", label = L["Make a Macro"], func = function() Fishing.MakeMacro() end, text = L["Make"],
			  desc = L["Toggles Fishing Mode. Lands on the cursor: drop it on an action bar."] },
		} },
		{ label = L["Fade"], items = {
			{ type = "slider", key = "fadeAlpha", label = L["Faded UI Opacity"], min = 0, max = 0.6, step = 0.05, unit = "%",
			  desc = L["0: fully hidden."], disabled = NoFade },
			{ type = "slider", key = "fadeDelay", label = L["Fade After Standing Still"], min = 0, max = 10, step = 0.5, unit = "s",
			  desc = L["0: fades at once."], disabled = NoFade },
			{ type = "toggle", key = "fadeMoving", label = L["Stay Faded While Moving"],
			  desc = L["Off: the UI comes back on moving."], disabled = NoFade },
			{ type = "toggle", key = "keepMinimap", label = L["Keep the Minimap"], disabled = NoFade },
			{ type = "toggle", key = "keepChat", label = L["Keep the Chat"],
			  desc = L["Chat windows, tabs and the chat box stay."], disabled = NoFade },
			{ type = "toggle", key = "hideWater", label = L["Hide Daylight UI's Fishing Water"], hidden = NoDaylight,
			  desc = L["The water and bobber at the screen's bottom, during Fishing Mode only. Daylight UI's own switch: Automations › Scenes."] },
		} },
		{ label = L["Sound"], items = {
			{ type = "toggle", key = "setSfx", label = L["Set Effects"],
			  desc = L["Off: the game's own volume."], disabled = NotSound },
			{ type = "slider", key = "sfxVolume", label = L["Effects Volume"], min = 0, max = 1, step = 0.01, unit = "%",
			  desc = L["Includes the bite's splash."], disabled = NotSlider("setSfx") },
			{ type = "toggle", key = "setMusic", label = L["Set Music"],
			  desc = L["Off: the game's own volume."], disabled = NotSound },
			{ type = "slider", key = "musicVolume", label = L["Music Volume"], min = 0, max = 1, step = 0.01, unit = "%",
			  disabled = NotSlider("setMusic") },
			{ type = "toggle", key = "setAmbience", label = L["Set Ambience"],
			  desc = L["Off: the game's own volume."], disabled = NotSound },
			{ type = "slider", key = "ambienceVolume", label = L["Ambience Volume"], min = 0, max = 1, step = 0.01, unit = "%",
			  disabled = NotSlider("setAmbience") },
			{ type = "toggle", key = "backgroundSound", label = L["Sound in Background"],
			  desc = L["Hear bites while in another window."], disabled = NotSound },
		} },
		{ label = ns.GameText("PROFESSIONS_FISHING", L["Fishing"]), items = {
			-- (Off: the key isn't bound while the line is out: Core.lua UpdateBinding.)
			{ type = "toggle", key = "softInteract", label = L["Hook Without Clicking the Bobber"],
			  desc = L["Off: click the bobber to hook."] },
			{ type = "toggle", key = "autoLoot", label = L["Auto Loot"],
			  desc = L["Catch goes straight to bags. Restored when Fishing Mode ends."] },
		} },
		-- (Waters.lua: counts only, account-wide. Clear Log asks first: the confirm of Daylight UI's
		-- options, Options/Widgets.lua item.confirm, or GloweyLib Host's.)
		-- (WatersGuide.lua. Classic Zone Skill: read from Glowey's Recipes' gathering data, GPL-3.0,
		-- only where it is installed; off by default, owner 2026-12-16. The tour shows where it is.)
		{ label = L["Fishing Guide"], items = {
			{ type = "toggle", key = "classicSkill", label = L["Classic Zone Skill"],
			  desc = L["Fishing Guide: Classic data's zone skill. Needs Glowey's Recipes."] },
		} },
		{ label = L["Catch Log"], items = {
			{ type = "toggle", key = "logCatches", label = L["Log Catches"],
			  desc = L["Casts, catches and getaways per zone. Counts only, all characters."] },
			{ type = "button", label = L["Clear Log"], text = L["Clear"], confirm = true,
			  func = function() if ns.Waters then ns.Waters.Clear() end end,
			  desc = L["Deletes the logged counts."] },
		} },
		{ label = L["For Controller Only"], desc = L["Needs the game's controller interface. None takes the cursor: B gives it back."], items = {
			{ type = "toggle", key = "padCatchList", label = L["Catch List Always On"],
			  desc = L["Opens with Fishing Mode, stays until it ends."], disabled = P.PadOff },
			{ type = "toggle", key = "padTrainerBox", label = L["Trainer Box Always On"],
			  desc = L["Where to learn the next rank. Opens with Fishing Mode, stays until it ends."], disabled = P.PadOff },
			{ type = "toggle", key = "padGuideBox", label = L["Fishing Guide Always On"],
			  desc = L["Opens with Fishing Mode, stays until it ends."], disabled = P.PadOff },
		} },
		{ label = L["Look"], items = {
			{ type = "toggle", key = "duiOpacity", label = L["Use Daylight UI's Opacity"], hidden = NoDaylight,
			  desc = L["Menu and boxes follow Daylight UI's window opacity."] },
			{ type = "slider", key = "opacity", label = L["Window Opacity"], min = 0.1, max = 1, step = 0.05, unit = "%",
			  desc = L["Background solidity while %s is off."]:format(Pop(L["Use Daylight UI's Opacity"])), hidden = NoDaylight,
			  disabled = function(get) return get("duiOpacity") ~= false end },
		} },
	} }

-- "Newer Version Alert" (Update.lua), "Overlaps With Other Addons" (GloweyLib Clash.lua) and Help
-- (Retake Tour, What's New: Guide.lua, FishingGuide.lua), on More.
if ns.UpdateGroup then table.insert(more.groups, ns.UpdateGroup()) end
if ns.ClashGroup then table.insert(more.groups, ns.ClashGroup()) end
if ns.Guide and ns.Guide.HelpGroup then table.insert(more.groups, ns.Guide.HelpGroup()) end

local Options = { pages = { fishing, more } }
ns.Options = Options

pcall(function()
	-- (With a Daylight UI older than 3.0.1 and another of Glowey's plugins on, its pages go under one
	-- "Glowey's" entry on the options rail; 3.0.1 and later keep its own "Glowey's Fishing" entry:
	-- Hub.lua MINOR 6.)
	local spec = { addon = ADDON, dui = DUI,
		plugin = {
			title = "Glowey's Fishing",
			icon = "Interface\\AddOns\\" .. ADDON .. "\\Media\\icon-glyph.png",
			-- API 1.9: API.GlowAround (the comet of Auto Reapply and Auto Eat); 1.7: API.IsAfkScreen, its AFK
			-- screen events, API.GetFrame and me.Override.
			needs = { 1, 9 },
			short = L["Fishing"],
			color = { 0.4, 0.8, 1 },
			blurb = L["Fishing Mode: pole, bait and one key to fish."],
		},
		module = { plugin = ADDON, label = ns.GameText("PROFESSIONS_FISHING", L["Fishing"]), defaults = P.DEFAULTS,
			options = { pages = Options.pages } },
		words = { open = L["Open"], pages = L["Its settings, a page each."] },
		hubIcon = "Interface\\AddOns\\" .. ADDON .. "\\Media\\glowey-hub.png",
		hubBlurb = L["Glowey's plugins, in one place."],
		hubDesc = L["Glowey's plugins, in one place."],
	}
	if ns.Hub then ns.Hub.Join(spec) else
		DUI:RegisterPlugin(ADDON, spec.plugin)
		DUI:RegisterModule(ADDON, spec.module)
	end
end)
