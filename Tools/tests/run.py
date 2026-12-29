"""Glowey's Fishing checks (offline, Lua 5.1 through lupa: pip install lupa).

    python -I Tools/tests/run.py

1. Locales: every L["..."] key the plugin's own files use (FishingGuide.lua, Core.lua, Clashes.lua)
   has a line in all six language files (deDE, esES, frFR, koKR, ruRU, zhCN), with the same %s / %d
   holes. Keys the game translates (Locales.lua GAME) and the "#few" plural forms are let be.
2. The What's New tour (test_whatsnew.lua): the plugin loaded on the standalone harness's stand-ins
   (E:\\daylight\\standalone-harness, or the folder in GLOWEY_HARNESS), in standalone and on the fake
   Daylight UI; each step's when / open / target / close, and the real engine walking the tour.
3. The tour on Daylight UI's REAL code (test_whatsnew_dui.lua): the installed Daylight UI loaded as
   the client loads it (each .toc in order, its addon name and namespace; DAYLIGHTUI_ADDONS, else
   the Forever AddOns folder) over wow.lua and stand_in.lua (a copy of Glowey's Essentials'), then
   this addon; the options steps on its real options window, with its motion on and off. Daylight
   UI is All Rights Reserved: only read where it is installed. Without it: SKIP.
4. Input (test_input.lua), standalone and on the fake Daylight UI: after the fishing key box closes
   (a key, Escape, a controller button, a fight starting) no shown frame keeps keys or controller
   buttons, and the fishing key is bound only while Fishing Mode is on, never changed in a fight.
6. Open Catches and Clams (test_open.lua), standalone and on the fake Daylight UI: the menu's and
   the window's Open buttons, the key binding, fights, the settings' rows.
7. Bait to Use (test_baitpick.lua), standalone and on the fake Daylight UI: the pick, its fall
   back to the best bait (not in bags, not worn, skill too low), Best (Auto), the worn-only fishing
   hat, a fight, the choices, the row;
   on the real Daylight UI (test_baitpick_dui.lua): the row and Daylight UI's read of its choices.
5. Game hooks (test_hooks.lua), standalone and on the fake Daylight UI: no hooksecurefunc on the
   game's functions or tables; a popup, a bag, all bags, a chat box opening or closing, and a cast
   broken by a jump each wake the fade watcher while Fishing Mode is on (heard on the game's
   EventRegistry / PopupEventManager, as the client announces them).
8. In hat_world.lua's small world (gear slots, one bag, equipping, fights, Fishing's rank and bonus),
   standalone and on the fake Daylight UI: Wear Fishing Hat (test_hat.lua; across a /reload and a
   disconnect: check_hat_reload, test_hat_reload.lua), the skill row's boosted number
   (test_skillboost.lua; its fit: check_skill_fit), the bait pick (test_baitmenu.lua) and Auto
   Reapply (test_reapply.lua); their rows on the real Daylight UI (test_hat_dui.lua).
9. Fishing food (test_food.lua), in the same world: the food list from the client's data, the Food
   button (left-click eats, right-click picks), Auto Eat and its order with Auto Reapply, the
   comet, the timer bars under the Food button and the selected bait; its rows on the real
   Daylight UI (test_food_dui.lua).
11. Safety (Safety.lua), in hat_world.lua's world: Fishing not learned (test_correct_noskill.lua:
   no Fishing Mode from a pole put on or /fish); test_safety.lua: a /reload resume waits for the
   skill lines, death ends Fishing Mode, nothing schedules itself again, Mastercraft's old switch,
   the settings given back at logout, the weapons back after a fight that beat the pole to the hand;
   test_correct_npc.lua: the world map, game menu, character window and a vendor opened while the UI
   is faded are seen (the UI comes back), and dying outside a fight brings it back.
10. The key rows (test_keys.lua), standalone and on the fake Daylight UI: Open Catch and Apply Bait
   set from the options in the fishing key's box (the game's bindings stood in for); their rows on
   the real Daylight UI (test_keys_dui.lua), with the plugin's needs (API 1.9).
12. Catch Log (test_waters_log.lua), in hat_world.lua's world, standalone and on the fake Daylight UI, the
   map calls standing in with the client's own UiMap table (UIMAP, from the game's data export): casts,
   catches, items, got away and not hooked counted once per zone and skill band, only in Fishing Mode
   with Log Catches on; account-wide, numbers only; the item cap; another version's log kept; Clear Log.
13. The Here strip (test_waters.lua), in the same world: Stranglethorn Vale's three most caught items with
   their shares, Few Records under 50, No Records, the log once it holds more, zone changes, the menu's size
   kept, no timer; its fit in every language (check_here_fit). The data file (check_waters_data): the
   credit, its shape, the design's numbers on EG Link 10a5995, and a byte-identical rerun of
   Tools/waters/build.py on the same inputs.
14. The Fishing Guide panel (test_waters.lua part 2): header, Caught Here with shares and Rare, For Level
   (continent, band +/-3, order, waypoints, empty and level 60), Logged Here from 20 casts, Pools (Classic
   Data) from the real DaylightRecipes_GatherData files (ItemTree rows never), Classic Zone Skill, Next
   Rank, the credit, controller start, the tour's steps, the screen's height; its fit (check_guide_fit);
   on the real Daylight UI (test_waters_dui.lua): the More rows and the panel opened from the strip.
15. Make a Macro (test_macro.lua), standalone and on the fake Daylight UI: one macro, made then edited,
   also with no GetMacroIndexByName (found through GetMacroInfo, account and character slots).
16. The Fishing tour under the player's own settings (test_tour_settings.lua), standalone and on the fake
   Daylight UI: the cards' words, the menu and the Fishing Guide after it, a fight, rows below the view.
17. The Fishing tours for a character with nothing (test_tour_sample.lua), standalone and on the fake Daylight
   UI: what each card's lit part shows, the samples' inert buttons, nothing saved, all gone after.
Exit code 0: all green.
"""
import io, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", ".."))
HARNESS = os.environ.get("GLOWEY_HARNESS", r"E:\daylight\standalone-harness")
LOCALES = ["deDE", "esES", "frFR", "koKR", "ruRU", "zhCN"]
OWN = ["FishingGuide.lua", "TourSample.lua", "Food.lua", "Core.lua", "Safety.lua", "Waters.lua", "WatersGuide.lua", "Open.lua", "Clashes.lua", "Options.lua"]


def text(p):
    return io.open(p, encoding="utf-8-sig").read()


KEY = re.compile(r'L\["((?:[^"\\]|\\.)*)"\]')
LINE = re.compile(r'^\s*L\["((?:[^"\\]|\\.)*)"\]\s*=\s*"((?:[^"\\]|\\.)*)"', re.M)
HOLE = re.compile(r"%[-0-9.]*[sdf]")


def check_locales():
    fails = []
    used = set()
    for f in OWN:
        used.update(KEY.findall(text(os.path.join(REPO, f))))
    game = set(re.findall(r'\["((?:[^"\\]|\\.)*)"\]\s*=\s*"[A-Z_]+"', text(os.path.join(REPO, "Locales", "Locales.lua"))))
    for loc in LOCALES:
        have = dict(LINE.findall(text(os.path.join(REPO, "Locales", loc + ".lua"))))
        for k in sorted(used):
            if k in game or k.endswith("#few"):
                continue
            if k not in have:
                fails.append("%s: missing %r" % (loc, k))
            elif sorted(HOLE.findall(k)) != sorted(HOLE.findall(have[k])):
                fails.append("%s: holes differ in %r" % (loc, k))
    print("locales: %d keys used, %d languages, %d problems" % (len(used), len(LOCALES), len(fails)))
    return fails


def toc_files():
    name = os.path.basename(REPO)
    out = []
    for line in text(os.path.join(REPO, name + ".toc")).splitlines():
        line = line.strip()
        if line and not line.startswith("#") and line.lower().endswith(".lua"):
            out.append(line.replace("\\", "/"))
    return name, out


# Stand-ins on top of the harness's: bait counts and key bindings the test sets.
STUBS = """
FAKE_BAITS, FAKE_BINDINGS = {}, {}
-- Fishing learned (60 of 150), as on any character that fishes: Fishing Mode refuses to start
-- without it (Core.lua Enter). hat_world.lua and the tests that need another skill set their own.
GetProfessions = function() return nil, nil, nil, 7 end
GetProfessionInfo = function() return "Fishing", 136245, 60, 150, 1, 0, 356, 0 end
C_Item.GetItemCount = function(id) return FAKE_BAITS[id] or 0 end
GetItemCount = C_Item.GetItemCount
GetBindingKey = function(action) return FAKE_BINDINGS[action] end
GetBindingText = function(key) return key end
-- The game's callback registries (Blizzard_SharedXMLBase CallbackRegistry.lua: one func per owner
-- and event, called func(owner, ...)), and the game functions that announce on them as the client's
-- do (test_hooks.lua): a popup showing (StaticPopup_OnShow: PopupEventManager "PopupOpened"), a bag
-- showing ("ContainerFrame.OpenBag") or all of them ("ContainerFrame.OpenAllBags"), a chat box taking
-- or letting go of the keyboard ("ChatFrame.OnEditBoxFocusGained" / "...FocusLost").
local function Registry()
	local cbs = {}
	return {
		RegisterCallback = function(_, event, fn, owner)
			owner = owner or {}
			cbs[event] = cbs[event] or {}
			cbs[event][owner] = fn
			return owner
		end,
		UnregisterCallback = function(_, event, owner) if cbs[event] then cbs[event][owner] = nil end end,
		TriggerEvent = function(_, event, ...)
			for owner, fn in pairs(cbs[event] or {}) do fn(owner, ...) end
		end,
	}
end
EventRegistry, PopupEventManager = Registry(), Registry()
StaticPopup_Show = function()
	local f = CreateFrame("Frame", nil, UIParent)
	PopupEventManager:TriggerEvent("PopupOpened", f)
	return f
end
OpenBag = function(id) EventRegistry:TriggerEvent("ContainerFrame.OpenBag", id) end
ToggleBag, ToggleBackpack = OpenBag, function() OpenBag(0) end
OpenAllBags = function() OpenBag(0) EventRegistry:TriggerEvent("ContainerFrame.OpenAllBags") end
ToggleAllBags = OpenAllBags
ChatEdit_ActivateChat = function(box) EventRegistry:TriggerEvent("ChatFrame.OnEditBoxFocusGained", box) end
ChatEdit_DeactivateChat = function(box) EventRegistry:TriggerEvent("ChatFrame.OnEditBoxFocusLost", box) end
ChatFrameUtil = { ActivateChat = ChatEdit_ActivateChat, DeactivateChat = ChatEdit_DeactivateChat }
JumpOrAscendStart = function() end
-- The game's window manager announces every window it opens or closes on EventRegistry
-- (Blizzard_UIParentPanelManager UIParentPanelManager.lua:871-910 ShowUIPanel / HideUIPanel:
-- "UIParentPanelManager.ShowUIPanel" (frame, force, contextKey) once it shows, ".HideUIPanel"
-- (frame) once it's hidden). The world map, the game menu and the character window open through it.
ShowUIPanel = function(f, force, contextKey)
	if not f or f:IsShown() then return end
	f:Show()
	if f:IsShown() then EventRegistry:TriggerEvent("UIParentPanelManager.ShowUIPanel", f, force, contextKey) end
end
HideUIPanel = function(f)
	if not f or not f:IsShown() then return end
	f:Hide()
	if not f:IsShown() then EventRegistry:TriggerEvent("UIParentPanelManager.HideUIPanel", f) end
end
-- The game's secure item button (Blizzard_FrameXML SecureTemplates.lua SECURE_ACTIONS.item: an item
-- that isn't equippable goes to SecureCmdUseItem, which without a bag and slot calls
-- C_Item.UseItemByName(item)): each use is recorded in USED (test_open.lua).
USED = {}
C_Item.UseItemByName = function(name) USED[#USED + 1] = name end
do
	local secure = SecureAction
	SecureAction = function(s, btn)
		local a = s.__attr or {}
		local n = (btn == "RightButton" and "2") or (btn == "MiddleButton" and "3") or "1"
		local kind = a["type" .. n]
		if kind == nil then kind = a.type end
		if kind == "item" then
			local item = a["item" .. n]
			if item == nil then item = a.item end
			if item then C_Item.UseItemByName(item) end
			return
		end
		return secure(s, btn)
	end
end
-- Who hooks what (HOOKS[i] = { target, method, file }) and which file made each frame (MADE_BY).
HOOKS, MADE_BY = {}, setmetatable({}, { __mode = "k" })
do
	local function Caller()
		for level = 3, 12 do
			local info = debug.getinfo(level, "S")
			if not info then break end
			local src = info.source or "?"
			if not src:find("wow.lua", 1, true) and src ~= "=[C]" and src:sub(1, 1) == "@" then return src end
		end
		return "?"
	end
	local hsf = hooksecurefunc
	hooksecurefunc = function(a, b, c)
		HOOKS[#HOOKS + 1] = { a, type(a) == "string" and nil or b, Caller() }
		hsf(a, b, c)
	end
	local cf = CreateFrame
	CreateFrame = function(...)
		local f = cf(...)
		MADE_BY[f] = Caller()
		return f
	end
end
"""


# The client's own map table (UiMap: id -> name, type, parent), from the newest export of the game's
# data on this machine (E:/daylight/gamedata, or GLOWEY_GAMEDATA): the Waters tests stand
# C_Map.GetMapInfo in with it. Facts from the game, read here, never shipped.
GAMEDATA = os.environ.get("GLOWEY_GAMEDATA", r"E:\daylight\gamedata")


def gamedata_dir():
    if not os.path.isdir(GAMEDATA):
        return None
    builds = [d for d in os.listdir(GAMEDATA) if re.match(r"^\d+\.\d+\.\d+\.\d+$", d)
              and os.path.exists(os.path.join(GAMEDATA, d, "dbfilesclient", "uimap.csv"))]
    if not builds:
        return None
    return os.path.join(GAMEDATA, max(builds, key=lambda b: [int(x) for x in b.split(".")]))


def uimap_lua():
    import csv
    d = gamedata_dir()
    if not d:
        return "UIMAP = nil"
    rows = []
    for r in csv.DictReader(io.open(os.path.join(d, "dbfilesclient", "uimap.csv"), encoding="utf-8")):
        rows.append("[%d]={%s,%d,%d}" % (int(r["ID"]), '"%s"' % r["Name_lang"].replace("\\", "").replace('"', ""),
                                         int(r["Type"]), int(r["ParentUiMapID"])))
    return "UIMAP = {" + ",".join(rows) + "}"


def check_tour(mode, test="test_whatsnew.lua", label="tour", pre=None, saved=None):
    import lupa.lua51 as l51
    name, files = toc_files()
    L = l51.LuaRuntime(unpack_returned_tuples=True)
    comp = L.eval("function(src, n) local f, e = loadstring(src, n) if not f then error(e, 0) end return f end")
    comp(text(os.path.join(HARNESS, "wow.lua")), "@wow.lua")()
    g = L.globals()
    g.ADDON_NAME = name
    g.MODE = mode
    if mode == "dui":
        comp(text(os.path.join(HARNESS, "fakedui.lua")), "@fakedui.lua")()
        L.execute("_G[ADDON_NAME .. 'Settings'] = { from = 'standalone', values = { updateCheck = false } }")
    L.execute(STUBS)
    if not hasattr(check_tour, "uimap"):
        check_tour.uimap = uimap_lua()
    L.execute(check_tour.uimap)
    # (A world of its own before the addon loads: hat_world.lua; saved: the saved variables and the
    # world as a /reload finds them, Lua source from check_hat_reload.)
    if saved:
        L.execute(saved)
    if pre:
        comp(text(os.path.join(HERE, pre)), "@" + pre)()
    ns = L.eval("{}")
    call = L.eval("function(f, a, ns) local ok, e = pcall(f, a, ns) if not ok then ERRORS[#ERRORS+1] = 'load: ' .. tostring(e) end end")
    for f in files:
        call(comp(text(os.path.join(REPO, f)), "@" + f), name, ns)
    g.NS = ns
    L.execute("""
        LOADED_ADDONS = { [ADDON_NAME] = true }
        Fire("ADDON_LOADED", ADDON_NAME)
        LOGGED_IN = true
        Fire("PLAYER_LOGIN")
        Fire("PLAYER_ENTERING_WORLD", true, false)
        RunTimers(30)
    """)
    loaded = len(list(g.ERRORS.values()))
    fails, report = comp(text(os.path.join(HERE, test)), "@" + test)()
    if hasattr(fails, "values") and g.SAVED_OUT:
        check_tour.saved_out = str(g.SAVED_OUT)
    fails = list(fails.values())
    errs = list(g.ERRORS.values())
    for e in errs:
        fails.append("Lua error: " + str(e).split("\n")[0][:300])
    print("%s [%s]: %s" % (label, mode, "; ".join(report.values())))
    if label != "tour":
        for f in fails:
            print("  - " + str(f))
    print("%s [%s]: %d problems (%d Lua errors, %d while loading)" % (label, mode, len(fails), len(errs), loaded))
    return fails


ADDONS = os.environ.get("DAYLIGHTUI_ADDONS", r"D:/World of Warcraft/_forever_/Interface/AddOns")


def toc_list(folder, name):
    out = []
    for line in text(os.path.join(folder, name + ".toc")).splitlines():
        line = line.strip().replace("\\", "/")
        if not line or line.startswith("#"):
            continue
        if line.lower().endswith(".xml"):
            x, d = text(os.path.join(folder, line)), os.path.dirname(line)
            for m in re.finditer(r'<Script\s+file="([^"]+)"', x):
                out.append((d + "/" + m.group(1)).lstrip("/"))
        elif line.lower().endswith(".lua"):
            out.append(line)
    return out


def check_real_dui():
    if not os.path.exists(os.path.join(ADDONS, "DaylightUI", "DaylightUI.toc")):
        print("tour [real Daylight UI]: SKIP (no Daylight UI at %s)" % ADDONS)
        return []
    import lupa.lua51 as l51
    name, _ = toc_files()
    L = l51.LuaRuntime(unpack_returned_tuples=True)
    comp = L.eval("function(src, n) local f, e = loadstring(src, n) if not f then error(e, 0) end return f end")
    g = L.globals()
    comp(text(os.path.join(HARNESS, "wow.lua")), "@wow.lua")()
    comp(text(os.path.join(HERE, "stand_in.lua")), "@stand_in.lua")()
    L.execute(STUBS)
    call = L.eval("function(f, a, ns, rel) local ok, e = pcall(f, a, ns) if not ok then LOADERR[#LOADERR+1] = rel .. ': ' .. tostring(e) end end")
    L.execute("LOADERR = {} NSOF = {}")

    def addon(folder, nm):
        ns = L.eval("{}")
        g.NSOF[nm] = ns
        for rel in toc_list(folder, nm):
            call(comp(text(os.path.join(folder, rel)), "@" + nm + "/" + rel), nm, ns, nm + "/" + rel)
        L.execute("FireAddonLoaded('%s')" % nm)

    addon(os.path.join(ADDONS, "DaylightUI"), "DaylightUI")
    addon(REPO, name)
    loaderr = list(g.LOADERR.values())
    if loaderr:
        return ["real Daylight UI: files failed to load: " + "; ".join(loaderr)]
    out = []
    for test, label in (("test_whatsnew_dui.lua", "tour"), ("test_open_dui.lua", "open"), ("test_sound_dui.lua", "sound"), ("test_hat_dui.lua", "wear fishing hat"), ("test_options_dui.lua", "options pages"), ("test_waters_dui.lua", "fishing guide"),
                        ("test_keys_dui.lua", "key rows")):
        report = str(comp(text(os.path.join(HERE, test)), "@" + test)())
        lines = report.splitlines()
        summary = next((x for x in lines if re.match(r"^(PASS|FAIL): ", x)), "FAIL: no summary")
        other = next((x for x in lines if x.startswith("other errors: ")), "other errors: ?")
        print("%s [real Daylight UI]: %s, %s" % (label, summary, other))
        if not (summary.startswith("PASS") and other == "other errors: 0"):
            out.append("real Daylight UI (%s): %s" % (test, report))
    return out


# Bait to Use's closed box (Daylight UI Options/Widgets.lua: a 150 px box, 12 + 30 px of it edge and
# arrow, so 108 px of text, at body size 13, Style.lua SIZE.body), every choice of ours in every
# language: Best (Auto) and each bait's short form (Core.lua BaitChoices; a game name is measured in
# the game as it shows). Fonts as Options/Theme.lua BodyFont picks them: the general font (Expressway,
# Daylight UI's default) in Latin languages, Arial Narrow in the others (measured in Arial, wider:
# Arial Narrow isn't on this machine), and the Korean / Chinese letters in Malgun Gothic / Microsoft
# YaHei for the game's own fonts.
FIT_KEYS = ["Best (Auto)", "Shiny Bauble", "Secret Bait", "Nightcrawlers", "Fish Lens", "Camper's Lure",
            "Bright Baubles", "Flesh Eating Worm", "Fish Attractor", "Fishing Hat",
            # (Food to Use, Food.lua: the same box.)
            "Frenzy Delight", "Fillet of Frenzy", "Whisker Catfish", "Rockscale Cod", "Spinefin Halibut",
            "Filet of Redgill"]
FIT_ROOM = 108


def check_fit():
    try:
        from PIL import ImageFont
    except ImportError:
        print("bait to use [fit]: SKIP (no Pillow)")
        return []
    expressway = os.path.join(ADDONS, "DaylightUI", "Media", "fonts", "ExpresswayFree.ttf")
    win = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")
    fonts = {"latin": expressway, "ruRU": os.path.join(win, "arial.ttf"),
             "koKR": os.path.join(win, "malgun.ttf"), "zhCN": os.path.join(win, "msyh.ttc")}
    for k, f in fonts.items():
        if not os.path.exists(f):
            print("bait to use [fit]: SKIP (no font %s)" % f)
            return []
    fails, widest = [], (0, "")
    for loc in ["enUS"] + LOCALES:
        have = {} if loc == "enUS" else dict(LINE.findall(text(os.path.join(REPO, "Locales", loc + ".lua"))))
        font = ImageFont.truetype(fonts.get(loc, fonts["latin"]), 13)
        for k in FIT_KEYS:
            if loc != "enUS" and k not in have:
                fails.append("fit %s: no line for %r" % (loc, k))
                continue
            word = have.get(k, k)
            w = font.getlength(word)
            widest = max(widest, (w, "%s %a" % (loc, word)))
            if w > FIT_ROOM:
                fails.append("fit %s: %a is %.0f px, the box holds %d" % (loc, word, w, FIT_ROOM))
    print("bait to use [fit]: %d languages, widest %.0f px (%s), %d too wide" % (len(LOCALES) + 1, widest[0], widest[1], len(fails)))
    return fails


def check_hat_reload(mode):
    """Wear Fishing Hat across a /reload and a disconnect (test_hat_reload.lua): the first run puts
    the hat on in Fishing Mode and hands back its saved variables and world (SAVED_OUT); a second
    run loads the addon fresh on them, as the game does after a /reload, and checks the helmet comes
    back when Fishing Mode ends (or at login, when Fishing Mode didn't come back)."""
    check_tour.saved_out = None
    fails = check_tour(mode, "test_hat_reload.lua", "hat reload (before)", "hat_world.lua", "PHASE = 'before'")
    saved = getattr(check_tour, "saved_out", None)
    if not saved:
        return fails + ["hat reload [%s]: the first run handed back no saved variables" % mode]
    for phase in ("reload", "disconnect"):
        fails += check_tour(mode, "test_hat_reload.lua", "hat reload (%s)" % phase, "hat_world.lua",
                            saved + "\nPHASE = '%s'" % phase
                            # (A disconnect with the pole put away: Fishing Mode doesn't come back.)
                            + ("\nWORLD.inv[16] = nil WORLD.bags[0][15] = 6256" if phase == "disconnect" else ""))
    return fails


# The skill row on the fishing menu (Core.lua UpdateSkill): one row, "Fishing  300 / 300 (400)" (or
# "Fishing Maxed  300 / 300 (400)", the widest the numbers get) and its chevron (4 + 8 px) from PAD 10,
# the close X at the right (Core.lua menu.close: 14 px at -8, its button 26 px from the edge: the
# skill button stops there). Tiny text (Style.lua SIZE.tiny = 10) in the fonts check_fit uses; the
# menu is at least WIDTH 300.
def check_skill_fit():
    try:
        from PIL import ImageFont
    except ImportError:
        print("skill row [fit]: SKIP (no Pillow)")
        return []
    expressway = os.path.join(ADDONS, "DaylightUI", "Media", "fonts", "ExpresswayFree.ttf")
    win = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")
    fonts = {"latin": expressway, "ruRU": os.path.join(win, "arial.ttf"),
             "koKR": os.path.join(win, "malgun.ttf"), "zhCN": os.path.join(win, "msyh.ttc")}
    for f in fonts.values():
        if not os.path.exists(f):
            print("skill row [fit]: SKIP (no font %s)" % f)
            return []
    fails, tightest = [], (999, "")
    room = 300 - 10 - 26
    for loc in ["enUS"] + LOCALES:
        have = {} if loc == "enUS" else dict(LINE.findall(text(os.path.join(REPO, "Locales", loc + ".lua"))))
        font = ImageFont.truetype(fonts.get(loc, fonts["latin"]), 10)
        for k in ("Fishing", "Fishing Maxed"):
            word = have.get(k, k) + "  300 / 300 (400)"
            spare = room - font.getlength(word) - 4 - 8
            tightest = min(tightest, (spare, "%s %a" % (loc, word)))
            if spare < 8:
                fails.append("skill row %s: %a leaves %.0f px" % (loc, word, spare))
            # (1.14.1: "Zone 300" at the right, 8 px clear, the X's 20 px kept: Core.lua Fishing.ZoneFit.
            # Must fit while leveling ("Fishing"); at "Fishing Maxed" the code may drop it.)
            zone = font.getlength(have.get("Zone %s", "Zone %s").replace("%s", "300"))
            zspare = (300 - 10 - 20) - (10 + font.getlength(word) + 12) - 8 - zone
            if k == "Fishing":
                tightest = min(tightest, (zspare, "%s %a + Zone" % (loc, word)))
                if zspare < 0:
                    fails.append("skill row %s: %a with Zone: %.0f px too wide" % (loc, word, -zspare))
            elif zspare < 0:
                print("skill row [fit]: %s %a: Zone dropped at Maxed (%.0f px short)" % (loc, word, -zspare))
    print("skill row [fit]: %d languages, tightest %.0f px spare (%s), %d too tight" % (len(LOCALES) + 1, tightest[0], tightest[1], len(fails)))
    return fails


# Labels in the first person (UX-15): no row label, button or binding name says My, I or Your, in
# English. Read from the label fields of the options pages (Options.lua) and the binding names.
def check_words():
    import re as _re
    src = text(os.path.join(REPO, "Options.lua")) + text(os.path.join(REPO, "Core.lua")) + text(os.path.join(REPO, "Open.lua"))
    found = _re.findall(r'(?:label\s*=\s*|BINDING_NAME_[^=]*=\s*)L\["([^"]+)"\]', src)
    bad = [w for w in found if _re.search(r"\b(My|I|Your|Me)\b", w)]
    print("labels [words]: %d labels, %d in the first person%s" % (len(found), len(bad), (": " + ", ".join(bad)) if bad else ""))
    return ["label in the first person: %r" % w for w in bad]


# The Here strip (Waters.lua Draw) in the menu's bottom row, every language: "Here", three 14 px icons
# (2 px after each) and the widest share "100%" (6 px after each), or the icons and "Few Records" / "No
# Records", then the chevron (4 + 8 px), right of the widest catch count "999 Caught" and its chevron
# (Core.lua UpdateCatch: text + 16), PAD 10 at each side, 4 px between: in the menu's least WIDTH 300.
# Tiny text (10) in check_fit's fonts.
def check_here_fit():
    try:
        from PIL import ImageFont
    except ImportError:
        print("here strip [fit]: SKIP (no Pillow)")
        return []
    expressway = os.path.join(ADDONS, "DaylightUI", "Media", "fonts", "ExpresswayFree.ttf")
    win = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")
    fonts = {"latin": expressway, "ruRU": os.path.join(win, "arial.ttf"),
             "koKR": os.path.join(win, "malgun.ttf"), "zhCN": os.path.join(win, "msyh.ttc")}
    for f in fonts.values():
        if not os.path.exists(f):
            print("here strip [fit]: SKIP (no font %s)" % f)
            return []
    fails, tightest = [], (999, "")
    for loc in ["enUS"] + LOCALES:
        have = {} if loc == "enUS" else dict(LINE.findall(text(os.path.join(REPO, "Locales", loc + ".lua"))))
        font = ImageFont.truetype(fonts.get(loc, fonts["latin"]), 10)
        w = lambda k: font.getlength(have.get(k, k))
        catch = 10 + font.getlength(have.get("%d Caught", "%d Caught").replace("%d", "999")) + 16
        # (1.14.1: no "Here" word or "Few Records" in the row: Waters.lua Draw.)
        states = {"shares": 3 * (14 + 2) + 3 * (font.getlength("100%") + 6) - 6,
                  "few": 3 * (14 + 2 + 2) - 2,
                  "none": w("No Records")}
        for state, width in states.items():
            spare = 300 - 10 - (width + 12) - 4 - catch
            tightest = min(tightest, (spare, "%s %s" % (loc, state)))
            if spare < 0:
                fails.append("here strip %s (%s): %.0f px too wide" % (loc, state, -spare))
    print("here strip [fit]: %d languages, tightest %.0f px spare (%s), %d too wide" % (len(LOCALES) + 1, tightest[0], tightest[1], len(fails)))
    return fails


# The Fishing Guide's one-line texts (WatersGuide.lua), every language, in its 300 px less PAD 10 a side:
# the footer's credit (tiny 10) and the next rank's title (small 12, the widest numbers), and on the
# Caught Here line its heading (small) with the count or Few Records (tiny) at the right, 8 px apart.
# (Names of items and zones are the game's: their rows wrap to two lines.)
def check_guide_fit():
    try:
        from PIL import ImageFont
    except ImportError:
        print("fishing guide [fit]: SKIP (no Pillow)")
        return []
    expressway = os.path.join(ADDONS, "DaylightUI", "Media", "fonts", "ExpresswayFree.ttf")
    win = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")
    fonts = {"latin": expressway, "ruRU": os.path.join(win, "arial.ttf"),
             "koKR": os.path.join(win, "malgun.ttf"), "zhCN": os.path.join(win, "msyh.ttc")}
    for f in fonts.values():
        if not os.path.exists(f):
            print("fishing guide [fit]: SKIP (no font %s)" % f)
            return []
    room, fails, tightest = 300 - 20, [], (999, "")
    for loc in ["enUS"] + LOCALES:
        have = {} if loc == "enUS" else dict(LINE.findall(text(os.path.join(REPO, "Locales", loc + ".lua"))))
        tiny = ImageFont.truetype(fonts.get(loc, fonts["latin"]), 10)
        small = ImageFont.truetype(fonts.get(loc, fonts["latin"]), 12)
        t = lambda k: have.get(k, k)
        lines = [("credit", tiny.getlength(t("Data from Efficient Games, CC BY 4.0.")))]
        for k in ("Apprentice Fishing - Up to %d", "Journeyman Fishing - Up to %d", "Expert Fishing - Up to %d", "Artisan Fishing - Up to %d"):
            lines.append((k, small.getlength(t(k).replace("%d", "300"))))
        head = small.getlength(t("Caught Here")) + 8
        lines.append(("Caught Here + count", head + max(tiny.getlength(t("%d Catches").replace("%d", "9999")), tiny.getlength(t("Few Records")))))
        for what, w in lines:
            spare = room - w
            tightest = min(tightest, (spare, "%s %s" % (loc, what)))
            if spare < 0:
                fails.append("fishing guide %s: %s is %.0f px, the panel holds %d" % (loc, what, w, room))
    print("fishing guide [fit]: %d languages, tightest %.0f px spare (%s), %d too wide" % (len(LOCALES) + 1, tightest[0], tightest[1], len(fails)))
    return fails


# Data/WatersData.lua (Tools/waters/build.py): the credit line, its shape, and on the EG Link commit it
# was built from (10a5995) the numbers the design names; a rerun on the same inputs writes the same bytes.
EGLINK = os.environ.get("GLOWEY_EGLINK", r"E:\daylight\reference\eglink\repo")


def check_waters_data():
    import subprocess, tempfile
    import lupa.lua51 as l51
    path = os.path.join(REPO, "Data", "WatersData.lua")
    if not os.path.exists(path):
        return ["waters data: no Data/WatersData.lua"]
    src = text(path)
    fails = []
    if "-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.\n" not in src:
        fails.append("waters data: the credit line is not in the header")
    L = l51.LuaRuntime(unpack_returned_tuples=True)
    ns = L.eval("{}")
    L.eval("function(s, ns) local f = assert(loadstring(s)) f('DaylightFishing', ns) end")(src, ns)
    D = ns.WatersData
    zones, levels, cont = dict(D.zones), dict(D.levels), dict(D.continent)
    total = sum(z.n for z in zones.values())
    # (Provenance is a header comment only: commit, loot builds and windows, quest build.)
    prov = re.search(r"^-- Provenance: EG Link commit (\w+); loot builds ([0-9.]+) to ([0-9.]+) \((\d+) loot windows\); quests from build ([0-9.]+)\.$", src, re.M)
    commit = prov.group(1) if prov else None
    if not prov:
        fails.append("waters data: no Provenance line in the header")
    elif int(prov.group(4)) != total:
        fails.append("waters data: the header says %s windows, zones add up to %d" % (prov.group(4), total))
    elif (prov.group(2), prov.group(3)) != (D.first, D.last):
        fails.append("waters data: the header's builds differ from first/last")
    # (Only what the addon reads ships: no unread field in the table.)
    for k in ("commit", "windows", "questBuild"):
        if D[k] is not None:
            fails.append("waters data: unread field " + k)
    if any(z.src is not None for z in zones.values()):
        fails.append("waters data: unread field src in a zone")
    for m, z in zones.items():
        items = [z["items"][i] for i in range(1, len(z["items"]) + 1)]
        if any(c > z.n for _, c in ((it[1], it[2]) for it in items)):
            fails.append("waters data: %d has an item on more windows than it has" % m)
        if [it[2] for it in items] != sorted((it[2] for it in items), reverse=True):
            fails.append("waters data: %d's items not most first" % m)
    for m, b in levels.items():
        if b[2] - b[1] > 10 or b[1] > b[2]:
            fails.append("waters data: %d's band %d-%d" % (m, b[1], b[2]))
        if m not in cont:
            fails.append("waters data: %d has no continent" % m)
    for cap in (1453, 1454, 1455, 1456, 1457, 1458):
        if cap in levels:
            fails.append("waters data: capital %d has a quest band" % cap)
    if commit == "10a5995":
        want = [(len(zones) == 18, "18 zones"), (total == 1846, "1,846 windows"),
                (zones.get(1434) and zones[1434].n == 328 and zones[1434]["items"][1][1] == 6358
                 and zones[1434]["items"][1][2] == 80, "Stranglethorn Vale 328, Oily Blackmouth 80"),
                (sum(1 for z in zones.values() if z.n >= 50) == 10, "10 zones with 50+"),
                (1436 in levels and 1436 not in zones and tuple(levels[1436][i] for i in (1, 2)) == (13, 18), "Westfall: band 13-18, no catches"),
                (tuple(levels[1434][i] for i in (1, 2)) == (37, 44), "Stranglethorn Vale 37-44"),
                (1412 not in levels and 1440 not in levels, "Mulgore and Ashenvale withheld (wider than 10)"),
                (cont.get(2521) == 947 and cont.get(1434) == 1415 and cont.get(1413) == 1414, "continents")]
        for ok, what in want:
            if not ok:
                fails.append("waters data (10a5995): " + what)
    rerun = "skipped (no EG Link or game data here)"
    head = None
    if os.path.isdir(EGLINK):
        head = subprocess.run(["git", "-C", EGLINK, "rev-parse", "--short=7", "HEAD"], capture_output=True, text=True).stdout.strip()
    gd = gamedata_dir()
    built = re.search(r"game client's tables \(build ([0-9.]+)\)", src)
    if head and gd and head == commit and built and os.path.basename(gd) == built.group(1):
        out = os.path.join(tempfile.mkdtemp(), "WatersData.lua")
        r = subprocess.run([sys.executable, "-I", os.path.join(REPO, "Tools", "waters", "build.py"), "--out", out,
                            "--eglink", EGLINK, "--gamedata", gd], capture_output=True, text=True)
        if r.returncode != 0 or not os.path.exists(out):
            fails.append("waters data: the generator failed: " + (r.stderr or r.stdout)[-300:])
            rerun = "failed"
        elif io.open(out, "rb").read().replace(b"\r\n", b"\n") != io.open(path, "rb").read().replace(b"\r\n", b"\n"):
            fails.append("waters data: a rerun on the same inputs writes other bytes (edited by hand, or not deterministic)")
            rerun = "differs"
        else:
            rerun = "byte-identical"
    elif head and head != commit:
        rerun = "skipped (EG Link is at %s: run Tools/waters/build.py)" % head
    print("waters data: %d zones, %d windows, %d quest bands, commit %s, rerun %s, %d problems"
          % (len(zones), total, len(levels), commit, rerun, len(fails)))
    return fails


# test_safety.lua's start: Mastercraft's old switch still in the plugin's settings file (as in the
# owner's DaylightFishing.lua), and another plugin's welcome up (_G.DaylightGuides), which kept
# v1.13.2's first-run key box asking again every 5 s.
SAFETY_SAVED = """
DaylightFishingSettings = DaylightFishingSettings or {}
DaylightFishingSettings.values = DaylightFishingSettings.values or {}
DaylightFishingSettings.values.mastercraftFights = true
DaylightGuides = { SomeOtherPlugin = true }
"""


def main():
    fails = check_locales()
    fails += check_fit()
    fails += check_skill_fit()
    fails += check_words()
    fails += check_here_fit()
    fails += check_guide_fit()
    fails += check_waters_data()
    for mode in ("standalone", "dui"):
        fails += check_tour(mode)
        fails += check_tour(mode, "test_input.lua", "input")
        fails += check_tour(mode, "test_baits.lua", "baits")
        fails += check_tour(mode, "test_hooks.lua", "hooks")
        fails += check_tour(mode, "test_open.lua", "open")
        fails += check_tour(mode, "test_clash_open.lua", "open button overlap")
        fails += check_tour(mode, "test_baitpick.lua", "bait to use")
        fails += check_tour(mode, "test_sound.lua", "sound")
        fails += check_tour(mode, "test_hat.lua", "wear fishing hat", "hat_world.lua")
        fails += check_hat_reload(mode)
        fails += check_tour(mode, "test_skillboost.lua", "skill boost", "hat_world.lua")
        fails += check_tour(mode, "test_baitmenu.lua", "bait pick", "hat_world.lua")
        fails += check_tour(mode, "test_reapply.lua", "auto reapply", "hat_world.lua")
        fails += check_tour(mode, "test_food.lua", "food", "hat_world.lua")
        fails += check_tour(mode, "test_keys.lua", "key rows")
        fails += check_tour(mode, "test_macro.lua", "make a macro")
        fails += check_tour(mode, "test_correct_noskill.lua", "no fishing learned", "hat_world.lua")
        fails += check_tour(mode, "test_safety.lua", "safety", "hat_world.lua", SAFETY_SAVED)
        fails += check_tour(mode, "test_correct_npc.lua", "game windows while faded", "hat_world.lua")
        fails += check_tour(mode, "test_options.lua", "options and menu", "hat_world.lua")
        fails += check_tour(mode, "test_waters_log.lua", "catch log", "hat_world.lua")
        fails += check_tour(mode, "test_waters.lua", "fishing guide", "hat_world.lua")
        fails += check_tour(mode, "test_tour_settings.lua", "tour under other settings", "hat_world.lua")
        fails += check_tour(mode, "test_tour_sample.lua", "tour with nothing", "hat_world.lua")
    fails += check_real_dui()
    for f in fails:
        print("FAIL", f)
    print("ALL GREEN" if not fails else "%d FAILED" % len(fails))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
