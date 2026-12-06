--- Shared library of Shenzhou (only used through require("aom-shenzhou:combat/aomChiLib"), not registered as a script; adapted from the Egyptian aomEgyLib).
local M = {}
M.FX = { hit = "aom/chi/fx/stHit.json", fire = "aom/chi/fx/stBurn.json", poison = "aom/chi/fx/stPoison.json", heal = "aom/chi/fx/stHeal.json",
	bolt = "aom/chi/fx/spThunder.json", water = "aom/chi/fx/spFlood.json", flash = "aom/chi/fx/stFlash.json", rain = "aom/chi/fx/stRain.json",
	rot = "aom/chi/fx/stCrack.json", revive = "aom/chi/fx/stRevive.json", pounce = "aom/chi/fx/stPounce.json", guard = "aom/chi/fx/stGuard.json",
	gold = "aom/chi/fx/stGold.json", lantern = "aom/chi/fx/stSkyFire.json", rage = "aom/chi/fx/stRage.json", chaos = "aom/chi/fx/stChaos.json" }      -- cut frames baked from the original effects
--- sounds (Age of Mythology sounds, trimmed): effect path -> sounds/aom/chi/fx_<name>.ogg
M.SND = {}
for k, v in pairs(M.FX) do M.SND[v] = "aom/chi/fx_" .. k .. ".ogg" end
local function sideSnd(name) return "aom/chi/fx_" .. ((name:sub(1, 3) == "gua") and "gua" or (name:sub(1, 2) == "su") and "su" or "taiji") .. ".ogg" end
local SCRSND = { Hex = "scrHex", Sanhuang = "scrSanhuang", Pangu = "scrPangu", Ult = "scrSanhuang", Wuxing = "scrSanhuang", Sixiong = "scrPangu", True = "scrPangu" }
local LEGEND = { Bingzhu = 1, Jiufu = 1, Guiyeku = 1, Jiulong = 1, Qinyou = 1, Sheri = 1 }
local function scrSnd(name)
	for p, f in pairs(SCRSND) do if name:sub(1, #p) == p then return "aom/chi/fx_" .. f .. ".ogg" end end
	return "aom/chi/fx_" .. (LEGEND[name] and "scrLegend" or "scrPlot") .. ".ogg"
end
function M.real(server) return not server.describeChanges or server:describeChanges() end
-- visible effects that scripts put on stacks all carry a name, a description and an icon, so the creature window shows what it is and how many rounds are left.
-- The engine only accepts descriptions in the form "@text id"; plain strings from Lua are dropped. So each "name x effect"
-- is registered in bonuses.json as a display bonus type AOM_CHI_FX_<name>_<effect> (descriptions in both languages with ${val}),
-- the bonus that really works is hidden, and a display bonus with the same stacking and duration is added. Unregistered combinations stay as before (the engine's own description).
-- Name: b.fxkey (trigram, pure hexagram etc.) or the tag/stacking without the aomChi prefix, upper-cased.
local TAGICON = { aomChiBamen = "bagua", aomChiYY = "taiji", aomChiYYBurst = "taiji", aomChiTai = "hex", aomChiPi = "hex", aomChiAura = "stratagem", aomChiLit = "lantern",
	aomChiHerb = "rain", aomChiChidi = "crack", aomChiGuiyeku = "dread", aomChiFengshen = "plotFengshen", aomChiLotus = "plotLotus", aomChiHuaguo = "plotHuaguo",
	aomChiJiutian = "vanish", aomChiQueqiao = "auspice", aomChiZhuolu = "longwei", aomChiTaste = "revive", aomChiPeach = "renshou" }
-- bonus types the engine gives no icon get a default icon when a script adds them (otherwise the creature window shows an empty frame)
local DEFICON = { MORALE = "valor", LUCK = "auspice", GENERAL_DAMAGE_REDUCTION = "block", SPELL_DAMAGE_REDUCTION = "bixie", ADDITIONAL_RETALIATION = "reverse",
	ADDITIONAL_ATTACK = "repeater", BLOCKS_RETALIATION = "charge", NO_RETALIATION = "dread", NOT_ACTIVE = "stunned", BIND_EFFECT = "spine", MIND_IMMUNITY = "bixie",
	NEGATIVE_EFFECTS_IMMUNITY = "bixie", SPELL_SCHOOL_IMMUNITY = "bixie", SPELL_IMMUNITY = "bixie", STACK_HEALTH = "renshou", POISON = "venom" }
local function defIcon(b)
	if b.type == "PRIMARY_SKILL" then return (b.subtype == "primarySkill.defence") and "block" or "axe" end
	if b.type == "STACKS_SPEED" then return (b.val or 0) >= 0 and "pounce" or "cooldown" end
	return DEFICON[b.type]
end
--- effect kinds (matching KIND of gen_fx.py) and the shown value (absolute value; the sign is in the description)
local function kindOf(b)
	local t, v = b.type, b.val or 0
	local ud = v >= 0 and "UP" or "DN"
	if t == "PRIMARY_SKILL" then return ((b.subtype == "primarySkill.defence") and "DEF" or "ATK") .. ud, math.abs(v)
	elseif t == "MORALE" then return "MOR" .. ud, math.abs(v) elseif t == "LUCK" then return "LUCK" .. ud, math.abs(v)
	elseif t == "STACKS_SPEED" then return "SPD" .. ud, math.abs(v)
	elseif t == "GENERAL_DAMAGE_REDUCTION" then
		local w = (b.subtype == "damageTypeRanged") and "RNG" or ((b.subtype == "damageTypeMelee") and "MEL" or "ALL")
		return w .. (v >= 0 and "RED" or "VUL"), math.abs(v)
	elseif t == "SPELL_DAMAGE_REDUCTION" then return "SPLRED", math.abs(v)
	elseif t == "ADDITIONAL_RETALIATION" then return "RETAL", math.abs(v) elseif t == "ADDITIONAL_ATTACK" then return "ATK2", 1
	elseif t == "BLOCKS_RETALIATION" then return "BLOCK", 1 elseif t == "FLYING" then return "FLY", 1
	elseif t == "MIND_IMMUNITY" then return "MIND", 1 elseif t == "NEGATIVE_EFFECTS_IMMUNITY" then return "NEGIMM", 1
	elseif t == "BIND_EFFECT" then return "BIND", 1 elseif t == "NO_RETALIATION" then return "NORET", 1 end
	return nil
end
local FXOK = {}      -- whether a display type is registered (the engine errors on unknown type names; checked once with pcall and cached)
local function fxExists(u, t)
	if FXOK[t] == nil then FXOK[t] = pcall(function() return u:hasBonuses({ type = t }) end) end
	return FXOK[t]
end
--- pick an icon; when a name can be shown, make b hidden and return the display bonus type and value (added by M.addFx)
local function describe(b, u)
	local key = b.fxkey or b.tag or b.stacking; b.fxkey = nil; b.name = nil
	if b.hidden then return nil end
	local tg = b.tag or b.stacking
	local ic = b.icon or (tg and TAGICON[tg]) or defIcon(b)
	if ic and not ic:find("/") then ic = "aom/chi/abicons/" .. ic .. ".png" end
	b.icon = ic
	if not key or b.description then return nil end
	local kind, v = kindOf(b); if not kind then return nil end
	local t = "AOM_CHI_FX_" .. string.upper((key:gsub("^aomChi", ""))) .. "_" .. kind
	if u == nil or not fxExists(u, t) then return nil end
	b.hidden = true
	return { type = t, val = v, icon = ic }
end
M.describe = describe
--- add the display bonus: same source, stacking and duration as the real bonus, so dropTag and expiry remove both
function M.addFx(server, battle, u, b, fx)
	server:addUnitBonus(battle, u, { type = fx.type, val = fx.val, valueType = ENUM.BonusValueType.baseNumber, sourceType = b.sourceType or ENUM.BonusSource.other,
		sourceID = b.sourceID, stacking = b.stacking, duration = b.duration, turns = b.turns, icon = fx.icon }, false)
end
function M.add(server, battle, u, b)
	local fx = describe(b, u)
	b.valueType = b.valueType or ENUM.BonusValueType.baseNumber
	if b.tag then b.sourceID = b.tag; b.stacking = b.tag; b.tag = nil end
	b.sourceType = b.sourceType or ENUM.BonusSource.other
	if b.turns and not b.duration then b.duration = ENUM.BonusDuration.nTurns end
	b.duration = b.duration or ENUM.BonusDuration.oneBattle
	server:addUnitBonus(battle, u, b, false)
	if fx then M.addFx(server, battle, u, b, fx) end
end
--- one effect changing several values (yin-yang Defense +2, Speed -1 and so on): all real bonuses hidden, one combined display bonus
--- AOM_CHI_FX_<effect>_<kind1>_<kind2> (value from the first item that has one; without a registered combined type they are shown one by one)
local FLAG = { FLY = true, ATK2 = true, BLOCK = true, MIND = true, NEGIMM = true, BIND = true, NORET = true }
function M.addGroup(server, battle, u, list)
	local kinds, key, val = {}, nil, nil
	for _, b in ipairs(list) do
		local k, v = kindOf(b)
		if not k or b.hidden or b.description then kinds = nil; break end
		kinds[#kinds + 1] = k
		if val == nil and not FLAG[k] then val = v end
		key = key or b.fxkey or b.tag or b.stacking
	end
	local t = kinds and key and ("AOM_CHI_FX_" .. string.upper((key:gsub("^aomChi", ""))) .. "_" .. table.concat(kinds, "_"))
	if not t or not fxExists(u, t) then
		for _, b in ipairs(list) do M.add(server, battle, u, b) end
		return
	end
	local b1 = list[1]
	local tg = b1.tag or b1.stacking
	local ic = b1.icon or (tg and TAGICON[tg]) or defIcon(b1)
	if ic and not ic:find("/") then ic = "aom/chi/abicons/" .. ic .. ".png" end
	for _, b in ipairs(list) do b.fxkey = nil; b.name = nil; b.icon = nil; b.hidden = true; M.add(server, battle, u, b) end
	M.addFx(server, battle, u, b1, { type = t, val = val or 1, icon = ic })
end
function M.drop(server, battle, u, t)
	local old = u:getBonuses({ type = t })
	if old:size() > 0 then server:removeUnitBonuses(battle, u, old) end
end
--- remove bonuses added by M.add with a tag (matched by stacking; BonusFilter has no sourceID field, { sourceID = x } is ignored and returns all bonuses)
function M.dropTag(server, battle, u, tag, t)
	local old = u:getBonuses(t and { type = t } or {}):filter(function(b) return b:getStacking() == tag end)
	if old:size() > 0 then server:removeUnitBonuses(battle, u, old) end
end
function M.foe(battle, a, v) return v ~= nil and v:isAlive() and not v:isGhost() and battle:isHostile(a, v) end
function M.ally(battle, a, v) return v ~= nil and v:isAlive() and not v:isGhost() and not battle:isHostile(a, v) and v:unitID() ~= a:unitID() end
--- myth units: creatures with the AOM_CHI_MYTH marker (the myth units of all Age of Mythology towns have it)
function M.myth(u) return u:hasBonuses({ type = "AOM_CHI_MYTH" }) end
--- Human units: kad-mechanics' KAD_HUMANOID; without kad installed (nobody on the field has this marker), every non-myth unit counts
local KAD = nil      -- Does the bonus type KAD_HUMANOID exist (without kad-mechanics the engine does not know this name and a direct query raises an error)
function M.human(battle, u)
	if KAD == nil then KAD = pcall(function() return u:hasBonuses({ type = "KAD_HUMANOID" }) end) end
	if not KAD then return not M.myth(u) end
	if u:hasBonuses({ type = "KAD_HUMANOID" }) then return true end
	local any = battle:getUnitsIf(function(x) return x:hasBonuses({ type = "KAD_HUMANOID" }) end)
	return #any == 0 and not M.myth(u)
end
--- School immunity (spell school immunity, negative effect immunity, per school or all)
function M.immune(u, school)
	return u:hasBonuses({ type = "SPELL_SCHOOL_IMMUNITY", subtype = "spellSchool." .. school }) or u:hasBonuses({ type = "SPELL_SCHOOL_IMMUNITY", subtype = "spellSchool.any" })
		or u:hasBonuses({ type = "NEGATIVE_EFFECTS_IMMUNITY", subtype = "spellSchool." .. school }) or u:hasBonuses({ type = "NEGATIVE_EFFECTS_IMMUNITY", subtype = "spellSchool.any" })
end
--- Adjacent stacks (deduplicated)
function M.around(battle, u, pred)
	local hexes, out, seen = u:getSurroundingHexes(), {}, { [u:unitID()] = true }
	for i = 1, hexes:size() do
		local v = battle:getUnitByPos(hexes:at(i), true)
		if v and not seen[v:unitID()] and pred(v) then seen[v:unitID()] = true; out[#out + 1] = v end
	end
	return out
end
--- Hex distance (as engine BattleHex::getDistance); a stack uses the nearest of the hexes it occupies
function M.hexDist(a, b)
	local y1, y2 = a:getY(), b:getY()
	local x1, x2 = a:getX() + math.floor(y1 / 2), b:getX() + math.floor(y2 / 2)
	local dx, dy = x2 - x1, y2 - y1
	if (dx >= 0 and dy >= 0) or (dx < 0 and dy < 0) then return math.max(math.abs(dx), math.abs(dy)) end
	return math.abs(dx) + math.abs(dy)
end
function M.dist(u, v)
	local a, b, best = u:getHexes(), v:getHexes(), 99
	for i = 1, a:size() do for j = 1, b:size() do best = math.min(best, M.hexDist(a:at(i), b:at(j))) end end
	return best
end
--- within n hexes (excluding itself)
function M.within(battle, u, n, pred)
	return battle:getUnitsIf(function(v) return v:unitID() ~= u:unitID() and v:isAlive() and not v:isGhost() and not v:isTurret() and M.dist(u, v) <= n and pred(v) end)
end
function M.anim(server, battle, units, fx, deferred)
	if #units == 0 or fx == nil or not M.real(server) then return end
	local l = {}
	for _, v in ipairs(units) do l[#l + 1] = { unit = v } end
	if deferred == false then M.sync(server, battle) end
	server:showBattleAnimation(battle, l, fx, M.SND[fx] or "", 1.0, deferred ~= false)
end
function M.hurt(server, battle, list)   -- list = { {u, hp} }, returns total damage
	local total = 0
	for _, h in ipairs(list) do
		local d = math.min(h.hp, h.u:getAvailableHealth())
		if d > 0 then server:damageUnit(battle, h.u, d); total = total + d end
	end
	return total
end
function M.log(server, battle, line, strs, nums)
	server:appendLog(battle, { append = { "core.bonus.AOM_CHI_LOG.description." .. line }, replaceStrings = strs or {}, replaceNumbers = nums or {} })
end
--- The "representative" of a side: the living stack with the lowest id (scripts carried by the whole army let only it write the log once)
function M.leader(battle, unit)
	local best = nil
	for _, x in ipairs(battle:getUnitsIf(function(x) return x:isAlive() and not x:isGhost() and not x:isTurret() and x:getSide() == unit:getSide() end)) do
		if best == nil or x:unitID() < best then best = x:unitID() end
	end
	return best == unit:unitID()
end
function M.name(u) return u:getCreature():getNameTextID(u:getCount()) end
--- average damage of one creature x count (by attack-defense difference, 5% per point, capped at +-60%): for script damage
function M.strike(a, d, pct, ranged)
	ranged = ranged == true
	local avg = (a:getMinDamage(ranged) + a:getMaxDamage(ranged)) / 2 * a:getCount()
	local k = (a:getAttack(ranged) - d:getDefense(ranged)) * 0.05
	k = math.max(-0.6, math.min(0.6, k))
	return math.max(1, math.floor(avg * (1 + k) * (pct or 100) / 100))
end
--- a state for one round (rest of this round + the whole next round): nTurns drops at the end of this round, so use turns+1
function M.stun(server, battle, u, turns, mark)
	M.add(server, battle, u, { type = "NOT_ACTIVE", val = 0, turns = (turns or 1) + 1, hidden = true })
	M.add(server, battle, u, { type = "NO_RETALIATION", val = 0, turns = (turns or 1) + 1, hidden = true })      -- stunned stacks do not retaliate either
	if mark then M.add(server, battle, u, { type = mark, val = turns or 1, turns = (turns or 1) + 1 }) end
end
--- burning (aomChiBurn): takes dmg fire damage at each round start for turns rounds; not put on fire-immune stacks
function M.ignite(server, battle, u, dmg, turns)
	if not u:isAlive() or M.immune(u, "fire") or dmg <= 0 then return false end
	M.drop(server, battle, u, "AOM_CHI_BURNING")
	M.dropTag(server, battle, u, "aomChiBurn")
	M.add(server, battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomChiBurn", val = dmg, turns = turns + 1, tag = "aomChiBurn", hidden = true })
	M.add(server, battle, u, { type = "AOM_CHI_BURNING", val = dmg, turns = turns + 1 })
	return true
end
function M.unburn(server, battle, u)
	M.dropTag(server, battle, u, "aomChiBurn")
	M.drop(server, battle, u, "AOM_CHI_BURNING")
end
function M.spell(server, battle, caster, name, list)
	if not M.real(server) or #list == 0 then return end
	local sp = LIBRARY:getSpellByName(name)
	if sp ~= nil then server:castSpell(battle, caster, sp, list, 0) end
end
--- this is an active attack (not a retaliation, not a second strike)
function M.first(payload) return payload and payload.targets and not payload.isCounter and (payload.attackIndex or 0) == 0 end
--- no healing, no resurrection (Drought Demon, Scorched Land): absolutely immune to every spell with healing or resurrection effects (missing mods skipped), regeneration set to 0, the phoenix rebirth counted as used.
--- The list was taken from a full export of a large mod collection (December 2026): the 65 spells with core:heal in their effects (incl. the First Aid Tent core:firstAid). Life drain and Lua healing of other mods are not covered.
local HEALS = {
	"adeptoriumex:adeptoriumCombatSpellRejuvenate", "adeptoriumex:adeptoriumLv1Ability_returnInWindTrigger", "adeptoriumex:adeptoriumLv5Ability_rejuvenate", "adeptoriumex:adeptoriumLv7Ability_massRejuvenate",
	"adeptoriumex:adeptoriumWarMachineAbility_firstAidResurrection", "andruids-expansion.plaguetent:plagueTentanimateDead", "aom-greek:aomGreRestore", "bastille:runeBas08",
	"biohazard-town:biosuck", "commander-kits.grove:ckMoonshadowHeal", "commander-kits.swarm:ckZergRegen", "core:animateDead",
	"core:cure", "core:firstAid", "core:resurrection", "courtyard:immortalPotion",
	"courtyard:reconstruction", "courtyard:reflowElemental", "courtyard:vinesRevive", "crossroads-of-worlds.northerners:northernerSpellFirstAid",
	"electricalmachinery-town:electricalreconstruction", "extraheroes4rampart:idleSpellSongOfDragon", "fairy:irisRevive", "feydomex:feydomExSpellFirstAid",
	"feydomex:feydomExSpellFoxMagic1", "feydomex:feydomExSpellFoxMagic2", "feydomex:feydomExSpellFoxMagic3", "feydomex:feydomExSpellRebuild",
	"feydomex:feydomExSpellResurrection", "h4-creatures:h4BindWound", "h4-creatures:h4Heal", "h4-creatures:h4MassHealing",
	"h4-creatures:h4PotHealingSpell", "h7-creatures:h7wfShamanHeal", "h7-creatures:h7wfSisterHeal", "h7-creatures:h7wfSisterRevive",
	"h7-creatures:h7wfTentHeal", "hota.factory:sandVigour", "kremlin-town:repair", "moonspire:moonspireSpell7",
	"naga-town:nagasp1en", "naga-town:nagasp2", "new pavilion.new pavillion:smellingSalts", "new pavilion.new pavillion:tentBoostRefill",
	"new-content-for-neutral.wasps:selfberserk", "new-content-for-neutral.wasps:symbiosisqueen", "nome-creature:reborn", "oldpreserve-creatures:olsymbiosisPr",
	"refugee-town:rfgsAmad", "reworked-commanders:emergencyCure", "reworked-commanders:undeadRestoration", "stalkerbarge-creatures:sbRepair",
	"the-great-expansion:repair1", "the-great-expansion:restore", "the-lost-tales:lostTalesCure", "third-upgrades-archer:tumRescueDying",
	"third-upgrades.tow-comp:symbiosis3", "tidesofwar:mdtCureWand", "tidesofwar:mdtIntervention", "tidesofwar:symbiosis",
	"tidesofwar:symbiosis2", "toa-sanctuary-town:sanctRenewal", "undead king:plagueBoostRefill", "undead king:smellingSalts5",
	"xanadu:natureRevive"
}
--- whether this cast heals or resurrects (for the Fuxi yin line "healing"): in the list, or the spell name contains heal/cure/revive/resurrect/rejuven/restor/firstaid/regen
local HEALSET = {}
for _, id in ipairs(HEALS) do HEALSET[id] = true end
function M.isHealSpell(sp)
	if sp == nil then return false end
	local k = sp:getJsonKey() or ""
	if HEALSET[k] then return true end
	local l = k:lower()
	for _, w in ipairs({ "heal", "cure", "revive", "resurrect", "rejuven", "restor", "firstaid", "regen", "reborn" }) do if l:find(w, 1, true) then return true end end
	return false
end
local HEAL_OK = nil
function M.noHeal(server, battle, u, turns, tag)
	if HEAL_OK == nil then
		HEAL_OK = {}
		for _, id in ipairs(HEALS) do if LIBRARY:getSpellByName(id) then HEAL_OK[#HEAL_OK + 1] = id end end
	end
	for _, id in ipairs(HEAL_OK) do
		M.add(server, battle, u, { type = "SPELL_IMMUNITY", subtype = "spell." .. id:gsub("^core:", ""), val = 0, addInfo = 1, turns = turns, tag = tag, hidden = true })
	end
	M.add(server, battle, u, { type = "HP_REGENERATION", val = -1000000, turns = turns, tag = tag, hidden = true })
	if not u:hasBonuses({ type = "REBIRTH_SPENT" }) then M.add(server, battle, u, { type = "REBIRTH_SPENT", val = 1, turns = turns, tag = tag, hidden = true }) end
	M.add(server, battle, u, { type = "AOM_CHI_NOHEAL", val = 1, turns = turns, tag = tag })
end
--- summons appearing: first play the creature's own appearing animation on the empty hex (group 30, aom/chi/fx/birth*), then addUnit, and the creature fades in.
--- not deferred: wait until the animation ends. Returns false for creatures without an appearing animation
local BIRTH = { aomChiQinglong = "Qinglong", aomChiBaihu = "Baihu", aomChiZhuque = "Zhuque", aomChiXuanwu = "Xuanwu", aomChiClayMan = "Clay",
	aomChiTerracotta = "Terracotta", aomChiPioneer = "Pioneer" }
function M.birth(server, battle, c, side, hex)
	if c == nil or hex == nil or not M.real(server) then return false end
	local key = c:getJsonKey(); key = key:gsub("^.*:", "")
	local nm = BIRTH[key]
	if nm == nil then return false end
	M.sync(server, battle)
	server:showBattleAnimation(battle, { { hex = hex } }, "aom/chi/fx/birth" .. nm .. ((side == ENUM.BattleSide.attacker) and "R" or "L") .. ".json", "aom/chi/fx_birth" .. ((nm == "Clay" or nm == "Terracotta") and "Clay" or "") .. ".ogg", 1.0, false)
	return true
end
--- animation sync point: the appearing animation of spell obstacles such as the trigram altar is asynchronous; playing a non-deferred animation or attack right after makes the client report Unexpected animations state.
-- put an invisible obstacle (transparent, 1 frame) on column 0 row 0 and remove it at once: removing an obstacle makes the client wait for all animations (no error), so animations after it are clean.
function M.sync(server, battle)
	if not M.real(server) then return end
	local sp = LIBRARY:getSpellByName("aom-shenzhou:aomChiHud")
	if sp == nil then return end
	local arr = battle:getAllPossibleHexes(); local hex = nil
	for i = 1, arr:size() do local h = arr:at(i); if h:getX() == 0 and h:getY() == 0 then hex = h break end end
	if hex == nil then return end
	server:addObstacle(battle, { pos = hex, obstacleType = ENUM.ObstacleType.spellCreated, spell = sp, casterSpellPower = 1, spellLevel = 0, casterSide = ENUM.BattleSide.attacker,
		turnsRemaining = -1, hidden = true, passable = true, nativeVisible = false, trap = false, removeOnTrigger = false, minimalDamage = 0,
		appearSound = "", appearAnimation = "aom/chi/fx/blank.json", animation = "aom/chi/fx/blank.json", removalAnimation = "", customSize = { hex } })
	for _, o in ipairs(battle:getObstaclesOnPos(hex, false)) do
		local s = o:getSpell(); if s and s:getJsonKey() == "aom-shenzhou:aomChiHud" then server:removeObstacle(battle, o) end
	end
end
--- full-screen animation (storyboard -> video, the last second holds the calligraphy title): placed on hex (8,10), image top-left aligned with the battlefield; not deferred, the effect follows after it
-- small animation in front of a hero (trigram formed, taiji flip, mansion lit): attacker on column 4, defender on column 12, row 2 (the 380-wide star chart would leave the screen on columns 3 and 13)
function M.sideFx(server, battle, side, name)
	if not M.real(server) then return end
	M.sync(server, battle)
	local x = (side == ENUM.BattleSide.attacker) and 4 or 12
	local arr = battle:getAllPossibleHexes()
	for i = 1, arr:size() do
		local h = arr:at(i)
		if h:getX() == x and h:getY() == 2 then server:showBattleAnimation(battle, { { hex = h } }, "aom/chi/fx/" .. name .. ".json", sideSnd(name), 1.0, false) return end
	end
end
function M.screen(server, battle, name)
	if not M.real(server) then return end
	M.sync(server, battle)
	local arr = battle:getAllPossibleHexes()
	for i = 1, arr:size() do
		local h = arr:at(i)
		if h:getX() == 8 and h:getY() == 10 then server:showBattleAnimation(battle, { { hex = h } }, "aom/chi/fx/scr" .. name .. ".json", scrSnd(name), 1.0, false) return end
	end
end
return M
