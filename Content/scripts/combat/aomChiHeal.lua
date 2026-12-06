-- Auspicious (Qilin, Auspicious Qilin): at each round start (round 1 too), heals itself and every hurt friendly living stack within range hexes by val per qilin, no resurrection.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function go(self, server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	local amount = (self.val or 5) * unit:getCount()
	local healed, total = {}, 0
	local list = G.within(battle, unit, self.range or 2, function(v) return G.ally(battle, unit, v) and v:isLiving() end)
	list[#list + 1] = unit
	for _, v in ipairs(list) do
		local miss = v:getMaxHealth() - v:getFirstHPleft()
		local hp = math.min(amount, miss)
		if hp > 0 then server:healUnit(battle, v, hp, ENUM.HealLevel.heal, ENUM.HealPower.permanent); healed[#healed + 1] = v; total = total + hp end
	end
	if #healed == 0 then return end
	G.anim(server, battle, healed, G.FX.heal, true)
	server:refreshBattleUnits(battle)
	G.log(server, battle, 10, { G.name(unit) }, { #healed, total })
end
function Script:onBattleStart(server, battle, unit) go(self, server, battle, unit) end
function Script:onRoundStart(server, battle, unit) go(self, server, battle, unit) end
return Script
