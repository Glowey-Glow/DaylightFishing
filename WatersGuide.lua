-- Glowey's Fishing: the Fishing Guide, a small panel left of the fishing menu, opened from the Here
-- strip (Waters.lua). Kept out of Core.lua; reaches Core through ns.Parts.
--   Header: the zone (the game's own name, C_Map.GetMapInfo) and its quest band ("Quests Level
--     37-44": the middle half of the levels of the quests filed under the zone, Data/WatersData.lua),
--     the Fishing skill (with its bonus) and the character's level; with Classic Zone Skill on
--     (setting "classicSkill", off by default) a line from Classic data, when there is any.
--   Caught Here: each item's share of the catches (at 50+), the rest (under 5%) as Rare icons;
--     EG Link's recorded windows or the Catch Log, whichever holds more (Waters.Here).
--   Logged Here: this zone at the skill band now, shown from 20 logged casts on: caught and got away
--     (ERR_FISH_ESCAPED only), as counts.
--   Pools (Classic Data): the fishing pools Classic data places in the zone and what they give, read
--     at run time from Glowey's Recipes' gathering data (DaylightRecipes_GatherData: GPL-3.0, from
--     Professionally Lost's data files, derived from CMaNGOS classic-db) when it is installed. Nothing
--     of it ships here; without it the section isn't there. ItemTree's rows ("t"/"i" keys: no stated
--     license) are never read.
--   For Level: up to 3 zones on the same continent whose quest band holds the level (band +/-3),
--     not this one: the lowest logged got-away share first (20+ casts at this band), then the most
--     catches, then the zones with none by how near the band's middle is. Click (A): a waypoint
--     to the zone's most fished recorded spot, else its middle (Core.lua Waypoint).
--   Next Rank: Core's (RANKS, HowText); click: the trainer box.
--   Footer: the data's credit (CC BY 4.0) and its builds.
-- A child of the menu (full alpha while the UI is faded, hidden with it), no secure frame; drawn as
-- it opens and on Waters' events (zone, skill, level, a logged catch), never on a timer. Controller:
-- followed like the trainer box (Guide.lua's Pad); "Fishing Guide Always On" keeps it open.
local _, ns = ...
local P = ns.Parts
local Waters = ns.Waters
if not (P and Waters) then return end
local L = ns.L

local Guide = {}
Waters.Guide = Guide
Guide.LOGGED_FROM = 20   -- logged casts before Logged Here shows (owner, 2026-12-16)
Guide.NEAR = 3           -- For Level: the band +/- this many levels (owner, 2026-12-16)
Guide.ROWS, Guide.POOLS, Guide.ZONES, Guide.RARE = 6, 3, 3, 8
local WIDTH, ROW, ZROW = 300, 18, 30
local GATHER = "DaylightRecipes_GatherData"

local function Api() return ns.API or (ns.DUI and ns.DUI.API) or (_G.DaylightUI and _G.DaylightUI.API) end
local function Plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- ---------------------------------------------------------------------------------------------
-- Classic data (Glowey's Recipes' gathering data, read only when it is installed)
-- ---------------------------------------------------------------------------------------------

local classicTries = 0
-- Its tables, loaded when the addon is there (C_AddOns.DoesAddOnExist / LoadAddOn,
-- AddOnsDocumentation.lua), out of a fight; nil without it. A load the game answers, loaded or with a
-- reason ("DISABLED" stays so), is the only one; one that errors or gives no reason is tried
-- MAX_TRIES times in all.
local MAX_TRIES = 3
function Guide.Classic()
	local g = rawget(_G, "DaylightRecipesGatherData")
	if g == nil and classicTries < MAX_TRIES and not InCombatLockdown() then
		local A = rawget(_G, "C_AddOns")
		if type(A) == "table" and type(A.DoesAddOnExist) == "function" and type(A.LoadAddOn) == "function" then
			local ok, exists = pcall(A.DoesAddOnExist, GATHER)
			if ok and exists then
				local ran, loaded, reason = pcall(A.LoadAddOn, GATHER)
				classicTries = (ran and (loaded or reason)) and MAX_TRIES or classicTries + 1
			end
		end
		g = rawget(_G, "DaylightRecipesGatherData")
	end
	if type(g) == "table" and g.format == 1 and type(g.tables) == "table" then return g.tables end
	return nil
end

local function Licensed(key)
	-- (ItemTree's "t<zone>" / "i<entry>" rows state no license: never read here.)
	return type(key) == "string" and not key:find("^[ti]") or type(key) == "number"
end

-- The zone's pools from Classic data: { { item = main item, items = { { id, chance } } } }, the main
-- item's pool once.
function Guide.Pools(zone)
	local T = Guide.Classic()
	local z = T and T.GatherZones and T.GatherZones[zone]
	if type(z) ~= "table" or type(z.nodes) ~= "table" then return {} end
	local out, seen = {}, {}
	local ids = {}
	for node in pairs(z.nodes) do ids[#ids + 1] = node end
	table.sort(ids)
	for _, node in ipairs(ids) do
		local n = T.GatherNodes and T.GatherNodes[node]
		if type(n) == "table" and n[3] == 356 and Licensed(n[2]) then
			local rows = T.GatherLoot and T.GatherLoot[n[2]]
			if type(rows) == "table" and rows[1] and not seen[rows[1]] then
				local items = {}
				for i = 1, #rows, 3 do items[#items + 1] = { rows[i], rows[i + 1] } end
				table.sort(items, function(a, b) return (a[2] or 0) > (b[2] or 0) end)
				seen[items[1][1]] = true
				out[#out + 1] = { item = items[1][1], items = items }
			end
		end
	end
	return out
end

-- Classic data's zone fishing level, as the skill every bite lands at (the classic rule Glowey's
-- Recipes uses: none at the level - 5, all at + 95); nil without it.
function Guide.ClassicSkill(zone)
	local T = Guide.Classic()
	local z = T and T.GatherZones and T.GatherZones[zone]
	local f = type(z) == "table" and z.fish or nil
	if type(f) ~= "table" or type(f[1]) ~= "number" then return nil end
	return math.max(1, f[1] + 95)
end

-- The zone skill's color against the Fishing the player has now (rank plus the bonus from gear, lure
-- and food): the game's gathering colors, as Glowey's Recipes colors fishing (Gathering.lua
-- G.Difficulty): red under the skill every bite lands at, then the game's orange, yellow at + 25,
-- green at + 50, gray at + 100. The colors are the client's DIFFICULT_, FAIR_, EASY_ and
-- TRIVIAL_DIFFICULTY_COLOR (GlobalColor rows 103-100, used by Blizzard_NamePlates'
-- blizzard_nameplatelevelframe.lua), else their values; red is the look's BAD ink.
function Guide.Difficulty(have, need)
	if not have or have < need then return 0 end
	if have < need + 25 then return 1 end
	if have < need + 50 then return 2 end
	if have < need + 100 then return 3 end
	return 4
end
local DIFF = { "DIFFICULT_DIFFICULTY_COLOR", "FAIR_DIFFICULTY_COLOR", "EASY_DIFFICULTY_COLOR", "TRIVIAL_DIFFICULTY_COLOR" }
local DIFF_FALLBACK = { { 1, 0.5, 0.25 }, { 1, 1, 0 }, { 0.25, 0.75, 0.25 }, { 0.5, 0.5, 0.5 } }
local function Hex(r, g, b)
	local function c(v) return math.max(0, math.min(255, math.floor((v or 1) * 255 + 0.5))) end
	return ("ff%02x%02x%02x"):format(c(r), c(g), c(b))
end
function Guide.DiffRGB(d)
	if d == 0 then return ns.Host.Color("BAD") end
	local t = DIFF[d] and rawget(_G, DIFF[d])
	if type(t) == "table" and type(t.r) == "number" then return t.r, t.g, t.b end
	local f = DIFF_FALLBACK[d] or DIFF_FALLBACK[4]
	return f[1], f[2], f[3]
end
-- The number in its color, against the skill now (nil: no Fishing, the number plain).
function Guide.Colored(need)
	local rank, _, mod = P.ShownSkill()
	if type(rank) ~= "number" then return tostring(need) end
	return ("|c%s%d|r"):format(Hex(Guide.DiffRGB(Guide.Difficulty(rank + (mod or 0), need))), need)
end
-- The Classic line's text, its number colored ("Classic Data: every bite lands at Fishing 75.").
function Guide.ClassicLine(need)
	local tpl = L["Classic Data: every bite lands at Fishing %d."]:gsub("%%d", "%%s", 1)
	return tpl:format(Guide.Colored(need))
end

-- The fishing menu's top row, right: "Zone 75", the zone skill in its color (Classic Zone Skill on and
-- Classic data for the zone; empty otherwise). Drawn with the Here strip (zone, skill, setting) and
-- the skill row (Core.lua UpdateSkill: the bonus).
local function ZoneNeed()
	local zone = Waters.Shown()
	return P.Get("classicSkill") == true and zone and Guide.ClassicSkill(zone) or nil
end
-- The skill row's hover line: the Classic line, colored; nil when the menu shows no zone skill.
function Waters.ZoneLine()
	local need = ZoneNeed()
	if not need or type((P.ShownSkill())) ~= "number" then return nil end
	return Guide.ClassicLine(need)
end
function Waters.MenuZone(menu)
	local t = menu and menu.skillMax
	if not t then return end
	local need = ZoneNeed()
	if not need or type((P.ShownSkill())) ~= "number" then
		t:SetText("")
		return
	end
	t:SetText(L["Zone %s"]:format(Guide.Colored(need)))
	t:SetTextColor(ns.Host.Color("LABEL"))
	-- (Its plain text too, for measuring: Core.lua Fishing.ZoneFit.)
	return L["Zone %s"]:format(tostring(need))
end

-- ---------------------------------------------------------------------------------------------
-- What the panel says
-- ---------------------------------------------------------------------------------------------

local function ZoneName(zone)
	local info = zone and Waters.Info(zone)
	return info and info.name or nil
end

-- The logged counts at a zone and band, all bands' items aside.
local function LoggedAt(zone, band) return zone and band and Waters.LoggedAt(zone, band) or nil end

-- For Level: { { zone, lo, hi, n (records), share (logged got-away share or nil), w } } (at most 3).
function Guide.ForLevel(here, level)
	local D = Waters.Data()
	local out = {}
	if not (D and D.levels and level) then return out end
	local cont = D.continent or {}
	local home = here and (cont[here] or Waters.Continent(here)) or nil
	local band = Waters.Band()
	for zone, b in pairs(D.levels) do
		if zone ~= here and (home == nil or cont[zone] == home) and level >= b[1] - Guide.NEAR and level <= b[2] + Guide.NEAR then
			local rec = Waters.Here(zone)
			local logged = LoggedAt(zone, band)
			local share = logged and logged.c >= Guide.LOGGED_FROM and (logged.e / logged.c) or nil
			local eg = D.zones and D.zones[zone]
			out[#out + 1] = { zone = zone, lo = b[1], hi = b[2], n = rec and rec.n or 0, share = share,
				w = eg and eg.w or nil, near = math.abs((b[1] + b[2]) / 2 - level) }
		end
	end
	table.sort(out, function(a, b)
		local ga = a.share and 1 or (a.n > 0 and 2 or 3)
		local gb = b.share and 1 or (b.n > 0 and 2 or 3)
		if ga ~= gb then return ga < gb end
		if ga == 1 and a.share ~= b.share then return a.share < b.share end
		if ga == 2 and a.n ~= b.n then return a.n > b.n end
		if ga == 3 and a.near ~= b.near then return a.near < b.near end
		return a.zone < b.zone
	end)
	for i = #out, Guide.ZONES + 1, -1 do out[i] = nil end
	return out
end

-- ---------------------------------------------------------------------------------------------
-- The panel
-- ---------------------------------------------------------------------------------------------

local panel

local function ItemName(id)
	local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	if not name and ns.Items and ns.Items.Want then
		-- (GloweyLib's Items.lua: the game is asked to load it; the panel is drawn again when it comes.)
		ns.Items.Want(id, "DaylightFishing.guide", function(_, ok) if ok and panel and panel:IsShown() then Guide.Draw() end end)
	end
	-- (Blizzard's own words while it loads: RETRIEVING_ITEM_INFO, as the Encounter Journal shows it.)
	return name or _G.RETRIEVING_ITEM_INFO or ""
end

local function Text(parent, size, role, justify)
	local fs = Api().Text(parent, size, justify or "LEFT")
	if role then ns.Host.Ink(fs, role) end
	return fs
end

local function ItemEnter(self)
	if not self.id then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(self.id)
	local r, g, b = ns.Host.Color("TEXT")
	if self.pool then
		for _, it in ipairs(self.pool.items) do
			GameTooltip:AddDoubleLine(ItemName(it[1]), ("%g%%"):format(it[2] or 0), r, g, b, ns.Host.Color("VALUE"))
		end
		GameTooltip:AddLine(L["Classic Data: what this pool gives in Classic."], ns.Host.Color("LABEL"))
	elseif self.rec then
		GameTooltip:AddLine(Waters.CountLine(self.rec, self.count), r, g, b, true)
		if self.rec.from == "log" then GameTooltip:AddLine(L["Logged"], ns.Host.Color("LABEL")) end
	end
	GameTooltip:Show()
end
local function Leave() GameTooltip:Hide() end

local function ItemRow(list, i)
	local row = list[i]
	if row then return row end
	row = CreateFrame("Button", nil, panel)
	row:SetHeight(ROW)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(16, 16)
	row.icon:SetPoint("LEFT", 0, 0)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.value = Text(row, "small", "VALUE", "RIGHT")
	row.value:SetPoint("RIGHT", 0, 0)
	row.name = Text(row, "small", "TEXT")
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
	row.name:SetPoint("RIGHT", row.value, "LEFT", -6, 0)
	-- (A long name takes two lines, never cut: the row grows, RowHeight.)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(true)
	local hl = row:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.06)
	row:SetScript("OnEnter", ItemEnter)
	row:SetScript("OnLeave", Leave)
	list[i] = row
	return row
end

local function ZoneEnter(self)
	local e = self.entry
	if not e then return end
	ns.Host.TipLines(self, function(t)
		t.Line(ZoneName(e.zone) or tostring(e.zone), "TITLE")
		t.Line(L["Quests Level %d-%d"]:format(e.lo, e.hi), "TEXT")
		if panel.sample then t.Line(L["Sample"], "VALUE") else t.Line(L["Click: waypoint"], "LABEL") end
	end, "ANCHOR_RIGHT")
end

local function ZoneClick(self)
	local e = self.entry
	if panel.sample or not (e and P.Waypoint) then return end
	local w = e.w or { 50, 50 }
	P.Waypoint(ZoneName(e.zone) or tostring(e.zone), { map = e.zone, x = w[1], y = w[2], zone = ZoneName(e.zone) or "", onMap = true })
end

local function ZoneRow(i)
	local row = panel.zones[i]
	if row then return row end
	row = CreateFrame("Button", nil, panel)
	row:SetHeight(ZROW)
	row.name = Text(row, "small", "VALUE")
	row.name:SetPoint("TOPLEFT", 0, -2)
	row.band = Text(row, "small", "LABEL", "RIGHT")
	row.band:SetPoint("TOPRIGHT", 0, -2)
	row.name:SetPoint("RIGHT", row.band, "LEFT", -6, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(true)
	row.sub = Text(row, "tiny", "OFF")
	row.sub:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)
	local hl = row:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.06)
	row:SetScript("OnEnter", ZoneEnter)
	row:SetScript("OnLeave", Leave)
	row:SetScript("OnClick", ZoneClick)
	panel.zones[i] = row
	return row
end

-- An item row's height for its name (one line, or two for a long one).
local function RowHeight(row)
	return math.max(ROW, math.ceil(row.name:GetStringHeight()) + 4)
end

local function Rule(parent)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetHeight(1)
	t:SetColorTexture(1, 1, 1, 0.12)
	return t
end

local function Build()
	local menu = P.Menu()
	if panel or not menu then return end
	local API = Api()
	local PAD = P.PAD or 10
	panel = CreateFrame("Frame", "DaylightFishingGuide", menu)
	panel:SetWidth(WIDTH)
	panel:SetPoint("TOPRIGHT", menu, "TOPLEFT", -6, 0)
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:Hide()
	panel.title = Text(panel, "small", nil)
	panel.title:SetPoint("TOPLEFT", PAD, -8)
	panel.title:SetText(L["Fishing Guide"])
	ns.Host.Ink(panel.title, "pop")
	panel.close = API.Close(panel, function() panel:Hide() end, 14)
	panel.close:SetPoint("TOPRIGHT", -8, -7)
	panel.zone = Text(panel, "tiny", "TEXT")
	panel.skill = Text(panel, "tiny", "LABEL")
	panel.classic = Text(panel, "tiny", "OFF")
	panel.rules = { Rule(panel), Rule(panel), Rule(panel) }
	panel.caughtHead = Text(panel, "small", "TITLE")
	panel.caughtHead:SetText(L["Caught Here"])
	panel.caughtCount = Text(panel, "tiny", "LABEL", "RIGHT")
	panel.items = {}
	panel.rare = CreateFrame("Frame", nil, panel)
	panel.rare:SetHeight(ROW)
	panel.rare.label = Text(panel.rare, "tiny", "LABEL")
	panel.rare.label:SetPoint("LEFT", 0, 0)
	panel.rare.label:SetText(L["Rare"])
	panel.rare.icons = {}
	panel.note = Text(panel, "tiny", "OFF")
	panel.note:SetJustifyH("LEFT")
	panel.note:SetWordWrap(true)
	panel.loggedHead = Text(panel, "small", "TITLE")
	panel.logged = Text(panel, "tiny", "TEXT")
	panel.poolsHead = Text(panel, "small", "TITLE")
	panel.poolsHead:SetText(L["Pools (Classic Data)"])
	panel.pools = {}
	panel.levelHead = Text(panel, "small", "TITLE")
	panel.zones = {}
	panel.empty = Text(panel, "tiny", "OFF")
	panel.empty:SetText(L["No zones for this level."])
	panel.rankHead = Text(panel, "small", "TITLE")
	panel.rankHead:SetText(L["Next Rank"])
	panel.rank = CreateFrame("Button", nil, panel)
	panel.rank.title = Text(panel.rank, "small", "VALUE")
	panel.rank.title:SetPoint("TOPLEFT", 0, -2)
	panel.rank.title:SetPoint("RIGHT", 0, 0)
	panel.rank.title:SetWordWrap(false)
	panel.rank.how = Text(panel.rank, "tiny", "TEXT")
	panel.rank.how:SetPoint("TOPLEFT", panel.rank.title, "BOTTOMLEFT", 0, -3)
	panel.rank.how:SetPoint("RIGHT", 0, 0)
	panel.rank.how:SetJustifyH("LEFT")
	panel.rank.how:SetWordWrap(true)
	do
		local hl = panel.rank:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.06)
	end
	panel.rank:SetScript("OnEnter", function(self)
		ns.Host.Tip(self, L["Next Rank"], panel.sample and L["Sample"] or nil,
			not panel.sample and L["Click: where to go"] or nil, "ANCHOR_RIGHT")
	end)
	panel.rank:SetScript("OnLeave", Leave)
	panel.rank:SetScript("OnClick", function()
		GameTooltip:Hide()
		if panel.sample then return end
		local F = _G.DaylightFishing
		if F and F.ToggleTrainers then F.ToggleTrainers(true) end
	end)
	panel.footer = CreateFrame("Frame", nil, panel)
	panel.footer:SetHeight(14)
	panel.footer:EnableMouse(true)
	panel.footer.text = Text(panel.footer, "tiny", "OFF")
	panel.footer.text:SetPoint("LEFT", 0, 0)
	panel.footer.text:SetPoint("RIGHT", 0, 0)
	panel.footer.text:SetWordWrap(false)
	panel.footer:SetScript("OnEnter", function(self)
		local D = Waters.Data()
		ns.Host.TipLines(self, function(t)
			t.Line(D and D.credit or L["Data from Efficient Games, CC BY 4.0."], "TEXT", true)
			t.Line("https://creativecommons.org/licenses/by/4.0/", "LABEL", true)
			if D then t.Line(L["Builds %s to %s"]:format(D.first or "?", D.last or "?"), "LABEL") end
		end, "ANCHOR_RIGHT")
	end)
	panel.footer:SetScript("OnLeave", Leave)
	panel:SetScript("OnShow", function() Guide.Draw() end)
	panel:HookScript("OnHide", function() if ns.Items and ns.Items.Drop then ns.Items.Drop("DaylightFishing.guide") end end)
	-- A controller (Guide.lua's Pad): the cursor starts on the first For Level zone; A sets its
	-- waypoint, B closes the panel (kept open by Fishing Guide Always On, B gives the cursor back).
	if ns.Pad then
		panel.padFirst = function()
			local first = panel.zones[1]
			if first and first:IsShown() then return first end
			return panel.rank:IsShown() and panel.rank or nil
		end
		ns.Pad.Follow(panel, function()
			if not P.SubMenuBack(panel) then panel:Hide() end
		end)
	end
	if ns.Clash and ns.Clash.HookAll then pcall(ns.Clash.HookAll) end
	Guide.panel = panel
end

-- Fishing Guide Always On (For Controller Only): Core's sub menus keep it like the trainer box.
if P.KeepSubMenu then
	P.KeepSubMenu("padGuideBox", function() Build() return panel end, function() return panel end)
end

-- Places a region at the top-left, y down from the panel's top; returns the next y.
local function At(region, y, height, indent)
	local PAD = P.PAD or 10
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + (indent or 0), y)
	region:SetPoint("RIGHT", panel, "RIGHT", -PAD, 0)
	region:Show()
	return y - height
end
local function FontAt(fs, y, gap)
	fs:SetWidth(WIDTH - 2 * (P.PAD or 10))
	local _ = At(fs, y, 0)
	return y - math.ceil(fs:GetStringHeight()) - (gap or 4)
end

function Guide.Draw()
	if not (panel and panel:IsShown()) then return end
	-- (In a tour, a sample for what the character has nothing of: the zone's catches, the skill, a level
	-- with zones. The panel says so by its title, and its rows do nothing. TourSample.lua)
	local zone, sample = Waters.Shown()
	local D = Waters.Data()
	local name = ZoneName(zone) or L["Unknown Zone"]
	local band = D and D.levels and zone and D.levels[zone]
	panel.zone:SetText(band and L["%s · Quests Level %d-%d"]:format(name, band[1], band[2]) or name)
	local rank, _, mod = P.ShownSkill()
	local level = UnitLevel("player") or 0
	local list = Guide.ForLevel(zone, level)
	local sampleLevel
	if ns.Sample.on then
		if #list == 0 then
			sampleLevel, sample = ns.Sample.LEVEL, true
			level = sampleLevel
			list = Guide.ForLevel(zone, level)
		end
		if P.Skill() == nil then sample = true end
	end
	panel.sample = sample or nil
	panel.title:SetText(sample and L["%s · %s"]:format(L["Fishing Guide"], L["Sample"]) or L["Fishing Guide"])
	if rank and (mod or 0) > 0 then
		panel.skill:SetText(L["Fishing %d (+%d) · Level %d"]:format(rank, mod, level))
	else
		panel.skill:SetText(L["Fishing %d · Level %d"]:format(rank or 0, level))
	end
	local y = -8 - math.ceil(panel.title:GetStringHeight()) - 6
	y = FontAt(panel.zone, y, 3)
	y = FontAt(panel.skill, y, 3)
	local classic = P.Get("classicSkill") == true and zone and Guide.ClassicSkill(zone) or nil
	if classic then
		panel.classic:SetText(Guide.ClassicLine(classic))
		y = FontAt(panel.classic, y, 3)
	else
		panel.classic:Hide()
	end
	y = At(panel.rules[1], y - 4, 1) - 6

	-- Caught Here
	local rec = zone and Waters.Here(zone) or nil
	panel.caughtCount:ClearAllPoints()
	panel.caughtCount:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -(P.PAD or 10), y - 2)
	panel.caughtCount:Show()
	y = FontAt(panel.caughtHead, y, 4)
	local enough = rec and rec.n >= Waters.ENOUGH
	local shown, rare = 0, {}
	if rec then
		panel.caughtCount:SetText(enough and L["%d Catches"]:format(rec.n) or L["Few Records"])
		for _, it in ipairs(rec.items) do
			if enough and it[2] / rec.n < Waters.RARE then
				rare[#rare + 1] = it
			elseif shown < Guide.ROWS then
				shown = shown + 1
				local row = ItemRow(panel.items, shown)
				row.id, row.count, row.rec, row.pool = it[1], it[2], rec, nil
				row.icon:SetTexture(C_Item.GetItemIconByID(it[1]) or 134400)
				row.name:SetText(ItemName(it[1]))
				row.value:SetText(enough and Waters.Percent(it[2], rec.n) or "")
				row:SetHeight(RowHeight(row))
				y = At(row, y, row:GetHeight())
			end
		end
	else
		panel.caughtCount:SetText("")
	end
	for i = shown + 1, #panel.items do panel.items[i]:Hide() end
	if #rare > 0 then
		local x = math.ceil(panel.rare.label:GetStringWidth()) + 6
		for i = 1, math.min(#rare, Guide.RARE) do
			local b = panel.rare.icons[i]
			if not b then
				b = CreateFrame("Button", nil, panel.rare)
				b:SetSize(16, 16)
				b.icon = b:CreateTexture(nil, "ARTWORK")
				b.icon:SetAllPoints()
				b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				b:SetScript("OnEnter", ItemEnter)
				b:SetScript("OnLeave", Leave)
				panel.rare.icons[i] = b
			end
			b.id, b.count, b.rec, b.pool = rare[i][1], rare[i][2], rec, nil
			b.icon:SetTexture(C_Item.GetItemIconByID(rare[i][1]) or 134400)
			b:ClearAllPoints()
			b:SetPoint("LEFT", panel.rare, "LEFT", x, 0)
			b:Show()
			x = x + 18
		end
		for i = math.min(#rare, Guide.RARE) + 1, #panel.rare.icons do panel.rare.icons[i]:Hide() end
		y = At(panel.rare, y, ROW)
	else
		panel.rare:Hide()
	end
	if not rec then
		panel.note:SetText(Waters.On() and L["No records here yet. Catches here are logged."] or L["No records here yet."])
		y = FontAt(panel.note, y - 2, 4)
	elseif rec.from == "eg" then
		panel.note:SetText(L["Pools included."])
		y = FontAt(panel.note, y - 2, 4)
	else
		panel.note:Hide()
	end

	-- Logged Here (20+ casts at this band)
	local myBand = Waters.Band()
	local logged = LoggedAt(zone, myBand)
	if logged and logged.c >= Guide.LOGGED_FROM then
		panel.loggedHead:SetText(L["Logged Here (Fishing %d-%d)"]:format(myBand, myBand + Waters.BAND - 1))
		y = FontAt(panel.loggedHead, y - 2, 2)
		panel.logged:SetText(L["Caught %d · Got Away %d"]:format(logged.k, logged.e))
		y = FontAt(panel.logged, y, 4)
	else
		panel.loggedHead:Hide()
		panel.logged:Hide()
	end

	-- Pools (Classic Data)
	local pools = zone and Guide.Pools(zone) or {}
	local np = math.min(#pools, Guide.POOLS)
	if np > 0 then
		y = FontAt(panel.poolsHead, y - 2, 4)
		for i = 1, np do
			local row = ItemRow(panel.pools, i)
			row.id, row.count, row.rec, row.pool = pools[i].item, nil, nil, pools[i]
			row.icon:SetTexture(C_Item.GetItemIconByID(pools[i].item) or 134400)
			row.name:SetText(ItemName(pools[i].item))
			row.value:SetText("")
			row:SetHeight(RowHeight(row))
			y = At(row, y, row:GetHeight())
		end
	else
		panel.poolsHead:Hide()
	end
	for i = np + 1, #panel.pools do panel.pools[i]:Hide() end
	y = At(panel.rules[2], y - 4, 1) - 6

	-- For Level
	panel.levelHead:SetText(L["For Level %d"]:format(level))
	y = FontAt(panel.levelHead, y, 4)
	for i, e in ipairs(list) do
		local row = ZoneRow(i)
		row.entry = e
		row.name:SetText(ZoneName(e.zone) or tostring(e.zone))
		row.band:SetText(L["Level %d-%d"]:format(e.lo, e.hi))
		if e.share then
			local lg = LoggedAt(e.zone, Waters.Band())
			row.sub:SetText(L["Caught %d · Got Away %d"]:format(lg.k, lg.e))
		elseif e.n >= Waters.ENOUGH then
			row.sub:SetText(L["%d Catches"]:format(e.n))
		else
			row.sub:SetText(e.n > 0 and L["Few Records"] or L["No Records"])
		end
		local h = math.max(ZROW, 2 + math.ceil(row.name:GetStringHeight()) + 3 + math.ceil(row.sub:GetStringHeight()) + 2)
		row:SetHeight(h)
		y = At(row, y, h + 4)
	end
	for i = #list + 1, #panel.zones do panel.zones[i]:Hide() end
	if #list == 0 then y = FontAt(panel.empty, y, 4) else panel.empty:Hide() end

	-- Next Rank
	y = FontAt(panel.rankHead, y - 2, 4)
	local title, how, ready
	if P.NextRank then title, how, ready = P.NextRank(sampleLevel) end
	if title then
		panel.rank.title:SetText(Plain(title))
		ns.Host.Ink(panel.rank.title, ready and "GOOD" or "VALUE")
		panel.rank.how:SetText(how or "")
		panel.rank.how:SetWidth(WIDTH - 2 * (P.PAD or 10))
		local h = 2 + math.ceil(panel.rank.title:GetStringHeight()) + 3 + math.ceil(panel.rank.how:GetStringHeight()) + 2
		panel.rank:SetHeight(h)
		y = At(panel.rank, y, h + 4)
	else
		panel.rank.title:SetText(L["Fishing Maxed"])
		panel.rank.how:SetText("")
		panel.rank:SetHeight(ROW)
		y = At(panel.rank, y, ROW + 4)
	end
	y = At(panel.rules[3], y - 2, 1) - 6

	-- Footer: the credit, when the data shipped.
	if D then
		panel.footer.text:SetText(L["Data from Efficient Games, CC BY 4.0."])
		y = At(panel.footer, y, 14)
	else
		panel.footer:Hide()
	end
	panel:SetHeight(-y + 8)
	-- Never past the screen: a panel taller than it (Menu Size on a small screen) is drawn smaller.
	local screen = UIParent:GetHeight() * (UIParent:GetEffectiveScale() or 1)
	local menuScale = P.Menu():GetEffectiveScale() or 1
	local need = panel:GetHeight() * menuScale
	panel:SetScale((need > screen and need > 0) and math.max(0.5, screen / need) or 1)
	if ns.Pad then ns.Pad.Settle() end
	P.SkinWindow(panel)
end

-- Open or close the panel (show nil: toggle).
function Guide.Toggle(show)
	Build()
	if not panel then return end
	if show == nil then show = not panel:IsShown() end
	panel:SetShown(show)
end
Waters.Open = Guide.Toggle

-- Waters.lua's hooks: drawn again on its events and logged catches.
function Waters.Refresh() if panel and panel:IsShown() then Guide.Draw() end end

-- The strip's chevron and click (Waters.lua Build / Draw).
function Waters.BuildMore(strip)
	local t = strip:CreateTexture(nil, "ARTWORK")
	t:SetSize(8, 10)
	local ok = pcall(t.SetAtlas, t, "common-icon-forwardarrow")
	if not ok or not t:GetAtlas() then t:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow") end
	ns.Host.Tint(t, "LABEL", nil, true)
	strip.more = t
	strip:SetScript("OnMouseUp", function(_, button)
		if button == "LeftButton" and not strip.sample then
			GameTooltip:Hide()
			Guide.Toggle()
		end
	end)
	for _, b in ipairs(strip.icons) do
		b:SetScript("OnClick", function()
			if strip.sample then return end
			GameTooltip:Hide()
			Guide.Toggle()
		end)
	end
end
function Waters.DrawMore(strip, x)
	if ns.Parts.ZoneFit then ns.Parts.ZoneFit() end
	strip.more:ClearAllPoints()
	strip.more:SetPoint("LEFT", strip, "LEFT", x + 4, 0)
	return x + 12
end
function Waters.StripHint() return L["Click: Fishing Guide"] end

-- A part for the tour: "guide", the panel when it shows.
local stripPart = Waters.Part
function Waters.Part(name)
	if name == "guide" then return panel and panel:IsVisible() and panel or nil end
	return stripPart(name)
end
