-- luacheck: ignore 111 112 113 121 122 131 142 143 (the game stand-in's globals, set and read here)
-- Make a Macro (Core.lua Fishing.MakeMacro), standalone and on the fake Daylight UI. The game's
-- macros are stood in for here: account slots 1..120, character slots 121..150 (Constants.MacroConsts,
-- blizzard_macroui.lua:173, :262), read with GetMacroInfo(slot) -> name, icon, body.
--  * GetMacroIndexByName present: the first press makes the macro, the second edits it (one macro);
--  * GetMacroIndexByName absent (no entry in Forever's API docs, audit REVIEW-B-3): no Lua error,
--    and the second press still finds the macro and edits it, for an account or a character macro.
local fails, report = {}, {}
local function Check(name, ok, detail)
	if not ok then fails[#fails + 1] = name .. (detail and (": " .. tostring(detail)) or "") end
end
local F = _G.DaylightFishing
Check("plugin loaded", type(F) == "table" and type(F.MakeMacro) == "function")
if not (type(F) == "table" and F.MakeMacro) then return fails, report end

local old = { GetNumMacros = GetNumMacros, CreateMacro = CreateMacro, GetMacroIndexByName = GetMacroIndexByName,
	GetMacroInfo = GetMacroInfo, EditMacro = EditMacro, PickupMacro = PickupMacro }
local slots, created, edited
local function World(accountFull)
	slots, created, edited = {}, 0, 0
	if accountFull then for i = 1, 120 do slots[i] = { name = "M" .. i } end end
	GetNumMacros = function()
		local a, c = 0, 0
		for i in pairs(slots) do if i <= 120 then a = a + 1 else c = c + 1 end end
		return a, c
	end
	CreateMacro = function(name, icon, body, perChar)
		created = created + 1
		local a, c = GetNumMacros()
		local i = perChar and (120 + c + 1) or (a + 1)
		slots[i] = { name = name, icon = icon, body = body }
		return i
	end
	GetMacroInfo = function(i) local m = slots[i] if m then return m.name, m.icon, m.body end end
	EditMacro = function(i, name, icon, body) edited = edited + 1 slots[i] = { name = name, icon = icon, body = body } return i end
	PickupMacro = function() end
end
local function Count(name)
	local n = 0
	for _, m in pairs(slots) do if m.name == name then n = n + 1 end end
	return n
end
local function Run(tag, byName, accountFull)
	World(accountFull)
	if byName then
		GetMacroIndexByName = function(name)
			for i, m in pairs(slots) do if m.name == name then return i end end
			return 0
		end
	else
		GetMacroIndexByName = nil
	end
	local ok1, e1 = pcall(F.MakeMacro)
	local ok2, e2 = pcall(F.MakeMacro)
	Check(tag .. ": no Lua error", ok1 and ok2, e1 or e2)
	Check(tag .. ": one Fishing Mode macro", Count("Fishing Mode") == 1, Count("Fishing Mode"))
	Check(tag .. ": made once, then edited", created == 1 and edited == 1, created .. " made, " .. edited .. " edited")
	report[#report + 1] = tag
end
Run("by name", true)
Run("no GetMacroIndexByName, account macro", false)
Run("no GetMacroIndexByName, character macro", false, true)
for k, v in pairs(old) do _G[k] = v end
return fails, report
