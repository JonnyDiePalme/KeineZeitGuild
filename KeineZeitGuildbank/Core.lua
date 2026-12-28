-- Keine Zeit Guildbank: Bestand der Gildenbank lesen, speichern und mit der Gilde teilen (mobile Gildenbank)
-- Nachrichten: H = Hallo mit Zeitstempel, B = Bestand
local ADDON = ...
local G = KeineZeitGuild

local GB = {}
G.Bank = GB
local L = G.L
G.CHAT_BANK = "|cffc41e3aKeine Zeit Gildenbank:|r "

local PREFIX = "KeineZeitGB"
local HELLO_EVERY = 1200     -- alle 20 Minuten Hallo
local SLOTS = 98             -- Plaetze pro Fach
local INTERACTION_BANK = 10  -- Forever meldet das Oeffnen der Gildenbank so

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
local function str(v) return type(v) == "string" and not G.Secret(v) and v ~= "" end
local function num(v) return type(v) == "number" and not G.Secret(v) end
-- Zeichen, die das Format brauchen, aus Texten entfernen
local function clean(s) return (tostring(s or ""):gsub("[%^~;,|]", " ")) end
local function same(a, b) return a and b and G.Short(a) == G.Short(b) end
GB.to36, GB.from36, GB.clean, GB.Same = to36, from36, clean, same

function GB.DB() return KeineZeitGuildbankDB end
-- ab 1.5.0 der Schluessel mit Realm und Fraktion. Im Gildenkanal geht weiter nur der Name (wire)
function GB.Guild()
	return G.CurGuild and G.CurGuild() or nil
end
local function wire(g) return clean(G.GuildNameOf and G.GuildNameOf(g) or g) end
GB.Wire = wire
G.OnGuildKey(function(name, key)
	local db = KeineZeitGuildbankDB
	if not db then return false end
	local function newer(field)
		return function(a, b) return (b[field] or 0) > (a[field] or 0) and b or a end
	end
	local function both(a, b)
		for k, v in pairs(b) do if a[k] == nil then a[k] = v end end
		return a
	end
	G.MoveKey(db.banks, name, key, newer("updated"))
	if db.banks and db.banks[key] then db.banks[key].guild = key end
	G.MoveKey(db.offTabs, name, key, newer("ts"))
	G.MoveKey(db.logs, name, key, function(a, b)
		for tab, tl in pairs(b) do a[tab] = a[tab] and GB.JoinLogs(a[tab], tl) or tl end
		return a
	end)
	G.MoveKey(db.marks, name, key, both)
	G.MoveKey(db.worthDays, name, key, both)
	return true
end)
-- pro Gilde ein eigener Bestand. Angezeigt wird die Gilde, die oben im Fenster gewaehlt ist
function GB.BankOf(g)
	local db = KeineZeitGuildbankDB
	local b = db and db.banks and g and db.banks[g]
	if type(b) ~= "table" or not b.updated then return nil end
	return b
end
function GB.SetBank(g, b)
	local db = KeineZeitGuildbankDB
	if not db or not g then return end
	db.banks = db.banks or {}
	db.banks[g] = b
end
function GB.Bank() return GB.BankOf(G.ViewGuild and G.ViewGuild() or GB.Guild()) end
if G.AddGuildSource then
	G.AddGuildSource(function()
		local out = {}
		for g in pairs(KeineZeitGuildbankDB and KeineZeitGuildbankDB.banks or {}) do out[#out + 1] = g end
		return out
	end)
end

------------------------------------------------------------
-- Items
------------------------------------------------------------
function GB.ItemInfo(id)
	local name, link, quality, _, _, _, _, _, _, icon = G.Call("C_Item.GetItemInfo", id)
	if type(name) ~= "string" then
		name = G.Call("C_Item.GetItemNameByID", id)
		G.Call("C_Item.RequestLoadItemDataByID", id)
	end
	if not icon then icon = G.Call("C_Item.GetItemIconByID", id) end
	local _, _, _, _, _, classID, subID = G.Call("C_Item.GetItemInfoInstant", id)
	if classID == nil then _, _, _, _, _, classID, subID = G.Call("GetItemInfoInstant", id) end
	if quality == nil then quality = G.Call("C_Item.GetItemQualityByID", id) end
	if type(name) ~= "string" and G.ItemName then name = G.ItemName(id) end
	return type(name) == "string" and name or ("Item " .. tostring(id)), link, quality, icon, classID, subID
end
function GB.Money(copper)
	copper = math.floor(tonumber(copper) or 0)
	if copper >= 10000 then copper = copper - copper % 100 end
	local s = G.Call("C_CurrencyInfo.GetCoinTextureString", copper) or G.Call("GetCoinTextureString", copper)
	if type(s) == "string" then return s end
	return math.floor(copper / 10000) .. "g " .. math.floor(copper % 10000 / 100) .. "s"
end
function GB.InBank(id)
	local b, n = GB.Bank(), 0
	for _, tab in pairs(b and b.tabs or {}) do n = n + (tab.items and tab.items[id] or 0) end
	return n
end


-- Senden laeuft ueber den gemeinsamen Teil im Grundfenster, auch ueber den Offizierskanal
local receive
local comm = G.NewComm(PREFIX, function(kind, payload, sender, chan) receive(kind, sender, payload, chan) end, { officer = true })
local SMALL = { H = true, A = true, T = true }
local function send(kind, payload, chan, stale, key) comm.Send(kind, payload, chan, SMALL[kind], nil, stale, key) end

------------------------------------------------------------
-- Offiziersfaecher: ein Offizier markiert sie, ihr Inhalt und Verlauf gehen nur ueber den Offizierskanal.
-- Alles andere (auch Gold und Verlauf der normalen Faecher) sehen alle
------------------------------------------------------------
local function offSet(g)
	local db = KeineZeitGuildbankDB
	-- in der Einfuehrung nichts anlegen, die Gilde ist erfunden
	if not db or not g or G.demoWorld then return { t = {}, ts = 0 } end
	db.offTabs = db.offTabs or {}
	db.offTabs[g] = db.offTabs[g] or { t = {}, ts = 0 }
	return db.offTabs[g]
end
function GB.IsOffTab(g, t)
	t = tonumber(t)
	return t ~= nil and offSet(g).t[t] == true
end
function GB.ToggleOffTab(t)
	local g = GB.Guild()
	if not g or not G.CanOfficer() then return end
	local o = offSet(g)
	o.t[t] = (not o.t[t]) or nil
	o.ts, o.by = G.Now(), (G.RealMe or G.Me)()
	local list = {}
	for n in pairs(o.t) do list[#list + 1] = n end
	local tmsg = table.concat({ wire(g), to36(o.ts), clean(o.by), table.concat(list, ",") }, "^")
	send("T", tmsg, "OFFICER")
	send("T", tmsg, "GUILD")
	-- gleich neu verteilen: das Fach verschwindet bei allen anderen, sobald der neue Stand ankommt
	local b = GB.BankOf(g)
	if b and b.guild == g and not b.test then
		b.updated = G.Now()
		GB.SendBank()
	end
	G.Changed()
end

------------------------------------------------------------
-- Bestand als Text und zurueck
------------------------------------------------------------
GB.Send = send
-- weitere Teile (Verlauf) haengen sich hier ein: Nachrichtenart, Zusatz im Hallo, Antwort auf Hallo
GB.Handlers, GB.HelloParts, GB.OnHello = {}, {}, {}
-- which: "pub" = alle ausser Offiziersfaecher, "off" = nur Offiziersfaecher
local function encodeBank(b, which)
	local tabs = {}
	for t, tab in pairs(b.tabs or {}) do
		local off = GB.IsOffTab(b.guild, t)
		if (which == "off") ~= off then tab = nil end
		if tab then
		local items = {}
			for id, c in pairs(tab.items or {}) do items[#items + 1] = to36(id) .. "." .. to36(c) end
			-- zufaellige Verzauberungen ("des Baeren"): Item, Variante, Anzahl. Negative Varianten mit n davor
			local vars = {}
			for id, vs in pairs(tab.var or {}) do
				for sfx, c in pairs(vs) do
					vars[#vars + 1] = to36(id) .. "." .. (sfx < 0 and ("n" .. to36(-sfx)) or to36(sfx)) .. "." .. to36(c)
				end
			end
		tabs[#tabs + 1] = ("%d~%s~%s~%s~%s"):format(t, clean(tab.name), to36(tab.icon), table.concat(items, ","), table.concat(vars, ","))
		end
	end
	return table.concat({ wire(b.guild), to36(b.updated), clean(b.by), to36(b.money), table.concat(tabs, ";") }, "^")
end
local function decodeBank(text)
	local f = split(text, "^")
	if #f < 5 or f[1] == "" then return nil end
	local b = { guild = f[1], updated = from36(f[2]), by = G.CleanText(f[3], 48), money = from36(f[4]), tabs = {} }
	if f[5] ~= "" then
		for _, part in ipairs(split(f[5], ";")) do
			local p = split(part, "~")
			local t = tonumber(p[1])
			if t and t >= 1 and t <= 12 then
				local items = {}
				for _, e in ipairs(split(p[4] or "", ",")) do
					local id, c = e:match("^(%w+)%.(%w+)$")
					if id then items[from36(id)] = from36(c) end
				end
				local var
				for _, e in ipairs(split(p[5] or "", ",")) do
					local id, neg, sfx, c = e:match("^(%w+)%.(n?)(%w+)%.(%w+)$")
					if id then
						var = var or {}
						id, sfx = from36(id), from36(sfx) * (neg == "n" and -1 or 1)
						var[id] = var[id] or {}
						var[id][sfx] = from36(c)
					end
				end
				b.tabs[t] = { name = G.CleanText(p[2], 40), icon = from36(p[3]), items = items, var = var }
			end
		end
	end
	if b.updated == 0 or b.updated > G.Now() + 300 then return nil end
	return b
end


------------------------------------------------------------
-- Hallo und Abgleich
------------------------------------------------------------
-- zuletzt an alle gegangener Stand (von mir oder jemand anderem) und wann
local lastB = { u = 0, at = -1000 }
-- steckt noch ein aelterer Bestand in der Schlange (zum Beispiel waehrend eines Raids), nimmt der neue seinen Platz ein
function GB.SendBank()
	local g = GB.Guild()
	local b = GB.BankOf(g)
	if not b or b.guild ~= g or b.test then return end
	lastB.u, lastB.at = b.updated or 0, GetTime()
	send("B", encodeBank(b, "pub"), nil, nil, "bank")
	local anyOff = false
	for t in pairs(b.tabs or {}) do if GB.IsOffTab(g, t) then anyOff = true end end
	if anyOff and G.CanOfficer() then send("O", encodeBank(b, "off"), "OFFICER", nil, "bankoff") end
end
function GB.Hello()
	local g = GB.Guild()
	if not g then return end
	local b = GB.BankOf(g)
	local bankTs = (b and b.guild == g and not b.test) and b.updated or 0
	-- die zwei Nullen halten das Format der Ticket Version frei, danach kommen die Zusaetze (Verlauf)
	-- Offiziere geben ihre Liste der Offiziersfaecher weiter, falls ein anderer Offizier sie verpasst hat
	local o = offSet(g)
	if (o.ts or 0) > 0 and G.CanOfficer() then
		local list = {}
		for n in pairs(o.t) do list[#list + 1] = n end
		local tmsg = table.concat({ wire(g), to36(o.ts), clean(o.by), table.concat(list, ",") }, "^")
		send("T", tmsg, "OFFICER")
		send("T", tmsg, "GUILD")
	end
	-- an dritter Stelle "s": Frage vom Knopf Sync, dann antwortet einer kurz mit A
	local f = { wire(g), to36(bankTs), GB.syncAsk and "s" or "0", "0" }
	GB.syncAsk = nil
	for _, fn in ipairs(GB.HelloParts) do f[#f + 1] = fn() or "" end
	send("H", table.concat(f, "^"))
end

local heard = 0
local lastHelloBack = 0
local answered = true
local function helloBack()
	if GetTime() - lastHelloBack < 30 then return end
	lastHelloBack = GetTime()
	GB.Hello()
end
local function later(fn) C_Timer.After(1 + math.random() * 5, fn) end
GB.Later, GB.HelloBack = later, function() helloBack() end

function receive(kind, sender, payload, chan)
	local g = GB.Guild()
	if not g then return end
	if kind == "A" then
		GB.ackSeen = GetTime()
		GB.gotAck = true
		return
	end
	if kind == "B" or kind == "M" or kind == "O" then GB.gotData = true end
	local mine = GB.BankOf(g)
	local myBank = (mine and mine.guild == g and not mine.test) and mine.updated or 0
	if kind == "H" then
		local f = split(payload, "^")
		if f[1] ~= wire(g) then return end
		-- Frage vom Knopf Sync: einer antwortet kurz, damit der andere weiss, dass jemand da ist
		if f[3] == "s" then
			later(function()
				if GetTime() - (GB.ackSeen or -100) > 5 then send("A", "") end
			end)
		end
		local tb = from36(f[2])
		if tb > G.Now() + 300 then tb = 0 end
		-- nicht alle gleichzeitig antworten: kurz warten, und nur wenn keiner schon geschickt hat
		local back = tb > myBank
		-- ging dieser Stand gerade erst an alle (in der letzten Minute), bekommt der Fragende ihn sowieso.
		-- Sonst schickten bei vielen Leuten online alle bei jeder Begruessung die ganze Bank nochmal.
		-- Laenger nicht: wer offline war, hat es verpasst und braucht ihn wirklich
		local function covered() return lastB.u >= myBank and GetTime() - lastB.at < 60 end
		if myBank > tb and not covered() then
			heard = tb
			later(function() if heard < myBank and not covered() then heard = myBank GB.SendBank() end end)
		end
		for i, fn in ipairs(GB.OnHello) do
			local ok, r = pcall(fn, f[4 + i] or "", sender)
			if ok and r then back = true end
		end
		if back then helloBack() end
	elseif kind == "B" then
		local b = decodeBank(payload)
		if not b or b.guild ~= wire(g) then return end
		if b.updated > heard then heard = b.updated end
		if b.updated >= lastB.u then lastB.u, lastB.at = b.updated, GetTime() end
		if b.updated > myBank then
			b.guild = g
			-- Offiziersfaecher kommen getrennt, die eigenen bleiben stehen
			for t, tab in pairs(mine and mine.tabs or {}) do
				if GB.IsOffTab(g, t) then b.tabs[t] = tab end
			end
			b.offTs = mine and mine.offTs
			GB.SetBank(g, b)
			if KeineZeitGuildbankDB.opts.chat then print(G.CHAT_BANK .. L.GB_CHAT_NEW:format(b.by or "?")) end
			G.Changed("bank")
		end
	elseif kind == "O" and chan == "OFFICER" then
		local b = decodeBank(payload)
		if not b or b.guild ~= wire(g) then return end
		if b.updated <= ((mine and mine.offTs) or 0) then return end
		local cur = mine or { guild = g, updated = b.updated, by = b.by, money = b.money, tabs = {} }
		for t, tab in pairs(b.tabs) do cur.tabs[t] = tab end
		cur.offTs = b.updated
		GB.SetBank(g, cur)
		G.Changed("bank")
	elseif kind == "T" and (chan == "OFFICER" or (G.IsHighRank and G.IsHighRank(sender))) then
		-- S15: die Nummern der Offiziersfaecher gehen auch an alle (nur von Gildenleitung und Rang darunter),
		-- damit niemand den Inhalt dieser Faecher offen weiterschickt
		local f = split(payload, "^")
		if f[1] ~= wire(g) then return end
		local ts = from36(f[2])
		local o = offSet(g)
		if ts <= (o.ts or 0) or ts > G.Now() + 300 then return end
		o.t, o.ts, o.by = {}, ts, G.CleanText(f[3], 48)
		for n in (f[4] or ""):gmatch("%d+") do o.t[tonumber(n)] = true end
		G.Changed("bank")
	elseif GB.Handlers[kind] then
		GB.Handlers[kind](sender, payload, chan)
	end
end
GB.Receive = function(kind, sender, payload, chan) receive(kind, sender, payload, chan or "GUILD") end
GB.EncodeBank = encodeBank

-- Gildenbank lesen
------------------------------------------------------------
local scanPending, bankOpen = false, false
-- beim Umraeumen nicht jede Bewegung schicken: erst 15 Sekunden Ruhe oder Bank zu
local sendAt = nil
local function sendLater()
	local first = sendAt == nil
	sendAt = GetTime() + 15
	if not first then return end
	local function check()
		if not sendAt then return end
		if GetTime() >= sendAt then
			sendAt = nil
			GB.SendBank()
		else
			C_Timer.After(1, check)
		end
	end
	C_Timer.After(1, check)
end
local function sendNow()
	if sendAt then
		sendAt = nil
		GB.SendBank()
	end
end
function GB.IsOpen() return bankOpen end
function GB.Scan()
	-- nur am Bankier lesen, sonst sehen die Faecher leer aus
	if not bankOpen then return end
	local tabs = G.Call("GetNumGuildBankTabs")
	local g = GB.Guild()
	if not num(tabs) or tabs == 0 or not g then return end
	local old = GB.BankOf(g)
	if type(old) ~= "table" or old.guild ~= g or old.test then old = { tabs = {} } end
	local cur = G.Call("GetCurrentGuildBankTab")
	local b = { guild = g, tabs = {}, money = old.money }
	local changed = false
	for t = 1, tabs do
		local name, icon, viewable = G.Call("GetGuildBankTabInfo", t)
		local prev = old.tabs[t]
		if viewable ~= false then
			local items, found, var = {}, 0, nil
			for slot = 1, SLOTS do
				local link = G.Call("GetGuildBankItemLink", t, slot)
				if str(link) then
					local id = tonumber(link:match("item:(%d+)"))
					local _, count = G.Call("GetGuildBankItemInfo", t, slot)
					if id then
						local n = num(count) and count or 1
						items[id] = (items[id] or 0) + n
						found = found + 1
						-- Variante steht an achter Stelle im Link: item:Nummer:Verzauberung:4 Sockel:Variante
						local sfx = tonumber(link:match("item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%-?%d+)"))
						if sfx and sfx ~= 0 then
							var = var or {}
							var[id] = var[id] or {}
							var[id][sfx] = (var[id][sfx] or 0) + n
						end
					end
				end
			end
			-- ein Fach, das noch nicht geladen ist, sieht leer aus: nur uebernehmen, wenn es das offene Fach ist oder etwas drin war
			if found > 0 or t == cur or not prev then
				b.tabs[t] = { name = str(name) and name or tostring(t), icon = num(icon) and icon or 0, items = items, var = var }
				if not prev then
					changed = true
				else
					for id, c in pairs(items) do if prev.items[id] ~= c then changed = true break end end
					for id in pairs(prev.items) do if not items[id] then changed = true break end end
				end
			else
				b.tabs[t] = prev
			end
		elseif prev then
			b.tabs[t] = prev
		end
	end
	local money = G.Call("GetGuildBankMoney")
	if num(money) then
		if money ~= b.money then changed = true end
		b.money = money
	end
	if changed or not old.updated then
		b.updated = G.Now()
		b.by = (G.RealMe or G.Me)()
		GB.SetBank(g, b)
		G.Changed()
		sendLater()
	end
end
local function scanSoon(delay)
	if scanPending then return end
	scanPending = true
	C_Timer.After(delay or 0.5, function()
		scanPending = false
		GB.Scan()
	end)
end
local function bankOpened()
	-- alle Faecher anfragen, das Spiel liefert sie nach und nach
	local tabs = G.Call("GetNumGuildBankTabs")
	if num(tabs) then
		for t = 1, tabs do G.Call("QueryGuildBankTab", t) end
	end
	scanSoon(1.5)
end

-- Knopf Sync: hoechstens jede Minute. Kommt keine Antwort, sagt es das
local lastSync = 0
function GB.SyncNow()
	local wait = 60 - (GetTime() - lastSync)
	if wait > 0 then return math.ceil(wait) end
	lastSync = GetTime()
	if bankOpen then scanSoon(0.2) end
	GB.gotAck, GB.gotData, GB.syncAsk = false, false, true
	GB.Hello()
	C_Timer.After(10, function()
		if GB.gotData then return end
		print(G.CHAT_BANK .. (GB.gotAck and L.GB_SYNC_SAME or L.GB_SYNC_NOBODY))
	end)
	return true
end

------------------------------------------------------------
-- Ereignisse
------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
for _, e in ipairs({ "GUILDBANKFRAME_OPENED", "GUILDBANKBAGSLOTS_CHANGED", "GUILDBANK_UPDATE_MONEY",
	"PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "GUILDBANKFRAME_CLOSED",
	"GET_ITEM_INFO_RECEIVED" }) do
	pcall(ev.RegisterEvent, ev, e)
end
local itemTimer = false
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
	if event == "ADDON_LOADED" then
		if a1 == ADDON then
			KeineZeitGuildbankDB = KeineZeitGuildbankDB or {}
			local db = KeineZeitGuildbankDB
			db.opts = db.opts or {}
			-- Umbauten der gespeicherten Daten der Reihe nach, jeder genau einmal
			local MIGRATIONS = {
				-- 1: frueher gab es nur einen Bestand: der Gilde zuordnen, von der er stammt
				function()
					local old = db.bank
					if type(old) == "table" and old.guild then
						db.banks = db.banks or {}
						db.banks[old.guild] = db.banks[old.guild] or old
					end
					db.bank = nil
				end,
				-- 2: frueher gab es nur ein Protokoll
				function() if GB.MigrateLog then GB.MigrateLog() end end,
				-- 3 (1.5.0): Reste der Demo Gilde aus frueheren Einfuehrungen weg
				function()
					for _, t in ipairs({ db.banks, db.offTabs, db.logs, db.marks, db.worthDays }) do
						t["Demo Gilde"], t["Demo Guild"] = nil, nil
					end
				end,
				-- 4 (1.6.2): Verlauf aufraeumen, beim Abgleich kamen Fenster mehrfach dazu
				function() if GB.MigrateLog then GB.MigrateLog() end end,
				-- 5 (1.7.0): falsche Tagessummen aus der Zeit davor weg
				function() GB.CleanOld() end,
			}
			db.schema = db.schema or 0
			for v = db.schema + 1, #MIGRATIONS do
				local ok, err = pcall(MIGRATIONS[v])
				if not ok then G.SetError("Bank Umbau " .. v .. ": " .. tostring(err)) end
				db.schema = v
			end
			G.Call("C_ChatInfo.RegisterAddonMessagePrefix", PREFIX)
		end
	elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
		if a1 == INTERACTION_BANK then
			bankOpen = true
			bankOpened()
		end
	elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
		if a1 == INTERACTION_BANK then
			bankOpen = false
			sendNow()
		end
	elseif event == "GUILDBANKFRAME_OPENED" then
		bankOpen = true
		bankOpened()
	elseif event == "GUILDBANKFRAME_CLOSED" then
		bankOpen = false
		sendNow()
	elseif event == "GUILDBANKBAGSLOTS_CHANGED" or event == "GUILDBANK_UPDATE_MONEY" then
		scanSoon(0.5)
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		-- Item Namen kommen nach und nach: einmal gesammelt neu zeichnen
		if not itemTimer and not G.bulkItem[a1] then
			itemTimer = true
			C_Timer.After(0.5, function()
				itemTimer = false
				if G.CurrentModule and G.CurrentModule() == "bank" then G.Changed() end
			end)
		end
	end
end)
-- zentral nachgeladene Item Namen
if G.OnItemNames then G.OnItemNames(function() if G.CurrentModule and G.CurrentModule() == "bank" then G.Changed() end end) end

------------------------------------------------------------
-- Wert der Gildenbank ueber die Preise von Auctionator, TSM oder Auctioneer (aus den Berufen)
------------------------------------------------------------
local worthCache, worthKey = nil, nil
function GB.Worth(b)
	if not b or not G.HasPrices or not G.Price then return nil end
	local okP, has = pcall(G.HasPrices)
	if not okP or not has then return nil end
	local key = tostring(b.guild) .. ":" .. tostring(b.updated) .. ":" .. tostring(b.offTs)
	if worthKey == key and worthCache then return worthCache end
	local w = { total = 0, tabs = {}, items = 0, priced = 0 }
	for t, tab in pairs(b.tabs or {}) do
		local sum = 0
		for id, c in pairs(tab.items or {}) do
			w.items = w.items + 1
			local ok, p = pcall(G.Price, id)
			if ok and type(p) == "number" and p > 0 then
				sum = sum + p * c
				w.priced = w.priced + 1
			end
		end
		w.tabs[t] = sum
		w.total = w.total + sum
	end
	-- Preise laden manchmal nach: erst merken, wenn fast alles einen Preis hat
	if w.priced >= w.items * 0.8 then
		worthCache, worthKey = w, key
		-- Wert pro Tag merken, fuer die Linie in der Statistik
		local db = KeineZeitGuildbankDB
		-- in der Einfuehrung (erfundene Bank) nichts merken
		if db and b.guild and not G.demoWorld and not b.test then
			db.worthDays = db.worthDays or {}
			db.worthDays[b.guild] = db.worthDays[b.guild] or {}
			db.worthDays[b.guild][date("%Y-%m-%d", b.updated or G.Now())] = math.floor(w.total)
		end
	end
	return w
end

------------------------------------------------------------
-- Ueberall im Spiel: im Item Tooltip eine Zeile, wie viel davon in der Gildenbank liegt
------------------------------------------------------------
local function addBankLine(tt, id)
	if GB.ownTip or type(id) ~= "number" or G.Secret(id) then return end
	local db = KeineZeitGuildbankDB
	if not db or (db.opts and db.opts.tip == false) then return end
	local g = GB.Guild() or (G.ViewGuild and G.ViewGuild())
	local b = GB.BankOf(g)
	if not b then return end
	local n, where = 0, {}
	for t, tab in pairs(b.tabs or {}) do
		local c = tab.items and tab.items[id]
		if c then
			n = n + c
			where[#where + 1] = t
		end
	end
	if n == 0 then return end
	table.sort(where)
	local names = {}
	for _, t in ipairs(where) do
		local tn = b.tabs[t].name
		names[#names + 1] = (tn and tn ~= "") and tn or L.GB_IN_TAB:format(t)
	end
	tt:AddDoubleLine(L.GB_TIP_BANK, n .. "  |cff999999(" .. table.concat(names, ", ") .. ")|r", 1, 0.82, 0, 1, 1, 1)
	if tt.Show then tt:Show() end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
		if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
		pcall(addBankLine, tt, data and data.id)
	end)
else
	for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
		if tt and tt.HookScript then
			pcall(tt.HookScript, tt, "OnTooltipSetItem", function(self)
				local _, link = self:GetItem()
				local id = type(link) == "string" and not G.Secret(link) and tonumber(link:match("item:(%d+)")) or nil
				pcall(addBankLine, self, id)
			end)
		end
	end
end

function GB.WorthDays(g)
	local db = KeineZeitGuildbankDB
	return db and db.worthDays and db.worthDays[g] or nil
end

-- Hallo nach dem Einloggen und dann regelmaessig
if G.OnTourEnd then G.OnTourEnd(function() GB.Hello() end) end
G.OnStart(function()
	C_Timer.After(15 + math.random() * 10, function()
		GB.Hello()
		C_Timer.NewTicker(HELLO_EVERY + math.random(0, 120), GB.Hello)
	end)
end)