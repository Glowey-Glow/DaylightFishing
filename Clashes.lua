-- Glowey's Fishing: what other addons may do the same, for GloweyLib's Clash.lua (the "Overlaps With
-- Other Addons" window and its login note). Only Forever Fishing is listed: Core.lua already names it
-- (its key in ForeverFishingDB.key, "SPACE" when unset: the first-start key box, Core.lua's
-- KeyBoxLayout). It has no switch read from here, so both keep running: the window says so, opens
-- our settings, and warns when the two fishing keys are the same key.
-- Our frames other addons must not move: the menu under the character and its catch list (a frame
-- holding the secure cast button is protected: Clash.lua leaves it alone by itself).

local ADDON, ns = ...
if not ns.API or type(ns.Clash) ~= "table" then return end

local L = ns.L
local Clash = ns.Clash
local Settings = ns.Settings.New(ADDON)

local function Loaded(addon)
	local A = rawget(_G, "C_AddOns")
	if type(A) ~= "table" or type(A.IsAddOnLoaded) ~= "function" then return false end
	local ok, on = pcall(A.IsAddOnLoaded, addon)
	return ok and on and true or false
end

Clash.Declare(ADDON, {
	id = "fishingMode", label = L["Fishing Mode"], page = "fishing",
	rivals = { { addon = "ForeverFishing", name = "Forever Fishing" } },
	status = function() return "both" end,
	frames = { "DaylightFishingMenu", "DaylightFishingCatch" },
	slash = { "GLOWEYFISH" },
	-- (Key Bindings > AddOns: Bindings.xml.)
	bindings = { "GLOWEYFISHING_TOGGLE", "CLICK DaylightFishingBait:LeftButton", "CLICK DaylightFishingOpen:LeftButton" },
	-- The same key for both: each would cast and hook on it.
	check = function()
		if not Loaded("ForeverFishing") then return nil end
		local db = rawget(_G, "ForeverFishingDB")
		local theirs = type(db) == "table" and (db.key or "SPACE") or nil
		local ours = Settings.Get("key")
		if type(ours) ~= "string" or ours == "" or ours == "NONE" or ours ~= theirs then return nil end
		return { { key = ours, kind = "key", addon = "ForeverFishing", name = "Forever Fishing" } }
	end,
})
