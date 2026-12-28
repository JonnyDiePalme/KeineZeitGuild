-- Keine Zeit Guild Tools: Einkaufszettel von der Webseite (Einkauf planen) einlesen und daraus in Auctionator eine
-- Einkaufsliste pro Tag anlegen. Text: Einkaufszettel1:, Aufbau in "Keine Zeit Abgleich Addon Webseite".
-- Gelesen wird mit dem Leser aus Teilen.lua (ohne loadstring), hier wird der Inhalt streng geprueft.
-- Die Knoepfe sitzen im Reiter Planen (Planen.lua), alles zu Auctionator in Shop.lua. Die Namen der Tage stehen bei den Berufen.
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.Share then return end
local T, L = G.Tools, G.L

G.AddTexts({
	EK_NAME = "Einkauf von der Webseite", EK_LIST = "Keine Zeit %s", EK_VENDOR = "Händler",
	EK_MAX = "höchstens %s", EK_UNKNOWN = "kennt das Spiel nicht", EK_NONE = "Nichts gewählt fürs Auktionshaus.",
	EK_DONE = "%d Listen mit %d Einträgen in Auctionator angelegt.",
	EK_NO_AUCT = "Dafür brauchst du das Addon Auctionator. Es fehlt oder ist zu alt für Einkaufslisten.",
}, {
	EK_NAME = "Shopping from the website", EK_LIST = "Keine Zeit %s", EK_VENDOR = "Vendor",
	EK_MAX = "at most %s", EK_UNKNOWN = "unknown to the game", EK_NONE = "Nothing chosen for the auction house.",
	EK_DONE = "Created %d lists with %d entries in Auctionator.",
	EK_NO_AUCT = "This needs the addon Auctionator. It is missing or too old for shopping lists.",
})

local MAX_ITEMS = 300
local function int(v, lo, hi) return type(v) == "number" and v >= lo and v <= hi and v == math.floor(v) end
-- stimmt ein Feld nicht, gilt der ganze Text nicht
local function open(data)
	if type(data) ~= "table" or data.v ~= 1 or not int(data.z, 1, 1e11) or type(data.l) ~= "table" then return nil end
	local count = 0
	for _ in pairs(data.l) do count = count + 1 end
	if count == 0 or count > MAX_ITEMS or count ~= #data.l then return nil end
	local out, byKey = {}, {}
	for _, e in ipairs(data.l) do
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
	return out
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
		local l = {}
		local function add(e) l[#l + 1] = { id = e.id, n = e.n, t = e.t, d = e.d, p = e.p, h = e.h } end
		for _, e in ipairs(list) do add(e) end
		for _, e in ipairs(shared) do if e.h then add(e) end end
		return { v = 1, z = time(), l = l }
	end,
	name = function() return L.EK_NAME end,
	rowOf = function(e)
		local known = real(e.id)
		local group = e.h and L.EK_VENDOR or dayName(e.t)
		if e.d and not e.h then group = group .. (" %02d.%02d."):format(e.d % 100, math.floor(e.d / 100) % 100) end
		return { key = e.key, icon = T.Share.ItemIcon(e.id), text = G.ItemName(e.id), item = known and e.id or nil, group = group,
			off = e.h or not known, right = known and ("x" .. e.n .. (e.p and "  " .. L.EK_MAX:format(G.Money(e.p)) or "")) or L.EK_UNKNOWN }
	end,
	apply = function(list)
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
		return total, L.EK_DONE:format(#days, total)
	end,
}
-- aus dem Reiter Planen: entries = { { id, n, t, d, p, h }, ... } wie im Text, am naechsten Tag zuerst
local function withKeys(entries)
	for _, e in ipairs(entries) do e.key = (e.h and "h" or e.t) .. ":" .. e.id end
	return entries
end
function G.EinkaufListen(entries)
	if not G.AuctApi() then return G.EinkaufImport() end
	local buy = {}
	for _, e in ipairs(entries) do if not e.h then buy[#buy + 1] = e end end
	local _, msg = DEF.apply(buy)
	print(G.CHAT_BASE .. msg)
end
function G.EinkaufText(entries)
	shared = withKeys(entries)
	T.Share.Open(DEF, "export")
end
function G.EinkaufImport()
	if not G.AuctApi() then
		G.Ask(L.EK_NO_AUCT, nil, { yes = OKAY or "OK", single = true })
		return
	end
	T.Share.Open(DEF, "import")
end
