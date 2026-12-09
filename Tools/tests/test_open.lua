-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Open Catches and Clams (Open.lua), standalone and on the fake Daylight UI:
--  * a fished trunk with loot in the bags: the menu shows an Open button right of the cast button,
--    a secure item button set to "item:<id>"; a click opens it (the game's SECURE_ACTIONS.item ->
--    C_Item.UseItemByName, as run.py's stand-in does it); the bags changing never opens anything;
--  * a locked box (Small Locked Chest 6354) and an item the client says holds no loot get no button;
--  * in a fight the button keeps its item and the window stays as it was; both follow the bags
--    once the fight ends (PLAYER_REGEN_ENABLED);
--  * the bags are heard on BAG_UPDATE_DELAYED and LOOT_CLOSED only, and only while wanted;
--  * Open Button Outside Fishing Mode: its own window with Fishing Mode off, and the click opens;
--    off: no window. Open Catches and Clams off: no button, nothing set;
--  * the key binding (Open Catch) opens with Fishing Mode and the window off; with nothing to open
--    the chat says so;
--  * both settings are rows on the Fishing page of the options, shown, with their labels.
-- Returns failures, report.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local function Note(line) report[#report + 1] = line end

local F = _G.DaylightFishing
local O = NS and NS.Open
Check("Open.lua loaded (ns.Open)", type(O) == "table" and type(O.Sync) == "function")
if not (type(F) == "table" and type(O) == "table") then return fails, report end
if MODE == "dui" and FAKE_FIRE then FAKE_FIRE("Login") RunTimers(5) end
local L = NS.L

local function SetOpt(key, value)
	if MODE == "dui" then DaylightUI:Set(ADDON_NAME, key, value) else GloweyHost.impl.Set(ADDON_NAME, key, value) end
	RunTimers(1)
end

-- The bags: BAGS[bag][slot] = { id, hasLoot, count }.
local BAGS = { [0] = {} }
local oldC = {}
for k, v in pairs(C_Container) do oldC[k] = v end
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end
C_Container.GetContainerItemID = function(bag, slot) local s = BAGS[bag] and BAGS[bag][slot] return s and s[1] end
C_Container.GetContainerItemInfo = function(bag, slot)
	local s = BAGS[bag] and BAGS[bag][slot]
	if not s then return nil end
	return { itemID = s[1], hasLoot = s[2], stackCount = s[3] or 1, isLocked = false, iconFileID = 134400 }
end
local oldCombat = InCombatLockdown
InCombatLockdown = function() return COMBAT == true end
local chat = {}
local oldAdd = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(_, msg) chat[#chat + 1] = tostring(msg) end

-- A pole in hand, so Fishing Mode turns on.
local oldInv, oldInstant = GetInventoryItemID, C_Item.GetItemInfoInstant
GetInventoryItemID = function(_, slot) if slot == 16 then return 6256 end end
C_Item.GetItemInfoInstant = function(item)
	if item == 6256 then return 6256, "", "", "", "", 2, 20 end
	return oldInstant(item)
end

USED = {}
local function Bags() Fire("BAG_UPDATE_DELAYED") RunTimers(1) end
local function MenuButton() return _G.DaylightFishingMenuOpen end
local function Shown(b) return b ~= nil and b:IsShown() and b:IsVisible() end

-- Fishing Mode on, a Watertight Trunk (21113) with loot in the bags.
F.Toggle(true)
RunTimers(1)
local menu, _, cast = F.TourParts()
Check("Fishing Mode on, menu shown", F.IsActive() and menu and menu:IsShown())
Check("no Open button with nothing to open", not Shown(MenuButton()))
BAGS[0][3] = { 21113, true }
Bags()
local b = MenuButton()
Check("a Watertight Trunk in the bags: the menu's Open button shows", Shown(b))
Check("the button is a secure item button", b and b:GetAttribute("type") == "item", b and b:GetAttribute("type"))
Check("set to item:21113", b and b:GetAttribute("item") == "item:21113", b and b:GetAttribute("item"))
Check("the bags changing opened nothing", #USED == 0, #USED)
-- (Both placed from the menu's top left: the harness has no layout engine, so their offsets.)
if b and cast then
	local _, rb, _, bx = b:GetPoint(1)
	local _, rc, _, cx = cast:GetPoint(1)
	Check("right of the cast button, clear of it", rb == menu and rc == menu and type(bx) == "number" and type(cx) == "number"
		and bx >= cx + cast:GetWidth(), tostring(bx) .. " / " .. tostring(cx))
end
if b then b:Click("LeftButton") end
Check("a click opens it (UseItemByName item:21113)", USED[1] == "item:21113", USED[1])
USED = {}

-- Two: the count on the button.
BAGS[0][5] = { 7973, true }
Bags()
Check("two catches: the count says 2", b and b.count and tostring(b.count:GetText()) == "2", b and b.count and b.count:GetText())

-- Only what has loot and no lock.
BAGS[0] = { [2] = { 6354, true }, [4] = { 21150, false }, [6] = { 6291, true } }
Bags()
Check("locked box, an empty crate, a raw fish: no Open button", not Shown(MenuButton()))
Check("and nothing set", MenuButton() and MenuButton():GetAttribute("type") == nil)

-- LOOT_CLOSED reads the bags too.
BAGS[0] = { [1] = { 7973, true } }
Fire("LOOT_CLOSED")
RunTimers(1)
Check("LOOT_CLOSED: the Big-mouth Clam shows", Shown(MenuButton()) and MenuButton():GetAttribute("item") == "item:7973",
	MenuButton() and MenuButton():GetAttribute("item"))

-- In a fight nothing secure changes; after it, it follows the bags.
COMBAT = true
BAGS[0] = {}
Bags()
Check("in a fight: the item stays set", MenuButton():GetAttribute("item") == "item:7973", MenuButton():GetAttribute("item"))
COMBAT = false
Fire("PLAYER_REGEN_ENABLED")
RunTimers(1)
Check("after the fight: nothing set", MenuButton():GetAttribute("type") == nil and MenuButton():GetAttribute("item") == nil,
	tostring(MenuButton():GetAttribute("item")))
Check("after the fight: the button hides", not Shown(MenuButton()))

-- Open Catches and Clams off: no button.
BAGS[0] = { [1] = { 21113, true } }
Bags()
Check("Watertight Trunk: shows", Shown(MenuButton()))
SetOpt("openCatches", false)
Check("Open Catches and Clams off: no button", not Shown(MenuButton()))
Check("Open Catches and Clams off: nothing set", MenuButton():GetAttribute("type") == nil)
SetOpt("openCatches", true)
Check("back on: shows again", Shown(MenuButton()))

-- Fishing Mode off: the window, only with Open Button Outside Fishing Mode on.
F.Toggle(false)
RunTimers(1)
local prompt = _G.DaylightFishingOpenPrompt
Check("Fishing Mode off, the window setting off: no window", not (prompt and prompt:IsShown()))
SetOpt("openPrompt", true)
prompt = _G.DaylightFishingOpenPrompt
local pb = _G.DaylightFishingOpenButton
Check("Open Button Outside Fishing Mode: the window shows", prompt ~= nil and prompt:IsShown())
Check("its button is set to item:21113", pb and pb:GetAttribute("type") == "item" and pb:GetAttribute("item") == "item:21113",
	pb and pb:GetAttribute("item"))
Check("the window says Open", prompt and prompt.label and prompt.label:GetText() == L["Open"])
USED = {}
if pb then pb:Click("LeftButton") end
Check("its click opens it", USED[1] == "item:21113", USED[1])
BAGS[0] = {}
Bags()
Check("nothing left: the window hides", not prompt:IsShown())
BAGS[0] = { [9] = { 6356, true } }
Bags()
Check("a Battered Chest: the window shows again", prompt:IsShown() and pb:GetAttribute("item") == "item:6356", pb:GetAttribute("item"))
F.Toggle(true)
RunTimers(1)
Check("Fishing Mode on: the window gives way to the menu", not prompt:IsShown() and Shown(MenuButton()))
F.Toggle(false)
RunTimers(1)
SetOpt("openPrompt", false)
Check("window setting off: hidden", not prompt:IsShown())

-- Not wanted (Fishing Mode off, window off): the bags aren't heard.
local heard = 0
local oldScan = O.Scan
O.Scan = function(...) heard = heard + 1 return oldScan(...) end
Bags()
Fire("LOOT_CLOSED")
Check("not wanted: the bags aren't read on their events", heard == 0, heard)
O.Scan = oldScan

-- The key binding (Open Catch): works with Fishing Mode and the window off.
local key = _G.DaylightFishingOpen
Check("the key's button exists (CLICK DaylightFishingOpen)", key ~= nil and key.Click ~= nil)
Check("its binding has a name", _G["BINDING_NAME_CLICK DaylightFishingOpen:LeftButton"] == L["Open Catch"])
USED = {}
if key then key:Click("LeftButton") end
Check("the key opens the Battered Chest", USED[1] == "item:6356", USED[1])
BAGS[0] = {}
USED, chat = {}, {}
if key then key:Click("LeftButton") end
Check("nothing to open: nothing used", #USED == 0, #USED)
local said = false
for _, line in ipairs(chat) do if line:find(L["Nothing to open."], 1, true) then said = true end end
Check("nothing to open: the chat says so", said, table.concat(chat, " / "))

-- No timers or frame scripts left running by Open.lua.
for f, by in pairs(MADE_BY) do
	if type(by) == "string" and by:find("Open.lua", 1, true) and f.GetScript and f:GetScript("OnUpdate") then
		Check("no OnUpdate on Open.lua's frames", false, f:GetName() or "?")
	end
end

-- The settings: rows on the Fishing page, shown, with their labels. (Standalone: Glowey's own
-- settings window. On Daylight UI: its real options window, test_open_dui.lua; the fake one has none.)
local G = NS.Guide
if MODE ~= "standalone" then
	Note("options rows: on the real Daylight UI (test_open_dui.lua)")
elseif G and G.OpenOption and G.OptionRow then
	G.OpenOption("fishing", "openCatches")
	RunTimers(2)
	local r1 = G.OptionRow("openCatches", L["Open Catches and Clams"])
	local r2 = G.OptionRow("openPrompt", L["Open Button Outside Fishing Mode"])
	Check("Open Catches and Clams: a shown row on the Fishing page", r1 ~= nil and r1:IsVisible())
	Check("Open Button Outside Fishing Mode: a shown row on the Fishing page", r2 ~= nil and r2:IsVisible())
	Check("Open Button Outside Fishing Mode: live with Open Catches and Clams on", r2 ~= nil and r2:GetAlpha() == 1, r2 and r2:GetAlpha())
	-- (Grayed while Open Catches and Clams is off: drawn at 0.45, its switch off, Host.lua Row.)
	SetOpt("openCatches", false)
	G.OpenOption("fishing", "openPrompt")
	RunTimers(2)
	r2 = G.OptionRow("openPrompt", L["Open Button Outside Fishing Mode"])
	Check("Open Catches and Clams off: Open Button Outside Fishing Mode grayed", r2 ~= nil and r2:GetAlpha() < 1, r2 and r2:GetAlpha())
	SetOpt("openCatches", true)
	if G.CloseOptions then G.CloseOptions() end
	RunTimers(2)
else
	Check("Guide.OpenOption / OptionRow present", false)
end

-- Back as it was.
for k, v in pairs(oldC) do C_Container[k] = v end
InCombatLockdown = oldCombat
DEFAULT_CHAT_FRAME.AddMessage = oldAdd
GetInventoryItemID, C_Item.GetItemInfoInstant = oldInv, oldInstant
COMBAT = nil
Note(#fails == 0 and "open catches and clams" or (#fails .. " problems"))
return fails, report
