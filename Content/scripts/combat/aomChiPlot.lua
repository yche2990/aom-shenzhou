-- Nine myth plots of the three hero-unit pairs, each with a full-screen animation. They trigger only when both of the pair are on the same side (the one triggering may just have died).
-- addInfo.mode:
--   fengshen  Investiture of the Gods (Jiang Ziya): when Jiang Ziya destroys a whole enemy stack, Wen Zhong gains one ability of that stack for two rounds (copyable abilities in COPY; otherwise Attack +3).
--   juelong   Juelong Ridge (Wen Zhong): when Wen Zhong's stack falls below 30% of its starting size, at the next round start he is reborn as the Thunder God (back to the starting size, attacks add 50% lightning), once per battle.
--   shijue    Ten Absolute Formations (on both Jiang Ziya and Wen Zhong): if both attack the same enemy stack in the same round, ten random empty hexes become formation eyes (invisible to the enemy, hurt whoever steps on them) for three rounds, once per battle.
--   lotus     Lotus Rebirth (Nezha): when Nezha's stack dies, it comes back in a lotus body (half the starting size), immune to mind spells, once per battle.
--   pagoda    Exquisite Pagoda (Nezha): if the enemy Nezha attacks stands next to Li Jing, this hit does +50% damage and the stack is trapped in the pagoda for two rounds, once per battle.
--   naohai    Havoc in the Sea (Nezha): at battle start, enemy dragons and flying myth units cannot act in the first round.
--   pishan    Splitting the Mountain (Yang Jian): at battle start every friendly stack gets save; when an ally next to Yang Jian dies, it survives with 30% of its starting size, twice per battle.
--   save      (hidden, put on allies by Splitting the Mountain)
--   qiling    Giant Spirit Splits the Mountain (Juling Shen): at battle start, in a siege the gate and one wall section fall; in open battle the obstacles are crushed.
--   huaguo    Battle of Flower-Fruit Mountain (Juling Shen): when Juling Shen's stack dies, Yang Jian adds Juling Shen's Attack to his own for the battle, and the Howling Celestial Dog bounces ten times through the enemy (each 20% of Yang Jian's damage).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local ID = { jiang = "aomChiJiangZiya", wen = "aomChiWenZhong", nezha = "aomChiNezha", li = "aomChiLiJing", yang = "aomChiYangJian", juling = "aomChiJulingshen" }
local PARTNER = { fengshen = "wen", juelong = "jiang", lotus = "li", pagoda = "li", naohai = "li", pishan = "juling", qiling = "yang", huaguo = "yang" }
local COPY = { "FLYING", "BLOCKS_RETALIATION", "ADDITIONAL_ATTACK", "ATTACKS_ALL_ADJACENT", "TWO_HEX_ATTACK_BREATH", "NO_MELEE_PENALTY", "JOUSTING",
	"FIRST_STRIKE", "UNLIMITED_RETALIATIONS", "RETURN_AFTER_STRIKE", "ADDITIONAL_RETALIATION", "NO_DISTANCE_PENALTY", "THREE_HEADED_ATTACK", "WIDE_BREATH" }
local function key(u) return u:getCreature():getJsonKey() end
local function isA(u, who) local k = key(u) or ""; return k == ID[who] or k == "aom-shenzhou:" .. ID[who] or k:sub(-#ID[who] - 1) == "_" .. ID[who] end      -- kad shrunk and downgraded copies (..._aomChiNezha) are recognized too
local function find(battle, unit, who, alive)
	for _, v in ipairs(battle:getUnitsIf(function(v) return v:getSide() == unit:getSide() and not v:isGhost() and (not alive or v:isAlive()) end)) do
		if isA(v, who) then return v end
	end
	return nil
end
local function used(server, battle, unit, tag) if unit:hasBonuses({ type = tag }) then return true end; G.add(server, battle, unit, { type = tag, val = 1, hidden = true }); return false end
local SCR = { [30] = "Fengshen", [31] = "Juelong", [32] = "Shijue", [33] = "Lotus", [34] = "Pagoda", [35] = "Naohai", [36] = "Pishan", [37] = "Qiling", [38] = "Qiling", [39] = "Huaguo" }
local function show(server, battle, units, line, strs, nums) if SCR[line] then G.screen(server, battle, SCR[line]) end; G.log(server, battle, line, strs or {}, nums or {}) end      -- nine full-screen plot animations
local PENDING = {}

function Script:onBattleStart(server, battle, unit)
	local mode = self.mode
	if mode == "naohai" then
		if not find(battle, unit, "li", true) then return end
		local hit = {}
		for _, v in ipairs(battle:getUnitsIf(function(v) return G.foe(battle, unit, v) and not v:isTurret() and not v:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
			if v:hasBonuses({ type = "DRAGON_NATURE" }) or (v:hasBonuses({ type = "FLYING" }) and G.myth(v)) then hit[#hit + 1] = v end
		end
		if #hit == 0 then return end
		for _, v in ipairs(hit) do G.add(server, battle, v, { type = "NOT_ACTIVE", val = 0, turns = 1, hidden = true }); G.add(server, battle, v, { type = "NO_RETALIATION", val = 0, turns = 1, hidden = true }); G.add(server, battle, v, { type = "AOM_CHI_STUNNED", val = 1, turns = 1 }) end
		server:refreshBattleUnits(battle)
		show(server, battle, hit, 35, {}, { #hit })
	elseif mode == "pishan" then
		if not find(battle, unit, "juling", false) then return end
		for _, v in ipairs(battle:getUnitsIf(function(v) return G.ally(battle, unit, v) and not v:isTurret() end)) do
			G.add(server, battle, v, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiPlot", val = 1, tag = "aomChiSave", hidden = true, addInfo = { mode = "save" } })
		end
	elseif mode == "qiling" then
		if not find(battle, unit, "yang", true) then return end
		if battle:hasFortifications() then
			if unit:getSide() ~= ENUM.BattleSide.attacker then return end
			for _, part in ipairs({ ENUM.WallPart.gate, ENUM.WallPart.upperWall }) do
				if battle:isWallPartAttackable(part) then server:catapultAttack(battle, nil, part, 3) end
			end
			show(server, battle, { unit }, 37, { G.name(unit) }, {})
		else
			local n = 0
			for _, o in ipairs(battle:getAllObstacles()) do
				if o:getSpell() == nil then server:removeObstacle(battle, o); n = n + 1 end
			end
			if n > 0 then show(server, battle, { unit }, 38, { G.name(unit) }, { n }) end
		end
	end
end

function Script:onBeforeAttack(server, battle, unit, other, payload)
	if self.mode ~= "pagoda" or not G.first(payload) or payload.ranged then return end
	local t = payload.targets[1]
	local v = t and t.unit
	local li = find(battle, unit, "li", true)
	if not li or not G.foe(battle, unit, v) or G.dist(li, v) > 1 or unit:hasBonuses({ type = "AOM_CHI_PAGODA_USED" }) then return end
	G.add(server, battle, unit, { type = "AOM_CHI_PAGODA_USED", val = 1, hidden = true })
	G.add(server, battle, unit, { type = "GENERAL_DAMAGE_PREMY", val = 50, turns = 1, tag = "aomChiPagodaHit", hidden = true })
	PENDING["pagoda" .. unit:unitID()] = v
end

function Script:onAfterAttack(server, battle, unit, other, payload)
	local mode = self.mode
	if mode == "pagoda" then
		local v = PENDING["pagoda" .. unit:unitID()]
		PENDING["pagoda" .. unit:unitID()] = nil
		G.dropTag(server, battle, unit, "aomChiPagodaHit")
		if v and v:isAlive() then G.stun(server, battle, v, unit:hasBonuses({ type = "AOM_CHI_TQ_HTT" }) and 3 or 2, "AOM_CHI_STUNNED")      -- Haotian Tower: traps one more round
			; server:refreshBattleUnits(battle); show(server, battle, { v }, 34, { G.name(v) }, {}) end
		return
	end
	if not G.first(payload) then return end
	if mode == "fengshen" then
		local wen = find(battle, unit, "wen", true)
		if not wen then return end
		for _, t in ipairs(payload.targets) do
			local v = t.unit
			if v and not v:isAlive() and battle:isHostile(unit, v) then
				local got = nil
				for _, ty in ipairs(COPY) do
					if v:hasBonuses({ type = ty }) and not wen:hasBonuses({ type = ty }) then got = ty; break end
				end
				if got then
					G.add(server, battle, wen, { type = got, val = math.max(1, v:getBonusesValue({ type = got })), turns = 3, tag = "aomChiFengshen" })
				else
					G.add(server, battle, wen, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 3, turns = 3, tag = "aomChiFengshen" })
				end
				server:refreshBattleUnits(battle)
				show(server, battle, { wen }, 30, { G.name(v), G.name(wen) }, {})
				return
			end
		end
	elseif mode == "shijue" then
		local me = isA(unit, "jiang") and 1 or 2
		local mate = find(battle, unit, me == 1 and "wen" or "jiang", true)
		if not mate or unit:hasBonuses({ type = "AOM_CHI_SHIJUE_USED" }) then return end
		local t = payload.targets[1]
		local v = t and t.unit
		if not v or not v:isAlive() then return end
		local mark = v:getBonusesValue({ type = "AOM_CHI_SHIJUE_MARK" })
		if mark ~= 0 and mark ~= me then
			G.add(server, battle, unit, { type = "AOM_CHI_SHIJUE_USED", val = 1, hidden = true })
			G.add(server, battle, mate, { type = "AOM_CHI_SHIJUE_USED", val = 1, hidden = true })
			local spell = LIBRARY:getSpellByName("aom-shenzhou:aomChiZhenTrap")
			local trig = "aom-shenzhou:aomChiZhenTrigger"
			if spell == nil then return end
			local free, arr = {}, battle:getAllPossibleHexes()
			for i = 1, arr:size() do
				local h = arr:at(i)
				if h:isValid() and h:isAvailable() and battle:getUnitByPos(h, true) == nil and #battle:getObstaclesOnPos(h, false) == 0 then free[#free + 1] = h end
			end
			local n = 0
			while n < 10 and #free > 0 do
				local i = server:rngInt(1, #free)
				local h = table.remove(free, i)
				server:addObstacle(battle, { pos = h, obstacleType = ENUM.ObstacleType.spellCreated, spell = spell,
					casterSpellPower = math.max(1, unit:getCount() + mate:getCount()), spellLevel = 0, casterSide = unit:getSide(),
					turnsRemaining = 3, hidden = true, passable = true, nativeVisible = false, trap = false, removeOnTrigger = true, trigger = trig, minimalDamage = 0,
					appearSound = "", appearAnimation = "aom/chi/fx/obZhen.json", animation = "aom/chi/fx/obZhen.json", removalAnimation = "", customSize = { h } })
				n = n + 1
			end
			show(server, battle, { v }, 32, {}, { n })
		else
			G.add(server, battle, v, { type = "AOM_CHI_SHIJUE_MARK", val = me, turns = 1, hidden = true })
		end
	end
end

function Script:onAfterAttacked(server, battle, unit, attacker, payload)
	local mode = self.mode
	if mode == "juelong" then
		if not unit:isAlive() or unit:hasBonuses({ type = "AOM_CHI_JUELONG_USED" }) or not find(battle, unit, "jiang", true) then return end
		if unit:getAvailableHealth() * 10 < unit:getBaseAmount() * unit:getMaxHealth() * 3 then
			G.add(server, battle, unit, { type = "AOM_CHI_JUELONG_USED", val = 1, hidden = true })
			G.add(server, battle, unit, { type = "AOM_CHI_JUELONG_PENDING", val = 1, hidden = true })
		end
	elseif mode == "lotus" or mode == "huaguo" or mode == "save" then
		if unit:isAlive() or unit:isClone() then return end
		PENDING[mode .. unit:unitID()] = true
	end
end

function Script:onActionFinished(server, battle, unit, other)
	local mode = self.mode
	if not PENDING[mode .. unit:unitID()] then return end
	PENDING[mode .. unit:unitID()] = nil
	if unit:isAlive() then return end
	if mode == "lotus" then
		if not find(battle, unit, "li", true) or used(server, battle, unit, "AOM_CHI_LOTUS_USED") then return end
		local n = math.max(1, math.floor(unit:getBaseAmount() / 2))
		server:healUnit(battle, unit, n * unit:getMaxHealth(), ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
		if not unit:isAlive() then return end
		G.add(server, battle, unit, { type = "MIND_IMMUNITY", val = 1, tag = "aomChiLotus" })
		server:refreshBattleUnits(battle)
		show(server, battle, { unit }, 33, { G.name(unit) }, { unit:getCount() })
	elseif mode == "save" then
		local yang = find(battle, unit, "yang", true)
		if not yang or G.dist(yang, unit) > 1 then return end
		local left = 2 - yang:getBonusesValue({ type = "AOM_CHI_PISHAN" })
		if left <= 0 then return end
		G.drop(server, battle, yang, "AOM_CHI_PISHAN")
		G.add(server, battle, yang, { type = "AOM_CHI_PISHAN", val = 3 - left, hidden = true })
		local n = math.max(1, math.floor(unit:getBaseAmount() * 3 / 10))
		server:healUnit(battle, unit, n * unit:getMaxHealth(), ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
		if not unit:isAlive() then return end
		server:refreshBattleUnits(battle)
		show(server, battle, { unit }, 36, { G.name(unit) }, { unit:getCount() })
	elseif mode == "huaguo" then
		local yang = find(battle, unit, "yang", true)
		if not yang or used(server, battle, unit, "AOM_CHI_HUAGUO_USED") then return end
		G.add(server, battle, yang, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = unit:getAttack(false), tag = "aomChiHuaguo" })
		local list, us = {}, {}
		local foes = battle:getUnitsIf(function(v) return G.foe(battle, yang, v) and not v:isTurret() and not v:isInvincible() end)
		for i = 1, 10 do
			if #foes == 0 then break end
			local v = foes[server:rngInt(1, #foes)]
			list[#list + 1] = { u = v, hp = G.strike(yang, v, 20, true) }; us[#us + 1] = v
		end
		show(server, battle, us, 39, { G.name(yang) }, { #list })
		local total = G.hurt(server, battle, list)
		server:refreshBattleUnits(battle)
		G.log(server, battle, 40, {}, { total })
	end
end

function Script:onRoundStart(server, battle, unit)
	if self.mode ~= "juelong" or not unit:isAlive() or not unit:hasBonuses({ type = "AOM_CHI_JUELONG_PENDING" }) then return end
	G.drop(server, battle, unit, "AOM_CHI_JUELONG_PENDING")
	local miss = unit:getBaseAmount() * unit:getMaxHealth() - unit:getAvailableHealth()
	if miss > 0 then server:healUnit(battle, unit, miss, ENUM.HealLevel.resurrect, ENUM.HealPower.permanent) end
	G.add(server, battle, unit, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiExtra", val = 50, tag = "aomChiJuelong", addInfo = { school = "air", log = 26 } })
	G.add(server, battle, unit, { type = "AOM_CHI_THUNDERGOD", val = 1 })
	server:refreshBattleUnits(battle)
	show(server, battle, { unit }, 31, { G.name(unit) }, {})
end
return Script
