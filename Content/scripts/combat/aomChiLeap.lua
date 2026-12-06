-- Pounce (Winged Pixiu): when it moved before attacking in this action, the other enemies around the target take val% of this hit's damage (not retaliation or second strike). Like the Aztec aomAztLeap.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local MOVED = "AOM_CHI_LEAP_MOVED"
function Script:onBeforeMove(server, battle, unit)
	if not unit:isAlive() or unit:hasBonuses({ type = MOVED }) then return end
	G.add(server, battle, unit, { type = MOVED, val = 1, turns = 1, hidden = true })
end
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not G.first(payload) or payload.ranged or not unit:hasBonuses({ type = MOVED }) then return end
	local main = payload.targets[1]
	if not main or not main.unit or (main.damage or 0) <= 0 then return end
	local seen = { [unit:unitID()] = true }
	for _, t in ipairs(payload.targets) do if t.unit then seen[t.unit:unitID()] = true end end
	local hp = math.max(1, math.floor(main.damage * (self.val or 30) / 100))
	local hits = G.around(battle, main.unit, function(v) return G.foe(battle, unit, v) and not seen[v:unitID()] and not v:isInvincible() end)
	if #hits == 0 then return end
	local list = {}
	for _, v in ipairs(hits) do list[#list + 1] = { u = v, hp = hp } end
	G.anim(server, battle, hits, G.FX.pounce, true)
	local total = G.hurt(server, battle, list)
	if total > 0 then G.log(server, battle, 9, { G.name(unit) }, { #hits, total }) end
end
function Script:onActionFinished(server, battle, unit, other)
	if other == nil or other:unitID() ~= unit:unitID() then return end
	G.drop(server, battle, unit, MOVED)
end
return Script
