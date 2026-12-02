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
"""


def check_tour(mode):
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
    fails, report = comp(text(os.path.join(HERE, "test_whatsnew.lua")), "@test_whatsnew.lua")()
    fails = list(fails.values())
    errs = list(g.ERRORS.values())
    for e in errs:
        fails.append("Lua error: " + str(e).split("\n")[0][:300])
    print("tour [%s]: %s" % (mode, "; ".join(report.values())))
    print("tour [%s]: %d problems (%d Lua errors, %d while loading)" % (mode, len(fails), len(errs), loaded))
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
    fails += check_real_dui()
    for f in fails:
        print("FAIL", f)
    print("ALL GREEN" if not fails else "%d FAILED" % len(fails))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
