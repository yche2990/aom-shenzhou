-- An area opened on the battlefield by a Shenzhou god power (the way of the Aztec aomAztSite): places an obstacle (the picture; the peach grove can stop stacks walking in),
-- then gives every stack of the casting side the hidden battle script combat/aomChiGpZone (same stacking per cast), resolved once each round start by the stack with the lowest ID.
--   kind  peach   Peach Blossom Paradise: friendly stacks within radius Morale +2, heal val
--         field   Field of Fine Grain: friendly stacks on the field (the target hex and the adjacent hex on our side) heal val and take no ranged damage this round
--         forest  Forest Shelter: enemy ground stacks within radius are entangled (cannot move), friendly stacks heal val
--         drought Drought Demon: enemies within radius Defense -("def" x power / power value), take val fire damage
--         prairie Prairie Fire: fire starts on the target hex and burns one ring further each round, enemies reached take val fire damage
--         wall    Earth Wall: earth walls rise on the empty hexes around the friendly target (block movement), no script
--   val = spell value (power x power + levelPower, with specialty and Heaven-Human Resonance) x "factor"; lasts "turns" rounds, one more with patron affinity. Resolved once at once when cast.
local Base = require("spells/spellEffect")
local Sac = require("spells/aomChiGpCommon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:applicableGeneral(mechanics, problem) return true end
function Script:applicableTarget(mechanics, problem, target)
	if self.kind ~= "wall" then return true end
	for _, dest in ipairs(target) do
		local u = dest.unit or (dest.hex and mechanics:getBattle():getUnitByPos(dest.hex, true))
		if u and u:isAlive() and u:getSide() == mechanics:getCasterSide() then return true end
	end
	problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget)
	return false
end

--- anchor of the picture: an area of radius r is drawn on an image 132 x r wide, the engine puts the image's lower-left corner at the anchor hex's lower-left corner, so the anchor is r hexes south-west of the centre and r more west (1 west when r = 0); the centre when out of bounds
local function anchor(hex, r)
	local a = hex
	if r <= 0 then a = a:copyToWest() else
		for i = 1, r do a = a:copyToSouthWest() end
		for i = 1, r do a = a:copyToWest() end
	end
	if a:isValid() then return a end
	return hex
end
Script.anchor = anchor
local function obstacle(server, battle, mechanics, side, pos, hexes, turns, opt)
	server:addObstacle(battle, {
		pos = pos, obstacleType = ENUM.ObstacleType.spellCreated, spell = mechanics:getSpell(),
		casterSpellPower = 1, spellLevel = 0, casterSide = side, turnsRemaining = turns,
		hidden = false, passable = opt.passable ~= false, nativeVisible = true, trap = opt.trap == true,
		removeOnTrigger = false, minimalDamage = 0, appearSound = "", appearAnimation = opt.appear or opt.anim or "", animation = opt.anim or "",
		removalAnimation = "", customSize = hexes })
end
Script.obstacle = obstacle

--- the two hexes of the Field of Fine Grain: the target hex and the one on its side facing us (the other side when there is none)
local function fieldHexes(battle, hex, side)
	local out = { hex }
	local a = side == ENUM.BattleSide.attacker and hex:copyToWest() or hex:copyToEast()
	if not (a:isValid() and a:isAvailable()) then a = side == ENUM.BattleSide.attacker and hex:copyToEast() or hex:copyToWest() end
	if a:isValid() and a:isAvailable() then out[#out + 1] = a end
	return out
end
Script.fieldHexes = fieldHexes

function Script:apply(mechanics, server, target)
	local battle, side = mechanics:getBattle(), mechanics:getCasterSide()
	local hex, unit = nil, nil
	for _, dest in ipairs(target) do
		if dest.unit then unit = dest.unit; hex = dest.unit:getPosition() break end
		if dest.hex and dest.hex:isValid() then hex = dest.hex; unit = battle:getUnitByPos(dest.hex, true) break end
	end
	if hex == nil then return end
	local val = math.floor(mechanics:applySpecificSpellBonus(mechanics:getEffectValue()) * (self.factor or 1))
	local turns = (self.turns or 2) + Sac.extra(self, mechanics)
	local real = Sac.real(server)
	if self.kind == "wall" then
		if unit == nil then return end
		if not real then      -- AI simulation: counted as one defence bonus of this stack (not kept in the real battle)
			server:addUnitBonus(battle, unit, { type = "GENERAL_DAMAGE_REDUCTION", subtype = "damageTypeMelee", val = 100, duration = ENUM.BonusDuration.nTurns, turns = 1,
				sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber }, false)
			return
		end
		local hs, seen = {}, {}
		local own = unit:getHexes()
		for i = 1, own:size() do seen[own:at(i):getX() * 100 + own:at(i):getY()] = true end
		local around = unit:getSurroundingHexes()
		for i = 1, around:size() do
			local h = around:at(i)
			if h:isValid() and h:isAvailable() and not seen[h:getX() * 100 + h:getY()] and battle:getUnitByPos(h, true) == nil and #battle:getObstaclesOnPos(h, false) == 0 then
				seen[h:getX() * 100 + h:getY()] = true; hs[#hs + 1] = h
			end
		end
		for _, h in ipairs(hs) do obstacle(server, battle, mechanics, side, anchor(h, 0), { h }, turns, { passable = false, anim = self.anim, appear = self.appear }) end
		Sac.log(server, battle, 46, { unit:getCreature():getNameTextID(unit:getCount()) }, { #hs, turns })
		Sac.advance(mechanics, server)
		return
	end
	local x, y = hex:getX(), hex:getY()
	local r = self.radius or 1
	if real then
		local hs = (self.kind == "field") and fieldHexes(battle, hex, side) or Sac.hexesAround(battle, x, y, self.kind == "prairie" and 1 or r)
		local pr = (self.kind == "field") and 0 or ((self.kind == "prairie") and 1 or r)
		obstacle(server, battle, mechanics, side, anchor(hex, pr), hs, turns, { trap = self.trap, anim = self.anim, appear = self.appear })
	end
	local tag = mechanics:getSpell():getJsonKey() .. "@" .. x .. "," .. y
	local info = { kind = self.kind, x = x, y = y, radius = r, animation = self.animation or "", left = turns, ring = 1, def = 0, x2 = -1, y2 = -1,
		spell = mechanics:getSpell():getJsonKey(), ground = self.ground or "" }
	if self.kind == "field" then
		local hs = fieldHexes(battle, hex, side)
		if hs[2] then info.x2 = hs[2]:getX(); info.y2 = hs[2]:getY() end
	end
	if self.def then info.def = math.max(1, math.floor(mechanics:getEffectPower() / 2) + self.def) end
	local Z = require("aom-shenzhou:combat/aomChiGpZone")
	-- resolve once at once when cast (rounds not reduced)
	Z.settle(server, battle, side, info, val, real)
	if not real then return end
	Sac.advance(mechanics, server)
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side and not u:isTurret() end)) do
		server:addUnitBonus(battle, u, {
			type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiGpZone", val = val,
			duration = ENUM.BonusDuration.oneBattle, hidden = true, sourceType = ENUM.BonusSource.other, stacking = tag, addInfo = info
		}, true)
	end
end

--- hover when picking targets: the Shenzhou placing cursor aomChiCursorPlace (config/cursors.json);
--- text copies the engine defaults: hex "Cast X" (core.genrltxt.26); aomChiGpEarthWall stack "Cast X on Y" (27), "Select spell target" when it cannot be cast (23)
function Script:describeTargetStep(mechanics, partialTarget, hoveredHex)
	if hoveredHex == nil or not hoveredHex:isValid() or mechanics:isMassive() or #partialTarget > 0 then return nil end
	local spell = mechanics:getSpell()
	local spellName = spell:getNameTextID()
	if spell:getJsonKey():find("aomChiGpEarthWall", 1, true) then
		local battle = mechanics:getBattle()
		local unit = battle:getUnitByPos(hoveredHex, true) or battle:getUnitByPos(hoveredHex, false)
		local names = { spellName }
		if unit ~= nil then table.insert(names, unit:getCreature():getNameTextID(unit:getCount())) end
		return { cursor = "aomChiCursorPlace", text = { append = { "core.genrltxt.27" }, replaceStrings = names }, blockedText = { append = { "core.genrltxt.23" } } }
	end
	return { cursor = "aomChiCursorPlace", text = { append = { "core.genrltxt.26" }, replaceStrings = { spellName } } }
end
return Script
