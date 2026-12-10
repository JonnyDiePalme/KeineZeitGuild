-- Keine Zeit Guild Professions: AH Preise aus anderen Addons lesen, Tastenbelegung, Knopf am Berufsfenster
-- Reihenfolge der Preise: Auctionator, Auctioneer, dann TSM. Preise bleiben auf dem eigenen Rechner.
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
-- (Magieerfuellte Phiole: 5 Stueck fuer 2 Gold, verkauft wird sie fuer 15 Silber)
local VENDOR_KNOWN = { [18256] = 4000 }
local function vendorDB()
	if not NS.db then return nil end
	NS.db.vendor = NS.db.vendor or {}
	return NS.db.vendor
end
-- Preis beim Haendler, dazu "est" wenn nur geschaetzt
function NS.VendorPrice(itemID)
	local v = vendorDB()
	if v and ok(v[itemID]) then return v[itemID] end
	-- die Tools lernen auch Haendler Preise
	local t = KeineZeitGuildToolsDB and KeineZeitGuildToolsDB.vendor
	if type(t) == "table" and ok(t[itemID]) then return t[itemID] end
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
local function scanMerchant()
	local v = vendorDB()
	local n = NS.Call("GetMerchantNumItems")
	if not v or type(n) ~= "number" then return end
	for i = 1, n do
		local id, price, qty, avail, ext = NS.MerchantItem(i)
		-- nur normale Ware ohne Begrenzung (keine Abzeichen, keine begrenzten Rezepte)
		if id and ok(price) and not ext and (avail == -1 or avail == nil) then
			v[id] = price / math.max(1, type(qty) == "number" and qty or 1)
		end
	end
end
local merchEv = CreateFrame("Frame")
merchEv:RegisterEvent("MERCHANT_SHOW")
merchEv:RegisterEvent("MERCHANT_UPDATE")
merchEv:SetScript("OnEvent", function() pcall(scanMerchant) end)

-- Preis in Kupfer, Name der Quelle, Alter in Tagen (wenn bekannt), Haendler (true oder "est" wenn geschaetzt)
function NS.Price(itemID)
	if not itemID or NS.db.opts.prices == false then return nil end
	local price, src, age
	for _, fn in ipairs(SOURCES[NS.db.opts.priceSource or "auto"] or SOURCES.auto) do
		price, src, age = fn(itemID)
		if price then break end
	end
	local v, est = NS.VendorPrice(itemID)
	if v and (not price or v <= price) then return v, L.PRICE_VENDOR, nil, est or true end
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
