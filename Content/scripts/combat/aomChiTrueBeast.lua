-- field attacks of the True Four Symbols (level 10) and True Four Fiends (level 8), each with a full-screen animation (scrTrue<name>).
-- once per battle: those on the field at the start fire at battle start (round 1 start); those turned from level 7 Symbols/Fiends during battle or called by the Pangu Banner fire at the next round start.
-- not while stunned, blinded or otherwise unable to act; kept until a round start where it can act. Clones do not fire, invulnerable stacks are not hit.
-- added buffs and debuffs "two rounds" = this round + the next (turns 2 at round start), stun only this round (turns 1).
-- damage is one attack of this true beast (G.strike, attack-defense adjusted), every enemy stack (not arrow towers) takes one share; war machines take only the damage, no extra effects.
-- addInfo.mode:
--   qinglong  Azure Dragon Brings Rain: all enemies take 100% storm damage; every friendly stack heals 10% of its full health.
--   baihu     White Tiger's Killing Roar: all enemies take 120% damage, Morale -3 for two rounds.
--   zhuque    Fire of the Southern Light: all enemies take 100% fire damage and burn two rounds (each round 20% of this damage); fire-immune stacks are not hit.
--   xuanwu    Dark Tortoise Calms the Sea: all enemies take 80% damage, Speed -3 for two rounds; whole friendly army Defense +8 for two rounds.
--   qiongqi   Punish the Good, Praise the Evil: all enemies take 80% damage, all buff spells on the enemy dispelled.
--   taowu     Stubborn Fiend Charges: all enemies take 80% damage, the two strongest enemy stacks stunned one round (no retaliation).
--   paoxiao   Swallowing Heaven and Earth: all enemies take 80% damage, True Paoxiao heals half of the damage dealt.
--   dijiang   Faceless Chaos: all enemies take 80% damage, Attack -6 for two rounds.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local PCT = { qinglong = 100, baihu = 120, zhuque = 100, xuanwu = 80, qiongqi = 80, taowu = 80, paoxiao = 80, dijiang = 80 }
local SCR = { qinglong = "TrueQinglong", baihu = "TrueBaihu", zhuque = "TrueZhuque", xuanwu = "TrueXuanwu",
	qiongqi = "TrueQiongqi", taowu = "TrueTaowu", paoxiao = "TruePaoxiao", dijiang = "TrueDijiang" }
local LOG = { qinglong = 160, baihu = 161, zhuque = 162, xuanwu = 163, qiongqi = 164, taowu = 165, paoxiao = 166, dijiang = 167 }
local FX = { qinglong = "bolt", baihu = "rage", zhuque = "fire", xuanwu = "water", qiongqi = "chaos", taowu = "pounce", paoxiao = "rot", dijiang = "chaos" }
local USED = "AOM_CHI_TRUE_USED"

local function machine(v) return v:hasBonuses({ type = "SIEGE_WEAPON" }) end

function Script:fire(server, battle, unit)
	local m = self.mode
	if PCT[m] == nil or not unit:isAlive() or unit:isGhost() or unit:isClone() or unit:hasBonuses({ type = USED }) or unit:hasBonuses({ type = "NOT_ACTIVE" }) or not G.real(server) then return end
	local foes = battle:getUnitsIf(function(v) return G.foe(battle, unit, v) and not v:isTurret() and not v:isInvincible() end)
	if #foes == 0 then return end
	G.add(server, battle, unit, { type = USED, val = 1, hidden = true })
	G.screen(server, battle, SCR[m])
	local list = {}
	for _, v in ipairs(foes) do
		if not (m == "zhuque" and G.immune(v, "fire")) then list[#list + 1] = { u = v, hp = G.strike(unit, v, PCT[m], false) } end
	end
	local total = G.hurt(server, battle, list)
	G.anim(server, battle, foes, G.FX[FX[m]], true)
	local alive = {}
	for _, v in ipairs(foes) do if v:isAlive() and not machine(v) then alive[#alive + 1] = v end end
	if m == "qinglong" then
		for _, v in ipairs(battle:getUnitsIf(function(v) return v:isAlive() and not v:isGhost() and not v:isTurret() and not battle:isHostile(unit, v) end)) do
			local h = math.floor(v:getMaxHealth() * v:getCount() / 10)
			if h > 0 and v:getAvailableHealth() < v:getTotalHealth() then server:healUnit(battle, v, h, ENUM.HealLevel.heal, ENUM.HealPower.permanent) end
		end
	elseif m == "baihu" then
		for _, v in ipairs(alive) do G.add(server, battle, v, { type = "MORALE", val = -3, turns = 2, tag = "aomChiTrueBaihu" }) end
	elseif m == "zhuque" then
		for _, h in ipairs(list) do if h.u:isAlive() and not machine(h.u) then G.ignite(server, battle, h.u, math.max(1, math.floor(h.hp / 5)), 2) end end
	elseif m == "xuanwu" then
		for _, v in ipairs(alive) do G.add(server, battle, v, { type = "STACKS_SPEED", val = -3, turns = 2, tag = "aomChiTrueXuanwu" }) end
		for _, v in ipairs(battle:getUnitsIf(function(v) return v:isAlive() and not v:isGhost() and not v:isTurret() and not battle:isHostile(unit, v) end)) do
			G.add(server, battle, v, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = 8, turns = 2, tag = "aomChiTrueXuanwu" })
		end
	elseif m == "qiongqi" then
		G.spell(server, battle, unit, "core:dispelHelpful", alive)
	elseif m == "taowu" then
		table.sort(alive, function(a, b) return a:getAvailableHealth() > b:getAvailableHealth() end)
		for i = 1, math.min(2, #alive) do      -- stun put at round start lasts only this round
			G.add(server, battle, alive[i], { type = "NOT_ACTIVE", val = 0, turns = 1, hidden = true })
			G.add(server, battle, alive[i], { type = "NO_RETALIATION", val = 0, turns = 1, hidden = true })
			G.add(server, battle, alive[i], { type = "AOM_CHI_STUNNED", val = 1, turns = 1 })
		end
	elseif m == "paoxiao" then
		local h = math.floor(total / 2)
		if h > 0 and unit:getAvailableHealth() < unit:getTotalHealth() then server:healUnit(battle, unit, h, ENUM.HealLevel.heal, ENUM.HealPower.permanent) end
	elseif m == "dijiang" then
		for _, v in ipairs(alive) do G.add(server, battle, v, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = -6, turns = 2, tag = "aomChiTrueDijiang" }) end
	end
	server:refreshBattleUnits(battle)
	G.log(server, battle, LOG[m], { G.name(unit) }, { total })
end
function Script:onBattleStart(server, battle, unit) self:fire(server, battle, unit) end
function Script:onRoundStart(server, battle, unit) self:fire(server, battle, unit) end
return Script
