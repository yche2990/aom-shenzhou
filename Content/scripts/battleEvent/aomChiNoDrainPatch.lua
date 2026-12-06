local Script = setmetatable({}, {__index = Base})
Script.__index = Script

--- Shenzhou: patch of the engine's life drain script (core:lifeDrain). Paoxiao Seal, Seal of the Fiends (hidden marker AOM_CHI_NODRAIN):
--- when the troops of its hero are hit by a draining enemy, the damage to these troops does not count for the drain.
function Script:onAfterAttack(server, battle, unit, other, payload)
	if payload and payload.targets then
		local kept, blocked = {}, false
		for _, t in ipairs(payload.targets) do
			if t.unit and t.unit:hasBonuses({ type = "AOM_CHI_NODRAIN" }) then blocked = true else table.insert(kept, t) end
		end
		if blocked then
			local p = {}
			for k, v in pairs(payload) do p[k] = v end
			p.targets = kept
			return Base.onAfterAttack(self, server, battle, unit, other, p)
		end
	end
	return Base.onAfterAttack(self, server, battle, unit, other, payload)
end

return Script
