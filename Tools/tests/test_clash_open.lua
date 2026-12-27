-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Open Catch's key taken by another addon (audit 2026-12-26, ruling 17). The key opens clams through the button
-- DaylightFishingOpen; while another addon holds the same key with an override binding, pressing it does that addon's thing.
-- "Overlaps With Other Addons" lists such a key for Fishing Mode's and Apply Bait's bindings; Open Catch's was missing.
-- Real: Clashes.lua and GloweyLib's Clash.lua, standalone and on the fake Daylight UI. The test's own: which key is bound to
-- what (FAKE_BINDINGS, run.py) and what a key does now (GetBindingAction with overrides).
-- (run.py lists its tests by name: check_tour(mode, "test_clash_open.lua", "open button overlap").)
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail ~= nil and (": " .. tostring(detail)) or "") end
end
local Clash = _G.GloweyClash and _G.GloweyClash.impl
Check("the overlaps are there", type(Clash) == "table" and type(NS.Clash) == "table")
if not (Clash and NS.Clash) then return fails, report end

local OPEN, BAIT, MODEKEY = "CLICK DaylightFishingOpen:LeftButton", "CLICK DaylightFishingBait:LeftButton", "GLOWEYFISHING_TOGGLE"
local THEIRS = "OTHERADDON_MOUNT"
Check("Open Catch's binding is that button's", DaylightFishing and DaylightFishing.OPEN_BINDING == OPEN)
_G["BINDING_NAME_" .. THEIRS] = "Summon the Other Mount"

-- What each key does now, another addon's override first.
local DOES = {}
local realAction = GetBindingAction
GetBindingAction = function(key, overrides) return overrides and DOES[key] or "" end

-- The keys listed, as "binding on key", after a look like the one the window makes as it opens.
local function Listed()
	Clash.Scan(true)
	local out = {}
	for _, e in ipairs(Clash.Items()) do
		if e.kind == "key" and e.action then out[#out + 1] = e.action .. " on " .. e.key .. " < " .. e.other end
	end
	table.sort(out)
	return table.concat(out, "; ")
end

Check("no key bound: nothing listed", Listed() == "", Listed())

FAKE_BINDINGS[OPEN] = "F"
DOES.F = OPEN
Check("Open Catch on F, and F is its own: nothing listed", Listed() == "", Listed())

DOES.F = THEIRS
Check("F does the other addon's thing: Open Catch's key is listed", Listed() == OPEN .. " on F < " .. THEIRS, Listed())
if MODE == "standalone" then
	Check("the window opens", Clash.Open() == true)
	RunTimers(1)
	local win, said = _G.GloweyClash.state.win, {}
	for _, fs in pairs(win and win.lines or {}) do
		if fs:IsShown() then said[#said + 1] = tostring(fs:GetText()) end
	end
	said = table.concat(said, " / ")
	Check("the window names what F does now", said:find("Summon the Other Mount", 1, true) ~= nil, said)
	Clash.Close()
	RunTimers(1)
end

-- What was listed before still is, and one of our own is no overlap.
FAKE_BINDINGS[BAIT], FAKE_BINDINGS[MODEKEY] = "G", "H"
DOES.G, DOES.H = THEIRS, THEIRS
Check("all three keys taken: all three listed",
	Listed() == table.concat({ BAIT .. " on G < " .. THEIRS, OPEN .. " on F < " .. THEIRS, MODEKEY .. " on H < " .. THEIRS }, "; "), Listed())
DOES.F, DOES.G, DOES.H = BAIT, OPEN, MODEKEY
Check("a key held by another of our own bindings: not listed", Listed() == "", Listed())

-- Back as it was.
FAKE_BINDINGS[OPEN], FAKE_BINDINGS[BAIT], FAKE_BINDINGS[MODEKEY] = nil, nil, nil
GetBindingAction, _G["BINDING_NAME_" .. THEIRS] = realAction, nil
Clash.Scan(true)
report[#report + 1] = #fails == 0 and "Open Catch's key" or (#fails .. " problems")
return fails, report
