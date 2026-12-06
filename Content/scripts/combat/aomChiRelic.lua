-- Battle effects of the Shenzhou relics: the artifact carries this script, the whole army of its hero has it; resolved only by the friendly "leader". mode picks the effect:
--   yutu  Jade Rabbit's Elixir: at each round start, the friendly stack that lost the most health heals val% of its full health.
--   feiwei Tail of the Fei (where the Fei goes, plague follows): at battle start and each round start, a random enemy stack is poisoned (the engine poison).
--   sanhuang Relics of the Three Sovereigns (fused) - Protection of the Three Sovereigns: at battle start the three most valuable friendly stacks each get one Sovereign's protection until the battle ends -
--            Fuxi: Attack +3, Speed +1; Nuwa: 20% less damage taken; Shennong: heals 10% of its full health at each round start.
--   shanhai  Classic of Mountains and Seas (fused) - Omens of Strange Beasts: at each round start a random strange beast appears with its "when seen...":
--            Dangkang (whole army heals 5%), Fei (all enemies poisoned), Bifang (a random enemy stack burns two rounds), Kui (all enemies Morale -1 one round), Jingwei (a random enemy stack slowed).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function act(self, server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) then return end
	local side = unit:getSide()
	if self.mode == "yutu" then
		local best, lost = nil, 0
		for _, u in ipairs(battle:getUnitsIf(function(x) return x:isAlive() and not x:isGhost() and not x:isTurret() and x:getSide() == side and not x:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
			local l = u:getTotalHealth() - u:getAvailableHealth()
			if l > lost then lost = l; best = u end
		end
		if not best then return end
		local hp = math.max(1, math.floor(best:getBaseAmount() * best:getMaxHealth() * (self.val or 10) / 100))
		server:healUnit(battle, best, hp, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
		if G.real(server) then G.anim(server, battle, { best }, G.FX.heal, true); server:refreshBattleUnits(battle); G.log(server, battle, 101, { G.name(best) }, {}) end
	elseif self.mode == "feiwei" then
		local list = battle:getUnitsIf(function(x) return G.foe(battle, unit, x) and not x:isTurret() and not x:hasBonuses({ type = "SIEGE_WEAPON" }) and x:isLiving() end)
		if #list == 0 then return end
		local t = list[server:rngInt(1, #list)]
		G.spell(server, battle, unit, "core:poison", { t })
		if G.real(server) then server:refreshBattleUnits(battle); G.log(server, battle, 102, { G.name(t) }, {}) end
	end
end
local function troops(battle, side, pred)
	return battle:getUnitsIf(function(x) return x:isAlive() and not x:isGhost() and not x:isTurret() and x:getSide() == side and not x:hasBonuses({ type = "SIEGE_WEAPON" }) and (pred == nil or pred(x)) end)
end
local function heal(server, battle, u, pct)
	local hp = math.max(1, math.floor(u:getBaseAmount() * u:getMaxHealth() * pct / 100))
	server:healUnit(battle, u, hp, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
end
local function sanhuangStart(server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) then return end
	local list = troops(battle, unit:getSide())
	table.sort(list, function(a, b) return a:getCount() * a:getCreature():getAIValue() > b:getCount() * b:getCreature():getAIValue() end)
	local names = {}
	if list[1] then
		G.add(server, battle, list[1], { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 3, tag = "aomChiShFuxi" })
		G.add(server, battle, list[1], { type = "STACKS_SPEED", val = 1, tag = "aomChiShFuxiSpd" })
	end
	if list[2] then G.add(server, battle, list[2], { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeAll", val = 20, tag = "aomChiShNvwa" }) end
	if list[3] then G.add(server, battle, list[3], { type = "AOM_CHI_SH_SHENNONG", val = 10, tag = "aomChiShShennong", hidden = true }) end
	for i = 1, 3 do names[i] = list[i] and G.name(list[i]) or "" end
	if G.real(server) and #list > 0 then server:refreshBattleUnits(battle); G.log(server, battle, 120 + math.min(#list, 3) - 1, names, {}) end
end
local OMENS = { "dangkang", "fei", "bifang", "kui", "jingwei" }
local function shanhai(server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) or not G.real(server) then return end
	local side = unit:getSide()
	local foes = battle:getUnitsIf(function(x) return G.foe(battle, unit, x) and not x:isTurret() and not x:hasBonuses({ type = "SIEGE_WEAPON" }) end)
	local o = OMENS[server:rngInt(1, #OMENS)]
	if o == "dangkang" then
		local mine = troops(battle, side)
		for _, u in ipairs(mine) do heal(server, battle, u, 5) end
		G.anim(server, battle, mine, G.FX.heal, true)
	elseif o == "fei" then
		local living = {}
		for _, u in ipairs(foes) do if u:isLiving() then living[#living + 1] = u end end
		for _, u in ipairs(living) do G.spell(server, battle, unit, "core:poison", { u }) end
	elseif o == "bifang" then
		if #foes == 0 then return end
		local t = foes[server:rngInt(1, #foes)]
		G.ignite(server, battle, t, math.max(10, math.floor(t:getAvailableHealth() * 5 / 100)), 2)
		G.anim(server, battle, { t }, G.FX.fire, true)
	elseif o == "kui" then
		for _, u in ipairs(foes) do G.add(server, battle, u, { type = "MORALE", val = -1, turns = 2, tag = "aomChiShKui" }) end
	elseif o == "jingwei" then
		if #foes == 0 then return end
		G.spell(server, battle, unit, "core:slow", { foes[server:rngInt(1, #foes)] })
	end
	server:refreshBattleUnits(battle)
	G.log(server, battle, ({ dangkang = 123, fei = 124, bifang = 125, kui = 126, jingwei = 127 })[o], {}, {})
end
function Script:onBattleStart(server, battle, unit)
	if self.mode == "feiwei" then act(self, server, battle, unit)
	elseif self.mode == "sanhuang" then sanhuangStart(server, battle, unit) end
end
function Script:onRoundStart(server, battle, unit)
	if self.mode == "sanhuang" then
		if unit:isAlive() and G.leader(battle, unit) then
			for _, u in ipairs(troops(battle, unit:getSide(), function(x) return x:hasBonuses({ type = "AOM_CHI_SH_SHENNONG" }) end)) do
				heal(server, battle, u, 10)
				if G.real(server) then G.anim(server, battle, { u }, G.FX.heal, true) end
			end
			server:refreshBattleUnits(battle)
		end
	elseif self.mode == "shanhai" then shanhai(server, battle, unit)
	else act(self, server, battle, unit) end
end
return Script
