-- Cooldown of Flash Strike and Thunder Wrath (hidden, on the casting stack): after casting AOM_CHI_CD = n, minus one each round start; the spell can be cast again only at 0 (checked by the spell script).
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local CD = "AOM_CHI_CD"
function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() then return end
	local n = unit:getBonusesValue({ type = CD })
	if n <= 0 then return end
	G.drop(server, battle, unit, CD)
	if n > 1 then G.add(server, battle, unit, { type = CD, val = n - 1 }) end
end
return Script
