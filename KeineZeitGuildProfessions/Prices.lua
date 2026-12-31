-- Keine Zeit Guild Professions: AH Preise aus anderen Addons lesen, Tastenbelegung, Knopf am Berufsfenster
-- Reihenfolge der Preise: Auctionator, Auctioneer, dann TSM. Auctionator Preise werden mit der Gilde geteilt (neuester Scan gewinnt).
local ADDON = ...
local NS = KeineZeitGuild
local L = NS.L

local function ok(v) return type(v) == "number" and not NS.Secret(v) and v > 0 end

local function fromAuctionator(itemID)
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not api or not api.GetAuctionPriceByItemID then return nil end
	local done, price = pcall(api.GetAuctionPriceByItemID, ADDON, itemID)
	if not done or not ok(price) then return nil end
	local age
	if api.GetAuctionAgeByItemID then
		local d2, a = pcall(api.GetAuctionAgeByItemID, ADDON, itemID)
		if d2 and type(a) == "number" then age = a end
	end
	return price, "Auctionator", age
end

local function fromAuctioneer(itemID)
	local api = AucAdvanced and AucAdvanced.API
	if not api or not api.GetMarketValue then return nil end
	local _, link = NS.Call("C_Item.GetItemInfo", itemID)
	if not link then return nil end
	local done, price = pcall(api.GetMarketValue, link)
	if done and ok(price) then return math.floor(price), "Auctioneer", nil end
end

local function fromTSM(itemID)
	if not TSM_API or not TSM_API.GetCustomPriceValue then return nil end
	for _, src in ipairs({ "dbminbuyout", "dbmarket", "dbregionmarketavg" }) do
		local done, price = pcall(TSM_API.GetCustomPriceValue, src, "i:" .. itemID)
		if done and ok(price) then return price, "TSM", nil end
	end
end

local SOURCES = {
	auctionator = { fromAuctionator },
	tsm = { fromTSM },
	auto = { fromAuctionator, fromAuctioneer, fromTSM },
}

-- gibt es ueberhaupt ein Preis Addon
function NS.HasPrices()
	if NS.db.opts.prices == false then return false end
	if NS.SharedPrices and NS.SharedPrices() then return true end
	return (Auctionator and Auctionator.API and Auctionator.API.v1) ~= nil or (AucAdvanced and AucAdvanced.API) ~= nil or TSM_API ~= nil
end

------------------------------------------------------------
-- Haendler: ist etwas dort guenstiger, zaehlt der Haendler Preis
-- Preise lernt das Addon beim Haendler (Account weit). Fuer bekannte Haendler Sachen
-- (Phiolen, Gewuerze, Faden, Flussmittel ...) gibt es vorher eine Schaetzung:
-- der Haendler verkauft fuer das Vierfache von dem, was er beim Verkaufen zahlt
------------------------------------------------------------
local VENDOR_ITEMS = {
	[3371] = true, [3372] = true, [8925] = true, [18256] = true,                     -- Phiolen
	[2678] = true, [2692] = true, [3713] = true, [159] = true, [1179] = true, [4289] = true, -- Gewuerze, Wasser, Milch, Salz
	[2320] = true, [2321] = true, [4291] = true, [8343] = true, [14341] = true,        -- Faden
	[2324] = true, [2604] = true, [4340] = true,                                       -- Bleiche, Farben
	[2880] = true, [3466] = true, [18567] = true, [3857] = true,                       -- Flussmittel, Kohle
	[4399] = true, [4400] = true, [4470] = true, [11291] = true, [6217] = true,         -- Schaefte, Holz, Kupferrute
}
NS.VENDOR_ITEMS = VENDOR_ITEMS
-- bekannte Haendler Preise pro Stueck, wo das Vierfache nicht stimmt
-- (Magieerfuellte Phiole: 5 Stueck fuer 2g 43s mit Ruf, verkauft wird sie fuer 15 Silber)
local VENDOR_KNOWN = { [18256] = 4860 }
local function vendorDB()
	if not NS.db then return nil end
	NS.db.vendor = NS.db.vendor or {}
	return NS.db.vendor
end
-- Preis beim Haendler, dazu "est" wenn nur geschaetzt. Der guenstigste bekannte gilt
-- (Ruf macht Haendler bis 10 Prozent billiger, der zuletzt besuchte ist nicht immer der guenstigste)
function NS.VendorPrice(itemID)
	local best, est
	local function take(p, e)
		if ok(p) and (not best or p < best) then best, est = p, e end
	end
	local v = vendorDB()
	if v then take(v[itemID]) end
	-- die Tools lernen auch Haendler Preise
	local t = KeineZeitGuildToolsDB and KeineZeitGuildToolsDB.vendor
	if type(t) == "table" then take(t[itemID]) end
	-- Preis pro Haendler, wo man selbst war
	local sv = NS.db and NS.db.vsell and NS.db.vsell[itemID]
	if type(sv) == "table" then
		for _, p in pairs(sv) do
			if type(p) == "number" then take(p) end
		end
	end
	-- ein echt gesehener Preis geht immer vor der Schaetzung
	if best then return best, est end
	if VENDOR_KNOWN[itemID] then return VENDOR_KNOWN[itemID], "est" end
	if VENDOR_ITEMS[itemID] then
		local sell = select(11, NS.Call("C_Item.GetItemInfo", itemID))
		if not ok(sell) then sell = select(11, NS.Call("GetItemInfo", itemID)) end
		if ok(sell) then return sell * 4, "est" end
	end
	return nil
end
-- Ware Nummer i beim offenen Haendler: Item, Preis pro Kauf, Stueck pro Kauf, Vorrat (-1 = unbegrenzt), andere Waehrung
-- Neuer Client: C_MerchantFrame.GetItemInfo (Tabelle), alter: GetMerchantItemInfo
function NS.MerchantItem(i)
	local price, qty, avail, ext
	local info = NS.Call("C_MerchantFrame.GetItemInfo", i)
	if type(info) == "table" then
		price, qty, avail, ext = info.price, info.stackCount, info.numAvailable, info.hasExtendedCost
	else
		local _, _, p, q, a, _, _, e = NS.Call("GetMerchantItemInfo", i)
		price, qty, avail, ext = p, q, a, e
	end
	local id = NS.Call("GetMerchantItemID", i)
	if type(id) ~= "number" then
		local link = NS.Call("GetMerchantItemLink", i)
		id = type(link) == "string" and not NS.Secret(link) and tonumber(link:match("item:(%d+)")) or nil
	end
	return id, price, qty, avail, ext
end
-- Haendler merken (wie die Lehrer): wer welche Handwerkswaren verkauft und wo er steht
-- db.vnpc[NPC] = { n = Name, z = Gebiet, x, y, f = Fraktion, m = Karte }, db.vsell[Item] = { [NPC] = true }
local function str(v) return type(v) == "string" and not NS.Secret(v) and v ~= "" end
local function num(v) return type(v) == "number" and not NS.Secret(v) end
local function clean(v) return (tostring(v or ""):gsub("[%^~,;]", " ")) end
local function merchantNpc()
	local guid = NS.Call("UnitGUID", "npc")
	local key = str(guid) and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)")) or nil
	local nname = NS.Call("UnitName", "npc")
	if not key or not str(nname) then return nil end
	local fac = NS.Call("UnitFactionGroup", "npc")
	local info = { n = clean(nname), f = str(fac) and fac:sub(1, 1) or "N" }
	local map = NS.Call("C_Map.GetBestMapForUnit", "player")
	if num(map) then
		info.m = map
		local mi = NS.Call("C_Map.GetMapInfo", map)
		if type(mi) == "table" and str(mi.name) then info.z = clean(mi.name) end
		local pos = NS.Call("C_Map.GetPlayerMapPosition", map, "player")
		if pos and pos.GetXY then
			local okP, x, y = pcall(pos.GetXY, pos)
			if okP and num(x) and num(y) then info.x, info.y = math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10 end
		end
	end
	if not info.z then
		local z = NS.Call("GetRealZoneText")
		info.z = str(z) and clean(z) or nil
	end
	return key, info
end
local function scanMerchant()
	local v = vendorDB()
	local n = NS.Call("GetMerchantNumItems")
	if not v or type(n) ~= "number" then return end
	local key, info = merchantNpc()
	local ids, per = {}, {}
	for i = 1, n do
		local id, price, qty, avail, ext = NS.MerchantItem(i)
		-- nur normale Ware ohne Begrenzung (keine Abzeichen, keine begrenzten Rezepte)
		if id and ok(price) and not ext and (avail == -1 or avail == nil) then
			local each = price / math.max(1, type(qty) == "number" and qty or 1)
			-- der guenstigste gesehene Preis bleibt (mit Ruf billiger)
			if not ok(v[id]) or each < v[id] then v[id] = each end
			-- Handwerkswaren (Faeden, Phiolen, Gewuerze ...) und bekannte Haendler Reagenzien: Haendler merken
			local _, _, _, _, _, classID = NS.Call("C_Item.GetItemInfoInstant", id)
			if classID == nil then _, _, _, _, _, classID = NS.Call("GetItemInfoInstant", id) end
			if key and (classID == 7 or VENDOR_ITEMS[id]) then
				ids[#ids + 1] = id
				per[id] = each
			end
		end
	end
	-- Neues gleich an die Gilde (nur dieser Haendler)
	local new = key and NS.MergeVendor(key, info, ids)
	-- eigener Besuch: Preis bei diesem Haendler merken (die Gilde kennt nur, wer was verkauft)
	if key and NS.db and NS.db.vsell then
		for _, id in ipairs(ids) do
			local sv = NS.db.vsell[id]
			if sv and sv[key] then sv[key] = per[id] end
		end
	end
	if new and NS.QueueVendor then NS.QueueVendor(key) end
end
-- Haendler und seine Waren uebernehmen (eigener Besuch oder von der Gilde), true wenn etwas neu war
function NS.MergeVendor(key, info, ids)
	local db = NS.db
	if not db or not key or not info then return false end
	db.vnpc = db.vnpc or {}
	db.vsell = db.vsell or {}
	if not db.vnpc[key] then
		local c = 0
		for _ in pairs(db.vnpc) do c = c + 1 end
		if c >= 400 then return false end
	end
	local added = false
	for _, id in ipairs(ids or {}) do
		local s = db.vsell[id] or {}
		local cnt = 0
		for _ in pairs(s) do cnt = cnt + 1 end
		if not s[key] and cnt < 30 then
			s[key] = true
			db.vsell[id] = s
			added = true
		end
	end
	local o = db.vnpc[key]
	if added or (o and (o.n ~= info.n or o.z ~= info.z or o.x ~= info.x or o.y ~= info.y)) then
		db.vnpc[key] = { n = info.n, z = info.z, x = info.x or (o and o.x), y = info.y or (o and o.y), f = info.f or (o and o.f), m = info.m or (o and o.m) }
		added = true
	end
	return added
end
-- Haendler fuer ein Item: Liste { n, z, x, y, f, m }, eigene Fraktion und neutrale, ab 7 pro Gebiet nur einer
function NS.VendorsOf(itemID)
	local db = NS.db
	local s = db and db.vsell and db.vsell[itemID]
	if not s then return {} end
	local mine = NS.Call("UnitFactionGroup", "player")
	mine = str(mine) and mine:sub(1, 1) or nil
	local all = {}
	for key, p in pairs(s) do
		local i = db.vnpc and db.vnpc[key]
		if i and (not i.f or i.f == "N" or not mine or i.f == mine) then
			all[#all + 1] = { n = i.n, z = i.z, x = i.x, y = i.y, f = i.f, m = i.m, p = type(p) == "number" and p or nil }
		end
	end
	table.sort(all, function(a, b) return (a.z or "") .. (a.n or "") < (b.z or "") .. (b.n or "") end)
	-- der guenstigste bekannte bekommt cheap = true (bleibt auch bei vielen Haendlern in der Liste)
	local low
	for _, i in ipairs(all) do
		if i.p and (not low or i.p < low.p) then low = i end
	end
	if low then low.cheap = true end
	if #all <= 6 then return NS.NearSort(all) end
	-- viele: im eigenen Gebiet alle, sonst pro Gebiet einer
	local map = NS.Call("C_Map.GetBestMapForUnit", "player")
	local out, seen = {}, {}
	for _, i in ipairs(all) do
		local z = i.z or ""
		if (num(map) and i.m == map) or not seen[z] or i.cheap then
			seen[z] = true
			out[#out + 1] = i
		end
	end
	return NS.NearSort(out)
end
-- Liste von Orten (Haendler, Lehrer): wer im selben Gebiet steht, kommt zuerst, der naechste vorne und mit near = true.
-- Gibt Kopien zurueck, damit nichts in den gespeicherten Daten landet
function NS.NearSort(list)
	local map = NS.Call("C_Map.GetBestMapForUnit", "player")
	local px, py
	if num(map) then
		local pos = NS.Call("C_Map.GetPlayerMapPosition", map, "player")
		if pos and pos.GetXY then
			local okP, x, y = pcall(pos.GetXY, pos)
			if okP and num(x) and num(y) then px, py = x * 100, y * 100 end
		end
	end
	local out = {}
	for i, t in ipairs(list or {}) do
		local c = { n = t.n, z = t.z, x = t.x, y = t.y, f = t.f, m = t.m, p = t.p, cheap = t.cheap, o = i }
		if px and t.m == map and t.x and t.y then c.d = (t.x - px) ^ 2 + (t.y - py) ^ 2 end
		out[#out + 1] = c
	end
	table.sort(out, function(a, b)
		if (a.d ~= nil) ~= (b.d ~= nil) then return a.d ~= nil end
		if a.d and b.d and a.d ~= b.d then return a.d < b.d end
		return a.o < b.o
	end)
	if out[1] and out[1].d then out[1].near = true end
	return out
end
local merchEv = CreateFrame("Frame")
merchEv:RegisterEvent("MERCHANT_SHOW")
merchEv:RegisterEvent("MERCHANT_UPDATE")
merchEv:SetScript("OnEvent", function() pcall(scanMerchant) end)

-- Ware, die es auch beim Haendler gibt: lohnt sich das Auktionshaus wirklich? Der Scan kennt nur den tiefsten Preis und die
-- Menge vom ganzen Item. Oft sind nur ein paar wenige billig, und die sind schnell weg. Darum nur, wenn viel drin ist (eigener
-- Scan, hoechstens einen Tag alt) und der uebliche Preis der letzten 14 Tage auch unter dem vom Haendler liegt
local PLENTY = 50
local plentyCache = {}
function NS.AhWorth(id, vendor)
	local c = plentyCache[id]
	if c and c.v == vendor and GetTime() - c.at < 120 then return c.yes end
	local A, yes = Auctionator, false
	local db, api = A and A.Database, A and A.API and A.API.v1
	if type(db) == "table" and db.GetPriceHistory and api and api.GetAuctionAgeByItemID then
		local ok1, age = pcall(api.GetAuctionAgeByItemID, ADDON, id)
		local ok2, h = pcall(db.GetPriceHistory, db, tostring(id))
		local q = ok2 and type(h) == "table" and type(h[1]) == "table" and h[1].available
		local info = NS.HistInfo and NS.HistInfo(id)
		yes = ok1 and type(age) == "number" and age <= 1 and type(q) == "number" and q >= PLENTY
			and info ~= nil and info.goal ~= nil and info.goal < vendor
	end
	plentyCache[id] = { at = GetTime(), v = vendor, yes = yes }
	return yes
end
-- Preis in Kupfer, Name der Quelle, Alter in Tagen (wenn bekannt), Haendler (true oder "est" wenn geschaetzt)
function NS.Price(itemID)
	if not itemID or NS.db.opts.prices == false then return nil end
	local price, src, age
	for _, fn in ipairs(SOURCES[NS.db.opts.priceSource or "auto"] or SOURCES.auto) do
		price, src, age = fn(itemID)
		if price then break end
	end
	-- Preis aus der Gilde, wenn kein eigener da ist oder der geteilte neuer ist
	if NS.SharedPrice then
		-- der geteilte Stand ist immer der neueste bekannte (eigene neuere Scans landen dort auch)
		local gp, gage, gday = NS.SharedPrice(itemID)
		if gp and (not price or not age or gday >= math.floor(time() / 86400) - age) then
			if src == "Auctionator" and gp == price then age = gage
			else price, src, age = gp, L.PRICE_GUILD, gage end
		end
	end
	local v, est = NS.VendorPrice(itemID)
	if v and (not price or v <= price or not NS.AhWorth(itemID, v)) then return v, L.PRICE_VENDOR, nil, est or true end
	return price, src, age
end

-- Geldbetrag als Text mit Muenzen, ab einem Gold ohne Kupfer
function NS.Money(copper)
	copper = math.floor(copper or 0)
	if copper >= 10000 then copper = copper - copper % 100 end
	local s = NS.Call("C_CurrencyInfo.GetCoinTextureString", copper)
	if type(s) ~= "string" then s = NS.Call("GetCoinTextureString", copper) end
	if type(s) ~= "string" then s = NS.Call("GetMoneyString", copper) end
	if type(s) == "string" then return s end
	local g, si, c = math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100
	return (g > 0 and (g .. "g ") or "") .. si .. "s" .. (g == 0 and (" " .. c .. "c") or "")
end

------------------------------------------------------------
-- Tastenbelegung (Spielmenue, Tastaturbelegung, Addons)
------------------------------------------------------------
BINDING_HEADER_KEINEZEITGP = "Keine Zeit Guild Professions"
BINDING_NAME_KEINEZEITGP_TOGGLE = (GetLocale() == "deDE") and "Fenster öffnen oder schliessen" or "Open or close the window"
function KeineZeitGP_Toggle()
	if NS.ToggleProf then NS.ToggleProf() end
end

------------------------------------------------------------
-- Knopf am Berufsfenster des Spiels
------------------------------------------------------------
local profButton

-- sucht rechts am Berufsfenster die Symbolleiste eines anderen Addons und einzelne Knoepfe (zb WhatsTraining).
-- Gibt das unterste Symbol der Leiste zurueck und den obersten einzelnen Knopf
local function sideButtons(host)
	local right = host:GetRight()
	if not right then return nil end
	local found = {}
	local function look(depth, ...)
		for i = 1, select("#", ...) do
			local f = select(i, ...)
			if f ~= profButton and f.IsShown and f:IsShown() and f.GetLeft then
				local l, btm, w, h = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
				-- kleines, etwa quadratisches Feld direkt rechts neben dem Fenster
				if l and btm and w and h and l >= right - 6 and l <= right + 14 and w >= 24 and w <= 70 and h >= 24 and h <= 70 then
					found[#found + 1] = { f = f, bottom = btm, size = math.floor(w + 0.5) }
				elseif depth < 3 and f.GetChildren then
					-- die Symbole koennen in einem Behaelter stecken
					look(depth + 1, f:GetChildren())
				end
			end
		end
	end
	pcall(function() look(1, host:GetChildren()) end)
	if #found == 0 then return nil end
	for _, c in ipairs(found) do c.top = c.f:GetTop() or c.bottom end
	-- die Berufssymbole sind alle gleich gross: die haeufigste Groesse ist die Leiste,
	-- andere Knoepfe am Rand (zb ein Hilfe Knopf) zaehlen nicht dazu
	local count, bestSize, bestCount = {}, nil, 0
	for _, c in ipairs(found) do
		count[c.size] = (count[c.size] or 0) + 1
		if count[c.size] > bestCount then bestSize, bestCount = c.size, count[c.size] end
	end
	-- ein einzelner Knopf ist keine Leiste (zb "Was kann ich lernen?" von WhatsTraining)
	local isBar = bestCount >= 2
	local best, single
	for _, c in ipairs(found) do
		if isBar and c.size == bestSize then
			if not best or c.bottom < best.bottom then best = c end
		elseif not single or c.top > single.top then
			single = c
		end
	end
	return best and best.f, single and single.f
end

-- Fenster, an denen der Knopf haengen kann: Berufsbuch (Taste K) und das Fenster eines Berufs
local function hosts()
	return { _G.ProfessionsFrame, _G.TradeSkillFrame, _G.ProfessionsBookFrame }
end
local function shownHost()
	for _, h in ipairs(hosts()) do
		if h and h.IsShown and h:IsShown() then return h end
	end
	return nil
end

local function placeProfButton(host)
	local b = profButton
	if b:GetParent() ~= host then b:SetParent(host) end
	b:SetFrameStrata("HIGH")
	b:ClearAllPoints()
	local tab, single = sideButtons(host)
	-- so gross wie die Symbole der Leiste, sonst normal
	local size = tab and math.floor(tab:GetWidth() + 0.5) or 36
	b:SetSize(size, size)
	if single then
		-- einzelner Knopf (zb WhatsTraining): direkt darueber, mittig
		local barBottom = tab and tab:GetBottom()
		local top = single:GetTop() or 0
		if barBottom and barBottom < top + size + 8 then
			-- kein Platz zwischen Leiste und Knopf: daneben
			b:SetPoint("LEFT", single, "RIGHT", 4, 0)
		else
			b:SetPoint("BOTTOM", single, "TOP", 0, 4)
		end
	elseif tab then
		-- unten an die Symbolleiste anreihen
		b:SetPoint("TOPLEFT", tab, "BOTTOMLEFT", 0, -4)
	else
		-- nichts da: rechts unten neben das Fenster
		b:SetPoint("BOTTOMLEFT", host, "BOTTOMRIGHT", 3, 30)
	end
end

local function makeButton(host)
	local b = CreateFrame("Button", "KeineZeitGPProfButton", host)
	b:SetSize(36, 36)
	b:SetFrameStrata("HIGH")
	-- schlicht wie die Berufssymbole: Bild mit duennem dunklem Rand
	local border = b:CreateTexture(nil, "BACKGROUND")
	border:SetAllPoints()
	border:SetColorTexture(0, 0, 0, 1)
	local tex = b:CreateTexture(nil, "ARTWORK")
	tex:SetPoint("TOPLEFT", 1, -1)
	tex:SetPoint("BOTTOMRIGHT", -1, 1)
	tex:SetTexture(NS.ICON)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("TOPLEFT", 1, -1)
	hl:SetPoint("BOTTOMRIGHT", -1, 1)
	hl:SetColorTexture(1, 1, 1, 0.2)
	b:SetScript("OnClick", function()
		-- gleich beim gerade offenen Beruf aufmachen
		local base = NS.Call("C_TradeSkillUI.GetBaseProfessionInfo")
		local line = type(base) == "table" and base.professionID
		if NS.OpenAt then NS.OpenAt(type(line) == "number" and line > 0 and line or nil) end
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L.TITLE)
		GameTooltip:AddLine(L.PROF_BTN_TIP, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

local function attach(host)
	host = host or shownHost()
	local on = not (NS.db and NS.db.opts.profButton == false)
	if not profButton then
		if not on or not host then return end
		profButton = makeButton(host)
	end
	profButton:SetShown(on and host ~= nil)
	if on and host then placeProfButton(host) end
end
NS.AttachProfButton = function() pcall(attach) end

-- zweimal, weil die Symbolleiste des anderen Addons manchmal erst kurz danach erscheint
local function later(host)
	C_Timer.After(0.2, function() pcall(attach, host) end)
	C_Timer.After(1.0, function() pcall(attach, host) end)
end
local hooked = {}
local function hookHosts()
	for _, h in ipairs(hosts()) do
		if h and not hooked[h] and h.HookScript then
			hooked[h] = true
			h:HookScript("OnShow", function(self) later(self) end)
			-- geht ein Fenster zu und ein anderes ist noch offen, dorthin wechseln
			h:HookScript("OnHide", function()
				local other = shownHost()
				if other then later(other) end
			end)
			if h:IsShown() then later(h) end
		end
	end
end
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
pcall(ev.RegisterEvent, ev, "TRADE_SKILL_SHOW")
ev:SetScript("OnEvent", function(_, event)
	-- die Berufsfenster werden oft erst beim ersten Oeffnen geladen
	pcall(hookHosts)
	if event == "TRADE_SKILL_SHOW" then later(shownHost()) end
end)

------------------------------------------------------------
-- AH Preise mit der Gilde teilen
-- Geteilt werden eigene Auctionator Preise (die haben ein Scan Datum) fuer Rezepte der Gilde und ihre Reagenzien.
-- Gesendet wird nur, was neuer ist als der bekannte Stand, also nach einem eigenen AH Scan.
-- Beim Einloggen fragt man einmal nach, genau einer antwortet mit dem, was neuer ist.
------------------------------------------------------------
do
	local PREFIX = "KeineZeitPR"
	local MAXN, KEEP = 6000, 30
	local FRESH = 1440 -- geteilt wird nur, was hoechstens 24 Stunden alt ist (in Minuten)
	local comm
	local function today() return math.floor(time() / 86400) end
	-- Zeit in Minuten (so passt sie kurz in die Nachricht)
	local function nowMin() return math.floor(time() / 60) end
	local function on() return NS.db and NS.db.opts and NS.db.opts.prices ~= false and NS.db.opts.priceShare ~= false end
	local function store()
		NS.db.gprice = NS.db.gprice or {}
		return NS.db.gprice
	end
	local count = nil
	local function countOf()
		if not count then
			count = 0
			for _ in pairs(store()) do count = count + 1 end
		end
		return count
	end
	function NS.SharedPrices() return on() and next(store()) ~= nil end
	function NS.SharedPrice(itemID)
		if not on() then return nil end
		local e = store()[itemID]
		if not e then return nil end
		return e[1], math.max(0, nowMin() - e[2]) / 1440, math.floor(e[2] / 1440)
	end
	-- Alter als Text: Minuten, Stunden und Minuten, ab einem Tag Tage
	function NS.AgeText(days)
		local m = math.floor((days or 0) * 1440 + 0.5)
		if m < 60 then return L.AGE_MIN:format(m) end
		if m < 1440 then return L.AGE_HM:format(math.floor(m / 60), m % 60) end
		local d = math.floor(m / 1440)
		return d == 1 and L.AGE_1D or L.AGE_D:format(d)
	end

	-- welche Items zaehlen: Ergebnisse und Reagenzien aller Rezepte der Gilde (einmal pro Sitzung, in Portionen)
	local items, building, waiting = nil, false, {}
	local function buildItems(done)
		if items then return done(items) end
		waiting[#waiting + 1] = done
		if building then return end
		building = true
		local ids, seen = {}, {}
		local function addRecipe(id) if type(id) == "number" and not seen[id] then seen[id] = true ids[#ids + 1] = id end end
		for _, list in pairs(NS.db.all or {}) do for _, id in ipairs(list) do addRecipe(id) end end
		for _, c in pairs(NS.Chars and NS.Chars() or {}) do
			for _, p in pairs(c.profs or {}) do for _, id in ipairs(p.recipes or {}) do addRecipe(id) end end
		end
		local set, list, i = {}, {}, 1
		local function add(x) if type(x) == "number" and x > 0 and not set[x] then set[x] = true list[#list + 1] = x end end
		for _, item in pairs(NS.db.out or {}) do add(item) end
		-- alle Consumables, auch gekaufte, die keiner herstellt (Essen, Trank aus der Welt)
		for id in pairs(type(KeineZeitVerbrauch_Daten) == "table" and KeineZeitVerbrauch_Daten.items or {}) do add(id) end
		local function step()
			if InCombatLockdown() then C_Timer.After(5, step) return end
			for _ = 1, 60 do
				local id = ids[i]
				if not id then
					items, building = list, false
					local w = waiting
					waiting = {}
					for _, fn in ipairs(w) do pcall(fn, list) end
					return
				end
				i = i + 1
				local ok, mats, out = pcall(NS.RecipeMats, id)
				if ok then
					if type(mats) == "table" then for _, m in ipairs(mats) do add(m.id) end end
					add(out)
				end
			end
			C_Timer.After(0.05, step)
		end
		step()
	end

	local function enc(id, e) return NS.to36(id) .. ":" .. NS.to36(e[1]) .. ":" .. NS.to36(e[2]) end
	-- verschicken in Paketen, to = Name des Anfragenden oder leer
	-- whisper = nur an ihn: hat nur einer gefragt, brauchen es die anderen nicht
	-- eigene Antwort an alle: Anzahl Pakete und ab welchem Stand sie gilt
	local ownN, ownMin = 0, 0
	-- eine Antwort geht an alle: wer gefragt hat, bevor sie anfing, hat damit auch, was er braucht
	local lastP, startP = -1000, -1000
	local need, done = {}, {} -- wer gefragt hat -> ab welchem Stand, wann beantwortet
	local function send(ids, to, whisper)
		if not comm or #ids == 0 then return end
		local g, part = store(), {}
		local all, nr = to ~= "" and not whisper, 0
		-- wartet sie noch in der Schlange und ein anderer war schneller, faellt die eigene ganz weg
		local t0, drop = GetTime(), false
		local function other()
			if whisper then drop = drop or (done[to] or -1000) > t0 else drop = drop or startP > t0 end
			return drop
		end
		-- leer an alle: die Frage ist beantwortet
		if whisper then comm.Send("P", to .. "~", "GUILD", true) end
		local function flush()
			if #part > 0 then
				nr = nr + 1
				local late = to ~= "" and (nr == 1 and other or function() return drop end) or nil
				comm.Send("P", (to or "") .. "~" .. table.concat(part, ";"), whisper and "WHISPER" or "GUILD", false, whisper and to or nil, late, all and "P" .. nr or nil)
			end
			part = {}
		end
		local limit = nowMin() - FRESH
		for _, id in ipairs(ids) do
			local e = g[id]
			if e and e[2] >= limit then
				part[#part + 1] = enc(id, e)
				if #part >= 150 then flush() end
			end
		end
		flush()
		if all then ownN = nr end
	end

	-- neue Preise: Fenster nachziehen, auch den offenen Einkaufszettel
	local function fresh()
		NS.Changed()
		if NS.ShopRedraw then NS.ShopRedraw() end
	end
	-- eigene Auctionator Preise pruefen: was neuer ist als bekannt, merken und schicken
	-- seen: eigener Preis beim letzten Mal. Hat er sich geaendert, war das eben (auch wenn nur nach einem Item gesucht wurde).
	-- Solange das AH offen ist, wird gesammelt und erst danach in einem Rutsch verschickt
	local checking, again, ahOpen, seen, out, inOut = false, false, false, {}, {}, {}
	local function check()
		if checking then again = true return end
		if not on() or not IsInGuild() or InCombatLockdown() then return end
		local api = Auctionator and Auctionator.API and Auctionator.API.v1
		if not api or not api.GetAuctionAgeByItemID then return end
		checking = true
		buildItems(function(list)
			local g, t, i, new = store(), today(), 1, false
			local ah = NS.db.lastAH
			local ahDay = ah and math.floor(ah * 60 / 86400)
			local function step()
				if InCombatLockdown() then C_Timer.After(5, step) return end
				for _ = 1, 80 do
					local id = list[i]
					if not id then
						checking = false
						NS.db.ahChecked = ah
						if new then NS.Later("gprice", 0.3, fresh) end
						if #out > 0 and not ahOpen then
							send(out, "")
							out, inOut = {}, {}
						end
						if again then again = false C_Timer.After(1, check) end
						return
					end
					i = i + 1
					local p, _, age = fromAuctionator(id)
					if p and type(age) == "number" and age >= 0 and age < KEEP then
						local d, e = t - age, g[id]
						-- Zeitpunkt vom Scan: eben geaendert, sonst der letzte volle Scan an diesem Tag, sonst jetzt (heute) oder Tagesmitte
						local at = seen[id] and seen[id] ~= p and age == 0 and nowMin() or ahDay == d and ah or nil
						seen[id] = p
						local ts = at or (age == 0 and nowMin()) or (d * 1440 + 720)
						local eDay = e and math.floor(e[2] / 1440)
						if nowMin() - ts > FRESH then
							-- aelter als 24 Stunden: nicht teilen, nur fuer den eigenen Verlauf
							if NS.HistPut then NS.HistPut(id, d, p, true) end
						elseif not e or d > eDay or (d == eDay and at and at > e[2] and p ~= e[1]) then
							if not e then count = countOf() + 1 end
							g[id] = { p, ts }
							new = true
							if NS.HistPut then NS.HistPut(id, math.floor(ts / 1440), p) end
							-- Uhrzeit nur, wenn sie vom Scan stammt
							if NS.HistScan and at then NS.HistScan(id, ts, p, true) end
							if not inOut[id] then inOut[id] = true out[#out + 1] = id end
						elseif at and at > e[2] and NS.HistArchive and NS.HistArchive() then
							-- Preis gleich wie der aus der Gilde: nichts zu teilen, aber fuers Archiv ist es ein eigener Scan
							NS.HistScan(id, ts, p, true)
						end
					end
				end
				C_Timer.After(0.05, step)
			end
			step()
		end)
	end
	NS.PriceShareCheck = check
	NS.PriceItems = buildItems

	local pending, answered = {}, {}
	local function handler(kind, payload, sender)
		if not on() then return end
		if kind == "P" then
			local to, body = payload:match("^([^~]*)~(.*)$")
			if not body then return end
			if to ~= "" and body == "" then
				pending[to], done[to] = nil, GetTime()
			elseif to ~= "" and to ~= NS.Short(NS.Me()) then
				if GetTime() - lastP > 30 then startP = GetTime() end
				lastP = GetTime()
				pending[to] = nil
				for who, t in pairs(pending) do if t <= startP then pending[who] = nil end end
			end
			local g, t, n = store(), nowMin(), 0
			for a, b, c in body:gmatch("(%w+):(%w+):(%w+)") do
				local id, p, d = tonumber(a, 36), tonumber(b, 36), tonumber(c, 36)
				if id and p and d and id > 0 and id < 1000000 and p > 0 and p < 10000000000 and d >= t - FRESH and d <= t + 60 then
					local e = g[id]
					if not e then
						if countOf() < MAXN then
							g[id] = { p, d }
							if NS.HistPut then NS.HistPut(id, math.floor(d / 1440), p) NS.HistScan(id, d, p) end
							count = count + 1
							n = n + 1
						end
					elseif d > e[2] or (d == e[2] and p ~= e[1]) then
						g[id] = { p, d }
						if NS.HistPut then NS.HistPut(id, math.floor(d / 1440), p) NS.HistScan(id, d, p) end
						n = n + 1
					end
				end
			end
			if n > 0 then NS.Later("gprice", 3, fresh) end
		elseif kind == "Q" then
			-- Q: neuester Tag und Anzahl beim Anfragenden. Nur schicken, was neuer ist
			local a, b = payload:match("^(%w+)~(%w+)$")
			local maxDay, n = tonumber(a or "", 36), tonumber(b or "", 36)
			if not maxDay or not n then return end
			if answered[sender] and GetTime() - answered[sender] < 300 then return end
			local ids, limit = {}, nowMin() - FRESH
			for id, e in pairs(store()) do
				if e[2] >= limit and (n == 0 or e[2] > maxDay) then ids[#ids + 1] = id end
			end
			if #ids == 0 then return end
			-- die eigene Antwort steht noch in der Schlange und hat alles, was er braucht
			if maxDay >= ownMin and n > 0 and NS.CommHas(PREFIX, "P1") then return end
			pending[sender], need[sender] = GetTime(), n == 0 and 0 or maxDay
			-- etwas sammeln, damit eine Antwort fuer alle reicht, die gerade einloggen
			local asked = GetTime()
			local function answer()
				if not pending[sender] then return end
				if InCombatLockdown() or NS.InInstance() then
					if GetTime() - asked < 900 then C_Timer.After(60, answer) else pending[sender] = nil end
					return
				end
				-- die letzte laeuft noch: danach, dann fuer alle, die inzwischen gefragt haben
				if NS.CommHas(PREFIX, "P" .. ownN) then C_Timer.After(30, answer) return end
				local n, from = 0, need[sender]
				for who in pairs(pending) do
					n = n + 1
					from = math.min(from, need[who])
					answered[who] = GetTime()
					pending[who] = nil
				end
				local out, old = {}, nowMin() - FRESH
				for id, e in pairs(store()) do if e[2] >= old and e[2] > from then out[#out + 1] = id end end
				-- Versionen vor 1.7.5 nehmen gefluesterte Preise nicht an
				local v = NS.PeerVersion(sender)
				local alone = n == 1 and type(v) == "string" and v:match("^%d") and not NS.NewerVersion("1.7.5", v)
				if not alone then ownMin = from end
				send(out, sender, alone)
			end
			C_Timer.After(20 + math.random() * 40, answer)
		elseif NS.HistMsg then
			NS.HistMsg(kind, payload, sender)
		end
	end

	local function ask()
		if not on() or not comm or not IsInGuild() then return end
		local maxDay = 0
		for _, e in pairs(store()) do if e[2] > maxDay then maxDay = e[2] end end
		comm.Send("Q", NS.to36(maxDay) .. "~" .. NS.to36(countOf()), "GUILD", true)
	end

	-- Auctionator meldet jeden fertigen Scan und jede Suche. lastAH ist nur ein voller Scan, sonst bekaemen Preise von heute
	-- frueh eine neue Uhrzeit und wuerden neuere aus der Gilde ueberschreiben. Ohne Meldung gilt wie bisher das Ende vom AH Besuch
	local tells, full = false, nil
	local function fullScan()
		local v = type(AUCTIONATOR_SAVEDVARS) == "table" and AUCTIONATOR_SAVEDVARS or {}
		return math.max(tonumber(v.TimeOfLastBrowseScan) or 0, tonumber(v.TimeOfLastReplicateScan) or 0)
	end
	local function scanned()
		if not NS.db then return end
		local f = fullScan()
		if f ~= full then full, NS.db.lastAH = f, nowMin() end
		NS.Later("ahscan", 1, check)
	end

	local pev = CreateFrame("Frame")
	pev:RegisterEvent("PLAYER_LOGIN")
	pcall(pev.RegisterEvent, pev, "AUCTION_HOUSE_SHOW")
	pcall(pev.RegisterEvent, pev, "AUCTION_HOUSE_CLOSED")
	pev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_LOGIN" then
			if NS.NewComm then comm = NS.NewComm(PREFIX, handler, { whisper = true }) end
			NS.HistComm, NS.HistOn = comm, on
			local api = Auctionator and Auctionator.API and Auctionator.API.v1
			full = fullScan()
			tells = api and api.RegisterForDBUpdate and pcall(api.RegisterForDBUpdate, ADDON, scanned) or false
			-- alte Preise weg
			C_Timer.After(20, function()
				if not NS.db then return end
				local g, t = store(), today()
				for id, e in pairs(g) do
					if type(e) ~= "table" or not e[2] or e[2] <= (t - KEEP) * 1440 then g[id] = nil end
				end
				count = nil
			end)
			C_Timer.After(60, ask)
			C_Timer.After(180, check)
			C_Timer.NewTicker(600, check)
		elseif event == "AUCTION_HOUSE_SHOW" then
			ahOpen = true
		else
			-- nach dem AH: kurz warten, bis Auctionator fertig gespeichert hat, dann verschicken
			-- ein abgebrochener Scan zaehlt nicht
			ahOpen, full = false, fullScan()
			if NS.db and not tells then NS.db.lastAH = nowMin() end
			C_Timer.After(5, check)
		end
	end)
end
