-- Glowey's Fishing: Open Catches and Clams.
-- A fished clam, chest or trunk that holds loot in the bags gets an Open button: in the fishing menu
-- (right of the cast button) while Fishing Mode is on, and, with "Open Button Outside Fishing Mode",
-- a small window of its own while it is off. One press opens one. The player always presses:
-- nothing here opens anything by itself.
-- The buttons are the game's secure item buttons (type "item", item "item:<id>": SECURE_ACTIONS.item,
-- Blizzard_FrameXML SecureTemplates.lua, then SecureCmdUseItem -> C_Item.UseItemByName, the same
-- path as the menu's "/use item:<id>" baits). Their attributes and the window's showing change out
-- of a fight only: a change in a fight waits for its end.
-- The bags are read on BAG_UPDATE_DELAYED and LOOT_CLOSED only (and once as the feature is wanted
-- again: Fishing Mode on, a setting on, login), while it is wanted. Nothing runs on a timer.
-- (Its own file: Core.lua is near Lua's limit of 200 locals in a file's main function.)

local ADDON, ns = ...
local L = ns.L

local DUI = ns.DUI or _G.DaylightUI
local API = ns.API or (DUI and DUI.API)
if not API or API.major ~= 1 then return end
local me = API.For(ADDON)
local Fishing = _G.DaylightFishing
local P = ns.Parts   -- (Core.lua: Get, IconButton, SkinWindow, Print, Pop, Relayout, sizes)
if type(Fishing) ~= "table" or type(P) ~= "table" then return end
local Get = P.Get

-- What fishing brings up that opens (client export 1.60.1.71309, ItemSparse): every one has
-- Flags[0] 0x4 (the item holds loot: the same items the client marks hasLoot / "<Right Click to
-- Open>") and LockID 0 (no lockpicking). Locked boxes (Small Locked Chest 6354, Sturdy Locked Chest
-- 6355, Ironbound Locked Chest 13875, Reinforced Locked Chest 13918) are left out.
-- Only items with evidence of being fished are listed (owner, 2026-12-08: drop anything not seen).
-- The evidence is fishing loot (open water or pools) in the gathering data shipped with Glowey's
-- Recipes (GPL data addon; only these item numbers are used here). Not listed, because nothing
-- shows them fished: the Dented, Waterlogged, Sealed and Heavy Crates (6351, 6352, 6357,
-- 13874), the Small Barnacled, Thick-shelled and Soft-shelled clams
-- (5523, 5524, 15874) and the bloated fish. Add one only once it's seen fished on Forever.
local CATCHES = {
	-- Clams
	[7973] = true,    -- Big-mouth Clam
	-- Chests and trunks
	[6356] = true,    -- Battered Chest
	[20708] = true,   -- Tightly Sealed Trunk
	[21113] = true,   -- Watertight Trunk
	[21150] = true,   -- Iron Bound Trunk
	[21228] = true,   -- Mithril Bound Trunk
}

local Open = { CATCHES = CATCHES }
ns.Open = Open

local BINDING = "CLICK DaylightFishingOpen:LeftButton"
_G["BINDING_NAME_" .. BINDING] = L["Open Catches"]
Open.BINDING = BINDING

local found, foundCount = nil, 0   -- the item the buttons open, and how many such catches are in the bags
local scanned = false              -- the bags read since the feature was last wanted
local drawn                        -- what the buttons were last set to ("id:count:shown")
local pending = false              -- a change waiting for the end of a fight
local menuButton, prompt, keyButton
local listening = false            -- the bag events registered (Listen, below)

local function Fighting()
	local H = ns.Host
	if H and H.Fighting then return H.Fighting() == true end
	return InCombatLockdown() == true
end

local function KeyName()
	local key = GetBindingKey and GetBindingKey(BINDING)
	if not key then return nil end
	return GetBindingText and GetBindingText(key, 1) or key
end

-- A tour with nothing to open: the menu's button shows a sample, with no action (TourSample.lua).
local function SampleCatch()
	return found == nil and ns.Sample.on and Get("openCatches") ~= false and ns.Sample.OPEN or nil
end

-- (The menu's and the window's tooltip: the item, then what a press does.)
local function Tooltip(self)
	if self == menuButton and self.sample then
		GameTooltip:SetItemByID(ns.Sample.OPEN.id)
		return ns.Sample.Tip()
	end
	if found then
		GameTooltip:SetItemByID(found)
	else
		GameTooltip:SetText(L["Open Catches"], ns.Host.Color("TITLE"))
	end
	local r, g, b = ns.Host.Color("TEXT")
	GameTooltip:AddLine(L["Click: open it."], r, g, b)
	local key = KeyName()
	if key then GameTooltip:AddLine(L["Open Catches (%s) opens this one."]:format(key), ns.Host.Color("VALUE")) end
end

local function Wanted()
	if Get("openCatches") == false then return false end
	return Fishing.IsActive() or Get("openPrompt") == true
end

-- The first catch with loot in the bags (bags 0-4, as the menu's pole search), and how many there are.
-- hasLoot: the client's own reading (C_Container ContainerItemInfo; the game's controller "Open" uses
-- it, Blizzard_UIPanels_Game ContainerFrame.lua Gamepad_IsOpenItemButtonContextActionValid).
function Open.Scan()
	local first, count = nil, 0
	for bag = 0, NUM_BAG_SLOTS or 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local id = C_Container.GetContainerItemID(bag, slot)
			if id and CATCHES[id] then
				local info = C_Container.GetContainerItemInfo(bag, slot)
				if type(info) == "table" and info.hasLoot == true then
					first = first or id
					count = count + (tonumber(info.stackCount) or 1)
				end
			end
		end
	end
	found, foundCount = first, count
	scanned = true
end

-- (A secure item button, or none: nil clears it.)
local function SetItem(b, id)
	if not b then return end
	if id then
		b:SetAttribute("type", "item")
		b:SetAttribute("item", "item:" .. id)
	else
		b:SetAttribute("type", nil)
		b:SetAttribute("item", nil)
	end
end

local function Dress(b)
	if not b then return end
	local id, count = found, foundCount
	if b == menuButton then
		local sample = SampleCatch()
		b.sample = sample and true or nil
		if sample then id, count = sample.id, sample.count end
	end
	b.icon:SetTexture(id and C_Item.GetItemIconByID(id) or 134400)
	b.count:SetText(count > 1 and count or "")
end

-- The key binding's button (Key Bindings > AddOns > Glowey's Fishing > Open Catch): hidden, as Apply
-- Bait's. A controller button is bound the same way.
local function KeyButton()
	if keyButton then return keyButton end
	keyButton = CreateFrame("Button", "DaylightFishingOpen", UIParent, "SecureActionButtonTemplate")
	keyButton:Hide()
	keyButton:RegisterForClicks("AnyUp")
	keyButton:SetAttribute("useOnKeyDown", false)
	-- (Bound, it works with Fishing Mode off and the window off too: out of a fight the press itself
	-- reads the bags and sets the item before the click acts, SecureActionButton_OnClick running
	-- after PreClick. In a fight it opens what was set before it.)
	keyButton:SetScript("PreClick", function(self)
		if not Fighting() then
			if not listening then Open.Scan() end
			SetItem(self, Get("openCatches") ~= false and found or nil)
		end
		if not self:GetAttribute("type") then P.Print(L["Nothing to open."]) end
	end)
	return keyButton
end

local function Count(b)
	b.count = API.Text(b.top, "tiny", "RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", -3, 3)
end

-- The window outside Fishing Mode: the item's icon (the secure button) and "Open", in the menu's
-- shell and scale, placed by its own mover ("Open Button").
local function BuildPrompt()
	if prompt then return prompt end
	prompt = CreateFrame("Frame", "DaylightFishingOpenPrompt", UIParent)
	prompt:SetFrameStrata("MEDIUM")
	prompt:SetClampedToScreen(true)
	prompt:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
	prompt:Hide()
	ns.Host.Scaled(prompt, { own = function() return Get("menuScale") or 1 end })
	local b = P.IconButton("DaylightFishingOpenButton", prompt, P.SIZE, Tooltip)
	b:SetPoint("LEFT", prompt, "LEFT", P.PAD - 4, 0)
	Count(b)
	prompt.button = b
	prompt.label = API.Text(prompt, "small", "LEFT")
	prompt.label:SetPoint("LEFT", b, "RIGHT", 8, 0)
	prompt.label:SetText(L["Open"])
	ns.Host.Ink(prompt.label, "VALUE")
	me.RegisterMover(prompt, "open", L["Open Catches"], { "CENTER", UIParent, "CENTER", 0, -120 })
	return prompt
end

-- The prompt sized to its words (nothing cut off), dressed once it has its size.
local function SizePrompt()
	local w = (P.PAD - 4) + P.SIZE + 8 + math.ceil(prompt.label:GetStringWidth() or 0) + P.PAD
	prompt:SetSize(w, P.SIZE + 12)
	ns.Host.Rescale(prompt)
	P.SkinWindow(prompt)
end

local function Unlocked()
	local H = ns.Host
	return H and H.Unlocked and H.Unlocked() == true or false
end

local function PromptWanted()
	if Get("openCatches") == false or Get("openPrompt") ~= true then return false end
	-- (Fishing Mode's menu has the button: not twice.)
	if Fishing.IsActive() and Get("showMenu") ~= false then return false end
	-- (Unlocked: it shows to be dragged, empty or not.)
	return found ~= nil or Unlocked()
end

-- Everything secure, out of a fight: the three buttons' item, the window shown or hidden, and the
-- menu laid out again when its button came or went.
local waiter = CreateFrame("Frame")
function Open.Apply()
	if Fighting() then
		if not pending then
			pending = true
			waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
		end
		return
	end
	local on = Get("openCatches") ~= false
	local id = on and found or nil
	SetItem(KeyButton(), id)
	SetItem(menuButton, id)
	local show = PromptWanted()
	if show or prompt then
		BuildPrompt()
		SetItem(prompt.button, id)
		Dress(prompt.button)
		if show then
			SizePrompt()
			prompt:Show()
		else
			prompt:Hide()
		end
	end
	Dress(menuButton)
	local now = tostring(id) .. ":" .. foundCount .. ":" .. tostring(show)
	if now ~= drawn then
		drawn = now
		if Fishing.IsActive() and P.Relayout then P.Relayout() end
	end
end

waiter:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	if pending then
		pending = false
		Open.Apply()
	end
end)

-- The menu's Open button (UpdateMenu, Core.lua, out of a fight): made the first time, shown and
-- returned while there is something to open, else hidden (nil).
function Open.MenuButton(menu)
	if not menu then return nil end
	local want = Get("openCatches") ~= false and (found ~= nil or SampleCatch() ~= nil)
	if not menuButton and not want then return nil end
	if not menuButton then
		menuButton = P.IconButton("DaylightFishingMenuOpen", menu, P.SIZE, Tooltip)
		Count(menuButton)
	end
	SetItem(menuButton, want and found or nil)
	Dress(menuButton)
	menuButton:SetShown(want)
	return want and menuButton or nil
end

-- (In the menu's drawn signature: its button follows the bags.)
function Open.Sig()
	return tostring(Get("openCatches") ~= false and found or nil) .. "x" .. foundCount
end

-- The bags heard while the feature is wanted (Fishing Mode on, or the window outside it on).
local events = CreateFrame("Frame")
local function Listen(on)
	if on == listening then return end
	listening = on
	if on then
		events:RegisterEvent("BAG_UPDATE_DELAYED")
		events:RegisterEvent("LOOT_CLOSED")
	else
		events:UnregisterEvent("BAG_UPDATE_DELAYED")
		events:UnregisterEvent("LOOT_CLOSED")
		scanned = false
	end
end
events:SetScript("OnEvent", function()
	local was = tostring(found) .. ":" .. foundCount
	Open.Scan()
	if tostring(found) .. ":" .. foundCount ~= was then Open.Apply() end
end)

-- Fishing Mode on or off, a setting, login, unlock: listen or not, read the bags once if they
-- weren't heard meanwhile, and set the buttons.
function Open.Sync()
	local want = Wanted()
	Listen(want)
	if want and not scanned then Open.Scan() end
	if not want then found, foundCount = nil, 0 end
	Open.Apply()
end

me.On("Login", function() Open.Sync() end)
me.On("UnlockChanged", function() Open.Sync() end)
me.On("SettingChanged", function(scope, path)
	if scope ~= ADDON then return end
	if path == "openCatches" or path == "openPrompt" or path == "showMenu" then
		drawn = nil
		Open.Sync()
	elseif path == "menuScale" and prompt and prompt:IsShown() and not Fighting() then
		SizePrompt()
	end
end)
