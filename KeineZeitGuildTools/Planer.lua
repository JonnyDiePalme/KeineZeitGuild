-- Keine Zeit Guild Tools: Verbrauchsgueter Planer. Regeln wie bei WowSims Forever, dazu was das Spiel zeigt
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T, L = G.Tools, G.L
local D = KeineZeitVerbrauch_Daten or { items = {}, gruppen = {}, enchants = {}, raidbuffs = {} }

local P = {}
T.Planer = P
P.Data = D

local band = (bit and bit.band) or function(a, b)
	local r, m = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then r = r + m end
		a, b, m = math.floor(a / 2), math.floor(b / 2), m * 2
	end
	return r
end

------------------------------------------------------------
-- Reihen im Planer
------------------------------------------------------------
P.ROWS = {
	{ key = "flask", types = { flask = true }, max = 1, single = true },
	{ key = "elixir", types = { elixir = true }, max = 8 },
	{ key = "scroll", types = { scroll = true }, max = 6 },
	{ key = "food", types = { food = true }, max = 1, single = true },
	{ key = "other", types = { other = true }, max = 6 },
	{ key = "mh", weapon = 16, types = { imbue = true, weaponimbue = true }, max = 2 },
	{ key = "oh", weapon = 17, types = { imbue = true, weaponimbue = true }, max = 2 },
	{ key = "own", own = true, max = 6 },
}
local ROW = {}
for _, r in ipairs(P.ROWS) do ROW[r.key] = r end
P.ROW = ROW

-- in welche Reihe eine Stapelgruppe gehoert: Elixier vor Rolle vor Essen, sonst Sonstiges
local groupRow, groupList = {}, {}
do
	local rank = { elixir = 1, scroll = 2, food = 3 }
	local best = {}
	for _, it in pairs(D.items) do
		if it.g then
			local r = rank[it.t] or 4
			if not best[it.g] or r < best[it.g] then best[it.g] = r end
		end
	end
	local names = { "elixir", "scroll", "food", "other" }
	for g, r in pairs(best) do
		groupRow[g] = names[r]
		groupList[names[r]] = groupList[names[r]] or {}
		table.insert(groupList[names[r]], g)
	end
end
P.GroupRow = groupRow
-- Items pro Gruppe, einmal beim Laden (sonst laeuft jedes Zeichnen ueber alle 440 Items pro Gruppe)
local groupItems = {}
for id, it in pairs(D.items) do
	if it.g then
		groupItems[it.g] = groupItems[it.g] or {}
		table.insert(groupItems[it.g], id)
	end
end
local TYPE_ROW = { flask = "flask", elixir = "elixir", scroll = "scroll", food = "food", other = "other" }
-- richtige Reihe fuer ein Item (Waffen und eigene bleiben, wo sie sind)
function P.RowOf(id)
	local it = D.items[id]
	if not it then return nil end
	if it.g then return groupRow[it.g] end
	return TYPE_ROW[it.t]
end

------------------------------------------------------------
-- Items: Daten aus WowSims oder eigene (dann nur Buff aus dem Spiel, ohne Gruppe)
------------------------------------------------------------
local ownInfo = {}
function P.Item(id)
	local it = D.items[id]
	if it then return it end
	-- ohne Zauber spaeter nochmal fragen (hoechstens alle 10 Sekunden): das Spiel kennt ihn erst, wenn das Item geladen ist
	local o = ownInfo[id]
	if not o or (not o.b and GetTime() - (o.tried or 0) > 10) then
		local _, sid = G.Call("GetItemSpell", id)
		if type(sid) ~= "number" then _, sid = G.Call("C_Item.GetItemSpell", id) end
		ownInfo[id] = { n = "?", t = "own", b = type(sid) == "number" and sid or nil, tried = GetTime() }
	end
	return ownInfo[id]
end
-- Name und Icon in der Sprache des Spiels, bis das Item geladen ist der englische Name
function P.Name(id)
	-- zentral: fordert an, merkt sich Namen und zeichnet neu, sobald sie da sind
	if G.ItemName then
		local it = D.items[id]
		return G.ItemName(id, it and it.n)
	end
	local n = G.Call("C_Item.GetItemInfo", id)
	if type(n) ~= "string" then n = G.Call("GetItemInfo", id) end
	if type(n) == "string" and not G.Secret(n) then return n end
	G.Call("C_Item.RequestLoadItemDataByID", id)
	local it = D.items[id]
	return it and it.n or ("Item " .. id)
end
function P.Icon(id)
	local i = G.Call("C_Item.GetItemIconByID", id)
	if not i then i = G.Call("GetItemIcon", id) end
	return i or 134400
end
function P.Quality(id)
	local _, _, q = G.Call("C_Item.GetItemInfo", id)
	if type(q) ~= "number" then _, _, q = G.Call("GetItemInfo", id) end
	return type(q) == "number" and q or 1
end

------------------------------------------------------------
-- Speicher: pro Char zwei Sets (eins pro Spec), automatisch umschalten
------------------------------------------------------------
local function cdb()
	local c = KeineZeitGuildToolsCharDB
	if not c then return nil end
	c.cp = c.cp or {}
	local cp = c.cp
	cp.sets = cp.sets or {}
	for i = 1, 2 do
		cp.sets[i] = cp.sets[i] or { rows = {} }
		for _, r in ipairs(P.ROWS) do cp.sets[i].rows[r.key] = cp.sets[i].rows[r.key] or {} end
	end
	-- Umbau auf Felder pro Gruppe: alte Picks in die richtige Reihe, pro Gruppe nur eins
	-- v2 hatte Felder pro Gruppe, v3 ist wieder eine Reihe pro Art: alles zurueck in die Reihe seiner Art
	-- v4: wieder Felder pro Gruppe (mit erkannter Spec passt es), alles in die Reihe seiner Gruppe
	-- v5: Drachenodem Chili gehoert jetzt zu Sonstiges (stapelt mit Essen)
	if (cp.v or 1) < 5 then
		for i = 1, 2 do
			local rows = cp.sets[i].rows
			local moved, seen = {}, {}
			for _, r in ipairs(P.ROWS) do
				if not r.weapon and not r.own then
					local keep = {}
					for _, id in ipairs(rows[r.key]) do
						local it = D.items[id]
						local to = P.RowOf(id) or r.key
						if it and it.g and seen[it.g] and to == r.key then
							-- doppelt in einer Gruppe: weg
						elseif to ~= r.key and rows[to] then
							moved[#moved + 1] = { to, id }
						else
							keep[#keep + 1] = id
						end
						if it and it.g then seen[it.g] = true end
					end
					rows[r.key] = keep
				end
			end
			for _, m in ipairs(moved) do
				local to, id = m[1], m[2]
				local it, dup = D.items[id], false
				for _, v in ipairs(rows[to]) do
					local o = D.items[v]
					-- schon drin, oder bei "nur eins" schon was ohne Gruppe drin
					if v == id or (ROW[to].single and not (it and it.g) and not (o and o.g)) then dup = true end
					if it and it.g and o and o.g == it.g then dup = true end
				end
				if not dup then table.insert(rows[to], id) end
			end
		end
		cp.v = 5
	end
	if cp.auto == nil then cp.auto = true end
	cp.use = cp.use or 1
	cp.raidOff = cp.raidOff or {}
	cp.fav = cp.fav or {}
	cp.hand = cp.hand or {}  -- eigene Items, die auf die Waffe kommen: Item -> 16 (Haupthand) oder 17 (Nebenhand)
	cp.box = cp.box or { show = false, mode = "all", size = 32, locked = false }
	-- wo die Box erscheint: standardmaessig nur im Raid
	if cp.box.raid == nil then cp.box.raid = true end
	if cp.box.dungeon == nil then cp.box.dungeon = false end
	return cp
end
P.CharDB = cdb
local function adb()
	local d = KeineZeitGuildToolsDB
	if not d then return nil end
	d.cp = d.cp or {}
	d.cp.pairs = d.cp.pairs or {}
	d.cp.cand = d.cp.cand or {}
	if d.cp.share == nil then d.cp.share = true end
	-- 1.5.2: altes Gelerntes zum Elixier der Phalanx weg (die feste Regel gilt jetzt)
	if not d.cp.phx then
		d.cp.phx = true
		local ph = D.items[250329]
		if ph and ph.b then
			local b = tostring(ph.b)
			for key in pairs(d.cp.pairs) do
				local x, y = key:match("^(%d+):(%d+)$")
				if x == b or y == b then d.cp.pairs[key] = nil end
			end
		end
	end
	return d.cp
end
P.AccDB = adb

-- aktive Spezialisierung (Dual Talent). Ohne zweite Spec immer 1
-- der Wert aus dem Wechsel Ereignis zaehlt vor der Abfrage (die meldet direkt nach dem Wechsel teils noch den alten Stand)
function P.ActiveSpec()
	if P.curGroup then return P.curGroup end
	local function ok(g) return type(g) == "number" and g >= 1 and g <= 2 end
	local g = G.Call("C_SpecializationInfo.GetActiveSpecGroup")
	if ok(g) then return g end
	-- Forever: GetActiveTalentGroup gibt es, wirft aber einen Fehler. Dann ueber die aktive Talent Konfiguration
	local act = G.Call("C_ClassTalents.GetActiveConfigID")
	if type(act) == "number" then
		for i = 1, 2 do
			if G.Call("C_SpecializationInfo.GetCombatConfigIDForSpecGroup", i) == act then return i end
		end
	end
	g = G.Call("GetActiveTalentGroup")
	return ok(g) and g or 1
end
function P.NumSpecs()
	local n = G.Call("GetNumTalentGroups")
	return (type(n) == "number" and n >= 2) and 2 or 1
end
-- Name der Spec: der Baum mit den meisten Punkten, dazu seine Nummer
-- Punkte eines Baums direkt aus den Talenten zaehlen (falls GetTalentTabInfo keine Punkte liefert)
local function countPoints(tab, group)
	if not GetNumTalents or not GetTalentInfo then return nil end
	local ok, n = pcall(GetNumTalents, tab, false, false)
	if not ok or type(n) ~= "number" then return nil end
	local sum = 0
	for i = 1, n do
		local r = { pcall(GetTalentInfo, tab, i, false, false, group) }
		-- Name, Icon, Reihe, Spalte, Rang, Max
		if r[1] and type(r[6]) == "number" then sum = sum + r[6] end
	end
	return sum
end
local function tabInfo(tab, group)
	if not GetTalentTabInfo then return nil end
	for _, args in ipairs({ { tab, false, false, group }, { tab } }) do
		local r = { pcall(GetTalentTabInfo, unpack(args)) }
		if r[1] then
			local name, pts
			for i = 2, #r do
				local v = r[i]
				if type(v) == "string" and not name and not G.Secret(v) and not v:find("\\") and v ~= "" then name = v end
				if type(v) == "number" and v >= 0 and v <= 71 and name and not pts then pts = v end
			end
			if name then return name, pts end
		end
	end
	return nil
end
-- Forever: Talente ueber C_Traits, Punkte pro Baum mit der Zuordnung aus Talente.lua
local defTree, defClass
-- moegliche Konfigurationen fuer einen Talentstand, die beste zuerst. Aktiver Stand wie OneForAll ueber GetActiveConfigID
local function configsFor(group)
	local out = {}
	local CS = C_SpecializationInfo
	if CS and CS.GetCombatConfigIDForSpecGroup then
		local ok, id = pcall(CS.GetCombatConfigIDForSpecGroup, group)
		if ok and type(id) == "number" then out[#out + 1] = id end
	end
	if group == P.ActiveSpec() and C_ClassTalents and C_ClassTalents.GetActiveConfigID then
		local ok, id = pcall(C_ClassTalents.GetActiveConfigID)
		if ok and type(id) == "number" and id ~= out[1] then out[#out + 1] = id end
	end
	return out
end
local pointCache = {}
local countConfig
local function traitPoints(group)
	local _, class = UnitClass("player")
	local trees = KeineZeitTalentBaeume and KeineZeitTalentBaeume[class]
	if not trees or not C_Traits or not C_Traits.GetConfigInfo then return nil end
	local c = pointCache[group]
	if c and GetTime() - c.t < 5 then return c.pts end
	if defClass ~= class then
		defTree, defClass = {}, class
		for t, list in ipairs(trees) do
			for _, d in ipairs(list) do defTree[d] = t end
		end
	end
	local pts
	for _, cfg in ipairs(configsFor(group)) do
		pts = countConfig(cfg)
		if pts and pts[1] + pts[2] + pts[3] > 0 then break end
	end
	if not pts then return nil end
	pointCache[group] = { t = GetTime(), pts = pts }
	return pts
end
countConfig = function(cfg)
	local ok, info = pcall(C_Traits.GetConfigInfo, cfg)
	if not ok or type(info) ~= "table" or type(info.treeIDs) ~= "table" then return nil end
	local pts = { 0, 0, 0 }
	for _, treeID in ipairs(info.treeIDs) do
		local okN, nodes = pcall(C_Traits.GetTreeNodes, treeID)
		for _, nodeID in ipairs(okN and type(nodes) == "table" and nodes or {}) do
			local okI, node = pcall(C_Traits.GetNodeInfo, cfg, nodeID)
			local rank = okI and type(node) == "table" and (node.currentRank or node.ranksPurchased) or 0
			if type(rank) == "number" and rank > 0 and node.activeEntry then
				local okE, entry = pcall(C_Traits.GetEntryInfo, cfg, node.activeEntry.entryID)
				local t = okE and type(entry) == "table" and defTree[entry.definitionID]
				if t then pts[t] = pts[t] + rank end
			end
		end
	end
	return pts
end
-- Knopftext einer Spec: "1: Tierherrschaft", die gerade aktive mit gruenem Punkt davor.
-- Zweiter Wert: der volle Text fuer den Tooltip
function P.SpecLabel(i)
	local name = P.SpecName(i) or L.CP_SET:format(i)
	local active = i == P.ActiveSpec()
	local short = (active and "|cff40ff40•|r " or "") .. L.CP_SPEC_SHORT:format(i, name)
	local full = L.CP_SPEC:format(i, name) .. (active and (", " .. L.CP_ACTIVE_NOW) or "")
	return short, full
end
function P.SpecName(group)
	local _, class = UnitClass("player")
	local pts = traitPoints(group)
	if pts then
		local bestTab, bestN = nil, 0
		for t = 1, 3 do
			if pts[t] > bestN then bestTab, bestN = t, pts[t] end
		end
		if not bestTab then return nil end
		local names = KeineZeitTalentNamen and KeineZeitTalentNamen[G.Lang and G.Lang() == "de" and "de" or "en"]
		local n = names and names[class] and names[class][bestTab]
		return n or ("Baum " .. bestTab), bestTab
	end
	-- alte Clients: GetTalentTabInfo
	local best, bestN, bestTab = nil, 0, nil
	for tab = 1, 3 do
		local name, pts = tabInfo(tab, group)
		-- nur bei der aktiven Spec den Talenten trauen, die andere kennt das Spiel evtl nur ueber TabInfo
		if (not pts or pts == 0) and group == P.ActiveSpec() then pts = countPoints(tab, group) or pts end
		if (pts or 0) > bestN then best, bestN, bestTab = name, pts, tab end
	end
	if bestTab then return best or ("Baum " .. bestTab), bestTab end
	return nil
end

-- Was fuer die Spec eines Sets zaehlt (aus WowSims): Werte und Vorgabe. nil = keine Talente, dann zaehlt alles
local specCache = {}
function P.ClearSpec() wipe(pointCache) end
function P.SpecInfo(group)
	local _, tab = P.SpecName(group)
	local _, class = UnitClass("player")
	if not tab or not class or not D.specs or not D.specs[class] then return nil end
	local key = class .. tab
	if specCache[key] then return specCache[key] end
	local info = { st = {}, ps = {}, picks = {}, names = {} }
	for _, s in ipairs(D.specs[class]) do
		local fits = false
		for _, t in ipairs(s.trees or {}) do
			if t == tab then fits = true end
		end
		if fits then
			for _, v in ipairs(s.st or {}) do info.st[v] = true end
			for _, v in ipairs(s.ps or {}) do info.ps[v] = true end
			for _, v in ipairs(s.picks or {}) do info.picks[v] = true end
			info.names[#info.names + 1] = s.name
		end
	end
	if #info.names == 0 then return nil end
	specCache[key] = info
	return info
end
-- bringt das Item der Spec was? Ohne Werte (Wetzsteine, Sprengstoff) immer ja
function P.Relevant(id, spec)
	if not spec then return true end
	local it = D.items[id]
	if not it then return true end
	-- Flaeschchen sind alle gut, die zeigen wir immer
	if it.t == "flask" then return true end
	if it.st then
		for _, v in ipairs(it.st) do
			if spec.st[v] then return true end
		end
		return false
	end
	if it.ps then
		for _, v in ipairs(it.ps) do
			if spec.ps[v] then return true end
		end
		return false
	end
	return true
end
function P.Star(id, spec)
	return spec and spec.picks[id] or false
end
-- eigene Favoriten (pro Char): stehen ganz oben
function P.IsFav(id)
	local cp = cdb()
	return cp and cp.fav[id] and true or false
end
function P.ToggleFav(id)
	local cp = cdb()
	if not cp then return end
	cp.fav[id] = (not cp.fav[id]) or nil
	G.Changed()
end
-- Anzeigename einer Gruppe in der Sprache des Spiels
function P.GroupLabel(g)
	local name = D.gruppen[g] or g
	local k = "CPG_" .. name:gsub("%W", "")
	local v = L[k]
	return (v ~= k and v) or name
end
local function lvlOk(it)
	return (it.lvl or 0) <= (UnitLevel("player") or 60)
end
-- Felder einer Reihe: pro Stapelgruppe eins, dazu freie Felder fuer Items ohne Gruppe.
-- Gruppen, die der Spec nichts bringen, nur mit "alle zeigen" oder wenn schon was drin ist
function P.Fields(set, row, spec, showAll)
	local out = {}
	local picked = {}
	for _, id in ipairs(set.rows[row] or {}) do
		local it = D.items[id]
		if it and it.g then picked[it.g] = id end
	end
	for _, g in ipairs(groupList[row] or {}) do
		local any, rel, star = false, false, false
		local best, bestKey
		for _, id in ipairs(groupItems[g] or {}) do
			local it = D.items[id]
			if lvlOk(it) then
				any = true
				local r1, s1 = P.Relevant(id, spec), P.Star(id, spec)
				if r1 then rel = true end
				if s1 then star = true end
				-- Platzhalter: Vorgabe, sonst was passt, sonst hoechste Stufe
				local k = (P.IsFav(id) and 4000 or 0) + (s1 and 2000 or 0) + (r1 and 1000 or 0) + (it.lvl or 0)
				if not bestKey or k > bestKey or (k == bestKey and id > best) then best, bestKey = id, k end
			end
		end
		if any and (showAll or rel or picked[g]) then
			out[#out + 1] = { g = g, id = picked[g], star = star, label = P.GroupLabel(g), hint = best }
		end
	end
	table.sort(out, function(a, b)
		if a.star ~= b.star then return a.star end
		return a.label < b.label
	end)
	return out
end
-- Items ohne Gruppe in einer Reihe, mit ihrer Stelle in der Liste
function P.Free(set, row)
	local out = {}
	for i, id in ipairs(set.rows[row] or {}) do
		local it = D.items[id]
		local it = D.items[id]
		if not (it and it.g) or ROW[row].weapon or ROW[row].own then out[#out + 1] = { id = id, idx = i } end
	end
	return out
end
-- gibt es fuer die Reihe ueberhaupt Items ohne Gruppe?
local freeCache = {}
function P.HasFree(row)
	local r = ROW[row]
	if r.weapon or r.own then return true end
	if freeCache[row] == nil then
		freeCache[row] = false
		for _, it in pairs(D.items) do
			if not it.g and r.types[it.t] then freeCache[row] = true end
		end
	end
	return freeCache[row]
end
-- Set, das die Box zeigt
function P.UseSet()
	local cp = cdb()
	if not cp then return nil, 1 end
	local i = cp.auto and P.ActiveSpec() or cp.use
	return cp.sets[i], i
end
function P.Picks(set)
	local out = {}
	for _, r in ipairs(P.ROWS) do
		for _, id in ipairs(set and set.rows[r.key] or {}) do
			local alts = set.alts and set.alts[id]
			out[#out + 1] = { id = id, row = r.key, alts = (alts and #alts > 0) and alts or nil }
		end
	end
	return out
end
-- Oder Feld: zu einem gewaehlten Item gleichwertige Alternativen. Aktiv ist das Feld, wenn eins davon wirkt
function P.Alts(set, id)
	return set and set.alts and set.alts[id] or nil
end
function P.ToggleAlt(set, id, alt)
	if not set or id == alt then return end
	set.alts = set.alts or {}
	local list = set.alts[id] or {}
	for i, v in ipairs(list) do
		if v == alt then
			table.remove(list, i)
			if #list == 0 then set.alts[id] = nil end
			G.Changed()
			return false
		end
	end
	list[#list + 1] = alt
	set.alts[id] = list
	G.Changed()
	return true
end
-- Restzeit eines Feldes mit Alternativen: das, was am laengsten laeuft. Dazu welches Item
-- eigene Items: auf welche Hand (16, 17) oder nil = einfach benutzen
function P.HandOf(id, row)
	if row ~= "own" then return nil end
	local cp = cdb()
	return cp and cp.hand and cp.hand[id] or nil
end
function P.SetHand(id, hand)
	local cp = cdb()
	if not cp then return end
	cp.hand[id] = hand
	G.Changed()
end
function P.RemainingAny(set, id, row)
	local best, which = P.Remaining(id, row), id
	for _, a in ipairs(P.Alts(set, id) or {}) do
		local r = P.Remaining(a, row)
		if r and (not best or (best > 0 and (r == 0 or r > best))) then best, which = r, a end
	end
	return best, which
end
-- welches Item die Box zeigt und benutzt: was gerade wirkt, sonst was in den Taschen ist, sonst das erste
function P.UseId(set, id, row)
	local alts = P.Alts(set, id)
	if not alts then return id end
	local rem, which = P.RemainingAny(set, id, row)
	if rem then return which end
	for _, x in ipairs({ id, unpack(alts) }) do
		local n = G.Call("GetItemCount", x)
		if type(n) == "number" and n > 0 then return x end
	end
	return id
end

------------------------------------------------------------
-- Gelernte Regeln: Paare aus Buff Nummern. c = stapelt nicht, s = stapelt doch (Spiel schlaegt WowSims)
------------------------------------------------------------
local function pairKey(a, b)
	if a > b then a, b = b, a end
	return a .. ":" .. b
end
-- Feste Regeln aus dem Spiel, die WowSims nicht kennt (stehen ueber WowSims und ueber dem Gelernten).
-- Elixier der Phalanx: gibt Leben und Ruestung, stapelt mit keinem Elixier oder Trank fuer Ruestung oder Leben
local fixed
local function fixedPairs()
	if fixed then return fixed end
	fixed = {}
	local ph = D.items[250329]
	if not (ph and ph.b) then return fixed end
	local set = {}
	for _, it in pairs(D.items) do
		if it.b and it.b ~= ph.b and (it.t == "elixir" or it.t == "potion") then
			for _, f in ipairs(it.fx or {}) do
				if f[1] == "A_MOD_ARMOR_NO_MODS" or f[1] == "A_MOD_INCREASE_HEALTH" then set[it.b] = true end
			end
		end
	end
	fixed[ph.b] = set
	return fixed
end
local function isFixed(b1, b2)
	local f = fixedPairs()
	return (f[b1] and f[b1][b2]) or (f[b2] and f[b2][b1]) or false
end
P.IsFixed = isFixed
function P.Learned(b1, b2)
	if b1 and b2 and isFixed(b1, b2) then return "c" end
	local a = adb()
	if not a or not b1 or not b2 then return nil end
	local e = a.pairs[pairKey(b1, b2)]
	return e and e.k or nil
end
local shareLater
local function setPair(b1, b2, kind, src)
	local a = adb()
	if not a or not b1 or not b2 or b1 == b2 or isFixed(b1, b2) then return end
	local key = pairKey(b1, b2)
	local e = a.pairs[key]
	-- eigene Beobachtung schlaegt die der Gilde, sonst gewinnt die neuere
	if e and e.src == "me" and src ~= "me" then return end
	if e and e.k == kind and e.src == src then return end
	a.pairs[key] = { k = kind, src = src, t = G.Now() }
	if src == "me" and shareLater then shareLater() end
	G.Changed()
end
P.SetPair = setPair

------------------------------------------------------------
-- Regeln pruefen
------------------------------------------------------------
-- Name eines Wertes, zb Willenskraft
local function statName(aura, misc)
	if aura == "A_MOD_STAT" then
		if misc == -1 then return L.CP_ALLSTATS or "Alle Werte" end
		return _G["SPELL_STAT" .. (misc + 1) .. "_NAME"] or ("Wert " .. misc)
	end
	if aura == "A_MOD_CRIT_PCT" then return CRIT_ABBR or "Krit" end
	if aura == "A_MOD_ATTACK_POWER" then return L.CP_STAT_AP end
	if aura == "A_MOD_RANGED_ATTACK_POWER" then return L.CP_STAT_RAP end
	return aura:gsub("^A_MOD_", ""):lower()
end
P.StatName = statName
-- Werte, die bei Elixieren und Rollen nur einmal zaehlen (der staerkste)
-- Forever (Wowhead): Elixiere und Juju zaehlen pro Wert nur einmal, das staerkste. Alkohol, Essen, Flaeschchen stapeln
local BID_AURA = { A_MOD_STAT = true, A_MOD_ATTACK_POWER = true, A_MOD_RANGED_ATTACK_POWER = true }
local function bids(it)
	if not it or not it.fx then return {} end
	local juju = it.t == "other" and type(it.n) == "string" and it.n:find("^Juju") ~= nil
	if not (it.t == "elixir" or it.t == "scroll" or juju) then return {} end
	local out = {}
	for _, f in ipairs(it.fx) do
		-- Krit laeuft ueber die Gruppe, Lebenspunkte und Regeneration stapeln nicht mit Raidbuffs
		if BID_AURA[f[1]] then out[#out + 1] = { key = f[1] .. ":" .. f[2], aura = f[1], misc = f[2], v = f[3] } end
	end
	return out
end
local function raidName(rb)
	local n = G.Call("GetSpellInfo", rb.spell)
	if type(n) ~= "string" then
		local i = G.Call("C_Spell.GetSpellInfo", rb.spell)
		n = type(i) == "table" and i.name or nil
	end
	return (type(n) == "string" and not G.Secret(n)) and n or rb.name
end

-- Gleichstand bei einem Wert (Regel von WowSims): wer mehr Werte gibt, gewinnt. Bei gleich vielen das, was zuerst steht
local function tieWin(o, oi, it, ii)
	local a, b = o.fx and #o.fx or 0, it.fx and #it.fx or 0
	if a ~= b then return a > b end
	return oi < ii
end

-- Prueft ein Item gegen die anderen im Set (ohne sich selbst).
-- Rueckgabe: "block" oder "warn" oder nil, dazu der Grund als Text
function P.Check(set, id, row)
	local it = P.Item(id)
	local cp = cdb()
	local picks = P.Picks(set)
	local r = ROW[row]
	-- nur eins gleichzeitig (Flaeschchen, Essen): wird beim Waehlen ersetzt, darum kein Sperren
	-- gleiche Gruppe
	for _, p in ipairs(picks) do
		if p.id ~= id then
			local o = P.Item(p.id)
			local learned = (it.b and o.b) and P.Learned(it.b, o.b) or nil
			if learned == "c" then
				return "block", ((it.b and o.b and isFixed(it.b, o.b)) and L.CP_FIXED or L.CP_LEARNED):format(P.Name(p.id))
			end
			if it.g and o.g == it.g and learned ~= "s" then
				return "block", L.CP_GROUP:format(P.Name(p.id), D.gruppen[it.g] or it.g)
			end
		end
	end
	-- Waffe: pro Hand ein Stein oder Oel und ein Gift
	if r and r.weapon then
		for _, p in ipairs(picks) do
			if p.id ~= id and p.row == row and P.Item(p.id).t == it.t then
				return "block", L.CP_ONE:format(P.Name(p.id))
			end
		end
	end
	-- Werte, die schon Staerkeres abdeckt
	local my = bids(it)
	if #my == 0 then
		local guess = P.Guess(it.b, set)
		if guess then return "warn", L.CP_LEARN_GUESS:format(guess) end
		return nil
	end
	-- Stelle im Set (noch nicht gewaehlt: kommt hinten dran)
	local myIdx = #picks + 1
	for i, p in ipairs(picks) do
		if p.id == id then myIdx = i break end
	end
	local over, reasons = 0, {}
	for _, b in ipairs(my) do
		local by
		for _, rb in ipairs(D.raidbuffs or {}) do
			if not (cp and cp.raidOff[rb.key]) then
				for _, f in ipairs(rb.fx or {}) do
					if f[1] .. ":" .. f[2] == b.key and f[3] >= b.v then by = raidName(rb) end
				end
			end
		end
		if not by then
			for i, p in ipairs(picks) do
				if p.id ~= id then
					local o = P.Item(p.id)
					for _, ob in ipairs(bids(o)) do
						-- gleich viel: wie bei WowSims verliert das mit weniger Werten, bei gleich vielen das spaetere
						if ob.key == b.key and (ob.v > b.v or (ob.v == b.v and tieWin(o, i, it, myIdx))) then by = P.Name(p.id) end
					end
				end
			end
		end
		if by then
			over = over + 1
			reasons[#reasons + 1] = L.CP_OVER:format(statName(b.aura, b.misc), by)
		end
	end
	local hasOther = it.fx and #it.fx > #my
	if over > 0 and over == #my and not hasOther then return "warn", L.CP_USELESS .. "\n" .. table.concat(reasons, "\n") end
	if over > 0 then return "warn", table.concat(reasons, "\n") end
	return nil
end

-- noch unsichere Vermutung aus "staerkerer Zauber aktiv": Namen der Kandidaten, die auch im Set sind
function P.Guess(b, set)
	local a = adb()
	if not a or not b or not a.cand[b] then return nil end
	local names = {}
	for _, p in ipairs(P.Picks(set)) do
		local o = P.Item(p.id)
		if o.b and a.cand[b][o.b] then names[#names + 1] = P.Name(p.id) end
	end
	return #names > 0 and table.concat(names, ", ") or nil
end

------------------------------------------------------------
-- Auswahl fuer eine Reihe: was passt (Art, Stufe, Waffe)
------------------------------------------------------------
local function weaponSub(slot)
	local id = G.Call("GetInventoryItemID", "player", slot)
	if type(id) ~= "number" then return nil end
	local _, _, _, _, _, classID, subID = G.Call("C_Item.GetItemInfoInstant", id)
	if type(classID) ~= "number" then _, _, _, _, _, classID, subID = G.Call("GetItemInfoInstant", id) end
	if classID ~= 2 then return nil end
	return subID
end
P.WeaponSub = weaponSub
function P.Candidates(row, g, spec)
	local r = ROW[row]
	local out = {}
	if not r or r.own then return out end
	if g then
		for _, id in ipairs(groupItems[g] or {}) do
			if lvlOk(D.items[id]) then out[#out + 1] = id end
		end
	end
	local lvl = UnitLevel("player") or 60
	-- ohne passende Waffe in der Hand: alle zeigen (die Waffe kann ja spaeter kommen)
	local sub
	if r.weapon then sub = weaponSub(r.weapon) end
	local _, class = UnitClass("player")
	for id, it in pairs(g and {} or D.items) do
		if r.types[it.t] and (it.lvl or 0) <= lvl and (not it.g or r.weapon) then
			local ok = true
			if r.weapon then
				if sub and it.wm and it.wm > 0 and band(it.wm, 2 ^ sub) == 0 then ok = false end
				-- Gifte nur fuer Schurken
				if it.t == "weaponimbue" and class ~= "ROGUE" then ok = false end
			end
			if ok then out[#out + 1] = id end
		end
	end
	-- Vorgabe von WowSims zuerst, dann was der Spec was bringt, dann nach Stufe
	local key = {}
	for _, id in ipairs(out) do
		key[id] = { P.IsFav(id) and 0 or 1, P.Star(id, spec) and 0 or 1, P.Relevant(id, spec) and 0 or 1, -(D.items[id].lvl or 0), P.Name(id) }
	end
	-- eigene Favoriten zuerst, dann Vorgabe von WowSims, dann was passt, dann nach Stufe
	table.sort(out, function(a, b)
		local x, y = key[a], key[b]
		for i = 1, 4 do
			if x[i] ~= y[i] then return x[i] < y[i] end
		end
		return x[5] < y[5]
	end)
	return out
end

-- Item in eine Reihe setzen. Bei "nur eins" wird ersetzt
function P.Pick(set, row, id, slot)
	local r = ROW[row]
	local list = set.rows[row]
	for _, v in ipairs(list) do
		if v == id then return end
	end
	local it = D.items[id]
	if it and it.g and not r.weapon then
		-- Feld der Gruppe: was vorher drin war, fliegt raus
		for i = #list, 1, -1 do
			local o = D.items[list[i]]
			if o and o.g == it.g then table.remove(list, i) end
		end
		list[#list + 1] = id
		G.Changed()
		return
	end
	local free = P.Free(set, row)
	if r.single and free[1] then
		list[free[1].idx] = id
	elseif slot and list[slot] then
		list[slot] = id
	elseif #free < r.max then
		list[#list + 1] = id
	end
	G.Changed()
end
function P.Unpick(set, row, idx)
	local id = table.remove(set.rows[row], idx)
	if id and set.alts then set.alts[id] = nil end
	G.Changed()
end

------------------------------------------------------------
-- Austausch mit WowSims: JSON wie bei WowSims Export/Import (nur der Teil mit den Verbrauchsguetern)
------------------------------------------------------------
-- Felder von WowSims, ein Item pro Feld
local WS_ONE = { "flaskId", "foodId", "mhImbueId", "ohImbueId", "mhWeaponImbueId", "ohWeaponImbueId",
	"explosiveId", "conjuredId", "offensivePotId", "defensivePotId", "resourcePotId" }
local WS_LIST = { "elixirIds", "extraIds" }
local POT_FIELD = { [3] = "offensivePotId", [2] = "defensivePotId", [1] = "resourcePotId" }
local function potField(it, c)
	-- Angriff zuerst, dann Verteidigung, dann Ressource, je nachdem was der Trank kann und was noch frei ist
	local has = {}
	for _, x in ipairs(it.pc or {}) do has[x] = true end
	for _, k in ipairs({ 3, 2, 1 }) do
		if has[k] and not c[POT_FIELD[k]] then return POT_FIELD[k] end
	end
	if not it.pc and not c.offensivePotId then return "offensivePotId" end
	return nil
end
function P.ExportWS(set)
	local c = { elixirIds = {}, extraIds = {} }
	local seen = {}
	local function list(k, id)
		if seen[id] then return end
		seen[id] = true
		table.insert(c[k], id)
	end
	local function one(k, id)
		if seen[id] then return end
		if c[k] then return false end
		seen[id] = true
		c[k] = id
		return true
	end
	for _, p in ipairs(P.Picks(set)) do
		local id, it = p.id, D.items[p.id]
		if it then
			if p.row == "mh" or p.row == "oh" then
				local k = p.row .. (it.t == "weaponimbue" and "WeaponImbueId" or "ImbueId")
				one(k, id)
			elseif it.t == "flask" then
				if one("flaskId", id) == false then list("extraIds", id) end
			elseif it.t == "food" and p.row == "food" then
				if one("foodId", id) == false then list("extraIds", id) end
			elseif it.t == "elixir" then
				list("elixirIds", id)
			elseif it.t == "potion" then
				local k = potField(it, c)
				if k then one(k, id) end
			elseif it.t == "explosive" then
				if one("explosiveId", id) == false then list("extraIds", id) end
			elseif it.t == "conjured" then
				if one("conjuredId", id) == false then list("extraIds", id) end
			else
				list("extraIds", id)
			end
		end
	end
	local parts = {}
	for _, k in ipairs(WS_ONE) do
		if c[k] then parts[#parts + 1] = ('      "%s": %d'):format(k, c[k]) end
	end
	for _, k in ipairs(WS_LIST) do
		if #c[k] > 0 then
			local ids = {}
			for i, v in ipairs(c[k]) do ids[i] = tostring(v) end
			parts[#parts + 1] = ('      "%s": [%s]'):format(k, table.concat(ids, ", "))
		end
	end
	return '{\n  "player": {\n    "consumables": {\n' .. table.concat(parts, ",\n") .. '\n    }\n  }\n}', #parts
end

-- WowSims schreibt die Felder in camelCase, aeltere Staende auch mit Unterstrich
local function snake(k)
	return (k:gsub("(%u)", function(x) return "_" .. x:lower() end))
end
local function wsBlock(text)
	-- nur der Teil "consumables": { ... }, sonst alles (wenn nur der Teil eingefuegt wurde)
	local _, e = text:find('"consumables"%s*:%s*{')
	if e then
		local close = text:find("}", e, true)
		return text:sub(e, close or #text)
	end
	return text
end
local function wsNum(block, k)
	local v = block:match('"' .. k .. '"%s*:%s*(%d+)')
	if not v and k ~= snake(k) then v = block:match('"' .. snake(k) .. '"%s*:%s*(%d+)') end
	v = tonumber(v)
	return (v and v > 0) and v or nil
end
local function wsList(block, k)
	local s = block:match('"' .. k .. '"%s*:%s*(%b[])')
	if not s and k ~= snake(k) then s = block:match('"' .. snake(k) .. '"%s*:%s*(%b[])') end
	local out = {}
	for n in (s or ""):gmatch("%d+") do out[#out + 1] = tonumber(n) end
	return out
end
-- Uebernimmt die Verbrauchsgueter aus einem WowSims Export in das Set. Die Reihen mit WowSims Feldern
-- werden ersetzt. Bei Eigene bleibt nur, was WowSims nicht kennt; Traenke, Sprengstoff und Beschworenes kommen dort rein.
-- Rueckgabe: Anzahl uebernommen, Anzahl nicht uebernommen (unbekannt oder kein Platz; nil, wenn nichts Lesbares drin war)
function P.ImportWS(set, text)
	if type(text) ~= "string" then return nil end
	local block = wsBlock(text)
	local found, seen = {}, {}
	for _, k in ipairs(WS_ONE) do
		local v = wsNum(block, k)
		if v and not seen[v] then
			seen[v] = true
			found[#found + 1] = { k = k, id = v }
		end
	end
	for _, k in ipairs(WS_LIST) do
		for _, v in ipairs(wsList(block, k)) do
			if not seen[v] then
				seen[v] = true
				found[#found + 1] = { k = k, id = v }
			end
		end
	end
	if #found == 0 then return nil end
	set.alts = nil
	for _, r in ipairs(P.ROWS) do
		local list = set.rows[r.key]
		-- bei Eigene bleibt, was WowSims nicht kennt (selbst reingezogen)
		for i = #list, 1, -1 do
			if not r.own or D.items[list[i]] then table.remove(list, i) end
		end
	end
	local ok, unknown = 0, 0
	for _, f in ipairs(found) do
		local it = D.items[f.id]
		if not it then
			unknown = unknown + 1
		else
			local row
			if f.k == "mhImbueId" or f.k == "mhWeaponImbueId" then row = "mh"
			elseif f.k == "ohImbueId" or f.k == "ohWeaponImbueId" then row = "oh"
			else row = P.RowOf(f.id) or "own" end
			P.Pick(set, row, f.id)
			local inside = false
			for _, v in ipairs(set.rows[row]) do
				if v == f.id then inside = true end
			end
			if inside then ok = ok + 1 else unknown = unknown + 1 end
		end
	end
	G.Changed()
	return ok, unknown
end

------------------------------------------------------------
-- Was gerade aktiv ist: Buffs des Spielers und Waffenverzauberungen
------------------------------------------------------------
local active = {}       -- Buff Nummer -> Ablaufzeit (GetTime)
local activeName = {}   -- Name -> Ablaufzeit (fuer Satt beim Essen)
P.ActiveBuffs = active
local wellFedLearn
local function scanAuras()
	wipe(active)
	wipe(activeName)
	local modern = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	for i = 1, 40 do
		local name, sid, exp
		if modern then
			local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
			if not ok or type(a) ~= "table" then break end
			name, sid, exp = a.name, a.spellId, a.expirationTime
		elseif UnitBuff then
			-- Name, Icon, Stapel, Art, Dauer, Ablauf, Quelle, ..., Zauber Nummer an zehnter Stelle
			local r = { UnitBuff("player", i) }
			if not r[1] then break end
			name, exp, sid = r[1], r[6], r[10]
		else
			break
		end
		if type(sid) == "number" and not G.Secret(sid) then active[sid] = (type(exp) == "number" and not G.Secret(exp)) and exp or 0 end
		if type(name) == "string" and not G.Secret(name) then activeName[name] = (type(exp) == "number" and not G.Secret(exp)) and exp or 0 end
	end
	if wellFedLearn then wellFedLearn() end
end
P.ScanAuras = scanAuras
local wellFed
-- Name von Satt in der Sprache des Spiels. Forever kennt GetSpellInfo nicht immer, darum mit Ersatz
local function wellFedName()
	if wellFed then return wellFed end
	local n = G.Call("GetSpellInfo", 19705)
	if type(n) ~= "string" then
		local i = G.Call("C_Spell.GetSpellInfo", 19705)
		n = type(i) == "table" and i.name or nil
	end
	if type(n) ~= "string" then n = G.Call("C_Spell.GetSpellName", 19705) end
	if type(n) ~= "string" or G.Secret(n) then return GetLocale() == "deDE" and "Satt" or "Well Fed" end
	wellFed = n
	return n
end
-- Eigenes Essen: ob es Satt gibt, lernt das Addon beim Essen. Kommt Satt frisch dazu, waehrend man es isst
-- oder kurz nachdem man es in der Box angeklickt hat, gilt ab dann Satt fuer dieses Item
local lastUse = {}
function P.NoteUse(id) if id then lastUse[id] = GetTime() end end
local function wellFedOf(id)
	local a = adb()
	return a and a.wellFed and a.wellFed[id] or false
end
local function scanOwnFood()
	local exp = activeName[wellFedName()]
	-- nur frisches Satt (laeuft noch fast 15 Minuten), sonst stammt es von etwas anderem
	if not exp or (exp > 0 and exp - GetTime() < 14 * 60) then return end
	local a, cp = adb(), cdb()
	if not a or not cp then return end
	a.wellFed = a.wellFed or {}
	local now = GetTime()
	for _, set in ipairs(cp.sets or {}) do
		for _, id in ipairs(set.rows and set.rows.own or {}) do
			local it = P.Item(id)
			local eating = it.b and active[it.b]
			local clicked = lastUse[id] and now - lastUse[id] < 40
			if (eating or clicked) and not a.wellFed[id] then
				a.wellFed[id] = true
				G.Changed()
			end
		end
	end
end
wellFedLearn = function() pcall(scanOwnFood) end
-- Restzeit in Sekunden, 0 = ohne Ablauf aktiv, nil = nicht aktiv
local weaponInfo, weaponAt = {}, nil
function P.Remaining(id, row)
	local it = P.Item(id)
	local now = GetTime()
	local r = ROW[row]
	local hand = P.HandOf(id, row)
	if hand then r = { weapon = hand } end
	if r and r.weapon then
		-- einmal pro Bild lesen (Haupt und Nebenhand fragen meist im selben Moment)
		if weaponAt ~= now then
			weaponInfo = { G.Call("GetWeaponEnchantInfo") }
			weaponAt = now
		end
		local w = weaponInfo
		local has, ms, ench
		if r.weapon == 16 then has, ms, ench = w[1], w[2], w[4] else has, ms, ench = w[5], w[6], w[8] end
		if not has then return nil end
		-- welche Verzauberung drauf ist, kennt das Spiel als Nummer. Passt sie nicht, ist etwas anderes drauf
		if type(ench) == "number" and it.e and ench ~= it.e then return nil end
		return (type(ms) == "number" and ms / 1000) or 0
	end
	local exp = it.b and active[it.b]
	if not exp and (it.t == "food" or (it.t == "own" and wellFedOf(id))) then
		exp = activeName[wellFedName()]
	end
	if not exp then return nil end
	if exp == 0 then return 0 end
	return math.max(0, exp - now)
end

------------------------------------------------------------
-- Lernen im Spiel
-- Fall 1: Ich trinke B und im selben Moment verschwindet A (lief noch): A und B stapeln nicht, sicher
-- Fall 2: "Ein staerkerer Zauber ist bereits aktiv": Kandidaten sind die aktiven Buffs. Bleibt nach den Regeln
--         genau einer, ist es sicher. Sonst Kandidaten merken und beim naechsten Mal schneiden
-- Dazu: sind zwei Buffs gleichzeitig aktiv, die laut Regeln nicht stapeln, stapeln sie doch
------------------------------------------------------------
local byBuff = {}
for id, it in pairs(D.items) do
	if it.b then byBuff[it.b] = id end
end
local raidSpell = {}
for _, rb in ipairs(D.raidbuffs or {}) do raidSpell[rb.spell] = rb end
local function isConsumableBuff(b) return byBuff[b] ~= nil or raidSpell[b] ~= nil end

local before, pending = {}, nil
local auraQueued = false
local auraNow
local function snapshot()
	wipe(before)
	for b, e in pairs(active) do
		if isConsumableBuff(b) then before[b] = e end
	end
end
local function afterAuras()
	local now = GetTime()
	-- Fall 1
	if pending and now - pending.t < 2 and active[pending.b] then
		for b, e in pairs(before) do
			if b ~= pending.b and not active[b] and (e == 0 or e > now + 10) then setPair(pending.b, b, "c", "me") end
		end
		pending = nil
	end
	-- gleichzeitig aktiv, obwohl die Regeln dagegen sind: stapelt doch
	local list = {}
	for b in pairs(active) do
		if byBuff[b] then list[#list + 1] = b end
	end
	for i = 1, #list do
		for j = i + 1, #list do
			local a, b = D.items[byBuff[list[i]]], D.items[byBuff[list[j]]]
			local learned = P.Learned(list[i], list[j])
			if (a.g and a.g == b.g and learned ~= "s") or learned == "c" then setPair(list[i], list[j], "s", "me") end
		end
	end
	snapshot()
end
auraNow = function()
	auraQueued = false
	scanAuras()
	afterAuras()
	if P.OnAuras then P.OnAuras() end
end
-- Vorhersage nach den Regeln: welcher der aktiven Buffs kann B verdraengt haben
local function predicts(b, other)
	local it, o = D.items[byBuff[b]], D.items[byBuff[other]]
	if P.Learned(b, other) == "c" then return true end
	if it and o and it.g and it.g == o.g then return true end
	local rb = raidSpell[other]
	for _, x in ipairs(bids(it)) do
		if rb then
			for _, f in ipairs(rb.fx or {}) do
				if f[1] .. ":" .. f[2] == x.key and f[3] >= x.v then return true end
			end
		elseif o then
			for _, y in ipairs(bids(o)) do
				if y.key == x.key and y.v >= x.v then return true end
			end
		end
	end
	return false
end
local function bounced(b)
	-- gebuendelte Auren erst auswerten, damit die Liste der aktiven Buffs stimmt
	if auraQueued then auraNow() end
	if not b or not byBuff[b] then return end
	local a = adb()
	if not a then return end
	local cands = {}
	for x in pairs(active) do
		if x ~= b and isConsumableBuff(x) then cands[x] = true end
	end
	local pred = {}
	for x in pairs(cands) do
		if predicts(b, x) then pred[x] = true end
	end
	local set = next(pred) and pred or cands
	-- mit dem schneiden, was beim letzten Mal in Frage kam
	if a.cand[b] then
		local cut = {}
		for x in pairs(set) do
			if a.cand[b][x] then cut[x] = true end
		end
		if next(cut) then set = cut end
	end
	local n, only = 0, nil
	for x in pairs(set) do
		n, only = n + 1, x
	end
	if n == 1 then
		setPair(b, only, "c", "me")
		a.cand[b] = nil
	elseif n > 1 then
		a.cand[b] = set
		G.Changed()
	end
end

local lastFail, lastBounce = nil, -10
local lev = CreateFrame("Frame")
lev:SetScript("OnEvent", function(_, event, a1, a2, a3)
	if event == "UNIT_AURA" then
		if a1 ~= "player" then return end
		-- direkt nach dem Trinken sofort auswerten (Lernen), sonst gebuendelt hoechstens 5x pro Sekunde
		if pending then
			auraNow()
		elseif not auraQueued then
			auraQueued = true
			C_Timer.After(0.2, auraNow)
		end
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if a1 ~= "player" or type(a3) ~= "number" or G.Secret(a3) then return end
		if byBuff[a3] then pending = { b = a3, t = GetTime() } end
	elseif event == "UNIT_SPELLCAST_FAILED" then
		if a1 ~= "player" or type(a3) ~= "number" or G.Secret(a3) then return end
		lastFail = { b = a3, t = GetTime() }
		if GetTime() - lastBounce < 1 then
			bounced(a3)
			lastFail = nil
		end
	elseif event == "UI_ERROR_MESSAGE" then
		-- a2 ist der Text: "Ein staerkerer Zauber ist bereits aktiv"
		local msg = a2
		if type(msg) ~= "string" or G.Secret(msg) then return end
		local bounceText = SPELL_FAILED_AURA_BOUNCED or "A more powerful spell is already active"
		if msg ~= bounceText then return end
		lastBounce = GetTime()
		if lastFail and GetTime() - lastFail.t < 1 then
			bounced(lastFail.b)
			lastFail = nil
		end
	elseif event == "UNIT_INVENTORY_CHANGED" or event == "PLAYER_EQUIPMENT_CHANGED" then
		weaponAt = nil
		if P.OnAuras then P.OnAuras() end
	elseif event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
		if event == "ACTIVE_TALENT_GROUP_CHANGED" then
			P.curGroup = (type(a1) == "number" and a1 >= 1 and a1 <= 2) and a1 or nil
			if P.OnSwitch then P.OnSwitch() end
		end
		-- kommt beim Einloggen mehrfach: Punkte neu zaehlen und einmal neu zeichnen, kurz danach nochmals
		if P.ClearSpec then P.ClearSpec() end
		G.Changed()
		C_Timer.After(1.5, function()
			if P.ClearSpec then P.ClearSpec() end
			G.Changed()
		end)
		if P.OnAuras then P.OnAuras() end
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		-- Namen nachladen: nur neu zeichnen, wenn die Seite gerade offen ist (der zentrale Weg kommt unten dazu)
		if P.namesPending or not (T.Page and T.Page:IsVisible()) then return end
		P.namesPending = true
		C_Timer.After(0.5, function()
			P.namesPending = false
			G.Changed()
		end)
	end
end)

-- nachgeladene Item Namen (zentral angefordert): offene Tools Seite neu zeichnen
if G.OnItemNames then G.OnItemNames(function() if T.Page and T.Page:IsVisible() then G.Changed() end end) end

------------------------------------------------------------
-- Gelernte Regeln mit der Gilde teilen (nur Buff Nummern, keine Spielerdaten)
------------------------------------------------------------
local comm
local function sharePayload()
	local a = adb()
	local out = {}
	for key, e in pairs(a.pairs) do
		local x, y = key:match("^(%d+):(%d+)$")
		if x and not isFixed(tonumber(x), tonumber(y)) then out[#out + 1] = e.k .. G.to36(tonumber(x)) .. "." .. G.to36(tonumber(y)) end
		if #out >= 300 then break end
	end
	return table.concat(out, ";")
end
-- P4: nur senden, wenn sich etwas geaendert hat, sonst hoechstens alle 4 Stunden (fuer neue Gildies)
local lastShared, lastShareT = nil, -100000
local function share()
	local a = adb()
	if not comm or not a or not a.share or not IsInGuild() or not P.cpOn then return end
	local p = sharePayload()
	if p == "" then return end
	if p == lastShared and GetTime() - lastShareT < 4 * 3600 then return end
	lastShared, lastShareT = p, GetTime()
	comm.Send("R", p)
end
local shareQueued = false
shareLater = function()
	if shareQueued then return end
	shareQueued = true
	C_Timer.After(30, function()
		shareQueued = false
		share()
	end)
end
local function onComm(kind, payload)
	if kind ~= "R" then return end
	local a = adb()
	if not a or not a.share then return end
	for part in payload:gmatch("[^;]+") do
		local k, x, y = part:match("^([cs])(%w+)%.(%w+)$")
		if k then
			x, y = G.from36(x), G.from36(y)
			-- nur Buffs, die wir kennen: keine erfundenen Nummern speichern
			if isConsumableBuff(x) and isConsumableBuff(y) then setPair(x, y, k, "guild") end
		end
	end
end

------------------------------------------------------------
-- Ein und aus
------------------------------------------------------------
local running = false
function P.Enable(on)
	P.cpOn = on and true or false
	if on and not running then
		running = true
		-- Einheiten Ereignisse nur fuer den eigenen Char: im Raid kommt UNIT_AURA sonst fuer alle 40 dauernd
		for _, e in ipairs({ "UNIT_AURA", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_INVENTORY_CHANGED" }) do
			if lev.RegisterUnitEvent then
				pcall(lev.RegisterUnitEvent, lev, e, "player")
			else
				pcall(lev.RegisterEvent, lev, e)
			end
		end
		for _, e in ipairs({ "UI_ERROR_MESSAGE", "PLAYER_EQUIPMENT_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE",
			"GET_ITEM_INFO_RECEIVED" }) do
			pcall(lev.RegisterEvent, lev, e)
		end
		comm = comm or G.NewComm("KeineZeitGT", onComm)
		scanAuras()
		snapshot()
		C_Timer.After(60, share)
		-- F1: der Takt wird nur einmal angelegt, beim Ausschalten sendet share nichts mehr
		if not P.shareTicker then P.shareTicker = C_Timer.NewTicker(1800, share) end
	elseif not on and running then
		running = false
		lev:UnregisterAllEvents()
	end
	if P.OnEnable then P.OnEnable(on) end
end

T.Register({
	key = "cp",
	order = 1,
	icon = "Interface\\Icons\\INV_Potion_97",
	name = function() return L.CP_NAME end,
	desc = function() return L.CP_DESC end,
	enable = function(on) P.Enable(on) end,
})
