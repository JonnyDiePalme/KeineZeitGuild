-- Keine Zeit Guildbank: Seite im Fenster. Bestand der Gildenbank, dazu Einstellungen und Hilfe
local G = KeineZeitGuild
if not G or not G.AddModule or not G.Bank then return end
local GB, L = G.Bank, G.L

local COL1, SIDE_W, HEAD, FOOT = 170, 300, 26, 28
local QUALITY = {
	[0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 },
	[4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 },
}
local state = { tab = "stock", fach = 0, item = nil, filter = nil, collapsed = {},
	flt = { sort = "name", q = nil, class = nil, mine = false } }

local page = CreateFrame("Frame")
GB.Page = page
GB.State = state

local function itemInfo(id) return GB.ItemInfo(id) end
local function className(classID)
	if classID == nil then return L.GB_OTHER end
	local n = G.Call("C_Item.GetItemClassInfo", classID) or G.Call("GetItemClassInfo", classID)
	return type(n) == "string" and n or L.GB_OTHER
end
local function head(col)
	local t = page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	t:SetPoint("BOTTOMLEFT", col, "TOPLEFT", 2, 8)
	return t
end
local function label(parent, x, y, font)
	local t = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormalSmall")
	t:SetPoint("TOPLEFT", x, y)
	return t
end

------------------------------------------------------------
-- Bestand: Faecher links, Inhalt rechts. Was wo liegt und was du selbst hast, steht im Tooltip
------------------------------------------------------------
local colTabs, colItems = G.Panel(page), G.Panel(page)
colTabs:SetPoint("TOPLEFT", 0, -HEAD)
colTabs:SetPoint("BOTTOMLEFT", 0, FOOT)
colTabs:SetWidth(COL1)
-- feste Breite statt an zwei Ecken haengen: sonst zeichnet WoW die Liste manchmal erst nach dem Verschieben
colItems:SetPoint("TOPLEFT", colTabs, "TOPRIGHT", 4, 0)
colItems:SetPoint("BOTTOMLEFT", colTabs, "BOTTOMRIGHT", 4, 0)
colItems:SetWidth(400)
-- rechts: Verlauf zum angeklickten Item (wie das Rezept Detail bei den Berufen)
local DET_W = 330
local colDet = G.Panel(page)
colDet:SetPoint("TOPLEFT", colItems, "TOPRIGHT", 4, 0)
colDet:SetPoint("BOTTOMLEFT", colItems, "BOTTOMRIGHT", 4, 0)
colDet:SetWidth(DET_W)
colDet:Hide()
local function layout()
	local det = (state.tab == "stock" and state.item) and (DET_W + 4) or 0
	local w = (page:GetWidth() or 0) - COL1 - 4 - det
	if w > 100 then colItems:SetWidth(w) end
	colDet:SetShown(det > 0)
end
local headTabs, headItems = head(colTabs), head(colItems)

local searchBg, searchBox = G.EditBox(page, 150, true)
searchBg:SetPoint("BOTTOMRIGHT", colItems, "TOPRIGHT", 0, 4)
local searchLabel = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
searchLabel:SetPoint("RIGHT", searchBg, "LEFT", -4, 0)
searchBox:SetScript("OnTextChanged", function(self)
	self.clear:SetShown((self:GetText() or "") ~= "")
	local t = (self:GetText() or ""):lower()
	state.filter = t ~= "" and t or nil
	G.Refresh()
end)

-- Filter wie bei den Berufen: Knopf links vom Suchfeld, Rechtsklick setzt zurueck
local fltBtn = G.MakeButton(page, 90, 20)
fltBtn:SetPoint("RIGHT", searchLabel, "LEFT", -10, 0)

------------------------------------------------------------
-- Markieren: nur fuer dich, pro Gilde. Markiertes leuchtet an der Gildenbank und verschwindet,
-- sobald du es rausgenommen hast
------------------------------------------------------------
local STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
local function marks(g)
	local db = KeineZeitGuildbankDB
	if not db then return {} end
	g = g or (G.ViewGuild and G.ViewGuild()) or GB.Guild()
	if not g then return {} end
	db.marks = db.marks or {}
	-- in der Einfuehrung nur lesen, nichts anlegen (die Gilde ist erfunden)
	if G.demoWorld then return db.marks[g] or {} end
	db.marks[g] = db.marks[g] or {}
	return db.marks[g]
end
GB.Marks = marks
local function isMarked(id, g) return marks(g)[id] == true end
local markBtn = G.MakeButton(page, 90, 20)
markBtn:SetPoint("RIGHT", fltBtn, "LEFT", -6, 0)
G.Tip(markBtn, function() return L.GB_MARK_TIP end)
markBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
markBtn:SetScript("OnClick", function(_, button)
	if button == "RightButton" then
		-- alles auf einmal zuruecksetzen
		wipe(marks())
		if GB.MarksChanged then GB.MarksChanged() end
	else
		state.marking = not state.marking
	end
	G.Refresh()
end)
fltBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
G.Tip(fltBtn, function() return L.GB_FLT_TIP end)
-- haengt am Hauptfenster wie das Filter Menue der Berufe, mit festem dunklem Grund, damit nichts durchscheint
local fmenu = CreateFrame("Frame", "KeineZeitGBFilterMenu", G.MainWin, "BackdropTemplate")
fmenu:SetSize(240, 200)
G.Skin(fmenu, "menu")
G.Popup(fmenu)
fmenu:Hide()
local fTitle = fmenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
fTitle:SetPoint("TOPLEFT", 8, -7)
local fClose = G.MakeClose(fmenu)
fClose:SetPoint("TOPRIGHT", 2, 2)
local fBox = G.Panel(fmenu)
fBox:SetPoint("TOPLEFT", 6, -24)
fBox:SetPoint("BOTTOMRIGHT", -6, 6)
local listFlt = G.MakeList(fBox, 20)

-- links oben die Faecher, darunter ein kleiner Kasten mit Knoepfen fuer den Verlauf
local LOGBOX_H = 104
local tabsArea = CreateFrame("Frame", nil, colTabs)
tabsArea:SetPoint("TOPLEFT")
tabsArea:SetPoint("BOTTOMRIGHT", 0, LOGBOX_H + 4)
local listTabs = G.MakeList(tabsArea, 22)
local logBox = G.Panel(colTabs)
logBox:SetPoint("BOTTOMLEFT", 4, 4)
logBox:SetPoint("BOTTOMRIGHT", -4, 4)
logBox:SetHeight(LOGBOX_H)
local logTitle = logBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
logTitle:SetPoint("TOPLEFT", 8, -7)
local HIST_MODES = { "items", "gold", "stats" }
local logBtns = {}
for i, m in ipairs(HIST_MODES) do
	local b = G.MakeButton(logBox, 100, 22)
	b:SetPoint("TOPLEFT", 6, -2 - i * 25)
	b:SetPoint("RIGHT", -6, 0)
	b:SetScript("OnClick", function()
		state.tab, state.histMode, state.export = "hist", m, false
		G.Refresh()
	end)
	logBtns[m] = b
end
local listItems = G.MakeList(colItems, 20)
-- Detail: Symbol, Name, x, Zusammenfassung, darunter die Eintraege
local dIcon = colDet:CreateTexture(nil, "ARTWORK")
dIcon:SetSize(32, 32)
dIcon:SetPoint("TOPLEFT", 10, -10)
local dName = colDet:CreateFontString(nil, "OVERLAY", "GameFontNormal")
dName:SetPoint("TOPLEFT", dIcon, "TOPRIGHT", 8, -1)
dName:SetPoint("RIGHT", -30, 0)
dName:SetJustifyH("LEFT")
dName:SetWordWrap(false)
local dSub = colDet:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
dSub:SetPoint("TOPLEFT", dName, "BOTTOMLEFT", 0, -3)
dSub:SetPoint("RIGHT", -10, 0)
dSub:SetJustifyH("LEFT")
local dSum = colDet:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
dSum:SetPoint("TOPLEFT", dIcon, "BOTTOMLEFT", 0, -8)
dSum:SetPoint("RIGHT", -10, 0)
dSum:SetJustifyH("LEFT")
local dClose = G.MakeClose(colDet)
dClose:SetPoint("TOPRIGHT", 2, 2)
dClose:SetScript("OnClick", function()
	state.item = nil
	G.Refresh()
end)
local dBody = CreateFrame("Frame", nil, colDet)
dBody:SetPoint("TOPLEFT", 0, -78)
dBody:SetPoint("BOTTOMRIGHT", 0, 0)
local listDet = G.MakeList(dBody, 18)


------------------------------------------------------------
-- Verlauf: links das Protokoll, rechts pro Spieler, Export
------------------------------------------------------------
local colLog, colStats = G.Panel(page), G.Panel(page)
colStats:SetPoint("TOPRIGHT", 0, -HEAD)
colStats:SetPoint("BOTTOMRIGHT", 0, FOOT)
colStats:SetWidth(340)
colLog:SetPoint("TOPLEFT", 0, -HEAD)
colLog:SetPoint("BOTTOMLEFT", 0, FOOT)
colLog:SetWidth(400)
local headLog, headStats = head(colLog), head(colStats)
local listLog = G.MakeList(colLog, 20)
local listStats = G.MakeList(colStats, 34, true)
local histBg, histBox = G.EditBox(page, 150, true)
histBg:SetPoint("BOTTOMRIGHT", colLog, "TOPRIGHT", 0, 4)
local histLabel = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
histLabel:SetPoint("RIGHT", histBg, "LEFT", -4, 0)
histBox:SetScript("OnTextChanged", function(self)
	self.clear:SetShown((self:GetText() or "") ~= "")
	local t = (self:GetText() or ""):lower()
	state.histFilter = t ~= "" and t or nil
	G.Refresh()
end)
local backBtn = G.MakeButton(page, 110, 20)
backBtn:SetPoint("BOTTOMLEFT", colLog, "TOPLEFT", 0, 4)
backBtn:SetScript("OnClick", function()
	state.tab, state.export = "stock", false
	G.Refresh()
end)
local modeBtns = {}
for i, m in ipairs(HIST_MODES) do
	local b = G.MakeButton(page, 110, 20)
	b:SetPoint("LEFT", backBtn, "RIGHT", 8 + (i - 1) * 114, 0)
	b:SetScript("OnClick", function()
		state.histMode, state.export = m, false
		G.Refresh()
	end)
	modeBtns[m] = b
end
headLog:ClearAllPoints()
headLog:SetPoint("LEFT", modeBtns.stats, "RIGHT", 14, 0)
local exportBtn = G.MakeButton(page, 90, 20)
exportBtn:SetPoint("BOTTOMRIGHT", colStats, "TOPRIGHT", 0, 4)

-- Statistik: links zwei Diagramme, rechts die Zusammenfassung
local statL, statR = G.Panel(page), G.Panel(page)
statL:SetAllPoints(colLog)
statR:SetAllPoints(colStats)
statL:Hide()
statR:Hide()
local listSum = G.MakeList(statR, 22)
local rangeBtns = {}
local RANGES = { 7, 14, 30, 90, "all" }
for _, n in ipairs(RANGES) do
	local b = G.MakeButton(statL, 66, 20)
	b:SetScript("OnClick", function()
		state.statRange, state.statDay = n, nil
		G.Refresh()
	end)
	rangeBtns[n] = b
end
-- Kurve im Look vom AH Verlauf: Linie, drei Hilfslinien mit Zahl rechts, Punkt am Ende
local function makeChart()
	local c = CreateFrame("Frame", nil, statL)
	c.title = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	c.title:SetPoint("TOPLEFT", 0, 0)
	c.now = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	c.now:SetPoint("TOPRIGHT", -66, 0)
	c.area = CreateFrame("Button", nil, c)
	c.area:SetPoint("TOPLEFT", 0, -24)
	c.area:SetPoint("BOTTOMRIGHT", -66, 18)
	local bg = c.area:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(1, 1, 1, 0.03)
	c.none = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	c.none:SetPoint("CENTER", c.area, "CENTER", 0, 0)
	c.grid, c.labels, c.segs, c.dates = {}, {}, {}, {}
	for i = 1, 3 do
		local g = c.area:CreateTexture(nil, "BACKGROUND", nil, 1)
		g:SetHeight(1)
		g:SetColorTexture(1, 1, 1, i == 2 and 0.35 or 0.12)
		c.grid[i] = g
		c.labels[i] = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	end
	-- gelber Strich: Tag unter der Maus oder angeklickter Tag
	c.mark = c.area:CreateTexture(nil, "ARTWORK")
	c.mark:SetWidth(1)
	c.mark:SetColorTexture(1, 0.82, 0, 0.6)
	c.dot = c.area:CreateTexture(nil, "OVERLAY")
	c.dot:SetSize(6, 6)
	c.dot:SetColorTexture(1, 1, 1, 1)
	return c
end
local chartGold, chartItems = makeChart(), makeChart()
chartGold:SetPoint("TOPLEFT", statL, "TOPLEFT", 10, -34)
chartGold:SetPoint("RIGHT", statL, "RIGHT", -10, 0)
chartItems:SetPoint("BOTTOMLEFT", statL, "BOTTOMLEFT", 10, 8)
chartItems:SetPoint("RIGHT", statL, "RIGHT", -10, 0)
statL:SetScript("OnSizeChanged", function(self, w, h)
	local ch = math.max(80, ((h or 300) - 54) / 2)
	chartGold:SetHeight(ch)
	chartItems:SetHeight(ch)
end)
local exportBox = G.Panel(page)
exportBox:SetPoint("TOPLEFT", 0, -HEAD)
exportBox:SetPoint("BOTTOMRIGHT", 0, FOOT)
exportBox:Hide()
local exportHint = exportBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
exportHint:SetPoint("TOPLEFT", 10, -8)
local exportFrame = G.Panel(exportBox, "edit")
exportFrame:SetPoint("TOPLEFT", 8, -26)
exportFrame:SetPoint("BOTTOMRIGHT", -8, 8)
local exportScroll = CreateFrame("ScrollFrame", nil, exportFrame, "UIPanelScrollFrameTemplate")
exportScroll:SetPoint("TOPLEFT", 6, -6)
exportScroll:SetPoint("BOTTOMRIGHT", -28, 6)
local exportEdit = CreateFrame("EditBox", nil, exportScroll)
exportEdit:SetMultiLine(true)
exportEdit:SetAutoFocus(false)
exportEdit:SetFontObject("ChatFontSmall")
exportEdit:SetWidth(600)
exportEdit:SetScript("OnEscapePressed", exportEdit.ClearFocus)
exportScroll:SetScrollChild(exportEdit)
exportBtn:SetScript("OnClick", function()
	state.export = not state.export
	G.Refresh()
end)

------------------------------------------------------------
-- Stand unten, Knoepfe oben
------------------------------------------------------------
local stand = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
stand:SetPoint("BOTTOMRIGHT", -18, 6)

-- Knoepfe oben wie bei den Berufen. Sie haengen an der Seite und verschwinden mit ihr
local syncBtn = G.MakeButton(page, 80, 22)
syncBtn:SetPoint("RIGHT", G.SettingsButton, "LEFT", -4, 0)
syncBtn:SetScript("OnClick", function()
	local res = GB.SyncNow()
	if res == true then print(G.CHAT_BANK .. L.GB_SYNC_OK) else print(G.CHAT_BANK .. L.GB_SYNC_WAIT:format(res or 60)) end
end)
G.Tip(syncBtn, function() return L.GB_SYNC_TIP end)
local helpBtn = G.MakeButton(page, 24, 22)
-- oben in der Knopfzeile, darunter der Knopf der Einfuehrung (Grundaddon)
helpBtn:SetPoint("TOPRIGHT", G.MainWin, "TOPRIGHT", -4, -15)
helpBtn:SetText("?")
local function toggle(which)
	if state.tab == which then
		state.tab = state.prevTab or "stock"
	else
		if state.tab ~= "opt" and state.tab ~= "help" then state.prevTab = state.tab end
		state.tab = which
	end
end
helpBtn:SetScript("OnClick", function()
	toggle("help")
	G.Refresh()
end)

------------------------------------------------------------
-- Einstellungen
------------------------------------------------------------
local optBox = G.Panel(page)
optBox:SetPoint("TOPLEFT", 0, 0)
optBox:SetPoint("BOTTOMRIGHT", 0, FOOT)
optBox:Hide()
local function check(parent, y, key, default)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetSize(22, 22)
	c:SetPoint("TOPLEFT", 12, y)
	c.text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	c.text:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.key, c.default = key, default
	c:SetScript("OnClick", function(self)
		KeineZeitGuildbankDB.opts[key] = self:GetChecked() and true or false
	end)
	return c
end
local optAll = label(optBox, 14, -14, "GameFontNormal")
local cChat = check(optBox, -36, "chat", false)
local cTip = check(optBox, -60, "tip", true)

------------------------------------------------------------
-- Hilfe
------------------------------------------------------------
local helpBox = G.Panel(page)
helpBox:SetPoint("TOPLEFT", 0, 0)
helpBox:SetPoint("BOTTOMRIGHT", 0, FOOT)
helpBox:Hide()
-- mit Bildern (Media\help_bank_elvui.png usw.), darum zum Scrollen
local helpScroll = CreateFrame("ScrollFrame", nil, helpBox, "UIPanelScrollFrameTemplate")
helpScroll:SetPoint("TOPLEFT", 12, -10)
helpScroll:SetPoint("BOTTOMRIGHT", -28, 8)
local helpInner = CreateFrame("Frame", nil, helpScroll)
helpInner:SetSize(100, 100)
helpScroll:SetScrollChild(helpInner)
local HELP_IMG = {
	bank_elvui = { w = 1024, h = 623, u = 1, v = 0.6084 }, bank_classic = { w = 1024, h = 623, u = 1, v = 0.6084 },
	bankstat_elvui = { w = 1024, h = 623, u = 1, v = 0.6084 }, bankstat_classic = { w = 1024, h = 623, u = 1, v = 0.6084 },
}
local function fillHelp()
	local function lay()
		local w = math.max(200, (helpBox:GetWidth() or 600) - 50)
		helpInner:SetWidth(w)
		local h = G.RenderHelp and G.RenderHelp(helpInner, w, L.GB_HELP, HELP_IMG, "Interface\\AddOns\\KeineZeitGuildbank\\Media\\") or 100
		helpInner:SetHeight(math.max(100, h))
	end
	lay()
	C_Timer.After(0.05, function() if helpBox:IsShown() then lay() end end)
end

------------------------------------------------------------
-- Zeichnen: Bestand
------------------------------------------------------------
local function drawTabs(b)
	local rows = { { key = 0, name = L.GB_ALL } }
	local nums, total = {}, 0
	for t in pairs(b and b.tabs or {}) do nums[#nums + 1] = t end
	table.sort(nums)
	for _, t in ipairs(nums) do
		local tab = b.tabs[t]
		local n = 0
		for _ in pairs(tab.items or {}) do n = n + 1 end
		total = total + n
		rows[#rows + 1] = { key = t, name = t .. " " .. (tab.name or ""), icon = tab.icon, count = n }
	end
	rows[1].count = total
	if b then rows[#rows + 1] = { gold = true } end
	local worth = GB.Worth and GB.Worth(b)
	if worth then rows[#rows + 1] = { worth = worth } end
	listTabs:Set(#rows, function(r, i)
		local d = rows[i]
		if d.worth then
			r.hasIcon = false
			r.text:SetText(L.GB_WORTH)
			r.text:SetTextColor(0.8, 0.8, 0.8)
			r.right:SetText(GB.Money(d.worth.total))
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(L.GB_WORTH, 1, 0.82, 0)
				local nums = {}
				for t in pairs(d.worth.tabs) do nums[#nums + 1] = t end
				table.sort(nums)
				for _, t in ipairs(nums) do
					local tn = b.tabs[t] and b.tabs[t].name
					GameTooltip:AddDoubleLine((tn and tn ~= "") and tn or L.GB_IN_TAB:format(t), GB.Money(d.worth.tabs[t]), 0.8, 0.8, 0.8, 1, 1, 1)
				end
				GameTooltip:AddLine(L.GB_WORTH_TIP:format(d.worth.priced, d.worth.items), 0.6, 0.6, 0.6, true)
				GameTooltip:Show()
			end)
			return
		end
		if d.gold then
			r.hasIcon = false
			r.text:SetText(L.GB_GOLD)
			r.text:SetTextColor(1, 0.82, 0)
			r.right:SetText(GB.Money(b.money))
			r.sel:SetColorTexture(1, 0.82, 0, 0.10)
			r.sel:Show()
			return
		end
		r.hasIcon = d.icon ~= nil and d.icon ~= 0
		if r.hasIcon then r.icon:SetTexture(d.icon) end
		local off = d.key > 0 and b and GB.IsOffTab(b.guild, d.key)
		r.text:SetText(d.name .. (off and ("  |cffff9040" .. L.GB_OFF_SHORT .. "|r") or ""))
		r.text:SetTextColor(1, 1, 1)
		r.right:SetText(d.count or "")
		r.right:SetTextColor(0.7, 0.7, 0.7)
		if state.fach == d.key then r.sel:Show() end
		local own = b and b.guild == GB.Guild()
		if d.key > 0 and own and G.CanOfficer() then
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(d.name, 1, 1, 1)
				GameTooltip:AddLine(off and L.GB_OFF_IS or L.GB_OFF_NOT, 1, 0.82, 0, true)
				GameTooltip:AddLine(off and L.GB_OFF_TIP_UN or L.GB_OFF_TIP, 0.5, 0.8, 1, true)
				GameTooltip:Show()
			end)
		end
		r:SetScript("OnClick", function(_, button)
			if button == "RightButton" then
				if d.key > 0 and own and G.CanOfficer() then GB.ToggleOffTab(d.key) end
				return
			end
			state.fach = d.key
			G.Refresh()
		end)
	end, "")
end

-- Rezepte: Unterart der Gegenstaende -> Beruf (Nummer wie bei den Berufen)
local RECIPE_CLASS = 9
local RECIPE_LINE = { [1] = 165, [2] = 197, [3] = 202, [4] = 164, [5] = 185, [6] = 171, [7] = 129, [8] = 333, [9] = 356, [10] = 755 }
-- Berufe aller eigenen Chars (aus den Berufen, wenn geladen), sonst nur der aktuelle Char
local function myLines()
	local lines = {}
	local db = G.db
	if db and db.myChars and db.chars then
		for name in pairs(db.myChars) do
			local c = db.chars[name]
			for line in pairs(c and c.profs or {}) do lines[line] = true end
		end
	end
	local p = { G.Call("GetProfessions") }
	for i = 1, 6 do
		if p[i] then
			local line = select(7, G.Call("GetProfessionInfo", p[i]))
			if line then lines[line] = true end
		end
	end
	return lines
end
local function fltCount()
	local f, n = state.flt, 0
	if f.q then n = n + 1 end
	if f.class ~= nil then n = n + 1 end
	if f.sub ~= nil then n = n + 1 end
	if f.mine then n = n + 1 end
	if f.sort ~= "name" then n = n + 1 end
	if f.marked then n = n + 1 end
	return n
end
local function fltReset()
	state.flt = { sort = "name", q = nil, class = nil, mine = false }
end
local classesSeen, subsSeen, subCount = {}, {}, {}
-- Unterart im Spiel nachschlagen, zb bei Rezepten der Beruf, bei Ruestung Stoff oder Platte
local function subName(classID, subID)
	if classID == nil or subID == nil then return L.GB_OTHER end
	local n = G.Call("C_Item.GetItemSubClassInfo", classID, subID) or G.Call("GetItemSubClassInfo", classID, subID)
	return type(n) == "string" and n ~= "" and n or L.GB_OTHER
end

local function drawItems(b)
	local sum, groups, order, shown = {}, {}, {}, 0
	local f = state.flt
	local lines = f.mine and myLines() or nil
	wipe(classesSeen)
	wipe(subsSeen)
	wipe(subCount)
	local subAny = {}
	local where, vsum = {}, {}
	for t, tab in pairs(b and b.tabs or {}) do
		if state.fach == 0 or state.fach == t then
			for id, c in pairs(tab.items or {}) do
				sum[id] = (sum[id] or 0) + c
				where[id] = where[id] or {}
				where[id][#where[id] + 1] = t
			end
			for id, vs in pairs(tab.var or {}) do
				vsum[id] = vsum[id] or {}
				for sfx, c in pairs(vs) do vsum[id][sfx] = (vsum[id][sfx] or 0) + c end
			end
		end
	end
	-- Varianten (zufaellige Verzauberung) als eigene Zeilen: Schluessel Nummer und Variante
	local entries = {}
	for id, c in pairs(sum) do
		local rest = c
		for sfx, vc in pairs(vsum[id] or {}) do
			entries[#entries + 1] = { id = id, sfx = sfx, count = vc }
			rest = rest - vc
		end
		if rest > 0 then entries[#entries + 1] = { id = id, count = rest } end
	end
	for _, en in ipairs(entries) do
		local id, c = en.id, en.count
		local name, link, quality, icon, classID, subID = itemInfo(id)
		local vlink
		if en.sfx then
			vlink = "item:" .. id .. ":0:0:0:0:0:" .. en.sfx
			local vn, vl = G.Call("C_Item.GetItemInfo", vlink)
			if type(vn) ~= "string" then vn, vl = G.Call("GetItemInfo", vlink) end
			if type(vn) == "string" and not G.Secret(vn) then name, link = vn, vl or link end
		end
		if classID ~= nil then
			classesSeen[classID] = className(classID)
			if classID == f.class and subID ~= nil then subsSeen[subID] = subName(classID, subID) end
			-- zaehlen, welche Arten Unterarten haben, damit das Menue es anzeigen kann
			if subID ~= nil then
				subAny[classID] = subAny[classID] or {}
				if not subAny[classID][subID] then
					subAny[classID][subID] = true
					subCount[classID] = (subCount[classID] or 0) + 1
				end
			end
		end
		local keep = not state.filter or name:lower():find(state.filter, 1, true)
		if keep and f.q and (quality or 1) < f.q then keep = false end
		if keep and f.class ~= nil and classID ~= f.class then keep = false end
		if keep and f.class ~= nil and f.sub ~= nil and subID ~= f.sub then keep = false end
		if keep and f.marked and not isMarked(id) then keep = false end
		if keep and lines and not (classID == RECIPE_CLASS and lines[RECIPE_LINE[subID or 0] or 0]) then keep = false end
		if keep then
			-- ist eine Art gewaehlt, wird nach Unterart gruppiert (Rezepte nach Beruf, Ruestung nach Stoff, Leder ...)
			local gname = f.class ~= nil and subName(classID, subID) or className(classID)
			if not groups[gname] then
				groups[gname] = {}
				order[#order + 1] = gname
			end
			local gr = groups[gname]
			-- sonst steht die Unterart als zweite Ebene darunter
			local sname
			if f.class == nil then
				sname = subName(classID, subID)
				if sname == gname then sname = L.GB_OTHER end
			end
			gr[#gr + 1] = { sub = sname, id = id, count = c, name = name, link = link, quality = quality, icon = icon, vlink = vlink, where = where[id] }
			shown = shown + 1
		end
	end
	table.sort(order)
	local rows = {}
	for _, gname in ipairs(order) do
		local gr = groups[gname]
		if f.sort == "count" then
			table.sort(gr, function(a, c)
				if a.count ~= c.count then return a.count > c.count end
				return a.name < c.name
			end)
		else
			table.sort(gr, function(a, c) return a.name < c.name end)
		end
		local closed = state.collapsed[gname] and not state.filter
		rows[#rows + 1] = { group = gname, key = gname, count = #gr, closed = closed }
		if not closed then
			local subs, names = {}, {}
			for _, e in ipairs(gr) do
				local n = e.sub or ""
				if not subs[n] then subs[n], names[#names + 1] = {}, n end
				subs[n][#subs[n] + 1] = e
			end
			-- Sonstiges zuletzt. Nur eine Unterart braucht keine eigene Ueberschrift
			table.sort(names, function(a, c)
				if (a == L.GB_OTHER) ~= (c == L.GB_OTHER) then return c == L.GB_OTHER end
				return a < c
			end)
			for _, n in ipairs(names) do
				local key, zu = gname .. "/" .. n, false
				if #names > 1 then
					zu = state.collapsed[key] and not state.filter
					rows[#rows + 1] = { group = n, key = key, lower = true, count = #subs[n], closed = zu }
				end
				if not zu then
					for _, e in ipairs(subs[n]) do
						e.deep = #names > 1
						rows[#rows + 1] = e
					end
				end
			end
		end
	end
	headItems:SetText(L.GB_ITEMS .. " (" .. shown .. ")")
	listItems:Set(#rows, function(r, i)
		local d = rows[i]
		if d.group then
			r.hasIcon = false
			-- Unterart eingerueckt und blasser
			local gr, gg, gb = 1, 0.82, 0
			if d.lower then r.indent, gr, gg, gb = 12, 0.85, 0.77, 0.54 end
			r.text:SetText((d.closed and "+ " or "- ") .. d.group)
			r.text:SetTextColor(gr, gg, gb)
			r.right:SetText(d.count)
			r.right:SetTextColor(gr, gg, gb)
			r.sel:SetColorTexture(1, 0.82, 0, d.lower and 0.04 or 0.10)
			r.sel:Show()
			r:SetScript("OnClick", function()
				state.collapsed[d.key] = not d.closed
				G.Refresh()
			end)
			return
		end
		r.indent = d.deep and 24 or 12
		r.icon:SetTexture(d.icon)
		-- bei allen Faechern klein dahinter, in welchem Fach es liegt
		local wtxt = ""
		if state.fach == 0 and b and d.where then
			local nm = {}
			table.sort(d.where)
			for _, t in ipairs(d.where) do
				local tn = b.tabs[t] and b.tabs[t].name
				nm[#nm + 1] = (tn and tn ~= "") and tn or L.GB_IN_TAB:format(t)
			end
			wtxt = "  |cff888888" .. table.concat(nm, ", ") .. "|r"
		end
		r.text:SetText(d.name .. wtxt)
		local q = QUALITY[d.quality or 1] or QUALITY[1]
		r.text:SetTextColor(q[1], q[2], q[3])
		local marked = isMarked(d.id)
		if state.item == d.id then r.sel:Show() end
		r.right:SetText((marked and ("|T" .. STAR .. ":14|t ") or "") .. d.count)
		r.right:SetTextColor(1, 1, 1)
		if marked then
			r.sel:SetColorTexture(1, 0.82, 0, 0.10)
			r.sel:Show()
		end
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			-- hier steht der Bestand ausfuehrlich, die kurze Zeile im Item Tooltip waere doppelt
			GB.ownTip = true
			if d.vlink then
				pcall(GameTooltip.SetHyperlink, GameTooltip, d.vlink)
			else
				pcall(GameTooltip.SetItemByID, GameTooltip, d.id)
			end
			GB.ownTip = false
			-- wo es in der Gildenbank liegt und wie viel du selbst hast
			GameTooltip:AddLine(" ")
			local nums = {}
			for t, tab in pairs(b and b.tabs or {}) do
				if tab.items and tab.items[d.id] then nums[#nums + 1] = t end
			end
			table.sort(nums)
			for _, t in ipairs(nums) do
				local tn = b.tabs[t].name
				GameTooltip:AddDoubleLine((tn and tn ~= "") and tn or L.GB_IN_TAB:format(t), b.tabs[t].items[d.id], 0.8, 0.8, 0.8, 1, 1, 1)
			end
			local bags = tonumber((G.Call("C_Item.GetItemCount", d.id) or G.Call("GetItemCount", d.id))) or 0
			local all = tonumber((G.Call("C_Item.GetItemCount", d.id, true) or G.Call("GetItemCount", d.id, true))) or bags
			GameTooltip:AddDoubleLine(L.GB_MY_BAGS, bags, 0.8, 0.8, 0.8, 1, 1, 1)
			GameTooltip:AddDoubleLine(L.GB_MY_BANK, math.max(0, all - bags), 0.8, 0.8, 0.8, 1, 1, 1)
			GameTooltip:AddLine(L.GB_TIP_ITEM, 0.5, 0.8, 1)
			GameTooltip:Show()
		end)
		r.kzLinked = true
		r:SetScript("OnClick", function()
			if IsShiftKeyDown() and d.link then
				pcall(ChatEdit_InsertLink, d.link)
			elseif state.marking then
				local m = marks()
				m[d.id] = (not m[d.id]) or nil
				-- Taschen jetzt merken, auch wenn man schon an der Bank steht
				if m[d.id] and GB.SnapMark then GB.SnapMark(d.id) end
				if GB.MarksChanged then GB.MarksChanged() end
				G.Refresh()
			else
				-- Verlauf zu diesem Item rechts auf und zu
				if state.item == d.id then state.item = nil else state.item = d.id end
				G.Refresh()
			end
		end)
	end, b and L.GB_EMPTY or L.GB_NONE)
end

------------------------------------------------------------

------------------------------------------------------------
-- Zeichnen: Verlauf
------------------------------------------------------------
local KIND = { deposit = "in", withdraw = "out", repair = "out", withdrawForTab = "out", buyTab = "out", move = "move" }
-- was wirklich rein oder raus ging. Ein gekauftes Fach steht im Protokoll zweimal (withdrawForTab und buyTab), das zweite reicht
local function flow(e)
	local dir = e.k ~= "withdrawForTab" and KIND[e.k] or nil
	return (dir == "in" or dir == "out") and dir or nil
end
local function viewGuild() return (G.ViewGuild and G.ViewGuild()) or GB.Guild() end
-- alle Eintraege aus allen Faechern und dem Gold der angeschauten Gilde, neueste zuerst
-- Ergebnis merken, neu nur wenn sich der Verlauf geaendert hat
local entCache, entKey
local function allEntries()
	local out = {}
	if not GB.LogKeys then return out end
	local g = viewGuild()
	local key = tostring(g) .. ":" .. tostring(GB.logVersion)
	if entKey == key and entCache then return entCache end
	for _, key in ipairs(GB.LogKeys(g)) do
		local tl = GB.TabLog(key, g)
		for sq = tl.first, tl.seq do
			local e = tl.e[sq]
			if e then out[#out + 1] = { e = e, gold = key == "g", tab = key } end
		end
	end
	table.sort(out, function(a, b) return (a.e.t or 0) > (b.e.t or 0) end)
	entCache, entKey = out, key
	return out
end
-- Name in Klassenfarbe (aus den Berufen oder der Gildenliste), sonst weiss
local function nameCol(n)
	local cls = G.ClassOf and G.ClassOf(n)
	local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
	if not c then return n or "?" end
	return ("|cff%02x%02x%02x%s|r"):format(math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255), n or "?")
end
-- Item in Qualitaetsfarbe
local function itemCol(id)
	local name, _, q = GB.ItemInfo(id)
	local c = QUALITY[q or 1] or QUALITY[1]
	return ("|cff%02x%02x%02x%s|r"):format(math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), name)
end
-- heute und gestern mit Stunde, aelter nur das Datum
local function whenText(t)
	t = t or 0
	local day, today = date("%Y%m%d", t), date("%Y%m%d", G.Now())
	if day == today then return L.GB_TODAY .. " " .. date("%H", t) .. " " .. L.GB_HOUR end
	if day == date("%Y%m%d", G.Now() - 86400) then return L.GB_YESTERDAY .. " " .. date("%H", t) .. " " .. L.GB_HOUR end
	return date("%d.%m.", t)
end
local function entryText(d)
	local e = d.e
	if e.k == "gap" then return "|cff888888" .. L.GB_GAP .. "|r" end
	local dir = KIND[e.k] or "move"
	local tag = dir == "in" and ("|cff40ff40" .. L.GB_IN .. "|r") or dir == "out" and ("|cffff5a5a" .. L.GB_OUT .. "|r") or ("|cff999999" .. (L["GB_LK_" .. e.k] or e.k) .. "|r")
	local what = d.gold and GB.Money(e.c) or ((e.c or 1) .. "x " .. (e.i and itemCol(e.i) or "?"))
	if e.k == "repair" then what = what .. " (" .. L.GB_LK_repair .. ")" end
	-- Twink: in Klammern, wessen Twink er ist (aus den Mitgliedern)
	local main = G.MainOf and G.MainOf(e.n)
	local who = nameCol(e.n) .. (main and ("  |cff888888(" .. main .. ")|r") or "")
	-- S16: Eintrag kam von einem anderen Spieler, noch nicht selbst am Bankier gesehen
	local src = e.src and ("  |cff777777" .. L.GB_VIA:format(e.src) .. "|r") or ""
	return tag .. " " .. who .. "  " .. what .. src
end
-- Detail rechts: alle Eintraege zu einem Item, neueste zuerst
local function drawDetail(b)
	local id = state.item
	if not id then return end
	local name, _, q, icon = GB.ItemInfo(id)
	dIcon:SetTexture(icon)
	local c = QUALITY[q or 1] or QUALITY[1]
	dName:SetText(name or ("#" .. id))
	dName:SetTextColor(c[1], c[2], c[3])
	local inBank = 0
	for _, tab in pairs(b and b.tabs or {}) do inBank = inBank + ((tab.items and tab.items[id]) or 0) end
	dSub:SetText(L.GB_DET_NOW:format(inBank))
	-- gleiche Person, gleiche Art, gleiche Zeitangabe direkt hintereinander: eine Zeile mit Summe und wie oft
	local rows, nIn, nOut, nE = {}, 0, 0, 0
	local last
	for _, d in ipairs(allEntries()) do
		if not d.gold and d.e.i == id then
			local e = d.e
			local dir = KIND[e.k]
			if dir == "in" then nIn = nIn + (e.c or 1) elseif dir == "out" then nOut = nOut + (e.c or 1) end
			nE = nE + 1
			local when = whenText(e.t)
			if last and last.n == e.n and last.k == e.k and last.when == when then
				last.c, last.x = last.c + (e.c or 1), last.x + 1
			elseif #rows < 300 then
				last = { n = e.n, k = e.k, c = e.c or 1, x = 1, when = when }
				rows[#rows + 1] = last
			else
				last = nil
			end
		end
	end
	-- Ausgleich: was rein und raus nicht erklaeren (Bestand von vor dem Verlauf oder Eintraege, die niemand gelesen hat).
	-- Wird nur angezeigt, nicht gespeichert, und verschwindet von selbst, wenn der Verlauf vollstaendig ist
	local fix = (b and b.tabs) and (inBank - (nIn - nOut)) or 0
	local fixTxt = fix ~= 0 and ("   |cffaaaaaa%s %s%d|r"):format(L.GB_DET_FIX, fix > 0 and "+" or "", fix) or ""
	dSum:SetText(("|cff40ff40%s %d|r   |cffff5a5a%s %d|r%s   |cff999999%s|r"):format(L.GB_IN, nIn, L.GB_OUT, nOut, fixTxt, L.GB_DET_N:format(nE)))
	if fix ~= 0 then rows[#rows + 1] = { fix = fix } end
	listDet:Set(#rows, function(r, i)
		local e = rows[i]
		if e.fix then
			r.text:SetText(("|cffaaaaaa%s%d|r  |cffaaaaaa%s|r"):format(e.fix > 0 and "+" or "", e.fix, L.GB_DET_FIX))
			r.text:SetTextColor(1, 1, 1)
			r.right:SetText(L.GB_DET_FIX_WHY)
			r.right:SetTextColor(0.5, 0.5, 0.5)
			return
		end
		local dir = KIND[e.k] or "move"
		local tag = dir == "in" and ("|cff40ff40+" .. e.c .. "|r") or dir == "out" and ("|cffff5a5a-" .. e.c .. "|r") or ("|cff999999" .. (L["GB_LK_" .. e.k] or e.k) .. " " .. e.c .. "|r")
		local main = G.MainOf and G.MainOf(e.n)
		r.text:SetText(tag .. "  " .. nameCol(e.n) .. (e.x > 1 and ("  |cff888888" .. L.GB_DET_X:format(e.x) .. "|r") or "") .. (main and ("  |cff888888(" .. main .. ")|r") or ""))
		r.text:SetTextColor(1, 1, 1)
		r.right:SetText(e.when)
		r.right:SetTextColor(0.6, 0.6, 0.6)
	end, L.GB_DET_EMPTY)
end
GB.DrawDetail = drawDetail
local function playerStats(entries)
	local p = {}
	for _, d in ipairs(entries) do
		local e, dir = d.e, flow(d.e)
		if dir then
			local name = e.n or "?"
			p[name] = p[name] or { name = name, inItems = 0, inGold = 0, outItems = 0, outGold = 0 }
			local field = (dir == "in" and "in" or "out") .. (d.gold and "Gold" or "Items")
			p[name][field] = p[name][field] + (e.c or 0)
		end
	end
	local list = {}
	for _, st in pairs(p) do list[#list + 1] = st end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end
local function buildExport(entries)
	local out = { "Zeit;Art;Name;Item;ItemID;Anzahl;Kupfer;Fach" }
	for i = #entries, 1, -1 do
		local d, e = entries[i], entries[i].e
		out[#out + 1] = table.concat({ date("%Y-%m-%d %H:00", e.t or 0), e.k or "", e.n or "",
			d.gold and "" or (e.i and (GB.ItemInfo(e.i)) or ""), d.gold and "" or tostring(e.i or ""),
			d.gold and "" or tostring(e.c or 0), d.gold and tostring(e.c or 0) or "", d.gold and "Gold" or tostring(d.tab) }, ";")
	end
	return table.concat(out, "\n")
end
-- Items in hoechstens 8 Arten zusammenfassen
local CAT_OF = { [7] = "trade", [5] = "trade", [0] = "cons", [9] = "recipe", [4] = "armor", [2] = "weapon", [3] = "gem", [1] = "bag", [11] = "bag" }
local CATS = { "trade", "cons", "recipe", "armor", "weapon", "gem", "bag", "misc" }
local function catOf(id)
	local classID = select(5, GB.ItemInfo(id))
	return CAT_OF[classID] or "misc"
end
-- Tage aelter als 90 Tage gibt es nur noch als Summe pro Fach (siehe prune in Log.lua), ohne Name und Item
local function oldDays()
	local out, g = {}, viewGuild()
	for _, k in ipairs(GB.LogKeys and GB.LogKeys(g) or {}) do
		for day, x in pairs(GB.TabLog(k, g).old or {}) do
			local d = out[day] or { gIn = 0, gOut = 0, iIn = 0, iOut = 0 }
			if k == "g" then d.gIn, d.gOut = d.gIn + (x.i or 0), d.gOut + (x.o or 0) else d.iIn, d.iOut = d.iIn + (x.i or 0), d.iOut + (x.o or 0) end
			out[day] = d
		end
	end
	return out
end
-- Tage zusammenrechnen, neuester zuerst
local dayCache, dayKey
local function dayStats(entries)
	if dayKey == entKey and dayCache then return dayCache[1], dayCache[2] end
	local complete = true
	local days, list, cats = {}, {}, {}
	for _, c in ipairs(CATS) do cats[c] = { key = c, inN = 0, outN = 0 } end
	for _, d in ipairs(entries) do
		local e, dir = d.e, flow(d.e)
		if dir then
			local key = date("%Y-%m-%d", e.t or 0)
			local day = days[key]
			if not day then
				day = { key = key, t = e.t or 0, gIn = 0, gOut = 0, iIn = 0, iOut = 0, cat = {} }
				days[key] = day
				list[#list + 1] = day
			end
			local n = e.c or 0
			if d.gold then
				if dir == "in" then day.gIn = day.gIn + n else day.gOut = day.gOut + n end
			elseif e.i then
				local c = catOf(e.i)
				if select(5, GB.ItemInfo(e.i)) == nil then complete = false end
				day.cat[c] = day.cat[c] or { inN = 0, outN = 0 }
				if dir == "in" then
					day.iIn, day.cat[c].inN, cats[c].inN = day.iIn + n, day.cat[c].inN + n, cats[c].inN + n
				else
					day.iOut, day.cat[c].outN, cats[c].outN = day.iOut + n, day.cat[c].outN + n, cats[c].outN + n
				end
			end
		end
	end
	for key, o in pairs(oldDays()) do
		local day = days[key]
		if not day then
			local y, m, d = key:match("^(%d+)-(%d+)-(%d+)$")
			day = { key = key, t = time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }), gIn = 0, gOut = 0, iIn = 0, iOut = 0, cat = {} }
			list[#list + 1] = day
		end
		for _, f in ipairs({ "gIn", "gOut", "iIn", "iOut" }) do day[f] = day[f] + o[f] end
	end
	table.sort(list, function(a, b) return a.key > b.key end)
	-- nur merken, wenn alle Items schon bekannt sind (sonst landen sie falsch bei Sonstiges)
	if complete then dayCache, dayKey = { list, cats }, entKey end
	return list, cats
end
local function buildDayExport(days)
	local out = { "Tag;Gold rein Kupfer;Gold raus Kupfer;Items rein;Items raus" }
	for i = #days, 1, -1 do
		local d = days[i]
		out[#out + 1] = table.concat({ d.key, d.gIn, d.gOut, d.iIn, d.iOut }, ";")
	end
	return table.concat(out, "\n")
end
local function inOut(a, b, money)
	local f = money and GB.Money or tostring
	return "|cff40ff40+" .. f(a) .. "|r  |cffff5a5a-" .. f(b) .. "|r"
end
local histFrames = { colLog, colStats, headLog, headStats, histBg, histLabel, exportBtn, backBtn, exportBox, statL, statR }
for _, m in ipairs(HIST_MODES) do histFrames[#histFrames + 1] = modeBtns[m] end
local CAT_COL = {
	trade = { 0.95, 0.60, 0.20 }, cons = { 0.90, 0.40, 0.80 }, recipe = { 1.00, 0.88, 0.30 }, armor = { 0.35, 0.60, 1.00 },
	weapon = { 0.65, 0.45, 1.00 }, gem = { 0.30, 0.90, 0.90 }, bag = { 0.70, 0.50, 0.30 }, misc = { 0.60, 0.60, 0.60 },
}
local GREEN, RED = { 0.25, 0.85, 0.35 }, { 0.95, 0.30, 0.30 }
local function hex(c) return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255)) end
-- farbiges Feld als kleine Textur, ein Zeichen wie ■ kennt die Schrift im Spiel nicht
local function swatch(c)
	return ("|TInterface\\Buttons\\WHITE8X8:10:10:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255))
end
local function dayName(t) return (L.GB_WD[tonumber(date("%w", t)) + 1] or "") .. " " .. date("%d.%m.", t) end
-- die letzten n Tage, auch leere, aeltester links
local function rangeDays(n, byKey)
	local d = date("*t", time())
	d.hour, d.min, d.sec = 12, 0, 0
	local base, out = time(d), {}
	for k = n - 1, 0, -1 do
		local t = base - k * 86400
		local key = date("%Y-%m-%d", t)
		out[#out + 1] = byKey[key] or { key = key, t = t, gIn = 0, gOut = 0, iIn = 0, iOut = 0, cat = {} }
		out[#out].t = t
	end
	return out
end
-- Stand am Ende von jedem Tag, vom heutigen Bestand rueckwaerts gerechnet. gold oder Items, sc = nur diese Art.
-- Ergebnis: Wert pro Tag (nil vor dem ersten bekannten Tag) und die Tage, an denen vermutlich etwas fehlt
local function curve(days, gold, sc)
	local g, b = viewGuild(), GB.Bank()
	local cur = b and (gold and b.money or not gold and 0) or nil
	if type(cur) ~= "number" or not GB.LogKeys then return {}, {} end
	if not gold then
		for _, tab in pairs(b.tabs or {}) do
			for id, c in pairs(tab.items or {}) do
				if not sc or catOf(id) == sc then cur = cur + c end
			end
		end
	end
	local function dayOf(t) return date("%Y-%m-%d", t or 0) end
	local net, rough, first, full, floor = {}, {}, nil, nil, nil
	for _, k in ipairs(GB.LogKeys(g)) do
		if (k == "g") == gold then
			local tl, start, last = GB.TabLog(k, g), nil, nil
			for day, x in pairs(tl.old or {}) do
				-- die alten Summen kennen keine Art: mit Filter beginnt die Kurve erst danach
				if sc then floor = (not floor or day > floor) and day or floor
				else net[day] = (net[day] or 0) + (x.i or 0) - (x.o or 0) end
				if not start or day < start then start = day end
			end
			for sq = tl.first, tl.seq do
				local e = tl.e[sq]
				local day = e and dayOf(e.t)
				if day and (not start or day < start) then start = day end
				if e and e.k == "gap" then
					-- hier fehlen Eintraege: vom letzten bekannten Tag bis hier gestrichelt
					rough[#rough + 1] = { last or day, day }
				elseif e then
					local dir = flow(e)
					if dir and (gold or e.i and (not sc or catOf(e.i) == sc)) then
						local n = dir == "in" and (e.c or 0) or -(e.c or 0)
						net[day] = (net[day] or 0) + n
						-- erst nach dem gespeicherten Bestand passiert
						if (e.t or 0) > (b.updated or 0) + 3600 then cur = cur + n end
					end
					last = day
				end
			end
			if start then
				first = (not first or start < first) and start or first
				full = (not full or start > full) and start or full
			end
		end
	end
	local vals, dash = {}, {}
	if not first then return vals, dash end
	for i = #days, 1, -1 do
		local key = days[i].key
		-- weiter zurueck gibt es keine Daten, oder die Rechnung geht nicht auf
		if key < first or cur < 0 or floor and key <= floor then break end
		vals[i] = cur
		dash[i] = key <= full and full ~= first
		for _, r in ipairs(rough) do if key >= r[1] and key <= r[2] then dash[i] = true end end
		cur = cur - (net[key] or 0)
	end
	return vals, dash
end
GB.Curve = curve
local function goldText(c) return GB.Money(c >= 10000 and c - c % 10000 or c) end
local function drawChart(c, days, vals, dash, col, fmt, tip)
	local w, h, n = c.area:GetWidth() or 0, c.area:GetHeight() or 0, #days
	if w < 20 or h < 20 or n < 2 then return end
	for _, l in ipairs({ c.segs, c.dates, c.grid, c.labels }) do for _, x in ipairs(l) do x:Hide() end end
	local all, sel = {}, nil
	for i = 1, n do
		if vals[i] then all[#all + 1] = vals[i] end
		if vals[i] and state.statDay == days[i].key then sel = i end
	end
	c.none:SetText(#all == 0 and L.GB_LOG_NONE or "")
	c.dot:SetShown(#all > 0)
	c.mark:Hide()
	c.now:SetText("")
	for _, e in ipairs({ "OnUpdate", "OnEnter", "OnLeave", "OnClick" }) do c.area:SetScript(e, nil) end
	c.show, c.pick = nil, nil
	if #all == 0 then return end
	table.sort(all)
	local lo, mid, hi = all[1], all[math.floor((#all + 1) / 2)], all[#all]
	local function X(i) return (i - 1) / (n - 1) * w end
	local function Y(v) return hi > lo and 5 + (v - lo) / (hi - lo) * (h - 10) or h / 2 end
	for i, v in ipairs({ hi, mid, lo }) do
		local g, t, y = c.grid[i], c.labels[i], Y(v)
		-- in der Mitte nur mit genug Platz, bei nur einem Wert reicht eine Linie
		if i == 2 and (hi == lo or Y(hi) - y >= 14 and y - Y(lo) >= 14) or i ~= 2 and hi > lo then
			g:ClearAllPoints()
			g:SetPoint("BOTTOMLEFT", c.area, "BOTTOMLEFT", 0, y)
			g:SetWidth(w)
			g:Show()
			t:ClearAllPoints()
			t:SetPoint("LEFT", c.area, "BOTTOMLEFT", w + 6, y)
			t:SetText(fmt(v))
			t:Show()
		end
	end
	local k = 0
	local function seg(x1, y1, x2, y2, alpha)
		k = k + 1
		local l = c.segs[k]
		if not l then
			l = c.area:CreateLine(nil, "ARTWORK")
			l:SetThickness(2)
			c.segs[k] = l
		end
		l:SetColorTexture(col[1], col[2], col[3], alpha)
		l:SetStartPoint("BOTTOMLEFT", c.area, x1, y1)
		l:SetEndPoint("BOTTOMLEFT", c.area, x2, y2)
		l:Show()
	end
	for i = 2, n do
		if vals[i - 1] and vals[i] then
			local x1, y1, x2, y2 = X(i - 1), Y(vals[i - 1]), X(i), Y(vals[i])
			if dash[i - 1] or dash[i] then
				-- hier fehlt vermutlich etwas: gestrichelt wie im AH Verlauf
				local m = math.max(1, math.floor(math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 8))
				for j = 0, m - 1 do
					local a, b = (j + 0.25) / m, (j + 0.75) / m
					seg(x1 + (x2 - x1) * a, y1 + (y2 - y1) * a, x1 + (x2 - x1) * b, y1 + (y2 - y1) * b, 0.6)
				end
			else
				seg(x1, y1, x2, y2, 1)
			end
		end
	end
	-- Punkt, Strich und Zahl oben rechts: Tag unter der Maus, sonst der angeklickte, sonst heute
	c.show = function(i)
		local at = i or sel or n
		c.dot:ClearAllPoints()
		c.dot:SetPoint("CENTER", c.area, "BOTTOMLEFT", X(at), Y(vals[at]))
		c.mark:SetShown(at ~= n or sel == n or i == n)
		c.mark:ClearAllPoints()
		c.mark:SetPoint("BOTTOM", c.area, "BOTTOMLEFT", X(at), 0)
		c.mark:SetHeight(h)
		c.now:SetText("|cff888888" .. (at == n and L.GB_TODAY or dayName(days[at].t)) .. "|r  " .. fmt(vals[at]))
		if not i then return GameTooltip:Hide() end
		GameTooltip:SetOwner(c.area, "ANCHOR_CURSOR")
		GameTooltip:AddLine(dayName(days[i].t) .. date("%Y", days[i].t), 1, 0.82, 0)
		GameTooltip:AddDoubleLine(c.title:GetText() or "", fmt(vals[i]), 1, 1, 1, 1, 1, 1)
		tip(days[i])
		if dash[i] then GameTooltip:AddLine(L.GB_GAP, 0.6, 0.6, 0.6, true) end
		GameTooltip:AddLine(L.GB_ST_CLICKDAY, 0.5, 0.8, 1)
		GameTooltip:Show()
	end
	c.show()
	local function near()
		local x = GetCursorPosition() / c.area:GetEffectiveScale() - (c.area:GetLeft() or 0)
		local i = math.max(1, math.min(n, math.floor(x / w * (n - 1) + 1.5)))
		while i < n and not vals[i] do i = i + 1 end
		return i
	end
	c.pick = function(i)
		state.statDay = state.statDay ~= days[i].key and days[i].key or nil
		G.Refresh()
	end
	local function enter()
		local at
		c.area:SetScript("OnUpdate", function()
			local i = near()
			if i ~= at then at = i c.show(i) end
		end)
	end
	c.area:SetScript("OnEnter", enter)
	-- nach einem Klick wird neu gezeichnet, die Maus steht aber noch drauf
	if c.area:IsMouseOver() then enter() end
	c.area:SetScript("OnLeave", function(self) self:SetScript("OnUpdate", nil) c.show() end)
	c.area:SetScript("OnClick", function() c.pick(near()) end)
	for j = 0, 4 do
		local i = 1 + math.floor((n - 1) * j / 4 + 0.5)
		local f = c.dates[j + 1]
		if not f then
			f = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
			c.dates[j + 1] = f
		end
		f:ClearAllPoints()
		f:SetPoint(j == 0 and "TOPLEFT" or j == 4 and "TOPRIGHT" or "TOP", c.area, "BOTTOMLEFT", X(i), -4)
		f:SetText(date(n > 300 and "%d.%m.%y" or "%d.%m.", days[i].t))
		f:Show()
	end
end
-- Zusammenfassung fuer einen Tag oder den ganzen Zeitraum
local function summary(entries, keys)
	local r = { gIn = 0, gOut = 0, iIn = 0, iOut = 0, cats = {}, pin = {}, pout = {} }
	for _, c in ipairs(CATS) do r.cats[c] = { key = c, inN = 0, outN = 0 } end
	for _, d in ipairs(entries) do
		local e, dir = d.e, flow(d.e)
		if dir and keys[date("%Y-%m-%d", e.t or 0)] then
			local n, who = e.c or 0, e.n or "?"
			local pl = dir == "in" and r.pin or r.pout
			pl[who] = pl[who] or { name = who, g = 0, i = 0 }
			if d.gold then
				if dir == "in" then r.gIn = r.gIn + n else r.gOut = r.gOut + n end
				pl[who].g = pl[who].g + n
			elseif e.i then
				local c = r.cats[catOf(e.i)]
				if dir == "in" then r.iIn, c.inN = r.iIn + n, c.inN + n else r.iOut, c.outN = r.iOut + n, c.outN + n end
				pl[who].i = pl[who].i + n
			end
		end
	end
	for day, o in pairs(oldDays()) do
		if keys[day] then for _, f in ipairs({ "gIn", "gOut", "iIn", "iOut" }) do r[f] = r[f] + o[f] end end
	end
	return r
end
local function topList(t, field)
	local out = {}
	for _, p in pairs(t) do if p[field] > 0 then out[#out + 1] = p end end
	table.sort(out, function(a, b) return a[field] > b[field] end)
	while #out > 5 do table.remove(out) end
	return out
end
local function drawStats(entries)
	local sc = state.statCat
	local list = dayStats(entries)
	local byKey = {}
	for _, d in ipairs(list) do byKey[d.key] = d end
	-- "Alle" gibt es erst, wenn mehr als 90 Tage da sind
	local total = list[#list] and math.floor((time() - list[#list].t) / 86400) + 2 or 0
	local range = state.statRange or 30
	if range == "all" and total <= 90 then range = 90 end
	local num = range == "all" and total or range
	local days = rangeDays(num, byKey)
	while range == "all" and #days > 2 and days[1].key < list[#list].key do table.remove(days, 1) end
	local ch = math.max(80, ((statL:GetHeight() or 300) - 54) / 2)
	chartGold:SetHeight(ch)
	chartItems:SetHeight(ch)
	local x = -8
	for i = #RANGES, 1, -1 do
		local n = RANGES[i]
		local b = rangeBtns[n]
		b:SetShown(n ~= "all" or total > 90)
		if n ~= "all" or total > 90 then
			b:ClearAllPoints()
			b:SetPoint("TOPRIGHT", x, -6)
			x = x - 70
		end
		b:SetText(n == "all" and L.GB_ST_ALL or L.GB_ST_RANGE:format(n))
		b:SetActive(n == range)
	end
	-- Farbe passend zum Aussehen (Classic, ElvUI, OneForAll)
	local lineCol, markCol = G.LineColor()
	for _, c in ipairs({ chartGold, chartItems }) do c.mark:SetColorTexture(markCol[1], markCol[2], markCol[3], 0.6) end
	local wd = GB.WorthDays and GB.WorthDays(viewGuild())
	chartGold.title:SetText(L.GB_ST_GOLDCHART)
	local vals, dash = curve(days, true)
	drawChart(chartGold, days, vals, dash, lineCol, goldText, function(d)
		GameTooltip:AddDoubleLine(L.GB_IN, GB.Money(d.gIn), 0.25, 0.85, 0.35, 1, 1, 1)
		GameTooltip:AddDoubleLine(L.GB_OUT, GB.Money(d.gOut), 0.95, 0.3, 0.3, 1, 1, 1)
		if wd and wd[d.key] then GameTooltip:AddDoubleLine(L.GB_WORTH, GB.Money(wd[d.key]), 0.45, 0.75, 1, 1, 1, 1) end
	end)
	-- Items, alle oder nur die rechts angeklickte Art
	chartItems.title:SetText(sc and (L.GB_ST_ITEMCHART .. ": " .. L["GB_CAT_" .. sc]) or L.GB_ST_ITEMCHART)
	vals, dash = curve(days, false, sc)
	drawChart(chartItems, days, vals, dash, sc and CAT_COL[sc] or lineCol, tostring, function(d)
		local any = false
		for _, c in ipairs(CATS) do
			local x = d.cat[c]
			if x and (not sc or sc == c) and x.inN + x.outN > 0 then
				any = true
				local col = CAT_COL[c]
				GameTooltip:AddDoubleLine(L["GB_CAT_" .. c], "|cff40ff40+" .. x.inN .. "|r  |cffff5a5a-" .. x.outN .. "|r", col[1], col[2], col[3], 1, 1, 1)
			end
		end
		if not any and not sc and d.iIn + d.iOut > 0 then
			any = true
			GameTooltip:AddDoubleLine(L.GB_ST_ITEMS, "|cff40ff40+" .. d.iIn .. "|r  |cffff5a5a-" .. d.iOut .. "|r", 1, 1, 1, 1, 1, 1)
		end
		if not any then GameTooltip:AddLine(L.GB_ST_NOTHING, 0.6, 0.6, 0.6) end
	end)
	-- rechts: Tag oder Zeitraum
	local keys = {}
	if state.statDay then keys[state.statDay] = true else for _, d in ipairs(days) do keys[d.key] = true end end
	local sm = summary(entries, keys)
	local rows = {}
	local function add(r) rows[#rows + 1] = r end
	if state.statDay then
		local t = byKey[state.statDay] and byKey[state.statDay].t or 0
		for _, d in ipairs(days) do if d.key == state.statDay then t = d.t end end
		add({ head = dayName(t) .. date("%Y", t) })
		add({ text = L.GB_ST_BACKRANGE, link = true, click = function() state.statDay = nil end })
	else
		add({ head = range == "all" and L.GB_ST_ALLTIME or L.GB_ST_PERIOD:format(num) })
	end
	add({ text = L.GB_ST_GOLD .. " " .. L.GB_IN, right = GB.Money(sm.gIn), col = GREEN })
	add({ text = L.GB_ST_GOLD .. " " .. L.GB_OUT, right = GB.Money(sm.gOut), col = RED })
	local saldo = sm.gIn - sm.gOut
	add({ text = L.GB_ST_SALDO, right = (saldo < 0 and "-" or "+") .. GB.Money(math.abs(saldo)) })
	add({ text = L.GB_ST_ITEMS .. " " .. L.GB_IN .. " / " .. L.GB_OUT, right = "|cff40ff40+" .. sm.iIn .. "|r  |cffff5a5a-" .. sm.iOut .. "|r" })
	add({ head = L.GB_ST_CATS, sub = sc and L.GB_ST_CATOFF or L.GB_ST_CATTIP })
	local maxC = 0
	for _, c in ipairs(CATS) do maxC = math.max(maxC, sm.cats[c].inN, sm.cats[c].outN) end
	for _, c in ipairs(CATS) do
		local x = sm.cats[c]
		if x.inN + x.outN > 0 or sc == c then
			add({ cat = c, text = swatch(CAT_COL[c]) .. " " .. L["GB_CAT_" .. c], right = "|cff40ff40+" .. x.inN .. "|r  |cffff5a5a-" .. x.outN .. "|r",
				inF = maxC > 0 and x.inN / maxC or 0, outF = maxC > 0 and x.outN / maxC or 0, sel = sc == c,
				click = function() state.statCat = sc ~= c and c or nil end })
		end
	end
	local function people(title, t, rest)
		local g, it = topList(t, "g"), topList(t, "i")
		if #g + #it == 0 then return end
		-- Namen gibt es nur fuer die letzten 90 Tage
		add({ head = title, sub = range == "all" and not state.statDay and L.GB_ST_PERIOD:format(90) or nil })
		for _, p in ipairs(g) do add({ text = p.name, right = GB.Money(p.g), click = function() state.histMode, state.histFilter = "gold", p.name:lower() end }) end
		for _, p in ipairs(it) do add({ text = p.name, right = p.i .. " " .. L.GB_ST_ITEMS, click = function() state.histMode, state.histFilter = "items", p.name:lower() end }) end
	end
	people(L.GB_ST_TOPIN, sm.pin)
	people(L.GB_ST_TOPOUT, sm.pout)
	listSum:Set(#rows, function(r, i)
		local x = rows[i]
		r.hasIcon = false
		r.xb = r.xb or {}
		if x.head then
			r.h = x.sub and 36 or 26
			r.text:SetText(x.head)
			r.text:SetTextColor(1, 0.82, 0)
			if x.sub then r.right:SetText("") end
			r.right:SetText(x.sub and ("|cff888888" .. x.sub .. "|r") or "")
		else
			r.text:SetText(x.text)
			r.text:SetTextColor(x.col and x.col[1] or 1, x.col and x.col[2] or 1, x.col and x.col[3] or 1)
			r.right:SetText(x.right or "")
			if x.link then r.text:SetTextColor(0.5, 0.8, 1) end
		end
		if x.cat then
			r.h = 28
			if not r.xb.bin then
				r.xb.bin = r:CreateTexture(nil, "ARTWORK")
				r.xb.bout = r:CreateTexture(nil, "ARTWORK")
			end
			local bw = math.max(10, (r:GetWidth() or 200) - 16)
			r.xb.bin:SetColorTexture(GREEN[1], GREEN[2], GREEN[3], 0.8)
			r.xb.bin:ClearAllPoints()
			r.xb.bin:SetPoint("BOTTOMLEFT", 8, 3)
			r.xb.bin:SetSize(math.max(1, bw * x.inF), 3)
			r.xb.bin:SetShown(x.inF > 0)
			r.xb.bout:SetColorTexture(RED[1], RED[2], RED[3], 0.8)
			r.xb.bout:ClearAllPoints()
			r.xb.bout:SetPoint("BOTTOMLEFT", 8, 0)
			r.xb.bout:SetSize(math.max(1, bw * x.outF), 3)
			r.xb.bout:SetShown(x.outF > 0)
			if x.sel then r.sel:Show() end
		end
		if x.click then
			r:SetScript("OnClick", function()
				x.click()
				if histBox and state.histFilter then histBox:SetText(state.histFilter) end
				G.Refresh()
			end)
		end
	end, "")
end
local function drawHist()
	local mode = state.histMode or "items"
	local all = allEntries()
	local entries = {}
	for _, d in ipairs(all) do
		if mode == "stats" or (mode == "gold") == d.gold then entries[#entries + 1] = d end
	end
	local pw = page:GetWidth() or 0
	local sw = pw < 1150 and 270 or 340
	colStats:SetWidth(sw)
	local w = pw - sw - 4
	if w > 100 then colLog:SetWidth(w) end
	backBtn:SetText(L.GB_LOG_BACK)
	-- Platz oben links: Zurueck, drei Knoepfe, rechts die Suche (nicht bei Statistik)
	local free = w - 118 - (mode == "stats" and 0 or 210)
	local bw = math.max(64, math.min(110, math.floor(free / 3) - 4))
	local short = bw < 104
	for i, m in ipairs(HIST_MODES) do
		local b = modeBtns[m]
		b:SetWidth(bw)
		b:ClearAllPoints()
		b:SetPoint("LEFT", backBtn, "RIGHT", 8 + (i - 1) * (bw + 4), 0)
		b:SetText(short and L["GB_HMS_" .. m] or L["GB_HM_" .. m])
		b:SetActive(m == mode)
	end
	exportBtn:SetText(state.export and L.GB_BACK or L.GB_EXPORT)
	exportBox:SetShown(state.export == true)
	local isStat = mode == "stats"
	for _, f in ipairs({ colLog, colStats, headStats }) do f:SetShown(not state.export and not isStat) end
	headLog:Hide()
	statL:SetShown(not state.export and isStat)
	statR:SetShown(not state.export and isStat)
	histBg:SetShown(not state.export and mode ~= "stats")
	histLabel:SetShown(not state.export and mode ~= "stats")
	if state.export then
		exportHint:SetText(L.GB_EXPORT_HINT)
		exportEdit:SetWidth(math.max(200, (exportScroll:GetWidth() or 600) - 4))
		exportEdit:SetText(mode == "stats" and buildDayExport((dayStats(all))) or buildExport(entries))
		return
	end
	if mode == "stats" then return drawStats(all) end
	local gold = mode == "gold"
	local shown = {}
	for _, d in ipairs(entries) do
		if not state.histFilter or (d.e.n or ""):lower():find(state.histFilter, 1, true) then
			shown[#shown + 1] = d
			if #shown >= 400 then break end
		end
	end
	headLog:SetText((gold and L.GB_HEAD_GOLD or L.GB_HEAD_ITEMS):format(#entries))
	histLabel:SetText(L.GB_SEARCH)
	listLog:Set(#shown, function(r, i)
		local d = shown[i]
		r.hasIcon = not d.gold and d.e.i ~= nil
		if r.hasIcon then r.icon:SetTexture((select(4, GB.ItemInfo(d.e.i)))) end
		r.text:SetText(entryText(d))
		r.text:SetTextColor(1, 1, 1)
		r.right:SetText(whenText(d.e.t))
		r.right:SetTextColor(0.6, 0.6, 0.6)
		if not d.gold and d.e.i then
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				pcall(GameTooltip.SetItemByID, GameTooltip, d.e.i)
				GameTooltip:Show()
			end)
		end
	end, L.GB_HIST_EMPTY)
	local stats = {}
	for _, st in ipairs(playerStats(entries)) do
		if (gold and st.inGold + st.outGold or st.inItems + st.outItems) > 0 then stats[#stats + 1] = st end
	end
	headStats:SetText(L.GB_STATS_HEAD .. "  |cff888888" .. (gold and L.GB_HEAD_GOLD or L.GB_HEAD_ITEMS):format(#entries) .. "|r")
	listStats:Set(#stats, function(r, i)
		local st = stats[i]
		local on = state.histFilter ~= nil and st.name:lower() == state.histFilter
		r.hasIcon = false
		r.text:SetText(nameCol(st.name))
		r.text:SetTextColor(1, 1, 1)
		if gold then
			r.sub:SetText(inOut(st.inGold, st.outGold, true))
		else
			r.sub:SetText(L.GB_ST_ITEMS .. " " .. inOut(st.inItems, st.outItems))
		end
		if on then r.sel:Show() end
		-- nochmal klicken zeigt wieder alle
		r:SetScript("OnClick", function() histBox:SetText(on and "" or st.name) end)
	end, L.GB_HIST_EMPTY)
end

------------------------------------------------------------
-- Filter Menue
------------------------------------------------------------
local function drawFilter()
	local n = fltCount()
	fltBtn:SetText(n > 0 and (L.GB_FLT .. " (" .. n .. ")") or L.GB_FLT)
	fltBtn:SetActive(n > 0)
	if not fmenu:IsShown() then return end
	fTitle:SetText(L.GB_FLT)
	local f = state.flt
	local rows = {
		{ text = L.GB_FLT_RESET, reset = true, click = fltReset },
		{ text = L.GB_FLT_SORT, head = true },
		{ text = L.GB_FLT_NAME, on = f.sort == "name", click = function() f.sort = "name" end },
		{ text = L.GB_FLT_COUNT, on = f.sort == "count", click = function() f.sort = "count" end },
		{ text = L.GB_FLT_MINE, on = f.mine, click = function() f.mine = not f.mine end },
		{ text = L.GB_FLT_MARKED, on = f.marked == true, click = function() f.marked = not f.marked end },
		{ text = L.GB_MARK_CLEAR, reset = true, click = function()
			wipe(marks())
			if GB.MarksChanged then GB.MarksChanged() end
		end },
		{ text = L.GB_FLT_QUAL, head = true },
		{ text = L.GB_FLT_QALL, on = f.q == nil, click = function() f.q = nil end },
		{ text = L.GB_FLT_Q2, on = f.q == 2, click = function() f.q = 2 end },
		{ text = L.GB_FLT_Q3, on = f.q == 3, click = function() f.q = 3 end },
		{ text = L.GB_FLT_Q4, on = f.q == 4, click = function() f.q = 4 end },
		{ text = L.GB_FLT_KIND, head = true },
		{ text = L.GB_FLT_KALL, on = f.class == nil, click = function() f.class, f.sub = nil, nil end },
	}
	local order = {}
	for id, name in pairs(classesSeen) do order[#order + 1] = { id = id, name = name } end
	table.sort(order, function(a, c) return a.name < c.name end)
	for _, e in ipairs(order) do
		local more = (subCount[e.id] or 0) > 1
		rows[#rows + 1] = { text = e.name, on = f.class == e.id, more = more and (f.class == e.id and "-" or "+") or nil, click = function()
			if f.class ~= e.id then f.class, f.sub = e.id, nil end
		end }
		-- unter der gewaehlten Art ihre Unterarten, nur die, die es in der Bank gibt
		if f.class == e.id then
			local subs = {}
			for id, name in pairs(subsSeen) do subs[#subs + 1] = { id = id, name = name } end
			table.sort(subs, function(a, c) return a.name < c.name end)
			if #subs > 1 then
				rows[#rows + 1] = { text = L.GB_FLT_SALL, on = f.sub == nil, sub = true, click = function() f.sub = nil end }
				for _, sb in ipairs(subs) do
					rows[#rows + 1] = { text = sb.name, on = f.sub == sb.id, sub = true, click = function() f.sub = sb.id end }
				end
			end
		end
	end
	fmenu:SetHeight(math.min(560, 46 + #rows * 20))
	listFlt:Set(#rows, function(r, i)
		local d = rows[i]
		r.hasIcon = false
		if d.head then
			r.text:SetText(d.text)
			r.text:SetTextColor(0.6, 0.6, 0.6)
			return
		end
		r.text:SetText((d.sub and "      " or "") .. (d.on and "|cff40ff40>|r " or "   ") .. d.text)
		-- Art mit Unterarten: rechts ein Zeichen zum Aufklappen
		if d.more then
			r.right:SetText("|cff59a6ff[" .. d.more .. "]|r")
		end
		if d.reset then r.text:SetTextColor(1, 0.5, 0.5) else r.text:SetTextColor(1, 1, 1) end
		if d.on then r.sel:Show() end
		r:SetScript("OnClick", function()
			d.click()
			G.Refresh()
		end)
	end, "")
end
fltBtn:SetScript("OnClick", function(_, button)
	if button == "RightButton" then
		fltReset()
		fmenu:Hide()
	elseif fmenu:IsShown() then
		fmenu:Hide()
	else
		fmenu:ClearAllPoints()
		fmenu:SetPoint("TOPRIGHT", searchBg, "BOTTOMRIGHT", 0, -2)
		fmenu:Show()
	end
	G.Refresh()
end)

------------------------------------------------------------
-- Zeichnen: Einstellungen
------------------------------------------------------------
local function drawOpt()
	local o = KeineZeitGuildbankDB.opts
	optAll:SetText(L.GB_OPT_ALL)
	cChat.text:SetText(L.GB_OPT_CHAT)
	cChat:SetChecked(o.chat == true)
	cTip.text:SetText(L.GB_OPT_TIP)
	cTip:SetChecked(o.tip ~= false)
end

------------------------------------------------------------
-- Alles zusammen
------------------------------------------------------------
local stockFrames = { colTabs, colItems, headTabs, headItems, searchBg, searchLabel, fltBtn, markBtn }
local function draw()
	if not page:IsShown() or not KeineZeitGuildbankDB then return end
	local tab = state.tab
	for _, f in ipairs(stockFrames) do f:SetShown(tab == "stock") end
	for _, f in ipairs(histFrames) do f:SetShown(tab == "hist") end
	syncBtn:SetText(L.GB_SYNC .. ((G.CommBusy and G.CommBusy()) and " ..." or ""))
	helpBtn:SetActive(tab == "help")
	optBox:SetShown(tab == "opt")
	helpBox:SetShown(tab == "help")
	local b = GB.Bank()
	local g = G.ViewGuild and G.ViewGuild() or GB.Guild()
	if b and g and b.guild ~= g then b = nil end
	stand:SetText(b and L.GB_STAND:format(date("%d.%m. %H:%M", b.updated), b.by or "?") or L.GB_NONE)
	-- Alter in Farbe: heute gruen, bis eine Woche gelb, aelter rot
	local age = b and (G.Now() - (b.updated or 0)) or 0
	if not b then
		stand:SetTextColor(0.6, 0.6, 0.6)
	elseif age < 86400 then
		stand:SetTextColor(0.5, 0.9, 0.5)
	elseif age < 7 * 86400 then
		stand:SetTextColor(1, 0.82, 0.2)
	else
		stand:SetTextColor(1, 0.4, 0.4)
	end
	if tab == "stock" then
		headTabs:SetText(L.GB_TABS)
		searchLabel:SetText(L.GB_SEARCH)
		drawTabs(b)
		layout()
		local nMarks = 0
		for _ in pairs(marks()) do nMarks = nMarks + 1 end
		markBtn:SetText(nMarks > 0 and (L.GB_MARK .. " (" .. nMarks .. ")") or L.GB_MARK)
		markBtn:SetActive(state.marking == true)
		headItems:SetText("")
		drawItems(b)
		drawDetail(b)
		if state.marking then headItems:SetText(headItems:GetText() .. "  |cffffd100" .. L.GB_MARK_ON .. "|r") end
		drawFilter()
		logTitle:SetText(L.GB_TAB_HIST)
		for _, m in ipairs(HIST_MODES) do logBtns[m]:SetText(L["GB_HM_" .. m]) end
	elseif tab == "hist" then
		drawHist()
	end
	if tab ~= "stock" then fmenu:Hide() end
	if tab == "opt" then
		drawOpt()
	elseif tab == "help" then
		fillHelp()
	end
end
-- beim ersten Zeigen sind die Groessen manchmal noch nicht fertig, darum gleich nochmal zeichnen
page:SetScript("OnShow", function()
	draw()
	C_Timer.After(0, function() if page:IsShown() then draw() end end)
end)
page:SetScript("OnHide", function() fmenu:Hide() end)
page:SetScript("OnSizeChanged", function() if page:IsShown() then draw() end end)

-- fuer die Einfuehrung (Tour.lua)
function GB.TourParts()
	return { page = page, listTabs = listTabs, listItems = listItems, searchBox = searchBox, fltBtn = fltBtn, fmenu = fmenu,
		markBtn = markBtn, logBtns = logBtns, modeBtns = modeBtns, backBtn = backBtn, exportBtn = exportBtn,
		listLog = listLog, listStats = listStats, rangeBtns = rangeBtns, charts = { chartGold, chartItems }, syncBtn = syncBtn, helpBtn = helpBtn,
		histBox = histBox, state = state, listFlt = listFlt }
end
G.AddModule({
	key = "bank",
	order = 2,
	icon = "Interface\\Icons\\INV_Misc_Bag_10",
	name = function() return L.GB_NAME end,
	frame = page,
	refresh = draw,
	settings = function() toggle("opt") end,
	settingsOn = function() return state.tab == "opt" end,
})


------------------------------------------------------------
-- An der Gildenbank: Faecher und Plaetze mit markierten Items leuchten lassen
------------------------------------------------------------
-- deutliche Markierung: dicker goldener Rahmen, leicht eingefaerbt, pulsiert, dazu ein grosser Stern
-- Farbe pulsiert gemeinsam fuer alle Markierungen: Tuerkis zu Weiss, einmal pro Sekunde.
-- Alle 2 Sekunden dazu ein kurzer heller Blitz, der gleich wieder verblasst.
-- Tuerkis und Weiss benutzt das Spiel fuer keine Qualitaet, so geht es neben farbigen Item Rahmen nicht unter
local shown = {}
local driver = CreateFrame("Frame")
local A, B = { 0.1, 0.9, 0.85 }, { 1, 1, 1 }
local acc = 0
driver:SetScript("OnUpdate", function(_, elapsed)
	if not next(shown) then return end
	-- 20 Mal pro Sekunde reicht, sieht gleich aus
	acc = acc + (elapsed or 0)
	if acc < 0.05 then return end
	acc = 0
	local now = GetTime()
	local k = (math.sin(now * 6.283) + 1) / 2
	local r, g, b = A[1] + (B[1] - A[1]) * k, A[2] + (B[2] - A[2]) * k, A[3] + (B[3] - A[3]) * k
	local ph = now % 2
	local flash = ph < 0.3 and (1 - ph / 0.3) or 0
	for f in pairs(shown) do
		for _, e in ipairs(f.edges) do e:SetColorTexture(r, g, b, 1) end
		f.fill:SetColorTexture(r, g, b, 0.25)
		f.flash:SetAlpha(flash * 0.85)
	end
end)
local function makeMarker(parent, anchor)
	local f = CreateFrame("Frame", nil, parent)
	f:SetAllPoints(anchor or parent)
	f:SetFrameLevel((anchor or parent):GetFrameLevel() + 5)
	local fill = f:CreateTexture(nil, "OVERLAY", nil, 6)
	fill:SetAllPoints()
	fill:SetColorTexture(1, 0.82, 0, 0.25)
	f.fill, f.edges = fill, {}
	-- der Blitz: weisse Flaeche, etwas groesser als das Feld, leuchtend ueberlagert
	local fl = f:CreateTexture(nil, "OVERLAY", nil, 7)
	fl:SetPoint("TOPLEFT", -5, 5)
	fl:SetPoint("BOTTOMRIGHT", 5, -5)
	fl:SetColorTexture(1, 1, 1, 1)
	fl:SetBlendMode("ADD")
	fl:SetAlpha(0)
	f.flash = fl
	local function edge(p1, x1, y1, p2, x2, y2, w, h)
		local e = f:CreateTexture(nil, "OVERLAY", nil, 7)
		e:SetColorTexture(1, 0.85, 0.1, 1)
		f.edges[#f.edges + 1] = e
		e:SetPoint(p1, x1, y1)
		e:SetPoint(p2, x2, y2)
		if w then e:SetWidth(w) end
		if h then e:SetHeight(h) end
	end
	edge("TOPLEFT", -1, 1, "TOPRIGHT", 1, 1, nil, 3)
	edge("BOTTOMLEFT", -1, -1, "BOTTOMRIGHT", 1, -1, nil, 3)
	edge("TOPLEFT", -1, 1, "BOTTOMLEFT", -1, -1, 3, nil)
	edge("TOPRIGHT", 1, 1, "BOTTOMRIGHT", 1, -1, 3, nil)
	local star = f:CreateTexture(nil, "OVERLAY", nil, 7)
	star:SetTexture(STAR)
	star:SetSize(18, 18)
	star:SetPoint("TOPLEFT", -4, 4)
	f:SetScript("OnShow", function(self) shown[self] = true end)
	f:SetScript("OnHide", function(self) shown[self] = nil end)
	f:Hide()
	return f
end
GB.MakeMarker = makeMarker
local glows = {}
local function glowOn(btn, on)
	if not btn then return end
	local gl = glows[btn]
	if not gl and on then
		gl = makeMarker(btn)
		glows[btn] = gl
	end
	if gl then gl:SetShown(on) end
end
local function slotButton(slot)
	local col, idx = math.floor((slot - 1) / 14) + 1, (slot - 1) % 14 + 1
	local f = _G.GuildBankFrame
	if f and f.Columns and f.Columns[col] and f.Columns[col].Buttons then return f.Columns[col].Buttons[idx] end
	return _G["GuildBankColumn" .. col .. "Button" .. idx]
end
local function tabButton(t)
	local f = _G.GuildBankFrame
	if f and f.BankTabs and f.BankTabs[t] then return f.BankTabs[t].Button or f.BankTabs[t] end
	return _G["GuildBankTab" .. t .. "Button"] or _G["GuildBankTab" .. t]
end
local function updateGlow()
	local g = GB.Guild()
	local m = marks(g)
	local open = GB.IsOpen and GB.IsOpen()
	local cur = G.Call("GetCurrentGuildBankTab")
	for slot = 1, 98 do
		local btn = slotButton(slot)
		local on = false
		if open and next(m) and cur then
			local link = G.Call("GetGuildBankItemLink", cur, slot)
			local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
			on = id ~= nil and m[id] == true
		end
		glowOn(btn, on)
	end
	-- Faecher, in denen etwas Markiertes liegt (laut letztem Stand)
	local b = GB.BankOf(g)
	for t = 1, 8 do
		local on = false
		if open and b and b.tabs and b.tabs[t] then
			for id in pairs(m) do
				if b.tabs[t].items and b.tabs[t].items[id] then on = true break end
			end
		end
		glowOn(tabButton(t), on)
	end
end

-- Baganator: Zeichen in der Ecke der Item Felder, auch in dessen Gildenbank. Wird von selbst eingeschaltet
-- nur in der Gildenbank von Baganator, nicht in Taschen oder Bank: erkannt am Fenster, in dem das Feld steckt
local function inGuildView(frame)
	local mix = _G.BaganatorSingleViewGuildViewMixin
	if not mix then return false end
	local p, depth = frame, 0
	while p and depth < 15 do
		if p.OnEvent ~= nil and p.OnEvent == mix.OnEvent then return true end
		p = p.GetParent and p:GetParent() or nil
		depth = depth + 1
	end
	return false
end
if Baganator and Baganator.API and Baganator.API.RegisterCornerWidget then
	pcall(Baganator.API.RegisterCornerWidget, "Keine Zeit: markiert", "keinezeit_marked", function(corner, details)
		if corner.isGuild == nil then corner.isGuild = inGuildView(corner.btn or corner) end
		if not corner.isGuild then return false end
		local id = details and (details.itemID or (type(details.itemLink) == "string" and tonumber(details.itemLink:match("item:(%d+)"))))
		if not id then return false end
		return isMarked(id, GB.Guild() or (G.ViewGuild and G.ViewGuild()))
	end, function(itemButton)
		-- kleiner Rahmen in der Ecke fuer Baganator, daran haengt der grosse Rahmen ums ganze Feld.
		-- Blendet Baganator die Ecke aus, verschwindet der Rahmen mit
		local corner = CreateFrame("Frame", nil, itemButton)
		corner:SetSize(16, 16)
		-- Baganator haengt die Ecke um, darum das Feld selbst merken
		corner.btn = itemButton
		local m = makeMarker(corner, itemButton)
		corner:HookScript("OnShow", function() m:Show() end)
		corner:HookScript("OnHide", function() m:Hide() end)
		m:Show()
		return corner
	end, { corner = "top_left", priority = 1 })
end

-- beim Bankier: Lage der markierten Items im Chat, Taschen merken, rausgenommenes Markiertes ist erledigt
local bagStart = {}
local function bagCount(id) return tonumber((G.Call("C_Item.GetItemCount", id) or G.Call("GetItemCount", id))) or 0 end
function GB.SnapMark(id) bagStart[id] = bagCount(id) end
local function announce()
	local g = GB.Guild()
	local m, b = marks(g), GB.BankOf(g)
	if not next(m) then return end
	local parts = {}
	for id in pairs(m) do
		bagStart[id] = bagCount(id)
		local where = {}
		for t, tab in pairs(b and b.tabs or {}) do
			if tab.items and tab.items[id] then where[#where + 1] = (tab.name and tab.name ~= "" and tab.name) or L.GB_IN_TAB:format(t) end
		end
		parts[#parts + 1] = (GB.ItemInfo(id)) .. (#where > 0 and (" (" .. table.concat(where, ", ") .. ")") or "")
	end
	print(G.CHAT_BANK .. L.GB_MARK_AT .. " " .. table.concat(parts, ", "))
end
function GB.MarksChanged()
	if Baganator and Baganator.API and Baganator.API.RequestItemButtonsRefresh then
		pcall(Baganator.API.RequestItemButtonsRefresh, { "Keine Zeit" })
	end
	updateGlow()
end
local mev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "GUILDBANKFRAME_OPENED",
	"GUILDBANKBAGSLOTS_CHANGED", "BAG_UPDATE_DELAYED" }) do
	pcall(mev.RegisterEvent, mev, e)
end
mev:SetScript("OnEvent", function(_, event, a1)
	if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and a1 ~= 10 then return end
	if event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
		if a1 == 10 then wipe(bagStart) C_Timer.After(0.2, updateGlow) end
		return
	end
	if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event == "GUILDBANKFRAME_OPENED" then
		C_Timer.After(1, function()
			announce()
			updateGlow()
		end)
		-- Fachwechsel im Blizzard Fenster: neu leuchten lassen
		-- Merker im eigenen Addon, nie ein Feld auf das Fenster von Blizzard schreiben
		local f = _G.GuildBankFrame
		if f and not GB.bankFrameHooked then
			GB.bankFrameHooked = true
			if f.HookScript then f:HookScript("OnShow", function() C_Timer.After(0.3, updateGlow) end) end
		end
		return
	end
	if event == "GUILDBANKBAGSLOTS_CHANGED" then
		C_Timer.After(0.2, updateGlow)
		return
	end
	if event == "BAG_UPDATE_DELAYED" and GB.IsOpen and GB.IsOpen() then
		local m, done = marks(GB.Guild()), {}
		for id in pairs(m) do
			if bagStart[id] == nil then
				bagStart[id] = bagCount(id)
			elseif bagCount(id) > bagStart[id] then
				m[id] = nil
				done[#done + 1] = (GB.ItemInfo(id))
			end
		end
		if #done > 0 then
			print(G.CHAT_BANK .. L.GB_MARK_DONE .. " " .. table.concat(done, ", "))
			GB.MarksChanged()
			G.Changed()
		end
	end
end)
