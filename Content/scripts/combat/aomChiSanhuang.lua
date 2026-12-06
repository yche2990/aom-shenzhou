-- Way of the Three Sovereigns (Shenzhou faction skill one): the whole army of every Shenzhou hero carries this script; by hero class (hidden AOM_CHI_GODN: 1 Fuxi 2 Nuwa 3 Shennong) one system runs,
-- skill level in the hidden AOM_CHI_SH_LV (0-3, 0 when not learned). One side's state is kept in hidden bonuses on every friendly stack (changed for the whole side at once).
--   Fuxi - Yin-Yang Trigrams: friendly active attacks, shots and spells record yang lines, defend, wait, retaliation and healing or resurrection spells record yin lines; the yin-yang difference (AOM_CHI_SH_YY - 6) is in -6..+6.
--     three lines form a trigram that works for one round at once (Qian Morale +1, Kun Defense +2, Zhen lightning on a random enemy stack, Xun Speed +1, Kan fastest enemy stack Speed -2, Li strongest enemy stack burns, Gen weakest friendly stack takes half damage, Dui whole army heals).
--     strong yang (difference >= 3) Attack +2, Defense -1; strong yin (<= -3) Defense +2, Speed -1, heals at each round start; balance (-2..+2) trigram effects +50%. At +-6 extremes turn back: extreme yang one more retaliation for all, extreme yin whole army heals, then back to zero.
--     from Basic: when flipping the last line of a new trigram makes a pure hexagram with the previous trigram, the line flips by itself (1/2/3 times per battle); two trigrams in a row form a hexagram (1/2/3 times per battle, Wisdom +1):
--     each trigram works on its own targets (friendly trigrams on our side, hostile ones on the enemy), effect x1.5 for two rounds; pure hexagrams (two equal trigrams) x2 on the whole field.
--     the 12 named hexagrams (8 pure + Tai, Pi, Jiji, Weiji) have their own extra effects, see NAMED below.
--   Nuwa - 28 Mansions: Azure Dragon (attacks of flying or ranged stacks), Black Tortoise (defending, being hurt), White Tiger (melee kills), Vermilion Bird (spells) record merits, every 2 merits light one mansion of that quarter;
--     up to 2/4/6/8 mansions per battle; when full, the Symbol of the quarter with most lit mansions comes (count = hero level / 10, at least 1; Advanced +25%, Expert +50%), leaves after 3 rounds.
--     Moulding Clay: the first time a friendly stack (not a summon) dies, a stack of Clay Men (hero level x 3) is added and crumbles after 3 rounds.
--   Shennong - Herbs Save the Dying: plants 1/2/3/4 herbs on the friendly half at battle start; friendly stacks standing on a herb at a round start heal (hero level x 3, Expert +50%) and take no ranged damage this round,
--     enemies standing on it trample it. From Basic, when a friendly stack (not a summon) dies, 15% of its size comes back from the soul seed at the next round start (First Aid +50%); from Advanced, poison on friendly stacks standing on a herb is tasted out and becomes Attack +2.
--   Descent of the Three Sovereigns (Expert): at the start of round 3 all three systems fire together: the last trigram again (effect x2, 3 rounds), a random Symbol for 3 rounds, the whole army heals and 3 more herbs are planted.
--   Heaven-Human Resonance (faction skill two): each god power cast by the friendly hero moves its system one step (Fuxi one more yang line, Nuwa one more merit, Shennong one more herb): see M.advance, called by the effect scripts of the god powers.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local HERB = "aom/chi/fx/obHerb.json"
local GUA = { [7] = "Qian", [0] = "Kun", [1] = "Zhen", [6] = "Xun", [2] = "Kan", [5] = "Li", [4] = "Gen", [3] = "Dui" }      -- three lines from bottom to top: line 1 is the lowest bit
local function GT(bits) return "core.bonus.AOM_CHI_LOG.description." .. (900 + bits) end
local ORDER = { 7, 0, 1, 6, 2, 5, 4, 3 }
local P2, P8 = { 1, 2, 4 }, { 1, 8, 64, 512 }
local NAMED
local linkGua      -- links between gods: after a trigram is formed, see "links between gods" at the end of the file
local hud      -- trigram altar / star chart

-- ---------- one side's state
-- one side's state is kept on every stack of that side (dead ones too, so the state is not lost when stacks die; newly summoned ones have none, which does not matter when taking the maximum)
local function own(battle, side) return battle:getUnitsIf(function(u) return not u:isTurret() and u:getSide() == side end) end
local function get(battle, side, t)
	local v = 0
	for _, u in ipairs(own(battle, side)) do v = math.max(v, u:getBonusesValue({ type = t })) end
	return v
end
local function set(server, battle, side, t, v)
	for _, u in ipairs(own(battle, side)) do
		G.drop(server, battle, u, t)
		if v > 0 then G.add(server, battle, u, { type = t, val = v, hidden = true }) end
	end
end
local FORCE0 = false      -- Union of the Three Teachings: borrowed systems count at the lowest level (not learned)
local function lv(battle, side) if FORCE0 then return 0 end return math.min(3, get(battle, side, "AOM_CHI_SH_LV")) end
local function god(battle, side) return get(battle, side, "AOM_CHI_GODN") end
local function heroLv(battle, side) return math.max(1, get(battle, side, "AOM_CHI_HEROLV")) end
local function foes(battle, side) return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and u:getSide() ~= side and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end) end
local function mine(battle, side) return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and u:getSide() == side and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end) end
local function heal(server, battle, u, v)
	if v > 0 and u:getAvailableHealth() < u:getTotalHealth() then server:healUnit(battle, u, v, ENUM.HealLevel.heal, ENUM.HealPower.permanent) return true end
	return false
end

-- ---------- Fuxi: trigrams
local function gua(server, battle, side, g, k, turns, field)
	-- k: effect multiplier; turns: rounds; field: pure hexagram works on the whole field (each side gets the side that favours it)
	local L, T = heroLv(battle, side), turns + 1
	if (g == 1 or g == 6) and get(battle, side, "AOM_CHI_KIN_GOUMANG") > 0 then k = k * 2 end      -- link between gods: Goumang is Fuxi's assistant god, Zhen and Xun doubled
	local real = G.real(server)
	local my, en = mine(battle, side), foes(battle, side)
	local fx, aff = {}, 0
	local function addAll(list, b)
		for _, u in ipairs(list) do
			local c = {}; for x, y in pairs(b) do c[x] = y end
			c.fxkey = c.fxkey or ((field and "GUAF" or "GUA") .. g); c.icon = c.icon or ("gua" .. g)      -- the creature window shows the trigram name and sign (names use the display types AOM_CHI_FX_GUA*)
			if c.turns and u:getSide() == side and (u:getCreature():getJsonKey()):find("aomChiQilin") then c.turns = c.turns + 1 end      -- link: the qilin gets one more round
			G.add(server, battle, u, c); fx[#fx + 1] = u; aff = aff + 1
		end
	end
	local function strongest(list) local b = nil; for _, u in ipairs(list) do if b == nil or u:getAvailableHealth() > b:getAvailableHealth() then b = u end end; return b end
	local function fastest(list) local b = nil; for _, u in ipairs(list) do if b == nil or u:getBonusesValue({ type = "STACKS_SPEED" }) > b:getBonusesValue({ type = "STACKS_SPEED" }) then b = u end end; return b end
	local function weakest(list) local b = nil; for _, u in ipairs(list) do if b == nil or u:getAvailableHealth() < b:getAvailableHealth() then b = u end end; return b end
	if g == 7 then addAll(my, { type = "MORALE", val = math.max(1, math.floor(k)), turns = T, tag = "aomChiGua" })
	elseif g == 0 then addAll(my, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = math.floor(2 * k + 0.5), turns = T, tag = "aomChiGua" })
	elseif g == 6 then addAll(my, { type = "STACKS_SPEED", val = math.max(1, math.floor(k)), turns = T, tag = "aomChiGua" })
	elseif g == 3 then for _, u in ipairs(my) do if heal(server, battle, u, math.floor(3 * L * k)) then fx[#fx + 1] = u; aff = aff + 1 end end
	elseif g == 4 then local t = field and my or { weakest(my) }; addAll(t, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeAll", val = math.min(75, math.floor(50 * k)), turns = T, tag = "aomChiGua" })
	elseif g == 2 then local t = field and en or { fastest(en) }; addAll(t, { type = "STACKS_SPEED", val = -math.floor(2 * k + 0.5), turns = T, tag = "aomChiGua" })
	elseif g == 5 then
		local t = field and en or { strongest(en) }
		for _, u in ipairs(t) do if G.ignite(server, battle, u, math.floor(3 * L * k), turns + 1) then fx[#fx + 1] = u; aff = aff + 1 end end
	elseif g == 1 then
		local t = field and en or { en[server:rngInt(1, math.max(1, #en))] }
		for _, u in ipairs(t) do
			if u and not G.immune(u, "air") then fx[#fx + 1] = u; aff = aff + 1 end
		end
		if real then G.anim(server, battle, fx, G.FX.bolt, true) end
		for _, u in ipairs(fx) do G.hurt(server, battle, { { u = u, hp = math.floor(5 * L * k) } }) end
		fx = {}
	end
	-- link between pantheons: the eight trigrams and the five elements (Qian Dui Metal, Zhen Xun Wood, Kan Water, Li Fire, Kun Gen Earth). Friendly stacks with the matching Five Elements tag (WUXING_TAG_* of Xanadu and Retreat; skipped when not installed)
	-- get another share of the trigram: Qian Morale +1, Kun Defense +2, Xun Speed +1, Dui heals once more, Gen 25% less damage; Zhen, Kan, Li (trigrams on the enemy) Attack +2.
	local WX = { [7] = "WUXING_TAG_METAL", [3] = "WUXING_TAG_METAL", [1] = "WUXING_TAG_WOOD", [6] = "WUXING_TAG_WOOD", [2] = "WUXING_TAG_WATER", [5] = "WUXING_TAG_FIRE", [0] = "WUXING_TAG_EARTH", [4] = "WUXING_TAG_EARTH" }
	local wx = {}
	for _, u in ipairs(my) do
		local ok, r = pcall(function() return u:hasBonuses({ type = WX[g] }) end)
		if ok and r then wx[#wx + 1] = u end
	end
	if #wx > 0 then
		local nm, ic = "GUAWX" .. g, "gua" .. g
		local function wxAdd(b) for _, u in ipairs(wx) do b.fxkey = nm; b.icon = ic; b.tag = "aomChiGuaWx"; b.turns = T; G.add(server, battle, u, b); fx[#fx + 1] = u end end
		if g == 7 then wxAdd({ type = "MORALE", val = 1 })
		elseif g == 0 then wxAdd({ type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = 2 })
		elseif g == 6 then wxAdd({ type = "STACKS_SPEED", val = 1 })
		elseif g == 3 then for _, u in ipairs(wx) do if heal(server, battle, u, math.floor(3 * L * k)) then fx[#fx + 1] = u end end
		elseif g == 4 then wxAdd({ type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeAll", val = 25 })
		else wxAdd({ type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 2 }) end
		if real then G.log(server, battle, 135, { GT(g) }, { #wx }) end
	end
	-- for 3 rounds after the Five Elements and Eight Trigrams ultimate (of the second Tarnum of Shenzhou, submod compat-aom-shenzhou-wuxing), each trigram puts a blight of its element on the strongest enemy stack
	local okL, wxLeft = true, get(battle, side, "AOM_CHI_WXBG_LEFT")      -- bonus type defined in this mod (the submod only uses it)
	if okL and wxLeft > 0 and #my > 0 and #en > 0 then
		local SPX = { [7] = "Metal", [3] = "Metal", [1] = "Wood", [6] = "Wood", [2] = "Water", [5] = "Fire", [0] = "Earth", [4] = "Earth" }
		local CNX = { Metal = GT(20), Wood = GT(21), Water = GT(22), Fire = GT(23), Earth = GT(24) }      -- element names use text ids 920-924
		local t = strongest(en)
		if t and LIBRARY:getSpellByName("xanadu:wuXingDebuff" .. SPX[g]) then
			G.spell(server, battle, my[1], "xanadu:wuXingDebuff" .. SPX[g], { t })
			if real then G.log(server, battle, 144, { GT(g), G.name(t), CNX[SPX[g]] }, {}) end
		end
	end
	if real then
		if #fx > 0 then G.anim(server, battle, fx, G.FX.gold, true) end
		server:refreshBattleUnits(battle)
	end
	return aff
end
local function yyApply(server, battle, side, diff)
	for _, u in ipairs(own(battle, side)) do G.dropTag(server, battle, u, "aomChiYY") end
	local th = get(battle, side, "AOM_CHI_TQ_FXQ") > 0 and 4 or 3      -- Fuxi's Zither: the balance range widened to -3..+3
	if diff >= th then
		for _, u in ipairs(mine(battle, side)) do
			G.addGroup(server, battle, u, { { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 2, tag = "aomChiYY" },
				{ type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = -1, tag = "aomChiYY" } })
		end
	elseif diff <= -th then
		for _, u in ipairs(mine(battle, side)) do
			G.addGroup(server, battle, u, { { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = 2, tag = "aomChiYY" },
				{ type = "STACKS_SPEED", val = -1, tag = "aomChiYY" } })
		end
	end
end
-- 12 named hexagrams (lower trigram x 8 + upper trigram). Pure hexagrams first have the x2 whole-field effect, Tai, Pi, Jiji and Weiji first have the normal hexagram effect (two trigrams x1.5, two rounds), then their own effect; dbl = the doubling left by Weiji:
--   Qian for Heaven (Unceasing Strength): whole army Attack +3, two rounds
--   Kun for Earth (Virtue Carries All): whole army takes 25% less damage, two rounds
--   Zhen for Thunder (Thunder Startles a Hundred Miles): the two enemy stacks with most health stunned one round
--   Xun for Wind (Following the Wind): whole army flies, two rounds
--   Kan for Water (Doubled Danger): all enemies Defense -4, two rounds
--   Li for Fire (Brightness Doubled): negative spells removed from the whole army, Luck +1 two rounds
--   Gen for Mountain (Keeping Still): all enemies cannot retaliate for two rounds
--   Dui for Lake (Joyous Lakes): every friendly stack (not summons) resurrects a quarter of its losses in this battle
--   Tai, Peace (Qian below, Kun above): friendly spell buffs last 2 rounds longer; Qian and Kun x2 on our side for two rounds (Morale +2, Defense +4); whole army Luck +1 two rounds (all doubled again when doubled)
--   Pi, Standstill (Kun below, Qian above): removes all spell buffs from the enemy; with nothing to remove all enemies Attack -2 two rounds (-4 when doubled)
--   Jiji, After Completion (Li below, Kan above): every friendly stack (not summons) heals and resurrects half of its losses in this battle (all when doubled)
--   Weiji, Before Completion (Kan below, Li above): the next hexagram is doubled, this one does not use up a hexagram
--   with small losses, Jiji heals each stack at least hero level x 5
local function positiveSpell(b)
	if b:getSource() ~= ENUM.BonusSource.spellEffect then return false end
	local id = b:getSourceID()
	local sp = LIBRARY:getSpellByName(id) or LIBRARY:getSpellByName("core:" .. id)
	return sp ~= nil and sp:isPositive()
end
NAMED = {}
NAMED[7 * 8 + 0] = function(server, battle, side, dbl)      -- Tai: heaven and earth meet and all things flow
	-- spell buffs last 2 rounds longer; Qian (morale) and Kun (defense) both on our side, x2 for two rounds; whole army Luck +1 two rounds
	local k = dbl and 4 or 2
	gua(server, battle, side, 7, k, 2, false)
	gua(server, battle, side, 0, k, 2, false)
	for _, u in ipairs(mine(battle, side)) do G.add(server, battle, u, { type = "LUCK", val = 1, turns = 3, tag = "aomChiTai" }) end
	local add, n = dbl and 4 or 2, 0
	for _, u in ipairs(mine(battle, side)) do
		local list = u:getBonuses({}):filter(function(b) return positiveSpell(b) and b:getTurnsRemain() > 0 end)
		local keep = {}
		for i = 1, list:size() do
			local b = list:getBonus(i)
			keep[#keep + 1] = { type = b:getType(), subtype = b:getSubtype(), val = b:getVal(), valueType = b:getValType(), sourceType = b:getSource(), sourceID = b:getSourceID(),
				duration = ENUM.BonusDuration.nTurns, turns = b:getTurnsRemain() + add, stacking = b:getStacking() }
		end
		if #keep > 0 then
			server:removeUnitBonuses(battle, u, list)
			for _, d in ipairs(keep) do
				if d.subtype == "" or d.subtype == "none" then d.subtype = nil end
				server:addUnitBonus(battle, u, d, false)
			end
			n = n + 1
		end
	end
	if G.real(server) then G.anim(server, battle, mine(battle, side), G.FX.gold, true); server:refreshBattleUnits(battle); G.log(server, battle, 89, {}, { n, add }) end
end
NAMED[0 * 8 + 7] = function(server, battle, side, dbl)      -- Pi
	local n = 0
	for _, u in ipairs(foes(battle, side)) do
		local list = u:getBonuses({}):filter(function(b) return positiveSpell(b) end)
		if list:size() > 0 then server:removeUnitBonuses(battle, u, list); n = n + 1 end
	end
	if n == 0 then      -- nothing to remove (most likely against neutral monsters): all enemies Attack -2 (-4 when doubled), two rounds
		local v = dbl and 4 or 2
		for _, u in ipairs(foes(battle, side)) do G.add(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = -v, turns = 3, tag = "aomChiPi" }) end
		if G.real(server) then G.anim(server, battle, foes(battle, side), G.FX.rot, true); server:refreshBattleUnits(battle); G.log(server, battle, 93, {}, { v }) end
		return
	end
	if G.real(server) then G.anim(server, battle, foes(battle, side), G.FX.rot, true); server:refreshBattleUnits(battle); G.log(server, battle, 90, {}, { n }) end
end
NAMED[5 * 8 + 2] = function(server, battle, side, dbl)      -- Jiji
	local total, fx = 0, {}
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:getSide() == side and not u:isGhost() and not u:isTurret() and not u:copy():isSummoned() and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
		local lost = u:getBaseAmount() * u:getMaxHealth() - u:getAvailableHealth()
		local v = math.max(math.floor(lost * (dbl and 1 or 0.5)), math.min(lost, 5 * heroLv(battle, side)))      -- with small losses heals at least hero level x 5
		if v > 0 then server:healUnit(battle, u, v, ENUM.HealLevel.resurrect, ENUM.HealPower.permanent); total = total + v; if u:isAlive() then fx[#fx + 1] = u end end
	end
	if G.real(server) then G.anim(server, battle, fx, G.FX.revive, true); server:refreshBattleUnits(battle); G.log(server, battle, 91, {}, { total }) end
end
NAMED[2 * 8 + 5] = function(server, battle, side, dbl)      -- Weiji
	set(server, battle, side, "AOM_CHI_SH_DOUBLE", 1)
	set(server, battle, side, "AOM_CHI_SH_CHONG", math.max(0, get(battle, side, "AOM_CHI_SH_CHONG") - 1))      -- Weiji does not use up a hexagram
	if G.real(server) then G.log(server, battle, 92, {}, {}) end
end

-- ---------- own effects of the pure hexagrams (each of the 12 named hexagrams has its own effect)
local function pureLog(server, battle, line, nums) if G.real(server) then server:refreshBattleUnits(battle); G.log(server, battle, line, {}, nums or {}) end end
NAMED[7 * 8 + 7] = function(server, battle, side, dbl)      -- Qian for Heaven
	local v = dbl and 6 or 3
	for _, u in ipairs(mine(battle, side)) do G.add(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = v, turns = 3, tag = "aomChiPure", fxkey = "PURE7", icon = "gua7" }) end
	if G.real(server) then G.anim(server, battle, mine(battle, side), G.FX.gold, true) end
	pureLog(server, battle, 145, { v })
end
NAMED[0 * 8 + 0] = function(server, battle, side, dbl)      -- Kun for Earth
	local v = dbl and 50 or 25
	for _, u in ipairs(mine(battle, side)) do G.add(server, battle, u, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeAll", val = v, turns = 3, tag = "aomChiPure", fxkey = "PURE0", icon = "gua0" }) end
	if G.real(server) then G.anim(server, battle, mine(battle, side), G.FX.gold, true) end
	pureLog(server, battle, 146, { v })
end
NAMED[1 * 8 + 1] = function(server, battle, side, dbl)      -- Zhen for Thunder
	local en = foes(battle, side); table.sort(en, function(a, b) return a:getAvailableHealth() > b:getAvailableHealth() end)
	local n, fx = dbl and 4 or 2, {}
	for i = 1, math.min(n, #en) do G.stun(server, battle, en[i], 1, "AOM_CHI_STUNNED"); fx[#fx + 1] = en[i] end
	if G.real(server) then G.anim(server, battle, fx, G.FX.bolt, true) end
	pureLog(server, battle, 147, { #fx })
end
NAMED[6 * 8 + 6] = function(server, battle, side, dbl)      -- Xun for Wind
	for _, u in ipairs(mine(battle, side)) do
		local fly = { type = "FLYING", val = 0, turns = 3, tag = "aomChiPure", fxkey = "PURE6", icon = "gua6" }
		if dbl then G.addGroup(server, battle, u, { fly, { type = "STACKS_SPEED", val = 2, turns = 3, tag = "aomChiPure", fxkey = "PURE6", icon = "gua6" } })
		else G.add(server, battle, u, fly) end
	end
	pureLog(server, battle, 148, {})
end
NAMED[2 * 8 + 2] = function(server, battle, side, dbl)      -- Kan for Water
	local v = dbl and 8 or 4
	for _, u in ipairs(foes(battle, side)) do G.add(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = -v, turns = 3, tag = "aomChiPure", fxkey = "PURE2", icon = "gua2" }) end
	if G.real(server) then G.anim(server, battle, foes(battle, side), G.FX.rot, true) end
	pureLog(server, battle, 149, { v })
end
NAMED[5 * 8 + 5] = function(server, battle, side, dbl)      -- Li for Fire
	local n = 0
	for _, u in ipairs(mine(battle, side)) do
		local neg = u:getBonuses({ sourceType = ENUM.BonusSource.spellEffect }):filter(function(b)
			local sp = LIBRARY:getSpellByName(b:getSourceID()) or LIBRARY:getSpellByName("core:" .. b:getSourceID())
			return sp ~= nil and sp:isNegative()
		end)
		if neg:size() > 0 then server:removeUnitBonuses(battle, u, neg); n = n + 1 end
		G.add(server, battle, u, { type = "LUCK", val = dbl and 2 or 1, turns = 3, tag = "aomChiPure", fxkey = "PURE5", icon = "gua5" })
	end
	if G.real(server) then G.anim(server, battle, mine(battle, side), G.FX.heal, true) end
	pureLog(server, battle, 150, { n })
end
NAMED[4 * 8 + 4] = function(server, battle, side, dbl)      -- Gen for Mountain
	for _, u in ipairs(foes(battle, side)) do G.add(server, battle, u, { type = "NO_RETALIATION", val = 0, turns = dbl and 4 or 3, tag = "aomChiPure", fxkey = "PURE4", icon = "gua4" }) end
	pureLog(server, battle, 151, { dbl and 3 or 2 })
end
NAMED[3 * 8 + 3] = function(server, battle, side, dbl)      -- Dui for Lake
	local total, fx = 0, {}
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:getSide() == side and not u:isGhost() and not u:isTurret() and not u:copy():isSummoned() and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
		local lost = u:getBaseAmount() * u:getMaxHealth() - u:getAvailableHealth()
		local v = math.floor(lost * (dbl and 0.5 or 0.25))
		if v > 0 then server:healUnit(battle, u, v, ENUM.HealLevel.resurrect, ENUM.HealPower.permanent); total = total + v; if u:isAlive() then fx[#fx + 1] = u end end
	end
	if G.real(server) then G.anim(server, battle, fx, G.FX.revive, true) end
	pureLog(server, battle, 152, { total })
end

--- record a line (yang = true for yang)
local function yao(server, battle, side, yang)
	local L = lv(battle, side)
	local diff = (get(battle, side, "AOM_CHI_SH_YY") > 0 and get(battle, side, "AOM_CHI_SH_YY") or 7) - 7
	diff = diff + (yang and 1 or -1)
	local real = G.real(server)
	if diff >= 6 or diff <= -6 then      -- extremes turn back
		for _, u in ipairs(mine(battle, side)) do
			if diff > 0 then G.add(server, battle, u, { type = "ADDITIONAL_RETALIATION", val = 1, turns = 2, tag = "aomChiYYBurst" })
			else heal(server, battle, u, 5 * heroLv(battle, side)) end
		end
		if real then G.sideFx(server, battle, side, "taiji"); G.log(server, battle, diff > 0 and 55 or 56, {}, {}); server:refreshBattleUnits(battle) end
		diff = 0
	end
	set(server, battle, side, "AOM_CHI_SH_YY", diff + 7)
	yyApply(server, battle, side, diff)
	local s = get(battle, side, "AOM_CHI_SH_YAO"); local n, bits = math.floor(s / 8), s % 8
	if yang then bits = bits + P2[n + 1] end
	n = n + 1
	if n < 3 then set(server, battle, side, "AOM_CHI_SH_YAO", n * 8 + bits); return end
	set(server, battle, side, "AOM_CHI_SH_YAO", 0)
	local last = get(battle, side, "AOM_CHI_SH_LAST") - 1
	local wis = get(battle, side, "AOM_CHI_SH_WIS")
	-- changing line: flip the last line when that makes a pure hexagram
	if L >= 1 and last >= 0 and bits ~= last and ((bits >= 4) and (bits - 4) or (bits + 4)) == last and get(battle, side, "AOM_CHI_SH_FLIP") < L and get(battle, side, "AOM_CHI_SH_CHONG") < L + wis then
		bits = last; set(server, battle, side, "AOM_CHI_SH_FLIP", get(battle, side, "AOM_CHI_SH_FLIP") + 1)
		if real then G.log(server, battle, 57, {}, {}) end
	end
	local hw = get(battle, side, "AOM_CHI_TQ_FXQ") > 0 and 3 or 2
	local k = (diff >= -hw and diff <= hw) and 1.5 or 1.0
	if L >= 1 and last >= 0 and get(battle, side, "AOM_CHI_SH_CHONG") < L + wis then      -- hexagram
		set(server, battle, side, "AOM_CHI_SH_CHONG", get(battle, side, "AOM_CHI_SH_CHONG") + 1)
		set(server, battle, side, "AOM_CHI_SH_LAST", 0)
		local dbl = get(battle, side, "AOM_CHI_SH_DOUBLE") > 0      -- left by Weiji: this hexagram is doubled
		if dbl then set(server, battle, side, "AOM_CHI_SH_DOUBLE", 0); k = k * 2 end
		local named = NAMED[last * 8 + bits]
		if real then G.screen(server, battle, "Hex" .. last .. bits) end      -- hexagram full screen: six lines fall, lower and upper trigrams, the name
		if named and last == bits then      -- named pure hexagram: first the x2 whole-field effect, then its own effect
			gua(server, battle, side, bits, k * 2, 2, true)
			if real then G.log(server, battle, 58, { GT(bits) }, {}) end
			named(server, battle, side, dbl)
		elseif named then      -- named hexagram: first the normal hexagram effect (two trigrams x1.5, two rounds), then its own effect, so it is never weaker than a normal hexagram
			gua(server, battle, side, bits, k * 1.5, 2, false)
			gua(server, battle, side, last, k * 1.5, 2, false)
			named(server, battle, side, dbl)
		elseif last == bits then
			gua(server, battle, side, bits, k * 2, 2, true)
			if real then G.log(server, battle, 58, { GT(bits) }, {}) end
		else
			gua(server, battle, side, bits, k * 1.5, 2, false)      -- lower trigram (the first one is kept in last, the later one is above): our side
			gua(server, battle, side, last, k * 1.5, 2, false)
			if real then G.log(server, battle, 59, { GT(last), GT(bits) }, {}) end
		end
	else
		set(server, battle, side, "AOM_CHI_SH_LAST", bits + 1)
		gua(server, battle, side, bits, k, 1, false)
		if real then G.sideFx(server, battle, side, "gua" .. bits); G.log(server, battle, 60, { GT(bits) }, {}) end
	end
	set(server, battle, side, "AOM_CHI_SH_GUA", bits + 1)
	linkGua(server, battle, side, bits)
end

-- ---------- Nuwa: 28 Mansions
local QUAD = { "aom-shenzhou:aomChiQinglong", "aom-shenzhou:aomChiXuanwu", "aom-shenzhou:aomChiBaihu", "aom-shenzhou:aomChiZhuque" }
local QN = { "Azure Dragon", "Black Tortoise", "White Tiger", "Vermilion Bird" }
local function QT(q) return "core.bonus.AOM_CHI_LOG.description." .. (910 + q) end      -- names of the Symbols and trigrams in the battle log are passed as text ids (passing CJK text directly makes the client report Unable to find localization)
local function digit(v, q) return math.floor(v / P8[q]) % 8 end
local function summonBeast(server, battle, side, q, count, turns)
	local c = LIBRARY:getCreatureByName(QUAD[q])
	if c == nil or count <= 0 then return end
	local pos = battle:getAvailableHex(c, side, nil)
	if not pos or not pos:isValid() then return end
	local born = G.birth(server, battle, c, side, pos)      -- the Symbol's own appearing animation (group 30)
	server:addUnit(battle, { count = count, type = c, side = side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then
		server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiGpLeave", val = 1, hidden = true, stacking = "aomChiGpLeave",
			sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.oneBattle, addInfo = { left = turns } }, false)
		server:addUnitBonus(battle, u, { type = "AOM_CHI_GP_LEAVE", val = turns, sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber,
			duration = ENUM.BonusDuration.oneBattle, stacking = "aomChiGpLeaveMark" }, false)
		if G.real(server) and not born then server:showBattleAnimation(battle, { { unit = u } }, "aom/chi/fx/spYinglong.json", "aom/chi/sp_aomChiGpYinglong.ogg", 1.0, true) end
	end
	server:refreshBattleUnits(battle)
	if G.real(server) then G.log(server, battle, 61, { QT(q) }, { count }) end
	if god(battle, side) == 2 and get(battle, side, "AOM_CHI_KIN_C1") > 0 then      -- link between gods: when Nuwa calls a Symbol, Fuxi sends a "Qian" trigram
		gua(server, battle, side, 7, 1, 1, false)
		if G.real(server) then G.log(server, battle, 104, {}, {}) end
	end
end
local function beastCount(battle, side)
	local L = lv(battle, side)
	local n = math.max(1, math.floor(heroLv(battle, side) / 10))
	return math.max(1, math.floor(n * (L >= 3 and 1.5 or (L >= 2 and 1.25 or 1)) + 0.5))
end
local function deed(server, battle, side, q)
	local cap = 2 * (lv(battle, side) + 1)
	local lit = get(battle, side, "AOM_CHI_SH_LIT"); local total = 0
	for i = 1, 4 do total = total + digit(lit, i) end
	if total >= cap then return end
	local d = get(battle, side, "AOM_CHI_SH_DEED") + P8[q]
	if digit(d, q) >= 2 then
		d = d - 2 * P8[q]
		for _ = 1, (get(battle, side, "AOM_CHI_TQ_NWS") > 0 and 2 or 1) do      -- Nuwa Stone: one more mansion lit each time
			if digit(lit, q) < 7 and total < cap then lit = lit + P8[q]; total = total + 1 end
		end
		set(server, battle, side, "AOM_CHI_SH_LIT", lit)
		if G.real(server) then G.sideFx(server, battle, side, "su" .. q .. "_" .. math.max(1, digit(lit, q))); G.log(server, battle, 62, { QT(q) }, { digit(lit, q), total, cap }) end
		if total >= cap then
			local best = 1
			for i = 2, 4 do if digit(lit, i) > digit(lit, best) then best = i end end
			summonBeast(server, battle, side, best, beastCount(battle, side), 3)
		end
	end
	set(server, battle, side, "AOM_CHI_SH_DEED", d)
end

-- ---------- Shennong: herbs
local function plant(server, battle, side, n)
	local sp = LIBRARY:getSpellByName("aom-shenzhou:aomChiGpField")
	if sp == nil then return 0 end
	local arr, cand = battle:getAllPossibleHexes(), {}
	for i = 1, arr:size() do
		local h = arr:at(i)
		local x = h:getX()
		local half = (side == ENUM.BattleSide.attacker) and (x >= 1 and x <= 7) or (x >= 9 and x <= 15)
		if half and h:isAvailable() and battle:getUnitByPos(h, true) == nil and #battle:getObstaclesOnPos(h, false) == 0 then cand[#cand + 1] = h end
	end
	-- first planted under friendly stacks (largest total health first), the rest on random empty hexes of the friendly half
	local first = {}
	local list = mine(battle, side)
	table.sort(list, function(a, b) return a:getAvailableHealth() > b:getAvailableHealth() end)
	for _, u in ipairs(list) do
		local p = u:getPosition()
		if #battle:getObstaclesOnPos(p, false) == 0 then first[#first + 1] = p end
	end
	for i = #first, 1, -1 do table.insert(cand, 1, first[i]) end
	local done = 0
	for i = 1, math.min(n, #cand) do
		if i > #first then local j = server:rngInt(i, #cand); cand[i], cand[j] = cand[j], cand[i] end
		local h = cand[i]; local a = h:copyToWest(); if not a:isValid() then a = h end
		server:addObstacle(battle, { pos = a, obstacleType = ENUM.ObstacleType.spellCreated, spell = sp, casterSpellPower = 1, spellLevel = 0, casterSide = side,
			turnsRemaining = -1, hidden = false, passable = true, nativeVisible = true, trap = false, removeOnTrigger = false, minimalDamage = 0,
			appearSound = "", appearAnimation = HERB, animation = HERB, removalAnimation = "", customSize = { h } })
		done = done + 1
	end
	return done
end
local function herbs(battle, side)
	local out = {}
	for _, o in ipairs(battle:getAllObstacles()) do
		local s = o:getSpell()
		if s and s:getJsonKey() == "aom-shenzhou:aomChiGpField" and o:getObstacleType() == ENUM.ObstacleType.spellCreated then out[#out + 1] = o end
	end
	return out
end
local function onHerb(u, list)
	local p = u:getPosition()
	for _, o in ipairs(list) do
		local q = o:getPosition()
		local h = q:copyToEast()
		if (h:getX() == p:getX() and h:getY() == p:getY()) or (q:getX() == p:getX() and q:getY() == p:getY() and not h:isValid()) then return o end
	end
	return nil
end
local function herbRound(server, battle, side)
	local L, real = lv(battle, side), G.real(server)
	local list = herbs(battle, side)
	local v = math.floor(3 * heroLv(battle, side) * (L >= 3 and 1.5 or 1))
	local n, withered = 0, 0
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() end)) do
		local o = onHerb(u, list)
		if o then
			if u:getSide() ~= side then
				if real then server:removeObstacle(battle, o) end; withered = withered + 1
			elseif not u:hasBonuses({ type = "SIEGE_WEAPON" }) then
				G.add(server, battle, u, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeRanged", val = 100, turns = 1, tag = "aomChiHerb" })
				heal(server, battle, u, v)
				if (u:getCreature():getJsonKey() or ""):find("^huaxia:") then      -- link between pantheons: Huaxia units standing on a herb grow it into a peach, Morale +1
					G.add(server, battle, u, { type = "MORALE", val = 1, turns = 1, tag = "aomChiPeach", icon = "renshou" })
					if real then G.anim(server, battle, { u }, G.FX.heal, true); G.log(server, battle, 136, { G.name(u) }, {}) end
				end
				if L >= 2 then      -- Tasting the Herbs: poison (the engine poison and the H4, H7 script poisons) becomes Attack +2
					local p = u:getBonuses({ type = "POISON" })
					for _, t in ipairs({ "H4_POISON_H4C", "H7_VENOM_H7C" }) do
						local ok, q = pcall(function() return u:getBonuses({ type = t }) end)
						if ok and q and q:size() > 0 then server:removeUnitBonuses(battle, u, q); p = (p:size() > 0) and p or q end
					end
					if p:size() > 0 then
						server:removeUnitBonuses(battle, u, p)
						local sh = u:getBonuses({ type = "STACK_HEALTH" }):filter(function(b) return b:getVal() < 0 end)
						if sh:size() > 0 then server:removeUnitBonuses(battle, u, sh) end
						G.add(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 2, turns = 2, tag = "aomChiTaste" })
					end
				end
				n = n + 1
			end
		end
	end
	if real and (n + withered) > 0 then G.log(server, battle, 63, {}, { n, v, withered }); server:refreshBattleUnits(battle) end
end

-- ---------- Heaven-Human Resonance: a god power moves the system one step (called by spells/aomChiGp*)
function Script.advance(server, battle, side)
	if get(battle, side, "AOM_CHI_TR") <= 0 then return end
	local g = god(battle, side)
	if g == 1 then yao(server, battle, side, true)
	elseif g == 2 then deed(server, battle, side, 4)
	elseif g == 3 then plant(server, battle, side, 1) end
end

-- ---------- Union of the Three Teachings (grail Central Pillar of Heaven, hidden AOM_CHI_SANJIAO for all Shenzhou heroes of the player): besides their own system, the other two at the lowest level -
--   Fuxi line: saving the dying once (the first friendly stack that dies gets 15% back next round); Nuwa line: each trigram also records a line (yin-yang trigrams as not learned); Shennong line: lighting two mansions calls one Symbol.
local function sanjiao(battle, side) return get(battle, side, "AOM_CHI_SANJIAO") > 0 end
local function borrowed(fn, ...)
	FORCE0 = true
	local ok, err = pcall(fn, ...)
	FORCE0 = false
	if not ok then error(err) end
end
-- trigram altar / star chart (the original design had a line bar, a taiji pointer and trigram signs beside the hero, which the engine cannot draw): on hexes of the edge column beside the hero (attacker column 0, defender column 16, out of reach of units)
-- a few small signs that can be walked through (obstacles, recognized by the spell aomChiHud), the image changes with the state
local function hudPut(server, battle, side, row, anim)
	local sp = LIBRARY:getSpellByName("aom-shenzhou:aomChiHud")
	if sp == nil then return end
	local x = (side == ENUM.BattleSide.attacker) and 0 or 16
	local arr = battle:getAllPossibleHexes(); local hex = nil
	for i = 1, arr:size() do local h = arr:at(i); if h:getY() == row and (h:getX() == x or h:getX() == (x == 0 and 1 or 15)) then if h:getX() == x then hex = h break elseif hex == nil then hex = (x == 0) and h:copyToWest() or h:copyToEast() end end end
	if hex == nil or not hex:isValid() then return end
	for _, o in ipairs(battle:getObstaclesOnPos(hex, false)) do
		local s = o:getSpell(); if s and s:getJsonKey() == "aom-shenzhou:aomChiHud" then server:removeObstacle(battle, o) end
	end
	if anim == nil then return end
	server:addObstacle(battle, { pos = hex, obstacleType = ENUM.ObstacleType.spellCreated, spell = sp, casterSpellPower = 1, spellLevel = 0, casterSide = side,
		turnsRemaining = -1, hidden = true, passable = true, nativeVisible = false, trap = false, removeOnTrigger = false, minimalDamage = 0,      -- shown only to its own side: hidden spell obstacles are seen only by the casting side (no unit steps on columns 0 and 16 to reveal them)
		appearSound = "", appearAnimation = "aom/chi/fx/hud/" .. anim .. ".json", animation = "aom/chi/fx/hud/" .. anim .. ".json", removalAnimation = "", customSize = { hex } })
end
hud = function(server, battle, side)
	if not G.real(server) then return end
	local g = god(battle, side)
	if g == 1 then
		local s = get(battle, side, "AOM_CHI_SH_YAO"); local n, bits = math.floor(s / 8), s % 8
		local diff = (get(battle, side, "AOM_CHI_SH_YY") > 0 and get(battle, side, "AOM_CHI_SH_YY") or 7) - 7
		local last = get(battle, side, "AOM_CHI_SH_GUA") - 1
		hudPut(server, battle, side, 4, "gua" .. (last >= 0 and last or 8))
		hudPut(server, battle, side, 5, "yao" .. n .. "_" .. bits)
		hudPut(server, battle, side, 6, "yy" .. (math.max(-6, math.min(6, diff)) + 6))
	elseif g == 2 then
		local lit = get(battle, side, "AOM_CHI_SH_LIT")
		for q = 1, 4 do hudPut(server, battle, side, 2 + q, "q" .. q .. "_" .. math.min(7, digit(lit, q))) end
	elseif g == 3 then
		hudPut(server, battle, side, 5, "herb" .. math.min(9, #herbs(battle, side)))
	end
	G.sync(server, battle)      -- continue after the altar's new image has appeared (removes Unexpected animations state)
end
-- one visible "system state" on every friendly stack (first slot of the creature window), instead of the line bar, taiji pointer and corner trigram sign of the original design
-- the descriptions used to be plain strings, which the engine does not show; now registered display types (both languages): AOM_CHI_SHOW_YY (yin-yang difference + 7),
-- AOM_CHI_SHOW_YAO (1 + (lines recorded x 8 + yin/yang of each line) x 10 + (last trigram + 1)), AOM_CHI_SHOW_STAR (mansions lit), AOM_CHI_SHOW_HERB, AOM_CHI_SHOW_SOUL.
local SHOWT = { "AOM_CHI_SHOW_YY", "AOM_CHI_SHOW_YAO", "AOM_CHI_SHOW_STAR", "AOM_CHI_SHOW_HERB", "AOM_CHI_SHOW_SOUL" }
local function show(server, battle, side)
	if not G.real(server) then return end
	local g = god(battle, side); local list = {}
	local s = get(battle, side, "AOM_CHI_SH_YAO"); local n, bits = math.floor(s / 8), s % 8
	if g == 1 or (get(battle, side, "AOM_CHI_SH_YY") > 0 and g ~= 2) then
		local diff = (get(battle, side, "AOM_CHI_SH_YY") > 0 and get(battle, side, "AOM_CHI_SH_YY") or 7) - 7
		local last = get(battle, side, "AOM_CHI_SH_GUA") - 1
		list[#list + 1] = { "AOM_CHI_SHOW_YY", math.max(-6, math.min(6, diff)) + 7, "taiji" }
		list[#list + 1] = { "AOM_CHI_SHOW_YAO", 1 + (n * 8 + bits) * 10 + (last + 1), last >= 0 and ("gua" .. last) or "taiji" }
	elseif g == 2 then
		local lit, total = get(battle, side, "AOM_CHI_SH_LIT"), 0
		for i = 1, 4 do total = total + digit(lit, i) end
		list[#list + 1] = { "AOM_CHI_SHOW_STAR", total, "stars" }
	elseif g == 3 then
		local souls = #battle:getUnitsIf(function(u) return u:getSide() == side and not u:isAlive() and u:hasBonuses({ type = "AOM_CHI_SH_SOUL" }) and not u:hasBonuses({ type = "AOM_CHI_SH_SAVED" }) end)
		list[#list + 1] = { "AOM_CHI_SHOW_HERB", #herbs(battle, side), "revive" }
		if souls > 0 then list[#list + 1] = { "AOM_CHI_SHOW_SOUL", souls, "revive" } end
	else return end
	for _, u in ipairs(own(battle, side)) do
		G.dropTag(server, battle, u, "aomChiShow")
		for _, e in ipairs(list) do
			server:addUnitBonus(battle, u, { type = e[1], val = e[2], valueType = ENUM.BonusValueType.baseNumber, sourceType = ENUM.BonusSource.other, sourceID = "aomChiShow",
				stacking = "aomChiShow", duration = ENUM.BonusDuration.oneBattle, icon = "aom/chi/abicons/" .. e[3] .. ".png" }, false)
		end
	end
	hud(server, battle, side)
end
local function doYao(server, battle, side, yang, g)
	if g == 1 then yao(server, battle, side, yang)
	elseif (g == 2 and sanjiao(battle, side)) or (g == 3 and get(battle, side, "AOM_CHI_KIN_C1") > 0) then      -- Shennong line: trigrams come when Fuxi is in the kingdom
		local before = math.floor(get(battle, side, "AOM_CHI_SH_YAO") / 8)
		borrowed(yao, server, battle, side, yang)
		if g == 2 and G.real(server) and before == 2 then G.log(server, battle, 153, {}, {}) end      -- trigrams borrowed through the Union of the Three Teachings name their source in the battle log
	end
	show(server, battle, side)
end
local function doDeed(server, battle, side, q, g)
	if g == 2 then deed(server, battle, side, q)
	elseif g == 3 and sanjiao(battle, side) then
		local before = get(battle, side, "AOM_CHI_SH_LIT")
		borrowed(deed, server, battle, side, q)
		if G.real(server) and get(battle, side, "AOM_CHI_SH_LIT") ~= before then G.log(server, battle, 154, {}, {}) end      -- mansions borrowed through the Union of the Three Teachings
	end
	show(server, battle, side)
end

-- ---------- links between gods: kingdom markers are put on the player by hero specialties (propagator PLAYER)
--   Fuxi line + a Nuwa line hero in the kingdom (AOM_CHI_KIN_C2): each trigram lights a mansion of its quarter (Zhen Xun Azure Dragon, Kan Black Tortoise, Qian Dui White Tiger, Li Vermilion Bird, Kun Gen the darkest quarter; counted as 28 Mansions not learned, two mansions call a Symbol)
--   Shennong line + a Fuxi line hero in the kingdom (AOM_CHI_KIN_C1): also records lines and forms trigrams (as not learned); forming Zhen, Xun or Li (the trigrams of Yi and Shihe) plants one more herb
local GUAQ = { [1] = 1, [6] = 1, [2] = 2, [7] = 3, [3] = 3, [5] = 4 }
linkGua = function(server, battle, side, bits)
	local g = god(battle, side)
	if g == 1 and get(battle, side, "AOM_CHI_KIN_C2") > 0 then
		local q = GUAQ[bits]
		if q == nil then
			local lit, best = get(battle, side, "AOM_CHI_SH_LIT"), 1
			for i = 2, 4 do if digit(lit, i) < digit(lit, best) then best = i end end
			q = best
		end
		borrowed(deed, server, battle, side, q); borrowed(deed, server, battle, side, q)
	elseif g == 3 and (bits == 1 or bits == 6 or bits == 5) and get(battle, side, "AOM_CHI_KIN_C1") > 0 then
		if plant(server, battle, side, 1) > 0 and G.real(server) then G.log(server, battle, 105, { GT(bits) }, {}) end
	end
end

-- ---------- events
function Script:onBattleStart(server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) then return end
	local side = unit:getSide()
	set(server, battle, side, "AOM_CHI_ROUND3", 1)      -- onRoundStart comes only from round 2: at the start of round 3 the count is 2
	if god(battle, side) == 3 then
		local n = plant(server, battle, side, 1 + lv(battle, side) + get(battle, side, "AOM_CHI_SH_HERB_PLUS"))
		if G.real(server) and n > 0 then G.log(server, battle, 64, {}, { n }) end
	end
	show(server, battle, side)
end
function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) then return end
	local side = unit:getSide(); local g = god(battle, side)
	if g == 1 then
		local diff = (get(battle, side, "AOM_CHI_SH_YY") > 0 and get(battle, side, "AOM_CHI_SH_YY") or 7) - 7
		if diff <= -(get(battle, side, "AOM_CHI_TQ_FXQ") > 0 and 4 or 3) then for _, u in ipairs(mine(battle, side)) do heal(server, battle, u, 2 * heroLv(battle, side)) end end
	end
	if g == 3 then herbRound(server, battle, side) end
	show(server, battle, side)      -- refresh the state slot and the altar at each round start (herbs trampled, soul seeds saved)
	if g == 3 or (g == 1 and sanjiao(battle, side)) then
		if g == 1 or lv(battle, side) >= 1 then      -- saving the dying (Fuxi line through the Union of the Three Teachings: only the first stack): friendly stacks that died last round get part back from their soul seed
			for _, u in ipairs(battle:getUnitsIf(function(u) return u:getSide() == side and not u:isAlive() and not u:isGhost() and not u:isTurret()
				and not u:copy():isSummoned() and u:hasBonuses({ type = "AOM_CHI_SH_SOUL" }) and not u:hasBonuses({ type = "AOM_CHI_SH_SAVED" }) end)) do
				local pct = 15 * (1 + 0.5 * math.min(1, get(battle, side, "AOM_CHI_SH_AID")))
				-- no minimum; health points short of one creature are kept and added to the next stack (like the Egyptian Judgement)
				local hp = math.floor(u:getBaseAmount() * u:getMaxHealth() * pct / 100) + get(battle, side, "AOM_CHI_SH_SOULHP")
				local n = math.floor(hp / u:getMaxHealth())
				set(server, battle, side, "AOM_CHI_SH_SOULHP", hp - n * u:getMaxHealth())
				G.add(server, battle, u, { type = "AOM_CHI_SH_SAVED", val = 1, hidden = true })
				if n >= 1 then
					server:healUnit(battle, u, n * u:getMaxHealth(), ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
					if G.real(server) and u:isAlive() then G.anim(server, battle, { u }, G.FX.revive, true); G.log(server, battle, 65, { G.name(u) }, { u:getCount() }) end
				end
			end
			if G.real(server) then server:refreshBattleUnits(battle) end
		end
	end
	-- for testing: the hidden AOM_CHI_SH_TEST (lower x 8 + upper + 1) forms this hexagram directly at the start of round 2 (normal games never have this bonus)
	local tst = get(battle, side, "AOM_CHI_SH_TEST")
	if tst > 0 and get(battle, side, "AOM_CHI_ROUND3") == 1 then
		local lo, up = math.floor((tst - 1) / 8), (tst - 1) % 8
		if NAMED[lo * 8 + up] then NAMED[lo * 8 + up](server, battle, side, false) end
	end
	-- Descent of the Three Sovereigns
	local desc, need, r3 = get(battle, side, "AOM_CHI_SH_DESC"), (get(battle, side, "AOM_CHI_SH_LV") >= 4 and 1 or 2), get(battle, side, "AOM_CHI_ROUND3")      -- Qinghai Lake Shrine on a Master: round 2
	if lv(battle, side) >= 3 and ((desc == 0 and r3 >= need) or (desc == 1 and get(battle, side, "AOM_CHI_TQ_DHZ") > 0 and r3 >= need + 3)) then      -- Bell of the Eastern Emperor: descends again three rounds later
		set(server, battle, side, "AOM_CHI_SH_DESC", desc + 1)
		G.screen(server, battle, "Sanhuang")      -- full-screen animation of the Descent of the Three Sovereigns
		local last = get(battle, side, "AOM_CHI_SH_GUA") - 1
		if last < 0 then last = ORDER[server:rngInt(1, 8)] end
		gua(server, battle, side, last, 2, 3, false)
		summonBeast(server, battle, side, server:rngInt(1, 4), beastCount(battle, side), 3)
		for _, u in ipairs(mine(battle, side)) do heal(server, battle, u, 5 * heroLv(battle, side)) end
		plant(server, battle, side, 3)
		if G.real(server) then
			G.anim(server, battle, mine(battle, side), G.FX.gold, true); server:refreshBattleUnits(battle)
			G.log(server, battle, 66, { GT(last) }, {})
		end
	end
	set(server, battle, side, "AOM_CHI_ROUND3", get(battle, side, "AOM_CHI_ROUND3") + 1)
end
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or not payload.targets then return end
	local side, g = unit:getSide(), god(battle, unit:getSide())
	if payload.isCounter then
		if unit:isAlive() then doYao(server, battle, side, false, g) end
		return
	end
	if (payload.attackIndex or 0) ~= 0 then return end
	doYao(server, battle, side, true, g)
	if g == 2 or g == 3 then
		if payload.ranged or unit:hasBonuses({ type = "FLYING" }) then doDeed(server, battle, side, 1, g) end
		if not payload.ranged then
			for _, t in ipairs(payload.targets) do if (t.killed or 0) > 0 then doDeed(server, battle, side, 3, g) break end end
		end
	end
end
function Script:onAfterAttacked(server, battle, unit, other, payload)
	if not unit:isAlive() then return end
	if payload and payload.isCounter then return end
	doDeed(server, battle, unit:getSide(), 2, god(battle, unit:getSide()))
end
function Script:onDefend(server, battle, unit)
	local side, g = unit:getSide(), god(battle, unit:getSide())
	doYao(server, battle, side, false, g); doDeed(server, battle, side, 2, g)
end
function Script:onWait(server, battle, unit)
	doYao(server, battle, unit:getSide(), false, god(battle, unit:getSide()))
end
function Script:onUnitSpellcast(server, battle, unit, other, payload)
	local side, g = unit:getSide(), god(battle, unit:getSide())
	doYao(server, battle, side, not G.isHealSpell(payload and payload.spell), g); doDeed(server, battle, side, 4, g)      -- healing and resurrection record yin, other spells yang (yin lines: defend, wait, heal, retaliate)
end
function Script:onDeath(server, battle, unit)
	if unit:isAlive() or unit:isGhost() or unit:isClone() or unit:copy():isSummoned() or unit:isTurret() or unit:hasBonuses({ type = "SIEGE_WEAPON" }) then return end
	if unit:hasBonuses({ type = "UNDEAD" }) or (unit:getCreature():getJsonKey() or ""):find("^karmiccourt:") then
		if god(battle, unit:getSide()) == 3 and lv(battle, unit:getSide()) >= 1 and G.real(server) then G.log(server, battle, 137, { G.name(unit) }, {}) end
		return
	end      -- link between pantheons: saving the dying does not work on undead and on the reincarnated creatures of the Karmic Court
	local side, g = unit:getSide(), god(battle, unit:getSide())
	local fuxiSave = g == 1 and sanjiao(battle, side) and get(battle, side, "AOM_CHI_SH_SOULGIVEN") == 0
	if ((g == 3 and lv(battle, side) >= 1) or fuxiSave) and not unit:hasBonuses({ type = "AOM_CHI_SH_SOUL" }) then
		if fuxiSave then set(server, battle, side, "AOM_CHI_SH_SOULGIVEN", 1); if G.real(server) then G.log(server, battle, 155, {}, {}) end end
		G.add(server, battle, unit, { type = "AOM_CHI_SH_SOUL", val = 1, hidden = true })
		if G.real(server) then G.log(server, battle, 67, { G.name(unit) }, {}) end
	elseif g == 2 and get(battle, side, "AOM_CHI_SH_CLAY") == 0 then      -- Moulding Clay: no units added in the middle of a death; record the dead stack and add the clay men when the action ends
		set(server, battle, side, "AOM_CHI_SH_CLAY", 1)
		set(server, battle, side, "AOM_CHI_SH_CLAYPEND", unit:unitID() + 1)
	end
end
function Script:onActionFinished(server, battle, unit)
	local side = unit:getSide()
	local pend = get(battle, side, "AOM_CHI_SH_CLAYPEND")
	if pend <= 0 then return end
	set(server, battle, side, "AOM_CHI_SH_CLAYPEND", 0)
	local dead = battle:getUnitByID(pend - 1)
	local near = dead and dead:getPosition() or unit:getPosition()
	local c = LIBRARY:getCreatureByName("aom-shenzhou:aomChiClayMan")
	local pos = c and battle:getAvailableHex(c, side, near)
	if pos and pos:isValid() then
		local n = 3 * heroLv(battle, side)
		local born = G.birth(server, battle, c, side, pos)      -- the clay men's own appearing animation
		server:addUnit(battle, { count = n, type = c, side = side, position = pos, summoned = true })
		local u = battle:getUnitByPos(pos, true)
		if u then
			server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiGpLeave", val = 1, hidden = true, stacking = "aomChiGpLeave",
				sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.oneBattle, addInfo = { left = 3 } }, false)
			if G.real(server) and not born then server:showBattleAnimation(battle, { { unit = u } }, "aom/chi/fx/spClay.json", "aom/chi/sp_aomChiGpClay.ogg", 1.0, true) end
		end
		server:refreshBattleUnits(battle)
		if G.real(server) then G.log(server, battle, 68, {}, { n }) end
	end
end
return Script
