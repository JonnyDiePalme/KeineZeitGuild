-- Keine Zeit Guild Tools: Raidbuffs. Zwei Teile:
-- Buffs: was mir fehlt (nur ausserhalb vom Kampf, nur wenn es jemand in der Gruppe geben kann), Klick fragt im Chat danach
-- Debuffs: was auf dem Ziel ist (auch im Kampf), was sich ersetzt ist ein Feld
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.AddPage then return end
local T, L, P = G.Tools, G.L, G.Tools.Planer
local U = T.UI
local D = KeineZeitRaidbuff_Daten or { buffs = {}, debuffs = {} }

local R = {}
T.Raidbuffs = R

------------------------------------------------------------
-- Speicher pro Char: Auswahl pro Spec, zwei Fenster
------------------------------------------------------------
-- Grenzen wie bei den Knoepfen. Was nicht passt (zb aus einem kaputten Import), zaehlt wie nicht eingestellt
local ANCHOR = { TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 1, CENTER = 1, RIGHT = 1, BOTTOMLEFT = 1, BOTTOM = 1, BOTTOMRIGHT = 1 }
local function inRange(v, lo, hi) return type(v) == "number" and v >= lo and v <= hi end
local WIN_NUM = { size = { 20, 56 }, cols = { 1, 12 }, font = { 20, 70 } }
local function goodPos(p)
	return type(p) == "table" and ANCHOR[p[1]] and ANCHOR[p[2]] and inRange(p[3], -5000, 5000) and inRange(p[4], -5000, 5000)
end
local function winDefaults(o)
	for k, r in pairs(WIN_NUM) do
		if not inRange(o[k], r[1], r[2]) then o[k] = nil end
	end
	if not goodPos(o.pos) then o.pos = nil end
	o.raid = (o.raid == nil) and true or o.raid
	o.dungeon = o.dungeon or false
	o.size = o.size or 32
	o.cols = o.cols or 8
	o.font = o.font or 35 -- Zahlen der Restzeit in Prozent der Feldgroesse
	return o
end
local function db()
	local c = KeineZeitGuildToolsCharDB
	if not c then return nil end
	c.rb = c.rb or {}
	local d = c.rb
	d.sel = d.sel or {}
	for s = 1, 2 do
		d.sel[s] = d.sel[s] or { b = {}, d = {} }
	end
	d.bw = winDefaults(d.bw or { show = false })
	d.bw.mode = d.bw.mode or "remind"
	d.dw = winDefaults(d.dw or { show = false })
	return d
end
R.DB = db
-- Spec, die man auf der Seite bearbeitet (Standard die aktive). Die Fenster nehmen immer die aktive
local editSpec
local function activeSpec() return (P and P.ActiveSpec and P.ActiveSpec()) or 1 end
function R.EditSpec() return editSpec or activeSpec() end
local function sel(spec)
	local d = db()
	return d and d.sel[spec or R.EditSpec()]
end

------------------------------------------------------------
-- Zauber: Name und Icon in der Sprache des Spiels (gemerkt)
------------------------------------------------------------
local nameCache = {}
local function spellName(id)
	if nameCache[id] then return nameCache[id] end
	local n = G.Call("GetSpellInfo", id)
	if type(n) ~= "string" then
		local i = G.Call("C_Spell.GetSpellInfo", id)
		n = type(i) == "table" and i.name or nil
	end
	if type(n) == "string" and not G.Secret(n) then nameCache[id] = n end
	return n
end
R.SpellName = function(id)
	return spellName(id)
end
local function spellIcon(id)
	local i = G.Call("GetSpellTexture", id)
	if not i then i = G.Call("C_Spell.GetSpellTexture", id) end
	return i or 134400
end
-- kennt das Spiel den Zauber (noch) nicht, zb die grossen Segen: nachladen und solange die andere Version nehmen
local asked = {}
local function ask(id)
	if not id or asked[id] then return end
	asked[id] = true
	G.Call("C_Spell.RequestLoadSpellData", id)
end
function R.Icon(e)
	local i = G.Call("GetSpellTexture", e.spell) or G.Call("C_Spell.GetSpellTexture", e.spell)
	if i then return i end
	ask(e.spell)
	for _, a in ipairs(e.alts or {}) do
		i = G.Call("GetSpellTexture", a) or G.Call("C_Spell.GetSpellTexture", a)
		if i then return i end
	end
	return 134400
end
function R.Label(e)
	local n = spellName(e.spell)
	if n then return n end
	ask(e.spell)
	for _, a in ipairs(e.alts or {}) do
		n = spellName(a)
		if n then return n end
	end
	return (e.n:gsub("^Combat ", ""))
end
-- Einzel und Gruppenversion zusammen, zb "Machtwort: Seelenstärke / Gebet der Seelenstärke"
function R.FullLabel(e)
	local a = R.Label(e)
	local alt = e.alts and e.alts[1] and spellName(e.alts[1])
	if alt and alt ~= a then return a .. " / " .. alt end
	return a
end

-- was einem Spec was bringt (Werte Nummern wie bei WowSims, p = Prozentwert). all = allen
local ALL = { all = true }
local TANK = { 22, 27 }
local PHYS = { 14, 15 }
local REL = {
	["Blood Pact"] = ALL, ["Mark of the Wild"] = ALL, ["Power Word: Fortitude"] = ALL, ["Greater Blessing of Kings"] = ALL,
	["Greater Blessing of Salvation"] = ALL, ["Greater Blessing of Light"] = ALL, ["Judgement of Light"] = ALL,
	["Devotion Aura"] = { 27 }, ["Retribution Aura"] = TANK, ["Stoneskin Totem"] = TANK, ["Thorns"] = TANK,
	["Greater Blessing of Sanctuary"] = TANK,
	["Mana Spring Totem"] = { 31, 3 }, ["Greater Blessing of Wisdom"] = { 31, 3 }, ["Judgement of Wisdom"] = { 31, 3 },
	["Concentration Aura"] = { 3, 4, 5 }, ["Arcane Intellect"] = { 3 }, ["Prayer of Spirit"] = { 13 },
	["Strength of Earth Totem"] = { 0 }, ["Grace of Air Totem"] = { 1 }, ["Battle Shout"] = { 14 }, ["Greater Blessing of Might"] = { 14 },
	["Trueshot Aura"] = PHYS, ["Leader of the Pack"] = { 18, 5, p14 = true, p15 = true },
	["Hunter's Mark"] = PHYS, ["Curse of the Elements"] = { 5 }, ["Gift of Arthas"] = { 14 }, ["Judgement of the Crusader"] = { 14, 9 },
	MajorArmorReduction = PHYS, MinorArmorReduction = PHYS,
	Demoralizing = TANK, AtkSpdReduction = TANK, HitChanceReduction = TANK, CurseOfWeakness = TANK, ["Thunderfury"] = TANK,
	["Combat Windfury Totem"] = { 14 }, ["Combat Strength of Earth Totem"] = { 0 }, ["Combat Grace of Air Totem"] = { 1 },
	["Combat Mana Spring Totem"] = { 31, 3 }, ["Combat Battle Shout"] = { 14 }, ["Combat Trueshot Aura"] = PHYS,
	["Combat Leader of the Pack"] = { 18, 5, p14 = true, p15 = true },
	["Combat Flametongue Totem"] = { 14 },
}
function R.Relevant(e, spec)
	if not spec then return true end
	local r = REL[e.n] or (e.cat and REL[e.cat])
	if not r then return false end
	if r.all then return true end
	for _, v in ipairs(r) do
		if spec.st[v] then return true end
	end
	for k in pairs(r) do
		local p = type(k) == "string" and tonumber(k:match("^p(%d+)$"))
		if p and spec.ps[p] then return true end
	end
	return false
end
local function className(cls)
	local t = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]
	return t or cls
end

------------------------------------------------------------
-- Gruppe: welche Klassen sind im Raid, welche in meiner Gruppe (5er)
------------------------------------------------------------
local raidClasses, partyClasses = {}, {}
-- wie viele von jeder Klasse (im Raid, in meiner Gruppe)
local raidN, partyN = {}, {}
local function scanRoster()
	wipe(raidClasses)
	wipe(partyClasses)
	wipe(raidN)
	wipe(partyN)
	local _, me = UnitClass("player")
	local solo = not ((IsInRaid and IsInRaid()) or (IsInGroup and IsInGroup()))
	if me then
		raidClasses[me] = true
		partyClasses[me] = true
		if solo then
			raidN[me], partyN[me] = 1, 1
		end
	end
	if IsInRaid and IsInRaid() then
		-- meine Gruppe im Raid: das Spiel fuehrt sie als party1 bis party4 (das ist am sichersten)
		local viaParty = false
		for i = 1, 4 do
			local _, cls = UnitClass("party" .. i)
			if type(cls) == "string" and not G.Secret(cls) then
				if not viaParty and me then partyN[me] = (partyN[me] or 0) + 1 end
				viaParty = true
				partyClasses[cls] = true
				partyN[cls] = (partyN[cls] or 0) + 1
			end
		end
		-- sonst ueber die Nummer der Gruppe in der Raid Liste
		local mine
		if not viaParty then
			local myName = G.Short((G.RealMe or G.Me)())
			for i = 1, (GetNumGroupMembers() or 0) do
				local name, _, sub = GetRaidRosterInfo(i)
				if name and not G.Secret(name) and ((UnitIsUnit and UnitIsUnit("raid" .. i, "player")) or name == myName or (Ambiguate and Ambiguate(name, "short") == myName)) then mine = sub end
			end
		end
		for i = 1, (GetNumGroupMembers() or 0) do
			local _, _, sub, _, _, cls = GetRaidRosterInfo(i)
			if type(cls) == "string" and not G.Secret(cls) then
				raidClasses[cls] = true
				raidN[cls] = (raidN[cls] or 0) + 1
				if not viaParty and mine and sub == mine then
					partyClasses[cls] = true
					partyN[cls] = (partyN[cls] or 0) + 1
				end
			end
		end
	elseif IsInGroup and IsInGroup() then
		if me then raidN[me], partyN[me] = 1, 1 end
		for i = 1, 4 do
			local _, cls = UnitClass("party" .. i)
			if cls then
				raidClasses[cls] = true
				partyClasses[cls] = true
				raidN[cls] = (raidN[cls] or 0) + 1
				partyN[cls] = (partyN[cls] or 0) + 1
			end
		end
	end
end
-- Buffs, von denen man pro Geber nur einen bekommt: ein Paladin gibt einen Segen und hat eine Aura an,
-- ein Schamane stellt ein Totem pro Element. Gezaehlt wird, nicht gewichtet
local GROUP_OF = {
	["Greater Blessing of Kings"] = "bless", ["Greater Blessing of Might"] = "bless", ["Greater Blessing of Wisdom"] = "bless",
	["Greater Blessing of Salvation"] = "bless", ["Greater Blessing of Light"] = "bless", ["Greater Blessing of Sanctuary"] = "bless",
	["Devotion Aura"] = "aura", ["Retribution Aura"] = "aura", ["Concentration Aura"] = "aura",
	["Fire Resistance Aura"] = "aura", ["Frost Resistance Aura"] = "aura", ["Shadow Resistance Aura"] = "aura",
	["Strength of Earth Totem"] = "earth", ["Stoneskin Totem"] = "earth",
	["Grace of Air Totem"] = "air", ["Nature Resistance Totem"] = "air",
	["Mana Spring Totem"] = "water", ["Fire Resistance Totem"] = "water",
	["Frost Resistance Totem"] = "fire",
}
local GROUP_INFO = {
	bless = { class = "PALADIN", scope = "raid" }, aura = { class = "PALADIN", scope = "raid" },
	earth = { class = "SHAMAN", scope = "raid" }, air = { class = "SHAMAN", scope = "raid" },
	water = { class = "SHAMAN", scope = "raid" }, fire = { class = "SHAMAN", scope = "raid" },
}
-- auf Forever wirken Totems und Paladin Auren auf den ganzen Raid, nicht nur auf die eigene Gruppe
local RAID_WIDE = { SHAMAN = true, PALADIN = true }
for _, e in ipairs(D.buffs or {}) do
	if RAID_WIDE[e.class] then e.scope = "raid" end
end
R.GroupOf = GROUP_OF
local function providers(gk)
	local gi = GROUP_INFO[gk]
	return ((gi.scope == "party" and partyN or raidN)[gi.class]) or 0
end
------------------------------------------------------------
-- Talente: manche Buffs und Debuffs gibt es nur mit einem Talent (zb Aura des Volltreffers).
-- Wer das Addon hat, sagt es selbst. Andere werden ausserhalb vom Kampf betrachtet.
-- Unbekannt zaehlt wie "kann es", dann fehlt nie ein Feld, nur weil jemand zu weit weg stand.
------------------------------------------------------------
-- Eintrag -> Nummern vom Talent (alle Raenge). Wer eine davon hat, kann es geben
local TALENT = {
	["Trueshot Aura"] = { 19506, 20905, 20906 },
	["Leader of the Pack"] = { 17007, 24858 }, -- Rudelfuehrer oder Moonkingestalt (das Feld zeigt beide)
	["Greater Blessing of Kings"] = { 20217, 25898 },
	["Greater Blessing of Sanctuary"] = { 20911, 20912, 20913, 20914, 25899 },
	["Insect Swarm"] = { 5570, 24974, 24975, 24976, 24977 },
}
TALENT["Combat Trueshot Aura"] = TALENT["Trueshot Aura"]
TALENT["Combat Leader of the Pack"] = TALENT["Leader of the Pack"]
local TALENT_KEYS = { "Trueshot Aura", "Leader of the Pack", "Greater Blessing of Kings", "Greater Blessing of Sanctuary", "Insect Swarm" }
local TALENT_SHORT = { ["Combat Trueshot Aura"] = "Trueshot Aura", ["Combat Leader of the Pack"] = "Leader of the Pack" }
local TALENT_CLASS = { HUNTER = true, DRUID = true, PALADIN = true }
local talents = {} -- Name -> { t = Zeit, has = { [Eintrag] = true } }
local function shortName(n)
	if type(n) ~= "string" or G.Secret(n) then return nil end
	return (Ambiguate and Ambiguate(n, "short")) or n:match("^[^-]+") or n
end
-- Name einer Einheit mit Nachnamen (UnitName gibt auf Forever nur den Vornamen, die Nachrichten kommen mit vollem Namen)
local function unitName(u)
	local n = G.Call("GetUnitName", u, true)
	if type(n) ~= "string" or n == "" then n = UnitName(u) end
	return shortName(n)
end
local function knows(id)
	for _, fn in ipairs({ "IsPlayerSpell", "IsSpellKnown", "C_SpellBook.IsSpellKnown" }) do
		local v = G.Call(fn, id)
		if v == true then return true end
	end
	return false
end
-- was ich selbst habe
local function myTalents()
	local has = {}
	for _, k in ipairs(TALENT_KEYS) do
		for _, id in ipairs(TALENT[k]) do
			if knows(id) then has[k] = true break end
		end
	end
	return has
end
-- die Einheiten fuer Gruppe oder Raid
local function unitsFor(scope)
	local out = { "player" }
	if IsInRaid and IsInRaid() and scope ~= "party" then
		for i = 1, (GetNumGroupMembers() or 0) do out[#out + 1] = "raid" .. i end
	else
		for i = 1, 4 do out[#out + 1] = "party" .. i end
	end
	return out
end
-- kann jemand von dieser Klasse in Gruppe oder Raid das geben? Unbekannt zaehlt als ja
function R.TalentAvail(n, class, scope)
	local key = TALENT_SHORT[n] or n
	for _, u in ipairs(unitsFor(scope)) do
		local _, cls = UnitClass(u)
		if cls == class and UnitExists(u) then
			local info
			if UnitIsUnit(u, "player") then
				info = { has = myTalents() }
			else
				info = talents[unitName(u) or ""]
			end
			if not info or info.has[key] then return true end
		end
	end
	return false
end
local function canGet(e)
	local ok
	if e.scope == "party" then ok = partyClasses[e.class] == true else ok = raidClasses[e.class] == true end
	if ok and e.n and TALENT[e.n] then ok = R.TalentAvail(e.n, e.class, e.scope) end
	return ok
end
-- welche Klasse einen Debuff aufs Ziel bringt (fehlt in den WowSims Daten). Nicht drin: Waffen und Items, die zeigen immer
local DEBUFF_CLASS = {
	["Hunter's Mark"] = "HUNTER", ["Scorpid Sting"] = "HUNTER", ["Demoralizing Screech"] = "HUNTER",
	["Judgement of Light"] = "PALADIN", ["Judgement of Wisdom"] = "PALADIN", ["Judgement of the Crusader"] = "PALADIN", ["Vindication"] = "PALADIN",
	["Curse of the Elements"] = "WARLOCK", ["Curse of Recklessness"] = "WARLOCK", ["Curse of Weakness"] = "WARLOCK",
	["Faerie Fire"] = "DRUID", ["Demoralizing Roar"] = "DRUID", ["Insect Swarm"] = "DRUID",
	["Expose Armor"] = "ROGUE",
	["Sunder Armor"] = "WARRIOR", ["Demoralizing Shout"] = "WARRIOR", ["Thunder Clap"] = "WARRIOR",
	["Hex of Weakness"] = "PRIEST",
}
-- kann jemand in der Gruppe den Debuff aufs Ziel bringen
local function debuffAvail(e)
	local c = e.class or DEBUFF_CLASS[e.n]
	if c == nil then return true end
	if raidClasses[c] ~= true then return false end
	if TALENT[e.n] then return R.TalentAvail(e.n, c, "raid") end
	return true
end
-- Talente weitergeben und empfangen (nur Gildies mit dem Addon) und Leute ohne Addon betrachten
local tcomm
local function relayout()
	if R.LayoutBuffs then R.LayoutBuffs() end
	if R.LayoutDebuffs then R.LayoutDebuffs() end
end
local lastSent, lastSentText = 0, nil
function R.SendTalents(force)
	local _, cls = UnitClass("player")
	if not TALENT_CLASS[cls] or not tcomm or not IsInGuild() then return end
	local has, out = myTalents(), {}
	for i, k in ipairs(TALENT_KEYS) do
		if has[k] then out[#out + 1] = i end
	end
	local text = #out > 0 and table.concat(out, ",") or "-"
	if not force and text == lastSentText and GetTime() - lastSent < 300 then return end
	lastSent, lastSentText = GetTime(), text
	tcomm.Send("T", text, "GUILD", true)
end
local function onTalentMsg(kind, payload, sender)
	if kind ~= "T" then return end
	local name = shortName(sender)
	if not name or name == unitName("player") then return end
	local has = {}
	for i in tostring(payload):gmatch("%d+") do
		local k = TALENT_KEYS[tonumber(i)]
		if k then has[k] = true end
	end
	talents[name] = { t = time(), has = has, addon = true }
	relayout()
end
-- Betrachten: einer nach dem anderen, nur ausserhalb vom Kampf und in Reichweite
local INSPECT_KEEP = 30 * 60
local inspecting -- { unit, name, t }
local function readInspect()
	local ids = {}
	local found = false
	-- Forever: Talente ueber C_Traits mit der Betrachten Konfiguration
	local cfg = Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID
	if cfg and C_Traits and C_Traits.GetConfigInfo then
		local ok, info = pcall(C_Traits.GetConfigInfo, cfg)
		for _, treeID in ipairs(ok and type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs or {}) do
			local okN, nodes = pcall(C_Traits.GetTreeNodes, treeID)
			for _, nodeID in ipairs(okN and type(nodes) == "table" and nodes or {}) do
				local okI, node = pcall(C_Traits.GetNodeInfo, cfg, nodeID)
				local rank = okI and type(node) == "table" and (node.currentRank or node.ranksPurchased) or 0
				if type(rank) == "number" and rank > 0 and node.activeEntry then
					found = true
					local okE, entry = pcall(C_Traits.GetEntryInfo, cfg, node.activeEntry.entryID)
					local okD, def = pcall(C_Traits.GetDefinitionInfo, okE and type(entry) == "table" and entry.definitionID or 0)
					if okD and type(def) == "table" and def.spellID then ids[def.spellID] = true end
				end
			end
		end
	end
	-- alte Clients: nach dem Namen vom Talent
	local names = {}
	if not found and GetNumTalentTabs and GetTalentInfo then
		local okT, tabs = pcall(GetNumTalentTabs, true)
		for tab = 1, (okT and tabs or 0) do
			local okN, n = pcall(GetNumTalents, tab, true)
			for i = 1, (okN and n or 0) do
				local r = { pcall(GetTalentInfo, tab, i, true) }
				if r[1] and r[2] and (r[6] or 0) > 0 then
					found = true
					names[r[2]] = true
				end
			end
		end
	end
	if not found then return nil end
	local has = {}
	for _, k in ipairs(TALENT_KEYS) do
		for _, id in ipairs(TALENT[k]) do
			local nm = R.SpellName and R.SpellName(id)
			if ids[id] or (nm and names[nm]) then has[k] = true break end
		end
	end
	return has
end
local function inspectNext()
	if inspecting and GetTime() - inspecting.t < 5 then return end
	inspecting = nil
	if InCombatLockdown() or not IsInGroup() then return end
	if InspectFrame and InspectFrame:IsShown() then return end
	local now = time()
	for _, u in ipairs(unitsFor("raid")) do
		local _, cls = UnitClass(u)
		local name = unitName(u)
		if name and TALENT_CLASS[cls] and not UnitIsUnit(u, "player") then
			local info = talents[name]
			local stale = not info or (not info.addon and now - info.t > INSPECT_KEEP)
			if stale and UnitIsConnected(u) and UnitIsVisible(u) and CanInspect and CanInspect(u, false)
				and (not CheckInteractDistance or CheckInteractDistance(u, 1)) then
				if T.InspectFree and not T.InspectFree("rb") then return end
				inspecting = { unit = u, name = name, t = GetTime() }
				NotifyInspect(u)
				return
			end
		end
	end
end
local tev = CreateFrame("Frame")
tev:RegisterEvent("PLAYER_LOGIN")
tev:RegisterEvent("INSPECT_READY")
tev:RegisterEvent("PLAYER_TALENT_UPDATE")
tev:RegisterEvent("GROUP_JOINED")
pcall(tev.RegisterEvent, tev, "TRAIT_CONFIG_UPDATED")
pcall(tev.RegisterEvent, tev, "ACTIVE_TALENT_GROUP_CHANGED")
local tStarted = false
local function talentStart()
	if tStarted then return end
	tStarted = true
	if G.NewComm then tcomm = G.NewComm("KeineZeitRB", onTalentMsg) end
	C_Timer.After(15, function() R.SendTalents(true) end)
	-- im Hintergrund alle paar Sekunden einen betrachten, solange einer fehlt
	C_Timer.NewTicker(4, function() pcall(inspectNext) end)
end
if IsLoggedIn and IsLoggedIn() then C_Timer.After(1, talentStart) end
tev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		talentStart()
	elseif event == "INSPECT_READY" then
		local cur = inspecting
		if not cur then return end
		inspecting = nil
		if T.InspectDone then T.InspectDone("rb") end
		local ok, has = pcall(readInspect)
		if ClearInspectPlayer then pcall(ClearInspectPlayer) end
		if ok and has then
			talents[cur.name] = { t = time(), has = has }
			relayout()
		else
			-- nicht lesbar: spaeter nochmal, bis dahin zaehlt er als "kann es"
			talents[cur.name] = nil
		end
	elseif event == "GROUP_JOINED" then
		C_Timer.After(3, function() R.SendTalents(true) end)
	else
		C_Timer.After(2, function()
			R.SendTalents()
			relayout()
		end)
	end
end)

------------------------------------------------------------
-- Auren lesen: eigene Buffs, Debuffs auf dem Ziel (nach Nummer und Name, dann zaehlen alle Raenge)
------------------------------------------------------------
local myIds, myNames = {}, {}
local tgt = {} -- Nummer oder Name -> { stacks, exp }
-- alle Raenge und die Einzel und Gruppen Varianten (zb Segen und Grosser Segen), die in den WowSims Daten fehlen.
-- Die Anzeige vom Spiel im Kampf braucht die genauen Nummern jedes Rangs.
-- Daten: talentsforever.com (https://talentsforever.com/data.json), CC BY 4.0, dazu alle Nummern mit gleichem Namen
-- aus den Spieldaten des Forever Clients (zb die Buffs der Totems), siehe THIRD_PARTY_LICENSES.txt
local MORE = {
	[3043] = { 18545 },
	[8227] = { 8230, 8249, 8250, 10521, 10526, 15036, 16387, 79431 },
	[9885] = { 1126, 5232, 5234, 5286, 5287, 6756, 8907, 8908, 9884, 16878, 21849, 21850, 24752, 364163, 1291335, 1310503 },
	[9898] = { 99, 1735, 9490, 9747, 10968, 15727, 15971, 20753, 27551 },
	[9907] = { 770, 778, 784, 1070, 6950, 9749, 13424, 13752, 16498, 20656, 21670, 1286041, 1288561, 1289452 },
	[9910] = { 467, 782, 1075, 8914, 9756, 15438, 16877, 21335, 21337, 22128, 22351, 22696, 25640, 25777, 438294, 438326, 1213813, 1213816, 1213834, 1236308, 1291338, 1312955 },
	[10157] = { 1459, 1460, 1461, 10156, 13326, 16876, 23028, 364161 },
	[10293] = { 465, 643, 1032, 1876, 8258, 10290, 10291, 10292, 17232, 1233344 },
	[10301] = { 7294, 8990, 10298, 10299, 10300, 13008, 420998, 449669, 463620, 463621, 1232703 },
	[10405] = { 8071, 8073, 8154, 8155, 8199, 10406, 10407, 10408 },
	[10441] = { 8075, 8160, 8161, 10442, 25361 },
	[10477] = { 8181, 10478, 10479 },
	[10494] = { 5675, 5678, 10495, 10496, 10497, 24854, 1300667 },
	[10535] = { 8184, 10537, 10538 },
	[10599] = { 10595, 10600, 10601 },
	[10612] = { 8512, 8515, 8516, 10608, 10609, 10610, 10613, 10614, 27621, 78159 },
	[10626] = { 8835, 10627, 10628, 25359 },
	[10938] = { 1243, 1244, 1245, 2791, 10937, 10939, 10940, 13864, 21562, 21564, 23947, 23948 },
	[10958] = { 976, 977, 1279, 7235, 7241, 7242, 7243, 7244, 10957, 16874, 17548, 27683 },
	[11198] = { 8647, 8648, 8649, 8650, 8651, 8652, 11197 },
	[11374] = { 11371, 11466 },
	[11551] = { 5242, 6192, 6673, 9128, 11549, 11550, 24438, 25101, 25289, 26043, 26099, 27578 },
	[11556] = { 1160, 6190, 11554, 11555, 13730, 16244, 19778, 23511, 27579 },
	[11581] = { 6343, 8198, 8204, 8205, 11580, 11582, 13532, 413589, 461810, 461826, 461827, 461828, 461829, 461830 },
	[11597] = { 7386, 7405, 8380, 11596, 11971, 13444, 15502, 15572, 16145, 21081, 24317, 25051, 27991, 365663 },
	[11708] = { 702, 1108, 1109, 6205, 7646, 8552, 11707, 11980, 12493, 12741, 17227, 18267, 21007 },
	[11717] = { 704, 7658, 7659, 16231, 1225841 },
	[11767] = { 6307, 7804, 7805, 7871, 7872, 7873, 11766, 11768, 11769, 20318, 20319, 20320, 20321, 20397 },
	[14325] = { 1130, 14323, 14324, 1213268 },
	[17315] = { 11791, 434837, 1293005 },
	[19285] = { 9035, 19281, 19282, 19283, 19284, 19325, 25816, 459710 },
	[19896] = { 19876, 19895 },
	[19898] = { 19888, 19897 },
	[19900] = { 19891, 19899 },
	[20190] = { 20043 },
	[20303] = { 20188, 20300, 20301, 20302, 21183, 25942, 25943, 456496 },
	[20346] = { 20185, 20267, 20341, 20342, 20343, 20344, 20345, 25752, 25753, 28775 },
	[20355] = { 20186, 20268, 20352, 20353, 20354, 25757, 25758 },
	[20906] = { 19506, 20905, 1299346, 1299348 },
	[21992] = { 27648, 468156, 468157 },
	[24579] = { 24423, 24424, 24577, 24578, 24580, 24581, 24582 },
	[24932] = { 17007, 24907 },
	[24977] = { 5570, 24974, 24975, 24976 },
	[25782] = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 25916 },
	[25890] = { 19977, 19978, 19979 },
	[25894] = { 19742, 19850, 19852, 19853, 19854, 25290, 25918 },
	[25895] = { 1038 },
	[25898] = { 20217 },
	[25899] = { 20911, 20912, 20913, 20914 },
	[27681] = { 14752, 14818, 14819, 27841 },
	[440667] = { 67, 9452, 440668 },
	[1265904] = { 7272, 26072, 1265899, 1265901, 1265902, 1265903, 1265907, 1265908, 1265909, 1265911, 1265913 },
	[1311680] = { 11723, 11724, 402792, 440892, 1311676, 1311677 },
}
-- Nummern, die das Addon ausserhalb vom Kampf an den eigenen Buffs gelernt hat (Name -> Nummern, Account weit).
-- Im Kampf sind die Namen der Auren oft geschuetzt, die Nummern helfen dann weiter
local function learned()
	local d = KeineZeitGuildToolsDB
	if not d then return {} end
	d.rbLearn = d.rbLearn or {}
	return d.rbLearn
end
local watch
local function watched(name)
	if not watch then
		watch = {}
		for _, e in ipairs(D.buffs) do
			local n = spellName(e.spell)
			if n then watch[n] = true end
		end
		for _, e in ipairs(D.debuffs) do
			if e.self then
				local n = spellName(e.spell)
				if n then watch[n] = true end
			end
		end
	end
	return watch[name]
end
local function scan(unit, filter, ids, names)
	local modern = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	for i = 1, 40 do
		local name, sid, cnt, exp
		if modern then
			local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
			-- Fehler beim Lesen: das Spiel sperrt die Auren (im Kampf)
			if not ok then return true end
			if type(a) ~= "table" then break end
			name, sid, cnt, exp = a.name, a.spellId, a.applications, a.expirationTime
		else
			local r = { (filter == "HARMFUL" and UnitDebuff or UnitBuff)(unit, i) }
			if not r[1] then break end
			name, cnt, exp, sid = r[1], r[3], r[6], r[10]
		end
		local info = { stacks = type(cnt) == "number" and cnt or 0, exp = type(exp) == "number" and exp or 0 }
		local idOk = type(sid) == "number" and not G.Secret(sid)
		local nameOk = type(name) == "string" and not G.Secret(name)
		if idOk then ids[sid] = info end
		if nameOk then names[name] = info end
		if unit == "player" and idOk and nameOk and watched(name) then
			local l = learned()
			l[name] = l[name] or {}
			l[name][sid] = true
		end
	end
end
-- alle Nummern, unter denen ein Buff auftauchen kann
local function idsOf(e)
	local ids = { e.spell }
	for _, a in ipairs(e.alts or {}) do ids[#ids + 1] = a end
	for _, a in ipairs(MORE[e.spell] or {}) do ids[#ids + 1] = a end
	local n = spellName(e.spell)
	local l = n and learned()[n]
	if l then
		for id in pairs(l) do ids[#ids + 1] = id end
	end
	return ids
end
-- Reste in den WowSims Daten, die es auf Forever nicht gibt (zb Grosser Segen der Rettung und des Lichts):
-- kennt der Client keine einzige Nummer davon, fliegt der Eintrag raus. Einmal pro Sitzung
local pruned = false
function R.PruneUnknown()
	if pruned then return end
	local function known(e)
		if spellName(e.spell) then return true end
		for _, a in ipairs(e.alts or {}) do
			if spellName(a) then return true end
		end
		for _, a in ipairs(MORE[e.spell] or {}) do
			if spellName(a) then return true end
		end
		return false
	end
	local total, good = 0, 0
	for _, list in ipairs({ D.buffs, D.debuffs }) do
		for _, e in ipairs(list or {}) do
			total = total + 1
			if known(e) then good = good + 1 end
		end
	end
	-- Sicherheit: kennt der Client fast nichts, sind die Daten noch nicht da. Spaeter nochmal
	if total == 0 or good < total * 0.6 then return end
	pruned = true
	for _, list in ipairs({ D.buffs, D.debuffs }) do
		for i = #(list or {}), 1, -1 do
			if not known(list[i]) then table.remove(list, i) end
		end
	end
	watch = nil
end
-- ist einer davon auf mir: nach Nummer, nach Name, sonst das Spiel direkt nach der Nummer fragen (geht auch im Kampf)
-- abgelaufen (im Kampf, wo nicht neu gelesen wird): gilt nicht mehr
local function alive(info)
	if info and info.exp and info.exp > 0 and info.exp < GetTime() then return nil end
	return info
end
local function onMe(ids)
	for _, id in ipairs(ids) do
		if alive(myIds[id]) then return myIds[id] end
		local n = spellName(id)
		if n and alive(myNames[n]) then return myNames[n] end
	end
	if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
		for _, id in ipairs(ids) do
			local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
			if ok and type(a) == "table" then
				local exp = a.expirationTime
				return { stacks = 0, exp = (type(exp) == "number" and not G.Secret(exp)) and exp or 0 }
			end
		end
	end
	return nil
end
-- Im Kampf sperrt das Spiel die Buffs fuer Addons komplett (geschuetzt, Lesen gibt sogar einen Fehler).
-- Darum gilt im Kampf der Stand von vor dem Kampf, die Restzeit laeuft einfach weiter
-- gesperrt: im Kampf, und ausserhalb vom Kampf, wenn das Spiel die Auren schuetzt (zb in Instanzen)
local function aurasLocked()
	if InCombatLockdown and InCombatLockdown() then return true end
	if C_Secrets and C_Secrets.ShouldAurasBeSecret then
		local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
		if ok and v == true then return true end
	end
	return false
end
R.AurasLocked = aurasLocked
local function scanMe()
	if aurasLocked() then return end
	wipe(myIds)
	wipe(myNames)
	scan("player", "HELPFUL", myIds, myNames)
end
local tgtNames = {}
local tgtLocked = false
local function scanTarget()
	wipe(tgt)
	wipe(tgtNames)
	tgtLocked = false
	if UnitExists("target") then tgtLocked = scan("target", "HARMFUL", tgt, tgtNames) == true end
end
-- hat der Spieler den Buff (auch eine andere Version davon)?
local function hasBuff(e)
	return onMe(idsOf(e))
end
R.HasBuff = hasBuff
-- Totem der Flammenzunge: gibt auch eine kurze Verzauberung auf die Waffe und ueberschreibt damit Windzorn
local FLAMETONGUE = { 8227 }
for _, id in ipairs(MORE[8227] or {}) do FLAMETONGUE[#FLAMETONGUE + 1] = id end
local function flametongueOn()
	return onMe(FLAMETONGUE)
end
-- Windzorn liegt als Verzauberung auf der Waffe: kurze Verzauberung, die kein Stein, Oel oder Gift ist
local function windfuryOn()
	-- ist Flammenzunge da, ist die kurze Verzauberung die von Flammenzunge
	if flametongueOn() then return nil end
	local has, ms, _, ench = G.Call("GetWeaponEnchantInfo")
	if not has then return nil end
	local known = P and P.Data and P.Data.enchants
	if type(ench) == "number" and known and known[ench] then return nil end
	if type(ms) == "number" and ms > 15000 then return nil end
	return { stacks = 0, exp = GetTime() + (type(ms) == "number" and ms / 1000 or 0) }
end
-- Buffs, die im Kampf am Spieler geprueft werden (Totems, Rufe)
local function selfOn(e)
	-- auch Windzorn: auf Forever ein Buff, keine Verzauberung auf der Waffe
	return onMe(idsOf(e))
end
R.FlametongueOn = flametongueOn
-- Windzorn als Buff (auf Forever kein Waffen Zauber)
function R.WindfuryBuff()
	for _, e in ipairs(D.debuffs) do
		if e.wf then return onMe(idsOf(e)) end
	end
	return nil
end
local function debuffOn(e)
	if e.self then return selfOn(e) end
	local hit = tgt[e.spell]
	if hit then return hit end
	local n = spellName(e.spell)
	return n and tgtNames[n]
end

-- fehlende Buffs der aktiven Spec, nur was jemand in der Gruppe geben kann
-- was ins Buff Fenster kommt. Modus "all": alles Gewaehlte (fehlt grau, da mit Zeit).
-- Modus "remind": nur was fehlt oder in weniger als 10 Minuten auslaeuft
function R.Missing()
	R.PruneUnknown()
	local s = sel(R.preview and R.EditSpec() or activeSpec())
	local d = db()
	local mode = d and d.bw.mode or "remind"
	local now = GetTime()
	local out = {}
	-- gesperrt: das Addon weiss nicht, was drauf ist. Alles Gewaehlte, was jemand geben kann, das Spiel zeigt im Feld, was da ist.
	-- Gruppen (Segen, Auren, Totems je Element) als ein Feld: das Spiel zeigt, ob einer davon da ist
	local locked = R.Native and aurasLocked() and not R.preview
	local groups = {}
	for _, e in ipairs(D.buffs) do
		local gk = not R.preview and GROUP_OF[e.n]
		-- Segen der Koenige und des Refugiums nur, wenn ein Paladin das Talent hat (oder noch unbekannt ist)
		if gk and s and s.b[e.n] and providers(gk) > 0 and (not TALENT[e.n] or R.TalentAvail(e.n, e.class, "raid")) then
			local g = groups[gk]
			if not g then
				g = { key = gk, sel = {}, all = {} }
				groups[gk] = g
				for _, a in ipairs(D.buffs) do
					if GROUP_OF[a.n] == gk then g.all[#g.all + 1] = a end
				end
				out[#out + 1] = { e = e, group = g }
			end
			g.sel[#g.sel + 1] = e
		end
	end
	if locked then
		for _, x in ipairs(out) do x.native = true end
		for _, e in ipairs(D.buffs) do
			if s and s.b[e.n] and not GROUP_OF[e.n] and canGet(e) then out[#out + 1] = { e = e, native = true } end
		end
		return out
	end
	-- Gruppen: wie viele davon habe ich, wie viele koennten es sein (Geber, hoechstens so viele wie gewaehlt)
	for i = #out, 1, -1 do
		local x = out[i]
		local g = x.group
		local prov = providers(g.key)
		local have, minLeft, miss = 0, nil, {}
		for _, a in ipairs(g.all) do
			local info = hasBuff(a)
			if info then
				have = have + 1
				local left = info.exp and info.exp > 0 and (info.exp - now) or nil
				if left and (not minLeft or left < minLeft) then minLeft = left end
			end
		end
		-- Windzorn und Flammenzunge stehen im Debuff Fenster, belegen aber das Luft und Feuer Totem
		if g.key == "air" and R.WindfuryBuff() then have = have + 1 end
		if g.key == "fire" and flametongueOn() then have = have + 1 end
		for _, a in ipairs(g.sel) do
			if not hasBuff(a) then miss[#miss + 1] = a end
		end
		local need = math.min(prov, #g.sel)
		x.have, x.need, x.prov, x.miss, x.left = have, need, prov, miss, minLeft
		x.info = have >= need and { stacks = 0, exp = 0 } or nil
		local want
		if mode == "all" then
			want = true
		else
			want = have < need or (minLeft and minLeft < 600)
		end
		if not want then table.remove(out, i) end
	end
	for _, e in ipairs(D.buffs) do
		if s and s.b[e.n] and (R.preview or not GROUP_OF[e.n]) then
			local info = hasBuff(e)
			local left = info and info.exp and info.exp > 0 and (info.exp - now) or nil
			local want
			if R.preview then
				want = true
			elseif mode == "all" then
				want = info ~= nil or canGet(e)
			else
				want = (not info and canGet(e)) or (left and left < 600)
			end
			if want then out[#out + 1] = { e = e, info = info, left = left } end
		end
	end
	return out
end
-- Debuff Felder: pro Kategorie eins, mit dem, was gerade drauf ist
function R.DebuffFields()
	R.PruneUnknown()
	local s = sel(R.preview and R.EditSpec() or activeSpec())
	local fields, byCat = {}, {}
	for _, e in ipairs(D.debuffs) do
		if s and s.d[e.n] and (R.preview or (e.self and canGet({ n = e.n, class = e.class, scope = RAID_WIDE[e.class] and "raid" or "party" })) or (not e.self and debuffAvail(e))) then
			local f = byCat[e.cat]
			if not f then
				f = { cat = e.cat, list = {} }
				byCat[e.cat] = f
				fields[#fields + 1] = f
			end
			table.insert(f.list, e)
			local on = debuffOn(e)
			if on and not f.on then f.on, f.e = on, e end
			-- Debuffs auf dem Ziel gesperrt: nicht "fehlt" zeigen, sondern unbekannt
			if tgtLocked and not e.self then f.unknown = true end
			if e.bad then f.bad = true end
		end
	end
	-- im Kampf zeigt das Spiel selbst im Feld an, was drauf ist (siehe unten). Das Addon kann es dort nicht lesen:
	-- das Feld bleibt grau, das Spiel legt das farbige Symbol mit Restzeit darueber, wenn es da ist
	local locked = R.Native and aurasLocked() and not R.preview
	if locked then
		for _, f in ipairs(fields) do
			f.on, f.e = nil, nil
			f.native = true
		end
	end
	-- was nicht drauf sein darf (Flammenzunge): immer zeigen, grau = nicht drauf (gut), roter Rand = drauf
	for i, f in ipairs(fields) do
		f.e = f.e or f.list[1]
		-- Vorschau: jedes zweite Feld als "drauf", damit man beide Aussehen sieht
		if R.preview and not f.on and i % 2 == 1 then f.on = { stacks = f.e.max or 0, exp = GetTime() + 25 } end
	end
	return fields
end

------------------------------------------------------------
-- Fenster: gleiche Art wie die Raid Consumables Box
------------------------------------------------------------
local function inCombat() return InCombatLockdown and InCombatLockdown() end
local function where(o)
	if not o.locked or not (o.raid or o.dungeon) then return true end
	local inInst, kind = false, nil
	if IsInInstance then inInst, kind = IsInInstance() end
	return inInst and ((kind == "raid" and o.raid) or (kind == "party" and o.dungeon)) or false
end
local function makeWin(name, key, y)
	local w = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
	w:SetSize(120, 40)
	w:SetPoint("CENTER", 0, y)
	w:SetClampedToScreen(true)
	w:SetMovable(true)
	w:EnableMouse(true)
	w:RegisterForDrag("LeftButton")
	w:SetFrameStrata("MEDIUM")
	w:Hide()
	w.key = key
	w.icons = {}
	local function o() return db()[key] end
	w.opts = o
	function w.ToggleLock()
		local op = o()
		op.locked = not op.locked
		print(G.CHAT_BASE .. (op.locked and L.RB_LOCKED or L.RB_FREE))
		G.Changed()
	end
	w:SetScript("OnDragStart", function(self)
		if not o().locked then
			self.moving = true
			self:StartMoving()
		end
	end)
	w:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self.moving = false
		local p, _, rp, x, yy = self:GetPoint()
		o().pos = { p, rp, x, yy }
	end)
	w:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then w.ToggleLock() end end)
	function w.Reset()
		local op = o()
		op.pos, op.locked = nil, false
		w:ClearAllPoints()
		w:SetPoint("CENTER", 0, y)
		G.Changed()
	end
	function w.Icon(i)
		local v = w.icons[i]
		if v then return v end
		v = CreateFrame("Button", nil, w)
		v:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		v.icon = v:CreateTexture(nil, "ARTWORK")
		v.icon:SetAllPoints()
		v.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		v.border = v:CreateTexture(nil, "BACKGROUND")
		v.border:SetPoint("TOPLEFT", -1, 1)
		v.border:SetPoint("BOTTOMRIGHT", 1, -1)
		v.border:SetColorTexture(0, 0, 0, 1)
		v.num = v:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
		v.num:SetPoint("BOTTOMRIGHT", 2, -2)
		v.time = v:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
		v.time:SetPoint("TOP", v, "BOTTOM", 0, -1)
		v:SetScript("OnLeave", function() GameTooltip:Hide() end)
		v:RegisterForDrag("LeftButton")
		v:SetScript("OnDragStart", function() w:GetScript("OnDragStart")(w) end)
		v:SetScript("OnDragStop", function() w:GetScript("OnDragStop")(w) end)
		w.icons[i] = v
		return v
	end
	-- Icons anordnen, n Stueck, fill(v, i) setzt den Inhalt
	function w.Layout(n, fill)
		local op = o()
		-- waehrend dem Ziehen nicht zuruecksetzen (die Zeit wird zweimal pro Sekunde neu gezeichnet)
		if op.pos and not w.moving then
			w:ClearAllPoints()
			w:SetPoint(op.pos[1], UIParent, op.pos[2], op.pos[3], op.pos[4])
		end
		local size, per = op.size or 32, math.max(1, math.min(12, op.cols or 8))
		for i = 1, n do
			local v = w.Icon(i)
			v:SetSize(size, size)
			v:ClearAllPoints()
			local col, row = (i - 1) % per, math.floor((i - 1) / per)
			v:SetPoint("TOPLEFT", 4 + col * (size + 4), -4 - row * (size + 16))
			fill(v, i)
			v:Show()
		end
		for i = n + 1, #w.icons do w.icons[i]:Hide() end
		local cols = math.max(1, math.min(n, per))
		local rows = math.max(1, math.ceil(n / per))
		w:SetSize(8 + cols * (size + 4) - 4, 8 + rows * (size + 16) - 4)
		local free = not op.locked
		if w.SetBackdrop then
			w:SetBackdrop(free and { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 } or nil)
			if free then
				w:SetBackdropColor(0, 0, 0, 0.45)
				w:SetBackdropBorderColor(0.77, 0.12, 0.23, 0.9)
			end
		end
	end
	return w
end
local bwin = makeWin("KeineZeitRBBuffs", "bw", 120)
local dwin = makeWin("KeineZeitRBDebuffs", "dw", 60)
R.BuffWin, R.DebuffWin = bwin, dwin

-- im Chat nach einem fehlenden Buff fragen (pro Buff hoechstens alle 15 Sekunden)
local asked = {}
local function ask(e, label)
	local now = GetTime()
	if asked[e.n] and now - asked[e.n] < 15 then return end
	asked[e.n] = now
	local msg = L.RB_ASK:format(label or R.Label(e), className(e.class))
	local chan = (IsInRaid and IsInRaid()) and "RAID" or ((IsInGroup and IsInGroup()) and "PARTY" or nil)
	if chan then
		SendChatMessage(msg, chan)
	else
		print(G.CHAT_BASE .. msg)
	end
end

function R.LayoutBuffs()
	local d = db()
	if not d then return end
	local o = d.bw
	-- Buffs nur ausserhalb vom Kampf
	if not R.preview and (not o.show or not T.Enabled("rb") or inCombat() or not where(o)) then
		bwin:Hide()
		return
	end
	R.SizeCountdown(bwin, o)
	local list = R.Missing()
	bwin.Layout(#list, function(v, i)
		local x = list[i]
		local e = x.e
		local on = x.info ~= nil
		-- Anzeige vom Spiel im Feld: zeigt den Buff mit Restzeit, wenn er da ist
		if R.SetNative then R.SetNative(v, { list = x.group and x.group.all or { e }, unit = "player", filter = "HELPFUL" }) end
		R.FakeTime(v, bwin, i)
		local nat = v.native and v.native.key
		v.icon:SetTexture(R.Icon(e))
		v.icon:SetDesaturated(not on)
		v.icon:SetAlpha(on and 1 or 0.55)
		local soon = x.left and x.left < 600
		v.border:SetColorTexture(soon and 1 or 0, soon and 0.6 or (on and 0.6 or 0), 0, 1)
		-- Gruppe: "1/2" = einen von zwei moeglichen
		v.num:SetText((x.group and x.need and not x.native) and (x.have .. "/" .. x.need) or "")
		v.time:SetText((nat or R.preview) and "" or (x.left and (P.FormatTime and P.FormatTime(x.left) or "") or ""))
		local g = x.group
		v:SetScript("OnClick", function(_, b)
			if b == "RightButton" then
				bwin.ToggleLock()
			elseif g then
				ask({ n = "grp_" .. g.key, class = GROUP_INFO[g.key].class }, L["RB_GRP_" .. g.key])
			else
				ask(e)
			end
		end)
		v:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(g and L["RB_GRP_" .. g.key] or R.Label(e), 1, 0.82, 0)
			if g and not x.native then
				local gi = GROUP_INFO[g.key]
				GameTooltip:AddLine(L.RB_GRP_HAVE:format(x.have, x.need, x.prov, className(gi.class)), 1, 1, 1, true)
				if #x.miss > 0 then
					local names = {}
					for _, a in ipairs(x.miss) do names[#names + 1] = R.Label(a) end
					GameTooltip:AddLine(L.RB_GRP_MISS:format(table.concat(names, ", ")), 0.8, 0.8, 0.8, true)
				end
			elseif x.native then
				GameTooltip:AddLine(L.RB_NATIVE_BUFF, 0.8, 0.8, 0.8, true)
			elseif on then
				GameTooltip:AddLine(L.RB_HAVE_TIP:format(x.left and P.FormatTime(x.left) or "-"), 0.4, 1, 0.4, true)
			else
				GameTooltip:AddLine(L.RB_MISS_TIP:format(className(e.class)), 1, 1, 1, true)
			end
			GameTooltip:AddLine(L.RB_CLICK_ASK, 0.5, 0.8, 1, true)
			GameTooltip:Show()
		end)
	end)
	bwin:SetShown(#list > 0 or not o.locked)
end

-- Ziel passt? Standard nur Bosse, mit Haken alle feindlichen
local function targetOk(o)
	if not UnitExists("target") or (UnitIsDead and UnitIsDead("target")) then return false end
	if UnitCanAttack and not UnitCanAttack("player", "target") then return false end
	if o.all then return true end
	local cls = UnitClassification and UnitClassification("target")
	return cls == "worldboss" or (UnitLevel and UnitLevel("target") == -1)
end
local function fmtTime(sec)
	if not sec or sec <= 0 then return "" end
	if sec >= 60 then return math.floor(sec / 60) .. "m" end
	return tostring(math.floor(sec))
end
------------------------------------------------------------
-- Anzeige vom Spiel (AuraContainer): das Spiel zeichnet das Symbol des Buffs oder Debuffs selbst ins Feld,
-- auch im Kampf, wo es die Auren fuer Addons sperrt. Das Addon sagt nur: welche Einheit, welche Nummern
------------------------------------------------------------
do
	local ok, c = pcall(CreateFrame, "AuraContainer", nil, UIParent, "CustomAuraContainerTemplate")
	R.Native = ok and c ~= nil and c.AddAuraSlot ~= nil
	if ok and c then c:Hide() end
end
local function idMap(list)
	local m, n = {}, 0
	for _, e in ipairs(list) do
		for _, id in ipairs(idsOf(e)) do
			if not m[id] then
				m[id] = true
				n = n + 1
			end
		end
	end
	return n > 0 and m or nil
end
-- Schrift Objekt fuer die Zahlen der Restzeit, eins pro Fenster
local fontObjs = {}
function R.CountdownFont(win)
	local key = (win and win.GetName and win:GetName()) or "KeineZeitRB"
	local name = key .. "Countdown"
	if not fontObjs[name] then
		local f = CreateFont(name)
		f:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
		fontObjs[name] = { obj = f }
	end
	return name
end
-- Groesse anpassen: Feldgroesse mal eingestellter Prozentwert
function R.SizeCountdown(win, o)
	local name = R.CountdownFont(win)
	local fo = fontObjs[name]
	local px = math.max(7, math.floor((o.size or 32) * (o.font or 35) / 100 + 0.5))
	if fo.px ~= px then
		fo.px = px
		fo.obj:SetFont(STANDARD_TEXT_FONT, px, "OUTLINE")
	end
end
-- Vorschau: falsche Restzeit in der Schrift der echten Zahlen, damit man die Groesse sieht
function R.FakeTime(v, win, i)
	if not v.fake then
		local h = CreateFrame("Frame", nil, v)
		h:SetAllPoints(v.icon)
		h:SetFrameLevel(v:GetFrameLevel() + 8)
		h:EnableMouse(false)
		v.fake = h:CreateFontString(nil, "OVERLAY")
		v.fake:SetPoint("CENTER", 0, 0)
		v.fake:SetFontObject(R.CountdownFont(win))
		v.fakeHolder = h
	end
	if R.preview then
		v.fake:SetText(i % 3 == 1 and "12 m" or (i % 3 == 2 and "3 m" or "45"))
		v.fakeHolder:Show()
	else
		v.fakeHolder:Hide()
	end
end
local function nativeFor(v, bad)
	v.natives = v.natives or {}
	local kind = bad and "bad" or "ok"
	if v.natives[kind] ~= nil then return v.natives[kind] end
	v.natives[kind] = false
	if not R.Native then return false end
	local ok, c = pcall(CreateFrame, "AuraContainer", nil, v, "CustomAuraContainerTemplate")
	if not ok or not c then return false end
	c:SetAllPoints(v.icon)
	c:SetFrameLevel(v:GetFrameLevel() + 3)
	if CustomAuraContainerAuraProcessingPolicy then pcall(c.SetAuraProcessingPolicy, c, CustomAuraContainerAuraProcessingPolicy.None) end
	local added = pcall(c.AddAuraSlot, c, "Aura", "HELPFUL", {
		candidateFilters = { includeSpellIDs = { [1] = true } },
		initializeFrame = function(button)
			button:ClearAllPoints()
			button:SetAllPoints(c)
			button:EnableMouse(false)
			-- Rand gruen wie bei "drauf", rot bei "darf nicht drauf sein", darin das Symbol und die Restzeit vom Spiel
			local edge = button:CreateTexture(nil, "BACKGROUND")
			edge:SetPoint("TOPLEFT", -2, 2)
			edge:SetPoint("BOTTOMRIGHT", 2, -2)
			if bad then edge:SetColorTexture(0.9, 0.1, 0.1, 1) else edge:SetColorTexture(0, 0.6, 0, 1) end
			local tex = button:CreateTexture(nil, "ARTWORK")
			tex:SetAllPoints()
			tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			button:SetIcon(tex)
			local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
			cd:SetAllPoints(tex)
			cd:SetDrawBling(false)
			cd:SetHideCountdownNumbers(false)
			-- eigene Zahlen statt der von ElvUI oder OmniCC, damit die Groesse passt
			cd.noCooldownCount = true
			cd.noOCC = true
			-- Schrift der Zahlen: ein eigenes Schrift Objekt pro Fenster. Das Spiel nimmt es fuer seine Zahlen,
			-- die Groesse stellt das Addon spaeter ueber das Objekt ein (die Anzeige selbst ist dann gesperrt)
			local fname = R.CountdownFont(v:GetParent())
			if not pcall(cd.SetCountdownFont, cd, fname) then pcall(cd.SetCountdownFont, cd, _G[fname]) end
			-- Ablauf: am Anfang hell, die dunkle Flaeche waechst im Uhrzeigersinn, bis alles verdeckt ist
			pcall(cd.SetReverse, cd, true)
			button:SetDurationCooldown(cd)
			-- Stapel (zb Rüstung zerreissen 5) unten rechts, ueber der Restzeit, das Spiel setzt die Zahl selbst
			if button.SetApplicationCount then
				local top = CreateFrame("Frame", nil, button)
				top:SetAllPoints(tex)
				top:SetFrameLevel(cd:GetFrameLevel() + 2)
				local count = top:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
				count:SetPoint("BOTTOMRIGHT", 2, -2)
				pcall(button.SetApplicationCount, button, count, {})
			end
			-- darf nicht drauf sein (Flammenzunge): blinkt, damit man es sieht. Hier einrichten, danach sperrt das Spiel den Knopf
			if bad then
				local ok, ag = pcall(button.CreateAnimationGroup, button)
				if ok and ag then
					local a = ag:CreateAnimation("Alpha")
					a:SetFromAlpha(1)
					a:SetToAlpha(0.25)
					a:SetDuration(0.45)
					pcall(a.SetSmoothing, a, "IN_OUT")
					ag:SetLooping("BOUNCE")
					pcall(button.HookScript, button, "OnShow", function() ag:Play() end)
					ag:Play()
				end
			end
		end,
	})
	if not added then
		c:Hide()
		return false
	end
	c:SetEnabled(false)
	v.natives[kind] = { c = c }
	return v.natives[kind]
end
-- ein Feld blinken lassen (an) oder ruhig (aus)
function R.Pulse(v, on)
	if on and not v.pulse then
		local ag = v:CreateAnimationGroup()
		local a = ag:CreateAnimation("Alpha")
		a:SetFromAlpha(1)
		a:SetToAlpha(0.25)
		a:SetDuration(0.45)
		pcall(a.SetSmoothing, a, "IN_OUT")
		ag:SetLooping("BOUNCE")
		v.pulse = ag
	end
	if not v.pulse then return end
	if on then
		if not v.pulse:IsPlaying() then v.pulse:Play() end
	elseif v.pulse:IsPlaying() then
		v.pulse:Stop()
	end
end
-- Feld einstellen: Einheit, Art und Nummern. Geht nur ausserhalb vom Kampf (dort sperrt das Spiel das Umstellen)
local function setNative(v, f)
	local bad = f and f.bad or false
	local n = v.native
	if f and R.Native then n = nativeFor(v, bad) end
	if not n then return end
	-- die andere Art in diesem Feld ausschalten (ausserhalb vom Kampf)
	local other = v.natives and v.natives[bad and "ok" or "bad"]
	if other and other.key and not (InCombatLockdown and InCombatLockdown()) then
		pcall(other.c.SetEnabled, other.c, false)
		other.c:Hide()
		other.key = nil
	end
	v.native = n
	local want
	if f then
		local first = f.list[1]
		local unit = f.unit or (first.self and "player" or "target")
		local filter = f.filter or (first.self and "HELPFUL" or "HARMFUL")
		local map = idMap(f.list)
		if map then
			local ids = {}
			for id in pairs(map) do ids[#ids + 1] = id end
			table.sort(ids)
			want = { unit = unit, filter = filter, map = map, key = unit .. filter .. table.concat(ids, ",") }
		end
	end
	if InCombatLockdown and InCombatLockdown() then return end
	local c = n.c
	if not want then
		if n.key then
			pcall(c.SetEnabled, c, false)
			c:Hide()
			n.key = nil
		end
		return
	end
	if n.key == want.key then return end
	pcall(c.SetEnabled, c, false)
	pcall(c.SetAuraSlotFilterString, c, "Aura", want.filter)
	pcall(c.SetAuraSlotCandidateFilters, c, "Aura", { includeSpellIDs = want.map })
	pcall(c.SetUnit, c, want.unit)
	c:Show()
	pcall(c.SetEnabled, c, true)
	pcall(c.UpdateAllAuras, c)
	n.key = want.key
end
R.SetNative = setNative

function R.LayoutDebuffs()
	local d = db()
	if not d then return end
	local o = d.dw
	if not R.preview and (not o.show or not T.Enabled("rb")) then
		dwin:Hide()
		return
	end
	-- ohne passendes Ziel oder am falschen Ort ist das Fenster aus. Die Felder trotzdem einrichten (ausserhalb vom Kampf),
	-- damit die Anzeige vom Spiel im Kampf schon die richtigen Nummern hat (im Kampf darf man sie nicht mehr umstellen)
	local hidden = not R.preview and (not where(o) or (o.locked and not targetOk(o)))
	if hidden and InCombatLockdown and InCombatLockdown() then
		dwin:Hide()
		return
	end
	R.SizeCountdown(dwin, o)
	local fields = R.DebuffFields()
	local now = GetTime()
	dwin.Layout(#fields, function(v, i)
		local f = fields[i]
		setNative(v, f)
		R.FakeTime(v, dwin, i)
		v.icon:SetTexture(R.Icon(f.e))
		local unknown = (f.unknown or f.native) and not f.on and not f.bad
		v.icon:SetDesaturated(not f.on)
		v.icon:SetAlpha(f.on and 1 or ((unknown or f.bad) and 0.8 or 0.45))
		if f.bad then
			-- darf nicht drauf sein: roter Rand, wenn es drauf ist, sonst grau (so ist es richtig).
			-- Gesperrt (Kampf, Instanz): das Feld bleibt grau, das Spiel legt das Symbol mit rotem Rand darueber, wenn es drauf ist
			if f.on then v.border:SetColorTexture(0.9, 0.1, 0.1, 1) else v.border:SetColorTexture(0.45, 0.45, 0.45, 1) end
		elseif unknown then
			v.border:SetColorTexture(0.45, 0.45, 0.45, 1)
		else
			v.border:SetColorTexture(0, f.on and 0.6 or 0, 0, 1)
		end
		-- darf nicht drauf sein und ist drauf: blinken (gesperrt blinkt das Symbol vom Spiel selbst, siehe oben)
		R.Pulse(v, f.bad and f.on and not R.preview)
		-- mit Anzeige vom Spiel steht die Restzeit im Symbol (immer, damit es im und ausser Kampf gleich aussieht), sonst "?" fuer unbekannt
		local nat = v.native and v.native.key
		-- Stapel: mit Anzeige vom Spiel zeigt das Spiel sie selbst im Symbol, in der Vorschau das Addon (zb 5/5)
		local st = f.on and f.on.stacks or 0
		v.num:SetText(((R.preview or not nat) and st > 1) and (f.e.max and (st .. "/" .. f.e.max) or tostring(st)) or "")
		v.time:SetText((nat or R.preview) and "" or (f.on and fmtTime(f.on.exp > 0 and (f.on.exp - now) or 0) or (unknown and "?" or "")))
		v:SetScript("OnClick", function(_, b) if b == "RightButton" then dwin.ToggleLock() end end)
		v:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(R.Label(f.e), 1, 0.82, 0)
			if f.bad then
				if f.on then
					GameTooltip:AddLine(L.RB_BAD_TIP, 1, 0.3, 0.3, true)
				else
					GameTooltip:AddLine(f.native and L.RB_BAD_NATIVE or L.RB_BAD_OK, 0.8, 0.8, 0.8, true)
				end
			elseif f.native then
				GameTooltip:AddLine(L.RB_NATIVE, 0.8, 0.8, 0.8, true)
			elseif unknown then
				GameTooltip:AddLine(L.RB_UNKNOWN, 0.8, 0.8, 0.8, true)
			elseif f.bad then
				GameTooltip:AddLine(L.RB_BAD_TIP, 1, 0.3, 0.3, true)
			else
				GameTooltip:AddLine(f.on and L.RB_ON or L.RB_OFF, 1, 1, 1)
			end
			if #f.list > 1 then
				local names = {}
				for _, e in ipairs(f.list) do names[#names + 1] = R.Label(e) end
				GameTooltip:AddLine(L.RB_SAME_CAT:format(table.concat(names, ", ")), 0.7, 0.7, 0.7, true)
			end
			GameTooltip:Show()
		end)
	end)
	dwin:SetShown(not hidden and (#fields > 0 or not o.locked))
end
function R.LayoutAll()
	R.LayoutBuffs()
	R.LayoutDebuffs()
end
-- Restzeit der Buffs zweimal pro Sekunde (nur solange das Fenster da ist)
local bacc = 0
bwin:SetScript("OnUpdate", function(_, e)
	bacc = bacc + (e or 0)
	if bacc < 0.5 then return end
	bacc = 0
	R.LayoutBuffs()
end)
-- Restzeit der Debuffs zweimal pro Sekunde
local acc = 0
dwin:SetScript("OnUpdate", function(_, e)
	acc = acc + (e or 0)
	if acc < 0.5 then return end
	acc = 0
	R.LayoutDebuffs()
end)

------------------------------------------------------------
-- Ereignisse: nur eigene und Ziel Auren, gebuendelt
------------------------------------------------------------
local ev = CreateFrame("Frame")
local queued = {}
local function later(key, fn)
	if queued[key] then return end
	queued[key] = true
	C_Timer.After(0.2, function()
		queued[key] = nil
		fn()
	end)
end
ev:SetScript("OnEvent", function(_, event, unit)
	if event == "UNIT_AURA" then
		if unit == "player" then
			later("me", function()
				scanMe()
				R.LayoutBuffs()
				R.LayoutDebuffs()
			end)
		elseif unit == "target" then
			later("tgt", function()
				scanTarget()
				R.LayoutDebuffs()
			end)
		end
	elseif event == "PLAYER_TARGET_CHANGED" then
		scanTarget()
		R.LayoutDebuffs()
	elseif event == "GROUP_ROSTER_UPDATE" then
		later("roster", function()
			scanRoster()
			R.LayoutBuffs()
			-- die Felder "im Kampf" (Totems, Rufe) haengen an der Gruppe und stehen im Debuff Fenster
			R.LayoutDebuffs()
		end)
	elseif event == "PLAYER_REGEN_DISABLED" then
		bwin:Hide()
	elseif event == "PLAYER_REGEN_ENABLED" then
		watch = nil
		scanRoster()
		scanMe()
		R.LayoutBuffs()
		R.LayoutDebuffs()
	else
		C_Timer.After(1, function()
			scanRoster()
			scanMe()
			scanTarget()
			R.LayoutAll()
		end)
	end
end)
local running = false
function R.Enable(on)
	R.PruneUnknown()
	if on and not running then
		running = true
		if ev.RegisterUnitEvent then
			pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player", "target")
		else
			pcall(ev.RegisterEvent, ev, "UNIT_AURA")
		end
		for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
			"PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ADDON_RESTRICTION_STATE_CHANGED" }) do
			pcall(ev.RegisterEvent, ev, e)
		end
		C_Timer.After(1, function()
			scanRoster()
			scanMe()
			scanTarget()
			R.LayoutAll()
		end)
	elseif not on and running then
		running = false
		ev:UnregisterAllEvents()
		bwin:Hide()
		dwin:Hide()
	end
end
G.OnChange(function() R.LayoutAll() end, { prof = true, bank = true })

------------------------------------------------------------
-- Seite: oben Buffs oder Debuffs und die Spec, links die Liste zum Anhaken, rechts das Fenster
------------------------------------------------------------
local SIDE_W = 210
local page = CreateFrame("Frame")
local state = { part = "b" }
R.state = state
local top = CreateFrame("Frame", nil, page)
top:SetPoint("TOPLEFT")
top:SetPoint("TOPRIGHT", -SIDE_W - 4, 0)
top:SetHeight(26)
local partBtns = {}
for i, k in ipairs({ "b", "d" }) do
	local b = G.MakeToggle(top, 100, 22)
	if i == 1 then b:SetPoint("TOPLEFT", 0, 0) else b:SetPoint("LEFT", partBtns[1], "RIGHT", 4, 0) end
	b:SetScript("OnClick", function()
		state.part = k
		G.Refresh()
	end)
	b.k = k
	partBtns[i] = b
end
local specBtn = G.MakeToggle(top, 200, 22)
G.FitText(specBtn)
specBtn:SetPoint("LEFT", partBtns[2], "RIGHT", 4, 0)
specBtn:SetScript("OnClick", function()
	editSpec = (R.EditSpec() == 1) and 2 or 1
	G.Changed()
end)
specBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	if self.full then GameTooltip:AddLine(self.full, 1, 0.82, 0) end
	GameTooltip:AddLine(L.RB_SPEC_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
specBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local main = G.Panel(page)
main:SetPoint("TOPLEFT", 0, -28)
main:SetPoint("BOTTOMRIGHT", -SIDE_W - 4, 0)
local searchBg, search = G.EditBox(main, 220, true)
searchBg:SetPoint("TOPLEFT", 8, -6)
search:SetScript("OnTextChanged", function(self)
	self.clear:SetShown((self:GetText() or "") ~= "")
	if page:IsVisible() and R.drawList then R.drawList() end
end)
local listArea = CreateFrame("Frame", nil, main)
listArea:SetPoint("TOPLEFT", 0, -32)
listArea:SetPoint("BOTTOMRIGHT")
local list = G.MakeList(listArea, 26)
local side = G.Panel(page)
side:SetPoint("TOPLEFT", main, "TOPRIGHT", 4, 28)
side:SetPoint("BOTTOMRIGHT")

-- rechts: Einstellungen des Fensters vom gewaehlten Teil
local sideHead = side:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sideHead:SetPoint("TOPLEFT", 12, -12)
local function wo() return db()[state.part == "b" and "bw" or "dw"] end
local cShow = U.check(side, function(on)
	wo().show = on
	G.Changed()
end)
cShow:SetPoint("TOPLEFT", 10, -36)
cShow.text:SetWidth(SIDE_W - 50)
local cRaid = U.check(side, function(on)
	wo().raid = on
	G.Changed()
end)
cRaid:SetPoint("TOPLEFT", 28, -60)
local cDung = U.check(side, function(on)
	wo().dungeon = on
	G.Changed()
end)
cDung:SetPoint("TOPLEFT", 110, -60)
local cAll = U.check(side, function(on)
	db().dw.all = on
	G.Changed()
end)
cAll:SetPoint("TOPLEFT", 10, -86)
cAll.text:SetWidth(SIDE_W - 50)
-- Buffs: immer alle oder nur erinnern
local modeBtns = {}
for i, m in ipairs({ "all", "remind" }) do
	local b = G.MakeToggle(side, SIDE_W - 24, 22)
	b:SetPoint("TOPLEFT", 12, -86 - (i - 1) * 26)
	b:SetScript("OnClick", function()
		db().bw.mode = m
		G.Changed()
	end)
	b.mode = m
	modeBtns[i] = b
end
local function stepper(y, labelKey, get, set)
	local lab = side:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	lab:SetPoint("TOPLEFT", 14, y)
	local minus, plus = G.MakeButton(side, 24, 20), G.MakeButton(side, 24, 20)
	minus:SetPoint("TOPLEFT", 12, y - 16)
	plus:SetPoint("LEFT", minus, "RIGHT", 40, 0)
	local txt = side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	txt:SetPoint("LEFT", minus, "RIGHT", 4, 0)
	txt:SetWidth(32)
	minus:SetText("-")
	plus:SetText("+")
	minus:SetScript("OnClick", function() set(-1) end)
	plus:SetScript("OnClick", function() set(1) end)
	return function()
		lab:SetText(L[labelKey])
		txt:SetText(tostring(get()))
	end
end
local drawSize = stepper(-142, "CP_SIZE", function() return wo().size end, function(dv)
	wo().size = math.max(20, math.min(56, wo().size + dv * 4))
	G.Changed()
end)
local drawCols = stepper(-184, "CP_COLS", function() return wo().cols end, function(dv)
	wo().cols = math.max(1, math.min(12, wo().cols + dv))
	G.Changed()
end)
local drawFont = stepper(-226, "RB_FONT", function() return (wo().font or 35) .. "%" end, function(dv)
	wo().font = math.max(20, math.min(70, (wo().font or 35) + dv * 5))
	G.Changed()
	R.LayoutAll()
end)
local lockBtn = G.MakeButton(side, SIDE_W - 24, 22)
lockBtn:SetPoint("TOPLEFT", 12, -272)
lockBtn:SetScript("OnClick", function() (state.part == "b" and bwin or dwin).ToggleLock() end)
local resetBtn = G.MakeButton(side, SIDE_W - 24, 22)
resetBtn:SetPoint("TOPLEFT", 12, -298)
resetBtn:SetScript("OnClick", function() (state.part == "b" and bwin or dwin).Reset() end)
-- Vorschau: beide Fenster mit allem Ausgewaehlten, zum Anschauen und Hinschieben
local prevBtn = G.MakeToggle(side, SIDE_W - 24, 22)
prevBtn:SetPoint("TOPLEFT", 12, -328)
prevBtn:SetScript("OnClick", function()
	R.preview = not R.preview
	G.Changed()
	R.LayoutAll()
end)
prevBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:AddLine(L.RB_PREVIEW_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
prevBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
local sideTip = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
sideTip:SetPoint("TOPLEFT", 14, -362)
sideTip:SetPoint("RIGHT", -12, 0)
sideTip:SetJustifyH("LEFT")
local credit = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
credit:SetPoint("BOTTOMLEFT", 14, 12)
credit:SetPoint("RIGHT", -12, 0)
credit:SetJustifyH("LEFT")

-- Teilen, Import und Von anderem Char holen (Teilen.lua): angehakte Buffs und Debuffs pro Spec,
-- dazu die Fenster (Einstellungen und Position getrennt anhakbar)
local BYNAME = { b = {}, d = {} }
for _, e in ipairs(D.buffs or {}) do BYNAME.b[e.n] = e end
for _, e in ipairs(D.debuffs or {}) do BYNAME.d[e.n] = e end
local function winSettings(o)
	local c = {}
	for _, k in ipairs({ "show", "raid", "dungeon", "locked", "all" }) do
		if type(o[k]) == "boolean" then c[k] = o[k] end
	end
	for k, r in pairs(WIN_NUM) do
		if inRange(o[k], r[1], r[2]) then c[k] = o[k] end
	end
	if o.mode == "all" or o.mode == "remind" then c.mode = o.mode end
	return c
end
local function rbEntries(d)
	local out = {}
	if type(d) ~= "table" then return out end
	for sp = 1, 2 do
		local s = d.sel and d.sel[sp]
		for _, k in ipairs({ "b", "d" }) do
			local names = {}
			for n, on in pairs(s and s[k] or {}) do
				if on and BYNAME[k][n] then names[#names + 1] = n end
			end
			table.sort(names)
			for _, n in ipairs(names) do out[#out + 1] = { k = k, s = sp, n = n } end
		end
	end
	for _, w in ipairs({ "bw", "dw" }) do
		if type(d[w]) == "table" then
			out[#out + 1] = { k = "win", w = w, o = winSettings(d[w]) }
			if type(d[w].pos) == "table" then out[#out + 1] = { k = "pos", w = w, p = T.Share.Copy(d[w].pos) } end
		end
	end
	return out
end
local RB_SHARE = {
	tag = "Raidbuffs",
	name = function() return L.RB_NAME end,
	entries = function() return rbEntries(db()) end,
	fromChar = function(m) return rbEntries(m and m.rb) end,
	rowOf = function(e)
		if type(e) ~= "table" then return nil end
		if (e.k == "b" or e.k == "d") and (e.s == 1 or e.s == 2) then
			local x = BYNAME[e.k][e.n]
			if not x then return nil end
			return { key = e.k .. e.s .. e.n, icon = R.Icon(x), text = R.Label(x),
				group = (e.k == "b" and L.SH_RB_BUFFS or L.SH_RB_DEBUFFS):format(e.s) }
		elseif (e.k == "win" and type(e.o) == "table") or (e.k == "pos" and goodPos(e.p)) then
			if e.w ~= "bw" and e.w ~= "dw" then return nil end
			local txt = e.k == "win" and (e.w == "bw" and L.SH_RB_WIN_B or L.SH_RB_WIN_D) or (e.w == "bw" and L.SH_RB_POS_B or L.SH_RB_POS_D)
			return { key = e.k .. e.w, text = txt, group = L.SH_RB_WINDOWS }
		end
	end,
	diff = function(e)
		local d = db()
		if not d then return nil end
		if e.k == "b" or e.k == "d" then
			return (d.sel[e.s] and d.sel[e.s][e.k][e.n]) and "same" or nil
		end
		local ser = T.Share.Ser
		if e.k == "win" then
			return ser(winSettings(d[e.w])) == ser(e.o) and "same" or L.SH_OTHER
		end
		if not d[e.w].pos then return nil end
		return ser(d[e.w].pos) == ser(e.p) and "same" or L.SH_OTHER
	end,
	apply = function(list)
		local d = db()
		if not d then return 0 end
		local n = 0
		for _, e in ipairs(list) do
			if e.k == "b" or e.k == "d" then
				d.sel[e.s][e.k][e.n] = true
			elseif e.k == "win" then
				for k, v in pairs(winSettings(e.o)) do d[e.w][k] = v end
			elseif e.k == "pos" then
				d[e.w].pos = { e.p[1], e.p[2], e.p[3], e.p[4] }
			end
			n = n + 1
		end
		if R.LayoutAll then pcall(R.LayoutAll) end
		return n
	end,
}
if T.Share then T.Share.Button(side, RB_SHARE) end

local CHECK = "|TInterface\\Buttons\\UI-CheckBox-Check:16:16|t"
local CROSS = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:16:16|t"
local function drawList()
	local s = sel()
	local isB = state.part == "b"
	R.PruneUnknown()
	local src = isB and D.buffs or D.debuffs
	local spec = P.SpecInfo and P.SpecInfo(R.EditSpec())
	local f = (search:GetText() or ""):lower()
	-- oben was dem Spec was bringt, darunter der Rest. Debuffs nach Kategorie, damit zusammen steht, was sich ersetzt
	local order = {}
	for i, e in ipairs(src) do order[e.cat or e.n] = order[e.cat or e.n] or i end
	local top, rest, bad = {}, {}, {}
	for _, e in ipairs(src) do
		local label = isB and R.FullLabel(e) or R.Label(e)
		if f == "" or label:lower():find(f, 1, true) then
			-- was nicht drauf sein darf, steht ganz unten in einem eigenen Teil
			if e.bad then bad[#bad + 1] = e
			elseif R.Relevant(e, spec) then top[#top + 1] = e else rest[#rest + 1] = e end
		end
	end
	local function sorter(a, b)
		local oa, ob = order[a.cat or a.n], order[b.cat or b.n]
		if oa ~= ob then return oa < ob end
		return R.Label(a) < R.Label(b)
	end
	table.sort(top, sorter)
	table.sort(rest, sorter)
	-- Debuffs: was sich ersetzt, ist eine Zeile (wie Einzel und Gruppe bei den Buffs)
	if not isB then
		local function merge(list)
			local out, byCat = {}, {}
			for _, e in ipairs(list) do
				local g = byCat[e.cat]
				if not g then
					g = { grp = true, cat = e.cat, list = {}, spell = e.spell, n = e.n, self = e.self, class = e.class, bad = e.bad, alts = e.alts }
					byCat[e.cat] = g
					out[#out + 1] = g
				end
				table.insert(g.list, e)
			end
			return out
		end
		top, rest, bad = merge(top), merge(rest), merge(bad)
	end
	local rows = {}
	if #top > 0 and spec then rows[#rows + 1] = { head = L.RB_FOR_SPEC } end
	for _, e in ipairs(top) do rows[#rows + 1] = e end
	if #rest > 0 and #top > 0 and spec then rows[#rows + 1] = { head = L.RB_OTHERS } end
	for _, e in ipairs(rest) do rows[#rows + 1] = e end
	if #bad > 0 then
		rows[#rows + 1] = { head = L.RB_BAD_HEAD }
		for _, e in ipairs(bad) do rows[#rows + 1] = e end
	end
	local catCount = {}
	if not isB then
		for _, e in ipairs(src) do catCount[e.cat] = (catCount[e.cat] or 0) + 1 end
	end
	list:Set(#rows, function(r, i)
		local e = rows[i]
		if e.head then
			r.hasIcon = false
			r.text:SetText(e.head)
			r.text:SetTextColor(1, 0.82, 0)
			return
		end
		local on, label
		if e.grp then
			local names = {}
			for _, x in ipairs(e.list) do
				if s and s.d[x.n] then on = true end
				names[#names + 1] = x.self and R.FullLabel(x) or R.Label(x)
			end
			label = table.concat(names, " / ")
		else
			on = s and s.b[e.n]
			label = R.FullLabel(e)
		end
		r.icon:SetTexture(R.Icon(e))
		r.icon:SetDesaturated(not on)
		if e.bad then
			-- rotes X statt Haken: wird gewarnt, wenn es drauf ist
			r.text:SetText((on and (CROSS .. " ") or "") .. label)
			r.text:SetTextColor(on and 1 or 0.6, on and 0.35 or 0.6, on and 0.35 or 0.6)
		else
			r.text:SetText((on and (CHECK .. " ") or "") .. label)
			r.text:SetTextColor(on and 1 or 0.6, on and 0.82 or 0.6, on and 0 or 0.6)
		end
		if isB then
			r.right:SetText(className(e.class) .. (e.scope == "party" and (" " .. L.RB_PARTY) or ""))
		elseif e.bad then
			r.right:SetText("|cffff5050" .. L.RB_COMBAT_SELF:format(className(e.class)) .. "|r")
		elseif e.self then
			r.right:SetText(L.RB_COMBAT_SELF:format(className(e.class)))
		else
			r.right:SetText(#e.list > 1 and L.RB_SHARED or "")
		end
		r.right:SetTextColor(0.6, 0.6, 0.6)
		r:SetScript("OnClick", function()
			if e.grp then
				-- ganze Gruppe an oder aus
				for _, x in ipairs(e.list) do s.d[x.n] = (not on) or nil end
			else
				s.b[e.n] = (not s.b[e.n]) or nil
			end
			G.Changed()
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetSpellByID(e.spell)
			if isB and e.alts and e.alts[1] then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L.RB_BOTH:format(R.FullLabel(e)), 0.7, 0.7, 0.7, true)
			end
			if e.self then GameTooltip:AddLine(L.RB_SELF_TIP, 0.7, 0.7, 0.7, true) end
			if e.grp and #e.list > 1 then
				local names = {}
				for _, x in ipairs(e.list) do names[#names + 1] = R.Label(x) end
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L.RB_SAME_CAT:format(table.concat(names, ", ")), 0.7, 0.7, 0.7, true)
			end
			GameTooltip:Show()
		end)
	end, L.RB_NO_DATA)
end

local function draw()
	local isB = state.part == "b"
	for _, b in ipairs(partBtns) do
		b:SetText(b.k == "b" and L.RB_BUFFS or L.RB_DEBUFFS)
		b:SetActive(state.part == b.k)
	end
	local es = R.EditSpec()
	local stxt, sfull = P.SpecLabel(es)
	specBtn:SetText(stxt)
	specBtn.full = sfull
	local o = wo()
	sideHead:SetText(L.CP_OPT)
	cShow.text:SetText(isB and L.RB_SHOW_B or L.RB_SHOW_D)
	cShow:SetChecked(o.show)
	cRaid.text:SetText(L.CP_IN_RAID)
	cRaid:SetChecked(o.raid)
	cDung.text:SetText(L.CP_IN_DUNGEON)
	cDung:SetChecked(o.dungeon)
	cAll.text:SetText(L.RB_ALL_TARGETS)
	cAll:SetChecked(db().dw.all and true or false)
	cAll:SetShown(not isB)
	cAll.text:SetShown(not isB)
	for _, b in ipairs(modeBtns) do
		b:SetText(b.mode == "all" and L.RB_MODE_ALL or L.RB_MODE_REMIND)
		b:SetActive((db().bw.mode or "remind") == b.mode)
		b:SetShown(isB)
	end
	drawSize()
	drawCols()
	drawFont()
	lockBtn:SetText(o.locked and L.RB_LOCKED or L.RB_FREE)
	resetBtn:SetText(L.RB_RESET)
	prevBtn:SetText(R.preview and L.RB_PREVIEW_OFF or L.RB_PREVIEW)
	prevBtn:SetActive(R.preview and true or false)
	sideTip:SetText(isB and L.RB_TIP_B or L.RB_TIP_D)
	credit:SetText(L.RB_CREDIT)
	drawList()
end
R.drawList = drawList
page:SetScript("OnShow", draw)
T.AddPage("rb", page, draw)

T.Register({
	key = "rb",
	order = 3,
	icon = "Interface\\Icons\\Spell_Holy_WordFortitude",
	name = function() return L.RB_NAME end,
	desc = function() return L.RB_DESC end,
	enable = function(on) R.Enable(on) end,
})

-- fuer die Einfuehrung (Tour.lua)
function R.TourParts()
	return { state = state, partBtns = partBtns, specBtn = specBtn, search = search, list = list, cShow = cShow,
		cRaid = cRaid, cDung = cDung, cAll = cAll, lockBtn = lockBtn, resetBtn = resetBtn, prevBtn = prevBtn }
end
