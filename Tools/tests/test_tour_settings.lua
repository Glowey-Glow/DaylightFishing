-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The Fishing tour under the player's own settings (FishingGuide.lua, Core.lua), in hat_world.lua's
-- world, standalone and on the fake Daylight UI, walked by the real engine (GloweyLib Guide.lua);
-- what is checked is the card's words, the lit frame and what is left on screen:
--  A  The Fishing Mode card says only what the settings make true (Turn On with a Pole Equipped, Equip
--     Fishing Pole, Show the Fishing Menu; while on: Set the Sound for Fishing, Re-Equip Weapons).
--  B  One Key promises a hook on the same key only with Hook Without Clicking the Bobber on; Fights
--     promises the weapons back only with Re-Equip Weapons on; Classic Zone Skill says "Turn it on
--     here." only while it is off.
--  C  The Fishing Guide step closes the panel it opened, and leaves one that was open already.
--  D  Fishing Mode ended, or started and ended, while the tour runs: the menu stays for the steps
--     about it and goes with the tour. A fight takes both at once.
--  E  Show the Fishing Menu off: the tour still shows the menu, and it goes after.
--  F  Without Daylight UI: a row below the settings window's view is scrolled into it.
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail ~= nil and (": " .. tostring(detail)) or "") end
end
local F, L, Guide, P = _G.DaylightFishing, NS.L, NS.Guide, NS.Parts
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
SetOverrideBinding = SetOverrideBinding or function() end
SetOverrideBindingClick = SetOverrideBindingClick or function() end
ClearOverrideBindings = ClearOverrideBindings or function() end
local function Set(path, v)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, path, v) else GloweyHost.impl.Set(ADDON_NAME, path, v) end
	RunTimers(0.5)
	Check("setting " .. path .. " saved", P.Get(path) == v, P.Get(path))
end
local function find(f, seen)
	if type(f) ~= "table" or seen[f] then return nil end
	seen[f] = true
	if rawget(f, "key") and rawget(f, "next") and rawget(f, "count") then return f end
	for _, k in ipairs(rawget(f, "__kids") or {}) do local c = find(k, seen) if c then return c end end
end
local function Card() return find(UIParent, {}) end
-- (The card's words: its text, and its key point, "" with none.)
local function Words()
	local c = Card()
	return tostring(c.text:GetText()), c.key:IsShown() and c.key.text:GetText() or ""
end
local function MenuShown() local m = F.TourParts() return m ~= nil and m:IsShown() == true end
-- The tour up on the step titled so (nil: its first).
local function To(title)
	if Guide.Running() then Guide.Skip() RunTimers(1) end
	Check("the tour starts", Guide.Run("fishing") == true)
	RunTimers(2)
	for _ = 1, 20 do
		if not Guide.Running() then return false end
		if title == nil or Card().title:GetText() == title then return true end
		Guide.Next()
		RunTimers(2)
	end
	return false
end
local function End() if Guide.Running() then Guide.Skip() end RunTimers(2) end

Check("Fishing Mode off to start with", not F.IsActive())

-- A, Fishing Mode off.
local AUTO, EQUIP, SHOW = "autoMode", "equipPole", "showMenu"
local function Start(auto, equip, show)
	Set(AUTO, auto) Set(EQUIP, equip) Set(SHOW, show)
	To()
	local text = Words()
	End()
	return text
end
Check("A: as it comes", Start(true, true, true)
	== L["Start with /fish or by equipping a pole: the pole goes on and this menu shows under the character."])
local got = Start(false, true, true)
Check("A: Turn On with a Pole Equipped off: no start by equipping a pole",
	got == L["Equips the best fishing pole in bags."] .. " " .. L["Baits and the cast button, under the character."], got)
got = Start(true, false, true)
Check("A: Equip Fishing Pole off: the pole goes on by hand first", got == L["Equip a fishing pole first."] .. " "
	.. L["Pole on: Fishing Mode on. Pole off: Fishing Mode off."] .. " " .. L["Baits and the cast button, under the character."], got)
got = Start(true, true, false)
Check("A: Show the Fishing Menu off: no menu promised",
	got == L["/fish or equip a pole."] .. " " .. L["Equips the best fishing pole in bags."], got)
got = Start(false, false, false)
Check("A: all three off", got == L["Equip a fishing pole first."], got)
-- E
Set(AUTO, true) Set(EQUIP, true)
To()
Check("E: Show the Fishing Menu off: the tour shows the menu", MenuShown())
End()
Check("E: and it goes after", not MenuShown())
Set(SHOW, true)

-- A, Fishing Mode on.
WORLD.inv[16] = POLE_ID
F.Toggle(true)
RunTimers(1)
Check("Fishing Mode on", F.IsActive() and MenuShown())
local function While(sound, back)
	Set("sound", sound) Set("restoreWeapons", back)
	To()
	local text = Words()
	End()
	return text
end
Check("A: on, as it comes", While(true, true) == L["Pole in hand, sound set for fishing. Weapons go back on when it ends."])
got = While(true, false)
Check("A: on, Re-Equip Weapons off: no weapons promised", got == L["Pole in hand, sound set for fishing."], got)
got = While(false, true)
Check("A: on, Set the Sound for Fishing off: no sound claimed", got == L["Weapons go back on when Fishing Mode ends or a fight starts."], got)
got = While(false, false)
Check("A: on, both off: the key point alone", got == "", got)
Set("sound", true)
Check("the menu stays after the tour with Fishing Mode on", MenuShown())

-- B
Set("key", "F")
Check("B: the fishing key is set", select(4, F.TourParts()) ~= nil)
Set("restoreWeapons", false)
Check("B: Fights reached", To(L["Fights"]))
local text, key = Words()
Check("B: Re-Equip Weapons off: Fights promises no weapons", text == "" and key == L["A fight ends Fishing Mode: turn it on again after."], text)
Set("restoreWeapons", true)
To(L["Fights"])
Check("B: on: they go back", Words() == L["Weapons go back on at once, shield and all."])
To(L["One Key"])
Check("B: One Key: the same key hooks", Words() == L["Bobber splashes: press the same key to hook."])
Set("softInteract", false)
To(L["One Key"])
text = Words()
Check("B: Hook Without Clicking the Bobber off: no hook on the key", text == L["Click this button to cast."], text)
Set("softInteract", true)
for _, on in ipairs({ false, true }) do
	Set("classicSkill", on)
	-- (The fake Daylight UI has no options page: the step's own words.)
	local s
	for _, st in ipairs(NS.FishingTour.steps) do if st.title == L["Classic Zone Skill"] then s = st end end
	key = Guide.KeyOf(s)
	if on then Check("B: Classic Zone Skill on: not told to turn it on", key == nil, key)
	else Check("B: Classic Zone Skill off: Turn it on here.", key == L["Turn it on here."], key) end
end
Set("classicSkill", false)
End()

-- C
local panel = function() return NS.Waters.Part("guide") end
Check("C: closed to start with", not panel())
Check("C: its step reached", To(L["Fishing Guide"]) and panel() ~= nil)
Guide.Next()
RunTimers(2)
Check("C: opened by the step, closed after it", not panel())
End()
NS.Waters.Open(true)
Check("C: opened by the player", panel() ~= nil)
To(L["Fishing Guide"])
Check("C: lit", panel() ~= nil)
Guide.Next()
RunTimers(2)
Check("C: the player's own stays open", panel() ~= nil)
End()
Check("C: and after the tour", panel() ~= nil)
NS.Waters.Open(false)

-- D
To(L["Skill"])
F.Toggle(false)
RunTimers(2)
Check("D: Fishing Mode ended while the tour runs: the menu stays", not F.IsActive() and Guide.Running() and MenuShown())
End()
Check("D: and goes with the tour", not MenuShown())
WORLD.inv[16] = POLE_ID
To(L["Skill"])
F.Toggle(true)
RunTimers(1)
F.Toggle(false)
RunTimers(2)
Check("D: started and ended while it runs: the menu stays", not F.IsActive() and Guide.Running() and MenuShown())
End()
Check("D: and goes with it", not MenuShown())
WORLD.inv[16] = POLE_ID
F.Toggle(true)
RunTimers(1)
To(L["Fishing Guide"])
Fire("PLAYER_REGEN_DISABLED")   -- (before the lockdown, as the game sends it)
WORLD.combat = true
RunTimers(1)
Check("D: a fight: no tour, no Fishing Mode, no menu", not Guide.Running() and not F.IsActive() and not MenuShown())
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(10)
Check("D: nor after it", not MenuShown())
WORLD.inv[16] = nil
Check("D: the tour over a fight with Fishing Mode off", To(L["Skill"]) and MenuShown())
Fire("PLAYER_REGEN_DISABLED")
WORLD.combat = true
RunTimers(1)
Check("D: the menu went with it", not Guide.Running() and not MenuShown())
WORLD.combat = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(10)

-- F
if MODE == "standalone" then
	REAL_GEOMETRY = true
	local function Inside(row, sc)
		return row:GetTop() <= sc:GetTop() + 1 and row:GetBottom() >= sc:GetBottom() - 1
	end
	Check("F: Classic Zone Skill reached", To(L["Classic Zone Skill"]))
	local w = _G.GloweyOptions
	local row = Guide.OptionRow("classicSkill", L["Classic Zone Skill"])
	Check("F: its row is in the settings window's view", row ~= nil and Inside(row, w.scroll),
		row and ("%.0f-%.0f in %.0f-%.0f"):format(row:GetTop(), row:GetBottom(), w.scroll:GetTop(), w.scroll:GetBottom()))
	End()
	local steps
	for _, n in ipairs(NS.GuideSpec.news) do if n.tour then steps = n.tour.steps end end
	for _, s in ipairs(steps) do
		if s.options then
			s.open()
			RunTimers(0.5)
			local rows = s.target()
			Check("F: 1.12.0's " .. s.title .. ": both rows lit", rows ~= nil and #rows == 2, rows and #rows)
			for _, r in ipairs(rows or {}) do Check("F: 1.12.0's " .. s.title .. ": in view", Inside(r, w.scroll)) end
			s.close()
			RunTimers(0.5)
		end
	end
	REAL_GEOMETRY = false
end
report[#report + 1] = #fails == 0 and "the tour under other settings" or (#fails .. " problems")
return fails, report
