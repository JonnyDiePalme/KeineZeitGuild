-- Keine Zeit Guild: gemeinsamer Datenaustausch fuer alle Teile (Berufe, Gildenbank ...)
-- Lange Nachrichten gehen in Stuecken raus. Format pro Stueck: Art, Nummer, Stueck, Anzahl, Inhalt
-- Eine Warteschlange fuer alle Teile, damit das Spiel nicht bremst: zuerst zuegig, dann eine pro Sekunde
local NS = KeineZeitGuild

local CHUNK = 200
local MAX_PARTS = 200       -- mehr Stuecke nimmt niemand an
local KEEP_HALF = 120       -- halb angekommene Nachrichten nach 2 Minuten wegwerfen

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
NS.to36 = to36
NS.from36 = function(s) return tonumber(s or "", 36) or 0 end

------------------------------------------------------------
-- Senden
------------------------------------------------------------
local queue, running, fails = {}, false, 0
-- Anzeige "Abgleich laeuft": etwas in der Schlange oder gerade etwas angekommen
local lastAct = -100
-- wie viele Stuecke noch warten
function NS.CommQueue() return #queue end
-- steht eine Nachricht mit diesem key noch ganz in der Schlange?
function NS.CommHas(prefix, key)
	for _, q in ipairs(queue) do if q.first and q.key == key and q.prefix == prefix then return true end end
	return false
end
function NS.CommBusy() return #queue > 0 or GetTime() - lastAct < 2 end
local busyShown = false
local function busyCheck()
	local b = NS.CommBusy()
	if b ~= busyShown then
		busyShown = b
		NS.Changed()
	end
	if b then C_Timer.After(1.5, busyCheck) end
end
local function activity()
	lastAct = GetTime()
	if not busyShown then busyCheck() end
end
local burst, burstT = 0, 0
local msgSeq = 0
-- in einem Dungeon oder Raid
local function inInstance()
	local ok, inside, kind = pcall(IsInInstance)
	return ok and inside and (kind == "party" or kind == "raid")
end
-- Vorrang fuers Spiel (Meldung Sascha 30.12.2026: Fluestern kam beim Einladen in den Raid erst nach 2 Minuten an):
-- in den ersten 3 Minuten nach dem Einloggen, solange sich eine Gruppe zusammenstellt und waehrend man fluestert
NS.loginHold = 180
local start, whisT, whis0, formT = GetTime(), -100, -100, -100
local prio = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "GROUP_ROSTER_UPDATE" }) do pcall(prio.RegisterEvent, prio, e) end
prio:SetScript("OnEvent", function(_, event)
	local now = GetTime()
	if event == "GROUP_ROSTER_UPDATE" then
		if IsInGroup() then formT = now end
		return
	elseif event == "PLAYER_LOGIN" then
		start = now
		return
	end
	if now - whisT > 15 then whis0 = now end
	whisT = now
end)
local function early() return GetTime() - start < NS.loginHold end
local function forming() return GetTime() - formT < 60 and IsInGroup() == true end
local function hold()
	local now = GetTime()
	-- bei langen Gespraechen geht es nach 3 Minuten trotzdem weiter
	return early() or forming() or (now - whisT < 15 and now - whis0 < 180)
end
-- im Dungeon oder Raid, gerade eingeloggt oder die Gruppe wird gebaut: alles, was Zeit hat, wartet
NS.InInstance = function() return inInstance() or early() or forming() end
-- wie viel gerade von den anderen kommt: Nachrichten der letzten rund 10 Sekunden
local heard, heardT = 0, 0
local function ear(n)
	local now = GetTime()
	heard = heard * math.exp((heardT - now) / 10) + n
	heardT = now
	return heard
end
-- Zaehler der letzten Sitzung, zum Nachsehen in den gespeicherten Daten: bekommen, geschickt, hoechster Stand in 10 Sekunden
local count
local function tally(what)
	if not count and NS.gdb then
		count = { t = NS.Now(), got = 0, sent = 0, peak = 0 }
		NS.gdb.traffic = count
	end
	if not count then return end
	count[what] = count[what] + 1
	if heard > count.peak then count.peak, count.peakT = math.floor(heard), NS.Now() end
end
local function pump()
	local e = queue[1]
	if not e then
		running = false
		return
	end
	local delay = 0.35
	-- P1: eine Nachricht, die noch gar nicht angefangen hat und inzwischen ueberfluessig ist, faellt ganz weg
	if e.stale and e.first then
		local ok, gone = pcall(e.stale)
		if ok and gone then
			local id = e.msg
			for i = #queue, 1, -1 do
				if queue[i].msg == id then table.remove(queue, i) end
			end
			C_Timer.After(0.05, pump)
			return
		end
	end
	-- im Kampf gar nichts, in Dungeons und Raids nur kleine Nachrichten. Der Rest wartet
	local wait, pause = InCombatLockdown and InCombatLockdown(), 2
	local small = inInstance()
	-- eine grosse Nachricht faengt nicht an, solange das Spiel Vorrang hat oder die anderen schon viel schicken
	-- (dafuer hoechstens 2 Minuten). Was angefangen hat, geht fertig raus
	if not small and e.first and not e.small then
		if hold() then
			small = true
		elseif ear(0) > 12 then
			e.wait = e.wait or GetTime()
			small = GetTime() - e.wait < 120
			pause = 1 + math.random() * 4
		end
	end
	if not wait and small then
		wait = true
		for i, q in ipairs(queue) do
			if q.small then
				if i > 1 then table.remove(queue, i) table.insert(queue, 1, q) end
				wait = false
				break
			end
		end
		e = queue[1]
	end
	if wait then
		C_Timer.After(pause, pump)
		return
	end
	if not IsInGuild() then
		wipe(queue)
		running = false
		return
	elseif NS.Call("C_ChatInfo.InChatMessagingLockdown") == true then
		delay = 5
	else
		-- ein Fehler beim Aufruf zaehlt als nicht gesendet (frueher galt er als gesendet und das Stueck fehlte)
		local fn = C_ChatInfo and C_ChatInfo.SendAddonMessage
		local okCall, res = false, nil
		if fn then okCall, res = pcall(fn, e.prefix, e.text, e.chan, e.target) end
		if okCall and (res == nil or res == 0 or res == true) then
			table.remove(queue, 1)
			tally("sent")
			fails = 0
			-- die ersten fuenf zuegig, danach gut eine pro Sekunde, so bremst das Spiel nicht
			local now = GetTime()
			if now - burstT > 10 then burst = 0 end
			burstT, burst = now, burst + 1
			if burst > 5 then delay = 1.2 end
		else
			fails = fails + 1
			delay = 3
			if fails > 10 then
				-- gebremst und es geht nicht weiter: die ganze Nachricht verwerfen, ein halbes Stueck nuetzt keinem
				local id = e.msg
				for i = #queue, 1, -1 do
					if queue[i].msg == id then table.remove(queue, i) end
				end
				fails = 0
			end
		end
	end
	C_Timer.After(delay, pump)
end

------------------------------------------------------------
-- Gildenliste fuer die Pruefungen beim Empfang: wer ist in der Gilde und mit welchem Rang (0 = Gildenleitung).
-- Leer, solange das Spiel die Liste noch nicht geliefert hat
------------------------------------------------------------
local ranks, rosterN, rosterDue = {}, 0, false
local function readRoster()
	rosterDue = false
	local n = NS.Call("GetNumGuildMembers")
	if type(n) ~= "number" or NS.Secret(n) or n == 0 then return end
	local r, c = {}, 0
	for i = 1, n do
		local name, _, rank = NS.Call("GetGuildRosterInfo", i)
		if type(name) == "string" and not NS.Secret(name) and type(rank) == "number" and not NS.Secret(rank) then
			r[NS.Short(name)] = rank
			c = c + 1
		end
	end
	if c > 0 then ranks, rosterN = r, c end
end
local rev = CreateFrame("Frame")
rev:RegisterEvent("GUILD_ROSTER_UPDATE")
rev:RegisterEvent("PLAYER_GUILD_UPDATE")
rev:SetScript("OnEvent", function()
	if rosterDue then return end
	rosterDue = true
	C_Timer.After(1, readRoster)
end)
-- Rang laut Gildenliste, nil wenn nicht drin oder die Liste noch fehlt
function NS.GuildRank(name)
	if type(name) ~= "string" then return nil end
	if rosterN == 0 then readRoster() end
	return ranks[NS.Short(name)]
end
function NS.RosterReady()
	if rosterN == 0 then readRoster() end
	return rosterN > 0
end
-- Gildenleitung oder der Rang direkt darunter
function NS.IsHighRank(name)
	local r = NS.GuildRank(name)
	return r ~= nil and r <= 1
end

local function canOfficer()
	local v = NS.Call("C_GuildInfo.CanViewOfficerNote")
	if v == nil then v = NS.Call("CanViewOfficerNote") end
	return v == true
end
NS.CanOfficer = canOfficer

------------------------------------------------------------
-- Empfangen
------------------------------------------------------------
local comms = {}
-- im Kampf angekommene Nachrichten, werden nach dem Kampf abgearbeitet
local later = {}
local function drain()
	if InCombatLockdown and InCombatLockdown() then return end
	for _ = 1, 15 do
		local e = table.remove(later, 1)
		if not e then return end
		e.c.Handle(e.kind, e.payload, e.sender, e.chan)
	end
	if #later > 0 then C_Timer.After(0.1, drain) end
end
local lev = CreateFrame("Frame")
lev:RegisterEvent("PLAYER_REGEN_ENABLED")
lev:SetScript("OnEvent", function() if #later > 0 then C_Timer.After(0.5, drain) end end)
local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:SetScript("OnEvent", function(_, _, prefix, text, chan, sender)
	local c = comms[prefix]
	if not c then return end
	if chan ~= "GUILD" and not (chan == "OFFICER" and c.officer) and not (chan == "WHISPER" and c.whisper) then return end
	if type(text) ~= "string" or type(sender) ~= "string" or NS.Secret(text) or NS.Secret(sender) then return end
	-- Demo Welt (Test Addon): nichts annehmen und nichts senden, die Daten sind erfunden
	if NS.demoWorld then return end
	sender = NS.Short(sender)
	if sender == NS.Short(NS.Me()) then return end
	ear(1)
	tally("got")
	-- Fluestern nimmt kein Teil von Fremden an: nur von Leuten aus der Gildenliste
	if chan == "WHISPER" and not NS.GuildRank(sender) then return end
	c.Receive(text, sender, chan)
end)

-- neuer Teil am Austausch: prefix, handler(Art, Inhalt, Absender, Kanal), opts.officer = auch Offizierskanal,
-- opts.whisper = auch direkt an einen Spieler (target bei Send), opts.quiet = zaehlt nicht fuer die Anzeige "Abgleich laeuft"
function NS.NewComm(prefix, handler, opts)
	NS.Call("C_ChatInfo.RegisterAddonMessagePrefix", prefix)
	local c = { prefix = prefix, officer = opts and opts.officer, whisper = opts and opts.whisper, quiet = opts and opts.quiet, counter = math.random(0, 1000), buf = {}, lastPurge = 0 }
	comms[prefix] = c
	-- stale (optional): Funktion, die true gibt, wenn die Nachricht nicht mehr gebraucht wird (vor dem ersten Stueck geprueft)
	-- key (optional): steckt eine Nachricht mit gleichem key noch ganz in der Schlange, nimmt die neue ihren Platz ein
	-- (so wartet ein neuer Stand nicht hinter allem, was inzwischen dazugekommen ist)
	function c.Send(kind, payload, chan, small, target, stale, key)
		chan = chan or "GUILD"
		if not IsInGuild() or NS.demoWorld then return end
		if chan == "OFFICER" and not canOfficer() then return end
		if chan == "WHISPER" and (type(target) ~= "string" or target == "") then return end
		payload = payload or ""
		-- an Zeichengrenzen teilen, damit Umlaute nicht zerschnitten werden
		local parts, pos, len = {}, 1, #payload
		while pos <= len do
			local stop = math.min(pos + CHUNK - 1, len)
			while stop < len and stop > pos do
				local b = payload:byte(stop + 1)
				if b and b >= 128 and b < 192 then stop = stop - 1 else break end
			end
			parts[#parts + 1] = payload:sub(pos, stop)
			pos = stop + 1
		end
		if #parts == 0 then parts[1] = "" end
		c.counter = c.counter + 1
		msgSeq = msgSeq + 1
		local id = to36(c.counter)
		local at = #queue + 1
		if key then
			for j, q in ipairs(queue) do
				if q.first and q.key == key and q.prefix == prefix then
					local old = q.msg
					for k = #queue, j, -1 do
						if queue[k].msg == old then table.remove(queue, k) end
					end
					at = j
					break
				end
			end
		end
		for i, p in ipairs(parts) do
			table.insert(queue, at + i - 1, { prefix = prefix, chan = chan, target = target, msg = msgSeq, small = small and #parts == 1,
				text = ("%s%s:%d:%d:%s"):format(kind, id, i, #parts, p), stale = stale, first = i == 1, key = key })
		end
		if not running then
			running = true
			C_Timer.After(0.1, pump)
		end
		if not c.quiet then activity() end
	end
	function c.Receive(text, sender, chan)
		if not c.quiet then activity() end
		local kind, id, i, n, body = text:match("^(%a)(%w+):(%d+):(%d+):(.*)$")
		if not kind then return end
		i, n = tonumber(i), tonumber(n)
		if not i or not n or n < 1 or n > MAX_PARTS or i < 1 or i > n then return end
		local now = GetTime()
		if now - c.lastPurge > 30 then
			c.lastPurge = now
			for key, b in pairs(c.buf) do
				if now - b.t > KEEP_HALF then c.buf[key] = nil end
			end
		end
		local payload = body
		if n > 1 then
			local key = sender .. "|" .. chan .. "|" .. kind .. id
			local b = c.buf[key]
			if not b or b.n ~= n then
				-- hoechstens 20 halbe Nachrichten pro Absender gleichzeitig
				if not b then
					local open = 0
					for k in pairs(c.buf) do
						if k:sub(1, #sender + 1) == sender .. "|" then open = open + 1 end
					end
					if open >= 20 then return end
				end
				b = { n = n, got = 0, parts = {}, t = now }
				c.buf[key] = b
			end
			if not b.parts[i] then
				b.parts[i] = body
				b.got = b.got + 1
				b.t = now -- die 2 Minuten zaehlen ab dem letzten Stueck
			end
			if b.got < n then return end
			c.buf[key] = nil
			payload = table.concat(b.parts, "", 1, n)
		end
		-- eine kaputte Nachricht darf nie eine Fehlermeldung beim Spieler ausloesen
		-- im Kampf nur merken und nach dem Kampf in kleinen Portionen verarbeiten, damit es im Raid nie ruckelt
		if InCombatLockdown and InCombatLockdown() then
			if #later < 400 then later[#later + 1] = { c = c, kind = kind, payload = payload, sender = sender, chan = chan } end
			return
		end
		c.Handle(kind, payload, sender, chan)
	end
	function c.Handle(kind, payload, sender, chan)
		local ok, err = pcall(handler, kind, payload, sender, chan)
		if not ok then NS.SetError(prefix .. " " .. kind .. ": " .. tostring(err)) end
	end
	return c
end

------------------------------------------------------------
-- Texte aus Nachrichten saeubern: keine Steuerzeichen, keine Farben, Bilder oder Links, Laenge begrenzt
------------------------------------------------------------
function NS.CleanText(s, max)
	if type(s) ~= "string" or NS.Secret(s) then return "" end
	s = s:gsub("|", "/"):gsub("[%c]", "")
	if #s > (max or 60) then
		s = s:sub(1, max or 60)
		-- kein halbes Umlaut Zeichen am Ende
		while #s > 0 and s:byte(#s) >= 128 and s:byte(#s) < 192 do s = s:sub(1, #s - 1) end
		if #s > 0 and s:byte(#s) >= 192 then s = s:sub(1, #s - 1) end
	end
	return s
end
-- sieht aus wie ein Char Name (auf Forever mit Nachname): Buchstaben, Leerzeichen, Apostroph, Bindestrich
function NS.ValidName(n)
	if type(n) ~= "string" or NS.Secret(n) or #n < 2 or #n > 48 then return false end
	return n:find("[^%a %-'\128-\255]") == nil
end

------------------------------------------------------------
-- Letzter Fehler, fuer die Einstellungen
------------------------------------------------------------
function NS.SetError(text)
	if NS.gdb then
		NS.gdb.lastError = tostring(text)
		NS.gdb.lastErrorT = NS.Now()
	end
end

------------------------------------------------------------
-- Version: jeder schickt seine mit. Hat jemand eine neuere, kommt einmal pro Login ein Hinweis
------------------------------------------------------------
local function meta(addon, field)
	local f = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	if not f then return nil end
	local ok, v = pcall(f, addon, field)
	if ok and type(v) == "string" and not NS.Secret(v) then return v end
end
NS.VERSION = meta("KeineZeitGuild", "Version") or "0"
local function parts(v)
	local out = {}
	for d in tostring(v):gmatch("%d+") do out[#out + 1] = tonumber(d) end
	return out
end
function NS.NewerVersion(a, b)
	local x, y = parts(a), parts(b)
	for i = 1, math.max(#x, #y) do
		local p, q = x[i] or 0, y[i] or 0
		if p ~= q then return p > q end
	end
	return false
end
local told = false
-- Version eines Spielers: in dieser Sitzung gesehen, sonst die zuletzt gespeicherte
function NS.PeerVersion(n)
	n = n and NS.Short(n)
	if not n then return nil end
	local v = NS.peerVer and NS.peerVer[n]
	if v and v ~= "?" then return v end
	local saved = NS.gdb and NS.gdb.peerVer and NS.gdb.peerVer[n]
	return saved or v
end
-- Version pro Spieler (aus dem Abgleich der Berufe), zb fuer Rueckmeldungen im Loot Verlauf
NS.peerVer = NS.peerVer or {}
function NS.SeenVersion(v, sender)
	local ok = type(v) == "string" and v ~= "" and v:match("^[%d%.]+$") and #v <= 12
	if sender then
		NS.peerVer[NS.Short(sender)] = ok and v or "?"
		-- gespeichert, damit es nach dem Einloggen schon bekannt ist (zuletzt gesehene Version)
		if ok and NS.gdb then
			NS.gdb.peerVer = NS.gdb.peerVer or {}
			NS.gdb.peerVer[NS.Short(sender)] = v
		end
	end
	if not ok then return end
	if not NS.NewerVersion(v, NS.VERSION) then return end
	if not NS.newestSeen or NS.NewerVersion(v, NS.newestSeen) then NS.newestSeen = v end
	if told then return end
	told = true
	C_Timer.After(3, function()
		print(NS.CHAT_BASE .. NS.L.NEW_VERSION:format(NS.newestSeen or v, NS.VERSION))
	end)
end
