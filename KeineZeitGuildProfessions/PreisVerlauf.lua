-- Keine Zeit Guild Professions: AH Preis Verlauf der letzten 30 Tage, ein Wert pro Tag und Item.
-- Gefuellt wird er aus "Preise teilen" (Prices.lua) und aus eigenen Scans. Fehlen Tage, weil man weg war,
-- fragt das Addon hoechstens einmal am Tag in der Gilde nach, genau einer antwortet.
-- Dazu die einzelnen Scans mit Uhrzeit (db.gscan, siehe unten), die werden mit dem Alter ausgeduennt.
-- db.ghist[Item] = "neuester Tag;Preis,Preis,,Preis" (Basis 36, neuester zuerst, leer = kein Scan)
local NS = KeineZeitGuild
local L = NS.L

local DAYS, MAXN = 30, 6000
local BACK, MAXSEND = 7, 3000 -- so viele Tage zurueck wird nachgefragt, so viele Werte gehen hoechstens in eine Antwort
local LIMIT = 0.10            -- ab 10 Prozent unter oder ueber dem Mittel: guenstig oder eher warten
local MINDAYS, MINWEEK = 7, 24
local AHEAD = 7               -- so viele Tage schaut die Prognose voraus

local function today() return math.floor(time() / 86400) end
local function store()
	NS.db.ghist = NS.db.ghist or {}
	return NS.db.ghist
end
local count = nil
local function countOf()
	if not count then
		count = 0
		for _ in pairs(store()) do count = count + 1 end
	end
	return count
end

-- Text -> neuester Tag, Werte (0 = neuester Tag, 1 = Tag davor ...)
local function parse(s)
	local a, b = (type(s) == "string" and s or ""):match("^(%w+);(.*)$")
	local last = a and tonumber(a, 36)
	if not last then return nil, {} end
	local v, i = {}, 0
	for p in (b .. ","):gmatch("(%w*),") do
		if i >= DAYS then break end
		if p ~= "" then v[i] = tonumber(p, 36) end
		i = i + 1
	end
	return last, v
end
local function build(last, v)
	local t, hi = {}, 0
	for i = 0, DAYS - 1 do if v[i] then hi = i end end
	for i = 0, hi do t[#t + 1] = v[i] and NS.to36(v[i]) or "" end
	return NS.to36(last) .. ";" .. table.concat(t, ",")
end

-- einen Tag eintragen. fill: nur, wenn der Tag noch leer ist (nachgelieferte Werte aendern nie etwas)
function NS.HistPut(id, day, price, fill)
	if not NS.db or NS.demoWorld then return false end
	local t = today()
	if type(price) ~= "number" or price <= 0 or day > t + 1 or day <= t - DAYS then return false end
	price = math.floor(price)
	local h = store()
	local last, v = parse(h[id])
	if not last then
		if countOf() >= MAXN then return false end
		if h[id] == nil then count = count + 1 end
		h[id] = build(day, { [0] = price })
		return true
	end
	if day > last then
		local n, d = {}, day - last
		for i = 0, DAYS - 1 - d do n[i + d] = v[i] end
		last, v = day, n
	end
	local i = last - day
	if i >= DAYS or v[i] == price or (fill and v[i]) then return false end
	v[i] = price
	h[id] = build(last, v)
	return true
end

------------------------------------------------------------
-- Einzelne Scans mit Uhrzeit: db.gscan[Item] = "Minute:Preis;Minute:Preis:Menge;..." (Basis 36, aeltester zuerst)
-- 0 bis 3 Tage: jede Aenderung. 3 bis 7: tiefster pro 2 Stunden. 7 bis 14: pro 4 Stunden. 14 bis 30: pro 8 Stunden (Nacht, Tag, Abend).
-- Eigene Scans, die der Server noch nicht hat, bleiben mit Archiv bis 7 Tage genau.
-- Danach weg, ausser das Archiv fuer die Webseite ist an (opts.histArchive, nur Offiziere sehen den Haken)
-- Mit Archiv hat jeder eigene Scan ein drittes Feld, die Menge oder 0. Daran erkennt man ihn. Zum Server gehen beide,
-- eigene und Preise aus der Gilde getrennt
------------------------------------------------------------
local FINE, HALF, MID = 3, 7, 14
local MAXLEN = 6000 -- Zeichen pro Item, Schutz gegen Unsinn (ohne Archiv sind es im Normalfall unter 1500)
-- Minuten zwischen Weltzeit und Uhrzeit hier
local function zone()
	local t = time()
	local u = date("!*t", t)
	u.isdst = date("*t", t).isdst
	return math.floor((t - time(u)) / 60 + 0.5)
end
function NS.HistArchive()
	return NS.db and NS.db.opts and NS.db.opts.histArchive == true
end
function NS.HistScans(id)
	local out = {}
	for a, b, c in ((NS.db.gscan and NS.db.gscan[id] or "") .. ";"):gmatch("(%w+):(%w+):?(%w*);") do
		out[#out + 1] = { tonumber(a, 36), tonumber(b, 36), c ~= "" and tonumber(c, 36) or nil }
	end
	return out
end
-- own: eigener Scan, dann mit Menge (nur fuers Archiv)
function NS.HistScan(id, min, price, own)
	if not NS.db or NS.demoWorld or type(price) ~= "number" or price <= 0 then return end
	min, price = math.floor(min), math.floor(price)
	-- genau 12 Uhr Weltzeit heisst: Uhrzeit war nicht bekannt
	if min % 1440 == 720 then return end
	NS.db.gscan = NS.db.gscan or {}
	local s = NS.db.gscan[id]
	if s then
		local a, b, c = s:match("(%w+):(%w+):?(%w*)[^;]*$")
		local t, p = tonumber(a or "", 36), tonumber(b or "", 36)
		-- gleicher Preis am gleichen Tag: nichts Neues. Fuers Archiv zaehlt der eigene Scan trotzdem, wenn der letzte von anderen war
		local mine = own and NS.HistArchive() and c == ""
		if t and (min <= t or (p == price and math.floor(t / 1440) == math.floor(min / 1440) and not mine)) then return end
		if #s > MAXLEN and not NS.HistArchive() then return end
	elseif not (NS.db.ghist and NS.db.ghist[id]) then
		return -- die Obergrenze fuer Items gilt auch hier
	end
	local e = NS.to36(min) .. ":" .. NS.to36(price)
	if own and NS.HistArchive() then
		local db = Auctionator and Auctionator.Database
		local ok, h = false, nil
		if type(db) == "table" and type(db.GetPriceHistory) == "function" then ok, h = pcall(db.GetPriceHistory, db, tostring(id)) end
		local q = ok and type(h) == "table" and type(h[1]) == "table" and h[1].available
		e = e .. ":" .. NS.to36(type(q) == "number" and q > 0 and math.floor(q) or 0)
	end
	NS.db.gscan[id] = s and (s .. ";" .. e) or e
end
-- bis zu dieser Minute hat der Server die eigenen Scans und die Preise der Gilde bestaetigt (schreibt das Sync Programm ins Zusatz Addon)
local function confirmed()
	local s = KeineZeitGuildDatenServer
	local a = type(s) == "table" and type(s.ahpreise) == "table" and s.ahpreise or {}
	return type(a.bis) == "number" and a.bis or 0, type(a.gilde_bis) == "number" and a.gilde_bis or 0
end
-- ausduennen, gibt den neuen Text (nil = nichts mehr da). Mit Archiv (keep) bleiben eigene Scans, bis der Server sie hat (bis),
-- und Preise der Gilde auch (gbis)
function NS.HistThin(id, now, off, keep, bis, gbis)
	local list, out, at = NS.HistScans(id), {}, {}
	for _, e in ipairs(list) do
		local days = (now - e[1]) / 1440
		local block
		if days > DAYS and (not keep or e[1] <= ((e[3] and bis or not e[3] and gbis) or 0)) then block = false
		-- steht der Tag schon im gemeinsamen Verlauf, braucht es den eigenen Scan nur fuers Archiv
		elseif days > FINE and not keep and NS.GV and NS.GV.Covers(id, e[1]) then block = false
		elseif days > MID then block = "c" .. math.floor((e[1] + off) / 480)
		elseif days > HALF then block = "b" .. math.floor((e[1] + off) / 240)
		elseif days > FINE and not (keep and e[3] and e[1] > (bis or 0)) then block = "a" .. math.floor((e[1] + off) / 120) end
		-- eigene und fremde Werte nie mischen, sonst gilt ein fremder Preis als eigener Scan
		if block and keep and e[3] then block = block .. "o" end
		if block == nil then
			out[#out + 1] = e
		elseif block then
			local i = at[block]
			if not i then
				out[#out + 1] = e
				at[block] = #out
			else
				local o = out[i]
				local q = (o[3] or e[3]) and math.max(o[3] or 0, e[3] or 0) or nil
				if e[2] < o[2] then o = e end
				out[i] = { o[1], o[2], q }
			end
		end
	end
	if #out == 0 then return nil end
	table.sort(out, function(x, y) return x[1] < y[1] end)
	local t = {}
	for i, e in ipairs(out) do t[i] = NS.to36(e[1]) .. ":" .. NS.to36(e[2]) .. (e[3] and (":" .. NS.to36(e[3])) or "") end
	return table.concat(t, ";")
end
-- alle Items einer Tabelle nach und nach durchgehen, damit es nicht ruckelt: fn(Item, Wert).
-- Pro Bild hoechstens per Items und nach 4 Millisekunden ist Schluss
local function portions(t, per, fn, done)
	local ids, i = {}, 1
	for id in pairs(t) do ids[#ids + 1] = id end
	local function step()
		if InCombatLockdown() then C_Timer.After(5, step) return end
		local from = debugprofilestop and debugprofilestop() or 0
		for _ = 1, per do
			if debugprofilestop and debugprofilestop() - from > 4 then break end
			local id = ids[i]
			if not id then
				if done then done() end
				return
			end
			i = i + 1
			if t[id] ~= nil then fn(id, t[id]) end
		end
		C_Timer.After(0.05, step)
	end
	step()
end
local function thinAll(done)
	local g = NS.db.gscan
	if not g then return done() end
	local now, off, keep = math.floor(time() / 60), zone(), NS.HistArchive()
	local bis, gbis = confirmed()
	portions(g, 8, function(id, s)
		-- alles noch frisch: nichts zu tun
		local first = type(s) == "string" and tonumber(s:match("^(%w+):") or "", 36)
		if not first or now - first > FINE * 1440 then
			g[id] = type(s) == "string" and NS.HistThin(id, now, off, keep, bis, gbis) or nil
		end
	end, done)
end

-- Beim Ausloggen: eigene Scans, die der Server noch nicht hat, ins Zusatz Addon legen. Von dort holt sie das Sync Programm.
-- von = bis hierhin war beim Schreiben schon bestaetigt, bis = bis hierhin ist es vollstaendig
-- gilde = Preise aus der Gilde, ab gvon. Die kommen oft verspaetet an, darum immer sieben Tage doppelt
function NS.HistExport()
	if NS.demoWorld or not NS.db or NS.Call("C_AddOns.IsAddOnLoaded", "KeineZeitGuildDaten") ~= true then return end
	if type(KeineZeitGuildDatenDB) ~= "table" then KeineZeitGuildDatenDB = {} end
	local d = KeineZeitGuildDatenDB
	if not NS.HistArchive() then d.ah = nil return end
	local von, gbis = confirmed()
	local gvon, bis, items, gilde = math.max(0, gbis - 7 * 1440), math.floor(time() / 60) - 1, {}, {}
	-- Preise vom letzten AH Besuch noch nicht alle eingetragen: dann ist es nur bis davor vollstaendig
	local ah = NS.db.lastAH
	if type(ah) == "number" and NS.db.ahChecked ~= ah then bis = math.min(bis, ah - 1) end
	for id, s in pairs(NS.db.gscan or {}) do
		local out, og = {}, {}
		for a, b, c in ((type(s) == "string" and s or "") .. ";"):gmatch("(%w+):(%w+):?(%w*);") do
			local t = tonumber(a, 36)
			if t and t <= bis then
				if c == "" then
					if t > gvon then og[#og + 1] = a .. ":" .. b end
				elseif t > von then
					out[#out + 1] = a .. ":" .. b .. ":" .. c
				end
			end
		end
		if #out > 0 then items[id] = table.concat(out, ";") end
		if #og > 0 then gilde[id] = table.concat(og, ";") end
	end
	d.ah = { v = 1, von = von, bis = bis, items = items, gvon = gvon, gilde = gilde }
end

-- guenstigste Tageszeit (Mitte vom Block zu drei Stunden) oder nil.
-- Erst wenn mindestens drei Bloecke je fuenf verschiedene Tage haben. Nur die letzten 14 Tage, die sind fein genug
function NS.HistBestHour(id, med, scans)
	local now, off = math.floor(time() / 60), zone()
	local b, c, best, at, all = {}, 0, nil, nil, 0
	for _, e in ipairs(scans or NS.HistScans(id)) do
		if now - e[1] <= MID * 1440 then
			local l = e[1] + off
			local i, day = math.floor(l % 1440 / 180), math.floor(l / 1440)
			b[i] = b[i] or { n = 0, d = {} }
			-- pro Tag und Block zaehlt der tiefste
			if not b[i].d[day] then b[i].n = b[i].n + 1 end
			b[i].d[day] = math.min(b[i].d[day] or math.huge, e[2])
		end
	end
	for i = 0, 7 do
		if b[i] and b[i].n >= 5 then
			local sum = 0
			for _, p in pairs(b[i].d) do sum = sum + math.max(0.5, math.min(2, p / med)) end
			local a = sum / b[i].n
			c, all = c + 1, all + a
			if not best or a < best then best, at = a, i end
		end
	end
	if c < 3 or best > all / c * 0.96 then return nil end
	return at * 3 + 1
end

-- Tagespreise der letzten 30 Tage, 30 = heute. Fertige Tage aus dem gemeinsamen Verlauf (Gemeinsam.lua) gehen vor,
-- nachgelieferte fuellen nur Luecken. nil = gar nichts da
local function daysOf(id)
	local t, days = today(), {}
	local last, v = parse(store()[id])
	for i = 0, last and DAYS - 1 or -1 do
		local pos = DAYS - (t - (last - i))
		if v[i] and pos >= 1 and pos <= DAYS then days[pos] = v[i] end
	end
	for d, x in pairs(NS.GV and NS.GV.Days(id) or {}) do
		local pos = DAYS - (t - d)
		if pos >= 1 and pos <= DAYS and (x[2] or not days[pos]) then days[pos] = x[1] end
	end
	return next(days) and days or nil
end

-- Auswertung: days[1..30] (30 = heute, nil = kein Scan), n, Mittel (Median), tiefster und hoechster Preis, Wochentag
function NS.HistInfo(id)
	if not NS.db or not id then return nil end
	local days, sorted = daysOf(id), {}
	if not days then return nil end
	local t = today()
	local lo, loAt, hi
	-- von neu nach alt: bei gleichem Preis zaehlt der neuere Tag
	for pos = DAYS, 1, -1 do
		local p = days[pos]
		if p then
			sorted[#sorted + 1] = p
			if not lo or p < lo then lo, loAt = p, DAYS - pos end
			if not hi or p > hi then hi = p end
		end
	end
	local n = #sorted
	table.sort(sorted)
	local med = (n % 2 == 1) and sorted[(n + 1) / 2] or (sorted[n / 2] + sorted[n / 2 + 1]) / 2
	local r = { days = days, n = n, med = med, lo = lo, loAt = loAt, hi = hi, first = t - DAYS }
	-- Prognose Preis: das untere Drittel der letzten 14 Tage. An echten Daten geprueft (Dezember 2026):
	-- in rund zwei von drei Faellen wird das in den naechsten 7 Tagen erreicht. Der tiefste Wert waere oft ein Ausreisser
	local late = {}
	for pos = DAYS - 13, DAYS do if days[pos] then late[#late + 1] = days[pos] end end
	if #late >= MINDAYS then
		table.sort(late)
		r.goal = late[math.floor((#late - 1) / 3 + 0.5) + 1]
	end
	-- Wochentag: jeder Tag gegen die Tage rundherum (so stoert ein Trend nicht), davon der mittlere Wert.
	-- Zaehlt nur, wenn es in mindestens drei Wochen und fast jedes Mal so war, ein einzelner Ausreisser reicht nie
	if n >= MINWEEK then
		local by = {}
		for pos, p in pairs(days) do
			local w = {}
			for k = pos - 3, pos + 3 do if days[k] then w[#w + 1] = days[k] end end
			if #w >= 4 then
				table.sort(w)
				local wd = (r.first + pos + 4) % 7 -- 0 = Sonntag
				by[wd] = by[wd] or {}
				table.insert(by[wd], p / w[math.floor((#w + 1) / 2)])
			end
		end
		local best
		for wd = 0, 6 do
			local q = by[wd]
			if q and #q >= 3 then
				table.sort(q)
				local under = 0
				for _, x in ipairs(q) do if x <= 0.98 then under = under + 1 end end
				local m = q[math.floor((#q + 1) / 2)]
				if m <= 0.95 and under >= #q * 0.75 and (not best or m < best) then best, r.wd = m, wd end
			end
		end
		r.wdOff = r.wd and best -- 0.92 = im Schnitt 8% tiefer als die Tage rundherum
	end
	-- fuer die Linie die eigenen genauen Scans, fuer die Uhrzeit bei allen die gleichen
	r.scans = NS.GV and NS.GV.Scans(id, true) or NS.HistScans(id)
	r.hour = NS.HistBestHour(id, med, NS.GV and NS.GV.Scans(id) or r.scans)
	return r
end
-- guenstigster Wochentag vom ganzen Auktionshaus (0 = Sonntag), nil ohne klares Muster. Ein Tag gegen die Tage
-- rundherum wie oben, davon der Schnitt ueber bis zu 120 Items mit genug Verlauf. Einmal pro Tag gerechnet
local wkDay, wkBest
function NS.HistWeekday()
	local t = today()
	if wkDay == t then return wkBest end
	-- immer die gleichen Items, damit bei allen das Gleiche herauskommt. Hoechstens 240 anschauen, das dauert sonst
	local ids, sum, cnt, seen = {}, {}, {}, 0
	for id in pairs(store()) do ids[#ids + 1] = id end
	table.sort(ids)
	for k = 1, math.min(240, #ids) do
		local v, n = daysOf(ids[k]) or {}, 0
		for _ in pairs(v) do n = n + 1 end
		if n >= MINWEEK then
			seen = seen + 1
			for i, p in pairs(v) do
				local w = {}
				for x = i - 3, i + 3 do if v[x] then w[#w + 1] = v[x] end end
				if #w >= 4 then
					table.sort(w)
					local q = math.max(0.5, math.min(2, p / w[math.floor((#w + 1) / 2)]))
					local d = t - DAYS + i
					sum[d], cnt[d] = (sum[d] or 0) + q - 1, (cnt[d] or 0) + 1
				end
			end
			if seen >= 120 then break end
		end
	end
	local by, best = {}, nil
	for d, s in pairs(sum) do
		local wd = (d + 4) % 7
		by[wd] = by[wd] or { 0, 0 }
		by[wd][1], by[wd][2] = by[wd][1] + s / cnt[d], by[wd][2] + 1
	end
	wkDay, wkBest = t, nil
	for wd = 0, 6 do
		local b = by[wd]
		local a = b and b[2] >= 3 and b[1] / b[2]
		if a and a <= -0.015 and (not best or a < best) then best, wkBest = a, wd end
	end
	return wkBest
end
-- "low", "high" oder nil. Nur mit genug Tagen und einem Preis, der hoechstens 2 Tage alt ist
function NS.HistVerdict(info, price, age)
	if not info or not price or info.n < MINDAYS or (age or 0) > 2 then return nil end
	if price <= info.med * (1 - LIMIT) then return "low" end
	if price >= info.med * (1 + LIMIT) then return "high" end
	return nil
end

------------------------------------------------------------
-- Fehlende Tage nachfragen (Kanal von Preise teilen, alte Versionen ignorieren diese Nachrichten)
-- H: heute ~ Anzahl Werte pro Tag, gestern zuerst. D: an wen ~ Tag ~ Item:Preis;Item:Preis
------------------------------------------------------------
local pending, answered = {}, {}
local function busy() return InCombatLockdown() or (NS.InInstance and NS.InInstance()) end
-- Anzahl Werte pro Tag, fn(Liste). In Portionen gezaehlt, und weil beim Einloggen jeder Gildie fragt, gilt es 10 Minuten
local cntT, cntDay, cnt
local function counts(fn)
	local t, c = today(), {}
	if cnt and cntDay == t and GetTime() - cntT < 600 then return fn({ unpack(cnt) }) end
	for i = 1, BACK do c[i] = 0 end
	portions(store(), 40, function(_, s)
		local last, v = parse(s)
		for i = 1, last and BACK or 0 do
			local k = last - (t - i)
			if k >= 0 and v[k] then c[i] = c[i] + 1 end
		end
	end, function()
		cntT, cntDay, cnt = GetTime(), t, c
		fn({ unpack(c) })
	end)
end
local function answer(to, want)
	local t, left = today(), MAXSEND
	for _, i in ipairs(want) do
		local part = {}
		local function flush()
			if #part > 0 then NS.HistComm.Send("D", to .. "~" .. NS.to36(t - i) .. "~" .. table.concat(part, ";"), "GUILD") end
			part = {}
		end
		for id, s in pairs(store()) do
			if left <= 0 then break end
			local last, v = parse(s)
			local p = last and v[last - (t - i)]
			if p then
				part[#part + 1] = NS.to36(id) .. ":" .. NS.to36(p)
				left = left - 1
				if #part >= 150 then flush() end
			end
		end
		flush()
	end
end
function NS.HistMsg(kind, payload, sender)
	if kind == "H" then
		local a, b = payload:match("^(%w+)~([%w,]+)$")
		if not a or tonumber(a, 36) ~= today() or not NS.HistComm then return end
		if answered[sender] and GetTime() - answered[sender] < 3600 then return end
		local theirs, want = {}, {}
		for x in b:gmatch("%w+") do theirs[#theirs + 1] = tonumber(x, 36) end
		if #theirs ~= BACK then return end
		-- nur Tage, von denen man deutlich mehr hat
		counts(function(mine)
			for i, n in ipairs(mine) do
				if n > theirs[i] * 1.15 + 10 then want[#want + 1] = i end
			end
			if #want == 0 then return end
			pending[sender] = true
			C_Timer.After(2 + math.random() * 12, function()
				if not pending[sender] then return end
				pending[sender] = nil
				if busy() then return end
				answered[sender] = GetTime()
				answer(sender, want)
			end)
		end)
	elseif kind == "D" then
		local to, d, body = payload:match("^([^~]*)~(%w+)~(.*)$")
		local day, t = d and tonumber(d, 36), today()
		if not day or day < t - BACK - 1 or day > t then return end
		pending[to] = nil
		if to == NS.Short(NS.Me()) then NS.db.histAsk = time() end
		for x, y in body:gmatch("(%w+):(%w+)") do
			local id, p = tonumber(x, 36), tonumber(y, 36)
			if id and p and id > 0 and id < 1000000 and p > 0 and p < 10000000000 then NS.HistPut(id, day, p, true) end
		end
	end
end
local function ask()
	if not NS.HistComm or not IsInGuild() or not (NS.HistOn and NS.HistOn()) then return end
	if busy() then C_Timer.After(120, ask) return end
	if time() - (NS.db.histAsk or 0) < 72000 then return end
	counts(function(c)
		for i, n in ipairs(c) do c[i] = NS.to36(n) end
		NS.HistComm.Send("H", NS.to36(today()) .. "~" .. table.concat(c, ","), "GUILD", true)
	end)
end

-- Auctionator merkt sich selbst Tagespreise: leere Tage damit fuellen (nur lesen, in Portionen, einmal pro Sitzung).
-- Der tiefste Preis vom Tag. Fehlt die Funktion in einer anderen Version, passiert nichts
function NS.HistFromAuctionator()
	local db = Auctionator and Auctionator.Database
	local day0 = Auctionator and Auctionator.Constants and Auctionator.Constants.SCAN_DAY_0
	if type(db) ~= "table" or type(db.GetPriceHistory) ~= "function" or type(day0) ~= "number" then return end
	if not NS.PriceItems or not (NS.HistOn and NS.HistOn()) then return end
	NS.PriceItems(function(list)
		local i = 1
		local function step()
			if InCombatLockdown() then C_Timer.After(5, step) return end
			for _ = 1, 40 do
				local id = list[i]
				if not id then return end
				i = i + 1
				-- einfache Items haben ihre Nummer als Schluessel
				local ok, h = pcall(db.GetPriceHistory, db, tostring(id))
				if ok and type(h) == "table" then
					for _, e in ipairs(h) do
						if type(e) == "table" and type(e.rawDay) == "number" and type(e.minSeen) == "number" then
							-- Mitte des Tages, damit Sommer und Winterzeit nichts verschieben
							NS.HistPut(id, math.floor((day0 + e.rawDay * 86400 + 43200) / 86400), e.minSeen, true)
						end
					end
				end
			end
			C_Timer.After(0.05, step)
		end
		step()
	end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGOUT" then return pcall(NS.HistExport) end
	C_Timer.After(25, function()
		if not NS.db then return end
		local h, t = store(), today()
		portions(h, 10, function(id, s)
			local last = parse(s)
			if not last or last <= t - DAYS or last > t + 1 then h[id], count = nil, nil end
		end, function()
			-- der letzte bekannte Stand aus Preise teilen zaehlt auch als Tag
			portions(NS.db.gprice or {}, 10, function(id, e)
				if type(e) == "table" and e[1] and e[2] then NS.HistPut(id, math.floor(e[2] / 1440), e[1], true) end
			end, function() thinAll(function() end) end)
		end)
	end)
	-- zuerst die eigenen alten Tage, dann erst in der Gilde fragen
	C_Timer.After(45, function() pcall(NS.HistFromAuctionator) end)
	C_Timer.After(120, ask)
end)

------------------------------------------------------------
-- Das Feld mit der Linie
------------------------------------------------------------
local W, H = 270, 90
local PAST = math.floor(W * 0.8) -- links die Vergangenheit, rechts davon die naechsten 7 Tage
local RANGES = { 3, 7, 14, 30 }
local fill
local function range() return NS.db.histRange or 14 end
local f
local TOP = 56
local function make()
	f = CreateFrame("Frame", "KeineZeitGPPriceHist", UIParent, "BackdropTemplate")
	f:SetSize(W + 90, 270)
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	NS.Skin(f, "menu")
	NS.Popup(f)
	f:Hide()
	local function fs(font, justify)
		local t = f:CreateFontString(nil, "OVERLAY", font)
		t:SetJustifyH(justify or "LEFT")
		return t
	end
	f.name = fs("GameFontNormalSmall")
	f.name:SetPoint("TOPLEFT", 10, -9)
	f.name:SetWordWrap(false)
	f.now = fs("GameFontHighlightSmall", "RIGHT")
	f.now:SetPoint("TOPRIGHT", -10, -9)
	f.name:SetPoint("RIGHT", f.now, "LEFT", -6, 0)
	-- Zeitraum umschalten
	f.rb = {}
	for i, d in ipairs(RANGES) do
		local b = NS.MakeToggle(f, 64, 18)
		b:SetPoint("TOPLEFT", 10 + (i - 1) * 68, -28)
		b:SetScript("OnClick", function()
			NS.db.histRange, f.long = d, nil
			fill(f.id)
		end)
		f.rb[d] = b
	end
	local p = CreateFrame("Frame", nil, f)
	p:SetSize(W, H)
	p:SetPoint("TOPLEFT", 10, -TOP)
	p:EnableMouse(true)
	f.plot = p
	p.segs, p.grid, p.labels, p.wd = {}, {}, {}, {}
	for i = 1, 3 do
		local g = p:CreateTexture(nil, "BACKGROUND")
		g:SetHeight(1)
		g:SetColorTexture(1, 1, 1, i == 2 and 0.35 or 0.12)
		p.grid[i] = g
		p.labels[i] = fs("GameFontDisableSmall")
	end
	p.dot = p:CreateTexture(nil, "OVERLAY")
	p.dot:SetSize(6, 6)
	-- Prognose: gruene Linie auf der erwarteten Hoehe, Punkt am erwarteten Tag
	p.nowLine = p:CreateTexture(nil, "BACKGROUND")
	p.nowLine:SetSize(1, H)
	p.nowLine:SetPoint("BOTTOMLEFT", PAST, 0)
	p.nowLine:SetColorTexture(1, 1, 1, 0.2)
	p.goal = p:CreateTexture(nil, "ARTWORK")
	p.goal:SetSize(W - PAST, 2)
	p.goal:SetColorTexture(0.25, 1, 0.25, 0.5)
	p.gdot = p:CreateTexture(nil, "OVERLAY")
	p.gdot:SetSize(8, 8)
	p.gdot:SetColorTexture(0.25, 1, 0.25, 1)
	p.mark = p:CreateTexture(nil, "OVERLAY")
	p.mark:SetSize(1, H)
	p.mark:SetColorTexture(1, 0.82, 0, 0.6)
	p.mark:Hide()
	f.from = fs("GameFontDisableSmall")
	f.from:SetPoint("TOPLEFT", p, "BOTTOMLEFT", 0, -4)
	f.to = fs("GameFontDisableSmall", "RIGHT")
	f.to:SetPoint("TOP", p, "BOTTOMLEFT", PAST, -4)
	f.next = fs("GameFontDisableSmall", "RIGHT")
	f.next:SetPoint("TOPRIGHT", p, "BOTTOMRIGHT", 6, -4)
	-- Tag unter der Maus
	f.at = fs("GameFontHighlightSmall", "CENTER")
	f.at:SetPoint("TOP", p, "BOTTOM", 0, -4)
	f.l, f.r = {}, {}
	for i = 1, 6 do
		f.l[i] = fs("GameFontDisableSmall")
		f.l[i]:SetPoint("TOPLEFT", p, "BOTTOMLEFT", 0, -8 - i * 16)
		f.r[i] = fs("GameFontHighlightSmall", "RIGHT")
		f.r[i]:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -TOP - H - 8 - i * 16)
	end
	f:SetScript("OnHide", function(self) self.pinned = nil end)
	f:SetScript("OnUpdate", function(self, el)
		-- haengt am Preis: geht die Maus weg, geht es zu. Angeklickt bleibt es offen, bis man daneben klickt
		local b = self.btn
		if self.pinned then
			if self.host and not self.host:IsVisible() then self:Hide() return end
		elseif (b and b:IsVisible() and b:IsMouseOver()) or self:IsMouseOver() then
			self.gone = 0
		else
			self.gone = (self.gone or 0) + el
			if self.gone > 0.2 then self:Hide() return end
		end
		local pts, pos = self.pts, nil
		if pts and #pts > 0 and self.plot:IsMouseOver() then
			local x = GetCursorPosition() / self.plot:GetEffectiveScale() - (self.plot:GetLeft() or 0)
			-- der naechste Punkt zur Maus
			if x <= PAST + 6 then
				local d
				for i, e in ipairs(pts) do
					local a = math.abs(e.x - x)
					if not d or a < d then d, pos = a, i end
				end
			end
		end
		if pos == self.pos then return end
		self.pos = pos
		self.plot.mark:SetShown(pos ~= nil)
		if pos then
			local e = pts[pos]
			self.plot.mark:ClearAllPoints()
			self.plot.mark:SetPoint("BOTTOM", self.plot, "BOTTOMLEFT", e.x, 0)
			self.at:SetText(date(e.clock and "%d.%m. %H:%M" or "%d.%m.", e.t * 60) .. "  " .. NS.Money(e.p))
		else
			self.at:SetText("")
		end
		self.from:SetShown(pos == nil)
		self.to:SetShown(pos == nil)
		self.next:SetShown(pos == nil and self.hasGoal and true or false)
	end)
end
local function seg(n, x1, y1, x2, y2, alpha)
	local p = f.plot
	local s = p.segs[n]
	if not s then
		s = p:CreateLine(nil, "ARTWORK")
		p.segs[n] = s
	end
	s:SetThickness(2)
	local col = NS.LineColor()
	s:SetColorTexture(col[1], col[2], col[3], alpha)
	s:SetStartPoint("BOTTOMLEFT", p, x1, y1)
	s:SetEndPoint("BOTTOMLEFT", p, x2, y2)
	s:Show()
end
-- Alter vom letzten Scan in Tagen: der Stand vom Preis (auch aus der Gilde) oder der letzte volle Scan von Auctionator,
-- wenn das Item an dem Tag dabei war. Bleibt der Preis gleich, waere der Stand vom Preis allein zu alt
local function scanAge(id, age)
	local full = type(AUCTIONATOR_SAVEDVARS) == "table" and AUCTIONATOR_SAVEDVARS.TimeOfLastBrowseScan
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if type(full) ~= "number" or not (api and api.GetAuctionAgeByItemID) then return age end
	local ok, days = pcall(api.GetAuctionAgeByItemID, "KeineZeitGuildProfessions", id)
	if ok and type(days) == "number" and today() - math.floor(full / 86400) == days then
		local a = math.max(0, time() - full) / 86400
		if not age or a < age then return a end
	end
	return age
end
fill = function(id)
	local info = NS.HistInfo(id)
	if not info then return false end
	local price, _, age = NS.Price(id)
	-- vom Einkauf planen her zuerst alle 30 Tage, damit man den guenstigsten Wochentag mehrmals sieht
	local days = f.long and DAYS or range()
	-- Punkte: einzelne Scans mit Uhrzeit, an Tagen ohne solche der Tagespreis (auf die Tagesmitte)
	local _, mc = NS.LineColor()
	f.plot.mark:SetColorTexture(mc[1], mc[2], mc[3], 0.6)
	local now, off = math.floor(time() / 60), zone()
	local from = now - days * 1440
	local pts, has = {}, {}
	local function X(t) return (t - from) / (now - from) * PAST end
	for _, e in ipairs(info.scans) do
		has[math.floor(e[1] / 1440)] = true
		if e[1] >= from and e[1] <= now then pts[#pts + 1] = { t = e[1], p = e[2], clock = true, x = X(e[1]) } end
	end
	for pos, p in pairs(info.days) do
		local day = info.first + pos
		local t = math.min(day * 1440 + 720, now)
		if not has[day] and t >= from then pts[#pts + 1] = { t = t, p = p, x = X(t) } end
	end
	-- zuletzt der aktuelle Preis, damit der Punkt am Ende zur Zahl oben passt
	if price and age and age < 1 then
		for i = #pts, 1, -1 do
			if pts[i].t == now then table.remove(pts, i) end
		end
		pts[#pts + 1] = { t = now, p = price, clock = true, x = PAST }
	end
	table.sort(pts, function(a, b) return a.t < b.t end)
	for d, b in pairs(f.rb) do
		b:SetText(L.HIST_RANGE:format(d))
		b:SetActive(d == days)
	end
	f.pts, f.id, f.pos = pts, id, nil
	f.at:SetText("")
	f.plot.mark:Hide()
	f.from:Show()
	f.to:Show()
	f.name:SetText(NS.ItemName(id))
	local v = NS.HistVerdict(info, price, age)
	local col = v == "low" and "|cff40ff40" or v == "high" and "|cffff8040" or "|cffffffff"
	f.now:SetText((price and NS.Money(price) or "") .. (v and ("  " .. col .. (v == "low" and L.HIST_LOW or L.HIST_HIGH) .. "|r") or ""))
	f.from:SetText(L.HIST_FROM:format(days))
	f.to:SetText(L.HIST_TODAY)
	-- Tiefster und Hoechster im gewaehlten Zeitraum
	local rlo, rhi, rAt
	for i = #pts, 1, -1 do
		local p = pts[i].p
		if not rlo or p < rlo then rlo, rAt = p, math.floor((now + off) / 1440) - math.floor((pts[i].t + off) / 1440) end
		if not rhi or p > rhi then rhi = p end
	end
	-- ein einzelner Mondpreis soll die Linie nicht platt druecken: oben bei dreimal Mittel abgeschnitten
	local lo = math.min(rlo or info.med, info.med, info.goal or info.med)
	local hi = math.max(lo, info.med, math.min(rhi or info.med, info.med * 3))
	local span = hi - lo
	local function Y(p)
		if span <= 0 then return H / 2 end
		return 5 + (math.min(p, hi) - lo) / span * (H - 10)
	end
	for i, p in ipairs({ hi, info.med, lo }) do
		local g, t, y = f.plot.grid[i], f.plot.labels[i], Y(p)
		g:ClearAllPoints()
		g:SetPoint("BOTTOMLEFT", f.plot, "BOTTOMLEFT", 0, y)
		g:SetWidth(W)
		t:ClearAllPoints()
		t:SetPoint("LEFT", f.plot, "BOTTOMLEFT", W + 6, y)
		t:SetText(NS.Money(p))
		-- Beschriftung vom Mittel nur mit Platz, bei nur einem Preis reicht eine
		t:SetShown(i == 2 and (span <= 0 or (Y(hi) - y >= 12 and y - Y(lo) >= 12)) or (i ~= 2 and span > 0))
	end
	for _, s in ipairs(f.plot.segs) do s:Hide() end
	local n, last = 0, nil
	for _, e in ipairs(pts) do
		local x2, y2 = e.x, Y(e.p)
		if last then
			local x1, y1 = last.x, Y(last.p)
			if e.t - last.t <= 2160 then
				n = n + 1
				seg(n, x1, y1, x2, y2, 1)
			else
				-- laenger als anderthalb Tage kein Scan: gestrichelt
				local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
				local k = math.max(1, math.floor(len / 8))
				for j = 0, k - 1 do
					local a, b = (j + 0.25) / k, (j + 0.75) / k
					n = n + 1
					seg(n, x1 + (x2 - x1) * a, y1 + (y2 - y1) * a, x1 + (x2 - x1) * b, y1 + (y2 - y1) * b, 0.6)
				end
			end
		end
		last = e
	end
	f.plot.dot:ClearAllPoints()
	f.plot.dot:SetShown(last ~= nil)
	if last then f.plot.dot:SetPoint("CENTER", f.plot, "BOTTOMLEFT", last.x, Y(last.p)) end
	if v == "low" then f.plot.dot:SetColorTexture(0.25, 1, 0.25, 1)
	elseif v == "high" then f.plot.dot:SetColorTexture(1, 0.5, 0.25, 1)
	else f.plot.dot:SetColorTexture(1, 1, 1, 1) end
	-- guenstigster Wochentag: jeder solche Tag im Zeitraum bekommt einen gruenen Punkt, beim tiefsten Preis vom Tag
	-- (Tage wie in HistInfo gezaehlt). Ohne eigenes Muster der Tag, den der Plan vom ganzen Auktionshaus nimmt
	local wd = info.wd or f.wday
	local low, nw = {}, 0
	for _, e in ipairs(pts) do
		local d = math.floor(e.t / 1440)
		if wd and (d + 4) % 7 == wd and (not low[d] or e.p <= low[d].p) then low[d] = e end
	end
	for _, e in pairs(low) do
		nw = nw + 1
		local m = f.plot.wd[nw]
		if not m then
			m = f.plot:CreateTexture(nil, "OVERLAY")
			m:SetSize(6, 6)
			m:SetColorTexture(0.25, 1, 0.25, 1)
			f.plot.wd[nw] = m
		end
		m:ClearAllPoints()
		m:SetPoint("CENTER", f.plot, "BOTTOMLEFT", e.x, Y(e.p))
	end
	for i, m in ipairs(f.plot.wd) do m:SetShown(i <= nw) end
	-- Prognose: erwarteter Preis immer, Tag und Uhrzeit nur, wenn es wirklich ein Muster gibt
	local goal = info.goal
	f.hasGoal = goal
	f.plot.goal:SetShown(goal ~= nil)
	f.plot.gdot:SetShown(goal ~= nil and wd ~= nil)
	f.next:SetShown(goal ~= nil)
	f.next:SetText(L.HIST_NEXT:format(AHEAD))
	local when = {}
	if goal then
		f.plot.goal:ClearAllPoints()
		f.plot.goal:SetPoint("LEFT", f.plot, "BOTTOMLEFT", PAST, Y(goal))
		if wd then
			local k = (wd - (tonumber(date("%w")) or 0)) % 7
			-- heute, aber die Zeit ist schon vorbei: naechste Woche
			if k == 0 and info.hour and (tonumber(date("%H")) or 0) > info.hour + 1 then k = 7 end
			f.plot.gdot:ClearAllPoints()
			f.plot.gdot:SetPoint("CENTER", f.plot, "BOTTOMLEFT", PAST + k / AHEAD * (W - PAST), Y(goal))
			local names = {}
			for x in L.HIST_WDS:gmatch("[^,]+") do names[#names + 1] = x end
			when[1] = names[wd + 1]
		end
		if info.hour then when[#when + 1] = L.HIST_HOUR:format(info.hour) end
		if wd then when[#when + 1] = info.wd and L.HIST_OFF:format(math.floor((1 - info.wdOff) * 100 + 0.5)) or L.HIST_ALLAH end
	end
	local ago = rAt == 0 and L.HIST_TODAY or rAt == 1 and L.HIST_AGO1 or L.HIST_AGO:format(rAt or 0)
	local lines = { { L.HIST_MED, NS.Money(info.med) }, { L.HIST_MIN:format(days), rlo and (NS.Money(rlo) .. "  " .. ago) or L.HIST_NOSCAN } }
	if goal then
		local there = price and price <= goal
		lines[#lines + 1] = { L.HIST_GOAL, "|cff40ff40" .. (there and L.HIST_BUYNOW or L.HIST_ABOUT:format(NS.Money(goal))) .. "|r" }
		lines[#lines + 1] = { L.HIST_WHEN, #when > 0 and ("|cff40ff40" .. table.concat(when, " ") .. "|r") or ("|cff808080" .. L.HIST_NOTYET .. "|r") }
	end
	lines[#lines + 1] = { L.HIST_DATA, L.HIST_DAYS:format(info.n, DAYS) .. (info.n < MINDAYS and ("  " .. L.HIST_FEW) or "") }
	local sage = scanAge(id, age)
	lines[#lines + 1] = { L.HIST_SCAN, sage and L.HIST_SCANAGO:format(NS.AgeText(sage)) or L.HIST_NOSCAN }
	for i = 1, 6 do
		f.l[i]:SetText(lines[i] and lines[i][1] or "")
		f.r[i]:SetText(lines[i] and lines[i][2] or "")
	end
	f:SetHeight(TOP + H + 8 + #lines * 16 + 24)
	return true
end
local function show(b)
	if not f then make() end
	f.long, f.wday = b.long, b.wday
	if not fill(b.id) then return false end
	f.wasPin = nil
	f.btn, f.host, f.gone = b, b:GetParent():GetParent() or b:GetParent(), 0
	f:ClearAllPoints()
	f:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -4)
	f:Show()
	return true
end

-- unsichtbarer Knopf ueber einem Preis: Maus zeigt den Verlauf, Klick haelt ihn offen.
-- Kommt nur, wenn es Werte gibt und der Preis nicht vom Haendler ist. Einkauf planen gibt long mit (gleich 30 Tage zeigen)
-- und wday, den Wochentag, auf den der Plan das Item legt
function NS.HistBtn(r, anchor, id, want, long, wday)
	r.xb = r.xb or {}
	local b = r.xb.phist
	if want and id then
		local price, _, _, vend = NS.Price(id)
		want = price and not vend and ((NS.db.ghist or {})[id] or (NS.db.gver or {})[id]) ~= nil
	end
	if not want then
		if b then b:Hide() end
		return
	end
	if not b then
		b = CreateFrame("Button", nil, r)
		r.xb.phist = b
		-- feiner Strich, damit man sieht, dass es dort etwas gibt
		b.line = b:CreateTexture(nil, "ARTWORK")
		b.line:SetHeight(1)
		b.line:SetPoint("BOTTOMLEFT", 0, 0)
		b.line:SetPoint("BOTTOMRIGHT", 0, 0)
		b:SetScript("OnEnter", function(self)
			GameTooltip:Hide()
			if f and f:IsShown() and f.pinned then return end
			show(self)
		end)
		b:SetScript("OnClick", function(self)
			-- der Druck auf die Maus hat ein offenes Feld gerade geschlossen: war es angeheftet, zu lassen
			local again = f and f.wasPin == self.id and GetTime() - (f.closedAt or -10) < 0.3
			if f then f.closedAt, f.wasPin = nil, nil end
			if again or not show(self) then return end
			f.pinned, f.wasPin = true, self.id
			if NS.Pin then NS.Pin(f) end
		end)
	end
	b.id, b.long, b.wday = id, long, wday
	local col = NS.LineColor()
	b.line:SetColorTexture(col[1], col[2], col[3], 0.45)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", anchor, "TOPLEFT", -2, 1)
	b:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 2, -2)
	b:Show()
end
