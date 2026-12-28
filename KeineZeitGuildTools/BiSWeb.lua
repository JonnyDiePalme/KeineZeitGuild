-- Keine Zeit Guild Tools: BiS Vorschlaege von der Webseite. Das Sync Programm legt sie in KeineZeitGuildDaten ab (nur bei
-- Sascha), hier gehen sie denselben Weg wie ein Vorschlag von einem Offizier: das Mitglied nimmt an oder lehnt ab.
-- Bei Gildies ohne Addon entscheidet Sascha selbst. Format im Sync Konzept, Schritt 4a
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.BiS then return end
local T, L = G.Tools, G.L
local B = T.BiS
local W = {}
B.Web = W
local DAY = 86400

local function me() return G.Short((G.RealMe or G.Me)()) end
local function int(v, lo, hi) return type(v) == "number" and v == math.floor(v) and v >= lo and v <= hi end
local function key(l) return l == "m" and "ms" or "os" end
-- gemerkte Vorschlaege dieser Gilde: Nummer -> { n = Name, l = m/o, basis, von, list, t = wann ans Mitglied, sent, z = ja/nein, gone = wann zurueckgezogen }
function W.All()
	local a, g = B.Account(), B.Guild()
	if not a or not g then return {} end
	a.web = a.web or {}
	a.web[g] = a.web[g] or {}
	return a.web[g]
end

------------------------------------------------------------
-- Lesen: alles ist fremder Text, passt ein Feld nicht, faellt der ganze Vorschlag weg
------------------------------------------------------------
local function readOne(x)
	if type(x) ~= "table" or not int(x.id, 1, 2 ^ 53) or not int(x.basis, 0, 2 ^ 40) then return nil end
	if x.liste ~= "ms" and x.liste ~= "os" then return nil end
	if not G.ValidName(x.name) or #x.name > 80 or type(x.plaetze) ~= "string" or #x.plaetze > 600 then return nil end
	local l = B.NewList()
	for part in x.plaetze:gmatch("[^;]+") do
		local s, id, e = part:match("^(%d+):(%d+):(%d+)$")
		s, id, e = tonumber(s), tonumber(id), tonumber(e)
		if not s or not B.TYPE[s] or l.s[s] or id < 1 or id > 2000000 or e > 2000000 then return nil end
		l.s[s] = id
		if e > 0 and not B.NO_ENCH[s] then l.e[s] = e end
	end
	return { n = x.name, l = x.liste == "ms" and "m" or "o", basis = x.basis, von = G.ValidName(x.von) and G.CleanText(x.von, 40) or "Webseite", list = l }
end
function W.Read()
	local s = KeineZeitGuildDatenServer
	local v = type(s) == "table" and s.bisvorschlag
	if type(v) ~= "table" or v.version ~= 1 or type(v.items) ~= "table" then return false end
	local all, da, now = W.All(), {}, G.Now()
	for i, x in ipairs(v.items) do
		if i > 500 then break end
		local e = readOne(x)
		if e then
			da[x.id] = true
			-- die Nummer bleibt gleich, der Inhalt auch
			if not all[x.id] then all[x.id] = e end
			all[x.id].gone = nil
		end
	end
	for id, e in pairs(all) do
		if not da[id] and not e.gone then e.gone = now end
		if e.gone and now - e.gone > 60 * DAY then all[id] = nil end
	end
	return true
end

------------------------------------------------------------
-- Was daraus geworden ist
------------------------------------------------------------
local function same(a, b)
	for _, s in ipairs(B.ALL) do
		if a.s[s] ~= b.s[s] or (a.s[s] and not B.NO_ENCH[s] and a.e[s] ~= b.e[s]) then return false end
	end
	return true
end
local function record(name)
	if name == me() then return B.OwnRecord() end
	return B.Players()[name]
end
local function judge(e)
	if e.z then return e.z end
	local r = record(e.n)
	local a = r and e.t and r.done and r.done[e.t]
	if a then e.z = a == "+" and "ja" or "nein"
	elseif r and same(r[key(e.l)], e.list) then e.z = "ja" end
	return e.z
end
-- fuer den Sync: letzter Vorschlag fuer diese Liste als "Nummer:w", ":j" oder ":n". Leer, solange er noch nicht beim Mitglied ist
function W.Status(name, k)
	local best
	for id, e in pairs(W.All()) do
		if e.n == name and key(e.l) == k and (not best or id > best) and (judge(e) or e.sent) then best = id end
	end
	local e = best and W.All()[best]
	return e and best .. ":" .. (e.z == "ja" and "j" or e.z == "nein" and "n" or "w") or ""
end

------------------------------------------------------------
-- Zustellen: pro Char einer nach dem anderen, der naechste erst, wenn der vorige entschieden ist
------------------------------------------------------------
local function classOf(name)
	for i = 1, G.Call("GetNumGuildMembers") or 0 do
		local n, _, _, _, _, _, _, _, _, _, c = G.Call("GetGuildRosterInfo", i)
		if type(n) == "string" and not G.Secret(n) and G.Short(n) == name then return type(c) == "string" and c or nil end
	end
end
local function hasAddon(name)
	local c = G.db and G.db.chars and G.db.chars[name]
	return name == me() or G.db and G.db.myChars and G.db.myChars[name] ~= nil or G.PeerVersion(name) ~= nil or c and c.addon == true and not c.ext or false
end
-- Eintrag, den es nur wegen einem Vorschlag gibt: wieder weg
local function dropStub(name)
	local r = B.Players()[name]
	if r and r.stub and not r.pend and not r.wp and (r.u or 0) == 0 then B.Players()[name] = nil end
end
-- zurueckgezogen: ueberall weg, wo er noch liegt
local function recall(e)
	local r, to36 = B.Players()[e.n], G.to36
	if r and r.wp and r.wp.t == e.t then r.wp = nil end
	if r and r.pend and r.pend.t == e.t then
		r.pend = nil
		if B.IsOfficer() then B.Send("Z", to36(e.t) .. ";" .. e.n, "OFFICER") end
	end
	if e.n == me() then
		B.DropPending(e.t)
		e.told = true
	elseif not e.sent then
		e.told = true
	elseif B.IsOfficer() then
		local full, online = B.RosterName(e.n)
		if full and online then
			B.Send("Z", to36(e.t) .. ";" .. e.n, "WHISPER", full)
			e.told = true
		end
	end
	dropStub(e.n)
end
local function offer(id, e)
	local players = B.Players()
	local r = players[e.n]
	local mine = e.n == me() or G.db and G.db.myChars and G.db.myChars[e.n] ~= nil
	-- auf einem Char ohne Offiziers Rang nur die eigenen, zustellen geht dort nicht
	if not mine and not B.IsOfficer() then return end
	if not r then
		r = { class = classOf(e.n), u = 0, ms = B.NewList(), os = B.NewList(), have = {}, hist = {}, stub = true, noAddon = not hasAddon(e.n) or nil }
		players[e.n] = r
	end
	-- nach einem anderen Vorschlag, der inzwischen entschieden ist, braucht er eine neue Zeit
	for t in pairs(r.done or {}) do if e.t and t > e.t then e.t, e.sent = nil, nil end end
	if r.noAddon then
		if not r.wp then
			e.t, e.sent, e.here = e.t or G.Now(), true, true
			r.wp = { id = id, l = e.l, by = B.WebBy(e.von), t = e.t, list = B.CopyList(e.list), both = (r[key(e.l)].t or 0) > e.basis or nil }
			G.Changed()
		end
		return
	end
	-- hat inzwischen doch das Addon: jetzt geht er ans Mitglied
	if e.here then e.here, e.sent = nil, nil end
	if r.pend and r.pend.t ~= e.t then return end
	if not r.pend then
		if not e.t then
			-- jede Zeit nur einmal, daran haengt die Antwort
			W.last = math.max(G.Now(), (W.last or 0) + 1)
			e.t = W.last
		end
		r.pend = { l = e.l, by = B.WebBy(e.von), t = e.t, list = B.CopyList(e.list) }
		if e.n ~= me() and B.IsOfficer() then B.Send("L", B.EncRecord(e.n, r), "OFFICER") end
		G.Changed()
	end
	r.pend.web, r.pend.von, r.pend.basis = true, e.von, e.basis
	if e.n == me() then
		if B.PickLocalProposal() then G.Changed() end
		local p = B.Own().pending
		if p and p.t == e.t then
			e.sent = true
			B.PendChat(p)
		end
	elseif B.IsOfficer() and (not e.sent or r.open and r.open ~= e.t and (r.u or 0) > (e.at or 0)) then
		-- noch nie zugestellt, oder er hat sich seither gemeldet und kennt ihn nicht
		if B.SendProposal(e.n) then e.sent, e.at = true, G.Now() end
	end
end
function W.Step()
	if not B.Own() or not B.Guild() or not G.RosterReady() or T.Share.Busy() or G.demoWorld then return end
	local open = {}
	for id, e in pairs(W.All()) do
		if e.gone then
			-- auch nochmal, wenn ihn ein anderer Offizier wieder mitbringt
			local r = B.Players()[e.n]
			if e.t and not judge(e) and (not e.told or r and r.pend and r.pend.t == e.t) then recall(e) end
		elseif not judge(e) and G.GuildRank(e.n) then
			-- der aelteste zuerst
			if not open[e.n] or id < open[e.n] then open[e.n] = id end
		end
	end
	for _, id in pairs(open) do offer(id, W.All()[id]) end
end
-- Sascha entscheidet fuer einen Gildie ohne Addon
function W.Decide(name, yes)
	local r = B.Players()[name]
	local p = r and r.wp
	if not p then return end
	local e = W.All()[p.id]
	r.wp = nil
	if e then e.z = yes and "ja" or "nein" end
	if yes then
		r.stub = nil
		B.SetPlayerList(name, key(p.l), B.CopyList(p.list))
	else
		dropStub(name)
	end
	W.Step()
	G.Changed()
end

------------------------------------------------------------
-- Start: nur wo das Sync Programm etwas hingelegt hat
------------------------------------------------------------
local due
function B.WebLater()
	if due or not W.on then return end
	due = true
	C_Timer.After(5, function()
		due = nil
		W.Step()
	end)
end
G.OnStart(function()
	C_Timer.After(25, function()
		if type(KeineZeitGuildDatenServer) ~= "table" then return end
		-- jede Minute: wer online kommt, bekommt seinen Vorschlag. Die Gildenliste kommt manchmal erst spaeter
		local n = 0
		local function tick(t)
			n = n + 1
			local g = T.Sync and T.Sync.Guild()
			if not W.on and g and g == B.Guild() and G.RosterReady() and not T.Share.Busy() then W.on = W.Read() end
			if W.on then W.Step() elseif n >= 5 and t then t:Cancel() end
		end
		tick()
		C_Timer.NewTicker(60, tick)
	end)
end)
