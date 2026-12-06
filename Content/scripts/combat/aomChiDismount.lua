-- Dismount and Fight On (Tiger Cavalry): when the stack dies, it comes back once as Dismounted Tiger Cavalry, count = starting count x val% (at least 1). The new stack is a summon and leaves after the battle.
-- like the Egyptian aomEgyRevive: on death only record it, add the stack when this action ends (adding units in the middle of an attack crashes the mobile version).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local FOOT = "aom-shenzhou:aomChiTigerDismounted"
local PENDING = {}
function Script:onAfterAttacked(server, battle, unit, attacker, payload)
	if unit:isAlive() or unit:isClone() or unit:copy():isSummoned() then return end
	local n = math.max(1, math.floor(unit:getBaseAmount() * (self.val or 100) / 100))
	PENDING[unit:unitID()] = { count = n, side = unit:getSide() }
end
function Script:onActionFinished(server, battle, unit, other)
	local p = PENDING[unit:unitID()]
	if p == nil then return end
	PENDING[unit:unitID()] = nil
	local c = LIBRARY:getCreatureByName(FOOT)
	if c == nil then return end
	local pos = battle:getAvailableHex(c, p.side)
	if not pos or not pos:isValid() then return end
	server:addUnit(battle, { count = p.count, type = c, side = p.side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then G.anim(server, battle, { u }, G.FX.revive, true) end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 16, { c:getNameTextID(p.count) }, { p.count })
end
return Script
