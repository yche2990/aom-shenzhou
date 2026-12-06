-- Age of Mythology relics - Pantheon Shrine: the god powers given by relics (Shrine Bronze, Shrine Quake, Shrine Ancestors, Shrine Tornado) can be cast only once per battle by each side.
-- Written in base.battleEffects of these spells: "marker" is the spell's own used-marker (a hidden bonus in bonuses.json), "pantheon" is greek / egypt.
-- Not an optional effect: once cast, applicableGeneral returns false and the whole spell cannot be cast (engine Effects::applicable).
-- Resonance of the Gods (fused Pantheon Shrine, side has AOM_RL_RESONANCE): after casting, the whole army gets Greek Attack +2 / Egyptian Defense +2 until the battle ends; stacks with itself.
--   Effects run sorted by name, "once" comes after the summon (minions), so the servants of the ancestors also get the blessing.
local Base = require("spells/spellEffect")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local RES, LOG = "AOM_RL_RESONANCE", "AOM_RL_LOG"
local function real(server) return not server.describeChanges or server:describeChanges() end
local function used(self, mechanics)
	local side = mechanics:getCasterSide()
	return #mechanics:getBattle():getUnitsIf(function(u) return u:getSide() == side and u:hasBonuses({ type = self.marker }) end) > 0
end
local function add(server, battle, u, b)
	b.valueType = ENUM.BonusValueType.baseNumber; b.sourceType = ENUM.BonusSource.other; b.duration = ENUM.BonusDuration.oneBattle
	if b.stacking then b.sourceID = b.stacking end
	server:addUnitBonus(battle, u, b, false)
end

function Script:applicableGeneral(mechanics, problem)
	if self.marker and used(self, mechanics) then
		problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget)
		return false
	end
	return true
end
function Script:applicableTarget(mechanics, problem, target) return true end

function Script:apply(mechanics, server, target)
	if not self.marker or not real(server) then return end
	local battle, side = mechanics:getBattle(), mechanics:getCasterSide()
	local own = battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == side end)
	local resonance = false
	for _, u in ipairs(own) do if u:hasBonuses({ type = RES }) then resonance = true end end
	local greek = self.pantheon == "greek"
	for _, u in ipairs(own) do
		add(server, battle, u, { type = self.marker, val = 1, hidden = true })
		if resonance and not u:isTurret() then
			add(server, battle, u, { type = "PRIMARY_SKILL", subtype = greek and "primarySkill.attack" or "primarySkill.defence", val = 2, stacking = "aomRlRes" .. self.marker })
		end
	end
	if resonance then
		server:refreshBattleUnits(battle)
		server:appendLog(battle, { append = { "core.bonus." .. LOG .. ".description." .. (greek and "7" or "8") } })
	end
end

return Script
