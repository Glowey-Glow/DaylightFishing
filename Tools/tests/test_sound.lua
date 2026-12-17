-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Sound While Fishing (Core.lua Wanted / ApplySettings): Effects, Music and Ambience each have their
-- own switch (setSfx, setMusic, setAmbience) and a slider in 1% steps.
--  * all on: Fishing Mode sets the three volumes to the sliders' values, and gives them back after;
--  * a sound's switch off: Fishing leaves that volume as it was, and still sets the other two;
--  * a switch turned off while fishing: that volume goes back at once;
--  * standalone, in Glowey's own settings window: the three switch rows and their sliders shown;
--    each slider grayed while its own switch is off (Set the Sound for Fishing on), live with it on.
--    (On Daylight UI: its real options window, test_sound_dui.lua; the fake one has no rows.)
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end

local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.Toggle) == "function")
if not (type(F) == "table" and F.Toggle) then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end

local function SetOpt(key, value)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, key, value) else GloweyHost.impl.Set(ADDON_NAME, key, value) end
	RunTimers(1)
end

local CV = { Sound_SFXVolume = "0.4", Sound_MusicVolume = "0.7", Sound_AmbienceVolume = "0.6",
	Sound_EnableAllSound = "1", Sound_EnableSFX = "1" }
local oldGet, oldSet = GetCVar, SetCVar
GetCVar = function(name) return CV[name] end
SetCVar = function(name, value) CV[name] = tostring(value) return true end
-- A pole in hand, so Fishing Mode turns on.
local oldInv, oldInstant = GetInventoryItemID, C_Item.GetItemInfoInstant
GetInventoryItemID = function(_, slot) if slot == 16 then return 6256 end end
C_Item.GetItemInfoInstant = function(item)
	if item == 6256 then return 6256, "", "", "", "", 2, 20 end
	return oldInstant(item)
end
local function near(a, b) return math.abs((tonumber(a) or -1) - b) < 1e-4 end

SetOpt("sound", true)
SetOpt("sfxVolume", 0.93)
SetOpt("musicVolume", 0.01)
SetOpt("ambienceVolume", 0.27)
F.Toggle(true)
RunTimers(1)
Check("all on: effects 93%", near(CV.Sound_SFXVolume, 0.93), CV.Sound_SFXVolume)
Check("all on: music 1%", near(CV.Sound_MusicVolume, 0.01), CV.Sound_MusicVolume)
Check("all on: ambience 27%", near(CV.Sound_AmbienceVolume, 0.27), CV.Sound_AmbienceVolume)

SetOpt("setMusic", false)
Check("Set Music turned off while fishing: the music volume goes back", near(CV.Sound_MusicVolume, 0.7), CV.Sound_MusicVolume)
Check("... the other two stay set", near(CV.Sound_SFXVolume, 0.93) and near(CV.Sound_AmbienceVolume, 0.27))
F.Toggle(false)
RunTimers(1)
Check("Fishing Mode off: every volume as it was", near(CV.Sound_SFXVolume, 0.4) and near(CV.Sound_MusicVolume, 0.7)
	and near(CV.Sound_AmbienceVolume, 0.6), CV.Sound_SFXVolume .. "/" .. CV.Sound_MusicVolume .. "/" .. CV.Sound_AmbienceVolume)

SetOpt("setSfx", false)
SetOpt("setAmbience", false)
SetOpt("setMusic", true)
F.Toggle(true)
RunTimers(1)
Check("only Set Music on: effects left alone", near(CV.Sound_SFXVolume, 0.4), CV.Sound_SFXVolume)
Check("only Set Music on: ambience left alone", near(CV.Sound_AmbienceVolume, 0.6), CV.Sound_AmbienceVolume)
Check("only Set Music on: music 1%", near(CV.Sound_MusicVolume, 0.01), CV.Sound_MusicVolume)
F.Toggle(false)
RunTimers(1)
Check("and back after", near(CV.Sound_MusicVolume, 0.7), CV.Sound_MusicVolume)

-- The options rows (standalone: Glowey's own settings window, rows found by their labels; a grayed
-- row is drawn at 0.45 alpha, Host.lua Row).
local G = NS.Guide
local L = NS.L
if MODE ~= "standalone" then
	report[#report + 1] = "options rows: on the real Daylight UI (test_sound_dui.lua)"
elseif G and G.OpenOption and G.OptionRow then
	SetOpt("sound", true) SetOpt("setSfx", true) SetOpt("setMusic", true) SetOpt("setAmbience", true)
	local function RowOf(key, label)
		G.OpenOption(key == "sound" and "fishing" or "more", key)
		RunTimers(2)
		return G.OptionRow(key, label)
	end
	for _, p in ipairs({ { "setSfx", "Set Effects", "sfxVolume", "Effects Volume" }, { "setMusic", "Set Music", "musicVolume", "Music Volume" },
			{ "setAmbience", "Set Ambience", "ambienceVolume", "Ambience Volume" } }) do
		SetOpt(p[1], true)
		local sw = RowOf(p[1], L[p[2]])
		Check(p[2] .. ": a shown switch row", sw ~= nil and sw:IsVisible())
		local sl = RowOf(p[3], L[p[4]])
		Check(p[4] .. ": a shown row, live with its switch on", sl ~= nil and sl:IsVisible() and sl:GetAlpha() == 1, sl and sl:GetAlpha())
		SetOpt(p[1], false)
		sl = RowOf(p[3], L[p[4]])
		Check(p[4] .. ": grayed with its switch off", sl ~= nil and sl:GetAlpha() < 1, sl and sl:GetAlpha())
		-- (The other two sliders stay live: each follows its own switch.)
		for _, q in ipairs({ { "sfxVolume", "Effects Volume" }, { "musicVolume", "Music Volume" }, { "ambienceVolume", "Ambience Volume" } }) do
			if q[1] ~= p[3] then
				local other = RowOf(q[1], L[q[2]])
				Check(q[2] .. ": live while " .. p[2] .. " is off", other ~= nil and other:GetAlpha() == 1, other and other:GetAlpha())
			end
		end
		SetOpt(p[1], true)
	end
	if G.CloseOptions then G.CloseOptions() end
	RunTimers(2)
	report[#report + 1] = "options rows: Glowey's settings window, each slider grayed by its own switch"
else
	Check("Guide.OpenOption / OptionRow present", false)
end

-- Put back.
GetCVar, SetCVar = oldGet, oldSet
GetInventoryItemID, C_Item.GetItemInfoInstant = oldInv, oldInstant
SetOpt("setSfx", true) SetOpt("setMusic", true) SetOpt("setAmbience", true)
return fails, report
