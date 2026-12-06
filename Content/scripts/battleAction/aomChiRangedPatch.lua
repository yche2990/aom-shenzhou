local Script = setmetatable({}, {__index = Base})
Script.__index = Script
--- Shenzhou: patch of the engine's shoot action - after Shoot then Move, the White Horse Cavalry cannot shoot again this turn
function Script:isAvailable(battle, unit, option)
	if unit:hasBonuses({ type = "AOM_CHI_SHOT_DONE" }) then return false end
	return Base.isAvailable(self, battle, unit, option)
end
function Script:validate(battle, action, problem)
	if action.actor:hasBonuses({ type = "AOM_CHI_SHOT_DONE" }) then
		self:addProblem(problem, "core.bonus.AOM_CHI_SKIRMISH.description.1")
		return false
	end
	return Base.validate(self, battle, action, problem)
end
return Script
