-- Keine Zeit Guild Tools: Consumables. Was will ich dabei haben, was habe ich (Taschen, Bank), was fehlt,
-- und wie komme ich dran: herstellen lassen (Mats, wer kann es, Handel) oder im AH kaufen (Auctionator)
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.AddPage then return end
local T, L, P = G.Tools, G.L, G.Tools.Planer
local U = T.UI
local D = KeineZeitVerbrauch_Daten or { items = {} }

local C = {}
T.Consumables = C

-- Klassenreagenzien vom Haendler (Auswahl, Rest kann man reinziehen)
local REAGENTS = {
	ROGUE = { 5140, 5530 },
	MAGE = { 17020, 17031, 17032, 17056 },
	PRIEST = { 17029, 17028, 17056 },
	PALADIN = { 21177, 17033 },
	SHAMAN = { 17030, 17057, 17058 },
	DRUID = { 17026, 17038, 17037, 17036, 17035, 17034, 17021 },
	WARLOCK = { 5565, 16583 },
	HUNTER = { 18042, 15997, 11285, 11284 },
	WARRIOR = {},
}

------------------------------------------------------------
-- Speicher pro Char: Liste { {id, want}, ... }, Farbgrenzen, Bankbestand
------------------------------------------------------------
local function db()
	local c = KeineZeitGuildToolsCharDB
	if not c then return nil end
	c.cs = c.cs or {}
	local d = c.cs
	-- eine Liste pro Spec. Die alte gemeinsame Liste gilt fuer beide weiter
	d.lists = d.lists or {}
	if d.list then
		d.lists[1] = d.lists[1] or d.list
		if not d.lists[2] then
			d.lists[2] = {}
			for _, e in ipairs(d.list) do d.lists[2][#d.lists[2] + 1] = { id = e.id, want = e.want } end
		end
		d.list = nil
	end
	d.lists[1] = d.lists[1] or {}
	d.lists[2] = d.lists[2] or {}
	d.red = d.red or 30
	d.yellow = d.yellow or 70
	d.bank = d.bank or {}
	d.win = d.win or { show = false, missing = false, locked = false, cols = 8, size = 32 }
	if d.win.mm == nil then d.win.mm = true end
	return d
end
C.DB = db
local function find(id)
	local d = db()
	for i, e in ipairs(d and C.List() or {}) do
		if e.id == id then return e, i end
	end
end
-- welche Spec man gerade bearbeitet (Standard: die aktive), und ihre Liste
function C.EditSpec()
	-- gewaehlte Spec wird gemerkt (pro Char). nil = automatisch die aktive
	local d = db()
	return (d and d.spec) or (P and P.ActiveSpec and P.ActiveSpec()) or 1
end
function C.List(spec)
	local d = db()
	if not d then return {} end
	return d.lists[spec or C.EditSpec()] or d.lists[1]
end
function C.Add(id, want, spec)
	local d = db()
	if not d or type(id) ~= "number" then return false end
	local list = C.List(spec)
	for _, e in ipairs(list) do
		if e.id == id then return false end
	end
	list[#list + 1] = { id = id, want = want or 1 }
	G.Changed()
	return true
end
function C.Remove(id)
	local _, i = find(id)
	if i then
		table.remove(C.List(), i)
		G.Changed()
	end
end
-- Alternativen: ein Eintrag kann mehrere gleichwertige Items haben, gezaehlt wird zusammen
function C.Ids(e)
	local out = { e.id }
	for _, a in ipairs(e.alts or {}) do out[#out + 1] = a end
	return out
end
-- steht das Item schon irgendwo in der Liste (als Eintrag oder als Alternative)?
function C.InList(id, spec)
	for _, e in ipairs(C.List(spec)) do
		if e.id == id then return e end
		for _, a in ipairs(e.alts or {}) do
			if a == id then return e end
		end
	end
end
function C.AddAlt(mainId, id, spec)
	local e = nil
	for _, x in ipairs(C.List(spec)) do
		if x.id == mainId then e = x end
	end
	if not e or type(id) ~= "number" or C.InList(id, spec) then return false end
	e.alts = e.alts or {}
	e.alts[#e.alts + 1] = id
	G.Changed()
	return true
end
function C.RemoveAlt(mainId, id)
	local e = find(mainId)
	if not e or not e.alts then return end
	for i = #e.alts, 1, -1 do
		if e.alts[i] == id then table.remove(e.alts, i) end
	end
	if #e.alts == 0 then e.alts = nil end
	G.Changed()
end
-- Bestand eines Eintrags: alle Alternativen zusammen
function C.HaveAll(e)
	local b, k, o, m = 0, 0, 0, 0
	for _, id in ipairs(C.Ids(e)) do
		local b1, k1, o1, m1 = C.Have(id)
		b, k, o, m = b + b1, k + k1, o + o1, m + m1
	end
	return b, k, o, m
end
-- Preis pro Stueck: fertig im AH oder ueber die Mats, das Billigere. nil, wenn nichts bekannt
function C.UnitCost(id)
	local best, how = C.Price(id), "buy"
	local rec = C.Recipe(id)
	if rec and #rec.mats > 0 then
		local sum = 0
		for _, m in ipairs(rec.mats) do
			local p = C.Price(m.id)
			if not p then
				sum = nil
				break
			end
			sum = sum + p * m.count
		end
		if sum then
			sum = sum / rec.per
			if not best or sum < best then best, how = sum, "craft" end
		end
	end
	return best, how
end
-- die guenstigste Alternative (ohne bekannte Preise die erste)
function C.Cheapest(e)
	if not e.alts or #e.alts == 0 then return e.id end
	local bestId, bestCost = e.id, nil
	for _, id in ipairs(C.Ids(e)) do
		local c = C.UnitCost(id)
		if c and (not bestCost or c < bestCost) then bestId, bestCost = id, c end
	end
	return bestId
end
-- quiet: nur speichern, ohne alles neu zu zeichnen (beim Tippen, sonst klemmt das naechste Feld kurz)
function C.SetWant(id, n, quiet)
	local e = find(id)
	if e then
		e.want = math.max(0, math.min(9999, n))
		if quiet then
			if C.LayoutWin then C.LayoutWin() end
		else
			G.Changed()
		end
	end
end
-- vom Planer: das angezeigte Set, Startmenge 1, was schon drin ist bleibt
function C.Receive(picks, spec)
	local n = 0
	for _, p in ipairs(picks or {}) do
		if not C.InList(p.id, spec) and C.Add(p.id, 1, spec) then
			n = n + 1
			-- Oder Feld aus dem Planer: die anderen kommen als Alternativen dazu
			for _, a in ipairs(p.alts or {}) do C.AddAlt(p.id, a, spec) end
		end
	end
	return n
end

------------------------------------------------------------
-- Bestand: Taschen, Bank (die Bank merken wir uns beim Besuch, das Spiel kennt sie nicht immer)
------------------------------------------------------------
local bankOpen = false
local function count(id, bank)
	local n = G.Call("GetItemCount", id, bank)
	if type(n) ~= "number" then n = G.Call("C_Item.GetItemCount", id, bank) end
	return type(n) == "number" and n or 0
end
-- Rueckgabe: Taschen, Bank, woanders (andere Chars), Post (dieser Char)
function C.Have(id)
	local bags = count(id, false)
	local d = db()
	local bank = 0
	local mine = C.MyInv and C.MyInv()
	if bankOpen then
		bank = math.max(0, count(id, true) - bags)
	elseif mine and mine.bankT then
		-- ganze Bank beim letzten Besuch gemerkt
		bank = mine.bank[id] or 0
	elseif d then
		bank = d.bank[id] or math.max(0, count(id, true) - bags)
	end
	local other = C.Elsewhere and C.Elsewhere(id) or 0
	local mail = mine and mine.mail and mine.mail[id] or 0
	return bags, bank, other, mail
end
-- eigene Bank und Post, nur was da ist: "   Bank 5   Post 40"
function C.OwnText(bank, mail, bags)
	local t = ""
	if (bags or 0) > 0 then t = t .. "   " .. L.CS_AT_BAGS .. " " .. bags end
	if (bank or 0) > 0 then t = t .. "   " .. L.CS_AT_BANK .. " " .. bank end
	if (mail or 0) > 0 then t = t .. "   " .. L.CS_AT_MAIL .. " " .. mail end
	return t ~= "" and ("|cff999999" .. t .. "|r") or ""
end
-- hinter "fehlen": eigene Post, nur wenn was da ist
function C.ExtraText(it)
	local t = ""
	if it.buyCheaper then t = t .. "   |cff40ff40" .. L.CS_BUY_CHEAPER .. "|r" end
	if it.nAlt then t = t .. "   |cff40ff40" .. L.CS_CHEAPEST_OF:format(it.nAlt) .. "|r" end
	if (it.mail or 0) > 0 then t = t .. "   " .. L.CS_AT_MAIL .. " " .. it.mail end
	return t
end
-- "Taschen 8   Bank 0", Post nur wenn was drin ist
function C.HaveText(bags, bank, mail)
	return L.CS_HAVE:format(bags, bank) .. ((mail or 0) > 0 and ("   " .. L.CS_AT_MAIL .. " " .. mail) or "")
end
local function rememberBank()
	if bankOpen and C.ScanBank then C.ScanBank() end
end
-- Farbe nach Anteil Taschen zu Soll
function C.Color(have, want)
	local d = db()
	if not want or want <= 0 then return 0.6, 0.6, 0.6 end
	local pct = have / want * 100
	if pct < (d and d.red or 30) then return 1, 0.3, 0.3 end
	if pct < (d and d.yellow or 70) then return 1, 0.82, 0 end
	return 0.3, 1, 0.3
end

------------------------------------------------------------
-- Preise und Rezepte: aus dem Berufe Addon, sonst direkt von Auctionator
------------------------------------------------------------
-- Preise und Rezepte aendern sich selten: kurz merken statt bei jedem Zeichnen neu fragen
local priceCache, recipeCache = {}, {}
function C.Price(id)
	local c = priceCache[id]
	local now = GetTime()
	if c and now - c.t < 30 then return c.p end
	local p = C.PriceRaw(id)
	priceCache[id] = { t = now, p = p }
	return p
end
-- Haendler: was es beim Haendler gibt, kauft man dort. Preise lernt das Addon beim Haendler (Account weit),
-- dazu eine Liste mit bekannten Haendler Sachen (Phiolen, Gewuerze, Faden, Flussmittel ...)
local VENDOR_ITEMS = {
	[3371] = true, [3372] = true, [8925] = true, [18256] = true,                     -- Phiolen
	[2678] = true, [2692] = true, [3713] = true, [159] = true, [1179] = true, [4289] = true, -- Gewuerze, Wasser, Milch, Salz
	[2320] = true, [2321] = true, [4291] = true, [8343] = true, [14341] = true,        -- Faden
	[2324] = true, [2604] = true, [4340] = true,                                       -- Bleiche, Farben
	[2880] = true, [3466] = true, [18567] = true, [3857] = true,                       -- Flussmittel, Kohle
	[4399] = true, [4400] = true, [4470] = true, [11291] = true, [6217] = true,         -- Schaefte, Holz, Kupferrute
}
local function vendorDB()
	local a = KeineZeitGuildToolsDB
	if not a then return nil end
	a.vendor = a.vendor or {}
	return a.vendor
end
function C.VendorPrice(id)
	local v = vendorDB()
	return v and v[id] or nil
end
-- gibt es das beim Haendler (gelernt oder aus der Liste)?
function C.IsVendor(id)
	return C.VendorPrice(id) ~= nil or VENDOR_ITEMS[id] == true
end
function C.ScanMerchant()
	local v = vendorDB()
	local n = G.Call("GetMerchantNumItems")
	if not v or type(n) ~= "number" then return end
	for i = 1, n do
		-- die Funktion steckt in den Berufen, dort auch fuer den neuen Client
		local id, price, qty, avail, ext
		if G.MerchantItem then id, price, qty, avail, ext = G.MerchantItem(i) end
		-- nur normale Ware ohne Begrenzung (keine Abzeichen, keine begrenzten Rezepte)
		if id and type(price) == "number" and price > 0 and not ext and (avail == -1 or avail == nil) then
			v[id] = price / math.max(1, type(qty) == "number" and qty or 1)
		end
	end
	wipe(priceCache)
end
function C.PriceRaw(id)
	local ah
	if G.Price then ah = G.Price(id) end
	if not ah then
		local api = Auctionator and Auctionator.API and Auctionator.API.v1
		if api and api.GetAuctionPriceByItemID then
			local ok, p = pcall(api.GetAuctionPriceByItemID, "KeineZeitGuildTools", id)
			if ok and type(p) == "number" then ah = p end
		end
	end
	-- beim Haendler: dessen Preis, ausser das AH ist billiger
	local v = C.VendorPrice(id)
	if v and (not ah or v <= ah) then return v end
	return ah
end
-- wird das beim Haendler gekauft (und nicht im AH)?
function C.FromVendor(id)
	local v = C.VendorPrice(id)
	if v then
		local p = C.Price(id)
		return p == v
	end
	return VENDOR_ITEMS[id] == true
end
function C.Money(c)
	if G.Money then return G.Money(c) end
	local s = G.Call("GetCoinTextureString", math.floor(c or 0))
	return type(s) == "string" and s or tostring(math.floor((c or 0) / 10000)) .. "g"
end
-- Rezept fuer ein Item: Rezept, Beruf, Mats pro Herstellen, Menge pro Herstellen, Hersteller
function C.Recipe(id)
	local c = recipeCache[id]
	local now = GetTime()
	if c and now - c.t < 30 then return c.r end
	local r = C.RecipeRaw(id)
	recipeCache[id] = { t = now, r = r }
	return r
end
function C.RecipeRaw(id)
	if not G.RecipeFor then return nil end
	local ok, rid, line = pcall(G.RecipeFor, id)
	if not ok or not rid then return nil end
	local mats, _, qMin = {}, nil, 1
	if G.RecipeMats then
		local ok2, m, _, q = pcall(G.RecipeMats, rid)
		if ok2 and type(m) == "table" then mats, qMin = m, q or 1 end
	end
	local who = {}
	if G.WhoIndex and line then
		local ok3, idx = pcall(G.WhoIndex, line)
		if ok3 and idx and idx[rid] then who = idx[rid] end
	end
	return { recipe = rid, line = line, mats = mats, per = math.max(1, qMin or 1), who = who }
end

-- Einmal mehr als das Soll (+ und - im Einkaufszettel): d.more[Item] = Menge, die man am Ende haben will.
-- Liegt sie in Taschen und Bank, gilt wieder das Soll. Gibt die Menge zurueck und wie viel davon extra ist
local function goalOf(d, e, have)
	local want, m = e.want or 0, d.more and d.more[e.id]
	if m and (m <= want or have >= m) then d.more[e.id], m = nil, nil end
	return m or want, m and m - want or 0
end
-- n: so viel mehr oder weniger als jetzt, nie unter das Soll
function C.More(id, n)
	local d, want = db(), nil
	for s = 1, d and 2 or 0 do
		if d.both or s == C.EditSpec() then
			for _, e in ipairs(C.List(s)) do
				if e.id == id then want = math.max(want or 0, e.want or 0) end
			end
		end
	end
	if not want then return end
	d.more = d.more or {}
	local m = math.min(want + 9999, (d.more[id] or want) + n)
	d.more[id] = m > want and m or nil
	G.Changed()
end
-- Was unter dem Soll ist: { main, ids, short = fehlt in Taschen und Bank, miss = davon nirgends da, extra, other, mail, specs }.
-- Mit d.both aus beiden Specs. Was in beiden steht, braucht man nur einmal: dann zaehlt, wo mehr fehlt, und gekauft wird,
-- was fuer beide passt
local function short2(d)
	local out, first = {}, C.EditSpec()
	for k = 1, d.both and 2 or 1 do
		local s = k == 1 and first or 3 - first
		local before = #out
		for _, e in ipairs(C.List(s)) do
			local bags, bank, other, mail = C.HaveAll(e)
			local want, extra = goalOf(d, e, bags + bank)
			-- gruen (Taschen und Bank ueber "Gelb unter"): wird nicht nachgekauft. Darunter bis zur vollen Menge
			local green = want > 0 and extra == 0 and (bags + bank) * 100 / want >= (d.yellow or 70)
			local x = { main = e.id, ids = C.Ids(e), short = want - bags - bank, extra = extra, other = other, mail = mail, specs = { s } }
			x.miss = math.max(0, x.short - other - mail)
			if x.short > 0 and not green then
				local same, ids
				for i = 1, k == 2 and before or 0 do
					local o = out[i]
					ids = {}
					if #o.specs == 1 then
						for _, a in ipairs(o.ids) do for _, b in ipairs(x.ids) do if a == b then ids[#ids + 1] = a end end end
					end
					if #ids > 0 then same = o break end
				end
				if same then
					same.ids, same.specs = ids, { 1, 2 }
					for _, f in ipairs({ "short", "miss", "other", "mail" }) do same[f] = math.max(same[f], x[f]) end
					same.extra = math.min(same.extra, x.extra)
				else
					out[#out + 1] = x
				end
			end
		end
	end
	return out
end
-- Was fehlt (Soll minus Taschen minus Bank), wie oft herstellen, welche Mats insgesamt
function C.Plan()
	local d = db()
	local out = { items = {}, mats = {}, matOrder = {}, buyAll = 0, buyMats = 0, noPrice = false }
	C.matIds = {}
	for _, e in ipairs(d and short2(d) or {}) do
		local miss = e.miss
		if miss > 0 then
			-- bei Alternativen kommt der Rest komplett auf die guenstigste
			local cid = C.Cheapest({ id = e.ids[1], alts = { unpack(e.ids, 2) } })
			local rec = C.Recipe(cid)
			local it = { id = cid, main = e.main, extra = e.extra, specs = d.both and e.specs or nil, miss = miss, rec = rec, price = C.Price(cid),
				other = e.other, mail = e.mail, nAlt = #e.ids > 1 and #e.ids or nil }
			if rec and #rec.mats > 0 then
				it.crafts = math.ceil(miss / rec.per)
				it.matCost = 0
				for _, m in ipairs(rec.mats) do
					local need = m.count * it.crafts
					C.matIds[m.id] = true
					local t = out.mats[m.id]
					if not t then
						t = { id = m.id, need = 0, uses = {} }
						out.mats[m.id] = t
						out.matOrder[#out.matOrder + 1] = m.id
					end
					t.need = t.need + need
					t.uses[#t.uses + 1] = { id = cid, n = need }
					local mp = C.Price(m.id)
					if mp then it.matCost = it.matCost + mp * need else it.matNoPrice = true end
				end
			end
			if it.price then out.buyAll = out.buyAll + it.price * miss else out.noPrice = true end
			-- fertig im AH billiger als die Mats: dann wird das Item gekauft statt hergestellt (Auctionator)
			it.buyCheaper = it.crafts and it.price and not it.matNoPrice and it.price * miss < (it.matCost or 0) or nil
			out.items[#out.items + 1] = it
		end
	end
	-- Mats: was ich schon habe, was noch zu kaufen ist
	for _, id in ipairs(out.matOrder) do
		local t = out.mats[id]
		local bags, bank, other, mail = C.Have(id)
		t.have = bags + bank + other + mail
		t.bags, t.bank, t.mail = bags, bank, mail
		t.buy = math.max(0, t.need - t.have)
		local p = C.Price(id)
		if p then out.buyMats = out.buyMats + p * t.buy elseif t.buy > 0 then out.noPrice = true end
	end
	-- was nicht herstellbar ist, zaehlt bei "Mats kaufen" mit seinem AH Preis
	for _, it in ipairs(out.items) do
		if not it.crafts and it.price then out.buyMats = out.buyMats + it.price * it.miss end
	end
	return out
end

-- fuer den Einkaufszettel: was in Taschen und Bank noch fehlt, aber schon irgendwo liegt (Post, Twinks).
-- { ids = gleichwertige Items, short = wie viele, full = muss nichts mehr gekauft werden }
function C.ZettelCovered()
	local out = {}
	local d = db()
	if not d or (T.Enabled and not T.Enabled("cs")) then return out end
	for _, e in ipairs(short2(d)) do
		if e.other + e.mail > 0 then out[#out + 1] = { ids = e.ids, short = e.short, full = e.miss == 0 } end
	end
	return out
end

-- fuer den Einkaufszettel der Berufe: was fehlt (Item, Menge, wird es hergestellt)
function C.ZettelNeeds()
	local out = {}
	-- Consumables in den Tools ausgeschaltet: nichts davon auf den Zettel
	if T.Enabled and not T.Enabled("cs") then return out end
	for _, it in ipairs(C.Plan().items) do
		-- rec: Rezept (auch von Gildies, dann mit Handeln), buyCheaper: fertig kaufen ist billiger als die Mats
		out[#out + 1] = { id = it.id, main = it.main, extra = it.extra, specs = it.specs, miss = it.miss, crafts = it.crafts, rec = it.rec, price = it.price,
			matCost = it.matCost, buyCheaper = it.buyCheaper }
	end
	return out
end
-- mit den Berufen gibt es nur einen Einkaufszettel: dann der, sonst das eigene Fenster
local function zettel() return G.ToggleShop and G.ShowShop and _G.KeineZeitGPShop end
function C.ShopShown()
	local z = zettel()
	if z then return z:IsShown() end
	return C.Shop and C.Shop:IsShown()
end

------------------------------------------------------------
-- An Auctionator: fehlende Mats (und was nicht herstellbar ist) als Einkaufsliste
------------------------------------------------------------
function C.ToAuctionator()
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not (api and api.CreateShoppingList and api.ConvertToSearchString) then
		print(G.CHAT_BASE .. L.CS_NO_AUCTIONATOR)
		return
	end
	local plan = C.Plan()
	local terms = {}
	local function add(id, n)
		-- Haendler Ware kauft man nicht im AH
		if n <= 0 or C.FromVendor(id) then return end
		local name = P.Name(id)
		local ok, s = pcall(api.ConvertToSearchString, "KeineZeitGuildTools", { searchString = name, isExact = true, quantity = n })
		if ok and type(s) == "string" then terms[#terms + 1] = s end
	end
	-- pro Item: fertig kaufen, wenn es nicht herstellbar ist oder fertig im AH billiger als die Mats
	local need = {}
	for _, it in ipairs(plan.items) do
		if not it.crafts or it.buyCheaper then
			add(it.id, it.miss)
		else
			for _, m in ipairs(it.rec.mats) do need[m.id] = (need[m.id] or 0) + m.count * it.crafts end
		end
	end
	-- Mats nur fuer das, was hergestellt wird, abzueglich was schon da ist
	for _, id in ipairs(plan.matOrder) do
		local t = plan.mats[id]
		add(id, math.max(0, (need[id] or 0) - (t.have or 0)))
	end
	if #terms == 0 then
		print(G.CHAT_BASE .. L.CS_NOTHING)
		return
	end
	local ok, err = pcall(api.CreateShoppingList, "KeineZeitGuildTools", L.CS_LIST_NAME, terms)
	print(G.CHAT_BASE .. (ok and L.CS_AUCT_DONE:format(#terms) or (L.CS_NO_AUCTIONATOR .. " " .. tostring(err))))
end

------------------------------------------------------------
-- Handel: Mats fuer den Hersteller einlegen (pro Handel 6 Plaetze)
------------------------------------------------------------
local given = {} -- pro Handelspartner: Item -> schon gegeben (diese Sitzung)
local snapshot = {}
local partner
local function short(n) return G.Short and G.Short(n) or n end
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

------------------------------------------------------------
-- Bestand aller eigenen Chars (gleicher Realm, gleiche Fraktion): Taschen, Bank, Post.
-- Account weit gespeichert. Taschen beim Einloggen und wenn sich was aendert, Bank beim Besuch,
-- Post beim Oeffnen vom Briefkasten
------------------------------------------------------------
-- alte Eintraege nur mit Vorname ("Bank"): ganzen Namen aus den bekannten eigenen Chars holen
-- (Berufe kennt alle eigenen Chars mit Vor und Nachname) und umbenennen. Einmal pro Sitzung
local elseCache = {}
local fullDone, fullTried = false, -100
local function fullNames(root)
	local db = G.db
	local known = {}
	for _, t in ipairs({ db and db.myChars or {}, db and db.chars or {} }) do
		for n in pairs(t) do
			if type(n) == "string" then
				local full = G.Short and G.Short(n) or n
				local first = full:match("^(%S+) ")
				if first then
					-- gibt es zwei Chars mit dem gleichen Vornamen, lieber nichts raten
					if known[first] and known[first] ~= full then known[first] = false else known[first] = full end
				end
			end
		end
	end
	local done = true
	for name, c in pairs(root) do
		if type(name) == "string" and not name:find(" ") then
			local full = known[name]
			if full and not root[full] then
				root[full] = c
				root[name] = nil
			elseif not full then
				done = false
			end
		end
	end
	wipe(elseCache)
	return done
end
local function invRoot()
	local a = KeineZeitGuildToolsDB
	if not a then return nil end
	local realm = G.Call("GetRealmName")
	local fac = G.Call("UnitFactionGroup", "player")
	if type(realm) ~= "string" or type(fac) ~= "string" then return nil end
	a.inv = a.inv or {}
	local key = realm .. "|" .. fac
	a.inv[key] = a.inv[key] or {}
	local root = a.inv[key]
	-- Rest aus der Berufe Tour: dort hiess der eigene Char kurz "Brakka Eisenfaust" und Taschen oder Post
	-- wurden unter diesem Namen gemerkt. Den Demo Char einmal wegraeumen (ausser jemand heisst wirklich so)
	if not a.demoInvFix then
		a.demoInvFix = true
		if not G.demoWorld then
			local mine = (G.RealMe or G.Me)()
			mine = type(mine) == "string" and (G.Short and G.Short(mine) or mine) or ""
			for _, r in pairs(a.inv) do
				for _, n in ipairs({ "Brakka Eisenfaust", "Brakka" }) do
					if n ~= mine and type(r) == "table" then r[n] = nil end
				end
			end
		end
	end
	-- alle 10 Sekunden schauen, bis alle Namen ganz sind (Berufe laden die Chars evtl. spaeter)
	if not fullDone and GetTime() - fullTried > 10 then
		fullTried = GetTime()
		fullDone = fullNames(root)
	end
	return root
end
-- ganzer Name (auf Forever Vor und Nachname, zb "Bank Samanoske"), ohne Realm
local function myName()
	local n = (G.RealMe or G.Me)()
	if type(n) ~= "string" or n == "" then n = G.Call("UnitName", "player") end
	if type(n) ~= "string" then return nil end
	return G.Short and G.Short(n) or n
end
function C.MyInv()
	-- waehrend einer Tour (Demo Welt) ist der eigene Name erfunden: nichts merken
	if G.demoWorld then return nil end
	local r, me = invRoot(), myName()
	if not r or not me then return nil end
	if not r[me] then
		-- frueher nur mit Vorname gespeichert: uebernehmen
		local first = G.Call("UnitName", "player")
		if type(first) == "string" and first ~= me and r[first] then
			r[me] = r[first]
			r[first] = nil
			wipe(elseCache)
		end
	end
	r[me] = r[me] or { bags = {}, bank = {}, mail = {} }
	return r[me], me
end
local function scan(bags)
	local out = {}
	for _, bag in ipairs(bags) do
		for slot = 1, numSlots(bag) do
			local id, cnt = bagInfo(bag, slot)
			if id and cnt and cnt > 0 then out[id] = (out[id] or 0) + cnt end
		end
	end
	return out
end
-- Taschen mit Reagenzientasche, Bank Taschen danach (Grundfenster)
local function bagList() return G.BagIds() end
local function bankList() return G.BankBagIds() end
function C.ScanBags()
	local m = C.MyInv()
	if not m then return end
	m.bags = scan(bagList())
	m.t = time()
	wipe(elseCache)
end
function C.ScanBank()
	local m = C.MyInv()
	if not m then return end
	m.bank = scan(bankList())
	m.bankT = time()
	wipe(elseCache)
end
function C.ScanMail()
	local m = C.MyInv()
	if not m then return end
	local n = G.Call("GetInboxNumItems")
	if type(n) ~= "number" then return end
	local out = {}
	for i = 1, n do
		for a = 1, ATTACHMENTS_MAX_RECEIVE or 12 do
			local link = G.Call("GetInboxItemLink", i, a)
			local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
			if id then
				local r = { G.Call("GetInboxItem", i, a) }
				-- neu: Name, ItemID, Icon, Anzahl. Alt: Name, Icon, Anzahl
				local cnt = type(r[2]) == "number" and r[4] or r[3]
				cnt = type(cnt) == "number" and cnt or 1
				out[id] = (out[id] or 0) + cnt
			end
		end
	end
	m.mail = out
	m.mailT = time()
	wipe(elseCache)
end
-- Summe woanders: alles von den anderen Chars (Taschen, Bank, Post)
function C.Elsewhere(id)
	if elseCache[id] then return elseCache[id] end
	local r, me = invRoot(), myName()
	local n = 0
	for name, c in pairs(r or {}) do
		if name ~= me then
			n = n + ((c.bags or {})[id] or 0) + ((c.bank or {})[id] or 0) + ((c.mail or {})[id] or 0)
		end
	end
	elseCache[id] = n
	return n
end
-- alle gemerkten Chars dieses Kontos (Name -> Taschen, Bank, Post), zb fuer gleiche Vornamen
function C.AllChars() return invRoot() or {} end
-- Wo liegt was: { { who, where, n }, ... }, dieser Char zuerst
function C.Where(id)
	local out = {}
	local bags, bank = C.Have(id)
	local me = myName()
	if bags > 0 then out[#out + 1] = { me, L.CS_AT_BAGS, bags, true } end
	if bank > 0 then out[#out + 1] = { me, L.CS_AT_BANK, bank, true } end
	local r = invRoot() or {}
	local mine = r[me or ""]
	if mine and (mine.mail or {})[id] then out[#out + 1] = { me, L.CS_AT_MAIL, mine.mail[id], true } end
	local names = {}
	for name in pairs(r) do
		if name ~= me then names[#names + 1] = name end
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local c = r[name]
		for _, w in ipairs({ { "bags", L.CS_AT_BAGS }, { "bank", L.CS_AT_BANK }, { "mail", L.CS_AT_MAIL } }) do
			local v = (c[w[1]] or {})[id]
			if v and v > 0 then out[#out + 1] = { name, w[2], v } end
		end
	end
	return out
end
-- Zeilen unter einem Item: pro Char "Name   Taschen 6   Bank 3   Post 2".
-- nur Twinks, der eigene Char steht schon in der Zeile darueber
function C.WhereRows(id)
	local by, order = {}, {}
	for _, w in ipairs(C.Where(id)) do
		-- nur Twinks: was der eigene Char hat (Taschen, Bank, Post), steht schon in der Zeile darueber
		local skip = w[4]
		if not skip then
			if not by[w[1]] then
				by[w[1]] = {}
				order[#order + 1] = w[1]
			end
			table.insert(by[w[1]], w[2] .. " " .. w[3])
		end
	end
	local out = {}
	for _, n in ipairs(order) do out[#out + 1] = n .. ":   " .. table.concat(by[n], "   ") end
	return out
end
-- Tooltip Zeilen: wo liegt was
function C.AddWhere(tt, id)
	local list = C.Where(id)
	if #list == 0 then return end
	tt:AddLine(" ")
	tt:AddLine(L.CS_WHERE, 1, 0.82, 0)
	for _, w in ipairs(list) do
		if w[4] then
			tt:AddDoubleLine(w[1] .. " (" .. w[2] .. ")", tostring(w[3]), 0.4, 1, 0.4, 1, 1, 1)
		else
			tt:AddDoubleLine(w[1] .. " (" .. w[2] .. ")", tostring(w[3]), 0.55, 0.75, 1, 1, 1, 1)
		end
	end
end
local function pickup(bag, slot)
	if C_Container and C_Container.PickupContainerItem then return C_Container.PickupContainerItem(bag, slot) end
	return PickupContainerItem(bag, slot)
end
local function split(bag, slot, n)
	if C_Container and C_Container.SplitContainerItem then return C_Container.SplitContainerItem(bag, slot, n) end
	return SplitContainerItem(bag, slot, n)
end
local function tradeItemId(i)
	local link = G.Call("GetTradePlayerItemLink", i)
	if type(link) ~= "string" then return nil end
	local id = link:match("item:(%d+)")
	return id and tonumber(id)
end
local function tradeWindow()
	local out, free = {}, {}
	for i = 1, 6 do
		local id = tradeItemId(i)
		if id then
			local _, _, n = G.Call("GetTradePlayerItemInfo", i)
			out[id] = (out[id] or 0) + (type(n) == "number" and n or 1)
		else
			free[#free + 1] = i
		end
	end
	return out, free
end
-- welche Mats bekommt dieser Partner: fuer alles Fehlende, das er herstellen kann
function C.MatsFor(name)
	local plan = C.Plan()
	local need, items = {}, {}
	for _, it in ipairs(plan.items) do
		if it.crafts and it.rec then
			local can = false
			for _, w in ipairs(it.rec.who) do
				if short(w) == short(name) then can = true end
			end
			if can then
				items[#items + 1] = it.id
				for _, m in ipairs(it.rec.mats) do need[m.id] = (need[m.id] or 0) + m.count * it.crafts end
			end
		end
	end
	return need, items
end
function C.FillTrade()
	if not partner then return end
	local need = C.MatsFor(partner)
	local inWin, free = tradeWindow()
	local g = given[short(partner)] or {}
	-- was der Einkaufszettel sich vom Handeln gemerkt hat (bleibt auch nach /reload)
	local okG, kept = pcall(function() return G.ShopGivenTo and G.ShopGivenTo(partner) end)
	kept = okG and type(kept) == "table" and kept or {}
	local want = {}
	for id, n in pairs(need) do want[id] = n - math.max(g[id] or 0, kept[id] or 0) end
	-- dazu die Rezepte vom Einkaufszettel, die er fuer mich herstellt (der Zettel zieht Gegebenes selbst ab)
	local ok, extra = pcall(function() return G.ShopTradeNeeds and G.ShopTradeNeeds(partner) end)
	for id, n in pairs(ok and type(extra) == "table" and extra or {}) do want[id] = (want[id] or 0) + n end
	local placed = 0
	for id, n in pairs(want) do
		local rest = n - (inWin[id] or 0)
		for _, bag in ipairs(G.BagIds()) do
			for slot = 1, numSlots(bag) do
				if rest <= 0 or #free == 0 then break end
				local iid, cnt, locked = bagInfo(bag, slot)
				if iid == id and not locked and cnt and cnt > 0 then
					local t = table.remove(free, 1)
					if cnt <= rest then
						pickup(bag, slot)
						rest = rest - cnt
					else
						split(bag, slot, rest)
						rest = 0
					end
					ClickTradeButton(t)
					placed = placed + 1
				end
			end
		end
	end
	ClearCursor()
	if placed == 0 then print(G.CHAT_BASE .. L.CS_TRADE_NONE) end
end
-- Knopf am Handelsfenster
local tradeBtn
local function tradeButton()
	if tradeBtn or not TradeFrame then return tradeBtn end
	tradeBtn = G.MakeButton(TradeFrame, 190, 22)
	tradeBtn:SetPoint("TOP", TradeFrame, "BOTTOM", 0, -2)
	tradeBtn:SetScript("OnClick", function() C.FillTrade() end)
	tradeBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		local _, items = C.MatsFor(partner or "")
		GameTooltip:AddLine(L.CS_TRADE_TIP, 1, 1, 1, true)
		for _, id in ipairs(items) do GameTooltip:AddLine(P.Name(id), 1, 0.82, 0) end
		local ok, _, names = pcall(function() if G.ShopTradeNeeds then return G.ShopTradeNeeds(partner or "") end end)
		for _, n in ipairs(ok and type(names) == "table" and names or {}) do GameTooltip:AddLine(n, 1, 0.82, 0) end
		GameTooltip:Show()
	end)
	tradeBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return tradeBtn
end

------------------------------------------------------------
-- Ereignisse
------------------------------------------------------------
local ev = CreateFrame("Frame")
local running = false
function C.Enable(on)
	if on and not running then
		running = true
		for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
			"TRADE_SHOW", "TRADE_CLOSED", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_ACCEPT_UPDATE", "GET_ITEM_INFO_RECEIVED",
			"MAIL_INBOX_UPDATE", "MAIL_SHOW", "MERCHANT_SHOW", "MERCHANT_UPDATE" }) do
			pcall(ev.RegisterEvent, ev, e)
		end
		C_Timer.After(3, function() if C.ScanBags then C.ScanBags() end end)
		C_Timer.After(2, function() if C.LayoutWin then C.LayoutWin() end end)
	elseif not on and running then
		running = false
		ev:UnregisterAllEvents()
		if tradeBtn then tradeBtn:Hide() end
		if C.Win then C.Win:Hide() end
	end
end
local redrawQueued, bagsQueued = false, false
local function redraw()
	if redrawQueued then return end
	redrawQueued = true
	C_Timer.After(0.5, function()
		redrawQueued = false
		if C.LayoutWin then C.LayoutWin() end
		if C.DrawShop then C.DrawShop() end
		if C.page and C.page:IsVisible() and C.draw then C.draw() end
	end)
end
ev:SetScript("OnEvent", function(_, event, a, b)
	if event == "BANKFRAME_OPENED" then
		bankOpen = true
		rememberBank()
	elseif event == "BANKFRAME_CLOSED" then
		-- beim Schliessen nicht mehr lesen: dann ist die Bank oft schon leer. Aenderungen kamen vorher schon
		bankOpen = false
	elseif event == "TRADE_SHOW" then
		-- "Handel abgeschlossen" kommt als Info Meldung: nur waehrend dem Handel zuhoeren, die kommen sonst sehr oft
		pcall(ev.RegisterEvent, ev, "UI_INFO_MESSAGE")
		-- mit Nachnamen (UnitName gibt auf Forever nur den Vornamen, die Hersteller stehen mit vollem Namen)
		partner = G.Call("GetUnitName", "NPC", true)
		if type(partner) ~= "string" or partner == "" then partner = G.Call("UnitName", "NPC") end
		wipe(snapshot)
		local need = partner and C.MatsFor(partner) or {}
		local ok, extra = pcall(function() return partner and G.ShopTradeNeeds and G.ShopTradeNeeds(partner) end)
		local btn = tradeButton()
		if btn then
			btn:SetText(L.CS_TRADE_BTN)
			btn:SetShown(next(need) ~= nil or (ok and type(extra) == "table" and next(extra) ~= nil))
		end
	elseif event == "TRADE_CLOSED" then
		if tradeBtn then tradeBtn:Hide() end
		C_Timer.After(3, function()
			if not (TradeFrame and TradeFrame:IsShown()) then pcall(ev.UnregisterEvent, ev, "UI_INFO_MESSAGE") end
		end)
		C_Timer.After(0.2, function() if C.DrawShop then C.DrawShop() end end)
	elseif event == "TRADE_PLAYER_ITEM_CHANGED" or event == "TRADE_ACCEPT_UPDATE" then
		snapshot = tradeWindow()
		return
	elseif event == "UI_INFO_MESSAGE" then
		-- Handel fertig: was drin lag, gilt als gegeben
		local msg = type(b) == "string" and b or a
		if partner and msg == ERR_TRADE_COMPLETE then
			local k = short(partner)
			given[k] = given[k] or {}
			for id, n in pairs(snapshot) do given[k][id] = (given[k][id] or 0) + n end
			wipe(snapshot)
		end
		return
	end
	if event == "MAIL_INBOX_UPDATE" or event == "MAIL_SHOW" then
		C.ScanMail()
	elseif event == "MERCHANT_SHOW" or event == "MERCHANT_UPDATE" then
		-- Haendler Preise merken
		C.ScanMerchant()
	elseif event == "BAG_UPDATE_DELAYED" then
		-- Taschen merken, gebuendelt (kommt beim Looten oft)
		if not bagsQueued then
			bagsQueued = true
			C_Timer.After(2, function()
				bagsQueued = false
				C.ScanBags()
			end)
		end
	end
	-- Namen nachgeladen (sonst steht "Item 8846"): nur neu zeichnen, wenn Liste oder Seite offen ist
	if event == "GET_ITEM_INFO_RECEIVED" and (G.bulkItem[a] or not ((C.Shop and C.Shop:IsShown()) or (C.page and C.page:IsVisible()))) then return end
	if bankOpen and (event == "BAG_UPDATE_DELAYED" or event == "PLAYERBANKSLOTS_CHANGED") then rememberBank() end
	redraw()
end)

-- zentral nachgeladene Item Namen: Liste und Fenster neu zeichnen
if G.OnItemNames then G.OnItemNames(function() if running then redraw() end end) end

------------------------------------------------------------
-- Fenster auf dem Bildschirm: Icons mit "dabei/soll", verschiebbar, Rechtsklick fixiert
------------------------------------------------------------
local win = CreateFrame("Frame", "KeineZeitCSWin", UIParent, "BackdropTemplate")
win:SetSize(120, 40)
win:SetPoint("CENTER", 0, -260)
win:SetClampedToScreen(true)
win:SetMovable(true)
win:EnableMouse(true)
win:RegisterForDrag("LeftButton")
win:SetFrameStrata("MEDIUM")
win:Hide()
C.Win = win
local function wopts()
	local d = db()
	return d and d.win
end
local function winBack()
	local o = wopts()
	local free = o and not o.locked
	if win.SetBackdrop then
		win:SetBackdrop(free and { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 } or nil)
		if free then
			win:SetBackdropColor(0, 0, 0, 0.45)
			win:SetBackdropBorderColor(0.77, 0.12, 0.23, 0.9)
		end
	end
end
function C.ToggleWinLock()
	local o = wopts()
	if not o then return end
	o.locked = not o.locked
	print(G.CHAT_BASE .. (o.locked and L.CS_WIN_LOCKED or L.CS_WIN_FREE))
	G.Changed()
end
win:SetScript("OnDragStart", function(self)
	local o = wopts()
	if o and not o.locked then
		self.moving = true
		self:StartMoving()
	end
end)
win:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	self.moving = false
	local o = wopts()
	if not o then return end
	local p, _, rp, x, y = self:GetPoint()
	o.pos = { p, rp, x, y }
end)
win:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then C.ToggleWinLock() end end)
local icons = {}
local function makeIcon(i)
	local v = CreateFrame("Frame", nil, win)
	v:EnableMouse(true)
	v.icon = v:CreateTexture(nil, "ARTWORK")
	v.icon:SetAllPoints()
	v.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	v.border = v:CreateTexture(nil, "BACKGROUND")
	v.border:SetPoint("TOPLEFT", -1, 1)
	v.border:SetPoint("BOTTOMRIGHT", 1, -1)
	v.border:SetColorTexture(0, 0, 0, 1)
	v.num = v:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	v.num:SetPoint("TOP", v, "BOTTOM", 0, -1)
	v:SetScript("OnEnter", function(self)
		if not self.id then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetItemByID(self.id)
		local bags, bank, _, mail
		if self.e then bags, bank, _, mail = C.HaveAll(self.e) else bags, bank, _, mail = C.Have(self.id) end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(C.HaveText(bags, bank, mail) .. "   " .. L.CS_WANT:format(self.want or 0), 1, 1, 1)
		C.AddWhere(GameTooltip, self.id)
		GameTooltip:AddLine(L.CS_WIN_TIP, 0.5, 0.8, 1, true)
		GameTooltip:Show()
	end)
	v:SetScript("OnLeave", function() GameTooltip:Hide() end)
	v:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then C.ToggleWinLock() end end)
	v:RegisterForDrag("LeftButton")
	v:SetScript("OnDragStart", function() win:GetScript("OnDragStart")(win) end)
	v:SetScript("OnDragStop", function() win:GetScript("OnDragStop")(win) end)
	icons[i] = v
	return v
end
function C.LayoutWin()
	local d = db()
	local o = d and d.win
	if not o or not o.show or not T.Enabled("cs") then
		win:Hide()
		return
	end
	if o.pos and not win.moving then
		win:ClearAllPoints()
		win:SetPoint(o.pos[1], UIParent, o.pos[2], o.pos[3], o.pos[4])
	end
	local size, per = o.size or 32, math.max(1, math.min(12, o.cols or 8))
	local n = 0
	-- das Fenster zeigt die gewaehlte Spec (ohne Wahl die aktive)
	for _, e in ipairs(C.List()) do
		local bags = C.HaveAll(e)
		-- Bild: die Alternative, von der man am meisten dabei hat, sonst die guenstigste
		local showId, most = C.Cheapest(e), 0
		for _, id in ipairs(C.Ids(e)) do
			local b = C.Have(id)
			if b > most then showId, most = id, b end
		end
		-- nur was fehlt: ab "Gelb unter" (ab da gruen) in den Taschen faellt raus, ein paar weniger stoeren nicht
		local enough = (e.want or 0) <= 0 or bags * 100 / e.want >= (db().yellow or 70)
		if not (o.missing and enough) then
			n = n + 1
			local v = icons[n] or makeIcon(n)
			v:SetSize(size, size)
			v:ClearAllPoints()
			local col, row = (n - 1) % per, math.floor((n - 1) / per)
			v:SetPoint("TOPLEFT", 4 + col * (size + 4), -4 - row * (size + 18))
			v.id, v.want, v.e = showId, e.want, e
			v.icon:SetTexture(P.Icon(showId))
			local r, g, b = C.Color(bags, e.want)
			v.num:SetText(("%d/%d"):format(bags, e.want or 0))
			v.num:SetTextColor(r, g, b)
			v.icon:SetDesaturated(bags == 0)
			v:Show()
		end
	end
	for i = n + 1, #icons do
		icons[i]:Hide()
		icons[i].id = nil
	end
	local cols = math.max(1, math.min(n, per))
	local rows = math.max(1, math.ceil(n / per))
	win:SetSize(8 + cols * (size + 4) - 4, 8 + rows * (size + 18) - 4)
	winBack()
	win:SetShown(n > 0 or not o.locked)
end
function C.ToggleWin()
	local o = wopts()
	if not o or not T.Enabled("cs") then return end
	o.show = not o.show
	G.Changed()
	C.LayoutWin()
end
-- kleines Menue beim Rechtsklick auf den Minimap Knopf: Fenster ein oder aus, welche Spec
local menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
menu:SetSize(210, 10)
menu:SetFrameStrata("DIALOG")
menu:Hide()
if G.Popup then G.Popup(menu) end
local menuBtns = {}
-- Fenster und Spec nur mit dem Haken in den Einstellungen, die Einkaufsliste ist immer im Menue
local function mmOn()
	local o = wopts()
	return T.Enabled("cs") and o and o.mm
end
local function menuEntries()
	local d = db()
	local o = d and d.win
	local out = {}
	out[#out + 1] = { text = C.ShopShown() and L.CS_MENU_SHOP_HIDE or L.CS_MENU_SHOP, fn = function() if C.ToggleShop then C.ToggleShop() end end }
	if not mmOn() then return out end
	out[#out + 1] = { text = (o and o.show) and L.CS_MENU_HIDE or L.CS_MENU_SHOW, fn = function() C.ToggleWin() end }
	for s = 1, 2 do
		local name = P.SpecName and P.SpecName(s)
		local t = P.SpecLabel(s)
		out[#out + 1] = { text = t, on = d and d.spec == s, fn = function()
			d.spec = s
			if not d.win.show then d.win.show = true end
			G.Changed()
		end }
	end
	out[#out + 1] = { text = L.CS_MENU_AUTO, on = d and not d.spec, fn = function()
		d.spec = nil
		G.Changed()
	end }
	return out
end
function C.ShowMenu()
	if menu:IsShown() then
		menu:Hide()
		return
	end
	local list = menuEntries()
	for i, e in ipairs(list) do
		local b = menuBtns[i]
		if not b then
			b = G.MakeToggle(menu, 200, 20)
			b:SetPoint("TOPLEFT", 5, -5 - (i - 1) * 22)
			menuBtns[i] = b
		end
		b:SetText(e.text)
		b:SetActive(e.on and true or false)
		b:SetScript("OnClick", function()
			e.fn()
			menu:Hide()
		end)
		b:Show()
	end
	for i = #list + 1, #menuBtns do menuBtns[i]:Hide() end
	menu:SetHeight(10 + #list * 22)
	local x, y = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	menu:ClearAllPoints()
	menu:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x / s, y / s)
	menu.closedAt = nil
	menu:Show()
end

function C.ResetWin()
	local o = wopts()
	if not o then return end
	o.pos, o.locked = nil, false
	win:ClearAllPoints()
	win:SetPoint("CENTER", 0, -260)
	G.Changed()
end
G.OnChange(function() C.LayoutWin() end, { prof = true, bank = true })
if G.AddMinimapRight then
	-- Einkaufsliste immer, Fenster und Spec nur mit dem Haken in den Einstellungen
	G.AddMinimapRight(function() return mmOn() and L.CS_MM_RIGHT or L.CS_MM_RIGHT_SHOP end, function() if C.ToggleShop then C.ShowMenu() end end)
end

------------------------------------------------------------
-- Einkaufsliste: eigenes Fenster, frei verschiebbar, pro Item ein Handeln Knopf
------------------------------------------------------------
-- Mats fuer genau ein Item ins offene Handelsfenster legen
function C.FillTradeFor(id)
	if not (TradeFrame and TradeFrame:IsShown()) then
		print(G.CHAT_BASE .. L.CS_TRADE_OPEN)
		return
	end
	local plan = C.Plan()
	local it
	for _, x in ipairs(plan.items) do
		if x.id == id then it = x end
	end
	if not (it and it.crafts) then return end
	local inWin, free = tradeWindow()
	local placed = 0
	for _, m in ipairs(it.rec.mats) do
		local rest = m.count * it.crafts - (inWin[m.id] or 0)
		for _, bag in ipairs(G.BagIds()) do
			for slot = 1, numSlots(bag) do
				if rest <= 0 or #free == 0 then break end
				local iid, cnt, locked = bagInfo(bag, slot)
				if iid == m.id and not locked and cnt and cnt > 0 then
					local t = table.remove(free, 1)
					if cnt <= rest then
						pickup(bag, slot)
						rest = rest - cnt
					else
						split(bag, slot, rest)
						rest = 0
					end
					ClickTradeButton(t)
					placed = placed + 1
				end
			end
		end
		if rest > 0 and #free == 0 then print(G.CHAT_BASE .. L.CS_TRADE_FULL) end
	end
	ClearCursor()
	if placed == 0 then print(G.CHAT_BASE .. L.CS_TRADE_NONE) end
end

local shop = CreateFrame("Frame", "KeineZeitCSShop", UIParent, "BackdropTemplate")
shop:SetSize(340, 440)
shop:SetPoint("CENTER", 300, 0)
shop:SetClampedToScreen(true)
shop:SetMovable(true)
shop:SetResizable(true)
if shop.SetResizeBounds then shop:SetResizeBounds(260, 200, 700, 900) end
shop:EnableMouse(true)
shop:SetFrameStrata("DIALOG")
shop:Hide()
if shop.SetBackdrop then
	shop:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	shop:SetBackdropColor(0.04, 0.04, 0.05, 0.95)
	shop:SetBackdropBorderColor(0.77, 0.12, 0.23, 0.9)
end
tinsert(UISpecialFrames, "KeineZeitCSShop")
C.Shop = shop
shop:SetToplevel(true)
shop:RegisterForDrag("LeftButton")
local shopTitle = {}
shop:SetScript("OnDragStart", function(self)
	-- nur am oberen Rand verschieben
	local _, y = GetCursorPosition()
	local s = self:GetEffectiveScale()
	if self:GetTop() and (self:GetTop() - y / s) <= 28 then self:StartMoving() end
end)
local function shopSave()
	shop:StopMovingOrSizing()
	local d = db()
	if d then
		local p, _, rp, x, y = shop:GetPoint()
		d.shopPos = { p, rp, x, y, shop:GetWidth(), shop:GetHeight() }
	end
end
shop:SetScript("OnDragStop", shopSave)
shopTitle.text = shop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
shopTitle.text:SetPoint("TOPLEFT", 10, -8)
local shopClose = G.MakeButton(shop, 22, 20)
shopClose:SetPoint("TOPRIGHT", -4, -3)
shopClose:SetText("x")
shopClose:SetScript("OnClick", function() shop:Hide() end)
local shopAuct = G.MakeButton(shop, 120, 20)
shopAuct:SetPoint("RIGHT", shopClose, "LEFT", -4, 0)
shopAuct:SetScript("OnClick", function() C.ToAuctionator() end)

-- unten rechts ziehen: Groesse aendern
local grip = CreateFrame("Button", nil, shop)
grip:SetSize(14, 14)
grip:SetPoint("BOTTOMRIGHT", -2, 2)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetScript("OnMouseDown", function() shop:StartSizing("BOTTOMRIGHT") end)
grip:SetScript("OnMouseUp", shopSave)
local shopArea = CreateFrame("Frame", nil, shop)
shopArea:SetPoint("TOPLEFT", 2, -28)
shopArea:SetPoint("BOTTOMRIGHT", -2, 18)
local shopList = G.MakeList(shopArea, 34, true)

function C.DrawShop()
	-- mit den Berufen: deren Zettel nachfuehren
	local z = zettel()
	if z and z:IsShown() and G.DrawShop then pcall(G.DrawShop) end
	if not shop:IsShown() then return end
	shopTitle.text:SetText(L.CS_SHOP_TITLE)
	shopAuct:SetText(L.CS_AUCT)
	local plan = C.Plan()
	local trading = TradeFrame and TradeFrame:IsShown()
	local rows = {}
	for _, it in ipairs(plan.items) do
		rows[#rows + 1] = { kind = "item", it = it }
		for _, w in ipairs(C.WhereRows(it.id)) do rows[#rows + 1] = { kind = "where", text = w, indent = 27 } end
		if it.crafts then
			for _, m in ipairs(it.rec.mats) do
				local bags, bank, other, mail = C.Have(m.id)
				rows[#rows + 1] = { kind = "mat", id = m.id, n = m.count * it.crafts, bags = bags, bank = bank, mail = mail }
				for _, w in ipairs(C.WhereRows(m.id)) do rows[#rows + 1] = { kind = "where", text = w, indent = 47 } end
			end
		end
	end
	shopList:Set(#rows, function(r, i)
		local d = rows[i]
		if d.kind == "where" then
			r.hasIcon = false
			r.two = false
			r.indent = d.indent
			r.h = 16
			r.text:SetText(d.text)
			r.text:SetTextColor(0.55, 0.75, 1)
		elseif d.kind == "item" then
			local it = d.it
			r.icon:SetTexture(P.Icon(it.id))
			r.text:SetText(P.Name(it.id))
			r.text:SetTextColor(1, 0.82, 0)
			r.sub:SetText((it.crafts and L.CS_MISS_CRAFT:format(it.miss, it.crafts) or L.CS_MISS_BUY:format(it.miss)) ..
				C.ExtraText(it))
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:SetItemByID(it.id)
				C.AddWhere(GameTooltip, it.id)
				GameTooltip:Show()
			end)
			if it.crafts then
				-- Handeln: legt die Mats fuer dieses Item ins Handelsfenster
				r.xb = r.xb or {}
				local b = r.xb.trade
				if not b then
					b = G.MakeButton(r, 70, 20)
					b:SetPoint("RIGHT", -4, 0)
					r.xb.trade = b
				end
				b:SetText(L.CS_TRADE)
				b:SetAlpha(trading and 1 or 0.45)
				b:SetScript("OnClick", function() C.FillTradeFor(it.id) end)
				b:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_TOP")
					GameTooltip:AddLine(trading and L.CS_TRADE_ITEM or L.CS_TRADE_OPEN, 1, 1, 1, true)
					GameTooltip:Show()
				end)
				b:SetScript("OnLeave", function() GameTooltip:Hide() end)
				b:Show()
				r.rightPad = 78
			end
		else
			r.indent = 20
			r.two = false
			r.icon:SetTexture(P.Icon(d.id))
			-- eigene Bank und Post grau dahinter (muessen noch in die Taschen), Twinks in den Zeilen darunter
			r.text:SetText(P.Name(d.id) .. (C.FromVendor(d.id) and ("  |cffd0b070" .. L.CS_VENDOR .. "|r") or "") ..
				C.OwnText(d.bank, d.mail))
			r.text:SetTextColor(0.85, 0.85, 0.85)
			r.right:SetText(("x%d"):format(d.n))
			if d.bags >= d.n then r.right:SetTextColor(0.3, 1, 0.3) else r.right:SetTextColor(1, 0.3, 0.3) end
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:SetItemByID(d.id)
				GameTooltip:AddLine(L.CS_IN_BAGS:format(d.bags), 1, 1, 1)
				C.AddWhere(GameTooltip, d.id)
				GameTooltip:Show()
			end)
		end
	end, L.CS_ALL_THERE)
end
function C.ToggleShop()
	if zettel() then
		shop:Hide()
		G.ToggleShop()
		return
	end
	if shop:IsShown() then
		shop:Hide()
	else
		local d = db()
		local p = d and d.shopPos
		if p then
			shop:ClearAllPoints()
			shop:SetPoint(p[1], UIParent, p[2], p[3], p[4])
			if p[5] then shop:SetSize(p[5], p[6]) end
		end
		shop:Show()
		C.DrawShop()
	end
	G.Changed()
end
shop:SetScript("OnSizeChanged", function() C.DrawShop() end)
shop:SetScript("OnHide", function() G.Changed() end)

------------------------------------------------------------
-- Seite: links die Liste oder die Herstellen Ansicht, rechts Einstellungen, Auswahl oder Hersteller
------------------------------------------------------------
local SIDE_W = 210 -- etwas schmaler als beim Planer, damit oben alle Knoepfe Platz haben
local page = CreateFrame("Frame")
C.page = page
local state = { craft = false, foldProf = {}, openWho = {}, openItem = {}, foldMats = false, foldItems = false }
C.state = state

local top = CreateFrame("Frame", nil, page)
top:SetPoint("TOPLEFT")
top:SetPoint("TOPRIGHT", -SIDE_W - 4, 0)
top:SetHeight(48)
-- Platz unter Hinzufuegen fuer das Reinzieh Feld
local addBtn = G.MakeButton(top, 100, 22)
addBtn:SetPoint("TOPLEFT", 0, 0)
local craftBtn = G.MakeToggle(top, 100, 22)
craftBtn:SetPoint("LEFT", addBtn, "RIGHT", 4, 0)
craftBtn:SetScript("OnClick", function()
	state.craft = not state.craft
	state.sel = nil
	G.Refresh()
end)
local shopBtn = G.MakeToggle(top, 100, 22)
shopBtn:SetPoint("LEFT", craftBtn, "RIGHT", 4, 0)
shopBtn:SetScript("OnClick", function() if C.ToggleShop then C.ToggleShop() end end)
-- Spec umschalten: jede Spec hat ihre eigene Liste
local specBtn = G.MakeToggle(top, 100, 20)
G.FitText(specBtn)
specBtn:SetPoint("TOPLEFT", craftBtn, "BOTTOMLEFT", 0, -3)
specBtn:SetScript("OnClick", function()
	db().spec = (C.EditSpec() == 1) and 2 or 1
	G.Changed()
end)
specBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	if self.full then GameTooltip:AddLine(self.full, 1, 0.82, 0) end
	GameTooltip:AddLine(L.CS_SPEC_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
specBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
-- Einkaufsliste mit den Consumables von beiden Specs
local bothBtn = G.MakeToggle(top, 100, 20)
G.FitText(bothBtn)
bothBtn:SetPoint("TOPLEFT", shopBtn, "BOTTOMLEFT", 0, -3)
bothBtn:SetScript("OnClick", function()
	db().both = not db().both or nil
	G.Changed()
end)
G.Tip(bothBtn, function() return L.CS_BOTH_TIP end)
function C.Both() local d = db() return d ~= nil and d.both == true end
-- An Auctionator gibt es nur beim Herstellen: dann in der zweiten Zeile, wo sonst das Reinzieh Feld ist
local auctBtn = G.MakeButton(top, 110, 20)
auctBtn:SetPoint("TOPLEFT", addBtn, "BOTTOMLEFT", 0, -3)
auctBtn:SetScript("OnClick", function() C.ToAuctionator() end)
-- eigenes Item reinziehen
local drop = CreateFrame("Button", nil, top)
drop:SetSize(100, 20)
drop:SetPoint("TOPLEFT", addBtn, "BOTTOMLEFT", 0, -3)
drop.bg = drop:CreateTexture(nil, "BACKGROUND")
drop.bg:SetAllPoints()
drop.bg:SetColorTexture(0.35, 0.35, 0.35, 0.55)
drop.plus = drop:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
drop.plus:SetPoint("CENTER")
local dropLabel = top:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
dropLabel:SetPoint("RIGHT", drop, "LEFT", -6, 0)
local function takeCursor()
	local kind, itemID = GetCursorInfo()
	if kind == "item" and type(itemID) == "number" then
		ClearCursor()
		-- Auswahl fuer eine Alternative offen: als Alternative dazu
		if state.altFor and C.PickerOpen and C.PickerOpen() then C.AddAlt(state.altFor, itemID) else C.Add(itemID, 1) end
		return true
	end
end
drop:SetScript("OnReceiveDrag", takeCursor)
drop:SetScript("OnClick", takeCursor)
drop:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:AddLine(L.CS_DROP_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
drop:SetScript("OnLeave", function() GameTooltip:Hide() end)

local main = G.Panel(page)
main:SetPoint("TOPLEFT", 0, -50)
main:SetPoint("BOTTOMRIGHT", -SIDE_W - 4, 0)
local list = G.MakeList(main, 34, true)
local side = G.Panel(page)
side:SetPoint("TOPLEFT", main, "TOPRIGHT", 4, 50)
side:SetPoint("BOTTOMRIGHT")

------------------------------------------------------------
-- rechts: Einstellungen (Farbgrenzen)
------------------------------------------------------------
local sideHead = side:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sideHead:SetPoint("TOPLEFT", 12, -12)
local setWidgets = { sideHead }
local function stepper(y, key, labelKey)
	local lab = side:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	lab:SetPoint("TOPLEFT", 14, y)
	local minus, plus = G.MakeButton(side, 24, 20), G.MakeButton(side, 24, 20)
	minus:SetPoint("TOPLEFT", 12, y - 16)
	plus:SetPoint("LEFT", minus, "RIGHT", 46, 0)
	local txt = side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	txt:SetPoint("LEFT", minus, "RIGHT", 6, 0)
	txt:SetWidth(34)
	minus:SetText("-")
	plus:SetText("+")
	for _, w in ipairs({ lab, minus, plus, txt }) do setWidgets[#setWidgets + 1] = w end
	-- fuer die Einfuehrung
	C.stepBtns = C.stepBtns or {}
	C.stepBtns[key] = { minus = minus, plus = plus, txt = txt }
	local function step(dv)
		local d = db()
		d[key] = math.max(5, math.min(100, (d[key] or 0) + dv))
		if d.red > d.yellow then
			if key == "red" then d.yellow = d.red else d.red = d.yellow end
		end
		G.Changed()
	end
	minus:SetScript("OnClick", function() step(-5) end)
	plus:SetScript("OnClick", function() step(5) end)
	return function()
		lab:SetText(L[labelKey])
		txt:SetText((db()[key] or 0) .. "%")
	end
end
local drawRed = stepper(-40, "red", "CS_RED")
local drawYellow = stepper(-84, "yellow", "CS_YELLOW")
local cWin = U.check(side, function(on)
	db().win.show = on
	G.Changed()
end)
cWin:SetPoint("TOPLEFT", 10, -132)
local cMiss = U.check(side, function(on)
	db().win.missing = on
	G.Changed()
end)
cMiss:SetPoint("TOPLEFT", 30, -156)
cMiss.text:SetWidth(SIDE_W - 70)
-- Icons pro Zeile im Fenster
local colsLab = side:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
colsLab:SetPoint("TOPLEFT", 14, -182)
local colsMinus, colsPlus = G.MakeButton(side, 24, 20), G.MakeButton(side, 24, 20)
colsMinus:SetPoint("TOPLEFT", 12, -198)
colsPlus:SetPoint("LEFT", colsMinus, "RIGHT", 46, 0)
local colsTxt = side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
colsTxt:SetPoint("LEFT", colsMinus, "RIGHT", 6, 0)
colsTxt:SetWidth(34)
colsMinus:SetText("-")
colsPlus:SetText("+")
local function colStep(dv)
	local o = db().win
	o.cols = math.max(1, math.min(12, (o.cols or 8) + dv))
	G.Changed()
end
colsMinus:SetScript("OnClick", function() colStep(-1) end)
colsPlus:SetScript("OnClick", function() colStep(1) end)
for _, w in ipairs({ colsLab, colsMinus, colsPlus, colsTxt }) do setWidgets[#setWidgets + 1] = w end
local function drawCols()
	colsLab:SetText(L.CP_COLS)
	colsTxt:SetText(tostring(db().win.cols or 8))
end
local winLock = G.MakeButton(side, SIDE_W - 24, 22)
winLock:SetPoint("TOPLEFT", 12, -230)
winLock:SetScript("OnClick", function() C.ToggleWinLock() end)
local winReset = G.MakeButton(side, SIDE_W - 24, 22)
winReset:SetPoint("TOPLEFT", 12, -256)
winReset:SetScript("OnClick", function() C.ResetWin() end)
local cMM = U.check(side, function(on)
	db().win.mm = on
	G.Changed()
end)
cMM:SetPoint("TOPLEFT", 10, -284)
cMM.text:SetWidth(SIDE_W - 50)
for _, w in ipairs({ cWin, cWin.text, cMiss, cMiss.text, winLock, winReset, cMM, cMM.text }) do setWidgets[#setWidgets + 1] = w end
local sideTip = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
sideTip:SetPoint("TOPLEFT", 14, -318)
sideTip:SetPoint("RIGHT", -12, 0)
sideTip:SetJustifyH("LEFT")
local clearBtn = G.MakeButton(side, SIDE_W - 24, 22)
clearBtn:SetPoint("BOTTOMLEFT", 12, 12)
clearBtn:SetScript("OnClick", function()
	if IsShiftKeyDown() then
		wipe(C.List())
		G.Changed()
	else
		print(G.CHAT_BASE .. L.CS_CLEAR_SHIFT)
	end
end)
setWidgets[#setWidgets + 1] = sideTip
setWidgets[#setWidgets + 1] = clearBtn

-- Teilen, Import und Von anderem Char holen (Teilen.lua): Eintraege beider Listen mit Menge und Ersatz Items
local function csEntries(d)
	local out = {}
	for sp = 1, 2 do
		for _, e in ipairs(d and d.lists and d.lists[sp] or {}) do
			if type(e) == "table" and type(e.id) == "number" then
				out[#out + 1] = { s = sp, id = e.id, w = e.want, a = e.alts and T.Share.Copy(e.alts) or nil }
			end
		end
	end
	return out
end
local function csMine(e)
	for _, x in ipairs(C.List(e.s)) do
		if x.id == e.id then return x end
	end
end
local CS_SHARE = {
	tag = "Consumables",
	name = function() return L.CS_NAME end,
	entries = function() return csEntries(db()) end,
	fromChar = function(m) return csEntries(m and m.cs) end,
	rowOf = function(e)
		if type(e) ~= "table" or not T.Share.IsItem(e.id) or (e.s ~= 1 and e.s ~= 2) then return nil end
		if e.w ~= nil and not T.Share.Int(e.w, 0, 9999) then return nil end
		local alts, known = #T.Share.Alts(e.a), T.Share.Real(e.id)
		local extra = alts > 0 and (" |cff808080(+" .. alts .. ")|r") or ""
		return { key = e.s .. ":" .. e.id, icon = T.Share.ItemIcon(e.id), text = T.Share.ItemName(e.id) .. extra,
			right = known and "x" .. (e.w or 1) or L.EK_UNKNOWN, off = not known, group = L.SH_SPEC:format(e.s), item = known and e.id or nil }
	end,
	diff = function(e)
		local x = csMine(e)
		if not x then return nil end
		if x.want == tonumber(e.w) then return "same" end
		return "x" .. tostring(x.want)
	end,
	apply = function(list, over)
		local n = 0
		for _, e in ipairs(list) do
			local x = csMine(e)
			if x then
				if over and tonumber(e.w) then x.want = tonumber(e.w) end
				n = n + 1
			elseif C.Add(e.id, tonumber(e.w) or 1, e.s) then
				n = n + 1
			end
			for _, a in ipairs(T.Share.Alts(e.a)) do C.AddAlt(e.id, a, e.s) end
		end
		return n
	end,
}
if T.Share then setWidgets[#setWidgets + 1] = T.Share.Button(side, CS_SHARE) end

------------------------------------------------------------
-- rechts: Auswahl zum Hinzufuegen (liegt ueber den Einstellungen)
------------------------------------------------------------
local openPicker
local picker = CreateFrame("Frame", nil, page, "BackdropTemplate")
picker:Hide()
G.Popup(picker)
C.PickerOpen = function() return picker:IsShown() end
picker.title = picker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
picker.title:SetPoint("TOPLEFT", 10, -12)
local pickBack = G.MakeButton(picker, 70, 20)
pickBack:SetPoint("TOPRIGHT", -8, -8)
pickBack:SetScript("OnClick", function() picker:Hide() end)
local searchBg, search = G.EditBox(picker, SIDE_W - 20, true)
searchBg:SetPoint("TOPLEFT", 10, -36)
local pickArea = CreateFrame("Frame", nil, picker)
pickArea:SetPoint("TOPLEFT", 4, -64)
pickArea:SetPoint("BOTTOMRIGHT", -4, 4)
local pickList = G.MakeList(pickArea, 24)
local TYPE_ORDER = { flask = 1, elixir = 2, potion = 3, food = 4, scroll = 5, other = 6, imbue = 7, weaponimbue = 8,
	explosive = 9, conjured = 10, bandage = 11, device = 12, herb = 13 }
local function candidates()
	local out = {}
	local _, class = UnitClass("player")
	for _, id in ipairs(REAGENTS[class] or {}) do out[#out + 1] = { id = id, reagent = true } end
	local lvl = UnitLevel("player") or 60
	for id, it in pairs(D.items or {}) do
		if (it.lvl or 0) <= lvl and not (it.t == "weaponimbue" and class ~= "ROGUE") then out[#out + 1] = { id = id, t = it.t } end
	end
	table.sort(out, function(a, b)
		if a.reagent ~= b.reagent then return a.reagent == true end
		local ta, tb = TYPE_ORDER[a.t] or 99, TYPE_ORDER[b.t] or 99
		if ta ~= tb then return ta < tb end
		local la, lb = D.items[a.id] and D.items[a.id].lvl or 0, D.items[b.id] and D.items[b.id].lvl or 0
		if la ~= lb then return la > lb end
		return a.id < b.id
	end)
	return out
end
local function drawPicker()
	-- Alternative zu einem Eintrag: gleichwertige laut WowSims zuerst und markiert
	local altFor = state.altFor
	local mainIt = altFor and D.items[altFor]
	picker.title:SetText(altFor and L.CS_ALT_HEAD:format(P.Name(altFor)) or L.CS_ADD)
	pickBack:SetText(L.CP_BACK)
	local f = (search:GetText() or ""):lower()
	local rows = {}
	for _, c in ipairs(candidates()) do
		local name = P.Name(c.id)
		if f == "" or name:lower():find(f, 1, true) then
			c.name = name
			local it = D.items[c.id]
			c.same = mainIt and mainIt.q and it and it.q == mainIt.q and c.id ~= altFor or nil
			-- Alternative: nur gleiche Art (Essen zu Essen)
			if not (mainIt and (not it or it.t ~= mainIt.t or c.id == altFor)) then rows[#rows + 1] = c end
		end
	end
	if altFor then
		local first, rest = {}, {}
		for _, c in ipairs(rows) do
			if c.same then first[#first + 1] = c else rest[#rest + 1] = c end
		end
		for _, c in ipairs(rest) do first[#first + 1] = c end
		rows = first
	end
	pickList:Set(#rows, function(r, i)
		local d = rows[i]
		local inList = C.InList(d.id) ~= nil
		r.icon:SetTexture(P.Icon(d.id))
		r.icon:SetDesaturated(inList)
		r.text:SetText(d.name)
		local q = U.QUALITY[P.Quality(d.id)] or U.QUALITY[1]
		if inList then r.text:SetTextColor(0.45, 0.45, 0.45) else r.text:SetTextColor(q[1], q[2], q[3]) end
		r.right:SetText(inList and L.CS_IN_LIST or (d.same and L.CS_SAME) or (d.reagent and L.CS_REAGENT or ""))
		if d.same and not inList then r.right:SetTextColor(0.3, 1, 0.3) else r.right:SetTextColor(0.6, 0.6, 0.6) end
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:SetItemByID(d.id)
			GameTooltip:Show()
		end)
		r:SetScript("OnClick", function()
			if inList then return end
			if altFor then C.AddAlt(altFor, d.id) else C.Add(d.id, 1) end
		end)
	end, L.CP_NONE)
end
search:SetScript("OnTextChanged", function(self)
	self.clear:SetShown((self:GetText() or "") ~= "")
	if picker:IsShown() then drawPicker() end
end)
openPicker = function(altFor)
	-- aus der Herstellen Ansicht zurueck zur Liste, dann die Auswahl rechts
	state.altFor = altFor
	if state.craft then
		state.craft = false
		G.Refresh()
	end
	picker.closedAt = nil
	picker:ClearAllPoints()
	picker:SetAllPoints(side)
	picker:SetFrameLevel((side:GetFrameLevel() or 1) + 20)
	search:SetText("")
	picker:Show()
	drawPicker()
end
addBtn:SetScript("OnClick", function() openPicker(nil) end)
C.OpenPicker = function(altFor) openPicker(altFor) end
C.PickerTitle = function() return picker.title:GetText() end

------------------------------------------------------------
-- rechts in der Herstellen Ansicht: wer kann das gewaehlte Item herstellen
------------------------------------------------------------
local whoHead = side:CreateFontString(nil, "OVERLAY", "GameFontNormal")
whoHead:SetPoint("TOPLEFT", 12, -12)
whoHead:SetPoint("RIGHT", -12, 0)
whoHead:SetJustifyH("LEFT")
whoHead:SetWordWrap(false)
local whoArea = CreateFrame("Frame", nil, side)
whoArea:SetPoint("TOPLEFT", 4, -34)
whoArea:SetPoint("BOTTOMRIGHT", -4, 60)
local whoList = G.MakeList(whoArea, 24)
local whoTip = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
whoTip:SetPoint("BOTTOMLEFT", 14, 12)
whoTip:SetPoint("RIGHT", -12, 0)
whoTip:SetJustifyH("LEFT")
local craftWidgets = { whoHead, whoArea, whoTip }

-- rechts: pro Beruf die Hersteller mit "kann 5/7". Klick auf einen Namen klappt auf, was er davon kann
local function drawWho(plan)
	local me = short(G.Me and G.Me() or "")
	local lines, order = {}, {}
	for _, it in ipairs(plan.items) do
		if it.crafts and it.rec then
			local key = it.rec.line or 0
			local g = lines[key]
			if not g then
				g = { line = key, items = {}, who = {} }
				lines[key] = g
				order[#order + 1] = g
			end
			g.items[#g.items + 1] = it
			for _, n in ipairs(it.rec.who or {}) do
				g.who[n] = g.who[n] or {}
				table.insert(g.who[n], it)
			end
		end
	end
	local rows = {}
	for _, g in ipairs(order) do
		local total = #g.items
		local pname = (G.ProfName and g.line ~= 0) and G.ProfName(g.line) or L.CS_PROF_OTHER
		local open = not state.foldProf[g.line]
		rows[#rows + 1] = { kind = "prof", g = g, text = (open and "- " or "+ ") .. pname .. " (" .. total .. ")" }
		if open then
			local names = {}
			for n in pairs(g.who) do names[#names + 1] = n end
			table.sort(names, function(a, b)
				local ca, cb = #g.who[a], #g.who[b]
				if ca ~= cb then return ca > cb end
				local oa, ob = G.IsOnline and G.IsOnline(a) or false, G.IsOnline and G.IsOnline(b) or false
				if oa ~= ob then return oa end
				local ma, mb = short(a) == me, short(b) == me
				if ma ~= mb then return ma end
				return a < b
			end)
			for _, n in ipairs(names) do
				local key = g.line .. ":" .. n
				local o2 = state.openWho[key]
				rows[#rows + 1] = { kind = "who", name = n, key = key, open = o2, n = #g.who[n], total = total }
				if o2 then
					for _, it in ipairs(g.who[n]) do rows[#rows + 1] = { kind = "can", name = n, it = it } end
				end
			end
		end
	end
	whoHead:SetText(L.CS_WHO_ALL)
	whoTip:SetText(L.CS_WHO_HELP)
	whoList:Set(#rows, function(r, i)
		local d = rows[i]
		if d.kind == "prof" then
			r.hasIcon = false
			r.text:SetText(d.text)
			r.text:SetTextColor(1, 0.82, 0)
			r:SetScript("OnClick", function()
				state.foldProf[d.g.line] = not state.foldProf[d.g.line] or nil
				G.Refresh()
			end)
		elseif d.kind == "who" then
			r.hasIcon = false
			r.indent = 8
			local online = G.IsOnline and G.IsOnline(d.name)
			r.text:SetText((d.open and "- " or "+ ") .. short(d.name))
			r.text:SetTextColor(online and 0.3 or 0.75, online and 1 or 0.75, online and 0.3 or 0.75)
			r.right:SetText(("%d/%d"):format(d.n, d.total))
			r.right:SetTextColor(d.n == d.total and 0.3 or 1, d.n == d.total and 1 or 0.82, d.n == d.total and 0.3 or 0)
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:AddLine(short(d.name) .. (online and ("  |cff40ff40" .. L.CS_ONLINE .. "|r") or ""), 1, 1, 1)
				GameTooltip:AddLine(L.CS_WHO_OPEN, 0.5, 0.8, 1, true)
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", function()
				state.openWho[d.key] = not state.openWho[d.key] or nil
				G.Refresh()
			end)
		else
			local it = d.it
			r.indent = 22
			r.icon:SetTexture(P.Icon(it.id))
			r.text:SetText(P.Name(it.id))
			r.text:SetTextColor(0.85, 0.85, 0.85)
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:SetItemByID(it.id)
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L.CS_WHISPER_ITEM:format(short(d.name)), 0.5, 0.8, 1, true)
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", function()
				if G.Whisper then
					local link = select(2, G.Call("GetItemInfo", it.id))
					pcall(G.Whisper, d.name, link, P.Name(it.id), it.miss)
				end
			end)
		end
	end, L.CS_WHO_EMPTY)
end

------------------------------------------------------------
-- links: Liste oder Herstellen Ansicht
------------------------------------------------------------
local function rowButtons(r)
	r.xb = r.xb or {}
	if not r.xb.del then
		local del = G.MakeButton(r, 20, 18)
		del:SetText("x")
		del:SetPoint("RIGHT", -4, 0)
		r.xb.del = del
		-- +: Alternative dazu
		local plus = G.MakeButton(r, 20, 18)
		plus:SetText("+")
		plus:SetPoint("RIGHT", del, "LEFT", -3, 0)
		r.xb.plus = plus
		-- Menge direkt eintippen
		local bg, box = G.EditBox(r, 44, false)
		bg:SetPoint("RIGHT", plus, "LEFT", -6, 0)
		box:SetNumeric(true)
		box:SetMaxLetters(4)
		box:SetJustifyH("CENTER")
		box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
		box:SetScript("OnEscapePressed", function(self)
			self.cancel = true
			self:ClearFocus()
		end)
		box:SetScript("OnEditFocusLost", function(self)
			local n = tonumber(self:GetText())
			if not self.cancel and n and self.id then
				C.SetWant(self.id, n, true)
				if self.update then self.update() end
			elseif self.want then
				self:SetText(tostring(self.want))
			end
			self.cancel = nil
		end)
		-- Tab: gleich ins naechste Feld
		box:SetScript("OnTabPressed", function(self)
			local nxt = C.boxes and C.boxes[(self.idx or 0) + (IsShiftKeyDown() and -1 or 1)]
			if nxt and nxt:IsVisible() then nxt:SetFocus() else self:ClearFocus() end
		end)
		r.xb.want = bg
		r.xb.wantBox = box
	end
	return r.xb
end
-- kleines x fuer Zeilen von Alternativen
local function altDel(r)
	r.xb = r.xb or {}
	if not r.xb.altDel then
		local b = G.MakeButton(r, 20, 18)
		b:SetText("x")
		b:SetPoint("RIGHT", -4, 0)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r.xb.altDel = b
	end
	return r.xb.altDel
end
local function drawList()
	local cur = C.List()
	-- unter jedem Eintrag: die Alternativen (mit eigenem Bestand) und wo noch was liegt (Twinks)
	local rows = {}
	for i, e in ipairs(cur) do
		rows[#rows + 1] = { e = e, i = i }
		if e.alts and #e.alts > 0 then
			local cheap = C.Cheapest(e)
			for _, id in ipairs(C.Ids(e)) do
				rows[#rows + 1] = { alt = id, e = e, cheap = id == cheap }
				for _, t in ipairs(C.WhereRows(id)) do rows[#rows + 1] = { where = t, indent = 43 } end
			end
		else
			-- faengt genau dort an, wo "Taschen" steht
			for _, t in ipairs(C.WhereRows(e.id)) do rows[#rows + 1] = { where = t, indent = 27 } end
		end
	end
	list:Set(#rows, function(r, ri)
		local row = rows[ri]
		if row.where then
			r.hasIcon = false
			r.two = false
			r.indent = row.indent
			r.h = 16
			r.text:SetText(row.where)
			r.text:SetTextColor(0.55, 0.75, 1)
			return
		end
		if row.alt then
			-- eine Alternative: kleiner, eingerueckt, mit eigenem Bestand
			local id, e = row.alt, row.e
			local b, k, _, m = C.Have(id)
			-- Bestand darunter, wie bei den anderen Eintraegen
			r.two = true
			r.indent = 24
			r.h = 30
			r.icon:SetTexture(P.Icon(id))
			r.text:SetText(P.Name(id))
			r.sub:SetText(C.HaveText(b, k, m))
			local q = U.QUALITY[P.Quality(id)] or U.QUALITY[1]
			r.text:SetTextColor(q[1], q[2], q[3])
			if row.cheap then
				r.right:SetText(L.CS_CHEAPEST)
				r.right:SetTextColor(0.3, 1, 0.3)
			end
			local x = altDel(r)
			x:SetScript("OnClick", function()
				if id == e.id then
					-- die erste raus: die naechste Alternative wird zum Eintrag
					local nxt = table.remove(e.alts, 1)
					e.id = nxt
					if #e.alts == 0 then e.alts = nil end
					G.Changed()
				else
					C.RemoveAlt(e.id, id)
				end
			end)
			x:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(L.CS_ALT_REMOVE, 1, 1, 1)
				GameTooltip:Show()
			end)
			x:Show()
			r.rightPad = 26
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetItemByID(id)
				local c, how = C.UnitCost(id)
				if c then GameTooltip:AddLine(L.CS_UNIT_COST:format(C.Money(math.floor(c + 0.5)), how == "craft" and L.CS_HOW_CRAFT or L.CS_HOW_BUY), 1, 1, 1) end
				C.AddWhere(GameTooltip, id)
				GameTooltip:Show()
			end)
			return
		end
		local e, i = row.e, row.i
		local group = e.alts and #e.alts > 0
		local showId = group and C.Cheapest(e) or e.id
		local bags, bank, other, mail = C.HaveAll(e)
		r.icon:SetTexture(P.Icon(showId))
		r.text:SetText(P.Name(showId) .. (group and ("  |cff999999" .. L.CS_ALTS:format(#e.alts + 1) .. "|r") or ""))
		local q = U.QUALITY[P.Quality(showId)] or U.QUALITY[1]
		r.text:SetTextColor(q[1], q[2], q[3])
		r.sub:SetText(C.HaveText(bags, bank, mail))
		-- Farbe und Zahl: Taschen und Bank von diesem Char
		local cr, cg, cb = C.Color(bags + bank, e.want)
		r.right:SetText(("%d/%d"):format(bags + bank, e.want))
		r.right:SetTextColor(cr, cg, cb)
		local xb = rowButtons(r)
		local box = xb.wantBox
		box.id, box.want, box.idx = e.id, e.want, i
		C.boxes = C.boxes or {}
		C.boxes[i] = box
		-- nach dem Tippen nur diese Zeile auffrischen
		box.update = function()
			local b2, k2 = C.HaveAll(e)
			box.want = e.want
			local cr2, cg2, cb2 = C.Color(b2 + k2, e.want)
			r.right:SetText(("%d/%d"):format(b2 + k2, e.want))
			r.right:SetTextColor(cr2, cg2, cb2)
		end
		if not box:HasFocus() then box:SetText(tostring(e.want)) end
		xb.want:Show()
		xb.wantBox:Show()
		xb.del:SetScript("OnClick", function() C.Remove(e.id) end)
		xb.del:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L.CS_REMOVE, 1, 1, 1)
			GameTooltip:Show()
		end)
		xb.del:SetScript("OnLeave", function() GameTooltip:Hide() end)
		xb.del:Show()
		xb.plus:SetScript("OnClick", function() openPicker(e.id) end)
		xb.plus:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L.CS_ALT_ADD, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		xb.plus:SetScript("OnLeave", function() GameTooltip:Hide() end)
		xb.plus:Show()
		r.rightPad = 104
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetItemByID(showId)
			if not group then C.AddWhere(GameTooltip, e.id) else GameTooltip:AddLine(L.CS_ALT_TIP, 0.5, 0.8, 1, true) end
			GameTooltip:Show()
		end)
	end, L.CS_EMPTY)
end

-- Herstellen: Summe, "Alle Mats" und jedes Item lassen sich auf und zu klappen
local function drawCraft()
	local plan = C.Plan()
	local rows = {}
	local save = plan.buyAll - plan.buyMats
	rows[#rows + 1] = { kind = "sum", text = L.CS_SUM_ALL:format(C.Money(plan.buyAll)), sub = L.CS_SUM_MATS:format(C.Money(plan.buyMats)) ..
		(save > 0 and ("   " .. L.CS_SAVE:format(C.Money(save))) or "") .. (plan.noPrice and ("   " .. L.CS_NO_PRICE_SOME) or "") }
	if #plan.items == 0 then rows[#rows + 1] = { kind = "info", text = L.CS_ALL_THERE } end
	if #plan.matOrder > 0 then
		local open = not state.foldMats
		rows[#rows + 1] = { kind = "head", fold = "mats", text = (open and "- " or "+ ") .. L.CS_MATS_ALL .. " (" .. #plan.matOrder .. ")" }
		if open then
			for _, id in ipairs(plan.matOrder) do
				local t = plan.mats[id]
				local p = C.Price(id)
				-- "brauchst 20/20   Taschen 20   Post 20": wie viel gedeckt ist, dann wo es bei dir liegt
				rows[#rows + 1] = { kind = "mat", id = id, text = P.Name(id), sub = L.CS_MAT_HAVE:format(math.min(t.have, t.need), t.need) ..
					C.OwnText(t.bank, t.mail, t.bags),
					right = t.buy > 0 and (C.FromVendor(id) and L.CS_BUY_VENDOR or L.CS_BUY):format(t.buy, p and C.Money(p * t.buy) or L.CS_NO_PRICE) or L.CS_ENOUGH, ok = t.buy == 0,
					hist = t.buy > 0 and p and not C.FromVendor(id) and id or nil }
				for _, w in ipairs(C.WhereRows(id)) do rows[#rows + 1] = { kind = "where", text = w } end
			end
		end
	end
	if #plan.items > 0 then
		local open = not state.foldItems
		rows[#rows + 1] = { kind = "head", fold = "items", text = (open and "- " or "+ ") .. L.CS_PER_ITEM .. " (" .. #plan.items .. ")" }
		if open then
			for _, it in ipairs(plan.items) do
				local buy = it.price and C.Money(it.price * it.miss) or L.CS_NO_PRICE
				local itOpen = state.openItem[it.id]
				local pre = itOpen and "- " or "+ "
				if it.crafts then
					local cheapMats = it.price and not it.matNoPrice and (it.matCost or 0) < it.price * it.miss
					local cheapBuy = it.price and not it.matNoPrice and not cheapMats
					rows[#rows + 1] = { kind = "item", id = it.id, text = pre .. P.Name(it.id), sub = L.CS_MISS_CRAFT:format(it.miss, it.crafts) ..
						C.ExtraText(it) }
					for _, w in ipairs(C.WhereRows(it.id)) do rows[#rows + 1] = { kind = "where", text = w } end
					if itOpen then
						rows[#rows + 1] = { kind = "info", text = L.CS_COST_BUY:format(buy) .. (cheapBuy and ("  " .. L.CS_CHEAPER) or ""), hist = it.price and it.id }
						rows[#rows + 1] = { kind = "info", text = L.CS_COST_MATS:format(it.matNoPrice and L.CS_NO_PRICE or C.Money(it.matCost or 0)) ..
							(cheapMats and ("  " .. L.CS_CHEAPER) or "") }
						for _, m in ipairs(it.rec.mats) do
							rows[#rows + 1] = { kind = "use", id = m.id, text = P.Name(m.id), right = "x" .. (m.count * it.crafts) }
						end
					end
				else
					rows[#rows + 1] = { kind = "item", id = it.id, text = pre .. P.Name(it.id), sub = L.CS_MISS_BUY:format(it.miss) ..
						C.ExtraText(it) }
					for _, w in ipairs(C.WhereRows(it.id)) do rows[#rows + 1] = { kind = "where", text = w } end
					if itOpen then rows[#rows + 1] = { kind = "info", text = L.CS_COST_AH:format(buy), hist = it.price and it.id } end
				end
			end
		end
	end
	list:Set(#rows, function(r, i)
		local d = rows[i]
		r.text:SetText(d.text or "")
		r.sub:SetText(d.sub or "")
		r.right:SetText(d.right or "")
		r.right:SetTextColor(d.ok and 0.3 or 1, d.ok and 1 or 0.82, d.ok and 0.3 or 0)
		if d.id then r.icon:SetTexture(P.Icon(d.id)) else r.hasIcon = false end
		if d.kind == "head" or d.kind == "sum" then
			r.text:SetTextColor(1, 0.82, 0)
		elseif d.kind == "use" then
			r.indent = 24
			r.text:SetTextColor(0.8, 0.8, 0.8)
		elseif d.kind == "info" then
			r.indent = 24
			r.text:SetTextColor(0.75, 0.75, 0.75)
		elseif d.kind == "where" then
			r.indent = 27
			r.h = 16
			r.text:SetTextColor(0.55, 0.75, 1)
		else
			r.text:SetTextColor(1, 1, 1)
		end
		if d.id then
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetItemByID(d.id)
				C.AddWhere(GameTooltip, d.id)
				GameTooltip:Show()
			end)
		end
		if d.kind == "head" then
			r:SetScript("OnClick", function()
				if d.fold == "mats" then state.foldMats = not state.foldMats else state.foldItems = not state.foldItems end
				G.Refresh()
			end)
		elseif d.kind == "item" then
			r:SetScript("OnClick", function()
				state.openItem[d.id] = not state.openItem[d.id] or nil
				G.Refresh()
			end)
		end
		if not d.sub or d.sub == "" then r.two = false end
		-- Maus auf den Preis: Verlauf der letzten 30 Tage (aus dem Berufe Teil)
		if G.HistBtn and d.hist then G.HistBtn(r, d.kind == "mat" and r.right or r.text, d.hist, true) end
	end, "")
	drawWho(plan)
end

local function draw()
	addBtn:SetText(L.CS_ADD)
	craftBtn:SetText(L.CS_CRAFT)
	craftBtn:SetActive(state.craft)
	auctBtn:SetText(L.CS_AUCT)
	shopBtn:SetText(L.CS_SHOP)
	local es = C.EditSpec()
	local stxt, sfull = P.SpecLabel(es)
	specBtn:SetText(stxt)
	specBtn.full = sfull
	bothBtn:SetText(L.CS_BOTH)
	bothBtn:SetActive(C.Both())
	-- Forever kennt GetNumTalentGroups nicht, darum immer zeigen (wie die zwei Sets im Planer)
	specBtn:Show()
	-- Knoepfe teilen sich die Breite, damit rechts nichts ueberlappt
	local tw = top:GetWidth() or 0
	if tw > 120 then
		local bw = math.max(70, math.min(110, math.floor((tw - 8) / 3)))
		for _, b in ipairs({ addBtn, craftBtn, shopBtn, auctBtn }) do b:SetWidth(bw) end
		drop:SetWidth(bw)
		specBtn:SetWidth(bw)
		bothBtn:SetWidth(bw)
	end
	shopBtn:SetActive(C.ShopShown())
	auctBtn:SetShown(state.craft)
	dropLabel:SetText("")
	drop.plus:SetText(L.CS_DROP_SHORT)
	sideHead:SetText(L.CP_OPT)
	sideTip:SetText(L.CS_SET_TIP:format(db().yellow or 70))
	clearBtn:SetText(L.CS_CLEAR)
	drawRed()
	drawYellow()
	drawCols()
	local o = db().win
	cWin.text:SetText(L.CS_WIN)
	cWin:SetChecked(o.show)
	cMiss.text:SetText(L.CS_WIN_MISSING)
	cMiss:SetChecked(o.missing)
	winLock:SetText(o.locked and L.CS_WIN_LOCKED or L.CS_WIN_FREE)
	winReset:SetText(L.CS_WIN_RESET)
	cMM.text:SetText(L.CS_MM_OPT)
	cMM:SetChecked(o.mm)
	-- Reinziehen nur in der Liste, beim Herstellen steht dort An Auctionator
	drop:SetShown(not state.craft)
	dropLabel:SetShown(not state.craft)
	for _, w in ipairs(setWidgets) do w:SetShown(not state.craft) end
	for _, w in ipairs(craftWidgets) do w:SetShown(state.craft) end
	if state.craft then
		drawCraft()
	else
		drawList()
	end
	if picker:IsShown() then drawPicker() end
end
C.draw = draw
page:SetScript("OnShow", draw)
T.AddPage("cs", page, draw)

T.Register({
	key = "cs",
	order = 2,
	icon = "Interface\\Icons\\INV_Misc_Bag_10",
	name = function() return L.CS_NAME end,
	desc = function() return L.CS_DESC end,
	enable = function(on) C.Enable(on) end,
	receive = function(picks, spec) return C.Receive(picks, spec) end,
})

-- fuer die Einfuehrung (Tour.lua)
function C.TourParts()
	return { addBtn = addBtn, craftBtn = craftBtn, shopBtn = shopBtn, specBtn = specBtn, bothBtn = bothBtn, auctBtn = auctBtn, drop = drop,
		list = list, side = side, cWin = cWin, cMiss = cMiss, winLock = winLock, clearBtn = clearBtn, picker = picker,
		pickBack = pickBack, search = search, whoList = whoList, state = state }
end
