-- The addon's text in the game's language.
--
-- The English text is the key: L["Cast"] is "Cast" on an English client, and on any other client
-- whose file has no line for it, so a missing line only shows English. Nothing is ever written to
-- L on a miss.
--
-- One file per language sits next to this one and returns at once on any other client:
--   local _, ns = ...
--   if ns.LOCALE ~= "deDE" then return end
--   local L = ns.L
--   L["Cast"] = "Auswerfen"
-- Sentences are whole format strings ("%d yd"), never glued from pieces, so each language can put
-- the words in its own order. What is saved or typed stays English: setting keys, dropdown keys,
-- slash words, the macro's name.
--
-- Counted words go through ns.Plural(n, one, many, few):
--   ns.Plural(n, L["%d catch"], L["%d catches"], L["%d catches#few"])
-- Russian has three forms; its third ("few": 2-4, 22-24, ...) is a key ending in "#few" that only
-- ruRU.lua carries. French uses "one" for 0 and 1, Korean and Chinese have a single form.

local ADDON, ns = ...

-- The engine is GloweyLib's Locale.lua (Libs\GloweyLib, loaded just before this file): ns.L,
-- ns.LOCALE (Daylight UI's own pick while it runs, else the Language picked on the General page of
-- Glowey's Plugins window, else the game's; enGB reads enUS, esMX esES), ns.GameText and ns.Plural
-- ("format": the form for n, formatted with n). The game's own words (GAME below, ns.GameText) stay
-- in the game's language.

-- Keys whose English is word for word one of the game's global strings (same case, punctuation
-- and holes), in the same sense: on a non-English client the game's own translation stands in
-- for ours, which stays as the fallback when the client lacks the global. English clients keep
-- ours. The named fishing keys (Space, Backspace, ...) take the game's names in Core.lua, and
-- "Fishing" stays ours for the plugin's short name on DaylightUI's rail.
local GAME = {
	["%s, %s"] = "LIST_DELIMITER",
	["Fishing Skill"] = "ITEM_MOD_FISHING_SHORT",
	["Off"] = "OFF",
}

ns.Locale.New(ADDON, ns, GAME, { plural = "format" })
