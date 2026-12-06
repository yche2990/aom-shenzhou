-- Root (White Tiger pounce, Li Jing's golden pagoda): once per battle, an active attack (only shooting when ranged = true) makes the target lose its next turn (no action, no retaliation).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local USED = "AOM_CHI_STUN_USED"
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not G.first(payload) or unit:hasBonuses({ type = USED }) or (self.ranged and not payload.ranged) then return end
	local t = payload.targets[1]
	local u = t and t.unit
	if not G.foe(battle, unit, u) or u:isInvincible() or u:hasBonuses({ type = "SIEGE_WEAPON" }) then return end
	G.add(server, battle, unit, { type = USED, val = 1, hidden = true })
	G.stun(server, battle, u, self.turns or 1, "AOM_CHI_STUNNED")
	G.anim(server, battle, { u }, G.FX.pounce, true)
	server:refreshBattleUnits(battle)
	G.log(server, battle, self.log or 21, { G.name(u) }, {})
end
return Script
