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
5. Game hooks (test_hooks.lua), standalone and on the fake Daylight UI: no hooksecurefunc on the
   game's functions or tables; a popup, a bag, all bags, a chat box opening or closing, and a cast
   broken by a jump each wake the fade watcher while Fishing Mode is on (heard on the game's
   EventRegistry / PopupEventManager, as the client announces them).
Exit code 0: all green.
"""
import io, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", ".."))
HARNESS = os.environ.get("GLOWEY_HARNESS", r"E:\daylight\standalone-harness")
LOCALES = ["deDE", "esES", "frFR", "koKR", "ruRU", "zhCN"]
OWN = ["FishingGuide.lua", "Core.lua", "Clashes.lua"]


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


def check_tour(mode, test="test_whatsnew.lua", label="tour"):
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
    report = str(comp(text(os.path.join(HERE, "test_whatsnew_dui.lua")), "@test_whatsnew_dui.lua")())
    lines = report.splitlines()
    summary = next((x for x in lines if re.match(r"^(PASS|FAIL): ", x)), "FAIL: no summary")
    other = next((x for x in lines if x.startswith("other errors: ")), "other errors: ?")
    print("tour [real Daylight UI]: %s, %s" % (summary, other))
    if summary.startswith("PASS") and other == "other errors: 0":
        return []
    return ["real Daylight UI: " + report]


def main():
    fails = check_locales()
    for mode in ("standalone", "dui"):
        fails += check_tour(mode)
        fails += check_tour(mode, "test_input.lua", "input")
        fails += check_tour(mode, "test_baits.lua", "baits")
        fails += check_tour(mode, "test_hooks.lua", "hooks")
    fails += check_real_dui()
    for f in fails:
        print("FAIL", f)
    print("ALL GREEN" if not fails else "%d FAILED" % len(fails))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
