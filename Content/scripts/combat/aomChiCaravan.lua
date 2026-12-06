-- Ox Caravan (Lu Ban's war machine, replaces the Ammo Cart): while the caravan lives, friendly shooters never run out of ammunition - each round start refills every shooter's spent shots (like the Ammo Cart, adds SHOTS),
-- and heals the shooter stack that lost the largest share of its health by val% of its full health. Shots fired are counted by this script: at battle start each friendly shooter gets a val=0 copy of this trigger, and every shot (ranged retaliation too) is counted.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local USED = "AOM_CHI_SHOTS_USED"
local function shooters(battle, side)
	return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == side and u:isShooter() and not u:isTurret() and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end)
end
local function track(server, battle, side)
	for _, u in ipairs(shooters(battle, side)) do
		if not u:hasBonuses({ type = "AOM_CHI_CARAVAN_TRACK" }) then
			G.add(server, battle, u, { type = "AOM_CHI_CARAVAN_TRACK", val = 1, hidden = true })
			server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiCaravan", val = 0, hidden = true, duration = ENUM.BonusDuration.oneBattle,
				valueType = ENUM.BonusValueType.baseNumber, sourceType = ENUM.BonusSource.other, sourceID = "aomChiCaravanTrack", stacking = "aomChiCaravanTrack" }, false)
		end
	end
end

function Script:onBattleStart(server, battle, unit)
	if (self.val or 0) <= 0 or not G.real(server) then return end
	track(server, battle, unit:getSide())
end

function Script:onAfterAttack(server, battle, unit, other, payload)
	if (self.val or 0) ~= 0 or not payload or not payload.ranged or not G.real(server) then return end
	local n = unit:getBonusesValue({ type = USED }) + 1      -- The engine only keeps one copy of an identical bonus: read the old value and replace it with the new total
	G.drop(server, battle, unit, USED)
	G.add(server, battle, unit, { type = USED, val = n, hidden = true })
end

function Script:onRoundStart(server, battle, unit)
	if (self.val or 0) <= 0 or not unit:isAlive() or unit:isGhost() or not G.real(server) then return end
	local side = unit:getSide()
	track(server, battle, side)      -- summoned and resurrected shooters are counted too
	local total, hurt, worst = 0, nil, 2
	for _, u in ipairs(shooters(battle, side)) do
		local used = u:getBonusesValue({ type = USED })
		if used > 0 then
			local k = u:getBonusesValue({ type = "AOM_CHI_AMMO_N" }) + 1      -- Each supply uses a different source, so it is not treated as the same bonus as the previous supply
			G.drop(server, battle, u, "AOM_CHI_AMMO_N")
			G.add(server, battle, u, { type = "AOM_CHI_AMMO_N", val = k, hidden = true })
			G.add(server, battle, u, { type = "SHOTS", val = used, hidden = true, tag = "aomChiAmmo" .. k })
			G.drop(server, battle, u, USED)
			total = total + used
		end
		local full = u:getBaseAmount() * u:getMaxHealth()
		local r = full > 0 and u:getAvailableHealth() / full or 1
		if r < worst then worst = r; hurt = u end
	end
	if hurt and worst < 1 then
		server:healUnit(battle, hurt, math.max(1, math.floor(hurt:getBaseAmount() * hurt:getMaxHealth() * self.val / 100)), ENUM.HealLevel.heal, ENUM.HealPower.permanent)
		G.anim(server, battle, { hurt }, G.FX.heal, true)
	end
	server:refreshBattleUnits(battle)
	if total > 0 then G.log(server, battle, 98, {}, { total }) end
	if hurt and worst < 1 then G.log(server, battle, 99, { G.name(hurt) }, {}) end
end
return Script
