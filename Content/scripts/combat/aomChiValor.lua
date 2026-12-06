-- Valor (Xingtian): when the stack is brought to 0, it stands up with 1 creature and 1 HP (once per battle), deals +100% damage for the rest of this round and the next, and falls at the start of the round after.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local USED, RAGE = "AOM_CHI_VALOR_USED", "AOM_CHI_VALOR"
local PENDING = {}
function Script:onAfterAttacked(server, battle, unit)
	if unit:isAlive() or unit:isClone() or unit:hasBonuses({ type = USED }) then return end
	if #battle:getUnitsIf(function(x) return battle:isHostile(unit, x) and x:hasBonuses({ type = "AOM_CHI_TQ_PGF" }) end) > 0 then return end      -- Pangu Axe: Valor does not trigger when the opposing hero carries the Pangu Axe
	PENDING[unit:unitID()] = true
end
function Script:onActionFinished(server, battle, unit)
	if not PENDING[unit:unitID()] then return end
	PENDING[unit:unitID()] = nil
	if unit:isAlive() then return end
	server:healUnit(battle, unit, 1, ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
	if not unit:isAlive() then return end
	G.add(server, battle, unit, { type = USED, val = 1, hidden = true })
	G.add(server, battle, unit, { type = "GENERAL_DAMAGE_PREMY", val = 100, turns = 2, tag = RAGE, hidden = true })
	G.add(server, battle, unit, { type = RAGE, val = 2, turns = 2 })
	G.anim(server, battle, { unit }, G.FX.rage, true)
	server:refreshBattleUnits(battle)
	G.log(server, battle, 25, { G.name(unit) }, {})
end
function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or not unit:hasBonuses({ type = USED }) or unit:hasBonuses({ type = RAGE }) then return end
	G.hurt(server, battle, { { u = unit, hp = unit:getAvailableHealth() } })
	server:refreshBattleUnits(battle)
end
return Script
