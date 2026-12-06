-- Extra damage: after an attack every enemy hit takes another val% of this hit's damage.
--   school: skipped by immunity to this school (Wen Zhong's thunder whip: air); once: once per battle (Yang Jian's Howling Dog); ranged: only when shooting; log: battle log line.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local USED = "AOM_CHI_EXTRA_USED"
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not G.first(payload) or (self.ranged and not payload.ranged) then return end
	if self.once and unit:hasBonuses({ type = USED }) then return end
	local hits = {}
	for _, t in ipairs(payload.targets) do
		local u = t.unit
		if G.foe(battle, unit, u) and (t.damage or 0) > 0 and not u:isInvincible() and not (self.school and G.immune(u, self.school)) then
			hits[#hits + 1] = { u = u, hp = math.max(1, math.floor(t.damage * (self.val or 30) / 100)) }
		end
	end
	if #hits == 0 then return end
	if self.once then G.add(server, battle, unit, { type = USED, val = 1, hidden = true }) end
	local us = {}
	for _, h in ipairs(hits) do us[#us + 1] = h.u end
	G.anim(server, battle, us, self.school == "air" and G.FX.bolt or G.FX.hit, true)
	local total = G.hurt(server, battle, hits)
	if total > 0 then G.log(server, battle, self.log or 26, { G.name(self.log == 28 and hits[1].u or unit) }, { total }) end
end
return Script
