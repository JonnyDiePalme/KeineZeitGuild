-- Keine Zeit Guild Professions: Berufe aus externen Quellen (OXM) fuer Leute ohne Addon.
-- Die Daten kommen nur von einem Char (EXT_OWNER), der sie mit dem Lesezeichen und der bat holt
-- (eigenes kleines Addon KeineZeitGuildExtern, nur bei ihm). Sein Addon verteilt sie automatisch an die Gilde,
-- jeder mit dem neuen Stand gibt ihn weiter. Abgeglichen werden nur Chars, die sich geaendert haben.
-- Eigener Kanal und eigener Speicher (db.ext), alte Versionen merken davon nichts.
local NS = KeineZeitGuild

local OWNER = "Katzul Samanoske"
local PREFIX = "KeineZeitGPX"
NS.EXT_OWNER = OWNER

local to36, from36 = NS.to36, NS.from36
local function me() return NS.Short(NS.Me()) end

------------------------------------------------------------
-- Daten: pro Gilde { t = Stand, origin = Name, chars = { [Name] = { class, grp, synced, profs = { [Linie] = { rank, max, recipes } } } } }
------------------------------------------------------------
local function store(g)
	g = g or NS.CurGuild()
	if not g or not NS.db then return nil end
	NS.db.ext = NS.db.ext or {}
	local s = NS.db.ext[g]
	if not s then
		s = { t = 0, chars = {} }
		NS.db.ext[g] = s
	end
	return s
end

-- Datei von KeineZeitGuildExtern (nach Berufen sortiert) in Chars umbauen
local localCache, localT, localV
-- Item -> Rezept aus dem, was das Addon schon kennt (db.out), bevorzugt ein Rezept aus dem gleichen Beruf
local function itemIndex()
	local idx = {}
	for id, item in pairs(NS.db and NS.db.out or {}) do
		if type(item) == "number" and item > 0 then
			idx[item] = idx[item] or {}
			table.insert(idx[item], id)
		end
	end
	return idx
end
local function recipeOfItem(idx, line, item)
	local list = idx[item]
	if not list then return nil end
	local all = NS.db.all and NS.db.all[line]
	if all then
		local set = {}
		for _, id in ipairs(all) do set[id] = true end
		for _, id in ipairs(list) do
			if set[id] then return id end
		end
	end
	return list[1]
end
local function fromLocal()
	local X = KeineZeitGuildExtern_OXM
	if type(X) ~= "table" or type(X.profs) ~= "table" then return nil end
	if localCache and localT == X.t and localV == NS.version then return localCache end
	local chars = {}
	local idx = itemIndex()
	for pline, p in pairs(X.profs) do
		local line = tonumber(pline)
		local byName, seen = {}, {}
		local function add(n, rid)
			seen[n] = seen[n] or {}
			if rid and not seen[n][rid] then
				seen[n][rid] = true
				byName[n] = byName[n] or {}
				table.insert(byName[n], rid)
			end
		end
		for rid, names in pairs(p.recipes or {}) do
			for _, n in ipairs(names) do add(n, tonumber(rid)) end
		end
		-- Rezepte, die OXM nur ueber das hergestellte Item kennt
		for item, names in pairs(p.items or {}) do
			local rid = recipeOfItem(idx, line, tonumber(item))
			if rid then
				for _, n in ipairs(names) do add(n, rid) end
			end
		end
		for name, info in pairs(p.crafters or {}) do
			if line and type(name) == "string" and type(info) == "table" then
				local c = chars[name]
				if not c then
					c = { class = info[1], grp = tonumber(info[5]) or 0, synced = 0, profs = {} }
					chars[name] = c
				end
				local recs = byName[name] or {}
				table.sort(recs)
				c.profs[line] = { rank = tonumber(info[2]) or 0, max = tonumber(info[3]) or 0, recipes = recs }
				c.synced = math.max(c.synced, tonumber(info[4]) or 0)
				-- Spezialisierung (Waffenschmied usw.), nur bekannte Nummern
				for _, id in ipairs(type(info[6]) == "table" and info[6] or {}) do
					id = tonumber(id)
					if id and NS.SPEC_LINE and NS.SPEC_LINE[id] then
						c.spec = c.spec or {}
						local dup = false
						for _, x in ipairs(c.spec) do if x == id then dup = true end end
						if not dup then table.insert(c.spec, id) end
					end
				end
			end
		end
	end
	localCache, localT, localV = { t = tonumber(X.t) or 0, origin = OWNER, chars = chars }, X.t, NS.version
	return localCache
end

-- was angezeigt wird: der neuere Stand von geteilten Daten und eigener Datei
function NS.ExtData()
	if NS.ViewGuild() ~= NS.CurGuild() then return nil end
	local s = store()
	local l = fromLocal()
	if l and (not s or l.t > (s.t or 0)) then return l end
	if s and s.t and s.t > 0 then return s end
	return nil
end

------------------------------------------------------------
-- Austausch
-- S Stand (Gilde): t          I Index holen (Fluestern): eigener t
-- X Index (Fluestern): t|Name,Stand;Name,Stand;...
-- W welche Chars (Fluestern): Name;Name     C ein Char (Fluestern): t|Name|Klasse|Gruppe|Stand|Linie:Rang:Max:Rezepte,...;...
------------------------------------------------------------
local comm
local lastS = {}          -- Stand -> Zeit, zuletzt in der Gilde gemeldet
local pending             -- laufender Abgleich { from, t, index, want, got }
local function send(kind, payload, chan, target, stale, key)
	if comm then comm.Send(kind, payload, chan, false, target, stale, key) end
end

local function announce()
	local s = store()
	if not s then return end
	lastS[s.t or 0] = GetTime()
	send("S", to36(s.t or 0), "GUILD")
end

-- nur der Besitzer uebernimmt seine eigene Datei in die geteilten Daten
local function importOwn()
	if me() ~= OWNER then return false end
	local l, s = fromLocal(), store()
	if not l or not s or l.t <= (s.t or 0) then return false end
	s.t, s.origin, s.chars = l.t, OWNER, {}
	for name, c in pairs(l.chars) do s.chars[name] = c end
	NS.Changed()
	return true
end

local function encodeChar(s, name)
	local c = s.chars[name]
	if not c then return nil end
	local parts = {}
	for line, p in pairs(c.profs or {}) do
		local r = {}
		for i, id in ipairs(p.recipes or {}) do r[i] = to36(id) end
		parts[#parts + 1] = to36(line) .. ":" .. to36(p.rank) .. ":" .. to36(p.max) .. ":" .. table.concat(r, ",")
	end
	-- Spezialisierungen als eigener Teil ohne Doppelpunkt: alte Versionen ueberspringen ihn
	if type(c.spec) == "table" and #c.spec > 0 then
		local sp = {}
		for i, id in ipairs(c.spec) do sp[i] = to36(id) end
		parts[#parts + 1] = "S=" .. table.concat(sp, ",")
	end
	return table.concat({ to36(s.t), name, c.class or "", to36(c.grp or 0), to36(c.synced or 0), table.concat(parts, ";") }, "|")
end

local function decodeChar(payload)
	local t, name, class, grp, synced, profs = payload:match("^(%w+)|([^|]+)|([%u]*)|(%w+)|(%w+)|(.*)$")
	if not t or not NS.ValidName(name) then return nil end
	local c = { class = class ~= "" and class or nil, grp = from36(grp), synced = from36(synced), profs = {} }
	for part in profs:gmatch("[^;]+") do
		local line, rank, max, recs = part:match("^(%w+):(%w+):(%w+):(.*)$")
		local sp = part:match("^S=([%w,]*)$")
		if sp then
			for d in sp:gmatch("%w+") do
				local id = from36(d)
				if NS.SPEC_LINE and NS.SPEC_LINE[id] then
					c.spec = c.spec or {}
					if #c.spec < 8 then table.insert(c.spec, id) end
				end
			end
		end
		if line then
			local r = {}
			for id in recs:gmatch("[^,]+") do r[#r + 1] = from36(id) end
			c.profs[from36(line)] = { rank = from36(rank), max = from36(max), recipes = r }
		end
	end
	return from36(t), name, c
end

local function finish()
	local p = pending
	pending = nil
	if not p then return end
	local s = store()
	if not s then return end
	-- wer nicht mehr in der Liste steht, fliegt raus
	for name in pairs(s.chars) do
		if not p.index[name] then s.chars[name] = nil end
	end
	s.t, s.origin = p.t, OWNER
	NS.Changed()
	-- jetzt selbst weitergeben koennen: melden, ausser jemand hat diesen Stand gerade erst gemeldet
	local t = s.t
	C_Timer.After(5 + math.random() * 20, function()
		if GetTime() - (lastS[t] or -100) > 60 then announce() end
	end)
end

-- S1: einen neuen Stand holt man nur vom Besitzer oder von der Gildenleitung und dem Rang darunter.
-- Ein Stand aus der Zukunft (falsche Uhr oder Faelschung) zaehlt nie
local function trusted(sender)
	return sender == OWNER or (NS.IsHighRank and NS.IsHighRank(sender)) or false
end
local function future(t) return t > NS.Now() + 300 end
local handlers = {}
handlers.S = function(payload, sender)
	local t = from36(payload)
	local s = store()
	if not s or future(t) then return end
	lastS[t] = GetTime()
	if t > (s.t or 0) and trusted(sender) then
		-- neuer Stand: Index holen, wenn nicht schon ein Abgleich laeuft
		if pending and GetTime() - pending.started < 600 then return end
		pending = { from = sender, t = t, started = GetTime(), index = nil, want = {}, got = 0 }
		C_Timer.After(1 + math.random() * 3, function() send("I", to36(s.t or 0), "WHISPER", sender) end)
	elseif t < (s.t or 0) then
		-- der andere ist aelter: nach kurzer Zeit melden, wenn es nicht schon jemand anders getan hat
		local mine = s.t
		C_Timer.After(3 + math.random() * 12, function()
			if GetTime() - (lastS[mine] or -100) > 20 then announce() end
		end)
	end
end
handlers.I = function(payload, sender)
	local s = store()
	if not s or (s.t or 0) == 0 then return end
	local list = {}
	for name, c in pairs(s.chars) do list[#list + 1] = name .. "," .. to36(c.synced or 0) end
	-- die Liste geht an alle: wer gerade abgleicht, nimmt sie mit. Fragen mehrere, solange sie noch
	-- in der Schlange steckt, geht sie trotzdem nur einmal raus (alte Versionen nehmen das auch an)
	send("X", to36(s.t) .. "|" .. table.concat(list, ";"), "GUILD", nil, nil, "X" .. to36(s.t))
end
handlers.X = function(payload, sender)
	local p = pending
	-- die Liste geht an alle: wer sie schon hat, braucht sie nicht nochmal
	if not p or p.index or p.from ~= sender or not trusted(sender) then return end
	local t, body = payload:match("^(%w+)|(.*)$")
	if not t or from36(t) ~= p.t then return end
	local s = store()
	p.index = {}
	local want = {}
	for entry in body:gmatch("[^;]+") do
		local name, synced = entry:match("^(.+),(%w+)$")
		if name and NS.ValidName(name) then
			synced = from36(synced)
			p.index[name] = synced
			local c = s.chars[name]
			if not c or (c.synced or 0) ~= synced then want[#want + 1] = name end
		end
	end
	p.want, p.got = {}, 0
	for _, n in ipairs(want) do p.want[n] = true end
	p.need = #want
	if #want == 0 then
		finish()
	else
		send("W", table.concat(want, ";"), "WHISPER", sender)
	end
end
-- Die Daten gehen einmal an alle statt einzeln an jeden, der fragt: wer gerade abgleicht, nimmt sie mit.
-- Steckt ein Char noch in der Schlange, kommt er nicht nochmal dazu (alte Versionen nehmen das auch an)
local queuedC = {}
handlers.W = function(payload, sender)
	local s = store()
	if not s then return end
	for name in payload:gmatch("[^;]+") do
		local key = name .. "@" .. (s.t or 0)
		if not queuedC[key] then
			local enc = encodeChar(s, name)
			if enc then
				queuedC[key] = true
				-- kurz bevor das erste Stueck rausgeht: ab jetzt wieder senden, wenn noch jemand fragt
				send("C", enc, "GUILD", nil, function() queuedC[key] = nil return false end)
			end
		end
	end
end
handlers.C = function(payload, sender)
	local p = pending
	-- gleicher Stand von jemand anderem aus der Gildenleitung zaehlt auch (es geht an alle)
	if not p or not p.want or not trusted(sender) then return end
	local t, name, c = decodeChar(payload)
	if not t or t ~= p.t or not p.want[name] then return end
	local s = store()
	s.chars[name] = c
	p.want[name] = nil
	p.got = p.got + 1
	if p.got >= p.need then finish() end
end

local function dispatch(kind, payload, sender)
	local h = handlers[kind]
	if h then h(payload, sender) end
end

function NS.StartExtern()
	if comm then return end
	-- einmal aufraeumen: ein Stand aus der Zukunft stammt aus einer Faelschung, dann alles verwerfen
	for _, s in pairs(NS.db and NS.db.ext or {}) do
		if type(s) == "table" and (s.t or 0) > NS.Now() + 300 then
			s.t, s.origin, s.chars = 0, nil, {}
		end
	end
	comm = NS.NewComm(PREFIX, dispatch, { whisper = true })
	-- nach dem Einloggen: eigene Datei uebernehmen (nur der Besitzer) und den Stand melden, leicht versetzt
	C_Timer.After(30 + math.random() * 60, function()
		if not IsInGuild() then return end
		importOwn()
		announce()
	end)
	-- haengen gebliebener Abgleich: nach 10 Minuten verwerfen, beim naechsten Melden geht es weiter
	local function loop()
		C_Timer.After(120, function()
			if pending and GetTime() - pending.started > 600 then
				pending = nil
				-- nicht einfach aufgeben (zum Beispiel war der Besitzer im Raid und hat nichts geschickt):
				-- etwas spaeter den eigenen Stand melden, dann meldet sich wer Neueres hat und es geht weiter
				C_Timer.After(30 + math.random() * 240, function()
					if not pending and IsInGuild() then announce() end
				end)
			end
			loop()
		end)
	end
	loop()
end
