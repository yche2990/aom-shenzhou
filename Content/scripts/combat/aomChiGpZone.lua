-- Per-round effect of an area opened by a Shenzhou god power (see spells/aomChiGpZone.lua). Each area is resolved once, by the stack with the lowest ID that carries it;
-- the rounds left are kept in addInfo.left, minus one after each resolve (the bonus is replaced), removed at 0; the ring radius of Prairie Fire is in addInfo.ring.
local Base = require("battleEvent/battleEvent")
local Sac = require("spells/aomChiGpCommon")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function immuneFire(u)
	return u:hasBonuses({ type = "SPELL_SCHOOL_IMMUNITY", subtype = "spellSchool.fire" }) or u:hasBonuses({ type = "SPELL_SCHOOL_IMMUNITY", subtype = "spellSchool.any" })
		or u:hasBonuses({ type = "NEGATIVE_EFFECTS_IMMUNITY", subtype = "spellSchool.fire" }) or u:hasBonuses({ type = "NEGATIVE_EFFECTS_IMMUNITY", subtype = "spellSchool.any" })
end
local function add(server, battle, u, b)
	local fx = G.describe(b, u)      -- names and effects use the display types (see aomChiLib)
	b.valueType = b.valueType or ENUM.BonusValueType.baseNumber
	b.sourceType = ENUM.BonusSource.other
	b.sourceID = b.sourceID or b.stacking
	b.duration = ENUM.BonusDuration.nTurns
	server:addUnitBonus(battle, u, b, false)
	if fx then G.addFx(server, battle, u, b, fx) end
end
local function heal(server, battle, u, val)
	if val <= 0 or u:hasBonuses({ type = "SIEGE_WEAPON" }) or u:getAvailableHealth() >= u:getTotalHealth() then return false end
	server:healUnit(battle, u, val, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
	return true
end
local function units(battle, pred)
	return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and pred(u) end)
end

--- resolve once. info: kind x y radius animation ring def x2 y2; real = real battle (in AI simulation only values: no animation, no log)
function Script.settle(server, battle, side, info, val, real)
	local kind, x, y, r = info.kind, info.x, info.y, info.radius or 1
	local near = function(u, rr) return Sac.unitDistance(u, x, y) <= rr end
	local fx, n, total = {}, 0, 0
	if kind == "peach" then
		for _, u in ipairs(units(battle, function(u) return u:getSide() == side and near(u, r) and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
			add(server, battle, u, { type = "MORALE", val = 2, turns = 1, stacking = "aomChiGpPeach" })
			heal(server, battle, u, val); fx[#fx + 1] = { unit = u }; n = n + 1
		end
		if real and n > 0 then Sac.log(server, battle, 47, {}, { n, val }) end
	elseif kind == "field" then
		for _, u in ipairs(units(battle, function(u) return u:getSide() == side and (Sac.unitDistance(u, x, y) == 0 or (info.x2 >= 0 and Sac.unitDistance(u, info.x2, info.y2) == 0)) end)) do
			add(server, battle, u, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeRanged", val = 100, turns = 1, stacking = "aomChiGpField" })
			heal(server, battle, u, val); fx[#fx + 1] = { unit = u }; n = n + 1
		end
		if real and n > 0 then Sac.log(server, battle, 48, {}, { n, val }) end
	elseif kind == "forest" then
		local bound = 0
		for _, u in ipairs(units(battle, function(u) return near(u, r) end)) do
			if u:getSide() == side then
				if heal(server, battle, u, val) then fx[#fx + 1] = { unit = u }; n = n + 1 end
			elseif not u:hasBonuses({ type = "FLYING" }) and not u:hasBonuses({ type = "SIEGE_WEAPON" }) then
				add(server, battle, u, { type = "BIND_EFFECT", val = 0, turns = 1, stacking = "aomChiGpForest" }); fx[#fx + 1] = { unit = u }; bound = bound + 1
			end
		end
		if real and (n + bound) > 0 then Sac.log(server, battle, 49, {}, { bound, n, val }) end
	elseif kind == "drought" or kind == "prairie" then
		local rr = (kind == "prairie") and (info.ring or 1) or r
		for _, u in ipairs(units(battle, function(u) return u:getSide() ~= side and near(u, rr) and not u:isInvincible() end)) do
			if kind == "drought" and (info.def or 0) > 0 then
				add(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = -info.def, turns = 1, stacking = "aomChiGpDrought" })
			end
			if kind == "drought" and real then G.noHeal(server, battle, u, 1, "aomChiGpDroughtNoHeal") end
			if not immuneFire(u) then
				local d = math.min(val, u:getAvailableHealth())
				if d > 0 then fx[#fx + 1] = { unit = u }; total = total + d; n = n + 1 end
			end
		end
		if real and #fx > 0 and info.animation ~= "" then server:showBattleAnimation(battle, fx, info.animation, "", 1.0, true) end
		for _, f in ipairs(fx) do server:damageUnit(battle, f.unit, math.min(val, f.unit:getAvailableHealth())) end
		if real then
			if n > 0 then Sac.log(server, battle, kind == "drought" and 50 or 51, {}, { n, total }) end
			server:refreshBattleUnits(battle)
		end
		return
	end
	if real then
		if #fx > 0 and info.animation ~= "" then server:showBattleAnimation(battle, fx, info.animation, "", 1.0, true) end
		server:refreshBattleUnits(battle)
	end
end

local function myTag(unit, x, y)
	local found = nil
	unit:getBonuses({ type = "BATTLE_EVENT_TRIGGER" }):filter(function(b)
		local s = b:getStacking() or ""
		if s:match("@" .. x .. "," .. y .. "$") then found = s end
		return false
	end)
	return found
end

function Script:onRoundStart(server, battle, unit, other)
	if not unit:isAlive() then return end
	local x, y = self.x, self.y
	local tag = myTag(unit, x, y)
	if tag == nil then return end
	local side = unit:getSide()
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side and u:unitID() < unit:unitID() end)) do
		if myTag(u, x, y) == tag then return end      -- not the leader
	end
	local info = { kind = self.kind, x = x, y = y, radius = self.radius or 1, animation = self.animation or "", left = self.left or 1, ring = self.ring or 1,
		def = self.def or 0, x2 = self.x2 or -1, y2 = self.y2 or -1, spell = self.spell or "", ground = self.ground or "" }
	local real = Sac.real(server)
	if info.kind == "prairie" then      -- the fire burns one ring further
		info.ring = info.ring + 1
		local sp = info.spell ~= "" and LIBRARY:getSpellByName(info.spell) or nil
		if real and sp and info.ground ~= "" then
			local ring = {}
			for _, h in ipairs(Sac.hexesAround(battle, x, y, info.ring)) do
				if Sac.distance(h:getX(), h:getY(), x, y) == info.ring and #battle:getObstaclesOnPos(h, false) == 0 then ring[#ring + 1] = h end
			end
			for _, h in ipairs(ring) do
				local a = h:copyToWest(); if not a:isValid() then a = h end
				server:addObstacle(battle, { pos = a, obstacleType = ENUM.ObstacleType.spellCreated, spell = sp, casterSpellPower = 1, spellLevel = 0, casterSide = side,
					turnsRemaining = info.left, hidden = false, passable = true, nativeVisible = true, trap = false, removeOnTrigger = false, minimalDamage = 0,
					appearSound = "", appearAnimation = info.ground, animation = info.ground, removalAnimation = "", customSize = { h } })
			end
		end
	end
	Script.settle(server, battle, side, info, self.val or 0, real)
	info.left = info.left - 1
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:getSide() == side end)) do
		local mine = u:getBonuses({ type = "BATTLE_EVENT_TRIGGER" }):filter(function(b) return b:getStacking() == tag end)
		if mine:size() > 0 then
			server:removeUnitBonuses(battle, u, mine)
			if info.left > 0 and u:isAlive() then
				server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiGpZone", val = self.val or 0, duration = ENUM.BonusDuration.oneBattle, hidden = true,
					sourceType = ENUM.BonusSource.other, stacking = tag, addInfo = info }, true)
			end
		end
	end
end

return Script
