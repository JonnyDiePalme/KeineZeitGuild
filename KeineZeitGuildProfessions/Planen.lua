-- Keine Zeit Guild Professions: Einkauf planen, vierter Reiter im Einkaufszettel. Was ist am guenstigsten (fertig,
-- Zwischenprodukt oder Material), und wann kauft man was. Rechenweg wie auf der Webseite, er steht in
-- "Keine Zeit Abgleich Addon Webseite". Gerechnet wird in Shop.lua (NS.ShopCalc), hier werden nur die Tage verteilt.
-- Text und Auctionator Listen macht KeineZeitGuildTools (Einkauf.lua)
local NS = KeineZeitGuild
if not NS or not NS.ShopParts then return end
local L = NS.L
local shop = NS.ShopParts().shop
local WAIT = 1.05  -- erst ab 5 Prozent ueber dem Ziel lohnt sich das Warten
local TRIP = 1000  -- ein eigener Tag im Auktionshaus lohnt sich erst, wenn er zusammen 10 Silber spart
local cur = {}    -- was gerade im Reiter steht, wie im Text: { id, n, t, d, p, h }

local function week() return NS.db.planNow ~= true end
local function guild() return NS.db.planNoGuild ~= true end
-- Tag in n Tagen: Wochentag 0 = Sonntag, Datum als Zahl, Text "Mittwoch 30.12."
local function dayIn(n)
	local h = date("*t")
	local d = date("*t", time({ year = h.year, month = h.month, day = h.day + n, hour = 12 }))
	local wd = d.wday - 1
	return wd, d.year * 10000 + d.month * 100 + d.day, ("%s %02d.%02d."):format(L["EK_D" .. (wd == 0 and 7 or wd)] or "", d.day, d.month)
end
-- in wie vielen Tagen: guenstigster Tag vom Item, sonst vom ganzen Auktionshaus. nil = kein bestimmter Tag
local function daysTo(info)
	local wd = info.wd or NS.HistWeekday()
	local today = dayIn(0)
	if not wd or wd == today then return nil end
	return (wd - today + 7) % 7
end

-- der ganze Plan: days = { { n = Tage bis dahin oder nil, l = Items }, ... }, vendor, none, craft, sum, full
function NS.PlanCalc()
	local p, cost, ents = NS.ShopCalc({ week = week(), guild = guild() })
	if not p then return nil end
	local out = { days = {}, vendor = {}, none = {}, craft = {}, sum = 0, full = 0, wait = false }
	local by = {}
	local function put(key, n, x)
		if not by[key] then
			by[key] = { n = n, l = {} }
			out.days[#out.days + 1] = by[key]
		end
		table.insert(by[key].l, x)
	end
	local late, save = {}, {} -- was warten soll, und was jeder Tag zusammen spart (99 = kein bestimmter)
	for _, id in ipairs(p.order) do
		local t = p.mats[id]
		if t.buy > 0 then
			local info = not t.vendor and NS.HistInfo(id) or nil
			local x = { id = id, n = t.buy, p = t.price, info = info, goal = info and info.goal, make = t.planMake }
			if not t.price then
				out.none[#out.none + 1] = x
			elseif t.vendor then
				out.vendor[#out.vendor + 1] = x
				out.sum = out.sum + t.price * t.buy
			elseif week() and x.goal and t.price > x.goal * WAIT then
				x.day = daysTo(info)
				late[#late + 1] = x
			else
				put(0, 0, x)
				out.sum = out.sum + t.price * t.buy
			end
		end
	end
	for _, x in ipairs(late) do save[x.day or 99] = (save[x.day or 99] or 0) + (x.p - x.goal) * x.n end
	for _, x in ipairs(late) do
		local n = x.day
		if save[n or 99] >= TRIP then
			x.wait, out.wait = true, true
			out.sum = out.sum + x.goal * x.n
		else
			-- lohnt sich nicht extra: mit zum naechstgelegenen Tag, an dem man sowieso einkauft, sonst heute.
			-- Der Preis kann an dem Tag anders sein, darum zaehlt der von jetzt
			local own = n or 0
			n = 0
			for d = 1, 6 do
				if (save[d] or 0) >= TRIP and (n == 0 or math.abs(d - own) < math.abs(n - own)) then n = d end
			end
			out.sum = out.sum + x.p * x.n
		end
		put(n or 99, n, x)
	end
	table.sort(out.days, function(a, b) return (a.n or 99) < (b.n or 99) end)
	-- herstellen, von unten nach oben
	for _, st in ipairs(p.steps) do
		out.craft[#out.craft + 1] = { id = st.item, n = p.mats[st.item].make, depth = st.depth, who = st.who, mine = true, buy = p.mats[st.item].planBuy }
	end
	for _, id in ipairs(p.order) do
		local t = p.mats[id]
		if (t.gmk or 0) > 0 then out.craft[#out.craft + 1] = { id = id, n = t.gmk, depth = t.depth, rid = t.grid, buy = t.planBuy } end
	end
	for _, x in ipairs(p.crafts or {}) do out.craft[#out.craft + 1] = { id = x.id, n = x.n, depth = 0, rid = x.rid } end
	for _, it in ipairs(p.cons) do
		if it.isMake then
			local rid = NS.RecipeFor(it.id)
			out.craft[#out.craft + 1] = { id = it.id, n = it.makeN * math.max(1, it.rec.per or 1), depth = 0, rid = rid }
		end
	end
	table.sort(out.craft, function(a, b)
		if a.depth ~= b.depth then return a.depth > b.depth end
		return (a.id or 0) < (b.id or 0)
	end)
	-- Vergleich: alles heute fertig kaufen. Was es fertig nicht gibt, zaehlt mit seinem Material
	for _, x in ipairs(ents) do
		local mats, item, qMin = NS.RecipeMats(x.e.rid)
		local n = p.prod[x.e.rid] and p.prod[x.e.rid].crafts or x.e.n or 1
		local pr = item and NS.Price(item)
		if pr then
			out.full = out.full + pr * n * math.max(1, tonumber(qMin) or 1)
		else
			for _, m in ipairs(mats) do out.full = out.full + (cost[m.id] or 0) * m.count * n end
		end
	end
	for _, it in ipairs(p.cons) do out.full = out.full + (NS.Price(it.id) or cost[it.id] or 0) * it.miss end
	return out
end

-- wie im Text fuer die Webseite. Hoechstpreis: 5 Prozent ueber dem Preis im Plan (Wunsch Sascha 28.12.2026)
local EXTRA = 1.05
local function entriesOf(pl)
	local out = {}
	local function iso(wd) return wd == 0 and 7 or wd end
	local wd0, d0 = dayIn(0)
	for _, g in ipairs(pl.days) do
		local t, d = 0, nil
		if g.n then
			local wd
			wd, d = dayIn(g.n)
			t = iso(wd)
		end
		for _, x in ipairs(g.l) do
			out[#out + 1] = { id = x.id, n = x.n, t = t, d = d, p = math.floor((x.wait and x.goal or x.p) * EXTRA + 0.5) }
		end
	end
	for _, x in ipairs(pl.none) do out[#out + 1] = { id = x.id, n = x.n, t = 0 } end
	for _, x in ipairs(pl.vendor) do out[#out + 1] = { id = x.id, n = x.n, t = iso(wd0), d = d0, p = math.floor(x.p + 0.5), h = true } end
	return out
end

local P = {}
NS.Planen = P
function P.Rows()
	local rows = {}
	local pl = NS.PlanCalc()
	cur = pl and entriesOf(pl) or {}
	if not pl then return rows end
	local fold = NS.db.shopFold or {}
	local function part(key, text, l, right, more)
		if #l == 0 then return end
		rows[#rows + 1] = { kind = "head", text = text, fold = "pl" .. key, n = #l, right = right }
		if fold["pl" .. key] then return end
		for _, x in ipairs(l) do rows[#rows + 1] = { kind = "plan", x = x, part = more or key } end
	end
	local function sum(l)
		local s = 0
		for _, x in ipairs(l) do s = s + (x.wait and x.goal or x.p) * x.n end
		return s
	end
	for _, g in ipairs(pl.days) do
		local _, _, name = dayIn(g.n or 0)
		local text = not g.n and L.EK_ANY or g.n == 0 and L.PLAN_TODAY:format(name) or g.n == 1 and L.PLAN_DAY1:format(name) or L.PLAN_DAY:format(name, g.n)
		part("d" .. (g.n or "x"), text, g.l, (g.n == 0 and "" or "ca. ") .. NS.Money(sum(g.l)), "buy")
	end
	part("vendor", L.PLAN_VENDOR, pl.vendor, NS.Money(sum(pl.vendor)), "buy")
	part("none", L.PLAN_NOPRICE, pl.none)
	part("craft", L.PLAN_CRAFT, pl.craft)
	if #rows > 0 then
		rows.foot = (pl.wait and L.PLAN_SUM_CA or L.PLAN_SUM):format(NS.Money(pl.sum))
		local save = pl.full - pl.sum
		rows.foot2 = save >= 1 and L.PLAN_SAVE:format(NS.Money(pl.full), NS.Money(save)) or L.PLAN_NOSAVE
	end
	return rows
end
function P.Fill(r, d)
	local x = d.x
	-- Verzauberungen haben kein Item, dann Name und Bild vom Rezept
	local name, icon
	if x.id then name, icon = NS.ItemName(x.id), NS.Call("C_Item.GetItemIconByID", x.id) else name, icon = NS.RecipeInfo(x.rid) end
	r.icon:SetTexture(icon or 134400)
	r.text:SetText(x.n .. "x " .. (name or "?"))
	r.text:SetTextColor(1, 1, 1)
	r.right:SetTextColor(1, 1, 1)
	local cmp = ""
	if x.buy then cmp = "  |cff808080" .. L.PLAN_CMP_BUY:format(NS.Money(x.buy)) .. "|r"
	elseif x.make then cmp = "  |cff808080" .. L.PLAN_CMP_MAKE:format(NS.Money(x.make)) .. "|r" end
	if d.part == "craft" then
		if x.mine then
			r.sub:SetText(L.PLAN_BY_ME:format(x.who) .. cmp)
		else
			local line = x.rid and NS.LineOf(x.rid)
			local who = line and NS.WhoIndex(line)[x.rid] or {}
			r.sub:SetText((#who > 1 and L.PLAN_BY_MORE:format(who[1], #who - 1) or #who == 1 and L.PLAN_BY_GUILD:format(who[1]) or "") .. cmp)
		end
	elseif x.wait then
		r.sub:SetText(L.PLAN_WAIT:format(NS.Money(x.goal), NS.Money(x.p)) .. cmp)
		r.right:SetText("ca. " .. NS.Money(x.goal * x.n))
	elseif x.p then
		r.sub:SetText(L.PLAN_EACH:format(NS.Money(x.p)) .. (x.goal and x.p <= x.goal and "  |cff40e040" .. L.PLAN_LOW .. "|r" or "") .. cmp)
		r.right:SetText(NS.Money(x.p * x.n))
	end
	r:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		if x.id then pcall(GameTooltip.SetItemByID, GameTooltip, x.id) else GameTooltip:AddLine(name or "?", 1, 1, 1) end
		GameTooltip:Show()
	end)
end
function P.Auct() if NS.EinkaufListen then NS.EinkaufListen(cur) end end

------------------------------------------------------------
-- Knoepfe, die es nur in diesem Reiter gibt
------------------------------------------------------------
local parts = {}
local function tip(b, key)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L[key], 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	if NS.FitText then NS.FitText(b) end
	parts[#parts + 1] = b
	return b
end
local function toggle(key, on, click)
	local b = tip(NS.MakeToggle(shop, 100, 18), key .. "_TIP")
	b.key, b.on = key, on
	b:SetScript("OnClick", function()
		click()
		NS.DrawShop()
	end)
	return b
end
local top = {
	toggle("PLAN_WEEK", week, function() NS.db.planNow = nil end),
	toggle("PLAN_NOW", function() return not week() end, function() NS.db.planNow = true end),
	toggle("PLAN_GUILD", guild, function() NS.db.planNoGuild = guild() or nil end),
}
local imp = tip(NS.MakeButton(shop, 60, 20), "SHOP_IMPORT_TIP")
imp:SetPoint("BOTTOMRIGHT", -20, 18)
imp:SetScript("OnClick", function() if NS.EinkaufImport then NS.EinkaufImport() end end)
local copy = tip(NS.MakeButton(shop, 100, 20), "PLAN_COPY_TIP")
copy:SetPoint("RIGHT", imp, "LEFT", -4, 0)
copy:SetScript("OnClick", function() if NS.EinkaufText and #cur > 0 then NS.EinkaufText(cur) end end)
P.Parts = { top = top, imp = imp, copy = copy, entries = function() return cur end }

function P.Show(on)
	for _, b in ipairs(parts) do b:SetShown(on) end
	if not on then return end
	local w = math.floor(((shop:GetWidth() or 380) - 24) / 3)
	for i, b in ipairs(top) do
		b:SetWidth(w)
		b:SetPoint("TOPLEFT", 8 + (i - 1) * (w + 4), -52)
		b:SetText(L[b.key])
		b:SetActive(b.on())
	end
	imp:SetText(L.SHOP_IMPORT)
	copy:SetText(L.PLAN_COPY)
	-- Text und Listen kommen aus den Tools. Sind die aus, bleibt nur die Ansicht
	imp:SetShown(NS.EinkaufImport ~= nil)
	copy:SetShown(NS.EinkaufText ~= nil)
end
