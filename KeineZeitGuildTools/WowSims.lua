-- Keine Zeit Guild Tools: neue WowSims Daten ohne neue Addon Version. Der Server schaut taeglich nach, das Sync Programm legt
-- die Aenderungen ins Zusatz Addon, Offiziere geben sie an die Gilde weiter. Format: Sync Konzept, "Schritt 2c".
-- Eine Aenderung = "Art~Schluessel~Zeit~Wert" (Schluessel und Wert in der Schreibweise von Teilen.lua, Zeit Basis 36 in Sekunden,
-- Wert leer = gibt es nicht mehr). Es gilt nur, was neuer ist als die Daten in dieser Addon Version.
-- Diese Datei laeuft vor allen Tools, die aus den Daten etwas ableiten. Neues gilt darum erst nach dem Einloggen oder /reload.
-- KeineZeitGuildDB.ws = { s = Stand (Zeit der neuesten Aenderung), e = { Aenderung, ... } }
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.Share then return end
local V, R, B = KeineZeitVerbrauch_Daten, KeineZeitRaidbuff_Daten, KeineZeitBiS_Daten
if not (V and R and B) then return end
local L, S = G.L, G.Tools.Share
local Int, to36 = S.Int, G.to36
local WS = {}
G.Tools.WowSims = WS

local GUILD, PREFIX = "Keine Zeit", "KeineZeitWSim"
local MAXN, MAXLEN = 4000, 150000 -- so viele Aenderungen und Zeichen hoechstens
local PART = 2400                 -- Zeichen pro Nachricht an die Gilde

G.AddTexts({
	WS_NEW = "Neue WowSims Daten vom %s: %d Änderungen. Bei dir gelten sie schon, die Gilde bekommt sie jetzt.",
}, {
	WS_NEW = "New WowSims data from %s: %d changes. They already apply for you, the guild gets them now.",
})

------------------------------------------------------------
-- Pruefen und Einsetzen
------------------------------------------------------------
local function text(v) return type(v) == "string" and #v > 0 and #v <= 80 and not v:find("[|%c]") end
-- Liste 1..n ohne Luecken, jedes Element nach fn
local function list(v, max, fn)
	if type(v) ~= "table" then return false end
	local n = 0
	for _ in pairs(v) do n = n + 1 end
	if n > max or n ~= #v then return false end
	for i = 1, n do if not fn(v[i]) then return false end end
	return true
end
local function num(v) return Int(v, -2000000, 2000000) end
local function pos(v) return Int(v, 0, 2000000) end
local function nums(v) return list(v, 100, pos) end
local function bool(v) return type(v) == "boolean" end
local function fx(v) return list(v, 20, function(e) return list(e, 3, function(x) return num(x) or text(x) end) and text(e[1]) and num(e[2]) and num(e[3]) end) end
-- nur bekannte Felder mit der richtigen Art. must: diese muessen da sein
local function record(v, felder, must)
	if type(v) ~= "table" then return false end
	for k, x in pairs(v) do if not felder[k] or not felder[k](x) then return false end end
	for _, k in ipairs(must) do if v[k] == nil then return false end end
	return true
end
local ARTEN = {}
for _, it in pairs(V.items) do ARTEN[it.t] = true end
local ITEM = { n = text, t = function(v) return ARTEN[v] end, g = text, q = function(v) return type(v) == "string" and #v <= 200 end,
	b = pos, d = pos, lvl = pos, cd = pos, cds = pos, e = pos, wm = pos, pc = nums, st = nums, ps = nums, fx = fx }
local SPEC = { name = text, trees = nums, st = nums, ps = nums, picks = nums }
local RAID = { key = text, name = text, spell = pos, fx = fx }
local BUFF = { n = text, spell = pos, class = text, scope = text, cat = text, alts = nums, max = pos, self = bool, bad = bool, wf = bool }
local function buffs(v) return list(v, 200, function(e) return record(e, BUFF, { "n", "spell" }) end) and #v > 0 end
-- pro Art: Schluessel und Wert (nil = weg) pruefen, gibt Tabelle und Schluessel zurueck, wo es hingehoert
local ART = {
	q = function(k, v) if S.IsItem(k) and (v == nil or v ~= 0 and Int(v, -5, 2000000)) then return B.src, k end end,
	z = function(k, v) if pos(k) and (v == nil or text(v)) then return B.zones, k end end,
	e = function(k, v) if type(k) == "string" and k:match("^%d+:%d+$") and (v == nil or list(v, 2, pos) and #v == 2) then return B.ench, k end end,
	i = function(k, v) if S.IsItem(k) and (v == nil or record(v, ITEM, { "n", "t", "lvl" })) then return V.items, k end end,
	g = function(k, v) if text(k) and (v == nil or text(v)) then return V.gruppen, k end end,
	w = function(k, v) if pos(k) and (v == nil or S.IsItem(v)) then return V.enchants, k end end,
	s = function(k, v) if V.specs[k] and list(v, 9, function(e) return record(e, SPEC, { "name", "trees", "st", "ps", "picks" }) end) and #v > 0 then return V.specs, k end end,
	-- ganze Listen, die Reihenfolge zaehlt
	r = function(k, v) if k == "raidbuffs" and list(v, 20, function(e) return record(e, RAID, { "key", "name", "spell", "fx" }) end) then return V, k end end,
	b = function(k, v) if (k == "buffs" or k == "debuffs") and buffs(v) then return R, k end end,
}
-- Aenderung -> Zeit, Tabelle, Schluessel, Wert. nil, wenn etwas nicht passt
local function read(line)
	if type(line) ~= "string" or #line > 12000 then return nil end
	local a, k, t, w = line:match("^(%l)~([^~]+)~(%w+)~([^~]*)$")
	t = t and #t <= 8 and tonumber(t, 36)
	if not t or not ART[a] then return nil end
	k = S.Deser(k)
	local v
	if w ~= "" then
		v = S.Deser(w)
		if v == nil then return nil end
	end
	if k == nil then return nil end
	local ok, tab, key = pcall(ART[a], k, v)
	if ok and tab then return t, tab, key, v end
end
-- "30.12.2026 07:11" -> Sekunden
local function shipped()
	local d, m, y, h, n = tostring(V.stand):match("^(%d+)%.(%d+)%.(%d+) (%d+):(%d+)$")
	return d and time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = tonumber(h), min = tonumber(n) }) or 0
end
local SHIP = shipped()
local function now() return GetServerTime and GetServerTime() or time() end
-- ganzer Satz: nur gueltige Aenderungen, nil wenn der Rahmen nicht stimmt oder mehr als ein Zehntel kaputt ist
local function check(stand, e)
	if not Int(stand, 1, now() + 3600) or type(e) ~= "table" or #e > MAXN then return nil end
	local out, len = {}, 0
	for _, line in ipairs(e) do
		local t = read(line)
		if t and t <= stand then
			out[#out + 1] = line
			len = len + #line + 1
		end
	end
	if len > MAXLEN or #out < #e * 0.9 then return nil end
	return out
end
WS.Read, WS.Check, WS.Ship = read, check, SHIP

local function mine() return type(KeineZeitGuildDB) == "table" and type(KeineZeitGuildDB.ws) == "table" and KeineZeitGuildDB.ws or nil end
local function stand() local w = mine() return w and type(w.s) == "number" and w.s or 0 end
WS.Stand = stand

local fresh -- gerade neu vom Server gekommen
do
	local z = type(KeineZeitGuildDatenServer) == "table" and KeineZeitGuildDatenServer.wowsims
	if type(KeineZeitGuildDB) == "table" and type(z) == "table" and z.version == 1 and type(z.stand) == "number" and z.stand > stand() then
		local e = check(z.stand, z.werte)
		if e then
			KeineZeitGuildDB.ws = { s = z.stand, e = e }
			fresh = z.stand > SHIP
		end
	end
	local w, n = mine(), 0
	for _, line in ipairs(w and type(w.e) == "table" and w.e or {}) do
		local t, tab, key, v = read(line)
		if t and t > SHIP then
			tab[key] = v
			n = n + 1
		end
	end
	WS.Applied = n
end

------------------------------------------------------------
-- An die Gilde. A: Stand, den ein Offizier hat. W: wer weniger hat, will es. B: es geht los (damit nicht zwei schicken).
-- D: Stand ~ Teil ~ Teile ~ Aenderungen mit ^ dazwischen. Angenommen wird nur von Offizieren
------------------------------------------------------------
local comm
local heardW, heardB, sentAt = -10000, -10000, -10000
local want, sending, asking = false, false, false
local parts = {}
local function busy() return InCombatLockdown() or (G.InInstance and G.InInstance()) or G.demoWorld end
local function on() return comm and not G.demoWorld and G.CurGuildName() == GUILD end
local function have() return math.max(stand(), SHIP) end
local function giver() return on() and stand() > 0 and G.IsHighRank(G.Me()) end

local function send()
	local w = mine()
	local out, cur, len = {}, {}, 0
	for _, line in ipairs(w.e) do
		if len > 0 and len + #line > PART then
			out[#out + 1] = table.concat(cur, "^")
			cur, len = {}, 0
		end
		cur[#cur + 1] = line
		len = len + #line + 1
	end
	out[#out + 1] = table.concat(cur, "^")
	sending, want, sentAt = true, false, GetTime()
	local s, i = w.s, 0
	comm.Send("B", to36(s), "GUILD")
	-- immer nur ein Teil in der Schlange, damit alles andere dazwischen kommt
	local function step()
		if not on() or stand() ~= s then sending = false return end
		if busy() or G.CommQueue() > 0 then C_Timer.After(2, step) return end
		i = i + 1
		if not out[i] then sending = false return end
		comm.Send("D", ("%s~%d~%d~%s"):format(to36(s), i, #out, out[i]), "GUILD")
		C_Timer.After(1, step)
	end
	step()
end
-- schickt, sobald es geht: nicht im Kampf oder Raid, hoechstens alle 10 Minuten, und nicht wenn es gerade ein anderer tut
local function tick()
	if want and not sending and giver() and not busy() and GetTime() - sentAt > 600 and GetTime() - heardB > 300 then send() end
end
local function ask()
	asking = false
	if not on() or GetTime() - heardW < 60 or GetTime() - heardB < 300 then return end
	heardW = GetTime()
	KeineZeitGuildDB.wsAsk = time()
	comm.Send("W", to36(have()), "GUILD", true)
end
local function take(s, e)
	e = check(s, e)
	if e and s > have() then KeineZeitGuildDB.ws = { s = s, e = e } end
end
local function handler(kind, payload, sender)
	if not on() or type(KeineZeitGuildDB) ~= "table" then return end
	if kind == "W" then
		local s = payload:match("^%w+$") and tonumber(payload, 36)
		if not s then return end
		heardW = GetTime()
		if s < stand() and giver() then
			want = true
			C_Timer.After(2 + math.random() * 10, tick)
		end
		return
	end
	if not G.IsHighRank(sender) then return end
	local a, i, n, body = payload:match("^(%w+)~(%d+)~(%d+)~(.*)$")
	local s = tonumber(a or payload:match("^%w+$") or "", 36)
	if not s or s > now() + 3600 then return end
	if kind == "A" then
		if s > have() and not asking then
			asking = true
			C_Timer.After(5 + math.random() * 40, function() if s > have() then ask() else asking = false end end)
		end
	elseif kind == "B" then
		if s >= stand() then heardB, want = GetTime(), false end
	elseif kind == "D" and a and s > have() then
		i, n = tonumber(i), tonumber(n)
		if i < 1 or i > n or n > 100 then return end
		local p = parts[sender]
		if not p or p.s ~= s or p.n ~= n then
			p = { s = s, n = n, got = 0 }
			parts[sender] = p
		end
		if not p[i] then
			p[i] = body
			p.got = p.got + 1
		end
		if p.got < n then return end
		parts[sender] = nil
		local e = {}
		for line in table.concat(p, "^"):gmatch("[^%^]+") do e[#e + 1] = line end
		take(s, e)
	end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
	if G.NewComm then comm = G.NewComm(PREFIX, handler, { quiet = true }) end
	if fresh then
		C_Timer.After(12, function() print(G.CHAT_BASE .. L.WS_NEW:format(date("%d.%m.%Y", stand()), WS.Applied)) end)
	end
	C_Timer.After(60 + math.random() * 60, function() if giver() then comm.Send("A", to36(stand()), "GUILD", true) end end)
	-- wer nichts hoert, fragt selbst, hoechstens alle 6 Stunden
	C_Timer.After(150 + math.random() * 150, function()
		if on() and not giver() and time() - (KeineZeitGuildDB.wsAsk or 0) > 6 * 3600 then ask() end
	end)
	C_Timer.NewTicker(30, tick)
end)
