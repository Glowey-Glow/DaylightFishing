-- Glowey's Fishing: fishing food (the Food button, Food to Use, Auto Eat) and the thin timer bars
-- under the Food button (Well Fed) and the selected bait (the lure on the pole).
-- Loaded before Core.lua (its options rows are built as Core.lua loads); everything that needs
-- Core.lua's menu reads ns.Parts as it runs, after login. Its own file: Core.lua is near Lua's
-- limit of 200 locals in a file's main function.
--
-- The food: every item in the client whose use gives the fishing Well Fed (client export
-- 1.60.1.71309): ItemXItemEffect -> ItemEffect -> spell "Nutritious Food" (1249502 ... 1249514;
-- effect 0 triggers the plain "Food" spell, seated, effect 1 is aura 227 with a 10 s period that
-- triggers spell 1249521 "Well Fed" with its points as the bonus) -> 1249521, SpellEffect aura 30
-- (MOD_SKILL) misc 356 (Fishing), SpellDuration 347 = 900 s. All are ItemClass 0 / subclass 5
-- (Food & Drink) and need no skill; RequiredLevel from ItemSparse.
--
-- The cast press (Auto Eat): the lure first, then the food (Core.lua Fishing.SyncCast, then
-- Food.CastStep). The lure is the bigger bonus (+25 to +100 against +3 to +18) and a single short
-- use, where the food needs 10 seated seconds that a cast would break; with the lure on first, the
-- meal is the last step before the line goes out. The macro of the cast button changes only out of
-- a fight (a secure button), as Auto Reapply's does.

local ADDON, ns = ...
local L = ns.L

local DUI = ns.DUI or _G.DaylightUI
local API = ns.API or (DUI and DUI.API)
if not API or API.major ~= 1 then return end

-- Worst first, best last (the last usable one is Best). bonus: the Well Fed's Fishing (the item
-- spell's effect 1 points), level: ItemSparse.RequiredLevel, spell: the item's spell.
local FOODS = {
	{ id = 6316, bonus = 3, level = 5, spell = 1249502 },     -- Loch Frenzy Delight
	{ id = 5476, bonus = 5, level = 5, spell = 1249505 },     -- Fillet of Frenzy
	{ id = 4593, bonus = 8, level = 15, spell = 1249508 },    -- Bristle Whisker Catfish
	{ id = 4594, bonus = 12, level = 25, spell = 1249511 },   -- Rockscale Cod
	{ id = 8957, bonus = 18, level = 45, spell = 1249514 },   -- Spinefin Halibut
	-- (Same +18, lower level: kept last, so Best eats it before the Halibut.)
	{ id = 13930, bonus = 18, level = 35, spell = 1249514 },  -- Filet of Redgill
}
local WELL_FED = 1249521
local MINUTES = 15
-- Eating: the item spells' own 10 s auras (aura 227, the Well Fed comes at their end).
local EATING = { 1249502, 1249505, 1249508, 1249511, 1249514 }
-- The lure's full time by its enchant (SpellItemEnchantment.Duration: 263-265 600 s, 266 and 8773 300 s);
-- another one: the longest time left seen on it.
local LURE_SECONDS = { [263] = 600, [264] = 600, [265] = 600, [266] = 300, [8773] = 300 }

local Food = { FOODS = FOODS, WELL_FED = WELL_FED, EATING = EATING }
ns.Food = Food

local function Get(key) return ns.Parts.Get(key) end
local function Secret(v) return issecretvalue ~= nil and issecretvalue(v) == true end
local function Fighting() return InCombatLockdown() == true end

local function Count(id)
	local f = (C_Item and C_Item.GetItemCount) or GetItemCount
	return f and f(id) or 0
end

local function TooLow(food)
	local level = UnitLevel and UnitLevel("player")
	return type(level) == "number" and not Secret(level) and level < food.level
end

-- Why a food can't be eaten now: "missing", "level" or nil.
local function Why(food)
	if Count(food.id) < 1 then return "missing" end
	if TooLow(food) then return "level" end
end
Food.Why = Why

-- The food in the bags, worst first, the ones the level is too low for before the rest.
-- Each: { id, count, bonus, cant = true when the level is too low }.
function Food.InBags()
	local list, cant = {}, {}
	for _, food in ipairs(FOODS) do
		local count = Count(food.id)
		if count > 0 then
			local low = TooLow(food)
			local into = low and cant or list
			into[#into + 1] = { id = food.id, count = count, bonus = food.bonus, cant = low or nil }
		end
	end
	for i = #cant, 1, -1 do table.insert(list, 1, cant[i]) end
	return list
end

-- The food the button eats: Food to Use when it's in the bags and the level allows it, else the
-- best usable one. Also why the pick wasn't taken ("missing", "level"), or nil.
function Food.Chosen()
	local foods = Food.InBags()
	local best
	for i = #foods, 1, -1 do
		if not foods[i].cant then best = foods[i] break end
	end
	local want = Get("foodToUse")
	want = want ~= "auto" and tonumber(want) or nil
	if not want then return best, nil end
	for _, f in ipairs(foods) do
		if f.id == want then
			if f.cant then return best, "level" end
			return f, nil
		end
	end
	return best, "missing"
end

-- One aura of the player's by spell: aura (or nil), known (false when the game can't say: no call,
-- an error, a secret value). Never guessed: a press only eats when Well Fed is known to be gone.
local function Aura(spell)
	local U = C_UnitAuras
	if not (U and U.GetPlayerAuraBySpellID) then return nil, false end
	local ok, aura = pcall(U.GetPlayerAuraBySpellID, spell)
	if not ok or Secret(aura) then return nil, false end
	return aura, true
end

-- "on" (with the aura), "off", or nil when it can't be told.
function Food.WellFed()
	local aura, known = Aura(WELL_FED)
	if not known then return nil end
	if aura then return "on", aura end
	return "off"
end

function Food.Eating()
	for _, spell in ipairs(EATING) do
		local aura = Aura(spell)
		if aura then return true end
	end
	return false
end

-- Seconds of Well Fed left, or nil.
function Food.WellFedLeft()
	local state, aura = Food.WellFed()
	if state ~= "on" then return nil end
	local ends = aura.expirationTime
	if type(ends) ~= "number" or Secret(ends) or ends <= 0 then return nil end
	return math.max(0, ends - GetTime())
end

-- Auto Eat, for Core.lua's Fishing.SyncCast (after Auto Reapply had nothing to do). ready: Fishing
-- Mode on and no line out. Returns the cast button's macro and its word, or nil (it casts):
-- Well Fed known gone and a usable food in the bags: "/use item:<id>" (one item use, no cast with
-- it: the press only eats); while that meal is being eaten (its 10 s aura), "" (the press waits,
-- so a cast doesn't break the meal before the Well Fed comes).
function Food.CastStep(ready)
	if not (ready and Get("autoEat")) then return nil end
	if Food.WellFed() ~= "off" then return nil end
	if Food.Eating() then return "", L["Eating"] end
	local food = Food.Chosen()
	if not food or food.cant then return nil end
	return "/use item:" .. food.id, L["Eat"]
end

-- ---------------------------------------------------------------------------------------------
-- The thin bars: as wide as the button, 3 px tall, 2 px under it, in Daylight UI's bar look
-- (API.Bar: its gradient fill, the accent), on the menu. The game drives the drain where it can
-- (a duration object on the status bar: C_DurationUtil.CreateDuration, LuaDurationObject
-- SetTimeFromEnd, StatusBar:SetTimerDuration with RemainingTime, as Blizzard_AuraContainer's
-- duration bars do); else an OnUpdate that runs only while the bar is shown and the time isn't up,
-- and stops itself. Placed and shown out of a fight only (anchored to secure buttons); Fishing Mode
-- is off in a fight anyway.
-- ---------------------------------------------------------------------------------------------

local REMAINING = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1
local IMMEDIATE = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0
local BAR_H, BAR_GAP = 3, 2

local function MakeBar(parent)
	local bar = API.Bar(parent)
	bar:SetHeight(BAR_H)
	bar:SetMinMaxValues(0, 1)
	bar:Hide()
	return bar
end

local function Stop(bar)
	if not bar then return end
	bar:SetScript("OnUpdate", nil)
	bar:Hide()
	bar.ends, bar.total = nil, nil
end

-- ends, total: the end time (GetTime) and full length, plain numbers; or dur: the game's duration
-- object for the aura (secret values inside it are fine: the game reads them).
local function Run(bar, button, ends, total, dur)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -BAR_GAP)
	bar:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -BAR_GAP)
	bar:SetScript("OnUpdate", nil)
	bar.ends, bar.total = ends, total
	local DU = C_DurationUtil
	if bar.SetTimerDuration and (dur or (DU and DU.CreateDuration and ends)) then
		if not dur then
			dur = DU.CreateDuration()
			dur:SetTimeFromEnd(ends, total)
		end
		bar.timed = true
		bar:SetTimerDuration(dur, IMMEDIATE, REMAINING)
	elseif ends then
		bar.timed = false
		bar:SetMinMaxValues(0, total)
		local function Step(self)
			local left = ends - GetTime()
			if left <= 0 then
				self:SetValue(0)
				self:SetScript("OnUpdate", nil)
				return
			end
			self:SetValue(left)
		end
		Step(bar)
		if ends > GetTime() then bar:SetScript("OnUpdate", Step) end
	else
		return Stop(bar)
	end
	bar:Show()
end

local lureBar, foodBar, button
local lureSeen = {}

local function LureEnchant()
	local P = C_PaperDollInfo
	if P and P.GetTemporaryEnchantmentInfo then
		local ok, info = pcall(P.GetTemporaryEnchantmentInfo, INVSLOT_MAINHAND or 16)
		local id = ok and type(info) == "table" and info.enchantID or nil
		if Secret(id) then return nil end
		return id
	end
	if GetWeaponEnchantInfo then
		local id = select(4, GetWeaponEnchantInfo())
		if Secret(id) then return nil end
		return id
	end
end

-- The lure's bar under the selected bait (Core.lua DrawBait and MarkBestBait). left: its seconds.
function Food.LureBar(under, left)
	local menu = ns.Parts and ns.Parts.Menu()
	if not menu or Fighting() then return end
	lureBar = lureBar or MakeBar(menu)
	if not (under and under:IsShown() and type(left) == "number" and left > 0) then return Stop(lureBar) end
	local id = LureEnchant() or 0
	local total = LURE_SECONDS[id] or lureSeen[id]
	if not total or total < left then
		total = math.ceil(left)
		lureSeen[id] = total
	end
	Run(lureBar, under, GetTime() + left, total)
end

-- Well Fed's bar under the Food button.
function Food.DrawFood()
	local menu = ns.Parts and ns.Parts.Menu()
	if not menu or not button or Fighting() then return end
	foodBar = foodBar or MakeBar(menu)
	local state, aura = Food.WellFed()
	if state ~= "on" or not button:IsShown() then return Stop(foodBar) end
	local dur
	local U = C_UnitAuras
	local id = aura.auraInstanceID
	if U and U.GetAuraDuration and id ~= nil then
		local ok, d = pcall(U.GetAuraDuration, "player", id)
		if ok and d then dur = d end
	end
	local ends, total = aura.expirationTime, aura.duration
	if Secret(ends) or Secret(total) or type(ends) ~= "number" or ends <= 0 then
		ends, total = nil, nil
	elseif type(total) ~= "number" or total <= 0 then
		total = MINUTES * 60
	end
	if not (foodBar.SetTimerDuration and dur) and not ends then return Stop(foodBar) end
	Run(foodBar, button, ends, total, foodBar.SetTimerDuration and dur or nil)
end

-- (For the checks, Tools/tests/test_food.lua.)
function Food.Bars() return lureBar, foodBar end

-- ---------------------------------------------------------------------------------------------
-- The Food button: first in the menu's row, always there (dimmed with no food, so the row keeps its
-- shape). Left-click eats (a secure "/use item:<id>", as the baits); right-click opens the food pick
-- (Core.lua's bait pick window, Fishing.OpenPick); shift-right-click turns Auto Eat on or off, and
-- the comet goes round it while it's on.
-- ---------------------------------------------------------------------------------------------

local function Color(name) return ns.Host.Color(name) end

local SHORT = {
	[6316] = L["Frenzy Delight"], [5476] = L["Fillet of Frenzy"], [4593] = L["Whisker Catfish"],
	[4594] = L["Rockscale Cod"], [8957] = L["Spinefin Halibut"], [13930] = L["Filet of Redgill"],
}
function Food.Short(id) return SHORT[id] or tostring(id) end

local function Name(id)
	local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	if type(name) ~= "string" or name == "" then name = Food.Short(id) end
	return name
end

local function Tip(self)
	local P = ns.Parts
	local food = self.food
	if food then
		GameTooltip:SetItemByID(food.id)
	else
		GameTooltip:SetText(L["Food"], Color("TITLE"))
		GameTooltip:AddLine(L["No fishing food in bags."], Color("OFF"))
	end
	local left = Food.WellFedLeft()
	if left then GameTooltip:AddLine(L["Well Fed: %d min"]:format(math.ceil(left / 60)), Color("VALUE")) end
	if food then GameTooltip:AddLine(L["Click: eat it."], Color("TEXT")) end
	GameTooltip:AddLine(L["Right-click: pick the food to use."], Color("TEXT"))
	GameTooltip:AddLine(L["Shift-right-click: %s on or off."]:format(P.Pop(L["Auto Eat"])), Color("TEXT"))
	if self.why == "missing" then
		GameTooltip:AddLine(L["%s: not in bags, using Best."]:format(P.Pop(L["Food to Use"])), Color("TEXT"))
	elseif self.why == "level" then
		GameTooltip:AddLine(L["%s: level too low, using Best."]:format(P.Pop(L["Food to Use"])), Color("TEXT"))
	end
end

-- The pick's spec (Core.lua Fishing.OpenPick).
local SPEC = { key = "foodToUse", why = Why,
	fight = function() return L["The food pick can't open in a fight."] end,
	list = function()
		local list = {}
		for i = #FOODS, 1, -1 do list[#list + 1] = FOODS[i] end
		return list
	end,
	bestIcon = function() return C_Item.GetItemIconByID(FOODS[#FOODS].id) end,
	tip = function(t, food)
		if not food then
			t.Line(L["Best (Auto)"], "TITLE")
			t.Line(L["The best food the level allows."], "TEXT", true)
			return
		end
		t.Line(Name(food.id), "TITLE")
		t.Line(L["+%d Fishing, %d min"]:format(food.bonus, MINUTES), "VALUE")
		local why = Why(food)
		if why == "missing" then t.Line(L["Not in bags."], "OFF") end
		if TooLow(food) then t.Line(L["Needs level %d."]:format(food.level), "OFF") end
	end }
Food.SPEC = SPEC

-- Shift-right-click: Auto Eat on or off, said once in the chat (the options page, the cast button
-- and the comet follow through SettingChanged: Food.Changed).
function Food.ToggleAutoEat()
	local F = _G.DaylightFishing
	if F and F.CloseBaitPick then F.CloseBaitPick() end
	local on = not Get("autoEat")
	if not pcall(DUI.Set, DUI, ADDON, "autoEat", on) then return end
	ns.Parts.Print(L["%s: %s"]:format(ns.Parts.Pop(L["Auto Eat"]), on and L["On"] or L["Off"]))
end

local function Make(menu, size)
	local b = ns.Parts.IconButton("DaylightFishingFood", menu, size, Tip)
	b.count = API.Text(b.top, "tiny", "RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", -3, 3)
	-- Right-click: no secure action ("type2" = "", the game's ATTRIBUTE_NOOP), only plain code after
	-- the click (as the baits).
	b:SetAttribute("type2", "")
	b:SetScript("PostClick", function(self, which)
		if which ~= "RightButton" then return end
		if IsShiftKeyDown() then Food.ToggleAutoEat() else _G.DaylightFishing.OpenPick(self, SPEC) end
	end)
	return b
end

-- The button's food, macro, icon and dim. Out of a fight (a secure button).
function Food.Refresh()
	if not button or Fighting() then return end
	local food, why = Food.Chosen()
	button.food, button.why = food, food and why or nil
	if food then
		button:SetAttribute("type", "macro")
		button:SetAttribute("macrotext", "/use item:" .. food.id)
	else
		button:SetAttribute("type", nil)
		button:SetAttribute("macrotext", nil)
	end
	-- (No food: the picked one's icon, else the best's, dimmed.)
	local show = food and food.id
	if not show then
		local want = tonumber(Get("foodToUse"))
		show = want or FOODS[#FOODS].id
	end
	button.shownID = show
	button.icon:SetTexture(C_Item.GetItemIconByID(show))
	button.icon:SetDesaturated(not food)
	button.icon:SetAlpha(food and 1 or 0.45)
	button.count:SetText(food and food.count > 1 and food.count or "")
end

-- Placed by Core.lua's UpdateMenu at the row's start (out of a fight); returns the next x.
function Food.Place(menu, x, y, size, gap)
	button = button or Make(menu, size)
	Food.Refresh()
	button:ClearAllPoints()
	button:SetPoint("TOPLEFT", menu, "TOPLEFT", x, y)
	button:Show()
	Food.DrawFood()
	Food.SyncComet()
	return x + size + gap
end

function Food.Button() return button end

-- What the row shows of the food (Core.lua UpdateMenu's signature: drawn again when it changes).
function Food.Sig()
	local t = {}
	for i, food in ipairs(FOODS) do t[i] = Count(food.id) .. (TooLow(food) and "l" or "") end
	return table.concat(t, ",")
end

-- The comet round the Food button while Auto Eat is on in Fishing Mode (as the bait's with Auto
-- Reapply). Out of a fight only (its overlay is anchored to a secure button).
do
	local glowing, queued
	function Food.SyncComet()
		if Fighting() then
			if not queued then
				queued = true
				ns.Parts.OutOfCombat(function() queued = false Food.SyncComet() end)
			end
			return
		end
		local want = (ns.Parts.Active() and Get("autoEat") and button and button:IsShown()) and button.top or nil
		if glowing == want then return end
		if type(API.GlowAround) ~= "function" then return end
		if glowing then pcall(API.GlowAround, glowing, false) end
		glowing = want
		if want then pcall(API.GlowAround, want, true, { style = "comet" }) end
	end
	function Food.CometOn() return glowing end
end

-- Food to Use or Auto Eat changed.
function Food.Changed()
	ns.Parts.OutOfCombat(function()
		Food.Refresh()
		Food.SyncComet()
	end)
	local F = _G.DaylightFishing
	F.SyncCast()
	if F.SyncBaitPick then F.SyncBaitPick() end
end

-- ---------------------------------------------------------------------------------------------
-- Well Fed heard on UNIT_AURA for the player, only while Fishing Mode is on (Fishing.Changed ->
-- Food.Sync). Only a change of what matters (Well Fed on/off and its end, a meal being eaten) does
-- anything: the cast button (Fishing.SyncCast, which waits for a fight's end by itself) and the bar.
-- ---------------------------------------------------------------------------------------------

local ev = CreateFrame("Frame")
local heard

local function Sig()
	local state, aura = Food.WellFed()
	local ends = aura and aura.expirationTime
	if Secret(ends) then ends = "?" end
	return tostring(state) .. ":" .. tostring(ends) .. ":" .. tostring(Food.Eating())
end

ev:SetScript("OnEvent", function()
	local now = Sig()
	if now == heard then return end
	heard = now
	_G.DaylightFishing.SyncCast()
	Food.DrawFood()
	-- (Well Fed's +Fishing came or went: the skill row's boosted number, Core.lua UpdateSkill.)
	ns.Parts.UpdateSkill()
end)

function Food.Sync()
	if ns.Parts.Active() then
		if ev.RegisterUnitEvent then ev:RegisterUnitEvent("UNIT_AURA", "player") else ev:RegisterEvent("UNIT_AURA") end
		heard = Sig()
	else
		ev:UnregisterEvent("UNIT_AURA")
		heard = nil
		-- (Anchored to secure buttons: let go out of a fight; the menu hides with them meanwhile.)
		ns.Parts.OutOfCombat(function()
			if ns.Parts.Active() then return end
			Stop(foodBar)
			Stop(lureBar)
		end)
	end
	Food.SyncComet()
end

-- ---------------------------------------------------------------------------------------------
-- Food to Use's choices (the options row): Best (Auto), then every food best first, by its name in
-- the game's language when it shows whole in Daylight UI's closed box (108 px at body size 13, as
-- Core.lua's Bait to Use), else a short form of ours (measured by Tools/tests/run.py check_fit);
-- a name not loaded yet is asked for and heard on ITEM_DATA_LOAD_RESULT (Bait to Use's loader);
-- a food the level is too low for is gray. The row's desc names the full names shortened.
-- ---------------------------------------------------------------------------------------------

do
	local values, order, row = {}, {}, nil
	local measure
	local ROOM = 108
	local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true,
		itIT = true, ptBR = true, ptPT = true }
	local function Fits(text)
		if not measure then
			measure = UIParent:CreateFontString(nil, "BACKGROUND")
			measure:Hide()
		end
		local locale = GetLocale and GetLocale() or "enUS"
		local font = LATIN[locale] and API.Font and API.Font() or "Fonts\\ARIALN.TTF"
		if not pcall(measure.SetFont, measure, font, 13, "") then return false end
		measure:SetText(text)
		local w = measure.GetUnboundedStringWidth and measure:GetUnboundedStringWidth() or measure:GetStringWidth()
		return type(w) == "number" and w <= ROOM
	end
	local function Pop(text) return "|cffffd100" .. tostring(text) .. "|r" end
	function Food.Fill()
		local r, g, b = Color("OFF")
		local gray = string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
		local full, low = {}, false
		for k in pairs(values) do values[k] = nil end
		for i = #order, 1, -1 do order[i] = nil end
		values.auto, order[1] = L["Best (Auto)"], "auto"
		for i = #FOODS, 1, -1 do
			local food = FOODS[i]
			local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(food.id)
			local label
			if type(name) ~= "string" or name == "" then
				-- (Asked for, and the open page drawn again as it comes: Bait to Use's loader, Core.lua.)
				if ns.Parts and ns.Parts.AskItem then ns.Parts.AskItem(food.id) end
				label = Food.Short(food.id)
			elseif Fits(name) then
				label = name
			else
				label = Food.Short(food.id)
				full[#full + 1] = L["%s: %s"]:format(label, name)
			end
			if TooLow(food) then
				label = gray .. label .. "|r"
				low = true
			end
			values[food.id] = label
			order[#order + 1] = food.id
		end
		local desc = low and L["What the %s button eats. Gray: level too low. Missing: Best."]:format(Pop(L["Food"]))
			or L["What the %s button eats. Missing or level too low: Best."]:format(Pop(L["Food"]))
		if #full > 0 then desc = desc .. "\n" .. table.concat(full, "\n") end
		if row then row.desc = desc end
		Food.desc = desc
		return values, order
	end
	function Food.Row()
		row = { type = "dropdown", key = "foodToUse", label = L["Food to Use"],
			values = values, choices = Food.Fill,
			order = function() return select(2, Food.Fill()) end }
		Food.Fill()
		return row
	end
end
