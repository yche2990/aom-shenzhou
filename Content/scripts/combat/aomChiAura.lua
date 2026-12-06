-- Stratagem (Jiang Ziya): at each round start and after each move, adjacent allies Attack +val (one round). Like the Greek aomGreAura.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local ST = "aomChiAura"
local function apply(self, server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	for _, v in ipairs(G.around(battle, unit, function(v) return G.ally(battle, unit, v) end)) do
		G.dropTag(server, battle, v, ST)
		G.add(server, battle, v, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = self.val or 2, turns = 1, tag = ST })
	end
end
function Script:onBattleStart(server, battle, unit) apply(self, server, battle, unit) end
function Script:onRoundStart(server, battle, unit) apply(self, server, battle, unit) end
function Script:onAfterMove(server, battle, unit) apply(self, server, battle, unit) end
return Script
