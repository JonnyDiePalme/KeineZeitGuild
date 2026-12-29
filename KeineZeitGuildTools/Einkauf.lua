-- Keine Zeit Guild Tools: Einkaufszettel als Text hin und her, zwischen Spiel, Webseite und anderen Spielern. Rezepte kommen
-- auf den Zettel, einzelne Items als Einkaufsliste pro Tag in Auctionator. Text: Einkaufszettel1:, Aufbau in "Keine Zeit Abgleich Addon Webseite".
-- Gelesen wird mit dem Leser aus Teilen.lua (ohne loadstring), hier wird der Inhalt streng geprueft.
-- Der Knopf Import Export und alles zu Auctionator sitzen in Shop.lua. Die Namen der Tage stehen bei den Berufen.
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.Share then return end
local T, L = G.Tools, G.L

G.AddTexts({
	EK_NAME = "Einkaufszettel", EK_LIST = "Keine Zeit %s", EK_VENDOR = "Händler",
	EK_MAX = "höchstens %s", EK_UNKNOWN = "kennt das Spiel nicht", EK_NOREC = "kennt das Addon nicht", EK_NEED = "braucht Auctionator", EK_NONE = "Nichts gewählt.",
	EK_REC = "%d Rezepte auf dem Zettel.",
	EK_TIP = "Den Zettel als Text für die Webseite oder jemand anderen, und so einen Text einlesen. Rezepte kommen auf den Zettel, einzelne Items als Einkaufsliste in Auctionator. Im Reiter Planen geht der Plan mit Tagen und Preisen raus.",
	EK_DONE = "%d Listen mit %d Einträgen in Auctionator angelegt.",
	EK_NO_AUCT = "Dafür brauchst du das Addon Auctionator. Es fehlt oder ist zu alt für Einkaufslisten.",
}, {
	EK_NAME = "Shopping list", EK_LIST = "Keine Zeit %s", EK_VENDOR = "Vendor",
	EK_MAX = "at most %s", EK_UNKNOWN = "unknown to the game", EK_NOREC = "unknown to the addon", EK_NEED = "needs Auctionator", EK_NONE = "Nothing chosen.",
	EK_REC = "%d recipes on the list.",
	EK_TIP = "The list as text for the website or someone else, and read such a text. Recipes go on the list, single items become a shopping list in Auctionator. On the Plan tab the plan goes out with days and prices.",
	EK_DONE = "Created %d lists with %d entries in Auctionator.",
	EK_NO_AUCT = "This needs the addon Auctionator. It is missing or too old for shopping lists.",
})

local MAX_ITEMS = 300
local function int(v, lo, hi) return type(v) == "number" and v >= lo and v <= hi and v == math.floor(v) end
-- stimmt ein Feld nicht, gilt der ganze Text nicht
local function open(data)
	if type(data) ~= "table" or data.v ~= 1 or not int(data.z, 1, 1e11) then return nil end
	-- l: einzelne Items, r: Rezepte vom Zettel (ab 1.7.1). Eins davon muss da sein
	local l, r = data.l or {}, data.r or {}
	if data.l == false or data.r == false then return nil end
	for _, t in ipairs({ l, r }) do
		if type(t) ~= "table" then return nil end
		local count = 0
		for _ in pairs(t) do count = count + 1 end
		if count > MAX_ITEMS or count ~= #t then return nil end
	end
	if #l + #r == 0 then return nil end
	local out, byKey, recs = {}, {}, {}
	for _, e in ipairs(r) do
		if type(e) ~= "table" or not int(e.id, 1, 2000000) or not int(e.n, 1, 999) then return nil end
		local x = byKey["r" .. e.id]
		if x then
			x.n = math.min(999, x.n + e.n)
		else
			x = { key = "r" .. e.id, r = e.id, n = e.n }
			byKey[x.key], recs[#recs + 1] = x, x
		end
	end
	for _, e in ipairs(l) do
		if type(e) ~= "table" or not int(e.id, 1, 2000000) or not int(e.n, 1, 100000) or not int(e.t, 0, 7) then return nil end
		if e.p ~= nil and not int(e.p, 1, 1e12) then return nil end
		if e.h ~= nil and type(e.h) ~= "boolean" then return nil end
		if e.d ~= nil then
			if e.t == 0 or not int(e.d, 20200101, 20991231) then return nil end
			local m, d = math.floor(e.d / 100) % 100, e.d % 100
			if m < 1 or m > 12 or d < 1 or d > 31 then return nil end
		end
		-- steht ein Item am gleichen Tag doppelt, zaehlt die Menge zusammen
		local key = (e.h and "h" or e.t) .. ":" .. e.id
		local x = byKey[key]
		if x then
			x.n = x.n + e.n
			x.p = x.p and e.p and math.max(x.p, e.p) or nil
		else
			x = { key = key, id = e.id, n = e.n, t = e.t, d = e.d, p = e.p, h = e.h or nil }
			byKey[key] = x
			out[#out + 1] = x
		end
	end
	-- naechster Tag zuerst, dann "Sobald der Preis passt", Haendler zuletzt
	local function rank(e) return e.h and 1e9 or e.t == 0 and 1e8 or e.d or e.t end
	for i, e in ipairs(out) do e.i = i end
	table.sort(out, function(a, b)
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then return ra < rb end
		return a.i < b.i
	end)
	for _, e in ipairs(out) do e.imp, recs[#recs + 1] = true, e end
	return recs
end
-- gibt es das Item im Spiel (kann der Client das nicht sagen, gilt es)
local function real(id)
	if not (C_Item and C_Item.GetItemInfoInstant) then return true end
	return G.Call("C_Item.GetItemInfoInstant", id) ~= nil
end
local function dayName(t) return t == 0 and L.EK_ANY or L["EK_D" .. t] end

local shared = {} -- was gerade zum Teilen offen ist
local DEF = {
	tag = "Einkaufszettel", open = open,
	entries = function() return shared end,
	-- Text wie auf der Webseite. Haendler Ware ist nicht anklickbar, gehoert aber dazu
	pack = function(list)
		local l, r = {}, {}
		local function add(e)
			if e.r then r[#r + 1] = { id = e.r, n = e.n } return end
			l[#l + 1] = { id = e.id, n = e.n, t = e.t, d = e.d, p = e.p, h = e.h }
		end
		for _, e in ipairs(list) do add(e) end
		for _, e in ipairs(shared) do if e.h then add(e) end end
		return { v = 1, z = time(), l = l[1] and l or nil, r = r[1] and r or nil }
	end,
	name = function() return L.EK_NAME end,
	rowOf = function(e)
		if e.r then
			local name, icon = G.RecipeInfo(e.r)
			local _, item = G.RecipeMats(e.r)
			local known = G.LineOf(e.r) ~= nil
			return { key = e.key, icon = icon, text = name, item = item, group = L.SHOP_TAB_REC, off = not known, right = known and "x" .. e.n or L.EK_NOREC }
		end
		local known = real(e.id)
		-- ohne Auctionator gibt es fuer einzelne Items keinen Platz im Spiel. Weitergeben kann man sie trotzdem
		local noAuct = e.imp and not e.h and not G.AuctApi()
		local group = e.h and L.EK_VENDOR or e.g or dayName(e.t)
		if e.d and not e.h then group = group .. (" %02d.%02d."):format(e.d % 100, math.floor(e.d / 100) % 100) end
		return { key = e.key, icon = T.Share.ItemIcon(e.id), text = G.ItemName(e.id), item = known and e.id or nil, group = group,
			off = e.h or not known or noAuct, right = noAuct and L.EK_NEED or known and ("x" .. e.n .. (e.p and "  " .. L.EK_MAX:format(G.Money(e.p)) or "")) or L.EK_UNKNOWN }
	end,
	-- nur beim Rezept: steht es schon auf dem Zettel, dann mit welcher Anzahl
	diff = function(e)
		local n = e.r and G.ShopHas(e.r)
		return n and (n == e.n and "same" or "x" .. n) or nil
	end,
	apply = function(all)
		local list, recs = {}, 0
		for _, e in ipairs(all) do if not e.r then list[#list + 1] = e end end
		-- Rezepte erst, wenn die Items durch sind: klappt dort etwas nicht, bleibt das Fenster offen und nichts kommt doppelt
		local function recipes(msg)
			for _, e in ipairs(all) do if e.r then G.ShopSet(e.r, e.n) recs = recs + 1 end end
			return #all, (recs > 0 and L.EK_REC:format(recs) .. " " or "") .. msg
		end
		if #all == 0 then return false, L.EK_NONE end
		if #list == 0 then return recipes("") end
		if not G.AuctApi() then return false, L.EK_NO_AUCT end
		local byDay, days, total, miss = {}, {}, 0, 0
		for _, e in ipairs(list) do
			local s = G.AuctTerm(e.id, e.n, e.p)
			if s then
				local l = byDay[e.t]
				if not l then
					l = { name = L.EK_LIST:format(dayName(e.t)), terms = {} }
					byDay[e.t] = l
					-- der naechste Tag wird zuletzt angelegt: den zeigt Auctionator dann offen an
					table.insert(days, 1, l)
				end
				l.terms[#l.terms + 1] = s
				total = total + 1
			else
				miss = miss + 1
			end
		end
		if miss > 0 then return false, L.SHOP_AUCT_WAIT:format(miss) end
		if total == 0 then return false, L.EK_NONE end
		local ok, err = G.AuctLists(days)
		if not ok then return false, L.EK_NO_AUCT .. " " .. err end
		return recipes(L.EK_DONE:format(#days, total))
	end,
}
-- entries: { r = Rezept, n } oder { id, n, t, d, p, h } wie im Text, am naechsten Tag zuerst. g: eigene Gruppe in der Ansicht
function G.EinkaufListen(entries)
	if not G.AuctApi() then
		G.Ask(L.EK_NO_AUCT, nil, { yes = OKAY or "OK", single = true })
		return
	end
	local buy = {}
	for _, e in ipairs(entries) do if not e.h then buy[#buy + 1] = e end end
	local _, msg = DEF.apply(buy)
	print(G.CHAT_BASE .. msg)
end
-- Knopf Import Export: zeigt den Text. Gibt es nichts zu zeigen, gleich das Einlesen
function G.EinkaufTausch(entries)
	for _, e in ipairs(entries) do e.key = e.r and "r" .. e.r or (e.h and "h" or e.t) .. ":" .. e.id end
	shared = entries
	T.Share.Open(DEF, #entries > 0 and "export" or "import")
end
