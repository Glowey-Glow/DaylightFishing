# Glowey's Fishing

A plugin for Daylight UI on WoW: Forever that sets you up for fishing with one click: Fishing Mode.

## Requirements

- Nothing. Daylight UI is optional: without it Host.lua (GloweyLib) stands in for it, and the settings are in /glowey.

## Installing

Install it from CurseForge (or WowUp), or unzip it into `World of Warcraft\_forever_\Interface\AddOns`. Make sure it's ticked in the AddOns list on the character screen, then log in or `/reload`.

## How to use it

**Turn on Fishing Mode** in any of these ways:

- click the **Fishing Mode** data text on your Daylight UI data bars;
- type `/fish`;
- use the **Fishing Mode** macro (make it with **Make a Fishing Mode Macro** in the settings and drag it to an action bar);
- just put on a fishing pole: Fishing Mode turns on by itself, and turns off when you take the pole off.

**While it's on:**

- your best fishing pole goes on, and the sound is set up for fishing (effects up, music and ambience down);
- a fishing menu appears under your character with your bait (click to put it on), the bait timer and the cast button;
- one key casts, and hooks the fish once the bobber is out;
- the rest of the UI fades away while you stand and fish, keeping the menu, minimap, chat and bags;
- a counter keeps your catches for the session (hover it for the totals, click it for the list).

Everything goes back as it was when Fishing Mode ends.

**Fishing skill:** the bar at the top of the menu shows your skill against your rank's cap. Click it to see where to learn your next rank; click a place there for a waypoint.

## Settings

Open the Daylight UI options and go to **Plugins → Fishing**.

## Updates

What's new in each version is in [CHANGELOG.md](CHANGELOG.md).

## License

Copyright (c) 2026 Glowey. All rights reserved. Free to download and play with; see [LICENSE](LICENSE). The bundled libraries keep their own licenses (Libs/THIRD_PARTY_NOTICES.txt).

The Fishing Guide's catches and quest levels (Data/WatersData.lua): Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). That file is under CC BY 4.0; Tools/waters/build.py writes it.

## Development

The shared code (Host.lua, Hub.lua, Update.lua, ErrorTag.lua, Guide.lua) is GloweyLib, in its own repository (`E:\daylight\GloweyLib`). The packager puts it in the zip at `Libs/GloweyLib` (`.pkgmeta` externals, a pinned tag); for local work `Libs\GloweyLib` is a junction to that folder (`New-Item -ItemType Junction -Path Libs\GloweyLib -Target E:\daylight\GloweyLib`). Edit it there, never here, and follow its MINOR rule (its README).
