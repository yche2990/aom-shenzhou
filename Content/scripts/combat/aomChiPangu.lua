-- Pangu Banner (fused again from four fused artifacts: Seal of the Fiends, Relics of the Three Sovereigns, Classic of Mountains and Seas, Book of Chaos; in the compat-lmods submod) - Pangu Splits Heaven and Earth:
--   battle start: full-screen animation (Pangu raises his axe and splits chaos); every enemy stack gets a visible "Heaven and Earth Will Part", right-click to see the rounds left.
--   both sides carry the Pangu Banner: they cancel out and nothing happens (two Pangus cannot split heaven and earth).
--   at the start of rounds 1-8: summons a random Shenzhou myth hero (the twelve descended heroes and campaign characters) and a true divine beast (True Four Fiends: Qiongqi, Taowu, Paoxiao, Dijiang; True Four Symbols: Azure Dragon Mengzhang, White Tiger Jianbing, Vermilion Bird Lingguang, Black Tortoise Zhiming), no repeats.
--   the beasts are one True Four Fiend (level 8) and one True Four Symbol (level 10); at the start of the next round they do a field attack (aomChiTrueBeast).
--   round 9 start: all myth heroes that have not come yet descend. Each one comes only once, as a tribute.
--   end of round 9 (start of round 10, before anyone acts): all enemy stacks still on the field return to chaos - first rebirth is marked as used, then all health is removed and the bodies taken away,
--   no rebirth, no resurrection, counted as destroyed as usual. No exceptions (bosses, guardians, commanders and war machines too); arrow towers do not count.
-- the round count is kept on every friendly stack (AOM_CHI_PANGU_RD), the countdown on every enemy stack (AOM_CHI_PANGU_DOOM, visible). Resolved only by the friendly "leader".
local Base = require("battleEvent/battleEvent")
local G = require("aom-shenzhou:combat/aomChiLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local MARK, RD, DOOM, OFF = "AOM_CHI_PANGU", "AOM_CHI_PANGU_RD", "AOM_CHI_PANGU_DOOM", "AOM_CHI_PANGU_OFF"
local function last(self) return (self.val and self.val >= 2) and self.val or 9 end      -- the number of rounds is the val of the artifact bonus (9)
local HEROES = { "aomChiWenZhong", "aomChiJiangZiya", "aomChiNezha", "aomChiLiJing", "aomChiJulingshen", "aomChiYangJian",
	"aomChiChiyou", "aomChiCangjie", "aomChiShiji", "aomChiHouyi", "aomChiHuangTianhua", "aomChiLimu" }
local BEASTS = { "aomChiTrueQiongqi", "aomChiTrueTaowu", "aomChiTruePaoxiao", "aomChiTrueDijiang", "aomChiTrueQinglong", "aomChiTrueBaihu", "aomChiTrueZhuque", "aomChiTrueXuanwu" }

local function units(battle, pred) return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and not u:isTurret() and pred(u) end) end
local function round(battle, side)
	local r = 0
	for _, u in ipairs(units(battle, function(u) return u:getSide() == side end)) do r = math.max(r, u:getBonusesValue({ type = RD })) end
	return r
end
local function setRound(server, battle, side, r)
	for _, u in ipairs(units(battle, function(u) return u:getSide() == side end)) do
		G.dropTag(server, battle, u, "aomChiPanguRd", RD)
		G.add(server, battle, u, { type = RD, val = r, tag = "aomChiPanguRd", hidden = true })
	end
end
local function setDoom(server, battle, side, left)
	for _, u in ipairs(units(battle, function(u) return u:getSide() ~= side end)) do
		G.dropTag(server, battle, u, "aomChiPanguDoom", DOOM)
		if left > 0 then G.add(server, battle, u, { type = DOOM, val = left, tag = "aomChiPanguDoom" }) end
	end
end
local function summon(server, battle, unit, id, n)
	local c = LIBRARY:getCreatureByName("aom-shenzhou:" .. id)
	if c == nil or n < 1 then return nil end
	local pos = battle:getAvailableHex(c, unit:getSide(), unit:getPosition())
	if not pos or not pos:isValid() then return nil end
	server:addUnit(battle, { count = n, type = c, side = unit:getSide(), position = pos, summoned = true })
	return c
end

function Script:onBattleStart(server, battle, unit)
	if not unit:isAlive() or unit:isTurret() or not G.leader(battle, unit) or not G.real(server) then return end
	local side = unit:getSide()
	if #units(battle, function(u) return u:getSide() ~= side and u:hasBonuses({ type = MARK }) end) > 0 then
		for _, u in ipairs(units(battle, function(u) return u:getSide() == side end)) do G.add(server, battle, u, { type = OFF, val = 1, hidden = true }) end
		G.log(server, battle, 130, {}, {})
		return
	end
	G.screen(server, battle, "Pangu")
	setRound(server, battle, side, 1)
	setDoom(server, battle, side, last(self))
	G.log(server, battle, 131, {}, { last(self) })
	self:wave(server, battle, unit, 1)
end

local function pick(server, battle, unit, list, mark, tag)
	local side, done = unit:getSide(), {}
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:getSide() == side and u:hasBonuses({ type = mark }) end)) do
		local bl = u:getBonuses({ type = mark })
		for k = 1, bl:size() do done[bl:getBonus(k):getVal()] = true end
	end
	local pool = {}
	for i = 1, #list do if not done[i] then pool[#pool + 1] = i end end
	if #pool == 0 then return nil end
	local i = pool[server:rngInt(1, #pool)]
	local c = summon(server, battle, unit, list[i], 1)
	if c == nil then return nil end
	for _, u in ipairs(units(battle, function(u) return u:getSide() == side end)) do
		G.add(server, battle, u, { type = mark, val = i, tag = tag .. i, hidden = true })
	end
	return c
end
--- rounds 1-8: one myth hero + one true divine beast (True Four Fiends, True Four Symbols, no repeats); round 9: all remaining myth heroes descend. Each comes only once, as a tribute.
function Script:wave(server, battle, unit, r)
	local LAST = last(self)
	if r < LAST then
		local h = pick(server, battle, unit, HEROES, "AOM_CHI_PANGU_HERO", "aomChiPanguHero")
		local b = pick(server, battle, unit, BEASTS, "AOM_CHI_PANGU_BEAST", "aomChiPanguBeast")
		server:refreshBattleUnits(battle)
		if h or b then G.log(server, battle, 132, { h and h:getNameTextID(1) or "", b and b:getNameTextID(1) or "" }, { LAST - r + 1 }) end
	elseif r == LAST then
		local n = 0
		while pick(server, battle, unit, HEROES, "AOM_CHI_PANGU_HERO", "aomChiPanguHero") do n = n + 1 end
		server:refreshBattleUnits(battle)
		G.log(server, battle, 133, {}, { n })
	end
end

function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isTurret() or not G.leader(battle, unit) or not G.real(server) then return end
	local side = unit:getSide()
	if unit:hasBonuses({ type = OFF }) then return end
	local r, LAST = round(battle, side), last(self)
	if r < 1 or r > LAST then return end
	r = r + 1
	setRound(server, battle, side, r)
	if r <= LAST then
		setDoom(server, battle, side, LAST - r + 1)
		self:wave(server, battle, unit, r)
		return
	end
	-- round 9 is over: return to chaos
	local foes = units(battle, function(u) return u:getSide() ~= side end)
	for _, u in ipairs(foes) do
		if not u:hasBonuses({ type = "REBIRTH_SPENT" }) then G.add(server, battle, u, { type = "REBIRTH_SPENT", val = 1, hidden = true }) end
	end
	G.anim(server, battle, foes, G.FX.rot, true)
	for _, u in ipairs(foes) do
		if u:isAlive() then server:damageUnit(battle, u, u:getAvailableHealth()) end
		server:removeUnit(battle, u)
	end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 134, {}, { #foes })
end

return Script
