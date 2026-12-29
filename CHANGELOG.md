# Glowey's Fishing

## 1.15.0
- Tour: what the character doesn't have yet (the Fishing skill, bait, food, catches, weapons to swap back) shows as a sample, marked on the menu, so every card has something to show. Samples can't be used and are never saved.
- Tour: each card shows the menu, the Fishing Guide or the settings it talks about, whatever the settings, and puts everything back afterward.
- Tour: after it, the options open again on the page they were on (shared code: GloweyLib 1.7.3).
- Fixed: the fishing menu no longer stays up after a fight ends the tour.
- Fixed: showing the menu no longer saves an empty catch session; one starts with its first catch.

## 1.14.2
- Settings on Daylight UI 3.0.1 and later: all of Fishing's pages show again in its own Plugins entry, Glowey's Fishing, also with other Glowey's addons installed (shared code: GloweyLib 1.7.0).
- Tour: the Settings step names that entry (Plugins > Glowey's Fishing), read from Daylight UI's options as the step is drawn.
- Mastercraft notice: now says only "Mastercraft will not be supported."
- Newer Version Alert: new message format; releases before this one no longer exchange version news with it.
- License: Glowey's Fishing is a standalone addon that integrates with Daylight UI when installed (it no longer says Daylight UI is needed); current name, American spelling.
- Fishing Guide: Classic data from Glowey's Recipes is tried again when its first load fails without a reason.
- Overlaps With Other Addons: the Open Catches key is checked too, and listed when another addon takes it over.
- Welcome, tours and What's New: they wait while Daylight UI's question box is up. Start Tour or Retake Tour, pressed in a fight or while another guide or that box is up, now starts the tour afterward, for ten minutes at most, and a chat line says it waits. Before, a tour asked for in a fight never came.
- Settings without Daylight UI: Open Settings on Fishing's page in the game's options no longer gives "action blocked" in a fight (shared code: GloweyLib 1.7.2).

## 1.14.1
- Fishing menu: the bottom row has room of its own below the Cast and Weapon Swap labels, and the catches-here icons stand alone (the words Here and Few Records moved to their hover).
- Fishing menu: with Classic Zone Skill on, the top row shows the zone's skill (Zone 75) in the gathering colors against Fishing with its bonus: red under it, then orange, yellow at +25, green at +50, gray at +100. Hovering the skill row says the same.
- Fishing Guide: the Classic Data line's number takes the same color.

## 1.14.0
- Updates: the switch is now named Newer Version Alert, and once turned off it can be turned on again (it stayed off before).
- Welcome, tours and What's New: shown once what was in the way closes (a fight, Daylight UI's setup guide, another plugin's guide), with no check on a timer (shared code: GloweyLib 1.6.0).
- Welcome: one line with the fishing key and how to start; the list of what Fishing Mode changes is left out. The tour runs only from Start Tour or Retake Tour, one step per part of the menu.
- Fishing Mode: no longer starts on a character without Fishing (a pole put on, /fish or the key); the chat says Learn Fishing first. After a /reload it waits for the skill to load before starting again.
- Fishing Mode: dying outside a fight (a fall, drowning) ends it; the UI comes back, and the weapons go back on once the character is alive again (the game refuses gear changes while dead).
- First start: the fishing key box no longer opens by itself; Space is the key until changed in the options.
- Start text: the options page, the welcome and the tour say /fish or equip a pole (the data text needs a display addon without Daylight UI).
- Skill: read through the game's documented skill call when the profession list has no Fishing line.
- Fade the UI: the world map, the game menu, the character window and vendors, trainers, bankers, mailboxes and flight masters now show while the UI is faded; the UI comes back while one is open and fades again once it closes.
- Logout: the sound, soft interact and auto loot settings go back as the game logs out in Fishing Mode (also for another account or a profile swap), and are set again at the next login.
- Weapons: a fight that starts while the fishing pole is still going on puts the weapons back on once it ends, even when the pole landed during the fight.
- Options: two pages. Fishing holds the basics and the four keys (Cast and Hook, Apply Bait, Open Catches, Start or Stop Fishing, each set in the same key box); More holds the rest. No setting changed or reset.
- Names: Equip Fishing Pole, Re-Equip Weapons, Turn On with a Pole Equipped, Fade the UI, Open Catches (one name for the clam and chest opener), Caught, Fishing Maxed.
- Bait and food picks: Reapply When It Runs Out and Eat When Well Fed Ends are switches in the picks (right-click a bait or the Food button); shift-right-click no longer turns them on or off.
- Menu: one top row ("Fishing 135 / 150 ›" and the close button); the bait's time counts down under the bait on; the cast button names its key ("Space · Cast").
- Hook Without Clicking the Bobber off: the fishing key is left alone while the line is out; click the bobber to hook.
- Catch Log: new Log Catches switch (on by default, More > Catch Log). In Fishing Mode it counts casts, catches, fish that got away and the items caught, per zone and Fishing skill band, for all characters on the account. Counts and item numbers only: no names. Clear Log deletes them.
- Here: the menu's bottom row shows what is caught in the zone, the three most caught items with their share of the catches (from 50 recorded catches; fewer: Few Records). Hover an item for its count. From players' recorded catches (Data from Efficient Games, CC BY 4.0), or the Catch Log once it holds more for the zone.
- Fishing Guide: click Here to open it, left of the menu. The zone and its quest levels (the middle half of the zone's quest levels), the skill and level; each catch's share, with the rare ones as icons; the Catch Log's catches and getaways at the current skill from 20 casts; zones on the same continent whose quest levels fit the character (click: waypoint); the next rank (click: where to go); the data credit.
- Fishing Guide: Pools (Classic Data) lists the zone's fishing pools and what they give in Classic, when Glowey's Recipes' gathering data is installed (read from it, nothing copied).
- Classic Zone Skill: new switch (off by default, More > Fishing Guide) adds the zone's skill from Classic data to the Fishing Guide; the tour shows where it is.
- Controller: Fishing Guide Always On (More > For Controller Only), like the catch list and the trainer box; the cursor starts on the first zone.

## 1.13.2
- Updates: new Wait for Two Players switch (off by default). On, the newer-version notice waits until two different players have the newer version, so one player's test build never sets it off.
- Daylight UI 3.0: the Home page's search finds Fishing's settings again while Glowey's plugins share the "Glowey's" entry, and picking one opens its page (shared code: GloweyLib Hub MINOR 5).
- Next rank: Journeyman Fishing asks character level 10, as the trainers' windows show. Below it, the skill's tooltip and the trainer box say Needs level 10 instead of Ready to learn.
- Daylight UI 3.0: the Fishing Mode data text hint and the Fishing Water switch name Daylight UI's new options pages (Minimap and info, Automations › Scenes).

## 1.13.1
- Tours: between two steps the dimmed screen no longer blocks clicks; a step that hits an error ends the tour instead of leaving the screen dimmed (shared code: GloweyLib v1.4.0).

## 1.13.0
- Open Catches and Clams (new, Fishing > Fishing Menu, on by default): a fished clam, chest or trunk with loot in the bags puts an Open button right of the cast button; one press opens one. Nothing opens by itself; locked boxes are left out. In a fight the button keeps what it had and follows the bags once the fight ends.
- Open Button Outside Fishing Mode (new, off by default): the same button in a small window of its own while Fishing Mode is off. Move the Menu moves it too.
- Keys: new Open Catch key; works with Fishing Mode off, and with nothing to open the chat says so. Put Best Bait On is now Apply Bait in every language; keys already bound keep working.
- Key rows: Open Catch and Apply Bait have rows in Fishing > Fishing Menu. Each shows its key or Not Set; a click opens the key box (out of a fight; Shift, Alt and Ctrl combos work), Clear removes it, and a key taken from another action is named in chat. Same keys as Key Bindings > AddOns. Open Catch is grayed while Open Catches and Clams is off.
- Bait to Use (new, Fishing > Fishing Menu): Best (Auto) as before, or one bait by name. A bait the Fishing skill is too low for is gray, and the hover says the skill it needs. The key and the menu's marked bait use the pick while it's in the bags and the skill allows it, else the best; the marked bait's tooltip says why.
- Fishing menu: right-click a bait to pick the bait to use from its icons (Best (Auto) first); the hover shows the bonus and minutes, dimmed ones say why.
- Wide-Brimmed Fishing Hat: counts as a bait while worn (+25, 10 min, free) in the menu, Apply Bait and Bait to Use. Best (Auto) takes it over Shiny Bauble and "Secret" Bait. A hat in the bags is never used; picked but not worn, Apply Bait uses the best and its tooltip says so.
- Wear Fishing Hat (new, Fishing > Fishing Mode, on by default): with Fishing learned, Fishing Mode puts a fishing hat from the bags on and the replaced head item back on after, also after a /reload, a disconnect or a fight. A head item swapped in by hand stays. The Lucky or Worn Fishing Hat goes on first; the Wide-Brimmed one only when neither can. Turned on or off during Fishing Mode, it acts at once (after a fight, if one is on).
- Auto Reapply (new, Fishing > Fishing Menu, off by default; or shift-right-click the selected bait): with the lure gone, the next cast press puts the bait back on. The selected bait wears Daylight UI's comet while it's on.
- Food button (new): first in the fishing menu's row, for the six foods whose Well Fed gives Fishing (+3 to +18 for 15 min). Click eats; right-click picks the food from its icons; with no fishing food in the bags it stays, dimmed.
- Food to Use (new, Fishing > Fishing Menu): Best (Auto) or one food by name; a food the level is too low for is gray.
- Auto Eat (new, Fishing > Fishing Menu, off by default; or shift-right-click the Food button): with Well Fed gone, the next cast press eats; while eating, the press waits so the meal isn't broken. With Auto Reapply on too: the lure first, then the food. The Food button wears the comet while it's on.
- Fishing menu: a thin bar under the selected bait and under the Food button drains as the lure and Well Fed run out.
- Fishing menu: the skill row shows the skill with every bonus on (gear, lure, Well Fed) in the accent color, "60 / 150 (160)"; its tooltip says where the bonus comes from.
- Sound While Fishing: Effects, Music and Ambience each have their own switch (Set Effects, Set Music, Set Ambience; off uses the game's settings) and a volume slider in 1% steps.
- What's New lists these changes after the update.
- Needs Daylight UI API 1.9 (the comet of Auto Reapply and Auto Eat); without Daylight UI nothing changes.

## 1.12.1
- Baits as the game has them: Camper's Lure (+60) and "Secret" Bait (+25) show in the menu. Put Best Bait On and the marked bait skip a bait the Fishing skill is still too low for (the Aquadynamic Fish Attractor needs 100), so the key no longer tries one the game refuses.
- The bait time on the menu reads the game's current call, so it shows on every game setup (it used a retired call that some setups don't have).
- The "Fishing Mode" macro counts 30 character macro slots, as the game has (was 18).
- Fishing Mode turns off Daylight UI's right-click fishing while it runs, and puts it back as it ends: the two no longer take the same presses.
- Set Fishing Key: a fight starting with the key box open closes it, so movement, action bars and every other key work in the fight (the box kept every key and controller button until Escape). Chat says the key can't be set in a fight; set it again after.
- Under the hood: popups, bags and the chat box are heard from the game's own announcements instead of hooks on its functions. A jump that breaks the line still wakes the fade; a jump in place with no line out no longer brings the faded UI back (with Stay Faded While Moving off); moving does.

## 1.12.0
- New key bindings (Key Bindings > AddOns > Glowey's Fishing): Turn Fishing Mode On or Off, and Put Best Bait On (puts the best bait in your bags on the pole; a controller button works too). The bait it uses wears the bound key in its corner and a blue ring. Pressed with Fishing Mode off, no bait, or in a fight, it says why in chat. Set Fishing Key warns when the toggle uses the same key.
- Settings: button words show the state (Turn On / Turn Off, Make, the fishing key's name, Clear); Move the Menu (Unlock / Lock) replaces "/dui unlock" in the text (wrong without Daylight UI), and the menu shows while unlocked so it can be dragged; Catch Popup is now Show Each Catch, under Fishing Menu; Soft Interact is now Hook Without Clicking the Bobber; the controller sentence is said once, on the For Controller Only card.
- One name for each thing: the data text is "Fishing Mode" everywhere; the catch is "This Session's Catch" everywhere (was "Catch This Session" and "Fish Caught"); the menu's count reads "3 catches" (was "Caught 3").
- The data text's tooltip says each thing once: Status | On (green) or Off, Fishing Key | Space, Bait on the Pole | 9:41, and "This Session's Catch" with Catches | 3; no second "Fishing Mode" title under Daylight UI's own. The menu count's tooltip no longer repeats the count.
- A small chevron after "Fishing Skill" and after the catch count: both open something (the trainer box, the catch list). The skill bar's tooltip says Buy, Do the quest, Get it at, Use it at, Train it at.
- The bait time on the menu reads "Bait: 10 min", drawn once a minute instead of every frame; the last minute is in the warning color.
- Chat: the Forever Fishing line shows only when both addons use the same key, and names it; "Not in a fight." is now "Fishing Mode can't start in a fight."
- Shorter text everywhere (chat lines, tooltips, options, the key box, the welcome, the tour): facts only, setting and button names in the game's gold. Descriptions that only restated their label are gone.
- Overlaps With Other Addons reads shorter: each row ends with one step naming its buttons, in gold. A newer version of Glowey's addons is one chat line for all of them.
- What's New: after the update, Start Tour shows the two key bindings, the marked bait (with Put Best Bait On bound), the chevrons, the settings buttons, and Move the Menu with Show Each Catch. The menu shows for the tour and goes after. Every tour step's key point sits in a band under its text; the tour's settings step names the path as it is ("Plugins > Glowey's > Fishing" when Glowey's plugins are folded, "Plugins > Fishing" alone, /glowey without Daylight UI).

## 1.11.0
- Hide Daylight UI's Fishing Water: while Fishing Mode runs, Daylight UI's own Fishing water switch (Quality of Life) is turned off for the while through its plugin API and put back as Fishing Mode ends (also at logout, or if you flip it yourself meanwhile), instead of the water being made see-through. The splash on a catch goes with it.
- Needs Daylight UI with API 1.7 or later when Daylight UI is installed; with an older one Fishing stays off with one line in chat. Without Daylight UI nothing changes.
- Under the hood: Daylight UI's AFK screen is heard through its AfkScreenShown / AfkScreenHidden events, and its chat, bag and bank windows are found by their API names, instead of by hooking or naming its frames. As the AFK screen glides away, the faded UI comes back once it's gone (not left faded until you move).
- New: Overlaps With Other Addons. At login Glowey's addons look for your other addons that do the same job as one of theirs (for Fishing: Forever Fishing, and whether its fishing key is the same key as yours), that claim the same slash command (/fish, /fishing), or that move or hide the fishing menu or its catch list. One window lists them for every Glowey's addon you have, with "Glowey's Fishing Settings" and Ignore (Forever Fishing has no switch Glowey's Fishing can use, so both keep running: give them different keys). A note says so once at login, only when something new turns up since you last logged in; nothing is changed until you pick, and every pick can be changed back there. Open the window with /glowey overlaps (with Daylight UI also /dui overlaps), the Overlaps Window button on Fishing's options page, or the button on each plugin's row under Glowey's in Daylight UI's options. The fishing menu and catch list are watched from the moment they're first made (they're made when Fishing Mode first starts).

## 1.10.2
- No "Interface action failed because of an AddOn" when the catch list or trainer box changes during a fight: what they tell the game's controller cursor waits until the fight is over.
- The Glowey's plugins settings window (without Daylight UI): its scroll bar can be dragged, or its track clicked; the mouse wheel still scrolls it.
- Mastercraft is no longer supported (it was deemed predatory); if it's installed you'll be told once per login to remove it. What Fishing still kept of Mastercraft's settings is deleted.
- AddOns list: Glowey's Fishing sits under one "Glowey's Addons" heading with the rest of Glowey's addons.
- Tour: the One Key step no longer stumbles when the game keeps your cast's name from addons in a fight.

## 1.10.1
- Translations: every text is now in all six languages (German, Spanish, French, Korean, Russian and Chinese), the Glowey's plugins window included.

## 1.10.0
- With another of Glowey's plugins on, Fishing's pages sit under one "Glowey's" entry on Daylight UI's options rail, each plugin a page there.

## 1.9.4
- The welcome no longer keeps asking every 5 seconds for the whole session while Daylight UI is busy: it gives up after ten minutes and asks at the next login.

## 1.9.3
- Settings dropdowns no longer catch the click outside them: a click on a data text, an addon drawer or anything else closes the menu and reaches what you clicked the first time.
- After Escape closes a tour card, the card no longer keeps your keys to itself (it could stop movement keys in a later fight).
- BugSack reports now end with this addon's name and version on its own errors, so a report says which version it came from.

## 1.9.2
- No more checking every frame while you fish. The quiet screen's fade now runs only while it fades out or back in (or while you fall), and wakes on moving, the still delay, AFK, chat, a jump or a window opening. The fishing menu runs every frame only while your line is out (the cast bar), once a second while bait is on, and not at all otherwise.
- The combat notice no longer keeps running after it has faded, and the first-time key question stops asking after ten minutes of you being busy (it asks at the next login instead).

## 1.9.1
- Lighter while you fish: each catch no longer redraws the menu, the catch list and the popup's frame when nothing they show changed, the quiet screen's watcher stops when Fade the UI While Fishing and Hide Daylight UI's Fishing Water are both off and checks what to keep visible once a second (at once when a bag, popup or the loot window opens), and the line's events are only listened to while Fishing Mode is on.
- Fishing Mode only changes (and later puts back) the sound, Soft Interact and Auto Loot settings that aren't already as it wants them.

## 1.9.0
- Follows Daylight UI's language, look and scale when it's installed: the menu, its lists, the key box and the tooltips take its colors and repaint when you change its look, and the menu's size goes with Daylight UI's own scale. Without it, its own Language choice and the look picked in /glowey.
- Without Daylight UI: dropdown menus fit their words. Each menu is as wide as its longest choice, its rows are as tall as the font, and in Blizzard Style it keeps the game's own margins (8 at the sides and top, 15 at the foot), so the last choice no longer runs past the bottom edge. Menus are solid, so the setting underneath no longer shows through.
- Without Daylight UI: a dropdown on a settings page is wide enough for its longest choice.
- Without Daylight UI: sliders on the settings pages can be dragged and clicked again. They were made without taking the mouse, so none of them moved.
- Without Daylight UI: a slider can be dragged all the way. The page was drawn again on every step, which let go of the slider under the mouse; it now waits until the slider is let go.
- Blizzard Style: bars are the profession window's own (its skill bar's border and fill, 14 high), such as the Chance of Skill Up bar.
- What's New lists this release.
- Blizzard Style: scroll bars are the game's own (its minimal scroll bar, with arrows at both ends): drag the thumb, click the track or the arrows, as in the game's windows.
- Works without Daylight UI. Daylight UI is no longer required: with it installed nothing changes, and without it the plugin runs on its own. Its settings are then in a Glowey's Plugins window (/glowey, or the game's Options > AddOns), shared by every Glowey plugin you have, with a General page for the accent color, window opacity and moving frames. Frames move with /glowey unlock (drag; right-click puts one back), and /glowey <command> stands in for /dui <command>.
- Your settings are kept either way: they are now also saved in the plugin's own saved variable, so taking Daylight UI out keeps them, and settings made without it are taken into Daylight UI when it comes back.
- Without Daylight UI: a Look choice on the General page of /glowey for every Glowey window: Glowey's own, Blizzard Style (Blizzard's own window frames from this client: the metal frame with its title bar and red close button, dialog borders, tooltip boxes, red buttons, edit boxes, check boxes, sliders, tabs and gold text), or Polestar's when Polestar is loaded. With Polestar, Polestar itself paints the windows in the look you picked in its settings, and they change when you change it there. And a minimap button: click it for the settings, right-click to move frames, drag it round the map. It also appears in the game's addon menu, and Minimap Icon on the General page hides it.
- Blizzard Style fits its borders to each window: a small box (Essentials' combat timer, the tabs) gets the tooltip's thin border instead of the dialog's, which overlapped itself there, and the border sits round the outside of a window so it never covers what's inside.
- Without Daylight UI: Fishing Mode, the menu, the key, the sound and the quiet screen all work as before, and the quiet screen fades the game's own UI. Turn it on with /fish, the macro, or any data broker display. Hide Daylight UI's Fishing Water and Daylight UI's opacity switches are left out without it.
- Controller navigation of the plugin's windows comes from Daylight UI's controller support, so it needs Daylight UI.

## 1.8.3
- A command of its own, with no "/dui" in front: /fish (or /fishing) turns Fishing Mode on or off. /dui fish still works.
- Fixed: the game stopped giving realm names on 2026-11-20, and Glowey's Fishing kept each character's Fishing Mode state under its name and realm. A character that logged out in Fishing Mode before that day now gets its weapons back and its settings restored as it should at its next login. The state is now kept by character, so a change like this can't unhook it again.
- Checked against Daylight UI 2.1.2. Nothing else to change.

## 1.8.2
- Fixed with Daylight UI 1.9.5: after Daylight UI's AFK screen closed, the UI could stay faded or invisible if Fishing Mode had faded it. Fishing's fade is now kept apart from the AFK screen's and the NPC scene's, and let go when the AFK screen ends.

## 1.8.1
- Daylight Fishing is now Glowey's Fishing (DaylightUI Plugin), so it's clear it's a plugin and not part of Daylight UI. Inside Daylight UI the section is Glowey's Fishing. Your settings and your Fishing Mode data text are kept.

## 1.8.0
- Controller support: the catch list, the trainer box, the tours and the welcome work with a controller (D-pad, A, B). Set Fishing Key takes a controller button as the key (Start cancels), and with the controller interface on, the D-pad, A and B work its Space and Clear buttons.
- New, for controller players: Catch List Always On and Trainer Box Always On (For Controller Only, on the options page). While you fish they stay open beside the menu without taking the cursor, so casting and your buttons keep working; the game's UI focus button goes into them and B hands control back.
- With the controller interface on, a catch list or trainer box left open closes when Fishing Mode ends, instead of taking the cursor later with nothing on screen.
- Labels and buttons in Title Case, and "Daylight UI" written with a space.

## 1.7.1
- Shift-clicking an item in the catch list puts its link in chat through the game's current call. The old one only exists while the game's deprecated-API addon is loaded, and without it the click raised a Lua error.

## 1.7.0
- New: Weapon Swap on the fishing menu, at its right: the weapon or weapons that go back on when Fishing Mode ends. Hover one for the item. It shows while "Put my weapons back on" is on.
- New: "Stay faded while moving" (on to start). Once the UI has faded, walking about keeps it faded; a fight, the chat box (with Keep the chat off) or Fishing Mode ending still bring it back. Off, the UI comes back as you move, as before.
- While the UI is faded, Polestar's target button faces no longer stay on the screen (3D models ignore the fade), and Daylight UI's 3D portraits fade with the rest (the fade now goes through Daylight UI's own).
- While the UI is faded, passing the mouse over a window out of sight (Polestar's guide) no longer shows its tooltip. Tooltips of the bobber, mobs and your catch still show.

## 1.6.14
- New: on the first start, Daylight Fishing asks for your fishing key before the welcome (the welcome and the tour wait until you've picked one). With Forever Fishing loaded, the box says which key Forever Fishing uses so you can pick a different one. Escape keeps Space. Players who already had Daylight Fishing aren't asked; Set Fishing Key in the options changes it any time.

## 1.6.13
- With Mastercraft installed, its "Hide the game's interface" stays on Never while "Fade the UI while fishing" is on. Both set the UI's opacity, so with both on the UI could stay faded after fishing. Turning our fade off, or Revert to Mastercraft, gives its setting back as it was.

## 1.6.12
- Everyone, including players who had Daylight Fishing before, sees the welcome and the tour once with this version. A Mastercraft fight setting you already picked stays as it is.
- New: a welcome on first launch that lists what Daylight Fishing takes over while Fishing Mode is on (your weapons, sound, one key, fights, and Mastercraft's fight setting when it's installed). Start Tour begins a short tour.
- New: a tour of Fishing Mode, the first time it turns on: the menu, baits, the fishing key (try a cast and it moves on), skill and catch, fights and settings. Back, Next and Skip tour; Escape skips; a fight ends it.
- New: after an update, a short note with what changed.
- New Help card in the options: Retake Tour, What's new, and (with Mastercraft installed) Revert to Mastercraft, which gives Mastercraft its "After the fight: your fishing gear back on" setting back.
- New: tells you when a newer version is out. Your copy and those of players in your guild and group trade version numbers in the background, and one chat line says when there is a newer one to get through CurseForge or WowUp (once a session). Turn it off with "Tell me when a newer version is out" on the plugin's first options page; then nothing is sent either.

## 1.6.11
- Fix: when a fight ends Fishing Mode, your one-hand weapon and your shield (or other off hand) both go back on at once. Before, only the main hand went on and the off hand waited for the fight to end. They now go on the way a two-line /equip macro does it: main hand, then off hand, in the same moment, just before the fight locks gear changes. Turning Fishing Mode off yourself works the same way.

## 1.6.10
- Translations tidied: lines for text the plugin no longer shows are taken out of all six languages.

## 1.6.9
- Translations: today's new text (Set Fishing Key, the fight message, the Mastercraft question and more) in German, French, Spanish, Russian, Korean and Simplified Chinese.

## 1.6.8
- Its own icon: in the game's AddOns list and other menus (instead of the blank "?"), and on its page in Daylight UI's options. The Fishing Mode data text shows it too.

## 1.6.7
- The fishing key can be any key you like: Set Fishing Key opens a small box, press the key you want (a mouse's middle or side button works too), or pick Space or Clear (no key: click the cast button). It replaces the short list of keys. Space is still the key to start, and a key you picked before is kept.
- A fight now always ends Fishing Mode, and it stays off after the fight. "Combat Detected, Exiting Fishing Mode" shows where the fishing menu was, then fades away.
- With Mastercraft loaded: its "After the fight: your fishing gear back on" put your pole back on after every fight. Daylight Fishing now handles fights by default and turns that one Mastercraft setting off (asked once; change it any time under Fishing > Fights while fishing, which gives Mastercraft its setting back).
- Fix: a fishing pole that goes back on during or right after the fight (another addon putting your fishing gear back on) no longer turns Fishing Mode back on.
- Fix: your weapons are never lost. The ones you held when Fishing Mode started are kept until they are back in your hands, so they go back on when Fishing Mode ends however it ends: from the button, after a fight (even with the pole back in hand since), after a /reload, or when you take the pole off and leave your hands empty. A pole you put on by hand brings back the weapons you held before it.

## 1.6.6
- Pulled into a fight while fishing: no more "blocked action" error. Your main hand still goes on at once; the off hand, which the game won't let an addon equip during a fight, goes on as the fight ends.

## 1.6.5
- On German, French, Spanish, Russian, Korean and Chinese clients, words the game already translates (like Fishing, Fishing Skill and Off) use the game's own translation instead of our draft.

## 1.6.4
- Fixes for non-English game clients: Krix in Powderfuse Port is found again (Riverglades is now looked up by its map number, not its English name), and the trainer box shows the places, the Expert Fishing book, the Artisan quest, Alliance and Horde, and the named fishing keys (Space, mouse buttons, Backspace) in the game's language. English clients see no change.
- Window opacity: follows Daylight UI's by default, or set your own on the options page.
- Daylight Fishing speaks German, French, Spanish, Russian, Korean and Simplified Chinese (machine drafts, corrections welcome).

## 1.6.3
- New: getting into a fight while in Fishing Mode puts your saved weapons back on at once and ends Fishing Mode (with "Put my weapons back on" on, as it is to start).
- Fix: taking the fishing pole off in a fight no longer causes a blocked-action error (SetCVar). Your sound and other settings go back once the fight ends.
- Fix: "Keep the minimap" off now fades the minimap too. The game draws its dots at full strength whatever the UI's opacity, so the minimap now goes fully away once the UI has faded out, the way Daylight UI's AFK screen hides it.
- Fix: "Keep the chat" on now keeps Daylight UI's chat on screen. It kept only the game's own chat windows, which Daylight UI hides, so the chat you see faded anyway.

## 1.6.2
- All text in American English (gray, color and the like), in the game and in the docs.

## 1.6.1
- Lighter while fishing: settings are read once and kept until they change (the quiet screen asked for several every frame), and the frames it keeps visible are no longer looked up by building their names four times a second.

## 1.6.0
- New: Fishing Skill on top of the fishing menu, with a bar to your rank's cap and a mark where the next rank can be learned (bright once you can). "Maximum Fishing Trained" once you have Artisan. Hover it for what the next rank takes; click it for where to go: the closest fishing trainers for Apprentice and Journeyman (your faction's and neutral, nearest first with how far), Old Man Heming in Booty Bay for the Expert book (1 gold, Fishing 125, level 20), or Nat Pagle in Dustwallow Marsh for the Artisan quest (Fishing 225, level 35). Each is a waypoint on click (TomTom when it's installed). Trainer and rank data from Wowhead's WoW: Forever pages; no other addon needed.
- New: "Make a Fishing Mode macro" in the settings. It makes a "Fishing Mode" macro with the Fishing icon (or brings yours up to date) and puts it on your cursor to drop on an action bar.
- New: putting a fishing pole on turns Fishing Mode on (taking it off already turned it off). A switch in the settings, on to start.

## 1.5.0
- Fishing Mode is remembered per character.
- Weapons go back into their own slots when Fishing Mode ends (dual wield and off-hands too).
- A /reload in a fight with Fishing Mode on resumes it when the fight ends.
- Sound settings are never lost if the game refuses a change in a fight; they are restored when it ends.
- The fishing key no longer recasts when held through the hook.
- The quiet screen hands everything back to Daylight UI's AFK screen cleanly.
- "Fish Got Away" shows once per cast, and not when you jump or cast something else.
- Bait buttons update after a fight.

## 1.4.0
- The quiet screen keeps the minimap, chat and your bags, and the loot window no longer brings the UI back on each catch.
- New: a popup at the fishing menu's left after each cast, "Fish Caught!" with what came up, or "Fish Got Away".

## 1.3.1
- Option to hide Daylight UI's fishing water while in Fishing Mode.

## 1.3.0
- New: the quiet screen. The UI fades while you stand and fish, like Daylight UI's soft AFK screen.
- The slash command is now /dui fish (/dui fishing is Daylight UI's water preview).

## 1.2.0
- Click the catch counter for a list of your catch, fish by fish.

## 1.1.1
- The cast and bait buttons show properly. A bar shows the line's time in the water.

## 1.1.0
- Session catch counter on the data text and the fishing menu, with everything you caught on hover.

## 1.0.0
- Fishing Mode from a data text: fishing pole, sound, soft interact and auto loot, one-key cast and hook, and a bait menu under your character.
