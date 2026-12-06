-- Siege Crossbow (Shenzhou war machine): each bolt that hits the main target pierces to the adjacent enemy right behind it (the far side from the crossbow, same row) and deals half of this bolt's damage.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function hexAt(battle, x, y)
	local arr = battle:getAllPossibleHexes()
	for i = 1, arr:size() do local h = arr:at(i); if h:getX() == x and h:getY() == y then return h end end
	return nil
end

function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or not payload.ranged or not payload.targets or not unit:isAlive() then return end
	local t = payload.targets[1]
	if not t or not t.unit or (t.damage or 0) <= 0 then return end
	local v = t.unit
	local ax, tx, ty = unit:getPosition():getX(), v:getPosition():getX(), v:getPosition():getY()
	local dir = tx >= ax and 1 or -1
	local back = nil
	for step = 1, 2 do      -- two-hex targets: skip the second hex it occupies
		local h = hexAt(battle, tx + dir * step, ty)
		if h then
			local u = battle:getUnitByPos(h, true)
			if u and u:unitID() ~= v:unitID() then back = u break end
		end
	end
	if not back or not G.foe(battle, unit, back) then return end
	G.anim(server, battle, { back }, G.FX.hit, true)      -- the pierced stack also shows the hit effect
	local d = G.hurt(server, battle, { { u = back, hp = math.max(1, math.floor(t.damage / 2)) } })
	if d > 0 and G.real(server) then server:refreshBattleUnits(battle); G.log(server, battle, 97, { G.name(back) }, { d }) end
end
return Script
