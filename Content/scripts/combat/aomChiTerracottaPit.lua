-- Terracotta Pit (Shenzhou special building): when the town is attacked, the defenders' "leader" (the stack with the lowest ID) calls a stack of Terracotta Cavalry at battle start (summons, leave after the battle):
-- 14 with a Castle, 10 with a Citadel, 6 with only a Fort. The building bonus is on the garrison and on visiting heroes' armies, so it only appears in sieges of this town.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local TERRACOTTA = "aom-shenzhou:aomChiTerracotta"
local COUNT = { castle = 14, citadel = 10, fort = 6 }
function Script:onBattleStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() or unit:isTurret() or unit:hasBonuses({ type = "AOM_CHI_PIT_DONE" }) then return end
	local town = battle:getDefendedTown()
	if town == nil or unit:getSide() ~= ENUM.BattleSide.defender or not G.leader(battle, unit) then return end
	local n = 0
	for _, b in ipairs(town:getBuildings()) do
		local t = b:getBuildingType()
		if t and COUNT[t] and COUNT[t] > n then n = COUNT[t] end
	end
	local side = unit:getSide()
	for _, u in ipairs(battle:getUnitsIf(function(x) return x:getSide() == side and not x:isTurret() end)) do
		G.add(server, battle, u, { type = "AOM_CHI_PIT_DONE", val = 1, hidden = true })
	end
	if n == 0 then return end
	local c = LIBRARY:getCreatureByName(TERRACOTTA)
	if c == nil then return end
	local pos = battle:getAvailableHex(c, side)
	if not pos or not pos:isValid() then return end
	local born = G.birth(server, battle, c, side, pos)      -- the Terracotta Cavalry's own appearing animation (group 30)
	server:addUnit(battle, { count = n, type = c, side = side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u and G.real(server) then
		G.add(server, battle, u, { type = "AOM_CHI_PIT_DONE", val = 1, hidden = true })
		if not born then G.anim(server, battle, { u }, G.FX.gold, true) end; server:refreshBattleUnits(battle)
		G.log(server, battle, 94, { c:getNameTextID(n) }, { n })
	end
end
return Script
