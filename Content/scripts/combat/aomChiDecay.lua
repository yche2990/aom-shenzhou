-- Cracking Clay (Terracotta Cavalry): loses val% of its current health at each round start (at least 1). Like the decay of the Egyptian servants.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	local hp = math.max(1, math.floor(unit:getAvailableHealth() * (self.val or 15) / 100))
	G.anim(server, battle, { unit }, G.FX.rot, true)
	local d = G.hurt(server, battle, { { u = unit, hp = hp } })
	server:refreshBattleUnits(battle)
	if d > 0 then G.log(server, battle, 17, { G.name(unit) }, { d }) end
end
return Script
