-- Glowey's Fishing: the tour's samples. A character with no Fishing, no baits, no food, nothing
-- caught or in a zone without records would see the tour light an empty menu; while a tour runs
-- (Core.lua Fishing.TourPreview), each part of the menu and of the Fishing Guide that has nothing of
-- the character's own to show takes its sample from here instead, marked "Sample". A part that has
-- something shows it, sample or not elsewhere.
-- Held in memory only: nothing here is saved, sent or read by Fishing Mode (its casts, baits, Catch
-- Log and key bindings ask the game, never this file), and a sample's button has no action.
-- The numbers are the game's own: the items and Stranglethorn Vale's map from the client's tables
-- (ItemSparse, UiMap), the bait's bonus, skill and minutes as in Core.lua's BAITS (6532: +75 from
-- skill 100, 10 min), the zone's catches from Data/WatersData.lua.
local _, ns = ...

local Sample = {
	on = false,
	SKILL = 135, CAP = 150, BONUS = 75,   -- (the bonus: Bright Baubles, the best of the baits below)
	LEVEL = 33,                           -- For Level, where the character's own level has no zones
	ZONE = 1434,                          -- Stranglethorn Vale (328 recorded catches)
	CAUGHT = 12,
	-- Worst first, as Core.lua BaitsInBags lists them: Shiny Bauble, Nightcrawlers, Bright Baubles.
	BAITS = { { id = 6529, count = 5, sample = true }, { id = 6530, count = 10, sample = true },
		{ id = 6532, count = 3, sample = true } },
	LEFT = 480, TOTAL = 600,              -- the bait on the pole: seconds left, of its full time
	FOOD = { id = 4593, count = 5 },      -- Bristle Whisker Catfish
	OPEN = { id = 7973, count = 2 },      -- Big-mouth Clam
	WEAPONS = { "item:25", "item:2362" }, -- Worn Shortsword, Worn Wooden Shield
}
ns.Sample = Sample

function Sample.Set(on)
	on = on == true
	if on and not Sample.on then Sample.ends = GetTime() + Sample.LEFT end
	Sample.on = on
end

-- The bait's time for the menu: the pole's own (left), else, under a sample bait, the sample's; and
-- the full time that goes with a sample.
function Sample.Lure(left, button)
	if left or not (Sample.on and button and button.sample) then return left end
	local now = Sample.ends - GetTime()
	if now <= 0 then return nil end
	return now, Sample.TOTAL
end

-- The word in a tooltip, in place of what a click would do.
function Sample.Tip() GameTooltip:AddLine(ns.L["Sample"], ns.Host.Color("VALUE")) end
