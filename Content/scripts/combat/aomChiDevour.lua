-- Devour. mode:
--   gold  Devour Gold (Pixiu, Wealth Pixiu): val% of the health of enemies destroyed by its active attacks turns into health of this stack (can resurrect it);
--   human Devour (Paoxiao): +50% damage against human units (another +50% against Feydom units), val% of the damage to human units turns into health of this stack.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local ST = "aomChiDevour"
function Script:onBeforeAttack(server, battle, unit, other, payload)
	if (self.mode or "gold") ~= "human" or not unit:isAlive() then return end
	G.dropTag(server, battle, unit, ST)
	local t = payload and payload.targets and payload.targets[1]
	if not (t and t.unit) then return end
	local k = (t.unit:getCreature():getJsonKey() or ""):lower()
	local yaoyu = k:find("^feydom") ~= nil      -- link between pantheons: Paoxiao is of the Taotie's kind and deals another 50% damage to Feydom (feydom, feydomex) units
	local v = (G.human(battle, t.unit) and 50 or 0) + (yaoyu and 50 or 0)
	if v > 0 then G.add(server, battle, unit, { type = "GENERAL_DAMAGE_PREMY", val = v, turns = 1, tag = ST, hidden = true }) end
	if yaoyu and G.real(server) then G.log(server, battle, 138, { G.name(t.unit) }, {}) end
end
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not unit:isAlive() or not payload or not payload.targets then return end
	local mode, gain = self.mode or "gold", 0
	for _, t in ipairs(payload.targets) do
		if mode == "gold" then
			if not payload.isCounter and (t.killed or 0) > 0 and t.unit and t.unit:isLiving() then gain = gain + (t.killed or 0) * t.unit:getMaxHealth() * (self.val or 10) / 100 end
		elseif t.unit and G.human(battle, t.unit) then gain = gain + (t.damage or 0) * (self.val or 30) / 100 end
	end
	G.dropTag(server, battle, unit, ST)
	gain = math.floor(gain)
	if gain <= 0 then return end
	server:healUnit(battle, unit, gain, ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
	G.anim(server, battle, { unit }, mode == "gold" and G.FX.gold or G.FX.heal, true)
	server:refreshBattleUnits(battle)
	G.log(server, battle, mode == "gold" and 8 or 24, { G.name(unit) }, { gain })
end
return Script
