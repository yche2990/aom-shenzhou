--- Wrath of Slaughter (Blade Yazi): for engines with battle action Lua (VCMI PR #8328): "Flash Strike destroys a whole stack, act once more this turn".
--- the button on the action panel casts Flash Strike (spell aom-shenzhou:aomChiFlashBlade; damage, teleport and cooldown are in the spell effect).
--- the action is declared turnStatus = keep (the turn does not end); after casting, enemies are counted: a whole stack destroyed gives another action; otherwise NOT_ACTIVE is put for one round,
--- no more action this turn (the bonus goes at the end of the round, next round as usual). usesUnitSpellcast: the extra action cannot Flash Strike again, only move or attack.
--- AI: the BattleAI of PR #8328 only picks attack-type script actions and does not press this button; the AI's Blade Yazi still uses the spell Flash Strike (cooldown reset when a whole stack is destroyed, the fallback for the current engine).
local Base = require("battleAction/unitAction")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local CD = "AOM_CHI_CD"
local SPELL = "aom-shenzhou:aomChiFlashBlade"

local function foes(battle, unit)
	return battle:getUnitsIf(function(v) return v:isAlive() and not v:isGhost() and not v:isTurret() and battle:isHostile(unit, v) end)
end

function Script:isAvailable(battle, unit, option)
	return battle:getTacticDistance() == 0 and unit:getBonusesValue({ type = CD }) == 0
end

function Script:validate(battle, action, problem)
	local unit = action.actor
	if unit:getBonusesValue({ type = CD }) > 0 then
		self:addProblem(problem, "core.bonus.AOM_CHI_CD.description")
		return false
	end
	if LIBRARY:getSpellByName(SPELL) == nil then return false end
	return true
end

function Script:apply(env, battle, action)
	local unit = action.actor
	local before = {}
	for _, v in ipairs(foes(battle, unit)) do before[v:unitID()] = true end
	local spell = LIBRARY:getSpellByName(SPELL)
	env:castSpell(unit, spell, ENUM.SpellMode.creatureActive, 0, {})
	env:fireBattleEvent(ENUM.BattleEvent.unitSpellcast, unit, nil, spell)
	local wiped = false
	for id in pairs(before) do
		local v = battle:getUnitByID(id)
		if v == nil or not v:isAlive() then wiped = true end
	end
	local name = unit:getCreature():getNameTextID(unit:getCount())
	if wiped then
		env:addBattleLogLine({ append = { "core.bonus.AOM_CHI_LOG.description.41" }, replaceStrings = { name } })
	else
		env:updateUnitBonuses(unit, { { type = "NOT_ACTIVE", val = 0, duration = "N_TURNS", turns = 1, sourceType = "OTHER", stacking = "aomChiFlashRageDone" } })
	end
	env:triggerObstaclesUnder(unit)
end

return Script
