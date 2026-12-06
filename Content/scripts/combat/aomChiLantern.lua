-- Sky lantern: Light - at each round start and after each move, adjacent enemies Defense -val (one round); Sky Fire - when shot down, adjacent enemies take fire x the lantern's starting count fire damage.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local ST = "aomChiLit"
local function light(self, server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	for _, v in ipairs(G.around(battle, unit, function(v) return G.foe(battle, unit, v) end)) do
		G.dropTag(server, battle, v, ST)
		G.add(server, battle, v, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = -(self.val or 3), turns = 1, tag = ST })
	end
end
function Script:onBattleStart(server, battle, unit) light(self, server, battle, unit) end
function Script:onRoundStart(server, battle, unit) light(self, server, battle, unit) end
function Script:onAfterMove(server, battle, unit) light(self, server, battle, unit) end
function Script:onDeath(server, battle, unit)
	if unit:isClone() then return end
	local hp = (self.fire or 6) * math.max(1, unit:getBaseAmount())
	local list, us = {}, {}
	for _, v in ipairs(G.around(battle, unit, function(v) return G.foe(battle, unit, v) and not v:isInvincible() and not G.immune(v, "fire") end)) do list[#list + 1] = { u = v, hp = hp }; us[#us + 1] = v end
	if #list == 0 then return end
	G.anim(server, battle, us, G.FX.lantern, true)
	local total = G.hurt(server, battle, list)
	server:refreshBattleUnits(battle)
	if total > 0 then G.log(server, battle, 19, {}, { #list, total }) end
end
return Script
