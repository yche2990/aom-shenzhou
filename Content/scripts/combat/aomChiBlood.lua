-- Xuanyuan Bloodline (Swordsmen, Ring-Sword Guards): before a melee attack, each friendly corpse next to it (a dead friendly stack on an adjacent hex) counts one layer, and having lost a third or more of its starting size counts one more;
-- each layer gives this hit +val% damage and drain%, up to max layers.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local ST = "aomChiBlood"
local function layers(self, battle, unit)
	local hexes, n, seen = unit:getSurroundingHexes(), 0, {}
	for i = 1, hexes:size() do
		local v = battle:getUnitByPos(hexes:at(i), false)
		if v and not v:isAlive() and not v:isGhost() and v:getSide() == unit:getSide() and not seen[v:unitID()] then seen[v:unitID()] = true; n = n + 1 end
	end
	if unit:getCount() * 3 <= unit:getBaseAmount() * 2 then n = n + 1 end
	return math.min(n, self.max or 2)
end
function Script:onBeforeAttack(server, battle, unit, other, payload)
	if not unit:isAlive() or (payload and payload.ranged) then return end
	local n = layers(self, battle, unit)
	G.dropTag(server, battle, unit, ST)
	if n == 0 then return end
	G.add(server, battle, unit, { type = "GENERAL_DAMAGE_PREMY", val = (self.val or 10) * n, turns = 1, tag = ST, hidden = true })
	if payload and not payload.isCounter and (payload.attackIndex or 0) == 0 then G.anim(server, battle, { unit }, G.FX.rage, true); G.log(server, battle, 1, { G.name(unit) }, { (self.val or 10) * n }) end      -- a red flash when the bloodline awakens
end
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not unit:isAlive() or not payload or payload.ranged then return end
	local n = layers(self, battle, unit)
	G.dropTag(server, battle, unit, ST)
	if n == 0 then return end
	local dealt = 0
	for _, t in ipairs(payload.targets or {}) do if t.unit == nil or (t.unit and t.unit:isLiving()) then dealt = dealt + (t.damage or 0) end end
	local hp = math.floor(dealt * (self.drain or 10) * n / 100)
	if hp > 0 then server:healUnit(battle, unit, hp, ENUM.HealLevel.resurrect, ENUM.HealPower.oneBattle) end
end
return Script
