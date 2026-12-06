-- Demon-Refining Pot (lmods Ten Ancient Artifacts): the artifact carries this script, the whole army of its hero has it; resolved only by the friendly "leader".
-- a hero who has won a Four Fiends bank remembers that fiend (the bank gives the hero a permanent hidden marker AOM_CHI_HU_QIONGQI/TAOWU/PAOXIAO/DIJIANG);
-- starting a battle with the Demon-Refining Pot, each fiend kept in the pot releases 1 phantom that fights for one round (leaves at the start of round 2).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local BEAST = { { "AOM_CHI_HU_QIONGQI", "aom-shenzhou:aomChiQiongqi" }, { "AOM_CHI_HU_TAOWU", "aom-shenzhou:aomChiTaowu" },
	{ "AOM_CHI_HU_PAOXIAO", "aom-shenzhou:aomChiTaotie" }, { "AOM_CHI_HU_DIJIANG", "aom-shenzhou:aomChiHundun" } }

function Script:onBattleStart(server, battle, unit)
	if not unit:isAlive() or not G.leader(battle, unit) then return end
	local side = unit:getSide()
	for _, b in ipairs(BEAST) do
		if unit:hasBonuses({ type = b[1] }) then
			local c = LIBRARY:getCreatureByName(b[2])
			local pos = c and battle:getAvailableHex(c, side, nil)
			if pos and pos:isValid() then
				server:addUnit(battle, { count = 1, type = c, side = side, position = pos, summoned = true })
				local u = battle:getUnitByPos(pos, true)
				if u then
					server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiGpLeave", val = 1, hidden = true, stacking = "aomChiGpLeave",
						sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.oneBattle, addInfo = { left = 1 } }, false)
					server:addUnitBonus(battle, u, { type = "AOM_CHI_GP_LEAVE", val = 1, sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber,
						duration = ENUM.BonusDuration.oneBattle, stacking = "aomChiGpLeaveMark" }, false)
					if G.real(server) then
						server:showBattleAnimation(battle, { { unit = u } }, "aom/chi/fx/spVanish.json", "aom/chi/sp_aomChiGpVanish.ogg", 0.6, true)
						G.log(server, battle, 96, { G.name(u) }, {})
					end
				end
			end
		end
	end
	server:refreshBattleUnits(battle)
end

return Script
