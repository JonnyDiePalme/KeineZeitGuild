-- Keine Zeit Guild Tools: BiS Gear und BiS Listen. Daten, Austausch mit den Offizieren, Drop Erkennung.
-- Jeder pflegt pro Char eine MS und eine OS Liste. Die Listen gehen nur an Offiziere (Fluestern an die,
-- die online sind). Offiziere gleichen sich im Offizierskanal ab.
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T, L = G.Tools, G.L
local D = KeineZeitBiS_Daten or { ench = {}, src = {}, zones = {} }
-- Schultern: auf Forever gibt es keine Verzauberungen dafuer (Mantel der Daemmerung, Macht der Geissel usw. fehlen)
local NO_ENCH = { [3] = true }
for k in pairs(D.ench) do
	if k:match(":3$") then D.ench[k] = nil end
end
-- Beine: in Classic passen die Arkanums und Zul'Gurub Verzauberungen vom Kopf auch auf die Beine (nicht auf die Schultern).
-- Neuere Daten bringen das selbst mit (extraTypes von WowSims), sonst hier vom Kopf uebernehmen
do
	local hasLegs = false
	for k in pairs(D.ench) do
		if k:match(":9$") then hasLegs = true break end
	end
	if not hasLegs then
		local add = {}
		for k, v in pairs(D.ench) do
			local eff = k:match("^(%d+):1$")
			if eff then add[eff .. ":9"] = v end
		end
		for k, v in pairs(add) do D.ench[k] = v end
	end
end

-- Ruestungssets passen auf Brust, Haende, Beine und Fuesse. Aeltere Daten haben sie nur bei der Brust
do
	local KITS = { 15, 2503, 8481, 8482, 8483, 8484, 8485, 8486, 8487, 8488, 8489, 8490, 8491, 8492, 8719 }
	for _, eff in ipairs(KITS) do
		local v = D.ench[eff .. ":5"]
		if v then
			for _, ty in ipairs({ 7, 9, 10 }) do
				local k = eff .. ":" .. ty
				if not D.ench[k] then D.ench[k] = v end
			end
		end
	end
end

local B = { Data = D, NO_ENCH = NO_ENCH }
T.BiS = B

local PREFIX = "KeineZeitBiS"
local KEEP = 30 * 24 * 3600      -- Verlauf 30 Tage
local NEW = 24 * 3600            -- "neu auf der Liste"
local HIST_MAX = 80              -- so viele Eintraege gehen hoechstens mit

-- Plaetze wie am Charakterfenster: links, rechts, unten. ty = Art bei WowSims (fuer die Verzauberung)
B.LEFT = { 1, 2, 3, 15, 5, 9 }
B.RIGHT = { 10, 6, 7, 8, 11, 12, 13, 14 }
B.BOTTOM = { 16, 17, 18 }
B.ALL = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
local TYPE = { [1] = 1, [2] = 2, [3] = 3, [15] = 4, [5] = 5, [9] = 6, [10] = 7, [6] = 8, [7] = 9, [8] = 10,
	[11] = 11, [12] = 11, [13] = 12, [14] = 12, [16] = 13, [17] = 13, [18] = 14 }
-- Reihenfolge der Items im WowSims Export (EquipmentSpec.items)
local WS_ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
function B.SlotName(id) return L["BIS_SLOT_" .. id] or tostring(id) end

local function now() return G.Now() end
local function secret(v) return G.Secret and G.Secret(v) end
local function me() return G.Short((G.RealMe or G.Me)()) end
local function to36(n) return G.to36(n) end
local function from36(s) return G.from36(s) end

------------------------------------------------------------
-- Speicher
------------------------------------------------------------
local function newList() return { s = {}, e = {}, t = 0 } end
-- eigene Listen (pro Char)
function B.Own()
	local c = KeineZeitGuildToolsCharDB
	if not c then return nil end
	c.bis = c.bis or {}
	local b = c.bis
	b.ms = b.ms or newList()
	b.os = b.os or newList()
	b.hist = b.hist or {}
	b.msSpec = b.msSpec or 1
	if b.hint == nil then b.hint = true end
	b.bank = b.bank or {}
	-- 1.5.0: ein offener Vorschlag aus der Zukunft stammt aus einer Faelschung
	if b.pending and (b.pending.t or 0) > G.Now() + 300 then b.pending = nil end
	-- Plaetze ohne Verzauberung (Schultern): alte Eintraege weg
	for slot in pairs(B.NO_ENCH) do
		b.ms.e[slot] = nil
		b.os.e[slot] = nil
	end
	return b
end
-- alles, was Offiziere speichern (pro Gilde) und die Einstellungen
local function adb()
	local d = KeineZeitGuildToolsDB
	if not d then return nil end
	d.bis = d.bis or {}
	local a = d.bis
	a.g = a.g or {}
	a.rank = a.rank or {}
	if a.popup == nil then a.popup = true end
	-- Rest aus der Berufe Tour (erfundener Char "Brakka Eisenfaust"): einmal wegraeumen
	if not a.demoFix then
		a.demoFix = true
		local mine = G.Short((G.RealMe or G.Me)())
		for _, list in pairs(a.g) do
			if type(list) == "table" then
				for _, n in ipairs({ "Brakka Eisenfaust", "Brakka" }) do
					if n ~= mine then list[n] = nil end
				end
			end
		end
	end
	-- 1.5.0: einmal aufraeumen, was aus gefaelschten Nachrichten stammen kann: Staende aus der Zukunft,
	-- Rang Einstellungen ausserhalb von 0 bis 9
	if not a.fix150 then
		a.fix150 = true
		local limit = G.Now() + 300
		for _, list in pairs(a.g) do
			if type(list) == "table" then
				for n, r in pairs(list) do
					if type(r) ~= "table" or (r.u or 0) > limit then
						list[n] = nil
					elseif r.pend and (r.pend.t or 0) > limit then
						r.pend = nil
					end
				end
			end
		end
		for _, t in ipairs({ a.rank, a.gearRank or {} }) do
			for g, n in pairs(t) do
				if type(n) ~= "number" or n < 0 or n > 9 then t[g] = nil end
			end
		end
	end
	return a
end
B.Account = adb
-- Gilde als Schluessel mit Realm und Fraktion (ab 1.5.0), nur zum Speichern
function B.Guild()
	return G.CurGuild and G.CurGuild() or nil
end
-- 1.5.0: BiS Listen, Raid Check und Loot Verlauf ziehen vom Gildennamen zum Schluessel um
if G.OnGuildKey then
	G.OnGuildKey(function(name, key)
		local d = KeineZeitGuildToolsDB
		if not d then return false end
		local a, log = d.bis or {}, d.lootlog
		-- pro Spieler gilt die neuere Liste, bei den Raengen bleibt die Einstellung vom neuen Schluessel
		G.MoveKey(a.g, name, key, function(new, old)
			for n, r in pairs(old) do
				if not new[n] or B.Ver(r) > B.Ver(new[n]) then new[n] = r end
			end
			return new
		end)
		for _, t in ipairs({ a.rank or {}, a.gearRank or {}, d.rcheck and d.rcheck.rank or {}, log and log.rank or {} }) do
			G.MoveKey(t, name, key)
		end
		for _, v in pairs(log and log.e or {}) do
			if v.g and v.g ~= key and (v.g == name or G.SameGuild(v.g, key)) then v.g = key end
		end
		return true
	end)
end
-- Listen aller Spieler dieser Gilde (nur bei Offizieren gefuellt)
function B.Players()
	local a, g = adb(), B.Guild()
	if not a or not g then return {} end
	a.g[g] = a.g[g] or {}
	return a.g[g]
end

------------------------------------------------------------
-- Offiziere: ab welchem Rang (0 = Gildenleitung, 1 = der Rang darunter)
------------------------------------------------------------
function B.Threshold()
	local a, g = adb(), B.Guild()
	return (a and g and a.rank[g]) or 1
end
-- tiefster Rang der Gilde (0 = Gildenleitung)
function B.MaxRank()
	local n = G.Call("GuildControlGetNumRanks")
	if type(n) == "number" and n > 0 then return n - 1 end
	return 9
end
function B.SetThreshold(n)
	local a, g = adb(), B.Guild()
	if not a or not g or not B.IsOfficer() then return end
	-- man kann sich nicht selbst aus den Offizieren nehmen
	local low = B.MyRank() or 0
	a.rank[g] = math.max(low, math.min(B.MaxRank(), n))
	B.SendRank()
	G.Changed()
end
-- ab welchem Rang man BiS Gear sieht (Standard: alle)
function B.GearRank()
	local a, g = adb(), B.Guild()
	-- Standard: nur Offiziere (BiS Gear wird noch unter den Offizieren getestet). Ein Offizier kann es fuer mehr Raenge freigeben
	return (a and g and a.gearRank and a.gearRank[g]) or B.Threshold()
end
function B.SetGearRank(n)
	local a, g = adb(), B.Guild()
	if not a or not g or not B.IsOfficer() then return end
	a.gearRank = a.gearRank or {}
	a.gearRank[g] = math.max(0, math.min(B.MaxRank(), n))
	-- mit Zeit (ab 1.7.3): sonst stellte ein Offizier, der die Freigabe verpasst hat, sie beim Einloggen fuer alle zurueck
	a.gearT = a.gearT or {}
	-- zwei Klicks in der gleichen Sekunde: der zweite muss neuer sein
	a.gearT[g] = math.max(now(), (a.gearT[g] or 0) + 1)
	B.SendRank()
	G.Changed()
end
function B.CanSeeGear()
	local r = B.MyRank()
	if not r then return true end
	return r <= B.GearRank() or B.IsOfficer()
end
-- Rang eines Gildies aus der Gildenliste (nil, wenn nicht gefunden)
-- P6: aus der gemeinsamen Gildenliste (Grundfenster), nicht jedes Mal die ganze Liste durchsuchen
function B.RankOf(name)
	if type(name) ~= "string" then return nil end
	if G.GuildRank then return G.GuildRank(name) end
	return nil
end
function B.MyRank()
	if not GetGuildInfo then return nil end
	local _, _, idx = GetGuildInfo("player")
	if type(idx) == "number" then return idx end
	return nil
end
function B.IsOfficer()
	local r = B.MyRank()
	return r ~= nil and r <= B.Threshold()
end
function B.RankName(i)
	local n = G.Call("GuildControlGetRankName", i + 1)
	if type(n) == "string" and n ~= "" and not secret(n) then return n end
	return "#" .. (i + 1)
end
-- Offiziere, die gerade online sind (voller Name zum Fluestern)
local function officersOnline()
	local out = {}
	local n = G.Call("GetNumGuildMembers") or 0
	local mine = me()
	for i = 1, n do
		local name, _, idx, _, _, _, _, _, online = G.Call("GetGuildRosterInfo", i)
		if online and type(name) == "string" and not secret(name) and type(idx) == "number" and idx <= B.Threshold() then
			if G.Short(name) ~= mine then out[#out + 1] = name end
		end
	end
	return out
end
B.OfficersOnline = officersOnline
local function rosterName(short)
	local n = G.Call("GetNumGuildMembers") or 0
	for i = 1, n do
		local name, _, _, _, _, _, _, _, online = G.Call("GetGuildRosterInfo", i)
		if type(name) == "string" and not secret(name) and G.Short(name) == short then return name, online end
	end
	return nil, false
end

------------------------------------------------------------
-- Hast du das Item? Angezogen, Taschen oder Bank (beim Besuch gemerkt)
------------------------------------------------------------
local function equipped(id)
	for slot = 1, 19 do
		if GetInventoryItemID("player", slot) == id then return true end
	end
	return false
end
function B.HasOwn(id)
	if not id then return false end
	if equipped(id) then return true end
	local n = G.Call("C_Item.GetItemCount", id, false) or G.Call("GetItemCount", id, false) or 0
	if n > 0 then return true end
	local o = B.Own()
	return o and o.bank[id] == true or false
end
local function bankBags() return G.BankBagIds() end
function B.ScanBank()
	local o = B.Own()
	if not o then return end
	local found, ench = {}, {}
	for _, bag in ipairs(bankBags()) do
		local n = G.Call("C_Container.GetContainerNumSlots", bag) or G.Call("GetContainerNumSlots", bag) or 0
		for slot = 1, n do
			local id = G.Call("C_Container.GetContainerItemID", bag, slot) or G.Call("GetContainerItemID", bag, slot)
			if id then
				found[id] = true
				local _, e = B.LinkEnchant(G.Call("C_Container.GetContainerItemLink", bag, slot) or G.Call("GetContainerItemLink", bag, slot))
				if e then
					ench[id] = ench[id] or {}
					ench[id][e] = true
				end
			end
		end
	end
	o.bank = found
	o.bankEnch = ench
end
-- Item und Verzauberung aus einem Link
function B.LinkEnchant(link)
	if type(link) ~= "string" or secret(link) then return nil end
	local id, e = link:match("item:(%d+):(%d*)")
	e = tonumber(e)
	return tonumber(id), (e and e > 0) and e or nil
end
-- welche Verzauberungen haben meine Exemplare von diesem Item (angezogen, Taschen, Bank vom letzten Besuch)
function B.ItemEnchants(id)
	local out = {}
	if not id then return out end
	for slot = 1, 19 do
		if GetInventoryItemID("player", slot) == id then
			local _, e = B.LinkEnchant(GetInventoryItemLink("player", slot))
			if e then out[e] = true end
		end
	end
	for _, bag in ipairs(G.BagIds()) do
		local n = G.Call("C_Container.GetContainerNumSlots", bag) or G.Call("GetContainerNumSlots", bag) or 0
		for slot = 1, n do
			local iid = G.Call("C_Container.GetContainerItemID", bag, slot) or G.Call("GetContainerItemID", bag, slot)
			if iid == id then
				local _, e = B.LinkEnchant(G.Call("C_Container.GetContainerItemLink", bag, slot) or G.Call("GetContainerItemLink", bag, slot))
				if e then out[e] = true end
			end
		end
	end
	local o = B.Own()
	for e in pairs(o and o.bankEnch and o.bankEnch[id] or {}) do out[e] = true end
	return out
end
-- hat mein BiS Item diese Verzauberung
function B.EnchOk(id, ench)
	return B.ItemEnchants(id)[ench] == true
end
-- ist die Verzauberung auf dem, was ich an diesem Platz gerade trage (auch wenn es noch nicht das BiS Item ist)
function B.EnchOnSlot(slot, ench)
	if not slot or not ench then return false end
	local _, e = B.LinkEnchant(G.Call("GetInventoryItemLink", "player", slot))
	return e == ench
end
-- eigene Ansicht: BiS Item hat sie, oder das angezogene Item am selben Platz
function B.EnchOkOwn(id, ench, slot)
	return B.EnchOk(id, ench) or B.EnchOnSlot(slot, ench)
end
-- was von den eigenen Listen schon da ist
local function ownHave()
	local o = B.Own()
	local have = {}
	if not o then return have end
	for _, l in ipairs({ o.ms, o.os }) do
		for _, id in pairs(l.s) do
			if B.HasOwn(id) then have[id] = true end
		end
	end
	return have
end

------------------------------------------------------------
-- Texte fuer die Nachrichten
------------------------------------------------------------
local function encList(l)
	local parts = {}
	for _, slot in ipairs(B.ALL) do
		local id = l.s[slot]
		if id then parts[#parts + 1] = to36(slot) .. "." .. to36(id) .. "." .. to36(l.e[slot] or 0) end
	end
	return to36(l.t or 0) .. ";" .. table.concat(parts, ",")
end
local function decList(text)
	local l = newList()
	local t, rest = (text or ""):match("^(%w*);(.*)$")
	if not t then return l end
	l.t = from36(t)
	for part in rest:gmatch("[^,]+") do
		local s, id, e = part:match("^(%w+)%.(%w+)%.(%w+)$")
		s, id, e = from36(s), from36(id), from36(e)
		if TYPE[s] and id > 0 then
			l.s[s] = id
			if e > 0 then l.e[s] = e end
		end
	end
	return l
end
local function encHave(have)
	local parts = {}
	for id in pairs(have or {}) do parts[#parts + 1] = to36(id) end
	table.sort(parts)
	return table.concat(parts, ".")
end
local function decHave(text)
	local h = {}
	for p in (text or ""):gmatch("[^%.]+") do
		local id = from36(p)
		if id > 0 then h[id] = true end
	end
	return h
end
-- Verzauberungen auf meinen Exemplaren der Items aus den Listen: Item -> { Wirkung = true } (geht mit an die Offiziere)
local function ownIE()
	local out = {}
	local o = B.Own()
	if not o or not B.ItemEnchants then return out end
	for _, l in ipairs({ o.ms, o.os }) do
		for slot, id in pairs(l.s) do
			if l.e[slot] and not out[id] then
				local t = B.ItemEnchants(id)
				if next(t) then out[id] = t end
			end
		end
	end
	-- was am selben Platz gerade angezogen ist, zaehlt auch (die Verzauberung ist schon da)
	for _, l in ipairs({ o.ms, o.os }) do
		for slot, id in pairs(l.s) do
			local e = l.e[slot]
			if e and B.EnchOnSlot(slot, e) then
				out[id] = out[id] or {}
				out[id][e] = true
			end
		end
	end
	return out
end
local function encIE(t)
	local parts = {}
	for id, set in pairs(t or {}) do
		local es = {}
		for e in pairs(set) do es[#es + 1] = to36(e) end
		table.sort(es)
		parts[#parts + 1] = to36(id) .. ":" .. table.concat(es, ":")
	end
	table.sort(parts)
	return table.concat(parts, ".")
end
local function decIE(text)
	local t = {}
	for part in (text or ""):gmatch("[^%.]+") do
		local id
		for v in part:gmatch("[^:]+") do
			if not id then
				id = from36(v)
				if id > 0 then t[id] = {} else break end
			else
				local e = from36(v)
				if e > 0 then t[id][e] = true end
			end
		end
	end
	return t
end
local function clean(name) return G.CleanText and G.CleanText(name, 40) or name end
local function encHist(hist)
	local parts, from = {}, math.max(1, #hist - HIST_MAX + 1)
	for i = from, #hist do
		local h = hist[i]
		-- am Ende "e": Verzauberung geaendert (o und n sind dann Verzauberungen statt Items)
		parts[#parts + 1] = table.concat({ to36(h.t), clean(h.w or ""), h.l, to36(h.s), to36(h.o or 0), to36(h.n or 0) }, "/") .. (h.k == "e" and "/e" or "")
	end
	return table.concat(parts, ",")
end
local function decHist(text)
	local out = {}
	for part in (text or ""):gmatch("[^,]+") do
		local t, w, l, s, o, n, k = part:match("^(%w+)/([^/]*)/([mo])/(%w+)/(%w+)/(%w+)/?(e?)$")
		if t then
			if #out < 200 then
				out[#out + 1] = { t = from36(t), w = clean(w), l = l, s = from36(s), o = from36(o), n = from36(n), k = k ~= "" and k or nil }
			end
		end
	end
	return out
end
local function prune(hist)
	local limit = now() - KEEP
	local i = 1
	while hist[i] do
		if (hist[i].t or 0) < limit then table.remove(hist, i) else i = i + 1 end
	end
end
B.Prune = prune
local function copyList(l)
	local c = newList()
	for k, v in pairs(l.s) do c.s[k] = v end
	for k, v in pairs(l.e) do c.e[k] = v end
	c.t = l.t
	return c
end
B.CopyList = copyList

-- ab 1.7.0: was aus Vorschlaegen wurde. "p" und die Zeit vom noch offenen (0 = keiner), dann pro erledigtem Zeit und + oder -
local function encAnswer(r)
	local t = { "p" .. to36(r.open) }
	for k, v in pairs(r.done or {}) do t[#t + 1] = to36(k) .. v end
	return table.concat(t, ".")
end
local function decAnswer(r, text)
	local open, rest = (text or ""):match("^p(%w+)(.*)$")
	if not open then return end
	r.open, r.done = from36(open), {}
	local n = 0
	for t, v in rest:gmatch("%.(%w+)([+-])") do
		n = n + 1
		if n <= 10 then r.done[from36(t)] = v end
	end
end

-- ein Datensatz: name~class~u~msName~osName~ms~os~have~hist~ohneAddon~Vorschlag~Verzauberungen~Antworten
local function encRecord(name, r)
	local pend = ""
	if r.pend then pend = r.pend.l .. ";" .. clean(r.pend.by or "") .. ";" .. to36(r.pend.t or 0) .. ";" .. encList(r.pend.list) end
	return table.concat({ name, r.class or "", to36(r.u or 0), clean(r.msName or ""), clean(r.osName or ""),
		encList(r.ms), encList(r.os), encHave(r.have), encHist(r.hist or {}), r.noAddon and "1" or "0", pend,
		r.ie and ("i" .. encIE(r.ie)) or "", r.open and encAnswer(r) or "" }, "~")
end
local function decRecord(text)
	local f = {}
	for part in (text .. "~"):gmatch("(.-)~") do f[#f + 1] = part end
	if #f < 10 or not G.ValidName(f[1]) then return nil end
	-- S8: Texte gesaeubert, Klasse nur als Wort aus Grossbuchstaben
	local cls = f[2]:match("^%u+$") and #f[2] <= 12 and f[2] or nil
	local r = { class = cls, u = from36(f[3]), msName = clean(f[4]), osName = clean(f[5]),
		ms = decList(f[6]), os = decList(f[7]), have = decHave(f[8]), hist = decHist(f[9]), noAddon = f[10] == "1" }
	-- ab 1.4.0: Verzauberungen auf den angezogenen Items ("e" davor, damit auch "keine" ankommt)
	if f[12] and f[12]:sub(1, 1) == "i" then r.ie = decIE(f[12]:sub(2)) end
	decAnswer(r, f[13])
	if f[11] and f[11] ~= "" then
		local l, by, t, list = f[11]:match("^([mo]);([^;]*);(%w+);(.*)$")
		if l then r.pend = { l = l, by = clean(by), t = from36(t), list = decList(list) } end
	end
	return f[1], r
end
B.EncRecord, B.DecRecord = encRecord, decRecord

------------------------------------------------------------
-- eigener Datensatz
------------------------------------------------------------
local function specName(i)
	local P = T.Planer
	return (P and P.SpecName and P.SpecName(i)) or nil
end
function B.OwnRecord()
	local o = B.Own()
	if not o then return nil end
	local _, class = UnitClass("player")
	local msI = o.msSpec or 1
	return { class = class, u = math.max(o.ms.t or 0, o.os.t or 0, o.u or 0),
		msName = B.ListLabel("ms") or specName(msI) or "", osName = B.ListLabel("os") or specName(msI == 1 and 2 or 1) or "",
		ms = o.ms, os = o.os, have = ownHave(), hist = o.hist, ie = ownIE(),
		open = o.pending and o.pending.t or 0, done = o.done }
end

------------------------------------------------------------
-- Austausch
------------------------------------------------------------
local comm
-- Liste eines Spielers: steckt fuer denselben Spieler und Weg schon eine aeltere in der Schlange
-- (zum Beispiel waehrend eines Raids), nimmt die neue ihren Platz ein, die neue enthaelt alles
local function send(kind, payload, chan, target)
	if not comm then return end
	local key
	if kind == "L" then key = "L" .. (payload:match("^([^~]+)~") or "") .. "|" .. (chan or "") .. "|" .. (target or "") end
	comm.Send(kind, payload, chan, false, target, nil, key)
end
local sendTimer
-- eigene Listen an die Offiziere, die online sind (gebuendelt, damit mehrere Aenderungen eine Nachricht sind)
function B.SendOwn(delay)
	if sendTimer then return end
	sendTimer = true
	C_Timer.After(delay or 5, function()
		sendTimer = nil
		local rec = B.OwnRecord()
		if not rec or not B.Guild() then return end
		local o = B.Own()
		-- nichts eingetragen: nichts schicken
		if not next(o.ms.s) and not next(o.os.s) and not o.done then return end
		local text = encRecord(me(), rec)
		if B.IsOfficer() then B.Store(me(), rec, true) end
		-- Wer etwas Neues bekommt, gibt es im Offizierskanal weiter. Es reicht darum einer, bei einer Aenderung zwei (frueher alle)
		local off = officersOnline()
		for _ = 1, (rec.u or 0) > (o.sent or 0) and 2 or 1 do
			local n = table.remove(off, math.random(math.max(1, #off)))
			if n then send("L", text, "WHISPER", n) end
		end
		o.sent = now()
		G.Changed()
	end)
end
-- Rang der Offiziere an alle, damit die Mitglieder wissen, an wen sie schicken
function B.SendRank()
	if not B.IsOfficer() then return end
	send("R", tostring(B.Threshold()), "GUILD")
	local a, g = adb(), B.Guild()
	local n = a and g and a.gearRank and a.gearRank[g]
	if not n then return end
	-- ohne Zeit fuer Versionen vor 1.7.3, die lesen nur eine Zahl
	send("G", tostring(n), "GUILD")
	if a.gearT and a.gearT[g] then send("G", n .. ";" .. to36(a.gearT[g]), "GUILD") end
end
-- S3: Rang Einstellungen nur von Gildenleitung und dem Rang darunter laut Gildenliste. Fehlt die Liste noch, gilt nichts
local function fromOfficer(sender, chan)
	if chan ~= "GUILD" then return false end
	local r = B.RankOf(sender)
	return r ~= nil and r <= 1
end
local function validRank(n)
	return type(n) == "number" and n >= 0 and n <= B.MaxRank() and n == math.floor(n)
end
-- Stand aus der Zukunft: falsche Uhr oder Faelschung, zaehlt nie
local function future(t) return (t or 0) > now() + 300 end
-- Stand eines Datensatzes: Daten des Spielers (u) oder ein Vorschlag eines Offiziers, was neuer ist
local function ver(r) return math.max(r.u or 0, r.pend and r.pend.t or 0) end
B.Ver = ver
local lastSummary = 0
function B.SendSummary()
	if not B.IsOfficer() then return end
	lastSummary = GetTime()
	local parts = {}
	for name, r in pairs(B.Players()) do parts[#parts + 1] = name .. ":" .. to36(ver(r)) end
	send("S", table.concat(parts, ","), "OFFICER")
end

-- neuen Stand speichern (Offizier). fromPlayer: kommt direkt vom Spieler (oder ist der eigene).
-- Ein offener Vorschlag bleibt, bis der Spieler danach selbst etwas schickt (annehmen, ablehnen, aendern)
function B.Store(name, rec, fromPlayer)
	local players = B.Players()
	local old = players[name]
	if old then
		if fromPlayer then
			if (rec.u or 0) <= (old.u or 0) then return false end
			-- ab 1.7.0 sagt der Spieler selbst, ob der Vorschlag bei ihm noch offen ist
			local p = old.pend
			if p and not (rec.done and rec.done[p.t]) and ((rec.u or 0) <= (p.t or 0) or rec.open == p.t) then rec.pend = p end
		elseif ver(rec) < ver(old) or (ver(rec) == ver(old) and (rec.u or 0) <= (old.u or 0)) then
			-- gleicher Vorschlag, aber neuere eigene Liste des Spielers: die nehmen (sonst blieb sie aus)
			return false
		end
	end
	rec.hist = rec.hist or {}
	prune(rec.hist)
	players[name] = rec
	if B.WebLater then B.WebLater() end
	G.Changed()
	return true
end

local function handler(kind, payload, sender, chan)
	if kind == "L" then
		local name, rec = decRecord(payload)
		if not name or not B.IsOfficer() then return end
		if future(rec.u) or (rec.pend and future(rec.pend.t)) then return end
		-- direkt vom Spieler: nur seine eigenen Listen, ohne Vorschlaege
		local direct = chan == "WHISPER"
		if direct then
			if name ~= sender then return end
			rec.pend = nil
		elseif chan ~= "OFFICER" then
			-- S2: weitergegebene Listen (auch fremde, mit Vorschlag) nur ueber den Offizierskanal
			return
		end
		if B.Store(name, rec, direct) and direct then
			send("L", encRecord(name, B.Players()[name]), "OFFICER")
		end
		-- noch ein offener Vorschlag, auf den er nicht reagiert hat: nochmal an den Spieler
		local cur = B.Players()[name]
		if direct and cur and cur.pend and (cur.u or 0) <= (cur.pend.t or 0) then B.SendProposal(name) end
	elseif kind == "S" then
		if chan ~= "OFFICER" or not B.IsOfficer() then return end
		local theirs = {}
		for part in payload:gmatch("[^,]+") do
			local n, u = part:match("^(.+):(%w+)$")
			if n then theirs[n] = from36(u) end
		end
		local mine = B.Players()
		local queue = {}
		for n, r in pairs(mine) do
			if not theirs[n] or theirs[n] < ver(r) then queue[#queue + 1] = n end
		end
		for i, n in ipairs(queue) do
			C_Timer.After(i * 0.5, function()
				local r = B.Players()[n]
				if r then send("L", encRecord(n, r), "OFFICER") end
			end)
		end
		-- einmal zurueck, damit der andere auch schickt, was mir fehlt
		if GetTime() - lastSummary > 60 then B.SendSummary() end
	elseif kind == "P" then
		-- Vorschlag eines Offiziers fuer meine Liste. S4: nur von jemandem, der laut Gildenliste Offizier ist
		if chan ~= "WHISPER" then return end
		local sr = B.RankOf(sender)
		if sr == nil or sr > B.Threshold() then return end
		local l, t, list = payload:match("^([mo]);(%w+);(.*)$")
		if not l or future(from36(t)) then return end
		local o = B.Own()
		-- schon entschieden (zb ueber einen anderen Char auf dem gleichen Konto): nicht nochmal
		if (o.pendDone or 0) >= from36(t) then return end
		-- der gleiche nochmal: was hier schon teilweise entschieden ist, bleibt
		if not (o.pending and o.pending.t == from36(t)) then
			o.pending = { l = l, by = sender, t = from36(t), list = decList(list) }
			B.WebMark(o)
		end
		B.PendChat(o.pending)
		G.Changed()
	elseif kind == "V" then
		-- gehoert zu einem Vorschlag (P): er kommt von der Webseite, von wem, und zu welchem Stand der Liste
		if chan ~= "WHISPER" then return end
		local sr = B.RankOf(sender)
		if sr == nil or sr > B.Threshold() then return end
		local t, basis, von = payload:match("^(%w+);(%w+);(.*)$")
		if not t then return end
		local o = B.Own()
		o.webMeta = { t = from36(t), basis = from36(basis), von = clean(von) }
		B.WebMark(o)
	elseif kind == "Z" then
		-- Vorschlag von der Webseite zurueckgezogen
		local sr = B.RankOf(sender)
		if sr == nil or sr > B.Threshold() then return end
		local t, name = payload:match("^(%w+);(.*)$")
		t = from36(t)
		if t == 0 then return end
		if chan == "WHISPER" then
			B.DropPending(t)
		elseif chan == "OFFICER" and B.IsOfficer() then
			local r = B.Players()[name]
			if r and r.pend and r.pend.t == t then
				r.pend = nil
				-- gab es nur wegen dem Vorschlag
				if (r.u or 0) == 0 and not next(r.ms.s) and not next(r.os.s) then B.Players()[name] = nil end
				G.Changed()
			end
		end
	elseif kind == "R" then
		local n = tonumber(payload)
		local a, g = adb(), B.Guild()
		if validRank(n) and a and g and fromOfficer(sender, chan) then
			a.rank[g] = n
			G.Changed()
		end
	elseif kind == "G" then
		local r, t = payload:match("^(%d+);(%w+)$")
		local n = tonumber(r or payload)
		t = t and from36(t) or 0
		local a, g = adb(), B.Guild()
		if validRank(n) and a and g and fromOfficer(sender, chan) and not future(t) then
			a.gearRank, a.gearT = a.gearRank or {}, a.gearT or {}
			-- die neuere Einstellung gilt. Ohne Zeit nur, solange noch keine mit Zeit da ist
			local mine = a.gearT[g] or 0
			if t < mine or (t == mine and t > 0) then return end
			a.gearRank[g] = n
			a.gearT[g] = t > 0 and t or nil
			G.Changed()
		end
	elseif kind == "X" then
		-- Liste eines Gildies ohne Addon geloescht
		if chan ~= "OFFICER" or not B.IsOfficer() then return end
		local players = B.Players()
		local name, u = payload:match("^(.+):(%w+)$")
		if name and players[name] and (players[name].u or 0) <= from36(u) then
			players[name] = nil
			G.Changed()
		end
	end
end

-- Vorschlag eines Offiziers an den Spieler fluestern (nur wenn er online ist)
function B.SendProposal(name)
	local r = B.Players()[name]
	if not r or not r.pend then return end
	local full, online = rosterName(name)
	if full and online then
		if r.pend.web then send("V", to36(r.pend.t) .. ";" .. to36(r.pend.basis or 0) .. ";" .. clean(r.pend.von or ""), "WHISPER", full) end
		send("P", r.pend.l .. ";" .. to36(r.pend.t) .. ";" .. encList(r.pend.list), "WHISPER", full)
		return true
	end
end
-- der eigene offene Vorschlag kommt von der Webseite: Absender und ob die Liste seither auch hier geaendert wurde
function B.WebMark(o)
	local p, m = o.pending, o.webMeta
	if not p or not m or p.t ~= m.t or p.web then return end
	p.web, p.von, p.basis = true, m.von, m.basis
	p.by = B.WebBy(m.von)
	p.both = (o[p.l == "m" and "ms" or "os"].t or 0) > (m.basis or 0) or nil
end
function B.WebBy(von)
	if not von or von == "" or von == "Webseite" then return L.BIS_WEB end
	return von .. " (" .. L.BIS_WEB .. ")"
end
local told = {}
function B.PendChat(p)
	if told[p.t] then return end
	told[p.t] = true
	-- kurz warten, dann ist auch da, ob er von der Webseite kommt
	C_Timer.After(3, function()
		print("|cffffd100Keine Zeit:|r " .. (p.web and L.BIS_WEB_CHAT or L.BIS_PEND_CHAT):format(p.by or "?") .. (p.both and " " .. L.BIS_WEB_BOTH or ""))
	end)
end
-- zurueckgezogen: weg damit, ohne Antwort
function B.DropPending(t)
	local o = B.Own()
	if not o then return end
	o.pendDone = math.max(o.pendDone or 0, t)
	if o.pending and o.pending.t == t then
		o.pending = nil
		print("|cffffd100Keine Zeit:|r " .. L.BIS_WEB_GONE)
		G.Changed()
	end
end

------------------------------------------------------------
-- Aendern: eigene Listen (Spieler) und fremde (Offizier)
------------------------------------------------------------
-- Unterschiede zweier Listen als Verlauf
local function diff(hist, old, new, who, l)
	local t = now()
	for _, slot in ipairs(B.ALL) do
		local a, b = old.s[slot], new.s[slot]
		if a ~= b then hist[#hist + 1] = { t = t, w = who, l = l, s = slot, o = a or 0, n = b or 0 } end
		-- Verzauberung geaendert (nicht, wenn der Platz ganz leer wird)
		local ea, eb = old.e[slot], b and new.e[slot] or nil
		if b and ea ~= eb then hist[#hist + 1] = { t = t, w = who, l = l, s = slot, o = ea or 0, n = eb or 0, k = "e" } end
	end
	prune(hist)
end
-- neue eigene Liste setzen (Import, einzelner Platz, angenommener Vorschlag)
function B.SetOwnList(key, newL, who)
	local o = B.Own()
	if not o then return end
	local old = o[key]
	diff(o.hist, old, newL, who or me(), key == "ms" and "m" or "o")
	newL.t = now()
	o[key] = newL
	o.u = newL.t
	B.SendOwn(2)
	G.Changed()
end
-- MS und OS Spec tauschen: die Listen gehoeren zur Spec und wandern mit, ebenso Verlauf und ein offener Vorschlag
function B.SwapSpecs(msSpec)
	local o = B.Own()
	if not o then return end
	o.msSpec = msSpec
	o.ms, o.os = o.os, o.ms
	-- der eigene Name gehoert zur Liste, wandert also mit
	o.msLabel, o.osLabel = o.osLabel, o.msLabel
	for _, h in ipairs(o.hist) do h.l = h.l == "m" and "o" or "m" end
	if o.pending then o.pending.l = o.pending.l == "m" and "o" or "m" end
	o.u = now()
	B.SendOwn(2)
	G.Changed()
end
-- eigener Name fuer eine Liste (zb Tank, Farm). Leer = Name der Spec
function B.ListLabel(key)
	local o = B.Own()
	local n = o and o[key == "ms" and "msLabel" or "osLabel"]
	if type(n) == "string" and n ~= "" then return n end
	return nil
end
function B.SetListLabel(key, text)
	local o = B.Own()
	if not o then return end
	text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if G.CleanText then text = G.CleanText(text, 20) or "" end
	o[key == "ms" and "msLabel" or "osLabel"] = text ~= "" and text or nil
	o.u = now()
	B.SendOwn(2)
	G.Changed()
end
function B.SetOwnSlot(key, slot, id, ench)
	local o = B.Own()
	if not o then return end
	local l = copyList(o[key])
	l.s[slot] = id
	l.e[slot] = (id and ench) or nil
	B.SetOwnList(key, l)
end
-- Vorschlag erledigt: merken, damit er nicht wiederkommt, und die Kopie bei den Gildenlisten auf diesem Konto loeschen
local function pendingDone(o, p, yes)
	o.pending = nil
	o.pendDone = math.max(o.pendDone or 0, p.t or 0)
	-- Antwort fuer die Offiziere und die Webseite: + auch, wenn nur ein Teil angenommen wurde. Die letzten sechs bleiben
	local new, ts = { [p.t or 0] = (yes or p.took) and "+" or "-" }, {}
	for t, v in pairs(o.done or {}) do if t ~= p.t then new[t] = v end end
	for t in pairs(new) do ts[#ts + 1] = t end
	table.sort(ts, function(a, b) return a > b end)
	for i = 7, #ts do new[ts[i]] = nil end
	o.done = new
	local r = B.Players()[me()]
	if r then
		if r.pend and (r.pend.t or 0) <= (p.t or 0) then r.pend = nil end
		r.open, r.done = 0, new
	end
end
-- Vorschlag, den ein Offizier mit einem anderen Char auf diesem Konto gemacht hat: liegt schon hier,
-- kommt aber nie per Fluestern an (beide Chars koennen nicht gleichzeitig online sein)
function B.PickLocalProposal()
	local o = B.Own()
	local r = B.Players()[me()]
	local p = r and r.pend
	if not o or not p or not p.list then return end
	if (o.pendDone or 0) >= (p.t or 0) then return end
	if o.pending and (o.pending.t or 0) >= (p.t or 0) then return end
	o.pending = { l = p.l, by = p.by, t = p.t, list = copyList(p.list) }
	if p.web then
		o.webMeta = { t = p.t, basis = p.basis, von = p.von }
		B.WebMark(o)
	end
	return true
end
function B.AcceptPending(yes)
	local o = B.Own()
	local p = o and o.pending
	if not p then return end
	pendingDone(o, p, yes)
	if yes then
		B.SetOwnList(p.l == "m" and "ms" or "os", copyList(p.list), p.by)
	else
		o.u = now()
		B.SendOwn(1)
		G.Changed()
	end
end
-- Vorschlag nur fuer einen Platz annehmen oder ablehnen. Ist danach nichts mehr offen, ist der Vorschlag erledigt
function B.AcceptPendingSlot(slot, yes)
	local o = B.Own()
	local p = o and o.pending
	if not p then return end
	local key = p.l == "m" and "ms" or "os"
	if yes then
		local l = copyList(o[key])
		l.s[slot] = p.list.s[slot]
		l.e[slot] = p.list.s[slot] and p.list.e[slot] or nil
		p.took = true
		B.SetOwnList(key, l, p.by)
	end
	-- dieser Platz ist entschieden: im Vorschlag gleich wie die eigene Liste
	local cur = o[key]
	p.list.s[slot] = cur.s[slot]
	p.list.e[slot] = cur.e[slot]
	local left = false
	for _, s in ipairs(B.ALL) do
		if p.list.s[s] ~= cur.s[s] or (p.list.s[s] and p.list.e[s] ~= cur.e[s]) then left = true end
	end
	if not left then pendingDone(o, p) end
	if not yes then
		o.u = now()
		B.SendOwn(1)
	end
	G.Changed()
end
-- Vorschlag nur fuer einen Teil eines Platzes: das Item ("i") oder die Verzauberung ("e")
function B.AcceptPendingPart(slot, part, yes)
	local o = B.Own()
	local p = o and o.pending
	if not p then return end
	local key = p.l == "m" and "ms" or "os"
	if yes then
		local l = copyList(o[key])
		if part == "e" then
			if l.s[slot] then l.e[slot] = p.list.e[slot] end
		else
			l.s[slot] = p.list.s[slot]
			if not l.s[slot] then l.e[slot] = nil end
		end
		p.took = true
		B.SetOwnList(key, l, p.by)
	end
	-- dieser Teil ist entschieden: im Vorschlag gleich wie die eigene Liste
	local cur = o[key]
	if part == "e" then
		p.list.e[slot] = cur.e[slot]
	else
		p.list.s[slot] = cur.s[slot]
	end
	local left = false
	for _, s in ipairs(B.ALL) do
		if p.list.s[s] ~= cur.s[s] or (p.list.s[s] and p.list.e[s] ~= cur.e[s]) then left = true end
	end
	if not left then pendingDone(o, p) end
	if not yes then
		o.u = now()
		B.SendOwn(1)
	end
	G.Changed()
end
-- Offizier aendert die Liste eines Spielers
function B.SetPlayerList(name, key, newL)
	local r = B.Players()[name]
	if not r then return end
	local l = key == "ms" and "m" or "o"
	local t = now()
	if name == me() then
		-- die eigene Liste: auch als Vorschlag, wie bei allen anderen. Bestaetigt wird bei BiS Gear
		r.pend = { l = l, by = me(), t = t, list = newL }
		local o = B.Own()
		if o then o.pending = { l = l, by = me(), t = t, list = copyList(newL) } end
		send("L", encRecord(name, r), "OFFICER")
		G.Changed()
		return
	end
	if r.noAddon then
		r.hist = r.hist or {}
		diff(r.hist, r[key], newL, me(), l)
		newL.t = t
		r[key] = newL
		r.u = t
	else
		-- Spieler mit Addon: als Vorschlag, bis er bestaetigt
		r.pend = { l = l, by = me(), t = t, list = newL }
		B.SendProposal(name)
	end
	send("L", encRecord(name, r), "OFFICER")
	G.Changed()
end
-- Liste fuer einen Gildie ohne Addon anlegen
function B.AddNoAddon(name, class)
	if not G.ValidName(name) then return false end
	local players = B.Players()
	if players[name] then return false end
	players[name] = { class = class, u = now(), ms = newList(), os = newList(), have = {}, hist = {}, noAddon = true }
	send("L", encRecord(name, players[name]), "OFFICER")
	G.Changed()
	return true
end
function B.RemoveNoAddon(name)
	local players = B.Players()
	local r = players[name]
	if not r or not r.noAddon then return end
	players[name] = nil
	send("X", name .. ":" .. to36(now()), "OFFICER")
	G.Changed()
end

------------------------------------------------------------
-- WowSims Import: Ausruestung aus dem JSON Export
------------------------------------------------------------
function B.ParseWS(text)
	if type(text) ~= "string" or text == "" then return nil, L.BIS_IMP_EMPTY end
	local from = text:find('"equipment"', 1, true)
	local s = from and text:find('"items"%s*:%s*%[', from) or text:find('"items"%s*:%s*%[')
	if not s then return nil, L.BIS_IMP_NOGEAR end
	local pos = text:find("[", s, true) + 1
	local l, idx, n, depth, objStart = newList(), 0, 0, 0, nil
	while pos <= #text do
		local c = text:sub(pos, pos)
		if c == "{" then
			if depth == 0 then objStart = pos end
			depth = depth + 1
		elseif c == "}" then
			depth = depth - 1
			if depth == 0 and objStart then
				-- leere Plaetze stehen als {} drin, die zaehlen mit
				idx = idx + 1
				local obj = text:sub(objStart, pos)
				local id = tonumber(obj:match('"id"%s*:%s*(%d+)'))
				local e = tonumber(obj:match('"enchant"%s*:%s*(%d+)'))
				local slot = WS_ORDER[idx]
				if slot and id and id > 0 then
					l.s[slot] = id
					if e and e > 0 and not B.NO_ENCH[slot] then l.e[slot] = e end
					n = n + 1
				end
				objStart = nil
			end
		elseif c == "]" and depth == 0 then
			break
		end
		pos = pos + 1
	end
	if n == 0 then return nil, L.BIS_IMP_NONE end
	return l, n
end

------------------------------------------------------------
-- Verzauberung, Herkunft, Berufe
------------------------------------------------------------
-- { Zauber, Item } einer WowSims Verzauberung auf diesem Platz
function B.Enchant(slot, effect)
	if not effect or effect == 0 then return nil end
	local e = D.ench[effect .. ":" .. (TYPE[slot] or 0)]
	if not e then
		-- gleiche Wirkung, anderer Platz: Name passt meistens trotzdem
		for k, v in pairs(D.ench) do
			if k:match("^" .. effect .. ":") then e = v break end
		end
	end
	return e
end
function B.EnchantName(slot, effect)
	local e = B.Enchant(slot, effect)
	if not e then return L.BIS_ENCH_UNKNOWN:format(effect) end
	local n = e[1] > 0 and G.Call("GetSpellInfo", e[1])
	if type(n) ~= "string" then
		local i = e[1] > 0 and G.Call("C_Spell.GetSpellInfo", e[1])
		n = type(i) == "table" and i.name or nil
	end
	if (type(n) ~= "string" or n == "") and e[2] > 0 then n = G.Call("C_Item.GetItemNameByID", e[2]) end
	return type(n) == "string" and n ~= "" and n or L.BIS_ENCH_UNKNOWN:format(effect)
end
-- was eine Verzauberung macht, ganz kurz: aus der Beschreibung des Zaubers "+7 Bew", "+1% Hast"
-- Kurztext aus der Beschreibung: im Grundaddon (auch fuer die Berufe)
local W = "[%a\128-\255][%a\128-\255%-]*"
local abbr = function(w) return G.EffectAbbr and G.EffectAbbr(w) or w end
local shortFx = function(desc) return G.EffectShort and G.EffectShort(desc) or nil end
local function spellDesc(id)
	local t = G.Call("C_Spell.GetSpellDescription", id)
	if type(t) ~= "string" or t == "" then t = G.Call("GetSpellDescription", id) end
	if type(t) ~= "string" or t == "" or secret(t) then return nil end
	return t
end
local fxCache = {}
-- Text der Verzauberung, wie ihn das Spiel im Item Tooltip zeigt ("Verzaubert: +7 Beweglichkeit"): Ruhestein mit
-- dieser Verzauberung, die Zeile "Verzaubert: ..." heraussuchen. Das ist der genaue kurze Text vom Spiel selbst
local ENCH_RE
local function enchantLine(effect, slot)
	if not ENCH_RE then
		local fmt = type(ENCHANTED_TOOLTIP_LINE) == "string" and ENCHANTED_TOOLTIP_LINE or "Enchanted: %s"
		ENCH_RE = "^" .. fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)") .. "$"
	end
	local base = slot and G.Call("GetInventoryItemID", "player", slot) or nil
	local link = "item:" .. (type(base) == "number" and base or 6948) .. ":" .. effect
	local lines = {}
	local info = C_TooltipInfo and C_TooltipInfo.GetHyperlink and G.Call("C_TooltipInfo.GetHyperlink", link)
	if type(info) == "table" and type(info.lines) == "table" then
		for _, l in ipairs(info.lines) do lines[#lines + 1] = l.leftText end
	else
		B.scanTip = B.scanTip or CreateFrame("GameTooltip", "KeineZeitBiSScanTip", UIParent, "GameTooltipTemplate")
		local tip = B.scanTip
		tip:SetOwner(UIParent, "ANCHOR_NONE")
		tip:ClearLines()
		pcall(tip.SetHyperlink, tip, link)
		for i = 1, tip:NumLines() do
			local fs = _G["KeineZeitBiSScanTipTextLeft" .. i]
			lines[#lines + 1] = fs and fs:GetText()
		end
		tip:Hide()
	end
	for _, t in ipairs(lines) do
		if type(t) == "string" and not secret(t) then
			local m = t:match(ENCH_RE)
			if m then return m end
		end
	end
	return nil
end
-- Woerter im Text abkuerzen: "+7 Beweglichkeit" -> "+7 Bew", "Angriffstempo +1%" -> "+1% Tempo"
local function shorten(text)
	text = text:gsub("[Aa]lle [Ww]erte", "Werte"):gsub("[Aa]ll [Ss]tats", "Stats")
	local out = text:gsub(W, function(w) return abbr(w) or w end)
	-- Wert vor die Zahl, wenn er davor steht: "Tempo +1%" -> "+1% Tempo"
	out = out:gsub("^(" .. W .. ")%s+(%+%d+%%?)$", "%2 %1")
	return out
end
function B.EnchantEffect(slot, effect)
	if not effect or effect == 0 then return nil end
	local key = (slot or 0) .. ":" .. effect
	if fxCache[key] then return fxCache[key] end
	-- zuerst der Text vom Spiel, nur wenn eine Zahl drin ist (sonst ist es nur der Name, zb "Kreuzfahrer")
	local line = enchantLine(effect, slot)
	if line and line:find("%d") then
		local txt = shorten(line)
		fxCache[key] = txt
		return txt
	end
	local e = B.Enchant(slot, effect)
	if not e then return nil end
	local desc = e[1] > 0 and spellDesc(e[1]) or nil
	-- Arkanum und Co.: der Zauber vom Item
	if (not desc or not desc:find("%d")) and e[2] > 0 then
		local _, sid = G.Call("GetItemSpell", e[2])
		if type(sid) == "number" then desc = spellDesc(sid) end
	end
	local txt = desc and shortFx(desc)
	if txt then fxCache[key] = txt end
	return txt
end
-- Name mit kurzer Wirkung dahinter, fuer Listen und Anzeigen
function B.EnchantLabel(slot, effect)
	local name = B.EnchantName(slot, effect)
	local fx = B.EnchantEffect(slot, effect)
	return fx and (name .. "  |cff9d9d9d(" .. fx .. ")|r") or name
end
-- alle Verzauberungen, die auf diesen Platz passen: { eff, name }, nach Name
local enchCache = {}
function B.EnchantsFor(slot)
	local ty = TYPE[slot]
	if not ty or B.NO_ENCH[slot] then return {} end
	if enchCache[ty] then return enchCache[ty] end
	local out, seen, complete = {}, {}, true
	for k in pairs(D.ench) do
		local eff, t = k:match("^(%d+):(%d+)$")
		eff, t = tonumber(eff), tonumber(t)
		if t == ty and not seen[eff] then
			seen[eff] = true
			local name = B.EnchantName(slot, eff)
			if name == L.BIS_ENCH_UNKNOWN:format(eff) then complete = false end
			out[#out + 1] = { eff = eff, name = name }
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	-- erst merken, wenn alle Namen geladen sind
	if complete then enchCache[ty] = out end
	return out
end
local ENCHANTING = 333
-- wer in der Gilde das herstellen kann: Rezept, Beruf, Anzahl (braucht die Berufe)
function B.CraftInfo(itemID)
	if not G.RecipeFor or not itemID then return nil end
	local ok, rid, line, n = pcall(G.RecipeFor, itemID)
	if ok and rid then return rid, line, n or 0 end
	return nil
end
-- Rezept zu einem Zauber in den Berufen der Gilde: erst ueber die ID, sonst ueber den Namen
-- (der Name im Rezept hat manchmal den Beruf davor, zb "Verzauberkunst: Umhang - Beweglichkeit")
local function plain(n)
	if type(n) ~= "string" or secret(n) then return nil end
	return (n:gsub("^[^:]+:%s*", "")):lower()
end
local function spellName(id)
	local n = G.Call("C_Spell.GetSpellName", id)
	if type(n) ~= "string" then n = G.Call("GetSpellInfo", id) end
	return n
end
local craftCache, craftVer = {}, nil
local function findRecipe(spell)
	if craftVer ~= G.version then craftCache, craftVer = {}, G.version end
	local c = craftCache[spell]
	if c ~= nil then return c and c[1], c and c[2] end
	local rid, line
	if G.LineOf then
		local ok, l = pcall(G.LineOf, spell)
		if ok and l then rid, line = spell, l end
	end
	if not rid and G.WhoIndex and G.RecipeInfo then
		local name = plain(spellName(spell))
		local ok, idx = pcall(G.WhoIndex, ENCHANTING)
		if name and ok and idx then
			for id in pairs(idx) do
				local ok2, rn = pcall(G.RecipeInfo, id)
				if ok2 and plain(rn) == name then
					rid, line = id, ENCHANTING
					break
				end
			end
		end
	end
	craftCache[spell] = rid and { rid, line } or false
	return rid, line
end
-- Kopf und Beine (Arkanum) und Schultern macht kein Verzauberer: das sind Items von Quest, Ruf oder Instanz
-- Verzauberung auf dem Item, das an diesem Platz angezogen ist (nil = keine oder nichts angezogen)
function B.EnchantOn(slot)
	local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
	if type(link) ~= "string" or secret(link) then return nil end
	local e = tonumber(link:match("item:%d+:(%d+)"))
	if e and e > 0 then return e end
	return nil
end
function B.EnchantIsItem(slot)
	local ty = TYPE[slot]
	return ty == 1 or ty == 3 or ty == 9
end
-- wer die Verzauberung in der Gilde kann: Rezept, Beruf, Anzahl (0 = Rezept bekannt, aber keiner kann es)
function B.EnchantCraft(slot, effect)
	local e = B.Enchant(slot, effect)
	if not e or not G.WhoIndex then return nil end
	if B.EnchantIsItem(slot) then
		if e[2] > 0 then return B.CraftInfo(e[2]) end
		return nil
	end
	if e[1] > 0 then
		local rid, line = findRecipe(e[1])
		if rid then
			local ok, idx = pcall(G.WhoIndex, line)
			local who = ok and idx and idx[rid]
			return rid, line, who and #who or 0
		end
	end
	-- zb Zielfernrohr: Item, das ein anderer Beruf herstellt
	if e[2] > 0 then return B.CraftInfo(e[2]) end
	return nil
end
-- in den Berufen zum Rezept springen (Suche zeigt rechts, wer es kann)
function B.OpenRecipe(rid, line)
	if not rid or not line or not G.ShowTab then return end
	G.ShowTab("search", line, rid)
	if G.Open then G.Open("prof") end
end
-- woher ein Item kommt (kurzer Text)
function B.Source(itemID)
	local c = itemID and D.src[itemID]
	if not c then return nil end
	if c > 0 then
		local n = G.Call("C_Map.GetAreaInfo", c)
		if type(n) ~= "string" or n == "" then n = D.zones[c] end
		return n
	end
	return L["BIS_SRC_" .. (-c)]
end

------------------------------------------------------------
-- wer braucht ein Item (Offiziere): Liste aus { name, class, l, new }
------------------------------------------------------------
local function addedRecently(hist, id, l)
	local limit = now() - NEW
	for i = #(hist or {}), 1, -1 do
		local h = hist[i]
		if h.t < limit then break end
		if not h.k and h.n == id and h.l == l then return true end
	end
	return false
end
B.AddedRecently = addedRecently
local function inList(l, id)
	for _, v in pairs(l.s) do
		if v == id then return true end
	end
	return false
end
B.InList = inList
function B.WhoNeeds(id)
	local need, has = {}, {}
	for name, r in pairs(B.Players()) do
		for _, key in ipairs({ "ms", "os" }) do
			local l = key == "ms" and "m" or "o"
			if r[key] and inList(r[key], id) then
				local e = { name = name, class = r.class, l = l, new = addedRecently(r.hist, id, l), noAddon = r.noAddon }
				if r.have and r.have[id] then has[#has + 1] = e else need[#need + 1] = e end
				break
			end
		end
	end
	local function order(a, b)
		if a.l ~= b.l then return a.l == "m" end
		return a.name < b.name
	end
	table.sort(need, order)
	table.sort(has, order)
	return need, has
end

------------------------------------------------------------
-- Drop: Pluendermeister oeffnet die Beute, Gargul startet einen Wurf, Gruppen Loot Wurf
------------------------------------------------------------
local recent, rolled = {}, {}
local function itemFromLink(link)
	if type(link) ~= "string" or secret(link) then return nil end
	return tonumber(link:match("item:(%d+)"))
end
-- lead: ich verteile gerade (Pluendermeister oder habe den Wurf in Gargul gestartet)
-- roll: es wird gewuerfelt. Das zeigt den Hinweis jedes Mal, auch kurz nach dem Drop oder beim zweiten Wurf.
-- Nur dieselbe Meldung doppelt (wenige Sekunden) zaehlt einmal. Beute oeffnen zeigt ein Item hoechstens alle 2 Minuten
function B.OnDrops(ids, lead, roll)
	local fresh = {}
	local t = GetTime()
	for _, id in ipairs(ids) do
		local seen, wait = recent, 120
		if roll then seen, wait = rolled, roll == "rw" and 10 or 3 end
		if id and (not seen[id] or t - seen[id] > wait) then
			seen[id] = t
			recent[id] = t
			fresh[#fresh + 1] = id
		end
	end
	if #fresh == 0 then return end
	-- wer braucht es: nur beim Offizier, der gerade verteilt. Alle anderen sehen nur ihren eigenen Hinweis
	local a = adb()
	if lead and B.IsOfficer() and T.Enabled("bisl") and a and a.popup and B.ShowDrops then
		local rows = {}
		for _, id in ipairs(fresh) do
			local need, has = B.WhoNeeds(id)
			if #need > 0 then rows[#rows + 1] = { id = id, need = need, has = has } end
		end
		if #rows > 0 then B.ShowDrops(rows) end
	end
	-- Spieler selbst: steht es auf meiner Liste und habe ich es noch nicht
	local o = B.Own()
	if o and o.hint and T.Enabled("bis") and B.ShowHint then
		for _, id in ipairs(fresh) do
			local l = inList(o.ms, id) and "m" or (inList(o.os, id) and "o" or nil)
			if l and not B.HasOwn(id) then B.ShowHint(id, l) end
		end
	end
end
-- bin ich Pluendermeister?
local function iAmLooter()
	-- auf Forever gibt es das alte GetLootMethod nicht, das neue nennt eine Zahl statt "master"
	local method, partyIdx, raidIdx = G.Call("C_PartyInfo.GetLootMethod")
	if method ~= (Enum and Enum.LootMethod and Enum.LootMethod.Masterlooter or 2) then return false end
	if raidIdx then return G.Call("UnitIsUnit", "raid" .. raidIdx, "player") and true or false end
	return partyIdx == 0
end
local function onLootOpened()
	local ids = {}
	local n = G.Call("GetNumLootItems") or 0
	for i = 1, n do
		local id = itemFromLink(G.Call("GetLootSlotLink", i))
		if id then ids[#ids + 1] = id end
	end
	B.OnDrops(ids, iAmLooter())
end
-- Schlachtzugswarnung mit Item Link: jemand verteilt von Hand. Steht der Name von einem aus dem Raid dabei,
-- ist es schon vergeben ("Nikesel bekommt [Item]", auch die Meldung von Gargul), dann kommt kein Hinweis
local function named(msg)
	-- Links weg, damit Itemnamen nicht als Spieler zaehlen
	local text = " " .. msg:gsub("|H.-|h.-|h", " ") .. " "
	for i = 1, G.Call("GetNumGroupMembers") or 0 do
		local n = G.Call("GetUnitName", "raid" .. i, true) or G.Call("UnitName", "raid" .. i)
		local first = type(n) == "string" and not secret(n) and n:match("^([^%s%-]+)")
		if first and #first > 2 then
			local a, b = text:find(first, 1, true)
			while a do
				-- nur als ganzes Wort
				if not text:sub(a - 1, a - 1):find("[%w\128-\255]") and not text:sub(b + 1, b + 1):find("[%w\128-\255]") then return true end
				a, b = text:find(first, b + 1, true)
			end
		end
	end
	return false
end
function B.OnWarning(msg, sender)
	if type(msg) ~= "string" or secret(msg) then return end
	local ids = {}
	for id in msg:gmatch("item:(%d+)") do ids[#ids + 1] = tonumber(id) end
	if #ids == 0 or named(msg) then return end
	local mine = type(sender) == "string" and not secret(sender) and G.Short(sender) == G.Short(G.Me())
	B.OnDrops(ids, mine, "rw")
end
local function hookGargul()
	local GL = _G.Gargul
	if B.gargul or type(GL) ~= "table" or not GL.Events or type(GL.Events.register) ~= "function" then return end
	B.gargul = true
	pcall(GL.Events.register, GL.Events, "KeineZeitBiSRollStart", "GL.ROLLOFF_STARTED", function()
		local ro = GL.RollOff
		local cur = ro and ro.CurrentRollOff
		local id = cur and (tonumber(cur.itemID) or itemFromLink(cur.itemLink))
		local ok, mine = false, false
		if ro and type(ro.startedByMe) == "function" then ok, mine = pcall(ro.startedByMe, ro) end
		if id then pcall(B.OnDrops, { id }, ok and mine and true or false, true) end
	end)
end

------------------------------------------------------------
-- Start und Ereignisse
------------------------------------------------------------
local lastHave
local function haveChanged()
	local h = encHave(ownHave()) .. "|" .. encIE(ownIE())
	if h ~= lastHave then
		local first = lastHave == nil
		lastHave = h
		if not first then
			local o = B.Own()
			if o then o.u = now() end
			B.SendOwn(10)
		end
	end
end
local haveTimer
local function haveLater()
	if haveTimer then return end
	haveTimer = true
	C_Timer.After(3, function()
		haveTimer = nil
		haveChanged()
	end)
end

function B.Enable(on)
	B.on = on
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("LOOT_OPENED")
ev:RegisterEvent("START_LOOT_ROLL")
ev:RegisterEvent("CHAT_MSG_RAID_WARNING")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
pcall(ev.RegisterUnitEvent, ev, "UNIT_INVENTORY_CHANGED", "player")
ev:RegisterEvent("BANKFRAME_OPENED")
ev:RegisterEvent("BANKFRAME_CLOSED")
ev:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
ev:SetScript("OnEvent", function(_, event, a1, a2)
	if event == "PLAYER_LOGIN" then
		comm = G.NewComm(PREFIX, handler, { officer = true, whisper = true })
		local o = B.Own()
		if o then prune(o.hist) end
		for _, r in pairs(B.Players()) do prune(r.hist or {}) end
		-- etwas warten: Gildenliste und Gargul sind dann da
		C_Timer.After(15, function()
			hookGargul()
			lastHave = encHave(ownHave()) .. "|" .. encIE(ownIE())
			B.SendRank()
			B.SendSummary()
			B.SendOwn(1)
		end)
		C_Timer.After(5, hookGargul)
		-- Offiziere gleichen alle 30 Minuten kurz ab (eine Nachricht), so holt jeder nach, was er verpasst hat
		local function loop()
			C_Timer.After(1800 + math.random(0, 300), function()
				if not (G.InInstance and G.InInstance()) then
					if GetTime() - lastSummary > 600 then pcall(B.SendSummary) end
					-- wer erst nach den Offizieren einloggt, erfaehrt so auch, was freigegeben ist
					pcall(B.SendRank)
				end
				loop()
			end)
		end
		loop()
	elseif event == "LOOT_OPENED" then
		pcall(onLootOpened)
	elseif event == "CHAT_MSG_RAID_WARNING" then
		pcall(B.OnWarning, a1, a2)
	elseif event == "START_LOOT_ROLL" then
		local id = itemFromLink(G.Call("GetLootRollItemLink", a1))
		if id then pcall(B.OnDrops, { id }, false, true) end
	elseif event == "BANKFRAME_OPENED" or event == "PLAYERBANKSLOTS_CHANGED" then
		B.bankOpen = true
		pcall(B.ScanBank)
	elseif event == "BANKFRAME_CLOSED" then
		B.bankOpen = false
		haveLater()
	elseif event == "UNIT_INVENTORY_CHANGED" then
		-- Verzauberung auf ein angezogenes Item: Anzeige "Verzauberungen drauf" neu, und an die Offiziere
		haveLater()
		if not B.invLater then
			B.invLater = true
			C_Timer.After(0.5, function()
				B.invLater = nil
				G.Changed()
			end)
		end
	else
		if B.bankOpen then pcall(B.ScanBank) end
		haveLater()
	end
end)

-- zum Testen von Hand und im Test Addon
B._handler = handler
-- fuer die Vorschlaege von der Webseite (BiSWeb.lua)
B.Send, B.NewList, B.RosterName, B.TYPE = send, newList, rosterName, TYPE
