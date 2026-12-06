-- Burning (put by G.ignite, hidden): takes val fire damage at each round start; the bonus removes itself when the rounds run out. Stacks immune to fire do not burn.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() or G.immune(unit, "fire") then return end
	local hp = self.val or 0
	if hp <= 0 then return end
	G.anim(server, battle, { unit }, G.FX.fire, true)
	local d = G.hurt(server, battle, { { u = unit, hp = hp } })
	server:refreshBattleUnits(battle)
	if d > 0 then G.log(server, battle, 5, { G.name(unit) }, { d }) end
end
return Script
