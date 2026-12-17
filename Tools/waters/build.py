"""Writes Data/WatersData.lua, the Fishing Guide's data (never edit the output by hand: run this).

    py -3 -I Tools/waters/build.py [--eglink DIR] [--gamedata DIR] [--out FILE] [--allow-drop]

Sources (each read as data, nothing of them run):
- EG Link (github.com/JIVESCORP/eg-link-output-wowf, --eglink, default E:/daylight/reference/eglink/repo):
  "Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0." (data/index.json's
  own attribution). Players' recorded loot windows: every build's loot.json, the sources
  "fishing:<uiMap>" and "fishing:<uiMap>|group" (a fishing loot while in a group) added up per zone;
  "|luremaster" keys skipped. n = loot windows; an item's count = windows holding it (its "drops");
  src = the most players' files in any one build (a floor: never "n players"); w = the waypoint:
  of the zone's recorded fishing positions (rounded to 0.1 of the map), the one with the most others
  within 3 map units (ties: the lowest x, then y). And the newest build's quests.enUS.json: each
  quest's own "level" and its "zoneAreaId".
- The game client's own tables (--gamedata, default the newest export under E:/daylight/gamedata, its
  dbfilesclient folder): UiMap (zone maps, Type 3, and their parents), UiMapAssignment (a map's areas)
  and AreaTable (Flags[0] bit 0x100: set on exactly the six capitals). Facts from the game; only the
  numbers derived from them ship.

Quest bands ("Quests Level a-b"): for each zone map that is not a capital, the quests filed under its
areas (zoneAreaId), test quests (title or description holding "TEST" or "(123)", or id 1) and quests
of level 0 or less left out; a = the level at position n//4 of the sorted levels, b = at 3n//4 (the
middle half). Bands wider than 10 levels are withheld (no band, never in For Level). continent: the
map's continent (Type 2) above it, else its parent (Zephras Isle hangs from Azeroth).

Deterministic: the same inputs write the same bytes. A run that would ship fewer loot windows than
the file it replaces stops, unless --allow-drop."""
import argparse, collections, csv, glob, io, json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", ".."))
CREDIT = "Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0."
CAPITAL_FLAG = 0x100
MAX_WIDTH = 10
NEAR = 3.0


def bkey(b):
    return [int(x) for x in b.split(".")]


def newest_gamedata():
    root = r"E:\daylight\gamedata"
    builds = [d for d in os.listdir(root) if re.match(r"^\d+\.\d+\.\d+\.\d+$", d)
              and os.path.exists(os.path.join(root, d, "dbfilesclient", "uimap.csv"))]
    return os.path.join(root, max(builds, key=bkey))


def read_csv(folder, name):
    return list(csv.DictReader(io.open(os.path.join(folder, "dbfilesclient", name), encoding="utf-8")))


def loot(eg):
    win, src = collections.Counter(), collections.Counter()
    drops = collections.defaultdict(collections.Counter)
    spots = collections.defaultdict(set)
    builds = set()
    for f in sorted(glob.glob(os.path.join(eg, "data", "wowf", "*", "loot.json")), key=lambda p: bkey(os.path.basename(os.path.dirname(p)))):
        b = os.path.basename(os.path.dirname(f))
        sources = json.load(io.open(f, encoding="utf-8")).get("sources", {})
        for k in sorted(sources):
            if not k.startswith("fishing:"):
                continue
            parts = k.split("|")
            if any(p.startswith("luremaster") for p in parts[1:]):
                continue
            v = sources[k]
            m = int(parts[0].split(":")[1])
            w = v.get("windows", 0)
            if not w:
                continue
            builds.add(b)
            win[m] += w
            src[m] = max(src[m], v.get("sources", 0))
            for i, it in v.get("items", {}).items():
                drops[m][int(i)] += it.get("drops", 0)
            for p in v.get("positions", []):
                if p.get("uiMap") == m:
                    spots[m].add((round(p["mapX"] * 100, 1), round(p["mapY"] * 100, 1)))
    return win, src, drops, spots, sorted(builds, key=bkey)


def waypoint(points):
    pts = sorted(points)
    if not pts:
        return None
    best, score = None, -1
    for x, y in pts:
        n = sum(1 for a, b in pts if (a - x) ** 2 + (b - y) ** 2 <= NEAR * NEAR)
        if n > score:
            best, score = (x, y), n
    return best


def bands(eg, gd, report):
    maps = {int(r["ID"]): (r["Name_lang"], int(r["Type"]), int(r["ParentUiMapID"])) for r in read_csv(gd, "uimap.csv")}
    areas = collections.defaultdict(set)
    for r in read_csv(gd, "uimapassignment.csv"):
        a = int(r["AreaID"])
        if a:
            areas[int(r["UiMapID"])].add(a)
    flags = {int(r["ID"]): int(r["Flags[0]"]) for r in read_csv(gd, "areatable.csv")}
    qbuilds = sorted((os.path.basename(os.path.dirname(p)) for p in glob.glob(os.path.join(eg, "data", "wowf", "*", "quests.enUS.json"))), key=bkey)
    qb = qbuilds[-1]
    quests = json.load(io.open(os.path.join(eg, "data", "wowf", qb, "quests.enUS.json"), encoding="utf-8"))["quests"]
    test = re.compile(r"\bTEST\b|\(123\)")
    by_area = collections.defaultdict(list)
    dropped = scaled = 0
    for k in sorted(quests, key=lambda s: int(s)):
        v = quests[k]
        if not v.get("zoneAreaId"):
            continue
        if k == "1" or test.search(v.get("title", "")) or test.search(v.get("description", "")):
            dropped += 1
            continue
        if v.get("level", 0) <= 0:
            scaled += 1
            continue
        by_area[v["zoneAreaId"]].append(v["level"])

    def continent(m):
        seen, cur = 0, m
        while cur in maps and seen < 12:
            if maps[cur][1] == 2:
                return cur
            cur = maps[cur][2]
            seen += 1
        return maps[m][2] if m in maps else None

    out, capitals, wide = {}, [], []
    for m in sorted(maps):
        name, kind, _ = maps[m]
        if kind != 3:
            continue
        if any(flags.get(a, 0) & CAPITAL_FLAG for a in areas.get(m, ())):
            capitals.append(m)
            continue
        levels = sorted(x for a in areas.get(m, ()) for x in by_area.get(a, []))
        if not levels:
            continue
        n = len(levels)
        lo, hi = levels[n // 4], levels[3 * n // 4]
        if hi - lo > MAX_WIDTH:
            wide.append(m)
            continue
        out[m] = (lo, hi, n)
    report.append("quests %s: test quests left out %d, level <= 0 left out %d; capitals %s; bands wider than %d withheld %s"
                  % (qb, dropped, scaled, capitals, MAX_WIDTH, wide))
    return out, qb, continent, capitals


def old_windows(path):
    if not os.path.exists(path):
        return 0
    m = re.search(r"windows = (\d+)", io.open(path, encoding="utf-8").read())
    return int(m.group(1)) if m else 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--eglink", default=r"E:\daylight\reference\eglink\repo")
    ap.add_argument("--gamedata", default=None)
    ap.add_argument("--out", default=os.path.join(REPO, "Data", "WatersData.lua"))
    ap.add_argument("--allow-drop", action="store_true")
    a = ap.parse_args()
    gd = a.gamedata or newest_gamedata()
    index = json.load(io.open(os.path.join(a.eglink, "data", "index.json"), encoding="utf-8"))
    if index.get("attribution") != CREDIT or index.get("license") != "CC BY 4.0":
        sys.exit("EG Link's license or credit line changed: read data/index.json before shipping it")
    commit = subprocess.run(["git", "-C", a.eglink, "rev-parse", "--short=7", "HEAD"], capture_output=True, text=True).stdout.strip()
    report = []
    win, src, drops, spots, builds = loot(a.eglink)
    levels, qb, continent, capitals = bands(a.eglink, gd, report)
    total = sum(win.values())
    was = old_windows(a.out)
    if total < was and not a.allow_drop:
        sys.exit("fewer loot windows than the file shipped (%d < %d): rerun with --allow-drop if that is right" % (total, was))
    zones = sorted(set(win) | set(levels))
    L = ["-- Generated by Tools/waters/build.py from EG Link git %s and the game client's tables (build %s). Do not edit."
         % (commit, os.path.basename(gd)),
         "-- " + CREDIT,
         "-- https://creativecommons.org/licenses/by/4.0/ (this file only; the addon is All Rights Reserved)",
         "-- Changes: fishing:<uiMap> and fishing:<uiMap>|group loot windows added up per zone; the waypoint is the",
         "-- recorded fishing position (to 0.1) with the most others within 3 map units; quest levels P25-P75 per",
         "-- zone from quests.enUS.json joined to the client's UiMap, UiMapAssignment and AreaTable (capitals and",
         "-- bands wider than 10 levels left out).",
         "local _, ns = ...",
         'ns.WatersData = { v = 1, commit = "%s", first = "%s", last = "%s", questBuild = "%s", windows = %d,'
         % (commit, builds[0], builds[-1], qb, total),
         '\tcredit = "%s",' % CREDIT,
         "\tzones = {"]
    for m in sorted(win, key=lambda z: (-win[z], z)):
        items = ",".join("{%d,%d}" % (i, c) for i, c in sorted(drops[m].items(), key=lambda t: (-t[1], t[0])))
        w = waypoint(spots[m])
        L.append("\t\t[%d] = { n = %d, src = %d, items = {%s}%s }," % (m, win[m], src[m], items,
                                                                    (", w = {%g,%g}" % w) if w else ""))
    L.append("\t},")
    L.append("\t-- uiMap -> { quest level P25, P75, quests counted }")
    L.append("\tlevels = {")
    for m in sorted(levels):
        L.append("\t\t[%d] = {%d,%d,%d}," % ((m,) + levels[m]))
    L.append("\t},")
    L.append("\t-- uiMap -> its continent's map (else its parent map)")
    L.append("\tcontinent = {")
    for m in zones:
        c = continent(m)
        if c:
            L.append("\t\t[%d] = %d," % (m, c))
    L.append("\t},")
    L.append("}")
    os.makedirs(os.path.dirname(a.out), exist_ok=True)
    io.open(a.out, "w", encoding="utf-8", newline="\n").write("\n".join(L) + "\n")
    for line in report:
        print(line)
    print("zones with catches %d, loot windows %d, builds %s-%s, zones with 50+ %d, quest bands %d, bytes %d"
          % (len(win), total, builds[0], builds[-1], sum(1 for z in win if win[z] >= 50), len(levels), os.path.getsize(a.out)))


if __name__ == "__main__":
    main()
