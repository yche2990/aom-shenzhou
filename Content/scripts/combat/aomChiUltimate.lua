-- Ultimates of the twelve gods (Shenzhou hero specialties) and the battle specialties of three heroes: BATTLE_EVENT_TRIGGER aomChiUltimate on the hero is passed to the whole army, mode picks the ultimate.
-- Heroes cannot press a button to use a specialty, so the ultimate fires by itself at its moment, once per battle (the same for the AI). Values scale with hero level L (AOM_CHI_HEROLV).
--   fuxi      Eight Gates Formation: starts in round 2, three rounds: at each round start every enemy stack gets a gate (Death no action, Harm +25% damage taken, Fright Morale -3, Block Speed -2, View +50% ranged damage taken, Rest and Life nothing),
--             more Death and Harm gates in strong yang, more Block and Fright gates in strong yin; every friendly stack gets Life (heals L x 3), Open (one more attack) or Rest.
--   nuwa      Mending the Sky: the first time the army's total health falls below half of its start: the whole army heals and resurrects (L x 10) and is cleansed; after that the first time each stack dies 1 creature comes back (Sky Vault Protection).
--   shennong  Shennong Tastes the Herbs: from round 1: at each round start every poison and negative spell (from any mod) on friendly stacks is tasted out, each kind Attack and Defense +1 (up to +4); poisoned enemy stacks get double poison and at once take 10% of their current health; no puppets for Karmic Court and undead units; dead friendly stacks come back next round as herb puppets (25% of the starting size).
--   xuannu    Art of War of the Nine Heavens: before the first friendly active melee: this round the army's attacks get no retaliation, and it vanishes for one round (ranged attacks and spells miss).
--   goumang   Spring Wood Revives: from round 2: vines bind the enemy melee ground stacks for one round, the whole army heals L x 5.
--   gonggong  Gonggong Strikes Buzhou: the first time an enemy enters the friendly half (at a round start or after attacking us): a great wave sweeps its whole row, enemies on the row take L x 20 damage and are pushed back 2 hexes, obstacles are destroyed.
--   houtu     Earth Bears All: round 1 start: earth walls rise on the empty hexes around every friendly stack for one round, Defense +3.
--   rushou    Autumn Execution: checked at each round start and after each friendly attack: the first time an enemy stack is below 20% of its starting size, every enemy stack below 20% is executed.
--   zhurong   Fire Rain of the South: starts in round 3, three rounds: fire burns in from the enemy back columns (first round the last 3 columns, 3 columns further each round), enemies reached take L x 10 damage.
--   chiyou    Thunder of the Lord of War: round 1 start: for three rounds the army's attacks carry lightning (L x 3 lightning damage, 20% stun).
--   nuba      Scorched Land: round 1 start: all enemies for three rounds Defense -(L/3+2), Morale -1, no healing and no resurrection (aomChiLib.noHeal).
--   xuanyuan  Battle of Zhuolu: the first time a friendly stack (not a summon) dies: Yinglong (L/10, at least 1) come to fight until the battle ends, the army's Morale +2.
--   queqiao   Magpie Bridge (Zhinu): at battle start the slowest friendly stack crosses the Magpie Bridge, flying and Speed +3 in round 1.
--   Ten Ancient Artifacts (the ten artifacts of lmods have hidden markers AOM_CHI_TQ_*, added by the compat-lmods submod of aom-shenzhou):
--     Bell of the Eastern Emperor DHZ: each ultimate fires once more per battle (conditional ones must be met again in a later round; timed ones come again some rounds later: Eight Gates from round 6, Spring Wood in round 5, Fire Rain from round 7,
--       Earth, Lord of War and Scorched Land fired in round 1 come again in round 4; Shennong works for the whole battle anyway). Fuxi's Zither FXQ: Eight Gates lasts one more round, the strong yang/yin thresholds +-4.
--     Nuwa Stone NWS: Mending the Sky heals and resurrects L x 15; together with the Five-Colour Stone (AOM_CHI_RL_WUCAI) Sky Vault Protection works twice per stack. Shennong Cauldron SND: herb puppets come back with 40% of the starting size.
--     Xuanyuan Sword XYJ: Zhuolu calls 1 more Yinglong, and 1 more again with the Kongtong Seal KTY.
--   links between gods (kingdom markers AOM_CHI_KIN_* put on the player by hero specialties): Gonggong in the kingdom, Mending the Sky +20%; Nuba and Xuanyuan in the same kingdom, Scorched Land stops the rain (friendly stacks immune to negative water spells for 4 rounds);
--     Xuanyuan and Shennong in the same kingdom: Zhuolu 1 more, herb puppets +10%; Xuannu in the kingdom, Zhuolu 1 more; Houtu's stacks are not swept away by the wave; Rushou does not execute the Four Fiends bosses, and executes human units at 30%.
--   fenglei   Wings of Wind and Thunder (Leizhenzi): each air spell cast by the friendly hero adds a lightning strike on a random enemy stack (L x 5).
--   xianshi   Carrying Stones to Fill the Sea (Jingwei): at battle start drops 3 stones in front of the enemy front line (block movement, whole battle).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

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
local function L(battle, side) return math.max(1, get(battle, side, "AOM_CHI_HEROLV")) end
local function mine(battle, side) return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and u:getSide() == side and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end) end
local function foes(battle, side) return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and u:getSide() ~= side and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end) end
local function hexAt(battle, x, y)
	local arr = battle:getAllPossibleHexes()
	for i = 1, arr:size() do local h = arr:at(i); if h:getX() == x and h:getY() == y then return h end end
	return nil
end
local function has(battle, side, t) return get(battle, side, t) > 0 end
local function used(battle, side)      -- Bell of the Eastern Emperor: the second time must be in a later round
	local n = get(battle, side, "AOM_CHI_UL_USED")
	if n == 0 then return false end
	if n >= 1 + (has(battle, side, "AOM_CHI_TQ_DHZ") and 1 or 0) then return true end
	return get(battle, side, "AOM_CHI_UL_RD") <= get(battle, side, "AOM_CHI_UL_LASTRD")
end
local function fire(server, battle, side, line, strs, nums)
	set(server, battle, side, "AOM_CHI_UL_USED", get(battle, side, "AOM_CHI_UL_USED") + 1)
	set(server, battle, side, "AOM_CHI_UL_LASTRD", get(battle, side, "AOM_CHI_UL_RD"))
	if G.real(server) then G.log(server, battle, line, strs or {}, nums or {}) end
end
local function heal(server, battle, u, v, level)
	if v > 0 and u:getAvailableHealth() < u:getTotalHealth() then server:healUnit(battle, u, v, level or ENUM.HealLevel.heal, ENUM.HealPower.permanent) return true end
	return false
end
local function enemyHalf(side, x) if side == ENUM.BattleSide.attacker then return x >= 9 else return x <= 7 end end
local function wallSpell() return LIBRARY:getSpellByName("aom-shenzhou:aomChiGpEarthWall") end
local function rock(server, battle, side, h, turns, anim)
	local sp = wallSpell(); if sp == nil then return end
	local a = h:copyToWest(); if not a:isValid() then a = h end
	server:addObstacle(battle, { pos = a, obstacleType = ENUM.ObstacleType.spellCreated, spell = sp, casterSpellPower = 1, spellLevel = 0, casterSide = side,
		turnsRemaining = turns, hidden = false, passable = false, nativeVisible = true, trap = false, removeOnTrigger = false, minimalDamage = 0,
		appearSound = "", appearAnimation = (anim or "aom/chi/fx/obEarthWall.json"), animation = anim or "aom/chi/fx/obEarthWall.json", removalAnimation = "", customSize = { h } })
end

-- ---------- each ultimate
local A = {}
function A.fuxi(server, battle, side)      -- Eight Gates (resolved at each round start, rounds left in AOM_CHI_UL_LEFT)
	local diff = (get(battle, side, "AOM_CHI_SH_YY") > 0 and get(battle, side, "AOM_CHI_SH_YY") or 7) - 7
	local pool = { "si", "shang", "jing", "du", "jing2", "xiu", "sheng" }
	local th = has(battle, side, "AOM_CHI_TQ_FXQ") and 4 or 3
	if diff >= th then pool = { "si", "si", "shang", "shang", "jing", "du", "jing2", "xiu" } elseif diff <= -th then pool = { "du", "du", "jing", "jing", "si", "shang", "jing2", "xiu" } end
	local cnt = {}
	for _, u in ipairs(foes(battle, side)) do
		local g = pool[server:rngInt(1, #pool)]; cnt[g] = (cnt[g] or 0) + 1
		if g == "si" then G.stun(server, battle, u, 1, "AOM_CHI_STUNNED")
		elseif g == "shang" then G.add(server, battle, u, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeAll", val = -25, turns = 1, tag = "aomChiBamen" })
		elseif g == "jing" then G.add(server, battle, u, { type = "MORALE", val = -3, turns = 1, tag = "aomChiBamen" })
		elseif g == "du" then G.add(server, battle, u, { type = "STACKS_SPEED", val = -2, turns = 1, tag = "aomChiBamen" })
		elseif g == "jing2" then G.add(server, battle, u, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeRanged", val = -50, turns = 1, tag = "aomChiBamen" }) end
	end
	local open, life = 0, 0
	for _, u in ipairs(mine(battle, side)) do
		local r = server:rngInt(1, 3)
		if r == 1 then heal(server, battle, u, 3 * L(battle, side)); life = life + 1
		elseif r == 2 then G.add(server, battle, u, { type = "ADDITIONAL_ATTACK", val = 1, turns = 1, tag = "aomChiBamen" }); open = open + 1 end
	end
	if G.real(server) then
		G.anim(server, battle, foes(battle, side), G.FX.gold, true); server:refreshBattleUnits(battle)
		G.log(server, battle, 70, {}, { cnt.si or 0, cnt.shang or 0, cnt.jing or 0, cnt.du or 0, cnt.jing2 or 0, life, open })
	end
end
function A.nuwa(server, battle, side)
	local v = (has(battle, side, "AOM_CHI_TQ_NWS") and 15 or 10) * L(battle, side)
	if has(battle, side, "AOM_CHI_KIN_GONGGONG") then v = math.floor(v * 1.2) end      -- link between gods: Gonggong in the kingdom, Mending the Sky +20%
	local list = mine(battle, side)
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:getSide() == side and not u:isGhost() and not u:isTurret() and not u:copy():isSummoned() and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
		heal(server, battle, u, v, ENUM.HealLevel.resurrect)
	end
	G.spell(server, battle, list[1], "core:cure", list)      -- remove negative effects (the dispel of expert Cure)
	for _, u in ipairs(mine(battle, side)) do G.add(server, battle, u, { type = "AOM_CHI_UL_SKY", val = 1 }) end
	fire(server, battle, side, 71, {}, { v })
	if G.real(server) then G.anim(server, battle, mine(battle, side), G.FX.revive, true); server:refreshBattleUnits(battle) end
end
function A.xuannu(server, battle, side)
	for _, u in ipairs(mine(battle, side)) do
		G.add(server, battle, u, { type = "BLOCKS_RETALIATION", val = 0, turns = 1, tag = "aomChiJiutian" })
		G.addGroup(server, battle, u, { { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeRanged", val = 100, turns = 2, tag = "aomChiGpVanish" },
			{ type = "SPELL_DAMAGE_REDUCTION", subtype = "spellSchool.any", val = 100, turns = 2, tag = "aomChiGpVanish" } })
		G.add(server, battle, u, { type = "AOM_CHI_GP_VANISH", val = 1, turns = 2, tag = "aomChiGpVanish" })
	end
	fire(server, battle, side, 72)
	if G.real(server) then G.anim(server, battle, mine(battle, side), "aom/chi/fx/spVanish.json", true); server:refreshBattleUnits(battle) end
end
function A.goumang(server, battle, side)
	local b = 0
	for _, u in ipairs(foes(battle, side)) do
		if not u:isShooter() and not u:hasBonuses({ type = "FLYING" }) then G.add(server, battle, u, { type = "BIND_EFFECT", val = 0, turns = 1, tag = "aomChiChunmu" }); b = b + 1 end
	end
	for _, u in ipairs(mine(battle, side)) do heal(server, battle, u, 5 * L(battle, side)) end
	fire(server, battle, side, 73, {}, { b, 5 * L(battle, side) })
	if G.real(server) then G.anim(server, battle, foes(battle, side), "aom/chi/fx/spForest.json", true); server:refreshBattleUnits(battle) end
end
function A.gonggong(server, battle, side, row)
	local dir = side == ENUM.BattleSide.attacker and 1 or -1
	local dmg, hit, pushed = 20 * L(battle, side), {}, 0
	for _, u in ipairs(foes(battle, side)) do
		local hs, on = u:getHexes(), false
		for i = 1, hs:size() do if hs:at(i):getY() == row then on = true end end
		if on and not u:isInvincible() then hit[#hit + 1] = u end
	end
	if G.real(server) then G.anim(server, battle, hit, "aom/chi/fx/spFlood.json", true) end
	local total = 0
	for _, u in ipairs(hit) do total = total + G.hurt(server, battle, { { u = u, hp = dmg } }) end
	for _, v in ipairs(hit) do
		if v:isAlive() and not v:getCreature():isDoubleWide() and not v:hasBonuses({ type = "AOM_CHI_LIJI" }) and not v:hasBonuses({ type = "AOM_CHI_KIN_HOUTU" }) then      -- Standing Pillar, Houtu's stacks: not swept away
			local best, p = nil, v:getPosition()
			for k = 1, 2 do
				local h = hexAt(battle, p:getX() + dir * k, p:getY())
				if h == nil or not h:isAvailable() or battle:getUnitByPos(h, true) ~= nil or not battle:isAccessibleForUnit(v, h) then break end
				best = h
			end
			if best then server:moveUnit(battle, v, best, true); pushed = pushed + 1 end
		end
	end
	for _, o in ipairs(battle:getAllObstacles()) do
		local t = o:getObstacleType()
		if (t == ENUM.ObstacleType.usual or t == ENUM.ObstacleType.spellCreated) and o:getPosition():getY() == row and G.real(server) then server:removeObstacle(battle, o) end
	end
	fire(server, battle, side, 74, {}, { #hit, total, pushed })
	if G.real(server) then server:refreshBattleUnits(battle) end
end
function A.houtu(server, battle, side)
	local n = 0
	for _, u in ipairs(mine(battle, side)) do
		G.add(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = 3, turns = 1, tag = "aomChiHoutu" })
		if G.real(server) then
			local around, mineH = u:getSurroundingHexes(), {}
			for i = 1, around:size() do
				local h = around:at(i)
				if h:isValid() and h:isAvailable() and battle:getUnitByPos(h, true) == nil and #battle:getObstaclesOnPos(h, false) == 0 then rock(server, battle, side, h, 1); n = n + 1 end
			end
		end
	end
	fire(server, battle, side, 75, {}, { n })
	if G.real(server) then server:refreshBattleUnits(battle) end
end
function A.rushou(server, battle, side)
	local list = {}
	for _, u in ipairs(foes(battle, side)) do
		-- link between gods: fiends are not under Rushou (Four Fiends bank bosses not executed); human units executed at 30%
		local key = u:getCreature():getJsonKey()
		local boss = key:find("aomChiQiongqi") or key:find("aomChiTaowu") or key:find("aomChiTaotie") or key:find("aomChiHundun")
		local th = G.human(battle, u) and 30 or 20
		if not boss and not u:isInvincible() and u:getBaseAmount() > 0 and u:getCount() * 100 < u:getBaseAmount() * th then list[#list + 1] = u end
	end
	if #list == 0 then return false end
	if G.real(server) then G.anim(server, battle, list, G.FX.hit, true) end
	local killed = 0
	for _, u in ipairs(list) do killed = killed + u:getCount(); G.hurt(server, battle, { { u = u, hp = u:getAvailableHealth() } }) end
	fire(server, battle, side, 76, {}, { #list, killed })
	if G.real(server) then server:refreshBattleUnits(battle) end
	return true
end
function A.zhurong(server, battle, side, k)      -- k: which wave (1-3)
	local cols = {}
	for c = 1, 3 do
		local x = 3 * (k - 1) + c      -- number of columns from the enemy edge
		cols[side == ENUM.BattleSide.attacker and (17 - x) or (x - 1)] = true
	end
	local dmg, hit = 10 * L(battle, side), {}
	for _, u in ipairs(foes(battle, side)) do
		local hs, on = u:getHexes(), false
		for i = 1, hs:size() do if cols[hs:at(i):getX()] then on = true end end
		if on and not u:isInvincible() and not G.immune(u, "fire") then hit[#hit + 1] = u end
	end
	if G.real(server) and #hit > 0 then G.anim(server, battle, hit, "aom/chi/fx/spPrairie.json", true) end
	local total = 0
	for _, u in ipairs(hit) do total = total + G.hurt(server, battle, { { u = u, hp = dmg } }) end
	if G.real(server) then server:refreshBattleUnits(battle); G.log(server, battle, 77, {}, { k, #hit, total }) end
end
function A.chiyou(server, battle, side)
	local v = 3 * L(battle, side)
	for _, u in ipairs(mine(battle, side)) do
		G.add(server, battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiGpThunder", val = v, turns = 4, tag = "aomChiGpThunder", hidden = true })
		G.add(server, battle, u, { type = "AOM_CHI_GP_THUNDER", val = v, turns = 4, tag = "aomChiGpThunderMark" })
	end
	fire(server, battle, side, 78, {}, { v })
	if G.real(server) then G.anim(server, battle, mine(battle, side), "aom/chi/fx/spLightning.json", true); server:refreshBattleUnits(battle) end
end
function A.nuba(server, battle, side)
	local d = math.floor(L(battle, side) / 3) + 2
	for _, u in ipairs(foes(battle, side)) do
		G.addGroup(server, battle, u, { { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = -d, turns = 4, tag = "aomChiChidi" },
			{ type = "MORALE", val = -1, turns = 4, tag = "aomChiChidi" } })
		G.noHeal(server, battle, u, 4, "aomChiChidiNoHeal")
	end
	fire(server, battle, side, 79, {}, { d })
	if has(battle, side, "AOM_CHI_KIN_XUANYUAN") then      -- link between gods: Nuba and Xuanyuan in the same kingdom, the rain stops
		for _, u in ipairs(mine(battle, side)) do G.add(server, battle, u, { type = "NEGATIVE_EFFECTS_IMMUNITY", subtype = "spellSchool.water", val = 0, turns = 4, tag = "aomChiZhiyu" }) end
		if G.real(server) then G.log(server, battle, 106, {}, {}) end
	end
	if G.real(server) then G.anim(server, battle, foes(battle, side), "aom/chi/fx/spDrought.json", true); server:refreshBattleUnits(battle) end
end
function A.xuanyuan(server, battle, side, near)
	local c = LIBRARY:getCreatureByName("aom-shenzhou:aomChiYinglong")
	local n = math.max(1, math.floor(L(battle, side) / 10))
	if has(battle, side, "AOM_CHI_TQ_XYJ") then n = n + 1; if has(battle, side, "AOM_CHI_TQ_KTY") then n = n + 1 end end
	if has(battle, side, "AOM_CHI_KIN_XUANNU") then n = n + 1 end      -- link between gods: Xuannu teaches the art of war
	if has(battle, side, "AOM_CHI_KIN_SHENNONG") then n = n + 1 end      -- link between gods: Yan and Huang of one origin
	local pos = c and battle:getAvailableHex(c, side, near)
	if pos and pos:isValid() then
		server:addUnit(battle, { count = n, type = c, side = side, position = pos, summoned = true })
		local u = battle:getUnitByPos(pos, true)
		if u and G.real(server) then server:showBattleAnimation(battle, { { unit = u } }, "aom/chi/fx/spYinglong.json", "", 1.0, true) end
	end
	for _, u in ipairs(mine(battle, side)) do G.add(server, battle, u, { type = "MORALE", val = 2, tag = "aomChiZhuolu" }) end
	fire(server, battle, side, 80, {}, { n })
	if G.real(server) then server:refreshBattleUnits(battle) end
end

-- ---------- full-screen animation: once each time an ultimate fires (fuxi and zhurong fire first and resolve after, the rest resolve first)
local SCRN = { fuxi = "Fuxi", nuwa = "Nuwa", xuannu = "Xuannu", goumang = "Goumang", gonggong = "Gonggong", houtu = "Houtu", rushou = "Rushou",
	zhurong = "Zhurong", chiyou = "Chiyou", nuba = "Nuba", xuanyuan = "Xuanyuan" }
local FIREFIRST = { fuxi = true, zhurong = true }
for m, nm in pairs(SCRN) do
	local f = A[m]
	A[m] = function(server, battle, side, ...)
		local want = get(battle, side, "AOM_CHI_UL_USED") + (FIREFIRST[m] and 0 or 1)
		if G.real(server) and get(battle, side, "AOM_CHI_UL_SCR") < want then set(server, battle, side, "AOM_CHI_UL_SCR", want); G.screen(server, battle, "Ult" .. nm) end
		return f(server, battle, side, ...)
	end
end

-- ---------- timing
local START1 = { shennong = true, houtu = true, chiyou = true, nuba = true }
function Script:onBattleStart(server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) then return end
	local side, m = unit:getSide(), self.mode
	set(server, battle, side, "AOM_CHI_UL_RD", 1)
	local hp = 0
	for _, u in ipairs(mine(battle, side)) do hp = hp + u:getAvailableHealth() end
	set(server, battle, side, "AOM_CHI_UL_HP0", hp)
	if START1[m] then
		if m == "shennong" then G.screen(server, battle, "UltShennong"); fire(server, battle, side, 81) else A[m](server, battle, side) end
	elseif m == "queqiao" then
		local best = nil
		for _, u in ipairs(mine(battle, side)) do
			if best == nil or u:getBonusesValue({ type = "STACKS_SPEED" }) < best:getBonusesValue({ type = "STACKS_SPEED" }) then best = u end
		end
		if best then
			G.addGroup(server, battle, best, { { type = "FLYING", val = 0, turns = 1, tag = "aomChiQueqiao" },
				{ type = "STACKS_SPEED", val = 3, turns = 1, tag = "aomChiQueqiao" } })
			if G.real(server) then G.anim(server, battle, { best }, G.FX.gold, true); server:refreshBattleUnits(battle); G.log(server, battle, 82, { G.name(best) }, {}) end
		end
	elseif m == "xianshi" then
		local n = 0
		local fs = foes(battle, side)
		table.sort(fs, function(a, b) return a:getAvailableHealth() > b:getAvailableHealth() end)
		local dir = side == ENUM.BattleSide.attacker and -1 or 1      -- in front of the enemy (the hex facing our side)
		for _, u in ipairs(fs) do
			if n >= 3 then break end
			local p = u:getPosition()
			local h = hexAt(battle, p:getX() + dir * (u:getCreature():isDoubleWide() and 2 or 1), p:getY())
			if h and h:isAvailable() and battle:getUnitByPos(h, true) == nil and #battle:getObstaclesOnPos(h, false) == 0 and G.real(server) then
				rock(server, battle, side, h, -1, "aom/chi/fx/obRock.json"); n = n + 1
			end
		end
		if G.real(server) then server:refreshBattleUnits(battle); G.log(server, battle, 83, {}, { n }) end
	elseif m == "fenglei" then      -- every stack on the field gets a hidden script that watches spells
		for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and not u:isTurret() and u:getSide() ~= side end)) do
			server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiUltimate", val = 1, hidden = true, stacking = "aomChiFenglei",
				sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.oneBattle,
				addInfo = { mode = "fengleiWatch", owner = (side == ENUM.BattleSide.attacker) and 1 or 2, lv = L(battle, side) } }, false)
		end
	end
end
function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) then return end
	local side, m = unit:getSide(), self.mode
	if m == "fengleiWatch" then return end
	local rd = get(battle, side, "AOM_CHI_UL_RD") + 1
	set(server, battle, side, "AOM_CHI_UL_RD", rd)
	local dhz = has(battle, side, "AOM_CHI_TQ_DHZ")
	local blen = has(battle, side, "AOM_CHI_TQ_FXQ") and 4 or 3      -- Fuxi's Zither: Eight Gates one more round
	if START1[m] and dhz and rd == 4 then      -- Bell of the Eastern Emperor: ultimates of round 1 come again in round 4
		if m ~= "shennong" then A[m](server, battle, side) end
	end
	if m == "fuxi" and ((rd >= 2 and rd <= 1 + blen) or (dhz and rd >= 3 + blen and rd <= 2 + 2 * blen)) then
		if rd == 2 or rd == 3 + blen then fire(server, battle, side, 84) end; A.fuxi(server, battle, side)
	elseif m == "goumang" and (rd == 2 or (dhz and rd == 5)) then A.goumang(server, battle, side)
	elseif m == "zhurong" and ((rd >= 3 and rd <= 5) or (dhz and rd >= 7 and rd <= 9)) then
		local ph = rd <= 5 and rd - 2 or rd - 6
		if ph == 1 then fire(server, battle, side, 85) end; A.zhurong(server, battle, side, ph)
	elseif m == "rushou" and not used(battle, side) then A.rushou(server, battle, side)
	elseif m == "gonggong" and not used(battle, side) then
		for _, u in ipairs(foes(battle, side)) do
			if not enemyHalf(side, u:getPosition():getX()) then A.gonggong(server, battle, side, u:getPosition():getY()) break end
		end
	elseif m == "nuwa" then self:checkNuwa(server, battle, side)
	elseif m == "shennong" then
		local dmgd = 0
		-- Fighting Poison with Poison (recognizes all poisons and curses in the game): on friendly stacks, the effects of negative spells (poison, curse, weakness, slow... the negative spells of all mods), the engine POISON,
		-- and the H4 and H7 script poisons (H4_POISON_H4C, H7_VENOM_H7C, the only two script poisons in the collection exported in December 2026) are all "tasted out":
		-- each kind tasted gives this stack Attack and Defense +1 for two rounds (up to +4). Enemy stacks poisoned (the same three kinds) get double poison: at once another poison hit (10% of current health).
		local function poisoned(u)
			if u:hasBonuses({ type = "POISON" }) then return true end
			for _, t in ipairs({ "H4_POISON_H4C", "H7_VENOM_H7C" }) do local ok, r = pcall(function() return u:hasBonuses({ type = t }) end); if ok and r then return true end end
			return false
		end
		local tasted, tkinds = 0, 0
		for _, u in ipairs(mine(battle, side)) do
			local kinds, seen = 0, {}
			local neg = u:getBonuses({ sourceType = ENUM.BonusSource.spellEffect }):filter(function(b)
				local sp = LIBRARY:getSpellByName(b:getSourceID())
				return sp ~= nil and sp:isNegative()
			end)
			for i = 1, neg:size() do local id = neg:getBonus(i):getSourceID(); if not seen[id] then seen[id] = true; kinds = kinds + 1 end end
			if neg:size() > 0 then server:removeUnitBonuses(battle, u, neg) end
			for _, t in ipairs({ "POISON", "H4_POISON_H4C", "H7_VENOM_H7C" }) do
				local ok, p = pcall(function() return u:getBonuses({ type = t }) end)
				if ok and p and p:size() > 0 then server:removeUnitBonuses(battle, u, p); if not seen[t] then seen[t] = true; kinds = kinds + 1 end end
			end
			if kinds > 0 then
				local v = math.min(4, kinds)
				G.addGroup(server, battle, u, { { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = v, turns = 2, tag = "aomChiTaste" },
					{ type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = v, turns = 2, tag = "aomChiTaste" } })
				tasted = tasted + 1; tkinds = tkinds + kinds
				if G.real(server) then G.anim(server, battle, { u }, G.FX.heal, true) end
			end
		end
		if tasted > 0 and G.real(server) then G.log(server, battle, 139, {}, { tasted, tkinds }) end
		for _, u in ipairs(foes(battle, side)) do
			if poisoned(u) and not u:isInvincible() then dmgd = dmgd + G.hurt(server, battle, { { u = u, hp = math.max(1, math.floor(u:getAvailableHealth() * 0.10)) } }) end
		end
		for _, u in ipairs(battle:getUnitsIf(function(u) return u:getSide() == side and not u:isAlive() and not u:isGhost() and not u:isTurret() and not u:copy():isSummoned()
			and not u:hasBonuses({ type = "SIEGE_WEAPON" }) and not u:hasBonuses({ type = "AOM_CHI_SH_SAVED" }) and not u:hasBonuses({ type = "UNDEAD" }) and not (u:getCreature():getJsonKey() or ""):find("^karmiccourt:") end)) do
			G.add(server, battle, u, { type = "AOM_CHI_SH_SAVED", val = 1, hidden = true })
			-- no minimum; health points short of one creature are kept and added to the next stack (like the Egyptian Judgement)
			local hp = math.floor(u:getBaseAmount() * u:getMaxHealth() * ((has(battle, side, "AOM_CHI_TQ_SND") and 0.4 or 0.25) + (has(battle, side, "AOM_CHI_KIN_XUANYUAN") and 0.1 or 0))) + get(battle, side, "AOM_CHI_UL_PUPHP")
			local n = math.floor(hp / u:getMaxHealth())
			set(server, battle, side, "AOM_CHI_UL_PUPHP", hp - n * u:getMaxHealth())
			if n >= 1 then
				server:healUnit(battle, u, n * u:getMaxHealth(), ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
				if u:isAlive() and G.real(server) then G.anim(server, battle, { u }, G.FX.revive, true); G.log(server, battle, 86, { G.name(u) }, { u:getCount() }) end
			end
		end
		if G.real(server) then server:refreshBattleUnits(battle) end
	end
end
function Script:checkNuwa(server, battle, side)
	if used(battle, side) then return end
	local hp0, hp = get(battle, side, "AOM_CHI_UL_HP0"), 0
	for _, u in ipairs(mine(battle, side)) do hp = hp + u:getAvailableHealth() end
	local k = get(battle, side, "AOM_CHI_UL_USED") > 0 and 4 or 2      -- second time of the Bell of the Eastern Emperor: falls below a quarter
	if hp0 > 0 and hp * k < hp0 then A.nuwa(server, battle, side) end
end
function Script:onAfterAttacked(server, battle, unit, other, payload)
	local side, m = unit:getSide(), self.mode
	if m == "nuwa" then self:checkNuwa(server, battle, side)
	elseif m == "gonggong" and not used(battle, side) and other and other:isAlive() and not (payload and payload.ranged) and not enemyHalf(side, other:getPosition():getX()) then
		A.gonggong(server, battle, side, other:getPosition():getY())
	end
end
function Script:onBeforeAttack(server, battle, unit, other, payload)
	if self.mode ~= "xuannu" or used(battle, unit:getSide()) or not unit:isAlive() then return end
	if payload and (payload.isCounter or payload.ranged) then return end
	A.xuannu(server, battle, unit:getSide())
end
function Script:onAfterAttack(server, battle, unit, other, payload)
	if self.mode == "rushou" and not used(battle, unit:getSide()) and payload and not payload.isCounter then A.rushou(server, battle, unit:getSide()) end
end
function Script:onDeath(server, battle, unit)
	local side, m = unit:getSide(), self.mode
	if unit:isAlive() or unit:isGhost() or unit:isTurret() or unit:copy():isSummoned() then return end
	if m == "xuanyuan" and not used(battle, side) and not unit:hasBonuses({ type = "SIEGE_WEAPON" }) then      -- no units are added in the middle of a death: record it and call the Yinglong when the action ends
		if get(battle, side, "AOM_CHI_UL_XYPEND") == 0 then set(server, battle, side, "AOM_CHI_UL_XYPEND", unit:unitID() + 1) end
	elseif m == "nuwa" and unit:hasBonuses({ type = "AOM_CHI_UL_SKY" })
		and unit:getBonusesValue({ type = "AOM_CHI_UL_SKYUSED" }) < ((has(battle, side, "AOM_CHI_TQ_NWS") and has(battle, side, "AOM_CHI_RL_WUCAI")) and 2 or 1) then      -- Sky Vault Protection (Nuwa Stone + Five-Colour Stone: twice)
		local n = unit:getBonusesValue({ type = "AOM_CHI_UL_SKYUSED" })
		G.drop(server, battle, unit, "AOM_CHI_UL_SKYUSED")
		G.add(server, battle, unit, { type = "AOM_CHI_UL_SKYUSED", val = n + 1, hidden = true })
		server:healUnit(battle, unit, unit:getMaxHealth(), ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
		if unit:isAlive() and G.real(server) then server:refreshBattleUnits(battle); G.log(server, battle, 87, { G.name(unit) }, {}) end
	end
end
function Script:onActionFinished(server, battle, unit)
	if self.mode ~= "xuanyuan" then return end
	local side = unit:getSide()
	local pend = get(battle, side, "AOM_CHI_UL_XYPEND")
	if pend <= 0 then return end
	set(server, battle, side, "AOM_CHI_UL_XYPEND", 0)
	if used(battle, side) then return end
	local dead = battle:getUnitByID(pend - 1)
	A.xuanyuan(server, battle, side, dead and dead:getPosition() or unit:getPosition())
end
--- Wings of Wind and Thunder: the watching script on enemy stacks (mode = fengleiWatch). When an air spell of the friendly hero hits it (a negative one), a lightning strike follows; one cast counts once, on the first stack of the list
function Script:onSpellHit(server, battle, unit, other, payload)
	if self.mode ~= "fengleiWatch" or other ~= nil or not payload or not payload.spell then return end
	local first = payload.targets and payload.targets[1]
	if not first or not first.unit or first.unit:unitID() ~= unit:unitID() then return end
	local sp = payload.spell
	if not sp:isNegative() and not sp:isDamage() then return end
	local air = false
	for _, s in ipairs(sp:getSchools() or {}) do
		local ok, k = pcall(function() return s:getJsonKey() end)
		if ok and type(k) == "string" and k:find("air") then air = true end
	end
	if not air then return end
	local side = (self.owner == 1) and ENUM.BattleSide.attacker or ENUM.BattleSide.defender
	local list = foes(battle, side)
	if #list == 0 then return end
	local t = list[server:rngInt(1, #list)]
	if G.immune(t, "air") then return end
	if G.real(server) then G.anim(server, battle, { t }, G.FX.bolt, true) end
	local d = G.hurt(server, battle, { { u = t, hp = 5 * (self.lv or 1) } })
	if G.real(server) then server:refreshBattleUnits(battle); G.log(server, battle, 88, { G.name(t) }, { d }) end
end
return Script
