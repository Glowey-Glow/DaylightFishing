-- What's New (FishingGuide.lua NEWS): 1.14.0's and 1.13.0's lines first, then the 1.12.0 tour on the standalone harness's stand-ins: every step's
-- when / open / target / close runs without an error, the targets resolve to visible frames, the
-- when() gates as meant, and the real engine (GloweyLib Guide.lua) walks the tour to its end.
-- Run by run.py, after the plugin's files have loaded and login has fired. Returns failures, report.
-- (Frames laid out by their anchors: an options row is lit only inside the settings window's view.)
REAL_GEOMETRY = true   -- luacheck: ignore 111
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end

local ns = NS
local Guide = ns.Guide
local F = _G.DaylightFishing
Check("guide and plugin loaded", Guide and F and ns.GuideSpec)
if not (Guide and F and ns.GuideSpec) then return fails, report end

local news = ns.GuideSpec.news
-- The newest: 1.15.0, one line (the tour's sample).
local n115 = news[1]
Check("newest news is 1.15.0", n115 and n115.version == "1.15.0", n115 and n115.version)
Check("1.15.0: its line, no tour", n115 and n115.tour == nil and #n115.lines == 1 and (n115.lines[1]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
	== "Retake Tour: shows a marked sample for a missing skill, bait, food or catch.", n115 and n115.lines[1])
-- Then 1.14.1, two lines (the zone skill on the menu, the bottom row).
local n1141 = news[2]
Check("then 1.14.1", n1141 and n1141.version == "1.14.1", n1141 and n1141.version)
Check("1.14.1: 2 lines, no tour", n1141 and type(n1141.lines) == "table" and #n1141.lines == 2 and n1141.tour == nil,
	n1141 and n1141.lines and #n1141.lines)
Check("1.14.1 names Classic Zone Skill", table.concat(n1141 and n1141.lines or {}, " "):find(ns.L["Classic Zone Skill"], 1, true) ~= nil)
-- Then 1.14.0, lines only (the redesign: Here, Fishing Guide, Catch Log, two pages, the data credit).
local n114 = news[3]
Check("then 1.14.0", n114 and n114.version == "1.14.0", n114 and n114.version)
Check("1.14.0: 7 lines, no tour", n114 and type(n114.lines) == "table" and #n114.lines == 7 and n114.tour == nil,
	n114 and n114.lines and #n114.lines)
for i, line in ipairs(n114 and n114.lines or {}) do
	Check("1.14.0 line " .. i .. " is text", type(line) == "string" and #line > 10, line)
end
local joined114 = table.concat(n114 and n114.lines or {}, " ")
for _, word in ipairs({ ns.L["Here"], ns.L["Fishing Guide"], ns.L["Catch Log"], ns.L["More"],
		ns.L["Reapply When It Runs Out"], ns.L["Eat When Well Fed Ends"], ns.L["Data from Efficient Games, CC BY 4.0."] }) do
	Check("1.14.0 names " .. word, joined114:find(word, 1, true) ~= nil)
end

-- Then 1.13.0, lines only (its features, each keyword in the accent).
local newest = news[4]
Check("then 1.13.0", newest and newest.version == "1.13.0", newest and newest.version)
Check("1.13.0: 9 lines, no tour", newest and type(newest.lines) == "table" and #newest.lines == 9 and newest.tour == nil,
	newest and newest.lines and #newest.lines)
for i, line in ipairs(newest and newest.lines or {}) do
	Check("1.13.0 line " .. i .. " is text", type(line) == "string" and #line > 10, line)
end
local L0 = ns.L
local joined = table.concat(newest and newest.lines or {}, " ")
for _, word in ipairs({ L0["Open Catches"], L0["Bait to Use"], L0["Auto Reapply"], L0["Auto Eat"], L0["Wear Fishing Hat"],
		L0["Apply Bait"] }) do
	Check("1.13.0 names " .. word, joined:find(word, 1, true) ~= nil)
end
Check("then 1.12.0", news[5] and news[5].version == "1.12.0", news[5] and news[5].version)
local entry
for _, n in ipairs(news) do if n.version == "1.12.0" then entry = n end end
Check("1.12.0 still listed", entry ~= nil)
if not entry then return fails, report end
Check("lines", type(entry.lines) == "table" and #entry.lines >= 5, entry.lines and #entry.lines)
for i, line in ipairs(entry.lines) do
	Check("line " .. i .. " is text", type(line) == "string" and #line > 10, line)
end
local tour = entry.tour
local steps = tour and tour.steps
Check("tour with steps", type(steps) == "table" and #steps == 5, steps and #steps)
if type(steps) ~= "table" then return fails, report end

local function Val(v) if type(v) == "function" then return v() end return v end
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
for i, s in ipairs(steps) do
	local title, text, key = Val(s.title), Val(s.text), Plain(Val(s.key))
	Check("step " .. i .. " title", type(title) == "string" and title ~= "")
	Check("step " .. i .. " text", type(text) == "string" and #text > 10)
	Check("step " .. i .. " key 10-90 letters, ends with a period", #key >= 10 and #key <= 90 and key:sub(-1) == ".", key)
	Check("step " .. i .. " has a target", type(s.target) == "function")
end

local function Visible(t)
	if type(t) ~= "table" then return false end
	if t.GetObjectType then return t:IsVisible() end
	if #t == 0 then return false end
	for _, f in ipairs(t) do if not (f.IsVisible and f:IsVisible()) then return false end end
	return true
end

-- One walk of the steps as the engine does it: when, open, a moment, target, close(next).
local function Walk(label)
	local got = {}
	tour.start()
	RunTimers(0.5)
	local run = {}
	for _, s in ipairs(steps) do
		local okW, yes = true, true
		if s.when then okW, yes = pcall(s.when) end
		Check(label .. " when() runs: " .. s.title, okW, yes)
		if okW and yes then run[#run + 1] = s end
	end
	for i, s in ipairs(run) do
		if s.open then
			local ok, err = pcall(s.open)
			Check(label .. " open: " .. s.title, ok, err)
		end
		RunTimers(0.5)
		local ok, t = pcall(s.target)
		Check(label .. " target runs: " .. s.title, ok, t)
		got[s.title] = ok and Visible(t) and t or false
		if s.close then
			local okC, err = pcall(s.close, run[i + 1])
			Check(label .. " close: " .. s.title, okC, err)
		end
	end
	tour.finished("done")
	RunTimers(0.5)
	local menu = F.TourParts()
	Check(label .. " menu hidden after the tour", not (menu and menu:IsShown()))
	local names = {}
	for _, s in ipairs(steps) do
		names[#names + 1] = s.title .. "=" .. (got[s.title] == nil and "gated" or got[s.title] and "ok" or "none")
	end
	Note(label .. ": " .. table.concat(names, ", "))
	return got, #run
end

local L = ns.L
local standalone = ns.standalone == true

-- 1. No bait in bags, no key bound: Marked Bait is gated off; the first step lights the
-- samples (TourSample.lua).
local got, n = Walk("no bait")
Check("no bait: Marked Bait gated", got[L["Marked Bait"]] == nil and n == 4)
local menu = F.TourParts()
Check("no bait: New Key Bindings lights the three sample baits", type(got[L["New Key Bindings"]]) == "table"
	and #got[L["New Key Bindings"]] == 3)
Check("no bait: Chevrons lights the menu", got[L["Chevrons"]] == menu)
if standalone then
	Check("options rows: Buttons Show the State", got[L["Buttons Show the State"]] and #got[L["Buttons Show the State"]] == 2)
	Check("options rows: Fishing Menu Settings", got[L["Fishing Menu Settings"]] and #got[L["Fishing Menu Settings"]] == 2)
	Check("options closed after the tour", not (_G.GloweyOptions and _G.GloweyOptions:IsShown()))
end

-- 2. Two baits in bags and Apply Bait bound to F: the baits light, the best one is marked.
FAKE_BAITS[6529] = 3
FAKE_BAITS[6530] = 1
FAKE_BINDINGS[F.BAIT_BINDING] = "F"
got, n = Walk("baits + key")
Check("baits: every step runs", n == 5)
local b = got[L["New Key Bindings"]]
Check("baits: New Key Bindings lights the baits", type(b) == "table" and not b.GetObjectType and #b == 2, b and #b)
local mark = got[L["Marked Bait"]]
Check("baits: Marked Bait lights the marked one", type(mark) == "table" and mark.GetObjectType ~= nil and mark.keyText:GetText() == "F")
if type(b) == "table" and not b.GetObjectType then
	Check("baits: the marked one is the best (last shown)", mark == b[#b])
end

-- 3. The real engine: the tour added and run; Next until it ends. Each press is one shown step.
Guide.AddTour("test_whatsnew", tour)
local errsBefore = #ERRORS
local started = Guide.Run("test_whatsnew")
Check("engine: tour starts", started)
RunTimers(2)
local presses = 0
while Guide.Running() and presses < 10 do
	presses = presses + 1
	Guide.Next()
	RunTimers(2)
end
Check("engine: tour ends", not Guide.Running())
Check("engine: no errors", #ERRORS == errsBefore, ERRORS[#ERRORS])
Note("engine: " .. presses .. " cards shown")
if standalone then Check("engine: all 5 cards shown (standalone)", presses == 5, presses) end
Check("engine: menu hidden after", not (F.TourParts() and F.TourParts():IsShown()))

-- 4. What the CHANGELOG says about tours (GloweyLib 1.4.0, Guide MINOR 6), on this tour:
--    a) between two steps (Next pressed, the next card not drawn) the dim takes no click;
--    b) a step whose part isn't there is skipped and the tour goes on to its end;
--    c) a step whose look errors ends the tour and leaves no dim.
-- (The harness's EnableMouse is a no-op: the dim's own records what the engine sets.)
local function Layer()
	local function find(f, seen)
		if type(f) ~= "table" or seen[f] then return nil end
		seen[f] = true
		if rawget(f, "dim") and rawget(f, "edges") then return f end
		for _, k in ipairs(rawget(f, "__kids") or {}) do local c = find(k, seen) if c then return c end end
		return nil
	end
	return find(UIParent, {})
end
FAKE_BAITS[6529] = 3
FAKE_BINDINGS[F.BAIT_BINDING] = "F"
Check("gap: tour starts", Guide.Run("test_whatsnew"))
local layer = Layer()
Check("gap: the dim found", layer ~= nil)
if layer then
	rawset(layer, "EnableMouse", function(s, on) rawset(s, "__mouse", on and true or false) end)
	RunTimers(2)
	Check("gap: card 1 drawn, the dim blocks behind it", rawget(layer, "__mouse") == true, rawget(layer, "__mouse"))
	Guide.Next()
	Check("gap: Next pressed, card 2 not drawn: the dim takes no click", rawget(layer, "__mouse") == false, rawget(layer, "__mouse"))
	RunTimers(2)
	Check("gap: card 2 drawn, the dim blocks again", rawget(layer, "__mouse") == true, rawget(layer, "__mouse"))
	Guide.Back()
	Check("gap: Back, card 1 not drawn: the dim takes no click", rawget(layer, "__mouse") == false, rawget(layer, "__mouse"))
	RunTimers(2)
end
Guide.Skip()
RunTimers(1)
Check("gap: tour over", not Guide.Running())
FAKE_BAITS[6529] = nil
FAKE_BINDINGS[F.BAIT_BINDING] = nil

local realParts = F.TourParts
-- b) No menu, no baits: every step's part is missing; each is skipped and the tour ends by itself.
F.TourParts = nil
local errs0 = #ERRORS
Check("missing: tour starts", Guide.Run("test_whatsnew"))
local presses2 = 0
RunTimers(2)
while Guide.Running() and presses2 < 10 do presses2 = presses2 + 1 Guide.Next() RunTimers(2) end
Check("missing: the tour reaches its end", not Guide.Running(), presses2)
Check("missing: no Lua errors", #ERRORS == errs0, ERRORS[#ERRORS])
Check("missing: nothing dimmed after", not (layer and layer:IsShown()))
F.TourParts = realParts

-- c) A look that errors (the target a broken region): the tour ends at once, one report, no dim.
local broken = setmetatable({}, { __index = function(_, k)
	if k == "GetObjectType" then return function() return "Frame" end end
	if k == "IsVisible" or k == "IsShown" or k == "GetRect" or k == "GetLeft" then
		return function() error("test: broken region") end
	end
end })
F.TourParts = function() return broken, {}, nil, nil end
errs0 = #ERRORS
Check("look error: tour starts", Guide.Run("test_whatsnew"))
RunTimers(3)
local reported = #ERRORS - errs0
Check("look error: tour ended", not Guide.Running())
Check("look error: nothing dimmed after", not (layer and layer:IsShown()))
Check("look error: reported once", reported == 1, reported)
for i = #ERRORS, errs0 + 1, -1 do table.remove(ERRORS, i) end   -- (the expected report)
F.TourParts = realParts
Check("look error: the tour runs again after", Guide.Run("test_whatsnew"))
RunTimers(2)
Guide.Skip()
RunTimers(1)
Check("end: tour over", not Guide.Running())
Note("changelog checks: gap, missing part, look error")

FAKE_BAITS[6529], FAKE_BAITS[6530] = nil, nil
FAKE_BINDINGS[F.BAIT_BINDING] = nil
return fails, report
