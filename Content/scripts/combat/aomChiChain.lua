-- Chain Water Strike (Azure Dragon): after shooting, the water jumps from the target to another enemy stack within 3 hexes, and once more, halving the damage at each jump (val% is the first jump). Like the Egyptian aomEgyChain.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onAfterAttack(server, battle, unit, other, payload)
	if not G.first(payload) or not payload.ranged then return end
	local main = payload.targets[1]
	if not main or not main.unit or (main.damage or 0) <= 0 then return end
	local done, from, hp, list, us = { [main.unit:unitID()] = true }, main.unit, main.damage * (self.val or 50) / 100, {}, {}
	for jump = 1, (self.jumps or 2) do
		local best, bd = nil, 99
		for _, v in ipairs(G.within(battle, from, 3, function(v) return battle:isHostile(unit, v) and not done[v:unitID()] and not v:isInvincible() and not G.immune(v, "water") end)) do
			local d = G.dist(from, v)
			if d < bd then best, bd = v, d end
		end
		if best == nil or hp < 1 then break end
		done[best:unitID()] = true; list[#list + 1] = { u = best, hp = math.floor(hp) }; us[#us + 1] = best
		from, hp = best, hp / 2
	end
	if #list == 0 then return end
	G.anim(server, battle, us, G.FX.water, true)
	local total = G.hurt(server, battle, list)
	if total > 0 then G.log(server, battle, 20, { G.name(unit) }, { #list, total }) end
end
return Script
