-- Path of Poison / Path of Scorched Earth (the three Fei forms): after each move, enemies adjacent to where it stops are poisoned (mode = poison, the original poison spell.poison)
-- or burn (mode = fire, each round val x this stack's count / 10, 1 round).
-- Bringer of Disaster (mode = dread, shared by the three Fei forms, aomChiDread in scripts.json): adjacent enemies Morale -val, one round.
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onAfterMove(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	local foes = G.around(battle, unit, function(v) return G.foe(battle, unit, v) and not v:isInvincible() and not v:isTurret() end)
	if #foes == 0 then return end
	if self.mode == "dread" then
		for _, v in ipairs(foes) do G.add(server, battle, v, { type = "MORALE", val = -(self.val or 1), turns = 1, tag = "aomChiDread" }) end
		G.anim(server, battle, foes, G.FX.chaos or G.FX.poison, true)
		server:refreshBattleUnits(battle)
		return
	end
	if (self.mode or "poison") == "poison" then
		local list = {}
		for _, v in ipairs(foes) do if v:isLiving() and not G.immune(v, "earth") then list[#list + 1] = v end end
		if #list == 0 then return end
		G.spell(server, battle, unit, "core:poison", list)
		G.log(server, battle, 6, { G.name(unit) }, { #list })
	else
		local dmg, lit = math.max(1, math.floor((self.val or 10) * unit:getCount() / 10)), {}
		for _, v in ipairs(foes) do if G.ignite(server, battle, v, dmg, 1) then lit[#lit + 1] = v end end
		if #lit == 0 then return end
		G.anim(server, battle, lit, G.FX.fire, true)
		server:refreshBattleUnits(battle)
		G.log(server, battle, 7, { G.name(unit) }, { #lit })
	end
end
return Script
