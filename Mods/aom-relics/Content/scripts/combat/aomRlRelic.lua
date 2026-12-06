-- Battle effects of the Age of Mythology relics. addInfo.mode:
--   zoe       Carpet of Empress Zoe: when a siege battle starts, each friendly stack Defense +val for the whole battle.
--   siegeway  Manual of Siege (fused) - Way of Siege: recomputed from the walls at the start of the battle and of each round -
--             defending: each of the four wall sections still intact, friendly stacks take 5% less damage (up to 20%);
--             attacking: each enemy wall section down, friendly stacks Attack +2 (up to +8).
local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local LOG = "AOM_RL_LOG"
local WALLS = { ENUM.WallPart.upperWall, ENUM.WallPart.overGate, ENUM.WallPart.belowGate, ENUM.WallPart.bottomWall }
local function real(server) return not server.describeChanges or server:describeChanges() end
local function mine(battle, side) return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and u:getSide() == side end) end
local function leader(battle, unit)
	for _, u in ipairs(mine(battle, unit:getSide())) do if u:unitID() < unit:unitID() then return false end end
	return true
end
local function tagged(u, t, tag) return u:getBonuses({ type = t }):filter(function(b) return b:getStacking() == tag end) end
local function put(server, battle, u, b)
	b.valueType = ENUM.BonusValueType.baseNumber; b.sourceType = ENUM.BonusSource.other; b.sourceID = b.stacking
	b.duration = ENUM.BonusDuration.oneBattle
	server:addUnitBonus(battle, u, b, false)
end

local function zoe(self, server, battle, unit)
	if not battle:hasFortifications() or unit:getSide() ~= ENUM.BattleSide.defender then return end
	if tagged(unit, "PRIMARY_SKILL", "aomRlZoe"):size() > 0 then return end
	local n = self.val or 3
	put(server, battle, unit, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = n, stacking = "aomRlZoe" })
	if leader(battle, unit) and real(server) then
		server:appendLog(battle, { append = { "core.bonus." .. LOG .. ".description.4" }, replaceNumbers = { #mine(battle, unit:getSide()), n } })
	end
	server:refreshBattleUnits(battle)
end

local function siegeway(server, battle, unit)
	if not battle:hasFortifications() or not leader(battle, unit) then return end
	local standing = 0
	for _, part in ipairs(WALLS) do if (battle:getWallState(part) or 0) > 0 then standing = standing + 1 end end
	local defending = unit:getSide() == ENUM.BattleSide.defender
	local bonus = defending and { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeAll", val = 5 * standing, stacking = "aomRlSiegeway" }
		or { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 2 * (#WALLS - standing), stacking = "aomRlSiegeway" }
	local changed = false
	for _, u in ipairs(mine(battle, unit:getSide())) do
		local old = tagged(u, bonus.type, "aomRlSiegeway")
		local oldVal = old:size() > 0 and old:getBonus(1):getVal() or 0
		if oldVal ~= bonus.val then
			if old:size() > 0 then server:removeUnitBonuses(battle, u, old) end
			if bonus.val > 0 then put(server, battle, u, { type = bonus.type, subtype = bonus.subtype, val = bonus.val, stacking = bonus.stacking }) end
			changed = true
		end
	end
	if changed then
		server:refreshBattleUnits(battle)
		if real(server) and bonus.val > 0 then
			if defending then server:appendLog(battle, { append = { "core.bonus." .. LOG .. ".description.5" }, replaceNumbers = { standing, bonus.val } })
			else server:appendLog(battle, { append = { "core.bonus." .. LOG .. ".description.6" }, replaceNumbers = { #WALLS - standing, bonus.val } }) end
		end
	end
end

function Script:onBattleStart(server, battle, unit)
	if not unit:isAlive() or unit:isTurret() then return end
	if self.mode == "zoe" then zoe(self, server, battle, unit)
	elseif self.mode == "siegeway" then siegeway(server, battle, unit) end
end

function Script:onRoundStart(server, battle, unit)
	if self.mode ~= "siegeway" or not unit:isAlive() or unit:isTurret() then return end
	siegeway(server, battle, unit)
end

return Script
