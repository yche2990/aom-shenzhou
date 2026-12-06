-- Six descended hero units made from the Immortal Pillars campaign characters, each with its own myth plot (one full-screen animation each, aomChiLib.screen).
-- addInfo.mode:
--   jiufu    Saving the Father (Huang Tianhua): while Huang Tianhua is on the field and another friendly stack (not summons, clones or war machines) dies, it comes back with 30% of its starting size (once per battle).
--   guiyeku  Ghosts Weeping at Night (Cangjie): undead hit by Cangjie get Morale -3 and cannot retaliate this round.
--   jiulong  Nine-Dragon Fire Cover (on both Shiji and Nezha): if both attack the same enemy stack in the same round, the fire cover traps it for two rounds and burns 10% of its current health each round (once per battle).
--   qinyou   Capturing Chiyou at Zhuolu (Limu): attacking a myth creature roots the target for one round (twice per battle). The extra damage against the Chiyou line is HATES_TRAIT on the creature, not here.
--   sheri    Shooting the Suns (Houyi): at battle start fires nine arrows in turn at the enemy stacks, each 15% of one shot of Houyi's stack (once per battle).
--   bingzhu  Lord of War (Chiyou): when this stack falls below 30% of its starting size, a fog covers the field for two rounds and friendly stacks take 50% less ranged damage (once per battle).
--   titanize Titan Form (the boss Chiyou of the Zhuolu Battlefield): when the stack falls, it rises in place as Titan Chiyou at full health (once per battle).
--            when addInfo.into names another creature (True Four Symbols, True Four Fiends) it turns into that one and only logs it (the true beast's full-screen animation plays when it does its field attack next round); turns also when killed by attacks or spells; summoned ones do not turn (the Four Symbols called by the Nuwa line, Command the Four Fiends, the Pangu Banner).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local ID = { cang = "aomChiCangjie", nezha = "aomChiNezha", shiji = "aomChiShiji" }
local function isA(u, who) local k = u:getCreature():getJsonKey() or ""; return k == ID[who] or k == "aom-shenzhou:" .. ID[who] or k:sub(-#ID[who] - 1) == "_" .. ID[who] end      -- kad copies are recognized too
local function find(battle, unit, who, alive)
	for _, v in ipairs(battle:getUnitsIf(function(v) return v:getSide() == unit:getSide() and not v:isGhost() and (not alive or v:isAlive()) end)) do
		if isA(v, who) then return v end
	end
	return nil
end
local function used(server, battle, unit, tag) if unit:hasBonuses({ type = tag }) then return true end; G.add(server, battle, unit, { type = tag, val = 1, hidden = true }); return false end
local LOG = { titanize = 114, jiufu = 107, guiyeku = 108, jiulong = 109, qinyou = 110, sheri = 111, bingzhu = 112 }
local SCR = { titanize = "Bingzhu", jiufu = "Jiufu", guiyeku = "Guiyeku", jiulong = "Jiulong", qinyou = "Qinyou", sheri = "Sheri", bingzhu = "Bingzhu" }
local function show(server, battle, mode, strs, nums) G.screen(server, battle, SCR[mode]); G.log(server, battle, LOG[mode], strs or {}, nums or {}) end
local PENDING = {}

function Script:onBattleStart(server, battle, unit)
	if self.mode ~= "sheri" or not unit:isAlive() or not G.real(server) then return end
	local list = battle:getUnitsIf(function(v) return G.foe(battle, unit, v) and not v:isTurret() end)
	if #list == 0 then return end
	local rounds = 1 + ((unit:getBonusesValue({ type = "AOM_CHI_SHERI_PLUS" }) > 0) and 1 or 0)      -- after visiting the Fusang tree with Houyi: one more volley per battle from then on
	for r = 1, rounds do
	local hits, total, shots = {}, 0, {}
	for i = 1, 9 do
		local alive = {}
		for _, v in ipairs(list) do if v:isAlive() then alive[#alive + 1] = v end end
		if #alive == 0 then break end
		local t = alive[(i - 1) % #alive + 1]
		shots[#shots + 1] = { u = t, hp = G.strike(unit, t, 15, true) }; hits[#hits + 1] = t
	end
	if r == 1 then show(server, battle, "sheri", { G.name(unit) }, { #shots }) else G.log(server, battle, 140, { G.name(unit) }, {}) end
	total = G.hurt(server, battle, shots)
	G.anim(server, battle, hits, G.FX.fire, true)
	server:refreshBattleUnits(battle)
	G.log(server, battle, 44, {}, { total })
	end
end

function Script:onAfterAttack(server, battle, unit, other, payload)
	local mode = self.mode
	if not G.first(payload) then return end
	local t = payload.targets[1]
	local v = t and t.unit
	if mode == "guiyeku" then
		if not payload.ranged or not G.foe(battle, unit, v) or not v:hasBonuses({ type = "UNDEAD" }) then return end
		G.add(server, battle, v, { type = "MORALE", val = -3, turns = 1, tag = "aomChiGuiyeku" })
		G.add(server, battle, v, { type = "NO_RETALIATION", val = 0, turns = 1, tag = "aomChiGuiyekuNR", hidden = true })
		server:refreshBattleUnits(battle)
		if not used(server, battle, unit, "AOM_CHI_GUIYEKU_SHOWN") then show(server, battle, "guiyeku", { G.name(v) }, {}) else G.log(server, battle, LOG.guiyeku, { G.name(v) }, {}) end
	elseif mode == "qinyou" then
		if not G.foe(battle, unit, v) or not G.myth(v) then return end
		local n = unit:getBonusesValue({ type = "AOM_CHI_QINYOU" })
		if n >= 2 then return end
		G.drop(server, battle, unit, "AOM_CHI_QINYOU")
		G.add(server, battle, unit, { type = "AOM_CHI_QINYOU", val = n + 1, hidden = true })
		G.stun(server, battle, v, 1, "AOM_CHI_STUNNED")
		server:refreshBattleUnits(battle)
		show(server, battle, "qinyou", { G.name(v) }, {})
	elseif mode == "jiulong" then
		if not v or not v:isAlive() or unit:hasBonuses({ type = "AOM_CHI_JIULONG_USED" }) then return end
		local me = isA(unit, "shiji") and 1 or 2
		local mate = find(battle, unit, me == 1 and "nezha" or "shiji", true)
		if not mate then return end
		local mark = v:getBonusesValue({ type = "AOM_CHI_JIULONG_MARK" })
		if mark ~= 0 and mark ~= me then
			G.add(server, battle, unit, { type = "AOM_CHI_JIULONG_USED", val = 1, hidden = true })
			G.add(server, battle, mate, { type = "AOM_CHI_JIULONG_USED", val = 1, hidden = true })
			show(server, battle, "jiulong", { G.name(v) }, {})
			if G.ignite(server, battle, v, math.max(1, math.floor(v:getAvailableHealth() / 10)), 2) then G.anim(server, battle, { v }, G.FX.fire, true) end
			server:refreshBattleUnits(battle)
		else
			G.add(server, battle, v, { type = "AOM_CHI_JIULONG_MARK", val = me, turns = 1, hidden = true })
		end
	end
end

function Script:onAfterAttacked(server, battle, unit, attacker, payload)
	local mode = self.mode
	if mode == "bingzhu" then
		if not unit:isAlive() or unit:hasBonuses({ type = "AOM_CHI_BINGZHU_USED" }) then return end
		if unit:getAvailableHealth() * 10 >= unit:getBaseAmount() * unit:getMaxHealth() * 3 then return end
		G.add(server, battle, unit, { type = "AOM_CHI_BINGZHU_USED", val = 1, hidden = true })
		local mine = battle:getUnitsIf(function(v) return v:isAlive() and not v:isGhost() and not battle:isHostile(unit, v) and not v:isTurret() end)
		for _, v in ipairs(mine) do
			G.add(server, battle, v, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeRanged", val = 50, turns = 2, tag = "aomChiBingzhu" })
		end
		server:refreshBattleUnits(battle)
		show(server, battle, "bingzhu", { G.name(unit) }, { #mine })
	elseif mode == "titanize" then
		if unit:isAlive() or unit:isClone() or unit:copy():isSummoned() then return end
		PENDING[mode .. unit:unitID()] = true
	end
end

--- killed by a spell also turns (spell targets receive onActionFinished of that action); killed by script damage does not.
function Script:onSpellHit(server, battle, unit, other, payload)
	if self.mode ~= "titanize" or unit:isAlive() or unit:isClone() or unit:copy():isSummoned() then return end
	PENDING["titanize" .. unit:unitID()] = true
end

function Script:onActionFinished(server, battle, unit, other)
	if self.mode == "titanize" and PENDING["titanize" .. unit:unitID()] then
		PENDING["titanize" .. unit:unitID()] = nil
		if unit:isAlive() or used(server, battle, unit, "AOM_CHI_TITANIZE_USED") then return end
		local c = LIBRARY:getCreatureByName("aom-shenzhou:" .. (self.into or "aomChiChiyouTitan"))
		local pos = c and battle:getAvailableHex(c, unit:getSide(), unit:getPosition())
		if not pos or not pos:isValid() then return end
		if self.into then G.log(server, battle, 168, { G.name(unit), c:getNameTextID(1) }, {})
		else show(server, battle, "titanize", { G.name(unit) }, {}) end
		server:addUnit(battle, { count = 1, type = c, side = unit:getSide(), position = pos, summoned = true })
		server:refreshBattleUnits(battle)
		return
	end
	if self.mode ~= "jiufu" or not unit:isAlive() or unit:hasBonuses({ type = "AOM_CHI_JIUFU_USED" }) then return end
	local side, best, bv = unit:getSide(), nil, 0
	for _, v in ipairs(battle:getUnitsIf(function(v) return v:getSide() == side and not v:isAlive() and not v:isGhost() end)) do
		if v:unitID() ~= unit:unitID() and not v:isTurret() and not v:isClone() and not v:copy():isSummoned() and not v:hasBonuses({ type = "SIEGE_WEAPON" }) and v:getBaseAmount() > 0 then
			local val = v:getBaseAmount() * v:getMaxHealth()
			if val > bv then best, bv = v, val end
		end
	end
	if best == nil then return end
	G.add(server, battle, unit, { type = "AOM_CHI_JIUFU_USED", val = 1, hidden = true })
	local n = math.max(1, math.floor(best:getBaseAmount() * 3 / 10))
	server:healUnit(battle, best, n * best:getMaxHealth(), ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
	if not best:isAlive() then return end
	server:refreshBattleUnits(battle)
	show(server, battle, "jiufu", { G.name(unit), G.name(best) }, { best:getCount() })
end
return Script
