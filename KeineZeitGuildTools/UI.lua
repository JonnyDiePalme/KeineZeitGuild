-- Keine Zeit Guild Tools: Seite im Fenster. Links die Tools, rechts das gewaehlte Tool
local G = KeineZeitGuild
if not G or not G.Tools or not G.AddModule then return end
local T, L, P = G.Tools, G.L, G.Tools.Planer

local COL1, HEAD, SIDE_W, SLOT, ROW_H, LABEL_W = 170, 26, 250, 38, 46, 110
local QUALITY = {
	[0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 },
	[4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 },
}
local state = { sel = nil, edit = nil }
T.State = state

local page = CreateFrame("Frame")
T.Page = page
local function head(col, text)
	local t = page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	t:SetPoint("BOTTOMLEFT", col, "TOPLEFT", 2, 8)
	return t
end
local function check(parent, onClick)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetSize(22, 22)
	c.text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	c.text:SetPoint("LEFT", c, "RIGHT", 2, 0)
	c.text:SetJustifyH("LEFT")
	c:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false) end)
	return c
end

------------------------------------------------------------
-- Links: Knopf Einstellungen ganz oben, darunter die eingeschalteten Tools
------------------------------------------------------------
local colList = G.Panel(page)
colList:SetPoint("TOPLEFT", 0, -HEAD)
colList:SetPoint("BOTTOMLEFT", 0, 0)
colList:SetWidth(COL1)
local headList = head(colList)
local setBtn = G.MakeToggle(colList, COL1 - 12, 22)
setBtn:SetPoint("TOPLEFT", 6, -6)
setBtn:SetScript("OnClick", function()
	if state.sel == "__set" then state.sel = state.last else state.sel = "__set" end
	G.Refresh()
end)
-- ab 1.4.4 nur noch ueber den Knopf Einstellungen oben im Fenster (war doppelt)
setBtn:Hide()
-- Knopf Offiziere: nur fuer Offiziere, zeigt dann deren Tools statt der normalen
local offBtn = G.MakeToggle(colList, COL1 - 12, 24)
offBtn:SetPoint("TOPLEFT", 6, -6)
offBtn:SetScript("OnClick", function()
	state.offi = not state.offi or nil
	-- das zuletzt offene Tool dieser Seite
	if state.offi then state.sel = state.lastOffi else state.sel = state.lastNorm end
	G.Refresh()
end)
offBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:AddLine(L.KT_OFFI_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
offBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
offBtn:Hide()
local listArea = CreateFrame("Frame", nil, colList)
listArea:SetPoint("TOPLEFT", 0, -4)
listArea:SetPoint("BOTTOMRIGHT")
local listTools = G.MakeList(listArea, 34)

local content = CreateFrame("Frame", nil, page)
content:SetPoint("TOPLEFT", colList, "TOPRIGHT", 4, 0)
content:SetPoint("BOTTOMRIGHT", 0, 0)

------------------------------------------------------------
-- Einstellungen der Tools: jedes ein und aus
------------------------------------------------------------
local setPage = G.Panel(content)
setPage:SetAllPoints()
local setHead = setPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
setHead:SetPoint("TOPLEFT", 14, -12)
local setTip = setPage:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
setTip:SetPoint("TOPLEFT", setHead, "BOTTOMLEFT", 0, -6)
local setChecks = {}
local credit = setPage:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
credit:SetPoint("BOTTOMLEFT", 14, 12)
credit:SetPoint("RIGHT", -14, 0)
credit:SetJustifyH("LEFT")
local function drawSettings()
	setHead:SetText(L.KT_SET_HEAD)
	setTip:SetText(L.KT_SET_TIP)
	credit:SetText(L.KT_CREDIT)
	local listed = T.Listed()
	for i = #listed + 1, #setChecks do
		local c = setChecks[i]
		c:Hide() c.icon:Hide() c.text:Hide() c.desc:Hide()
		if c.rk then c.rk:Hide() c.rkMinus:Hide() c.rkPlus:Hide() end
	end
	for i, t in ipairs(listed) do
		local c = setChecks[i]
		if not c then
			c = check(setPage, function(on) T.SetEnabled(c.key, on) end)
			c:SetPoint("TOPLEFT", 12, -50 - (i - 1) * 44)
			c.icon = setPage:CreateTexture(nil, "ARTWORK")
			c.icon:SetSize(20, 20)
			c.icon:SetPoint("LEFT", c, "RIGHT", 4, 0)
			c.text:ClearAllPoints()
			c.text:SetPoint("LEFT", c.icon, "RIGHT", 6, 6)
			c.desc = setPage:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
			c.desc:SetPoint("TOPLEFT", c.text, "BOTTOMLEFT", 0, -3)
			setChecks[i] = c
		end
		c.key = t.key
		c:Show() c.icon:Show() c.text:Show() c.desc:Show()
		c.icon:SetTexture(t.icon)
		c.text:SetText(t.name())
		c.desc:SetText(t.desc and t.desc() or "")
		c:SetChecked(T.Enabled(t.key))
		-- ab welchem Rang sichtbar: nur fuer Offiziere einstellbar, gilt fuer die ganze Gilde
		local rk = t.rank
		local okEdit = rk and pcall(rk.canEdit) and rk.canEdit()
		if okEdit then
			if not c.rk then
				c.rk = setPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
				c.rk:SetPoint("LEFT", c.text, "RIGHT", 18, 0)
				c.rkMinus = G.MakeButton(setPage, 22, 18)
				c.rkPlus = G.MakeButton(setPage, 22, 18)
				c.rkMinus:SetText("-")
				c.rkPlus:SetText("+")
				c.rkMinus:SetPoint("LEFT", c.rk, "RIGHT", 8, 0)
				c.rkPlus:SetPoint("LEFT", c.rkMinus, "RIGHT", 2, 0)
				for _, b in ipairs({ c.rkMinus, c.rkPlus }) do
					b:SetScript("OnEnter", function(self)
						GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
						GameTooltip:AddLine(L.KT_RANK_TIP, 1, 1, 1, true)
						GameTooltip:Show()
					end)
					b:SetScript("OnLeave", function() GameTooltip:Hide() end)
				end
			end
			c.rk:SetText(rk.label())
			c.rkMinus:SetScript("OnClick", function() rk.set(rk.get() - 1) end)
			c.rkPlus:SetScript("OnClick", function() rk.set(rk.get() + 1) end)
			c.rk:Show() c.rkMinus:Show() c.rkPlus:Show()
		elseif c.rk then
			c.rk:Hide() c.rkMinus:Hide() c.rkPlus:Hide()
		end
	end
end

------------------------------------------------------------
-- Planer
------------------------------------------------------------
local cpPage = CreateFrame("Frame", nil, content)
cpPage:SetAllPoints()
-- oben: Sets pro Spec, automatisch umschalten, Raidbuffs
local setBtns = {}
for i = 1, 2 do
	local b = G.MakeToggle(cpPage, 210, 22)
	G.FitText(b)
	if i == 1 then b:SetPoint("TOPLEFT", 0, 0) else b:SetPoint("LEFT", setBtns[1], "RIGHT", 4, 0) end
	b:SetScript("OnClick", function()
		state.edit = i
		G.Refresh()
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		if self.full then GameTooltip:AddLine(self.full, 1, 0.82, 0) end
		GameTooltip:AddLine(L.CP_EDIT_TIP, 1, 1, 1)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	setBtns[i] = b
end
local autoCheck = check(cpPage, function(on)
	P.CharDB().auto = on
	G.Changed()
end)
autoCheck:SetPoint("TOPLEFT", 2, -26)
local useBtn = G.MakeButton(cpPage, 170, 22)
useBtn:SetPoint("TOPLEFT", setBtns[2], "BOTTOMLEFT", 0, -4)
useBtn:SetScript("OnClick", function()
	P.CharDB().use = state.edit or 1
	G.Changed()
end)
local raidBtn = G.MakeButton(cpPage, 110, 22)
raidBtn:SetPoint("TOPRIGHT", cpPage, "TOPRIGHT", -SIDE_W - 4, 0)
-- das angezeigte Set als Einkaufsliste an das Tool Consumables
local currentSet
local sendBtn = G.MakeButton(cpPage, 130, 22)
sendBtn:SetScript("OnClick", function()
	local cs = T.Get("cs")
	if not (cs and cs.receive) then return end
	local set, idx = currentSet()
	if set then
		local n = cs.receive(P.Picks(set), idx)
		print(G.CHAT_BASE .. L.CS_SENT:format(n))
	end
end)
sendBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	GameTooltip:AddLine(L.CS_SEND_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
sendBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local rowsPanel = G.Panel(cpPage)
rowsPanel:SetPoint("TOPLEFT", 0, -52)
rowsPanel:SetPoint("BOTTOMRIGHT", -SIDE_W - 4, 0)
-- die Reihen scrollen, wenn sie nicht mehr reinpassen
local rowsScroll = CreateFrame("ScrollFrame", nil, rowsPanel, "UIPanelScrollFrameTemplate")
rowsScroll:SetPoint("TOPLEFT", 0, -30)
-- oben im Feld, ueber Flaeschchen: An Consumables schicken
sendBtn:SetParent(rowsPanel)
sendBtn:SetPoint("TOPRIGHT", rowsPanel, "TOPRIGHT", -6, -4)
rowsScroll:SetPoint("BOTTOMRIGHT", -24, 2)
rowsScroll.scrollBarHideable = true
local rowsContent = CreateFrame("Frame", nil, rowsScroll)
rowsContent:SetSize(100, 10)
rowsScroll:SetScrollChild(rowsContent)
local side = G.Panel(cpPage)
side:SetPoint("TOPLEFT", rowsPanel, "TOPRIGHT", 4, 52)
side:SetPoint("BOTTOMRIGHT")

-- Raidbuffs: versteckt hinter dem Knopf, standardmaessig alle an
local raidPop = CreateFrame("Frame", nil, cpPage, "BackdropTemplate")
raidPop:SetSize(300, 150)
raidPop:SetPoint("TOPRIGHT", raidBtn, "BOTTOMRIGHT", 0, -4)
raidPop:Hide()
G.Popup(raidPop)
local raidHead = raidPop:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
raidHead:SetPoint("TOPLEFT", 10, -8)
raidHead:SetPoint("RIGHT", -10, 0)
raidHead:SetJustifyH("LEFT")
local raidChecks = {}
for i, rb in ipairs(P.Data.raidbuffs or {}) do
	local c = check(raidPop, function(on)
		P.CharDB().raidOff[rb.key] = (not on) or nil
		G.Changed()
	end)
	c:SetPoint("TOPLEFT", 8, -34 - (i - 1) * 22)
	c.rb = rb
	raidChecks[i] = c
end
local raidNote = raidPop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
raidNote:SetPoint("BOTTOMLEFT", 10, 8)
raidNote:SetPoint("RIGHT", -10, 0)
raidNote:SetJustifyH("LEFT")
raidBtn:SetScript("OnClick", function() raidPop:SetShown(not raidPop:IsShown()) end)

-- Austausch mit WowSims: Feld zum Kopieren und Einfuegen (JSON wie WowSims Export und Import)
local wsBtn = G.MakeButton(rowsPanel, 90, 22)
wsBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	GameTooltip:AddLine(L.CP_WS_BTN_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
wsBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
local wsPop = CreateFrame("Frame", nil, cpPage, "BackdropTemplate")
wsPop:SetSize(440, 320)
wsPop:SetPoint("TOPRIGHT", wsBtn, "BOTTOMRIGHT", 0, -4)
wsPop:Hide()
G.Popup(wsPop)
local wsHead = wsPop:CreateFontString(nil, "OVERLAY", "GameFontNormal")
wsHead:SetPoint("TOPLEFT", 10, -8)
local wsTip = wsPop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
wsTip:SetPoint("TOPLEFT", 10, -26)
wsTip:SetPoint("RIGHT", -10, 0)
wsTip:SetJustifyH("LEFT")
local wsFrame = G.Panel(wsPop, "edit")
wsFrame:SetPoint("TOPLEFT", 8, -72)
wsFrame:SetPoint("BOTTOMRIGHT", -8, 56)
local wsScroll = CreateFrame("ScrollFrame", nil, wsFrame, "UIPanelScrollFrameTemplate")
wsScroll:SetPoint("TOPLEFT", 6, -6)
wsScroll:SetPoint("BOTTOMRIGHT", -28, 6)
local wsEdit = CreateFrame("EditBox", nil, wsScroll)
wsEdit:SetMultiLine(true)
wsEdit:SetAutoFocus(false)
wsEdit:SetFontObject("ChatFontSmall")
wsEdit:SetWidth(380)
wsEdit:SetScript("OnEscapePressed", function(self)
	self:ClearFocus()
	wsPop:Hide()
end)
wsScroll:SetScrollChild(wsEdit)
-- Klick ins Feld setzt den Cursor rein, auch unter dem Text
wsFrame:EnableMouse(true)
wsFrame:SetScript("OnMouseDown", function() wsEdit:SetFocus() end)
local wsStatus = wsPop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
wsStatus:SetPoint("BOTTOMLEFT", 10, 36)
wsStatus:SetPoint("RIGHT", -10, 0)
wsStatus:SetJustifyH("LEFT")
local wsExport = G.MakeButton(wsPop, 130, 22)
wsExport:SetPoint("BOTTOMLEFT", 8, 8)
local wsImport = G.MakeButton(wsPop, 130, 22)
wsImport:SetPoint("LEFT", wsExport, "RIGHT", 4, 0)
local wsClose = G.MakeButton(wsPop, 90, 22)
wsClose:SetPoint("BOTTOMRIGHT", -8, 8)
wsClose:SetScript("OnClick", function() wsPop:Hide() end)
wsExport:SetScript("OnClick", function()
	local set, idx = currentSet()
	if not set then return end
	local text, n = P.ExportWS(set)
	wsEdit:SetText(text)
	wsEdit:SetFocus()
	wsEdit:HighlightText()
	wsStatus:SetText(n > 0 and L.CP_WS_EXPORTED:format(idx) or L.CP_WS_EMPTY)
end)
wsImport:SetScript("OnClick", function()
	local set, idx = currentSet()
	if not set then return end
	local ok, skipped = P.ImportWS(set, wsEdit:GetText())
	if not ok then
		wsStatus:SetText("|cffff6060" .. L.CP_WS_BAD .. "|r")
		return
	end
	local t = L.CP_WS_IMPORTED:format(ok, idx)
	if skipped > 0 then t = t .. " " .. L.CP_WS_SKIPPED:format(skipped) end
	wsStatus:SetText(t)
	G.Refresh()
end)
wsBtn:SetScript("OnClick", function()
	if not wsPop:IsShown() then
		wsEdit:SetText("")
		wsStatus:SetText("")
		wsPop.closedAt = nil
	end
	wsPop:SetShown(not wsPop:IsShown())
end)
local function drawWS()
	wsBtn:SetText(L.CP_WS)
	wsBtn:ClearAllPoints()
	if sendBtn:IsShown() then
		wsBtn:SetPoint("RIGHT", sendBtn, "LEFT", -4, 0)
	else
		wsBtn:SetPoint("TOPRIGHT", rowsPanel, "TOPRIGHT", -6, -4)
	end
	wsHead:SetText(L.CP_WS_HEAD)
	wsTip:SetText(L.CP_WS_TIP)
	wsExport:SetText(L.CP_WS_EXPORT)
	wsImport:SetText(L.CP_WS_IMPORT)
	wsClose:SetText(L.CP_WS_CLOSE)
end

------------------------------------------------------------
-- Auswahl: Liste der passenden Verbrauchsgueter. Vorgabe von WowSims mit Stern oben,
-- was nicht passt grau mit Grund, was der Spec nichts bringt nur mit "alle zeigen"
------------------------------------------------------------
-- Vorgabe von WowSims: kleines WS. Eigene Favoriten: Stern zum Anklicken
local STAR = "|cff66ccffWS|r"
local STAR_TEX = { "Interface\\AddOns\\KeineZeitGuildTools\\Media\\star_full.png",
	"Interface\\AddOns\\KeineZeitGuildTools\\Media\\star_empty.png" }
local picker = CreateFrame("Frame", nil, cpPage, "BackdropTemplate")
-- liegt rechts ueber den Einstellungen, nach dem Waehlen sind die wieder da
picker:SetSize(SIDE_W, 420)
picker:Hide()
G.Popup(picker)
picker.title = picker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
picker.title:SetPoint("TOPLEFT", 10, -12)
picker.title:SetPoint("RIGHT", picker, "RIGHT", -84, 0)
picker.title:SetJustifyH("LEFT")
picker.title:SetWordWrap(false)
local pickBack = G.MakeButton(picker, 70, 20)
pickBack:SetPoint("TOPRIGHT", -8, -8)
pickBack:SetScript("OnClick", function() picker:Hide() end)
local pickSearchBg, pickSearch = G.EditBox(picker, SIDE_W - 20, true)
pickSearchBg:SetPoint("TOPLEFT", 10, -36)
pickSearch:SetScript("OnTextChanged", function(self)
	self.clear:SetShown((self:GetText() or "") ~= "")
	if picker:IsShown() and picker.draw then picker.draw() end
end)
local pickAll = check(picker, function(on)
	state.pickAll = on
	if picker.draw then picker.draw() end
end)
pickAll:SetPoint("TOPLEFT", 8, -62)
pickAll.text:SetWidth(SIDE_W - 44)
local pickArea = CreateFrame("Frame", nil, picker)
pickArea:SetPoint("TOPLEFT", 4, -90)
pickArea:SetPoint("BOTTOMRIGHT", -4, 4)
local pickList = G.MakeList(pickArea, 24)

local function rowName(key)
	return L["CP_" .. (key == "mh" and "MH" or key == "oh" and "OH" or key:upper())]
end

-- field: { g = Gruppe } oder { idx = Stelle in der Liste } fuer ein freies Feld
-- altFor: Alternativen zu diesem Item waehlen (Oder Feld). Klick nimmt dazu oder wieder raus
local function openPicker(anchor, set, row, field, spec, altFor)
	-- war die Auswahl gerade offen (Klick auf ein anderes Feld), gleich wieder auf
	picker.closedAt = nil
	picker:ClearAllPoints()
	picker:SetAllPoints(side)
	picker:SetFrameLevel((side:GetFrameLevel() or 1) + 20)
	pickBack:SetText(L.CP_BACK)
	if altFor then
		picker.title:SetText(L.CP_ALT_HEAD:format(P.Name(altFor)))
	else
		picker.title:SetText(L.CP_PICK:format(field.g and P.GroupLabel(field.g) or rowName(row)))
	end
	local mainQ = altFor and P.Data.items[altFor] and P.Data.items[altFor].q
	pickSearch:SetText("")
	pickAll.text:SetText(L.CP_SHOW_ALL)
	pickAll:SetChecked(state.pickAll and true or false)
	picker.draw = function()
		local filter = (pickSearch:GetText() or ""):lower()
		local rows, hidden = {}, 0
		local alts = {}
		for _, a in ipairs(altFor and P.Alts(set, altFor) or {}) do alts[a] = true end
		for _, id in ipairs(P.Candidates(row, field.g, spec)) do
			local rel = P.Relevant(id, spec) or P.IsFav(id)
			local it = P.Data.items[id]
			local same = mainQ and it and it.q == mainQ or false
			if id == altFor then
				-- das Item selbst nicht als Alternative
			elseif not rel and not state.pickAll and not same and not alts[id] then
				hidden = hidden + 1
			else
				local name = P.Name(id)
				if filter == "" or name:lower():find(filter, 1, true) then rows[#rows + 1] = { id = id, name = name, rel = rel, same = same, isAlt = alts[id] } end
			end
		end
		if altFor then
			-- schon gewaehlte und gleichwertige laut WowSims zuerst
			local a, b, c = {}, {}, {}
			for _, d in ipairs(rows) do
				if d.isAlt then a[#a + 1] = d elseif d.same then b[#b + 1] = d else c[#c + 1] = d end
			end
			rows = a
			for _, d in ipairs(b) do rows[#rows + 1] = d end
			for _, d in ipairs(c) do rows[#rows + 1] = d end
		end
		local list = set.rows[row]
		-- was im Feld steht: dazu kann man Alternativen waehlen (Knopf neben dem Stern)
		local fieldId = altFor
		if not fieldId then
			if field.g then
				for _, v in ipairs(list) do
					local o = P.Data.items[v]
					if o and o.g == field.g then fieldId = v end
				end
			elseif field.idx then
				fieldId = list[field.idx]
			end
		end
		if P.ROW[row].weapon then fieldId = nil end
		local fieldAlts = {}
		for _, a in ipairs(fieldId and P.Alts(set, fieldId) or {}) do fieldAlts[a] = true end
		pickList:Set(#rows, function(r, i)
			local d = rows[i]
			-- gegen das Set ohne das, was jetzt im Feld steht, pruefen
			local cur, curIdx
			if field.g then
				for k, v in ipairs(list) do
					local o = P.Data.items[v]
					if o and o.g == field.g then cur, curIdx = v, k end
				end
			elseif field.idx then
				cur, curIdx = list[field.idx], field.idx
			end
			if cur then list[curIdx] = -1 end
			local lvl, why = P.Check(set, d.id, row)
			if cur then list[curIdx] = cur end
			r.icon:SetTexture(P.Icon(d.id))
			r.text:SetText(d.name)
			local q = QUALITY[P.Quality(d.id)] or QUALITY[1]
			if lvl == "block" then
				r.text:SetTextColor(0.45, 0.45, 0.45)
				r.icon:SetDesaturated(true)
				r.icon:SetAlpha(0.6)
			elseif lvl == "warn" or not d.rel then
				-- bringt nichts oder nur teilweise: grau, aber man darf es trotzdem nehmen
				r.text:SetTextColor(0.6, 0.6, 0.6)
				r.icon:SetDesaturated(true)
				r.icon:SetAlpha(0.85)
			else
				r.icon:SetAlpha(1)
				r.icon:SetDesaturated(false)
				r.text:SetTextColor(q[1], q[2], q[3])
			end
			local it = P.Item(d.id)
			local star = P.Star(d.id, spec)
			if altFor and (d.isAlt or d.same) then
				r.right:SetText(d.isAlt and ("|cff40ff40" .. L.CP_ALT_IN .. "|r") or ("|cff40ff40" .. L.CP_SAME .. "|r"))
				r.text:SetTextColor(q[1], q[2], q[3])
				r.icon:SetDesaturated(false)
				r.icon:SetAlpha(1)
			else
				r.right:SetText((star and STAR .. " " or "") .. (lvl == "warn" and "|cffffd100!|r  " or "") .. (it.lvl and it.lvl > 0 and it.lvl or ""))
			end
			r.right:SetTextColor(0.6, 0.6, 0.6)
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetItemByID(d.id)
				if star then
					GameTooltip:AddLine(" ")
					GameTooltip:AddLine(L.CP_STAR_TIP, 1, 0.82, 0, true)
				end
				if not d.rel then GameTooltip:AddLine(L.CP_NOT_SPEC, 0.6, 0.6, 0.6, true) end
				if why then
					GameTooltip:AddLine(" ")
					GameTooltip:AddLine(why, 1, lvl == "block" and 0.4 or 0.82, lvl == "block" and 0.4 or 0, true)
				end
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", function()
				if altFor then
					-- Alternative dazu oder wieder raus, die Auswahl bleibt offen
					P.ToggleAlt(set, altFor, d.id)
					picker.draw()
					return
				end
				if lvl == "block" then return end
				P.Pick(set, row, d.id, field.idx)
				picker:Hide()
			end)
			-- Stern rechts: eigener Favorit, steht dann ganz oben
			r.xb = r.xb or {}
			local sb = r.xb.star
			if not sb then
				sb = CreateFrame("Button", nil, r)
				sb:SetSize(16, 16)
				sb:SetPoint("RIGHT", -3, 0)
				sb.tex = sb:CreateTexture(nil, "ARTWORK")
				sb.tex:SetAllPoints()
				sb:SetScript("OnLeave", function(self)
					GameTooltip:Hide()
					self.tex:SetVertexColor(unpack(self.col))
				end)
				r.xb.star = sb
			end
			local fav = P.IsFav(d.id)
			sb.tex:SetTexture(STAR_TEX[fav and 1 or 2])
			sb.col = fav and { 1, 0.82, 0 } or { 0.5, 0.5, 0.5 }
			sb.tex:SetVertexColor(unpack(sb.col))
			sb:SetScript("OnClick", function() P.ToggleFav(d.id) end)
			sb:SetScript("OnEnter", function(self)
				self.tex:SetVertexColor(1, 0.92, 0.5)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(fav and L.CP_FAV_OFF or L.CP_FAV_ON, 1, 1, 1, true)
				GameTooltip:Show()
			end)
			sb:Show()
			r.rightPad = 20
			-- Oder: als Alternative zum Item im Feld dazu (eins davon reicht)
			if fieldId and d.id ~= fieldId then
				local ab = r.xb.alt
				if not ab then
					ab = CreateFrame("Button", nil, r)
					ab:SetSize(16, 16)
					ab:SetPoint("RIGHT", sb, "LEFT", -3, 0)
					ab.txt = ab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
					ab.txt:SetPoint("CENTER", 0, 1)
					ab:SetScript("OnLeave", function() GameTooltip:Hide() end)
					r.xb.alt = ab
				end
				local isAlt = fieldAlts[d.id]
				ab.txt:SetText(isAlt and "|cff40ff40+|r" or "|cff808080+|r")
				ab:SetScript("OnClick", function()
					P.ToggleAlt(set, fieldId, d.id)
					picker.draw()
				end)
				ab:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:AddLine(isAlt and L.CP_ALT_OFF:format(P.Name(fieldId)) or L.CP_ALT_ON:format(P.Name(fieldId)), 1, 1, 1, true)
					GameTooltip:Show()
				end)
				ab:Show()
				r.rightPad = 40
			end
		end, hidden > 0 and L.CP_ONLY_OTHER or (P.ROW[row].weapon and L.CP_NO_WEAPON or L.CP_NONE))
		pickAll:SetShown(hidden > 0 or state.pickAll)
	end
	picker:Show()
	picker.draw()
end

-- ein Feld: grauer Platz, darin das Icon
local rowFrames = {}
local function slotButton(parent)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetSize(SLOT, SLOT)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints()
	b.bg:SetColorTexture(0.35, 0.35, 0.35, 0.55)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 2, -2)
	b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.edge = {}
	for _, p in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
		local t = b:CreateTexture(nil, "OVERLAY")
		t:SetPoint(p[1])
		t:SetPoint(p[2])
		t:SetHeight(2)
		b.edge[#b.edge + 1] = t
	end
	for _, p in ipairs({ { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local t = b:CreateTexture(nil, "OVERLAY")
		t:SetPoint(p[1])
		t:SetPoint(p[2])
		t:SetWidth(2)
		b.edge[#b.edge + 1] = t
	end
	b.warn = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	b.warn:SetPoint("TOPRIGHT", 3, 4)
	b.warn:SetText("|cffffd100!|r")
	b.time = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	b.time:SetPoint("BOTTOM", 0, 2)
	-- Name der Gruppe unter dem Feld
	b.cap = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	b.cap:SetPoint("TOP", b, "BOTTOM", 0, -1)
	b.cap:SetWordWrap(false)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end
local function edgeColor(b, r, g, bl, a)
	for _, t in ipairs(b.edge) do
		t:SetColorTexture(r, g, bl, a)
		t:SetShown(a > 0)
	end
end
local function rowFrame(i)
	local f = rowFrames[i]
	if f then return f end
	f = CreateFrame("Frame", nil, rowsContent)
	f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.label:SetPoint("LEFT", 0, 4)
	f.label:SetWidth(LABEL_W)
	f.label:SetJustifyH("LEFT")
	f.note = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	f.note:SetPoint("LEFT", LABEL_W, 0)
	f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	f.hint:SetPoint("TOPLEFT", f.label, "BOTTOMLEFT", 0, -1)
	f.slots = {}
	rowFrames[i] = f
	return f
end

-- beim Talentwechsel mit automatisch umschalten: die Seite springt auf das neue Set
P.OnSwitch = function()
	local cp = P.CharDB()
	if cp and cp.auto then state.edit = nil end
end
currentSet = function()
	local cp = P.CharDB()
	if not cp then return nil end
	state.edit = state.edit or (cp.auto and P.ActiveSpec() or cp.use)
	return cp.sets[state.edit], state.edit
end

-- ein Feld zeichnen. field = { g, label, star } oder { idx } (frei), id = was drin ist
local function paintSlot(b, set, r, field, id, spec, slot, step)
	b:SetSize(slot, slot)
	b.id = id
	b.cap:Hide()
	if b.alt then b.alt:SetText("") end
	if id then
		b.icon:SetTexture(P.Icon(id))
		b.icon:SetDesaturated(false)
		b.icon:SetAlpha(1)
		b.icon:Show()
		local lvl, why = P.Check(set, id, r.key)
		local rem = P.RemainingAny(set, id, r.key)
		local alts = P.Alts(set, id)
		b.warn:SetShown(lvl ~= nil)
		b.time:SetText(rem and P.FormatTime(rem) or "")
		-- Oder Feld: kleine Zahl unten links, wie viele Alternativen
		if not b.alt then
			b.alt = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
			b.alt:SetPoint("TOPLEFT", 3, -2)
		end
		b.alt:SetText(alts and ("|cff40ff40+" .. #alts .. "|r") or "")
		if lvl == "block" then edgeColor(b, 1, 0.2, 0.2, 1) else edgeColor(b, 0.25, 0.9, 0.3, 1) end
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetItemByID(id)
			if why then
				GameTooltip:AddLine(" ")
				if lvl == "block" then GameTooltip:AddLine(why, 1, 0.25, 0.25, true) else GameTooltip:AddLine(why, 1, 0.82, 0, true) end
			end
			if alts then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L.CP_ALT_LIST, 1, 0.82, 0)
				for _, a in ipairs(alts) do GameTooltip:AddLine("  " .. P.Name(a), 1, 1, 1) end
			end
			GameTooltip:AddLine(" ")
			if r.own then
				GameTooltip:AddLine(L.CP_OWN_RIGHT, 0.5, 0.8, 1)
			else
				GameTooltip:AddLine(L.CP_PICK_EMPTY .. "   " .. L.CP_PICK_CLEAR, 0.5, 0.8, 1)
			end
			if not r.weapon then GameTooltip:AddLine(L.CP_ALT_CLICK, 0.5, 0.8, 1) end
			GameTooltip:Show()
		end)
	else
		-- leer: bei einer Gruppe blass das Icon vom besten aus der Gruppe, damit man sieht, was hier hingehoert
		if field.hint then
			b.icon:SetTexture(P.Icon(field.hint))
			b.icon:SetDesaturated(true)
			b.icon:SetAlpha(0.35)
			b.icon:Show()
		else
			b.icon:Hide()
		end
		b.warn:Hide()
		b.time:SetText("")
		edgeColor(b, 0, 0, 0, 0)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if field.g then
				GameTooltip:AddLine((field.star and STAR .. " " or "") .. field.label, 1, 0.82, 0)
				GameTooltip:AddLine(L.CP_GROUP_TIP, 1, 1, 1, true)
				if field.star then GameTooltip:AddLine(L.CP_STAR_GROUP, 1, 0.82, 0, true) end
			end
			GameTooltip:AddLine(r.own and L.CP_DROP or L.CP_PICK_EMPTY, 1, 1, 1)
			if r.own then GameTooltip:AddLine(L.CP_DROP_TIP, 0.7, 0.7, 0.7, true) end
			GameTooltip:Show()
		end)
	end
	-- eigene: Item aus der Tasche hierher ziehen
	local function takeCursor()
		local kind, itemID = GetCursorInfo()
		if kind == "item" and type(itemID) == "number" then
			ClearCursor()
			P.Pick(set, r.key, itemID, field.idx)
			return true
		end
	end
	b:SetScript("OnReceiveDrag", function() if r.own then takeCursor() end end)
	b:SetScript("OnClick", function(self, button)
		if r.own and takeCursor() then return end
		if button == "RightButton" then
			-- eigene: Menue, wofuer das Item ist (benutzen oder auf eine Waffe), dazu entfernen
			if id and r.own and T.Share and T.Share.Menu then
				local cur = P.HandOf(id, "own")
				local function remove()
					for k, v in ipairs(set.rows[r.key]) do
						if v == id then P.Unpick(set, r.key, k) break end
					end
					P.SetHand(id, nil)
				end
				T.Share.Menu({
					{ head = true, text = P.Name(id) },
					{ text = L.CP_OWN_USE, active = cur == nil, fn = function() P.SetHand(id, nil) end },
					{ text = L.CP_OWN_MH, active = cur == 16, fn = function() P.SetHand(id, 16) end },
					{ text = L.CP_OWN_OH, active = cur == 17, fn = function() P.SetHand(id, 17) end },
					{ text = L.CP_OWN_REMOVE, fn = remove },
				}, self)
				return
			end
			if id then
				local list = set.rows[r.key]
				for k, v in ipairs(list) do
					if v == id then
						P.Unpick(set, r.key, k)
						break
					end
				end
			end
			return
		end
		-- Shift+Klick auf ein volles Feld: Alternativen (Oder Feld)
		if id and IsShiftKeyDown() and not r.weapon then
			openPicker(self, set, r.key, field, spec, id)
			return
		end
		if not r.own then openPicker(self, set, r.key, field, spec) end
	end)
	b:Show()
end

local function drawRows()
	local set, edit = currentSet()
	if not set then return end
	local cp = P.CharDB()
	local spec = P.SpecInfo(edit)
	-- Felder jeder Reihe: pro Gruppe eins, dazu freie fuer Items ohne Gruppe (was drin ist und ein leeres)
	local all = {}
	for i, r in ipairs(P.ROWS) do
		-- Waffenfelder immer zeigen, auch ohne passende Waffe in der Hand
		local noWeapon = false
		local fields = {}
		if not noWeapon then
			if not r.weapon and not r.own then
				for _, fd in ipairs(P.Fields(set, r.key, spec, cp.allGroups)) do fields[#fields + 1] = fd end
			end
			if P.HasFree(r.key) then
				local max = r.max
				if r.weapon and select(2, UnitClass("player")) ~= "ROGUE" then max = 1 end
				local free = P.Free(set, r.key)
				for k = 1, math.min(max, #free + 1) do
					fields[#fields + 1] = { idx = free[k] and free[k].idx or nil, id = free[k] and free[k].id or nil }
				end
			end
		end
		all[i] = { fields = fields, noWeapon = noWeapon }
	end
	-- so viele nebeneinander, wie Platz haben, der Rest in die naechste Zeile. Zu hoch: es scrollt
	local sw = rowsScroll:GetWidth() or 0
	rowsContent:SetWidth(math.max(100, sw))
	local avail = sw > 200 and (sw - 16 - LABEL_W) or 500
	local slot, lineH = SLOT, ROW_H
	local step = slot + 6
	local cols = math.max(1, math.floor((avail + 6) / step))
	local y = -6
	for i, r in ipairs(P.ROWS) do
		local a = all[i]
		local lines = math.max(1, math.ceil(#a.fields / cols))
		local f = rowFrame(i)
		local h = lineH * lines
		f:SetHeight(h)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", 6, y)
		f:SetPoint("RIGHT", rowsContent, "RIGHT", -6, 0)
		y = y - h
		f.label:ClearAllPoints()
		f.label:SetPoint("TOPLEFT", 0, -math.floor((lineH - 14) / 2) + 4)
		f.label:SetText(rowName(r.key))
		f.note:SetText(a.noWeapon and L.CP_NO_WEAPON or "")
		f.hint:SetText(r.single and L.CP_ONLY_ONE or "")
		local n = #a.fields
		for s = 1, math.max(n, #f.slots) do
			local b = f.slots[s]
			if s <= n then
				if not b then
					b = slotButton(f)
					f.slots[s] = b
				end
				local col, line = (s - 1) % cols, math.floor((s - 1) / cols)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", LABEL_W + col * step, -math.floor((lineH - slot) / 2) - line * lineH)
				paintSlot(b, set, r, a.fields[s], a.fields[s].id, spec, slot, step)
			elseif b then
				b:Hide()
			end
		end
	end
	rowsContent:SetHeight(-y + 6)
	if rowsScroll.UpdateScrollChildRect then rowsScroll:UpdateScrollChildRect() end
end

-- rechts: Einstellungen des Planers
local sideHead = side:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sideHead:SetPoint("TOPLEFT", 12, -12)
local cBox = check(side, function(on)
	P.CharDB().box.show = on
	G.Changed()
end)
cBox:SetPoint("TOPLEFT", 10, -36)
local cRaid = check(side, function(on)
	P.CharDB().box.raid = on
	G.Changed()
end)
cRaid:SetPoint("TOPLEFT", 30, -58)
local cDungeon = check(side, function(on)
	P.CharDB().box.dungeon = on
	G.Changed()
end)
cDungeon:SetPoint("TOPLEFT", 95, -58)
local cAlways = check(side, function(on)
	P.CharDB().box.always = on or nil
	G.Changed()
end)
cAlways:SetPoint("TOPLEFT", 175, -58)
for _, c in ipairs({ cRaid, cDungeon, cAlways }) do
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L.CP_WHERE_TIP, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
local modeLabel = side:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
modeLabel:SetPoint("TOPLEFT", 14, -92)
local modeBtns = {}
for i, m in ipairs({ "all", "remind" }) do
	local b = G.MakeToggle(side, SIDE_W - 24, 22)
	b:SetPoint("TOPLEFT", 12, -108 - (i - 1) * 26)
	b:SetScript("OnClick", function()
		P.CharDB().box.mode = m
		G.Changed()
	end)
	b.mode = m
	modeBtns[i] = b
end
local sizeLabel = side:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
sizeLabel:SetPoint("TOPLEFT", 14, -172)
local sizeMinus, sizePlus = G.MakeButton(side, 24, 20), G.MakeButton(side, 24, 20)
sizeMinus:SetPoint("TOPLEFT", 12, -188)
sizePlus:SetPoint("LEFT", sizeMinus, "RIGHT", 40, 0)
local sizeText = side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
sizeText:SetPoint("LEFT", sizeMinus, "RIGHT", 6, 0)
sizeText:SetWidth(28)
local function size(d)
	local o = P.CharDB().box
	o.size = math.max(20, math.min(56, (o.size or 32) + d))
	G.Changed()
end
sizeMinus:SetText("-")
sizePlus:SetText("+")
sizeMinus:SetScript("OnClick", function() size(-4) end)
sizePlus:SetScript("OnClick", function() size(4) end)
-- wie viele Icons nebeneinander (1 = untereinander)
local colsLabel = side:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
colsLabel:SetPoint("TOPLEFT", 130, -172)
local colsMinus, colsPlus = G.MakeButton(side, 24, 20), G.MakeButton(side, 24, 20)
colsMinus:SetPoint("TOPLEFT", 128, -188)
colsPlus:SetPoint("LEFT", colsMinus, "RIGHT", 40, 0)
local colsText = side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
colsText:SetPoint("LEFT", colsMinus, "RIGHT", 6, 0)
colsText:SetWidth(28)
local function cols(d)
	local o = P.CharDB().box
	o.cols = math.max(1, math.min(12, (o.cols or 8) + d))
	G.Changed()
end
colsMinus:SetText("-")
colsPlus:SetText("+")
colsMinus:SetScript("OnClick", function() cols(-1) end)
colsPlus:SetScript("OnClick", function() cols(1) end)
local cShare = check(side, function(on)
	P.AccDB().share = on
	G.Changed()
end)
cShare:SetPoint("TOPLEFT", 10, -220)
cShare.text:SetWidth(SIDE_W - 50)
local cAll = check(side, function(on)
	P.CharDB().allGroups = on
	G.Changed()
end)
cAll:SetPoint("TOPLEFT", 10, -252)
cAll.text:SetWidth(SIDE_W - 50)
cAll:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:AddLine(L.CP_ALL_GROUPS_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
cAll:SetScript("OnLeave", function() GameTooltip:Hide() end)

local lockBtn = G.MakeButton(side, SIDE_W - 24, 22)
lockBtn:SetPoint("TOPLEFT", 12, -288)
lockBtn:SetScript("OnClick", function() P.ToggleBoxLock() end)
local resetBtn = G.MakeButton(side, SIDE_W - 24, 22)
resetBtn:SetPoint("TOPLEFT", 12, -314)
resetBtn:SetScript("OnClick", function() P.ResetBox() end)
local sideTip = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
sideTip:SetPoint("TOPLEFT", 14, -348)
sideTip:SetPoint("RIGHT", -12, 0)
sideTip:SetJustifyH("LEFT")
local sideCredit = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
sideCredit:SetPoint("BOTTOMLEFT", 14, 12)
sideCredit:SetPoint("RIGHT", -12, 0)
sideCredit:SetJustifyH("LEFT")

-- Von anderem Char holen (Teilen.lua): gewaehlte Items pro Set. Teilen mit anderen geht ueber WowSims
local function cpEntries(cp)
	local out = {}
	for i, set in ipairs(cp and cp.sets or {}) do
		for _, r in ipairs(P.ROWS) do
			for _, id in ipairs(set.rows and set.rows[r.key] or {}) do
				local alts = set.alts and set.alts[id]
				out[#out + 1] = { s = i, r = r.key, id = id, a = alts and T.Share.Copy(alts) or nil }
			end
		end
	end
	return out
end
local function cpSet(i)
	local cp = P.CharDB()
	return cp and cp.sets and cp.sets[i]
end
local CP_SHARE = {
	tag = "RaidConsumables",
	name = function() return L.CP_NAME end,
	entries = function() return cpEntries(P.CharDB()) end,
	fromChar = function(m) return cpEntries(m and m.cp) end,
	rowOf = function(e)
		if type(e) ~= "table" or type(e.id) ~= "number" or not P.ROW[e.r] or not cpSet(e.s) then return nil end
		return { key = e.s .. e.r .. e.id, icon = P.Icon(e.id), text = P.Name(e.id), group = L.SH_SET:format(e.s), item = e.id }
	end,
	diff = function(e)
		local set = cpSet(e.s)
		for _, id in ipairs(set and set.rows[e.r] or {}) do
			if id == e.id then return "same" end
		end
		return nil
	end,
	apply = function(list)
		local n = 0
		for _, e in ipairs(list) do
			local set = cpSet(e.s)
			if set and set.rows[e.r] then
				P.Pick(set, e.r, e.id)
				if type(e.a) == "table" and #e.a > 0 then
					set.alts = set.alts or {}
					set.alts[e.id] = T.Share.Copy(e.a)
				end
				n = n + 1
			end
		end
		return n
	end,
}
if T.Share then T.Share.Button(side, CP_SHARE) end

local function drawPlaner()
	local cp = P.CharDB()
	if not cp then return end
	local set, edit = currentSet()
	local activeSpec = P.ActiveSpec()
	-- Breite der Set Knoepfe nach Platz, Raidbuffs bleibt rechts daneben
	local avail = (cpPage:GetWidth() or 0) - SIDE_W - 4
	if avail > 200 then
		local bw = math.max(110, math.min(260, math.floor((avail - 110 - 12) / 2)))
		for _, b in ipairs(setBtns) do b:SetWidth(bw) end
		useBtn:SetWidth(bw)
	end
	for i, b in ipairs(setBtns) do
		local txt, full = P.SpecLabel(i)
		b:SetText(txt)
		b.full = full
		b:SetActive(i == edit)
	end
	autoCheck.text:SetText(L.CP_AUTO)
	autoCheck:SetChecked(cp.auto)
	useBtn:SetText(L.CP_USE)
	useBtn:SetShown(not cp.auto)
	useBtn:SetActive(cp.use == edit)
	raidBtn:SetText(L.CP_RAID)
	sendBtn:SetText(L.CS_SEND)
	sendBtn:SetShown(T.Enabled("cs") and T.Get("cs") ~= nil)
	drawWS()
	raidHead:SetText(L.CP_RAID_TIP)
	raidNote:SetText(L.CP_RAID_OTHER)
	for _, c in ipairs(raidChecks) do
		local n = G.Call("GetSpellInfo", c.rb.spell)
		c.text:SetText(type(n) == "string" and n or c.rb.name)
		c:SetChecked(not cp.raidOff[c.rb.key])
	end
	drawRows()
	sideHead:SetText(L.CP_OPT)
	cBox.text:SetText(L.CP_BOX)
	cBox:SetChecked(cp.box.show)
	cRaid.text:SetText(L.CP_IN_RAID)
	cRaid:SetChecked(cp.box.raid)
	cDungeon.text:SetText(L.CP_IN_DUNGEON)
	cDungeon:SetChecked(cp.box.dungeon)
	cAlways.text:SetText(L.CP_EVERYWHERE)
	cAlways:SetChecked(cp.box.always and true or false)
	-- ueberall: Raid und Dungeon spielen keine Rolle, darum blass
	for _, c in ipairs({ cRaid, cDungeon }) do
		c:SetAlpha(cp.box.always and 0.4 or 1)
		c.text:SetAlpha(cp.box.always and 0.4 or 1)
	end
	modeLabel:SetText(L.CP_MODE)
	for _, b in ipairs(modeBtns) do
		b:SetText(b.mode == "all" and L.CP_MODE_ALL or L.CP_MODE_REMIND)
		b:SetActive((cp.box.mode or "all") == b.mode)
	end
	sizeLabel:SetText(L.CP_SIZE)
	sizeText:SetText(tostring(cp.box.size or 32))
	colsLabel:SetText(L.CP_COLS)
	colsText:SetText(tostring(cp.box.cols or 8))
	cShare.text:SetText(L.CP_SHARE)
	cShare:SetChecked(P.AccDB().share)
	cAll.text:SetText(L.CP_ALL_GROUPS)
	cAll:SetChecked(cp.allGroups and true or false)

	lockBtn:SetText(cp.box.locked and L.CP_BOX_LOCKED or L.CP_BOX_FREE)
	resetBtn:SetText(L.CP_RESET_BOX)
	sideTip:SetText(L.CP_BOX_TIP)
	sideCredit:SetText(L.KT_CREDIT)
	if picker:IsShown() and picker.draw then picker.draw() end
end

-- solange die Seite offen ist, ist die Box auch draussen zu sehen (zum Hinschieben)
cpPage:HookScript("OnShow", function()
	P.EditOpen = true
	if P.LayoutBox then P.LayoutBox() end
end)
cpPage:HookScript("OnHide", function()
	P.EditOpen = false
	if P.LayoutBox then P.LayoutBox() end
end)
-- Fenster groesser oder kleiner gezogen: neu einpassen
cpPage:SetScript("OnSizeChanged", function(self)
	if self:IsVisible() then drawPlaner() end
end)

------------------------------------------------------------
-- Ganze Seite
------------------------------------------------------------
local pages = { cp = cpPage }
local draws = {}

------------------------------------------------------------
-- Hilfe: "?" oben rechts wie bei Berufe und Gildenbank, zeigt die Hilfe zum gewaehlten Tool
------------------------------------------------------------
local helpBtn = G.MakeButton(page, 24, 22)
-- oben in der Knopfzeile, darunter der Knopf der Einfuehrung (Grundaddon)
helpBtn:SetPoint("TOPRIGHT", G.MainWin, "TOPRIGHT", -4, -15)
helpBtn:SetText("?")
helpBtn:SetScript("OnClick", function()
	state.help = not state.help
	G.Refresh()
end)
helpBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:AddLine(L.KT_HELP_TIP, 1, 1, 1)
	GameTooltip:Show()
end)
helpBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
local helpBox = G.Panel(content)
helpBox:SetAllPoints()
helpBox:Hide()
local helpScroll = CreateFrame("ScrollFrame", nil, helpBox, "UIPanelScrollFrameTemplate")
helpScroll:SetPoint("TOPLEFT", 6, -8)
helpScroll:SetPoint("BOTTOMRIGHT", -26, 8)
local helpInner = CreateFrame("Frame", nil, helpScroll)
helpInner:SetSize(100, 10)
helpScroll:SetScrollChild(helpInner)
-- Bilder der Hilfe (Media\help_cp_elvui.png usw.): Groesse des Inhalts und wie viel der Datei er fuellt
local HELP_IMG = {}
for _, k in ipairs({ "cp", "cs", "cscraft", "rb", "lr" }) do
	for _, look in ipairs({ "elvui", "classic" }) do HELP_IMG[k .. "_" .. look] = { w = 1024, h = 623, u = 1, v = 0.6084 } end
end
-- Import Fenster der Loot Regeln, in Originalgroesse
for _, look in ipairs({ "elvui", "classic" }) do HELP_IMG["lrimp_" .. look] = { w = 790, h = 705, u = 0.7715, v = 0.6885 } end
-- neue Bilder aus dem Test Addon (HilfeBilder.lua, schreibt zusatz tools\screenshots_zuschneiden.py)
for k, v in pairs(G.TOOLS_HELP_IMG or {}) do HELP_IMG[k] = v end
local function drawHelp()
	local all = L.KT_HELP
	local secs = type(all) == "table" and (all[state.sel] or all.__set) or {}
	local function lay()
		local w = math.max(200, (helpScroll:GetWidth() or 400) - 20)
		helpInner:SetWidth(w + 10)
		local h = G.RenderHelp and G.RenderHelp(helpInner, w, secs, HELP_IMG, "Interface\\AddOns\\KeineZeitGuildTools\\Media\\") or 100
		helpInner:SetHeight(math.max(100, h + 10))
		if helpScroll.UpdateScrollChildRect then helpScroll:UpdateScrollChildRect() end
	end
	lay()
	C_Timer.After(0.05, function() if helpBox:IsShown() then lay() end end)
end
helpBox:SetScript("OnSizeChanged", function(self) if self:IsVisible() then drawHelp() end end)
-- weitere Tools haengen ihre Seite hier ein: Frame liegt rechts neben der Tool Liste
T.UI = { content = content, check = check, QUALITY = QUALITY, SIDE_W = SIDE_W, STAR_TEX = STAR_TEX, setPage = setPage }
function T.AddPage(key, frame, fn)
	frame:SetParent(content)
	frame:ClearAllPoints()
	frame:SetAllPoints(content)
	frame:Hide()
	pages[key] = frame
	draws[key] = fn
end
-- Tools links mit der Maus verschieben
local toolRows = {}
local ghost = CreateFrame("Frame", nil, UIParent)
ghost:SetFrameStrata("TOOLTIP")
ghost:SetSize(200, 24)
ghost.icon = ghost:CreateTexture(nil, "ARTWORK")
ghost.icon:SetSize(22, 22)
ghost.icon:SetPoint("LEFT")
ghost.t = ghost:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ghost.t:SetPoint("LEFT", ghost.icon, "RIGHT", 4, 0)
ghost:Hide()
ghost:SetScript("OnUpdate", function(self)
	local x, y = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	self:ClearAllPoints()
	self:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / s + 14, y / s)
end)
local dragKey
local function dragStop()
	local key = dragKey
	dragKey = nil
	ghost:Hide()
	if not key then return end
	for r, k in pairs(toolRows) do
		if r:IsVisible() and r:IsMouseOver() then
			T.Move(key, k)
			return
		end
	end
end
local function draw()
	local all = T.Active()
	-- normale Tools oder (Knopf Offiziere) nur die Offiziers Tools
	local hasOff = false
	for _, t in ipairs(all) do if t.officer then hasOff = true break end end
	-- von aussen geoeffnet (zb Einfuehrung): die Seite passt sich dem Tool an
	local cur = state.sel ~= "__set" and T.Get(state.sel)
	if cur then state.offi = cur.officer and true or nil end
	if not hasOff then state.offi = nil end
	local active = {}
	for _, t in ipairs(all) do
		if (t.officer and true or false) == (state.offi and true or false) then active[#active + 1] = t end
	end
	offBtn:SetShown(hasOff)
	offBtn:SetText(L.KT_OFFI)
	offBtn:SetActive(state.offi and true or false)
	listArea:ClearAllPoints()
	listArea:SetPoint("TOPLEFT", 0, hasOff and -34 or -4)
	listArea:SetPoint("BOTTOMRIGHT")
	if state.sel ~= "__set" then
		local ok = false
		for _, t in ipairs(active) do
			if t.key == state.sel then ok = true end
		end
		if not ok then state.sel = active[1] and active[1].key or "__set" end
	end
	if state.sel ~= "__set" then
		state.last = state.sel
		if state.offi then state.lastOffi = state.sel else state.lastNorm = state.sel end
	end
	headList:SetText(L.KT_TOOLS)
	setBtn:SetText(L.KT_SETTINGS)
	setBtn:SetActive(state.sel == "__set")
	listTools:Set(#active, function(r, i)
		local t = active[i]
		r.icon:SetTexture(t.icon)
		-- lange Namen duerfen zweizeilig werden
		if r.text.SetWordWrap then r.text:SetWordWrap(true) end
		if r.text.SetMaxLines then r.text:SetMaxLines(2) end
		r.text:SetText(t.name())
		r.text:SetTextColor(1, 0.82, 0)
		if state.sel == t.key then r.sel:Show() end
		r:SetScript("OnClick", function()
			state.sel = t.key
			G.Refresh()
		end)
		toolRows[r] = t.key
		if not r.kzDrag then
			r:RegisterForDrag("LeftButton")
			r.kzDrag = true
		end
		r:SetScript("OnDragStart", function()
			dragKey = t.key
			ghost.icon:SetTexture(t.icon)
			ghost.t:SetText(t.name())
			ghost:Show()
		end)
		r:SetScript("OnDragStop", dragStop)
	end, L.KT_OFF_ALL)
	helpBtn:SetActive(state.help and true or false)
	if state.help then
		-- Hilfe statt der Seite, links bleibt die Liste: Klick auf ein Tool zeigt dessen Hilfe
		setPage:Hide()
		for _, f in pairs(pages) do f:Hide() end
		helpBox:Show()
		drawHelp()
		return
	end
	helpBox:Hide()
	setPage:SetShown(state.sel == "__set")
	for key, f in pairs(pages) do f:SetShown(state.sel == key) end
	if state.sel == "__set" then
		drawSettings()
	elseif state.sel == "cp" then
		drawPlaner()
	elseif draws[state.sel] then
		draws[state.sel]()
	end
end
page:SetScript("OnShow", draw)

G.AddModule({
	key = "tools",
	order = 3,
	icon = "Interface\\Icons\\INV_Misc_Wrench_01",
	name = function() return L.KT_NAME end,
	frame = page,
	refresh = draw,
	settings = function()
		state.help = false
		if state.sel == "__set" then state.sel = state.last else state.sel = "__set" end
	end,
	settingsOn = function() return state.sel == "__set" end,
})

-- fuer die Einfuehrungen (Tour.lua)
function T.UI.TourParts()
	return { state = state, listTools = listTools, helpBtn = helpBtn, setBtn = setBtn, setBtns = setBtns,
		autoCheck = autoCheck, useBtn = useBtn, raidBtn = raidBtn, sendBtn = sendBtn, rowsPanel = rowsPanel,
		rowsContent = rowsContent, wsBtn = wsBtn, side = side, raidPop = raidPop, wsPop = wsPop, picker = picker,
		pickBack = pickBack, cpPage = cpPage }
end
