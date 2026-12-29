-- Keine Zeit Guild Tools: Item Daten (nur Offiziere). Liest Item Texte aus dem Spiel fuer Bot und Webseite.
-- Gespeichert wird nur im kleinen Zusatz Addon KeineZeitGuildDaten. Ohne das ist die Seite nicht da und es wird nichts
-- gesammelt, die Offiziere beantworten dann nur Anfragen von einem anderen Offizier nach Texten in ihrer Sprache.
-- Der Austausch laeuft still, nur gefluestert und nur, wenn sonst nichts in der Schlange ist.
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.AddPage then return end
local T, L = G.Tools, G.L

G.AddTexts({
	IT_NAME = "Item Daten", IT_DESC = "Liest Item Texte aus dem Spiel für Bot und Webseite, Englisch kommt von Offizieren mit englischem Spiel",
	IT_ON = "Sammeln: an", IT_OFF = "Sammeln: aus", IT_ON_TIP = "An: liest von selbst, was in deiner Sprache fehlt, und holt die andere Sprache von selbst, sobald ein passender Offizier online ist. Nie im Kampf, im Dungeon oder im Raid.",
	IT_GET = "%s holen", IT_GET_TIP = "Fragt jetzt die Offiziere, die online sind und das Spiel in dieser Sprache haben.",
	IT_de = "Deutsch", IT_en = "Englisch", IT_HAVE = "%d gelesen, %d fehlen noch", IT_OLD = ", %d vor dem Update gelesen", IT_SEEN = "Gesehene Items", IT_LIST = "Liste vom Server", IT_SEENS = "%d, dazu %d, die das Spiel kennt", IT_SWEEP = "sucht alle Items im Spiel, %d%%",
	IT_NOLIST = "noch keine, gelesen werden die gesehenen Items", IT_NOW = "Gerade", IT_READ = "liest, noch %d", IT_WAIT = "Pause (Kampf oder Instanz)",
	IT_IDLE = "nichts zu tun", IT_ASK = "fragt die Offiziere ...", IT_RUN = "%s liefert, %d bekommen", IT_NOBODY = "kein Offizier online, der auf %s spielt",
	IT_DONE = "fertig, %d bekommen", IT_LOST = "%s antwortet nicht mehr, %d bekommen", IT_NOTHING = "auf %s fehlt nichts",
	IT_BUSY = "%s ist beschäftigt, geht von selbst weiter, %d bekommen", IT_AGAIN = ", versucht es von selbst wieder",
}, {
	IT_NAME = "Item data", IT_DESC = "Reads item texts from the game for bot and website, the other language comes from officers",
	IT_ON = "Collect: on", IT_OFF = "Collect: off", IT_ON_TIP = "On: reads what is missing in your language by itself and gets the other language by itself as soon as a matching officer is online. Never in combat, dungeons or raids.",
	IT_GET = "Get %s", IT_GET_TIP = "Asks the officers who are online and play in this language now.",
	IT_de = "German", IT_en = "English", IT_HAVE = "%d read, %d missing", IT_OLD = ", %d read before the update", IT_SEEN = "Seen items", IT_LIST = "List from server", IT_SEENS = "%d, plus %d known to the game", IT_SWEEP = "looking for all items in the game, %d%%",
	IT_NOLIST = "none yet, reading the seen items", IT_NOW = "Right now", IT_READ = "reading, %d left", IT_WAIT = "Paused (combat or instance)",
	IT_IDLE = "nothing to do", IT_ASK = "asking the officers ...", IT_RUN = "%s is sending, got %d", IT_NOBODY = "no officer online who plays in %s",
	IT_DONE = "done, got %d", IT_LOST = "%s stopped answering, got %d", IT_NOTHING = "nothing missing in %s",
	IT_BUSY = "%s is busy, continues by itself, got %d", IT_AGAIN = ", tries again by itself",
})

local IT = {}
T.ItemData = IT
local MAXID, BATCH, RETRY = 2000000, 40, 7 * 86400
local LANGS = { deDE = "de", enUS = "en", enGB = "en" }
local function myLang() return LANGS[GetLocale()] end
local function otherLang() return myLang() == "de" and "en" or "de" end
local function isOfficer()
	local b = T.BiS
	return b ~= nil and b.IsOfficer ~= nil and b.IsOfficer() == true
end
local function senderOff(name)
	local b = T.BiS
	local r = b and b.RankOf and b.RankOf(name)
	return r ~= nil and r <= b.Threshold()
end
local function quietTime() return not (InCombatLockdown() or G.InInstance()) end
-- der Ruhestein (6948) zeigt den Heimatort vom eigenen Char, den lesen wir nicht
local function goodId(id) return type(id) == "number" and id >= 1 and id <= MAXID and id % 1 == 0 and id ~= 6948 end

------------------------------------------------------------
-- Speicher im Zusatz Addon: items[Sprache][ID] = "Name~Qualitaet~Stufe~Stapel~Preis~Symbol~Version~Zeit~Zeilen"
-- Zeilen mit ` getrennt, darin links^rechts^Farbe links^Farbe rechts. Das Sync Programm liest genau das
------------------------------------------------------------
local loaded = false
local function db()
	if not loaded then return nil end
	if type(KeineZeitGuildDatenDB) ~= "table" then KeineZeitGuildDatenDB = {} end
	local d = KeineZeitGuildDatenDB
	d.items = d.items or {}
	d.items.de, d.items.en = d.items.de or {}, d.items.en or {}
	if d.v ~= 2 then
		-- Stand 1 hatte noch eigene Set Teile, doppelte Prozentzeichen und den Heimatort drin: diese nochmal lesen
		for _, t in pairs(d.items) do
			for id, rec in pairs(t) do
				if id == 6948 or rec:find("%(0/%d+%)") or rec:find("%%", 1, true) or rec:find("  ", 1, true) then t[id] = nil end
			end
		end
		d.v = 2
	end
	d.no = d.no or {}
	d.no.de, d.no.en = d.no.de or {}, d.no.en or {}
	d.seen = d.seen or {}
	return d
end
-- was der Server noch braucht. Die Datei schreibt das Sync Programm, es zaehlen nur Zahlen
local function serverList(lang)
	local s = KeineZeitGuildDatenServer
	local o = type(s) == "table" and type(s.offen) == "table" and s.offen[lang]
	return type(o) == "table" and o or nil
end
-- was man auf der Webseite wirklich sieht: Items aus Gildenbank (Bestand, Verlauf) und Loot Verlauf, so wie SyncDaten.lua
-- sie beim letzten Ausloggen abgelegt hat
local function shown(d)
	local out = {}
	local function add(id) if id then out[tonumber(id)] = true end end
	for _, f in pairs(type(d.bank) == "table" and d.bank.f or {}) do
		for id in (f.i or ""):gmatch("(%d+):") do add(id) end
		for _, l in ipairs(f.l or {}) do add(l:match("^%d+~%d+~%a~%d+~(%d+)~")) end
	end
	for _, l in pairs(type(d.loot) == "table" and d.loot.e or {}) do add(l:match("^[^~]*~%d+~(%d+)~")) end
	return out
end
-- Grosses Spiel Update: die ersten drei Teile der Version sind anders (1.60.1 zu 1.60.2). Dann gelten Texte von vorher als
-- wieder zu lesen, der alte bleibt, bis der neue da ist. Nur ein neuer Build zaehlt nicht. Einmal pro Sitzung nachgesehen
local old = {}
local function short(v) return tostring(v):match("^%d+%.%d+%.%d+") end
local function outdated(lang, have)
	if not old[lang] then
		local o, now = {}, short((GetBuildInfo()))
		for id, rec in pairs(have) do
			local v = rec:match("^[^~]*~[^~]*~[^~]*~[^~]*~[^~]*~[^~]*~([^~]*)")
			if now and short(v) ~= now then o[id] = true end
		end
		old[lang] = o
	end
	return old[lang]
end
-- was zu lesen ist: zuerst das von der Webseite, dann was ganz fehlt, dann was von vor dem Update ist. Dazu die Anzahl der alten
local function want(lang)
	local d, out, rest = db(), {}, {}
	if not d then return out, 0 end
	local have, no, now, first = d.items[lang], d.no[lang], time(), shown(d)
	-- was in der einen Sprache nicht lesbar ist, ist es in der anderen auch nicht. Kennt es das eigene Spiel nicht, braucht
	-- man die andere Sprache gar nicht zu holen (store wirft es sonst weg)
	local other, mine = d.no[lang == "de" and "en" or "de"], lang == myLang()
	local function skip(id)
		if now - (no[id] or 0) <= RETRY then return true end
		local o = other[id]
		return o ~= nil and (not mine or now - o <= RETRY)
	end
	local function add(id)
		if goodId(id) and not have[id] and not skip(id) then
			local t = first[id] and out or rest
			t[#t + 1] = id
		end
	end
	local list = serverList(lang)
	if list then
		for _, id in ipairs(list) do add(id) end
	else
		for id, how in pairs(d.seen) do if how == true then add(id) end end
	end
	local again, n = {}, 0
	for id in pairs(outdated(lang, have)) do
		if goodId(id) and not skip(id) then
			local t = first[id] and out or again
			t[#t + 1], n = id, n + 1
		end
	end
	for _, t in ipairs({ rest, again }) do
		for _, id in ipairs(t) do out[#out + 1] = id end
	end
	return out, n
end

------------------------------------------------------------
-- Text saeubern: keine Codes vom Spiel, keine Steuerzeichen, keine Trennzeichen von uns
------------------------------------------------------------
local function clean(s, max)
	if type(s) ~= "string" or G.Secret(s) then return "" end
	-- Einzahl und Mehrzahl: |4Sekunde:Sekunden; richtet sich nach der Zahl davor
	s = s:gsub("(%d*)(%D-)|4([^:;|]*):([^;|]*);", function(n, mid, one, many)
		return n .. mid .. (n == "1" and one or many)
	end)
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
	s = s:gsub("|H.-|h", ""):gsub("|h", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
	s = s:gsub("|n", " "):gsub("[\r\n\t]", " "):gsub("[~%^`]", "-"):gsub("  +", " "):gsub("%%%%", "%%")
	return (G.CleanText(s, max or 500):gsub("^%s+", ""):gsub("%s+$", ""))
end
local function hex(c)
	if type(c) ~= "table" then return "" end
	local r, g, b = c.r, c.g, c.b
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return "" end
	-- weiss ist normal. Rot heisst nur, dass der eigene Char es nicht tragen kann, das gehoert nicht zum Item
	if (r > 0.98 and g > 0.98 and b > 0.98) or (r > 0.9 and g < 0.2 and b < 0.2) then return "" end
	local function x(v) return math.max(0, math.min(255, math.floor(v * 255 + 0.5))) end
	return ("%02x%02x%02x"):format(x(r), x(g), x(b))
end
local SELL = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
local function readLines(id, name)
	local data = G.Call("C_TooltipInfo.GetItemByID", id)
	if type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
	local out, set = {}, nil
	for i, ln in ipairs(data.lines) do
		if not (ln.price or ln.maxPrice or (SELL and ln.type == SELL)) then
			local l, r = clean(ln.leftText), clean(ln.rightText)
			-- vom eigenen Char abhaengig: schon bekannt, Set Fortschritt
			local isHead
			l, isHead = l:gsub("%(%d+/(%d+)%)$", "(0/%1)")
			local lf = l ~= "" and hex(ln.leftColor) or ""
			-- getragene Teile und aktive Boni leuchten, das gehoert nicht zum Item: alles grau wie ohne Set
			if isHead > 0 then
				set = "teile"
			elseif set == "teile" and l == "" then
				set = "boni"
			elseif l ~= "" and (set == "teile" or (set == "boni" and l:find("^Set: "))) then
				lf = "808080"
			end
			if not (i == 1 and l == name) and not (ITEM_SPELL_KNOWN and l == ITEM_SPELL_KNOWN) and (l ~= "" or r ~= "" or #out > 0) then
				out[#out + 1] = l .. "^" .. r .. "^" .. lf .. "^" .. (r ~= "" and hex(ln.rightColor) or "")
			end
		end
		if #out >= 60 then break end
	end
	while out[#out] == "^^^" do out[#out] = nil end
	return table.concat(out, "`")
end
-- fremde Zeilen pruefen und neu zusammensetzen
local function checkLines(s)
	if type(s) ~= "string" or #s > 12000 then return nil end
	if s == "" then return "" end
	local out = {}
	for part in (s .. "`"):gmatch("(.-)`") do
		local l, r, lf, rf = part:match("^([^%^]*)%^([^%^]*)%^(%x*)%^(%x*)$")
		if not l or (lf ~= "" and #lf ~= 6) or (rf ~= "" and #rf ~= 6) or #out >= 60 then return nil end
		out[#out + 1] = clean(l) .. "^" .. clean(r) .. "^" .. lf .. "^" .. rf
	end
	return table.concat(out, "`")
end
-- Zahlen kommen immer aus dem eigenen Spiel, auch bei Texten von anderen. So muss es das Item wirklich geben
local function store(lang, id, name, lines)
	local d = db()
	if not d or name == "" or not lines then return false end
	local n, _, q, il, _, _, _, st, _, ic, sp = G.Call("C_Item.GetItemInfo", id)
	if type(n) ~= "string" then return false end
	local v, b = GetBuildInfo()
	d.items[lang][id] = table.concat({ name, q or 0, il or 0, st or 1, sp or 0, ic or 0,
		tostring(v) .. "." .. tostring(b), time(), lines }, "~")
	d.no[lang][id] = nil
	if old[lang] then old[lang][id] = nil end
	return true
end

------------------------------------------------------------
-- Leser: in kleinen Portionen, nie im Kampf oder in Instanzen. done(id, Name, Zeilen), Name nil = nicht lesbar
-- Immer nur OPEN Items gleichzeitig: so ist nach ein paar Sekunden das Erste gespeichert und nicht erst am Schluss alles
------------------------------------------------------------
local OPEN = 60
local rq, head, tail, act, reading, queued = {}, 1, 0, {}, false, {}
local function left() return tail - head + 1 + #act end
-- ein Blick auf ein Item, true = erledigt
local function look(e, now)
	local name = G.Call("C_Item.GetItemInfo", e.id)
	if type(name) ~= "string" or name == "" or G.Secret(name) then
		e.n = e.n + 1
		if e.n > 5 then
			e.done(e.id)
			return true
		end
		G.Call("C_Item.RequestLoadItemDataByID", e.id)
		e.at = now + 1 + e.n
	elseif not e.primed then
		-- der erste Blick laedt die Texte der Zauber nach, gespeichert wird erst der zweite
		readLines(e.id, name)
		e.primed, e.at = true, now + 1.5
	else
		name = clean(name, 200)
		e.done(e.id, name, readLines(e.id, name))
		return true
	end
end
local function readStep()
	if left() == 0 then
		rq, head, tail, reading = {}, 1, 0, false
		if IT.draw then IT.draw() end
		return
	end
	C_Timer.After(0.2, readStep)
	if not quietTime() then return end
	while #act < OPEN and head <= tail do
		act[#act + 1], rq[head] = rq[head], nil
		G.bulkItem[act[#act].id] = true
		head = head + 1
	end
	-- nur ein Blick pro Schritt, damit man im Spiel nichts merkt (Wunsch Sascha 27.12.2026)
	local now = GetTime()
	for i, e in ipairs(act) do
		if now >= e.at then
			if look(e, now) then
				G.bulkItem[e.id] = nil
				table.remove(act, i)
			end
			break
		end
	end
	if IT.draw and now - (IT.drawn or 0) > 5 then IT.draw() end
end
-- first: vor allem anderen (Austausch mit einem Offizier, der wartet)
local function read(id, done, first)
	local e = { id = id, done = done, at = 0, n = 0, first = first }
	if first then
		G.bulkItem[id] = true
		table.insert(act, 1, e)
	else
		tail = tail + 1
		rq[tail] = e
	end
	if not reading then
		reading = true
		C_Timer.After(0.1, readStep)
	end
end
-- was in der eigenen Sprache fehlt
function IT.ReadOwn()
	local lang, d = myLang(), db()
	if not d or not d.on or not lang then return end
	for _, id in ipairs(want(lang)) do
		if not queued[id] then
			queued[id] = true
			read(id, function(i, name, lines)
				queued[i] = nil
				if not (name and store(lang, i, name, lines)) then d.no[lang][i] = time() end
			end)
		end
	end
end

-- Ausgeschaltet: was noch fuer einen selbst wartet, faellt weg. Der Austausch mit anderen laeuft fertig
local function stopOwn()
	rq, head, tail, queued = {}, 1, 0, {}
	for i = #act, 1, -1 do
		if not act[i].first then
			G.bulkItem[act[i].id] = nil
			table.remove(act, i)
		end
	end
end

------------------------------------------------------------
-- Alle Nummern durchgehen: welche Items kennt das Spiel? Einmal pro Spiel Version, macht nach dem Ausloggen weiter.
-- Gemerkt in seen mit 2 (true = wirklich gesehen). Der Server prueft sie bei Blizzard und setzt auf die Liste, was dort fehlt
------------------------------------------------------------
local SWEEP, STEP = 350000, 250
local sweeping = false
local function sweepStep()
	local d = db()
	local w = d and d.sweep
	if not d or not d.on or w.pos >= SWEEP then
		sweeping = false
		if IT.draw then IT.draw() end
		return
	end
	C_Timer.After(0.2, sweepStep)
	if not quietTime() then return end
	local f = C_Item.GetItemInfoInstant
	for id = w.pos + 1, math.min(w.pos + STEP, SWEEP) do
		if not d.seen[id] and goodId(id) then
			local ok, known = pcall(f, id)
			if ok and known then d.seen[id] = 2 end
		end
	end
	w.pos = w.pos + STEP
end
function IT.Sweep()
	local d = db()
	if not d or not d.on or sweeping or not (C_Item and C_Item.GetItemInfoInstant) then return end
	local _, build = GetBuildInfo()
	if type(d.sweep) ~= "table" or d.sweep.b ~= build then d.sweep = { b = build, pos = 0 } end
	if d.sweep.pos >= SWEEP then return end
	sweeping = true
	sweepStep()
end

------------------------------------------------------------
-- Austausch unter Offizieren (Praefix KeineZeitIT, nur gefluestert, beide Seiten muessen Offizier sein)
-- W: wer spielt in dieser Sprache, H: ich. Q: Sprache ~ IDs, I: ID ~ Name ~ Zeilen, N: nicht lesbar, E: Paket fertig
-- Ab 1.7.1 dazu Z: das ganze Paket in einem Stueck, vom Spiel gepackt (gut ein Viertel der Menge). Wer das lesen kann, haengt
-- PACK an seine IDs. Aeltere Versionen ueberspringen diese Nummer und schicken wie bisher I, N und E
------------------------------------------------------------
local PACK = "zzzzzz"
local comm
local F, note      -- laufende Abfrage beim Sammler, letzter Hinweis
local job          -- laufende Antwort beim Helfer
local nextAuto = 0 -- ab wann es von selbst wieder probiert
local noPack       -- Entpacken ging einmal nicht: bis zum Ausloggen ohne
-- eine Addon Nachricht darf kein Nullzeichen haben
local ESC, UNESC = { ["\0"] = "\1\2", ["\1"] = "\1\3" }, { ["\2"] = "\0", ["\3"] = "\1" }
local function pack(s)
	local z = G.Call("C_EncodingUtil.CompressString", s)
	return type(z) == "string" and (z:gsub("[%z\1]", ESC)) or nil
end
local function unpackText(s)
	if #s > 20000 then return nil end
	s = G.Call("C_EncodingUtil.DecompressString", (s:gsub("\1([\2\3])", UNESC)))
	return type(s) == "string" and #s <= BATCH * 12500 and s or nil
end
local function roster(short)
	for i = 1, (G.Call("GetNumGuildMembers") or 0) do
		local name, _, _, _, _, _, _, _, online = G.Call("GetGuildRosterInfo", i)
		if type(name) == "string" and not G.Secret(name) and G.Short(name) == short then return name, online end
	end
end
-- wait: so viele Sekunden, bis es von selbst wieder probiert
local function finish(text, wait)
	local d = db()
	F, note, nextAuto = nil, text .. (wait and d and d.on and L.IT_AGAIN or ""), GetTime() + (wait or 4 * 3600)
	if IT.draw then IT.draw() end
end
-- fragt nach allem, was vom Paket noch fehlt
local function ask()
	local ids = {}
	for id in pairs(F.asked) do ids[#ids + 1] = G.to36(id) end
	if not noPack and C_EncodingUtil and C_EncodingUtil.DecompressString then ids[#ids + 1] = PACK end
	F.t = GetTime()
	comm.Send("Q", F.lang .. "~" .. table.concat(ids, ","), "WHISPER", false, F.full)
end
local function askNext()
	local n = 0
	F.asked, F.busy = {}, 0
	while n < BATCH and F.want[F.pos] do
		F.asked[F.want[F.pos]], F.pos, n = true, F.pos + 1, n + 1
	end
	if n == 0 then return finish(L.IT_DONE:format(F.got), 300) end
	ask()
end
local function watch()
	if not F then return end
	local idle = GetTime() - F.t
	if F.state == "who" then
		if idle > 20 then return finish(L.IT_NOBODY:format(L["IT_" .. F.lang]), 900) end
	else
		local _, online = roster(F.helper)
		if not online then return finish(L.IT_LOST:format(F.helper, F.got), 300) end
		if not next(F.asked) then
			-- alles da, nur das Ende vom Paket ist verloren gegangen
			if idle > 15 then askNext() end
		elseif idle > 120 then
			-- der Helfer ist im Kampf oder in einer Instanz, oder etwas ging verloren: nochmal fragen. Arbeitet er noch
			-- daran, ueberhoert er das. Nach einer halben Stunde sucht es neu, vielleicht liefert dann jemand anderes
			F.busy = F.busy + 1
			if F.busy > 15 then return finish(L.IT_LOST:format(F.helper, F.got), 300) end
			ask()
			if IT.draw then IT.draw() end
		end
	end
	if F then C_Timer.After(5, watch) end
end
function IT.Fetch()
	if not db() or not comm or F or not isOfficer() then return end
	local lang = otherLang()
	local who = T.BiS.OfficersOnline()
	if #who == 0 then return finish(L.IT_NOBODY:format(L["IT_" .. lang]), 300) end
	local ids = want(lang)
	if #ids == 0 then return finish(L.IT_NOTHING:format(L["IT_" .. lang])) end
	F = { state = "who", lang = lang, want = ids, pos = 1, got = 0, t = GetTime(), asked = {}, busy = 0 }
	for _, name in ipairs(who) do comm.Send("W", lang, "WHISPER", true, name) end
	C_Timer.After(5, watch)
	if IT.draw then IT.draw() end
end
-- Helfer: immer nur eine Nachricht aufs Mal, und nur wenn die Schlange vom Paket leer ist
local function serve()
	if not job then return end
	C_Timer.After(1, serve)
	if not quietTime() or G.CommBusy() then return end
	local full, online = roster(job.from)
	if not online then job = nil return end
	if job.pack then
		if job.open > 0 then return end
		local t = {}
		for _, m in ipairs(job.out) do t[#t + 1] = m[2] end
		for _, id in ipairs(job.no) do t[#t + 1] = id end
		local z = pack(table.concat(t, "\n"))
		if z and #z <= 20000 then
			comm.Send("Z", z, "WHISPER", false, full)
			job = nil
			return
		end
		job.pack = false
	end
	local m = table.remove(job.out, 1)
	if m then
		comm.Send(m[1], m[2], "WHISPER", false, full)
	elseif job.open == 0 then
		if #job.no > 0 then comm.Send("N", table.concat(job.no, ","), "WHISPER", false, full) end
		comm.Send("E", "", "WHISPER", false, full)
		job = nil
	end
end
-- ein Text vom Helfer: ID ~ Name ~ Zeilen
local function take(rec)
	local s, name, lines = rec:match("^(%w+)~([^~]*)~([^~]*)$")
	local id = s and G.from36(s)
	if not id or not F.asked[id] then return end
	F.asked[id] = nil
	local lang, d = F.lang, db()
	name, lines = clean(name, 200), checkLines(lines)
	-- unbrauchbar: erst nach einer Woche wieder, sonst fragt es ewig danach
	if name == "" or not lines then d.no[lang][id] = time() return end
	F.got = F.got + 1
	read(id, function(i, own)
		if own then store(lang, i, name, lines) else d.no[lang == "de" and "en" or "de"][i] = time() end
	end, true)
end
local function unreadable(list)
	for s in list:gmatch("%w+") do
		local id = G.from36(s)
		if id and F.asked[id] then F.asked[id], db().no[F.lang][id] = nil, time() end
	end
end
local function onMsg(kind, payload, sender, chan)
	if chan ~= "WHISPER" or not isOfficer() or not senderOff(sender) then return end
	if kind == "W" then
		if payload ~= myLang() then return end
		C_Timer.After(1 + math.random() * 4, function()
			local full = roster(sender)
			if full then comm.Send("H", payload, "WHISPER", true, full) end
		end)
	elseif kind == "Q" then
		local lang, list = payload:match("^(%a%a)~([%w,]+)$")
		if not lang or lang ~= myLang() or job then return end
		local j, n = { from = sender, out = {}, no = {}, open = 0, pack = list:sub(-#PACK) == PACK }, 0
		for s in list:gmatch("%w+") do
			local id = G.from36(s)
			if goodId(id) and n < BATCH then
				n, j.open = n + 1, j.open + 1
				read(id, function(i, name, lines)
					j.open = j.open - 1
					if name and lines then
						j.out[#j.out + 1] = { "I", G.to36(i) .. "~" .. name .. "~" .. lines }
					else
						j.no[#j.no + 1] = G.to36(i)
					end
				end, true)
			end
		end
		if n == 0 then return end
		job = j
		C_Timer.After(1, serve)
	elseif not F then
		return
	elseif kind == "H" then
		if F.state ~= "who" or payload ~= F.lang then return end
		F.helper, F.full, F.state = sender, roster(sender), "run"
		if not F.full then return finish(L.IT_LOST:format(sender, 0), 300) end
		askNext()
	elseif sender ~= F.helper then
		return
	elseif kind == "I" then
		F.t, F.busy = GetTime(), 0
		take(payload)
	elseif kind == "N" then
		F.t, F.busy = GetTime(), 0
		unreadable(payload)
	elseif kind == "E" then
		askNext()
	elseif kind == "Z" then
		-- kommt eine alte Antwort doppelt, ist nichts davon mehr gefragt
		local text = unpackText(payload)
		if not text then
			noPack = true
			return ask()
		end
		local before = next(F.asked)
		for rec in text:gmatch("[^\n]+") do
			if rec:find("~", 1, true) then take(rec) else unreadable(rec) end
		end
		if before and not next(F.asked) then askNext() end
	end
	if IT.draw then IT.draw() end
end

------------------------------------------------------------
-- Gesehene Items merken (Taschen, Bank, Haendler, Beute), nur beim Sammler
------------------------------------------------------------
local function see(id)
	local d = db()
	if d and goodId(id) then d.seen[id] = true end
end
local function seeLink(link)
	if type(link) == "string" and not G.Secret(link) then see(tonumber(link:match("item:(%d+)"))) end
end
local function seeBags(bags)
	for _, bag in ipairs(bags) do
		for slot = 1, (G.Call("C_Container.GetContainerNumSlots", bag) or 0) do
			see(G.Call("C_Container.GetContainerItemID", bag, slot))
		end
	end
end
local SEE = {
	BAG_UPDATE_DELAYED = function() seeBags(G.BagIds()) end,
	BANKFRAME_OPENED = function() seeBags(G.BankBagIds()) end,
	MERCHANT_SHOW = function()
		for i = 1, (G.Call("GetMerchantNumItems") or 0) do see(G.Call("GetMerchantItemID", i)) end
	end,
	LOOT_OPENED = function()
		for i = 1, (G.Call("GetNumLootItems") or 0) do seeLink(G.Call("GetLootSlotLink", i)) end
	end,
}

------------------------------------------------------------
-- Seite
------------------------------------------------------------
local page = CreateFrame("Frame")
local main = G.Panel(page)
main:SetAllPoints()
local onBtn = G.MakeToggle(main, 130, 24)
onBtn:SetPoint("TOPLEFT", 10, -10)
G.Tip(onBtn, function() return L.IT_ON_TIP end)
local getBtn = G.MakeButton(main, 150, 24)
getBtn:SetPoint("LEFT", onBtn, "RIGHT", 6, 0)
G.Tip(getBtn, function() return L.IT_GET_TIP end)
local rows = {}
for i = 1, 5 do
	local a = main:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	a:SetPoint("TOPLEFT", 14, -32 - i * 22)
	local b = main:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	b:SetPoint("TOPLEFT", 170, -32 - i * 22)
	b:SetPoint("RIGHT", -10, 0)
	b:SetJustifyH("LEFT")
	rows[i] = { a, b }
end
local function count(t)
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	return n
end
local function nowText()
	if F and F.state == "who" then return L.IT_ASK end
	if F then return (F.busy > 0 and L.IT_BUSY or L.IT_RUN):format(F.helper, F.got) end
	if sweeping and quietTime() then return L.IT_SWEEP:format(math.floor(db().sweep.pos * 100 / SWEEP)) end
	if left() > 0 then return quietTime() and L.IT_READ:format(left()) or L.IT_WAIT end
	return note or L.IT_IDLE
end
local function draw()
	if not page:IsVisible() then return end
	IT.drawn = GetTime()
	local d = db()
	if not d then return end
	onBtn:SetText(d.on and L.IT_ON or L.IT_OFF)
	onBtn:SetActive(d.on and true or false)
	getBtn:SetText(L.IT_GET:format(L["IT_" .. otherLang()]))
	local s = KeineZeitGuildDatenServer
	local t = type(s) == "table" and tonumber(s.erstellt)
	local function line(i, a, b)
		rows[i][1]:SetText(a)
		rows[i][2]:SetText(b)
	end
	for i, lang in ipairs({ "de", "en" }) do
		local ids, n = want(lang)
		line(i, L["IT_" .. lang], L.IT_HAVE:format(count(d.items[lang]), #ids - n) .. (n > 0 and L.IT_OLD:format(n) or ""))
	end
	local seen, known = 0, 0
	for _, how in pairs(d.seen) do
		if how == true then seen = seen + 1 else known = known + 1 end
	end
	line(3, L.IT_SEEN, known > 0 and L.IT_SEENS:format(seen, known) or tostring(seen))
	line(4, L.IT_LIST, t and date("%d.%m.%Y %H:%M", t) or L.IT_NOLIST)
	line(5, L.IT_NOW, nowText())
end
IT.draw = draw
onBtn:SetScript("OnClick", function()
	local d = db()
	if not d then return end
	d.on = not d.on
	if not d.on then stopOwn() end
	IT.ReadOwn()
	IT.Sweep()
	draw()
end)
getBtn:SetScript("OnClick", function() IT.Fetch() end)
page:SetScript("OnShow", draw)
T.AddPage("it", page, draw)

-- beim Einloggen (nach dem Trubel) und alle 4 Stunden. Die andere Sprache dazwischen immer wieder, solange etwas fehlt
local function round()
	C_Timer.After(4 * 3600, round)
	local d = db()
	if not d or not d.on then return end
	IT.ReadOwn()
	IT.Sweep()
end
local function auto()
	C_Timer.After(60, auto)
	local d = db()
	if not d or not d.on or F or GetTime() < nextAuto or not quietTime() then return end
	-- zuerst die Gildenliste frisch holen, sonst fluestert es jemanden an, der schon weg ist
	G.Call("C_GuildInfo.GuildRoster")
	C_Timer.After(3, IT.Fetch)
end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event)
	if event ~= "PLAYER_LOGIN" then
		if not G.demoWorld then pcall(SEE[event]) end
		return
	end
	loaded = G.Call("C_AddOns.IsAddOnLoaded", "KeineZeitGuildDaten") == true
	comm = G.NewComm("KeineZeitIT", onMsg, { whisper = true, quiet = true })
	if not loaded then return end
	db()
	for name in pairs(SEE) do pcall(ev.RegisterEvent, ev, name) end
	C_Timer.After(60, round)
	C_Timer.After(62, auto)
end)

T.Register({
	key = "it",
	order = 9,
	icon = "Interface\\Icons\\INV_Misc_Book_09",
	name = function() return L.IT_NAME end,
	desc = function() return L.IT_DESC end,
	officer = true,
	visible = function() return db() ~= nil and isOfficer() end,
})
