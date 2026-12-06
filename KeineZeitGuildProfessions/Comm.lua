-- Keine Zeit Guild Professions: Datenaustausch ueber den Gildenkanal
-- S = Uebersicht (Name und Zeitstempel), R = Anfrage, D = Datensatz eines Chars, B = Gildenliste ohne Addon
-- Lange Nachrichten gehen in Stuecken raus, eine Nachricht alle 0.35 Sekunden.
local NS = KeineZeitGuild

local PREFIX, PROTO = "KeineZeitGP", 1
local CHUNK = 200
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

------------------------------------------------------------
-- Senden mit Drossel
------------------------------------------------------------
local queue, running, fails, msgCounter = {}, false, 0, math.random(0, 1000)

local function pump()
	if #queue == 0 then
		running = false
		return
	end
	local delay = 0.35
	if not IsInGuild() then
		wipe(queue)
		running = false
		return
	elseif NS.Call("C_ChatInfo.InChatMessagingLockdown") == true then
		delay = 5
	else
		local res = NS.Call("C_ChatInfo.SendAddonMessage", PREFIX, queue[1], "GUILD")
		if res == nil or res == 0 or res == true then
			table.remove(queue, 1)
			fails = 0
		else
			-- gebremst: warten und nochmal, nach zehn Versuchen aufgeben
			fails = fails + 1
			delay = 3
			if fails > 10 then
				table.remove(queue, 1)
				fails = 0
			end
		end
	end
	C_Timer.After(delay, pump)
end

local function send(kind, payload)
	if not IsInGuild() then return end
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
	msgCounter = msgCounter + 1
	local id = to36(msgCounter)
	for i, p in ipairs(parts) do
		queue[#queue + 1] = ("%s%s:%d:%d:%s"):format(kind, id, i, #parts, p)
	end
	if not running then
		running = true
		C_Timer.After(0.1, pump)
	end
end

------------------------------------------------------------
-- Datensatz eines Chars als Text und zurueck
------------------------------------------------------------
local function shared(name)
	local my = NS.db.myChars[name]
	return not my or my.share ~= false
end

local function encodeChar(name, c)
	local db = NS.db
	local mine = db.myChars[name] ~= nil
	local flags = ""
	local hide = c.deleted or (mine and not shared(name))
	-- versteckt, aber zum Anfluestern als Twink erkennbar: Besitzer bleibt drin, ohne Berufe
	local link = hide and ((mine and db.myChars[name].link == true) or (not mine and c.linkOnly == true))
	if hide then flags = link and "xh" or "x" end
	if c.extra then flags = flags .. "e" end
	local main = mine and db.main or c.main
	local owner = c.owner
	-- ganz versteckt: nicht verraten, zu wem der Char gehoert
	if hide and not link then owner, main = nil, nil end
	local out = { name, owner or "", main or "", c.class or "", to36(c.updated), flags == "" and "-" or flags }
	if not flags:find("x") then
		for line, p in pairs(c.profs or {}) do
			local ids, prev, enc = p.recipes or {}, 0, {}
			for i = 1, #ids do
				enc[i] = to36(ids[i] - prev)
				prev = ids[i]
			end
			out[#out + 1] = ("P%d.%d.%d.%s.%s"):format(line, p.rank or 0, p.max or 0, to36(p.scanned), table.concat(enc, ","))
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
	if #f < 6 or f[1] == "" then return nil end
	local c = { owner = f[2] ~= "" and f[2] or nil, main = f[3] ~= "" and f[3] or nil, class = f[4] ~= "" and f[4] or nil,
		updated = from36(f[5]), addon = true, profs = {}, cds = {} }
	if f[6]:find("x") then c.deleted = true end
	if f[6]:find("h") then c.linkOnly = true end
	if f[6]:find("e") then c.extra = true end
	for i = 7, #f do
		local kind, body = f[i]:sub(1, 1), f[i]:sub(2)
		if kind == "P" then
			local line, rank, max, scanned, list = body:match("^(%d+)%.(%d+)%.(%d+)%.(%w*)%.(.*)$")
			if line then
				local recipes, prev = {}, 0
				for d in list:gmatch("[^,]+") do
					prev = prev + from36(d)
					recipes[#recipes + 1] = prev
				end
				local sc = from36(scanned)
				c.profs[tonumber(line)] = { rank = tonumber(rank), max = tonumber(max), scanned = sc > 0 and sc or nil, recipes = recipes }
			end
		elseif kind == "C" then
			for id, finish in body:gmatch("(%w+)%.(%w+)") do c.cds[from36(id)] = from36(finish) end
		end
	end
	return f[1], c
end
NS.EncodeChar, NS.DecodeChar = encodeChar, decodeChar

------------------------------------------------------------
-- Was wird wann gesendet
------------------------------------------------------------
local pendingData, seenData = {}, {}

local function sendChar(name)
	local c = NS.db.chars[name]
	if not c or not c.updated then return end
	send("D", encodeChar(name, c))
end

-- Datensatz mit zufaelliger Verzoegerung senden, ausser jemand anderes war schneller
local function scheduleChar(name, fast)
	if pendingData[name] then return end
	local c = NS.db.chars[name]
	if not c or not c.updated then return end
	pendingData[name] = true
	C_Timer.After(fast and (0.5 + math.random() * 1.5) or (1 + math.random() * 11), function()
		pendingData[name] = nil
		local cur = NS.db.chars[name]
		if not cur or not cur.updated then return end
		if seenData[name] and seenData[name] >= cur.updated then return end
		sendChar(name)
	end)
end

local function blizzPairs()
	local n = 0
	for _, b in pairs(NS.db.blizz) do
		for _ in pairs(b.profs or {}) do n = n + 1 end
	end
	return n
end

local function sendSummary()
	local db = NS.db
	local parts = {}
	for name, c in pairs(db.chars) do
		if c.updated then parts[#parts + 1] = name .. "=" .. to36(c.updated) end
	end
	local alls = {}
	for line, ids in pairs(db.all) do
		-- Anzahl Rezepte und Anzahl bekannter Kategorien, damit der andere merkt, wenn ihm etwas fehlt
		local nc = 0
		for _ in pairs(db.rcat[line] or {}) do nc = nc + 1 end
		alls[#alls + 1] = line .. ":" .. #ids .. ":" .. nc
	end
	send("S", ("%d^%s^%d^%s^%s^%s"):format(PROTO, db.account or "", blizzPairs(), table.concat(parts, ";"), table.concat(alls, ";"),
		to36(db.gbank and db.gbank.updated or 0)))
	db.lastSync = NS.Now()
	NS.Changed()
end

local blizzPending, blizzSeen = false, 0
local function sendBlizz()
	local parts = {}
	for name, b in pairs(NS.db.blizz) do
		local lines = {}
		for line in pairs(b.profs or {}) do lines[#lines + 1] = line end
		if #lines > 0 then parts[#parts + 1] = name .. ":" .. table.concat(lines, ",") end
	end
	if #parts > 0 then send("B", table.concat(parts, ";")) end
end

-- ganze Rezeptliste eines Berufs, damit alle auch die fehlenden Rezepte sehen
local allPending, allSeen = {}, {}
local function sendAll(line)
	local ids = NS.db.all[line]
	if not ids or #ids == 0 then return end
	local enc, prev = {}, 0
	for i = 1, #ids do
		enc[i] = to36(ids[i] - prev)
		prev = ids[i]
	end
	send("A", line .. "^" .. table.concat(enc, ","))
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
	if #parts > 0 then send("K", line .. "^" .. table.concat(parts, "^")) end
end
function NS.QueueAll(line, slow)
	if allPending[line] then return end
	allPending[line] = true
	C_Timer.After(slow and (3 + math.random() * 17) or 6, function()
		allPending[line] = nil
		if GetTime() - (allSeen[line] or -100) > 30 then sendAll(line) end
	end)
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
function NS.QueueBank(slow)
	if bankPending then return end
	bankPending = true
	C_Timer.After(slow and (3 + math.random() * 12) or 4, function()
		bankPending = false
		local gb = NS.db.gbank
		if gb and gb.updated and bankSeen < gb.updated then sendBank() end
	end)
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
			sendChar(NS.Me())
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
	sendSummary()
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

handlers.S = function(payload)
	local f = split(payload, "^")
	if tonumber(f[1]) ~= PROTO then return end
	local db = NS.db
	local theirs = {}
	for name, ts in (f[4] or ""):gmatch("([^;=]+)=(%w+)") do theirs[name] = from36(ts) end
	local want = {}
	for name, ts in pairs(theirs) do
		local c = db.chars[name]
		if not db.myChars[name] and (not c or (c.updated or 0) < ts) then want[#want + 1] = name end
	end
	for name, c in pairs(db.chars) do
		if c.updated and (theirs[name] or 0) < c.updated then scheduleChar(name, db.myChars[name] ~= nil) end
	end
	if #want > 0 then
		C_Timer.After(1 + math.random() * 3, function() send("R", table.concat(want, ";")) end)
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
	NS.MergeAll(line, ids)
end

handlers.G = function(payload)
	local f = split(payload, "^")
	local ts = from36(f[1])
	bankSeen = math.max(bankSeen, ts)
	local db = NS.db
	if ts <= 0 or (db.gbank and (db.gbank.updated or 0) >= ts) then return end
	local gb = { updated = ts, by = f[2] ~= "" and f[2] or nil, tabs = {}, guild = NS.Call("GetGuildInfo", "player") }
	for i = 3, #f do
		local t, list = f[i]:match("^(%d+):(.*)$")
		if t then
			local items = {}
			for id, c in list:gmatch("(%w+)%.(%w+)") do items[from36(id)] = from36(c) end
			gb.tabs[tonumber(t)] = items
		end
	end
	db.gbank = gb
	NS.Changed()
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
			info[cat] = { n = name ~= "" and name or ("Kategorie " .. cat), o = tonumber(order) or 0 }
			local prev = 0
			for d in list:gmatch("[^,]+") do
				prev = prev + from36(d)
				map[prev] = cat
			end
		end
	end
	NS.MergeCats(line, map, info)
end

handlers.R = function(payload)
	for name in payload:gmatch("[^;]+") do
		if NS.db.chars[name] then scheduleChar(name, NS.db.myChars[name] ~= nil) end
	end
end

handlers.D = function(payload)
	local name, c = decodeChar(payload)
	if not name then return end
	local db = NS.db
	seenData[name] = math.max(seenData[name] or 0, c.updated)
	-- eigene Chars aendert nur dieser Account selbst
	if db.myChars[name] then return end
	local old = db.chars[name]
	if old and (old.updated or 0) >= c.updated then
		if (old.updated or 0) > c.updated then scheduleChar(name) end
		return
	end
	c.lastSeen = NS.Now()
	db.chars[name] = c
	db.lastSync = NS.Now()
	NS.QueueOutputs()
	NS.Changed()
end

handlers.B = function(payload)
	blizzSeen = GetTime()
	local db, now, changed = NS.db, NS.Now(), false
	for name, lines in payload:gmatch("([^;:]+):([%d,]+)") do
		local b = db.blizz[name]
		if not b then
			b = { profs = {} }
			db.blizz[name] = b
		end
		for digits in lines:gmatch("%d+") do
			local line = tonumber(digits)
			if not b.profs[line] then
				b.profs[line] = now
				changed = true
			end
		end
		b.seen = b.seen or now
	end
	if changed then NS.Changed() end
end

-- Stuecke sammeln, bis die Nachricht vollstaendig ist
local buffers = {}
local function onMessage(text, sender)
	local kind, id, i, n, body = text:match("^(%u)(%w+):(%d+):(%d+):(.*)$")
	if not kind or not handlers[kind] then return end
	i, n = tonumber(i), tonumber(n)
	local payload = body
	if n > 1 then
		local key = sender .. "|" .. kind .. id
		local buf = buffers[key]
		if not buf then
			buf = { n = n, got = 0, parts = {}, t = GetTime() }
			buffers[key] = buf
		end
		if not buf.parts[i] then
			buf.parts[i] = body
			buf.got = buf.got + 1
		end
		if buf.got < n then return end
		buffers[key] = nil
		payload = table.concat(buf.parts)
	end
	local ok, err = pcall(handlers[kind], payload, sender)
	if not ok then NS.db.lastError = "Comm " .. kind .. ": " .. tostring(err) end
end
NS.OnCommMessage = onMessage

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, _, prefix, text, channel, sender)
	if prefix ~= PREFIX or channel ~= "GUILD" then return end
	if type(text) ~= "string" or type(sender) ~= "string" or NS.Secret(text) or NS.Secret(sender) then return end
	sender = NS.Short(sender)
	if sender == NS.Me() then return end
	onMessage(text, sender)
end)

function NS.StartComm()
	NS.Call("C_ChatInfo.RegisterAddonMessagePrefix", PREFIX)
	pcall(ev.RegisterEvent, ev, "CHAT_MSG_ADDON")
	-- nach dem Einloggen melden, danach regelmaessig, leicht versetzt
	C_Timer.After(12 + math.random() * 6, sendSummary)
	local function loop()
		C_Timer.After(SYNC_EVERY + math.random(0, 120), function()
			-- halb fertige Nachrichten wegwerfen
			for key, buf in pairs(buffers) do
				if GetTime() - buf.t > 120 then buffers[key] = nil end
			end
			pcall(sendSummary)
			loop()
		end)
	end
	loop()
end
