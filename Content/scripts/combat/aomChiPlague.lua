-- Plague God (a rank from the Investiture Altar): every stack of the invested hero's army carries this script; only one friendly "leader" (the living stack with the lowest ID) resolves it.
-- At battle start (round 1) and each round start after, every enemy stack (not war machines or towers) loses val% of its current health (at least 1, never killing a stack: at least 1 HP is left).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function plague(self, server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) then return end
	local pct = self.val or 5
	local list, names = {}, 0
	for _, u in ipairs(battle:getUnitsIf(function(x) return G.foe(battle, unit, x) and not x:isTurret() and not x:hasBonuses({ type = "SIEGE_WEAPON" }) end)) do
		local hp = u:getAvailableHealth()
		local d = math.min(hp - 1, math.max(1, math.floor(hp * pct / 100)))
		if d > 0 then table.insert(list, { u = u, hp = d }) end
	end
	if #list == 0 then return end
	if G.real(server) then
		local us = {}; for _, h in ipairs(list) do table.insert(us, { unit = h.u }) end
		G.sync(server, battle); server:showBattleAnimation(battle, us, "SP12_", "POISON", 0.5)
	end
	local total = G.hurt(server, battle, list)
	if total > 0 then G.log(server, battle, 95, {}, { pct, total }) end
end

function Script:onBattleStart(server, battle, unit) plague(self, server, battle, unit) end
function Script:onRoundStart(server, battle, unit) plague(self, server, battle, unit) end

return Script
