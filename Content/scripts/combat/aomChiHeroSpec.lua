-- Creative specialties of Shenzhou heroes: BATTLE_EVENT_TRIGGER aomChiHeroSpec on the hero is passed to the whole army, one per stack; mode picks the specialty.
--   guangchengzi Heaven-Overturning Seal: at battle start strikes the enemy stack with most total health for 20 x hero level damage and stuns it 1 round
--   houyi        Shooting the Suns: at battle start fires nine arrows in turn at the enemy stacks, each 4 x hero level damage
--   suiren       Drilling Wood for Fire: the first active attack of each friendly stack sets the enemies hit on fire for 2 rounds (hero level x 3 per round)
--   xihe         Driving the Sun: whole army Speed +3 in round 1
--   kuafu        Chasing the Sun: the fastest friendly stack Speed +2 for the whole battle
--   tushan       Waiting for You: for 3 rounds after battle start whole army Luck +2, Morale +1
--   rongcheng    Making the Calendar: in rounds 1, 4, 7... (every three rounds) whole army Speed +1
--   wugang       Felling the Laurel: at each round start the most hurt friendly stack heals (10 + 5 per 5 levels)% of its health
-- hero level from AOM_CHI_HEROLV (TIMES_HERO_LEVEL on the hero). Once-per-battle effects are done only by the friendly "leader" (G.leader).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function lv(unit) return math.max(1, unit:getBonusesValue({ type = "AOM_CHI_HEROLV" })) end
local function foes(battle, unit)
	return battle:getUnitsIf(function(v) return G.foe(battle, unit, v) and not v:isTurret() end)
end
local function mine(battle, unit)
	return battle:getUnitsIf(function(v) return v:isAlive() and not v:isGhost() and not v:isTurret() and not battle:isHostile(unit, v)
		and not v:hasBonuses({ type = "SIEGE_WEAPON" }) end)
end

function Script:onBattleStart(server, battle, unit)
	if not unit:isAlive() then return end
	local m = self.mode
	if m == "xihe" then
		G.add(server, battle, unit, { type = "STACKS_SPEED", val = 3, turns = 1, tag = "aomChiXihe" })
	elseif m == "rongcheng" then
		G.add(server, battle, unit, { type = "STACKS_SPEED", val = 1, turns = 1, tag = "aomChiRongcheng" })
		G.add(server, battle, unit, { type = "AOM_CHI_RC", val = 1, hidden = true })
	elseif m == "tushan" then
		G.addGroup(server, battle, unit, { { type = "LUCK", val = 2, turns = 3, tag = "aomChiTushan" },
			{ type = "MORALE", val = 1, turns = 3, tag = "aomChiTushan" } })
	elseif m == "kuafu" then
		local best = nil
		for _, v in ipairs(mine(battle, unit)) do
			if best == nil or v:getBonusesValue({ type = "STACKS_SPEED" }) > best:getBonusesValue({ type = "STACKS_SPEED" }) or (v:getBonusesValue({ type = "STACKS_SPEED" }) == best:getBonusesValue({ type = "STACKS_SPEED" }) and v:unitID() < best:unitID()) then best = v end
		end
		if best ~= nil and best:unitID() == unit:unitID() then
			G.add(server, battle, unit, { type = "STACKS_SPEED", val = 2, tag = "aomChiKuafu" })
			G.log(server, battle, 43, { G.name(unit) }, {})
		end
	end
	if not G.leader(battle, unit) then return end
	if m == "guangchengzi" then
		local t, hp = nil, -1
		for _, v in ipairs(foes(battle, unit)) do
			if v:getAvailableHealth() > hp then t, hp = v, v:getAvailableHealth() end
		end
		if t == nil then return end
		local d = G.hurt(server, battle, { { u = t, hp = 20 * lv(unit) } })
		G.anim(server, battle, { t }, G.FX.hit, true)
		if t:isAlive() then G.stun(server, battle, t, 1, "AOM_CHI_STUNNED") end
		server:refreshBattleUnits(battle)
		G.log(server, battle, 42, { G.name(t) }, { d })
	elseif m == "houyi" then
		local list = foes(battle, unit)
		if #list == 0 then return end
		local per, hits, total = 4 * lv(unit), {}, 0
		for i = 1, 9 do
			local alive = {}
			for _, v in ipairs(list) do if v:isAlive() then alive[#alive + 1] = v end end
			if #alive == 0 then break end
			local t = alive[(i - 1) % #alive + 1]
			total = total + G.hurt(server, battle, { { u = t, hp = per } }); hits[#hits + 1] = t
		end
		G.anim(server, battle, hits, G.FX.fire, true)
		server:refreshBattleUnits(battle)
		G.log(server, battle, 44, {}, { total })
	end
end

function Script:onRoundStart(server, battle, unit)      -- from round 2
	local m = self.mode
	if m == "rongcheng" then
		if not unit:isAlive() then return end
		local n = unit:getBonusesValue({ type = "AOM_CHI_RC" }) + 1
		G.drop(server, battle, unit, "AOM_CHI_RC")
		G.add(server, battle, unit, { type = "AOM_CHI_RC", val = n, hidden = true })
		if n % 3 == 1 then G.add(server, battle, unit, { type = "STACKS_SPEED", val = 1, turns = 1, tag = "aomChiRongcheng" }) end
	elseif m == "wugang" then
		if not G.leader(battle, unit) then return end
		local best, miss = nil, 0
		for _, v in ipairs(mine(battle, unit)) do
			local d = v:getBaseAmount() * v:getMaxHealth() - v:getAvailableHealth()
			if d > miss then best, miss = v, d end
		end
		if best == nil then return end
		local pct = 10 + 5 * math.floor(lv(unit) / 5)
		local hp = math.min(miss, math.max(1, math.floor(best:getBaseAmount() * best:getMaxHealth() * pct / 100)))
		server:healUnit(battle, best, hp, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
		G.anim(server, battle, { best }, G.FX.heal, true)
		server:refreshBattleUnits(battle)
		G.log(server, battle, 113, { G.name(best) }, { hp })
	end
end

function Script:onAfterAttack(server, battle, unit, other, payload)
	if self.mode ~= "suiren" or not G.first(payload) or unit:hasBonuses({ type = "AOM_CHI_SUIREN_USED" }) then return end
	G.add(server, battle, unit, { type = "AOM_CHI_SUIREN_USED", val = 1, hidden = true })
	local dmg, lit = 3 * lv(unit), {}
	for _, t in ipairs(payload.targets or {}) do
		if G.foe(battle, unit, t.unit) and (t.damage or 0) > 0 and G.ignite(server, battle, t.unit, dmg, 2) then lit[#lit + 1] = t.unit end
	end
	if #lit == 0 then return end
	G.anim(server, battle, lit, G.FX.fire, true)
	for _, u in ipairs(lit) do G.log(server, battle, 4, { G.name(u) }, { dmg, 2 }) end
end
return Script
