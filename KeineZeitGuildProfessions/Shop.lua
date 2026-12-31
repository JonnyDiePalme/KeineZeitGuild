-- Keine Zeit Guild Professions: Einkaufszettel. Rezepte draufpacken, Material zusammenrechnen, Kosten, an Auctionator.
-- Der Zettel gilt fuer alle Chars und bleibt gespeichert (man wechselt oft zwischen Chars). Leeren mit "Alles loeschen".
-- Wird ein Rezept hergestellt, zaehlt der Zettel runter und nimmt es weg, wenn es fertig ist.
local NS = KeineZeitGuild
if not NS then return end
local L = NS.L

local QUALITY = {
	[0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 },
	[4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 },
}

------------------------------------------------------------
-- Daten: { rid = Rezept, n = wie oft herstellen }
------------------------------------------------------------
local function me() return NS.Me and NS.Me() or "?" end
-- Name zum Anzeigen: Vorname, ausser ein anderer eigener Char hat denselben Vornamen, dann mit Nachnamen
local function nameOf(full)
	if type(full) ~= "string" then return tostring(full) end
	full = NS.Short and NS.Short(full) or full
	local first = full:match("^(%S+)") or full
	local function clash(other)
		other = NS.Short and NS.Short(other) or other
		return other ~= full and (other:match("^(%S+)") or other) == first
	end
	for n in pairs(NS.db and NS.db.myChars or {}) do
		if clash(n) then return full end
	end
	local C = NS.Tools and NS.Tools.Consumables
	local inv = C and C.AllChars and C.AllChars()
	for n in pairs(inv or {}) do
		if clash(n) then return full end
	end
	return first
end
NS.ShopName = nameOf
-- ein Zettel fuer alle Chars, bleibt gespeichert. Frueher gab es einen pro Char und gemerkte Eintraege:
-- beim ersten Mal alles zusammenlegen
local function shopList()
	if not NS.db then return {} end
	local db = NS.db
	if not db.shopList then
		local out, byRid = {}, {}
		local function take(list)
			for _, e in ipairs(list or {}) do
				if type(e) == "table" and e.rid then
					local have = byRid[e.rid]
					if have then
						have.n = math.min(999, (have.n or 1) + (e.n or 1))
					else
						local x = { rid = e.rid, n = e.n or 1 }
						byRid[e.rid] = x
						out[#out + 1] = x
					end
				end
			end
		end
		take(db.shopKeep)
		for _, list in pairs(db.shopChar or {}) do take(list) end
		db.shopList = out
		db.shopKeep, db.shopChar = nil, nil
	end
	return db.shopList
end
local function entries()
	local out = {}
	for _, e in ipairs(shopList()) do out[#out + 1] = { e = e } end
	return out
end
local function find(rid)
	local list = shopList()
	for i, e in ipairs(list) do
		if e.rid == rid then return e, list, i end
	end
end
function NS.ShopCount()
	return #shopList()
end

local draw -- kommt weiter unten
local function changed()
	if draw then draw() end
	if NS.Refresh then NS.Refresh() end
end

-- Anzahl vom Rezept auf dem Zettel, nil wenn es nicht drauf ist
function NS.ShopHas(rid)
	local e = find(rid)
	return e and (e.n or 1)
end
function NS.ShopAdd(rid, n)
	if not rid then return end
	n = math.max(1, math.min(999, n or 1))
	local e = find(rid)
	if e then
		e.n = math.min(999, (e.n or 0) + n)
	else
		local l = shopList()
		-- by: wer es bestellt hat. Stellt es ein Twink her, kann er das Ergebnis dorthin zurueckschicken
		l[#l + 1] = { rid = rid, n = n, by = NS.Me and NS.Me() or nil }
	end
	if NS.ShowShop then NS.ShowShop() end
	changed()
end
-- bestellte fertige Items sind beim Besteller angekommen (aus der Post geholt): Bestellung erledigt
function NS.ShopArrived(id, units)
	local mine = NS.Short(me())
	for _, x in ipairs(entries()) do
		if units <= 0 then break end
		local e = x.e
		if (e.shipped or 0) > 0 and e.by and NS.Short(e.by) == mine then
			local _, outId, qMin = NS.RecipeMats(e.rid)
			if outId == id then
				local yield = math.max(1, tonumber(qMin) or 1)
				local take = math.min(units, e.shipped)
				units = units - take
				e.shipped = e.shipped - take
				local done = math.floor(take / yield)
				if done > 0 then
					e.n = (e.n or 1) - done
					if e.n <= 0 then
						local list = NS.db and NS.db.shopList or {}
						for i, y in ipairs(list) do
							if y == e then table.remove(list, i) break end
						end
					end
				end
			end
		end
	end
	if NS.DrawShop then NS.DrawShop() end
end
local function setCount(rid, n)
	local e, list, i = find(rid)
	if not e then return end
	if n <= 0 then table.remove(list, i) else e.n = math.min(999, n) end
	changed()
end
function NS.ShopSet(rid, n)
	if find(rid) then setCount(rid, n) else NS.ShopAdd(rid, n) end
end
-- was auf dem Zettel steht, zum Weitergeben: Rezepte und was an Consumables fehlt. tab wie beim Knopf Auctionator
function NS.ShopExport(tab)
	local out = {}
	for _, e in ipairs(tab ~= "cons" and shopList() or {}) do
		if e.rid <= 2000000 then out[#out + 1] = { r = e.rid, n = e.n or 1 } end
	end
	local C = NS.Tools and NS.Tools.Consumables
	for _, it in ipairs(tab ~= "rec" and C and C.ZettelNeeds and C.ZettelNeeds() or {}) do
		if it.miss > 0 then out[#out + 1] = { id = it.id, n = it.miss, t = 0, g = L.SHOP_TAB_CONS } end
	end
	return out
end
local function remove(rid)
	local _, list, i = find(rid)
	if list then table.remove(list, i) end
	changed()
end
-- alles vom Zettel nehmen
-- schon an Twinks geschickt: db.shopSent[Twink][Item] = Anzahl. Gilt, bis er seine Post liest
local function sentFor(who, id)
	local s = NS.db and NS.db.shopSent and NS.db.shopSent[who]
	return s and s[id] or 0
end
local function addSent(who, id, n)
	if not NS.db then return end
	NS.db.shopSent = NS.db.shopSent or {}
	local s = NS.db.shopSent[who] or {}
	NS.db.shopSent[who] = s
	s[id] = (s[id] or 0) + n
end
-- hergestellt fuer einen anderen eigenen Char: db.shopReturn[Besteller][Item] = Anzahl, bis es geschickt ist
local function addReturn(who, id, n)
	if not NS.db or not who or not id then return end
	NS.db.shopReturn = NS.db.shopReturn or {}
	local r = NS.db.shopReturn[who] or {}
	NS.db.shopReturn[who] = r
	r[id] = (r[id] or 0) + n
end
local function subReturn(who, id, n)
	local r = NS.db and NS.db.shopReturn and NS.db.shopReturn[who]
	if not r or not r[id] then return end
	r[id] = r[id] - n
	if r[id] <= 0 then r[id] = nil end
	if not next(r) then NS.db.shopReturn[who] = nil end
end
-- Auftraege an eigene Twinks: db.shopOrder[Besteller] = { t = Zeit, w = { [Twink] = { [Rezept] = { n = wie oft, id = Item } } } }.
-- Der Besteller schreibt sie bei jedem Rechnen neu (nur fuer seine Consumables, den Rest sehen alle auf dem Zettel).
-- Was fuer mich zu machen ist: { { by, rid, line, n, id }, ... }
local function ordersForMe()
	local out = {}
	if NS.demoWorld or NS.shopFake then return out end
	for by, o in pairs(NS.db and NS.db.shopOrder or {}) do
		if NS.Short(by) ~= NS.Short(me()) and time() - (o.t or 0) < 14 * 86400 then
			for rid, e in pairs(o.w and o.w[NS.Short(me())] or {}) do
				local line = NS.LineOf(rid)
				if line and e.n > 0 then out[#out + 1] = { by = by, rid = rid, line = line, n = e.n, id = e.id, e = e } end
			end
		end
	end
	table.sort(out, function(a, b)
		if a.by ~= b.by then return a.by < b.by end
		return a.rid < b.rid
	end)
	return out
end
local function clearAll()
	if NS.db then NS.db.shopList, NS.db.shopReturn = {}, nil end
	changed()
end

------------------------------------------------------------
-- Post: was in den Briefen liegt, wird beim Briefkasten gelesen und pro Char gemerkt
-- (Nachnahme Briefe zaehlen nicht, die kosten Gold)
------------------------------------------------------------
local mailOpen = false
local mailPos, mailFrameSeen
local function myPos()
	if not UnitPosition then return nil end
	local ok, y, x, _, map = pcall(UnitPosition, "player")
	if ok and type(x) == "number" and type(y) == "number" then return x, y, map end
end
-- ist der Briefkasten wirklich offen. Auf kommt nur ueber das Ereignis beim Oeffnen,
-- zu geht es auch, wenn das Spiel sagt, dass kein Briefkasten offen ist, oder wenn man weggelaufen ist
local function mailIsOpen()
	if not mailOpen then return false end
	local pim = C_PlayerInteractionManager
	local t = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.MailInfo
	if pim and pim.IsInteractingWithNpcOfType and t then
		local ok, v = pcall(pim.IsInteractingWithNpcOfType, t)
		if ok and v == false then mailOpen = false end
	end
	-- war das Briefkasten Fenster des Spiels beim Oeffnen da und ist jetzt zu: Briefkasten zu
	-- (mit TSM ist es oft gar nicht da, dann zaehlt das nicht)
	if mailOpen and mailFrameSeen and MailFrame and not MailFrame:IsShown() then mailOpen = false end
	if mailOpen and mailPos then
		local x, y, map = myPos()
		if x and map == mailPos[3] and ((x - mailPos[1]) ^ 2 + (y - mailPos[2]) ^ 2) > 100 then mailOpen = false end
	end
	return mailOpen
end
local function mailItem(i, a)
	local x1, x2, x3, x4 = GetInboxItem(i, a)
	-- der Name kann nach dem Einloggen noch fehlen, die Nummer ist trotzdem schon da
	if x1 == nil and type(x2) ~= "number" then return nil end
	local link = GetInboxItemLink and GetInboxItemLink(i, a)
	local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
	local cnt
	if type(x2) == "number" and (id == nil or x2 == id) and type(x4) == "number" then
		-- name, itemID, textur, anzahl
		id, cnt = id or x2, x4
	else
		-- aeltere Form: name, textur, anzahl
		cnt = x3
	end
	if not id then return nil end
	return id, tonumber(cnt) or 1
end
local function mailCOD(i)
	local _, _, _, _, _, cod = GetInboxHeaderInfo(i)
	return type(cod) == "number" and cod > 0
end
local function scanMail()
	if not (NS.db and GetInboxNumItems) or NS.demoWorld then return end
	-- from: dasselbe pro Absender, auch Nachnahme. Nur so ist klar, ob es wirklich vom Hersteller kommt
	local items, from = {}, {}
	local n = GetInboxNumItems() or 0
	for i = 1, n do
		local cod = mailCOD(i)
		local _, _, who = GetInboxHeaderInfo(i)
		if type(who) ~= "string" or NS.Secret(who) or who == "" then who = nil end
		for a = 1, (ATTACHMENTS_MAX_RECEIVE or 12) do
			local id, cnt = mailItem(i, a)
			if id and not cod then items[id] = (items[id] or 0) + cnt end
			if id and who then
				from[who] = from[who] or {}
				from[who][id] = (from[who][id] or 0) + cnt
			end
		end
	end
	-- was an diesen Char geschickt wurde, liegt jetzt in seiner Post und zaehlt dort
	if NS.db.shopSent then NS.db.shopSent[me()] = nil end
	NS.db.shopMail = NS.db.shopMail or {}
	-- weniger in der Post als vorher: was davon fuer mich unterwegs war, ist jetzt in den Taschen
	local old = NS.db.shopMail[me()] or {}
	NS.db.shopMail[me()] = items
	for id, n in pairs(old) do
		local dec = n - (items[id] or 0)
		if dec > 0 and NS.ShopArrived then NS.ShopArrived(id, dec) end
	end
	-- bei jemandem aus der Gilde bestellt: ist angekommen, Eintrag erledigt, seine Mats sind verbraucht
	NS.db.shopMailFrom = NS.db.shopMailFrom or {}
	local oldFrom = NS.db.shopMailFrom[me()] or {}
	NS.db.shopMailFrom[me()] = from
	for who, list in pairs(oldFrom) do
		for id, n in pairs(list) do
			local dec = n - (from[who] and from[who][id] or 0)
			if dec > 0 and NS.ShopGcArrived then NS.ShopGcArrived(id, dec, who) end
		end
	end
end
local function mailCount(id)
	local m = NS.db and NS.db.shopMail and NS.db.shopMail[me()]
	return m and m[id] or 0
end
-- Bestand der eigenen Twinks (Taschen, Bank, Post), so wie ihn die Tools pro Char merken:
-- { { name =, n =, where = { "Taschen 6", ... } }, ... }, die meisten zuerst. Ohne Tools: leer
function NS.TwinkStock(id)
	local C = NS.Tools and NS.Tools.Consumables
	if not (C and C.Where) then return {} end
	local ok, list = pcall(C.Where, id)
	if not ok or type(list) ~= "table" then return {} end
	local mine = NS.Short(me())
	local by, out = {}, {}
	for _, w in ipairs(list) do
		local name = w[1]
		if not w[4] and name and NS.Short(name) ~= mine and (tonumber(w[3]) or 0) > 0 then
			local e = by[name]
			if not e then
				e = { name = name, n = 0, where = {} }
				by[name] = e
				out[#out + 1] = e
			end
			e.n = e.n + w[3]
			e.where[#e.where + 1] = tostring(w[2]) .. " " .. w[3]
		end
	end
	table.sort(out, function(a, b) return a.n > b.n end)
	return out
end

------------------------------------------------------------
-- Material zusammenrechnen
------------------------------------------------------------
------------------------------------------------------------
-- Selbst herstellen: fehlt ein Reagenz und ein eigener Char kann es herstellen (Erz zu Barren, Stoff zu Ballen,
-- auch lange Ketten), rechnet der Zettel, was guenstiger ist. Umschaltbar pro Item (db.shopMode: "buy"/"make",
-- leer = das Guenstigere), wer herstellt waehlbar (db.shopWho), sonst der aktuelle Char zuerst
------------------------------------------------------------
local MAXDEPTH = 6
local function isMe(n)
	local mine = NS.Short and NS.Short(me()) or me()
	return n == me() or (NS.Short and NS.Short(n) == mine)
end
local function ownMakers(rid, line)
	local out = {}
	local ok, idx = pcall(NS.WhoIndex, line)
	for _, n in ipairs(ok and idx and idx[rid] or {}) do
		if isMe(n) then
			table.insert(out, 1, n)
		elseif NS.db.myChars[n] then
			out[#out + 1] = n
		end
	end
	return out
end
local makeCache, costCache
local canCraftFwd -- kommt weiter unten (canCraft)
-- eigenes Rezept fuer ein Item: { rid, line, yield, mats, who = { Namen } }
local function makeOption(id)
	local hit = makeCache[id]
	if hit ~= nil then return hit or nil end
	local best
	for _, rid in ipairs(NS.RecipesForItem and NS.RecipesForItem(id) or {}) do
		local line = NS.LineOf(rid)
		if line then
			local who = ownMakers(rid, line)
			if #who > 0 then
				local mats, _, qMin = NS.RecipeMats(rid)
				if mats and #mats > 0 then
					best = { rid = rid, line = line, yield = math.max(1, tonumber(qMin) or 1), mats = mats, who = who }
					if isMe(who[1]) then break end
				end
			end
		end
	end
	makeCache[id] = best or false
	return best
end
-- Preis pro Stueck: kaufen oder selbst herstellen, das Guenstigere
-- "Sukunami 12, Bank 8": welcher Twink wie viel hat (fuer die zweite Zeile)
local function twinkText(id)
	local parts = {}
	for _, e in ipairs(NS.TwinkStock(id)) do parts[#parts + 1] = nameOf(e.name) .. " " .. e.n end
	return table.concat(parts, ", ")
end

-- fuer Vorschau und Rundgang (Test Addon): ein Rezept, bei dem eigene Chars Teile selbst herstellen koennen
-- (am liebsten mit Kette, zb Erz zu Barren zu Schleifstein), und ob ein Item selbst herstellbar ist
function NS.ShopMakeable(id)
	makeCache = makeCache or {}
	return makeOption(id) ~= nil
end
function NS.ShopDemoRecipe()
	makeCache, costCache = {}, {}
	local lines = {}
	for _, c in pairs(NS.Chars and NS.Chars() or {}) do
		for line in pairs(c.profs or {}) do lines[line] = true end
	end
	local best, bestScore
	for line in pairs(lines) do
		local ok, idx = pcall(NS.WhoIndex, line)
		for rid in pairs(ok and idx or {}) do
			local mats = NS.RecipeMats(rid)
			if mats and #mats >= 2 and #mats <= 5 then
				local score, buy = 0, 0
				for _, m in ipairs(mats) do
					local o = makeOption(m.id)
					if o then
						score = score + 2
						for _, m2 in ipairs(o.mats) do
							if makeOption(m2.id) then score = score + 1 end
						end
					else
						buy = buy + 1
					end
				end
				-- auch etwas zum Kaufen dabei, damit beide Teile zu sehen sind
				if buy > 0 then score = score + 1 end
				if score > 2 and (not bestScore or score > bestScore or (score == bestScore and rid < best)) then
					best, bestScore = rid, score
				end
			end
		end
	end
	return best
end

-- Einkauf planen (Planen.lua): week = rechnen mit dem Preis, der in den naechsten Tagen wohl kommt,
-- guild = jemand aus der Gilde darf herstellen. Ab 0.5 Prozent guenstiger, wie auf der Webseite. nil = wie immer
local planOpt
local function planPrice(id)
	local p, _, _, vend = NS.Price(id)
	if p and not vend and planOpt and planOpt.week then
		local h = NS.HistInfo(id)
		if h and h.goal then return math.min(p, h.goal) end
	end
	return p
end
local function guildOption(id)
	if not (planOpt and planOpt.guild) then return nil end
	local rid, line, n = NS.RecipeFor(id)
	if not rid or (n or 0) == 0 or NS.IsBoP(rid) then return nil end
	local mats, _, qMin = NS.RecipeMats(rid)
	if #mats == 0 then return nil end
	return { rid = rid, line = line, yield = math.max(1, tonumber(qMin) or 1), mats = mats }
end
local function unitCost(id, depth, seen)
	local hit = costCache[id]
	if hit ~= nil then return hit or nil end
	local best = planPrice(id)
	if depth < MAXDEPTH and not seen[id] then
		local opt = makeOption(id) or guildOption(id)
		if opt then
			seen[id] = true
			local sum, ok = 0, true
			for _, m in ipairs(opt.mats) do
				local c = unitCost(m.id, depth + 1, seen)
				if not c then ok = false break end
				sum = sum + c * m.count
			end
			seen[id] = nil
			if ok and (not best or sum / opt.yield < best * (planOpt and 0.995 or 1)) then best = sum / opt.yield end
		end
	end
	costCache[id] = best or false
	return best
end

-- lohnt es sich, diese Menge von der Gilde herstellen zu lassen (nur beim Planen)
local function guildCheaper(id, n, depth, seen)
	local o = guildOption(id)
	if not o then return false end
	local sum = 0
	seen[id] = true
	for _, m in ipairs(o.mats) do
		local c = unitCost(m.id, depth + 1, seen)
		sum = c and sum and sum + c * m.count * math.ceil(n / o.yield) or nil
	end
	seen[id] = nil
	local p = planPrice(id)
	return sum ~= nil and (not p or sum < p * n * 0.995)
end

-- nur ein Teil (fuer Auctionator): "rec" nur Rezepte, "cons" nur Consumables, nil alles
local planOnly
local function plan()
	local out = { mats = {}, order = {}, total = 0, noPrice = 0, steps = {} }
	makeCache, costCache = {}, {}
	local modes = NS.db.shopMode or {}
	local whoSel = NS.db.shopWho or {}
	local used = {}
	-- von Twinks genommen: pro Item und Twink. out.pull[Twink][Item] = Anzahl (was er schicken soll)
	out.pull = {}
	-- ein Zettel fuer alle Chars: was ein anderer Char bestellt hat, holt dieser Char nicht bei den Twinks.
	-- Gerechnet wird gleich, gemerkt ("An <mich>") wird es aber nur fuer eigene Bestellungen
	local pullOff = false
	-- Hersteller aus der Gilde: was ich ihm beim Handeln schon gegeben habe, liegt bei ihm (db.shopGiven).
	-- Gilt nur fuer die Eintraege, die er fuer mich herstellt (curGc)
	local curGc, gUsed = nil, {}
	-- stellt ein eigener Twink her (curMk): was er schon hat oder was zu ihm unterwegs ist, bleibt bei ihm.
	-- out.at[Twink][Item] = { Anzahl, davon unterwegs }
	local curMk = nil
	out.at = {}
	-- meine Auftraege an Twinks (ord) und das Material fuer Auftraege von anderen Chars (curBy = Besteller)
	local ord, curBy = {}, nil
	-- fuer mich hergestellt und noch beim Twink (db.shopReturn), zaehlt wie Vorrat
	local retUsed = {}
	-- wofuer ein Material gebraucht wird (Rezept, Zwischenprodukt, Consumable): t.forL[Schluessel] = Anzahl
	local curFor = nil
	local twCache, twUsed = {}, {}
	local function twinkList(id)
		local l = twCache[id]
		if not l then
			l = NS.TwinkStock(id)
			twCache[id] = l
		end
		return l
	end
	local function twinkTake(id, want, reserve)
		local taken = 0
		reserve = reserve or 0
		for _, e in ipairs(twinkList(id)) do
			if taken >= want then break end
			local key = id .. "\1" .. e.name
			local avail = e.n - (twUsed[key] or 0)
			-- schon fuer mich Hergestelltes, das noch zurueck soll, zaehlt nicht als Vorrat
			local r = math.min(reserve, avail)
			avail, reserve = avail - r, reserve - r
			local g = math.min(avail, want - taken)
			if g > 0 then
				twUsed[key] = (twUsed[key] or 0) + g
				if not pullOff then
					local k = NS.Short(e.name)
					out.pull[k] = out.pull[k] or {}
					out.pull[k][id] = (out.pull[k][id] or 0) + g
				end
				taken = taken + g
			end
		end
		return taken
	end
	-- was beim Hersteller Twink noch frei ist: Bestand und was schon an ihn geschickt ist
	local function atMaker(who, id)
		local n = 0
		for _, e in ipairs(twinkList(id)) do
			if NS.Short(e.name) == NS.Short(who) then n = n + math.max(0, e.n - (twUsed[id .. "\1" .. e.name] or 0)) end
		end
		local way = out.at[who] and out.at[who][id]
		return n, math.max(0, sentFor(who, id) - (way and way[2] or 0))
	end
	local function mat(id, depth)
		local t = out.mats[id]
		if not t then
			local bags, bank = NS.Stock(id)
			t = { id = id, need = 0, buy = 0, make = 0, depth = depth, bags = bags or 0, bank = bank or 0, mail = mailCount(id) + sentFor(me(), id), fromTw = 0 }
			local tw = 0
			for _, e in ipairs(twinkList(id)) do tw = tw + e.n end
			t.tw = tw
			t.guild = NS.GuildStock and NS.GuildStock(id) or nil
			local p, _, _, vend = NS.Price(id)
			t.price, t.vendor = p, vend
			out.mats[id] = t
			out.order[#out.order + 1] = id
		end
		return t
	end
	-- src: "rec" (Rezept auf dem Zettel) oder "cons" (Consumables), fuer die Reiter
	local function add(id, count, depth, seen, noTw, src)
		local t = mat(id, depth)
		t.need = t.need + count
		if curFor then
			t.forL = t.forL or {}
			t.forL[curFor] = (t.forL[curFor] or 0) + count
		end
		if src then
			t.src = t.src or {}
			t.src[src] = true
		end
		local missing = count
		if curGc then
			local g = NS.db.shopGiven and NS.db.shopGiven[curGc] and NS.db.shopGiven[curGc][id] or 0
			local key = curGc .. "\1" .. id
			local gt = math.min(missing, math.max(0, g - (gUsed[key] or 0)))
			if gt > 0 then
				gUsed[key] = (gUsed[key] or 0) + gt
				t.given = (t.given or 0) + gt
				t.givenTo = t.givenTo or {}
				t.givenTo[curGc] = (t.givenTo[curGc] or 0) + gt
				missing = missing - gt
				if missing <= 0 then return end
			end
		end
		if curMk then
			local n, way = atMaker(curMk, id)
			n = math.min(n, missing)
			way = math.min(way, missing - n)
			if n + way > 0 then
				for _, e in ipairs(twinkList(id)) do
					if NS.Short(e.name) == NS.Short(curMk) then
						local key = id .. "\1" .. e.name
						twUsed[key] = (twUsed[key] or 0) + n
						break
					end
				end
				out.at[curMk] = out.at[curMk] or {}
				local a = out.at[curMk][id] or { 0, 0 }
				out.at[curMk][id] = a
				a[1], a[2] = a[1] + n + way, a[2] + way
				t.given = (t.given or 0) + n + way
				t.givenTo = t.givenTo or {}
				t.givenTo[curMk] = (t.givenTo[curMk] or 0) + n + way
				missing = missing - n - way
				if missing <= 0 then return end
			end
		end
		local free = math.max(0, t.bags + t.bank + t.mail - (used[id] or 0))
		local take = math.min(free, missing)
		used[id] = (used[id] or 0) + take
		missing = missing - take
		if missing <= 0 then return end
		if curBy then
			-- Material fuer einen Auftrag: was der Besteller oder ein Twink hat, kommt noch, also nicht nochmal kaufen
			for _, e in ipairs(twinkList(id)) do
				local key = id .. "\1" .. e.name
				local n = math.min(missing, math.max(0, e.n - (twUsed[key] or 0)))
				if n > 0 then
					twUsed[key] = (twUsed[key] or 0) + n
					t.given = (t.given or 0) + n
					t.givenTo = t.givenTo or {}
					t.givenTo[e.name] = (t.givenTo[e.name] or 0) + n
					missing = missing - n
				end
			end
			if missing <= 0 then return end
		end
		local ret = 0
		if not curMk and not pullOff and not curBy then
			local tw = 0
			for _, e in ipairs(twinkList(id)) do tw = tw + e.n end
			local r = NS.db.shopReturn and NS.db.shopReturn[me()] and NS.db.shopReturn[me()][id] or 0
			ret = math.max(0, math.min(r, tw) - (retUsed[id] or 0))
			local n = math.min(ret, missing)
			if n > 0 then
				retUsed[id] = (retUsed[id] or 0) + n
				t.fromTw = t.fromTw + n
				missing = missing - n
				if missing <= 0 then return end
			end
		end
		-- dann was die Twinks haben (die schicken es). Nicht, wenn ein Twink das Rezept herstellt:
		-- dann gehen die Sachen zu ihm (dafuer gibt es "An <Twink>")
		local tw = noTw and 0 or twinkTake(id, missing, ret)
		if tw > 0 then
			t.fromTw = t.fromTw + tw
			missing = missing - tw
			if missing <= 0 then return end
		end
		local opt = depth < MAXDEPTH and not seen[id] and makeOption(id) or nil
		t.opt = opt or t.opt
		-- kann es kein eigener Char, aber jemand aus der Gilde: nur wenn selbst gewaehlt "herstellen lassen".
		-- Dann kommen seine Zutaten auf den Zettel, was ich ihm gebe, merkt sich der Zettel (wie bei Consumables)
		if not opt and depth < MAXDEPTH and not seen[id]
			and ((not planOpt and NS.db.matMake and NS.db.matMake[id]) or (planOpt and guildCheaper(id, missing, depth, seen))) then
			local rid = NS.RecipeFor and NS.RecipeFor(id)
			local gm, _, qMin
			if rid then gm, _, qMin = NS.RecipeMats(rid) end
			if gm and #gm > 0 then
				local yield = math.max(1, tonumber(qMin) or 1)
				local crafts = math.ceil(missing / yield)
				t.gmk = (t.gmk or 0) + missing
				t.gcr = (t.gcr or 0) + crafts
				t.grid = rid
				local gc = NS.db.matGc and NS.db.matGc[id]
				local oldGc, oldMk = curGc, curMk
				if gc then curGc = NS.Short(gc) else curGc = nil end
				curMk = nil
				seen[id] = true
				local mTw = nil
				if noTw ~= "self" then mTw = noTw end
				local oldFor = curFor
				curFor = "i" .. id
				for _, m in ipairs(gm) do add(m.id, m.count * crafts, depth + 1, seen, mTw, src) end
				curFor = oldFor
				seen[id] = nil
				curGc, curMk = oldGc, oldMk
				return
			end
		end
		local make = false
		local who = opt and opt.who[1]
		for _, n in ipairs(opt and opt.who or {}) do
			if n == whoSel[id] then who = n end
		end
		if opt then
			-- beim Planen zaehlt nur der Preis, nicht was auf dem Zettel fest gewaehlt ist
			local mode = not planOpt and modes[id]
			if mode == "make" then
				make = true
			elseif mode ~= "buy" then
				-- selbst herstellen fuer genau diese Menge: was von den Zutaten schon da ist, kostet nichts
				local crafts = math.ceil(missing / opt.yield)
				local mk, ok = 0, true
				for _, m in ipairs(opt.mats) do
					local mt = out.mats[m.id]
					local have
					if mt then
						have = mt.bags + mt.bank + mt.mail
					else
						local b1, b2 = NS.Stock(m.id)
						have = (b1 or 0) + (b2 or 0) + mailCount(m.id)
					end
					-- was die Twinks davon haben, kostet auch nichts (sie schicken es)
					if noTw ~= "self" and noTw then
						if not isMe(who) then have = have + atMaker(who, m.id) end
					else
						for _, e in ipairs(twinkList(m.id)) do
							have = have + math.max(0, e.n - (twUsed[m.id .. "\1" .. e.name] or 0))
						end
					end
					if not isMe(who) then have = have + select(2, atMaker(who, m.id)) end
					local rest = math.max(0, m.count * crafts - math.max(0, have - (used[m.id] or 0)))
					if rest > 0 then
						local c = unitCost(m.id, depth + 1, seen)
						if not c then ok = false break end
						mk = mk + c * rest
					end
				end
				local price = planPrice(id)
				if ok then make = not price or mk < price * missing * (planOpt and 0.995 or 1) else make = not price end
				t.costMake, t.costBuy = ok and mk or nil, price and price * missing or nil
			end
		end
		if make then
			local crafts = math.ceil(missing / opt.yield)
			t.make, t.who = t.make + missing, who
			-- ein Twink stellt es fuer meine Consumables her: Auftrag an ihn. Teile fuer seinen eigenen Auftrag rechnet er selbst
			if src == "cons" and not curBy and not isMe(who) and who ~= curMk then
				local w = NS.Short(who)
				ord[w] = ord[w] or {}
				ord[w][opt.rid] = ord[w][opt.rid] or { n = 0, id = id }
				ord[w][opt.rid].n = ord[w][opt.rid].n + crafts
			end
			if t.step then
				t.step.crafts = t.step.crafts + crafts
			else
				t.step = { item = id, rid = opt.rid, line = opt.line, crafts = crafts, who = who, depth = depth }
				out.steps[#out.steps + 1] = t.step
			end
			seen[id] = true
			-- noTw "self": nur das Item selbst nicht von Twinks (Consumables), die Mats schon
			local mTw = noTw ~= "self" and noTw or nil
			local oldFor, oldMk = curFor, curMk
			curFor, curMk = "i" .. id, nil
			if not isMe(who) then curMk = who end
			for _, m in ipairs(opt.mats) do add(m.id, m.count * crafts, depth + 1, seen, mTw, src) end
			curFor, curMk = oldFor, oldMk
			seen[id] = nil
		else
			t.buy = t.buy + missing
			if t.price then out.total = out.total + t.price * missing else out.noPrice = out.noPrice + 1 end
		end
	end
	-- hat ein Twink das fertige Item schon, muss weniger hergestellt werden (er schickt es).
	-- Was ein Twink schon fuer mich hergestellt hat und noch zurueckschicken soll, zaehlt nicht doppelt
	-- Was schon fuer diesen Eintrag hergestellt wurde (e.made), steckt im Bestand und ist auf dem Zettel
	-- schon abgezaehlt: das zaehlt nicht nochmals
	out.prod = {}
	for _, x in ipairs(planOnly == "cons" and {} or entries()) do
		local n = x.e.n or 1
		local mats, outId, qMin = NS.RecipeMats(x.e.rid)
		local crafts = n
		pullOff = x.e.by and not isMe(x.e.by) or false
		-- stellt es jemand aus der Gilde her (und kein eigener Char kann es): seine Mats zaehlen
		curGc = nil
		if x.e.gc then
			local ln = NS.LineOf(x.e.rid)
			local own = ln and ((canCraftFwd and canCraftFwd(x.e.rid, ln)) or #ownMakers(x.e.rid, ln) > 0)
			if not own then curGc = NS.Short(x.e.gc) end
		end
		if outId then
			local yield = math.max(1, tonumber(qMin) or 1)
			local b1, b2 = NS.Stock(outId)
			local own = math.max(0, (b1 or 0) + (b2 or 0) + mailCount(outId) - (used[outId] or 0))
			-- beim Besteller liegt das Verschickte schon in der Post: nicht doppelt zaehlen
			if x.e.by and isMe(x.e.by) then own = math.max(0, own - (x.e.shipped or 0)) end
			local twAll = 0
			for _, e in ipairs(twinkList(outId)) do twAll = twAll + e.n end
			-- schon an den Besteller unterwegs (oder in seiner Post): zaehlt zuerst
			local ship = math.min(n * yield, x.e.shipped or 0)
			local avail = math.max(0, own + twAll - (x.e.made or 0) * yield)
			local cover = math.min(n * yield - ship, avail)
			if cover > 0 or ship > 0 then
				local takeOwn = math.min(own, cover)
				used[outId] = (used[outId] or 0) + takeOwn
				local tw = twinkTake(outId, cover - takeOwn)
				crafts = math.max(0, n - math.floor((ship + takeOwn + tw) / yield))
				out.prod[x.e.rid] = { own = takeOwn, tw = tw, ship = ship, crafts = crafts, out = outId }
			end
		end
		-- stellt nur ein Twink das Rezept her, kommen die Sachen der Twinks nicht zu mir
		local line = NS.LineOf(x.e.rid)
		local noTw = false
		curMk = nil
		if line and canCraftFwd and not canCraftFwd(x.e.rid, line) then
			curMk = ownMakers(x.e.rid, line)[1]
			noTw = curMk ~= nil
		end
		curFor = "r" .. x.e.rid
		-- beim Planen darf auch das fertige Item gekauft werden, ausser ein Hersteller hat schon Mats dafuer.
		-- Der Bestand ist oben schon abgezogen, darum gilt er hier als verbraucht
		local given = curGc and NS.db.shopGiven and next(NS.db.shopGiven[curGc] or {}) ~= nil
		if planOpt and outId and crafts > 0 and not given and planPrice(outId) then
			local t = mat(outId, 0)
			used[outId] = math.max(used[outId] or 0, t.bags + t.bank + t.mail)
			add(outId, crafts * math.max(1, tonumber(qMin) or 1), 0, {}, noTw or "self", "rec")
		else
			if planOpt and crafts > 0 then
				out.crafts = out.crafts or {}
				table.insert(out.crafts, { rid = x.e.rid, id = outId, n = crafts * math.max(1, tonumber(qMin) or 1) })
			end
			for _, m in ipairs(mats or {}) do
				if crafts > 0 then add(m.id, m.count * crafts, 1, {}, noTw, "rec") end
			end
		end
	end
	pullOff, curGc, curFor, curMk = false, nil, nil, nil
	-- Consumables (Tools): was an Traenken, Elixieren usw. fehlt, kommt wie ein Rezept Material dazu.
	-- Gerechnet wird mit dem ganzen Soll, der Zettel zieht Taschen, Bank, Post und Twinks selbst ab
	out.cons, out.cov = {}, {}
	local C = NS.Tools and NS.Tools.Consumables
	if C and C.ZettelNeeds and planOnly ~= "rec" then
		local ok, list = pcall(C.ZettelNeeds)
		for _, it in ipairs(ok and list or {}) do
			local b1, b2 = NS.Stock(it.id)
			-- von einem Twink hierher unterwegs: das zaehlen die Tools noch nicht
			local way = math.min(it.miss, sentFor(me(), it.id))
			if way > 0 then
				it.miss = it.miss - way
				out.cov[#out.cov + 1] = { id = it.id, n = way, mail = true }
			end
			local st = (b1 or 0) + (b2 or 0) + mailCount(it.id) + way
			for _, e in ipairs(twinkList(it.id)) do st = st + e.n end
			-- Schutz: Twinks brauchen ihre Traenke oft selbst. Nur wenn fuer dieses Item erlaubt, holt der Zettel
			-- bei ihnen, sonst wird gekauft oder hergestellt, was mir fehlt
			local allowTw = NS.db.consTw and NS.db.consTw[it.id]
			-- fuer die Anzeige: was Twinks fuer sich haben, zaehlt nicht mit, was sie fuer mich gemacht haben schon
			it.open = it.miss
			if not allowTw and it.miss > 0 then
				local ret = NS.db.shopReturn and NS.db.shopReturn[me()] and NS.db.shopReturn[me()][it.id] or 0
				local tw = 0
				for _, e in ipairs(twinkList(it.id)) do tw = tw + e.n end
				it.open = it.miss + math.max(0, tw - ret)
			end
			-- herstellen lassen (Rezept aus den Tools, auch von Gildies) oder fertig kaufen. Kann es ein eigener
			-- Char, rechnet der Zettel selbst (Zwischenprodukte). Sonst: Wahl pro Item, Standard das Guenstigere
			local rec = it.rec
			it.isMake = nil
			if rec and rec.mats and #rec.mats > 0 and not makeOption(it.id) then
				local mode = NS.db.consMode and NS.db.consMode[it.id]
				it.canMake = true
				it.isMake = mode == "make" or (mode ~= "buy" and not it.buyCheaper)
				-- beim Planen entscheidet add() wie bei jedem Material, was guenstiger ist
				if planOpt then it.isMake = false end
				-- hat der Hersteller schon Mats dafuer, bleibt es beim Herstellen, auch wenn der Preis kippt
				if not it.isMake and mode ~= "buy" then
					local who = NS.db.consGc and NS.db.consGc[it.id]
					local gv = who and NS.db.shopGiven and NS.db.shopGiven[NS.Short(who)]
					for _, m in ipairs(gv and rec.mats or {}) do
						if (gv[m.id] or 0) > 0 then it.isMake = true end
					end
				end
			end
			if it.miss <= 0 then
				it.isMake = nil
			elseif it.isMake then
				local twSt = 0
				for _, e in ipairs(twinkList(it.id)) do twSt = twSt + e.n end
				local missEff = it.miss + (allowTw and 0 or twSt)
				it.makeN = math.ceil(missEff / math.max(1, rec.per or 1))
				local gc = NS.db.consGc and NS.db.consGc[it.id]
				curGc = gc and NS.Short(gc) or nil
				curFor = "c" .. it.id
				for _, m in ipairs(rec.mats) do add(m.id, m.count * it.makeN, 2, {}, nil, "cons") end
				curGc, curFor = nil, nil
			else
				-- fertige Consumables nicht von Twinks (ausser erlaubt), fehlende Mats fuers Herstellen aber schon
				curFor = "cons"
				add(it.id, it.miss + st, 1, {}, (not allowTw) and "self" or nil, "cons")
				curFor = nil
			end
			if it.miss > 0 then out.cons[#out.cons + 1] = it end
		end
	end
	-- Consumables, die es schon gibt, die ich aber noch holen muss: zuerst aus der Post, dann von Twinks.
	-- Von Twinks wird nur bestellt, wenn es fuer das Item erlaubt ist, sonst steht nur da, wo es liegt.
	-- Fuer mich Hergestelltes (shopReturn) schicken sie auch so
	if C and C.ZettelCovered and planOnly ~= "rec" and not NS.demoWorld and not NS.shopFake then
		local ok, list = pcall(C.ZettelCovered)
		for _, e in ipairs(ok and list or {}) do
			local left = e.short
			for _, id in ipairs(e.ids) do
				local n = math.min(left, mailCount(id))
				-- steht es schon beim Material, zaehlt die Post dort
				if n > 0 and (e.full or not out.mats[id]) then
					out.cov[#out.cov + 1] = { id = id, n = n, mail = true }
				end
				left = left - n
			end
			for _, id in ipairs(e.full and e.ids or {}) do
				if left <= 0 then break end
				local allow = NS.db.consTw and NS.db.consTw[id]
				local had = 0
				local ret = NS.db.shopReturn and NS.db.shopReturn[me()] and NS.db.shopReturn[me()][id] or 0
				for _, tw in ipairs(twinkList(id)) do
					local n = math.min(left - had, tw.n)
					if n > 0 then
						out.cov[#out.cov + 1] = { id = id, n = n, who = tw.name, allow = allow and true or false, ret = had < ret }
						had = had + n
					end
				end
				if allow and had > ret then twinkTake(id, had - ret, ret) end
				left = left - had
			end
		end
	end
	-- Auftraege von anderen eigenen Chars: das Material dafuer kommt auf meinen Zettel, das Fertige geht an sie zurueck
	out.orders = planOnly == "rec" and {} or ordersForMe()
	for _, o in ipairs(out.orders) do
		curBy, curFor = o.by, "r" .. o.rid
		for _, m in ipairs(NS.RecipeMats(o.rid) or {}) do add(m.id, m.count * o.n, 1, {}, true, "cons") end
	end
	curBy, curFor = nil, nil
	-- was die Twinks mir schicken sollen, fuer sie gemerkt (dort steht dann "An <mich>")
	if NS.db and not NS.shopFake and not planOnly and not planOpt then
		-- einmalig: alte Eintraege weg, die Twinks fuer fremde Bestellungen gemerkt hatten. Jeder Char rechnet sie neu
		-- (2: bis 1.7.4 auch Sachen, die der Twink selbst zum Herstellen braucht)
		if not NS.db.pullFix2 then NS.db.shopPull, NS.db.pullFix1, NS.db.pullFix2 = nil, nil, true end
		NS.db.shopPull = NS.db.shopPull or {}
		NS.db.shopPull[NS.Short(me())] = out.pull
		NS.db.shopOrder = NS.db.shopOrder or {}
		NS.db.shopOrder[me()] = next(ord) and { t = time(), w = ord } or nil
	end
	-- Anzeige: oberste Stufe sortiert (was noch fehlt zuerst, dann Name), die Zwischenschritte gleich unter dem Item
	local top, kids = {}, {}
	local parentOf = {}
	for _, st in ipairs(out.steps) do
		local opt = out.mats[st.item].opt
		for _, m in ipairs(opt and opt.mats or {}) do
			if not parentOf[m.id] and out.mats[m.id] and out.mats[m.id].depth > 1 then parentOf[m.id] = st.item end
		end
	end
	for _, id in ipairs(out.order) do
		local par = parentOf[id]
		if par and out.mats[id].depth > 1 then
			kids[par] = kids[par] or {}
			table.insert(kids[par], id)
		else
			top[#top + 1] = id
		end
	end
	local function missingOf(t) return t.buy > 0 or t.make > 0 end
	table.sort(top, function(a, b)
		local x, y = out.mats[a], out.mats[b]
		if missingOf(x) ~= missingOf(y) then return missingOf(x) end
		local na = NS.ItemName(a, "")
		local nb = NS.ItemName(b, "")
		return tostring(na) < tostring(nb)
	end)
	local order, done = {}, {}
	local function put(id, depth)
		if done[id] then return end
		done[id] = true
		out.mats[id].show = depth
		order[#order + 1] = id
		for _, k in ipairs(kids[id] or {}) do put(k, depth + 1) end
	end
	for _, id in ipairs(top) do put(id, 1) end
	out.order = order
	return out
end

-- fuer Planen.lua: der ganze Zettel, gerechnet mit opt, dazu eine Funktion fuer den Preis pro Stueck auf dem besten Weg
function NS.ShopCalc(opt)
	planOpt = opt
	local ok, p = pcall(plan)
	local cost = {}
	if ok then
		for _, x in ipairs(entries()) do
			for _, m in ipairs(NS.RecipeMats(x.e.rid) or {}) do cost[m.id] = unitCost(m.id, 1, {}) end
		end
		for _, it in ipairs(p.cons or {}) do cost[it.id] = unitCost(it.id, 1, {}) end
		-- zum Anzeigen: was es fertig und was es hergestellt pro Stueck kosten wuerde
		for id, t in pairs(p.mats) do
			t.planBuy = planPrice(id)
			local o = makeOption(id) or guildOption(id)
			local sum = o and not t.vendor and 0 or nil
			for _, m in ipairs(sum and o.mats or {}) do
				local c = sum and unitCost(m.id, 1, { [id] = true })
				sum = c and sum + c * m.count or nil
			end
			t.planMake = sum and sum / o.yield
		end
	end
	planOpt = nil
	makeCache, costCache = {}, {}
	if not ok then
		NS.SetError("Planen: " .. tostring(p))
		return nil
	end
	return p, cost, entries()
end

------------------------------------------------------------
-- An Auctionator: was noch fehlt, ohne Haendler Ware
------------------------------------------------------------
local CALLER = "KeineZeitGuildProfessions"
function NS.AuctApi()
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	return api and api.CreateShoppingList and api.ConvertToSearchString and api or nil
end
-- Suchtext fuer ein Item, max = hoechster Preis pro Stueck in Kupfer. nil, solange der Name noch nicht geladen ist
function NS.AuctTerm(id, n, max)
	local name = NS.ItemName(id, "")
	if name == "" then return nil end
	-- ein Hauch mehr, sonst faellt beim Umrechnen in Gold genau der Hoechstpreis selbst manchmal raus
	local ok, s = pcall(NS.AuctApi().ConvertToSearchString, CALLER, { searchString = name, isExact = true, quantity = n, maxPrice = max and max + 0.01 or nil })
	return ok and type(s) == "string" and s or nil
end
-- Listen pro Tag: { { name, terms }, ... }. Ersetzt nur Listen, die wir selbst angelegt haben (db.auctLists)
function NS.AuctLists(lists)
	local api, LM = NS.AuctApi(), Auctionator.Shopping and Auctionator.Shopping.ListManager
	local mine, new = NS.db.auctLists or {}, {}
	local function exists(name) return (pcall(api.GetShoppingListItems, CALLER, name)) end
	for _, l in ipairs(lists) do
		-- heisst eine fremde Liste schon so, bekommt unsere eine Nummer
		local name, i = l.name, 1
		while i < 50 and not mine[name] and exists(name) do
			i = i + 1
			name = l.name .. " " .. i
		end
		l.name, new[name] = name, true
	end
	for name in pairs(mine) do
		if not new[name] and exists(name) then
			-- Loeschen gibt es nicht in der offiziellen API, sonst wenigstens leeren
			if not (LM and LM.Delete and pcall(LM.Delete, LM, name)) then pcall(api.CreateShoppingList, CALLER, name, {}) end
		end
	end
	NS.db.auctLists = new
	for _, l in ipairs(lists) do
		local ok, err = pcall(api.CreateShoppingList, CALLER, l.name, l.terms)
		if not ok then return false, tostring(err) end
	end
	return true
end
local function toAuctionator(sel)
	local api = NS.AuctApi()
	if not api then
		print(NS.CHAT_PROF .. L.SHOP_NO_AUCT)
		return
	end
	sel = sel or { rec = true, cons = true }
	planOnly = (sel.rec and not sel.cons) and "rec" or (sel.cons and not sel.rec) and "cons" or nil
	local okP, p = pcall(plan)
	planOnly = nil
	if not okP then return end
	local terms, miss = {}, 0
	for _, id in ipairs(p.order) do
		local t = p.mats[id]
		if t.buy > 0 and not t.vendor then
			local s = NS.AuctTerm(id, t.buy)
			if s then terms[#terms + 1] = s else miss = miss + 1 end
		end
	end
	if miss > 0 then
		print(NS.CHAT_PROF .. L.SHOP_AUCT_WAIT:format(miss))
		return
	end
	if #terms == 0 then
		print(NS.CHAT_PROF .. L.SHOP_NOTHING)
		return
	end
	local ok, err = pcall(api.CreateShoppingList, CALLER, L.SHOP_LIST_NAME, terms)
	print(NS.CHAT_PROF .. (ok and L.SHOP_AUCT_DONE:format(#terms) or (L.SHOP_NO_AUCT .. " " .. tostring(err))))
end

------------------------------------------------------------
-- Fenster: frei verschiebbar und in der Groesse aenderbar, wie die Einkaufsliste der Consumables
------------------------------------------------------------
local shop = CreateFrame("Frame", "KeineZeitGPShop", UIParent, "BackdropTemplate")
shop:SetSize(380, 480)
shop:SetPoint("CENTER", 320, 0)
shop:SetClampedToScreen(true)
shop:SetMovable(true)
shop:SetResizable(true)
if shop.SetResizeBounds then shop:SetResizeBounds(300, 240, 800, 1000) end
shop:EnableMouse(true)
shop:SetFrameStrata("DIALOG")
shop:SetToplevel(true)
shop:Hide()
if shop.SetBackdrop then
	shop:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	shop:SetBackdropColor(0.04, 0.04, 0.05, 0.95)
	shop:SetBackdropBorderColor(0.77, 0.12, 0.23, 0.9)
end
tinsert(UISpecialFrames, "KeineZeitGPShop")
shop:RegisterForDrag("LeftButton")
shop:SetScript("OnDragStart", function(self) self:StartMoving() end)
local function savePos()
	shop:StopMovingOrSizing()
	if NS.db then
		local p, _, rp, x, y = shop:GetPoint()
		NS.db.shopPos = { p, rp, x, y, shop:GetWidth(), shop:GetHeight() }
	end
end
shop:SetScript("OnDragStop", savePos)
local title = shop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOPLEFT", 10, -8)
local close = NS.MakeButton(shop, 22, 20)
close:SetPoint("TOPRIGHT", -4, -3)
close:SetText("x")
close:SetScript("OnClick", function() shop:Hide() end)
local auct = NS.MakeButton(shop, 110, 20)
auct:SetPoint("RIGHT", close, "LEFT", -4, 0)
-- Klick: Liste so wie der Reiter: Alles, nur Rezepte oder nur Consumables
auct:SetScript("OnClick", function()
	local tab = NS.db and NS.db.shopTab
	if tab == "plan" then NS.Planen.Auct() return end
	toAuctionator({ rec = tab ~= "cons", cons = tab ~= "rec" })
end)
auct:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(NS.db and NS.db.shopTab == "plan" and L.PLAN_AUCT_TIP or L.SHOP_AUCT_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
auct:SetScript("OnLeave", function() GameTooltip:Hide() end)
local grip = CreateFrame("Button", nil, shop)
grip:SetSize(14, 14)
grip:SetPoint("BOTTOMRIGHT", -2, 2)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetScript("OnMouseDown", function() shop:StartSizing("BOTTOMRIGHT") end)
grip:SetScript("OnMouseUp", savePos)
-- Reiter: Alles, Rezepte, Consumables. Sie zeigen nur einen Teil, gerechnet wird immer alles zusammen
local tabBtns = {}
for i, key in ipairs({ "all", "rec", "cons", "plan" }) do
	local b = NS.MakeToggle(shop, 96, 18)
	b:SetPoint("TOPLEFT", 8 + (i - 1) * 100, -28)
	b.key = key
	b:SetScript("OnClick", function()
		NS.db.shopTab = key ~= "all" and key or nil
		if draw then draw() end
	end)
	tabBtns[#tabBtns + 1] = b
end
local area = CreateFrame("Frame", nil, shop)
area:SetPoint("TOPLEFT", 2, -50)
area:SetPoint("BOTTOMRIGHT", -2, 58)
local list = NS.MakeList(area, 34, true)
-- kleinere Schrift fuer die Zutaten unter den Zwischenprodukten
local tinyFont = CreateFont("KeineZeitShopTinyFont")
do
	local f, _, fl = GameFontHighlightSmall:GetFont()
	tinyFont:SetFont(f, 9, fl or "")
end
-- alles vom Zettel nehmen (mit Rueckfrage)
local clearBtn = NS.MakeButton(shop, 110, 20)
clearBtn:SetPoint("BOTTOMRIGHT", -20, 18)
clearBtn:SetScript("OnClick", function() NS.Ask(L.SHOP_CLEAR_ASK, function() clearAll() end) end)
clearBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.SHOP_CLEAR_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
clearBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
local foot = shop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
foot:SetPoint("BOTTOMLEFT", 10, 43)
foot:SetPoint("RIGHT", -20, 0)
foot:SetJustifyH("LEFT")
foot:SetWordWrap(false)
-- Text von und zur Webseite. Kommt aus den Tools (Einkauf.lua), ohne die gibt es den Knopf nicht
local swapBtn = NS.MakeButton(shop, 110, 20)
swapBtn:SetPoint("BOTTOMLEFT", 10, 18)
swapBtn:SetScript("OnClick", function()
	local tab = NS.db and NS.db.shopTab
	NS.EinkaufTausch(tab == "plan" and NS.Planen.Parts.entries() or NS.ShopExport(tab))
end)
NS.Tip(swapBtn, function() return L.EK_TIP end)
local foot2 = shop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot2:SetPoint("BOTTOMLEFT", 10, 6)
foot2:SetPoint("RIGHT", -20, 0)
foot2:SetJustifyH("LEFT")
foot2:SetWordWrap(false)

local function itemName(id)
	return NS.ItemName(id)
end
-- kleine Knoepfe in einer Zeile (werden pro Zeile einmal gebaut)
------------------------------------------------------------
-- Bank: was auf dem Zettel noch in die Taschen muss, aus der Bank holen
------------------------------------------------------------
local bankOpen = false
local function bagInfo(bag, slot)
	if C_Container and C_Container.GetContainerItemInfo then
		local i = C_Container.GetContainerItemInfo(bag, slot)
		if type(i) == "table" then return i.itemID, i.stackCount, i.isLocked end
		return nil
	end
	local _, cnt, locked, _, _, _, _, _, _, id = GetContainerItemInfo(bag, slot)
	return id, cnt, locked
end
local function numSlots(bag)
	if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
	return GetContainerNumSlots and GetContainerNumSlots(bag) or 0
end
local function cAPI(name, ...)
	if C_Container and C_Container[name] then return C_Container[name](...) end
	if _G[name] then return _G[name](...) end
end
-- Taschen und Bank Plaetze
-- (mit der Reagenzientasche, siehe Grundfenster)
local function bagIds() return NS.BagIds() end
local function bankIds() return NS.BankBagIds() end
-- was fehlt in den Taschen und liegt in der Bank: id -> Anzahl
-- was dieser Char fuer andere eigene Chars in den Taschen haben soll (zum Schicken):
-- was sie bei ihm bestellt haben ("An <Char>") und was er fuer sie hergestellt hat ("Zurueck an")
local function forOthers()
	local out, mine = {}, NS.Short(me())
	local db = NS.db or {}
	for who, per in pairs(db.shopPull or {}) do
		if NS.Short(who) ~= mine then
			for id, n in pairs(per[mine] or {}) do out[id] = (out[id] or 0) + n end
		end
	end
	for who, items in pairs(db.shopReturn or {}) do
		if NS.Short(who) ~= mine then
			for id, n in pairs(items) do out[id] = (out[id] or 0) + n end
		end
	end
	return out
end
-- was in die Taschen soll: eigener Zettel plus das fuer andere Chars. { id = { need, bags, bank, mail } }
local function bagNeeds()
	local p = plan()
	local out = {}
	for _, id in ipairs(p.order) do
		local t = p.mats[id]
		-- was schon beim Hersteller liegt, muss nicht nochmals in die Taschen
		out[id] = { t.need - (t.given or 0), t.bags, t.bank, t.mail }
	end
	-- fertige Items fuer meine Bestellungen (auch die an mich verschickten)
	local prodNeed = {}
	for _, x in ipairs(entries()) do
		local pr = p.prod and p.prod[x.e.rid]
		if pr then
			local n = (pr.own or 0) + ((x.e.by and isMe(x.e.by)) and (pr.ship or 0) or 0)
			if n > 0 then prodNeed[pr.out] = (prodNeed[pr.out] or 0) + n end
		end
	end
	for id, n in pairs(prodNeed) do
		local e = out[id]
		if e then
			e[1] = e[1] + n
		else
			local bags, bank = NS.Stock(id)
			out[id] = { n, bags or 0, bank or 0, mailCount(id) }
		end
	end
	for id, n in pairs(forOthers()) do
		local e = out[id]
		if e then
			e[1] = e[1] + n
		else
			local bags, bank = NS.Stock(id)
			out[id] = { n, bags or 0, bank or 0, mailCount(id) }
		end
	end
	return out, p
end
local function bankWants()
	local out, any = {}, false
	for id, e in pairs(bagNeeds()) do
		local want = e[1] - e[2]
		if want > 0 and e[3] > 0 then
			out[id] = math.min(want, e[3])
			any = true
		end
	end
	return out, any
end
local function fromBank()
	if not bankOpen or InCombatLockdown() then return end
	local wants = bankWants()
	-- freie Plaetze in den Taschen (fuer geteilte Stapel)
	local free = {}
	for _, b in ipairs(bagIds()) do
		for s = 1, numSlots(b) do
			if not bagInfo(b, s) then free[#free + 1] = { b, s } end
		end
	end
	local moved, full = 0, false
	for _, b in ipairs(bankIds()) do
		for s = 1, numSlots(b) do
			local id, cnt, locked = bagInfo(b, s)
			local rest = id and wants[id]
			if rest and rest > 0 and not locked and cnt and cnt > 0 then
				if cnt <= rest then
					-- ganzer Stapel: das Spiel legt ihn selbst in die Taschen
					cAPI("UseContainerItem", b, s)
					wants[id] = rest - cnt
					moved = moved + 1
				else
					-- nur ein Teil: teilen und in einen freien Platz legen
					local f = table.remove(free, 1)
					if f then
						cAPI("SplitContainerItem", b, s, rest)
						cAPI("PickupContainerItem", f[1], f[2])
						wants[id] = 0
						moved = moved + 1
					else
						full = true
					end
				end
			end
		end
	end
	ClearCursor()
	if full then
		print("|cffffd100Keine Zeit:|r " .. L.SHOP_BANK_FULL)
	elseif moved == 0 then
		print("|cffffd100Keine Zeit:|r " .. L.SHOP_BANK_NONE)
	end
end
------------------------------------------------------------
-- Post: was in den Taschen noch fehlt und in der Post liegt, Anhang fuer Anhang holen
-- (nur ganze Stapel, das Spiel kann Anhaenge nicht teilen)
------------------------------------------------------------
local function mailWants()
	local out, any = {}, false
	local needs, p = bagNeeds()
	for id, e in pairs(needs) do
		local want = e[1] - e[2]
		if want > 0 and e[4] > 0 then
			out[id] = want
			any = true
		end
	end
	-- fertige Consumables, die in der Post auf mich warten
	for _, e in ipairs(p.cov or {}) do
		if e.mail then
			out[e.id] = math.max(out[e.id] or 0, e.n)
			any = true
		end
	end
	return out, any
end
local function freeBagSlots()
	local n = 0
	for _, b in ipairs(bagIds()) do
		for s = 1, numSlots(b) do
			if not bagInfo(b, s) then n = n + 1 end
		end
	end
	return n
end
-- wie viel von einem Item gerade in der Post liegt (ohne Nachnahme)
local function inMail(want)
	local n = 0
	for i = 1, (GetInboxNumItems() or 0) do
		if not mailCOD(i) then
			for a = 1, (ATTACHMENTS_MAX_RECEIVE or 12) do
				local id, cnt = mailItem(i, a)
				if id == want then n = n + cnt end
			end
		end
	end
	return n
end
local taking = false
local function fromMail(only, after)
	if taking or not mailIsOpen() or InCombatLockdown() then return end
	-- only: nur diese Items (zb vor dem Schicken), after: danach weiter
	local wants = only or mailWants()
	local took, tries = 0, 0
	taking = true
	local function done(msg)
		taking = false
		if msg then print("|cffffd100Keine Zeit:|r " .. msg) end
		if took > 0 then print("|cffffd100Keine Zeit:|r " .. L.SHOP_MAIL_DONE:format(took)) end
		scanMail()
		draw()
		if after then C_Timer.After(0.5, after) end
	end
	local function step()
		if not mailIsOpen() then return done() end
		-- naechsten passenden Anhang suchen (die Nummern verschieben sich, wenn ein Brief leer wird)
		local mi, ma, mid, mcnt
		for i = 1, (GetInboxNumItems() or 0) do
			if not mailCOD(i) then
				for a = 1, (ATTACHMENTS_MAX_RECEIVE or 12) do
					local id, cnt = mailItem(i, a)
					if id and (wants[id] or 0) > 0 then
						mi, ma, mid, mcnt = i, a, id, cnt
						break
					end
				end
			end
			if mi then break end
		end
		if not mi then return done(took == 0 and L.SHOP_MAIL_NONE or nil) end
		if freeBagSlots() == 0 then return done(L.SHOP_BANK_FULL) end
		local before = inMail(mid)
		TakeInboxItem(mi, ma)
		-- warten, bis der Anhang weg ist (Postfach beschaeftigt: nochmals versuchen)
		local waited = 0
		local function check()
			waited = waited + 1
			local gone = inMail(mid) < before
			if gone or waited > 12 then
				if gone then
					took = took + 1
					wants[mid] = (wants[mid] or 0) - mcnt
				else
					tries = tries + 1
					if tries > 3 then return done(L.SHOP_MAIL_BUSY) end
				end
				C_Timer.After(0.3, step)
			else
				C_Timer.After(0.25, check)
			end
		end
		C_Timer.After(0.25, check)
	end
	step()
end

------------------------------------------------------------
-- Haendler: was auf dem Zettel noch fehlt und dieser Haendler verkauft, mit einem Klick kaufen
------------------------------------------------------------
local merchOpen, buying = false, false
local function merchWants()
	local n = NS.Call("GetMerchantNumItems")
	if not merchOpen or type(n) ~= "number" then return {}, false end
	local p = plan()
	local out, any = {}, false
	for i = 1, n do
		local id, price, qty, avail, ext = NS.MerchantItem(i)
		local t = type(id) == "number" and p.mats[id]
		if t and t.buy > 0 then
			-- nur normale Ware fuer Gold, ohne Begrenzung
			if type(price) == "number" and price > 0 and not ext and (avail == -1 or avail == nil) then
				out[#out + 1] = { i = i, id = id, want = t.buy, price = price, qty = math.max(1, tonumber(qty) or 1) }
				any = true
			end
		end
	end
	return out, any
end
-- Kaufen: wie die Menge gezaehlt wird, ist bei Ware in Paketen (zb 5 Phiolen) nicht klar.
-- Darum erst 1 kaufen und schauen, was in den Taschen ankommt: 1 Stueck = Menge in Stueck (dann geht
-- genau die fehlende Zahl), ein ganzes Paket = Menge in Paketen (dann ganze Pakete).
local function bagCount(id)
	local fn = _G.GetItemCount and "GetItemCount" or "C_Item.GetItemCount"
	return tonumber(NS.Call(fn, id)) or 0
end
local function money() return tonumber(NS.Call("GetMoney")) or 0 end
local function buyAll()
	if buying or not merchOpen or InCombatLockdown() then return end
	local wants = merchWants()
	if #wants == 0 then
		print("|cffffd100Keine Zeit:|r " .. L.SHOP_MERCH_NONE)
		return
	end
	buying = true
	local startMoney = money()
	local k = 0
	local function done(msg)
		buying = false
		if msg then print("|cffffd100Keine Zeit:|r " .. msg) end
		local spent = startMoney - money()
		if spent > 0 then print("|cffffd100Keine Zeit:|r " .. L.SHOP_MERCH_DONE:format(NS.Money(spent))) end
		if draw then draw() end
	end
	local nextItem
	-- n Mal "per" kaufen, je ein Aufruf, mit kurzer Pause
	local function buyRest(w, calls, per)
		local c = 0
		local function step()
			c = c + 1
			if c > #calls or not merchOpen then return nextItem() end
			if money() < calls[c] * per then return done(L.SHOP_MERCH_MONEY) end
			NS.Call("BuyMerchantItem", w.i, calls[c])
			C_Timer.After(0.25, step)
		end
		step()
	end
	nextItem = function()
		k = k + 1
		local w = wants[k]
		if not w or not merchOpen then return done() end
		local each = w.price / w.qty -- Preis pro Stueck
		local max = math.max(1, tonumber(NS.Call("GetMerchantItemMaxStack", w.i)) or 20)
		local function chunks(total)
			local out = {}
			while total > 0 do
				local n = math.min(total, max)
				out[#out + 1] = n
				total = total - n
			end
			return out
		end
		if w.qty == 1 then return buyRest(w, chunks(w.want), each) end
		-- Paket Ware: erst 1 probieren
		if money() < each then return done(L.SHOP_MERCH_MONEY) end
		local before = bagCount(w.id)
		NS.Call("BuyMerchantItem", w.i, 1)
		local waited = 0
		local function check()
			local got = bagCount(w.id) - before
			if got <= 0 and waited < 6 then
				waited = waited + 1
				return C_Timer.After(0.25, check)
			end
			local left = w.want - math.max(0, got)
			if got <= 0 or left <= 0 then return nextItem() end
			if got >= w.qty then
				-- Menge zaehlt in Paketen: ganze Pakete nachkaufen
				local calls = {}
				for _ = 1, math.ceil(left / w.qty) do calls[#calls + 1] = 1 end
				return buyRest(w, calls, w.price)
			end
			-- Menge zaehlt in Stueck: genau den Rest
			buyRest(w, chunks(left), each)
		end
		C_Timer.After(0.25, check)
	end
	nextItem()
end
local merchBtn = NS.MakeButton(shop, 120, 20)
merchBtn:SetPoint("RIGHT", auct, "LEFT", -4, 0)
merchBtn:SetScript("OnClick", function() buyAll() end)
merchBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.SHOP_MERCH_TIP, 1, 1, 1, true)
	local wants = merchWants()
	for _, w in ipairs(wants) do
		GameTooltip:AddDoubleLine(w.want .. "x " .. itemName(w.id), NS.Money(w.price / w.qty * w.want), 0.9, 0.9, 0.9, 1, 1, 1)
	end
	GameTooltip:Show()
end)
merchBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
merchBtn:Hide()
local bankBtn = NS.MakeButton(shop, 120, 20)
bankBtn:SetPoint("RIGHT", auct, "LEFT", -4, 0)
bankBtn:SetScript("OnClick", function() fromBank() end)
bankBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.SHOP_BANK_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
bankBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
bankBtn:Hide()

-- ein Knopf fuer alles am Briefkasten: aus der Post holen, dann allen Chars schicken (mehrere Briefe wenn noetig)
local sendAllBtn = NS.MakeButton(shop, 120, 20)
sendAllBtn:Hide()
local mailBtn = NS.MakeButton(shop, 120, 20)
mailBtn:SetPoint("RIGHT", auct, "LEFT", -4, 0)
mailBtn:SetScript("OnClick", function() fromMail() end)
mailBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.SHOP_MAIL_TIP, 1, 1, 1, true)
	local wants = mailWants()
	for id, n in pairs(wants) do
		GameTooltip:AddDoubleLine(itemName(id), L.SHOP_MAIL_HAS:format(math.min(n, mailCount(id)), mailCount(id)), 0.9, 0.9, 0.9, 0.7, 0.7, 0.7)
	end
	GameTooltip:Show()
end)
mailBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
mailBtn:Hide()
-- Briefkasten zu: Knopf gleich weg
local mailTick = 0
mailBtn:SetScript("OnUpdate", function(self, el)
	mailTick = mailTick + el
	if mailTick < 0.5 then return end
	mailTick = 0
	if not taking and not mailIsOpen() and NS.shopFake ~= "mail" then self:Hide() end
end)

------------------------------------------------------------
-- Herstellen: erst den Beruf oeffnen, ist er offen, stellt der gleiche Knopf her
------------------------------------------------------------
local canCraft
function canCraft(rid, line)
	if not line or not NS.WhoIndex then return false end
	local ok, idx = pcall(NS.WhoIndex, line)
	local who = ok and idx and idx[rid]
	local mine = NS.Short and NS.Short(me()) or me()
	for _, n in ipairs(who or {}) do
		if n == me() or (NS.Short and NS.Short(n) == mine) then return true end
	end
	return false
end
canCraftFwd = canCraft
local function profOpen(line)
	if not ProfessionsFrame or not ProfessionsFrame:IsShown() then
		if not TradeSkillFrame or not TradeSkillFrame:IsShown() then return false end
	end
	local base = NS.Call("C_TradeSkillUI.GetBaseProfessionInfo")
	return type(base) == "table" and base.professionID == line
end
local function craftClick(rid, line, n)
	if InCombatLockdown() then return end
	if profOpen(line) then
		if C_TradeSkillUI and C_TradeSkillUI.CraftRecipe then pcall(C_TradeSkillUI.CraftRecipe, rid, n) end
		return
	end
	if C_TradeSkillUI and C_TradeSkillUI.OpenRecipe then
		pcall(C_TradeSkillUI.OpenRecipe, rid)
	elseif C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill then
		pcall(C_TradeSkillUI.OpenTradeSkill, line)
	end
	-- Rezept auswaehlen, sobald das Fenster offen ist
	C_Timer.After(0.5, function()
		if profOpen(line) and C_TradeSkillUI.SetRecipeSelected then pcall(C_TradeSkillUI.SetRecipeSelected, rid) end
		if draw then draw() end
	end)
end

------------------------------------------------------------
-- An einen Twink schicken: stellt ein anderer eigener Char etwas her, legt ein Klick am Briefkasten alles,
-- was er dafuer braucht und in den Taschen liegt, in einen Brief und schickt ihn ab (mit Frage vorher)
------------------------------------------------------------
-- wer ein Rezept oben auf dem Zettel herstellt: ich, sonst der erste eigene Twink, der es kann
local function recMaker(rid, line)
	if canCraft(rid, line) then return me() end
	return line and ownMakers(rid, line)[1] or nil
end
-- Briefkasten offen (oder im Rundgang vorgespielt)
local function sendReady()
	return mailIsOpen() or NS.shopFake == "mail" or NS.shopFake == "send"
end
-- was der Twink braucht und in meinen Taschen liegt: { { id, n }, ... }
local function sendWants(who, raw)
	local p = plan()
	local need = {}
	local function addMats(rid, times)
		for _, m in ipairs(NS.RecipeMats(rid) or {}) do need[m.id] = (need[m.id] or 0) + m.count * times end
	end
	for _, st in ipairs(p.steps) do
		if st.who == who then addMats(st.rid, st.crafts) end
	end
	for _, x in ipairs(entries()) do
		local line = NS.LineOf(x.e.rid)
		-- hat ein Twink das fertige Item schon, wird nur der Rest hergestellt
		local pr = p.prod and p.prod[x.e.rid]
		local crafts = pr and pr.crafts or (x.e.n or 1)
		if recMaker(x.e.rid, line) == who and crafts > 0 then addMats(x.e.rid, crafts) end
	end
	-- was er selbst herstellt, muss nicht hin (dafuer zaehlen dessen Teile)
	for id in pairs(need) do
		local t = p.mats[id]
		if t and t.step and t.step.who == who then need[id] = nil end
	end
	local out, dbg = {}, {}
	for id, n0 in pairs(need) do
		local at = p.at[who] and p.at[who][id]
		local n = math.max(0, n0 - (at and at[1] or 0))
		local bags = NS.Stock(id)
		local give = raw and n or math.min(n, tonumber(bags) or 0)
		dbg[#dbg + 1] = n .. "x" .. id .. " T" .. tostring(bags)
		if give > 0 then out[#out + 1] = { id = id, n = give } end
	end
	table.sort(out, function(a, b) return a.id < b.id end)
	return out, table.concat(dbg, ", ")
end
-- Zurueckschicken: was fuer den Besteller hergestellt wurde und in meinen Taschen liegt
local function returnWants(who)
	local out = {}
	for id, n in pairs(NS.db and NS.db.shopReturn and NS.db.shopReturn[who] or {}) do
		local give = math.min(n, tonumber((NS.Stock(id))) or 0)
		if give > 0 then out[#out + 1] = { id = id, n = give } end
	end
	table.sort(out, function(a, b) return a.id < b.id end)
	return out, ""
end
-- An den Char schicken, der es auf seinem Zettel von mir braucht
local function pullItems(who)
	local p = NS.db and NS.db.shopPull and NS.db.shopPull[NS.Short(who)]
	return p and p[NS.Short(me())] or nil
end
local function pullWants(who)
	local out = {}
	for id, n in pairs(pullItems(who) or {}) do
		local give = math.min(n, tonumber((NS.Stock(id))) or 0)
		if give > 0 then out[#out + 1] = { id = id, n = give } end
	end
	table.sort(out, function(a, b) return a.id < b.id end)
	return out, ""
end
local function subPull(who, id, n)
	local items = pullItems(who)
	if not items or not items[id] then return end
	items[id] = items[id] - n
	if items[id] <= 0 then items[id] = nil end
end
------------------------------------------------------------
-- Hersteller aus der Gilde: pro Eintrag waehlbar (+ beim Namen). Beim Handeln mit ihm merkt sich der Zettel,
-- was ich ihm gegeben habe (db.shopGiven[Name][Item]), dann bleibt die Liste, wie sie ist. Gibt er das fertige
-- Item zurueck (im Handel oder per Post), ist der Eintrag erledigt und das Gegebene dafuer vergessen
------------------------------------------------------------
local GC = {}
-- wer aus der Gilde es kann (ohne eigene Chars), wer online ist zuerst
function GC.Clean(list)
	local out, seen = {}, {}
	for _, n in ipairs(list or {}) do
		local s = NS.Short(n)
		if type(s) == "string" and not seen[s] and not isMe(n) and not (NS.db.myChars and NS.db.myChars[n]) then
			seen[s] = true
			out[#out + 1] = n
		end
	end
	local on = {}
	for _, n in ipairs(out) do on[n] = NS.IsOnline and NS.IsOnline(n) or false end
	table.sort(out, function(a, b)
		if on[a] ~= on[b] then return on[a] end
		return a < b
	end)
	return out
end
function GC.RecWho(rid)
	local line = NS.LineOf(rid)
	if not line then return {} end
	local ok, idx = pcall(NS.WhoIndex, line)
	return GC.Clean(ok and idx and idx[rid] or {})
end
function GC.Get(kind, key)
	if kind == "rec" then
		local e = find(key)
		return e and e.gc
	end
	if kind == "mat" then return NS.db.matGc and NS.db.matGc[key] end
	return NS.db.consGc and NS.db.consGc[key]
end
function GC.Set(kind, key, name, quiet)
	if kind == "rec" then
		local e = find(key)
		if e then e.gc = name end
	elseif kind == "mat" then
		NS.db.matGc = NS.db.matGc or {}
		NS.db.matGc[key] = name
	else
		NS.db.consGc = NS.db.consGc or {}
		NS.db.consGc[key] = name
	end
	if not quiet then draw() end
end
-- was ich ihm gegeben habe, wieder vergessen (alles oder fuer so viele Herstellungen)
function GC.Forget(ps, mats, times)
	local g = NS.db.shopGiven and NS.db.shopGiven[ps]
	if not g then return end
	if mats then
		for _, m in ipairs(mats) do
			if g[m.id] then
				g[m.id] = g[m.id] - math.ceil(m.count * times)
				if g[m.id] <= 0 then g[m.id] = nil end
			end
		end
	end
	if not mats or not next(g) then NS.db.shopGiven[ps] = nil end
end
-- Handelspartner mit Nachnamen (UnitName gibt auf Forever nur den Vornamen, gespeichert ist der volle Name)
local function tradePartner()
	local n = NS.Call("GetUnitName", "NPC", true)
	if type(n) ~= "string" or n == "" then n = NS.Call("UnitName", "NPC") end
	return n
end
-- gleiche Person: voller Name gleich, oder einer der beiden hat nur den Vornamen
local function samePerson(a, b)
	a, b = NS.Short(a), NS.Short(b)
	if type(a) ~= "string" or type(b) ~= "string" then return false end
	if a == b then return true end
	if a:find(" ") and b:find(" ") then return false end
	return (a:match("^(%S+)") or a) == (b:match("^(%S+)") or b)
end
GC.SamePerson = samePerson
-- kommt es vom Hersteller: er selbst oder ein anderer Char von ihm
local function fromMaker(gc, who)
	return samePerson(gc, who) or samePerson(NS.MainOf(gc) or gc, NS.MainOf(who) or who)
end
-- alles, was er fuer mich herstellt: Mats minus was er schon hat. Mit open auch Consumables, die er
-- herstellen kann und fuer die noch niemand gewaehlt ist (Knopf am Handelsfenster)
function GC.NeedsFor(partner, open)
	local ps = NS.Short(partner)
	local need, names, wants = {}, {}, {}
	if not ps or not NS.db then return need, names, wants end
	local p = plan()
	for _, x in ipairs(entries()) do
		local e = x.e
		if e.gc and samePerson(e.gc, ps) then
			local line = NS.LineOf(e.rid)
			if not (line and recMaker(e.rid, line)) then
				local pr = p.prod and p.prod[e.rid]
				local crafts = pr and pr.crafts or (e.n or 1)
				if crafts > 0 then
					local mats, _, qMin = NS.RecipeMats(e.rid)
					for _, m in ipairs(mats or {}) do need[m.id] = (need[m.id] or 0) + m.count * crafts end
					names[#names + 1] = (NS.RecipeInfo(e.rid))
					wants[#wants + 1] = { name = names[#names], n = crafts * math.max(1, tonumber(qMin) or 1) }
				end
			end
		end
	end
	-- Material, das er fuer mich herstellt (herstellen lassen beim Material)
	for _, t in pairs(p.mats or {}) do
		local gc = (t.gmk or 0) > 0 and t.grid and NS.db.matGc and NS.db.matGc[t.id]
		if gc and samePerson(gc, ps) then
			for _, m in ipairs(NS.RecipeMats(t.grid) or {}) do need[m.id] = (need[m.id] or 0) + m.count * (t.gcr or 1) end
			names[#names + 1] = itemName(t.id)
			wants[#wants + 1] = { name = names[#names], n = t.gmk }
		end
	end
	for _, it in ipairs(p.cons or {}) do
		local gc = NS.db.consGc and NS.db.consGc[it.id]
		local his = gc and samePerson(gc, ps)
		for _, n in ipairs(open and not gc and it.rec and it.rec.who or {}) do
			if NS.Short(n) == ps then his = true end
		end
		if it.isMake and his and (it.makeN or 0) > 0 then
			for _, m in ipairs(it.rec.mats) do need[m.id] = (need[m.id] or 0) + m.count * it.makeN end
			names[#names + 1] = itemName(it.id)
			wants[#wants + 1] = { name = names[#names], n = it.makeN * math.max(1, it.rec.per or 1) }
		end
	end
	local g = NS.db.shopGiven and NS.db.shopGiven[ps] or {}
	for id, n in pairs(need) do
		n = n - (g[id] or 0)
		need[id] = n > 0 and n or nil
	end
	return need, names, wants
end
local function tradeOpen() return TradeFrame and TradeFrame:IsShown() or false end
-- Verzauberung auf meinem Item im untersten Feld (wird nicht gehandelt). Die Rueckgaben sind je nach
-- Spielversion anders sortiert: der Text der Verzauberung ist der Text nach Name und Bild
local function tradeEnchant()
	local r = { NS.Call("GetTradePlayerItemInfo", 7) }
	if type(r[1]) ~= "string" then return nil end
	for i = 3, 8 do
		local v = r[i]
		if type(v) == "string" and v ~= "" and not v:find("\\", 1, true) and v ~= r[1] then return v end
	end
	return nil
end
-- er hat mein Item im Handel verzaubert: passender Eintrag vom Zettel (Verzauberung ohne Item) ist erledigt
function GC.EnchantTraded(text, partner)
	if not NS.db or NS.demoWorld or NS.shopFake or type(text) ~= "string" then return end
	local function norm(s) return type(s) == "string" and s:lower():gsub("[%s%p]", "") or nil end
	local want = norm(text)
	local list = NS.db.shopList or {}
	for i = #list, 1, -1 do
		local e = list[i]
		local _, out = NS.RecipeMats(e.rid)
		local name = NS.RecipeInfo(e.rid)
		local n = norm(name)
		if not out and n and n ~= "" and (n == want or want:find(n, 1, true) or n:find(want, 1, true)) then
			if e.gc then GC.Forget(NS.Short(e.gc), (NS.RecipeMats(e.rid)), 1) end
			e.made = (e.made or 0) + 1
			print(NS.CHAT_PROF .. L.SHOP_ENCH_DONE:format(name))
			setCount(e.rid, (e.n or 1) - 1)
			return true
		end
	end
end
local function tradeSide(target)
	local out, free = {}, {}
	for i = 1, 6 do
		local link = NS.Call(target and "GetTradeTargetItemLink" or "GetTradePlayerItemLink", i)
		local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
		if id then
			local _, _, n = NS.Call(target and "GetTradeTargetItemInfo" or "GetTradePlayerItemInfo", i)
			out[id] = (out[id] or 0) + (tonumber(n) or 1)
		else
			free[#free + 1] = i
		end
	end
	return out, free
end
-- im offenen Handel: die Mats fuer alles einlegen, was dieser Spieler fuer mich herstellt
function GC.Fill(kind, key)
	if not tradeOpen() or InCombatLockdown() then
		print(NS.CHAT_PROF .. L.SHOP_GC_OPEN)
		return
	end
	local partner = tradePartner()
	if type(partner) ~= "string" or NS.Secret(partner) then return end
	-- noch niemand gewaehlt: der Handelspartner stellt es her
	if key and not GC.Get(kind, key) then GC.Set(kind, key, partner, true) end
	local need = GC.NeedsFor(partner)
	local inWin, free = tradeSide(false)
	local placed, left = 0, false
	for id, n in pairs(need) do
		local rest = n - (inWin[id] or 0)
		for _, b in ipairs(bagIds()) do
			for s = 1, numSlots(b) do
				if rest <= 0 or #free == 0 then break end
				local iid, cnt, locked = bagInfo(b, s)
				if iid == id and not locked and cnt and cnt > 0 then
					local t = table.remove(free, 1)
					if cnt <= rest then
						cAPI("PickupContainerItem", b, s)
						rest = rest - cnt
					else
						cAPI("SplitContainerItem", b, s, rest)
						rest = 0
					end
					ClickTradeButton(t)
					placed = placed + 1
				end
			end
		end
		if rest > 0 and #free == 0 then left = true end
	end
	ClearCursor()
	if left then
		print(NS.CHAT_PROF .. L.SHOP_GC_FULL)
	elseif placed == 0 then
		print(NS.CHAT_PROF .. L.SHOP_GC_NOTHING)
	end
	draw()
end
-- fertige Items sind da, im Handel oder aus der Post (mail): Eintraege erledigt, und kommt es vom Hersteller,
-- sind die Mats verbraucht, die ich ihm dafuer gegeben habe
function GC.Arrived(who, id, units, mail)
	local hit = false
	local list = NS.db and NS.db.shopList or {}
	for i = #list, 1, -1 do
		if units <= 0 then break end
		local e = list[i]
		local his = e.gc and fromMaker(e.gc, who)
		if e.gc and (mail or his) then
			local mats, outId, qMin = NS.RecipeMats(e.rid)
			if outId == id then
				local yield = math.max(1, tonumber(qMin) or 1)
				local done = math.min(e.n or 1, math.floor(units / yield))
				if done > 0 then
					units = units - done * yield
					if his then GC.Forget(NS.Short(e.gc), mats, done) end
					e.n = (e.n or 1) - done
					if e.n <= 0 then table.remove(list, i) end
					hit = true
				end
			end
		end
	end
	if units <= 0 then return hit end
	-- Consumables und Material, das er fuer mich herstellt. Das Rezept direkt holen: auf dem Zettel steht das
	-- Item nicht mehr, sobald nichts mehr fehlt
	local gc = NS.db.consGc and NS.db.consGc[id]
	if not (gc and fromMaker(gc, who)) then gc = NS.db.matGc and NS.db.matGc[id] end
	if gc and fromMaker(gc, who) then
		local rid = NS.RecipeFor(id)
		local mats, _, qMin
		if rid then mats, _, qMin = NS.RecipeMats(rid) end
		if mats and #mats > 0 then
			GC.Forget(NS.Short(gc), mats, units / math.max(1, tonumber(qMin) or 1))
			hit = true
		end
	else
		-- er gibt mir Mats zurueck
		local ps = NS.Short(who)
		local g = NS.db.shopGiven and NS.db.shopGiven[ps]
		if g and g[id] then
			GC.Forget(ps, { { id = id, count = units } }, 1)
			hit = true
		end
	end
	return hit
end
NS.ShopGcArrived = function(id, units, who)
	if GC.Arrived(who, id, units, true) and shop:IsShown() then draw() end
end
-- Handel fertig: was ich gegeben habe, zaehlt fuer seine Herstellungen, was ich bekommen habe, erledigt sie
function GC.Traded(partner, gave, got)
	if not NS.db or NS.demoWorld or NS.shopFake then return end
	local ps = NS.Short(partner)
	if type(ps) ~= "string" then return end
	local p = plan()
	-- noch niemand gewaehlt, er kann es und hat Mats dafuer bekommen: dann stellt er es her
	for _, x in ipairs(entries()) do
		local e = x.e
		local line = NS.LineOf(e.rid)
		if not e.gc and not (line and recMaker(e.rid, line)) then
			local can = false
			for _, n in ipairs(GC.RecWho(e.rid)) do if NS.Short(n) == ps then can = true end end
			if can then
				for _, m in ipairs(NS.RecipeMats(e.rid) or {}) do
					if gave[m.id] then e.gc = partner break end
				end
			end
		end
	end
	for _, it in ipairs(p.cons or {}) do
		if it.isMake and it.rec and not (NS.db.consGc and NS.db.consGc[it.id]) then
			local can = false
			for _, n in ipairs(it.rec.who or {}) do if NS.Short(n) == ps then can = true end end
			if can then
				for _, m in ipairs(it.rec.mats or {}) do
					if gave[m.id] then
						NS.db.consGc = NS.db.consGc or {}
						NS.db.consGc[it.id] = partner
						break
					end
				end
			end
		end
	end
	-- Material herstellen lassen, noch niemand gewaehlt: wer es kann und Zutaten bekommt, stellt es her
	for id, t in pairs(p.mats or {}) do
		if (t.gmk or 0) > 0 and t.grid and not (NS.db.matGc and NS.db.matGc[id]) then
			local can = false
			for _, n in ipairs(GC.RecWho(t.grid)) do if NS.Short(n) == ps then can = true end end
			if can then
				for _, m in ipairs(NS.RecipeMats(t.grid) or {}) do
					if gave[m.id] then
						NS.db.matGc = NS.db.matGc or {}
						NS.db.matGc[id] = partner
						break
					end
				end
			end
		end
	end
	-- zuerst das Fertige: damit sind die alten Mats verbraucht, die neuen gelten fuer den Rest
	local changed = false
	for id, n in pairs(got) do
		if GC.Arrived(partner, id, n) then changed = true end
	end
	local need = GC.NeedsFor(partner)
	for id, n in pairs(gave) do
		local take = math.min(n, need[id] or 0)
		if take > 0 then
			NS.db.shopGiven = NS.db.shopGiven or {}
			local g = NS.db.shopGiven[ps] or {}
			NS.db.shopGiven[ps] = g
			g[id] = (g[id] or 0) + take
			changed = true
		end
	end
	if changed then
		print(NS.CHAT_PROF .. L.SHOP_GC_NOTED:format(nameOf(partner)))
		if shop:IsShown() then draw() end
	end
end
-- fuer den Knopf am Handelsfenster (Tools): alles, was er fuer mich herstellt oder herstellen koennte
NS.ShopTradeNeeds = function(partner) return GC.NeedsFor(partner, true) end
do
	local gave, got, partner = {}, {}, nil
	local ench
	local ev2 = CreateFrame("Frame")
	for _, e in ipairs({ "TRADE_SHOW", "TRADE_CLOSED", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_ACCEPT_UPDATE" }) do
		pcall(ev2.RegisterEvent, ev2, e)
	end
	ev2:SetScript("OnEvent", function(_, event, a, b)
		if event == "TRADE_SHOW" then
			partner = tradePartner()
			gave, got, ench = {}, {}, nil
			-- "Handel abgeschlossen" kommt als Info Meldung: nur waehrend dem Handel zuhoeren
			pcall(ev2.RegisterEvent, ev2, "UI_INFO_MESSAGE")
			if shop:IsShown() then draw() end
		elseif event == "TRADE_CLOSED" then
			C_Timer.After(3, function()
				if not tradeOpen() then pcall(ev2.UnregisterEvent, ev2, "UI_INFO_MESSAGE") end
			end)
			C_Timer.After(0.3, function() if shop:IsShown() then draw() end end)
		elseif event == "UI_INFO_MESSAGE" then
			local msg = type(b) == "string" and b or a
			if msg == ERR_TRADE_COMPLETE and type(partner) == "string" and not NS.Secret(partner) then
				local g1, g2, en = gave, got, ench
				gave, got, ench = {}, {}, nil
				pcall(GC.Traded, partner, g1, g2)
				-- er hat mein Item im untersten Feld verzaubert
				if en then pcall(GC.EnchantTraded, en, partner) end
			end
		elseif tradeOpen() then
			-- was gerade im Handel liegt (beim Abschliessen ist das Fenster schon leer)
			gave = tradeSide(false)
			got = tradeSide(true)
			ench = tradeEnchant() or ench
		end
	end)
end
-- von Hand eintragen: er hat schon alles, was er fuer mich braucht (zb selbst verschickt)
function GC.GiveAll(who)
	local ps = NS.Short(who)
	if type(ps) ~= "string" or NS.demoWorld or NS.shopFake then return end
	NS.db.shopGiven = NS.db.shopGiven or {}
	local g = NS.db.shopGiven[ps] or {}
	for id, n in pairs((GC.NeedsFor(who))) do g[id] = (g[id] or 0) + n end
	if next(g) then
		NS.db.shopGiven[ps] = g
		print(NS.CHAT_PROF .. L.SHOP_GC_NOTED:format(nameOf(who)))
	end
	draw()
end
-- kleines Menue: wer aus der Gilde herstellt
local gcMenu
function GC.Menu(anchor, names, cur, pick)
	if not gcMenu then
		gcMenu = CreateFrame("Frame", "KeineZeitGPShopGc", UIParent, "BackdropTemplate")
		-- ueber dem Zettel: der ist selbst DIALOG und kommt beim Klick nach vorne
		gcMenu:SetFrameStrata("FULLSCREEN_DIALOG")
		gcMenu:SetToplevel(true)
		gcMenu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
		gcMenu:SetBackdropColor(0.06, 0.06, 0.06, 0.96)
		gcMenu:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
		gcMenu:EnableMouse(true)
		gcMenu:Hide()
		gcMenu.rows = {}
		gcMenu.head = gcMenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		gcMenu.head:SetPoint("TOPLEFT", 8, -6)
		tinsert(UISpecialFrames, "KeineZeitGPShopGc")
		shop:HookScript("OnHide", function() gcMenu:Hide() end)
	end
	if gcMenu:IsShown() and gcMenu.anchor == anchor then
		gcMenu:Hide()
		return
	end
	gcMenu.anchor = anchor
	gcMenu.head:SetText(L.SHOP_GC_HEAD)
	local items = {}
	for i = 1, math.min(15, #names) do items[#items + 1] = names[i] end
	if cur then items[#items + 1] = "*" end
	-- er hat noch Mats von mir: hier vergessen (geht auch mit Rechtsklick auf das +)
	local has = cur and NS.db.shopGiven and NS.db.shopGiven[NS.Short(cur)]
	if has and next(has) then items[#items + 1] = "-" end
	items[#items + 1] = false
	local w = math.max(150, (gcMenu.head:GetStringWidth() or 0) + 16)
	for i, n in ipairs(items) do
		local r = gcMenu.rows[i]
		if not r then
			r = CreateFrame("Button", nil, gcMenu)
			r:SetHeight(16)
			r.t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			r.t:SetPoint("LEFT", 4, 0)
			local hl = r:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(1, 1, 1, 0.1)
			gcMenu.rows[i] = r
		end
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 4, -20 - (i - 1) * 16)
		r:SetPoint("RIGHT", -4, 0)
		if n == "*" then
			r.t:SetText(L.SHOP_GC_ALL:format(nameOf(cur)))
			r.t:SetTextColor(1, 0.82, 0)
		elseif n == "-" then
			r.t:SetText(L.SHOP_GC_EMPTY:format(nameOf(cur)))
			r.t:SetTextColor(1, 0.82, 0)
		elseif n then
			local on = NS.IsOnline and NS.IsOnline(n)
			local mark = (cur and NS.Short(cur) == NS.Short(n)) and "|cffffd100> |r" or ""
			r.t:SetText(mark .. nameOf(n))
			if on then r.t:SetTextColor(0.4, 1, 0.6) else r.t:SetTextColor(0.6, 0.6, 0.6) end
		else
			r.t:SetText(L.SHOP_GC_NONE)
			r.t:SetTextColor(0.8, 0.8, 0.8)
		end
		w = math.max(w, (r.t:GetStringWidth() or 0) + 16)
		r:SetScript("OnClick", function()
			gcMenu:Hide()
			if n == "*" then GC.GiveAll(cur) return end
			if n == "-" then GC.Forget(NS.Short(cur)) draw() return end
			pick(n or nil)
		end)
		r:Show()
	end
	for i = #items + 1, #gcMenu.rows do gcMenu.rows[i]:Hide() end
	gcMenu:SetSize(w, 26 + #items * 16)
	gcMenu:ClearAllPoints()
	gcMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	gcMenu:SetFrameLevel((shop:GetFrameLevel() or 1) + 50)
	gcMenu:Show()
	gcMenu:Raise()
	NS.Pin(gcMenu)
end
-- das + hinter dem Namen: Klick waehlt, Rechtsklick vergisst, was er schon bekommen hat
function GC.PlusBtn(r, kind, key, names)
	r.xb = r.xb or {}
	local b = r.xb.gcPlus
	if not b then
		b = CreateFrame("Button", nil, r)
		b:SetSize(16, 16)
		b.t = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		b.t:SetPoint("CENTER")
		b.t:SetText("|cff66ff99+|r")
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnLeave", function(self) self.t:SetAlpha(1) GameTooltip:Hide() end)
		r.xb.gcPlus = b
	end
	local w = r.text.GetUnboundedStringWidth and r.text:GetUnboundedStringWidth() or r.text:GetStringWidth() or 0
	w = math.min(w, (r.text:GetWidth() or w))
	b:ClearAllPoints()
	b:SetPoint("LEFT", r.text, "LEFT", w + 2, 0)
	local cur = GC.Get(kind, key)
	b:SetScript("OnClick", function(self, btn)
		if btn == "RightButton" then
			if cur then GC.Forget(NS.Short(cur)) draw() end
			return
		end
		GC.Menu(self, names, cur, function(n) GC.Set(kind, key, n) end)
	end)
	b:SetScript("OnEnter", function(self)
		self.t:SetAlpha(0.7)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L.SHOP_GC_TIP, 1, 1, 1, true)
		local g = cur and NS.db.shopGiven and NS.db.shopGiven[NS.Short(cur)]
		if g and next(g) then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(L.SHOP_GC_HAS:format(nameOf(cur)), 0.4, 1, 0.6)
			for id, n in pairs(g) do GameTooltip:AddLine(n .. "x " .. itemName(id), 0.85, 0.85, 0.85) end
			GameTooltip:AddLine(L.SHOP_GC_RESET, 0.6, 0.8, 1, true)
		end
		GameTooltip:Show()
	end)
	b:Show()
end
-- Handeln Knopf in einer Zeile
function GC.TradeBtn(b, kind, key)
	b:Enable()
	b:SetAlpha(tradeOpen() and 1 or 0.45)
	b:SetScript("OnClick", function() GC.Fill(kind, key) end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L.SHOP_GC_TRADE_TIP, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
-- Gegebenes vergessen, wenn er fuer mich nichts mehr herstellt (Zettel leer, anders gewaehlt)
function GC.Tidy(p)
	local g = NS.db and NS.db.shopGiven
	if not g or not (NS.Tools and NS.Tools.Consumables) then return end
	local used = {}
	for _, x in ipairs(entries()) do
		if x.e.gc then used[NS.Short(x.e.gc)] = true end
	end
	for _, it in ipairs(p.cons or {}) do
		local gc = NS.db.consGc and NS.db.consGc[it.id]
		if gc and it.isMake and (it.makeN or 0) > 0 then used[NS.Short(gc)] = true end
	end
	for id, t in pairs(p.mats or {}) do
		local gc = NS.db.matGc and NS.db.matGc[id]
		if gc and (t.gmk or 0) > 0 then used[NS.Short(gc)] = true end
	end
	-- Nicht sofort: auf einem anderen Char, gleich nach dem Einloggen oder wenn ein Preis kippt, fehlt der
	-- Auftrag nur kurz. Erst wenn er 14 Tage lang nirgends mehr auftaucht, ist es wirklich vorbei
	NS.db.shopGivenT = NS.db.shopGivenT or {}
	local seen, now = NS.db.shopGivenT, time()
	for ps in pairs(g) do
		if used[ps] or not seen[ps] then
			seen[ps] = now
		elseif now - seen[ps] > 14 * 86400 then
			g[ps], seen[ps] = nil, nil
		end
	end
	for ps in pairs(seen) do
		if not g[ps] then seen[ps] = nil end
	end
end
local MAXATT = ATTACHMENTS_MAX_SEND or 12
-- legt die Sachen in den Brief und schickt ihn ab. Alles im selben Klick, das Spiel will es so
-- ist ein Anhang Platz belegt (das Spiel liefert je nach Version verschieden)
local function attSlotUsed(i)
	if HasSendMailItem then return HasSendMailItem(i) == true end
	local link = GetSendMailItemLink and GetSendMailItemLink(i)
	if type(link) == "string" and link ~= "" then return true end
	local name, id = GetSendMailItem and GetSendMailItem(i)
	return (type(name) == "string" and name ~= "") or (type(id) == "number" and id > 0)
end
-- freie Taschen Plaetze, normale Taschen zuerst (in die Reagenzientasche passen nur Reagenzien)
local function freeSlots()
	local out, reagent = {}, {}
	local normal = NUM_BAG_SLOTS or 4
	for _, b in ipairs(bagIds()) do
		for sl = 1, numSlots(b) do
			if not bagInfo(b, sl) then
				if b <= normal then out[#out + 1] = { b, sl } else reagent[#reagent + 1] = { b, sl } end
			end
		end
	end
	for _, x in ipairs(reagent) do out[#out + 1] = x end
	return out
end
local function usedAtt()
	local n = 0
	for i = 1, MAXATT do if attSlotUsed(i) then n = n + 1 end end
	return n
end
-- Ablauf wie von Hand: zuerst Stapel auf die genaue Menge teilen (in einen freien Platz), warten bis das
-- Spiel fertig ist, dann ganze Stapel in den Brief legen, pruefen, erst dann abschicken
local sending = false
local sentInfo  -- { an, Anzahl }: gemeldet wird erst, wenn das Spiel den Versand bestaetigt
local gcPrep  -- vorbereiteter Brief an einen Hersteller aus der Gilde: zaehlt erst, wenn er wirklich weg ist
local function sendNow(who, list, ret, after, prep)
	local function stop() if after then after(false) end end
	if sending or not mailIsOpen() or InCombatLockdown() then return stop() end
	-- ein Brief ist noch unterwegs (Spiel hat noch nicht bestaetigt): nicht doppelt schicken
	if sentInfo then
		print(NS.CHAT_PROF .. L.SHOP_SEND_WAIT)
		return stop()
	end
	if not ClickSendMailItemButton then
		print(NS.CHAT_PROF .. L.SHOP_SEND_NOAPI)
		return stop()
	end
	-- normales Briefkasten Fenster: auf Senden wechseln, dort landen die Anhaenge
	if MailFrame and MailFrame:IsShown() and SendMailFrame and not SendMailFrame:IsShown() and MailFrameTab_OnClick then
		pcall(MailFrameTab_OnClick, MailFrameTab2, 2)
	end
	local room = MAXATT - usedAtt()
	local free = freeSlots()
	local stacks, waitFor, rest, noRoom = {}, {}, false, false
	for _, w in ipairs(list) do
		local left = w.n
		for _, b in ipairs(bagIds()) do
			for sl = 1, numSlots(b) do
				if left <= 0 then break end
				local id, cnt, locked = bagInfo(b, sl)
				if id == w.id and cnt and cnt > 0 and not locked then
					if #stacks >= room then rest = true break end
					if cnt <= left then
						stacks[#stacks + 1] = { b, sl }
						left = left - cnt
					else
						-- nur ein Teil: spaeter abteilen in einen freien Platz (einer nach dem anderen)
						local dst = table.remove(free, 1)
						if not dst then noRoom = true break end
						stacks[#stacks + 1] = { dst[1], dst[2] }
						waitFor[#waitFor + 1] = { dst[1], dst[2], w.id, b, sl, left }
						left = 0
					end
				end
			end
			if rest or noRoom then break end
		end
		if rest or noRoom then break end
	end
	if #stacks == 0 then
		print(NS.CHAT_PROF .. (noRoom and L.SHOP_SEND_NOROOM or L.SHOP_SEND_NONE))
		return stop()
	end
	sending = true
	local tries = 0
	local function finish(msg)
		sending = false
		if msg then
			print(NS.CHAT_PROF .. msg)
			stop()
		end
		if draw then draw() end
	end
	local function send()
		if not mailIsOpen() then return finish(L.SHOP_SEND_CLOSED) end
		local n = usedAtt()
		if n == 0 then return finish(L.SHOP_SEND_FAIL2) end
		-- auf Forever braucht die Post den vollen Namen mit Nachnamen (ohne Realm)
		local to = NS.Short(who) or who
		-- was im Brief liegt, merken: nach dem Versand zaehlt es als geschickt
		local items = {}
		for i = 1, MAXATT do
			local _, iid, _, cnt = GetSendMailItem(i)
			if type(iid) ~= "number" then
				local link = GetSendMailItemLink and GetSendMailItemLink(i)
				iid = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
			end
			if iid then items[iid] = (items[iid] or 0) + (tonumber(cnt) or 1) end
		end
		-- nur vorbereiten: Empfaenger und Betreff eintragen, abschicken macht der Spieler selbst
		if prep then
			if SendMailNameEditBox then SendMailNameEditBox:SetText(to) end
			if SendMailSubjectEditBox then SendMailSubjectEditBox:SetText(prep.subj or L.SHOP_SEND_SUBJ) end
			local body = SendMailBodyEditBox or (MailEditBox and MailEditBox.GetEditBox and MailEditBox:GetEditBox())
			if body and prep.body then body:SetText(prep.body) end
			gcPrep = { to = to, who = who }
			finish()
			print(NS.CHAT_PROF .. L.SHOP_PREP_DONE:format(nameOf(who), prep.part or 1, prep.parts or 1))
			if rest or noRoom then print(NS.CHAT_PROF .. L.SHOP_PREP_MORE) end
			return
		end
		local info = { to, n, who = who, items = items, ret = ret, after = after }
		sentInfo = info
		SendMail(to, L.SHOP_SEND_SUBJ, "")
		-- kommt keine Bestaetigung, nach 15 Sekunden wieder freigeben
		C_Timer.After(15, function()
			if sentInfo == info then
				sentInfo = nil
				if after then after(false) end
			end
		end)
		finish()
		if rest or noRoom then print(NS.CHAT_PROF .. L.SHOP_SEND_MORE) end
	end
	-- einer nach dem anderen in den Brief, jeder in einen eigenen Platz. Das Spiel meldet einen Platz erst
	-- etwas spaeter als belegt: darum selber mitzaehlen, sonst landet der naechste auf demselben Platz
	local function attach()
		local taken, idx = {}, 0
		for i = 1, MAXATT do if attSlotUsed(i) then taken[i] = true end end
		local function one()
			if not mailIsOpen() then return finish(L.SHOP_SEND_CLOSED) end
			idx = idx + 1
			local st = stacks[idx]
			if not st then return C_Timer.After(0.4, send) end
			local id, cnt, locked = bagInfo(st[1], st[2])
			if id and not locked then
				local at
				for i = 1, MAXATT do
					if not taken[i] and not attSlotUsed(i) then at = i break end
				end
				if not at then
					rest = true
					return C_Timer.After(0.4, send)
				end
				taken[at] = true
				cAPI("PickupContainerItem", st[1], st[2])
				ClickSendMailItemButton(at)
				ClearCursor()
			end
			C_Timer.After(0.15, one)
		end
		one()
	end
	-- abteilen, einer nach dem anderen: teilen, in den freien Platz legen, warten bis er fertig dort liegt
	local si = 0
	local function nextSplit()
		si = si + 1
		local x = waitFor[si]
		if not x then return attach() end
		cAPI("SplitContainerItem", x[4], x[5], x[6])
		cAPI("PickupContainerItem", x[1], x[2])
		ClearCursor()
		tries = 0
		local function waitOne()
			tries = tries + 1
			local id, cnt, locked = bagInfo(x[1], x[2])
			if id == x[3] and not locked then return nextSplit() end
			if tries > 20 then return finish(L.SHOP_SEND_SPLIT) end
			C_Timer.After(0.2, waitOne)
		end
		C_Timer.After(0.2, waitOne)
	end
	nextSplit()
end
------------------------------------------------------------
-- Brief vorbereiten fuer einen Hersteller aus der Gilde: legt seine Mats in den Brief (12 Plaetze, sonst
-- Teil 1/2 ...), traegt Name und Betreff ein. Abschicken macht der Spieler. Erst wenn der Brief weg ist,
-- zaehlt es wie beim Handeln als gegeben ("liegt bei ...")
------------------------------------------------------------
local gcMailBtn = NS.MakeButton(shop, 130, 20)
gcMailBtn:Hide()
local gcParts = {}  -- Name -> { done, total }
-- Hersteller aus der Gilde, denen ich noch Mats geben muss
function GC.MailWho()
	local seen, out = {}, {}
	local function add(n)
		if type(n) == "string" and not seen[NS.Short(n)] then
			seen[NS.Short(n)] = true
			if next((GC.NeedsFor(n))) then out[#out + 1] = n end
		end
	end
	for _, x in ipairs(entries()) do add(x.e.gc) end
	for _, n in pairs(NS.db and NS.db.consGc or {}) do add(n) end
	for _, n in pairs(NS.db and NS.db.matGc or {}) do add(n) end
	table.sort(out)
	return out
end
-- wie viele Stapel braucht es in den Taschen (fuer Teil x von y)
local function stacksFor(list)
	local n = 0
	for _, w in ipairs(list) do
		local left = w.n
		for _, b in ipairs(bagIds()) do
			for sl = 1, numSlots(b) do
				if left <= 0 then break end
				local id, cnt = bagInfo(b, sl)
				if id == w.id and cnt and cnt > 0 then
					n = n + 1
					left = left - cnt
				end
			end
		end
	end
	return n
end
function GC.PrepMail(who)
	if not mailIsOpen() or InCombatLockdown() then return end
	-- liegt schon etwas im Brief: erst abschicken oder leeren, sonst kommt es doppelt hinein
	if usedAtt() > 0 then
		print(NS.CHAT_PROF .. L.SHOP_PREP_BUSY)
		return
	end
	local need, names, wants = GC.NeedsFor(who)
	local list = {}
	for id, n in pairs(need) do
		local have = math.min(n, tonumber((NS.Stock(id))) or 0)
		if have > 0 then list[#list + 1] = { id = id, n = have } end
	end
	table.sort(list, function(a, b) return a.id < b.id end)
	if #list == 0 then
		print(NS.CHAT_PROF .. L.SHOP_SEND_NONE)
		return
	end
	local key = NS.Short(who)
	local total = math.max(1, math.ceil(stacksFor(list) / MAXATT))
	local pc = gcParts[key]
	if not pc then
		pc = { done = 0, total = total }
		gcParts[key] = pc
	end
	pc.total = math.max(total + pc.done, pc.total)
	local part = math.min(pc.done + 1, pc.total)
	local what = table.concat(names, ", ")
	if #what > 40 then what = what:sub(1, 37) .. "..." end
	local subj = L.SHOP_PREP_SUBJ:format(what) .. (pc.total > 1 and (" " .. part .. "/" .. pc.total) or "")
	-- im Brief steht, was ich von ihm will (zb Elixier des Mungos 17x)
	-- erste und letzte Zeile aus den Einstellungen, %s wird der Name
	local o = NS.db.opts
	local hi = type(o.mailHi) == "string" and o.mailHi ~= "" and o.mailHi or L.SHOP_PREP_HI
	local lines = { (hi:gsub("%%s", function() return nameOf(who) end)) }
	for _, w in ipairs(wants) do lines[#lines + 1] = w.name .. " " .. w.n .. "x" end
	if pc.total > 1 then lines[#lines + 1] = L.SHOP_PREP_PART:format(part, pc.total) end
	lines[#lines + 1] = type(o.mailBye) == "string" and o.mailBye ~= "" and o.mailBye or L.SHOP_PREP_BYE
	sendNow(who, list, nil, nil, { subj = subj, part = part, parts = pc.total, body = table.concat(lines, "\n") })
end
gcMailBtn:SetScript("OnClick", function(self)
	local who = GC.MailWho()
	if #who == 1 then return GC.PrepMail(who[1]) end
	GC.Menu(self, who, nil, function(n) if n then GC.PrepMail(n) end end)
end)
gcMailBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.SHOP_PREP_TIP, 1, 1, 1, true)
	for _, n in ipairs(GC.MailWho()) do
		local need = GC.NeedsFor(n)
		GameTooltip:AddLine(nameOf(n), 0.4, 0.75, 1)
		for id, c in pairs(need) do GameTooltip:AddDoubleLine("  " .. itemName(id), c, 0.9, 0.9, 0.9, 0.9, 0.9, 0.9) end
	end
	GameTooltip:Show()
end)
gcMailBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
-- der Spieler schickt den Brief selbst ab: jetzt merken, was drin liegt
if hooksecurefunc then
	hooksecurefunc("SendMail", function(to)
		if not gcPrep or sentInfo then return end
		if type(to) ~= "string" or not samePerson(to, gcPrep.to) then
			gcPrep = nil
			return
		end
		local items = {}
		for i = 1, MAXATT do
			local _, iid, _, cnt = GetSendMailItem(i)
			if type(iid) ~= "number" then
				local link = GetSendMailItemLink and GetSendMailItemLink(i)
				iid = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
			end
			if iid then items[iid] = (items[iid] or 0) + (tonumber(cnt) or 1) end
		end
		gcPrep.items, gcPrep.armed = items, true
	end)
end
NS.ShopGcMailBtn = gcMailBtn
function GC.MailSent(ok)
	local x = gcPrep
	if not x or not x.armed then return end
	gcPrep = nil
	if not ok then return end
	local pc = gcParts[NS.Short(x.who)]
	if pc then pc.done = pc.done + 1 end
	GC.Traded(x.who, x.items or {}, {})
	if not next((GC.NeedsFor(x.who))) then gcParts[NS.Short(x.who)] = nil end
	if draw then draw() end
end

-- alles fuer einen Char zusammen (damit es ein Brief wird): was er herstellt, was er bei mir bestellt hat,
-- was ich fuer ihn hergestellt habe. id -> Anzahl
-- fertige Items, die ich fuer eine Bestellung von "who" schon habe (die geht dann mit): id -> Anzahl
local function ordersFor(who)
	local out = {}
	local p = plan()
	for _, x in ipairs(entries()) do
		local pr = p.prod and p.prod[x.e.rid]
		if x.e.by and NS.Short(x.e.by) == NS.Short(who) and pr and (pr.own or 0) > 0 then
			out[pr.out] = (out[pr.out] or 0) + pr.own
		end
	end
	return out
end
local function allNeed(who)
	local need = {}
	for _, w in ipairs(sendWants(who, true)) do need[w.id] = (need[w.id] or 0) + w.n end
	for id, n in pairs(NS.db and NS.db.shopReturn and NS.db.shopReturn[who] or {}) do need[id] = (need[id] or 0) + n end
	-- bestellte fertige Items, die ich schon habe: nicht doppelt mit dem, was er von mir will
	local ord = ordersFor(who)
	for id, n in pairs(pullItems(who) or {}) do
		if not ord[id] then need[id] = (need[id] or 0) + n end
	end
	for id, n in pairs(ord) do need[id] = math.max(need[id] or 0, n) end
	return need
end
local allWants
function NS.ShopSendNow(who)
	local list = allWants(who)
	if #list == 0 then
		print(NS.CHAT_PROF .. L.SHOP_SEND_NONE)
		return
	end
	sendNow(who, list)
end
function allWants(who)
	local out = {}
	for id, n in pairs(allNeed(who)) do
		local give = math.min(n, tonumber((NS.Stock(id))) or 0)
		if give > 0 then out[#out + 1] = { id = id, n = give } end
	end
	table.sort(out, function(a, b) return a.id < b.id end)
	return out, ""
end
-- erst herstellen, dann schicken: stelle ich noch etwas her, das dieser Char bestellt hat? Rezept Name oder nil
local function craftFirst(who)
	local p = plan()
	for _, x in ipairs(entries()) do
		local pr = p.prod and p.prod[x.e.rid]
		local crafts = pr and pr.crafts or (x.e.n or 1)
		if crafts > 0 and x.e.by and NS.Short(x.e.by) == NS.Short(who) and canCraft(x.e.rid, NS.LineOf(x.e.rid)) then
			return (NS.RecipeInfo(x.e.rid))
		end
	end
end
local function sendClick(who, ret, mailDone)
	-- im Rundgang nur vorgespielt
	if NS.shopFake then return end
	-- Reihenfolge wie von Hand: liegt etwas davon in der eigenen Post, zuerst aus der Post holen
	if not mailDone and mailIsOpen() then
		local need = allNeed(who)
		local only, any = {}, false
		for id, n in pairs(need) do
			local bags = tonumber((NS.Stock(id))) or 0
			if bags < n and mailCount(id) > 0 then
				only[id] = n - bags
				any = true
			end
		end
		if any then
			print(NS.CHAT_PROF .. L.SHOP_SEND_MAILFIRST)
			fromMail(only, function() sendClick(who, ret, true) end)
			return
		end
	end
	local list, dbg = allWants(who)
	if #list == 0 then
		-- mit Angaben, was gesucht wurde (hilft beim Testen)
		print(NS.CHAT_PROF .. L.SHOP_SEND_NONE .. " |cff808080(" .. tostring(who) .. ": " .. (dbg ~= "" and dbg or L.SHOP_SEND_NOWANT) .. ")|r")
		return
	end
	local n = math.min(#list, MAXATT)
	local name = nameOf(who)
	-- beim Ja frisch rechnen: inzwischen kann schon ein Brief raus sein
	NS.Ask(L.SHOP_SEND_ASK:format(n, name), function() if NS.ShopSendNow then NS.ShopSendNow(who) end end)
end
-- Knopf "An X" oder grau "auf X" fuer einen Twink
-- Knopf Schrift faerben (und die normale Farbe zurueck)
local function btnColor(cb, r, g, b)
	local fs = cb.GetFontString and cb:GetFontString()
	if not fs then return end
	if not cb.kzCol then cb.kzCol = { fs:GetTextColor() } end
	if r then fs:SetTextColor(r, g, b) else fs:SetTextColor(unpack(cb.kzCol)) end
end
local function twinkButton(cb, who, offText, offTip)
	local name = nameOf(who)
	btnColor(cb)
	-- alles fuer ihn ist geschickt: gruen "geschickt"
	local left, anySent = 0, false
	for _, n in pairs(allNeed(who)) do left = left + n end
	for _ in pairs(NS.db and NS.db.shopSent and NS.db.shopSent[who] or {}) do anySent = true end
	if left == 0 and anySent then
		cb:SetText(L.SHOP_SENT_BTN)
		btnColor(cb, 0.3, 1, 0.3)
		cb:Disable()
		cb:SetAlpha(1)
		cb:SetScript("OnClick", nil)
		if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
		cb:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L.SHOP_SENT_BTN_TIP:format(name), 1, 1, 1, true)
			GameTooltip:Show()
		end)
		cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return
	end
	local first = sendReady() and craftFirst(who)
	if first then
		-- zuerst herstellen, dann alles in einem Brief
		cb:SetText(L.SHOP_CRAFT_FIRST)
		cb:Disable()
		cb:SetAlpha(0.55)
		cb:SetScript("OnClick", nil)
		if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
		cb:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L.SHOP_CRAFT_FIRST_TIP:format(first, name), 1, 1, 1, true)
			GameTooltip:Show()
		end)
		cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	elseif sendReady() and (left > 0 or NS.shopFake) then
		-- nur Anzeige: geschickt wird mit dem einen Knopf oben (Alles schicken)
		cb:SetText(L.SHOP_SEND:format(name))
		btnColor(cb, 0.85, 0.6, 1)
		cb:Disable()
		cb:SetAlpha(1)
		cb:SetScript("OnClick", nil)
		if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
		cb:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L.SHOP_SEND_TIP:format(name), 1, 1, 1, true)
			for _, w in ipairs(allWants(who)) do
				GameTooltip:AddLine(w.n .. "x " .. NS.ItemName(w.id), 0.8, 0.8, 0.8)
			end
			GameTooltip:Show()
		end)
		cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	else
		cb:SetText(offText or L.SHOP_ON_CHAR:format(name))
		cb:Disable()
		cb:SetAlpha(0.55)
		cb:SetScript("OnClick", nil)
		if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
		cb:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine((offTip or L.SHOP_ON_CHAR_TIP):format(name), 1, 1, 1, true)
			GameTooltip:Show()
		end)
		cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
end

------------------------------------------------------------
-- Alles schicken: alle eigenen Chars, die etwas von diesem Char brauchen
------------------------------------------------------------
local function recipients()
	local set = {}
	local function addWho(n)
		if n and not isMe(n) then set[NS.Short(n)] = n end
	end
	for _, x in ipairs(entries()) do
		addWho(recMaker(x.e.rid, NS.LineOf(x.e.rid)))
		addWho(x.e.by)
	end
	local p = plan()
	for _, st in ipairs(p.steps or {}) do addWho(st.who) end
	for who in pairs(NS.db and NS.db.shopPull or {}) do addWho(who) end
	for who in pairs(NS.db and NS.db.shopReturn or {}) do addWho(who) end
	local out = {}
	for _, full in pairs(set) do
		-- was davon ich in Taschen oder Post habe
		local n = 0
		for id, want in pairs(allNeed(full)) do
			local bags = tonumber((NS.Stock(id))) or 0
			if math.min(want, bags + mailCount(id)) > 0 then n = n + 1 end
		end
		if n > 0 then out[#out + 1] = { who = full, n = n, first = craftFirst(full) } end
	end
	table.sort(out, function(a, b) return a.who < b.who end)
	return out
end
local sendingAll = false
local function sendAll()
	if sendingAll or NS.shopFake then return end
	local todo = {}
	for _, r in ipairs(recipients()) do
		if not r.first then todo[#todo + 1] = r.who end
	end
	if #todo == 0 then return end
	sendingAll = true
	local function done(msg)
		sendingAll = false
		if msg then print(NS.CHAT_PROF .. msg) end
		if draw then draw() end
	end
	local i, letters, lastLeft = 0, 0, nil
	local function nextWho()
		i, letters, lastLeft = i + 1, 0, nil
		local who = todo[i]
		if not who then return done(L.SHOP_SENDALL_DONE) end
		local function oneLetter()
			if not mailIsOpen() then return done(L.SHOP_SEND_CLOSED) end
			local list = allWants(who)
			local left = 0
			for _, w in ipairs(list) do left = left + w.n end
			-- nichts mehr, oder es wird nicht weniger (dann lieber aufhoeren als endlos schicken)
			if #list == 0 or letters >= 5 or (lastLeft and left >= lastLeft) then return nextWho() end
			lastLeft, letters = left, letters + 1
			sendNow(who, list, nil, function(ok)
				if ok then oneLetter() else done() end
			end)
		end
		oneLetter()
	end
	-- zuerst aus der Post holen, was fuer die anderen gebraucht wird
	local only, any = {}, false
	for _, who in ipairs(todo) do
		for id, want in pairs(allNeed(who)) do
			local bags = tonumber((NS.Stock(id))) or 0
			if bags < want and mailCount(id) > 0 then
				only[id] = math.max(only[id] or 0, want - bags)
				any = true
			end
		end
	end
	if any then
		fromMail(only, nextWho)
	else
		nextWho()
	end
end
sendAllBtn:SetScript("OnClick", function()
	if NS.shopFake then return end
	local lines = {}
	for _, r in ipairs(recipients()) do
		if not r.first then lines[#lines + 1] = L.SHOP_SENDALL_LINE:format(nameOf(r.who), r.n) end
	end
	if #lines == 0 then return end
	NS.Ask(L.SHOP_SENDALL_ASK .. "\n" .. table.concat(lines, "\n"), function() sendAll() end)
end)
sendAllBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.SHOP_SENDALL_TIP, 1, 1, 1, true)
	for _, r in ipairs(recipients()) do
		if r.first then
			GameTooltip:AddLine(L.SHOP_SENDALL_FIRST:format(nameOf(r.who), r.first), 1, 0.7, 0.3, true)
		else
			GameTooltip:AddLine(L.SHOP_SENDALL_LINE:format(nameOf(r.who), r.n), 0.85, 0.6, 1)
		end
	end
	GameTooltip:Show()
end)
sendAllBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- kleiner lila Hinweis "auf Twinks [+]" in der zweiten Zeile: Klick klappt die Liste der Twinks auf
local function twOpen(key) return NS.db and NS.db.shopTwOpen and NS.db.shopTwOpen[key] end
local function twLink(r, key)
	r.xb = r.xb or {}
	local b = r.xb.twLink
	if not b then
		b = CreateFrame("Button", nil, r)
		b:SetHeight(14)
		b.t = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		b.t:SetPoint("LEFT")
		b:SetScript("OnLeave", function(self) self.t:SetAlpha(1) GameTooltip:Hide() end)
		r.xb.twLink = b
	end
	local open = twOpen(key)
	b.t:SetText("|cffd9a0ff" .. L.SHOP_ON_TW .. (open and " [-]" or " [+]") .. "|r")
	b:SetWidth((b.t:GetStringWidth() or 60) + 4)
	local sw = r.sub.GetUnboundedStringWidth and r.sub:GetUnboundedStringWidth() or r.sub:GetStringWidth() or 0
	b:ClearAllPoints()
	b:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 33 + sw + 8, 3)
	b:SetScript("OnClick", function()
		NS.db.shopTwOpen = NS.db.shopTwOpen or {}
		NS.db.shopTwOpen[key] = not open or nil
		draw()
	end)
	b:SetScript("OnEnter", function(self)
		self.t:SetAlpha(0.7)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L.SHOP_ON_TW_TIP, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:Show()
end
-- "Gilde: 3 [>]": in der Gilde kann es jemand herstellen, Klick zeigt das Rezept in den Berufen
local function guildLink(r, rid, line, n)
	r.xb = r.xb or {}
	local b = r.xb.gLink
	if not b then
		b = CreateFrame("Button", nil, r)
		b:SetHeight(14)
		b.t = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		b.t:SetPoint("LEFT")
		b:SetScript("OnLeave", function(self) self.t:SetAlpha(1) GameTooltip:Hide() end)
		r.xb.gLink = b
	end
	b.t:SetText("|cff66ff99" .. L.SHOP_GUILD_CAN:format(n) .. " >|r")
	b:SetWidth((b.t:GetStringWidth() or 60) + 4)
	-- hinter dem Twink Hinweis, falls der da ist
	local x
	local tl = r.xb.twLink
	if tl and tl:IsShown() then
		x = (tl:GetLeft() or 0) - (r:GetLeft() or 0) + tl:GetWidth() + 8
	end
	if not x or x < 40 then
		local sw = r.sub.GetUnboundedStringWidth and r.sub:GetUnboundedStringWidth() or r.sub:GetStringWidth() or 0
		x = 33 + sw + 8 + ((tl and tl:IsShown()) and (tl:GetWidth() + 8) or 0)
	end
	b:ClearAllPoints()
	b:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", x, 3)
	b:SetScript("OnClick", function()
		if NS.ShowTab then NS.ShowTab("search", line, rid) end
		if NS.Open then NS.Open("prof") end
	end)
	b:SetScript("OnEnter", function(self)
		self.t:SetAlpha(0.7)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L.SHOP_GUILD_CAN_TIP, 1, 1, 1, true)
		local who = NS.WhoIndex(line)[rid] or {}
		for i = 1, math.min(8, #who) do GameTooltip:AddLine(nameOf(who[i]), 0.4, 1, 0.6) end
		GameTooltip:Show()
	end)
	b:Show()
end
-- aufgeklappt: pro Twink eine kleine Zeile, wo es liegt
local function twRows(rows, key, id)
	if not twOpen(key) then return end
	for _, e in ipairs(NS.TwinkStock(id)) do rows[#rows + 1] = { kind = "tw", id = id, e = e } end
end

local function rowButton(r, key, w, text)
	r.xb = r.xb or {}
	local b = r.xb[key]
	if not b then
		b = NS.MakeButton(r, w, 18)
		r.xb[key] = b
	end
	b:SetText(text)
	btnColor(b)
	b:SetScript("OnEnter", nil)
	b:SetScript("OnLeave", nil)
	b:Show()
	return b
end
local function rowToggle(r, key, w)
	r.xb = r.xb or {}
	local b = r.xb[key]
	if not b then
		b = NS.MakeToggle(r, w, 18)
		r.xb[key] = b
	end
	b:Show()
	return b
end
local function btnTip(b, text)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(text, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- + und - in einer Zeile: Klick 1, Rechtsklick 10. fn bekommt, wie viel mehr
local function stepButtons(r, right, gap, fn)
	local last
	for _, k in ipairs({ "plus", "minus" }) do
		local b = rowButton(r, k, 20, k == "plus" and "+" or "-")
		b:ClearAllPoints()
		b:SetPoint("RIGHT", last or right, "LEFT", last and -2 or gap, 0)
		b:Enable()
		b:SetAlpha(1)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", function(_, btn) fn((k == "plus" and 1 or -1) * (btn == "RightButton" and 10 or 1)) end)
		last = b
	end
	return last, r.xb.plus
end
draw = function()
	if not shop:IsShown() then return end
	title:SetText(L.SHOP_TITLE)
	auct:SetText(L.SHOP_AUCT)
	-- ohne Auctionator (oder zu alt fuer Einkaufslisten) gibt es den Knopf nicht
	auct:SetShown(Auctionator ~= nil and Auctionator.API ~= nil and Auctionator.API.v1 ~= nil)
	clearBtn:SetText(L.SHOP_CLEAR)
	clearBtn:SetShown(NS.ShopCount() > 0)
	swapBtn:SetText(L.SH_BTN or "")
	swapBtn:SetShown(NS.EinkaufTausch ~= nil)
	local anchor = auct:IsShown() and auct or close
	gcMailBtn:SetText(L.SHOP_PREP)
	gcMailBtn:ClearAllPoints()
	gcMailBtn:SetPoint("RIGHT", anchor, "LEFT", -4, 0)
	gcMailBtn:SetShown(mailIsOpen() and not NS.demoWorld and #GC.MailWho() > 0)
	if gcMailBtn:IsShown() then anchor = gcMailBtn end
	for _, btn in ipairs({ merchBtn, bankBtn, mailBtn }) do
		btn:ClearAllPoints()
		btn:SetPoint("RIGHT", anchor, "LEFT", -4, 0)
	end
	bankBtn:SetText(L.SHOP_BANK)
	local _, anyBank = bankWants()
	bankBtn:SetShown(bankOpen and anyBank)
	merchBtn:SetText(L.SHOP_MERCH)
	local _, anyMerch = merchWants()
	merchBtn:SetShown(merchOpen and anyMerch and not bankBtn:IsShown())
	mailBtn:SetText(L.SHOP_MAIL)
	local _, anyMail = mailWants()
	mailBtn:SetShown(mailIsOpen() and anyMail and not bankBtn:IsShown() and not merchBtn:IsShown())
	-- Alles schicken links daneben
	sendAllBtn:SetText(L.SHOP_SENDALL)
	local canAll = false
	if mailIsOpen() and not sendingAll then
		for _, r in ipairs(recipients()) do
			if not r.first then canAll = true break end
		end
	end
	sendAllBtn:ClearAllPoints()
	sendAllBtn:SetPoint("RIGHT", mailBtn:IsShown() and mailBtn or anchor, "LEFT", -4, 0)
	sendAllBtn:SetShown(canAll or NS.shopFake == "send")
	-- Rundgang (Test Addon): Bank oder Haendler nur vorspielen, die Knoepfe tun dabei nichts
	if NS.shopFake == "bank" then
		bankBtn:Show()
		merchBtn:Hide()
		mailBtn:Hide()
	elseif NS.shopFake == "merch" then
		merchBtn:Show()
		bankBtn:Hide()
		mailBtn:Hide()
	elseif NS.shopFake == "mail" then
		mailBtn:Show()
		bankBtn:Hide()
		merchBtn:Hide()
	elseif NS.shopFake == "send" then
		mailBtn:Hide()
		bankBtn:Hide()
		merchBtn:Hide()
	end
	local ents = entries()
	local p = plan()
	local tab = NS.db and NS.db.shopTab or "all"
	local TAB_TEXT = { all = L.SHOP_TAB_ALL, rec = L.SHOP_TAB_REC, cons = L.SHOP_TAB_CONS, plan = L.SHOP_TAB_PLAN }
	-- Reiter schmaler, wenn das Fenster klein ist
	local tabW = math.min(96, math.floor(((shop:GetWidth() or 380) - 28) / 4))
	local onPlan = tab == "plan"
	NS.Planen.Show(onPlan)
	area:SetPoint("TOPLEFT", 2, onPlan and -74 or -50)
	if onPlan then clearBtn:Hide() end
	for i, b in ipairs(tabBtns) do
		b:SetWidth(tabW)
		b:SetPoint("TOPLEFT", 8 + (i - 1) * (tabW + 4), -28)
		b:SetText(TAB_TEXT[b.key])
		b:SetActive(tab == b.key)
	end
	-- im Reiter nur zeigen, was dazu gehoert (Material nach Herkunft)
	local function inTab(t)
		if tab == "all" then return true end
		return t.src and t.src[tab] or false
	end
	local showCons, showRec = tab ~= "rec", tab ~= "cons"
	local rows = {}
	-- fuer andere eigene Chars hergestellt: zurueckschicken
	for who, items in pairs(NS.db and NS.db.shopReturn or {}) do
		if NS.Short(who) ~= NS.Short(me()) and next(items) then
			rows[#rows + 1] = { kind = "ret", who = who, items = items }
			for id, n in pairs(items) do rows[#rows + 1] = { kind = "comp", id = id, n = n, send = who, ret = true } end
		end
	end
	-- ein anderer eigener Char braucht fuer seinen Zettel Sachen, die dieser Char hat
	local makers = {}
	for _, x in ipairs(ents) do
		local mk = recMaker(x.e.rid, NS.LineOf(x.e.rid))
		if mk then makers[NS.Short(mk)] = true end
	end
	for who in pairs(NS.db and NS.db.shopPull or {}) do
		local items = NS.Short(who) ~= NS.Short(me()) and not makers[NS.Short(who)] and pullItems(who)
		if items and next(items) then
			rows[#rows + 1] = { kind = "ret", who = who, items = items, mode = "pull" }
			for id, n in pairs(items) do rows[#rows + 1] = { kind = "comp", id = id, n = n, send = who, ret = true } end
		end
	end
	-- Auftraege von anderen eigenen Chars, darunter das Material
	if #p.orders > 0 and showCons then
		rows[#rows + 1] = { kind = "head", text = L.SHOP_ORD }
		for _, o in ipairs(p.orders) do
			rows[#rows + 1] = { kind = "ord", o = o }
			for _, m in ipairs(NS.RecipeMats(o.rid) or {}) do
				rows[#rows + 1] = { kind = "comp", id = m.id, n = m.count * o.n, t = p.mats[m.id] }
			end
		end
	end
	-- schon da, muss nur noch geholt werden
	if #(p.cov or {}) > 0 and showCons then
		local fold = NS.db.shopFold or {}
		rows[#rows + 1] = { kind = "head", text = L.SHOP_COV, fold = "cov", n = #p.cov }
		if not fold.cov then
			for _, e in ipairs(p.cov) do rows[#rows + 1] = { kind = "cov", e = e } end
		end
	end
	if #ents > 0 or #p.cons > 0 or #p.orders > 0 then
		-- Consumables: was fehlt (Soll aus den Tools), dann die Rezepte
		if #p.cons > 0 and showCons then
			local fold = NS.db.shopFold or {}
			rows[#rows + 1] = { kind = "head", text = L.SHOP_CONS .. (p.cons[1].specs and L.SHOP_CONS_BOTH or ""), fold = "cons", n = #p.cons }
			if not fold.cons then
				for _, it in ipairs(p.cons) do rows[#rows + 1] = { kind = "cons", it = it } end
			end
		end
		if #ents > 0 and showRec then rows[#rows + 1] = { kind = "head", text = L.SHOP_RECIPES } end
		for _, x in ipairs(showRec and ents or {}) do
			rows[#rows + 1] = { kind = "rec", x = x }
			local pr0 = p.prod and p.prod[x.e.rid]
			if pr0 and (pr0.tw or 0) > 0 then twRows(rows, "r" .. x.e.rid, pr0.out) end
			-- stellt es ein Twink her: darunter klein, was ihm geschickt wird
			local line = NS.LineOf(x.e.rid)
			local maker = recMaker(x.e.rid, line)
			if maker and not isMe(maker) then
				for _, m in ipairs(NS.RecipeMats(x.e.rid) or {}) do
					local pr = p.prod and p.prod[x.e.rid]
					local crafts = pr and pr.crafts or (x.e.n or 1)
					if crafts > 0 then
						rows[#rows + 1] = { kind = "comp", id = m.id, n = m.count * crafts, t = p.mats[m.id], send = maker }
					end
				end
			elseif NS.db.shopOpen and NS.db.shopOpen[x.e.rid] then
				-- aufgeklappt: was dieses Rezept braucht (fuer die Anzahl, die noch fehlt)
				local pr = p.prod and p.prod[x.e.rid]
				local crafts = pr and pr.crafts or (x.e.n or 1)
				for _, m in ipairs(NS.RecipeMats(x.e.rid) or {}) do
					rows[#rows + 1] = { kind = "comp", id = m.id, n = m.count * math.max(1, crafts), t = p.mats[m.id] }
				end
			end
		end
		-- Material: was gekauft wird oder schon da ist. Zwischenprodukte: was selbst hergestellt wird,
		-- in der Reihenfolge zum Herstellen (unterste Stufe zuerst). Beide Teile auf und zu klappbar
		local buyL, makeL = {}, {}
		for _, id in ipairs(p.order) do
			local t = p.mats[id]
			if inTab(t) then
				-- Zwischenprodukte oben: was selbst hergestellt oder von der Gilde hergestellt wird, und was
				-- herstellbar ist, aber gerade gekauft wird (dort steht der Knopf, unten bleibt es zum Kaufen)
				local gm = (t.gmk or 0) > 0
				local canMk = false
				if t.buy > 0 and t.make == 0 and not gm then
					if t.opt then
						canMk = true
					else
						local grid, _, gwho = NS.RecipeFor(t.id)
						canMk = grid and (gwho or 0) > 0 or false
					end
				end
				t.canMk = canMk
				if t.make > 0 or gm or canMk then makeL[#makeL + 1] = t end
				if t.buy > 0 or (t.make == 0 and not gm) then buyL[#buyL + 1] = t end
			end
		end
		local function nm(t) return NS.ItemName(t.id, "") end
		local function open(t) return t.buy > 0 or (t.gmk or 0) > 0 end
		table.sort(buyL, function(a, b)
			if open(a) ~= open(b) then return open(a) end
			return nm(a) < nm(b)
		end)
		table.sort(makeL, function(a, b)
			if a.depth ~= b.depth then return a.depth > b.depth end
			return nm(a) < nm(b)
		end)
		local fold = NS.db.shopFold or {}
		-- Zwischenprodukte oben (wie Rezepte), das Material darunter
		if #makeL > 0 then
			rows[#rows + 1] = { kind = "head", text = L.SHOP_INTER, fold = "inter", n = #makeL }
			if not fold.inter then
				for _, t in ipairs(makeL) do
					local gm = t.make == 0 and (t.gmk or 0) > 0
					if t.canMk then
						rows[#rows + 1] = { kind = "mat", t = t, part = "opt" }
					elseif gm then
						rows[#rows + 1] = { kind = "mat", t = t, part = "gmake" }
					else
						rows[#rows + 1] = { kind = "mat", t = t, part = "make" }
					end
					-- darunter klein was dafuer gebraucht wird
					local st = t.step
					if t.canMk then
						-- wird gekauft: keine Zutaten darunter
					elseif gm and t.grid then
						for _, m in ipairs(NS.RecipeMats(t.grid) or {}) do
							rows[#rows + 1] = { kind = "comp", id = m.id, n = m.count * (t.gcr or 1), t = p.mats[m.id] }
						end
					elseif st then
						for _, m in ipairs(NS.RecipeMats(st.rid) or {}) do
							rows[#rows + 1] = { kind = "comp", id = m.id, n = m.count * (st.crafts or 1), t = p.mats[m.id],
								send = (t.who and not isMe(t.who)) and t.who or nil }
						end
					end
				end
			end
		end
		if #buyL > 0 then
			rows[#rows + 1] = { kind = "head", text = L.SHOP_MATS, fold = "mats", n = #buyL }
			if not fold.mats then
				for _, t in ipairs(buyL) do
					rows[#rows + 1] = { kind = "mat", t = t, part = "buy" }
					if (t.tw or 0) > 0 then twRows(rows, "m" .. t.id, t.id) end
					-- aufgeklappt: wofuer es gebraucht wird, das Groesste zuerst
					if t.forL and NS.db.shopOpenMat and NS.db.shopOpenMat[t.id] then
						local fl = {}
						for k, n in pairs(t.forL) do fl[#fl + 1] = { k = k, n = n } end
						table.sort(fl, function(a, b)
							if a.n ~= b.n then return a.n > b.n end
							return a.k < b.k
						end)
						for _, f in ipairs(fl) do rows[#rows + 1] = { kind = "for", k = f.k, n = f.n } end
					end
				end
			end
		end
	end
	if onPlan then rows = NS.Planen.Rows() end
	-- Gegebenes vergessen, wenn er fuer mich nichts mehr herstellt
	GC.Tidy(p)
	list:Set(#rows, function(r, i)
		local d = rows[i]
		if r.hBtn then r.hBtn:Hide() end
		r.text:SetFontObject(GameFontHighlightSmall)
		r.right:SetFontObject(GameFontHighlightSmall)
		if d.kind == "tw" then
			-- Twink und wo es bei ihm liegt
			r.two = false
			r.h = 15
			r.indent = 30
			r.text:SetFontObject(tinyFont)
			r.right:SetFontObject(tinyFont)
			r.icon:SetTexture(NS.Call("C_Item.GetItemIconByID", d.id) or 134400)
			r.text:SetText("|cffd9a0ff" .. nameOf(d.e.name) .. "|r  " .. table.concat(d.e.where, "  "))
			r.text:SetTextColor(0.8, 0.8, 0.8)
			r.right:SetText(d.e.n)
			r.right:SetTextColor(0.85, 0.6, 1)
			r.rightPad = 6
		elseif d.kind == "comp" then
			-- Zutat eines Zwischenprodukts: klein und eingerueckt
			r.two = false
			r.h = 15
			r.indent = 30
			r.text:SetFontObject(tinyFont)
			r.right:SetFontObject(tinyFont)
			r.icon:SetTexture(NS.Call("C_Item.GetItemIconByID", d.id) or 134400)
			r.text:SetText(d.n .. "x " .. itemName(d.id))
			r.text:SetTextColor(0.75, 0.75, 0.75)
			local t = d.t
			local bagsN = d.send and (tonumber((NS.Stock(d.id))) or 0) or 0
			-- schon geschickt zaehlt ab, es fehlt nur noch der Rest
			local at = (d.send and not d.ret) and p.at[d.send] and p.at[d.send][d.id]
			local sent = at and at[1] or 0
			local at0 = at and at[2] or 0 -- davon unterwegs
			local want = math.max(0, d.n - sent)
			if t and t.make > 0 and t.buy == 0 and t.step and d.send and t.step.who == d.send then
				-- stellt der Twink selbst her
				r.right:SetText(L.SHOP_COMP_MAKE)
				r.right:SetTextColor(0.4, 0.75, 1)
			elseif d.send and want == 0 then
				if at and at[2] >= d.n then r.right:SetText(L.SHOP_COMP_SENT) else r.right:SetText(L.SHOP_GC_AT_R:format(nameOf(d.send))) end
				r.right:SetTextColor(0.3, 0.9, 0.3)
			elseif d.send and sent > 0 and bagsN >= want then
				r.right:SetText(L.SHOP_COMP_SEND_REST:format(want))
				r.right:SetTextColor(0.85, 0.6, 1)
			elseif d.send and bagsN >= want then
				-- liegt in den Taschen: geht mit "An <Twink>" in den Brief
				r.right:SetText(L.SHOP_COMP_SEND)
				r.right:SetTextColor(0.85, 0.6, 1)
			elseif d.send and mailCount(d.id) > 0 then
				-- erst aus der eigenen Post holen (macht der Knopf am Briefkasten von selbst)
				r.right:SetText(L.SHOP_COMP_FROM_MAIL)
				r.right:SetTextColor(1, 0.7, 0.3)
			elseif d.send and (select(2, NS.Stock(d.id)) or 0) > 0 then
				-- liegt auf der Bank: dort zuerst In Taschen holen
				r.right:SetText(L.SHOP_COMP_FROM_BANK)
				r.right:SetTextColor(1, 0.7, 0.3)
			elseif d.send and bagsN > 0 then
				r.right:SetText(L.SHOP_COMP_SEND_PART:format(bagsN, want))
				r.right:SetTextColor(1, 0.7, 0.3)
			elseif t and t.make > 0 and t.buy == 0 then
				r.right:SetText(L.SHOP_COMP_MAKE)
				r.right:SetTextColor(0.4, 0.75, 1)
			elseif t and t.buy > 0 then
				r.right:SetText(L.SHOP_COMP_BUY)
				r.right:SetTextColor(1, 0.5, 0.5)
			elseif t and (t.given or 0) > 0 and t.bags + t.bank + t.mail < d.n then
				-- liegt beim Hersteller, oder ein anderer Char hat es und schickt es noch
				local l = {}
				for n in pairs(t.givenTo or {}) do l[#l + 1] = nameOf(n) end
				table.sort(l)
				r.right:SetText(L.SHOP_GC_AT_R:format(table.concat(l, ", ")))
				r.right:SetTextColor(0.4, 1, 0.6)
			else
				r.right:SetText(L.SHOP_OK)
				r.right:SetTextColor(0.3, 0.9, 0.3)
			end
			r.rightPad = 6
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				pcall(GameTooltip.SetItemByID, GameTooltip, d.id)
				if d.send then
					GameTooltip:AddLine(L.SHOP_COMP_SEND_TIP:format(nameOf(d.send), bagsN), 0.85, 0.6, 1, true)
					if sent - at0 > 0 then GameTooltip:AddLine(L.SHOP_GC_AT:format(nameOf(d.send), sent - at0), 0.3, 0.9, 0.3, true) end
					if at0 > 0 then GameTooltip:AddLine(L.SHOP_COMP_SENT_TIP:format(at0), 0.3, 0.9, 0.3, true) end
				end
				GameTooltip:Show()
			end)
		elseif d.kind == "ord" then
			local o = d.o
			local _, _, qMin = NS.RecipeMats(o.rid)
			r.icon:SetTexture(NS.Call("C_Item.GetItemIconByID", o.id) or 134400)
			r.text:SetText(o.n * math.max(1, tonumber(qMin) or 1) .. "x " .. itemName(o.id))
			r.text:SetTextColor(1, 1, 1)
			r.sub:SetText("|cffd9a0ff" .. L.SHOP_ORD_FOR:format(nameOf(o.by)) .. "|r")
			local cb = rowButton(r, "ocraft", 100, "")
			cb:SetPoint("RIGHT", -4, 0)
			local open = profOpen(o.line)
			cb:SetText(open and L.SHOP_CRAFT or L.SHOP_CRAFT_OPEN)
			cb:SetScript("OnClick", function() craftClick(o.rid, o.line, o.n) end)
			btnTip(cb, open and L.SHOP_CRAFT_TIP:format(o.n) or L.SHOP_CRAFT_OPEN_TIP)
			r.rightPad = 104
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				pcall(GameTooltip.SetItemByID, GameTooltip, o.id)
				GameTooltip:AddLine(L.SHOP_ORD_TIP:format(nameOf(o.by)), 0.85, 0.6, 1, true)
				GameTooltip:Show()
			end)
		elseif d.kind == "cov" then
			-- fertiges Consumable in der Post oder bei einem Twink
			local e = d.e
			r.icon:SetTexture(NS.Call("C_Item.GetItemIconByID", e.id) or 134400)
			r.text:SetText(e.n .. "x " .. itemName(e.id))
			r.text:SetTextColor(1, 1, 1)
			if e.mail then
				r.sub:SetText(L.SHOP_COV_MAIL)
				r.right:SetText(L.SHOP_COV_GET)
				r.right:SetTextColor(1, 0.7, 0.3)
			else
				r.sub:SetText(L.SHOP_COV_AT:format(nameOf(e.who)))
				if e.ret then
					-- fuer mich hergestellt: kommt auf jeden Fall, nichts zum Umschalten
					r.right:SetText(L.SHOP_FROM_TW_BTN)
					r.right:SetTextColor(0.85, 0.6, 1)
				else
					local tb = rowToggle(r, "covtw", 110)
					tb:SetPoint("RIGHT", -4, 0)
					tb:SetText(e.allow and L.SHOP_COV_ASKED or L.SHOP_COV_ASK)
					tb:SetActive(e.allow)
					tb:SetScript("OnClick", function()
						NS.db.consTw = NS.db.consTw or {}
						NS.db.consTw[e.id] = not e.allow or nil
						draw()
					end)
					btnTip(tb, L.SHOP_COV_ASK_TIP:format(nameOf(e.who), nameOf(me())))
					r.rightPad = 118
				end
			end
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				pcall(GameTooltip.SetItemByID, GameTooltip, e.id)
				GameTooltip:AddLine(e.mail and L.SHOP_COV_MAIL_TIP or e.ret and L.SHOP_FROM_TW_BTN_TIP or L.SHOP_COV_ASK_TIP:format(nameOf(e.who), nameOf(me())), 0.6, 0.8, 1, true)
				GameTooltip:Show()
			end)
		elseif d.kind == "cons" then
			-- Consumable, das fehlt: im Material und bei den Zwischenprodukten steht, woher es kommt
			local it = d.it
			r.icon:SetTexture(NS.Call("C_Item.GetItemIconByID", it.id) or 134400)
			r.text:SetText(itemName(it.id))
			r.text:SetTextColor(1, 0.82, 0)
			r.sub:SetText(L.SHOP_CONS_MISS:format(it.open or it.miss) .. (it.isMake and ("  |cff66bbff" .. L.SHOP_CONS_MAKEN:format(it.makeN or 0) .. "|r") or "")
				.. ((it.extra or 0) > 0 and ("  |cffffb347" .. L.SHOP_CONS_EXTRA:format(it.extra) .. "|r") or ""))
			local C = NS.Tools and NS.Tools.Consumables
			local trading = TradeFrame and TradeFrame:IsShown()
			-- von Twinks holen erlaubt? Standard nein (die brauchen es oft selbst)
			local allow = NS.db.consTw and NS.db.consTw[it.id]
			local tb = rowToggle(r, "constw", 70)
			tb:SetPoint("RIGHT", -4, 0)
			local leftOf, pad = tb, 78
			tb:SetText(L.SHOP_CONS_TW)
			tb:SetActive(allow and true or false)
			tb:SetScript("OnClick", function()
				NS.db.consTw = NS.db.consTw or {}
				NS.db.consTw[it.id] = not allow or nil
				draw()
			end)
			btnTip(tb, allow and L.SHOP_CONS_TW_ON or L.SHOP_CONS_TW_OFF)
			-- herstellen lassen oder kaufen (Klick legt fest, Rechtsklick wieder automatisch das Guenstigere)
			if it.canMake then
				local mode = NS.db.consMode and NS.db.consMode[it.id]
				local mb = rowToggle(r, "consmode", 74)
				mb:SetPoint("RIGHT", tb, "LEFT", -4, 0)
				mb:SetText(it.isMake and L.SHOP_CONS_MAKE or L.SHOP_MODE_BUY)
				mb:SetActive(mode ~= nil)
				mb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				mb:SetScript("OnClick", function(_, btn)
					NS.db.consMode = NS.db.consMode or {}
					if btn == "RightButton" then
						NS.db.consMode[it.id] = nil
					else
						NS.db.consMode[it.id] = it.isMake and "buy" or "make"
					end
					draw()
				end)
				mb:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_TOP")
					GameTooltip:AddLine(L.SHOP_MODE_HEAD, 1, 0.82, 0)
					GameTooltip:AddDoubleLine(L.SHOP_MODE_BUYC, it.price and NS.Money(it.price * it.miss) or "?", 1, 1, 1, 1, 1, 1)
					GameTooltip:AddDoubleLine(L.SHOP_CONS_MAKEC, it.matCost and NS.Money(it.matCost) or "?", 1, 1, 1, 1, 1, 1)
					GameTooltip:AddLine(mode and L.SHOP_MODE_FIXED or L.SHOP_MODE_AUTO, 0.6, 0.8, 1, true)
					GameTooltip:Show()
				end)
				mb:SetScript("OnLeave", function() GameTooltip:Hide() end)
				leftOf, pad = mb, pad + 78
			end
			-- im schmalen Fenster steht Handeln nur, solange ein Handel offen ist, sonst bleibt kein Platz fuer den Namen
			if it.isMake and (trading or NS.demoWorld or (shop:GetWidth() or 380) >= 480) then
				-- jemand anderes stellt es her: im Handelsfenster die Mats einlegen, + beim Namen waehlt wer
				local b = rowButton(r, "trade", 84, L.SHOP_CONS_TRADE)
				b:SetPoint("RIGHT", leftOf, "LEFT", -4, 0)
				GC.TradeBtn(b, "cons", it.id)
				leftOf, pad = b, pad + 88
			end
			if it.isMake then
				local names = GC.Clean(it.rec and it.rec.who)
				local gc = NS.db.consGc and NS.db.consGc[it.id]
				if #names > 0 or gc then GC.PlusBtn(r, "cons", it.id, names) end
				if gc then r.sub:SetText(r.sub:GetText() .. "  |cff66bbff" .. L.SHOP_MAKE_BY:format(nameOf(gc)) .. "|r") end
			end
			-- diesmal mehr als das Soll. Weniger als das Soll stellt man bei den Consumables ein
			if it.main and C and C.More then
				local minus, plus = stepButtons(r, leftOf, -6, function(n) C.More(it.main, n) draw() end)
				btnTip(plus, L.SHOP_CONS_STEP_TIP)
				btnTip(minus, L.SHOP_CONS_STEP_TIP)
				if (it.extra or 0) > 0 then minus:Enable() else minus:Disable() end
				minus:SetAlpha((it.extra or 0) > 0 and 1 or 0.4)
				pad = pad + 48
			end
			r.rightPad = pad
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				pcall(GameTooltip.SetItemByID, GameTooltip, it.id)
				if it.specs and NS.Tools.Planer then
					local a = {}
					for i, sp in ipairs(it.specs) do a[i] = select(2, NS.Tools.Planer.SpecLabel(sp)) end
					GameTooltip:AddLine(L.SHOP_CONS_FOR:format(table.concat(a, ", ")), 1, 0.82, 0, true)
				end
				GameTooltip:AddLine(L.SHOP_CONS_TIP, 0.6, 0.8, 1, true)
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", function()
				local T = NS.Tools
				if T and T.State then T.State.sel, T.State.help = "cs", false end
				if NS.Open then NS.Open("tools") end
			end)
		elseif d.kind == "ret" then
			-- Ergebnis fuer einen anderen eigenen Char: am Briefkasten mit einem Klick zurueck
			local name = nameOf(d.who)
			local first = next(d.items)
			r.icon:SetTexture(first and NS.Call("C_Item.GetItemIconByID", first) or 134400)
			local pull = d.mode == "pull"
			r.text:SetText((pull and L.SHOP_PULL_HEAD or L.SHOP_RET_HEAD):format(name))
			r.text:SetTextColor(0.85, 0.6, 1)
			r.sub:SetText((pull and L.SHOP_PULL_SUB or L.SHOP_RET_SUB):format(name))
			local cb = rowButton(r, "ret", 100, "")
			cb:SetPoint("RIGHT", -4, 0)
			twinkButton(cb, d.who, L.SHOP_RET_MAIL, L.SHOP_RET_MAIL_TIP)
			r.rightPad = 104
		elseif d.kind == "for" then
			-- wofuer ein Material gebraucht wird: klein und eingerueckt
			r.two = false
			r.h = 15
			r.indent = 30
			r.text:SetFontObject(tinyFont)
			r.right:SetFontObject(tinyFont)
			local kind, kid = d.k:sub(1, 1), tonumber(d.k:sub(2))
			local fname, ficon
			if d.k == "cons" then
				fname, ficon = L.SHOP_CONS, 134830
			elseif kind == "r" and kid then
				fname, ficon = NS.RecipeInfo(kid)
			elseif kid then
				fname, ficon = itemName(kid), NS.Call("C_Item.GetItemIconByID", kid) or 134400
			end
			r.icon:SetTexture(ficon or 134400)
			r.text:SetText(L.SHOP_FOR:format(d.n, fname or "?"))
			r.text:SetTextColor(0.75, 0.75, 0.75)
			r.right:SetText("")
			r.rightPad = 6
		elseif d.kind == "head" then
			r.hasIcon = false
			r.two = false
			r.h = 22
			if d.fold then
				local closed = (NS.db.shopFold or {})[d.fold]
				r.text:SetText((closed and "|cff59a6ff[+]|r " or "|cff59a6ff[-]|r ") .. d.text .. "  |cff808080(" .. d.n .. ")|r")
				r:SetScript("OnClick", function()
					NS.db.shopFold = NS.db.shopFold or {}
					NS.db.shopFold[d.fold] = not closed or nil
					draw()
				end)
			else
				r.text:SetText(d.text)
			end
			r.text:SetTextColor(1, 0.82, 0)
			if d.right then
				r.right:SetText(d.right)
				r.right:SetTextColor(1, 1, 1)
			end
		elseif d.kind == "plan" then
			NS.Planen.Fill(r, d)
		elseif d.kind == "rec" then
			local e = d.x.e
			local name, icon, link, quality = NS.RecipeInfo(e.rid)
			local q = QUALITY[quality or 1] or QUALITY[1]
			r.icon:SetTexture(icon)
			r.text:SetText(name)
			r.text:SetTextColor(q[1], q[2], q[3])
			local line = NS.LineOf and NS.LineOf(e.rid)
			local pr = p.prod and p.prod[e.rid]
			-- hat ein Twink schon welche: "noch 1 herstellen"
			local craftsText = L.SHOP_CRAFTS:format(e.n or 1)
			if pr and pr.crafts == 0 then
				craftsText = L.SHOP_CRAFTS_HAVE:format(e.n or 1)
			elseif pr and pr.crafts < (e.n or 1) then
				craftsText = L.SHOP_CRAFTS_LEFT:format(pr.crafts, e.n or 1)
			end
			r.sub:SetText(craftsText .. (line and ("  |cff808080" .. NS.ProfName(line) .. "|r") or ""))
			-- kann kein eigener Char: wer aus der Gilde herstellt (+ beim Namen), dazu Handeln
			local gcNames = {}
			if not recMaker(e.rid, line) then
				gcNames = GC.RecWho(e.rid)
				if #gcNames > 0 or e.gc then GC.PlusBtn(r, "rec", e.rid, gcNames) end
				if e.gc then r.sub:SetText(r.sub:GetText() .. "  |cff66bbff" .. L.SHOP_MAKE_BY:format(nameOf(e.gc)) .. "|r") end
			end
			if pr and (pr.tw or 0) > 0 then twLink(r, "r" .. e.rid) end
			-- rechts: weniger, mehr, weg
			local del = rowButton(r, "del", 20, "x")
			del:SetPoint("RIGHT", -4, 0)
			del:SetScript("OnClick", function() remove(e.rid) end)
			btnTip(del, L.SHOP_REMOVE)
			-- weniger geht mit + und - bis 1, ganz weg nur mit dem x oder einem einzelnen Klick
			local minus, plus = stepButtons(r, del, -6, function(n) setCount(e.rid, math.max(n == -10 and 1 or 0, (e.n or 1) + n)) end)
			btnTip(plus, L.SHOP_STEP_TIP)
			btnTip(minus, L.SHOP_STEP_TIP)
			r.rightPad = 76
			-- selbst herstellen, wenn ich das Rezept kann
			local maker = recMaker(e.rid, line)
			local crafts = pr and pr.crafts or (e.n or 1)
			-- liegt etwas fuer dieses Rezept in meiner Post (zb von einem Twink geschickt): zuerst holen
			local need = {}
			if crafts > 0 and maker and isMe(maker) then
				for _, m in ipairs(NS.RecipeMats(e.rid) or {}) do need[m.id] = (need[m.id] or 0) + m.count * crafts end
			end
			if pr and (pr.own or 0) > 0 then need[pr.out] = (need[pr.out] or 0) + pr.own end
			-- an mich unterwegs: liegt in meiner Post, zuerst holen
			if pr and (pr.ship or 0) > 0 and isMe(e.by or "") then need[pr.out] = (need[pr.out] or 0) + pr.ship end
			local inMail, anyMail = {}, false
			for id, n in pairs(need) do
				local bags = tonumber((NS.Stock(id))) or 0
				if bags < n and mailCount(id) > 0 then
					inMail[id] = n - bags
					anyMail = true
				end
			end
			if anyMail then
				local cb = rowButton(r, "craft", 84, "")
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				-- nur Anzeige: geholt wird mit dem einen Knopf oben (Aus Post holen)
				btnColor(cb, 1, 0.82, 0)
				cb:SetText(L.SHOP_IN_MAIL)
				cb:Disable()
				cb:SetAlpha(1)
				cb:SetScript("OnClick", nil)
				if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
				btnTip(cb, L.SHOP_IN_MAIL_TIP)
				r.rightPad = 166
			elseif crafts == 0 and pr and (pr.ship or 0) > 0 and (pr.own or 0) == 0 and (pr.tw or 0) == 0 then
				-- unterwegs: beim Absender gruen "geschickt", beim Besteller "unterwegs" bis es in der Post ist
				local mineOrder = isMe(e.by or "")
				local cb = rowButton(r, "craft", 84, mineOrder and L.SHOP_ON_WAY or L.SHOP_SENT_BTN)
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				btnColor(cb, 0.3, 1, 0.3)
				cb:Disable()
				cb:SetAlpha(1)
				cb:SetScript("OnClick", nil)
				if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
				btnTip(cb, mineOrder and L.SHOP_ON_WAY_TIP or L.SHOP_SHIPPED_TIP)
				r.rightPad = 166
			elseif crafts == 0 and e.by and not isMe(e.by) and pr and (pr.own or 0) > 0 then
				-- fuer einen anderen Char bestellt und ich habe es: an ihn schicken
				local cb = rowButton(r, "craft", 84, "")
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				twinkButton(cb, e.by, L.SHOP_RET_MAIL, L.SHOP_RET_MAIL_TIP)
				r.rightPad = 166
			elseif crafts == 0 and pr and (pr.tw or 0) > 0 then
				-- ist da, liegt aber noch bei einem Twink: der schickt es (bei ihm steht "An <mich>")
				local cb = rowButton(r, "craft", 84, L.SHOP_FROM_TW_BTN)
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				btnColor(cb, 0.85, 0.6, 1)
				cb:Disable()
				cb:SetAlpha(1)
				cb:SetScript("OnClick", nil)
				if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
				btnTip(cb, L.SHOP_FROM_TW_BTN_TIP)
				r.rightPad = 166
			elseif crafts == 0 then
				-- alles schon da
				local cb = rowButton(r, "craft", 84, L.SHOP_DONE_BTN)
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				btnColor(cb, 0.3, 1, 0.3)
				cb:Disable()
				cb:SetAlpha(1)
				cb:SetScript("OnClick", nil)
				if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
				btnTip(cb, L.SHOP_DONE_BTN_TIP)
				r.rightPad = 166
			elseif maker and isMe(maker) then
				local open = profOpen(line)
				local cb = rowButton(r, "craft", 84, open and L.SHOP_CRAFT or L.SHOP_CRAFT_OPEN)
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				cb:Enable()
				cb:SetAlpha(1)
				cb:SetScript("OnClick", function() craftClick(e.rid, line, crafts) end)
				btnTip(cb, open and L.SHOP_CRAFT_TIP:format(crafts) or L.SHOP_CRAFT_OPEN_TIP)
				r.rightPad = 166
			elseif maker then
				-- kann nur ein Twink: grau "auf X", am Briefkasten "An X" zum Schicken
				local cb = rowButton(r, "craft", 84, "")
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				twinkButton(cb, maker)
				r.rightPad = 166
			elseif #gcNames > 0 or e.gc then
				-- jemand aus der Gilde stellt es her: im offenen Handel die Mats einlegen
				local cb = rowButton(r, "craft", 84, L.SHOP_CONS_TRADE)
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				GC.TradeBtn(cb, "rec", e.rid)
				r.rightPad = 166
			elseif r.xb and r.xb.craft then
				r.xb.craft:Hide()
			end
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				if link then pcall(GameTooltip.SetHyperlink, GameTooltip, link) else pcall(GameTooltip.SetSpellByID, GameTooltip, e.rid) end
				GameTooltip:AddLine(L.SHOP_LIST_INFO, 0.6, 0.8, 1, true)
				GameTooltip:Show()
			end)
			-- Klick: im Berufe Fenster zum Rezept
			r:SetScript("OnClick", function()
				if line and NS.ShowTab then
					NS.ShowTab("search", line, e.rid)
					if NS.Open then NS.Open("prof") end
				end
			end)
			-- auf und zu: darunter zeigen, was dieses Rezept braucht (nicht bei Twinks, da steht es schon)
			local mk2 = recMaker(e.rid, line)
			if not (mk2 and not isMe(mk2)) then
				local open = NS.db.shopOpen and NS.db.shopOpen[e.rid]
				local ex = rowButton(r, "exp", 22, open and "v" or "<")
				ex:SetText(open and "v" or "<")
				ex:SetPoint("RIGHT", -((r.rightPad or 76) + 4), 0)
				ex:SetScript("OnClick", function()
					NS.db.shopOpen = NS.db.shopOpen or {}
					NS.db.shopOpen[e.rid] = (not open) or nil
					draw()
				end)
				btnTip(ex, L.SHOP_EXP_TIP)
				r.rightPad = (r.rightPad or 76) + 26
			end
		else
			local t = d.t
			local name = itemName(t.id)
			local part = d.part or "buy"
			r.icon:SetTexture(NS.Call("C_Item.GetItemIconByID", t.id) or 134400)
			local mq = NS.Call("C_Item.GetItemQualityByID", t.id)
			local q = QUALITY[type(mq) == "number" and mq or 1] or QUALITY[1]
			-- bei den Zwischenprodukten zaehlt, was noch herzustellen ist, beim Material die ganze Menge
			local n = part == "make" and t.make or part == "gmake" and t.gmk or t.need
			r.text:SetText(n .. "x " .. name)
			r.text:SetTextColor(q[1], q[2], q[3])
			local stock = L.SHOP_STOCK:format(t.bags, t.bank) .. (t.mail > 0 and L.SHOP_MAIL_STOCK:format(t.mail) or "")

				.. (t.guild and t.guild > 0 and L.SHOP_GUILD:format(t.guild) or "")
			-- schon dem Hersteller aus der Gilde gegeben
			local gNames
			if (t.given or 0) > 0 then
				local gl = {}
				for ps in pairs(t.givenTo or {}) do gl[#gl + 1] = nameOf(ps) end
				table.sort(gl)
				gNames = table.concat(gl, ", ")
				stock = stock .. "  |cff66ff99" .. L.SHOP_GC_AT:format(gNames, t.given) .. "|r"
			end
			-- wer herstellt: bei mehreren eigenen Chars zum Anklicken (wechselt), sonst nur Text
			local multi = part == "make" and t.opt and #t.opt.who > 1
			if part == "make" and t.who and not multi then
				stock = stock .. "  |cff66bbff" .. L.SHOP_MAKE_BY:format(nameOf(t.who)) .. "|r"
			end
			r.sub:SetText(stock)
			if part == "buy" and (t.tw or 0) > 0 then twLink(r, "m" .. t.id) end
			-- muss gekauft werden, aber in der Gilde kann es jemand herstellen: Klick springt zum Rezept
			if part == "buy" and t.buy > 0 then
				local rid, gline, gwho = NS.RecipeFor(t.id)
				if rid and gline and (gwho or 0) > 0 then
					guildLink(r, rid, gline, gwho)
				end
			end
			if multi then
				local opt = t.opt
				local cur = t.who or opt.who[1]
				r.xb = r.xb or {}
				local wl = r.xb.whoLink
				if not wl then
					wl = CreateFrame("Button", nil, r)
					wl:SetHeight(14)
					wl.t = wl:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
					wl.t:SetPoint("LEFT")
					wl:SetScript("OnLeave", function(self)
						self.t:SetAlpha(1)
						GameTooltip:Hide()
					end)
					r.xb.whoLink = wl
				end
				wl.t:SetText("|cff66bbff" .. L.SHOP_MAKE_BY:format(nameOf(cur)) .. "|r |TInterface\\ChatFrame\\ChatFrameExpandArrow:10:10|t")
				wl:SetWidth((wl.t:GetStringWidth() or 80) + 4)
				local sw = r.sub.GetUnboundedStringWidth and r.sub:GetUnboundedStringWidth() or r.sub:GetStringWidth() or 0
				wl:ClearAllPoints()
				wl:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 33 + sw + 8, 3)
				wl:SetScript("OnClick", function()
					local nxt = opt.who[1]
					for i, n in ipairs(opt.who) do
						if n == cur then nxt = opt.who[i % #opt.who + 1] end
					end
					NS.db.shopWho = NS.db.shopWho or {}
					NS.db.shopWho[t.id] = nxt
					draw()
				end)
				wl:SetScript("OnEnter", function(self)
					self.t:SetAlpha(0.7)
					GameTooltip:SetOwner(self, "ANCHOR_TOP")
					GameTooltip:AddLine(L.SHOP_WHO_TIP, 1, 1, 1, true)
					GameTooltip:Show()
				end)
				wl:Show()
			end
			-- auf und zu: darunter, wofuer es gebraucht wird
			if part == "buy" and t.forL and next(t.forL) then
				local mo = NS.db.shopOpenMat and NS.db.shopOpenMat[t.id]
				local ex = rowButton(r, "exp", 22, mo and "v" or "<")
				ex:SetPoint("RIGHT", -4, 0)
				ex:SetScript("OnClick", function()
					NS.db.shopOpenMat = NS.db.shopOpenMat or {}
					NS.db.shopOpenMat[t.id] = (not mo) or nil
					draw()
				end)
				btnTip(ex, L.SHOP_FOR_TIP)
				r.rightPad = (r.rightPad or 0) + 26
			end
			if part == "buy" and t.buy > 0 then
				r.right:SetText(L.SHOP_BUY:format(t.buy))
				r.right:SetTextColor(1, 0.4, 0.4)
				if t.price then
					r.price:SetText(NS.Money(t.price * t.buy) .. (t.vendor and " |cffd0b070H|r" or ""))
					-- Klick auf das H: wo die Haendler sind, wie in den Berufen
					if t.vendor and NS.VendorH then NS.VendorH(r, r.price, t.id, true, shop) end
					if NS.HistBtn then NS.HistBtn(r, r.price, t.id, not t.vendor) end
				end
			elseif part == "opt" then
				-- herstellbar, wird aber gekauft (steht unten im Material)
				r.right:SetText(L.SHOP_OPT_BUY:format(t.buy))
				r.right:SetTextColor(0.6, 0.6, 0.6)
			elseif part == "gmake" then
				-- stellt jemand aus der Gilde her
				r.right:SetText(L.SHOP_CONS_MAKEN:format(t.gmk))
				r.right:SetTextColor(0.4, 0.75, 1)
			elseif part == "make" then
				r.right:SetText(L.SHOP_MAKE:format(t.make))
				r.right:SetTextColor(0.4, 0.75, 1)
				if t.costMake and t.costMake > 0 then r.price:SetText("|cff808080" .. NS.Money(t.costMake) .. "|r") end
			elseif gNames and (t.fromTw or 0) == 0 then
				-- liegt beim Hersteller aus der Gilde
				r.right:SetText(L.SHOP_GC_AT_R:format(gNames))
				r.right:SetTextColor(0.4, 1, 0.6)
			elseif (t.fromTw or 0) > 0 then
				-- kommt von Twinks: die schicken es (bei ihnen steht dann "An <mich>")
				local who = {}
				for k, items in pairs(p.pull or {}) do
					if items[t.id] then who[#who + 1] = nameOf(k) end
				end
				table.sort(who)
				r.right:SetText(L.SHOP_FROM_TW:format(t.fromTw, #who > 0 and table.concat(who, ", ") or "Twinks"))
				r.right:SetTextColor(0.85, 0.6, 1)
			else
				r.right:SetText(L.SHOP_OK)
				r.right:SetTextColor(0.3, 1, 0.3)
			end
			-- kann ein eigener Char es herstellen: Selbst oder Kaufen, wer, Herstellen
			local opt = t.opt
			-- die Knoepfe Kaufen oder Herstellen stehen nur oben bei den Zwischenprodukten
			if opt and part ~= "buy" then
				local modes = NS.db.shopMode or {}
				local mode = modes[t.id]
				local mb = rowToggle(r, "mode", 60)
				mb:SetPoint("RIGHT", -4, 0)
				mb:SetText(t.make > 0 and L.SHOP_MODE_MAKE or L.SHOP_MODE_BUY)
				mb:SetActive(mode ~= nil)
				mb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				mb:SetScript("OnClick", function(_, btn)
					NS.db.shopMode = NS.db.shopMode or {}
					if btn == "RightButton" then
						NS.db.shopMode[t.id] = nil
					else
						NS.db.shopMode[t.id] = t.make > 0 and "buy" or "make"
					end
					draw()
				end)
				mb:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_TOP")
					GameTooltip:AddLine(L.SHOP_MODE_HEAD, 1, 0.82, 0)
					GameTooltip:AddDoubleLine(L.SHOP_MODE_BUYC, t.costBuy and NS.Money(t.costBuy) or "?", 1, 1, 1, 1, 1, 1)
					GameTooltip:AddDoubleLine(L.SHOP_MODE_MAKEC, t.costMake and NS.Money(t.costMake) or "?", 1, 1, 1, 1, 1, 1)
					GameTooltip:AddLine(mode and L.SHOP_MODE_FIXED or L.SHOP_MODE_AUTO, 0.6, 0.8, 1, true)
					GameTooltip:Show()
				end)
				mb:SetScript("OnLeave", function() GameTooltip:Hide() end)
				-- Herstellen mit dem Char, mit dem ich spiele. Ist ein Twink gewaehlt: grau "auf <Twink>"
				local st = t.step
				local w = 66
				if part == "make" and st and t.who then
					local cb = rowButton(r, "mcraft", 84, "")
					cb:SetPoint("RIGHT", mb, "LEFT", -4, 0)
					if isMe(t.who) then
						local open = profOpen(st.line)
						cb:SetText(open and L.SHOP_CRAFT or L.SHOP_CRAFT_OPEN)
						cb:Enable()
						cb:SetAlpha(1)
						cb:SetScript("OnClick", function() craftClick(st.rid, st.line, st.crafts) end)
						btnTip(cb, open and L.SHOP_CRAFT_TIP:format(st.crafts) or L.SHOP_CRAFT_OPEN_TIP)
					else
						twinkButton(cb, t.who)
					end
					w = w + 88
				end
				-- Menge und Preis ruecken links neben die Knoepfe
				r.rightPad = w
			elseif part == "gmake" or part == "opt" then
				-- kann nur jemand aus der Gilde herstellen: selbst waehlen, ob kaufen oder herstellen lassen
				local grid, _, gwho = NS.RecipeFor(t.id)
				local on = NS.db.matMake and NS.db.matMake[t.id]
				-- nur wo etwas fehlt oder schon gewaehlt ist, sonst stoert der Knopf
				if grid and (on or ((gwho or 0) > 0 and t.buy > 0)) then
					local mb = rowToggle(r, "gmode", 80)
					mb:SetPoint("RIGHT", -4, 0)
					if on then mb:SetText(L.SHOP_CONS_MAKE) else mb:SetText(L.SHOP_MODE_BUY) end
					mb:SetActive(on and true or false)
					mb:SetScript("OnClick", function()
						NS.db.matMake = NS.db.matMake or {}
						NS.db.matMake[t.id] = (not on) or nil
						draw()
					end)
					btnTip(mb, L.SHOP_GM_TIP)
					local w = 86
					if on then
						local b = rowButton(r, "gtrade", 84, L.SHOP_CONS_TRADE)
						b:SetPoint("RIGHT", mb, "LEFT", -4, 0)
						GC.TradeBtn(b, "mat", t.id)
						w = w + 88
						local names = GC.RecWho(grid)
						local gc = NS.db.matGc and NS.db.matGc[t.id]
						if #names > 0 or gc then GC.PlusBtn(r, "mat", t.id, names) end
						if gc then r.sub:SetText(r.sub:GetText() .. "  |cff66bbff" .. L.SHOP_MAKE_BY:format(nameOf(gc)) .. "|r") end
					end
					r.rightPad = w
				end
			end
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				pcall(GameTooltip.SetItemByID, GameTooltip, t.id)
				if t.price then
					GameTooltip:AddLine((t.vendor and (t.vendor == "est" and L.COST_VENDOR_EST or L.COST_VENDOR) or L.COST_EACH):format(NS.Money(t.price)), 1, 1, 1)
				end
				if t.make > 0 and t.who then GameTooltip:AddLine(L.SHOP_MAKE_INFO:format(t.make, t.who), 0.4, 0.75, 1, true) end
				-- wo es bei den Twinks liegt
				for _, e in ipairs(NS.TwinkStock(t.id)) do
					GameTooltip:AddDoubleLine(nameOf(e.name), table.concat(e.where, "  "), 0.85, 0.6, 1, 0.8, 0.8, 0.8)
				end
				if (t.fromTw or 0) > 0 then GameTooltip:AddLine(L.SHOP_FROM_TW_TIP, 0.85, 0.6, 1, true) end
				GameTooltip:Show()
			end)
		end
	end, tab == "cons" and L.SHOP_EMPTY_CONS or onPlan and #ents > 0 and L.SHOP_ALL or L.SHOP_EMPTY)
	if onPlan then
		foot:SetText(rows.foot or "")
		foot2:SetText(rows.foot2 or "")
	elseif #ents == 0 and #p.cons == 0 and #p.orders == 0 then
		foot:SetText("")
		foot2:SetText("")
	else
		-- Summe passend zum Reiter: Alles, nur Rezepte oder nur Consumables
		local pt = p
		if tab == "rec" or tab == "cons" then
			planOnly = tab
			local okT, pp = pcall(plan)
			planOnly = nil
			if okT and pp then pt = pp end
		end
		foot:SetText(pt.total > 0 and L.SHOP_TOTAL:format(NS.Money(pt.total)) or L.SHOP_ALL)
		foot2:SetText((pt.noPrice > 0 and (L.SHOP_NOPRICE:format(pt.noPrice) .. "   ") or "") .. L.SHOP_FOOT)
	end
end
NS.DrawShop = draw
function NS.ShopRedraw() if shop:IsShown() then draw() end end
-- nachgeladene Item Namen: Zettel neu zeichnen
if NS.OnItemNames then NS.OnItemNames(function() if shop:IsShown() then draw() end end) end

function NS.ShowShop()
	if not shop:IsShown() then
		local pos = NS.db and NS.db.shopPos
		if pos then
			shop:ClearAllPoints()
			shop:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
			if pos[5] then shop:SetSize(pos[5], pos[6]) end
		end
		shop:Show()
	end
	draw()
end
function NS.ToggleShop()
	if shop:IsShown() then shop:Hide() else NS.ShowShop() end
end
shop:SetScript("OnSizeChanged", function() draw() end)
-- Briefkasten auf oder zu: "An <Twink>" oder grau "auf <Twink>" gleich nachziehen
local lastSend, sendTick = nil, 0
shop:SetScript("OnUpdate", function(_, el)
	sendTick = sendTick + el
	if sendTick < 0.5 then return end
	sendTick = 0
	local now = sendReady()
	if now ~= lastSend then
		lastSend = now
		draw()
	end
end)

------------------------------------------------------------
-- Hergestellt: runterzaehlen. Beim neuen Einloggen ist der Zettel des Chars leer
------------------------------------------------------------
local function plain(n)
	if type(n) ~= "string" or NS.Secret(n) then return nil end
	return (n:gsub("^[^:]+:%s*", "")):lower()
end
local function crafted(spellID)
	if type(spellID) ~= "number" or NS.Secret(spellID) then return end
	local e = find(spellID)
	-- Rezept und Zauber haben nicht immer dieselbe Nummer: ueber den Namen
	local sn = plain(NS.Call("C_Spell.GetSpellName", spellID) or NS.Call("GetSpellInfo", spellID))
	if not e and sn then
		for _, x in ipairs(entries()) do
			if plain((NS.RecipeInfo(x.e.rid))) == sn then
				e = x.e
				break
			end
		end
	end
	if e then
		local _, out, qMin = NS.RecipeMats(e.rid)
		-- Verzauberung im Handel: die ist fuer den anderen, nicht fuer meinen Zettel
		if not out and tradeOpen() then return end
		-- fuer einen anderen eigenen Char bestellt: das Ergebnis merken, damit es zurueckgeschickt werden kann
		if e.by and NS.Short(e.by) ~= NS.Short(me()) then
			if out then addReturn(e.by, out, tonumber(qMin) or 1) end
		end
		e.made = (e.made or 0) + 1
		if not out then print(NS.CHAT_PROF .. L.SHOP_ENCH_DONE:format((NS.RecipeInfo(e.rid)) or "?")) end
		setCount(e.rid, (e.n or 1) - 1)
		return
	end
	for _, o in ipairs(ordersForMe()) do
		if o.rid == spellID or sn and plain((NS.RecipeInfo(o.rid))) == sn then
			-- Auftrag von einem anderen eigenen Char: eins weniger, das Fertige geht an ihn zurueck
			local _, _, qMin = NS.RecipeMats(o.rid)
			o.e.n = o.e.n - 1
			addReturn(o.by, o.id, tonumber(qMin) or 1)
			changed()
			return
		end
	end
end
local pending
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("BANKFRAME_OPENED")
ev:RegisterEvent("BANKFRAME_CLOSED")
ev:RegisterEvent("MERCHANT_SHOW")
ev:RegisterEvent("MERCHANT_CLOSED")
ev:RegisterEvent("MAIL_SHOW")
ev:RegisterEvent("MAIL_CLOSED")
ev:RegisterEvent("MAIL_INBOX_UPDATE")
ev:RegisterEvent("MAIL_SEND_SUCCESS")
ev:RegisterEvent("MAIL_FAILED")
pcall(ev.RegisterEvent, ev, "PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
pcall(ev.RegisterEvent, ev, "TRADE_SKILL_SHOW")
pcall(ev.RegisterEvent, ev, "TRADE_SKILL_CLOSE")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
ev:SetScript("OnEvent", function(_, event, a1, a2, a3)
	-- der Zettel bleibt beim Einloggen, wie er war
	if event == "PLAYER_ENTERING_WORLD" then
		-- die eigenen Wuensche an die Twinks werden beim ersten Zeichnen neu gerechnet
		if NS.db and NS.db.shopPull then NS.db.shopPull[NS.Short(me())] = nil end
		return
	end
	if event == "BANKFRAME_OPENED" then bankOpen = true end
	if event == "BANKFRAME_CLOSED" then bankOpen = false end
	if event == "MERCHANT_SHOW" then merchOpen = true end
	if event == "MERCHANT_CLOSED" then merchOpen = false end
	-- Versand bestaetigt oder abgelehnt (zb falscher Name)
	if event == "MAIL_SEND_SUCCESS" and not sentInfo then GC.MailSent(true) end
	if event == "MAIL_FAILED" and not sentInfo then GC.MailSent(false) end
	if event == "MAIL_SEND_SUCCESS" and sentInfo then
		print(NS.CHAT_PROF .. L.SHOP_SEND_DONE:format(sentInfo[1], sentInfo[2]))
		-- zuerst Zurueckgeschicktes, dann Bestellungen (die sind damit erledigt und gehen vom Zettel),
		-- dann was er von mir wollte, der Rest zaehlt als geschickt
		for iid, n in pairs(sentInfo.items or {}) do
			local who, all = sentInfo.who, n
			local r = NS.db.shopReturn and NS.db.shopReturn[who] and NS.db.shopReturn[who][iid] or 0
			local a = math.min(n, r)
			if a > 0 then subReturn(who, iid, a) end
			n = n - a
			for _, x in ipairs(entries()) do
				if n <= 0 then break end
				local e = x.e
				if e.by and NS.Short(e.by) == NS.Short(who) then
					local _, outId, qMin = NS.RecipeMats(e.rid)
					if outId == iid then
						-- erst unterwegs: vom Zettel geht es, wenn der Besteller es aus der Post holt
						local yield = math.max(1, tonumber(qMin) or 1)
						local room = (e.n or 1) * yield - (e.shipped or 0)
						local done = math.min(room, n)
						if done > 0 then
							n, all = n - done, all - done
							e.shipped = (e.shipped or 0) + done
						end
					end
				end
			end
			local pi = pullItems(who)
			local b = math.min(n, pi and pi[iid] or 0)
			if b > 0 then subPull(who, iid, b) end
			-- unterwegs zu ihm, bis er seine Post liest (Bestellungen vom Zettel zaehlt e.shipped)
			if all > 0 then addSent(who, iid, all) end
		end
		local cb = sentInfo.after
		sentInfo = nil
		if cb then C_Timer.After(0.6, function() cb(true) end) end
	elseif event == "MAIL_FAILED" and sentInfo then
		print(NS.CHAT_PROF .. L.SHOP_SEND_FAILED:format(sentInfo[1]))
		local cb = sentInfo.after
		sentInfo = nil
		if cb then cb(false) end
	end
	if event == "MAIL_SHOW" then
		mailOpen = true
		mailFrameSeen = false
		C_Timer.After(0.5, function() mailFrameSeen = mailOpen and MailFrame and MailFrame:IsShown() or false end)
		local x, y, map = myPos()
		mailPos = x and { x, y, map } or nil
	end
	if event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
		local t = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.MailInfo
		if t and a1 == t then
			mailOpen = false
			mailBtn:Hide()
		end
		return
	end
	if event == "MAIL_CLOSED" then
		mailOpen = false
		mailBtn:Hide()
	end
	-- Post neu lesen, solange der Briefkasten offen ist (auch wenn von Hand genommen wird)
	-- (gleich beim Oeffnen ist sie manchmal noch nicht geladen, das ist dann nicht "alles geholt")
	if (event == "MAIL_INBOX_UPDATE" or event == "MAIL_SHOW" and (GetInboxNumItems() or 0) > 0) and mailOpen and not taking then scanMail() end
	if event == "UNIT_SPELLCAST_SUCCEEDED" then
		if a1 == "player" and (NS.ShopCount() > 0 or NS.db and next(NS.db.shopOrder or {})) then pcall(crafted, a3) end
		return
	end
	-- Bestand oder Namen geaendert: gebuendelt neu zeichnen
	if not shop:IsShown() or pending or (event == "GET_ITEM_INFO_RECEIVED" and KeineZeitGuild.bulkItem[a1]) then return end
	pending = true
	C_Timer.After(0.5, function()
		pending = nil
		draw()
	end)
end)

-- Teile des Zettels fuer den Rundgang (Test Addon)
function NS.ShopParts()
	return { shop = shop, bankBtn = bankBtn, merchBtn = merchBtn, mailBtn = mailBtn, auct = auct, list = list, clearBtn = clearBtn, swapBtn = swapBtn, sendAllBtn = sendAllBtn, foot = foot }
end
