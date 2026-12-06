-- Age of Mythology relics - Manual of Siege: patch of the engine's spells/catapult (appended to the patches of core:catapult in scripts.json, the same way as the Egyptian Buhen Stele and the Aztec wall guard; they all work together).
--   Archimedes' Ledger (AOM_RL_ARCHI, val adds up; +1 more on the fused artifact): the catapult fires val more shots each round.
--   Diamond Tile (defender has AOM_RL_TILE): the first effective shot at each of the four wall sections does no damage (recorded on the marked stack, AOM_RL_TILE_HIT).
--   Trojan Gate Hinge (attacker has AOM_RL_HINGE): a siege shot that hits the gate brings it down at once.
--   The hero's Earthquake (mass cast) is not affected.
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local ARCHI, TILE, HIT, HINGE, LOG = "AOM_RL_ARCHI", "AOM_RL_TILE", "AOM_RL_TILE_HIT", "AOM_RL_HINGE", "AOM_RL_LOG"
local GATE = ENUM.WallPart.gate
local WALL = { [ENUM.WallPart.upperWall] = true, [ENUM.WallPart.overGate] = true, [ENUM.WallPart.belowGate] = true, [ENUM.WallPart.bottomWall] = true }

local function holder(battle, pred, t)
	local ok, list = pcall(function()
		return battle:getUnitsIf(function(u) return u:isAlive() and pred(u) and u:hasBonuses({ type = t }) end)
	end)
	return ok and #list > 0 and list[1] or nil
end
local function real(server) return not server.describeChanges or server:describeChanges() end
local function log(server, battle, n) if real(server) then server:appendLog(battle, { append = { "core.bonus." .. LOG .. ".description." .. n } }) end end
local function tileUsed(u, part)
	local key = "aomRlTile" .. tostring(part)
	return u:getBonuses({ type = HIT }):filter(function(b) return b:getStacking() == key end):size() > 0
end
local function markTile(server, battle, u, part)
	local key = "aomRlTile" .. tostring(part)
	server:addUnitBonus(battle, u, { type = HIT, val = 1, hidden = true, valueType = ENUM.BonusValueType.baseNumber, sourceType = ENUM.BonusSource.other,
		sourceID = key, stacking = key, duration = ENUM.BonusDuration.oneBattle }, false)
end

function Script:apply(mechanics, server, target)
	local attacker = mechanics:getUnitCaster()
	if attacker == nil or mechanics:isMassive() then return Base.apply(self, mechanics, server, target) end
	local battle, side = mechanics:getBattle(), attacker:getSide()
	local extra = 0
	pcall(function() extra = attacker:getBonusesValue({ type = ARCHI }) end)
	local tile = holder(battle, function(u) return u:getSide() ~= side end, TILE)
	local hinge = holder(battle, function(u) return u:getSide() == side end, HINGE)
	if extra <= 0 and tile == nil and hinge == nil then return Base.apply(self, mechanics, server, target) end

	local proxy = setmetatable({}, { __index = function(_, k)
		local f = server[k]
		if type(f) == "function" then return function(_, ...) return f(server, ...) end end
		return f
	end })
	proxy.catapultAttack = function(_, b, a, part, dmg)
		if hinge ~= nil and part == GATE then
			local left = battle:getWallState(GATE) or 0
			if left > 0 then dmg = math.max(dmg, left); log(server, battle, 2) end
		elseif tile ~= nil and dmg > 0 and WALL[part] and tile:isAlive() and not tileUsed(tile, part) then
			if real(server) then markTile(server, battle, tile, part) end
			dmg = 0; log(server, battle, 1)
		end
		return server:catapultAttack(b, a, part, dmg)
	end

	local old = self.targetsToAttack
	self.targetsToAttack = (old or 0) + math.max(0, extra)
	if extra > 0 then log(server, battle, 3) end
	local ok, err = pcall(Base.apply, self, mechanics, proxy, target)
	self.targetsToAttack = old
	if not ok then error(err) end
end

return Script
