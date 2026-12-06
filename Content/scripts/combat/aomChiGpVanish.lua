-- Vanish (Xuannu): a vanished stack shows itself after its first active attack (shooting included): removes all bonuses with stacking aomChiGpVanish.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or payload.isCounter then return end
	local old = unit:getBonuses({}):filter(function(b) return b:getStacking() == "aomChiGpVanish" end)
	if old:size() == 0 then return end
	server:removeUnitBonuses(battle, unit, old)
	if G.real(server) then
		G.anim(server, battle, { unit }, "aom/chi/fx/stVanishOut.json", true)
		server:refreshBattleUnits(battle)
		G.log(server, battle, 54, { G.name(unit) }, {})
	end
end
return Script
