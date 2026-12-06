--- Mounted Archery - Shoot then Move (White Horse Cavalry): pick an enemy, shoot once as usual; the turn does not end and it can still move once (or wait, defend).
--- after shooting it cannot shoot or melee again this turn (the melee and shoot action patches block it by the marker AOM_CHI_SHOT_DONE),
--- the marker is removed by the battle event aomChiSkirmish after the remaining step. The AI does not press the button and shoots as before.
local Base = require("battleAction/rangedAttack")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local DONE = "AOM_CHI_SHOT_DONE"

function Script:isAvailable(battle, unit, option)
	if unit:hasBonuses({ type = DONE }) then return false end
	return Base.isAvailable(self, battle, unit, option) and unit:canMove()
end

function Script:getPriority(battle, option, unit, target)
	return 3
end

function Script:validate(battle, action, problem)
	if action.actor:hasBonuses({ type = DONE }) then return false end
	return Base.validate(self, battle, action, problem)
end

function Script:apply(env, battle, action)
	local unit = action.actor
	Base.apply(self, env, battle, action)
	if unit:isAlive() then
		env:updateUnitBonuses(unit, { { type = DONE, val = 1, duration = "N_TURNS", turns = 1, sourceType = "OTHER", stacking = "aomChiShotDone" } })
	end
end

return Script
