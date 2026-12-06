-- The Benevolent Love Others (commander Sage): at each round start heals the most hurt friendly stack (most health lost) by val x hero level, and adjacent allies by half (spread healing).
-- Hero level is the hidden AOM_CHI_HEROLV of the Shenzhou hero specialties; other heroes count as level 10.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function heal(server, battle, u, v)
	if v <= 0 or u:getAvailableHealth() >= u:getTotalHealth() then return 0 end
	local before = u:getAvailableHealth()
	server:healUnit(battle, u, v, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
	return u:getAvailableHealth() - before
end

local function care(self, server, battle, unit)
	if (self.val or 0) <= 0 or not unit:isAlive() or unit:isGhost() then return end
	local side = unit:getSide()
	local L = math.max(unit:getBonusesValue({ type = "AOM_CHI_HEROLV" }), 0)
	if L == 0 then L = 10 end
	local best, lost = nil, 0
	for _, u in ipairs(battle:getUnitsIf(function(x) return x:isAlive() and not x:isGhost() and not x:isTurret() and x:getSide() == side and not x:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
		local l = u:getTotalHealth() - u:getAvailableHealth()
		if l > lost then lost = l; best = u end
	end
	if not best then return end
	local v = self.val * L
	local total = heal(server, battle, best, v); local fx = { best }
	for _, u in ipairs(G.around(battle, best, function(x) return G.ally(battle, best, x) and not x:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
		local h = heal(server, battle, u, math.floor(v / 2)); if h > 0 then total = total + h; table.insert(fx, u) end
	end
	if total > 0 and G.real(server) then G.anim(server, battle, fx, G.FX.heal, true); server:refreshBattleUnits(battle); G.log(server, battle, 99 + 1, { G.name(best) }, { total }) end
end
function Script:onBattleStart(server, battle, unit) end
function Script:onRoundStart(server, battle, unit) care(self, server, battle, unit) end
return Script
