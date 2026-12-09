-- Keine Zeit Guild Professions: Einkaufszettel. Rezepte draufpacken, Material zusammenrechnen, Kosten, an Auctionator.
-- Der Zettel gilt pro Char und ist nach dem Ausloggen leer. Gemerkte Eintraege bleiben gespeichert und gelten fuer alle Chars.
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
-- Zettel dieses Chars (bleibt bei /reload, wird beim neuen Einloggen geleert)
local function charList()
	if not NS.db then return {} end
	NS.db.shopChar = NS.db.shopChar or {}
	local k = me()
	NS.db.shopChar[k] = NS.db.shopChar[k] or {}
	return NS.db.shopChar[k]
end
-- gemerkte Eintraege: fuer alle Chars
local function keptList()
	if not NS.db then return {} end
	NS.db.shopKeep = NS.db.shopKeep or {}
	return NS.db.shopKeep
end
-- alle Eintraege: gemerkte zuerst
local function entries()
	local out = {}
	for _, e in ipairs(keptList()) do out[#out + 1] = { e = e, keep = true } end
	for _, e in ipairs(charList()) do out[#out + 1] = { e = e, keep = false } end
	return out
end
local function find(rid)
	for i, e in ipairs(keptList()) do
		if e.rid == rid then return e, keptList(), i end
	end
	for i, e in ipairs(charList()) do
		if e.rid == rid then return e, charList(), i end
	end
end
function NS.ShopCount()
	return #keptList() + #charList()
end

local draw -- kommt weiter unten
local function changed()
	if draw then draw() end
	if NS.Refresh then NS.Refresh() end
end

function NS.ShopAdd(rid, n)
	if not rid then return end
	n = math.max(1, math.min(999, n or 1))
	local e = find(rid)
	if e then
		e.n = math.min(999, (e.n or 0) + n)
	else
		local l = charList()
		l[#l + 1] = { rid = rid, n = n }
	end
	if NS.ShowShop then NS.ShowShop() end
	changed()
end
local function setCount(rid, n)
	local e, list, i = find(rid)
	if not e then return end
	if n <= 0 then table.remove(list, i) else e.n = math.min(999, n) end
	changed()
end
local function remove(rid)
	local _, list, i = find(rid)
	if list then table.remove(list, i) end
	changed()
end
-- merken: zwischen Char Zettel und gemerkten Eintraegen verschieben
local function toggleKeep(rid)
	local e, list, i = find(rid)
	if not e then return end
	table.remove(list, i)
	if list == keptList() then
		local l = charList()
		l[#l + 1] = e
	else
		local l = keptList()
		l[#l + 1] = e
	end
	changed()
end

------------------------------------------------------------
-- Material zusammenrechnen
------------------------------------------------------------
local function plan()
	local out = { mats = {}, order = {}, total = 0, noPrice = 0 }
	for _, x in ipairs(entries()) do
		local mats = NS.RecipeMats(x.e.rid)
		for _, m in ipairs(mats or {}) do
			local t = out.mats[m.id]
			if not t then
				t = { id = m.id, need = 0 }
				out.mats[m.id] = t
				out.order[#out.order + 1] = m.id
			end
			t.need = t.need + m.count * (x.e.n or 1)
		end
	end
	for _, id in ipairs(out.order) do
		local t = out.mats[id]
		local bags, bank = NS.Stock(id)
		t.bags, t.bank = bags or 0, bank or 0
		t.guild = NS.GuildStock and NS.GuildStock(id) or nil
		t.buy = math.max(0, t.need - t.bags - t.bank)
		local p, _, _, vend = NS.Price(id)
		t.price, t.vendor = p, vend
		if t.buy > 0 then
			if p then out.total = out.total + p * t.buy else out.noPrice = out.noPrice + 1 end
		end
	end
	-- was noch fehlt zuerst, dann nach Name
	table.sort(out.order, function(a, b)
		local x, y = out.mats[a], out.mats[b]
		if (x.buy > 0) ~= (y.buy > 0) then return x.buy > 0 end
		local na = NS.Call("C_Item.GetItemNameByID", a) or ""
		local nb = NS.Call("C_Item.GetItemNameByID", b) or ""
		return tostring(na) < tostring(nb)
	end)
	return out
end

------------------------------------------------------------
-- An Auctionator: was noch fehlt, ohne Haendler Ware
------------------------------------------------------------
local function toAuctionator()
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not (api and api.CreateShoppingList and api.ConvertToSearchString) then
		print(NS.CHAT_PROF .. L.SHOP_NO_AUCT)
		return
	end
	local p = plan()
	local terms = {}
	for _, id in ipairs(p.order) do
		local t = p.mats[id]
		if t.buy > 0 and not t.vendor then
			local name = NS.Call("C_Item.GetItemNameByID", id)
			if type(name) == "string" and not NS.Secret(name) then
				local ok, s = pcall(api.ConvertToSearchString, "KeineZeitGuildProfessions", { searchString = name, isExact = true, quantity = t.buy })
				if ok and type(s) == "string" then terms[#terms + 1] = s end
			end
		end
	end
	if #terms == 0 then
		print(NS.CHAT_PROF .. L.SHOP_NOTHING)
		return
	end
	local ok, err = pcall(api.CreateShoppingList, "KeineZeitGuildProfessions", L.SHOP_LIST_NAME, terms)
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
auct:SetScript("OnClick", toAuctionator)
auct:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.SHOP_AUCT_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
auct:SetScript("OnLeave", function() GameTooltip:Hide() end)
local grip = CreateFrame("Button", nil, shop)
grip:SetSize(14, 14)
grip:SetPoint("BOTTOMRIGHT", -2, 2)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetScript("OnMouseDown", function() shop:StartSizing("BOTTOMRIGHT") end)
grip:SetScript("OnMouseUp", savePos)
local area = CreateFrame("Frame", nil, shop)
area:SetPoint("TOPLEFT", 2, -28)
area:SetPoint("BOTTOMRIGHT", -2, 40)
local list = NS.MakeList(area, 34, true)
local foot = shop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
foot:SetPoint("BOTTOMLEFT", 10, 22)
foot:SetPoint("RIGHT", -20, 0)
foot:SetJustifyH("LEFT")
foot:SetWordWrap(false)
local foot2 = shop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot2:SetPoint("BOTTOMLEFT", 10, 6)
foot2:SetPoint("RIGHT", -20, 0)
foot2:SetJustifyH("LEFT")
foot2:SetWordWrap(false)

local function itemName(id)
	local n = NS.Call("C_Item.GetItemNameByID", id)
	if type(n) ~= "string" or n == "" or NS.Secret(n) then
		NS.Call("C_Item.RequestLoadItemDataByID", id)
		return "Item " .. id
	end
	return n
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
local function bagIds()
	local out = {}
	for b = 0, (NUM_BAG_SLOTS or 4) do out[#out + 1] = b end
	return out
end
local function bankIds()
	local out = { BANK_CONTAINER or -1 }
	local first, last
	if Enum and Enum.BagIndex and Enum.BagIndex.BankBag_1 then
		first = Enum.BagIndex.BankBag_1
		last = first + (NUM_BANKBAGSLOTS or 7) - 1
	else
		first = (NUM_BAG_SLOTS or 4) + 1
		last = first + (NUM_BANKBAGSLOTS or 6) - 1
	end
	for b = first, last do out[#out + 1] = b end
	return out
end
-- was fehlt in den Taschen und liegt in der Bank: id -> Anzahl
local function bankWants()
	local p = plan()
	local out, any = {}, false
	for _, id in ipairs(p.order) do
		local t = p.mats[id]
		local want = t.need - t.bags
		if want > 0 and t.bank > 0 then
			out[id] = math.min(want, t.bank)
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
local bankBtn = NS.MakeButton(shop, 120, 20)
bankBtn:SetPoint("RIGHT", auct, "LEFT", -4, 0)
bankBtn:SetScript("OnClick", fromBank)
bankBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.SHOP_BANK_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
bankBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
bankBtn:Hide()

------------------------------------------------------------
-- Herstellen: erst den Beruf oeffnen, ist er offen, stellt der gleiche Knopf her
------------------------------------------------------------
local function canCraft(rid, line)
	if not line or not NS.WhoIndex then return false end
	local ok, idx = pcall(NS.WhoIndex, line)
	local who = ok and idx and idx[rid]
	local mine = NS.Short and NS.Short(me()) or me()
	for _, n in ipairs(who or {}) do
		if n == me() or (NS.Short and NS.Short(n) == mine) then return true end
	end
	return false
end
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

local function rowButton(r, key, w, text)
	r.xb = r.xb or {}
	local b = r.xb[key]
	if not b then
		b = NS.MakeButton(r, w, 18)
		r.xb[key] = b
	end
	b:SetText(text)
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

draw = function()
	if not shop:IsShown() then return end
	title:SetText(L.SHOP_TITLE)
	auct:SetText(L.SHOP_AUCT)
	bankBtn:SetText(L.SHOP_BANK)
	local _, anyBank = bankWants()
	bankBtn:SetShown(bankOpen and anyBank)
	local ents = entries()
	local p = plan()
	local rows = {}
	if #ents > 0 then
		rows[#rows + 1] = { kind = "head", text = L.SHOP_RECIPES }
		for _, x in ipairs(ents) do rows[#rows + 1] = { kind = "rec", x = x } end
		if #p.order > 0 then
			rows[#rows + 1] = { kind = "head", text = L.SHOP_MATS }
			for _, id in ipairs(p.order) do rows[#rows + 1] = { kind = "mat", t = p.mats[id] } end
		end
	end
	list:Set(#rows, function(r, i)
		local d = rows[i]
		if d.kind == "head" then
			r.hasIcon = false
			r.two = false
			r.h = 22
			r.text:SetText(d.text)
			r.text:SetTextColor(1, 0.82, 0)
		elseif d.kind == "rec" then
			local e = d.x.e
			local name, icon, link, quality = NS.RecipeInfo(e.rid)
			local q = QUALITY[quality or 1] or QUALITY[1]
			r.icon:SetTexture(icon)
			r.text:SetText(name)
			r.text:SetTextColor(q[1], q[2], q[3])
			local line = NS.LineOf and NS.LineOf(e.rid)
			r.sub:SetText(L.SHOP_CRAFTS:format(e.n or 1) .. (line and ("  |cff808080" .. NS.ProfName(line) .. "|r") or ""))
			-- rechts: weniger, mehr, merken, weg
			local del = rowButton(r, "del", 20, "x")
			del:SetPoint("RIGHT", -4, 0)
			del:SetScript("OnClick", function() remove(e.rid) end)
			btnTip(del, L.SHOP_REMOVE)
			local keep = rowToggle(r, "keep", 74)
			keep:SetPoint("RIGHT", del, "LEFT", -4, 0)
			keep:SetText(d.x.keep and L.SHOP_KEPT or L.SHOP_KEEP)
			keep:SetActive(d.x.keep)
			keep:SetScript("OnClick", function() toggleKeep(e.rid) end)
			btnTip(keep, L.SHOP_KEEP_TIP)
			local plus = rowButton(r, "plus", 20, "+")
			plus:SetPoint("RIGHT", keep, "LEFT", -6, 0)
			plus:SetScript("OnClick", function() setCount(e.rid, (e.n or 1) + 1) end)
			local minus = rowButton(r, "minus", 20, "-")
			minus:SetPoint("RIGHT", plus, "LEFT", -2, 0)
			minus:SetScript("OnClick", function() setCount(e.rid, (e.n or 1) - 1) end)
			r.rightPad = 150
			-- selbst herstellen, wenn ich das Rezept kann
			if canCraft(e.rid, line) then
				local open = profOpen(line)
				local cb = rowButton(r, "craft", 84, open and L.SHOP_CRAFT or L.SHOP_CRAFT_OPEN)
				cb:SetPoint("RIGHT", minus, "LEFT", -6, 0)
				cb:SetScript("OnClick", function() craftClick(e.rid, line, e.n or 1) end)
				btnTip(cb, open and L.SHOP_CRAFT_TIP:format(e.n or 1) or L.SHOP_CRAFT_OPEN_TIP)
				r.rightPad = 240
			elseif r.xb and r.xb.craft then
				r.xb.craft:Hide()
			end
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				if link then pcall(GameTooltip.SetHyperlink, GameTooltip, link) else pcall(GameTooltip.SetSpellByID, GameTooltip, e.rid) end
				GameTooltip:AddLine(d.x.keep and L.SHOP_KEPT_INFO or L.SHOP_CHAR_INFO, 0.6, 0.8, 1, true)
				GameTooltip:Show()
			end)
			-- Klick: im Berufe Fenster zum Rezept
			r:SetScript("OnClick", function()
				if line and NS.ShowTab then
					NS.ShowTab("search", line, e.rid)
					if NS.Open then NS.Open("prof") end
				end
			end)
		else
			local t = d.t
			local name = itemName(t.id)
			r.icon:SetTexture(NS.Call("C_Item.GetItemIconByID", t.id) or 134400)
			local mq = NS.Call("C_Item.GetItemQualityByID", t.id)
			local q = QUALITY[type(mq) == "number" and mq or 1] or QUALITY[1]
			r.text:SetText(t.need .. "x " .. name)
			r.text:SetTextColor(q[1], q[2], q[3])
			local stock = L.SHOP_STOCK:format(t.bags, t.bank) .. (t.guild and t.guild > 0 and L.SHOP_GUILD:format(t.guild) or "")
			r.sub:SetText(stock)
			if t.buy > 0 then
				r.right:SetText(L.SHOP_BUY:format(t.buy))
				r.right:SetTextColor(1, 0.4, 0.4)
				if t.price then
					r.price:SetText(NS.Money(t.price * t.buy) .. (t.vendor and " |cffd0b070H|r" or ""))
				end
			else
				r.right:SetText(L.SHOP_OK)
				r.right:SetTextColor(0.3, 1, 0.3)
			end
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				pcall(GameTooltip.SetItemByID, GameTooltip, t.id)
				if t.price then
					GameTooltip:AddLine((t.vendor and (t.vendor == "est" and L.COST_VENDOR_EST or L.COST_VENDOR) or L.COST_EACH):format(NS.Money(t.price)), 1, 1, 1)
				end
				GameTooltip:Show()
			end)
		end
	end, L.SHOP_EMPTY)
	if #ents == 0 then
		foot:SetText("")
		foot2:SetText("")
	else
		foot:SetText(p.total > 0 and L.SHOP_TOTAL:format(NS.Money(p.total)) or L.SHOP_ALL)
		foot2:SetText((p.noPrice > 0 and (L.SHOP_NOPRICE:format(p.noPrice) .. "   ") or "") .. L.SHOP_FOOT)
	end
end
NS.DrawShop = draw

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
	if not e then
		-- Rezept und Zauber haben nicht immer dieselbe Nummer: ueber den Namen
		local sn = plain(NS.Call("C_Spell.GetSpellName", spellID) or NS.Call("GetSpellInfo", spellID))
		if not sn then return end
		for _, x in ipairs(entries()) do
			if plain((NS.RecipeInfo(x.e.rid))) == sn then
				e = x.e
				break
			end
		end
	end
	if e then setCount(e.rid, (e.n or 1) - 1) end
end
local pending
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("BANKFRAME_OPENED")
ev:RegisterEvent("BANKFRAME_CLOSED")
pcall(ev.RegisterEvent, ev, "TRADE_SKILL_SHOW")
pcall(ev.RegisterEvent, ev, "TRADE_SKILL_CLOSE")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
ev:SetScript("OnEvent", function(_, event, a1, a2, a3)
	if event == "PLAYER_ENTERING_WORLD" then
		-- neu eingeloggt (nicht nur /reload): der Zettel dieses Chars faengt leer an
		if a1 == true and NS.db then
			NS.db.shopChar = NS.db.shopChar or {}
			NS.db.shopChar[me()] = {}
		end
		return
	end
	if event == "BANKFRAME_OPENED" then bankOpen = true end
	if event == "BANKFRAME_CLOSED" then bankOpen = false end
	if event == "UNIT_SPELLCAST_SUCCEEDED" then
		if a1 == "player" and NS.ShopCount() > 0 then pcall(crafted, a3) end
		return
	end
	-- Bestand oder Namen geaendert: gebuendelt neu zeichnen
	if not shop:IsShown() or pending then return end
	pending = true
	C_Timer.After(0.5, function()
		pending = nil
		draw()
	end)
end)
