-- Summon cast by creatures (Pioneers launch sky lanterns): core summon, count = caster count x per (at least 1); "once": true cannot be cast while this creature is alive on our side.
local Base = require("spells/summon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:summonedCreatureAmount(mechanics)
	local u = mechanics:getUnitCaster()
	if u == nil then return Base.summonedCreatureAmount(self, mechanics) end
	return math.max(1, math.floor(u:getCount() * (self.per or 0.5)))
end
function Script:applicableGeneral(mechanics, problem)
	if self.once then
		local battle, side, key = mechanics:getBattle(), mechanics:getCasterSide(), LIBRARY:getCreatureByName(self.id):getJsonKey()
		if #battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side and u:getCreature():getJsonKey() == key end) > 0 then return false end
	end
	return Base.applicableGeneral(self, mechanics, problem)
end
return Script
