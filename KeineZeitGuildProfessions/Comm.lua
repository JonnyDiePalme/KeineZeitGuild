-- Keine Zeit Guild Professions: Datenaustausch ueber den Gildenkanal
-- S = Uebersicht (Name und Zeitstempel), R = Anfrage, D = Datensatz eines Chars, B = Gildenliste ohne Addon
-- Lange Nachrichten gehen in Stuecken raus, eine Nachricht alle 0.35 Sekunden.
local NS = KeineZeitGuild
local L = NS.L

local PREFIX, PROTO = "KeineZeitGP", 1
local SYNC_EVERY = 1200     -- Abgleich alle 20 Minuten
local MANUAL_WAIT = 300     -- Knopf Sync hoechstens alle 5 Minuten

local function to36(n)
	n = math.floor(tonumber(n) or 0)
	if n <= 0 then return "0" end
	local digits, out = "0123456789abcdefghijklmnopqrstuvwxyz", ""
	while n > 0 do
		local d = n % 36
		out = digits:sub(d + 1, d + 1) .. out
		n = (n - d) / 36
	end
	return out
end
local function from36(s) return tonumber(s or "", 36) or 0 end

local function split(s, sep)
	local out = {}
	for part in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = part end
	return out
end

-- Senden laeuft ueber den gemeinsamen Teil im Grundfenster (Comm.lua dort)
local comm
local sendDelta
local chanSet, sendChanSet   -- weiter unten beim versteckten Kanal
local SMALL = { W = true, N = true, R = true }
local function send(kind, payload, stale)
	if comm then comm.Send(kind, payload, nil, SMALL[kind], nil, stale) end
end

------------------------------------------------------------
-- Datensatz eines Chars als Text und zurueck
------------------------------------------------------------
-- eigener Char in der aktuellen Gilde: freigegeben, nur zum Anfluestern erkennbar, oder gar nicht
local function ownState(name, c)
	local g = NS.CurGuild()
	local member = NS.MyCharInGuild(name, c)
	if NS.SharedIn(name, g) then return "shared", member end
	local my = NS.db.myChars[name]
	-- nur zum Anfluestern erkennbar: pro Gilde gewaehlt (frueher ein Haken fuer die eigene Gilde)
	if member and my and ((my.links and my.links[g]) or (my.links == nil and my.link == true)) then return "link", member end
	return "hidden", member
end

local function encodeChar(name, c)
	local db = NS.db
	local mine = db.myChars[name] ~= nil
	local flags, hide, link, member, owner, main = "", false, false, false, c.owner, c.main
	if mine then
		local st
		st, member = ownState(name, c)
		hide, link = st ~= "shared", st == "link"
		local g = NS.CurGuild()
		owner, main = NS.OwnerFor(g), NS.MainFor(g)
		-- freigegeben, aber nicht Mitglied dieser Gilde: die anderen sollen ihn trotzdem zeigen
		if st == "shared" and not member then flags = "e" end
	else
		hide = c.deleted == true
		link = hide and c.linkOnly == true
		member = c.inGuild == true
		if c.extra then flags = "e" end
	end
	-- versteckt, aber zum Anfluestern als Twink erkennbar: Besitzer bleibt drin, ohne Berufe
	if hide then flags = (link and "xh" or "x") .. flags:gsub("e", "") end
	if (not hide or link) and member then flags = flags .. "g" end
	-- ganz versteckt: nicht verraten, zu wem der Char gehoert
	if hide and not link then owner, main = nil, nil end
	-- V: Version des Formats. Teile, die eine aeltere Version nicht kennt, ueberspringt sie
	local out = { name, owner or "", main or "", c.class or "", to36(c.updated), flags == "" and "-" or flags, "V1" }
	if not flags:find("x") then
		for line, p in pairs(c.profs or {}) do
			local ids, prev, enc = p.recipes or {}, 0, {}
			for i = 1, #ids do
				enc[i] = to36(ids[i] - prev)
				prev = ids[i]
			end
			out[#out + 1] = ("P%d.%d.%d.%s.%s"):format(line, p.rank or 0, p.max or 0, to36(p.scanned), table.concat(enc, ","))
		end
		-- Spezialisierungen (ab 1.4.2, aeltere Versionen ueberspringen den Teil)
		if type(c.spec) == "table" and #c.spec > 0 then
			local sp = {}
			for i, id in ipairs(c.spec) do sp[i] = to36(id) end
			out[#out + 1] = "S" .. table.concat(sp, ",")
		end
		local cds = {}
		if db.myChars[name] == nil or db.opts.shareCD ~= false then
			for id, finish in pairs(c.cds or {}) do cds[#cds + 1] = to36(id) .. "." .. to36(finish) end
		end
		if #cds > 0 then out[#out + 1] = "C" .. table.concat(cds, ",") end
	end
	return table.concat(out, "^")
end

local function decodeChar(text)
	local f = split(text, "^")
	if #f < 6 or not NS.ValidName(f[1]) then return nil end
	-- Kennung nur Hex, Main wie ein Name, Klasse nur Grossbuchstaben
	if f[2] ~= "" and not f[2]:match("^%x+$") then f[2] = "" end
	if f[3] ~= "" and not NS.ValidName(f[3]) then f[3] = "" end
	if f[4] ~= "" and not f[4]:match("^%u+$") then f[4] = "" end
	local c = { owner = f[2] ~= "" and f[2] or nil, main = f[3] ~= "" and f[3] or nil, class = f[4] ~= "" and f[4] or nil,
		updated = from36(f[5]), addon = true, profs = {}, cds = {} }
	if f[6]:find("x") then c.deleted = true end
	if f[6]:find("h") then c.linkOnly = true end
	if f[6]:find("g") then c.inGuild = true end
	if f[6]:find("e") then c.extra = true end
	local nProf = 0
	for i = 7, #f do
		local kind, body = f[i]:sub(1, 1), f[i]:sub(2)
		if kind == "P" and nProf < 15 then
			nProf = nProf + 1
			local line, rank, max, scanned, list = body:match("^(%d+)%.(%d+)%.(%d+)%.(%w*)%.(.*)$")
			if line then
				local recipes, prev = {}, 0
				for d in list:gmatch("[^,]+") do
					prev = prev + from36(d)
					if #recipes < 800 then recipes[#recipes + 1] = prev end
				end
				local sc = from36(scanned)
				c.profs[tonumber(line)] = { rank = tonumber(rank), max = tonumber(max), scanned = sc > 0 and sc or nil, recipes = recipes }
			end
		elseif kind == "C" then
			local n = 0
			for id, finish in body:gmatch("(%w+)%.(%w+)") do
				n = n + 1
				if n <= 40 then c.cds[from36(id)] = from36(finish) end
			end
		elseif kind == "S" then
			local sp = {}
			for d in body:gmatch("%w+") do
				local id = from36(d)
				if NS.SPEC_LINE and NS.SPEC_LINE[id] and #sp < 8 then sp[#sp + 1] = id end
			end
			c.spec = #sp > 0 and sp or nil
		end
	end
	return f[1], c
end
NS.EncodeChar, NS.DecodeChar = encodeChar, decodeChar

------------------------------------------------------------
-- Was wird wann gesendet
------------------------------------------------------------
local pendingData, seenData = {}, {}
local ownSent = {} -- eigener Char -> Stand und Zeit vom letzten Schicken

-- Daten eines Chars, wie sie an die aktuelle Gilde gehen: eigene oder die der Gilde
local function charFor(name)
	if NS.db.myChars[name] then return NS.db.chars[name] end
	return NS.Others(NS.CurGuild())[name]
end
local function ready() return NS.db and NS.db.multiGuild and NS.CurGuild() ~= nil end
-- fremde Daten nur weitergeben, wenn sie in diese Gilde gehoeren
local function relayOK(name, c)
	if NS.db.myChars[name] then return true end
	if not next(NS.roster) then return true end
	return NS.roster[name] ~= nil or c.inGuild or c.extra or c.linkOnly or false
end

local function sendChar(name)
	if not ready() then return end
	local c = charFor(name)
	-- Test Chars aus dem Test Addon bleiben auf diesem PC
	if not c or not c.updated or c.test then return end
	if not relayOK(name, c) then return end
	local my = NS.db.myChars[name]
	if my then
		local g = NS.CurGuild()
		local st = ownState(name, c)
		my.sent = my.sent or {}
		if st == "hidden" then
			-- nie an diese Gilde gegangen: gar nichts schicken, nicht mal den Namen.
			-- Frueher geteilt: Loeschung schicken, die ist neuer und gilt darum vor allem, was andere noch haben
			if not my.sent[g] then return end
			my.sent[g] = "x"
		else
			my.sent[g] = true
		end
		ownSent[name] = { c.updated, GetTime() }
	end
	local stamp = c.updated
	-- P1: liegt der Datensatz noch in der Schlange und hat ihn inzwischen jemand anderes geschickt, faellt er weg.
	-- Eigene Chars gehen immer raus
	local stale = not my and function() return (seenData[name] or 0) >= stamp end or nil
	if comm then comm.Send("D", encodeChar(name, c), nil, false, nil, stale) end
end

-- Datensatz mit zufaelliger Verzoegerung senden, ausser jemand anderes war schneller
local function scheduleChar(name, fast)
	if pendingData[name] then return end
	local c = charFor(name)
	if not c or not c.updated then return end
	pendingData[name] = true
	-- fremde Daten: je mehr Leute online sind, desto laenger warten, dann schickt meist nur einer
	local online = 0
	for _, r in pairs(NS.roster) do if r.online then online = online + 1 end end
	local spread = math.min(40, 10 + online / 2)
	-- eigener Char mit gleichem Stand hoechstens alle 4 Minuten: loggen viele kurz nacheinander ein, reicht einmal fuer alle
	local o, wait = ownSent[name], 0
	if o and o[1] == c.updated then wait = math.max(0, 240 - (GetTime() - o[2])) end
	C_Timer.After(wait + (fast and (0.5 + math.random() * 1.5) or (1 + math.random() * spread)), function()
		pendingData[name] = nil
		local cur = charFor(name)
		if not cur or not cur.updated then return end
		if seenData[name] and seenData[name] >= cur.updated then return end
		sendChar(name)
	end)
end

local function blizzPairs()
	local n = 0
	for _, b in pairs(NS.Blizz(NS.CurGuild()) or {}) do
		for _ in pairs(b.profs or {}) do n = n + 1 end
	end
	return n
end

-- alle Chars, die diese Gilde angehen, mit Zeitstempel, sortiert (fuer Liste und Pruefsumme)
local function summaryParts()
	local db, g, parts = NS.db, NS.CurGuild(), {}
	-- eigene Chars nur, wenn sie diese Gilde etwas angehen
	for name, c in pairs(db.chars) do
		local my = db.myChars[name]
		if my and c.updated and not c.test then
			-- eine Loeschung fuer einen Char ausserhalb der Gilde nehmen die anderen nicht an (nicht in der
			-- Gildenliste). Stand er trotzdem in der Pruefsumme, passte sie nie und alle 20 Minuten fragten alle neu
			local st, member = ownState(name, c)
			if st ~= "hidden" or (my.sent and my.sent[g] and member) then
				parts[#parts + 1] = name .. "=" .. to36(c.updated)
			end
		end
	end
	for name, c in pairs(NS.Others(g)) do
		if c.updated and relayOK(name, c) then parts[#parts + 1] = name .. "=" .. to36(c.updated) end
	end
	table.sort(parts)
	return parts
end
-- Pruefsumme nur, wenn seit 25 Minuten keine alte Version (ohne Versionsangabe) mehr gesprochen hat
-- Pruefsumme, solange seit 25 Minuten keine ganz alte Version (vor 1.2) gesprochen hat. Auch gleich nach dem Login:
-- passt sie bei jemandem nicht, bittet er um die ganze Liste (W)
local lastOld = -100000
local function sumOK()
	return GetTime() - lastOld > 1500
end
local sumSeq, fullSeq = 0, 0
local function sendSummary(full)
	if not ready() then return end
	local db = NS.db
	local parts
	local g = NS.CurGuild()
	parts = summaryParts()
	-- Pruefsumme statt der ganzen Liste, wenn sicher alle in der Gilde 1.2 oder neuer haben.
	-- Die erste Uebersicht nach dem Login und jede nach einer Bitte (W) geht immer ganz raus
	local list
	if not full and sumOK() then
		list = "#" .. ("%x"):format(NS.Hash(table.concat(parts, ";"))) .. ":" .. #parts
	else
		list = table.concat(parts, ";")
	end
	local alls = {}
	for line, ids in pairs(db.all) do
		-- Anzahl Rezepte und Anzahl bekannter Kategorien, damit der andere merkt, wenn ihm etwas fehlt
		local nc = 0
		for _ in pairs(db.rcat[line] or {}) do nc = nc + 1 end
		alls[#alls + 1] = line .. ":" .. #ids .. ":" .. nc
	end
	-- Anzahl Lehrer Rezepte pro Beruf (alte Versionen lesen das letzte Feld nicht)
	local trs = {}
	for line in pairs(db.trainer or {}) do
		local n, h = NS.TrainerCount(line)
		trs[#trs + 1] = line .. ":" .. n .. ":" .. h
	end
	-- eine aeltere Uebersicht, die noch in der Schlange steckt, faellt weg (eine ganze nur fuer eine neuere ganze)
	local isFull = list:sub(1, 1) ~= "#"
	sumSeq = sumSeq + 1
	if isFull then fullSeq = fullSeq + 1 end
	local mySum, myFull = sumSeq, fullSeq
	local stale = function()
		if isFull then return myFull ~= fullSeq end
		return mySum ~= sumSeq
	end
	send("S", ("%d^%s^%d^%s^%s^%s^%s^%s^%s"):format(PROTO, NS.OwnerFor(g), blizzPairs(), list, table.concat(alls, ";"),
		to36(db.gbank and db.gbank.updated or 0), NS.VERSION or "0", to36(chanSet(g).ts or 0), table.concat(trs, ";")), stale)
	db.lastSync = NS.Now()
	NS.Changed()
end

local blizzPending, blizzSeen = false, 0
local function sendBlizz()
	if not ready() then return end
	local parts = {}
	for name, b in pairs(NS.Blizz(NS.CurGuild()) or {}) do
		local lines = {}
		for line in pairs(b.profs or {}) do lines[#lines + 1] = line end
		if #lines > 0 then parts[#parts + 1] = name .. ":" .. table.concat(lines, ",") end
	end
	if #parts > 0 then send("B", table.concat(parts, ";")) end
end

-- ganze Rezeptliste eines Berufs, damit alle auch die fehlenden Rezepte sehen
local allPending, allSeen = {}, {}
local allSeenN, catSeen, catSeenN = {}, {}, {}
local function sendAll(line)
	local ids = NS.db.all[line]
	if not ids or #ids == 0 then return end
	-- bei vielen Leuten online stecken die Listen oft lange in der Schlange. Hat inzwischen jemand anderes
	-- gleich viel oder mehr geschickt, faellt die eigene weg, statt dieselbe Liste nochmal an alle zu schicken
	local at, nIds = GetTime(), #ids
	local nCat = 0
	for _ in pairs(NS.db.rcat[line] or {}) do nCat = nCat + 1 end
	local enc, prev = {}, 0
	for i = 1, #ids do
		enc[i] = to36(ids[i] - prev)
		prev = ids[i]
	end
	send("A", line .. "^" .. table.concat(enc, ","), function() return (allSeen[line] or -1) > at and (allSeenN[line] or 0) >= nIds end)
	-- Kategorien dazu: pro Kategorie Nummer, Reihenfolge, Name und ihre Rezepte
	local byCat = {}
	for id, cat in pairs(NS.db.rcat[line] or {}) do
		byCat[cat] = byCat[cat] or {}
		table.insert(byCat[cat], id)
	end
	local parts = {}
	for cat, list in pairs(byCat) do
		table.sort(list)
		local e, p = {}, 0
		for i = 1, #list do
			e[i] = to36(list[i] - p)
			p = list[i]
		end
		local c = NS.db.cats[cat]
		local name = (c and c.n or ""):gsub("[%^~]", " ")
		parts[#parts + 1] = cat .. "~" .. (c and c.o or 0) .. "~" .. name .. "~" .. table.concat(e, ",")
	end
	if #parts > 0 then send("K", line .. "^" .. table.concat(parts, "^"), function() return (catSeen[line] or -1) > at and (catSeenN[line] or 0) >= nCat end) end
end
function NS.QueueAll(line, slow)
	if allPending[line] then return end
	allPending[line] = true
	C_Timer.After(slow and (3 + math.random() * 17) or 6, function()
		allPending[line] = nil
		if GetTime() - (allSeen[line] or -100) > 30 then sendAll(line) end
	end)
end

-- Rezepte vom Berufslehrer: wer mehr kennt, schickt die Liste
local trPending, trSeen = {}, {}
local function encIds(ids)
	table.sort(ids)
	local enc, prev = {}, 0
	for i = 1, #ids do
		enc[i] = to36(ids[i] - prev)
		prev = ids[i]
	end
	return table.concat(enc, ",")
end
-- pro Lehrer eine Nachricht: Linie ^ Lehrer~Name~Gebiet~x~y~Fraktion~Karte ^ Rezepte. Ohne bekannten Lehrer: Lehrer 0.
-- only = nur diese Lehrer (nach einem eigenen Scan), sonst alle des Berufs
local function sendTrainer(line, only)
	local db = NS.db
	local t = db.trainer and db.trainer[line]
	if not t then return end
	local by = {}
	for id, e in pairs(t) do
		local any = false
		if type(e) == "table" then
			for key in pairs(e) do
				by[key] = by[key] or {}
				table.insert(by[key], id)
				any = true
			end
		end
		if not any then
			by[0] = by[0] or {}
			table.insert(by[0], id)
		end
	end
	for key, ids in pairs(by) do
		if only and not only[key] then ids = nil end
		local i = ids and db.tnpc and db.tnpc[key] or {}
		local head = key .. "~" .. (i.n or "") .. "~" .. (i.z or "") .. "~" .. (i.x or "") .. "~" .. (i.y or "") .. "~" .. (i.f or "") .. "~" .. (i.m or "")
		if ids then send("T", line .. "^" .. head .. "^" .. encIds(ids)) end
	end
end
function NS.QueueTrainer(line, slow, key)
	local p = trPending[line]
	if p then
		if p ~= "all" then
			if key then p[key] = true else trPending[line] = "all" end
		end
		return
	end
	trPending[line] = key and { [key] = true } or "all"
	C_Timer.After(slow and (3 + math.random() * 17) or 6, function()
		local what = trPending[line]
		trPending[line] = nil
		if not what then return end
		-- hat gerade schon jemand die ganze Liste geschickt, dann nicht nochmal
		if what == "all" and GetTime() - (trSeen[line] or -100) <= 30 then return end
		sendTrainer(line, what ~= "all" and what or nil)
	end)
end

-- Haendler: wer was verkauft und wo er steht. Pro Haendler eine Nachricht:
-- Art (e = einer nach eigenem Besuch, a = alle als Antwort) ^ Haendler~Name~Gebiet~x~y~Fraktion~Karte ^ Items
local vAllSeen, vAllSent = -1000, -1000
local function sendVendors(only, kind)
	local db = NS.db
	if not db or not db.vnpc then return end
	local by = {}
	for id, s in pairs(db.vsell or {}) do
		for key in pairs(s) do
			if not only or key == only then
				by[key] = by[key] or {}
				table.insert(by[key], id)
			end
		end
	end
	for key, ids in pairs(by) do
		local i = db.vnpc[key]
		if i then
			local head = key .. "~" .. (i.n or "") .. "~" .. (i.z or "") .. "~" .. (i.x or "") .. "~" .. (i.y or "") .. "~" .. (i.f or "") .. "~" .. (i.m or "")
			send("H", (kind or "e") .. "^" .. head .. "^" .. encIds(ids))
		end
	end
end
function NS.QueueVendor(key)
	if not key then return end
	C_Timer.After(5, function() sendVendors(key, "e") end)
end
local function vendorCount()
	local n = 0
	for _ in pairs(NS.db and NS.db.vnpc or {}) do n = n + 1 end
	return n
end
-- beim Einloggen: wie viele Haendler kenne ich. Wer mehr kennt, schickt alle (hoechstens einer, alle 10 Minuten)
function NS.AskVendors()
	send("J", tostring(vendorCount()))
end

-- Gildenbank: der neueste Stand gewinnt
local bankPending, bankSeen = false, 0
local function sendBank()
	local gb = NS.db.gbank
	if type(gb) ~= "table" or not gb.updated then return end
	local by = (gb.by or ""):gsub("%^", " ")
	local parts = { to36(gb.updated), by }
	for t, items in pairs(gb.tabs or {}) do
		local e = {}
		for id, c in pairs(items) do e[#e + 1] = to36(id) .. "." .. to36(c) end
		parts[#parts + 1] = t .. ":" .. table.concat(e, ",")
	end
	send("G", table.concat(parts, "^"))
end
-- ab 1.2 schicken die Berufe die Gildenbank nicht mehr, das macht das Addon Gildenbank (nach Rang getrennt)
function NS.QueueBank(slow)
	do return end
	if bankPending then return end
	bankPending = true
	C_Timer.After(slow and (3 + math.random() * 12) or 4, function()
		bankPending = false
		local gb = NS.db.gbank
		if gb and gb.updated and bankSeen < gb.updated then sendBank() end
	end)
end

-- kurze Nachricht U: Name, alter und neuer Zeitstempel, pro Beruf Skill und neue Rezepte.
-- Geht nur, wenn die Gilde den Char schon kennt. Wer den alten Stand nicht hat, fragt den ganzen Datensatz an
function sendDelta(name, c, d)
	if not ready() or c.test then return false end
	local my, g = NS.db.myChars[name], NS.CurGuild()
	if not my or ownState(name, c) ~= "shared" or not (my.sent and my.sent[g] == true) then return false end
	local parts = {}
	for line, e in pairs(d.lines) do
		local p = c.profs[line]
		if not p then return false end
		table.sort(e.add)
		local ids = {}
		for i, id in ipairs(e.add) do ids[i] = to36(id) end
		parts[#parts + 1] = ("%d.%d.%d.%s"):format(line, p.rank or 0, p.max or 0, table.concat(ids, ","))
	end
	send("U", table.concat({ name, to36(d.prev), to36(d.new), table.concat(parts, ";") }, "^"))
	return true
end

-- eigene Aenderung: kurz sammeln, dann senden
local ownPending = false
function NS.QueueOwn(all)
	if ownPending then
		ownPending = ownPending == "all" and "all" or (all and "all" or true)
		return
	end
	ownPending = all and "all" or true
	C_Timer.After(5, function()
		local mode = ownPending
		ownPending = false
		if mode == "all" then
			for name in pairs(NS.db.myChars) do sendChar(name) end
		else
			local me = NS.Me()
			local d, c = NS.ownDelta, NS.db.chars[me]
			if d and c and d.name == me and d.new == c.updated and sendDelta(me, c, d) then
				NS.ownDelta = nil
				return
			end
			sendChar(me)
		end
	end)
end

-- Knopf Sync: gibt true zurueck oder die Sekunden, die man noch warten muss
local lastManual = -MANUAL_WAIT
function NS.SyncNow()
	local wait = MANUAL_WAIT - (GetTime() - lastManual)
	if wait > 0 then return math.ceil(wait) end
	lastManual = GetTime()
	NS.ScanProfessions()
	NS.ScanBlizzard()
	sendSummary(true)
	for name in pairs(NS.db.myChars) do scheduleChar(name, true) end
	return true
end
function NS.SyncWait()
	return math.max(0, math.ceil(MANUAL_WAIT - (GetTime() - lastManual)))
end
function NS.ResendAll()
	for name in pairs(NS.db.myChars) do sendChar(name) end
	sendBlizz()
end

------------------------------------------------------------
-- Empfangen
------------------------------------------------------------
local handlers = {}

local lastFull = -100
-- Pruefsummen, die verglichen sind (meine und seine): die ganze Liste kam, sie nochmal zu holen bringt nichts Neues. Kennt einer
-- einen Char, den der andere nicht annimmt, passten sie nie, und alle fragten alle 20 Minuten jeden (30.12.2026)
local compared, wHeard = {}, {}
local rHeard = {} -- Char -> wann zuletzt jemand danach gefragt hat
local function pair(theirs) return ("%x"):format(NS.Hash(table.concat(summaryParts(), ";"))) .. theirs end
-- jemand bittet um die ganze Liste (seine Pruefsumme passt nicht): einmal ganz senden
handlers.W = function(payload)
	if NS.roster[payload] then wHeard[payload] = GetTime() end
	if payload ~= NS.Me() then return end
	if GetTime() - lastFull < 120 then return end
	lastFull = GetTime()
	sendSummary(true)
end
handlers.S = function(payload, sender)
	local f = split(payload, "^")
	if NS.SeenVersion then NS.SeenVersion(f[7], sender) end
	if not f[7] then lastOld = GetTime() end
	if tonumber(f[1]) ~= PROTO then return end
	-- nur Pruefsumme: gleich wie bei mir, dann ist alles abgeglichen. Sonst um die ganze Liste bitten
	local sumHash, sumN = (f[4] or ""):match("^#(%x+):(%d+)$")
	if sumHash then
		if not ready() then return end
		local mine = summaryParts()
		-- Versionen vor 1.5.0 zaehlen in der Pruefsumme anderes mit, sie passt dort fast nie. Nachfragen
		-- bringt dann nichts ausser einer ganzen Liste alle 20 Minuten. Ihre Aenderungen kommen trotzdem an
		local a, b = (f[7] or ""):match("^(%d+)%.(%d+)")
		local modern = a and (tonumber(a) > 1 or (tonumber(a) == 1 and tonumber(b) >= 5))
		if modern and ("%x"):format(NS.Hash(table.concat(mine, ";"))) ~= sumHash then
			-- die Antwort geht an alle, darum reicht es, wenn einer bittet
			C_Timer.After(5 + math.random() * 55, function()
				local now, p = GetTime(), ready() and pair(sumHash)
				-- inzwischen durch die anderen auf dem gleichen Stand, gerade gebeten oder schon verglichen
				if not p or p == sumHash .. sumHash or now - (wHeard[sender] or -1000) < 120 or now - (compared[p] or -10000) < 3600 then return end
				wHeard[sender] = now
				send("W", sender)
			end)
		end
	elseif ready() then
		compared[pair(("%x"):format(NS.Hash(f[4] or "")))] = GetTime()
	end
	if NS.db and NS.CurGuild() and f[7] and from36(f[8]) < (chanSet(NS.CurGuild()).ts or 0) then
		C_Timer.After(2 + math.random() * 8, function() sendChanSet(NS.CurGuild()) end)
	end
	local db = NS.db
	local theirs = {}
	local limit = NS.Now() + 300
	for name, ts in (f[4] or ""):gmatch("([^;=]+)=(%w+)") do
		local t = from36(ts)
		if t <= limit then theirs[name] = t end
	end
	if not ready() then return end
	local others = NS.Others(NS.CurGuild())
	local want = {}
	for name, ts in pairs(theirs) do
		local c = others[name]
		-- S5: nur Namen, die man kennt (Gildenliste oder schon gespeichert), hoechstens 50 pro Anfrage
		local known = c ~= nil or NS.roster[name] ~= nil
		if #want < 50 and known and NS.ValidName(name) and not db.myChars[name] and (not c or (c.updated or 0) < ts) then
			want[#want + 1] = name
		end
	end
	-- bei einer Pruefsumme nichts aus der (leeren) Liste schliessen: passt sie nicht, kommt die ganze Liste nach
	if not sumHash then
		for name, c in pairs(others) do
			if c.updated and (theirs[name] or 0) < c.updated then scheduleChar(name, false) end
		end
		for name, c in pairs(db.chars) do
			if db.myChars[name] and c.updated and (theirs[name] or 0) < c.updated then scheduleChar(name, true) end
		end
	end
	if #want > 0 then
		-- der Datensatz geht an alle: wonach gerade ein anderer gefragt hat, das kommt von selbst
		C_Timer.After(2 + math.random() * 18, function()
			local now, ask = GetTime(), {}
			for _, name in ipairs(want) do
				local c = others[name]
				if now - (rHeard[name] or -1000) > 60 and (not c or (c.updated or 0) < theirs[name]) then
					rHeard[name] = now
					ask[#ask + 1] = name
				end
			end
			if #ask > 0 then send("R", table.concat(ask, ";")) end
		end)
	end
	-- wer von einem Beruf mehr Rezepte kennt, schickt die Liste
	local theirAll = {}
	local theirCat = {}
	for line, n, nc in (f[5] or ""):gmatch("(%d+):(%d+):?(%d*)") do
		theirAll[tonumber(line)] = tonumber(n)
		theirCat[tonumber(line)] = tonumber(nc) or 0
	end
	for line, ids in pairs(db.all) do
		local nc = 0
		for _ in pairs(db.rcat[line] or {}) do nc = nc + 1 end
		if #ids > (theirAll[line] or 0) or nc > (theirCat[line] or 0) then NS.QueueAll(line, true) end
	end
	-- wer mehr Lehrer Rezepte kennt, schickt sie
	if f[9] then
		-- mehr als der andere, oder gleich viel mit anderem Inhalt: meine Liste schicken
		local theirN, theirH = {}, {}
		for line, n, h in f[9]:gmatch("(%d+):(%d+):?(%x*)") do
			theirN[tonumber(line)] = tonumber(n)
			theirH[tonumber(line)] = h
		end
		for line in pairs(db.trainer or {}) do
			local n, h = NS.TrainerCount(line)
			local tn = theirN[line] or 0
			if n > tn or (n == tn and n > 0 and theirH[line] ~= "" and theirH[line] ~= h) then NS.QueueTrainer(line, true) end
		end
	end
	-- wer den neueren Stand der Gildenbank hat, schickt ihn
	if db.gbank and (db.gbank.updated or 0) > from36(f[6]) then NS.QueueBank(true) end
	-- wer mehr von der Gildenliste kennt, schickt sie
	if blizzPairs() > (tonumber(f[3]) or 0) and not blizzPending then
		blizzPending = true
		C_Timer.After(5 + math.random() * 20, function()
			blizzPending = false
			if GetTime() - blizzSeen > 30 then sendBlizz() end
		end)
	end
end

handlers.A = function(payload)
	local line, list = payload:match("^(%d+)%^(.*)$")
	line = tonumber(line)
	if not line then return end
	allSeen[line] = GetTime()
	local ids, prev = {}, 0
	for d in list:gmatch("[^,]+") do
		prev = prev + from36(d)
		ids[#ids + 1] = prev
	end
	allSeenN[line] = #ids
	NS.MergeAll(line, ids)
end

-- S7: den alten Gildenbank Bestand (G) nehmen die Berufe seit 1.5.0 nicht mehr an, das macht das Addon Gildenbank

handlers.H = function(payload)
	local f = split(payload, "^")
	if not f[3] then return end
	if f[1] == "a" then vAllSeen = GetTime() end
	local h = split(f[2], "~")
	local key, name, zone, fac = tonumber(h[1]), NS.CleanText(h[2], 40), NS.CleanText(h[3], 40), h[6]
	if not key or key <= 0 or key >= 2147483647 or name == "" then return end
	local function pos(v)
		v = tonumber(v)
		return v and v >= 0 and v <= 100 and v or nil
	end
	local info = { n = name, z = zone ~= "" and zone or nil, x = pos(h[4]), y = pos(h[5]), f = (fac == "H" or fac == "A" or fac == "N") and fac or nil, m = tonumber(h[7]) }
	local ids, prev = {}, 0
	for d in f[3]:gmatch("[^,]+") do
		prev = prev + from36(d)
		if prev > 0 and prev < 1000000 then ids[#ids + 1] = prev end
		if #ids >= 200 then break end
	end
	-- von der Gilde: uebernehmen, aber nicht weiterschicken
	NS.MergeVendor(key, info, ids)
end
handlers.J = function(payload)
	local theirs = tonumber(payload)
	if not theirs or vendorCount() <= theirs then return end
	if GetTime() - vAllSent < 600 or GetTime() - vAllSeen < 600 then return end
	C_Timer.After(3 + math.random() * 15, function()
		-- hat in der Zwischenzeit schon jemand alles geschickt, dann nicht nochmal
		if GetTime() - vAllSeen < 60 or InCombatLockdown() then return end
		vAllSent = GetTime()
		sendVendors(nil, "a")
	end)
end
handlers.T = function(payload)
	local f = split(payload, "^")
	local line = tonumber(f[1])
	if not line or not f[3] then return end
	trSeen[line] = GetTime()
	local h = split(f[2], "~")
	local key, name, zone = tonumber(h[1]), h[2], h[3]
	local fac = h[6]
	local info
	name, zone = NS.CleanText(name, 40), NS.CleanText(zone, 40)
	local function pos(v)
		v = tonumber(v)
		return v and v >= 0 and v <= 100 and v or nil
	end
	if key and key > 0 and key < 2147483647 and name ~= "" then
		info = { n = name, z = zone ~= "" and zone or nil, x = pos(h[4]), y = pos(h[5]), f = (fac == "H" or fac == "A" or fac == "N") and fac or nil, m = tonumber(h[7]) }
	else
		key = nil
	end
	local ids, prev = {}, 0
	for d in f[3]:gmatch("[^,]+") do
		prev = prev + from36(d)
		ids[#ids + 1] = prev
	end
	NS.MergeTrainer(line, ids, key, info, true)
end

handlers.K = function(payload)
	local f = split(payload, "^")
	local line = tonumber(f[1])
	if not line then return end
	local map, info = {}, {}
	for i = 2, #f do
		local cat, order, name, list = f[i]:match("^(%d+)~(%-?%d+)~(.-)~(.*)$")
		cat = tonumber(cat)
		if cat then
			name = NS.CleanText(name, 60)
			info[cat] = { n = name ~= "" and name or ("Kategorie " .. cat), o = tonumber(order) or 0 }
			local prev = 0
			for d in list:gmatch("[^,]+") do
				prev = prev + from36(d)
				map[prev] = cat
			end
		end
	end
	local n = 0
	for _ in pairs(map) do n = n + 1 end
	catSeen[line], catSeenN[line] = GetTime(), n
	NS.MergeCats(line, map, info)
end

handlers.R = function(payload)
	if not ready() then return end
	local n = 0
	for name in payload:gmatch("[^;]+") do
		n = n + 1
		if n > 50 then break end
		if charFor(name) then rHeard[name] = GetTime() end
		if charFor(name) then scheduleChar(name, NS.db.myChars[name] ~= nil) end
	end
end

handlers.D = function(payload, sender)
	local name, c = decodeChar(payload)
	if not name then return end
	-- Zeitstempel aus der Zukunft (falsche Uhr oder Absicht) wuerden echte Daten fuer immer blockieren
	if c.updated > NS.Now() + 300 then return end
	local db = NS.db
	if not ready() then return end
	-- nur bei bekannten Chars merken, sonst waechst die Tabelle mit erfundenen Namen
	if charFor(name) then seenData[name] = math.max(seenData[name] or 0, c.updated) end
	-- eigene Chars aendert nur dieser Account selbst. Schickt jemand Neueres fuer einen eigenen Char
	-- (Fehler oder Faelschung), gleich den echten Stand mit noch neuerem Zeitstempel hinterher
	if db.myChars[name] then
		local mc = db.chars[name]
		if mc and mc.updated and c.updated > mc.updated then
			mc.updated = math.max(NS.Now(), c.updated + 1)
			local my = db.myChars[name]
			local g = NS.CurGuild()
			my.sent = my.sent or {}
			-- auch ein nie geteilter Char: sein Name ist durch die Faelschung schon bekannt, also loeschen lassen
			if not my.sent[g] then my.sent[g] = "x" end
			scheduleChar(name, true)
		end
		return
	end
	-- nur Chars speichern, die in diese Gilde gehoeren (Gildenliste oder vom Besitzer so gemeldet)
	if next(NS.roster) and not NS.roster[name] and not (c.inGuild or c.extra or c.linkOnly) then return end
	-- alles, was hier ankommt, gehoert zur Gilde, in der man gerade ist
	local others = NS.Others(NS.CurGuild())
	local old = others[name]
	-- S13: ein Char, der nicht in der Gildenliste steht, kommt nur vom Besitzer selbst (sein Char schickt ihn)
	-- oder ist schon mit demselben Besitzer bekannt. Pro Besitzer hoechstens 20 solche Chars
	if next(NS.roster) and not NS.roster[name] then
		local sc = others[sender]
		local fromOwner = sender == name or (sc ~= nil and c.owner ~= nil and sc.owner == c.owner)
		local known = old ~= nil and old.owner ~= nil and old.owner == c.owner
		if not fromOwner and not known then return end
		if not old then
			local n = 0
			for other, oc in pairs(others) do
				if oc.owner == c.owner and not NS.roster[other] then n = n + 1 end
			end
			if n >= 20 then return end
		end
	end
	-- Obergrenze, damit niemand den Speicher mit erfundenen Namen fuellen kann
	if not old then
		local n = 0
		for _ in pairs(others) do n = n + 1 end
		if n >= 1500 then return end
	end
	if old and (old.updated or 0) >= c.updated then
		if (old.updated or 0) > c.updated then scheduleChar(name) end
		return
	end
	c.lastSeen = NS.Now()
	seenData[name] = c.updated
	others[name] = c
	db.lastSync = NS.Now()
	NS.Later("outputs", 3, NS.QueueOutputs)
	if NS.Later and NS.CheckWatch then NS.Later("watch", 3, NS.CheckWatch) end
	NS.Changed("prof")
end

handlers.U = function(payload)
	local f = split(payload, "^")
	local name = f[1]
	if not NS.ValidName(name) or NS.db.myChars[name] or not ready() then return end
	local prev, new = from36(f[2]), from36(f[3])
	if new > NS.Now() + 300 then return end
	local others = NS.Others(NS.CurGuild())
	local old = others[name]
	-- unbekannte Namen (nicht gespeichert, nicht in der Gildenliste): nicht merken und nicht danach fragen
	if not old and next(NS.roster) and not NS.roster[name] then return end
	if old then seenData[name] = math.max(seenData[name] or 0, new) end
	if not old or (old.updated or 0) ~= prev then
		-- anderer Stand als der, auf dem die Aenderung aufbaut: ganzen Datensatz holen
		if not old or (old.updated or 0) < new then
			C_Timer.After(1 + math.random() * 3, function() send("R", name) end)
		end
		return
	end
	for part in (f[4] or ""):gmatch("[^;]+") do
		local line, rank, max, list = part:match("^(%d+)%.(%d+)%.(%d+)%.(.*)$")
		line = tonumber(line)
		if line and NS.VALID_LINE[line] then
			old.profs = old.profs or {}
			local p = old.profs[line] or { recipes = {} }
			p.rank, p.max = tonumber(rank), tonumber(max)
			local have = {}
			for _, id in ipairs(p.recipes) do have[id] = true end
			for d in list:gmatch("[^,]+") do
				local id = from36(d)
				if id > 0 and not have[id] and #p.recipes < 800 then
					have[id] = true
					p.recipes[#p.recipes + 1] = id
				end
			end
			table.sort(p.recipes)
			old.profs[line] = p
		end
	end
	old.updated, old.lastSeen = new, NS.Now()
	NS.db.lastSync = NS.Now()
	NS.Later("outputs", 3, NS.QueueOutputs)
	if NS.Later and NS.CheckWatch then NS.Later("watch", 3, NS.CheckWatch) end
	NS.Changed("prof")
end

handlers.B = function(payload)
	blizzSeen = GetTime()
	if not ready() then return end
	local blizz = NS.Blizz(NS.CurGuild())
	local now, changed = NS.Now(), false
	for rawName, lines in payload:gmatch("([^;:]+):([%d,]+)") do
		-- nur Leute aus der Gildenliste und echte Berufe, das wird gespeichert
		local name = NS.ValidName(rawName) and (NS.roster[rawName] or not next(NS.roster)) and rawName or nil
		local b = name and blizz[name]
		if name then
		if not b then
			b = { profs = {} }
			blizz[name] = b
		end
		for digits in lines:gmatch("%d+") do
			local line = tonumber(digits)
			if NS.VALID_LINE[line] and not b.profs[line] then
				b.profs[line] = now
				changed = true
			end
		end
		b.seen = b.seen or now
		end
	end
	if changed then NS.Changed("prof") end
end

-- vollstaendige Nachricht an die passende Verarbeitung
local function dispatch(kind, payload, sender)
	if handlers[kind] then handlers[kind](payload, sender) end
end
-- fuer die Testwelt: ein Stueck wie aus dem Gildenkanal
function NS.OnCommMessage(text, sender)
	if comm then comm.Receive(text, sender, "GUILD") end
end

------------------------------------------------------------
-- Versteckter Kanal pro Gilde: ein Char ausserhalb der Gilde meldet sich dort alle 5 Minuten als online.
-- Kommt nichts mehr, gilt er als offline. Geschickt wird nur die Kennung (pro Gilde verschieden), sonst nichts
------------------------------------------------------------
local PING_EVERY, PING_TIMEOUT = 300, 420
local pinged = {}     -- Kennung -> { name, t } fuer die Gilde, in der man gerade ist
local chans = {}      -- Gilde -> Kanalname, in denen man drin ist
-- Kanalname aus der Gilde, dazu eine Nummer, die ein Offizier im Notfall erhoehen kann (zb wenn jemand
-- Fremdes den Kanal uebernommen hat). Alle wechseln dann von selbst in den neuen Kanal
function chanSet(g)
	NS.db.chanN = NS.db.chanN or {}
	return NS.db.chanN[g] or { n = 0, ts = 0 }
end
local function chanName(g)
	local n = chanSet(g).n or 0
	-- mit dem blossen Gildennamen (wie vor 1.5.0), alte Versionen sind so im selben Kanal
	return ("KeineZeitPing%x"):format(NS.Hash(NS.GuildNameOf(g))) .. (n > 0 and ("x" .. n) or "")
end
-- nur vom Gildenmeister oder dem Rang direkt darunter annehmen (laut Gildenliste)
local function highRank(name)
	local r = NS.roster[name]
	return r ~= nil and r.rank ~= nil and r.rank <= 1
end
function sendChanSet(g)
	local c = chanSet(g)
	if (c.ts or 0) > 0 then send("N", table.concat({ to36(c.n), to36(c.ts), c.by or "" }, "^")) end
end
function NS.NewPingChannel()
	local g = NS.CurGuild()
	if not g or not NS.CanOfficer() then return end
	local c = chanSet(g)
	NS.db.chanN[g] = { n = (c.n or 0) + 1, ts = NS.Now(), by = NS.Me() }
	sendChanSet(g)
	NS.UpdateChannels()
	print(NS.CHAT_PROF .. L.CHAN_NEW:format(NS.db.chanN[g].n))
end
handlers.N = function(payload, sender)
	local f = split(payload, "^")
	local g = NS.CurGuild()
	if not g then return end
	local n, ts = from36(f[1]), from36(f[2])
	local c = chanSet(g)
	-- S6: der Rang zaehlt am echten Absender, die Nummer steigt nur wenig
	if ts <= (c.ts or 0) or ts > NS.Now() + 300 or not highRank(sender) then return end
	if n <= (c.n or 0) or n > (c.n or 0) + 3 then return end
	NS.db.chanN[g] = { n = n, ts = ts, by = sender }
	NS.UpdateChannels()
end
local function chanId(name)
	local id = GetChannelName and GetChannelName(name)
	if type(id) == "number" and id > 0 then return id end
end
local function isOurs(name)
	return type(name) == "string" and not NS.Secret(name) and name:lower():find("keinezeitping", 1, true) ~= nil
end
function NS.PingOnline(owner)
	local p = owner and pinged[owner]
	if p and GetTime() - p.t < PING_TIMEOUT then return p.name end
end
-- in welche Kanaele: die eigene Gilde zum Zuhoeren, dazu jede Gilde, bei der dieser Char anfluesterbar ist,
-- ohne dort Mitglied zu sein (dort meldet er sich)
local function wanted()
	local out, cur = {}, NS.CurGuild()
	if cur then out[cur] = "listen" end
	local my = NS.db.myChars[NS.Me()]
	if my then
		for g, on in pairs(my.links or {}) do
			if on and g ~= cur then out[g] = "announce" end
		end
		for g, on in pairs(my.guilds or {}) do
			if on and g ~= cur then out[g] = "announce" end
		end
	end
	return out
end
local function hideChan(name)
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local f = _G["ChatFrame" .. i]
		if f and ChatFrame_RemoveChannel then pcall(ChatFrame_RemoveChannel, f, name) end
	end
end
-- Wie bei Nauticus und dem Leveling Guide: Addon Nachrichten in einen Kanal lehnt das Spiel ab, darum geht
-- eine kurze Chat Zeile mit Kennzeichen raus. Die darf das Spiel nur bei einem Tastendruck oder Klick senden,
-- also wird gesammelt und beim naechsten Tastendruck geschickt (hoechstens eine Zeile, mindestens 3 Sekunden Abstand)
local TAG = "KeineZeitGP1 "
local pq, lastSend = {}, 0
local function sendPing(kind)
	if not NS.db or not NS.db.multiGuild or NS.demoWorld then return end
	for g, mode in pairs(wanted()) do
		local name = chans[g]
		-- melden nur, wo man nicht Mitglied ist (in der eigenen Gilde sieht man es an der Gildenliste)
		if name and (mode == "announce" or kind == "Q") then
			local text = TAG .. kind .. NS.OwnerFor(g)
			local dup = false
			for _, e in ipairs(pq) do if e.text == text and e.chan == name then dup = true break end end
			if not dup then pq[#pq + 1] = { text = text, chan = name, t = GetTime() } end
		end
	end
end
local function drain()
	if #pq == 0 then return end
	local now = GetTime()
	if now - lastSend < 3 then return end
	if InCombatLockdown and InCombatLockdown() then return end
	if NS.Call("C_ChatInfo.InChatMessagingLockdown") == true then return end
	-- was laenger als 5 Minuten wartet, ist veraltet
	while pq[1] and now - pq[1].t > 300 do table.remove(pq, 1) end
	local e = table.remove(pq, 1)
	if not e then return end
	local id = chanId(e.chan)
	if not id then return end
	lastSend = now
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	if send then pcall(send, e.text, "CHANNEL", nil, id) end
end
-- Tastendruck und Klick in die Welt: dann darf gesendet werden. Tasten gehen dabei ganz normal weiter
local hw = CreateFrame("Frame", nil, UIParent)
local function setupKeys()
	if hw.ready or (InCombatLockdown and InCombatLockdown()) then return end
	if not (hw.SetPropagateKeyboardInput and hw.EnableKeyboard) then return end
	local ok = pcall(hw.SetPropagateKeyboardInput, hw, true)
	if not ok or (hw.GetPropagateKeyboardInput and not hw:GetPropagateKeyboardInput()) then return end
	hw:SetScript("OnKeyDown", function() pcall(drain) end)
	pcall(hw.EnableKeyboard, hw, true)
	hw.ready = true
end
if WorldFrame and WorldFrame.HookScript then WorldFrame:HookScript("OnMouseDown", function() pcall(drain) end) end
function NS.UpdateChannels()
	if not NS.db or not NS.db.multiGuild then return end
	local want = wanted()
	local join = JoinTemporaryChannel or JoinChannelByName
	for g in pairs(want) do
		local name = chanName(g)
		-- neue Nummer: alten Kanal verlassen
		if chans[g] and chans[g] ~= name and chanId(chans[g]) and LeaveChannelByName then pcall(LeaveChannelByName, chans[g]) end
		if not chanId(name) and join then pcall(join, name) end
		chans[g] = name
		C_Timer.After(3, function()
			hideChan(name)
			-- hat der Beitritt nicht geklappt (meist schon 10 Kanaele), einmal sagen warum
			if not chanId(name) and not NS.chanWarned then
				NS.chanWarned = true
				print(NS.CHAT_PROF .. L.CHAN_FULL)
			end
		end)
	end
	-- Kanaele, die man nicht mehr braucht, verlassen
	for g, name in pairs(chans) do
		if not want[g] then
			if chanId(name) and LeaveChannelByName then pcall(LeaveChannelByName, name) end
			chans[g] = nil
		end
	end
	-- gleich melden und fragen, wer da ist
	C_Timer.After(5, function() sendPing("O") sendPing("Q") end)
end
local function onPing(text, sender)
	local kind, owner = text:match("^([OQF])(%w+)$")
	if not kind then return end
	-- die Kennung ist pro Gilde verschieden, darum vermischt sich nichts, egal aus welchem Kanal es kommt.
	-- Online und offline gilt nur von einem Char, den sein Besitzer selbst als seinen Twink gemeldet hat.
	-- Sonst koennte sich ein Fremder im Kanal als Twink ausgeben und bekaeme die Fluesternachricht
	if kind ~= "Q" then
		local c = NS.Others(NS.CurGuild())[sender]
		if not c or c.owner ~= owner then return end
	end
	if kind == "O" then
		pinged[owner] = { name = sender, t = GetTime() }
		NS.Changed()
	elseif kind == "F" then
		pinged[owner] = nil
		NS.Changed()
	elseif kind == "Q" then
		C_Timer.After(1 + math.random() * 4, function() sendPing("O") end)
	end
end
-- Kanal Meldungen nicht im Chat zeigen
if ChatFrame_AddMessageEventFilter then
	local function filter(_, _, _, _, _, chanStr, _, _, _, _, chanBase)
		return isOurs(chanBase) or isOurs(chanStr)
	end
	for _, e in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER",
		"CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE" }) do
		pcall(ChatFrame_AddMessageEventFilter, e, filter)
	end
end

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event, prefix, text, channel, sender, ...)
	if event == "CHAT_MSG_CHANNEL" then
		-- Reihenfolge hier: Text, Absender, Sprache, Kanal, ..., Kanalname (9.)
		local msg, from, chanBase = prefix, text, select(5, ...)
		if NS.Secret(chanBase) or not isOurs(chanBase) then return end
		if type(msg) ~= "string" or type(from) ~= "string" or NS.Secret(msg) or NS.Secret(from) then return end
		if msg:sub(1, #TAG) ~= TAG then return end
		from = NS.Short(from)
		if from == NS.Me() then return end
		pcall(onPing, msg:sub(#TAG + 1), from)
		return
	elseif event == "PLAYER_REGEN_ENABLED" then
		setupKeys()
		return
	end
end)

function NS.StartComm()
	comm = comm or NS.NewComm(PREFIX, dispatch)
	-- F2: nach einer Einfuehrung einmal abgleichen, waehrend der Einfuehrung kam nichts an
	if NS.OnTourEnd and not NS.profTourHook then
		NS.profTourHook = true
		NS.OnTourEnd(function() if ready() then sendSummary(true) end end)
	end
	C_Timer.After(90, function() if NS.AskVendors then NS.AskVendors() end end)
	pcall(ev.RegisterEvent, ev, "CHAT_MSG_CHANNEL")
	pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
	setupKeys()
	-- versteckte Kanaele: beitreten, dann alle 5 Minuten melden
	C_Timer.After(20, function()
		NS.UpdateChannels()
		local function ping()
			C_Timer.After(PING_EVERY, function()
				pcall(sendPing, "O")
				ping()
			end)
		end
		ping()
	end)
	-- nach dem Einloggen melden, danach regelmaessig, leicht versetzt
	C_Timer.After(12 + math.random() * 6, sendSummary)
	local function loop()
		C_Timer.After(SYNC_EVERY + math.random(0, 120), function()
			-- in Dungeons und Raids pausiert der regelmaessige Abgleich
			if not (NS.InInstance and NS.InInstance()) then pcall(sendSummary) end
			loop()
		end)
	end
	loop()
end
