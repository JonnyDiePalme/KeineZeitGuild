-- Keine Zeit Guild Tools: Seiten BiS Gear (alle) und BiS Listen (Offiziere), Import, Verlauf, Drop Fenster
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.AddPage or not G.Tools.BiS then return end
local T, L, B = G.Tools, G.L, G.Tools.BiS
local P = T.Planer

local QUALITY = {
	[0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 },
	[4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 },
}
local RED, GREEN, ORANGE, BLUE = { 1, 0.4, 0.45 }, { 0.45, 0.9, 0.45 }, { 1, 0.7, 0.28 }, { 0.35, 0.65, 1 }
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t "
local ENCH_ICON = "Interface\\Icons\\Trade_Engraving"

local function itemInfo(id)
	local name, link, q = G.Call("C_Item.GetItemInfo", id)
	if type(name) ~= "string" then
		name, link, q = G.Call("GetItemInfo", id)
	end
	if type(name) ~= "string" then
		G.Call("C_Item.RequestLoadItemDataByID", id)
		name = G.Call("C_Item.GetItemNameByID", id)
	end
	local icon = G.Call("C_Item.GetItemIconByID", id) or G.Call("GetItemIcon", id) or 134400
	return type(name) == "string" and name or (G.ItemName and G.ItemName(id)) or ("Item " .. id), link, q, icon
end
B.ItemInfo = itemInfo
local function itemLink(id, ench)
	local _, link = itemInfo(id)
	if type(link) == "string" and ench and ench > 0 then
		local withE = link:gsub("item:(%d+):%d*", "item:%1:" .. ench, 1)
		return withE
	end
	return link
end
local function cursorItem()
	local kind, id = GetCursorInfo()
	if kind == "item" and id then return id end
	return nil
end
local function fmtAgo(t)
	if not t or t <= 0 then return "-" end
	local d = G.Now() - t
	if d < 3600 then return L.BIS_AGO_NOW end
	if d < 86400 then return L.BIS_AGO_TODAY end
	if d < 2 * 86400 then return L.BIS_AGO_YDAY end
	return L.BIS_AGO_DAYS:format(math.floor(d / 86400))
end
local function count(l, have)
	local n, h = 0, 0
	for _, id in pairs(l.s) do
		n = n + 1
		if have and have(id) then h = h + 1 end
	end
	return h, n
end
local function changesWeek(hist)
	local limit, n, seen = G.Now() - 7 * 86400, 0, {}
	for _, e in ipairs(hist or {}) do
		-- ein Import aendert viele Plaetze auf einmal, das zaehlt als eine Aenderung
		if e.t >= limit and not seen[e.t] then
			seen[e.t] = true
			n = n + 1
		end
	end
	return n
end

------------------------------------------------------------
-- Shift Klick auf ein Item irgendwo: ins offene Platz Fenster, oder ins Feld "Wer braucht das?"
------------------------------------------------------------
local armed      -- { doll, slot } fuer das Feld "Wer braucht das?"
local pop        -- Platz Fenster, kommt weiter unten
local ownLink    -- eigener Shift Klick auf einen Platz (Link in den Chat), nicht uebernehmen
local lastId, lastT = nil, 0
local function linkInto(link)
	if ownLink then return end
	local id = type(link) == "string" and not G.Secret(link) and tonumber(link:match("item:(%d+)"))
	if not id then return end
	-- derselbe Klick kommt ueber mehrere Wege an
	if id == lastId and GetTime() - lastT < 0.3 then return end
	lastId, lastT = id, GetTime()
	if pop and pop:IsShown() and pop.doll and pop.doll.edit and pop.doll:IsVisible() and pop.doll.onSet then
		pop.doll.onSet(pop.slot, id)
		return
	end
	if armed and armed.doll:IsVisible() and armed.doll.onSet then
		armed.doll.onSet(armed.slot, id)
		armed = nil
	end
end
-- der Client nimmt je nach Version eine andere Funktion, darum an alle haengen
if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", linkInto) end
if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", linkInto) end
if HandleModifiedItemClick then
	hooksecurefunc("HandleModifiedItemClick", function(link)
		if IsModifiedClick and IsModifiedClick("CHATLINK") then linkInto(link) end
	end)
end
local function chatLink(link)
	if not link then return end
	ownLink = true
	if ChatFrameUtil and ChatFrameUtil.InsertLink then
		pcall(ChatFrameUtil.InsertLink, link)
	elseif ChatEdit_InsertLink then
		pcall(ChatEdit_InsertLink, link)
	end
	ownLink = nil
end

------------------------------------------------------------
-- Ansicht wie das Charakterfenster: Icons links und rechts, Modell in der Mitte, Waffen unten
------------------------------------------------------------
local openPop
local function makeSlot(doll, parent, slot)
	local b = CreateFrame("Button", nil, parent)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b.slot = slot
	b.frame = b:CreateTexture(nil, "BORDER")
	b.frame:SetAllPoints()
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 2, -2)
	b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	-- kleines Verzauberkunst Symbol unten rechts: hat eine Verzauberung
	b.dotBg = b:CreateTexture(nil, "OVERLAY", nil, 1)
	b.dotBg:SetSize(16, 16)
	b.dotBg:SetPoint("BOTTOMRIGHT", 1, -1)
	b.dotBg:SetColorTexture(0, 0, 0, 1)
	b.dot = b:CreateTexture(nil, "OVERLAY", nil, 2)
	b.dot:SetPoint("TOPLEFT", b.dotBg, 1, -1)
	b.dot:SetPoint("BOTTOMRIGHT", b.dotBg, -1, 1)
	b.dot:SetTexture(ENCH_ICON)
	b.dot:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	-- Vorschlag eines Offiziers: oben links das neue Item klein, oben rechts das Verzauberkunst Symbol, beides orange umrandet
	local function corner(point, x, y)
		local bg = b:CreateTexture(nil, "OVERLAY", nil, 3)
		bg:SetSize(18, 18)
		bg:SetPoint(point, x, y)
		bg:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 1)
		local t = b:CreateTexture(nil, "OVERLAY", nil, 4)
		t:SetPoint("TOPLEFT", bg, 1, -1)
		t:SetPoint("BOTTOMRIGHT", bg, -1, 1)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		bg:Hide()
		t:Hide()
		return bg, t
	end
	b.pItemBg, b.pItem = corner("TOPLEFT", -3, 3)
	b.pEnchBg, b.pEnch = corner("TOPRIGHT", 3, 3)
	b.pEnch:SetTexture(ENCH_ICON)
	-- Pruefen der Verzauberungen (Raid Check Vorlage): farbiges Viereck etwas groesser ums Feld
	b.chk = b:CreateTexture(nil, "BACKGROUND", nil, -2)
	b.chk:SetPoint("TOPLEFT", -4, 4)
	b.chk:SetPoint("BOTTOMRIGHT", 4, -4)
	b.chk:Hide()
	b.sel = b:CreateTexture(nil, "OVERLAY")
	b.sel:SetAllPoints()
	b.sel:SetColorTexture(1, 0.82, 0, 0.3)
	b.sel:Hide()
	local hov = b:CreateTexture(nil, "HIGHLIGHT")
	hov:SetAllPoints()
	hov:SetColorTexture(1, 1, 1, 0.12)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if self.id then
			local link = itemLink(self.id, self.ench)
			if link then pcall(GameTooltip.SetHyperlink, GameTooltip, link) else GameTooltip:AddLine(itemInfo(self.id), 1, 1, 1) end
			if self.ench then GameTooltip:AddLine(L.BIS_TIP_ENCH:format(B.EnchantLabel(self.slot, self.ench)), BLUE[1], BLUE[2], BLUE[3]) end
			if self.enchMiss == true then
				GameTooltip:AddLine(L.BIS_TIP_ENCH_MISS, 1, 0.4, 0.4)
			elseif self.enchMiss == false then
				GameTooltip:AddLine(L.BIS_TIP_ENCH_OK, 0.45, 0.9, 0.45)
			end
			local src = B.Source(self.id)
			if src then GameTooltip:AddLine(L.BIS_TIP_SRC:format(src), 0.8, 0.8, 0.8) end
		else
			GameTooltip:AddLine(B.SlotName(self.slot), 1, 0.82, 0)
			GameTooltip:AddLine(L.BIS_EMPTY, 0.7, 0.7, 0.7)
		end
		if self.chkInfo then
			GameTooltip:AddLine(" ")
			local c = self.chkInfo.c
			GameTooltip:AddLine(self.chkInfo.short, c[1], c[2], c[3])
			for _, l in ipairs(self.chkInfo.lines or {}) do GameTooltip:AddLine(l, 0.9, 0.9, 0.9, true) end
		end
		if self.pendId ~= nil or self.pendEnch ~= nil then GameTooltip:AddLine(" ") end
		if self.pendId ~= nil then
			GameTooltip:AddLine(L.BIS_TIP_PEND:format(self.pendId and itemInfo(self.pendId) or L.BIS_EMPTY), ORANGE[1], ORANGE[2], ORANGE[3], true)
		end
		if self.pendEnch ~= nil then
			GameTooltip:AddLine(L.BIS_TIP_PEND_ENCH:format(self.pendEnch and B.EnchantName(self.slot, self.pendEnch) or L.BIS_ENCH_NONE), ORANGE[1], ORANGE[2], ORANGE[3], true)
		end
		GameTooltip:AddLine(doll.edit and L.BIS_TIP_CLICK or L.BIS_TIP_CLICK_RO, 0.5, 0.8, 1, true)
		if doll.edit then
			GameTooltip:AddLine(L.BIS_TIP_SHIFT, 0.5, 0.8, 1, true)
			GameTooltip:AddLine(L.BIS_TIP_DRAG, 0.5, 0.8, 1, true)
		end
		if doll.edit and self.id then GameTooltip:AddLine(L.BIS_TIP_RCLEAR, 0.5, 0.8, 1, true) end
		if self.id then GameTooltip:AddLine(L.BIS_TIP_LINK, 0.5, 0.8, 1, true) end
		GameTooltip:Show()
	end)
	b:SetScript("OnReceiveDrag", function(self)
		local id = cursorItem()
		if id and doll.edit and doll.onSet then
			ClearCursor()
			doll.onSet(self.slot, id)
		end
	end)
	b:SetScript("OnClick", function(self, btn)
		if self.id and IsModifiedClick and IsModifiedClick("CHATLINK") then
			chatLink(itemLink(self.id, self.ench))
			return
		end
		-- Rechtsklick nimmt das Item aus der Liste
		if btn == "RightButton" then
			if self.id and doll.edit and doll.onSet then doll.onSet(self.slot, nil) end
			return
		end
		local id = cursorItem()
		if id and doll.edit and doll.onSet then
			ClearCursor()
			doll.onSet(self.slot, id)
			return
		end
		openPop(doll, self)
	end)
	b.kzLinked = true
	return b
end

local function classTexture(tex, class)
	local c = CLASS_ICON_TCOORDS and class and CLASS_ICON_TCOORDS[class]
	tex:SetTexture("Interface\\WorldStateFrame\\Icons-Classes")
	if c then tex:SetTexCoord(c[1], c[2], c[3], c[4]) else tex:SetTexCoord(0, 0.25, 0, 0.25) end
end

-- Modell: eigener Char immer, andere nur wenn sie in der Gruppe in Sichtweite sind
local function unitFor(name)
	if name == G.Short((G.RealMe or G.Me)()) then return "player" end
	local n = GetNumGroupMembers and GetNumGroupMembers() or 0
	local prefix = IsInRaid and IsInRaid() and "raid" or "party"
	for i = 1, n do
		local u = prefix .. i
		local un = G.Call("GetUnitName", u, true)
		if type(un) == "string" and not G.Secret(un) and G.Short(un) == name then
			if UnitIsVisible and UnitIsVisible(u) then return u end
			return nil
		end
	end
	return nil
end

local function makeDoll(parent)
	local d = CreateFrame("Frame", nil, parent)
	d.slots = {}
	local box = CreateFrame("Frame", nil, d)
	local mid = G.Panel(box)
	d.box, d.mid = box, mid
	for i, s in ipairs(B.LEFT) do
		local b = makeSlot(d, box, s)
		b.side, b.idx = "L", i
		d.slots[s] = b
	end
	for i, s in ipairs(B.RIGHT) do
		local b = makeSlot(d, box, s)
		b.side, b.idx = "R", i
		d.slots[s] = b
	end
	for i, s in ipairs(B.BOTTOM) do
		local b = makeSlot(d, box, s)
		b.side, b.idx = "B", i
		d.slots[s] = b
	end
	d.model = CreateFrame("DressUpModel", nil, mid)
	-- oben Platz fuer den Namen
	d.model:SetPoint("TOPLEFT", 4, -34)
	d.model:SetPoint("BOTTOMRIGHT", -4, 4)
	d.crest = mid:CreateTexture(nil, "ARTWORK")
	d.crest:SetSize(96, 96)
	d.crest:SetPoint("CENTER", 0, 10)
	d.crestText = mid:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	d.crestText:SetPoint("TOP", d.crest, "BOTTOM", 0, -8)
	d.crestText:SetWidth(170)
	d.title = mid:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	d.title:SetPoint("TOP", 0, -8)
	d.count = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	-- darunter: was die fehlenden Verzauberungen noch kosten (Mats zu Preisen aus den Berufen)
	d.cost = CreateFrame("Button", nil, box)
	d.cost:SetSize(10, 16)
	d.cost:SetPoint("TOP", d.count, "BOTTOM", 0, -3)
	d.cost.t = d.cost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	d.cost.t:SetPoint("CENTER")
	d.cost:SetScript("OnEnter", function(self)
		if not self.lines then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L.BIS_COST_HEAD, 1, 0.82, 0)
		for _, x in ipairs(self.lines) do
			GameTooltip:AddDoubleLine(x[1], x[2], 0.9, 0.9, 0.9, 1, 1, 1)
		end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L.BIS_COST_TIP, 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	d.cost:SetScript("OnLeave", function() GameTooltip:Hide() end)
	d.cost:Hide()
	function d.Layout()
		local w, h = d:GetWidth() or 600, d:GetHeight() or 420
		if w < 10 or h < 10 then return end
		-- Groesse der Felder nach der Hoehe: 8 rechts, die Waffen darunter, die Zahl ganz unten
		local S = math.floor(math.max(28, math.min(42, (h - 24) / 10.4)))
		local GAP = math.floor(S * 0.15 + 0.5)
		local colH = #B.RIGHT * (S + GAP) - GAP
		local side = S + 14
		local modelW = math.max(150, math.min(300, w - 2 * side))
		local bw = modelW + 2 * side
		box:SetSize(bw, colH + 2 * GAP + S + 22)
		box:ClearAllPoints()
		box:SetPoint("TOP", d, "TOP", 0, 0)
		for _, s in ipairs(B.ALL) do
			local b = d.slots[s]
			b:SetSize(S, S)
			b:ClearAllPoints()
			if b.side == "L" then
				b:SetPoint("TOPLEFT", box, "TOPLEFT", 0, -(b.idx - 1) * (S + GAP))
			elseif b.side == "R" then
				b:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, -(b.idx - 1) * (S + GAP))
			else
				local total = 3 * S + 2 * 16
				b:SetPoint("TOPLEFT", box, "TOPLEFT", math.floor((bw - total) / 2) + (b.idx - 1) * (S + 16), -(colH + 2 * GAP))
			end
		end
		mid:ClearAllPoints()
		mid:SetPoint("TOPLEFT", box, "TOPLEFT", side, 0)
		mid:SetSize(modelW, colH)
		d.count:ClearAllPoints()
		d.count:SetPoint("TOP", box, "TOP", 0, -(colH + 2 * GAP + S + 6))
	end
	d:SetScript("OnSizeChanged", d.Layout)
	d:SetScript("OnHide", function()
		if pop and pop.doll == d then pop:Hide() end
	end)
	-- o: list, have(id) -> true/false/nil, pend (Liste), edit, who (Name), class, title, onSet(slot, id), onEnch(slot, eff)
	function d.Set(o)
		d.cur = o
		d.edit = o.edit
		d.onSet = o.onSet
		d.onEnch = o.onEnch
		d.onPend = o.onPend
		d.Layout()
		local list = o.list
		local shown = pop and pop:IsShown() and pop.doll == d
		local eh, en = 0, 0 -- Verzauberungen auf den BiS Items: drauf, gewuenscht
		local missing = {}
		for _, s in ipairs(B.ALL) do
			local b = d.slots[s]
			local id, ench = list.s[s], list.e[s]
			b.id, b.ench = id, ench
			local ci = o.check and o.check[s]
			b.chkInfo = ci
			if ci then b.chk:SetColorTexture(ci.c[1], ci.c[2], ci.c[3], 1) end
			b.chk:SetShown(ci ~= nil)
			-- eigene Liste: ist die Verzauberung schon auf dem Item, das an diesem Platz angezogen ist
			b.enchMiss = nil
			if o.enchOk and id and ench and not B.NO_ENCH[s] then
				en = en + 1
				b.enchMiss = not o.enchOk(id, ench, s)
				if not b.enchMiss then eh = eh + 1 else missing[#missing + 1] = { s = s, e = ench } end
			end
			if b.enchMiss then b.dot:SetVertexColor(1, 0.35, 0.35) else b.dot:SetVertexColor(1, 1, 1) end
			b.sel:SetShown(shown and pop.slot == s)
			b.dot:SetShown(id ~= nil and ench ~= nil)
			b.dotBg:SetShown(id ~= nil and ench ~= nil)
			local pid = o.pend and o.pend.s[s]
			if o.pend and pid ~= id then b.pendId = pid or false else b.pendId = nil end
			-- Verzauberung im Vorschlag anders (nur wenn dort ein Item steht)
			b.pendEnch = nil
			if o.pend and pid then
				local pe = o.pend.e[s]
				if pe ~= ench then b.pendEnch = pe or false end
			end
			local showItem = b.pendId ~= nil and b.pendId ~= false
			b.pItemBg:SetShown(showItem)
			b.pItem:SetShown(showItem)
			if showItem then b.pItem:SetTexture((select(4, itemInfo(b.pendId)))) end
			b.pEnchBg:SetShown(b.pendEnch ~= nil)
			b.pEnch:SetShown(b.pendEnch ~= nil)
			local have = id and o.have and o.have(id)
			if id then
				local _, _, q, icon = itemInfo(id)
				local c = QUALITY[q or 4] or QUALITY[4]
				b.icon:SetTexture(icon)
				b.icon:SetDesaturated(false)
				b.icon:SetAlpha(1)
				-- Rahmen: Vorschlag orange, fehlt rot, sonst Qualitaet
				if b.pendId ~= nil or b.pendEnch ~= nil then
					b.frame:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 1)
				elseif have == false then
					b.frame:SetColorTexture(RED[1], RED[2], RED[3], 1)
				else
					b.frame:SetColorTexture(c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, 1)
				end
			else
				b.icon:SetTexture(134400)
				b.icon:SetDesaturated(true)
				b.icon:SetAlpha(0.5)
				if b.pendId ~= nil then
					b.frame:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 1)
				else
					b.frame:SetColorTexture(0.25, 0.25, 0.25, 1)
				end
			end
		end
		-- Mitte: Modell nur neu anziehen, wenn sich etwas geaendert hat
		local unit = o.who and unitFor(o.who)
		local key = tostring(unit) .. ":" .. (o.who or "")
		for _, s in ipairs(B.ALL) do key = key .. ":" .. (list.s[s] or 0) end
		if unit then
			d.crest:Hide()
			d.crestText:Hide()
			d.model:Show()
			if d.modelKey ~= key then
				d.modelKey = key
				pcall(d.model.SetUnit, d.model, unit)
				-- etwas weiter weg, damit auch grosse Chars und Schultern ganz drauf sind
				pcall(d.model.SetCamDistanceScale, d.model, 1.25)
				pcall(d.model.Undress, d.model)
				for _, s in ipairs(B.ALL) do
					local id = list.s[s]
					if id then pcall(d.model.TryOn, d.model, "item:" .. id) end
				end
			end
		else
			d.modelKey = nil
			d.model:Hide()
			d.crest:Show()
			d.crestText:Show()
			classTexture(d.crest, o.class)
			d.crestText:SetText(L.BIS_NO_MODEL)
		end
		d.title:SetText(o.title or "")
		local h, n = count(list, o.have)
		if o.have then
			local t = ("|cff%s%d/%d|r %s"):format(h == n and n > 0 and "73e573" or "ffffff", h, n, L.BIS_HAVE_N)
			if o.enchOk and en > 0 then
				t = t .. ("      |cff%s%d/%d|r %s"):format(eh == en and "73e573" or "ffffff", eh, en, L.BIS_ENCH_ON_N)
			end
			d.count:SetText(t)
			-- Kosten der fehlenden Verzauberungen: nur was ein Verzauberer macht und wo alle Mats einen Preis haben
			if o.enchOk and #missing > 0 and G.RecipeMats and G.Price and G.Money then
				local sum, lines, skip = 0, {}, {}
				for _, m in ipairs(missing) do
					local c
					if not B.EnchantIsItem(m.s) then
						local rid = B.EnchantCraft(m.s, m.e)
						local ok, mats = pcall(G.RecipeMats, rid or 0)
						if rid and ok and type(mats) == "table" and #mats > 0 then
							c = 0
							for _, x in ipairs(mats) do
								local p = G.Price(x.id)
								if not p then c = nil break end
								c = c + p * (x.count or 1)
							end
						end
					end
					if c then
						sum = sum + c
						lines[#lines + 1] = { B.SlotName(m.s) .. ": " .. B.EnchantName(m.s, m.e), G.Money(math.floor(c + 0.5)) }
					else
						skip[#skip + 1] = B.SlotName(m.s)
					end
				end
				local txt = sum > 0 and L.BIS_COST:format(G.Money(math.floor(sum + 0.5))) or ""
				if #skip > 0 then
					txt = txt .. (txt ~= "" and "  " or "") .. "|cff808080" .. L.BIS_COST_SKIP:format(table.concat(skip, ", ")) .. "|r"
				end
				d.cost.t:SetText(txt)
				d.cost:SetSize(math.max(10, d.cost.t:GetStringWidth()), 16)
				d.cost.lines = #lines > 0 and lines or nil
				d.cost:SetShown(txt ~= "")
			else
				d.cost:Hide()
			end
		else
			d.cost:Hide()
			d.count:SetText(L.BIS_ITEMS_N:format(n))
		end
		if shown then pop.Draw() end
	end
	return d
end

B.MakeDoll = makeDoll

------------------------------------------------------------
-- Platz Fenster: Item, Herkunft, wer es herstellt, Verzauberung (aendern), Item aendern, leeren
------------------------------------------------------------
pop = CreateFrame("Frame", "KeineZeitBiSSlot", UIParent, "BackdropTemplate")
pop:SetSize(300, 200)
pop:SetFrameStrata("FULLSCREEN_DIALOG")
pop:SetClampedToScreen(true)
pop:EnableMouse(true)
pop:Hide()
G.Skin(pop, "menu")
tinsert(UISpecialFrames, "KeineZeitBiSSlot")
pop.head = pop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
pop.head:SetPoint("TOPLEFT", 10, -8)
local popClose = G.MakeClose(pop)
popClose:SetPoint("TOPRIGHT", 2, 2)
popClose:SetScript("OnClick", function() pop:Hide() end)
pop.iconBg = pop:CreateTexture(nil, "BORDER")
pop.iconBg:SetSize(40, 40)
pop.iconTex = pop:CreateTexture(nil, "ARTWORK")
pop.iconTex:SetPoint("TOPLEFT", pop.iconBg, 2, -2)
pop.iconTex:SetPoint("BOTTOMRIGHT", pop.iconBg, -2, 2)
pop.iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
pop.name = pop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
pop.name:SetPoint("TOPLEFT", pop.iconBg, "TOPRIGHT", 8, -3)
pop.name:SetPoint("RIGHT", -10, 0)
pop.name:SetJustifyH("LEFT")
pop.name:SetWordWrap(false)
pop.src = pop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pop.src:SetPoint("TOPLEFT", pop.name, "BOTTOMLEFT", 0, -5)
pop.src:SetPoint("RIGHT", -10, 0)
pop.src:SetJustifyH("LEFT")
pop.src:SetWordWrap(false)
local function lineButton()
	local b = CreateFrame("Button", nil, pop)
	b:SetHeight(16)
	b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.t:SetAllPoints()
	b.t:SetJustifyH("LEFT")
	b.t:SetWordWrap(false)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.08)
	b:SetScript("OnEnter", function(self)
		if not self.tip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(self.tip, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end
pop.craft = lineButton()
-- herstellbar: groesser und gruen, mit Hintergrund, damit man es sieht
pop.craft.t:SetFontObject("GameFontNormal")
pop.craft.bg = pop.craft:CreateTexture(nil, "BACKGROUND")
pop.craft.bg:SetAllPoints()
pop.craft.bg:SetColorTexture(0.2, 0.6, 0.2, 0.18)
pop.pend = pop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pop.pYes = G.MakeButton(pop, 100, 20)
pop.pNo = G.MakeButton(pop, 100, 20)
pop.pend:SetJustifyH("LEFT")
pop.pend:SetTextColor(ORANGE[1], ORANGE[2], ORANGE[3])
pop.eHead = pop:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
pop.eHead:SetJustifyH("LEFT")
pop.eCur = lineButton()
pop.who = G.MakeButton(pop, 200, 20)
G.FitText(pop.who)
pop.whoNone = pop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
pop.whoNone:SetJustifyH("LEFT")
-- Suche in den Verzauberungen
pop.searchBg, pop.search = G.EditBox(pop, 280, true)
pop.searchHint = pop.searchBg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
pop.searchHint:SetPoint("LEFT", 8, 0)
pop.search:SetScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	if self.clear then self.clear:SetShown(t ~= "") end
	pop.searchHint:SetShown(t == "" and not self:HasFocus())
	pop.filter = t ~= "" and t:lower() or nil
	if pop:IsShown() then pop.Draw() end
end)
pop.search:HookScript("OnEditFocusGained", function() pop.searchHint:Hide() end)
pop.search:HookScript("OnEditFocusLost", function(self) pop.searchHint:SetShown((self:GetText() or "") == "") end)
pop.search:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
pop.listBox = G.Panel(pop)
pop.list = G.MakeList(pop.listBox, 20)
pop.noEnch = pop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
pop.noEnch:SetJustifyH("LEFT")
pop.foot = pop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
pop.foot:SetJustifyH("LEFT")
pop.foot:SetWidth(280)
pop.clear = G.MakeButton(pop, 120, 20)
-- nach der Wahl einer Verzauberung: wer in der Gilde sie kann, mit Sprung in die Berufe
local jump = CreateFrame("Frame", nil, pop, "BackdropTemplate")
jump:SetPoint("TOPLEFT", pop, "BOTTOMLEFT", 0, -4)
jump:SetPoint("TOPRIGHT", pop, "BOTTOMRIGHT", 0, -4)
jump:SetHeight(56)
jump:EnableMouse(true)
jump:Hide()
G.Skin(jump, "menu")
jump.t = jump:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
jump.t:SetPoint("TOPLEFT", 10, -8)
jump.t:SetPoint("RIGHT", -24, 0)
jump.t:SetJustifyH("LEFT")
jump.btn = G.MakeButton(jump, 170, 20)
jump.btn:SetPoint("BOTTOMLEFT", 8, 7)
G.FitText(jump.btn)
local jumpClose = G.MakeClose(jump)
jumpClose:SetPoint("TOPRIGHT", 2, 2)
jumpClose:SetScript("OnClick", function() jump:Hide() end)
local function showJump(slot, eff)
	if not eff then jump:Hide() return end
	local e = B.Enchant(slot, eff)
	local rid, line, n = B.EnchantCraft(slot, eff)
	if rid then
		jump.t:SetText(L.BIS_JUMP_WHO:format(G.ProfName and G.ProfName(line) or "?", n or 0))
		jump.btn:SetText(L.BIS_JUMP_BTN)
		jump.btn:SetScript("OnClick", function() B.OpenRecipe(rid, line) jump:Hide() end)
		jump.btn:Show()
		jump:SetHeight(56)
	elseif e and e[1] > 0 and e[2] == 0 then
		-- Verzauberkunst, aber niemand hat das Rezept
		jump.t:SetText(L.BIS_JUMP_NONE)
		jump.btn:Hide()
		jump:SetHeight(30)
	else
		jump:Hide()
		return
	end
	jump:Show()
end
local function popDrop()
	local id = cursorItem()
	local d = pop.doll
	if id and d and d.edit and d.onSet then
		ClearCursor()
		d.onSet(pop.slot, id)
	end
end
pop:SetScript("OnReceiveDrag", popDrop)
pop:SetScript("OnMouseUp", popDrop)
pop:SetScript("OnHide", function()
	jump:Hide()
	if pop.doll and pop.doll:IsVisible() then G.Refresh() end
end)
local function place(f, y, h)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", pop, "TOPLEFT", 10, y)
	f:SetPoint("RIGHT", pop, "RIGHT", -10, 0)
	if h then f:SetHeight(h) end
	f:Show()
end
function pop.Draw()
	local d, slot = pop.doll, pop.slot
	local o = d and d.cur
	if not o then pop:Hide() return end
	local list = o.list
	local id, eff = list.s[slot], list.e[slot]
	local edit = d.edit
	local ci = o.check and o.check[slot]
	pop.head:SetText(B.SlotName(slot) .. (ci and ("   " .. ("|cff%02x%02x%02x"):format(ci.c[1] * 255, ci.c[2] * 255, ci.c[3] * 255) .. ci.short .. "|r") or ""))
	-- Item
	local y = -30
	pop.iconBg:ClearAllPoints()
	pop.iconBg:SetPoint("TOPLEFT", 10, y)
	if id then
		local name, _, q, icon = itemInfo(id)
		local c = QUALITY[q or 4] or QUALITY[4]
		pop.iconTex:SetTexture(icon)
		pop.iconTex:SetDesaturated(false)
		pop.iconBg:SetColorTexture(c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, 1)
		pop.name:SetText(name)
		pop.name:SetTextColor(c[1], c[2], c[3])
		local have = o.have and o.have(id)
		local src = B.Source(id) or ""
		if have == false then src = "|cffff6b7f" .. L.BIS_MISSING .. "|r" .. (src ~= "" and ("   |cffa0a0a0" .. src .. "|r") or "")
		elseif have then src = "|cff73e573" .. L.BIS_HAVE_N .. "|r" .. (src ~= "" and ("   |cffa0a0a0" .. src .. "|r") or "")
		else src = "|cffa0a0a0" .. src .. "|r" end
		pop.src:SetText(src)
	else
		pop.iconTex:SetTexture(134400)
		pop.iconTex:SetDesaturated(true)
		pop.iconBg:SetColorTexture(0.25, 0.25, 0.25, 1)
		pop.name:SetText(L.BIS_EMPTY)
		pop.name:SetTextColor(0.6, 0.6, 0.6)
		pop.src:SetText("")
	end
	y = y - 46
	-- wer es herstellen kann
	local rid, line, n = nil, nil, nil
	if id then rid, line, n = B.CraftInfo(id) end
	if rid then
		place(pop.craft, y, 22)
		pop.craft.t:SetText("|TInterface\\Icons\\Trade_BlackSmithing:16:16|t " .. L.BIS_SUB_CRAFT:format(G.ProfName and G.ProfName(line) or "?", n or 0) .. "  |cffffffff" .. L.BIS_CRAFT_GO .. "|r")
		pop.craft.t:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
		pop.craft.tip = L.BIS_SUB_CLICK
		pop.craft:SetScript("OnClick", function() B.OpenRecipe(rid, line) end)
		y = y - 26
	else
		pop.craft:Hide()
	end
	-- Vorschlag eines Offiziers
	local pid = o.pend and o.pend.s[slot]
	local b0 = d.slots[slot]
	local lines = {}
	if o.pend and pid ~= id then lines[#lines + 1] = L.BIS_SUB_PEND:format(pid and itemInfo(pid) or L.BIS_EMPTY) end
	if b0 and b0.pendEnch ~= nil then
		lines[#lines + 1] = L.BIS_SUB_PEND_ENCH:format(b0.pendEnch and B.EnchantName(slot, b0.pendEnch) or L.BIS_ENCH_NONE)
	end
	-- Pruefen gegen die Vorlage: welche Verzauberung sie vorsieht
	if ci and ci.wantText then lines[#lines + 1] = ci.wantText end
	pop.pYes:Hide()
	pop.pNo:Hide()
	if #lines > 0 then
		place(pop.pend, y)
		pop.pend:SetText(table.concat(lines, "\n"))
		y = y - 4 - #lines * 14
		-- eigene Liste: nur diesen Platz annehmen oder ablehnen
		if d.onPend then
			y = y - 2
			pop.pYes:ClearAllPoints()
			pop.pYes:SetPoint("TOPLEFT", pop, "TOPLEFT", 10, y)
			pop.pYes:SetText(L.BIS_ACCEPT)
			pop.pYes:SetScript("OnClick", function() d.onPend(slot, true) end)
			pop.pYes:Show()
			pop.pNo:ClearAllPoints()
			pop.pNo:SetPoint("LEFT", pop.pYes, "RIGHT", 6, 0)
			pop.pNo:SetText(L.BIS_REJECT)
			pop.pNo:SetScript("OnClick", function() d.onPend(slot, false) end)
			pop.pNo:Show()
			y = y - 26
		end
	else
		pop.pend:Hide()
	end
	-- Verzauberung
	pop.listBox:Hide()
	pop.noEnch:Hide()
	if id then
		y = y - 4
		place(pop.eHead, y)
		pop.eHead:SetText(L.BIS_POP_ENCH)
		y = y - 16
		place(pop.eCur, y, 16)
		pop.eCur:SetScript("OnClick", nil)
		pop.eCur.tip = nil
		pop.who:Hide()
		pop.whoNone:Hide()
		local r2, l2, n2
		if eff then
			r2, l2, n2 = B.EnchantCraft(slot, eff)
			pop.eCur.t:SetText(B.EnchantLabel(slot, eff))
			pop.eCur.t:SetTextColor(BLUE[1], BLUE[2], BLUE[3])
		else
			pop.eCur.t:SetText(L.BIS_ENCH_NONE)
			pop.eCur.t:SetTextColor(0.6, 0.6, 0.6)
		end
		y = y - 20
		-- Suchfeld, nur zum Aendern. Nie kurz aus und wieder einblenden: dann verliert es beim Tippen die Eingabe
		local showSearch = edit and #B.EnchantsFor(slot) > 0
		if not showSearch then pop.searchBg:Hide() end
		if showSearch then
			pop.searchBg:ClearAllPoints()
			pop.searchBg:SetPoint("TOPLEFT", pop, "TOPLEFT", 10, y)
			pop.searchBg:SetPoint("RIGHT", pop, "RIGHT", -10, 0)
			pop.searchBg:Show()
			pop.searchHint:SetText(L.BIS_ENCH_SEARCH)
			pop.searchHint:SetShown((pop.search:GetText() or "") == "" and not pop.search:HasFocus())
			y = y - 28
		end
		if eff then
			if r2 then
				-- Knopf in die Berufe: dort steht, wer es kann
				pop.eCur.tip = L.BIS_SUB_CLICK
				pop.eCur:SetScript("OnClick", function() B.OpenRecipe(r2, l2) end)
				pop.who:ClearAllPoints()
				pop.who:SetPoint("TOPLEFT", pop, "TOPLEFT", 10, y)
				pop.who:SetText(L.BIS_JUMP_BTN .. "  " .. ((n2 or 0) > 0 and L.BIS_SUB_WHO:format(n2) or L.BIS_WHO_NOBODY))
				pop.who:SetScript("OnClick", function() B.OpenRecipe(r2, l2) end)
				pop.who:Show()
				y = y - 26
			else
				place(pop.whoNone, y)
				pop.whoNone:SetText(B.EnchantIsItem(slot) and L.BIS_ENCH_ITEM or L.BIS_JUMP_NONE)
				-- der Text kann zweizeilig sein: so viel Platz lassen, wie er braucht
				y = y - math.ceil(pop.whoNone:GetStringHeight() or 12) - 8
			end
		end
		if edit then
			-- gewaehlte oben, dann "keine", dann der Rest. Gleiche Namen nur einmal
			local all, opts, seen = B.EnchantsFor(slot), {}, {}
			if eff then
				local cur = { eff = eff, name = B.EnchantName(slot, eff) }
				opts[1] = cur
				seen[cur.name] = true
				opts[2] = { none = true }
			else
				opts[1] = { none = true }
			end
			if pop.filter then
				-- beim Suchen: die gewaehlte bleibt oben, "keine" faellt weg
				if opts[2] and opts[2].none then table.remove(opts, 2) elseif opts[1] and opts[1].none then table.remove(opts, 1) end
			end
			for _, e in ipairs(all) do
				local fx = B.EnchantEffect(slot, e.eff)
				if not seen[e.name] and (not pop.filter or e.name:lower():find(pop.filter, 1, true) or (fx and fx:lower():find(pop.filter, 1, true))) then
					seen[e.name] = true
					opts[#opts + 1] = e
				end
			end
			if #all > 0 then
				local rows = math.max(1, math.min(8, #opts))
				place(pop.listBox, y, rows * 20 + 8)
				pop.list:Set(#opts, function(row, i)
					row.hasIcon = false
					local e = opts[i]
					local pick = not e.none and e.eff or nil
					local mine = pick == eff
					-- Kopf, Beine, Schultern: Items statt Verzauberer, darum markiert
					local tag = (not e.none and B.EnchantIsItem(slot)) and ("  |cffd0b070" .. L.BIS_ENCH_ITEM_TAG .. "|r") or ""
					local fx = pick and B.EnchantEffect(slot, pick)
					row.text:SetText((mine and CHECK or "") .. (e.none and L.BIS_ENCH_NONE or e.name) .. (fx and ("  |cff9d9d9d(" .. fx .. ")|r") or "") .. tag)
					if mine then row.text:SetTextColor(1, 0.82, 0) else row.text:SetTextColor(0.9, 0.9, 0.9) end
					row:SetScript("OnClick", function()
						if d.onEnch then d.onEnch(slot, pick) end
					end)
					-- Tooltip: was die Verzauberung macht (die Liste setzt das bei jedem Zeichnen neu, darum hier)
					local en = pick and B.Enchant(slot, pick)
					if en then
						row:SetScript("OnEnter", function(self)
							GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
							local shown = false
							if en[1] > 0 then shown = pcall(GameTooltip.SetSpellByID, GameTooltip, en[1]) end
							if (not shown or GameTooltip:NumLines() == 0) and en[2] > 0 then
								GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
								pcall(GameTooltip.SetItemByID, GameTooltip, en[2])
							end
							if GameTooltip:NumLines() == 0 then GameTooltip:AddLine(B.EnchantName(slot, pick), 1, 1, 1) end
							local r3, _, n3 = B.EnchantCraft(slot, pick)
							GameTooltip:AddLine(" ")
							if B.EnchantIsItem(slot) and not r3 then
								GameTooltip:AddLine(L.BIS_ENCH_ITEM, 0.82, 0.69, 0.44, true)
							elseif r3 and (n3 or 0) > 0 then
								GameTooltip:AddLine(L.BIS_SUB_WHO:format(n3), 0.45, 0.9, 0.45)
							else
								GameTooltip:AddLine(L.BIS_JUMP_NONE, 0.7, 0.7, 0.7)
							end
							GameTooltip:Show()
						end)
						row:SetScript("OnLeave", function() GameTooltip:Hide() end)
					end
				end, pop.filter and L.BIS_ENCH_NOHIT or L.BIS_ENCH_NOSLOT)
				y = y - rows * 20 - 14
			else
				place(pop.noEnch, y)
				pop.noEnch:SetText(L.BIS_ENCH_NOSLOT)
				y = y - 18
			end
		end
	else
		pop.eHead:Hide()
		pop.eCur:Hide()
		pop.searchBg:Hide()
		pop.who:Hide()
		pop.whoNone:Hide()
	end
	-- Item aendern, leeren
	if edit then
		y = y - 2
		pop.foot:ClearAllPoints()
		pop.foot:SetPoint("TOPLEFT", pop, "TOPLEFT", 10, y)
		pop.foot:SetText(L.BIS_POP_HINT)
		pop.foot:Show()
		y = y - math.ceil(pop.foot:GetStringHeight() or 24) - 8
		if id then
			pop.clear:ClearAllPoints()
			pop.clear:SetPoint("TOPLEFT", pop, "TOPLEFT", 10, y)
			pop.clear:SetText(L.BIS_POP_CLEAR)
			pop.clear:SetScript("OnClick", function()
				if d.onSet then d.onSet(slot, nil) end
			end)
			pop.clear:Show()
			y = y - 26
		else
			pop.clear:Hide()
		end
	else
		pop.foot:Hide()
		pop.clear:Hide()
	end
	pop:SetHeight(-y + 6)
end
openPop = function(d, b)
	if pop:IsShown() and pop.doll == d and pop.slot == b.slot then
		pop:Hide()
		return
	end
	pop.doll, pop.slot = d, b.slot
	jump:Hide()
	pop.search:SetText("")
	pop.search:ClearFocus()
	pop:ClearAllPoints()
	if b.side == "L" then
		pop:SetPoint("TOPLEFT", b, "TOPRIGHT", 8, 0)
	elseif b.side == "R" then
		pop:SetPoint("TOPRIGHT", b, "TOPLEFT", -8, 0)
	else
		pop:SetPoint("BOTTOM", b, "TOP", 0, 8)
	end
	pop:Show()
	G.Refresh()
end

------------------------------------------------------------
-- Import Fenster (eigene Liste oder Liste eines Spielers)
------------------------------------------------------------
local imp = CreateFrame("Frame", "KeineZeitBiSImport", UIParent, "BackdropTemplate")
imp:SetSize(460, 330)
imp:SetPoint("CENTER", 0, 80)
imp:SetFrameStrata("DIALOG")
imp:Hide()
G.Skin(imp, "menu")
G.Popup(imp)
imp.head = imp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
imp.head:SetPoint("TOPLEFT", 10, -8)
imp.tip = imp:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
imp.tip:SetPoint("TOPLEFT", 10, -28)
imp.tip:SetPoint("RIGHT", -10, 0)
imp.tip:SetJustifyH("LEFT")
local impClose = G.MakeClose(imp)
impClose:SetPoint("TOPRIGHT", 2, 2)
local impFrame = G.Panel(imp, "edit")
impFrame:SetPoint("TOPLEFT", 8, -66)
impFrame:SetPoint("BOTTOMRIGHT", -8, 58)
local impScroll = CreateFrame("ScrollFrame", nil, impFrame, "UIPanelScrollFrameTemplate")
impScroll:SetPoint("TOPLEFT", 6, -6)
impScroll:SetPoint("BOTTOMRIGHT", -28, 6)
local impEdit = CreateFrame("EditBox", nil, impScroll)
impEdit:SetMultiLine(true)
impEdit:SetAutoFocus(false)
impEdit:SetFontObject("ChatFontSmall")
impEdit:SetWidth(400)
impEdit:SetScript("OnEscapePressed", function(self) self:ClearFocus() imp:Hide() end)
impScroll:SetScrollChild(impEdit)
impFrame:EnableMouse(true)
impFrame:SetScript("OnMouseDown", function() impEdit:SetFocus() end)
local impStatus = imp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
impStatus:SetPoint("BOTTOMLEFT", 10, 38)
impStatus:SetPoint("RIGHT", -10, 0)
impStatus:SetJustifyH("LEFT")
local impBtn = G.MakeButton(imp, 150, 22)
impBtn:SetPoint("BOTTOMLEFT", 8, 8)
impEdit:SetScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	if t == "" then impStatus:SetText("") return end
	local l, n = B.ParseWS(t)
	if l then
		local e = 0
		for _ in pairs(l.e) do e = e + 1 end
		impStatus:SetText("|cff73e573" .. L.BIS_IMP_FOUND:format(n, e) .. "|r")
	else
		impStatus:SetText("|cffff6060" .. tostring(n) .. "|r")
	end
end)
-- target: { own = "ms"/"os" } oder { name = ..., key = "ms"/"os" }
local function openImport(target, title)
	imp.target = target
	imp.head:SetText(title)
	imp.tip:SetText(L.BIS_IMP_TIP)
	impBtn:SetText(L.BIS_IMP_DO)
	impEdit:SetText("")
	impStatus:SetText("")
	imp.closedAt = nil
	pop:Hide()
	imp:Show()
	impEdit:SetFocus()
end
impBtn:SetScript("OnClick", function()
	local l, n = B.ParseWS(impEdit:GetText() or "")
	if not l then
		impStatus:SetText("|cffff6060" .. tostring(n) .. "|r")
		return
	end
	local t = imp.target
	if t.own then
		B.SetOwnList(t.own, l)
	elseif t.name then
		B.SetPlayerList(t.name, t.key, l)
	end
	imp:Hide()
	G.Refresh()
end)

------------------------------------------------------------
-- Spec Wahl: Rechtsklick auf MS oder OS
------------------------------------------------------------
local function specLabel(i)
	return P and P.SpecLabel and P.SpecLabel(i) or tostring(i)
end
local specMenu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
specMenu:SetSize(200, 124)
specMenu:SetFrameStrata("FULLSCREEN_DIALOG")
specMenu:Hide()
G.Skin(specMenu, "menu")
G.Popup(specMenu)
specMenu.head = specMenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
specMenu.head:SetPoint("TOPLEFT", 8, -7)
specMenu.btn = {}
for i = 1, 2 do
	local b = G.MakeButton(specMenu, 184, 22)
	b:SetPoint("TOPLEFT", 8, -24 - (i - 1) * 25)
	G.FitText(b)
	specMenu.btn[i] = b
end
-- eigener Name fuer die Liste, zb Tank oder Farm
specMenu.nameHead = specMenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
specMenu.nameHead:SetPoint("TOPLEFT", 8, -78)
specMenu.nameBg, specMenu.name = G.EditBox(specMenu, 184)
specMenu.nameBg:SetPoint("TOPLEFT", 8, -94)
specMenu.name:SetMaxLetters(20)
specMenu.name:SetScript("OnEnterPressed", function(self)
	B.SetListLabel(specMenu.which, self:GetText())
	self:ClearFocus()
	specMenu:Hide()
end)
specMenu.name:SetScript("OnEscapePressed", function(self)
	self:ClearFocus()
	specMenu:Hide()
end)
local function openSpecMenu(anchor, which)
	local o = B.Own()
	if not o then return end
	local cur = which == "ms" and (o.msSpec or 1) or ((o.msSpec or 1) == 1 and 2 or 1)
	specMenu.head:SetText(L.BIS_SPEC_HEAD:format(which == "ms" and "MS" or "OS"))
	specMenu.which = which
	specMenu.nameHead:SetText(L.BIS_LABEL_HEAD)
	specMenu.name:SetText(B.ListLabel(which) or "")
	for i = 1, 2 do
		local b = specMenu.btn[i]
		b:SetText((i == cur and CHECK or "") .. specLabel(i))
		b:SetScript("OnClick", function()
			local ms = which == "ms" and i or (i == 1 and 2 or 1)
			specMenu:Hide()
			if o.msSpec ~= ms then B.SwapSpecs(ms) end
		end)
	end
	specMenu:ClearAllPoints()
	specMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	specMenu.closedAt = nil
	specMenu:Show()
	G.Pin(specMenu)
end

------------------------------------------------------------
-- Seite BiS Gear (alle)
------------------------------------------------------------
local gear = CreateFrame("Frame")
local gstate = { key = "ms" }
B.GearState = gstate
local gTop = CreateFrame("Frame", nil, gear)
gTop:SetPoint("TOPLEFT")
gTop:SetPoint("TOPRIGHT")
gTop:SetHeight(24)
local gMs = G.MakeToggle(gTop, 200, 22)
G.FitText(gMs)
gMs:SetPoint("TOPLEFT")
local gOs = G.MakeToggle(gTop, 200, 22)
G.FitText(gOs)
gOs:SetPoint("LEFT", gMs, "RIGHT", 4, 0)
local gImp = G.MakeButton(gTop, 140, 22)
gImp:SetPoint("TOPRIGHT")
for _, b in ipairs({ gMs, gOs }) do
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	G.Tip(b, function() return L.BIS_SPEC_TIP end)
end
gMs:SetScript("OnClick", function(self, btn)
	if btn == "RightButton" then openSpecMenu(self, "ms") return end
	gstate.key = "ms"
	pop:Hide()
	G.Refresh()
end)
gOs:SetScript("OnClick", function(self, btn)
	if btn == "RightButton" then openSpecMenu(self, "os") return end
	gstate.key = "os"
	pop:Hide()
	G.Refresh()
end)
gImp:SetScript("OnClick", function()
	openImport({ own = gstate.key }, L.BIS_IMP_HEAD:format(gstate.key == "ms" and "MS" or "OS"))
end)
-- Vorschlag eines Offiziers
local gBan = CreateFrame("Frame", nil, gear, "BackdropTemplate")
gBan:SetPoint("TOPLEFT", 0, -28)
gBan:SetPoint("RIGHT")
gBan:SetHeight(28)
G.Skin(gBan, "menu")
gBan.t = gBan:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
gBan.t:SetPoint("LEFT", 8, 0)
gBan.t:SetPoint("RIGHT", -190, 0)
gBan.t:SetJustifyH("LEFT")
local gYes = G.MakeButton(gBan, 86, 20)
gYes:SetPoint("RIGHT", -96, 0)
local gNo = G.MakeButton(gBan, 86, 20)
gNo:SetPoint("RIGHT", -6, 0)
gYes:SetScript("OnClick", function() B.AcceptPending(true) end)
gNo:SetScript("OnClick", function() B.AcceptPending(false) end)
local gMain = G.Panel(gear)
gMain:SetPoint("TOPLEFT", 0, -28)
gMain:SetPoint("BOTTOMRIGHT", 0, 0)
local gDoll = makeDoll(gMain)
gDoll:SetPoint("TOPLEFT", 10, -10)
gDoll:SetPoint("BOTTOMRIGHT", -10, 56)
-- Knopf links neben dem Kopf: farbig, wenn ein Vorschlag offen ist
local gProp = G.MakeToggle(gMain, 90, 22)
gProp:SetPoint("RIGHT", gDoll.slots[1], "LEFT", -12, 0)
local function propCount(o, p)
	local n = 0
	local cur = o[p.l == "m" and "ms" or "os"]
	for _, s in ipairs(B.ALL) do
		if p.list.s[s] ~= cur.s[s] or (p.list.s[s] and p.list.e[s] ~= cur.e[s]) then n = n + 1 end
	end
	return n
end
-- Fenster mit allem, was der Vorschlag aendert: pro Platz Item und Verzauberung, alt und neu
local prop = CreateFrame("Frame", "KeineZeitBiSProp", UIParent, "BackdropTemplate")
prop:SetSize(560, 340)
prop:SetPoint("CENTER", 0, 60)
prop:SetFrameStrata("DIALOG")
prop:Hide()
G.Skin(prop, "menu")
G.Popup(prop)
prop.head = prop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
prop.head:SetPoint("TOPLEFT", 10, -8)
prop.head:SetPoint("RIGHT", -30, 0)
prop.head:SetJustifyH("LEFT")
local propClose = G.MakeClose(prop)
propClose:SetPoint("TOPRIGHT", 2, 2)
local propBox = G.Panel(prop)
propBox:SetPoint("TOPLEFT", 8, -30)
propBox:SetPoint("BOTTOMRIGHT", -8, 40)
local propList = G.MakeList(propBox, 20)
local propHint = prop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
propHint:SetPoint("BOTTOMLEFT", 10, 14)
propHint:SetPoint("RIGHT", -200, 0)
propHint:SetJustifyH("LEFT")
local propYes = G.MakeButton(prop, 120, 22)
propYes:SetPoint("BOTTOMRIGHT", -8, 9)
propYes:SetScript("OnClick", function() B.AcceptPending(true) prop:Hide() end)
-- pro Zeile rechts: gruener Haken = annehmen, rotes X = ablehnen (gilt nur fuer diese Zeile)
local function rowButtons(row)
	if row.pYes then return end
	local function mk(tex, tip)
		local b = CreateFrame("Button", nil, row)
		b:SetSize(18, 18)
		b:SetFrameLevel(row:GetFrameLevel() + 5)
		b:SetNormalTexture(tex)
		b:SetHighlightTexture(tex, "ADD")
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(tip(), 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return b
	end
	row.pNo = mk("Interface\\RaidFrame\\ReadyCheck-NotReady", function() return L.BIS_REJECT end)
	row.pNo:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.pYes = mk("Interface\\RaidFrame\\ReadyCheck-Ready", function() return L.BIS_ACCEPT end)
	row.pYes:SetPoint("RIGHT", row.pNo, "LEFT", -8, 0)
end
local function propName(slot, v, ench)
	if not v then return ench and L.BIS_ENCH_NONE or L.BIS_EMPTY end
	if ench then return B.EnchantName(slot, v) or L.BIS_ENCH_NONE end
	return (itemInfo(v)) or ("#" .. v)
end
local function drawProp()
	if not prop:IsShown() then return end
	local o = B.Own()
	local p = o and o.pending
	if not p then prop:Hide() return end
	local cur = o[p.l == "m" and "ms" or "os"]
	prop.head:SetText(L.BIS_PROP_HEAD:format(p.by or "?", p.l == "m" and "MS" or "OS"))
	propHint:SetText(L.BIS_PROP_HINT)
	propYes:SetText(L.BIS_PROP_ALL_YES)
	local rows = {}
	for _, s in ipairs(B.ALL) do
		local ni, oi = p.list.s[s], cur.s[s]
		if ni ~= oi then rows[#rows + 1] = { s = s, o = oi, n = ni } end
		local ne, oe = ni and p.list.e[s] or nil, cur.e[s]
		if ni and ne ~= oe then rows[#rows + 1] = { s = s, o = oe, n = ne, e = true } end
	end
	propList:Set(#rows, function(row, i)
		local r = rows[i]
		row.hasIcon = true
		row.icon:SetDesaturated(false)
		if r.e then
			row.icon:SetTexture(ENCH_ICON)
		elseif r.n then
			row.icon:SetTexture((select(4, itemInfo(r.n))))
		elseif r.o then
			row.icon:SetTexture((select(4, itemInfo(r.o))))
			row.icon:SetDesaturated(true)
		else
			row.hasIcon = false
		end
		local what = B.SlotName(r.s) .. (r.e and (" " .. L.BIS_HIST_ENCH) or "")
		row.text:SetText(("|cffffd100%s|r  %s  ->  |cffffb347%s|r"):format(what, propName(r.s, r.o, r.e), propName(r.s, r.n, r.e)))
		row.text:SetTextColor(0.9, 0.9, 0.9)
		row.right:SetText("")
		row.rightPad = 60
		rowButtons(row)
		row.pYes:Show()
		row.pNo:Show()
		local part = r.e and "e" or "i"
		row:SetScript("OnClick", nil)
		row.pYes:SetScript("OnClick", function() B.AcceptPendingPart(r.s, part, true) end)
		row.pNo:SetScript("OnClick", function() B.AcceptPendingPart(r.s, part, false) end)
		row:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if not r.e and r.n then
				GameTooltip:SetItemByID(r.n)
			else
				GameTooltip:AddLine(what, 1, 0.82, 0)
			end
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(L.BIS_PROP_ROW_TIP, 0.8, 0.8, 0.8, true)
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end, L.BIS_PROP_EMPTY)
end
G.OnChange(drawProp, { prof = true, bank = true })
gProp:SetScript("OnClick", function()
	local o = B.Own()
	local p = o and o.pending
	if not p then return end
	if prop:IsShown() then prop:Hide() return end
	-- die passende Liste zeigen, damit die markierten Plaetze dazu passen
	gstate.key = p.l == "m" and "ms" or "os"
	pop:Hide()
	prop:Show()
	G.Refresh()
	drawProp()
end)
G.Tip(gProp, function()
	local o = B.Own()
	local p = o and o.pending
	if not p then return L.BIS_PROP_NONE end
	return L.BIS_PROP_TIP:format(p.by or "?", p.l == "m" and "MS" or "OS", propCount(o, p))
end)
local gHint = T.UI.check(gMain, function(on)
	local o = B.Own()
	if o then o.hint = on end
end)
gHint:SetPoint("BOTTOMLEFT", 8, 28)
local gFoot = gMain:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
gFoot:SetPoint("BOTTOMLEFT", 10, 8)
gFoot:SetPoint("RIGHT", -10, 0)
gFoot:SetJustifyH("LEFT")

local function drawGear()
	local o = B.Own()
	if not o then return end
	local msI = o.msSpec or 1
	-- eigener Name zuerst, die Spec dann klein in grau dahinter
	local function tabText(key, spec)
		local own = B.ListLabel(key)
		if own then return own .. "  |cff808080(" .. (P and P.SpecName and P.SpecName(spec) or spec) .. ")|r" end
		return specLabel(spec)
	end
	gMs:SetText("|cff73e573MS|r  " .. tabText("ms", msI))
	gOs:SetText("|cffffd100OS|r  " .. tabText("os", msI == 1 and 2 or 1))
	gMs:SetActive(gstate.key == "ms")
	gOs:SetActive(gstate.key == "os")
	gImp:SetText(L.BIS_IMPORT)
	B.PickLocalProposal()
	local p = o.pending
	gProp:SetText(p and ("|cffffffff" .. L.BIS_PROP_BTN .. "|r") or ("|cff808080" .. L.BIS_PROP_BTN .. "|r"))
	gProp:SetActive(p ~= nil)
	gBan:SetShown(p ~= nil)
	gMain:ClearAllPoints()
	gMain:SetPoint("TOPLEFT", 0, p and -60 or -28)
	gMain:SetPoint("BOTTOMRIGHT")
	if p then
		gBan.t:SetText((p.web and L.BIS_WEB_BANNER or L.BIS_PEND_BANNER):format(p.by or "?", p.l == "m" and "MS" or "OS") .. (p.both and " |cffff8080" .. L.BIS_WEB_BOTH .. "|r" or ""))
		gYes:SetText(L.BIS_ACCEPT)
		gNo:SetText(L.BIS_REJECT)
	end
	local key = gstate.key
	local pend = p and ((p.l == "m") == (key == "ms")) and p.list or nil
	gDoll.Set({
		list = o[key], have = B.HasOwn, enchOk = B.EnchOkOwn, pend = pend, edit = true, who = G.Short((G.RealMe or G.Me)()), class = select(2, UnitClass("player")),
		onSet = function(slot, id) B.SetOwnSlot(key, slot, id, o[key].e[slot]) end,
		onEnch = function(slot, eff) B.SetOwnSlot(key, slot, o[key].s[slot], eff) end,
		-- Vorschlag eines Offiziers nur fuer diesen Platz annehmen oder ablehnen
		onPend = pend and function(slot, yes) B.AcceptPendingSlot(slot, yes) end or nil,
	})
	gHint.text:SetText(L.BIS_HINT_OPT)
	gHint:SetChecked(o.hint)
	gFoot:SetText(L.BIS_GEAR_FOOT2)
end
T.AddPage("bis", gear, drawGear)

------------------------------------------------------------
-- Seite BiS Listen (Offiziere)
------------------------------------------------------------
local lst = CreateFrame("Frame")
local lstate = { view = nil, key = "ms", edit = false, filter = nil }
B.ListState = lstate
local SIDE_W = 230
local lTop = CreateFrame("Frame", nil, lst)
lTop:SetHeight(24)
local lMain = G.Panel(lst)
local lSide = G.Panel(lst)
lSide:SetPoint("TOPRIGHT")
lSide:SetPoint("BOTTOMRIGHT")
lSide:SetWidth(SIDE_W)
-- rechte Seite (Wer braucht das, Einstellungen): eingeklappt, ausser man klappt sie auf. Bei einem Spieler nie
local function sideOpen()
	local a = B.Account()
	return a and a.side == true
end
local function layoutList(full)
	local r = full and 0 or -(SIDE_W + 4)
	lTop:ClearAllPoints()
	lTop:SetPoint("TOPLEFT")
	lTop:SetPoint("TOPRIGHT", r, 0)
	lMain:ClearAllPoints()
	lMain:SetPoint("TOPLEFT", 0, -28)
	lMain:SetPoint("BOTTOMRIGHT", r, 0)
	lSide:SetShown(not full)
end
layoutList(false)

-- oben in der Uebersicht: Suche und neue Liste
local searchBg, search = G.EditBox(lTop, 170, true)
searchBg:SetPoint("LEFT", 0, 0)
search:SetScript("OnTextChanged", function(self)
	if self.clear then self.clear:SetShown((self:GetText() or "") ~= "") end
	local t = (self:GetText() or ""):lower()
	lstate.filter = t ~= "" and t or nil
	if lst:IsVisible() then G.Refresh() end
end)
-- Hinweis im leeren Suchfeld
local searchHint = searchBg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
searchHint:SetPoint("LEFT", 8, 0)
search:HookScript("OnEditFocusGained", function() searchHint:Hide() end)
search:HookScript("OnEditFocusLost", function(self) searchHint:SetShown((self:GetText() or "") == "") end)
search:HookScript("OnTextChanged", function(self) if (self:GetText() or "") ~= "" then searchHint:Hide() end end)
local lSideBtn = G.MakeToggle(lTop, 150, 22)
G.FitText(lSideBtn)
lSideBtn:SetPoint("RIGHT")
lSideBtn:SetScript("OnClick", function()
	local a = B.Account()
	if not a then return end
	a.side = not a.side
	if not a.side and armed and armed.doll and armed.doll.side then armed = nil end
	G.Refresh()
end)
local lAdd = G.MakeButton(lTop, 170, 22)
G.FitText(lAdd)
lAdd:SetPoint("RIGHT", lSideBtn, "LEFT", -6, 0)
-- in der Ansicht eines Spielers: links zurueck, MS, OS. Rechts Bearbeiten, Import, Verlauf, Loeschen
local lBack = G.MakeButton(lTop, 100, 22)
local lMs = G.MakeToggle(lTop, 120, 22)
local lOs = G.MakeToggle(lTop, 120, 22)
local lEdit = G.MakeToggle(lTop, 100, 22)
local lImp = G.MakeButton(lTop, 80, 22)
local lHist = G.MakeButton(lTop, 80, 22)
local lDel = G.MakeButton(lTop, 80, 22)
for _, b in ipairs({ lBack, lMs, lOs, lEdit, lImp, lHist, lDel }) do G.FitText(b) end
lBack:SetPoint("LEFT")
lMs:SetPoint("LEFT", lBack, "RIGHT", 10, 0)
lOs:SetPoint("LEFT", lMs, "RIGHT", 4, 0)
lBack:SetScript("OnClick", function()
	lstate.view, lstate.edit = nil, false
	pop:Hide()
	G.Refresh()
end)
lMs:SetScript("OnClick", function() lstate.key = "ms" pop:Hide() G.Refresh() end)
lOs:SetScript("OnClick", function() lstate.key = "os" pop:Hide() G.Refresh() end)
lEdit:SetScript("OnClick", function() lstate.edit = not lstate.edit G.Refresh() end)
lImp:SetScript("OnClick", function()
	if lstate.view then openImport({ name = lstate.view, key = lstate.key }, L.BIS_IMP_FOR:format(lstate.view, lstate.key == "ms" and "MS" or "OS")) end
end)
local delAsk = 0
lDel:SetScript("OnClick", function()
	if not lstate.view then return end
	if GetTime() - delAsk > 4 then
		delAsk = GetTime()
		lDel:SetText(L.BIS_SURE)
		return
	end
	B.RemoveNoAddon(lstate.view)
	lstate.view = nil
	pop:Hide()
	G.Refresh()
end)

-- Uebersicht
local listArea = CreateFrame("Frame", nil, lMain)
listArea:SetPoint("TOPLEFT", 0, -22)
listArea:SetPoint("BOTTOMRIGHT", 0, 26)
local list = G.MakeList(listArea, 24)
local COLS = { { "BIS_COL_MS", 0.25 }, { "BIS_COL_OS", 0.36 }, { "BIS_COL_HMS", 0.47 }, { "BIS_COL_HOS", 0.555 },
	{ "BIS_COL_EMS", 0.64 }, { "BIS_COL_EOS", 0.725 }, { "BIS_COL_CHG", 0.81 } }
local heads = {}
for i, c in ipairs(COLS) do
	local h = lMain:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	h:SetJustifyH("LEFT")
	h:SetWordWrap(false)
	h.key, h.x, h.i = c[1], c[2], i
	heads[i] = h
end
local headName = lMain:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headName:SetPoint("TOPLEFT", 8, -6)
local lDoll = makeDoll(lMain)
lDoll:SetPoint("TOPLEFT", 10, -10)
lDoll:SetPoint("BOTTOMRIGHT", -10, 30)
-- unten rechts: geplante Verzauberungen gegen die Vorlage vom Raid Check pruefen
local lVz = G.MakeToggle(lMain, 150, 22)
lVz:SetPoint("BOTTOMRIGHT", -8, 6)
lVz:Hide()
local lVzPre = G.MakeButton(lMain, 220, 22)
lVzPre:SetPoint("RIGHT", lVz, "LEFT", -6, 0)
if G.FitText then G.FitText(lVzPre) end
lVzPre:Hide()
local lFoot = lMain:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
lFoot:SetPoint("BOTTOMLEFT", 10, 8)
lFoot:SetPoint("RIGHT", -10, 0)
lFoot:SetJustifyH("LEFT")
-- Vorschlag von der Webseite fuer einen Gildie ohne Addon
local lYes = G.MakeButton(lMain, 86, 20)
lYes:SetPoint("BOTTOMLEFT", 8, 6)
lYes:Hide()
lYes:SetScript("OnClick", function() if lstate.view then B.Web.Decide(lstate.view, true) end end)
local lNo = G.MakeButton(lMain, 86, 20)
lNo:SetPoint("LEFT", lYes, "RIGHT", 4, 0)
lNo:Hide()
lNo:SetScript("OnClick", function() if lstate.view then B.Web.Decide(lstate.view, false) end end)

local function colText(r, i, text, color)
	r.xb = r.xb or {}
	local key = "c" .. i
	local f = r.xb[key]
	if not f then
		f = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		f:SetJustifyH("LEFT")
		f:SetWordWrap(false)
		r.xb[key] = f
	end
	local w = listArea:GetWidth() or 600
	f:ClearAllPoints()
	f:SetPoint("LEFT", r, "LEFT", math.floor(w * COLS[i][2]), 0)
	f:SetWidth(math.floor(w * ((COLS[i + 1] and COLS[i + 1][2] or 1) - COLS[i][2])) - 4)
	f:SetText(text or "")
	if color then f:SetTextColor(color[1], color[2], color[3]) else f:SetTextColor(0.9, 0.9, 0.9) end
	f:Show()
end

local function drawOverview()
	layoutList(not sideOpen())
	lSideBtn:Show()
	lSideBtn:SetText(L.BIS_WHO_NEEDS)
	lSideBtn:SetActive(sideOpen())
	searchHint:SetText(L.BIS_SEARCH)
	searchHint:SetShown((search:GetText() or "") == "" and not search:HasFocus())
	lDoll:Hide()
	lYes:Hide()
	lNo:Hide()
	lFoot:SetPoint("BOTTOMLEFT", 10, 8)
	lVz:Hide()
	lVzPre:Hide()
	listArea:Show()
	headName:Show()
	searchBg:Show()
	lAdd:Show()
	for _, b in ipairs({ lBack, lMs, lOs, lEdit, lImp, lHist, lDel }) do b:Hide() end
	lAdd:SetText(L.BIS_ADD)
	local w = listArea:GetWidth() or 600
	headName:SetText(L.BIS_COL_NAME)
	for _, h in ipairs(heads) do
		h:ClearAllPoints()
		h:SetPoint("TOPLEFT", lMain, "TOPLEFT", math.floor(w * h.x) + 4, -6)
		h:SetWidth(math.floor(w * ((COLS[h.i + 1] and COLS[h.i + 1][2] or 1) - h.x)) - 4)
		h:SetText(L[h.key])
		h:Show()
	end
	local rows = {}
	for name, r in pairs(B.Players()) do
		if not lstate.filter or name:lower():find(lstate.filter, 1, true) then rows[#rows + 1] = { name = name, r = r } end
	end
	table.sort(rows, function(a, b) return a.name < b.name end)
	list:Set(#rows, function(row, i)
		local d = rows[i]
		local r = d.r
		row.hasIcon = false
		local hex = G.ClassHex and G.ClassHex(r.class) or "|cffffffff"
		row.text:SetText(hex .. d.name .. "|r")
		local function have(id) return r.have and r.have[id] or false end
		local hm, nm = count(r.ms, have)
		local ho, no = count(r.os, have)
		colText(row, 1, r.msName ~= "" and r.msName or (nm > 0 and "MS" or "-"))
		colText(row, 2, r.osName ~= "" and r.osName or (no > 0 and "OS" or "-"))
		colText(row, 3, nm > 0 and (r.noAddon and ("?/" .. nm) or (hm .. "/" .. nm)) or "-", (nm > 0 and hm >= nm - 3 and not r.noAddon) and GREEN or nil)
		colText(row, 4, no > 0 and (r.noAddon and ("?/" .. no) or (ho .. "/" .. no)) or "-")
		-- Verzauberungen: hat sein BiS Item die Verzauberung aus der Liste (nur mit neuem Addon bekannt)
		local function ench(l)
			local x, y = 0, 0
			for slot, id in pairs(l.s) do
				local e = l.e[slot]
				if e and not B.NO_ENCH[slot] then
					y = y + 1
					if r.ie and r.ie[id] and r.ie[id][e] then x = x + 1 end
				end
			end
			if y == 0 then return "-" end
			if not r.ie then return "?/" .. y end
			return x .. "/" .. y, x == y and GREEN or nil
		end
		colText(row, 5, ench(r.ms))
		colText(row, 6, ench(r.os))
		local week = changesWeek(r.hist)
		local chg = fmtAgo(r.u)
		local col
		if r.pend or r.wp then
			chg, col = L.BIS_WAITS_S, ORANGE
		elseif week >= 3 and not r.noAddon then
			chg, col = chg .. " (" .. week .. "x)", ORANGE
		end
		colText(row, 7, chg, col)
		row:SetScript("OnClick", function()
			lstate.view, lstate.edit, lstate.key = d.name, false, "ms"
			armed = nil
			G.Refresh()
		end)
		row:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(d.name, 1, 0.82, 0)
			if r.pend or r.wp then GameTooltip:AddLine(r.wp and L.BIS_WEB_YOU or L.BIS_WAITS, ORANGE[1], ORANGE[2], ORANGE[3]) end
			if r.noAddon then GameTooltip:AddLine(L.BIS_NOADDON, 0.7, 0.7, 0.7) end
			if week >= 3 and not r.noAddon then GameTooltip:AddLine(L.BIS_WEEK:format(week), ORANGE[1], ORANGE[2], ORANGE[3]) end
			GameTooltip:AddLine(L.BIS_ROW_TIP, 0.8, 0.8, 0.8, true)
			GameTooltip:Show()
		end)
	end, L.BIS_NONE)
	lFoot:SetText(L.BIS_LIST_FOOT)
end

local function drawPlayer()
	local name = lstate.view
	local r = B.Players()[name]
	if not r then
		lstate.view = nil
		return drawOverview()
	end
	layoutList(true)
	lSideBtn:Hide()
	listArea:Hide()
	headName:Hide()
	for _, h in ipairs(heads) do h:Hide() end
	searchBg:Hide()
	lAdd:Hide()
	for _, b in ipairs({ lBack, lMs, lOs, lEdit, lImp, lHist }) do b:Show() end
	-- rechts von rechts nach links, Loeschen nur bei Gildies ohne Addon
	lDel:SetShown(r.noAddon == true)
	lDel:ClearAllPoints()
	lDel:SetPoint("RIGHT")
	lHist:ClearAllPoints()
	if r.noAddon then lHist:SetPoint("RIGHT", lDel, "LEFT", -4, 0) else lHist:SetPoint("RIGHT") end
	lImp:ClearAllPoints()
	lImp:SetPoint("RIGHT", lHist, "LEFT", -4, 0)
	lEdit:ClearAllPoints()
	lEdit:SetPoint("RIGHT", lImp, "LEFT", -4, 0)
	lDoll:Show()
	lBack:SetText(L.BIS_BACK)
	lMs:SetText("|cff73e573MS|r  " .. (r.msName or ""))
	lOs:SetText("|cffffd100OS|r  " .. (r.osName or ""))
	lMs:SetActive(lstate.key == "ms")
	lOs:SetActive(lstate.key == "os")
	lEdit:SetText(L.BIS_EDIT)
	lEdit:SetActive(lstate.edit)
	lImp:SetText(L.BIS_IMPORT_S)
	lHist:SetText(L.BIS_HIST)
	if GetTime() - delAsk > 4 then lDel:SetText(L.BIS_DELETE) end
	local key = lstate.key
	-- wp: von der Webseite fuer einen Gildie ohne Addon, darueber entscheidet Sascha hier
	local wp = r.wp
	local p = r.pend or wp
	local pend = p and ((p.l == "m") == (key == "ms")) and p.list or nil
	local function have(id) if r.noAddon then return nil end return r.have and r.have[id] or false end
	-- Offizier aendert: von seinem Vorschlag aus weiter, sonst von der Liste des Spielers
	local function base() return B.CopyList(not wp and pend or r[key]) end
	local RCk = T.RaidCheck
	local enchOn = r.ie and function(id, e) return r.ie[id] and r.ie[id][e] or false end or nil
	local check = lstate.vz and RCk and RCk.ListMarks and RCk.ListMarks(name, r.class, r[key], have, enchOn) or nil
	lDoll.Set({
		list = r[key], have = have, enchOk = enchOn, pend = pend, edit = lstate.edit, who = name, class = r.class, check = check,
		title = (G.ClassHex and G.ClassHex(r.class) or "") .. name .. "|r",
		onSet = function(slot, id)
			local l = base()
			l.s[slot] = id
			if not id then l.e[slot] = nil end
			B.SetPlayerList(name, key, l)
		end,
		onEnch = function(slot, eff)
			local l = base()
			if not l.s[slot] then return end
			l.e[slot] = eff
			B.SetPlayerList(name, key, l)
		end,
	})
	lVz:SetShown(RCk and RCk.ListMarks and true or false)
	lVz:SetText(L.RC_LIST_BTN or "BiS VZ prüfen")
	lVz:SetActive(lstate.vz and true or false)
	lVz:SetScript("OnClick", function()
		lstate.vz = not lstate.vz or nil
		G.Refresh()
	end)
	-- Vorlage, gegen die geprueft wird: nur sichtbar, wenn gerade geprueft wird
	lVzPre:SetShown(lstate.vz and RCk and RCk.PresetLabel and true or false)
	if lstate.vz and RCk and RCk.PresetLabel then
		lVzPre:SetText(RCk.PresetLabel(name, r.class))
		lVzPre:SetScript("OnClick", function() RCk.ChoosePreset(name, r.class, G.Refresh) end)
	end
	lYes:SetShown(wp ~= nil)
	lNo:SetShown(wp ~= nil)
	lFoot:SetPoint("BOTTOMLEFT", wp and 190 or 10, 8)
	if wp then
		lYes:SetText(L.BIS_ACCEPT)
		lNo:SetText(L.BIS_REJECT)
		lFoot:SetText(L.BIS_WEB_INFO:format(wp.by or "?", wp.l == "m" and "MS" or "OS") .. (wp.both and " |cffff8080" .. L.BIS_WEB_BOTH2 .. "|r" or ""))
	elseif r.pend then
		lFoot:SetText(L.BIS_PEND_INFO:format(r.pend.by or "?", date("%d.%m. %H:%M", r.pend.t or 0)))
	elseif r.noAddon then
		lFoot:SetText(L.BIS_NOADDON_INFO)
	else
		lFoot:SetText(L.BIS_PLAYER_FOOT:format(fmtAgo(r.u)))
	end
end

-- rechts: wer braucht das, Einstellungen fuer Offiziere
local sHead = lSide:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sHead:SetPoint("TOPLEFT", 12, -12)
local drop = CreateFrame("Button", nil, lSide, "BackdropTemplate")
drop:SetPoint("TOPLEFT", 10, -36)
drop:SetPoint("RIGHT", -10, 0)
drop:SetHeight(46)
G.Skin(drop, "edit")
drop.t = drop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
drop.t:SetPoint("TOPLEFT", 6, -4)
drop.t:SetPoint("BOTTOMRIGHT", -6, 4)
drop.t:SetJustifyH("CENTER")
drop.icon = drop:CreateTexture(nil, "ARTWORK")
drop.icon:SetSize(34, 34)
drop.icon:SetPoint("LEFT", 6, 0)
drop.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
local sideDoll = { side = true, IsVisible = function() return lSide:IsVisible() end }
local function setLookup(_, id)
	lstate.lookup = id
	G.Refresh()
end
sideDoll.onSet = setLookup
local function dropClick()
	local id = cursorItem()
	if id then
		ClearCursor()
		setLookup(nil, id)
		return
	end
	-- danach Shift Klick auf einen Link
	if armed and armed.doll == sideDoll then armed = nil else armed = { doll = sideDoll, slot = 0 } end
	G.Refresh()
end
drop:SetScript("OnClick", dropClick)
drop:SetScript("OnReceiveDrag", dropClick)
local needText = lSide:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
needText:SetPoint("TOPLEFT", drop, "BOTTOMLEFT", 2, -8)
needText:SetPoint("RIGHT", -12, 0)
needText:SetJustifyH("LEFT")
needText:SetSpacing(3)
-- Einstellungen unten
local optHead = lSide:CreateFontString(nil, "OVERLAY", "GameFontNormal")
local rankText = lSide:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
rankText:SetJustifyH("LEFT")
local rMinus = G.MakeButton(lSide, 24, 20)
local rPlus = G.MakeButton(lSide, 24, 20)
rMinus:SetText("-")
rPlus:SetText("+")
rMinus:SetScript("OnClick", function() B.SetThreshold(B.Threshold() - 1) end)
rPlus:SetScript("OnClick", function() B.SetThreshold(B.Threshold() + 1) end)
local popCheck = T.UI.check(lSide, function(on)
	local a = B.Account()
	if a then a.popup = on end
end)
local testBtn = G.MakeButton(lSide, SIDE_W - 24, 22)
optHead:SetPoint("BOTTOMLEFT", 12, 120)
rPlus:SetPoint("TOPRIGHT", optHead, "BOTTOMLEFT", SIDE_W - 26, -4)
rMinus:SetPoint("RIGHT", rPlus, "LEFT", -2, 0)
rankText:SetPoint("TOPLEFT", optHead, "BOTTOMLEFT", 0, -8)
rankText:SetPoint("RIGHT", rMinus, "LEFT", -4, 0)
popCheck:SetPoint("TOPLEFT", optHead, "BOTTOMLEFT", -4, -32)
testBtn:SetPoint("BOTTOMLEFT", 12, 12)
testBtn:SetScript("OnClick", function()
	-- Probe: die Items der ersten Liste mit Eintraegen als Drop
	local ids = {}
	for _, r in pairs(B.Players()) do
		for _, id in pairs(r.ms.s) do
			ids[#ids + 1] = id
			if #ids >= 3 then break end
		end
		if #ids > 0 then break end
	end
	if B.ShowDrops then
		local rows = {}
		for _, id in ipairs(ids) do
			local need, has = B.WhoNeeds(id)
			rows[#rows + 1] = { id = id, need = need, has = has }
		end
		if #rows > 0 then B.ShowDrops(rows) end
	end
end)

local function drawSide()
	sHead:SetText(L.BIS_WHO_NEEDS)
	local id = lstate.lookup
	local waiting = armed ~= nil and armed.doll == sideDoll
	if id then
		local name, _, q, icon = itemInfo(id)
		local c = QUALITY[q or 4] or QUALITY[4]
		drop.icon:SetTexture(icon)
		drop.icon:Show()
		drop.t:ClearAllPoints()
		drop.t:SetPoint("LEFT", drop.icon, "RIGHT", 6, 0)
		drop.t:SetPoint("RIGHT", -6, 0)
		drop.t:SetJustifyH("LEFT")
		drop.t:SetText(name)
		drop.t:SetTextColor(c[1], c[2], c[3])
		local need, has = B.WhoNeeds(id)
		local lines = {}
		for _, e in ipairs(need) do
			lines[#lines + 1] = (G.ClassHex and G.ClassHex(e.class) or "") .. e.name .. "|r  " .. (e.l == "m" and "|cff73e573MS|r" or "|cffffd100OS|r")
				.. (e.new and ("  |cffffb347" .. L.BIS_NEW .. "|r") or "")
		end
		if #need == 0 then lines[#lines + 1] = "|cff808080" .. L.BIS_NOBODY .. "|r" end
		if #has > 0 then
			local names = {}
			for _, e in ipairs(has) do names[#names + 1] = e.name end
			lines[#lines + 1] = "|cff808080" .. L.BIS_HAS_ALREADY:format(table.concat(names, ", ")) .. "|r"
		end
		needText:SetText(table.concat(lines, "\n"))
	else
		drop.icon:Hide()
		drop.t:ClearAllPoints()
		drop.t:SetPoint("TOPLEFT", 6, -4)
		drop.t:SetPoint("BOTTOMRIGHT", -6, 4)
		drop.t:SetJustifyH("CENTER")
		drop.t:SetText(L.BIS_DROP_HERE)
		drop.t:SetTextColor(0.65, 0.65, 0.65)
		needText:SetText("")
	end
	if waiting then
		drop.t:SetText(L.BIS_DROP_WAIT)
		drop.t:SetTextColor(1, 0.82, 0)
	end
	optHead:SetText(L.BIS_OPT)
	rankText:SetText(L.BIS_RANK:format(B.RankName(B.Threshold())))
	local a = B.Account()
	popCheck.text:SetText(L.BIS_POPUP_OPT)
	popCheck:SetChecked(a and a.popup)
	testBtn:SetText(L.BIS_TEST)
end

local function drawListen()
	if not B.IsOfficer() then return end
	if lstate.view then
		drawPlayer()
	else
		drawOverview()
		if sideOpen() then drawSide() end
	end
end
T.AddPage("bisl", lst, drawListen)

------------------------------------------------------------
-- Verlauf (Offiziere)
------------------------------------------------------------
local hist = CreateFrame("Frame", "KeineZeitBiSHist", UIParent, "BackdropTemplate")
hist:SetSize(600, 400)
hist:SetPoint("CENTER", 0, 60)
hist:SetFrameStrata("DIALOG")
hist:Hide()
G.Skin(hist, "menu")
G.Popup(hist)
hist.head = hist:CreateFontString(nil, "OVERLAY", "GameFontNormal")
hist.head:SetPoint("TOPLEFT", 10, -8)
local histClose = G.MakeClose(hist)
histClose:SetPoint("TOPRIGHT", 2, 2)
local histBox = G.Panel(hist)
histBox:SetPoint("TOPLEFT", 8, -30)
histBox:SetPoint("BOTTOMRIGHT", -8, 8)
local histList = G.MakeList(histBox, 20)
-- sortieren nach Datum (neueste oben) oder nach Platz (wie am Charakterfenster, darin neueste oben)
local histSort = "date"
local hDate = G.MakeToggle(hist, 80, 18)
local hSlot = G.MakeToggle(hist, 80, 18)
hSlot:SetPoint("TOPRIGHT", -30, -6)
hDate:SetPoint("RIGHT", hSlot, "LEFT", -4, 0)
local hSortLabel = hist:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hSortLabel:SetPoint("RIGHT", hDate, "LEFT", -6, 0)
local slotOrder = {}
local histOpen = {} -- aufgeklappte Plaetze im Verlauf (bis zum Ausloggen)
for i, s in ipairs(B.ALL) do slotOrder[s] = i end
local drawHist
hDate:SetScript("OnClick", function() histSort = "date" drawHist() end)
hSlot:SetScript("OnClick", function() histSort = "slot" drawHist() end)
-- Text fuer alt oder neu: Item oder Verzauberung
local function histName(e, v)
	if (v or 0) == 0 then return e.k == "e" and L.BIS_ENCH_NONE or L.BIS_EMPTY end
	if e.k == "e" then return B.EnchantName(e.s, v) end
	return (itemInfo(v))
end
drawHist = function()
	local r = B.Players()[lstate.view or ""]
	if not r or not hist:IsShown() then return end
	hist.head:SetText(L.BIS_HIST_HEAD:format(lstate.view))
	hSortLabel:SetText(L.BIS_SORT)
	hDate:SetText(L.BIS_SORT_DATE)
	hSlot:SetText(L.BIS_SORT_SLOT)
	hDate:SetActive(histSort == "date")
	hSlot:SetActive(histSort == "slot")
	local rows = {}
	for i = #(r.hist or {}), 1, -1 do rows[#rows + 1] = r.hist[i] end
	if histSort == "slot" then
		-- pro Platz ein Balken zum Auf und Zuklappen, darin das Neueste oben
		table.sort(rows, function(a, b)
			local x, y = slotOrder[a.s] or 99, slotOrder[b.s] or 99
			if x ~= y then return x < y end
			if a.t ~= b.t then return a.t > b.t end
			return (a.k or "") < (b.k or "")
		end)
		local grouped, count = {}, {}
		for _, e in ipairs(rows) do count[e.s] = (count[e.s] or 0) + 1 end
		local last
		for _, e in ipairs(rows) do
			if e.s ~= last then
				last = e.s
				grouped[#grouped + 1] = { head = e.s, n = count[e.s] }
			end
			if histOpen[e.s] then grouped[#grouped + 1] = e end
		end
		rows = grouped
	end
	histList:Set(#rows, function(row, i)
		local e = rows[i]
		if e.head then
			-- Balken: Platz, Anzahl, Klick klappt auf oder zu
			local open = histOpen[e.head]
			row.hasIcon = false
			row.text:SetText((open and "- " or "+ ") .. B.SlotName(e.head))
			row.text:SetTextColor(1, 0.82, 0)
			row.right:SetText(L.BIS_HIST_COUNT:format(e.n))
			row.right:SetTextColor(0.7, 0.7, 0.7)
			row:SetScript("OnClick", function()
				histOpen[e.head] = not histOpen[e.head] or nil
				drawHist()
			end)
			return
		end
		row.indent = histSort == "slot" and 14 or 0
		row.hasIcon = true
		if e.k == "e" then
			row.icon:SetTexture(ENCH_ICON)
		elseif (e.n or 0) > 0 then
			row.icon:SetTexture((select(4, itemInfo(e.n))))
		elseif (e.o or 0) > 0 then
			row.icon:SetTexture((select(4, itemInfo(e.o))))
			row.icon:SetDesaturated(true)
		else
			row.hasIcon = false
		end
		local what = B.SlotName(e.s) .. (e.k == "e" and (" " .. L.BIS_HIST_ENCH) or "")
		local change = ("%s -> %s"):format(histName(e, e.o), histName(e, e.n))
		local when = date("%d.%m. %H:%M", e.t)
		local list = e.l == "m" and "MS" or "OS"
		if histSort == "slot" then
			-- im Balken steht der Platz schon, darum hier nur Zeit, Liste, wer und was
			row.text:SetText(("|cff9a9aa2%s|r  %s  |cffffd100%s|r  %s%s"):format(when, list, e.w or "?", e.k == "e" and (L.BIS_HIST_ENCH .. ": ") or "", change))
		else
			row.text:SetText(("|cff9a9aa2%s|r  %s  |cffffd100%s|r  %s: %s"):format(when, list, e.w or "?", what, change))
		end
		row.text:SetTextColor(e.k == "e" and BLUE[1] or 0.9, e.k == "e" and BLUE[2] or 0.9, e.k == "e" and BLUE[3] or 0.9)
	end, L.BIS_HIST_NONE)
end
lHist:SetScript("OnClick", function()
	if hist:IsShown() then hist:Hide() return end
	hist.closedAt = nil
	pop:Hide()
	hist:Show()
	drawHist()
end)

------------------------------------------------------------
-- Neue Liste fuer einen Gildie ohne Addon
------------------------------------------------------------
local add = CreateFrame("Frame", nil, lst, "BackdropTemplate")
add:SetSize(300, 96)
add:SetPoint("TOPRIGHT", lAdd, "BOTTOMRIGHT", 0, -4)
add:SetFrameStrata("DIALOG")
add:Hide()
G.Skin(add, "menu")
G.Popup(add)
add.head = add:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
add.head:SetPoint("TOPLEFT", 10, -8)
local addBg, addBox = G.EditBox(add, 280)
addBg:SetPoint("TOPLEFT", 10, -28)
local addBtn = G.MakeButton(add, 130, 22)
addBtn:SetPoint("BOTTOMLEFT", 10, 10)
local addStatus = add:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
addStatus:SetPoint("LEFT", addBtn, "RIGHT", 8, 0)
addStatus:SetPoint("RIGHT", -8, 0)
addStatus:SetJustifyH("LEFT")
local function classInRoster(name)
	local n = G.Call("GetNumGuildMembers") or 0
	for i = 1, n do
		local full, _, _, _, _, _, _, _, _, _, class = G.Call("GetGuildRosterInfo", i)
		if type(full) == "string" and not G.Secret(full) and G.Short(full) == name then return class end
	end
end
addBtn:SetScript("OnClick", function()
	local name = strtrim(addBox:GetText() or "")
	local class = classInRoster(name)
	if not class then
		addStatus:SetText("|cffff6060" .. L.BIS_ADD_NOTFOUND .. "|r")
		return
	end
	if not B.AddNoAddon(name, class) then
		addStatus:SetText("|cffff6060" .. L.BIS_ADD_EXISTS .. "|r")
		return
	end
	add:Hide()
	lstate.view, lstate.key, lstate.edit = name, "ms", true
	G.Refresh()
end)
lAdd:SetScript("OnClick", function()
	if add:IsShown() then add:Hide() return end
	add.head:SetText(L.BIS_ADD_HEAD)
	addBtn:SetText(L.BIS_ADD_DO)
	addStatus:SetText("")
	addBox:SetText("")
	add.closedAt = nil
	add:Show()
	addBox:SetFocus()
end)

------------------------------------------------------------
-- Drop Fenster (Offiziere): oben in der Mitte, verschiebbar
------------------------------------------------------------
local dw = CreateFrame("Frame", "KeineZeitBiSDrops", UIParent, "BackdropTemplate")
dw:SetSize(440, 100)
dw:SetPoint("TOP", 0, -120)
dw:SetFrameStrata("HIGH")
dw:SetClampedToScreen(true)
dw:SetMovable(true)
dw:EnableMouse(true)
dw:RegisterForDrag("LeftButton")
dw:Hide()
G.Skin(dw, "menu")
dw.head = dw:CreateFontString(nil, "OVERLAY", "GameFontNormal")
dw.head:SetPoint("TOPLEFT", 10, -8)
local dwClose = G.MakeClose(dw)
dwClose:SetPoint("TOPRIGHT", 2, 2)
dwClose:SetScript("OnClick", function() dw:Hide() end)
dw:SetScript("OnDragStart", dw.StartMoving)
dw:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	local a = B.Account()
	if a then
		local p, _, rp, x, y = self:GetPoint()
		a.pos = { p, rp, x, y }
	end
end)
local dwRows = {}
local dwItems = {}
local function dwRow(i)
	local r = dwRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, dw)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(32, 32)
	r.icon:SetPoint("TOPLEFT", 0, 0)
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, 0)
	r.name:SetPoint("RIGHT")
	r.name:SetJustifyH("LEFT")
	r.list = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	r.list:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -4)
	r.list:SetPoint("RIGHT")
	r.list:SetJustifyH("LEFT")
	r.list:SetSpacing(2)
	r:SetScript("OnEnter", function(self)
		if not self.id then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local _, link = itemInfo(self.id)
		if link then pcall(GameTooltip.SetHyperlink, GameTooltip, link) end
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	r:SetScript("OnClick", function(self)
		if self.id and IsModifiedClick and IsModifiedClick("CHATLINK") then
			local _, link = itemInfo(self.id)
			chatLink(link)
		end
	end)
	r.kzLinked = true
	dwRows[i] = r
	return r
end
local function layoutDrops()
	local y = -32
	for i, d in ipairs(dwItems) do
		local r = dwRow(i)
		r.id = d.id
		local name, _, q, icon = itemInfo(d.id)
		local c = QUALITY[q or 4] or QUALITY[4]
		r.icon:SetTexture(icon)
		r.name:SetText(name)
		r.name:SetTextColor(c[1], c[2], c[3])
		local lines = {}
		for _, e in ipairs(d.need) do
			lines[#lines + 1] = (G.ClassHex and G.ClassHex(e.class) or "") .. e.name .. "|r  " .. (e.l == "m" and "|cff73e573MS|r" or "|cffffd100OS|r")
				.. (e.new and ("  |cffffb347" .. L.BIS_NEW .. "|r") or "")
		end
		if #d.has > 0 then
			local names = {}
			for _, e in ipairs(d.has) do names[#names + 1] = e.name end
			lines[#lines + 1] = "|cff808080" .. L.BIS_HAS_ALREADY:format(table.concat(names, ", ")) .. "|r"
		end
		r.list:SetText(table.concat(lines, "\n"))
		local h = math.max(34, 20 + #lines * 14)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 10, y)
		r:SetPoint("RIGHT", -10, 0)
		r:SetHeight(h)
		r:Show()
		y = y - h - 8
	end
	for i = #dwItems + 1, #dwRows do dwRows[i]:Hide() end
	dw:SetHeight(-y + 4)
end
function B.ShowDrops(rows)
	if not dw:IsShown() then wipe(dwItems) end
	for _, row in ipairs(rows) do
		local found = false
		for _, d in ipairs(dwItems) do
			if d.id == row.id then found = true end
		end
		if not found then dwItems[#dwItems + 1] = row end
	end
	dw.head:SetText(L.BIS_DROPS)
	local a = B.Account()
	if a and a.pos then
		dw:ClearAllPoints()
		dw:SetPoint(a.pos[1], UIParent, a.pos[2], a.pos[3], a.pos[4])
	end
	layoutDrops()
	dw:Show()
end

------------------------------------------------------------
-- Hinweis fuer den Spieler selbst: steht auf deiner Liste
------------------------------------------------------------
local hint = CreateFrame("Frame", "KeineZeitBiSHint", UIParent, "BackdropTemplate")
hint:SetSize(330, 54)
hint:SetPoint("TOP", 0, -260)
hint:SetFrameStrata("HIGH")
hint:Hide()
G.Skin(hint, "menu")
hint.icon = hint:CreateTexture(nil, "ARTWORK")
hint.icon:SetSize(36, 36)
hint.icon:SetPoint("LEFT", 9, 0)
hint.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
hint.t1 = hint:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hint.t1:SetPoint("TOPLEFT", hint.icon, "TOPRIGHT", 8, -2)
hint.t2 = hint:CreateFontString(nil, "OVERLAY", "GameFontNormal")
hint.t2:SetPoint("TOPLEFT", hint.t1, "BOTTOMLEFT", 0, -3)
hint.t2:SetPoint("RIGHT", -8, 0)
hint.t2:SetJustifyH("LEFT")
hint.t2:SetWordWrap(false)
local hideAt = 0
hint:SetScript("OnUpdate", function(self)
	if GetTime() > hideAt then self:Hide() end
end)
function B.ShowHint(id, l)
	local name, _, q, icon = itemInfo(id)
	local c = QUALITY[q or 4] or QUALITY[4]
	hint.icon:SetTexture(icon)
	hint.t1:SetText(l == "m" and L.BIS_HINT_MS or L.BIS_HINT_OS)
	hint.t1:SetTextColor(0.45, 0.9, 0.45)
	hint.t2:SetText(name)
	hint.t2:SetTextColor(c[1], c[2], c[3])
	hideAt = GetTime() + 10
	hint:Show()
end

------------------------------------------------------------
-- anmelden
------------------------------------------------------------
if G.OnChange then
	G.OnChange(function()
		if hist:IsShown() then drawHist() end
	end)
end
T.Register({
	key = "bis",
	order = 4,
	icon = "Interface\\Icons\\INV_Chest_Plate16",
	name = function() return L.BIS_NAME end,
	desc = function() return L.BIS_DESC end,
	enable = function(on) B.Enable(on) end,
	visible = function() return B.CanSeeGear() end,
	-- ab welchem Rang sichtbar, einstellen koennen nur Offiziere
	rank = {
		get = function() return math.min(B.GearRank(), B.MaxRank()) end,
		set = function(n) B.SetGearRank(n) end,
		canEdit = function() return B.IsOfficer() end,
		label = function()
			local r = math.min(B.GearRank(), B.MaxRank())
			if r >= B.MaxRank() then return L.KT_RANK_ALL end
			return L.KT_RANK_SEE:format(B.RankName(r))
		end,
	},
})
T.Register({
	key = "bisl",
	order = 5,
	icon = "Interface\\Icons\\INV_Misc_Note_01",
	name = function() return L.BISL_NAME end,
	desc = function() return L.BISL_DESC end,
	officer = true,
	visible = function() return B.IsOfficer() end,
	rank = {
		get = function() return B.Threshold() end,
		set = function(n) B.SetThreshold(n) end,
		canEdit = function() return B.IsOfficer() end,
		label = function() return L.KT_RANK_OFF:format(B.RankName(B.Threshold())) end,
	},
})

-- fuer die Einfuehrungen (Tour.lua)
function B.TourParts()
	return { gMs = gMs, gOs = gOs, gImp = gImp, gDoll = gDoll, gProp = gProp, gHint = gHint, pop = pop, imp = imp,
		search = search, lSideBtn = lSideBtn, lAdd = lAdd, lBack = lBack, lMs = lMs, lOs = lOs, lEdit = lEdit, lImp = lImp,
		lHist = lHist, lDel = lDel, list = list, lDoll = lDoll, lVz = lVz, drop = drop, popCheck = popCheck,
		testBtn = testBtn, hist = hist, dw = dw, lstate = lstate, gstate = gstate, lSide = lSide,
		hDate = hDate, hSlot = hSlot, histList = histList }
end
