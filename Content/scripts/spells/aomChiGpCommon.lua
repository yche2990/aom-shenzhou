-- Shared part of the Shenzhou god powers (adapted from the Aztec aomAztCommon).
--   Patron affinity: the patron god of the casting hero's class (hidden AOM_CHI_GODN, inherited by the army: 1 Fuxi 2 Nuwa 3 Shennong) is in the effect's "gods" list.
--     +25% damage, healing and summons come from the hero specialty's SPECIFIC_SPELL_DAMAGE; one more round for state and terrain effects is given here.
local M = {}

local function own(battle, side)
	return battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side end)
end
local function maxOf(units, t)
	local v = 0
	for _, u in ipairs(units) do v = math.max(v, u:getBonusesValue({ type = t })) end
	return v
end
M.own, M.maxOf = own, maxOf
function M.sideMax(battle, side, t) return maxOf(own(battle, side), t) end

function M.favoured(effect, mechanics)
	if not mechanics:getHeroCaster() or not effect.gods then return false end
	local g = maxOf(own(mechanics:getBattle(), mechanics:getCasterSide()), "AOM_CHI_GODN")
	for _, want in ipairs(effect.gods) do
		if want == g then return true end
	end
	return false
end
function M.extra(effect, mechanics) return M.favoured(effect, mechanics) and (effect.extraTurns or 1) or 0 end

--- filters: human human units (not myth units), ground cannot fly, nil not a war machine
function M.passes(filter, unit)
	if unit:hasBonuses({ type = "SIEGE_WEAPON" }) or unit:isTurret() then return false end
	if filter == "human" then return not unit:hasBonuses({ type = "AOM_CHI_MYTH" }) end
	if filter == "ground" then return not unit:hasBonuses({ type = "FLYING" }) end
	return true
end
function M.massTarget(effect, mechanics, which)
	local battle, side, out = mechanics:getBattle(), mechanics:getCasterSide(), {}
	for _, u in ipairs(battle:getUnitsIf(function(u)
		if not u:isAlive() or u:isGhost() then return false end
		if which == "own" and u:getSide() ~= side then return false end
		if which == "enemy" and u:getSide() == side then return false end
		return M.passes(effect.filter, u) and effect:isValidTarget(mechanics, u) and effect:isReceptive(mechanics, u)
	end)) do
		out[#out + 1] = { unit = u, hex = u:getPosition() }
	end
	return out
end

--- steps between two hexes (same algorithm as the engine's BattleHex::getDistance)
function M.distance(x1, y1, x2, y2)
	local a1, a2 = x1 + math.floor(y1 / 2), x2 + math.floor(y2 / 2)
	local dx, dy = a2 - a1, y2 - y1
	if (dx >= 0 and dy >= 0) or (dx < 0 and dy < 0) then return math.max(math.abs(dx), math.abs(dy)) end
	return math.abs(dx) + math.abs(dy)
end
--- steps from a stack to a hex (two-hex units: the closer hex)
function M.unitDistance(u, x, y)
	local hs, best = u:getHexes(), 99
	for i = 1, hs:size() do local h = hs:at(i); best = math.min(best, M.distance(h:getX(), h:getY(), x, y)) end
	return best
end
--- hexes within r steps around a hex (usable battlefield hexes)
function M.hexesAround(battle, x, y, r)
	local arr, out = battle:getAllPossibleHexes(), {}
	for i = 1, arr:size() do
		local h = arr:at(i)
		if h:isAvailable() and M.distance(h:getX(), h:getY(), x, y) <= r then out[#out + 1] = h end
	end
	return out
end
--- the hex for coordinates (searched in getAllPossibleHexes)
function M.hex(battle, x, y)
	local arr = battle:getAllPossibleHexes()
	for i = 1, arr:size() do local h = arr:at(i); if h:getX() == x and h:getY() == y then return h end end
	return nil
end
function M.real(server) return not server.describeChanges or server:describeChanges() end
function M.log(server, battle, line, strs, nums)
	server:appendLog(battle, { append = { "core.bonus.AOM_CHI_LOG.description." .. line }, replaceStrings = strs or {}, replaceNumbers = nums or {} })
end
--- hidden CHANGECHANCE_BOOST from Divination (changechanceskill): scales chances, up to 100
function M.boosted(unit, base)
	local ok, v = pcall(function() return unit:getBonusesValue({ type = "CHANGECHANCE_BOOST" }) end)
	if not ok or type(v) ~= "number" or v < 0 then v = 0 end
	return math.min(100, math.floor((base or 0) * (100 + v) / 100))
end
--- Heaven-Human Resonance: a god power cast by the friendly hero moves the Way of the Three Sovereigns one step (real battle only)
function M.advance(mechanics, server)
	if not mechanics:getHeroCaster() or not M.real(server) then return end
	local S = require("aom-shenzhou:combat/aomChiSanhuang")
	S.advance(server, mechanics:getBattle(), mechanics:getCasterSide())
end
return M
