-- Nirvana Fire (Vermilion Bird): heals val% of the stack's full health at each round start (no resurrection).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	local hp = math.floor(unit:getMaxHealth() * unit:getCount() * (self.val or 20) / 100)
	hp = math.min(hp, unit:getMaxHealth() - unit:getFirstHPleft())
	if hp <= 0 then return end
	server:healUnit(battle, unit, hp, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
	G.anim(server, battle, { unit }, G.FX.fire, true)
	server:refreshBattleUnits(battle)
	G.log(server, battle, 22, { G.name(unit) }, { hp })
end
return Script
