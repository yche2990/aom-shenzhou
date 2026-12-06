-- Damage reduction when hit. mode:
--   chance Block (Rattan Shield Swordsmen): val% chance to halve a melee hit;
--   first  Ridge Guard (the three Chiwen forms): the first attack each round does val% less damage.
-- How: before the hit add a GENERAL_DAMAGE_REDUCTION layer, remove it after the hit.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local ST, USED = "aomChiGuard", "AOM_CHI_GUARD_USED"
function Script:onBeforeAttacked(server, battle, unit, other, payload)
	if not unit:isAlive() then return end
	local mode, cut = self.mode or "chance", 0
	if mode == "chance" then
		if payload and payload.ranged then return end
		local ok, b = pcall(function() return unit:getBonusesValue({ type = "CHANGECHANCE_BOOST" }) end)      -- Divination
		if not ok or type(b) ~= "number" or b < 0 then b = 0 end
		if not server:rollAbility(battle, unit, math.min(100, math.floor((self.val or 20) * (100 + b) / 100))) then return end
		cut = 50
	else
		if unit:hasBonuses({ type = USED }) then return end
		G.add(server, battle, unit, { type = USED, val = 1, turns = 1, hidden = true })
		cut = self.val or 30
	end
	G.add(server, battle, unit, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeAll", val = cut, turns = 1, tag = ST, hidden = true })
	G.anim(server, battle, { unit }, G.FX.guard, true)
	G.log(server, battle, mode == "chance" and 2 or 3, { G.name(unit) }, { cut })
end
function Script:onAfterAttacked(server, battle, unit)
	G.dropTag(server, battle, unit, ST)
end
return Script
