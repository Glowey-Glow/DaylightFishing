-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The Fishing tours for a character with nothing (TourSample.lua), in hat_world.lua's world,
-- standalone and on the fake Daylight UI, walked by the real engine (GloweyLib Guide.lua). What is
-- checked is what the player sees in the lit part, and what is left after:
--  A  No Fishing, no pole, baits, food, catches or weapons, level 1, a place without a map: every
--     card comes, each one's lit part shows something of what its words say, and says "Sample".
--  B  The sample's buttons have no action (left, right), and nothing is printed, bound, equipped,
--     set or saved: the saved variables are the same after as before (the guide's own note aside).
--  C  What the character has shows instead: each part's own, without the word.
--  D  Marked Bait (1.12.0's tour) with a key bound and no bait: shown, not left out.
--  E  Parts switched off (Open Catches, Re-Equip Weapons) stay left out.
--  F  Fishing Mode started and ended, the bags, a zone change and a catch while the tour runs, Skip,
--     a fight (its events before and inside the lockdown), an error in a step: the samples go, and
--     no secure button is touched in the lockdown.
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail ~= nil and (": " .. tostring(detail)) or "") end
end
local F, L, Guide, P, W = _G.DaylightFishing, NS.L, NS.Guide, NS.Parts, NS.Waters
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local binds, cvars = 0, 0
SetOverrideBinding = function() binds = binds + 1 end
SetOverrideBindingClick = function() binds = binds + 1 end
ClearOverrideBindings = ClearOverrideBindings or function() end
do
	local set = SetCVar
	SetCVar = function(...) cvars = cvars + 1 if set then return set(...) end end
end
CUR_MAP = nil
C_Map.GetBestMapForUnit = function() return CUR_MAP end
C_Map.GetMapInfo = function(id)
	local r = UIMAP and UIMAP[id]
	return r and { mapID = id, name = r[1], mapType = r[2], parentMapID = r[3], flags = 0 } or nil
end
Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 }
C_Item.GetItemIconByID = function(id) return "icon:" .. tostring(ID_OF(id)) end

local function Set(path, v)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, path, v) else GloweyHost.impl.Set(ADDON_NAME, path, v) end
	RunTimers(0.5)
end
local function find(f, seen)
	if type(f) ~= "table" or seen[f] then return nil end
	seen[f] = true
	if rawget(f, "key") and rawget(f, "next") and rawget(f, "count") then return f end
	for _, k in ipairs(rawget(f, "__kids") or {}) do local c = find(k, seen) if c then return c end end
end
local function Card() return find(UIParent, {}) end
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Says() return Plain(Card().text:GetText()):find(L["Sample"], 1, true) ~= nil end
local function Copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = Copy(v) end
	return o
end
local function Same(a, b, path)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b, path end
	for k, v in pairs(a) do
		local ok, at = Same(v, b[k], path .. "." .. tostring(k))
		if not ok then return false, at end
	end
	for k in pairs(b) do if a[k] == nil then return false, path .. "." .. tostring(k) end end
	return true
end
local function Saved()
	local db = Copy(_G.DaylightFishingDB or {})
	db.guide = nil
	return { db = db, settings = Copy(_G.DaylightFishingSettings), dui = Copy(_G.DaylightUIDB) }
end
local function MenuShown() local m = F.TourParts() return m ~= nil and m:IsShown() == true end
local function Run(id)
	if Guide.Running() then Guide.Skip() RunTimers(1) end
	Check("the tour starts", Guide.Run(id or "fishing", false) == true)
	RunTimers(2)
end
local function To(title, id)
	Run(id)
	for _ = 1, 20 do
		if not Guide.Running() then return false end
		if Card().title:GetText() == title then return true end
		Guide.Next()
		RunTimers(2)
	end
	return false
end
local function End() if Guide.Running() then Guide.Skip() end RunTimers(2) end
local function Part(name) return F.TourPart(name) or W.Part(name) end
local function Baits() local _, b = F.TourParts() return b end
local function Tag() local m = F.TourParts() return m.sampleTag ~= nil and m.sampleTag:IsShown() == true end

-- ---- A character with nothing.
local function Nothing()
	WORLD.inv, WORLD.bags[0] = {}, {}
	WORLD.fishing, WORLD.level, WORLD.gear = nil, 1, 0
	for k in pairs(FAKE_BAITS) do FAKE_BAITS[k] = nil end
	CUR_MAP = nil
end
Nothing()
F.ResetCatch()
-- (The menu made and drawn once, so what follows finds what a used one has.)
F.Preview("mover", true) F.Preview("mover", false)
Check("no Fishing Mode, no menu", not F.IsActive() and not MenuShown())
local before = Saved()
local prints, equips = #WORLD.prints, #WORLD.equips
binds, cvars = 0, 0

-- What each card's lit part shows (nil: a card that stands alone by design, or an options row).
local SEEN = {
	[L["Fishing Mode"]] = function()
		return MenuShown() and Tag() and #Baits() == 3, "menu, baits and the word"
	end,
	[L["Skill"]] = function()
		local m = F.TourParts()
		local t = Plain(m.skillText:GetText())
		return t:find("135 / 150 (210)", 1, true) ~= nil and m.skillBar:GetValue() == 135 and Says(), t
	end,
	[L["Food"]] = function()
		local b = Part("food")
		return b.shownID == 4593 and b.icon:GetAlpha() == 1 and b.count:GetText() == 5 and Says(), b.shownID
	end,
	[L["Baits"]] = function()
		local m, b = F.TourParts()
		return #b == 3 and b[1].itemID == 6529 and b[3].itemID == 6532 and m.lure:IsShown() and Says(), #b
	end,
	[L["One Key"]] = function()
		local _, _, c = F.TourParts()
		return c:IsShown() and Says()
	end,
	[L["Open Catches"]] = function()
		local b = Part("open")
		return b and b.icon:GetTexture() == "icon:7973" and Says()
	end,
	[L["Weapon Swap"]] = function()
		local list = Part("weapons")
		return list and #list == 3 and list[1].icon:GetTexture() == "icon:25" and Says(), list and #list
	end,
	[L["Caught"]] = function()
		local t = Part("caught").text:GetText()
		return t == L["%d Caught"]:format(12) and Says(), t
	end,
	[L["Here"]] = function()
		local s = Part("here")
		return s and s.icons[1]:IsShown() and s.icons[1].id == 6358 and s.icons[1].pct:GetText() == "24%"
			and s.icons[3]:IsShown() and Says(), s and s.note:GetText()
	end,
	[L["Fishing Guide"]] = function()
		local g = Part("guide")
		if not g then return false, "no panel" end
		return Plain(g.title:GetText()):find(L["Sample"], 1, true) ~= nil and g.items[1] ~= nil and g.items[1]:IsShown()
			and Plain(g.zone:GetText()):find("Stranglethorn Vale", 1, true) ~= nil and g.zones[1] ~= nil and g.zones[1]:IsShown()
			and g.skill:GetText() == L["Fishing %d (+%d) · Level %d"]:format(135, 75, 33)
			and not Plain(g.rank.how:GetText()):find(L["Needs level %d."]:format(20), 1, true), g.zone:GetText()
	end,
}
Run()
local seen = {}
for _ = 1, 20 do
	if not Guide.Running() then break end
	local title = Card().title:GetText()
	seen[title] = true
	if SEEN[title] then
		local ran, ok, detail = pcall(SEEN[title])
		Check("A: " .. title .. " shows what it says", ran and ok, ran and detail or ok)
	end
	if title == L["Baits"] then
		-- B, with the samples up.
		local _, baits, cast = F.TourParts()
		local list = { Part("food"), cast, Part("open") }
		for _, b in ipairs(baits) do list[#list + 1] = b end
		for i, b in pairs(list) do
			Check("B: sample button " .. i .. " has no action", b:GetAttribute("type") == nil)
			b:Click("LeftButton") b:Click("RightButton")
		end
		RunTimers(0.5)
		local pick = F.BaitPickFrame()
		Check("B: no pick opens from a sample", not (pick and pick:IsShown()))
	elseif title == L["Fishing Guide"] and Part("guide") and Part("guide").zones[1] then
		local pinned = 0
		local real = P.Waypoint
		P.Waypoint = function() pinned = pinned + 1 end
		Part("guide").zones[1]:Click("LeftButton")
		Part("guide").rank:Click("LeftButton")
		P.Waypoint = real
		local box = _G.DaylightFishingTrainers
		Check("B: the sample guide's rows do nothing", pinned == 0 and not (box and box:IsShown()), pinned)
	end
	Guide.Next()
	RunTimers(2)
end
for _, s in ipairs(NS.FishingTour.steps) do
	-- (Options rows: test_tour_settings.lua, test_waters_dui.lua.)
	if not s.options then Check("A: the card " .. s.title .. " came", seen[s.title]) end
end
local same, at = Same(before, Saved(), "saved")
Check("B: nothing saved", same, at)
Check("B: nothing printed", #WORLD.prints == prints, WORLD.prints[#WORLD.prints])
Check("B: nothing equipped, bound or set", #WORLD.equips == equips and binds == 0 and cvars == 0,
	#WORLD.equips - equips .. " " .. binds .. " " .. cvars)
Check("A: the menu went with the tour", not MenuShown() and not Guide.Running())
local function Clean(where)
	F.Preview("mover", true)
	local m, baits, cast = F.TourParts()
	Check(where .. ": no sample left", #baits == 0 and not Part("weapons") and not Part("open") and not Tag()
		and m.empty:IsShown() and Part("caught").text:GetText() == L["%d Caught"]:format(0)
		and Part("food").count:GetText() == "" and cast:GetAttribute("type") == "macro"
		and Plain(m.skillText:GetText()):find(L["not learned"], 1, true) ~= nil and not m.lure:IsShown(), #baits)
	F.Preview("mover", false)
end
Clean("A")

-- The word on the menu: on a line of its own, clear of what is above and below it.
do
	REAL_GEOMETRY = true
	To(L["Fishing Mode"])
	local m, _, cast = F.TourParts()
	local tag = m.sampleTag
	if tag then
		-- (The stand-in gives a text no height: 12 px here, for the 10 px size all of these are in.)
		local LINE = 12
		local low, high = tag:GetBottom(), tag:GetBottom() + LINE
		for name, f in pairs({ cast = cast.state, swap = m.swap, bait = m.lure }) do
			Check("A: the word is under " .. name, f:GetTop() - LINE >= high, ("%.1f under %.1f"):format(high, f:GetTop() - LINE))
		end
		for name, f in pairs({ caught = m.catch, here = W.strip }) do
			Check("A: the word is over " .. name, f:GetTop() <= low, ("%.1f over %.1f"):format(low, f:GetTop()))
		end
		report[#report + 1] = ("the word %.1f-%.1f, menu %d x %d"):format(low - m:GetBottom(), high - m:GetBottom(), m:GetWidth(), m:GetHeight())
	end
	End()
	REAL_GEOMETRY = false
end

-- ---- C: the character's own.
WORLD.fishing, WORLD.cap, WORLD.level = 60, 150, 33
FAKE_BAITS[6530], FAKE_BAITS[4593] = 4, 2
CUR_MAP = 1434
To(L["Skill"])
Check("C: the own skill", Plain(F.TourParts().skillText:GetText()):find("60 / 150", 1, true) ~= nil and not Says())
To(L["Baits"])
Check("C: the own bait, used by a click", #Baits() == 1 and Baits()[1].itemID == 6530
	and Baits()[1]:GetAttribute("type") == "macro" and not Says(), #Baits())
To(L["Food"])
Check("C: the own food", Part("food").shownID == 4593 and Part("food"):GetAttribute("type") == "macro" and not Says())
To(L["Fishing Guide"])
Check("C: the own zone and level: no word on the guide", Plain(Part("guide").title:GetText()) == L["Fishing Guide"],
	Part("guide").title:GetText())
CUR_MAP = 1429   -- (Elwynn Forest: 19 catches, too few for the share the card names)
To(L["Here"])
Check("C: a zone with few catches: the sample", Part("here").icons[1].pct:IsShown() and Says())
End()
F.Preview("mover", true)
Check("C: outside a tour its own few records", Part("here").icons[1].id == 6291 and not Part("here").icons[1].pct:IsShown())
F.Preview("mover", false)

-- ---- D
Nothing()
FAKE_BINDINGS[F.BAIT_BINDING] = "F"
local marked
for _, n in ipairs(NS.GuideSpec.news) do
	if n.tour then
		n.tour.start()
		RunTimers(1)
		for _, s in ipairs(n.tour.steps) do if s.title == L["Marked Bait"] then marked = s end end
		local b = marked.when() and marked.target()
		Check("D: Marked Bait lights a bait", b and b:IsVisible() and b.keyText:GetText() == "F" and b.itemID == 6532)
		n.tour.finished()
	end
end
FAKE_BINDINGS[F.BAIT_BINDING] = nil
RunTimers(1)
Clean("D")

-- ---- E
Set("openCatches", false) Set("restoreWeapons", false)
Check("E: Open Catches off: left out", not To(L["Open Catches"]))
Check("E: Re-Equip Weapons off: left out", not To(L["Weapon Swap"]))
End()
Set("openCatches", true) Set("restoreWeapons", true)

-- ---- F
before = Saved()
To(L["Baits"])
End()
Clean("F: Skip")
same, at = Same(before, Saved(), "saved")
Check("F: Skip: nothing saved", same, at)

To(L["Baits"])
F.Toggle(true)
Check("F: a sample skill never starts Fishing Mode", not F.IsActive() and P.Skill() == nil)
WORLD.fishing, WORLD.inv[16] = 60, POLE_ID
F.Toggle(true)
RunTimers(1)
local _, _, castNow = F.TourParts()
Check("F: started: a real cast button, the samples still inert", F.IsActive() and castNow:GetAttribute("type") == "macro"
	and #Baits() == 3 and Baits()[1]:GetAttribute("type") == nil)
FAKE_BAITS[6530] = 2
Fire("BAG_UPDATE_DELAYED")
RunTimers(1)
Check("F: a bait in the bags takes the samples' place", #Baits() == 1 and Baits()[1]:GetAttribute("type") == "macro", #Baits())
CUR_MAP = 1434
Fire("ZONE_CHANGED_NEW_AREA")
Check("F: a zone with catches takes the sample's place", not W.strip.sample and W.strip.icons[1].id == 6358)
CUR_MAP = 1433
W.Cast()
Check("F: the Catch Log takes the real zone", _G.DaylightFishingDB.waters and _G.DaylightFishingDB.waters.z[1433] ~= nil
	and _G.DaylightFishingDB.waters.z[1434] == nil)
F.Toggle(false)
RunTimers(2)
Check("F: ended: the tour's menu stays", Guide.Running() and MenuShown() and not F.IsActive())
End()
Check("F: and goes with it", not MenuShown())
Nothing()
F.ResetCatch()
RunTimers(5)

-- (A secure button's attribute, place, size or showing changed inside the lockdown.)
local touched = 0
do
	local m, _, cast = F.TourParts()
	local all = { m, cast, Part("food") or P.Menu() }
	To(L["Baits"])
	for _, b in ipairs(Baits()) do all[#all + 1] = b end
	all[#all + 1] = _G.DaylightFishingMenuOpen
	End()
	for _, f in pairs(all) do
		for _, name in ipairs({ "SetAttribute", "SetPoint", "ClearAllPoints", "SetSize", "Show", "Hide" }) do
			local fn = f[name]
			if fn then f[name] = function(...) if WORLD.combat then touched = touched + 1 end return fn(...) end end
		end
	end
end
To(L["Baits"])
Fire("PLAYER_REGEN_DISABLED")
WORLD.combat = true
RunTimers(1)
Check("F: a fight: the tour and its menu gone", not Guide.Running() and not MenuShown())
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(10)
Clean("F: a fight")
-- (The tour let go of only inside the lockdown.)
To(L["Baits"])
WORLD.combat = true
Guide.Skip()
RunTimers(1)
Check("F: ended inside the lockdown: no secure frame touched", touched == 0, touched)
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(2)
Check("F: the menu goes as the fight ends", not MenuShown())
Clean("F: inside the lockdown")
To(L["Baits"])
Fire("PLAYER_REGEN_DISABLED")
RunTimers(2)
Fire("PLAYER_REGEN_ENABLED")
RunTimers(5)

-- (A card that fails to draw ends the tour, and the samples with it. Its error is the test's own.)
do
	local step
	for _, s in ipairs(NS.FishingTour.steps) do if s.title == L["Food"] then step = s end end
	local title, errors = step.title, #ERRORS
	Run()
	Guide.Next()
	RunTimers(2)
	step.title = setmetatable({}, { __tostring = function() error("test") end })
	local set = Card().title.SetText
	Card().title.SetText = function(self, t) if type(t) == "table" then error("test") end return set(self, t) end
	Guide.Skip()
	Run()
	Guide.Next()
	RunTimers(2)
	Guide.Next()
	RunTimers(2)
	step.title = title
	Check("F: an error ends the tour", not Guide.Running() and #ERRORS > errors, #ERRORS - errors)
	for i = #ERRORS, errors + 1, -1 do ERRORS[i] = nil end
	if Guide.Running() then End() end
	RunTimers(2)
	Clean("F: an error")
end
report[#report + 1] = #fails == 0 and "a character with nothing sees every card's part" or (#fails .. " problems")
return fails, report
