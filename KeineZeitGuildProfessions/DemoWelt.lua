-- Keine Zeit Guild Berufe: Demo Gilde fuer die Einfuehrung (Rundgang) und die Bilder der Hilfe.
-- Eine feste erfundene Gilde: solange sie an ist, liest das Berufe Addon nur diese Daten, immer dieselben
-- Leute, Berufe, Rezepte, Bestaende und Preise, auch ohne eigene Gilde. Gespeichert und verschickt wird davon
-- nichts (NS.demoWorld sperrt Senden, Empfangen und das Einlesen des echten Chars). Aus = alles wieder echt.
local G = KeineZeitGuild
if not G then return end
local D = {}
G.Demo = D

local GUILD = (GetLocale() == "deDE") and "Demo Gilde" or "Demo Guild"
-- Namen mit Nachnamen wie auf WoW Forever
local ME = "Brakka Eisenfaust"
local ACCOUNT = "d0"

-- Berufe: 164 Schmied, 165 Leder, 171 Alchemie, 182 Kraeuter, 186 Bergbau, 197 Schneider, 202 Ingenieur,
-- 333 Verzauberkunst, 393 Kuerschnerei, 185 Kochen, 129 Erste Hilfe
-- { Name, Klasse, Konto, Main, online, { [Beruf] = Skill }, Spezialisierungen, Abklingzeiten { Rezept = Minuten bis bereit } }
local PEOPLE = {
	-- eigene Chars
	{ ME, "WARRIOR", ACCOUNT, ME, true, { [164] = 300, [186] = 300, [185] = 225 }, { 9787, 17039 } },
	{ "Erzgrim Steinbart", "SHAMAN", ACCOUNT, ME, false, { [202] = 265, [186] = 280 }, { 20219 } },
	-- Gilde mit Addon
	{ "Lunara Mondblatt", "DRUID", "d1", "Lunara Mondblatt", true, { [171] = 300, [182] = 300 }, nil, { [17187] = -30 } },
	{ "Thorgal Hammerschlag", "WARRIOR", "d2", "Thorgal Hammerschlag", false, { [164] = 300, [186] = 300 }, { 9788 } },
	{ "Thorgalina Hammerschlag", "MAGE", "d2", "Thorgal Hammerschlag", true, { [197] = 285, [333] = 260 } },
	{ "Mirella Sonnwind", "PRIEST", "d3", "Mirella Sonnwind", false, { [197] = 300, [333] = 300 }, nil, { [18560] = 192 } },
	{ "Grimbart Wolfsfell", "HUNTER", "d4", "Grimbart Wolfsfell", false, { [165] = 300, [393] = 300 }, { 10656 } },
	{ "Grimmi Schattenfuss", "ROGUE", "d4", "Grimbart Wolfsfell", true, { [171] = 240, [182] = 255 } },
	{ "Sanja Funkenflug", "SHAMAN", "d5", "Sanja Funkenflug", true, { [202] = 300, [186] = 300 }, { 20222 } },
	{ "Rokk Glutherz", "WARLOCK", "d6", "Rokk Glutherz", false, { [165] = 295, [393] = 290, [129] = 300 }, { 10658 } },
	{ "Feyra Zahnrad", "ROGUE", "d7", "Feyra Zahnrad", true, { [202] = 290, [186] = 275 }, { 20219 } },
	{ "Borgo Amboss", "WARRIOR", "d8", "Borgo Amboss", false, { [164] = 300, [186] = 300 }, { 9787, 17040 } },
	{ "Talya Federkiel", "HUNTER", "d9", "Talya Federkiel", true, { [165] = 300, [393] = 300 }, { 10660 } },
	{ "Elwin Sternstaub", "MAGE", "d10", "Elwin Sternstaub", false, { [333] = 300, [197] = 270 } },
	{ "Nala Morgentau", "PRIEST", "d11", "Nala Morgentau", false, { [171] = 285, [182] = 300 }, nil, { [17187] = 1200 } },
}
-- Gildies ohne Addon: nur Beruf aus der Gildenliste des Spiels
local NOADDON = {
	{ "Kurzbart Grubenlicht", "WARRIOR", false, { 164, 186 } },
	{ "Wiesel Flinkfinger", "ROGUE", true, { 165, 393 } },
	{ "Tilda Nebelsang", "MAGE", false, { 197, 333 } },
}
-- Verhuetten (Bergbau) und Steine (Schmied), damit die Kette Erz, Barren, Schleifstein sicher da ist
local EXTRA_RECIPES = {
	[186] = { 2657, 3304, 2659, 3307, 3308, 3569, 2658, 10097, 10098, 16153 },
	[164] = { 2660, 2663, 3320, 3326, 9918, 9920 },
}
local EXTRA_OUT = {
	[2657] = 2840, [3304] = 3576, [2659] = 2841, [3307] = 3575, [3308] = 3577, [3569] = 3859, [2658] = 2842,
	[10097] = 3860, [10098] = 6037, [16153] = 12359, [9918] = 7964, [9920] = 7966,
}
-- Bestand: Item = { Taschen, Bank }
local STOCK = {
	[4304] = { 0, 6 },    -- Dickes Leder
	[7910] = { 1, 0 },    -- Sternrubin
	[3860] = { 2, 0 },    -- Mithrilbarren
	[2318] = { 12, 20 },  -- Leichtes Leder
	[2589] = { 30, 0 },   -- Leinenstoff
	[2840] = { 0, 40 },   -- Kupferbarren
	[2321] = { 4, 0 },    -- Feiner Faden
}
-- Gildenbank: Item = Anzahl
local GSTOCK = { [4304] = 20, [7912] = 40, [3858] = 15, [2589] = 120, [4306] = 60 }

local function copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = copy(v) end
	return o
end
local function sorted(set)
	local out = {}
	for id in pairs(set) do out[#out + 1] = id end
	table.sort(out)
	return out
end

-- alle Rezepte eines Berufs: Spieldaten aus dem echten Speicher (keine Personen Daten) und die festen dazu
local function allRecipes(realDb, realChars)
	local per = {}
	for line, ids in pairs(realDb.all or {}) do
		per[line] = per[line] or {}
		for _, id in ipairs(ids) do per[line][id] = true end
	end
	for _, c in pairs(realChars or {}) do
		for line, p in pairs(c.profs or {}) do
			per[line] = per[line] or {}
			for _, id in ipairs(p.recipes or {}) do per[line][id] = true end
		end
	end
	for line, ids in pairs(EXTRA_RECIPES) do
		per[line] = per[line] or {}
		for _, id in ipairs(ids) do per[line][id] = true end
	end
	local out = {}
	for line, set in pairs(per) do out[line] = sorted(set) end
	return out
end

-- Rezepte eines Chars: je hoeher der Skill, desto mehr. Rezepte einer Spezialisierung nur, wenn er sie hat
local function recipesFor(list, rank, spec)
	local has = {}
	for _, s in ipairs(spec or {}) do has[s] = true end
	local base, extra = {}, {}
	for _, id in ipairs(list or {}) do
		local need = G.SPEC_RECIPES and G.SPEC_RECIPES[id]
		if need then
			if has[need] then extra[#extra + 1] = id end
		else
			base[#base + 1] = id
		end
	end
	local n = math.ceil(#base * math.min(300, rank) / 300)
	local out = {}
	for i = 1, n do out[#out + 1] = base[i] end
	for _, id in ipairs(extra) do out[#out + 1] = id end
	table.sort(out)
	return out
end

local function build(realDb, realChars)
	local now = G.Now()
	local all = allRecipes(realDb, realChars)
	local db = {
		version = realDb.version, schema = realDb.schema, multiGuild = true, account = ACCOUNT, main = ME,
		chars = {}, myChars = {}, g = {}, opts = copy(realDb.opts or {}),
		names = realDb.names or {}, icons = realDb.icons or {}, rcat = realDb.rcat or {}, cats = realDb.cats or {},
		all = all, out = copy(realDb.out or {}),
		specScan = realDb.specScan, specMap = realDb.specMap,
		shopList = {}, shopMail = {}, shopFold = {},
	}
	for rid, item in pairs(EXTRA_OUT) do db.out[rid] = db.out[rid] or item end
	-- Spalten in Standard Breite, damit es immer gleich aussieht
	db.opts.colMid, db.opts.colProf = nil, nil
	local store = { chars = {}, blizz = {} }
	db.g[GUILD] = store
	local roster = {}
	for i, p in ipairs(PEOPLE) do
		local name, class, owner, main, online, profs, spec, cds = unpack(p)
		local c = { addon = true, class = class, owner = owner, main = main, inGuild = true, guild = GUILD,
			updated = now - i * 1800, lastSeen = now - i * 600, profs = {}, cds = {}, spec = spec and copy(spec) or nil }
		for line, rank in pairs(profs) do
			c.profs[line] = { rank = rank, max = 300, scanned = now - i * 3600, recipes = recipesFor(all[line], rank, spec) }
		end
		for rid, min in pairs(cds or {}) do c.cds[rid] = now + min * 60 end
		if owner == ACCOUNT then
			db.chars[name] = c
			db.myChars[name] = { guilds = { [GUILD] = true }, seenIn = { [GUILD] = true } }
		else
			store.chars[name] = c
		end
		roster[name] = { online = online, class = class, rank = (i == 3) and 0 or 3 }
	end
	for _, p in ipairs(NOADDON) do
		local name, class, online, lines = unpack(p)
		local b = { profs = {}, seen = now }
		for _, line in ipairs(lines) do b.profs[line] = now end
		store.blizz[name] = b
		roster[name] = { online = online, class = class, rank = 4 }
	end
	return db, roster
end

------------------------------------------------------------
-- An und aus: Daten und ein paar Abfragen umleiten, danach alles zurueck
------------------------------------------------------------
local saved
local FUNCS = { "Me", "CurGuild", "ViewGuild", "KnownGuilds", "ExtData", "PingOnline", "Stock", "GuildStock", "Price", "TwinkStock" }
-- was der Twink in der Demo Welt hat: Item = { Taschen, Bank, Post }
local TWSTOCK = {
	[7912] = { 0, 20, 0 },   -- Robuster Stein
	[4306] = { 12, 0, 8 },   -- Seidenstoff
	[2589] = { 0, 40, 0 },   -- Leinenstoff
}
function D.World(on)
	on = on and true or false
	if on == (saved ~= nil) then return end
	local P = G.TourParts and G.TourParts()
	if on then
		if not G.db then return end
		saved = { db = G.db, roster = G.roster, fn = {} }
		for _, k in ipairs(FUNCS) do saved.fn[k] = G[k] end
		local realChars
		pcall(function() realChars = G.Chars() end)
		local db, roster = build(G.db, realChars)
		local realPrice = saved.fn.Price
		G.demoWorld = true
		G.db, G.roster = db, roster
		-- Consumables (Tools): feste Demo Liste statt der echten
		local C = G.Tools and G.Tools.Consumables
		if C then
			saved.zn = C.ZettelNeeds
			C.ZettelNeeds = function()
				return { { id = 13446, miss = 5 }, { id = 13444, miss = 3 } }
			end
		end
		G.Me = function() return ME end
		G.CurGuild = function() return GUILD end
		G.ViewGuild = function() return GUILD end
		G.KnownGuilds = function() return { GUILD } end
		G.ExtData = function() return nil end
		G.PingOnline = function() return nil end
		G.Stock = function(id)
			local s = STOCK[id]
			return s and s[1] or 0, s and s[2] or 0
		end
		G.GuildStock = function(id) return GSTOCK[id] or 0, G.Now() - 3 * 3600, "Lunara Mondblatt" end
		G.TwinkStock = function(id)
			local s = TWSTOCK[id]
			if not s then return {} end
			local e = { name = "Erzgrim Steinbart", n = s[1] + s[2] + s[3], where = {} }
			local de = GetLocale() == "deDE"
			if s[1] > 0 then e.where[#e.where + 1] = (de and "Taschen " or "Bags ") .. s[1] end
			if s[2] > 0 then e.where[#e.where + 1] = "Bank " .. s[2] end
			if s[3] > 0 then e.where[#e.where + 1] = (de and "Post " or "Mail ") .. s[3] end
			return { e }
		end
		-- Haendler Ware behaelt den echten Preis, alles andere einen festen erfundenen
		G.Price = function(id, ...)
			if realPrice then
				local p, src, age, vend = realPrice(id, ...)
				if vend and vend ~= "est" then return p, src, age, vend end
			end
			if type(id) ~= "number" then return nil end
			return 50 + (id * 7919) % 9000, "Demo", 0, nil
		end
	else
		G.demoWorld = nil
		G.db, G.roster = saved.db, saved.roster
		local C = G.Tools and G.Tools.Consumables
		if C and saved.zn then C.ZettelNeeds = saved.zn end
		for _, k in ipairs(FUNCS) do G[k] = saved.fn[k] end
		saved = nil
	end
	D.world = on
	-- angeklickter Spieler und Rezept gehoeren zur anderen Welt
	if P and P.state then
		P.state.char, P.state.recipe, P.state.spec = nil, nil, nil
	end
	if G.Changed then G.Changed() end
	if G.Refresh then G.Refresh() end
	if G.DrawShop then pcall(G.DrawShop) end
end
D.WORLD_NAME, D.WORLD_ME, D.WORLD_TWINK = GUILD, ME, "Erzgrim Steinbart"

-- Einkaufszettel fuer Einfuehrung und Bilder: ein Rezept mit Kette (eigene Chars stellen Teile her),
-- etwas davon in der Post, beide Teile offen, Knopf Aus Post holen. Danach alles wieder wie vorher
function D.ShopDemo(on)
	local db = G.db
	if not db then return false end
	local me = G.Me and G.Me() or "?"
	if on then
		if D.shopSaved then return true end
		local rid = G.ShopDemoRecipe and G.ShopDemoRecipe()
		if not rid then return false end
		D.shopSaved = { list = db.shopList, mail = db.shopMail and db.shopMail[me], fold = db.shopFold, who = db.shopWho,
			tab = db.shopTab, me = me }
		db.shopList = { { rid = rid, n = 1 } }
		-- Bild der Berufe: nur der Reiter Rezepte
		db.shopTab = "rec"
		-- in der Demo Welt macht ein Zwischenprodukt der Twink: dann steht dort "An Erzgrim" zum Schicken
		db.shopWho = {}
		if D.world and D.WORLD_TWINK and G.RecipesForItem and G.WhoIndex then
			for _, m in ipairs(G.RecipeMats(rid) or {}) do
				for _, r2 in ipairs(G.RecipesForItem(m.id) or {}) do
					local line = G.LineOf(r2)
					local who = line and G.WhoIndex(line)[r2]
					for _, n in ipairs(who or {}) do
						if n == D.WORLD_TWINK then db.shopWho[m.id] = n end
					end
				end
				if db.shopWho[m.id] then break end
			end
		end
		db.shopFold = {}
		-- von einem Material, das man kauft, liegt etwas in der Post
		local mail = {}
		for _, m in ipairs(G.RecipeMats(rid) or {}) do
			if not (G.ShopMakeable and G.ShopMakeable(m.id)) then
				mail[m.id] = math.max(1, math.floor((m.count or 1) / 2))
				break
			end
		end
		db.shopMail = db.shopMail or {}
		db.shopMail[me] = mail
		G.shopFake = "mail"
		G.ShowShop()
		-- immer gleich gross, damit alles zu sehen ist (danach wieder wie vorher)
		local f = _G.KeineZeitGPShop
		if f then
			D.shopSaved.w, D.shopSaved.h = f:GetWidth(), f:GetHeight()
			f:SetSize(620, 560)
		end
		return true
	end
	local sv = D.shopSaved
	if not sv then return false end
	D.shopSaved = nil
	db.shopList = sv.list
	db.shopWho = sv.who
	db.shopTab = sv.tab
	db.shopFold = sv.fold
	db.shopMail = db.shopMail or {}
	db.shopMail[sv.me] = sv.mail
	G.shopFake = nil
	if _G.KeineZeitGPShop then
		_G.KeineZeitGPShop:Hide()
		if sv.w then _G.KeineZeitGPShop:SetSize(sv.w, sv.h) end
	end
	return true
end
