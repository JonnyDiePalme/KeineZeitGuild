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

-- Preis in Kupfer, Name der Quelle, Alter in Tagen (wenn bekannt)
function NS.Price(itemID)
	if not itemID or NS.db.opts.prices == false then return nil end
	for _, fn in ipairs(SOURCES[NS.db.opts.priceSource or "auto"] or SOURCES.auto) do
		local price, src, age = fn(itemID)
		if price then return price, src, age end
	end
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

-- sucht die Symbolleiste rechts am Berufsfenster (von einem anderen Addon) und gibt das unterste Symbol zurueck
local function lowestSideTab(host)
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
	-- die Berufssymbole sind alle gleich gross: die haeufigste Groesse ist die Leiste,
	-- andere Knoepfe am Rand (zb ein Hilfe Knopf) zaehlen nicht dazu
	local count, bestSize, bestCount = {}, nil, 0
	for _, c in ipairs(found) do
		count[c.size] = (count[c.size] or 0) + 1
		if count[c.size] > bestCount then bestSize, bestCount = c.size, count[c.size] end
	end
	local best
	for _, c in ipairs(found) do
		if c.size == bestSize and (not best or c.bottom < best.bottom) then best = c end
	end
	return best and best.f
end

local function placeProfButton(host)
	local b = profButton
	b:ClearAllPoints()
	local tab = lowestSideTab(host)
	if tab then
		-- unten an die Symbolleiste anreihen, gleich gross wie die Symbole
		b:SetSize(tab:GetWidth(), tab:GetHeight())
		b:SetPoint("TOPLEFT", tab, "BOTTOMLEFT", 0, -4)
	else
		-- keine Symbolleiste da: rechts oben neben das Fenster
		b:SetSize(36, 36)
		b:SetPoint("TOPLEFT", host, "TOPRIGHT", 3, -30)
	end
end

local function attach()
	local host = _G.ProfessionsFrame or _G.TradeSkillFrame
	if not host then return end
	if profButton then
		profButton:SetShown(NS.db.opts.profButton ~= false)
		if profButton:IsShown() then placeProfButton(host) end
		return
	end
	if NS.db and NS.db.opts.profButton == false then return end
	local b = CreateFrame("Button", "KeineZeitGPProfButton", host)
	b:SetSize(36, 36)
	b:SetFrameStrata("HIGH")
	local tex = b:CreateTexture(nil, "ARTWORK")
	tex:SetAllPoints()
	tex:SetTexture(NS.ICON)
	local border = b:CreateTexture(nil, "BACKGROUND")
	border:SetPoint("TOPLEFT", -1, 1)
	border:SetPoint("BOTTOMRIGHT", 1, -1)
	border:SetColorTexture(0.77, 0.12, 0.23, 1)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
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
	profButton = b
	placeProfButton(host)
end
NS.AttachProfButton = attach

local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "TRADE_SKILL_SHOW")
ev:SetScript("OnEvent", function()
	-- zweimal, weil die Symbolleiste des anderen Addons manchmal erst kurz danach erscheint
	C_Timer.After(0.2, function() pcall(attach) end)
	C_Timer.After(1.0, function() pcall(attach) end)
end)
