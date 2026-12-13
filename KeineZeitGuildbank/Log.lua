-- Keine Zeit Guildbank: Protokoll der Gildenbank sammeln und teilen, pro Gilde getrennt
-- L = neue Protokoll Eintraege eines Fachs (oder Gold), fortlaufend nummeriert
local G = KeineZeitGuild
if not G or not G.Bank or not G.Bank.Send then return end
local GB, L = G.Bank, G.L
local to36, from36, clean, same = GB.to36, GB.from36, GB.clean, GB.Same

local GOLD = "g"           -- Schluessel fuer das Gold Protokoll
local KEEP = 3000          -- so viele Eintraege pro Fach bleiben gespeichert
local PER_MSG = 40         -- Eintraege pro Nachricht beim Abgleich
local INTERACTION_BANK = 10

local function num(v) return type(v) == "number" and not G.Secret(v) end
local function str(v) return type(v) == "string" and not G.Secret(v) and v ~= "" end
local function split(s, sep)
	local out = {}
	for part in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = part end
	return out
end

------------------------------------------------------------
-- Speicher: pro Fach (und Gold) eine fortlaufende Liste
------------------------------------------------------------
-- pro Gilde ein eigenes Protokoll. Ohne Angabe die Gilde, in der man gerade ist (lesen und teilen)
local function logDB(g)
	local db = KeineZeitGuildbankDB
	g = g or GB.Guild() or "?"
	db.logs = db.logs or {}
	db.logs[g] = db.logs[g] or {}
	return db.logs[g]
end
GB.LogDB = logDB
local function tabLog(key, g)
	local lg = logDB(g)
	key = tostring(key)
	lg[key] = lg[key] or { seq = 0, first = 1, e = {} }
	return lg[key]
end
GB.TabLog = tabLog
function GB.LogKeys(g)
	local out = {}
	for k in pairs(logDB(g)) do out[#out + 1] = k end
	return out
end
-- Eintraege aelter als 90 Tage werden zu Tagessummen (rein und raus), damit die Datei klein bleibt
local KEEP_DAYS = 90
local IN_K = { deposit = true }
local OUT_K = { withdraw = true, repair = true, withdrawForTab = true, buyTab = true }
local function prune(tl)
	local limit = G.Now() - KEEP_DAYS * 86400
	while tl.first <= tl.seq do
		local e = tl.e[tl.first]
		local old = e and (e.t or 0) < limit
		if not old and tl.seq - tl.first + 1 <= KEEP then break end
		if e and e.k ~= "gap" then
			local day = date("%Y-%m-%d", e.t or 0)
			tl.old = tl.old or {}
			local d = tl.old[day] or { i = 0, o = 0 }
			if IN_K[e.k] then d.i = d.i + (e.c or 0) elseif OUT_K[e.k] then d.o = d.o + (e.c or 0) end
			tl.old[day] = d
		end
		tl.e[tl.first] = nil
		tl.first = tl.first + 1
	end
	GB.logVersion = (GB.logVersion or 0) + 1
end
local function sig(e) return (e.k or "") .. "|" .. (e.n or "") .. "|" .. (e.i or 0) .. "|" .. (e.c or 0) end
-- gleich: gleicher Inhalt und hoechstens 2 Stunden auseinander (das Spiel nennt die Zeit nur grob)
local function sameE(a, b)
	return sig(a) == sig(b) and math.abs((a.t or 0) - (b.t or 0)) <= 7200
end

-- neues Fenster aus dem Spiel (aeltester zuerst) an das Gespeicherte haengen.
-- Gesucht wird die groesste Ueberlappung: Ende vom Gespeicherten gleich Anfang vom Fenster
local function merge(key, window)
	local tl = tabLog(key)
	local n = #window
	local have = tl.seq > 0 and (tl.seq - tl.first + 1) or 0
	local best = 0
	for k = math.min(n, have), 1, -1 do
		local ok = true
		for j = 1, k do
			local se = tl.e[tl.seq - k + j]
			if not se or not sameE(se, window[j]) then ok = false break end
		end
		if ok then best = k break end
	end
	-- S16: was man selbst am Bankier gesehen hat, gilt als bestaetigt
	for j = 1, best do
		local se = tl.e[tl.seq - best + j]
		if se then se.src = nil end
	end
	local start = tl.seq + 1
	-- volles Fenster vom Spiel (25) ohne Ueberlappung: dazwischen fehlen vermutlich Eintraege
	if have > 0 and best == 0 and n >= 25 then
		tl.seq = tl.seq + 1
		tl.e[tl.seq] = { k = "gap", n = "", c = 0, t = window[1].t }
	end
	for j = best + 1, n do
		tl.seq = tl.seq + 1
		tl.e[tl.seq] = window[j]
	end
	prune(tl)
	return start, tl.seq
end
GB.MergeLog = merge

------------------------------------------------------------
-- Teilen
------------------------------------------------------------
local function encodeEntry(e)
	return table.concat({ clean(e.k), clean(e.n), to36(e.i), to36(e.c), to36(e.t) }, "~")
end
local function decodeEntry(s)
	local p = split(s, "~")
	if #p < 5 or p[1] == "" then return nil end
	if not p[1]:match("^%a+$") then return nil end
	local e = { k = p[1], n = G.CleanText(p[2], 48), i = from36(p[3]), c = from36(p[4]), t = from36(p[5]) }
	if e.i == 0 then e.i = nil end
	if e.t > G.Now() + 3600 then e.t = G.Now() end
	return e
end
local function offKey(key) return key ~= GOLD and GB.IsOffTab(GB.Guild(), key) end
local function sendRange(key, from, to)
	local chan = offKey(key) and "OFFICER" or "GUILD"
	if chan == "OFFICER" and not G.CanOfficer() then return end
	local tl = tabLog(key)
	from = math.max(from, tl.first)
	while from <= to do
		local stop = math.min(to, from + PER_MSG - 1)
		local parts = {}
		for s = from, stop do
			if tl.e[s] then parts[#parts + 1] = encodeEntry(tl.e[s]) end
		end
		GB.Send("L", table.concat({ tostring(key), to36(from), table.concat(parts, ";") }, "^"), chan)
		from = stop + 1
	end
end

-- Empfangene Eintraege einsortieren. Jeder Spieler nummeriert selbst, darum zaehlt der Inhalt:
-- liegt der Anfang der Lieferung schon im eigenen Protokoll und reicht bis an dessen Ende, wird nur der Rest angehaengt.
-- Komplett Bekanntes faellt weg. Passt nichts, wird nur angehaengt, was nicht aelter ist als das eigene Ende
local LOOK_BACK = 400
local function mergeIn(key, window)
	local tl = tabLog(key)
	local n = #window
	if n == 0 then return false end
	local have = tl.seq > 0 and (tl.seq - tl.first + 1) or 0
	local skip = nil
	if have > 0 then
		local from = math.max(tl.first, tl.seq - LOOK_BACK)
		for p = tl.seq, from, -1 do
			local m = 0
			while m < n and p + m <= tl.seq do
				local se = tl.e[p + m]
				if not se or not sameE(se, window[m + 1]) then break end
				m = m + 1
			end
			if m == n then return false end                     -- alles schon bekannt
			if m > 0 and p + m - 1 == tl.seq then skip = m break end -- Anfang passt ans Ende
		end
		if not skip then
			local last = tl.e[tl.seq]
			-- ohne Ueberlappung nur Neueres anhaengen (Zeit vom Spiel nur auf die Stunde, darum 2 Stunden Spielraum)
			if last and (window[1].t or 0) < (last.t or 0) - 7200 then return false end
			skip = 0
		end
	else
		skip = 0
		if tl.seq == 0 then tl.first = 1 end
	end
	for j = skip + 1, n do
		tl.seq = tl.seq + 1
		tl.e[tl.seq] = window[j]
	end
	prune(tl)
	return n > skip
end
GB.MergeIn = mergeIn

local heardLog = {}   -- pro Fach: neueste Zeit, die schon jemand geschickt hat
local lastBroad = {}  -- pro Fach: Zeit des aeltesten Eintrags, der zuletzt an alle ging (von mir oder jemand anderem), und wann
local function lastT(tl) local e = tl.e[tl.seq] return e and e.t or 0 end
GB.Handlers.L = function(sender, payload, chan)
	local f = split(payload, "^")
	if #f < 3 or f[1] == "" then return end
	local key = f[1]
	-- nur Faecher 1 bis 8 und Gold, und ohne Gilde gar nichts
	if not GB.Guild() then return end
	if key ~= GOLD and not (tonumber(key) and tonumber(key) >= 1 and tonumber(key) <= 8) then return end
	if offKey(key) and chan ~= "OFFICER" then return end
	local window = {}
	for _, part in ipairs(f[3] ~= "" and split(f[3], ";") or {}) do
		local e = decodeEntry(part)
		-- S16: merken, von wem der Eintrag kam (geht nicht weiter, beim Weitergeben zaehlt der Inhalt)
		if e and #window < 60 then
			e.src = sender
			window[#window + 1] = e
		end
	end
	if window[#window] and (window[#window].t or 0) > (heardLog[key] or 0) then heardLog[key] = window[#window].t end
	if window[1] then
		local lb = lastBroad[key]
		if not lb or GetTime() - lb.at > 60 or (window[1].t or 0) <= lb.from then lastBroad[key] = { from = window[1].t or 0, at = GetTime() } end
	end
	if mergeIn(key, window) then G.Changed("bank") end
end

-- im Hallo: pro Fach die Zeit des neuesten Eintrags
GB.HelloParts[#GB.HelloParts + 1] = function()
	local out = {}
	for k, tl in pairs(logDB()) do
		if tl.seq > 0 and not tl.test and not offKey(k) then out[#out + 1] = k .. ":" .. to36(lastT(tl)) end
	end
	return table.concat(out, ",")
end
-- wer Neueres hat, schickt alles ab der Zeit, die der andere zuletzt hat (hoechstens 500 Eintraege)
-- Was gerade erst an alle ging (oder noch in der Schlange steckt), deckt auch spaetere Nachzuegler ab.
-- Ohne das schickte jeder neue Spieler, der sich meldet, den ganzen Verlauf nochmal an alle
GB.OnHello[#GB.OnHello + 1] = function(digest)
	local theirs = {}
	for _, part in ipairs(split(digest, ",")) do
		local k, s = part:match("^(%w+):(%w+)$")
		if k then theirs[k] = from36(s) end
	end
	local back = false
	-- ab welchem Eintrag der andere etwas braucht: ab seiner letzten Zeit mit einer Stunde Ueberlappung,
	-- damit er sauber anschliessen kann, hoechstens 500 Eintraege
	local function fromFor(tl, t)
		local from = math.max(tl.first, tl.seq - 499)
		if t > 0 then
			for sq = tl.seq, tl.first, -1 do
				local e = tl.e[sq]
				if e and (e.t or 0) < t - 3600 then from = math.max(from, sq) break end
			end
		end
		return from
	end
	-- deckt etwas, das in der letzten Minute an alle ging, das schon ab? (laenger nicht: wer offline war,
	-- hat es verpasst und braucht es wirklich)
	local function covered(k, tl, from)
		local lb, fe = lastBroad[k], tl.e[from]
		return lb ~= nil and GetTime() - lb.at < 60 and fe ~= nil and lb.from <= (fe.t or 0)
	end
	for k, tl in pairs(logDB()) do
		local t = theirs[k] or 0
		local mine = lastT(tl)
		if tl.seq > 0 and mine > t + 3600 and not tl.test and not offKey(k) and not covered(k, tl, fromFor(tl, t)) then
			heardLog[k] = t
			GB.Later(function()
				-- hat schon jemand anderes geschickt, nicht nochmal
				if (heardLog[k] or 0) >= mine - 3600 then return end
				local from = fromFor(tl, t)
				if covered(k, tl, from) then return end
				heardLog[k] = mine
				local fe = tl.e[from]
				lastBroad[k] = { from = fe and fe.t or 0, at = GetTime() }
				sendRange(k, from, tl.seq)
			end)
		end
	end
	for k, s in pairs(theirs) do
		if s > lastT(tabLog(k)) + 3600 then back = true end
	end
	return back
end

------------------------------------------------------------
-- Protokoll lesen, wenn die Bank offen ist
------------------------------------------------------------
local function ago(y, m, d, h)
	return ((tonumber(y) or 0) * 365 + (tonumber(m) or 0) * 30 + (tonumber(d) or 0)) * 86400 + (tonumber(h) or 0) * 3600
end
function GB.ReadLog()
	if not GB.IsOpen() then return end
	local now = G.Now()
	local tabs = G.Call("GetNumGuildBankTabs")
	local any = false
	for t = 1, (num(tabs) and tabs or 0) do
		local n = G.Call("GetNumGuildBankTransactions", t)
		if num(n) and n > 0 then
			local w = {}
			for i = 1, n do
				local typ, name, link, count, _, _, y, m, d, h = G.Call("GetGuildBankTransaction", t, i)
				if str(typ) then
					local id = str(link) and tonumber(link:match("item:(%d+)")) or nil
					w[#w + 1] = { k = typ, n = str(name) and name or "?", i = id, c = num(count) and count or 1, t = now - ago(y, m, d, h) }
				end
			end
			local from, to = merge(t, w)
			if to >= from then
				any = true
				sendRange(t, from, to)
			end
		end
	end
	local n = G.Call("GetNumGuildBankMoneyTransactions")
	if num(n) and n > 0 then
		local w = {}
		for i = 1, n do
			local typ, name, amount, y, m, d, h = G.Call("GetGuildBankMoneyTransaction", i)
			if str(typ) then
				w[#w + 1] = { k = typ, n = str(name) and name or "?", c = num(amount) and amount or 0, t = now - ago(y, m, d, h) }
			end
		end
		local from, to = merge(GOLD, w)
		if to >= from then
			any = true
			sendRange(GOLD, from, to)
		end
	end
	if any then G.Changed() end
end

------------------------------------------------------------
-- Ausgabe erkennen: Handel und Post an jemanden mit offenem Ticket
------------------------------------------------------------
-- items = { [itemID] = Anzahl }, money in Kupfer

-- frueher gab es nur ein Protokoll: der Gilde zuordnen, von der der Bestand stammt
function GB.MigrateLog()
	local db = KeineZeitGuildbankDB
	if db and type(db.log) == "table" then
		local g
		for name in pairs(db.banks or {}) do g = g or name end
		if g then
			db.logs = db.logs or {}
			db.logs[g] = db.logs[g] or db.log
		end
		db.log = nil
	end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "GUILDBANKFRAME_OPENED", "GUILDBANKLOG_UPDATE" }) do
	pcall(ev.RegisterEvent, ev, e)
end
local readPending = false
local function queryLogs()
	local tabs = G.Call("GetNumGuildBankTabs")
	for t = 1, (num(tabs) and tabs or 0) do G.Call("QueryGuildBankLog", t) end
	G.Call("QueryGuildBankLog", (MAX_GUILDBANK_TABS or 6) + 1)   -- das Gold Protokoll haengt hinter dem letzten Fach
end
ev:SetScript("OnEvent", function(_, event, a1)
	if event == "ADDON_LOADED" then

		return
	end
	if (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and a1 == INTERACTION_BANK) or event == "GUILDBANKFRAME_OPENED" then
		C_Timer.After(2, queryLogs)
	elseif event == "GUILDBANKLOG_UPDATE" then
		if readPending then return end
		readPending = true
		C_Timer.After(1.5, function()
			readPending = false
			GB.ReadLog()
		end)
	end
end)
