-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- The two options pages (Options.lua) on Daylight UI's REAL options window (run.py's check_real_dui),
-- read the way Daylight UI reads them (API.SettingRows / SettingInfo, 1.26):
--  * the Fishing page: Basics (Start Fishing and five switches) and Keys (Cast and Hook, Apply Bait,
--    Open Catches, Start or Stop Fishing): 10 rows, each shown on screen with its label;
--  * every other saved setting has a row on More, not hidden, its page drawn with it on screen;
--  * Bait to Use, Food to Use, Auto Reapply and Auto Eat are in the pick windows, on no page;
--  * no label in the first person (My, I, Your);
--  * the toggle binding's row reads the key bound to it (Key Bindings > AddOns: the same binding).
local D = DaylightUI
local ns = NSOF.DaylightFishing
local Guide, L = ns.Guide, ns.L
local out, fails, checks = {}, {}, 0
local function check(tag, ok, detail)
	checks = checks + 1
	out[#out + 1] = (ok and "ok   " or "FAIL ") .. tag .. (detail and ("  [" .. tostring(detail) .. "]") or "")
	if not ok then fails[#fails + 1] = tag end
end
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local errBefore = #ERRORS
local PICKED = { baitToUse = true, foodToUse = true, autoReapply = true, autoEat = true }
local defaults = ns.Parts.DEFAULTS
local rows = D.API.SettingRows and D.API.SettingRows("DaylightFishing") or {}
local byPath = {}
for _, r in ipairs(rows) do byPath[r.path] = r end
local missing, onPage = {}, { fishing = {}, more = {} }
for key in pairs(defaults) do
	local r = byPath[key]
	if PICKED[key] then
		check(key .. ": in its pick window, on no page", r == nil, r and r.page)
	elseif key ~= "key" then
		if not r or r.hidden then missing[#missing + 1] = key end
		-- (Daylight UI names a page "<addon>.<id>".)
		local page = r and tostring(r.page):match("[^.]+$")
		if page then onPage[page] = onPage[page] or {} table.insert(onPage[page], key) end
	end
end
table.sort(missing)
check("every other setting has a shown row", #missing == 0, table.concat(missing, ", "))
local pages = {}
for page, list in pairs(onPage) do pages[#pages + 1] = tostring(page) .. "=" .. #list end
check("the Fishing page: its five switches", #onPage.fishing == 5, table.concat(pages, " "))
-- The rows on screen: the Fishing page.
Guide.OpenOption("fishing", "autoMode")
Advance(1.5)
local want = { L["Start Fishing"], L["Turn On With a Pole Equipped"], L["Equip Fishing Pole"], L["Show the Fishing Menu"],
	L["Fade the UI"], L["Set the Sound for Fishing"], L["Cast and Hook"], L["Apply Bait"], L["Open Catches"], L["Start or Stop Fishing"] }
local seen = 0
for _, label in ipairs(want) do
	local row = Guide.OptionRow(nil, label)
	if row and row:IsVisible() then seen = seen + 1 else check("Fishing page: " .. label .. " shown", false) end
end
check("the Fishing page: 10 rows shown", seen == 10, seen)
local toggle = Guide.OptionRow(nil, L["Start or Stop Fishing"])
FAKE_BINDINGS = FAKE_BINDINGS or {}
check("Start or Stop Fishing: reads Not Set with no key", toggle and toggle.control and Plain(toggle.control.text:GetText()) == L["Not Set"],
	toggle and toggle.control and toggle.control.text:GetText())
-- More: each of its rows on screen.
local hidden = {}
for _, key in ipairs(onPage.more) do
	Guide.OpenOption("more", key)
	Advance(0.3)
	local row = Guide.OptionRow(key)
	if not (row and row:IsVisible()) then hidden[#hidden + 1] = key end
end
check("More: every row shown on its page", #onPage.more > 20 and #hidden == 0, #onPage.more .. " rows; " .. table.concat(hidden, ", "))
-- No first person in the labels.
local first = {}
for _, r in ipairs(rows) do
	local label = Plain(r.label)
	if label:find("%f[%a]My%f[%A]") or label:find("%f[%a]I%f[%A]") or label:find("%f[%a]Your%f[%A]") then first[#first + 1] = label end
end
check("no label in the first person", #first == 0, table.concat(first, ", "))
D.OptionsPanel.Toggle()
Advance(1.5)
local errs = {} for i = errBefore + 1, #ERRORS do errs[#errs + 1] = ERRORS[i]:sub(1, 400) end
return table.concat(out, "\n") .. string.format("\n%s: %d checks, %d failed%s\nother errors: %d\n%s",
	#fails == 0 and "PASS" or "FAIL", checks, #fails, #fails > 0 and (" (" .. table.concat(fails, "; ") .. ")") or "", #errs, table.concat(errs, "\n--\n"))
