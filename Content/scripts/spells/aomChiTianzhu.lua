-- Central Pillar of Heaven (Shenzhou grail spell): the pillar falls from the sky into the middle of the battlefield, the ground cracks (field animation). Once per battle (per side), no spellbook (SPELL bonus on the hero).
--   earth pillars rise on the empty hexes of the middle column (x = 8), impassable for three rounds;
--   enemy flyers are pressed down by the pillar: Speed -4 for two rounds (the engine cannot remove flying);
--   every friendly stack gets "Standing Pillar" for two rounds (AOM_CHI_LIJI: cannot be knocked back or swept by the flood, immune to Teleport).
local Base = require("spells/spellEffect")
local P = require("lib/kadAiProxy")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local DONE = "AOM_CHI_TIANZHU_DONE"
local function real(server) return not server.describeChanges or server:describeChanges() end
local function used(mechanics)
	local side = mechanics:getCasterSide()
	return #mechanics:getBattle():getUnitsIf(function(u) return u:getSide() == side and u:hasBonuses({ type = DONE }) end) > 0
end
local function add(server, battle, u, b)
	local fx = G.describe(b, u)      -- names and effects use the display types (see aomChiLib)
	b.valueType = b.valueType or ENUM.BonusValueType.baseNumber; b.sourceType = ENUM.BonusSource.other
	b.sourceID = b.sourceID or b.stacking
	if b.turns then b.duration = ENUM.BonusDuration.nTurns else b.duration = ENUM.BonusDuration.oneBattle end
	server:addUnitBonus(battle, u, b, false)
	if fx then G.addFx(server, battle, u, b, fx) end
end
function Script:applicableGeneral(mechanics, problem)
	if used(mechanics) then problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget) return false end
	return true
end
function Script:applicableTarget(mechanics, problem, target) return true end
function Script:transformTarget(mechanics, aimPoint, spellTarget)
	local battle, side, out = mechanics:getBattle(), mechanics:getCasterSide(), {}
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() end)) do out[#out + 1] = { unit = u, hex = u:getPosition() } end
	return out
end
function Script:adjustAffectedHexes(mechanics, hexes, spellTarget) return hexes end
function Script:describeTargetStep(mechanics, aimPoint, spellTarget) return nil end      -- whole battlefield: the default status text
function Script:apply(mechanics, server, target)
	local battle, side = mechanics:getBattle(), mechanics:getCasterSide()
	if used(mechanics) then return end
	local mine = battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and u:getSide() == side end)
	if not real(server) then      -- AI simulation: every friendly stack Defense +3, enemy flyers Speed -4, so the AI sees the weight of this spell
		for _, u in ipairs(mine) do P.buff(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = 3, turns = 2 }) end
		return
	end
	local arr = battle:getAllPossibleHexes()
	if self.screen then
		for i = 1, arr:size() do local h = arr:at(i); if h:getY() == 10 and h:getX() == 8 then require("aom-shenzhou:combat/aomChiLib").sync(server, battle); server:showBattleAnimation(battle, { { hex = h } }, self.screen, "", 1.0, false) break end end
	end
	local sp = LIBRARY:getSpellByName("aom-shenzhou:aomChiGpEarthWall")
	local n = 0
	for i = 1, arr:size() do
		local h = arr:at(i)
		if h:getX() == 8 and h:isAvailable() and battle:getUnitByPos(h, true) == nil and #battle:getObstaclesOnPos(h, false) == 0 and sp then
			server:addObstacle(battle, { pos = h, obstacleType = ENUM.ObstacleType.spellCreated, spell = sp, casterSpellPower = 1, spellLevel = 0, casterSide = side,
				turnsRemaining = 3, hidden = false, passable = false, nativeVisible = true, trap = false, removeOnTrigger = false, minimalDamage = 0,
				appearSound = "", appearAnimation = (self.pillar or "aom/chi/fx/obTianzhu.json"), animation = self.pillar or "aom/chi/fx/obTianzhu.json", removalAnimation = "", customSize = { h } })
			n = n + 1
		end
	end
	local fl = 0
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and u:getSide() ~= side and u:hasBonuses({ type = "FLYING" }) end)) do
		add(server, battle, u, { type = "STACKS_SPEED", val = -4, turns = 2, stacking = "aomChiTianzhuFall", icon = "aom/chi/abicons/cooldown.png" }); fl = fl + 1
	end
	for _, u in ipairs(mine) do
		add(server, battle, u, { type = DONE, val = 1, hidden = true })
		add(server, battle, u, { type = "AOM_CHI_LIJI", val = 1, turns = 2, stacking = "aomChiLiji" })
		add(server, battle, u, { type = "SPELL_IMMUNITY", subtype = "spell.teleport", val = 0, turns = 2, stacking = "aomChiLijiTp", hidden = true })
	end
	server:refreshBattleUnits(battle)
	server:appendLog(battle, { append = { "core.bonus.AOM_CHI_LOG.description.103" }, replaceStrings = {}, replaceNumbers = { n, fl } })
end
return Script
