-- Keine Zeit Guild Tools: beim Ausloggen Main und Twinks, Gildenbank, Loot Verlauf, Berufe und BiS Listen ins Zusatz Addon
-- KeineZeitGuildDaten legen. Von dort holt sie das Programm Keine Zeit Sync. Ohne das Zusatz Addon passiert hier nichts.
-- Nur unsere Gilde und nur, was die Gilde im Addon sowieso sieht: keine versteckten Chars, keine Offiziersfaecher,
-- keine Test Daten. Das Format fuer den Server steht im Sync Konzept, geprueft wird im Programm nochmal.
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T = G.Tools

local SY = {}
T.Sync = SY
local GUILD = "Keine Zeit"
-- Raids von Classic und TBC: das Spiel nennt zur Nummer den Namen in der eigenen Sprache
local RAIDS = { 249, 309, 409, 469, 509, 531, 532, 533, 534, 544, 548, 550, 564, 565, 568, 580 }

-- unsere Gilde als Schluessel: die vom Main, sonst die vom Char, auf dem man gerade ist
function SY.Guild()
	for _, f in ipairs({ G.HomeGuild or G.CurGuild, G.CurGuild }) do
		local g = f()
		if type(g) == "string" and g:find("@", 1, true) and G.GuildNameOf(g) == GUILD then return g end
	end
end
-- voller Name: Vor und Nachname, nur Buchstaben, Leerzeichen, Apostroph, Bindestrich
local function full(n)
	return type(n) == "string" and G.ValidName(n) and n:find("^%S+ %S") ~= nil and n:find("%s$") == nil
end
local function num(v) return type(v) == "number" and v or 0 end

------------------------------------------------------------
-- Main und Twinks: nur Chars mit Addon, die in dieser Gilde freigegeben sind. Name -> "KLASSE~Main"
------------------------------------------------------------
-- Name -> Daten, mine = eigener Char
local function shared(g)
	local db, all = G.db, {}
	for n, c in pairs(G.Others(g)) do
		if not db.myChars[n] and not c.deleted and not c.linkOnly and not c.test and not c.ext then all[n] = { class = c.class, main = c.main, c = c } end
	end
	local main = G.MainFor(g)
	for n in pairs(db.myChars) do
		local c = db.chars[n]
		if c and not c.test and G.SharedIn(n, g) then all[n] = { class = c.class, main = main, c = c, mine = true } end
	end
	return all
end
function SY.People(g)
	local all = shared(g)
	for n, c in pairs(all) do
		if not full(n) or type(c.class) ~= "string" or not c.class:match("^%u+$") then all[n] = nil end
	end
	local out, cnt = {}, 0
	for n, c in pairs(all) do
		-- hat der Main selbst einen anderen Main (alter Datensatz), gilt der. Ist der Main nicht dabei
		-- (versteckt), geht der Char ohne Main mit, der versteckte Name wird nicht verraten
		local m = c.main
		if m and all[m] and all[m].main ~= m then m = all[m].main end
		if not m or not all[m] or all[m].main ~= m then m = "" end
		out[n], cnt = c.class .. "~" .. m, cnt + 1
	end
	return cnt > 0 and out or nil
end

------------------------------------------------------------
-- Gildenbank: Faecher, Verlauf und Gold. Eine Zeile pro Eintrag: "nr~Zeit~Art~nach~Item~Menge~wer", Gold "nr~Zeit~Art~Kupfer~wer"
------------------------------------------------------------
local ART = { deposit = "r", withdraw = "a", move = "v" }
-- ein gekauftes Fach steht im Protokoll zweimal (withdrawForTab und buyTab), das zweite reicht
local ART_GOLD = { deposit = "r", withdraw = "a", repair = "p", buyTab = "k" }
-- ab: bis hierhin zurueck ist der Verlauf vollstaendig (0 = es wurde noch nie etwas zusammengefasst)
local function logLines(tl, gold)
	local o = { ab = 0, l = {} }
	if type(tl) ~= "table" or type(tl.e) ~= "table" or tl.test then return o, 0 end
	local newest, first = 0, nil
	for nr = tl.first or 1, tl.seq or 0 do
		local e = tl.e[nr]
		if type(e) == "table" then
			first = first or num(e.t)
			local art = (gold and ART_GOLD or ART)[e.k]
			local to = num(e.x)
			if art and num(e.t) > 0 and num(e.c) > 0 and (gold or num(e.i) > 0) and (art ~= "v" or to > 0) then
				newest = math.max(newest, e.t)
				local who = full(e.n) and e.n or ""
				if gold then o.l[#o.l + 1] = ("%d~%d~%s~%d~%s"):format(nr, e.t, art, e.c, who)
				else o.l[#o.l + 1] = ("%d~%d~%s~%d~%d~%d~%s"):format(nr, e.t, art, to, e.i, e.c, who) end
			end
		end
	end
	if (tl.first or 1) > 1 and first then o.ab = first end
	return o, newest
end
function SY.Bank(g)
	local db = KeineZeitGuildbankDB
	local b = G.Bank and G.Bank.BankOf(g)
	if not b or b.test then return nil end
	local logs = db.logs and db.logs[g] or {}
	local stand = math.max(num(b.updated), num(b.offTs))
	local out = { v = 1, gold = type(b.money) == "number" and b.money or nil, f = {} }
	for t, tab in pairs(b.tabs or {}) do
		if type(t) == "number" and t >= 1 and t <= 8 and not G.Bank.IsOffTab(g, t) then
			local it = {}
			for id, n in pairs(tab.items or {}) do it[#it + 1] = ("%d:%d"):format(id, n) end
			local f, new = logLines(logs[tostring(t)])
			f.n, f.i = tab.name, table.concat(it, ";")
			out.f[t], stand = f, math.max(stand, new)
		end
	end
	local gl, new = logLines(logs.g, true)
	out.g = gl
	out.stand = math.min(G.Now(), math.max(stand, new))
	return out
end

------------------------------------------------------------
-- Loot Verlauf: n[Abend] = "Tag~Instanz~Raid~Name;Name", e[Kennung] = "Abend~Zeit~Item~an~KLASSE~Art~von~Hand"
-- s[Kennung] = "SR~Name;Name": 1 der Gewinner hatte es reserviert, dahinter alle, die es reserviert hatten. "-" statt Namen: nicht
-- bekannt. Fehlt der Eintrag, war keine SR Liste geladen. Eigene Tabelle, weil Programme vor 1.9.0 bei e genau acht Felder wollen
------------------------------------------------------------
function SY.Loot(g, people)
	local log, LV = KeineZeitGuildToolsDB.lootlog, T.LootHistory
	if type(log) ~= "table" or type(log.e) ~= "table" or not LV then return nil end
	-- Gargul schreibt Namen nicht immer wie die Gildenliste: Gross und Kleinschreibung angleichen, einen blossen
	-- Vornamen nur, wenn er in der Gilde genau einmal vorkommt
	local known, first = {}, {}
	local function add(n)
		if full(n) and not known[n:lower()] then
			known[n:lower()] = n
			local f = n:match("^%S+"):lower()
			if first[f] == nil then first[f] = n else first[f] = false end
		end
	end
	for n in pairs(people or {}) do add(n) end
	for n in pairs(G.Others(g)) do add(n) end
	for n in pairs(G.Blizz(g) or {}) do add(n) end
	if G.CurGuild() == g then for n in pairs(G.roster) do add(n) end end
	local function name(n)
		if type(n) ~= "string" then return "" end
		n = G.Short(n)
		if known[n:lower()] then return known[n:lower()] end
		if full(n) then return n end
		return first[n:lower()] or ""
	end
	local ids = {}
	for _, id in ipairs(RAIDS) do
		local z = G.Call("GetRealZoneText", id)
		if type(z) == "string" and z ~= "" then ids[z] = id end
	end
	-- die Kennung von einem Abend wird einmal gerechnet und bleibt. Heisst der Raid spaeter anders (Spiel auf Englisch),
	-- gehoert er am gleichen Tag mit gleicher Instanz zum gleichen Abend
	log.ids = log.ids or {}
	local function night(nk)
		local day, raid = (nk or ""):match("^(%d%d%d%d%-%d%d%-%d%d)|(.+)$")
		if not day or raid == "?" then return nil end
		local r = log.ids[nk]
		if not r then
			for k, o in pairs(log.ids) do
				if ids[raid] and o.inst == ids[raid] and k:sub(1, 10) == day then r = { id = o.id, inst = o.inst, raid = o.raid } end
			end
			r = r or { id = ("%s-%x"):format(day:gsub("-", ""), G.Hash(raid)), raid = (G.CleanText(raid, 60):gsub("~", " ")) }
			log.ids[nk] = r
		end
		r.inst = r.inst or ids[raid]
		return r, day
	end
	local out, who = { v = 1, n = {}, e = {}, s = {}, ohne = 0 }, {}
	for key, v in pairs(log.e) do
		local an = v.de and "" or name(v.to)
		-- g fehlt bei alten Eintraegen: die kamen alle von Hand oder von unseren Offizieren
		if v.g and v.g ~= g then
			an = nil
		elseif an == "" and not v.de or num(v.i) <= 0 or num(v.t) <= 0 then
			out.ohne, an = out.ohne + 1, nil
		end
		if an then
			-- die Kennung darf nur einfache Zeichen haben und sich nie aendern
			local id = tostring(key)
			if #id > 80 or id:find("[^%w_%.:%-]") then id = ("x%x-%d"):format(G.Hash(id), v.i) end
			local nk = LV.NightOf(v)
			local r, day = night(nk)
			if r then
				out.n[r.id] = table.concat({ day, r.inst or 0, r.raid }, "~")
				who[r.id] = who[r.id] or { k = {} }
				local w = who[r.id]
				if not w.k[nk] then
					w.k[nk] = true
					for n in pairs(log.n and log.n[nk] and log.n[nk].m or {}) do
						n = name(n)
						if n ~= "" and not w.k[n] then w.k[n], w[#w + 1] = true, n end
					end
				end
			end
			local class = type(v.c) == "string" and v.c:upper():match("^%u+$") or ""
			local art = v.de and "weg" or (v.os and "os" or "ms")
			out.e[id] = table.concat({ r and r.id or "", v.t, v.i, an, class, art, name(v.by), v.ed and 1 or 0 }, "~")
			if v.sl and not v.de then
				local l, da = {}, {}
				for _, n in ipairs(v.rs or {}) do
					n = name(n)
					if n ~= "" and not da[n] then l[#l + 1], da[n] = n, true end
				end
				table.sort(l)
				out.s[id] = (v.sr and 1 or 0) .. "~" .. (v.rs and table.concat(l, ";") or "-")
			end
		end
	end
	for id, w in pairs(who) do
		table.sort(w)
		out.n[id] = out.n[id] .. "~" .. table.concat(w, ";")
	end
	return next(out.e) and out or nil
end

------------------------------------------------------------
-- Berufe pro Char: Name -> "Zeit~extern~Abklingzeiten~Beruf:Skill:Max:Spezialisierung:Rezept,Rezept;..."
-- Abklingzeiten mit ; getrennt: "Rezept:bereit", am Gegenstand (Salzstreuer) "Item:Beruf:bereit"
------------------------------------------------------------
local function craft(c, cds, ext)
	local pr, cd = {}, {}
	for line, p in pairs(c.profs or {}) do
		if G.VALID_LINE[line] then
			pr[#pr + 1] = ("%d:%d:%d:%d:%s"):format(line, num(p.rank), num(p.max), G.SpecFor(c, line) or 0, table.concat(p.recipes or {}, ","))
		end
	end
	if #pr == 0 then return nil end
	local now = G.Now()
	for id, t in pairs(cds or {}) do
		local item, line = G.ItemCD(id)
		if num(t) > 0 and (line or not item) then
			-- wie in G.Cooldowns: alter Wert mit uebergelaufenem Start
			if t - now > 30 * 86400 then t = t - 4294967 end
			cd[#cd + 1] = item and ("%d:%d:%d"):format(item, line, t) or ("%d:%d"):format(id, t)
		end
	end
	table.sort(pr) table.sort(cd)
	return table.concat({ num(c.updated), ext and 1 or 0, table.concat(cd, ";"), table.concat(pr, ";") }, "~")
end
function SY.Crafts(g, old)
	local out, cnt = {}, 0
	local function add(n, rec) if rec and full(n) and not out[n] then out[n], cnt = rec, cnt + 1 end end
	for n, x in pairs(shared(g)) do
		add(n, craft(x.c, (not x.mine or G.db.opts.shareCD ~= false) and x.c.cds))
	end
	-- externe Quelle: gibt es nur, solange man die eigene Gilde anschaut. Sonst bleibt, was schon da war,
	-- ausser das Addon kennt den Char inzwischen selbst (auch versteckt)
	if G.CurGuild() == g and G.ViewGuild() == g then
		for n, c in pairs(G.Chars()) do
			if c.ext then add(n, craft(c, nil, true)) end
		end
	elseif type(old) == "table" then
		for n, rec in pairs(old) do
			if rec:find("^%d+~1~") and not G.Others(g)[n] and not G.db.chars[n] then add(n, rec) end
		end
	end
	return cnt > 0 and out or nil
end

------------------------------------------------------------
-- BiS Listen, wie Sascha sie als Offizier hat: Name -> "KLASSE~Stand~Addon~Name MS~Stand MS~Plaetze MS~Name OS~Stand OS~Plaetze OS"
-- und dahinter seit 1.7.0 "~hat MS~Verz. MS~Vorschlag MS~hat OS~Verz. OS~Vorschlag OS".
-- Plaetze mit ; getrennt: "Platz:Item:Verzauberung". hat und Verz.: Platz Nummern wie die Zahlen in der Uebersicht, "-" = nicht bekannt.
-- Vorschlag: "Nummer:w/j/n", was aus dem letzten von der Webseite wurde. Ohne Verlauf und ohne Vorschlaege von Offizieren
------------------------------------------------------------
function SY.Bis(g)
	local B = T.BiS
	local a = B and B.Account()
	local all = a and a.g and a.g[g]
	-- wer noch in der Gilde ist, weiss man nur auf einem Char in dieser Gilde und mit geladener Liste
	if not all or G.CurGuild() ~= g or not G.RosterReady() then return nil, true end
	local others, db, me = G.Others(g), G.db, G.Short((G.RealMe or G.Me)())
	local out = {}
	local function text(s) return (G.CleanText(s or "", 40):gsub("[~|]", " ")) end
	local function list(l, stand)
		local t = {}
		for _, slot in ipairs(B.ALL) do
			local id = num(l.s[slot])
			if id > 0 then t[#t + 1] = ("%d:%d:%d"):format(slot, id, B.NO_ENCH[slot] and 0 or num(l.e[slot])) end
		end
		return (num(l.t) > 0 and l.t or stand) .. "~" .. table.concat(t, ";"), #t
	end
	-- was er schon hat und welche Verzauberungen drauf sind, gerechnet wie in der Uebersicht der BiS Listen
	local function plus(r, l, n, k)
		local hat, vz = {}, {}
		for _, slot in ipairs(B.ALL) do
			local id, e = l.s[slot], l.e[slot]
			if num(id) > 0 then
				if r.have and r.have[id] then hat[#hat + 1] = slot end
				if e and not B.NO_ENCH[slot] and r.ie and r.ie[id] and r.ie[id][e] then vz[#vz + 1] = slot end
			end
		end
		return (r.noAddon and "-" or table.concat(hat, ",")) .. "~" .. ((r.noAddon or not r.ie) and "-" or table.concat(vz, ",")) .. "~" .. (B.Web and B.Web.Status(n, k) or "")
	end
	local function add(n, r)
		local c = others[n] or db.chars[n] or {}
		local hidden = db.myChars[n] and not G.SharedIn(n, g) or not db.myChars[n] and c.deleted
		local class = r.class or c.class
		if hidden or c.test or not full(n) or not G.GuildRank(n) or type(class) ~= "string" or not class:match("^%u+$") then return end
		local stand = math.max(num(r.u), num(r.ms.t), num(r.os.t))
		local ms, a1 = list(r.ms, stand)
		local os, a2 = list(r.os, stand)
		if stand <= 0 or a1 + a2 == 0 then return end
		out[n] = table.concat({ class, stand, r.noAddon and 0 or 1, text(r.msName), ms, text(r.osName), os, plus(r, r.ms, n, "ms"), plus(r, r.os, n, "os") }, "~")
	end
	for n, r in pairs(all) do add(n, r) end
	-- die eigene Liste direkt vom Char, die gespeicherte kann ein paar Sekunden aelter sein
	local own = B.OwnRecord()
	if own then
		out[me] = nil
		add(me, own)
	end
	return next(out) and out or nil
end

------------------------------------------------------------
-- Alle Rezepte, die das Addon kennt, ohne Personen. Das Spiel wird dafuer nach dem Einloggen langsam im Hintergrund gefragt.
-- e[Rezept] = "Beruf~Item~Anzahl~Spezialisierung~Item:Menge;...~Gruppe", n.de und n.en [Rezept] = Name.
-- Was in der anderen Sprache schon gelesen wurde, bleibt
------------------------------------------------------------
local LANG = { deDE = "de", enUS = "en", enGB = "en" }
local function recipeSpec(line, id)
	local best
	if G.SPECS[line] then
		for s, l in pairs(G.SPEC_LINE) do
			if l == line and G.NeedsSpec(id, s) and (not best or G.SPEC_PARENT[s]) then best = s end
		end
	end
	return best or 0
end
local function readRecipe(r, lang, line, id)
	-- Saison der Entdeckungen gibt es auf Forever nicht, das Addon zeigt sie auch nicht
	if G.IsSoD(id) then r.e[id], r.n.de[id], r.n.en[id] = nil, nil, nil return end
	local name = G.Call("C_Spell.GetSpellName", id) or G.Call("GetSpellInfo", id)
	if type(name) ~= "string" or G.Secret(name) or name == "" then return end
	r.n[lang][id] = G.CleanText(name, 120)
	local mats, item, count = G.RecipeMats(id)
	local old = r.e[id]
	-- Material gerade nicht lesbar: der alte Stand ist besser
	if old and #mats == 0 then return end
	local m = {}
	for i, x in ipairs(mats) do m[i] = ("%d:%d"):format(x.id, x.count) end
	item = num(item) > 0 and item or num(G.db.out[id])
	-- die Gruppe steht in der Sprache vom Spiel da, deutsch geht vor
	local _, grp = G.RecipeCat(line, id)
	grp = grp and G.CleanText(grp, 60):gsub("~", " ") or ""
	local before = old and old:match("([^~]*)$") or ""
	if grp == "" or lang ~= "de" and before ~= "" then grp = before end
	r.e[id] = table.concat({ line, item, num(count), recipeSpec(line, id), table.concat(m, ";"), grp }, "~")
end
function SY.ReadRecipes()
	local lang, g = LANG[GetLocale()], SY.Guild()
	if SY.reading or not lang or not g or not G.VALID_LINE or G.Call("C_AddOns.IsAddOnLoaded", "KeineZeitGuildDaten") ~= true then return end
	-- ein Rezept steht in genau einem Beruf, immer dem gleichen
	local lines, todo, seen = {}, {}, {}
	for line in pairs(G.VALID_LINE) do lines[#lines + 1] = line end
	table.sort(lines)
	local people = shared(g)
	for _, line in ipairs(lines) do
		local function want(ids)
			for _, id in ipairs(ids or {}) do
				if not seen[id] then seen[id], todo[#todo + 1] = true, { line, id } end
			end
		end
		want(G.db.all[line])
		for _, x in pairs(people) do want(x.c.profs and x.c.profs[line] and x.c.profs[line].recipes) end
	end
	if #todo == 0 then return end
	SY.reading = true
	local pos = 1
	C_Timer.NewTicker(0.2, function(t)
		-- nicht im Kampf, nicht in Instanzen, nicht waehrend der Einfuehrung (da sind die Daten erfunden)
		if T.Share.Busy() or InCombatLockdown() or G.Call("IsInInstance") == true then return end
		if type(KeineZeitGuildDatenDB) ~= "table" then KeineZeitGuildDatenDB = {} end
		local r = KeineZeitGuildDatenDB.rezepte
		if type(r) ~= "table" or r.v ~= 1 then r = { v = 1, e = {}, n = { de = {}, en = {} } } KeineZeitGuildDatenDB.rezepte = r end
		r.stand = G.Now()
		for _ = 1, 8 do
			local x = todo[pos]
			if not x then t:Cancel() SY.reading = nil return end
			pos = pos + 1
			readRecipe(r, lang, x[1], x[2])
		end
	end)
end
G.OnStart(function() C_Timer.After(45, SY.ReadRecipes) end)

------------------------------------------------------------
-- Beim Ausloggen
------------------------------------------------------------
function SY.Export()
	if G.Call("C_AddOns.IsAddOnLoaded", "KeineZeitGuildDaten") ~= true or T.Share.Busy() then return end
	-- ohne Berufe und Gildenbank fehlt ein Teil, dann bleibt der letzte Stand stehen
	if not G.db or not G.db.multiGuild or not G.Bank or not KeineZeitGuildToolsDB or not KeineZeitGuildbankDB then return end
	local g = SY.Guild()
	if not g then return end
	if type(KeineZeitGuildDatenDB) ~= "table" then KeineZeitGuildDatenDB = {} end
	local d, now = KeineZeitGuildDatenDB, G.Now()
	local function put(key, fn)
		local ok, res = pcall(fn)
		if ok then d[key] = res elseif G.SetError then G.SetError("Sync " .. key .. ": " .. tostring(res)) end
	end
	local people
	put("leute", function()
		people = SY.People(g)
		-- auf einem Char ausserhalb der Gilde kommt nichts Neues dazu, dann gilt die alte Zeit
		local old = type(d.leute) == "table" and d.leute.stand
		return people and { v = 1, stand = G.CurGuild() ~= g and old or now, e = people } or nil
	end)
	put("berufe", function()
		local e = SY.Crafts(g, type(d.berufe) == "table" and d.berufe.e)
		return e and { v = 1, stand = now, e = e } or nil
	end)
	put("bis", function()
		local e, keep = SY.Bis(g)
		if keep then return d.bis end
		return e and { v = 1, stand = now, e = e } or nil
	end)
	put("bank", function() return SY.Bank(g) end)
	put("loot", function()
		local l = SY.Loot(g, people)
		if l then l.stand = now end
		return l
	end)
end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", SY.Export)
