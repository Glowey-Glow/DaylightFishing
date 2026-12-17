-- Glowey's Fishing: Safety. What keeps Fishing Mode from leaving the game in a bad state, kept out
-- of Core.lua (at Lua 5.1's 200 locals in its main function); reaches Core through ns.Parts.
--   Skill lines: a /reload resume whose Fishing skill reads nil waits once for SKILL_LINES_CHANGED
--     (SkillInfoDocumentation.lua) before Fishing Mode is given up (Core.lua Login's Resume).
--   Death: dying outside a fight (a fall, drowning, lava) ends Fishing Mode (PLAYER_DEAD,
--     DeathInfoDocumentation.lua; the game's own use: CastSequenceManager.lua:133); weapons still
--     owed with the pole in hand go back on as the character lives again (PLAYER_ALIVE,
--     PLAYER_UNGHOST, same file).
--   Game windows: while one shows, the quiet screen holds the UI up (Core.lua WantFade asks
--     Safety.Holding), so the world map, the game menu, the character window or a vendor never
--     open out of sight. Heard the game's way, never by hooking its frames:
--       EventRegistry "UIParentPanelManager.ShowUIPanel" / ".HideUIPanel" (frame): every window
--         ShowUIPanel / HideUIPanel opens or closes (Blizzard_UIParentPanelManager
--         UIParentPanelManager.lua:871-910; the world map's toggle, QuestLogOwnerMixin
--         SetDisplayState, the game menu, GameMenuFrame_Show, and the character window,
--         ToggleCharacter, all go through them; the game's own listener:
--         Blizzard_GamepadSharedUtility FrameControlsManager.lua:192-214);
--       EventRegistry "GameMenuFrame.Shown" (GameMenuFrame.lua:77) and "UIPanel.FrameHidden"
--         (UIParentPanelManager.lua:533);
--       PLAYER_INTERACTION_MANAGER_FRAME_SHOW / _HIDE (type): a vendor, trainer, banker, flight
--         master, mailbox... (PlayerInteractionManagerDocumentation.lua; the game's own frame
--         manager listens to them, PlayerInteractionFrameManager.lua:166-174).
--     A window hidden some other way lets go at the next look (it is no longer shown).
--   Logout: the sound and game settings Fishing Mode changed go back (PLAYER_LOGOUT,
--     SystemDocumentation.lua); Fishing Mode itself stays marked on, so the next login (Core.lua
--     Login) sets them again, as before.
--   A fight while the pole was still going on: it may land in hand during the fight, after the
--     weapons were already put back; they go back on again as the fight ends (or as the pole
--     lands, within 3 s of its end).
-- Events and callbacks only: no timer, no OnUpdate, no hook on a game frame or function.
local _, ns = ...
local P = ns.Parts
if not P then return end

local Safety = {}
ns.Safety = Safety

local frame = CreateFrame("Frame")
local skillWaits = {}
local holds = {}            -- a game window (frame) or "npc<type>" -> true while it shows
local poleLate = nil        -- a fight ended Fishing Mode while the pole was on its way: the weapons then
local poleLateUntil = 0

-- fn() once, at the next SKILL_LINES_CHANGED.
function Safety.AfterSkills(fn)
	skillWaits[#skillWaits + 1] = fn
	frame:RegisterEvent("SKILL_LINES_CHANGED")
end

-- Whether a game window holds the UI up now (Core.lua WantFade). Windows no longer shown let go.
function Safety.Holding()
	for k in pairs(holds) do
		if type(k) == "table" and not (k.IsShown and k:IsShown()) then holds[k] = nil end
	end
	return next(holds) ~= nil
end

local function Hold(k, on)
	if k == nil then return end
	holds[k] = on or nil
	P.Wake()
end

-- Core.lua Leave, as Fishing Mode ends (reason, and whether the pole was still on its way).
-- (The weapons are kept here: still in hand then, Core lets them go as back already.)
function Safety.Left(reason, equipping)
	local _, char = P.DB()
	local w = char and char.weapons
	if reason == "combat" and equipping and type(w) == "table" then
		poleLate, poleLateUntil = { w[1], w[2] }, 0
	end
end

-- Weapons Fishing Mode still owes while the pole is in hand and the mode is off: back on.
-- late: the weapons a fight's Leave kept (Safety.Left), owed again now the pole is in hand.
local function WeaponsBack(late)
	local _, char = P.DB()
	if P.Active() or not char or not P.PoleEquipped() then return false end
	if type(char.weapons) ~= "table" and type(late) == "table" then char.weapons = { late[1], late[2] } end
	if type(char.weapons) ~= "table" then return false end
	if InCombatLockdown() or not P.Get("restoreWeapons") then return false end
	P.RestoreWeapons()
	return true
end

-- The game's callback registries (CallbackRegistry.lua: func(owner, ...)), each guarded.
local function Hear(registry, event, fn)
	if type(registry) == "table" and type(registry.RegisterCallback) == "function" then
		pcall(registry.RegisterCallback, registry, event, fn, Safety)
	end
end
Hear(_G.EventRegistry, "UIParentPanelManager.ShowUIPanel", function(_, f)
	if type(f) == "table" and f.IsShown and f:IsShown() then Hold(f, true) end
end)
Hear(_G.EventRegistry, "UIParentPanelManager.HideUIPanel", function(_, f)
	if type(f) == "table" then Hold(f, false) end
end)
Hear(_G.EventRegistry, "GameMenuFrame.Shown", function()
	Hold(_G.GameMenuFrame, true)
end)
Hear(_G.EventRegistry, "UIPanel.FrameHidden", function()
	P.Wake()
end)

for _, e in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_LOGOUT", "PLAYER_REGEN_ENABLED",
	"PLAYER_EQUIPMENT_CHANGED", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }) do
	pcall(frame.RegisterEvent, frame, e)
end
frame:SetScript("OnEvent", function(self, event, a)
	if event == "SKILL_LINES_CHANGED" then
		self:UnregisterEvent("SKILL_LINES_CHANGED")
		local list = skillWaits
		skillWaits = {}
		for i = 1, #list do pcall(list[i]) end
	elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
		Hold("npc" .. tostring(a), true)
	elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
		Hold("npc" .. tostring(a), false)
	elseif event == "PLAYER_DEAD" then
		if P.Active() then P.Leave("dead") end
	elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
		WeaponsBack()
	elseif event == "PLAYER_LOGOUT" then
		if P.Active() then P.RestoreSettings() end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if poleLate and poleLateUntil > 0 then
			poleLate = nil   -- (a later fight: that pole is long settled)
		elseif poleLate then
			-- (Not landed yet: once more as it lands, for a short while.)
			if WeaponsBack(poleLate) then poleLate = nil else poleLateUntil = GetTime() + 3 end
		end
	elseif event == "PLAYER_EQUIPMENT_CHANGED" then
		if a == 16 and poleLate then
			if GetTime() < poleLateUntil then
				if WeaponsBack(poleLate) then poleLate = nil end
			elseif poleLateUntil > 0 then
				poleLate = nil
			end
		end
	end
end)
