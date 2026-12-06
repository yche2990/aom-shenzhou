-- Thunder Wrath (Yinglong, Thunder Yinglong): two lightning strikes, each at the densest enemy spot (a ring around an enemy stack), the second avoids what the first hit.
-- no target to pick: the AI only uses creature spells without a target.
-- each stack takes average damage x count x pct% (adjusted by attack-defense); air-immune stacks are not hit. Cooldown of cd rounds after casting (AOM_CHI_CD).
local Base = require("spells/spellEffect")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local CD = "AOM_CHI_CD"
local function ring(battle, me, h, done)
	local out = {}
	for _, v in ipairs(battle:getUnitsIf(function(v) return G.foe(battle, me, v) and not v:isTurret() and not v:isInvincible() and not G.immune(v, "air") and not done[v:unitID()] end)) do
		local vh, near = v:getHexes(), 99
		for i = 1, vh:size() do near = math.min(near, G.hexDist(vh:at(i), h)) end
		if near <= 1 then out[#out + 1] = v end
	end
	return out
end
local function densest(battle, me, done)
	local best, bn = nil, 0
	for _, c in ipairs(battle:getUnitsIf(function(v) return G.foe(battle, me, v) and not v:isTurret() and not done[v:unitID()] end)) do
		local n = #ring(battle, me, c:getPosition(), done)
		if n > bn then best, bn = c, n end
	end
	return best
end
function Script:applicableGeneral(mechanics, problem)
	local me = mechanics:getUnitCaster()
	if me == nil or me:getBonusesValue({ type = CD }) > 0 then return false end
	return densest(mechanics:getBattle(), me, {}) ~= nil
end
function Script:applicableTarget(mechanics, problem, target) return true end
function Script:apply(mechanics, server, target)
	local battle, me = mechanics:getBattle(), mechanics:getUnitCaster()
	if me == nil then return end
	local c1 = densest(battle, me, {})
	if c1 == nil then return end
	local done, first = {}, ring(battle, me, c1:getPosition(), {})
	for _, v in ipairs(first) do done[v:unitID()] = true end
	local best = densest(battle, me, done)
	local all = {}
	for _, v in ipairs(first) do all[#all + 1] = v end
	if best ~= nil then for _, v in ipairs(ring(battle, me, best:getPosition(), done)) do all[#all + 1] = v end end
	G.add(server, battle, me, { type = CD, val = self.cd or 3 })
	if #all == 0 then return end
	local list = {}
	for _, v in ipairs(all) do list[#list + 1] = { u = v, hp = G.strike(me, v, self.pct or 60) } end
	G.anim(server, battle, all, G.FX.bolt, false)
	local total = G.hurt(server, battle, list)
	server:refreshBattleUnits(battle)
	G.log(server, battle, 14, { G.name(me) }, { #all, total })
end
return Script
