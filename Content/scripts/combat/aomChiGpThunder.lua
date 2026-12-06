-- Thunder Weapons (Chiyou): each active attack of the stack (shooting too, not retaliation) deals val extra lightning damage to every enemy stack hit, with a 20% chance to stun one round (Divination applies).
-- val is set when cast from the spell's value (powerVal of spells/aomChiGpTimed).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Sac = require("spells/aomChiGpCommon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or not payload.targets or payload.isCounter or not unit:isAlive() then return end
	local val, hit, stunned = self.val or 0, {}, 0
	if val <= 0 then return end
	for _, t in ipairs(payload.targets) do
		local v = t.unit
		if G.foe(battle, unit, v) and not v:isInvincible() and not G.immune(v, "air") then hit[#hit + 1] = v end
	end
	if #hit == 0 then return end
	G.anim(server, battle, hit, "aom/chi/fx/spLightning.json", true)
	local total = 0
	for _, v in ipairs(hit) do
		total = total + G.hurt(server, battle, { { u = v, hp = val } })
		if v:isAlive() and not v:hasBonuses({ type = "MIND_IMMUNITY" }) and server:rngInt(1, 100) <= Sac.boosted(unit, self.chance or 20) then
			G.stun(server, battle, v, 1, "AOM_CHI_STUNNED"); stunned = stunned + 1
		end
	end
	server:refreshBattleUnits(battle)
	if G.real(server) then G.log(server, battle, 53, { G.name(unit) }, { total, stunned }) end
end
return Script
