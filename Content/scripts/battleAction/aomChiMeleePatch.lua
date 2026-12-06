local Script = setmetatable({}, {__index = Base})
Script.__index = Script

--- Shenzhou: patch of the engine's melee attack action (battle actions are Lua scripts from December 2026)
---   Knockback (Taowu, marker AOM_CHI_KNOCK): after this melee attack, a one-hex main target is pushed 1 hex away from Taowu,
---     by the engine's movement (it triggers quicksand, mines and so on at the landing hex), and it cannot retaliate until its next action.
---   Mounted Archery (White Horse Cavalry): no melee after Shoot then Move this turn.
---   Pounce (Winged Pixiu, battle event aomChiLeap): when walking up to attack, the attack preview also marks the enemies around the target that will be hit;
---     the splash damage is still resolved by the battle event (the action environment has no direct damage interface).
local G = require("aom-shenzhou:combat/aomChiLib")

local function hasTrigger(unit, sub)
	local list = unit:getBonuses({ type = "BATTLE_EVENT_TRIGGER" })
	for i = 1, list:size() do
		local s = list:getBonus(i):getSubtype() or ""
		if s == sub or s:sub(-(#sub + 1)) == ":" .. sub then return true end
	end
	return false
end

--- Mounted Archery - Shoot then Move (White Horse Cavalry): no melee after shooting this turn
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

function Script:preview(battle, option, context)
	local result = Base.preview(self, battle, option, context)
	if not context.legal or result == nil then return result end
	local attacker = context.actor
	if not hasTrigger(attacker, "aomChiLeap") then return result end
	local from = context.approach and context.approach.from
	if from == nil or from == attacker:getPosition() then return result end
	local target = battle:getUnitByPos(context.hoveredHex, true)
	if target == nil then return result end
	local list = result.affectedUnits or {}
	local seen = { [target:unitID()] = true, [attacker:unitID()] = true }
	for _, u in ipairs(list) do seen[u:unitID()] = true end
	for _, v in ipairs(G.around(battle, target, function(v) return G.foe(battle, attacker, v) and not v:isInvincible() end)) do
		if not seen[v:unitID()] then list[#list + 1] = v; seen[v:unitID()] = true end
	end
	result.affectedUnits = list
	return result
end

function Script:afterStrike(env, battle, action, strike)
	Base.afterStrike(self, env, battle, action, strike)
	local unit = action.actor
	if not unit:isAlive() or not unit:hasBonuses({ type = "AOM_CHI_KNOCK" }) or #action.target < 2 then return end
	local v = battle:getUnitByPos(action.target[2].hex, true)
	if not G.foe(battle, unit, v) or v:getCreature():isDoubleWide() or v:isTurret() or v:isInvincible() or v:hasBonuses({ type = "SIEGE_WEAPON" }) or v:hasBonuses({ type = "AOM_CHI_LIJI" }) then return end      -- Standing Pillar (Central Pillar of Heaven): cannot be knocked back
	if G.dist(unit, v) ~= 1 then return end
	local want = 2
	local arr, best = battle:getAllPossibleHexes(), {}
	for i = 1, arr:size() do
		local h = arr:at(i)
		if h:isAvailable() and battle:getUnitByPos(h, true) == nil and battle:isAccessibleForUnit(v, h) then
			if G.hexDist(h, v:getPosition()) == 1 and G.hexDist(h, unit:getPosition()) >= want then best[#best + 1] = h end
		end
	end
	if #best == 0 then return end
	local dest = best[env:rngInt(1, #best)]
	env:moveUnit(v, dest)
	v = battle:getUnitByID(v:unitID())
	if v ~= nil and v:isAlive() then
		env:updateUnitBonuses(v, { { type = "NO_RETALIATION", val = 0, duration = "N_TURNS", turns = 1, sourceType = "OTHER", stacking = "aomChiKnock" } })
		env:addBattleLogLine({ append = { "core.bonus.AOM_CHI_LOG.description.23" },
			replaceStrings = { unit:getCreature():getNameTextID(unit:getCount()), v:getCreature():getNameTextID(v:getCount()) } })
	end
end

return Script
