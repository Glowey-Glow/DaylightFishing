-- Glowey's Fishing: Safety. What keeps Fishing Mode from leaving the game in a bad state, kept out
-- of Core.lua (at Lua 5.1's 200 locals in its main function); reaches Core through ns.Parts.
--   Skill lines: a /reload resume whose Fishing skill reads nil waits once for SKILL_LINES_CHANGED
--     (SkillInfoDocumentation.lua) before Fishing Mode is given up (Core.lua Login's Resume).
--   Death: dying outside a fight (a fall, drowning, lava) ends Fishing Mode (PLAYER_DEAD,
--     DeathInfoDocumentation.lua; the game's own use: CastSequenceManager.lua:133); weapons still
--     owed with the pole in hand go back on as the character lives again (PLAYER_ALIVE,
--     PLAYER_UNGHOST, same file).
-- Events only: no timer, no OnUpdate. Nothing here is protected: it only calls Core's own way out.
local _, ns = ...
local P = ns.Parts
if not P then return end

local Safety = {}
ns.Safety = Safety

local frame = CreateFrame("Frame")
local skillWaits = {}

-- fn() once, at the next SKILL_LINES_CHANGED.
function Safety.AfterSkills(fn)
	skillWaits[#skillWaits + 1] = fn
	frame:RegisterEvent("SKILL_LINES_CHANGED")
end

-- Weapons Fishing Mode still owes while the pole is in hand and the mode is off: back on.
local function WeaponsBack()
	local _, char = P.DB()
	if P.Active() or not char or type(char.weapons) ~= "table" or not P.PoleEquipped() then return end
	if InCombatLockdown() or not P.Get("restoreWeapons") then return end
	P.RestoreWeapons()
end

frame:RegisterEvent("PLAYER_DEAD")
frame:RegisterEvent("PLAYER_ALIVE")
frame:RegisterEvent("PLAYER_UNGHOST")
frame:SetScript("OnEvent", function(self, event)
	if event == "SKILL_LINES_CHANGED" then
		self:UnregisterEvent("SKILL_LINES_CHANGED")
		local list = skillWaits
		skillWaits = {}
		for i = 1, #list do pcall(list[i]) end
	elseif event == "PLAYER_DEAD" then
		if P.Active() then P.Leave("dead") end
	elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
		WeaponsBack()
	end
end)
