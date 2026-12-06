-- The Flood (Gonggong): core damage, pick a hex, hits the enemies on that whole row; surviving one-hex enemies are pushed "push" hexes (away from the caster),
-- ordinary and spell obstacles on the row are destroyed (moat, walls and other absolute obstacles stay).
local Base = require("spells/damage")
local Sac = require("spells/aomChiGpCommon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function aimOf(aimPoint)
	for _, d in ipairs(aimPoint or {}) do
		if d.hex and d.hex:isValid() then return d.hex end
	end
	return nil
end
function Script:isValidTarget(mechanics, unit)
	if not Sac.passes(nil, unit) then return false end
	return Base.isValidTarget(self, mechanics, unit)
end
function Script:transformTarget(mechanics, aimPoint, spellTarget)
	local hex = aimOf(aimPoint)
	if hex == nil then return Base.transformTarget(self, mechanics, aimPoint, spellTarget) end
	local battle, side, out = mechanics:getBattle(), mechanics:getCasterSide(), {}
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() ~= side and Sac.passes(nil, u) end)) do
		local hs, on = u:getHexes(), false
		for i = 1, hs:size() do if hs:at(i):getY() == hex:getY() then on = true end end
		if on then out[#out + 1] = { unit = u, hex = u:getPosition() } end
	end
	self._row = hex:getY()
	return out
end
function Script:applicableTarget(mechanics, problem, target) return true end

function Script:apply(mechanics, server, target)
	Base.apply(self, mechanics, server, target)
	if not Sac.real(server) or self._row == nil then return end
	local battle, side, row = mechanics:getBattle(), mechanics:getCasterSide(), self._row
	local dir = side == ENUM.BattleSide.attacker and 1 or -1
	local pushed = 0
	for _, d in ipairs(target) do
		local v = d.unit
		if v and v:isAlive() and not v:getCreature():isDoubleWide() and not v:isInvincible() and not v:hasBonuses({ type = "SIEGE_WEAPON" }) then
			local best = nil
			local p = v:getPosition()
			for k = 1, (self.push or 2) do
				local h = Sac.hex(battle, p:getX() + dir * k, p:getY())
				if h == nil or not h:isAvailable() or battle:getUnitByPos(h, true) ~= nil or not battle:isAccessibleForUnit(v, h) then break end
				best = h
			end
			if best then server:moveUnit(battle, v, best, true); pushed = pushed + 1 end
		end
	end
	local swept = 0
	for _, o in ipairs(battle:getAllObstacles()) do
		local t = o:getObstacleType()
		if (t == ENUM.ObstacleType.usual or t == ENUM.ObstacleType.spellCreated) and o:getPosition():getY() == row then
			server:removeObstacle(battle, o); swept = swept + 1
		end
	end
	server:refreshBattleUnits(battle)
	Sac.log(server, battle, 52, {}, { pushed, swept })
	Sac.advance(mechanics, server)
end

--- hover when picking targets: one hex hits a whole row: cursor and text are the engine defaults (Cast X); the damage estimate comes from getHealthChange of damage, widened to the row by transformTarget
function Script:describeTargetStep(mechanics, partialTarget, hoveredHex) return nil end
return Script
