-- Flash Strike (the three Yazi forms): Yazi teleports to the empty hex that reaches most enemies (no target to pick: the AI only uses creature spells without target), and hits every enemy around the new place once (average damage x count x pct%, adjusted by attack-defense).
-- cooldown of cd rounds after casting (AOM_CHI_CD, combat/aomChiCooldown minus one each round). rage = true (Wrath of Slaughter of Blade Yazi): when this hit destroys a whole stack, the cooldown resets.
-- damage first, move last (code after the move in a spell effect does not run, see the Egyptian carry).
local Base = require("spells/spellEffect")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local CD = "AOM_CHI_CD"
local function foesAt(battle, me, h)
	local out = {}
	for _, v in ipairs(battle:getUnitsIf(function(v) return G.foe(battle, me, v) and not v:isTurret() and not v:isInvincible() end)) do
		local vh, near = v:getHexes(), 99
		for i = 1, vh:size() do near = math.min(near, G.hexDist(vh:at(i), h)) end
		if near == 1 then out[#out + 1] = v end
	end
	return out
end
local function spot(battle, me)      -- the empty hex with most enemies around (ties: more total health, then closer)
	local best, bs, bd = nil, 0, 999
	local arr = battle:getAllPossibleHexes()
	for i = 1, arr:size() do
		local h = arr:at(i)
		if h:isValid() and h:isAvailable() and battle:getUnitByPos(h, true) == nil and battle:isAccessibleForUnit(me, h) then
			local f = foesAt(battle, me, h)
			if #f > 0 then
				local sc = #f * 100000
				for _, v in ipairs(f) do sc = sc + math.min(99999, v:getAvailableHealth()) / #f end
				local d = G.hexDist(h, me:getPosition())
				if sc > bs or (sc == bs and d < bd) then best, bs, bd = h, sc, d end
			end
		end
	end
	return best
end
function Script:applicableGeneral(mechanics, problem)
	local me = mechanics:getUnitCaster()
	if me == nil or me:getBonusesValue({ type = CD }) > 0 then return false end
	return spot(mechanics:getBattle(), me) ~= nil
end
function Script:applicableTarget(mechanics, problem, target) return true end
function Script:apply(mechanics, server, target)
	local battle, me = mechanics:getBattle(), mechanics:getUnitCaster()
	if me == nil then return end
	local h = spot(battle, me)
	if h == nil then return end
	local hits, us = {}, foesAt(battle, me, h)
	for _, v in ipairs(us) do hits[#hits + 1] = { u = v, hp = G.strike(me, v, self.pct or 70) } end
	G.anim(server, battle, us, G.FX.flash, true)
	local before = {}
	for _, x in ipairs(hits) do before[#before + 1] = x.u:isAlive() end
	local total = G.hurt(server, battle, hits)
	local wiped = false
	for i, x in ipairs(hits) do if before[i] and not x.u:isAlive() then wiped = true end end
	G.drop(server, battle, me, CD)
	if self.rage and wiped then
		G.log(server, battle, 13, { G.name(me) }, {})
	else
		G.add(server, battle, me, { type = CD, val = self.cd or 3 })
	end
	G.log(server, battle, 12, { G.name(me) }, { #hits, total })
	if not G.real(server) then return end      -- AI simulation: damage only
	server:moveUnit(battle, me, h, true)
end
return Script
