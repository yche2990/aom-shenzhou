-- Stacks summoned by god powers leave by rounds (the clay men of Moulding Clay crumble): after addInfo.left rounds the whole stack is removed at that round start.
-- the rounds left are shown on the visible AOM_CHI_GP_LEAVE.
local Base = require("battleEvent/battleEvent")
local Sac = require("spells/aomChiGpCommon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit, other)
	if not unit:isAlive() then return end
	local left = (self.left or 1) - 1
	local old = unit:getBonuses({ type = "BATTLE_EVENT_TRIGGER" }):filter(function(b) return b:getStacking() == "aomChiGpLeave" end)
	local mark = unit:getBonuses({ type = "AOM_CHI_GP_LEAVE" })
	if old:size() > 0 then server:removeUnitBonuses(battle, unit, old) end
	if mark:size() > 0 then server:removeUnitBonuses(battle, unit, mark) end
	if left <= 0 then
		local name = unit:getCreature():getNameTextID(unit:getCount())
		if Sac.real(server) then require("aom-shenzhou:combat/aomChiLib").sync(server, battle); server:showBattleAnimation(battle, { { unit = unit } }, "aom/chi/fx/stCrack.json", "aom/chi/fx_rot.ogg", 1.0, false) end
		server:removeUnit(battle, unit)
		if Sac.real(server) then Sac.log(server, battle, 45, { name }, {}) end
		return
	end
	server:addUnitBonus(battle, unit, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiGpLeave", val = 1, hidden = true, stacking = "aomChiGpLeave",
		sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.oneBattle, addInfo = { left = left } }, false)
	server:addUnitBonus(battle, unit, { type = "AOM_CHI_GP_LEAVE", val = left, sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber,
		duration = ENUM.BonusDuration.oneBattle, stacking = "aomChiGpLeaveMark" }, false)
end
return Script
