-- Keine Zeit Guild Professions: gemeinsamer AH Verlauf. Der Server legt alle Scans der Gilde zusammen, Saschas Addon
-- bekommt das Ergebnis ueber das Sync Programm und schickt fertige Tage an die Gilde. So rechnen alle mit den gleichen Zahlen.
-- Format und Regeln: Sync Konzept, "Schritt 2b". Eigener Speicher neben den eigenen Scans, darum geht davon nie etwas wieder hoch.
-- db.gver[Item] = "Tag:Bloecke;Tag:Bloecke", Tag = Anfang vom Tag (Minute, Basis 36), Bloecke = "Stunde Preis,Stunde Preis"
--   (Stunde ein Zeichen Basis 36 ab dem Anfang vom Tag, Preis Basis 36, fehlt er, gilt der davor)
-- db.gvday[Anfang] = { e = Ende, t = Stunden pro Block (2, 4, 8), m = 16 Zeichen, eins pro Teil }
--   Teil = Item Nummer modulo 16. h = von einem Offizier, s = von jemand anderem nachgeliefert, - = fehlt
local NS = KeineZeitGuild
if not NS or not NS.HistScans then return end

local TEILE, MAXN, KEEP = 16, 6000, 30
local DAYSOUT = 3        -- so viele neue Tage gehen pro Einloggen an die Gilde
local ANSWER = 100000    -- so viele Zeichen gehen hoechstens in eine Antwort, rund 8 Minuten
local PREFIX = "KeineZeitVerl"
local GUILD = "Keine Zeit"
local to36 = NS.to36
local comm

local GV = {}
NS.GV = GV

local function nowMin() return math.floor(time() / 60) end
local function busy() return InCombatLockdown() or (NS.InInstance and NS.InInstance()) or NS.demoWorld end
local function on() return NS.db and not NS.demoWorld and NS.HistOn and NS.HistOn() end
local function days()
	NS.db.gvday = NS.db.gvday or {}
	return NS.db.gvday
end
local function store()
	NS.db.gver = NS.db.gver or {}
	return NS.db.gver
end
-- gehoert der Verlauf zur Gilde, in der man gerade ist. Nur der Name zaehlt: im Schluessel steht auf Forever statt dem
-- Realm der Nachname, bei Twinks mit anderem Nachnamen waere er anders
local function mine()
	local g = NS.CurGuildName()
	return g ~= nil and (NS.db.gvg == nil or NS.GuildNameOf(NS.db.gvg) == g)
end

------------------------------------------------------------
-- Bloecke lesen und schreiben
------------------------------------------------------------
-- Text -> { { Stunde, Preis }, ... }, nil wenn etwas nicht stimmt
local function decode(body)
	local out, last, h0 = {}, nil, -1
	for x in body:gmatch("[^,]+") do
		local a, b = x:match("^(%w)(%w*)$")
		local h = a and tonumber(a, 36)
		if not h or h <= h0 or h > 24 or #b > 8 then return nil end
		last = b ~= "" and tonumber(b, 36) or last
		if not last or last < 1 then return nil end
		h0 = h
		out[#out + 1] = { h, last }
	end
	return #out > 0 and out or nil
end
local function encode(list)
	local t, last = {}, nil
	for i, x in ipairs(list) do
		t[i] = to36(x[1]) .. (x[2] ~= last and to36(x[2]) or "")
		last = x[2]
	end
	return table.concat(t, ",")
end
-- auf groebere Bloecke bringen, der tiefste zaehlt
local function thin(body, t)
	local list = decode(body)
	if not list then return nil end
	local out = {}
	for _, x in ipairs(list) do
		local h, o = x[1] - x[1] % t, out[#out]
		if o and o[1] == h then o[2] = math.min(o[2], x[2]) else out[#out + 1] = { h, x[2] } end
	end
	return encode(out)
end
local function teil(id) return id % TEILE + 1 end
local function mark(d, b) return d and d.m:sub(b, b) or "-" end
local function setMark(d, b, c) d.m = d.m:sub(1, b - 1) .. c .. d.m:sub(b + 1) end

------------------------------------------------------------
-- Fuer Anzeige und Prognose (PreisVerlauf.lua)
------------------------------------------------------------
-- alle Tage von einem Item: { s = Anfang, d = Tag, hard = von einem Offizier, l = Bloecke }
local function read(id)
	local out = {}
	local s = NS.db and NS.db.gver and NS.db.gver[id]
	if not s then return out end
	local all, b = days(), teil(id)
	for a, body in s:gmatch("(%w+):([^;]+)") do
		local at = tonumber(a, 36)
		local d = all[at]
		local l = d and mark(d, b) ~= "-" and decode(body)
		if l then out[#out + 1] = { s = at, d = d, hard = mark(d, b) == "h", l = l } end
	end
	return out
end
-- Tagespreis = mittlerer Preis der Bloecke: Tag seit 1970 -> { Preis, von einem Offizier }
function GV.Days(id)
	local out = {}
	for _, x in ipairs(read(id)) do
		local p = {}
		for i, y in ipairs(x.l) do p[i] = y[2] end
		table.sort(p)
		out[math.floor((x.s + 720) / 1440)] = { p[math.floor((#p + 1) / 2)], x.hard }
	end
	return out
end
-- Scans mit Uhrzeit: eigene, an fertigen Tagen die gemeinsamen (Mitte vom Block). Nachgelieferte Tage fuellen nur Luecken.
-- fine: in den letzten drei Tagen die eigenen genauen Scans zeigen, wenn es welche gibt
function GV.Scans(id, fine)
	local own, com = NS.HistScans(id), read(id)
	if #com == 0 then return own end
	local out, weg, now = {}, {}, nowMin()
	for _, x in ipairs(com) do
		local have = false
		for _, e in ipairs(own) do
			if e[1] >= x.s and e[1] < x.d.e then have = true break end
		end
		if not have or (x.hard and not (fine and now - x.d.e < 3 * 1440)) then
			weg[#weg + 1] = x
			for _, y in ipairs(x.l) do out[#out + 1] = { x.s + y[1] * 60 + x.d.t * 30, y[2] } end
		end
	end
	for _, e in ipairs(own) do
		local keep = true
		for _, x in ipairs(weg) do
			if e[1] >= x.s and e[1] < x.d.e then keep = false break end
		end
		if keep then out[#out + 1] = e end
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end
-- steht dieser Scan schon im gemeinsamen Verlauf (nur von Offizieren). Dann braucht es den eigenen nach drei Tagen nicht mehr
function GV.Covers(id, min)
	local s = NS.db and NS.db.gver and NS.db.gver[id]
	if not s then return false end
	for at, d in pairs(days()) do
		if min >= at and min < d.e then return mark(d, teil(id)) == "h" and (";" .. s):find(";" .. to36(at) .. ":", 1, true) ~= nil end
	end
	return false
end

------------------------------------------------------------
-- Eintragen und Aufraeumen
------------------------------------------------------------
local count
local function countOf()
	if not count then
		count = 0
		for _ in pairs(store()) do count = count + 1 end
	end
	return count
end
-- einen Tag aus dem Text von einem Item nehmen
local function without(s, a)
	local t = {}
	for x in s:gmatch("[^;]+") do
		if x:match("^%w+") ~= a then t[#t + 1] = x end
	end
	return #t > 0 and table.concat(t, ";") or nil
end
-- alle Items nach und nach durchgehen: fn(Item, Text) -> neuer Text oder nil
local function walk(fn, done)
	local g, ids, i = store(), {}, 1
	for id in pairs(g) do ids[#ids + 1] = id end
	local function step()
		if InCombatLockdown() then C_Timer.After(5, step) return end
		if g ~= NS.db.gver then return end -- inzwischen kam ein ganz neuer Stand
		for _ = 1, 40 do
			local id = ids[i]
			if not id then
				count = nil
				if done then done() end
				return
			end
			i = i + 1
			if g[id] then g[id] = fn(id, g[id]) end
		end
		C_Timer.After(0.05, step)
	end
	step()
end
-- Stufe von einem Tag: die letzten 7 Tage 2 Stunden, dann 4, ab 14 Tagen 8. nil = zu alt
local function tierOf(d, last)
	local k = math.floor((last - d.e) / 1440 + 0.5)
	return k < 7 and 2 or k < 14 and 4 or k < KEEP and 8 or nil
end
local function clean()
	local all, last, low = days(), 0, nowMin() - (KEEP + 1) * 1440
	for at, d in pairs(all) do
		if type(d) ~= "table" or type(d.e) ~= "number" or type(d.m) ~= "string" or #d.m ~= TEILE or d.e < low then all[at] = nil end
	end
	for _, d in pairs(all) do last = math.max(last, d.e) end
	local todo = {}
	for at, d in pairs(all) do
		local t = tierOf(d, last)
		if not t then all[at] = nil elseif t > d.t then todo[to36(at)] = t end
	end
	for at in pairs(NS.db.gvsent or {}) do if not all[at] then NS.db.gvsent[at] = nil end end
	walk(function(_, s)
		local t = {}
		for a, body in s:gmatch("(%w+):([^;]+)") do
			-- was zu keinem Tag mehr gehoert, faellt weg
			if all[tonumber(a, 36)] then
				if todo[a] then body = thin(body, todo[a]) end
				if body then t[#t + 1] = a .. ":" .. body end
			end
		end
		return #t > 0 and table.concat(t, ";") or nil
	end, function()
		for a, t in pairs(todo) do
			local d = all[tonumber(a, 36)]
			if d and t > d.t then d.t = t end
		end
	end)
end

-- einen Teil von einem Tag uebernehmen. flag "h" = von einem Offizier und dort auch so angekommen
local function put(at, e, t, b, flag, text)
	local all, g, a = days(), store(), to36(at)
	local d = all[at]
	local cur = mark(d, b)
	if cur == "h" or cur == flag then return false end
	local new = {}
	for i, body in text:gmatch("(%w+):([^;]+)") do
		local id = tonumber(i, 36)
		if not id or id < 1 or id >= 2000000 or teil(id) ~= b then return false end
		local l = decode(body)
		if not l then return false end
		-- von Mitgliedern: weit unter dem bekannten Preis ist ein Fehler oder Absicht
		local k, ok = NS.db.gprice and NS.db.gprice[id], true
		if flag ~= "h" and k and k[1] then
			for _, x in ipairs(l) do if x[2] < k[1] / 10 then ok = false end end
		end
		if ok then new[id] = body end
	end
	if not d then
		d = { e = e, t = t, m = ("-"):rep(TEILE) }
		all[at] = d
	end
	-- was schon da war (nachgeliefert), macht dem Offizier Platz
	if cur ~= "-" then
		for id, s in pairs(g) do
			if teil(id) == b then g[id] = without(s, a) end
		end
		count = nil
	end
	for id, body in pairs(new) do
		if g[id] or countOf() < MAXN then
			-- die Teile von einem Tag haben alle die gleiche Stufe, die groebere gilt
			if t < d.t then body = thin(body, d.t) end
			if not g[id] then count = count + 1 end
			g[id] = (g[id] and g[id] .. ";" or "") .. a .. ":" .. body
		end
	end
	if t > d.t then
		for id, s in pairs(g) do
			if not new[id] then
				g[id] = s:gsub("(%w+):([^;]+)", function(x, body) if x == a then return a .. ":" .. (thin(body, t) or body) end end)
			end
		end
		d.t = t
	end
	setMark(d, b, flag)
	return true
end

------------------------------------------------------------
-- Vom Server (nur mit dem Zusatz Addon KeineZeitGuildDaten, Datei Verlauf.lua)
------------------------------------------------------------
-- die letzten 30 Tage vor bis, aeltester zuerst: { Anfang, Ende }. bis ist Mitternacht hier, auch bei der Zeitumstellung
local function calendar(bis)
	local out, e = {}, bis
	for _ = 1, KEEP do
		local d = date("*t", e * 60)
		local s = e - 1440
		if d.hour == 0 and d.min == 0 then s = math.floor(time({ year = d.year, month = d.month, day = d.day - 1, hour = 0 }) / 60) end
		table.insert(out, 1, { s, e })
		e = s
	end
	return out
end
function GV.Import(done)
	local v = KeineZeitGuildDatenVerlauf
	KeineZeitGuildDatenVerlauf = nil -- gross, danach braucht es niemand mehr
	if type(v) ~= "table" or v.version ~= 1 or type(v.bis) ~= "number" or type(v.items) ~= "table" then return false end
	if v.bis > nowMin() or NS.CurGuildName() ~= GUILD or not NS.CurGuild() then return false end
	-- gleicher Tag, aber neu gerechnet (zb mit Preisen der Gilde): dann ist die Stand Nummer anders
	if v.bis == NS.db.gvbis and v.stand == NS.db.gvstand and next(days()) then return false end
	local cal, g, meta, ids, i = calendar(v.bis), {}, {}, {}, 1
	for id in pairs(v.items) do ids[#ids + 1] = id end
	local function one(id, text)
		local t, cur, list = {}, 1, {}
		local function flush()
			if #list > 0 then
				local c = cal[cur]
				meta[c[1]] = meta[c[1]] or { e = c[2], t = tierOf({ e = c[2] }, v.bis), m = ("h"):rep(TEILE) }
				t[#t + 1] = to36(c[1]) .. ":" .. encode(list)
			end
			list = {}
		end
		for a, b in text:gmatch("(%w+):(%w+)") do
			local m, p = tonumber(a, 36), tonumber(b, 36)
			while cal[cur] and m >= cal[cur][2] do
				flush()
				cur = cur + 1
			end
			if not cal[cur] then break end
			local h = (m - cal[cur][1]) / 60
			if h >= 0 and h == math.floor(h) and h <= 24 and (#list == 0 or list[#list][1] < h) then list[#list + 1] = { h, p } end
		end
		if cal[cur] then flush() end
		return #t > 0 and table.concat(t, ";") or nil
	end
	local function step()
		if InCombatLockdown() then C_Timer.After(5, step) return end
		for _ = 1, 8 do
			local id = ids[i]
			if not id then
				-- erst wenn alles gelesen ist, gilt der neue Stand
				local db = NS.db
				db.gver, db.gvday, db.gvbis, db.gvstand, db.gvg, count = g, meta, v.bis, v.stand, NS.CurGuild(), nil
				if NS.Changed then NS.Changed() end
				if done then done() end
				return
			end
			i = i + 1
			if type(id) == "number" and type(v.items[id]) == "string" then g[id] = one(id, v.items[id]) end
		end
		C_Timer.After(0.05, step)
	end
	step()
	return true
end

------------------------------------------------------------
-- An die Gilde. V: an ~ Anfang ~ Ende ~ Stufe ~ Teil ~ h oder s ~ Item:Bloecke;Item:Bloecke
-- W: was man schon hat, "Anfang:*" = ganz, sonst 16 Zeichen, 1 = da. Antworten sieht die ganze Gilde
------------------------------------------------------------
local out, running, lastV = {}, false, -1000
local left = 0
local function pack(at, b)
	local d, a, t = days()[at], to36(at), {}
	for id, s in pairs(store()) do
		if teil(id) == b then
			local body = (";" .. s):match(";" .. a .. ":([^;]+)")
			if body then t[#t + 1] = to36(id) .. ":" .. body end
		end
	end
	return table.concat({ a, to36(d.e), d.t, b, mark(d, b) }, "~") .. "~" .. table.concat(t, ";")
end
-- immer nur ein Teil in der Schlange, damit alles andere dazwischen kommt
local function pump()
	local x = out[1]
	if not x then running = false return end
	if busy() or NS.CommQueue() > 0 then C_Timer.After(2, pump) return end
	table.remove(out, 1)
	local d = days()[x.at]
	if comm and mine() and d and mark(d, x.b) ~= "-" and (not x.to or left > 0) then
		local text = pack(x.at, x.b)
		if x.to then left = left - #text end
		comm.Send("V", (x.to or "") .. "~" .. text, "GUILD")
		if x.last then
			NS.db.gvsent = NS.db.gvsent or {}
			NS.db.gvsent[x.at] = true
		end
	end
	C_Timer.After(1, pump)
end
local function start()
	if not running and #out > 0 then
		running = true
		pump()
	end
end
local function newest()
	local l = {}
	for at in pairs(days()) do l[#l + 1] = at end
	table.sort(l, function(a, b) return a > b end)
	return l
end
-- neue Tage vom Server, die neuesten zuerst. Nur als Offizier, sonst zaehlen sie bei den anderen nur als nachgeliefert
local function spread()
	if not on() or not mine() or not NS.db.gvbis then return end
	if not NS.IsHighRank(NS.Me()) then return end
	local sent, n = NS.db.gvsent or {}, 0
	for _, at in ipairs(newest()) do
		if not sent[at] and n < DAYSOUT then
			n = n + 1
			for b = 1, TEILE do out[#out + 1] = { at = at, b = b, last = b == TEILE } end
		end
	end
	start()
end

local pending, answered = {}, {}
local got, askAt = false, nil
local function ask()
	if not on() or not comm or not IsInGuild() or not mine() then return end
	-- es laeuft gerade etwas: danach schauen, was dann noch fehlt
	if busy() or GetTime() - lastV < 30 then C_Timer.After(60, ask) return end
	local t = {}
	for i, at in ipairs(newest()) do
		local m = days()[at].m
		t[i] = to36(at) .. ":" .. (m:find("-", 1, true) and m:gsub("[hs]", "1"):gsub("%-", "0") or "*")
	end
	got, askAt = false, GetTime()
	NS.db.gvask = time()
	comm.Send("W", table.concat(t, ","), "GUILD")
end
local function answer(to, have)
	left = ANSWER
	for _, at in ipairs(newest()) do
		local d, m = days()[at], have[at]
		for b = 1, TEILE do
			if m ~= "*" and mark(d, b) ~= "-" and (not m or m:sub(b, b) ~= "1") then out[#out + 1] = { at = at, b = b, to = to } end
		end
	end
	start()
end

local function handler(kind, payload, sender)
	if not on() or not mine() then return end
	if kind == "V" then
		lastV = GetTime()
		local to, a, e, t, b, flag, text = payload:match("^([^~]*)~(%w+)~(%w+)~([248])~(%d+)~([hs])~(.*)$")
		if not to then return end
		if to ~= "" then pending[to] = nil end
		local at, now = tonumber(a, 36), nowMin()
		e, t, b = tonumber(e, 36), tonumber(t), tonumber(b)
		if b < 1 or b > TEILE or at < now - (KEEP + 2) * 1440 or e > now + 10 or e - at < 1380 or e - at > 1500 then return end
		-- ein Tag hat ueberall den gleichen Anfang. Passt er nicht zu dem, was schon da ist, gilt das Alte
		for x, d in pairs(days()) do
			if x ~= at and x < e and at < d.e then return end
		end
		if to == NS.Short(NS.Me()) then got = true end
		if flag == "h" and not NS.IsHighRank(sender) then flag = "s" end
		if put(at, e, t, b, flag, text) then
			NS.db.gvg = NS.db.gvg or NS.CurGuild()
			if NS.Later then NS.Later("gver", 3, function() if NS.Changed then NS.Changed() end end) end
		end
	elseif kind == "W" then
		if not next(days()) or answered[sender] and GetTime() - answered[sender] < 600 then return end
		local have, n = {}, 0
		for a, m in payload:gmatch("(%w+):([%*01]+)") do
			local at = tonumber(a, 36)
			if m == "*" or #m == TEILE then have[at] = m end
		end
		for at, d in pairs(days()) do
			for b = 1, TEILE do
				local m = have[at]
				if m ~= "*" and mark(d, b) ~= "-" and (not m or m:sub(b, b) ~= "1") then n = n + 1 end
			end
		end
		if n == 0 then return end
		pending[sender] = true
		-- Offiziere zuerst, ihre Tage zaehlen mehr
		C_Timer.After(NS.IsHighRank(NS.Me()) and 3 + math.random() * 12 or 20 + math.random() * 25, function()
			if not pending[sender] then return end
			pending[sender] = nil
			-- laeuft schon etwas, fragt er spaeter nochmal
			if busy() or running or GetTime() - lastV < 20 then return end
			answered[sender] = GetTime()
			answer(sender, have)
		end)
	end
end
GV.Test = { put = put, encode = encode, decode = decode, thin = thin, clean = clean, ask = ask, calendar = calendar }

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
	if NS.NewComm then comm = NS.NewComm(PREFIX, handler, { quiet = true }) end
	C_Timer.After(35, function()
		if not NS.db then return end
		local ok, neu = pcall(GV.Import, spread)
		if ok and neu then return end
		pcall(clean)
		C_Timer.After(30, spread)
	end)
	-- wer den Verlauf selbst vom Server bekommt, braucht nicht zu fragen
	C_Timer.After(120 + math.random() * 180, function()
		if NS.db and not NS.db.gvbis and time() - (NS.db.gvask or 0) > 3600 then ask() end
	end)
	-- kam auf die letzte Frage etwas, gibt es vielleicht noch mehr
	C_Timer.NewTicker(300, function()
		if got and askAt and GetTime() - askAt > 1500 then ask() end
	end)
end)
