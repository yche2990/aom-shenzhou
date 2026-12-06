-- Ignite (fire arrows of Fire Archers and Divine Fire Archers, Nezha's fire-tipped spear, Flame Qilin's breath, Vermilion Bird): enemies hit by an active attack catch fire, then for turns rounds at each round start
-- take val x this stack's count at the attack / 10 (at least 1) fire damage (aomChiBurn). Fire-immune stacks do not catch fire. ranged = true ignites only when shooting.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onAfterAttack(server, battle, unit, other, payload)
	if not G.first(payload) or (self.ranged and not payload.ranged) then return end
	local dmg = math.max(1, math.floor((self.val or 10) * unit:getCount() / 10))
	local lit = {}
	for _, t in ipairs(payload.targets) do
		local u = t.unit
		if G.foe(battle, unit, u) and (t.damage or 0) > 0 and G.ignite(server, battle, u, dmg, self.turns or 1) then lit[#lit + 1] = u end
	end
	if #lit == 0 then return end
	G.anim(server, battle, lit, G.FX.fire, true)
	for _, u in ipairs(lit) do G.log(server, battle, 4, { G.name(u) }, { dmg, self.turns or 1 }) end
end
return Script
