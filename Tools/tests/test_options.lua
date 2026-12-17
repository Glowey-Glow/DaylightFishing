-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The redesign's simple pass (phase 3), in hat_world.lua's world, standalone and on the fake Daylight UI:
--  A  Two options pages (Options.lua): Fishing = Basics (Start Fishing and five switches) and Keys
--     (Cast and Hook, Apply Bait, Open Catches, Start or Stop Fishing): 10 rows; More holds every
--     other saved setting but the four the pick windows hold (Bait to Use, Food to Use, Auto Reapply,
--     Auto Eat). Standalone: each row shown in Glowey's own settings window.
--  B  No saved setting key lost: every key of v1.13.2's defaults still has its default.
--  C  The menu: no "Fishing Mode" title row (the skill row holds "Fishing 60 / 150"); the catch count
--     reads "0 Caught"; the cast button names its key ("SPACE · Cast"); at the top rank the skill
--     row says Fishing Maxed.
--  D  Hook Without Clicking the Bobber off: no INTERACTTARGET binding while the line is out, and the
--     cast button says "Hook" without the key (UX-10); on: the key hooks.
--  E  The tour waits to be asked for: Fishing Mode's first start runs none (UX-06); the welcome's
--     first line is one line, with the fishing key's name.
--  F  The toggle binding's name is Start or Stop Fishing (Key Bindings > AddOns), Open's is Open
--     Catches (one name per thing).
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(s) report[#report + 1] = s end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.Toggle) == "function")
if type(F) ~= "table" then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local L = NS.L
local standalone = MODE == "standalone"
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function GetOpt(key)
	if MODE == "dui" then return DaylightUI:Get(ADDON_NAME, key) end
	return GloweyHost.impl.Get(ADDON_NAME, key)
end
local function SetOpt(key, value)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, key, value) else GloweyHost.impl.Set(ADDON_NAME, key, value) end
	RunTimers(1)
end

-- A: the pages.
local O = NS.Options
local pages = O and O.pages or {}
Check("A: two pages, Fishing then More", #pages == 2 and pages[1].id == "fishing" and pages[2].id == "more",
	#pages .. " " .. tostring(pages[1] and pages[1].id) .. " " .. tostring(pages[2] and pages[2].id))
local function Items(page)
	local list = {}
	for _, g in ipairs(page and page.groups or {}) do
		for _, it in ipairs(g.items or {}) do list[#list + 1] = it end
	end
	return list
end
local first = Items(pages[1])
Check("A: the Fishing page holds 10 rows", #first == 10, #first)
local labels = {}
for _, it in ipairs(first) do labels[#labels + 1] = Plain(it.label) end
local want = { L["Start Fishing"], L["Turn On With a Pole Equipped"], L["Equip Fishing Pole"], L["Show the Fishing Menu"],
	L["Fade the UI"], L["Set the Sound for Fishing"], L["Cast and Hook"], L["Apply Bait"], L["Open Catches"], L["Start or Stop Fishing"] }
Check("A: its rows, in order", table.concat(labels, "|") == table.concat(want, "|"), table.concat(labels, " | "))
local PICKED = { baitToUse = true, foodToUse = true, autoReapply = true, autoEat = true }
local where = {}
for i, page in ipairs(pages) do
	for _, it in ipairs(Items(page)) do if it.key then where[it.key] = i end end
end
local DEF = NS.Parts and NS.Parts.DEFAULTS or {}
local missing, picked = {}, {}
for key in pairs(DEF) do
	if PICKED[key] then
		if where[key] then picked[#picked + 1] = key end
	elseif key ~= "key" and not where[key] then
		missing[#missing + 1] = key
	end
end
table.sort(missing)
Check("A: every other setting on a page", #missing == 0, table.concat(missing, ", "))
Check("A: the pick windows' four on no page", #picked == 0, table.concat(picked, ", "))
-- Standalone: each row shown on screen (Glowey's own settings window).
local G = NS.Guide
if standalone and G and G.OpenOption and G.OptionRow then
	local unseen = {}
	for key, i in pairs(where) do
		G.OpenOption(pages[i].id, key)
		RunTimers(0.5)
		local item
		for _, it in ipairs(Items(pages[i])) do if it.key == key then item = it end end
		local hidden = item and type(item.hidden) == "function" and item.hidden() == true
		local r = G.OptionRow(key, Plain(item and item.label))
		if not hidden and not (r and r:IsVisible()) then unseen[#unseen + 1] = key end
	end
	table.sort(unseen)
	Check("A: every row shown on its page", #unseen == 0, table.concat(unseen, ", "))
	G.OpenOption("fishing", "sound")
	RunTimers(0.5)
	local r = G.OptionRow(nil, L["Start or Stop Fishing"])
	Check("A: Start or Stop Fishing: a shown key row", r ~= nil and r:IsVisible())
	if G.CloseOptions then G.CloseOptions() end
	RunTimers(1)
elseif standalone then
	Check("A: Guide.OpenOption / OptionRow present", false)
end

-- B: every key of v1.13.2's defaults, with its default.
local OLD = { key = "SPACE", autoMode = true, equipPole = true, restoreWeapons = true, wearHat = true, sound = true,
	setSfx = true, setMusic = true, setAmbience = true, sfxVolume = 1, musicVolume = 0, ambienceVolume = 0.2,
	backgroundSound = true, softInteract = true, autoLoot = true, showMenu = true, fadeUI = true, fadeAlpha = 0,
	fadeDelay = 2, fadeMoving = true, hideWater = true, keepMinimap = true, keepChat = true, catchPopup = true,
	menuScale = 1, duiOpacity = true, opacity = 0.85, padCatchList = false, padTrainerBox = false, openCatches = true,
	openPrompt = false, baitToUse = "auto", autoReapply = false, foodToUse = "auto", autoEat = false }
local lost = {}
for k, v in pairs(OLD) do if GetOpt(k) ~= v then lost[#lost + 1] = k .. "=" .. tostring(GetOpt(k)) end end
table.sort(lost)
Check("B: every saved key kept, with its default", #lost == 0, table.concat(lost, ", "))

-- C: the menu. (E: the tour isn't offered as Fishing Mode starts: Guide.Offer, counted.)
local offers, oldOffer = 0, NS.Guide and NS.Guide.Offer
if oldOffer then NS.Guide.Offer = function(...) offers = offers + 1 return oldOffer(...) end end
WORLD.inv[16] = POLE_ID
F.Toggle(true)
RunTimers(1)
if oldOffer then NS.Guide.Offer = oldOffer end
Check("E: no tour offered as Fishing Mode starts", offers == 0, offers)
if NS.Guide and NS.Guide.Running and NS.Guide.Running() then
	Check("E: no tour on Fishing Mode's first start", false)
	pcall(NS.Guide.Close)
	RunTimers(1)
end
local menu, _, cast = F.TourParts()
Check("C: the menu shows", menu ~= nil and menu:IsShown())
if not (menu and cast) then return fails, report end
local skillLine = Plain(menu.skillText:GetText())
Check("C: one row: the name and the numbers", skillLine:find("^" .. L["Fishing"]) ~= nil and skillLine:find("60 / 150", 1, true) ~= nil, skillLine)
local titled = false
for _, r in ipairs({ menu:GetRegions() }) do
	if r.GetText and r:IsShown() and Plain(r:GetText()) == L["Fishing Mode"] then titled = true end
end
Check("C: no Fishing Mode title row", not titled)
Check("C: the catch count reads 0 Caught", Plain(menu.catch.text:GetText()) == L["%d Caught"]:format(0), menu.catch.text:GetText())
local key = select(4, F.TourParts())
Check("C: the cast button names its key", key ~= nil and cast.state:GetText() == L["%s · %s"]:format(key, L["Cast"]), cast.state:GetText())
-- (The top rank: Fishing Maxed.)
local oldInfo = GetProfessionInfo
GetProfessionInfo = function() return "Fishing", 136245, 300, 300, 1, 0, 356, 0 end
Fire("SKILL_LINES_CHANGED")
RunTimers(1)
skillLine = Plain(menu.skillText:GetText())
Check("C: at the top rank: Fishing Maxed", skillLine:find(L["Fishing Maxed"], 1, true) == 1, skillLine)
GetProfessionInfo = oldInfo
Fire("SKILL_LINES_CHANGED")
RunTimers(1)

-- D: Hook Without Clicking the Bobber.
local binds = {}
local oldSet, oldClick, oldClear = SetOverrideBinding, SetOverrideBindingClick, ClearOverrideBindings
SetOverrideBinding = function(_, _, k, action) binds[k] = action end
SetOverrideBindingClick = function(_, _, k, button) binds[k] = "CLICK " .. tostring(button) end
ClearOverrideBindings = function() binds = {} end
local function Line(on)
	if on then
		Fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
		Fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", 7620)
	else
		Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
	end
	RunTimers(0.5)
end
Line(true)
Check("D: on: the key hooks (INTERACTTARGET)", binds[key] == "INTERACTTARGET", tostring(binds[key]))
Line(false)
SetOpt("softInteract", false)
Line(true)
Check("D: off: the key isn't bound while the line is out", binds[key] == nil, tostring(binds[key]))
Check("D: off: the cast button says Hook, no key", cast.state:GetText() == L["Hook"], cast.state:GetText())
Line(false)
Check("D: off: the key casts again after", binds[key] ~= nil and binds[key]:find("^CLICK") ~= nil, tostring(binds[key]))
SetOpt("softInteract", true)
SetOverrideBinding, SetOverrideBindingClick, ClearOverrideBindings = oldSet, oldClick, oldClear
F.Toggle(false)
RunTimers(2)

-- E: the welcome's line.
local intro = NS.GuideSpec and NS.GuideSpec.intro or ""
Check("E: the welcome's first line: one line, the key named", not intro:find("\n", 1, true) and intro:find(key, 1, true) ~= nil
	and intro:find("/fish", 1, true) ~= nil, intro)
-- (GloweyLib Guide MINOR 7, showTakes = false: the welcome note's body is that line alone, no "What
-- it takes over" list.)
local function NoteOf(f, seen)
	if type(f) ~= "table" or seen[f] then return nil end
	seen[f] = true
	if rawget(f, "main") and rawget(f, "body") and f:IsShown() then return f end
	for _, k in ipairs(f.__kids or {}) do local c = NoteOf(k, seen) if c then return c end end
	return nil
end
local shown = NS.Guide and NS.Guide.Welcome and pcall(NS.Guide.Welcome)
local wnote = shown and NoteOf(UIParent, {})
local body = wnote and wnote.body:GetText() or ""
Check("E: the welcome is one line, no list", body == intro and body ~= "", body)
if wnote then wnote:Hide() end

-- F: binding names.
Check("F: the toggle binding: Start or Stop Fishing", _G.BINDING_NAME_GLOWEYFISHING_TOGGLE == L["Start or Stop Fishing"],
	_G.BINDING_NAME_GLOWEYFISHING_TOGGLE)
Check("F: Open's binding: Open Catches", _G["BINDING_NAME_CLICK DaylightFishingOpen:LeftButton"] == L["Open Catches"])

Note(#fails == 0 and "options and menu" or (#fails .. " problems"))
return fails, report
