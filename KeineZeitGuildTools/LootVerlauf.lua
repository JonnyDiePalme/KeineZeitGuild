-- Keine Zeit Guild Tools: Loot Verlauf (nur Offiziere). Speichert jede Vergabe aus Gargul fuer immer,
-- mit allen Teilnehmern vom Raid Abend. Warnt den Pluendermeister, wenn jemand auf ein Item rollt, das er schon hat.
-- Gargul oeffnet sich selbst fuer andere Addons (_G.Gargul): wir hoeren nur auf seine Ereignisse und lesen
-- seinen Verlauf, es wird kein Code von Gargul uebernommen.
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.AddPage then return end
local T, L = G.Tools, G.L

G.AddTexts({
	LV_NAME = "Loot Verlauf", LV_DESC = "Wer hat was bekommen: alle Vergaben aus Gargul, mit Raid Abenden (nur Offiziere)",
	LV_SEARCH = "Spieler oder Item", LV_ALL = "Vergaben", LV_PLAYERS = "Pro Spieler", LV_IMPORT = "Holen ...", LV_EXPORT = "Export",
	LV_SUM = "%d Vergaben, %d Spieler, %d Raid Abende", LV_Q_ALL = "Alle Seltenheiten", LV_Q_FROM = "Ab %s", LV_Q2 = "Grün", LV_Q3 = "Blau", LV_Q4 = "Lila", LV_Q_TIP = "Nur Items ab dieser Seltenheit zeigen (auch Pro Spieler und Export). Gespeichert bleibt alles. Klick: weiter, Rechtsklick: alle.", LV_NONE = "Noch nichts gespeichert. Über Holen kannst du einen Tag aus Gargul holen oder bei den Offizieren anfordern.",
	LV_NOGARGUL = "Gargul ist nicht geladen. Ohne Gargul gibt es nichts zum Holen und keine Warnung beim Würfeln.",
	LV_IMPORTED = "Aus Gargul: %d neu, %d waren schon da.", LV_DE = "entzaubert", LV_MS = "MS", LV_OS = "OS",
	LV_P_ROW = "%d MS, %d OS, %d Raid Abende", LV_SR = "SR", LV_P_SR = "SR %d von %d",
	LV_SR_BY = "Reserviert von: %s", LV_SR_NONE = "Niemand hatte es reserviert", LV_I_SR = " SR bei %d von %d.", LV_I_NOSR = " Es war keine SR Liste geladen.", LV_SR_YES = "Der Gewinner hatte es reserviert",
	LV_WARN = "%s hat %s schon am %s bekommen", LV_WARN_N = " (%d mal)",
	LV_M_DE = "Als entzaubert markieren", LV_M_DEALL = "Alle %d an %s von diesem Abend entzaubert",
	LV_ASK_DEALL = "%d Vergaben an %s vom %s als entzaubert markieren?\n\nHat er etwas davon wirklich behalten, danach Rechtsklick darauf und \"Nicht mehr entzaubert\".", LV_M_UNDE = "Nicht mehr entzaubert", LV_M_WINNER = "Anderer Gewinner ...", LV_M_DEL = "Löschen",
	LV_ASK_WINNER = "Neuer Gewinner (Name):", LV_ASK_DEL = "Diese Vergabe löschen?", LV_EDITED = "geändert von %s",
	LV_EXPORT_T = "Export für Sheets", LV_EXPORT_HINT = "Strg+A, dann Strg+C. Spalten mit Semikolon getrennt (Text in Spalten aufteilen).",
	LV_TIP_ROW = "Rechtsklick: entzaubert, anderer Gewinner oder löschen",
	LV_HEAD = "Datum;Raid;Spieler;Item;ItemID;Art;SR;Reserviert von",
	LV_R_ALL = "Alle Raids", LV_R_INST = "%s, alle Abende", LV_R_PICK = "Raid wählen",
	LV_I_ASK = "Von Offizieren anfordern ...", LV_I_RAID = "Welcher Raid?", LV_I_DAY = "Welcher Tag?",
	LV_I_DAYS = "Alle (letzte 14 Tage)", LV_I_SENT = "Anfrage an die Offiziere geschickt: %s, %s. Was sie haben, kommt in ein paar Sekunden.",
	LV_I_NOOFF = "Anfrage geht nicht: du kannst den Offizierskanal nicht nutzen.", LV_I_GOT = "Von %s: %d Vergaben, %d davon neu.", LV_I_BAD = "Von %s: %d Vergaben konnten nicht gelesen werden.", LV_A_OK = "%s (%s): %d Vergaben geschickt.", LV_A_NONE = "%s (%s): hat an dem Tag nichts.", LV_A_NOGG = "%s (%s): hat kein Gargul und nichts im Loot Verlauf.",
	LV_A_RANK = "%s (%s): dein Rang ist bei ihm für den Loot Verlauf nicht freigegeben.", LV_A_NOOFF = "%s (%s): ist bei sich nicht als Offizier eingestellt.",
	LV_A_SILENT = "%s: keine Antwort, Version %s.", LV_A_OLD = " Zu alt, braucht mindestens 1.6.2", LV_A_MAYOLD = " Vermutlich älter als 1.6.2, die antwortet nur, wenn sie etwas hat.", LV_A_UNK = "unbekannt", LV_A_NOBODY = "Kein Offizier online gefunden.",
	LV_I_ON = "%d Offiziere online angefragt.",
	LV_I_DENY = "Anfrage von %s nicht beantwortet: sein Rang ist bei dir nicht für den Loot Verlauf freigegeben.",
	LV_I_ANS = "%s hat den Loot Verlauf angefragt, %d Vergaben geschickt.",
	LV_I_GARGUL = "Aus Gargul holen ...", LV_I_GDAY = "%s (%d Vergaben)", LV_I_EMPTY = "Gargul hat keine Vergaben", LV_I_NORAID = "Ohne Raid",
}, {
	LV_NAME = "Loot History", LV_DESC = "Who got what: every award from Gargul, with raid nights (officers only)",
	LV_SEARCH = "Player or item", LV_ALL = "Awards", LV_PLAYERS = "Per player", LV_IMPORT = "Get ...", LV_EXPORT = "Export",
	LV_SUM = "%d awards, %d players, %d raid nights", LV_Q_ALL = "All qualities", LV_Q_FROM = "From %s", LV_Q2 = "Green", LV_Q3 = "Blue", LV_Q4 = "Purple", LV_Q_TIP = "Only show items from this quality (also per player and export). Everything stays saved. Click: next, right click: all.", LV_NONE = "Nothing saved yet. Use Get to take a day from Gargul or request it from the officers.",
	LV_NOGARGUL = "Gargul is not loaded. Without Gargul there is nothing to take and no warning on rolls.",
	LV_IMPORTED = "From Gargul: %d new, %d already there.", LV_DE = "disenchanted", LV_MS = "MS", LV_OS = "OS",
	LV_P_ROW = "%d MS, %d OS, %d raid nights", LV_SR = "SR", LV_P_SR = "SR %d of %d",
	LV_SR_BY = "Reserved by: %s", LV_SR_NONE = "Nobody had reserved it", LV_I_SR = " SR on %d of %d.", LV_I_NOSR = " No SR list was loaded.", LV_SR_YES = "The winner had reserved it",
	LV_WARN = "%s already got %s on %s", LV_WARN_N = " (%d times)",
	LV_M_DE = "Mark as disenchanted", LV_M_DEALL = "All %d to %s from this night disenchanted",
	LV_ASK_DEALL = "Mark %d awards to %s from %s as disenchanted?\n\nIf some of it was really kept, right click it afterwards and choose \"Not disenchanted\".", LV_M_UNDE = "Not disenchanted", LV_M_WINNER = "Other winner ...", LV_M_DEL = "Delete",
	LV_ASK_WINNER = "New winner (name):", LV_ASK_DEL = "Delete this award?", LV_EDITED = "changed by %s",
	LV_EXPORT_T = "Export for sheets", LV_EXPORT_HINT = "Ctrl+A, then Ctrl+C. Columns separated by semicolons (split text to columns).",
	LV_TIP_ROW = "Right click: disenchanted, other winner or delete",
	LV_HEAD = "Date;Raid;Player;Item;ItemID;Type;SR;Reserved by",
	LV_R_ALL = "All raids", LV_R_INST = "%s, all nights", LV_R_PICK = "Pick raid",
	LV_I_ASK = "Request from officers ...", LV_I_RAID = "Which raid?", LV_I_DAY = "Which day?",
	LV_I_DAYS = "All (last 14 days)", LV_I_SENT = "Request sent to the officers: %s, %s. What they have arrives in a few seconds.",
	LV_I_NOOFF = "Cannot request: you cannot use the officer channel.", LV_I_GOT = "From %s: %d awards, %d of them new.", LV_I_BAD = "From %s: %d awards could not be read.", LV_A_OK = "%s (%s): sent %d awards.", LV_A_NONE = "%s (%s): has nothing for that day.", LV_A_NOGG = "%s (%s): has no Gargul and nothing in the loot history.",
	LV_A_RANK = "%s (%s): your rank is not allowed for the loot history in their settings.", LV_A_NOOFF = "%s (%s): is not set up as officer on their side.",
	LV_A_SILENT = "%s: no answer, version %s.", LV_A_OLD = " Too old, needs at least 1.6.2", LV_A_MAYOLD = " Probably older than 1.6.2, which only answers when it has something.", LV_A_UNK = "unknown", LV_A_NOBODY = "No officer online found.",
	LV_I_ON = "Asked %d officers online.",
	LV_I_DENY = "Request from %s not answered: their rank is not allowed for the loot history in your settings.",
	LV_I_ANS = "%s requested the loot history, %d awards sent.",
	LV_I_GARGUL = "Take from Gargul ...", LV_I_GDAY = "%s (%d awards)", LV_I_EMPTY = "Gargul has no awards", LV_I_NORAID = "No raid",
})

local LV = {}
T.LootHistory = LV
local function B() return T.BiS end
local function short(n) return type(n) == "string" and G.Short(n) or n end

------------------------------------------------------------
-- Daten im Konto: e = Vergaben (Schluessel = Pruefsumme von Gargul), n = Raid Abende (Tag und Instanz)
------------------------------------------------------------
local function db()
	local d = KeineZeitGuildToolsDB
	if not d then return nil end
	d.lootlog = d.lootlog or {}
	local o = d.lootlog
	o.e = o.e or {}
	o.n = o.n or {}
	-- alte Eintraege mit dem Entzaubert Zeichen von Gargul als Name aufraeumen
	if not o.de3 then
		o.de3 = true
		for _, v in pairs(o.e) do
			if type(v.to) == "string" and v.to:gsub("|", ""):lower() == "de" then v.to, v.de = nil, true end
		end
	end
	return o
end
local function night(t)
	local inst = G.Call("GetInstanceInfo")
	return date("%Y-%m-%d", t or time()) .. "|" .. (type(inst) == "string" and inst or "?")
end
-- Teilnehmer vom Raid Abend merken (jeder, der bei einer Vergabe im Raid war)
local function noteRoster(key)
	local d = db()
	if not d or not (IsInRaid and IsInRaid()) then return end
	local n = d.n[key]
	if not n then
		n = { t = time(), m = {} }
		d.n[key] = n
	end
	for i = 1, (GetNumGroupMembers() or 0) do
		local name = G.Call("GetUnitName", "raid" .. i, true) or UnitName("raid" .. i)
		if type(name) == "string" and not G.Secret(name) then n.m[short(name)] = true end
	end
end
local function isDE(to)
	if type(to) == "string" and to:gsub("|", ""):lower() == "de" then return true end
	local GL = _G.Gargul
	local de = GL and GL.Exporter and GL.Exporter.disenchantedItemIdentifier
	return de and to == de
end
------------------------------------------------------------
-- SR (Softres): sr = der Gewinner hatte das Item reserviert, sl = es war eine SR Liste geladen (sonst weiss man es nicht),
-- rs = alle, die es reserviert hatten. Gargul hat nur die aktuelle Liste, darum werden die Namen gleich bei der Vergabe
-- gemerkt (d.rs, 30 Tage). In den Verlauf kommt weiter nur, was jemand von Hand holt
------------------------------------------------------------
local function reservers(e)
	local SR = _G.Gargul and _G.Gargul.SoftRes
	local meta = type(GargulDB) == "table" and type(GargulDB.SoftRes) == "table" and GargulDB.SoftRes.MetaData
	-- nur wenn noch die gleiche Liste geladen ist wie bei der Vergabe
	if not SR or not e.softresID or type(meta) ~= "table" or meta.id ~= e.softresID then return nil end
	local ok, l = pcall(SR.byItemID, SR, e.itemID, false)
	if not ok or type(l) ~= "table" then return nil end
	local out, seen = {}, {}
	for _, n in pairs(l) do
		n = short(n)
		if type(n) == "string" and n ~= "" and not seen[n:lower()] and #out < 40 then seen[n:lower()] = true out[#out + 1] = n end
	end
	table.sort(out)
	return out
end
local function hasName(l, n)
	n = type(n) == "string" and n:lower()
	for _, x in ipairs(n and l or {}) do if x:lower() == n then return true end end
	return false
end
function LV.NoteSR(e)
	if type(e) ~= "table" or not e.checksum or type(e.itemID) ~= "number" then return end
	local d, l = db(), reservers(e)
	if not d or not l then return end
	d.rs = d.rs or {}
	for k, x in pairs(d.rs) do if (x.t or 0) < time() - 30 * 86400 then d.rs[k] = nil end end
	d.rs[tostring(e.checksum)] = { t = time(), l = l }
end
local function setSR(v, e, key)
	if not e.softresID and not e.SR then return end
	v.sl = true
	v.sr = e.SR and not v.de and true or nil
	local d = db()
	v.rs = d.rs and d.rs[key] and d.rs[key].l or reservers(e) or v.rs
end
local function store(e, live)
	if type(e) ~= "table" or type(e.itemID) ~= "number" then return false end
	local d = db()
	if not d then return false end
	local key = tostring(e.checksum or (e.itemID .. ":" .. tostring(e.awardedTo) .. ":" .. tostring(e.timestamp)))
	local old = d.e[key]
	-- von Hand geaendert: die Aenderung bleibt. Fehlt das SR noch, kommt es dazu, der Gewinner zaehlt dann wie geaendert
	if old and old.ed then
		if not old.sl then
			setSR(old, e, key)
			if old.sl and old.to ~= short(e.awardedTo) then old.sr = hasName(old.rs, old.to) or nil end
		end
		return false
	end
	local de = isDE(e.awardedTo)
	d.e[key] = {
		i = e.itemID, l = e.itemLink, t = tonumber(e.timestamp) or time(),
		to = (not de) and short(e.awardedTo) or (old and old.to or nil), by = short(e.awardedBy),
		os = e.OS and true or nil, de = de or nil, c = e.winnerClass,
		n = old and old.n or (live and night()) or nil,
		g = old and old.g or (not old and G.CurGuild()) or nil,   -- in welcher Gilde geholt
		sl = old and old.sl, sr = old and old.sr, rs = old and old.rs,
	}
	setSR(d.e[key], e, key)
	if live then noteRoster(d.e[key].n) end
	return not old
end
-- Raid Abend einer Vergabe: gespeichert, sonst der einzige Abend am selben Tag
local function nightOf(v)
	if v.n then return v.n end
	local d = db()
	local day, found = date("%Y-%m-%d", v.t or 0), nil
	for k in pairs(d and d.n or {}) do
		if k:sub(1, 10) == day then
			if found then return nil end
			found = k
		end
	end
	return found
end
LV.NightOf = nightOf
-- Vergaben ohne Raid (zb aus Gargul ohne Raid geholt): war am gleichen Tag genau ein Raid im Raid Check Verlauf, gehoeren
-- sie dorthin. Dazu ein Raid Abend fuer Vergaben, deren Abend hier noch fehlt (von anderen Offizieren bekommen)
function LV.Tidy()
	local d = db()
	if not d or G.demoWorld then return end
	local has, log = {}, {}
	for k in pairs(d.n) do has[k:sub(1, 10)] = true end
	local rc = KeineZeitGuildToolsDB.rcheck
	for k, lg in pairs(type(rc) == "table" and type(rc.rlog) == "table" and rc.rlog or {}) do
		local day, zone = k:match("^(%d%d%d%d%-%d%d%-%d%d)@(.+)$")
		if day then log[day] = log[day] == nil and { k = day .. "|" .. zone, lg = lg } or false end
	end
	for _, v in pairs(d.e) do
		local day = date("%Y-%m-%d", v.t or 0)
		local r = log[day]
		if not v.n and not has[day] and r then v.n = r.k end
		if v.n and not d.n[v.n] then
			local m = {}
			for _, sn in ipairs(r and r.k == v.n and r.lg.s or {}) do
				for name in pairs(sn.p or {}) do m[short(name)] = true end
			end
			d.n[v.n] = { t = v.t, m = m }
		end
	end
end
local function nightText(k)
	local y, m, dd, inst = k:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)|(.*)$")
	if not y then return k end
	return inst .. " " .. dd .. "." .. m .. "." .. y:sub(3)
end
LV.NightText = nightText
local isOfficer
function LV.FromGargul(e)
	-- nur Offiziere speichern (der Gildenrang ist bei einer Vergabe sicher geladen)
	if not (isOfficer and isOfficer()) then return end
	store(e, true)
	G.Changed()
end
-- von Hand aus Gargul: optional nur ein Tag (JJJJ-MM-TT) und einem Raid zugeordnet, since = ab Zeitpunkt
function LV.Import(day, inst, since)
	local hist = type(GargulDB) == "table" and GargulDB.AwardHistory
	if type(hist) ~= "table" then return 0 end
	local d = db()
	local n, all, sl, sr = 0, 0, 0, 0
	for _, e in pairs(hist) do
		local t = type(e) == "table" and tonumber(e.timestamp)
		local hit = t and (not day or date("%Y-%m-%d", t) == day) and (not since or t >= since)
		if hit then all = all + 1 end
		if hit then
			if store(e, false) then n = n + 1 end
			if e.softresID or e.SR then sl = sl + 1 end
			if e.SR then sr = sr + 1 end
			-- der Raid gilt auch fuer Vergaben, die schon da sind, aber noch keinem Raid gehoeren
			if inst and d then
				local key = tostring(e.checksum or (tostring(e.itemID) .. ":" .. tostring(e.awardedTo) .. ":" .. tostring(e.timestamp)))
				local v = d.e[key]
				if v and not v.n then
					v.n = date("%Y-%m-%d", t) .. "|" .. inst
					local ni = d.n[v.n] or { t = t, m = {} }
					d.n[v.n] = ni
					if v.to and not v.de then ni.m[v.to] = true end
				end
			end
		end
	end
	G.Changed()
	return n, all - n, sl, sr
end
-- Tage in Gargul mit Anzahl Vergaben, neueste zuerst
function LV.GargulDays()
	local hist = type(GargulDB) == "table" and GargulDB.AwardHistory
	local cnt, out = {}, {}
	for _, e in pairs(type(hist) == "table" and hist or {}) do
		local t = type(e) == "table" and tonumber(e.timestamp)
		if t then
			local day = date("%Y-%m-%d", t)
			cnt[day] = (cnt[day] or 0) + 1
		end
	end
	for day, c in pairs(cnt) do out[#out + 1] = { day = day, n = c } end
	table.sort(out, function(a, b) return a.day > b.day end)
	return out
end
-- alle Vergaben eines Spielers fuer ein Item (ohne entzaubert)
function LV.Got(player, itemID)
	local d = db()
	local out = {}
	if not d then return out end
	player = short(player)
	for _, v in pairs(d.e) do
		if v.i == itemID and v.to == player and not v.de then out[#out + 1] = v end
	end
	table.sort(out, function(a, b) return a.t < b.t end)
	return out
end

------------------------------------------------------------
-- Gargul: Vergaben mitschreiben und den Pluendermeister warnen
------------------------------------------------------------
local warned = {}
local function checkRoll()
	local GL = _G.Gargul
	local ro = GL and GL.RollOff
	local cur = ro and ro.CurrentRollOff
	if not cur or type(cur.Rolls) ~= "table" or not cur.itemID then return end
	local ok, mine = pcall(ro.startedByMe, ro)
	if not ok or not mine then return end
	local roll = cur.Rolls[#cur.Rolls]
	local who = roll and short(roll.player)
	if not who then return end
	local k = tostring(cur.uuid or cur.itemID) .. who
	if warned[k] then return end
	warned[k] = true
	local got = LV.Got(who, cur.itemID)
	if #got == 0 then return end
	local link = cur.itemLink or select(2, G.Call("GetItemInfo", cur.itemID)) or ("#" .. cur.itemID)
	local msg = L.LV_WARN:format(who, link, date("%d.%m.%Y", got[#got].t)) .. (#got > 1 and L.LV_WARN_N:format(#got) or "")
	print("|cffff8800Keine Zeit:|r " .. msg)
	if RaidNotice_AddMessage and RaidWarningFrame then
		RaidNotice_AddMessage(RaidWarningFrame, msg, { r = 1, g = 0.55, b = 0 })
	end
end
local hooked = false
local function hook()
	local GL = _G.Gargul
	if hooked or not GL or not GL.Events or not GL.Events.register then return end
	hooked = true
	local E = GL.Events
	-- Vergaben kommen nur noch von Hand rein (Aus Gargul holen, von Offizieren anfordern), sonst sammeln sich
	-- alle zufaelligen Raids an (Entscheid 15.12.2026). Geblieben ist nur die Warnung beim Wuerfeln.
	pcall(E.register, E, "KeineZeitLV_Roll", "GL.ROLLOFF_ROLL_ACCEPTED", function() pcall(checkRoll) end)
	-- wer das Item reserviert hatte, geht mit der naechsten SR Liste verloren, darum gleich merken
	for _, ev in ipairs({ "ITEM_AWARDED", "ITEM_AWARD_EDITED" }) do
		pcall(E.register, E, "KeineZeitLV_" .. ev, "GL." .. ev, function(_, e) if isOfficer() then pcall(LV.NoteSR, e) end end)
	end
end
local hev = CreateFrame("Frame")
hev:RegisterEvent("PLAYER_LOGIN")
hev:RegisterEvent("ADDON_LOADED")
hev:SetScript("OnEvent", function(_, event, name)
	if event == "PLAYER_LOGIN" or name == "Gargul" then
		C_Timer.After(5, function()
			if T.Enabled("lv") then hook() end
		end)
	end
end)

------------------------------------------------------------
-- Rechte: wie BiS Listen und Raid Check
------------------------------------------------------------
local function rankSetting()
	local d, b = db(), B()
	local g = b and b.Guild and b.Guild()
	local th = b and b.Threshold and b.Threshold() or 1
	if d and g then
		d.rank = d.rank or {}
		return d.rank[g] or th
	end
	return th
end
isOfficer = function()
	local b = B()
	if not (b and b.MyRank) then return false end
	local r = b.MyRank()
	return r ~= nil and r <= rankSetting()
end

------------------------------------------------------------
-- Seite
------------------------------------------------------------
local state = { mode = "all", filter = nil }
local page = CreateFrame("Frame")
local main = G.Panel(page)
main:SetAllPoints()
local mAll = G.MakeToggle(main, 110, 24)
mAll:SetPoint("TOPLEFT", 10, -10)
mAll:SetScript("OnClick", function() state.mode = "all" LV.draw() end)
local mPl = G.MakeToggle(main, 110, 24)
mPl:SetPoint("LEFT", mAll, "RIGHT", 4, 0)
mPl:SetScript("OnClick", function() state.mode = "players" LV.draw() end)
local impBtn = G.MakeButton(main, 130, 24)
impBtn:SetPoint("LEFT", mPl, "RIGHT", 10, 0)
impBtn:SetScript("OnClick", function(self)
	if LV.ImportMenu then LV.ImportMenu(self) end
end)
local expBtn = G.MakeButton(main, 80, 24)
expBtn:SetPoint("LEFT", impBtn, "RIGHT", 4, 0)
local searchBg, search = G.EditBox(main, 150, true)
searchBg:SetPoint("TOPRIGHT", -10, -12)
search:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	state.filter = t ~= "" and t:lower() or nil
	if LV.draw then LV.draw() end
end)
-- Filter nach Raid: unter dem Suchfeld
local rBtn = G.MakeButton(main, 200, 20)
rBtn:SetPoint("TOPRIGHT", -10, -40)
if G.FitText then G.FitText(rBtn) end
rBtn:SetScript("OnClick", function(self) if LV.RaidMenu then LV.RaidMenu(self) end end)
-- Filter nach Seltenheit: Klick schaltet weiter (alle, ab gruen, blau, lila), Rechtsklick zurueck auf alle
local qBtn = G.MakeToggle(main, 110, 20)
qBtn:SetPoint("RIGHT", rBtn, "LEFT", -6, 0)
qBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
qBtn:SetScript("OnClick", function(_, btn)
	local d = db()
	if not d then return end
	if btn == "RightButton" then
		d.minQ = nil
	else
		local q = (d.minQ or 1) + 1
		if q > 4 then d.minQ = nil else d.minQ = q end
	end
	LV.draw()
end)
G.Tip(qBtn, function() return L.LV_Q_TIP end)
local sum = main:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
sum:SetPoint("TOPLEFT", 12, -44)
sum:SetPoint("RIGHT", qBtn, "LEFT", -10, 0)
sum:SetJustifyH("LEFT")
local listArea = CreateFrame("Frame", nil, main)
listArea:SetPoint("TOPLEFT", 6, -64)
listArea:SetPoint("BOTTOMRIGHT", -6, 30)
local list = G.MakeList(listArea, 26)
local foot = main:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot:SetPoint("BOTTOMLEFT", 10, 10)
foot:SetPoint("RIGHT", -10, 0)
foot:SetJustifyH("LEFT")

local function itemName(v)
	return G.ItemName(v.i, type(v.l) == "string" and v.l:match("%[(.-)%]") or ("#" .. v.i))
end
-- Seltenheit: vom Spiel, solange das Item noch nicht geladen ist aus dem Link. nil = unbekannt
local LINKQ = { ["9d9d9d"] = 0, ffffff = 1, ["1eff00"] = 2, ["0070dd"] = 3, a335ee = 4, ff8000 = 5 }
local function quality(v)
	local q = G.Call("C_Item.GetItemQualityByID", v.i)
	if type(q) ~= "number" then q = select(3, G.Call("GetItemInfo", v.i)) end
	if type(q) ~= "number" and type(v.l) == "string" then
		q = tonumber(v.l:match("|cnIQ(%d)")) or LINKQ[(v.l:match("|c%x%x(%x%x%x%x%x%x)") or ""):lower()]
	end
	return type(q) == "number" and q or nil
end
local function classColor(c)
	local cc = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
	if cc then return cc.r, cc.g, cc.b end
	return 1, 1, 1
end
local function hit(n) return not state.filter or (n or ""):lower():find(state.filter, 1, true) ~= nil end
local function sorted()
	local d = db()
	local out = {}
	local minQ = d and d.minQ
	for key, v in pairs(d and d.e or {}) do
		local name = itemName(v)
		local okRaid = true
		-- Seltenheit: unbekannte (noch nicht geladene) Items bleiben drin
		local okQ = true
		if minQ then
			local q = quality(v)
			if q and q < minQ then okQ = false end
		end
		if state.raid then
			local nk = nightOf(v) or ""
			if state.raid:sub(1, 5) == "inst:" then okRaid = nk:match("|(.*)$") == state.raid:sub(6)
			else okRaid = nk == state.raid end
		end
		-- die Suche findet auch, was jemand reserviert und nicht bekommen hat
		local item = hit(name)
		if okRaid and okQ and (item or hit(v.to) or hit(table.concat(v.rs or {}, ";"))) then
			out[#out + 1] = { key = key, v = v, name = name, item = item }
		end
	end
	table.sort(out, function(a, b) return a.v.t > b.v.t end)
	return out
end

-- Gewinner aendern und loeschen: mit Name und Zeit festhalten
local function setWinner(key, t)
	local d = db()
	local v = d and key and d.e[key]
	if v and t and t ~= "" then
		v.to, v.de = t, nil
		if v.sl then v.sr = hasName(v.rs, t) or nil end
		v.ed = { by = short((G.RealMe or G.Me)()), t = time() }
		G.Changed()
	end
end
-- was der gleiche Vergeber am gleichen Abend dem gleichen Spieler gegeben hat und noch als bekommen zaehlt
function LV.Bunch(v)
	local d, out = db(), {}
	local function day(x) return nightOf(x) or date("%Y-%m-%d", x.t or 0) end
	if not d or not v.to or v.de then return out end
	for _, x in pairs(d.e) do
		if not x.de and x.to == v.to and x.by == v.by and day(x) == day(v) then out[#out + 1] = x end
	end
	return out
end
local function markDE(list)
	for _, x in ipairs(list) do
		x.de = true
		x.ed = { by = short((G.RealMe or G.Me)()), t = time() }
	end
	G.Changed()
end
local function rowMenu(row, key, v)
	if not (T.Share and T.Share.Menu) then return end
	local bunch = LV.Bunch(v)
	local m = {
		{ head = true, text = itemName(v) },
		{ text = v.de and L.LV_M_UNDE or L.LV_M_DE, fn = function()
			v.de = (not v.de) or nil
			v.ed = { by = short((G.RealMe or G.Me)()), t = time() }
			G.Changed()
		end },
		{ text = L.LV_M_WINNER, fn = function()
			G.Ask(L.LV_ASK_WINNER, function(t) setWinner(key, t) end, { edit = true, max = 40, default = v.to, yes = OKAY, no = CANCEL })
		end },
		{ text = L.LV_M_DEL, fn = function()
			G.Ask(L.LV_ASK_DEL, function()
				local d = db()
				if d then d.e[key] = nil G.Changed() end
			end)
		end },
	}
	if #bunch > 1 then
		table.insert(m, 3, { text = L.LV_M_DEALL:format(#bunch, v.to), fn = function()
			G.Ask(L.LV_ASK_DEALL:format(#bunch, v.to, date("%d.%m.%Y", v.t)), function() markDE(bunch) end)
		end })
	end
	T.Share.Menu(m, row)
end

-- Export: eine Zeile pro Vergabe, mit Tabs getrennt (fuer Google Sheets)
local ex = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
ex:SetSize(560, 400)
ex:SetPoint("CENTER")
ex:SetFrameStrata("DIALOG")
ex:Hide()
G.Skin(ex, "menu")
G.Popup(ex)
ex.title = ex:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ex.title:SetPoint("TOPLEFT", 12, -10)
local exClose = G.MakeClose(ex)
exClose:SetPoint("TOPRIGHT", -4, -4)
exClose:SetScript("OnClick", function() ex:Hide() end)
ex.hint = ex:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ex.hint:SetPoint("BOTTOMLEFT", 12, 10)
local exScroll = CreateFrame("ScrollFrame", nil, ex, "UIPanelScrollFrameTemplate")
exScroll:SetPoint("TOPLEFT", 12, -32)
exScroll:SetPoint("BOTTOMRIGHT", -32, 30)
local exBox = CreateFrame("EditBox", nil, exScroll)
exBox:SetMultiLine(true)
exBox:SetAutoFocus(false)
exBox:SetFontObject(ChatFontNormal)
exBox:SetWidth(500)
exBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
exScroll:SetScrollChild(exBox)
expBtn:SetScript("OnClick", function()
	local lines = { L.LV_HEAD }
	local rows = sorted()
	for i = #rows, 1, -1 do
		local v = rows[i].v
		local nk = nightOf(v)
		local row = { date("%d.%m.%Y", v.t), nk and (nk:match("|(.*)$") or "") or "", v.to or "", rows[i].name, tostring(v.i),
			v.de and L.LV_DE or (v.os and L.LV_OS or L.LV_MS), v.sr and not v.de and L.LV_SR or "", table.concat(v.rs or {}, ", ") }
		for j, x in ipairs(row) do row[j] = tostring(x):gsub(";", ",") end
		lines[#lines + 1] = table.concat(row, ";")
	end
	ex.title:SetText(L.LV_EXPORT_T)
	ex.hint:SetText(L.LV_EXPORT_HINT)
	exBox:SetText(table.concat(lines, "\n"))
	ex:Show()
	exBox:SetFocus()
	exBox:HighlightText()
end)

-- pro Spieler: n = wie oft ein Item gefallen ist, das er reserviert hatte, w = wie oft er es bekommen hat.
-- Faellt das gleiche Item am gleichen Abend mehrmals, zaehlt es einmal
function LV.SRCount(rows)
	local out, seen, proper = {}, {}, {}
	-- Schreibweise wie in der Gildenliste oder beim Gewinner, in der SR Liste tippt sie jeder selbst
	for _, r in ipairs(rows) do if r.v.to then proper[r.v.to:lower()] = r.v.to end end
	for n in pairs(G.roster or {}) do proper[n:lower()] = proper[n:lower()] or n end
	for _, r in ipairs(rows) do
		local v = r.v
		if not v.de then
			local win = v.sr and v.to
			local names = v.rs or {}
			if win and not hasName(names, win) then names = { win, unpack(names) } end
			for _, n in ipairs(names) do
				n = proper[n:lower()] or n
				local p = out[n] or { n = 0, w = 0 }
				out[n] = p
				local k = n .. "|" .. (nightOf(v) or date("%Y-%m-%d", v.t or 0)) .. "|" .. v.i
				if not seen[k] then seen[k] = {} p.n = p.n + 1 end
				if n == win and not seen[k].w then seen[k].w = true p.w = p.w + 1 end
			end
		end
	end
	return out
end

local function draw()
	if not page:IsVisible() then return end
	LV.Tidy()
	mAll:SetText(L.LV_ALL)
	mPl:SetText(L.LV_PLAYERS)
	mAll:SetActive(state.mode == "all")
	mPl:SetActive(state.mode == "players")
	impBtn:SetText(L.LV_IMPORT)
	rBtn:SetText(state.raid and (state.raid:sub(1, 5) == "inst:" and L.LV_R_INST:format(state.raid:sub(6)) or nightText(state.raid)) or L.LV_R_ALL)
	rBtn:SetActive(state.raid and true or false)
	local d0 = db()
	local mq = d0 and d0.minQ
	if mq then qBtn:SetText(L.LV_Q_FROM:format(L["LV_Q" .. mq])) else qBtn:SetText(L.LV_Q_ALL) end
	qBtn:SetActive(mq and true or false)
	expBtn:SetText(L.LV_EXPORT)
	if search.SetPlaceholder then pcall(search.SetPlaceholder, search, L.LV_SEARCH) end
	local d = db()
	local rows = sorted()
	local players, nights = {}, 0
	for k in pairs(d and d.n or {}) do
		if not state.raid or k == state.raid or (state.raid:sub(1, 5) == "inst:" and k:match("|(.*)$") == state.raid:sub(6)) then nights = nights + 1 end
	end
	for _, r in ipairs(rows) do if r.v.to and (r.item or hit(r.v.to)) then players[r.v.to] = players[r.v.to] or { ms = 0, os = 0, c = r.v.c } end end
	local np = 0
	for _ in pairs(players) do np = np + 1 end
	sum:SetText(L.LV_SUM:format(#rows, np, nights))
	foot:SetText(_G.Gargul and L.LV_TIP_ROW or L.LV_NOGARGUL)
	if state.mode == "players" then
		for _, r in ipairs(rows) do
			local p = players[r.v.to]
			if p and not r.v.de then
				if r.v.os then p.os = p.os + 1 else p.ms = p.ms + 1 end
			end
		end
		-- SR: auch wer reserviert hatte und leer ausging
		local sr = LV.SRCount(rows)
		for n in pairs(sr) do
			if not players[n] and hit(n) then players[n] = { ms = 0, os = 0, c = G.ClassOf and G.ClassOf(n) } end
		end
		local names = {}
		for n in pairs(players) do names[#names + 1] = n end
		table.sort(names, function(a, b)
			local x, y = players[a], players[b]
			if x.ms ~= y.ms then return x.ms > y.ms end
			return a < b
		end)
		list:Set(#names, function(r, i)
			local n, p = names[i], players[names[i]]
			local cnt = 0
			for k, ni in pairs(d.n) do
				local inR = not state.raid or k == state.raid or (state.raid:sub(1, 5) == "inst:" and k:match("|(.*)$") == state.raid:sub(6))
				if inR and ni.m and ni.m[n] then cnt = cnt + 1 end
			end
			r.hasIcon = false
			r.text:SetText(n)
			r.text:SetTextColor(classColor(p.c))
			r.right:SetText((sr[n] and ("|cffff9a3c" .. L.LV_P_SR:format(sr[n].w, sr[n].n) .. "|r, ") or "") .. L.LV_P_ROW:format(p.ms, p.os, cnt))
			r:SetScript("OnClick", function()
				state.mode = "all"
				search:SetText(n)
			end)
		end, L.LV_NONE)
		return
	end
	list:Set(#rows, function(r, i)
		local e, v = rows[i], rows[i].v
		r.hasIcon = true
		r.icon:SetTexture(G.Call("C_Item.GetItemIconByID", v.i) or 134400)
		r.text:SetText(rows[i].name)
		local qc = T.UI.QUALITY[quality(v) or 1]
		if qc then r.text:SetTextColor(qc[1], qc[2], qc[3]) else r.text:SetTextColor(1, 1, 1) end
		local kind = v.de and ("|cff808080" .. L.LV_DE .. "|r") or (v.os and ("|cffffd100" .. L.LV_OS .. "|r") or ("|cff40ff40" .. L.LV_MS .. "|r"))
		if v.sr and not v.de then kind = kind .. " |cffff9a3c" .. L.LV_SR .. "|r" end
		local cr, cg, cb = classColor(v.c)
		local who = (v.de and not v.to) and "" or (v.to or "?")
		r.right:SetText(("|cff%02x%02x%02x%s|r   %s   |cff808080%s|r"):format(cr * 255, cg * 255, cb * 255, who, kind, date("%d.%m.%Y", v.t)))
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r:SetScript("OnClick", function(self, btn)
			if btn == "RightButton" then rowMenu(self, e.key, v) end
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			pcall(GameTooltip.SetItemByID, GameTooltip, v.i)
			if v.rs and #v.rs > 0 then GameTooltip:AddLine(L.LV_SR_BY:format(table.concat(v.rs, ", ")), 1, 0.6, 0.24, true)
			elseif v.sr then GameTooltip:AddLine(L.LV_SR_YES, 1, 0.6, 0.24)
			elseif v.rs then GameTooltip:AddLine(L.LV_SR_NONE, 0.6, 0.6, 0.6) end
			if v.by then GameTooltip:AddLine("Gargul: " .. v.by, 0.6, 0.6, 0.6) end
			if v.ed then GameTooltip:AddLine(L.LV_EDITED:format(v.ed.by or "?"), 1, 0.6, 0.2) end
			GameTooltip:AddLine(L.LV_TIP_ROW, 0.5, 0.8, 1)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end, L.LV_NONE)
end

------------------------------------------------------------
-- Raid Filter, Holen Menue und Abgleich unter Offizieren (Praefix KeineZeitLV)
-- Q: Anfrage im Offizierskanal (Tag und Raid, leer = alle der letzten 14 Tage)
-- E: Vergaben per Fluestern (mehrere pro Nachricht), N: Teilnehmer eines Raid Abends
-- S: wer das Item reserviert hatte (Kennung~Name,Name;...), eigene Nachricht, weil aeltere Versionen bei E genau zehn Felder wollen
------------------------------------------------------------
do
local X = { got = {}, lastQ = 0 }
local lcomm
-- Raid Abende und Instanzen, neueste zuerst
function X.nights()
	local d = db()
	local keys = {}
	for k in pairs(d and d.n or {}) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return a > b end)
	return keys
end
-- all: dazu Raids aus dem Raid Check Verlauf und Onyxia, damit man auch holen kann, was hier noch nie drin war
function X.insts(all)
	local seen, out = {}, {}
	local function add(inst)
		if type(inst) == "string" and inst ~= "" and inst ~= "?" and not seen[inst] then seen[inst] = true out[#out + 1] = inst end
	end
	for _, k in ipairs(X.nights()) do add(k:match("|(.*)$")) end
	if all then
		local rc = KeineZeitGuildToolsDB and KeineZeitGuildToolsDB.rcheck
		local keys = {}
		for k in pairs(type(rc) == "table" and type(rc.rlog) == "table" and rc.rlog or {}) do keys[#keys + 1] = k end
		table.sort(keys, function(a, b) return a > b end)
		for _, k in ipairs(keys) do add(k:match("@(.+)$")) end
		add(G.Call("GetRealZoneText", 249))
	end
	return out
end
function LV.RaidMenu(anchor)
	local m = { { head = true, text = L.LV_R_PICK }, { text = L.LV_R_ALL, active = not state.raid, fn = function() state.raid = nil LV.draw() end } }
	for _, inst in ipairs(X.insts()) do
		local key = "inst:" .. inst
		m[#m + 1] = { text = L.LV_R_INST:format(inst), active = state.raid == key, fn = function() state.raid = key LV.draw() end }
	end
	for i, k in ipairs(X.nights()) do
		if i > 14 then break end
		m[#m + 1] = { text = nightText(k), active = state.raid == k, fn = function() state.raid = k LV.draw() end }
	end
	T.Share.Menu(m, anchor)
end
local function senderOff(sender)
	local b = B()
	local r = b and b.RankOf and b.RankOf(sender)
	return r ~= nil and r <= rankSetting()
end
-- Anfrage: erst Raid, dann Tag
function LV.ImportMenu(anchor)
	T.Share.Menu({
		{ text = L.LV_I_GARGUL, fn = function()
			if not _G.Gargul and type(GargulDB) ~= "table" then print("|cffffd100Keine Zeit:|r " .. L.LV_NOGARGUL) return end
			local m = { { head = true, text = L.LV_I_DAY } }
			for i, x in ipairs(LV.GargulDays()) do
				if i > 14 then break end
				local y, mo, dd = x.day:match("^(%d+)%-(%d+)%-(%d+)$")
				m[#m + 1] = { text = L.LV_I_GDAY:format(dd .. "." .. mo .. "." .. y:sub(3), x.n), fn = function() X.pickRaid(anchor, x.day) end }
			end
			if #m == 1 then m[#m + 1] = { text = L.LV_I_EMPTY } end
			T.Share.Menu(m, anchor)
		end },
		{ text = L.LV_I_ASK, fn = function()
			local m = { { head = true, text = L.LV_I_RAID }, { text = L.LV_R_ALL, fn = function() X.pickDay(anchor, "") end } }
			for _, inst in ipairs(X.insts(true)) do m[#m + 1] = { text = inst, fn = function() X.pickDay(anchor, inst) end } end
			T.Share.Menu(m, anchor)
		end },
	}, anchor)
end
-- nach dem Tag aus Gargul: zu welchem Raid gehoert er (oder ohne Raid)
function X.pickRaid(anchor, day)
	local function go(inst)
		local n, had, sl, sr = LV.Import(day, inst)
		had = had or 0
		print("|cffffd100Keine Zeit:|r " .. L.LV_IMPORTED:format(n, had) .. ((sl or 0) > 0 and L.LV_I_SR:format(sr, n + had) or L.LV_I_NOSR))
		LV.draw()
	end
	local m = { { head = true, text = L.LV_I_RAID } }
	local cur = X.zoneNow()
	if cur then m[#m + 1] = { text = cur, fn = function() go(cur) end } end
	for _, inst in ipairs(X.insts(true)) do
		if inst ~= cur then m[#m + 1] = { text = inst, fn = function() go(inst) end } end
	end
	m[#m + 1] = { text = L.LV_I_NORAID, fn = function() go(nil) end }
	T.Share.Menu(m, anchor)
end
function X.zoneNow()
	local name, typ = G.Call("GetInstanceInfo")
	if typ == "raid" and type(name) == "string" and name ~= "" then return name end
	return nil
end
function X.pickDay(anchor, inst)
	local m = { { head = true, text = L.LV_I_DAY }, { text = L.LV_I_DAYS, fn = function() X.ask("", inst) end } }
	local now = time()
	for i = 0, 13 do
		local day = date("%Y-%m-%d", now - i * 86400)
		m[#m + 1] = { text = date("%d.%m.%y", now - i * 86400), fn = function() X.ask(day, inst) end }
	end
	T.Share.Menu(m, anchor)
end
function X.ask(day, inst)
	if not lcomm or not (G.CanOfficer and G.CanOfficer()) then
		print("|cffffd100Keine Zeit:|r " .. L.LV_I_NOOFF)
		return
	end
	if GetTime() - X.lastQ < 30 then return end
	X.lastQ = GetTime()
	X.any = false
	X.want = { day = day, inst = inst }
	X.acks, X.printed = {}, {}
	-- Offizierskanal und zusaetzlich direkt an jeden Offizier, der online ist (falls der Kanal fuer Addons nicht durchgeht)
	lcomm.Send("Q", day .. "~" .. inst, "OFFICER", false)
	local b, offs = B(), {}
	if b and b.OfficersOnline then offs = b.OfficersOnline() end
	for _, n in ipairs(offs) do lcomm.Send("Q", day .. "~" .. inst, "WHISPER", false, n) end
	print("|cffffd100Keine Zeit:|r " .. L.LV_I_ON:format(#offs))
	C_Timer.After(90, function() X.report(offs) end)
	print("|cffffd100Keine Zeit:|r " .. L.LV_I_SENT:format(inst ~= "" and inst or L.LV_R_ALL, day ~= "" and day or L.LV_I_DAYS))
end
local function clean(s) return (tostring(s or ""):gsub("[~;|]", "")) end
function X.enc(key, v)
	local n = nightOf(v)
	return table.concat({ clean(key), v.i, G.to36(v.t or 0), clean(v.to), clean(v.by), (v.os and "o" or "") .. (v.de and "d" or "") .. (v.sl and "l" or "") .. (v.sr and "s" or ""),
		clean(v.c), n and n:gsub("|", "@") or "", v.ed and clean(v.ed.by) or "", v.ed and G.to36(v.ed.t or 0) or "" }, "~")
end
function X.dec(p)
	-- Klasse kommt aus Gargul je nach Version gross oder klein geschrieben, darum hier offen
	local key, i, t, to, by, fl, c, n, eb, et = p:match("^([^~]+)~(%d+)~(%w+)~([^~]*)~([^~]*)~([^~]*)~([^~]*)~([^~]*)~([^~]*)~(%w*)$")
	if not key or #key > 120 or #to > 40 or #by > 40 or #c > 20 then return nil end
	t = G.from36(t)
	if not t or t > time() + 86400 then return nil end
	if to:lower() == "de" then to, fl = "", fl .. "d" end
	local v = { i = tonumber(i), t = t, os = fl:find("o") and true or nil, de = fl:find("d") and true or nil,
		sl = fl:find("l") and true or nil, sr = fl:find("s") and true or nil }
	if to ~= "" then v.to = to end
	if by ~= "" then v.by = by end
	if c ~= "" then v.c = c:upper() end
	if n ~= "" then
		n = n:gsub("@", "|")
		if n:match("^%d%d%d%d%-%d%d%-%d%d|") then v.n = n end
	end
	if eb ~= "" then v.ed = { by = eb, t = G.from36(et) or 0 } end
	return key, v
end
-- eine fremde Vergabe einbauen: fehlt sie, kommt sie dazu, von Hand geaendert gilt die neuere Aenderung
function X.merge(key, v)
	local d = db()
	if not d or not v.i then return false end
	local old = d.e[key]
	if not old then
		v.g = G.CurGuild()
		d.e[key] = v
		return true
	end
	if v.ed and (not old.ed or (v.ed.t or 0) > (old.ed.t or 0)) then
		v.l, v.g, v.rs = old.l, old.g, old.rs
		if old.sl and not v.sl then
			v.sl = true
			-- Namen nicht bekannt: SR gilt nur noch, wenn der Gewinner gleich geblieben ist
			if v.rs then v.sr = hasName(v.rs, v.to) or nil else v.sr = v.to == old.to and old.sr or nil end
		end
		d.e[key] = v
		return true
	end
	if not old.n and v.n then old.n = v.n end
	-- hier den Gewinner von Hand geaendert: ob er es reserviert hatte, sagen erst die Namen (S)
	if v.sl and not old.sl then
		old.sl = true
		if old.to == v.to and not old.de then old.sr = v.sr else old.sr = hasName(old.rs, old.to) or nil end
	end
	return false
end
-- Rueckmeldung pro Offizier: was er geschickt hat oder warum nicht, ohne Antwort mit seiner Version
local function ver(n) return (G.PeerVersion and G.PeerVersion(n)) or (G.peerVer and G.peerVer[n]) or L.LV_A_UNK end
-- eine Rueckmeldung ausgeben (gleich wenn sie kommt, nicht erst am Schluss)
function X.reportOne(n, a)
	local P = "|cffffd100Keine Zeit:|r "
	X.printed = X.printed or {}
	if X.printed[n] then return end
	X.printed[n] = true
	local v = a.v ~= "" and a.v or ver(n)
	if v == "?" then v = L.LV_A_UNK end
	if a.r == "r" then print(P .. L.LV_A_RANK:format(n, v))
	elseif a.r == "o" then print(P .. L.LV_A_NOOFF:format(n, v))
	elseif a.n > 0 then print(P .. L.LV_A_OK:format(n, v, a.n))
	elseif a.r == "g" then print(P .. L.LV_A_NOGG:format(n, v))
	else print(P .. L.LV_A_NONE:format(n, v)) end
end
-- Schluss nach 90 Sekunden: wer nicht geantwortet hat (bei vollem Kanal kann die Antwort laenger brauchen)
function X.report(offs)
	local P = "|cffffd100Keine Zeit:|r "
	local seen, any = {}, false
	for n, a in pairs(X.acks or {}) do
		seen[n], any = true, true
		X.reportOne(n, a)
	end
	for _, full in ipairs(offs or {}) do
		local n = G.Short(full)
		if not seen[n] then
			any = true
			local v = ver(n)
			local old = v ~= L.LV_A_UNK and (v == "?" or G.NewerVersion("1.6.2", v))
			print(P .. L.LV_A_SILENT:format(n, v == "?" and L.LV_A_UNK or v) .. (old and L.LV_A_OLD or (v == L.LV_A_UNK and L.LV_A_MAYOLD) or ""))
		end
	end
	if not any then print(P .. L.LV_A_NOBODY) end
end
local function ack(to, n, reason)
	if not lcomm then return end
	local full = to
	for i = 1, (G.Call("GetNumGuildMembers") or 0) do
		local name = G.Call("GetGuildRosterInfo", i)
		if type(name) == "string" and G.Short(name) == G.Short(to) then full = name break end
	end
	lcomm.Send("A", (G.VERSION or "") .. "~" .. (n or 0) .. "~" .. (reason or ""), "WHISPER", false, full)
end
function X.answer(day, inst, to)
	local d = db()
	if not d or not lcomm then return end
	local cut = time() - 14 * 86400
	-- zuerst selbst aus Gargul nachladen, damit auch nicht importierte Vergaben mitgehen
	if type(GargulDB) == "table" then
		if day ~= "" then pcall(LV.Import, day) else pcall(LV.Import, nil, nil, cut) end
	end
	local n = G.Call("GetNumGuildMembers") or 0
	for i = 1, n do
		local name = G.Call("GetGuildRosterInfo", i)
		if type(name) == "string" and G.Short(name) == to then to = name break end
	end
	local batch, nights, sent, srs = {}, {}, 0, {}
	local function flush()
		if #batch > 0 then lcomm.Send("E", table.concat(batch, ";"), "WHISPER", false, to) end
		batch = {}
	end
	for key, v in pairs(d.e) do
		local nk = nightOf(v)
		local okDay = (day == "" and (v.t or 0) >= cut) or (day ~= "" and date("%Y-%m-%d", v.t or 0) == day)
		if okDay then
			batch[#batch + 1] = X.enc(key, v)
			sent = sent + 1
			if v.rs then
				local l = {}
				for i, n in ipairs(v.rs) do l[i] = (clean(n):gsub(",", "")) end
				srs[#srs + 1] = clean(key) .. "~" .. table.concat(l, ",")
			end
			if nk then nights[nk] = true end
			if #batch >= 6 then flush() end
		end
	end
	flush()
	for i = 1, #srs, 6 do lcomm.Send("S", table.concat(srs, ";", i, math.min(i + 5, #srs)), "WHISPER", false, to) end
	for nk in pairs(nights) do
		local ni = d.n[nk]
		if ni and ni.m then
			local names = {}
			for n in pairs(ni.m) do names[#names + 1] = clean(n) end
			lcomm.Send("N", nk:gsub("|", "@") .. "~" .. G.to36(ni.t or 0) .. "~" .. table.concat(names, ","), "WHISPER", false, to)
		end
	end
	print("|cffffd100Keine Zeit:|r " .. L.LV_I_ANS:format(G.Short(to), sent))
	ack(to, sent, type(GargulDB) == "table" and "" or "g")
end
-- Raid Abend aus einer Antwort auf die eigene Sprache bringen: angefragter Raid, sonst der eigene Abend am selben Tag
function X.mapNight(nk, t)
	local d = db()
	local day = nk and nk:match("^(%d%d%d%d%-%d%d%-%d%d)|") or (t and date("%Y-%m-%d", t))
	if not day or not d then return nk end
	if nk and d.n[nk] then return nk end
	local w = X.want
	if w and w.inst ~= "" and (w.day == "" and nk == nil or w.day == day) then return day .. "|" .. w.inst end
	for k in pairs(d.n) do
		if k:sub(1, 10) == day then return k end
	end
	return nk
end
local function onMsg(kind, payload, sender, chan)
	local me = G.RealMe and G.RealMe() or (G.Me and G.Me())
	if sender == me then return end
	if kind == "Q" and (chan == "OFFICER" or chan == "WHISPER") then
		local day, inst = payload:match("^([%d%-]*)~(.*)$")
		if not day or (day ~= "" and not day:match("^%d%d%d%d%-%d%d%-%d%d$")) or #inst > 60 then return end
		-- kommt ueber beide Wege: nur einmal beantworten
		X.qSeen = X.qSeen or {}
		local qk = sender .. "~" .. payload
		if X.qSeen[qk] and GetTime() - X.qSeen[qk] < 60 then return end
		X.qSeen[qk] = GetTime()
		if not isOfficer() then ack(sender, 0, "o") return end
		if not senderOff(sender) then
			print("|cffffd100Keine Zeit:|r " .. L.LV_I_DENY:format(sender))
			ack(sender, 0, "r")
			return
		end
		C_Timer.After(2 + math.random() * 10, function() X.answer(day, inst, sender) end)
		return
	end
	if not isOfficer() or not senderOff(sender) then return end
	if kind == "A" and chan == "WHISPER" then
		local v, n, r = payload:match("^([%d%.]*)~(%d+)~(%a?)$")
		if v and X.acks then
			local a = { v = v, n = tonumber(n) or 0, r = r }
			X.acks[G.Short(sender)] = a
			X.reportOne(G.Short(sender), a)
		end
		if v and v ~= "" and G.SeenVersion then G.SeenVersion(v, sender) end
	elseif kind == "E" and chan == "WHISPER" then
		local n, all, bad = 0, 0, 0
		for piece in payload:gmatch("[^;]+") do
			local key, v = X.dec(piece)
			if not key then bad = bad + 1 end
			if key then
				all = all + 1
				v.n = X.mapNight(v.n, v.t)
				if X.merge(key, v) then n = n + 1 end
			end
		end
		if bad > 0 then
			X.bad = (X.bad or 0) + bad
			if not X.badT then
				X.badT = true
				C_Timer.After(5, function()
					print("|cffffd100Keine Zeit:|r " .. L.LV_I_BAD:format(sender, X.bad or 0))
					X.bad, X.badT = nil, nil
				end)
			end
		end
		if all > 0 then
			X.any = true
			-- aeltere Versionen schicken keine Rueckmeldung: dann gilt das als Antwort
			if X.acks and not X.acks[G.Short(sender)] then X.acks[G.Short(sender)] = { v = "", n = 0, r = "", old = true } end
			if X.acks then local a = X.acks[G.Short(sender)] if a.old then a.n = a.n + all end end
			local g = X.got[sender]
			if not g then
				g = { 0, 0 }
				X.got[sender] = g
				-- eine Meldung am Schluss: erst wenn 10 Sekunden nichts mehr kam
				local function fin()
					if GetTime() - g[3] < 10 then C_Timer.After(5, fin) return end
					X.got[sender] = nil
					print("|cffffd100Keine Zeit:|r " .. L.LV_I_GOT:format(sender, g[1], g[2]))
				end
				C_Timer.After(10, fin)
			end
			g[1], g[2], g[3] = g[1] + all, g[2] + n, GetTime()
			if n > 0 then G.Changed() end
		end
	elseif kind == "S" and chan == "WHISPER" then
		local d, any = db(), false
		for key, list in payload:gmatch("([^~;]+)~([^~;]*)") do
			local v = d and d.e[key]
			if v and not v.rs then
				local l = {}
				for n in list:gmatch("[^,]+") do
					n = G.CleanText(n, 40)
					if n ~= "" and #l < 40 then l[#l + 1] = n end
				end
				v.rs, any = l, true
				if v.sl and v.ed and not v.de then v.sr = hasName(l, v.to) or v.sr end
			end
		end
		if any then G.Changed() end
	elseif kind == "N" and chan == "WHISPER" then
		local nk, t, list = payload:match("^(%d%d%d%d%-%d%d%-%d%d@[^~]*)~(%w+)~(.*)$")
		local d = db()
		if not nk or not d then return end
		nk = X.mapNight((nk:gsub("@", "|")))
		local ni = d.n[nk]
		if not ni then
			ni = { t = G.from36(t) or time(), m = {} }
			d.n[nk] = ni
		end
		for n in list:gmatch("[^,]+") do if #n <= 40 then ni.m[n] = true end end
		G.Changed()
	end
end
local cev = CreateFrame("Frame")
cev:RegisterEvent("PLAYER_LOGIN")
cev:SetScript("OnEvent", function()
	if G.NewComm then lcomm = G.NewComm("KeineZeitLV", onMsg, { whisper = true, officer = true }) end
	-- auch ohne das Fenster zu oeffnen, damit der Sync die Raids kennt
	C_Timer.After(20, LV.Tidy)
end)
LV.X = X
end
LV.draw = draw
page:SetScript("OnShow", draw)
T.AddPage("lv", page, draw)
G.OnChange(function() if page:IsVisible() then draw() end end)
G.OnItemNames(function() if page:IsVisible() then draw() end end)

T.Register({
	key = "lv",
	order = 8,
	icon = "Interface\\Icons\\INV_Misc_Bag_10_Blue",
	name = function() return L.LV_NAME end,
	desc = function() return L.LV_DESC end,
	enable = function(on) if on then hook() end end,
	officer = true,
	visible = function() return isOfficer() end,
	rank = {
		get = function() return rankSetting() end,
		set = function(n)
			local d, b = db(), B()
			local g = b and b.Guild and b.Guild()
			if not d or not g then return end
			d.rank = d.rank or {}
			local mine = b.MyRank and b.MyRank() or 0
			d.rank[g] = math.max(mine, math.min(n, b.MaxRank and b.MaxRank() or n))
			G.Changed()
		end,
		canEdit = function() local b = B() return b and b.IsOfficer and b.IsOfficer() or false end,
		label = function()
			local b = B()
			return (L.KT_RANK_SEE or "%s"):format(b and b.RankName and b.RankName(rankSetting()) or "?")
		end,
	},
})
