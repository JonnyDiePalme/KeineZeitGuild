-- Keine Zeit Guild Professions: die Seite der Berufe im Fenster von Keine Zeit Guild
-- Reiter Berufe, Suche, Abklingzeiten, Mitglieder und das Rezept Detail
local NS = KeineZeitGuild
local L = NS.L

local LEFT = NS.MAIN_LEFT
local COL1 = 200
-- oben: Knopfzeile mit ?, darunter die Einfuehrung, dann die Spalten
local TOP, BOTTOM = 92, NS.MAIN_BOTTOM
NS.PROF_TOP_EXTRA = 14
local DETAIL_W = 296

-- Bausteine und Fenster kommen vom Grundfenster
local skin, panel, tip, makeList, editBox = NS.Skin, NS.Panel, NS.Tip, NS.MakeList, NS.EditBox
local selColor, edits, classColor, classHex, duration = NS.SelColor, NS.Edits, NS.ClassColor, NS.ClassHex, NS.Duration
local win, setBtn = NS.MainWin, NS.SettingsButton

-- Filter werden pro Reiter und Beruf gemerkt, bis zum naechsten Neuladen
local state = { tab = "prof", line = nil, char = nil, recipe = nil, count = 1,
	filter = { prof = {}, search = {} }, minSkill = {}, sfilter = {}, collapsed = { prof = {}, search = {} } }

-- Filter der Suche pro Beruf: nur Gilde, Sortierung, Typ
local function sfilter(line)
	local f = state.sfilter[line]
	if not f then
		f = { only = false, sort = NS.db.opts.defSort == "name" and "name" or "guild", class = nil, group = true, bop = false }
		state.sfilter[line] = f
	end
	return f
end

local QUALITY = {
	[0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 },
	[4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 },
}
local GREEN, BLUE, GREY, RED, YELLOW = { 0.3, 1, 0.3 }, { 0.35, 0.65, 1 }, { 0.6, 0.6, 0.6 }, { 1, 0.35, 0.35 }, { 1, 0.82, 0 }

------------------------------------------------------------
-- Anfluestern mit fertigem Text, abgeschickt wird von Hand
------------------------------------------------------------
function NS.Whisper(target, link, name, count)
	-- eigene Eingabefelder loslassen, sonst kann die Chatzeile den Text nicht uebernehmen
	for _, e in ipairs(edits) do e:ClearFocus() end
	local tpl = NS.db.opts.whisper
	if type(tpl) ~= "string" or tpl == "" then tpl = L.WHISPER end
	local what = ((count and count > 1) and (count .. "x ") or "") .. (link or name or "")
	local text
	if not link and not name then
		-- nur Fluestern oeffnen, ohne Text (Rechtsklick Menue bei den Mitgliedern)
		text = ""
	elseif tpl:find("%%s") then
		text = tpl:gsub("%%s", function() return what end)
	else
		text = tpl .. " " .. what
	end
	local U = ChatFrameUtil or {}
	local choose = ChatEdit_ChooseBoxForSend or U.ChooseBoxForSend
	local activate = ChatEdit_ActivateChat or U.ActivateChat
	local header = ChatEdit_UpdateHeader or U.UpdateHeader
	local sendTell = ChatFrame_SendTell or U.SendTell
	-- normale Chatzeile selbst in den Fluestermodus setzen
	local function chatLine()
		if not (choose and activate) then return false end
		return pcall(function()
			local eb = choose()
			activate(eb)
			eb:SetAttribute("chatType", "WHISPER")
			eb:SetAttribute("tellTarget", target)
			if header then header(eb) end
			eb:SetText(text)
		end)
	end
	-- Text in das Feld setzen, das gerade den Cursor hat (Fluesterfenster von WIM oder Chatzeile)
	local function intoFocus()
		local f = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
		if not f or not f.SetText then return false end
		for _, e in ipairs(edits) do
			if e == f then return false end
		end
		return pcall(f.SetText, f, text)
	end
	local function intoWIM()
		local fn = WIM and WIM.GetWhisperWindowByUser
		if type(fn) ~= "function" then return false end
		local ok, w = pcall(fn, target)
		local box = ok and type(w) == "table" and w.widgets and w.widgets.msg_box
		if not box then return false end
		-- WIM leert sein Feld beim Oeffnen im naechsten Bild selbst und setzt dann textToSet ein.
		-- Darum den Text auf genau diesem Weg mitgeben, sonst wird er wieder geloescht
		box.textToSet = text
		box.setText = 1
		if w.Pop then pcall(w.Pop, w, true) end
		if box.SetFocus then pcall(box.SetFocus, box) end
		return true
	end
	if _G.WIM then
		-- WIM faengt das Fluestern ab. Darum sein Fenster direkt oeffnen und den Text dort einsetzen
		if intoWIM() then return end
		if sendTell then pcall(sendTell, target) end
		C_Timer.After(0.5, function()
			if intoWIM() or intoFocus() then return end
			chatLine()
		end)
		return
	end
	if chatLine() then return end
	if sendTell then pcall(sendTell, target) end
	C_Timer.After(0.15, function() intoFocus() end)
end

------------------------------------------------------------
-- Kopf und Reiter der Berufe
------------------------------------------------------------
local layout
-- neu zeichnen geht immer ueber das Grundfenster, das ruft dann drawAll auf
local function refresh() NS.Refresh() end

local syncBtn = NS.MakeButton(win, 80, 22)
syncBtn:SetPoint("RIGHT", setBtn, "LEFT", -4, 0)
syncBtn:SetScript("OnClick", function()
	local res = NS.SyncNow and NS.SyncNow()
	if res == true then
		print(NS.CHAT_PROF .. L.SYNC_OK)
	elseif type(res) == "number" then
		print(NS.CHAT_PROF .. L.SYNC_WAIT:format(res))
	end
	refresh()
end)
-- Einkaufszettel: eigenes Fenster
local shopBtn = NS.MakeButton(win, 80, 22)
shopBtn:SetPoint("RIGHT", syncBtn, "LEFT", -4, 0)
shopBtn:SetScript("OnClick", function() if NS.ToggleShop then NS.ToggleShop() end end)
local helpBtn = NS.MakeButton(win, 24, 22)
-- ? oben in der Knopfzeile, die Einfuehrung darunter
helpBtn:SetPoint("TOPRIGHT", -4, -15)
helpBtn:SetText("?")
helpBtn:SetScript("OnClick", function()
	if state.tab == "help" then
		state.tab = state.prevTab or "prof"
	else
		if state.tab ~= "opt" then state.prevTab = state.tab end
		state.tab = "help"
	end
	refresh()
end)
tip(helpBtn, function() return L.HELP_TIP end)
-- die Einfuehrung (Knopf unter dem ?) kommt aus dem Grundaddon (Tour.lua), die Drehbuecher aus Tour.lua hier

tip(shopBtn, function() return L.SHOP_BTN_TIP end)
tip(syncBtn, function()
	local w = NS.SyncWait and NS.SyncWait() or 0
	return L.SYNC_TIP .. (w > 0 and ("\n" .. L.SYNC_WAIT:format(w)) or "")
end)

-- Reiter unten
local tabs = {}
local function makeTab(key, index)
	local b = NS.MakeButton(win, 100, 22, true)
	b:SetPoint("BOTTOMLEFT", LEFT + (index - 1) * 104, 6)
	b:SetScript("OnClick", function()
		-- Berufe unten anklicken: aus "Rezepte einsehen" wieder zum normalen Reiter
		if key == "prof" and state.player then
			state.player, state.char, state.recipe = nil, nil, nil
		end
		state.tab = key
		if key ~= "mem" then state.profTab = key end
		refresh()
	end)
	tip(b, function()
		return key == "prof" and L.TAB_PROF_TIP or (key == "search" and L.TAB_SEARCH_TIP or (key == "cd" and L.TAB_CD_TIP or L.TAB_MEM_TIP))
	end)
	tabs[key] = b
end
makeTab("prof", 1)
makeTab("search", 2)
makeTab("cd", 3)
makeTab("mem", 4)

local stand = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
stand:SetPoint("BOTTOMRIGHT", -24, 10)
local status = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
status:SetPoint("RIGHT", stand, "LEFT", -14, 0)

-- Spalten
local colProf, colMid, colRight, colWide = panel(win), panel(win), panel(win), panel(win)
local headProf = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headProf:SetPoint("BOTTOMLEFT", colProf, "TOPLEFT", 2, 8)
local headMid = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headMid:SetPoint("BOTTOMLEFT", colMid, "TOPLEFT", 2, 8)
local headRight = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headRight:SetPoint("BOTTOMLEFT", colRight, "TOPLEFT", 2, 8)
local headWide = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headWide:SetPoint("BOTTOMLEFT", colWide, "TOPLEFT", 2, 8)

local skillBg, skillBox = editBox(win, 56, true)
skillBox:SetNumeric(true)
skillBox:SetMaxLetters(3)
local skillLabel = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
skillLabel:SetPoint("RIGHT", skillBg, "LEFT", -4, 0)

local filterBg, filterBox = editBox(win, 150, true)
local filterLabel = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
filterLabel:SetPoint("RIGHT", filterBg, "LEFT", -4, 0)

-- Kopfzeile einer Spalte: Ueberschrift links, Feld rechts. Wird die Spalte schmal, faellt zuerst die
-- Beschriftung ("Suchen", "Skill ab") weg, dann wird das Feld schmaler, zuletzt die Ueberschrift mit ... gekuerzt
local function fitHead(col, head, label, bg, defW, minW)
	local cw = col:GetWidth() or 0
	if cw <= 0 then return end
	head:SetWidth(0)
	local hw, lw = head:GetStringWidth() or 0, label:GetStringWidth() or 0
	local room = cw - hw - 10
	local bw = defW
	local showLabel = room >= defW + lw + 6
	if not showLabel then bw = math.max(minW, math.min(defW, room)) end
	bg:SetWidth(bw)
	label:SetShown(showLabel)
	head:SetWordWrap(false)
	if hw > cw - bw - 10 then head:SetWidth(math.max(30, cw - bw - 10)) end
end
local function fitHeads()
	headMid:SetWidth(0)
	headRight:SetWidth(0)
	if state.tab ~= "prof" and state.tab ~= "search" then
		filterBg:SetWidth(150)
		return
	end
	if state.tab == "prof" then
		fitHead(colMid, headMid, skillLabel, skillBg, 56, 40)
		fitHead(colRight, headRight, filterLabel, filterBg, 150, 60)
	else
		fitHead(colMid, headMid, filterLabel, filterBg, 150, 60)
	end
end

local loading = false
skillBox:SetScript("OnTextChanged", function(self)
	self.clear:SetShown((self:GetText() or "") ~= "")
	if loading or not state.line then return end
	local v = tonumber(self:GetText())
	state.minSkill[state.line] = v and v > 0 and v or nil
	refresh()
end)
filterBox:SetScript("OnTextChanged", function(self)
	self.clear:SetShown((self:GetText() or "") ~= "")
	if loading then return end
	if state.tab == "mem" then
		-- im Reiter Mitglieder sucht das Feld nach Namen
		local n = (self:GetText() or ""):lower()
		state.memFilter = n ~= "" and n or nil
		refresh()
		return
	end
	if not state.line or not state.filter[state.tab] then return end
	local t = (self:GetText() or ""):lower()
	state.filter[state.tab][state.line] = t ~= "" and t or nil
	refresh()
end)

-- Filter Balken: steht fest ueber der Rezeptliste der Suche
local fbar = CreateFrame("Button", nil, colMid, "BackdropTemplate")
fbar:SetPoint("TOPLEFT", 4, -4)
fbar:SetPoint("TOPRIGHT", -4, -4)
fbar:SetHeight(28)
skin(fbar, "bar")
fbar.icon = fbar:CreateTexture(nil, "ARTWORK")
fbar.icon:SetSize(20, 20)
fbar.icon:SetPoint("LEFT", 5, 0)
fbar.icon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_02")
fbar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
fbar.t = fbar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
fbar.t:SetPoint("LEFT", fbar.icon, "RIGHT", 6, 0)
fbar.r = fbar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
fbar.r:SetPoint("RIGHT", -8, 0)
fbar.r:SetPoint("LEFT", fbar.t, "RIGHT", 8, 0)
fbar.r:SetJustifyH("RIGHT")
fbar.r:SetWordWrap(false)
local fbarHl = fbar:CreateTexture(nil, "HIGHLIGHT")
fbarHl:SetAllPoints()
fbarHl:SetColorTexture(1, 1, 1, 0.08)
fbar:RegisterForClicks("LeftButtonUp", "RightButtonUp")
fbar:SetScript("OnClick", function(_, button)
	if button == "RightButton" and state.line then
		-- Rechtsklick setzt Filter, Sortierung und Suchtext dieses Berufs auf Standard
		state.sfilter[state.line] = nil
		state.filter.search[state.line] = nil
		state.collapsed.search[state.line], state.collapsed.prof[state.line] = nil, nil
		refresh()
	else
		NS.ToggleFilterMenu()
	end
end)
fbar:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.F_TIP, 1, 1, 1)
	GameTooltip:AddLine(L.F_TIP_RESET, 0.5, 0.8, 1)
	GameTooltip:Show()
end)
fbar:SetScript("OnLeave", function() GameTooltip:Hide() end)
fbar:Hide()

local listProf = makeList(colProf, 22)
local listMid = makeList(colMid, 20)
local listRight = makeList(colRight, 20)
local listWide = makeList(colWide, 22)

-- ist ein Rezept gewaehlt, steht rechts das Detail und die Spalten ruecken zusammen
local function detailOn()
	return state.recipe ~= nil and state.line ~= nil and (state.tab == "prof" or state.tab == "search")
end
local detailW = DETAIL_W
-- ist ein Rezept offen, klappt die Berufe Spalte auf Icons zusammen. Der Pfeil oben klappt sie wieder auf
local COL_SMALL = 62
local STAR_TEX = { "Interface\\AddOns\\KeineZeitGuildProfessions\\Media\\star_full.png",
	"Interface\\AddOns\\KeineZeitGuildProfessions\\Media\\star_empty.png" }
local function profSmall() return detailOn() and not state.profOpen end
local profToggle = NS.MakeButton(win, 26, 18)
profToggle:SetScript("OnClick", function()
	state.profOpen = not state.profOpen
	refresh()
end)
profToggle:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(state.profOpen and L.PROF_FOLD or L.PROF_UNFOLD, 1, 1, 1)
	GameTooltip:Show()
end)
profToggle:SetScript("OnLeave", function() GameTooltip:Hide() end)
profToggle:Hide()

-- Trennbalken zwischen den Spalten: mit der Maus ziehen, die Breite wird gemerkt. Rechtsklick = Standard
-- key: Feld in den Optionen (oder Funktion, die es liefert), sign -1: Balken links an der Spalte (Detail)
local function splitter(key, col, sign)
	sign = sign or 1
	local function k() return type(key) == "function" and key() or key end
	local sp = CreateFrame("Button", nil, win)
	sp:SetWidth(8)
	sp:SetFrameLevel(col:GetFrameLevel() + 5)
	local hl = sp:CreateTexture(nil, "OVERLAY")
	hl:SetPoint("TOP", 0, 0)
	hl:SetPoint("BOTTOM", 0, 0)
	hl:SetWidth(2)
	hl:SetColorTexture(1, 0.82, 0, 0.6)
	hl:Hide()
	sp:RegisterForClicks("RightButtonUp")
	sp:SetScript("OnEnter", function(self)
		hl:Show()
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L.SPLIT_TIP, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	sp:SetScript("OnLeave", function(self)
		if not self.drag then hl:Hide() end
		GameTooltip:Hide()
	end)
	sp:SetScript("OnClick", function()
		NS.db.opts[k()] = nil
		layout()
		refresh()
	end)
	sp:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then return end
		local scale = self:GetEffectiveScale()
		self.drag = { x = GetCursorPosition() / scale, w = col:GetWidth(), key = k() }
		self:SetScript("OnUpdate", function()
			local d = self.drag
			if not d then return end
			NS.db.opts[d.key] = math.floor(d.w + sign * (GetCursorPosition() / scale - d.x) + 0.5)
			layout()
		end)
	end)
	sp:SetScript("OnMouseUp", function(self)
		local d = self.drag
		if not d then return end
		self.drag = nil
		self:SetScript("OnUpdate", nil)
		if not self:IsMouseOver() then hl:Hide() end
		-- was nach dem Begrenzen wirklich gilt, merken
		NS.db.opts[d.key] = math.floor(col:GetWidth() + 0.5)
		refresh()
	end)
	sp:Hide()
	return sp
end
-- Berufe und Suche merken die mittlere Spalte getrennt, die Spalten sind dort verschieden
local splitProf = splitter("colProf", colProf)
local splitMid = splitter(function() return state.tab == "search" and "colMidS" or "colMid" end, colMid)
local splitDetail -- links am Detail, wird unten beim Detail angelegt
function NS.PlaceSplitters(profOn, midOn, detailShown)
	for _, x in ipairs({ { splitProf, colProf, profOn }, { splitMid, colMid, midOn } }) do
		local sp, col = x[1], x[2]
		sp:ClearAllPoints()
		sp:SetPoint("TOP", col, "TOPRIGHT", 2, 0)
		sp:SetPoint("BOTTOM", col, "BOTTOMRIGHT", 2, 0)
		sp:SetShown(x[3] and col:IsShown())
	end
	if splitDetail then splitDetail:SetShown(detailShown and true or false) end
end

layout = function()
	local w = win:GetWidth()
	local on = detailOn()
	-- ohne offenes Rezept wieder normal, beim naechsten Rezept wieder zugeklappt
	if not on then state.profOpen = nil end
	local opts = NS.db and NS.db.opts or {}
	-- Breite der Berufsliste: selbst gezogen (gemerkt) oder Standard
	-- gezogen darf sie viel breiter werden, solange rechts noch etwas Platz bleibt
	local col1Max = math.max(100, w - 8 - LEFT - 12 - 90 - 120 - (on and (DETAIL_W + 4) or 0))
	local COL1 = profSmall() and COL_SMALL or math.max(100, math.min(col1Max, tonumber(opts.colProf) or COL1))
	local search = state.tab == "search"
	-- Platz fuer alles rechts von der Berufsliste, ohne die Abstaende zwischen den Spalten
	local rest = w - 8 - LEFT - COL1 - 4 - 4 - (on and 4 or 0)
	local mid
	if search then
		-- Suche: wer es kann ist schmal und fest, Rezepte und Detail teilen sich den Rest
		local who = math.max(200, math.min(260, math.floor(rest * 0.30)))
		local free = rest - who
		detailW = on and math.max(DETAIL_W, math.floor(free * 0.45)) or 0
		-- selbst gezogen: Rezepte bleiben mindestens 120, "Wer kann das" mindestens 90
		if on and tonumber(opts.colDetail) then
			detailW = math.max(DETAIL_W, math.min(tonumber(opts.colDetail), rest - 120 - 90))
		end
		mid = free - detailW
		if tonumber(opts.colMidS) then
			mid = math.max(120, math.min(tonumber(opts.colMidS), rest - detailW - 90))
		end
		mid = math.max(120, math.min(mid, rest - detailW - 90))
	else
		-- Berufe: Spieler schmal, Rezepte breit, das Detail waechst mit
		detailW = on and math.max(DETAIL_W, math.floor(rest * 0.34)) or 0
		-- Detail selbst gezogen: Spieler bleiben mindestens 90, Rezepte mindestens 120
		if on and tonumber(opts.colDetail) then
			detailW = math.max(DETAIL_W, math.min(tonumber(opts.colDetail), rest - 90 - 120))
		end
		mid = on and math.max(220, math.floor(rest * 0.27)) or math.floor(rest * 0.42)
		-- selbst gezogen: gemerkte Breite, rechts bleiben immer mindestens 120 fuer die Rezepte
		if tonumber(opts.colMid) then
			mid = math.max(90, math.min(tonumber(opts.colMid), rest - detailW - 120))
		end
	end
	-- nichts darf ueber den Rand: Detail und mittlere Spalte notfalls kleiner (Rezepte bzw "Wer kann das" behalten etwas Platz)
	if on then detailW = math.max(DETAIL_W, math.min(detailW, rest - 90 - 120)) end
	mid = math.max(90, math.min(mid, rest - detailW - (search and 90 or 120)))
	local reserve = on and (detailW + 4) or 0
	colProf:ClearAllPoints()
	colProf:SetPoint("TOPLEFT", LEFT, -TOP)
	colProf:SetPoint("BOTTOMLEFT", LEFT, BOTTOM)
	colProf:SetWidth(COL1)
	profToggle:ClearAllPoints()
	profToggle:SetPoint("BOTTOMRIGHT", colProf, "TOPRIGHT", 0, 4)
	colMid:ClearAllPoints()
	colMid:SetPoint("TOPLEFT", colProf, "TOPRIGHT", 4, 0)
	colMid:SetPoint("BOTTOMLEFT", colProf, "BOTTOMRIGHT", 4, 0)
	colMid:SetWidth(mid)
	colRight:ClearAllPoints()
	colRight:SetPoint("TOPLEFT", colMid, "TOPRIGHT", 4, 0)
	colRight:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -8 - reserve, BOTTOM)
	if NS.PlaceSplitters then NS.PlaceSplitters(not profSmall(), true, on and colMid:IsShown()) end
	colWide:ClearAllPoints()
	colWide:SetPoint("TOPLEFT", LEFT, state.tab == "mem" and -TOP or -68)
	colWide:SetPoint("BOTTOMRIGHT", -8, BOTTOM)
	if NS.DetailFrame then NS.DetailFrame:SetWidth(math.max(DETAIL_W, detailW)) end
	if fitHeads then fitHeads() end
end

------------------------------------------------------------
-- Rezept Detail, haengt rechts am Fenster
------------------------------------------------------------
-- Verlauf, damit man nach dem Sprung in ein Unterrezept zurueck kommt
local history = {}

local detail = CreateFrame("Frame", "KeineZeitGPDetail", win, "BackdropTemplate")
-- das Detail ist eine Spalte wie die anderen: gleiche Hoehe, gleicher Rahmen, waechst mit dem Fenster
detail:SetPoint("TOPRIGHT", win, "TOPRIGHT", -8, -TOP)
detail:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -8, BOTTOM)
detail:SetWidth(DETAIL_W)
detail:EnableMouse(true)
skin(detail, "panel")
detail:Hide()
NS.DetailFrame = detail
splitDetail = splitter("colDetail", detail, -1)
splitDetail:SetFrameLevel(detail:GetFrameLevel() + 5)
splitDetail:SetPoint("TOP", detail, "TOPLEFT", -2, 0)
splitDetail:SetPoint("BOTTOM", detail, "BOTTOMLEFT", -2, 0)
splitDetail:Hide()
local headDetail = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
headDetail:SetPoint("BOTTOMLEFT", detail, "TOPLEFT", 2, 8)

-- x oben rechts: macht das Detail zu, wie nochmal aufs Rezept klicken
local dClose = NS.MakeClose(detail)
dClose:SetPoint("TOPRIGHT", 2, 2)
dClose:SetScript("OnClick", function()
	state.recipe = nil
	wipe(history)
	refresh()
end)
local dBack = NS.MakeButton(detail, 60, 18)
dBack:SetPoint("TOPRIGHT", -30, -8)
dBack:SetScript("OnClick", function()
	local h = table.remove(history)
	if h then
		state.line, state.recipe, state.count = h.line, h.recipe, h.count
		refresh()
	end
end)
local function jumpTo(recipeID, line, count)
	if not recipeID or not line then return end
	history[#history + 1] = { line = state.line, recipe = state.recipe, count = state.count }
	state.line, state.recipe, state.count = line, recipeID, math.max(1, count or 1)
	state.char = nil
	refresh()
end

local dIcon = CreateFrame("Button", nil, detail)
dIcon:SetSize(36, 36)
dIcon:SetPoint("TOPLEFT", 10, -10)
dIcon.tex = dIcon:CreateTexture(nil, "ARTWORK")
dIcon.tex:SetAllPoints()
dIcon.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
dIcon:SetScript("OnLeave", function() GameTooltip:Hide() end)

local dName = detail:CreateFontString(nil, "OVERLAY", "GameFontNormal")
dName:SetPoint("TOPLEFT", dIcon, "TOPRIGHT", 8, -1)
dName:SetPoint("RIGHT", -72, 0)
dName:SetJustifyH("LEFT")
dName:SetWordWrap(false)
-- kleines Rezept Symbol hinter dem Namen: zeigt das Rezept selbst (Werkzeug, Mats), Shift Klick in den Chat
local dRecipe = CreateFrame("Button", nil, detail)
dRecipe:SetSize(18, 18)
dRecipe.tex = dRecipe:CreateTexture(nil, "ARTWORK")
dRecipe.tex:SetAllPoints()
dRecipe.tex:SetTexture("Interface\\Icons\\INV_Scroll_03")
dRecipe.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
dRecipe:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
dRecipe:SetScript("OnLeave", function() GameTooltip:Hide() end)
local function recipeLink(id)
	local l = NS.Call("C_TradeSkillUI.GetRecipeLink", id)
	if type(l) ~= "string" or NS.Secret(l) or l == "" then l = NS.Call("GetSpellLink", id) end
	if type(l) ~= "string" or NS.Secret(l) or l == "" then l = NS.Call("C_Spell.GetSpellLink", id) end
	return type(l) == "string" and not NS.Secret(l) and l ~= "" and l or nil
end
dRecipe:SetScript("OnEnter", function(self)
	local id = state.recipe
	if not id then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local l = recipeLink(id)
	local ok = l and pcall(GameTooltip.SetHyperlink, GameTooltip, l)
	if not ok then pcall(GameTooltip.SetSpellByID, GameTooltip, id) end
	if l then GameTooltip:AddLine(L.RECIPE_LINK_TIP, 0.6, 0.6, 0.6) end
	GameTooltip:Show()
end)
dRecipe:SetScript("OnClick", function()
	local l = state.recipe and recipeLink(state.recipe)
	if l and IsShiftKeyDown() and ChatEdit_InsertLink then ChatEdit_InsertLink(l) end
end)
-- Lehrer Symbol oben rechts: das Rezept lernt man beim Lehrer. Eigener kleiner Tooltip mit drei Spalten
-- (Name, Gebiet, Koordinaten), damit alles sauber untereinander steht
local tTip = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
tTip:SetFrameStrata("TOOLTIP")
tTip:Hide()
skin(tTip)
tTip.head = tTip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
tTip.head:SetPoint("TOPLEFT", 10, -9)
tTip.rows = {}
local function tipRow(i)
	local r = tTip.rows[i]
	if not r then
		r = {}
		for k, font in pairs({ n = "GameFontHighlightSmall", z = "GameFontDisableSmall", c = "GameFontDisableSmall" }) do
			r[k] = tTip:CreateFontString(nil, "OVERLAY", font)
			r[k]:SetJustifyH("LEFT")
		end
		tTip.rows[i] = r
	end
	return r
end
-- Lehrer auf der Karte markieren: Wegpunkt vom Spiel, dazu TomTom, wenn es da ist
local function markTrainer(t)
	if not (t.m and t.x and t.y) then
		print(NS.CHAT_PROF .. L.TRAINER_NOPOS:format(t.n or "?"))
		return
	end
	local ok = false
	if TomTom and TomTom.AddWaypoint then
		ok = pcall(TomTom.AddWaypoint, TomTom, t.m, t.x / 100, t.y / 100, { title = t.n, persistent = false }) or ok
	end
	if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
		local okP, p = pcall(UiMapPoint.CreateFromCoordinates, t.m, t.x / 100, t.y / 100)
		if okP and p and pcall(C_Map.SetUserWaypoint, p) then
			ok = true
			if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
		end
	end
	if not InCombatLockdown() and OpenWorldMap then pcall(OpenWorldMap, t.m) end
	print(NS.CHAT_PROF .. (ok and L.TRAINER_MARKED or L.TRAINER_WHERE):format(t.n or "?", t.z or "", t.x, t.y))
end
-- Menue beim Klick auf das Lehrer Symbol: eine Zeile pro Lehrer, Klick markiert ihn auf der Karte
local tmenu = CreateFrame("Frame", "KeineZeitGPTrainerMenu", win, "BackdropTemplate")
tmenu:SetFrameStrata("DIALOG")
tmenu:EnableMouse(true)
skin(tmenu, "menu")
NS.Popup(tmenu)
tmenu:Hide()
tmenu.title = tmenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
tmenu.title:SetPoint("TOPLEFT", 8, -7)
local tClose = NS.MakeClose(tmenu)
tClose:SetPoint("TOPRIGHT", 2, 2)
tmenu.rows = {}
-- list und title: fuer die Haendler (Klick auf das H beim Material), sonst die Lehrer des Rezepts
local function showTrainerMenu(anchor, list, title, host)
	-- haengt am Fenster, aus dem es kommt (zb Einkaufszettel), sonst waere es mit den Berufen zu
	host = host or win
	if tmenu:GetParent() ~= host then
		tmenu:SetParent(host)
		tmenu:SetFrameStrata("DIALOG")
	end
	list = list or (state.recipe and NS.TrainersOf and NS.TrainersOf(state.recipe)) or {}
	if #list == 0 then return end
	if NS.NearSort and not list[1].o then list = NS.NearSort(list) end
	tmenu.title:SetText(title or L.TRAINER_MENU)
	local w = { 0, 0, 0 }
	for i, t in ipairs(list) do
		local r = tmenu.rows[i]
		if not r then
			r = CreateFrame("Button", nil, tmenu)
			r:SetHeight(20)
			local hl = r:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(1, 1, 1, 0.08)
			r.n = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			r.z = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
			r.c = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
			tmenu.rows[i] = r
		end
		-- Haendler: Preis und der guenstigste dazu
		local extra = ""
		if t.near then extra = extra .. "  |cff40ff40" .. L.NEAREST .. "|r" end
		if t.cheap then extra = extra .. "  |cffffd100" .. L.CHEAPEST .. "|r" end
		if t.p then extra = extra .. "  " .. NS.Money(t.p) end
		r.n:SetText((t.n or "?") .. extra)
		r.z:SetText(t.z or "")
		r.c:SetText((t.x and t.y) and ("%.1f / %.1f"):format(t.x, t.y) or "")
		w[1] = math.max(w[1], r.n:GetStringWidth())
		w[2] = math.max(w[2], r.z:GetStringWidth())
		w[3] = math.max(w[3], r.c:GetStringWidth())
		r:SetScript("OnClick", function()
			tmenu:Hide()
			markTrainer(t)
		end)
	end
	local width = 8 + w[1] + 14 + w[2] + 12 + w[3] + 8
	width = math.max(width, tmenu.title:GetStringWidth() + 40)
	for i, r in ipairs(tmenu.rows) do
		if i <= #list then
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", 4, -24 - (i - 1) * 20)
			r:SetWidth(width - 8)
			r.n:ClearAllPoints() r.z:ClearAllPoints() r.c:ClearAllPoints()
			r.n:SetPoint("LEFT", 4, 0)
			r.z:SetPoint("LEFT", 4 + w[1] + 14, 0)
			r.c:SetPoint("LEFT", 4 + w[1] + 14 + w[2] + 12, 0)
			r:Show()
		else
			r:Hide()
		end
	end
	tmenu:SetSize(width, 30 + #list * 20)
	tmenu:ClearAllPoints()
	tmenu:SetPoint("TOPLEFT", anchor, "BOTTOMRIGHT", 4, -2)
	tmenu:Show()
	NS.Pin(tmenu)
end
-- das H beim Preis (Material in den Berufen und im Einkaufszettel): Tooltip mit den Haendlern, Klick zeigt das Menue
function NS.VendorH(r, anchor, id, show, host)
	if not r.hBtn then
		r.hBtn = CreateFrame("Button", nil, r)
		r.hBtn:SetSize(16, 16)
		local hl = r.hBtn:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 0.82, 0, 0.25)
		r.hBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	local b = r.hBtn
	b:ClearAllPoints()
	b:SetPoint("RIGHT", anchor, "RIGHT", 3, 0)
	b:SetShown(show and true or false)
	if not show then return end
	b:SetScript("OnEnter", function(self)
		local list = NS.VendorsOf and NS.VendorsOf(id) or {}
		if NS.NearSort and #list > 0 then list = NS.NearSort(list) end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L.VENDOR_TIP, 1, 0.82, 0)
		if #list == 0 then
			GameTooltip:AddLine(L.VENDOR_NONE, 0.7, 0.7, 0.7, true)
		else
			for _, t in ipairs(list) do
				local extra = ""
				if t.near then extra = extra .. "  |cff40ff40" .. L.NEAREST .. "|r" end
				if t.cheap then extra = extra .. "  |cffffd100" .. L.CHEAPEST .. "|r" end
				if t.p then extra = extra .. "  " .. NS.Money(t.p) end
				GameTooltip:AddDoubleLine((t.n or "?") .. extra, (t.z or "") .. ((t.x and t.y) and ("  %.1f / %.1f"):format(t.x, t.y) or ""), 1, 1, 1, 0.7, 0.7, 0.7)
			end
			GameTooltip:AddLine(L.VENDOR_CLICK, 0.5, 0.8, 1)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnClick", function(self)
		GameTooltip:Hide()
		local list = NS.VendorsOf and NS.VendorsOf(id) or {}
		if #list > 0 then showTrainerMenu(self, list, L.VENDOR_MENU, host) end
	end)
end
local dTrainer = CreateFrame("Frame", nil, detail)
dTrainer:SetSize(20, 20)
dTrainer.tex = dTrainer:CreateTexture(nil, "ARTWORK")
dTrainer.tex:SetAllPoints()
dTrainer.tex:SetTexture("Interface\\GossipFrame\\TrainerGossipIcon")
dTrainer:EnableMouse(true)
dTrainer:SetScript("OnEnter", function(self)
	local list = state.recipe and NS.TrainersOf and NS.TrainersOf(state.recipe) or {}
	if NS.NearSort and #list > 0 then list = NS.NearSort(list) end
	tTip.head:SetText(L.TRAINER_TIP)
	for _, r in ipairs(tTip.rows) do r.n:Hide() r.z:Hide() r.c:Hide() end
	local rows = {}
	if #list == 0 then
		rows[1] = { L.TRAINER_NONE, "", "" }
	else
		for _, t in ipairs(list) do
			rows[#rows + 1] = { (t.n or "?") .. (t.near and ("  |cff40ff40" .. L.NEAREST .. "|r") or ""), t.z or "", (t.x and t.y) and ("%.1f / %.1f"):format(t.x, t.y) or "" }
		end
	end
	local w = { 0, 0, 0 }
	for i, d in ipairs(rows) do
		local r = tipRow(i)
		r.n:SetText(d[1]) r.z:SetText(d[2]) r.c:SetText(d[3])
		r.n:SetTextColor(1, 1, 1)
		w[1] = math.max(w[1], r.n:GetStringWidth())
		w[2] = math.max(w[2], r.z:GetStringWidth())
		w[3] = math.max(w[3], r.c:GetStringWidth())
	end
	local hint = #list > 0
	if hint then
		local r = tipRow(#rows + 1)
		r.n:SetText(L.TRAINER_CLICK) r.z:SetText("") r.c:SetText("")
		r.n:SetTextColor(0.6, 0.6, 0.6)
		rows[#rows + 1] = { L.TRAINER_CLICK, "", "" }
	end
	local y = -30
	for i = 1, #rows do
		local r = tTip.rows[i]
		r.n:ClearAllPoints() r.z:ClearAllPoints() r.c:ClearAllPoints()
		r.n:SetPoint("TOPLEFT", 10, y)
		r.z:SetPoint("TOPLEFT", 10 + w[1] + 14, y)
		r.c:SetPoint("TOPLEFT", 10 + w[1] + 14 + w[2] + 12, y)
		r.n:Show() r.z:Show() r.c:Show()
		y = y - 16
	end
	local width = 10 + w[1] + (w[2] > 0 and 14 + w[2] or 0) + (w[3] > 0 and 12 + w[3] or 0) + 10
	if hint then width = math.max(width, tTip.rows[#rows].n:GetStringWidth() + 20) end
	tTip:SetSize(math.max(width, tTip.head:GetStringWidth() + 20), -y + 6)
	tTip:ClearAllPoints()
	tTip:SetPoint("TOPLEFT", self, "BOTTOMRIGHT", 4, -2)
	tTip:Show()
end)
dTrainer:SetScript("OnLeave", function() tTip:Hide() end)
dTrainer:SetScript("OnMouseUp", function(self)
	tTip:Hide()
	if tmenu:IsShown() then tmenu:Hide() else showTrainerMenu(self) end
end)
dTrainer:SetScript("OnHide", function() tTip:Hide() end)
dTrainer:Hide()
local dSub = detail:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
dSub:SetPoint("TOPLEFT", dName, "BOTTOMLEFT", 0, -3)
dSub:SetPoint("RIGHT", -10, 0)
dSub:SetJustifyH("LEFT")

-- Zaehler: wie oft soll hergestellt werden
local cLabel = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cLabel:SetPoint("TOPLEFT", 10, -58)
local function stepButton(text, delta)
	local b = NS.MakeButton(detail, 22, 20)
	b:SetText(text)
	b:SetScript("OnClick", function()
		state.count = math.max(1, math.min(999, (state.count or 1) + delta))
		refresh()
	end)
	return b
end
local cMinus = stepButton("-", -1)
cMinus:SetPoint("LEFT", cLabel, "RIGHT", 6, 0)
local cBg, cBox = editBox(detail, 40)
cBg:SetPoint("LEFT", cMinus, "RIGHT", 2, 0)
cBox:SetNumeric(true)
cBox:SetMaxLetters(3)
cBox:SetJustifyH("CENTER")
local cPlus = stepButton("+", 1)
cPlus:SetPoint("LEFT", cBg, "RIGHT", 2, 0)
local cMakes = detail:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
cMakes:SetPoint("LEFT", cPlus, "RIGHT", 8, 0)
local shopAdd = NS.MakeButton(detail, 120, 20)
shopAdd:SetPoint("TOPRIGHT", -10, -55)
if NS.FitText then NS.FitText(shopAdd) end
shopAdd:SetScript("OnClick", function()
	if state.recipe and NS.ShopAdd then NS.ShopAdd(state.recipe, state.count or 1) end
end)
tip(shopAdd, function() return L.SHOP_ADD_TIP end)
cBox:SetScript("OnTextChanged", function(self, user)
	if not user then return end
	local v = tonumber(self:GetText())
	if v and v >= 1 then
		state.count = math.min(999, v)
		refresh()
	end
end)

local dMatHead = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
dMatHead:SetPoint("TOPLEFT", 10, -86)
local matBox = panel(detail)
matBox:SetPoint("TOPLEFT", 8, -100)
matBox:SetPoint("RIGHT", -8, 0)
matBox:SetHeight(180)
local listMat = makeList(matBox, 32, true)

-- Kosten: Material gesamt, was dir noch fehlt, Wert des Ergebnisses
local dCost = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
dCost:SetPoint("TOPLEFT", matBox, "BOTTOMLEFT", 2, -5)
dCost:SetPoint("RIGHT", -10, 0)
dCost:SetJustifyH("LEFT")
dCost:SetWordWrap(false)
-- zweite Zeile als eigenes Feld: mit Zeilenabstand in einem Feld rutschen die Muenzen nach oben
local dCost2 = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
dCost2:SetPoint("TOPLEFT", dCost, "BOTTOMLEFT", 0, -4)
dCost2:SetPoint("RIGHT", -10, 0)
dCost2:SetJustifyH("LEFT")
dCost2:SetWordWrap(false)
local dWhoHead = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
local whoBox = panel(detail)
local listWho = makeList(whoBox, 20)
-- aus Mitglieder gekommen: direkt den Spieler anfluestern
local plWhisper = NS.MakeButton(detail, 150, 18)
plWhisper:SetPoint("BOTTOMRIGHT", whoBox, "TOPRIGHT", 0, 3)
plWhisper:Hide()

-- Wowhead Link: das Spiel darf keinen Browser oeffnen, darum ein Feld zum Kopieren
local linkBtn = NS.MakeButton(detail, 100, 20)
linkBtn:SetPoint("BOTTOMLEFT", 8, 8)
linkBtn:SetText("Wowhead")
-- das Feld mit dem Link steht rechts neben dem Knopf
local linkBg, linkBox = editBox(detail, 100)
linkBg:SetPoint("LEFT", linkBtn, "RIGHT", 4, 0)
linkBg:SetPoint("RIGHT", detail, "RIGHT", -8, 0)
linkBg:Hide()
local currentUrl
linkBox:SetScript("OnEditFocusLost", function() linkBg:Hide() end)
linkBox:SetScript("OnTextChanged", function(self, user)
	-- Feld ist nur zum Kopieren da, Tippen stellt den Link wieder her
	if user and currentUrl then
		self:SetText(currentUrl)
		self:HighlightText()
	end
end)
linkBtn:SetScript("OnClick", function()
	if not currentUrl then return end
	linkBg:Show()
	linkBox:SetText(currentUrl)
	linkBox:SetCursorPosition(0)
	linkBox:SetFocus()
	linkBox:HighlightText()
end)
tip(linkBtn, function() return L.WOWHEAD_TIP end)

local function wowheadUrl(recipeID, link, outputID)
	local base = "https://www.wowhead.com/forever/" .. (NS.Lang() == "de" and "de/" or "")
	local itemID = (link and tonumber(link:match("item:(%d+)"))) or outputID
	if itemID then return base .. "item=" .. itemID end
	return base .. "spell=" .. recipeID
end

------------------------------------------------------------
-- Ein Spieler im Reiter Berufe: kommt von Mitglieder "Rezepte einsehen".
-- Links nur seine Berufe (Main zuerst, dann was nur Twinks haben), Mitte nur seine Chars mit "Alle Chars" oben
------------------------------------------------------------
local ALL_CHARS = "\1all"
-- mehrere Spieler markiert (Shift Klick), die Namen stehen in state.marks
local MULTI = "\1multi"
local function firstName(n) return (n:match("^(%S+)")) or n end
-- alle Chars desselben Spielers (gleicher Besitzer), eigene: alle eigenen
local function playerChars(name, mine)
	local out = {}
	if mine then
		for n in pairs(NS.db.myChars) do out[#out + 1] = n end
	else
		local chars = NS.Chars()
		local c = chars[name]
		local key = c and c.owner or name
		for n, x in pairs(chars) do
			if (x.owner or n) == key then out[#out + 1] = n end
		end
		if #out == 0 then out[1] = name end
	end
	table.sort(out)
	return out
end
-- nur im Reiter Berufe, die Suche zeigt immer alles
local function playerOn() return state.player ~= nil and state.tab == "prof" end
-- Reihenfolge: Haupt und Farmberufe nach Name, dann Kochkunst, Erste Hilfe, Angeln, dann der Rest
local SIDE_ORDER = { [185] = 1, [129] = 2, [356] = 3 }
local function lineOrder(line)
	if NS.ProfGroup(line) < 3 then return 0 end
	return SIDE_ORDER[line] or 4
end
local function sortLines(list)
	table.sort(list, function(a, b)
		local oa, ob = lineOrder(a.line), lineOrder(b.line)
		if oa ~= ob then return oa < ob end
		return a.name < b.name
	end)
end
-- wen anfluestern: wer vom Spieler gerade online ist, sonst wer das Rezept kann (hoechste Stufe)
local function playerTarget(recipeID, line)
	local pl = state.player
	if not pl then return nil end
	for _, n in ipairs(pl.names) do
		local kind, on = NS.Presence(n)
		if kind == "on" or kind == "twink" then return on or n end
	end
	local best, bestRank
	local who = recipeID and NS.WhoIndex(line)[recipeID] or {}
	for _, n in ipairs(who) do
		if pl.set[n] then
			local c = NS.Chars()[n]
			local r = c and c.profs and c.profs[line] and c.profs[line].rank or 0
			if not bestRank or r > bestRank then best, bestRank = n, r end
		end
	end
	return best or pl.main
end
-- zurueck zum normalen Reiter Berufe (wie der gelbe Balken)
function NS.ClearPlayerView()
	if not state.player then return end
	state.player, state.char, state.recipe = nil, nil, nil
	refresh()
end
-- pick: gleich das erste Rezept mit Detail oeffnen (fuer die Screenshots im Test Addon)
function NS.OpenMemberView(name, mine, pick)
	local names = playerChars(name, mine)
	local set = {}
	for _, n in ipairs(names) do set[n] = true end
	local main
	if mine then
		main = set[NS.db.main or ""] and NS.db.main or (set[NS.Me()] and NS.Me()) or nil
	else
		local chars = NS.Chars()
		for _, n in ipairs(names) do
			if chars[n] and chars[n].main == n then main = n break end
		end
	end
	main = main or name
	state.player = { name = main, mine = mine, names = names, set = set, main = main }
	state.tab, state.profTab = "prof", "prof"
	state.line, state.char, state.recipe = nil, ALL_CHARS, nil
	state.pickFirst = pick and true or nil
	NS.Open("prof")
end

-- Zeilen "wer kann das": im Detail und in der rechten Spalte der Suche
local function fillWho(list, line, id, link, name, emptyText)
	local who = id and NS.WhoIndex(line)[id] or {}
	local rows = {}
	for _, n in ipairs(who) do
		local kind, on = NS.Presence(n)
		rows[#rows + 1] = { name = n, kind = kind, on = on, order = kind == "on" and 1 or (kind == "twink" and 2 or 3) }
	end
	-- aus Mitglieder gekommen: die Chars dieses Spielers ganz oben
	local pl = state.player and state.tab == "prof" and state.player or nil
	table.sort(rows, function(a, b)
		local pa, pb = pl and pl.set[a.name] or false, pl and pl.set[b.name] or false
		if pa ~= pb then return pa end
		if a.order ~= b.order then return a.order < b.order end
		return a.name < b.name
	end)
	local now = NS.Now()
	list:Set(#rows, function(r, i)
		local d = rows[i]
		local c = NS.Chars()[d.name]
		r.hasIcon = false
		local cd = c and c.cds and c.cds[id]
		local extra = (cd and cd > now) and ("  |cffff9933" .. L.CD_LEFT:format(duration(cd - now)) .. "|r") or ""
		r.text:SetText(d.name .. ((c and c.ext) and " |cff808080(" .. L.EXT_TAG .. ")|r" or "") .. extra)
		r.text:SetTextColor(classColor(NS.ClassOf(d.name)))
		if d.kind == "on" then
			r.right:SetText(L.ONLINE)
			r.right:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
		elseif d.kind == "twink" then
			r.right:SetText(L.ONLINE_TWINK)
			r.right:SetTextColor(BLUE[1], BLUE[2], BLUE[3])
		else
			r.right:SetText(L.OFFLINE)
			r.right:SetTextColor(GREY[1], GREY[2], GREY[3])
		end
		local target = d.on or d.name
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(d.name, classColor(NS.ClassOf(d.name)))
			if c and c.main and c.main ~= d.name then GameTooltip:AddLine(L.TWINK_OF:format(c.main), 0.7, 0.7, 0.7) end
			if d.kind == "twink" then GameTooltip:AddLine(L.ON_CHAR:format(d.on), BLUE[1], BLUE[2], BLUE[3]) end
			local p = c and c.profs and c.profs[line]
			if p and p.rank then GameTooltip:AddLine(NS.ProfName(line) .. " " .. p.rank .. (p.max and ("/" .. p.max) or ""), 1, 1, 1) end
			if c and c.ext then GameTooltip:AddLine(L.EXT_OXM:format(date("%d.%m.%Y", c.updated or 0)), 0.6, 0.6, 0.6, true) end
			GameTooltip:AddLine(L.CLICK_WHISPER:format(target), 0.5, 0.8, 1)
			GameTooltip:AddLine(L.CLICK_RECIPES, 0.5, 0.8, 1)
			GameTooltip:Show()
		end)
		r:SetScript("OnClick", function(_, button)
			if button == "RightButton" then
				state.tab = "prof"
				state.char = d.name
				refresh()
			else
				NS.Whisper(target, link, name, state.count)
			end
		end)
	end, emptyText)
	return #rows
end

-- kleine Liste am Mauszeiger: wer kann das Unterteil herstellen (hoechstens 5, online zuerst)
local wmenu = CreateFrame("Frame", "KeineZeitGPWhoMenu", win, "BackdropTemplate")
wmenu:SetFrameStrata("DIALOG")
wmenu:SetSize(250, 100)
wmenu:EnableMouse(true)
skin(wmenu, "menu")
NS.Popup(wmenu)
wmenu:Hide()
local wTitle = wmenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
wTitle:SetPoint("TOPLEFT", 8, -7)
wTitle:SetPoint("RIGHT", -26, 0)
wTitle:SetJustifyH("LEFT")
wTitle:SetWordWrap(false)
local wClose = NS.MakeClose(wmenu)
wClose:SetPoint("TOPRIGHT", 2, 2)
local wRows = {}
local function showWhoMenu(recipeID, line, itemID, need)
	local who = NS.WhoIndex(line)[recipeID] or {}
	local list = {}
	for _, n in ipairs(who) do
		local kind, on = NS.Presence(n)
		list[#list + 1] = { name = n, kind = kind, on = on, order = kind == "on" and 1 or (kind == "twink" and 2 or 3) }
	end
	table.sort(list, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return a.name < b.name
	end)
	local rname = NS.RecipeInfo(recipeID)
	wTitle:SetText(L.WHO_CAN .. ": " .. rname)
	local _, ilink = NS.Call("C_Item.GetItemInfo", itemID)
	local iname = NS.Call("C_Item.GetItemNameByID", itemID)
	local shown = math.min(5, #list)
	local lines = shown + ((#list > 5 or #list == 0) and 1 or 0)
	for i = 1, math.max(lines, #wRows) do
		local r = wRows[i]
		if not r and i <= lines then
			r = CreateFrame("Button", nil, wmenu)
			r:SetSize(238, 20)
			r:SetPoint("TOPLEFT", 6, -24 - (i - 1) * 20)
			local hl = r:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(1, 1, 1, 0.08)
			r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			r.text:SetPoint("LEFT", 4, 0)
			r.text:SetWidth(140)
			r.text:SetJustifyH("LEFT")
			r.text:SetWordWrap(false)
			r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			r.right:SetPoint("RIGHT", -4, 0)
			wRows[i] = r
		end
		if r then
			local d = list[i]
			if i <= shown and d then
				r.text:SetText(d.name)
				r.text:SetTextColor(classColor(NS.ClassOf(d.name)))
				local col = d.kind == "on" and GREEN or (d.kind == "twink" and BLUE or GREY)
				r.right:SetText(d.kind == "on" and L.ONLINE or (d.kind == "twink" and L.ONLINE_TWINK or L.OFFLINE))
				r.right:SetTextColor(col[1], col[2], col[3])
				r:SetScript("OnClick", function()
					wmenu:Hide()
					NS.Whisper(d.on or d.name, ilink, iname or rname, need)
				end)
				r:Show()
			elseif i == shown + 1 and i <= lines then
				r.text:SetText(#list == 0 and L.NOBODY or L.MORE:format(#list - 5))
				r.text:SetTextColor(0.6, 0.6, 0.6)
				r.right:SetText("")
				r:SetScript("OnClick", nil)
				r:Show()
			else
				r:Hide()
			end
		end
	end
	wmenu:SetHeight(32 + lines * 20)
	local x, y = GetCursorPosition()
	local sc = wmenu:GetEffectiveScale()
	wmenu:ClearAllPoints()
	wmenu:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x / sc - 4, y / sc + 4)
	wmenu:Show()
end

-- Rechtsklick auf ein Mitglied: Anfluestern, einladen, alle Rezepte einsehen
local mmenu = CreateFrame("Frame", "KeineZeitGPMemberMenu", win, "BackdropTemplate")
mmenu:SetFrameStrata("DIALOG")
mmenu:SetSize(190, 100)
mmenu:EnableMouse(true)
skin(mmenu, "menu")
NS.Popup(mmenu)
mmenu:Hide()
local mTitle = mmenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
mTitle:SetPoint("TOPLEFT", 8, -7)
mTitle:SetPoint("RIGHT", -26, 0)
mTitle:SetJustifyH("LEFT")
mTitle:SetWordWrap(false)
local mClose = NS.MakeClose(mmenu)
mClose:SetPoint("TOPRIGHT", 2, 2)
local mRows = {}
local function showMemberMenu(name, target, online, mine, recipes)
	mTitle:SetText(name)
	mTitle:SetTextColor(classColor(NS.ClassOf(name)))
	local list = {}
	-- bei den eigenen Chars nur die Rezepte
	if not mine then
		list[#list + 1] = { text = L.MENU_WHISPER .. (target ~= name and ("  |cff59a6ff(" .. target .. ")|r") or ""), fn = function() NS.Whisper(target) end }
		list[#list + 1] = { text = L.MENU_INVITE, off = not online, fn = function()
			if not NS.Call("C_PartyInfo.InviteUnit", target) then NS.Call("InviteUnit", target) end
		end }
	end
	-- ohne Addon gibt es keine Rezepte: grau und macht nichts
	list[#list + 1] = { text = L.MENU_RECIPES, off = not recipes, dead = not recipes, fn = recipes }
	for i, e in ipairs(list) do
		local r = mRows[i]
		if not r then
			r = CreateFrame("Button", nil, mmenu)
			r:SetSize(178, 20)
			r:SetPoint("TOPLEFT", 6, -24 - (i - 1) * 20)
			local hl = r:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(1, 1, 1, 0.08)
			r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			r.text:SetPoint("LEFT", 4, 0)
			r.text:SetPoint("RIGHT", -4, 0)
			r.text:SetJustifyH("LEFT")
			r.text:SetWordWrap(false)
			mRows[i] = r
		end
		r.text:SetText(e.text)
		-- offline: Einladen grau, geht trotzdem (Stand kann veraltet sein)
		if e.off then r.text:SetTextColor(0.55, 0.55, 0.55) else r.text:SetTextColor(1, 1, 1) end
		r:SetScript("OnClick", function()
			if e.dead then return end
			mmenu:Hide()
			e.fn()
		end)
		r:SetScript("OnEnter", e.dead and function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(L.NO_RECIPES_NOADDON, 1, 1, 1, true)
			GameTooltip:Show()
		end or nil)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:Show()
	end
	for i = #list + 1, #mRows do mRows[i]:Hide() end
	mmenu:SetHeight(32 + #list * 20)
	local x, y = GetCursorPosition()
	local sc = mmenu:GetEffectiveScale()
	mmenu:ClearAllPoints()
	mmenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / sc + 4, y / sc + 4)
	mmenu.closedAt = nil
	mmenu:Show()
end

local function showDetail()
	local id = state.recipe
	wmenu:Hide()
	if not id or not detailOn() then
		detail:Hide()
		return
	end
	detail:Show()
	linkBg:Hide()
	local name, icon, link, quality = NS.RecipeInfo(id)
	local mats, outputID, qMin, qMax = NS.RecipeMats(id)
	local count = state.count or 1
	currentUrl = wowheadUrl(id, link, outputID)
	dIcon.tex:SetTexture(icon)
	dIcon:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if link then
			pcall(GameTooltip.SetHyperlink, GameTooltip, link)
		else
			pcall(GameTooltip.SetSpellByID, GameTooltip, id)
		end
		GameTooltip:Show()
	end)
	local q = QUALITY[quality or 1] or QUALITY[1]
	dName:SetText(name)
	dName:SetTextColor(q[1], q[2], q[3])
	dRecipe:ClearAllPoints()
	dRecipe:SetPoint("LEFT", dName, "LEFT", math.min(dName:GetStringWidth(), dName:GetWidth() > 0 and dName:GetWidth() or 999) + 6, 0)
	dSub:SetText(NS.ProfName(state.line))
	cLabel:SetText(L.COUNT)
	shopAdd:SetText(L.SHOP_ADD)
	if not cBox:HasFocus() then cBox:SetText(tostring(count)) end
	local made = (qMin or 1) * count
	local madeMax = (qMax or qMin or 1) * count
	cMakes:SetText((made > 1 or madeMax > 1) and L.MAKES:format(madeMax > made and (made .. " - " .. madeMax) or tostring(made)) or "")
	dMatHead:SetText(L.MATERIAL)
	headDetail:SetText(L.DETAIL)
	dBack:SetText(L.BACK)
	dBack:SetShown(#history > 0)
	dTrainer:ClearAllPoints()
	if #history > 0 then dTrainer:SetPoint("RIGHT", dBack, "LEFT", -6, 0) else dTrainer:SetPoint("TOPRIGHT", -32, -10) end
	dTrainer:SetShown(NS.IsTrainer and NS.IsTrainer(id) or false)
	-- Zeilen aufbauen: Material, darunter klein und eingerueckt das, woraus es hergestellt wird
	local rows = {}
	for _, m in ipairs(mats) do
		local need = m.count * count
		local subID, subLine, subWho = NS.RecipeFor(m.id)
		if subID == id then subID = nil end
		local crafts
		if subID then
			local subMats, _, subMin = NS.RecipeMats(subID)
			crafts = math.ceil(need / math.max(1, subMin or 1))
			rows[#rows + 1] = { id = m.id, need = need, recipe = subID, line = subLine, who = subWho, crafts = crafts }
			for _, sm in ipairs(subMats) do
				local sID, sLine = NS.RecipeFor(sm.id)
				if sID == subID or sID == id then sID = nil end
				-- Klick auf ein Unterteil springt zu dessen Rezept, sonst zum Rezept des Materials
				rows[#rows + 1] = { id = sm.id, need = sm.count * crafts, sub = true,
					recipe = sID or subID, line = sID and sLine or subLine,
					crafts = sID and math.ceil(sm.count * crafts) or crafts }
			end
		else
			rows[#rows + 1] = { id = m.id, need = need }
		end
	end
	-- Kosten nur ueber die Hauptmaterialien, die Unterteile sind ja die Alternative dazu
	local showPrices = NS.HasPrices()
	local total, missing, noPrice, srcName, srcAge = 0, 0, 0, nil, nil
	if showPrices then
		for _, m in ipairs(rows) do
			if not m.sub then
				local p, src, age, vend = NS.Price(m.id)
				m.price, m.vendor = p, vend
				if p then
					total = total + p * m.need
					local bags, bank = NS.Stock(m.id)
					missing = missing + p * math.max(0, m.need - (bags or 0) - (bank or 0))
					-- als Quelle unten steht das AH Addon, Haendler Preise sind beim Material markiert
					if not vend then
						srcName = srcName or src
						if age and (not srcAge or age > srcAge) then srcAge = age end
					end
				else
					noPrice = noPrice + 1
				end
			end
		end
	end
	local costLines = {}
	if showPrices and #rows > 0 then
		costLines[1] = L.COST_MAT:format(NS.Money(total)) .. "   " .. L.COST_MISSING:format(NS.Money(missing))
		local outPrice = outputID and NS.Price(outputID)
		local line2 = outPrice and L.COST_RESULT:format(NS.Money(outPrice * (qMin or 1) * count)) or ""
		local src = srcName and (srcName .. (srcAge and (", " .. L.COST_AGE:format(NS.AgeText(srcAge))) or "")) or nil
		if noPrice > 0 then src = (src and (src .. ", ") or "") .. L.COST_NOPRICE:format(noPrice) end
		if src then line2 = line2 .. (line2 ~= "" and "   " or "") .. "|cff808080" .. src .. "|r" end
		if line2 ~= "" then costLines[2] = line2 end
	end
	dCost:SetText(costLines[1] or "")
	dCost2:SetText(costLines[2] or "")
	-- Verlauf vom fertigen Produkt
	if NS.HistBtn then NS.HistBtn(detail, dCost2, outputID, costLines[2] and outputID) end
	local shift = #costLines * 16
	-- Suche: wer es kann steht in der Spalte daneben. Berufe: Liste zum Anfluestern unter den Kosten
	local ownWho = state.tab ~= "search"
	dWhoHead:SetShown(ownWho)
	whoBox:SetShown(ownWho)
	local free = (detail:GetHeight() or 400) - 100 - shift - 44
	if ownWho then
		matBox:SetHeight(math.max(100, math.floor((free - 26) * 0.62)))
	else
		matBox:SetHeight(math.max(120, free))
	end
	dWhoHead:ClearAllPoints()
	dWhoHead:SetPoint("TOPLEFT", matBox, "BOTTOMLEFT", 2, -10 - shift)
	whoBox:ClearAllPoints()
	whoBox:SetPoint("TOPLEFT", matBox, "BOTTOMLEFT", 0, -24 - shift)
	whoBox:SetPoint("BOTTOMRIGHT", -8, 36)
	listMat:Set(#rows, function(r, i)
		local m = rows[i]
		local iname = NS.ItemName(m.id)
		r.icon:SetTexture(NS.Call("C_Item.GetItemIconByID", m.id) or 134400)
		local mq = NS.Call("C_Item.GetItemQualityByID", m.id)
		local c = QUALITY[type(mq) == "number" and mq or 1] or QUALITY[1]
		local bags, bank = NS.Stock(m.id)
		local guild, gTime, gBy = NS.GuildStock(m.id)
		-- gruen: Taschen reichen, gelb: nur mit Bank, blau: nur mit der Gildenbank, rot: reicht nicht
		local col = GREY
		if bags then
			if bags >= m.need then col = GREEN
			elseif bags + bank >= m.need then col = YELLOW
			elseif guild and bags + bank + guild >= m.need then col = BLUE
			else col = RED end
		end
		local stockText = bags and (L.BAGS .. " " .. bags .. "  ·  " .. L.BANK .. " " .. bank .. (guild and ("  ·  " .. L.GBANK .. " " .. guild) or "")) or ""
		if m.sub then
			r.h, r.two, r.indent = 18, false, 26
			r.text:SetText(m.need .. "x " .. iname)
			r.text:SetTextColor(c[1] * 0.8, c[2] * 0.8, c[3] * 0.8)
		else
			r.text:SetText(m.need .. "x " .. iname .. (m.recipe and "  |cff59a6ff>|r" or ""))
			r.text:SetTextColor(c[1], c[2], c[3])
			if bags then
				r.sub:SetText(stockText)
				r.sub:SetTextColor(col[1], col[2], col[3])
			end
		end
		if bags then
			r.right:SetText((bags + bank) .. "/" .. m.need)
			r.right:SetTextColor(col[1], col[2], col[3])
		end
		if m.price then r.price:SetText(NS.Money(m.price * m.need) .. (m.vendor and " |cffd0b070H|r" or "")) end
		-- Klick auf das H: Haendler zeigen und auf der Karte markieren
		NS.VendorH(r, r.price, m.id, m.price and m.vendor and true or false)
		-- Maus auf den Preis: Verlauf der letzten 30 Tage
		if NS.HistBtn then NS.HistBtn(r, r.price, m.id, m.price and not m.vendor) end
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			pcall(GameTooltip.SetItemByID, GameTooltip, m.id)
			if m.price then
				GameTooltip:AddLine((m.vendor and (m.vendor == "est" and L.COST_VENDOR_EST or L.COST_VENDOR) or L.COST_EACH):format(NS.Money(m.price)), 1, 1, 1)
			end
			if bags and m.sub then GameTooltip:AddLine(stockText, col[1], col[2], col[3]) end
			if guild then GameTooltip:AddLine(L.GBANK_STAND:format(date("%d.%m. %H:%M", gTime), gBy or "?"), 0.6, 0.6, 0.6) end
			if m.recipe then
				local rn = NS.RecipeInfo(m.recipe)
				GameTooltip:AddLine(L.CLICK_SUB:format(rn, NS.ProfName(m.line)), 0.5, 0.8, 1, true)
				GameTooltip:AddLine(L.CLICK_SUB_WHO, 0.5, 0.8, 1, true)
			end
			GameTooltip:Show()
		end)
		r.kzLinked = true
		r:SetScript("OnClick", function(_, button)
			-- Shift Klick verlinkt im Chat, Linksklick springt zum Rezept, Rechtsklick zeigt wer es kann
			if IsShiftKeyDown() then
				local _, ilink = NS.Call("C_Item.GetItemInfo", m.id)
				if ilink and ChatEdit_InsertLink then ChatEdit_InsertLink(ilink) end
			elseif m.recipe and button == "RightButton" then
				-- zeigt die Leute fuer das Rezept, das genau dieses Teil herstellt
				local rid, rline = NS.RecipeFor(m.id)
				if rid then showWhoMenu(rid, rline, m.id, m.need) end
			elseif m.recipe then
				jumpTo(m.recipe, m.line, m.crafts)
			end
		end)
	end, "")
	if ownWho then
		local n = fillWho(listWho, state.line, id, link, name, L.NOBODY)
		dWhoHead:SetText(L.WHO_CAN .. " (" .. n .. ")")
	end
	local pl = state.player
	local target = ownWho and pl and not pl.mine and state.tab == "prof" and playerTarget(id, state.line) or nil
	plWhisper:SetShown(target ~= nil)
	if target then
		plWhisper:SetText(L.PL_WHISPER:format(firstName(target)))
		plWhisper:SetScript("OnClick", function() NS.Whisper(target, link, name, state.count) end)
		plWhisper:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L.PL_WHISPER_TIP:format(target), 1, 1, 1, true)
			GameTooltip:Show()
		end)
		plWhisper:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
end

------------------------------------------------------------
-- Zeichnen
------------------------------------------------------------
local function recipeRows(ids, filter, idx, opt)
	local rows = {}
	for _, id in ipairs(ids) do
		local name, icon, link, quality = NS.RecipeInfo(id)
		local known = idx and idx[id] and #idx[id] > 0 or false
		-- Verzauberungen (ohne hergestelltes Item): kurze Wirkung dahinter, auch fuer die Suche
		local fx = NS.db.out[id] == 0 and NS.SpellEffect and NS.SpellEffect(id) or nil
		local keep = not filter or name:lower():find(filter, 1, true) or (fx and fx:lower():find(filter, 1, true))
		local bop = false
		-- Saison der Entdeckungen gibt es auf Forever nicht
		if keep and NS.IsSoD(id) then keep = false end
		if keep and opt then
			if opt.only and not known then keep = false end
			-- nur was mir fehlt: keiner meiner eigenen Chars kann es
			if keep and opt.missing and idx and idx[id] then
				for _, who in ipairs(idx[id]) do
					if NS.db.myChars[who] then keep = false break end
				end
			end
			if keep and opt.class and NS.RecipeClass(id) ~= opt.class then keep = false end
			-- gebunden beim Aufheben kann man nicht fuer andere herstellen: standardmaessig aus.
			-- Wer danach sucht, sieht es trotzdem, mit dem Hinweis "gebunden"
			if keep and not opt.bop and NS.IsBoP(id) then
				if filter then bop = true else keep = false end
			end
		end
		if keep then
			rows[#rows + 1] = { id = id, name = name, icon = icon, link = link, quality = quality, known = known, fx = fx, bop = bop }
		end
	end
	local guildFirst = opt and opt.sort == "guild"
	table.sort(rows, function(a, b)
		-- zuerst was die Gilde kann, dann der Rest, jeweils nach Name
		if guildFirst and a.known ~= b.known then return a.known end
		return a.name < b.name
	end)
	-- erste Zeile sagt, dass gefiltert ist
	if filter then table.insert(rows, 1, { notice = L.FILTERED:format(filter, #rows, #ids) }) end
	return rows
end

-- Rezepte unter Ueberschriften ordnen wie im Berufsfenster, Gruppen lassen sich zuklappen
local function groupRows(rows, line, tab, forceOpen)
	local groups, order = {}, {}
	local notice
	for _, d in ipairs(rows) do
		if d.notice then
			notice = d
		else
			local cat, name, ord = NS.RecipeCat(line, d.id)
			local key
			-- Favoriten (Stern) stehen in einer eigenen Gruppe ganz oben
			if NS.IsFav(d.id) then
				key, name, ord = "aa", L.G_FAV, -1
			elseif cat then
				key = "c" .. cat
			elseif d.known == false then
				key, name, ord = "zz", L.G_NOBODY, 100000
			else
				key, name, ord = "zy", L.G_OTHER, 99999
			end
			local g = groups[key]
			if not g then
				g = { key = key, name = name, order = ord or 0, rows = {}, known = 0 }
				groups[key] = g
				order[#order + 1] = g
			end
			g.rows[#g.rows + 1] = d
			if d.known ~= false then g.known = g.known + 1 end
		end
	end
	table.sort(order, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return a.name < b.name
	end)
	state.collapsed[tab][line] = state.collapsed[tab][line] or {}
	local col = state.collapsed[tab][line]
	local out = {}
	if notice then out[1] = notice end
	for _, g in ipairs(order) do
		-- die grosse Gruppe mit allem, was keiner kann, ist am Anfang zugeklappt
		local closed = col[g.key]
		if closed == nil then closed = g.key == "zz" end
		if forceOpen then closed = false end
		out[#out + 1] = { header = g.name, key = g.key, closed = closed, count = #g.rows, known = g.known, tab = tab, line = line }
		if not closed then
			for _, d in ipairs(g.rows) do
				d.inGroup = true
				out[#out + 1] = d
			end
		end
	end
	return out
end

local function clearFilter()
	if state.filter[state.tab] and state.line then state.filter[state.tab][state.line] = nil end
	refresh()
end

local function fillRecipes(list, rows, whoIdx, emptyText)
	list:Set(#rows, function(r, i)
		local d = rows[i]
		if d.notice then
			r.hasIcon = false
			r.text:SetText(d.notice)
			r.text:SetTextColor(YELLOW[1], YELLOW[2], YELLOW[3])
			r:SetScript("OnClick", clearFilter)
			return
		end
		if d.header then
			r.hasIcon = false
			r.text:SetText((d.closed and "|cffffd100+|r  " or "|cffffd100-|r  ") .. d.header)
			r.text:SetTextColor(1, 0.82, 0)
			r.right:SetText(d.known == d.count and tostring(d.count) or (d.known .. " / " .. d.count))
			r.right:SetTextColor(0.8, 0.7, 0.3)
			r.sel:SetColorTexture(1, 0.82, 0, 0.10)
			r.sel:Show()
			r:SetScript("OnClick", function()
				state.collapsed[d.tab][d.line][d.key] = not d.closed
				refresh()
			end)
			return
		end
		if d.inGroup then r.indent = 10 end
		if d.filterRow then
			r.hasIcon = false
			r.text:SetText(d.filterRow)
			if d.active then r.text:SetTextColor(YELLOW[1], YELLOW[2], YELLOW[3]) else r.text:SetTextColor(0.55, 0.75, 1) end
			r.right:SetText("|cff59a6ffv|r")
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(L.F_TIP, 1, 1, 1)
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", function() NS.ToggleFilterMenu() end)
			return
		end
		r.icon:SetTexture(d.icon)
		r.text:SetText(d.name .. (d.fx and ("  |cff9d9d9d(" .. d.fx .. ")|r") or "") .. (d.bop and ("  |cff9d9d9d" .. L.BOP_TAG .. "|r") or ""))
		-- Stern rechts: gefuellt ist Favorit, Umriss nicht. Klick schaltet um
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
		local fav = NS.IsFav(d.id)
		sb.tex:SetTexture(STAR_TEX[fav and 1 or 2])
		sb.col = fav and { 1, 0.82, 0 } or { 0.5, 0.5, 0.5 }
		sb.tex:SetVertexColor(unpack(sb.col))
		sb:SetScript("OnClick", function() NS.ToggleFav(d.id) end)
		sb:SetScript("OnEnter", function(self)
			self.tex:SetVertexColor(1, 0.92, 0.5)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(fav and L.FAV_TIP_OFF or L.FAV_TIP_ON, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		sb:Show()
		r.rightPad = 20
		local q = QUALITY[d.quality or 1] or QUALITY[1]
		r.text:SetTextColor(q[1], q[2], q[3])
		if whoIdx then
			local n = whoIdx[d.id] and #whoIdx[d.id] or 0
			if n > 0 then
				r.right:SetText(n)
				r.right:SetTextColor(0.7, 0.7, 0.7)
			else
				-- kann in der Gilde keiner: blass und grau
				r.text:SetTextColor(0.42, 0.42, 0.42)
				r.icon:SetDesaturated(true)
				r.icon:SetAlpha(0.5)
				r.right:SetText("-")
				r.right:SetTextColor(0.42, 0.42, 0.42)
			end
		end
		if state.recipe == d.id then r.sel:Show() end
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if d.link then
				pcall(GameTooltip.SetHyperlink, GameTooltip, d.link)
			else
				pcall(GameTooltip.SetSpellByID, GameTooltip, d.id)
			end
			GameTooltip:Show()
		end)
		r.kzLinked = true
		r:SetScript("OnClick", function()
			if IsShiftKeyDown() and d.link and ChatEdit_InsertLink then
				ChatEdit_InsertLink(d.link)
				return
			end
			if state.recipe ~= d.id then
				state.count = 1
				wipe(history)
				state.recipe = d.id
			else
				-- nochmal anklicken macht das Detail wieder zu
				state.recipe = nil
			end
			refresh()
		end)
	end, emptyText)
end

local function drawPlayerProfessions()
	local pl = state.player
	local chars = NS.Chars()
	local byLine = {}
	for _, n in ipairs(pl.names) do
		local c = chars[n]
		for line, p in pairs(c and c.profs or {}) do
			local e = byLine[line]
			if not e then
				e = { line = line, name = NS.ProfName(line), chars = {} }
				byLine[line] = e
			end
			e.chars[#e.chars + 1] = { name = n, rank = p.rank or 0 }
		end
	end
	local mainL, twinkL = {}, {}
	for _, e in pairs(byLine) do
		table.sort(e.chars, function(a, b)
			if (a.name == pl.main) ~= (b.name == pl.main) then return a.name == pl.main end
			if a.rank ~= b.rank then return a.rank > b.rank end
			return a.name < b.name
		end)
		if e.chars[1].name == pl.main then mainL[#mainL + 1] = e else twinkL[#twinkL + 1] = e end
	end
	sortLines(mainL)
	sortLines(twinkL)
	local rows = {}
	if #mainL > 0 then
		rows[#rows + 1] = { header = pl.main }
		for _, e in ipairs(mainL) do rows[#rows + 1] = e end
	end
	if #twinkL > 0 then
		rows[#rows + 1] = { header = L.PL_TWINKS }
		for _, e in ipairs(twinkL) do rows[#rows + 1] = e end
	end
	-- gewaehlter Beruf gehoert nicht zum Spieler: den ersten nehmen
	if not (state.line and byLine[state.line]) then
		local first = mainL[1] or twinkL[1]
		state.line = first and first.line or nil
		state.char, state.recipe = ALL_CHARS, nil
	end
	local small = profSmall()
	listProf:Set(#rows, function(r, i)
		local e = rows[i]
		if e.header then
			r.hasIcon = false
			r.h = small and 8 or 18
			r.text:SetText(small and "" or e.header)
			r.text:SetTextColor(0.55, 0.55, 0.55)
			return
		end
		local best = e.chars[1]
		r.icon:SetTexture(NS.ProfIcon(e.line))
		r.text:SetText(small and "" or e.name)
		r.text:SetTextColor(1, 0.82, 0)
		r.right:SetText(small and "" or (best.rank .. (#e.chars > 1 and ("  |cff808080+" .. (#e.chars - 1) .. "|r") or "")))
		r.right:SetTextColor(0.7, 0.7, 0.7)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(e.name, 1, 0.82, 0)
			for _, ch in ipairs(e.chars) do
				GameTooltip:AddDoubleLine(ch.name, tostring(ch.rank), 1, 1, 1, 0.7, 0.7, 0.7)
			end
			GameTooltip:Show()
		end)
		if state.line == e.line then r.sel:Show() end
		r:SetScript("OnClick", function()
			if state.line ~= e.line then
				state.char = ALL_CHARS
				state.recipe = nil
			end
			state.line = e.line
			refresh()
		end)
	end, L.NO_PROF)
end

local function drawProfessions()
	if playerOn() then
		drawPlayerProfessions()
		return
	end
	local profs = NS.Professions()
	if not state.line and profs[1] then
		-- mit einem eigenen Beruf starten, wenn es einen gibt
		local mine = NS.db.chars[NS.Me()]
		for _, p in ipairs(profs) do
			if mine and mine.profs and mine.profs[p.line] then state.line = p.line break end
		end
		state.line = state.line or profs[1].line
	end
	-- Spezialisierung passt nicht mehr zum Beruf (anderer Beruf gewaehlt): weg damit
	if state.spec and NS.SPEC_LINE[state.spec] ~= state.line then state.spec = nil end
	-- wie viele Chars mit Addon eine Spezialisierung haben
	local specCount = {}
	for _, c in pairs(NS.Chars()) do
		for _, s in ipairs(c.spec or {}) do
			specCount[s] = (specCount[s] or 0) + 1
		end
	end
	-- kleine Ueberschrift vor jeder Gruppe
	local rows, last = {}, nil
	for _, p in ipairs(profs) do
		if p.group ~= last then
			rows[#rows + 1] = { header = p.group == 1 and L.PG_MAIN or (p.group == 2 and L.PG_FARM or L.PG_SIDE) }
			last = p.group
		end
		rows[#rows + 1] = p
		-- gewaehlter Beruf: Spezialisierungen eingerueckt darunter, beim Waffenschmied nochmals die Meister
		local specs = state.line == p.line and NS.SPECS[p.line]
		for _, s in ipairs(specs or {}) do
			rows[#rows + 1] = { spec = s.id, line = p.line, level = 1, count = specCount[s.id] or 0 }
			local open = state.spec and (state.spec == s.id or NS.SPEC_PARENT[state.spec] == s.id)
			for _, sub in ipairs(open and s.sub or {}) do
				rows[#rows + 1] = { spec = sub, line = p.line, level = 2, count = specCount[sub] or 0 }
			end
		end
	end
	local small = profSmall()
	listProf:Set(#rows, function(r, i)
		local p = rows[i]
		if p.header then
			r.hasIcon = false
			r.h = small and 8 or 18
			r.text:SetText(small and "" or p.header)
			r.text:SetTextColor(0.55, 0.55, 0.55)
			return
		end
		if p.spec then
			-- eingerueckt, zugeklappt nur wenig, damit die schmale Spalte reicht
			r.indent = small and 4 * p.level or (p.level == 1 and 12 or 22)
			r.icon:SetTexture(NS.SpecIcon(p.spec))
			local name = NS.SpecName(p.spec)
			r.text:SetText(small and "" or name)
			r.text:SetTextColor(0.9, 0.9, 0.9)
			r.right:SetText(small and "" or p.count)
			r.right:SetTextColor(0.7, 0.7, 0.7)
			if state.spec == p.spec then r.sel:Show() end
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddDoubleLine(name, p.count, 1, 0.82, 0, 0.7, 0.7, 0.7)
				GameTooltip:AddLine(L.SPEC_TIP, 0.8, 0.8, 0.8, true)
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", function()
				state.line = p.line
				state.spec = state.spec ~= p.spec and p.spec or nil
				state.char, state.recipe = nil, nil
				refresh()
			end)
			return
		end
		r.icon:SetTexture(NS.ProfIcon(p.line))
		r.text:SetText(small and "" or p.name)
		r.text:SetTextColor(1, 0.82, 0)
		r.right:SetText(small and "" or p.count)
		r.right:SetTextColor(0.7, 0.7, 0.7)
		if small then
			-- zugeklappt nur das Icon, der Name steht im Tooltip
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddDoubleLine(p.name, p.count, 1, 0.82, 0, 0.7, 0.7, 0.7)
				GameTooltip:Show()
			end)
		end
		if state.line == p.line and not state.spec then r.sel:Show() end
		r:SetScript("OnClick", function()
			if state.line ~= p.line or state.spec then
				state.char = nil
				state.recipe = nil
			end
			state.line, state.spec = p.line, nil
			refresh()
		end)
	end, L.NO_PROF)
end

local function drawProfTab()
	local line = state.line
	local minSkill = state.minSkill[line]
	local chars = NS.CharsFor(line, minSkill)
	local spec = state.spec and NS.SPEC_LINE[state.spec] == line and state.spec or nil
	if spec then
		local only = {}
		for _, c in ipairs(chars) do
			if NS.HasSpec(c, spec) then only[#only + 1] = c end
		end
		chars = only
		if state.char and state.char ~= ALL_CHARS and state.char ~= MULTI then
			local keep = false
			for _, c in ipairs(chars) do if c.name == state.char then keep = true end end
			if not keep then state.char = nil end
		end
	end
	local pl = playerOn() and state.player or nil
	if pl then
		-- nur die Chars dieses Spielers, Main zuerst
		local only = {}
		for _, c in ipairs(chars) do
			if pl.set[c.name] then only[#only + 1] = c end
		end
		table.sort(only, function(a, b)
			if (a.name == pl.main) ~= (b.name == pl.main) then return a.name == pl.main end
			if a.rank ~= b.rank then return a.rank > b.rank end
			return a.name < b.name
		end)
		chars = only
		if #chars == 1 then
			state.char = chars[1].name
		elseif state.char ~= ALL_CHARS and state.char ~= MULTI and not pl.set[state.char or ""] then
			state.char = ALL_CHARS
		end
	end
	-- ohne Auswahl: alle markiert
	if not state.char then state.char = ALL_CHARS end
	if state.char ~= MULTI then state.marks = nil end
	local function marked(name)
		if state.char == ALL_CHARS then return true end
		if state.char == MULTI then return state.marks and state.marks[name] or false end
		return state.char == name
	end
	local rows = {}
	if pl then rows[#rows + 1] = { notice = L.PL_ONLY:format(pl.main), player = true } end
	if minSkill then rows[#rows + 1] = { notice = L.FILTERED_SKILL:format(minSkill) } end
	if spec then rows[#rows + 1] = { notice = L.SPEC_ONLY:format(NS.SpecName(spec)), spec = true } end
	if #chars > 1 then rows[#rows + 1] = { all = true, name = pl and L.PL_ALL or L.ALL_MARK, rank = chars[1].rank, addon = true } end
	for _, c in ipairs(chars) do rows[#rows + 1] = c end
	local selected
	listMid:Set(#rows, function(r, i)
		local c = rows[i]
		r.hasIcon = false
		if c.notice then
			r.text:SetText(c.notice)
			r.text:SetTextColor(YELLOW[1], YELLOW[2], YELLOW[3])
			if c.spec then
				-- rotes X rechts wie beim Spieler Filter, ganzer Balken klickbar
				r.right:SetText("|TInterface\\RaidFrame\\ReadyCheck-NotReady:14:14|t")
			end
			if c.player then
				r.sel:SetColorTexture(1, 0.82, 0, 0.12)
				r.sel:Show()
				-- rotes X rechts, der ganze Balken ist klickbar
				r.right:SetText("|TInterface\\RaidFrame\\ReadyCheck-NotReady:14:14|t")
				r:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:AddLine(L.PL_CLEAR_TIP, 1, 1, 1, true)
					GameTooltip:Show()
				end)
			end
			r:SetScript("OnClick", function()
				if c.player then
					-- zurueck zum normalen Reiter Berufe
					state.player, state.char, state.recipe = nil, nil, nil
				elseif c.spec then
					state.spec = nil
				else
					state.minSkill[line] = nil
				end
				refresh()
			end)
			return
		end
		if c.all then
			-- alle Chars des Spielers zusammen
			r.text:SetText(c.name)
			r.text:SetTextColor(1, 0.82, 0)
			r.right:SetText(pl and tostring(c.rank) or "")
			r.right:SetTextColor(1, 1, 1)
			if state.char == ALL_CHARS then r.sel:Show() end
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(pl and L.PL_ALL_TIP or L.ALL_MARK_TIP, 1, 1, 1, true)
				GameTooltip:Show()
			end)
			-- alle an, oder wenn schon alle an: alle aus
			r:SetScript("OnClick", function()
				if state.char == ALL_CHARS then
					state.char, state.marks = MULTI, {}
				else
					state.char, state.marks = ALL_CHARS, nil
				end
				state.recipe = nil
				refresh()
			end)
			return
		end
		local kind, on = NS.Presence(c.name)
		local dot = kind == "on" and "|cff40ff40•|r " or (kind == "twink" and "|cff59a6ff•|r " or "|cff666666•|r ")
		r.text:SetText(dot .. c.name .. (c.ext and " |cff808080(" .. L.EXT_TAG .. ")|r" or ""))
		if c.addon then
			r.text:SetTextColor(classColor(c.class))
			-- Spezialisierung als Symbol links vom Skill
			r.right:SetText(NS.SpecIcons(c, line, 14) .. c.rank .. (c.max and ("/" .. c.max) or ""))
			r.right:SetTextColor(1, 1, 1)
		else
			r.text:SetTextColor(0.55, 0.55, 0.55)
			r.right:SetText(L.NO_ADDON)
			r.right:SetTextColor(0.55, 0.55, 0.55)
		end
		if marked(c.name) then r.sel:Show() end
		if state.char == c.name then selected = c end
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(c.name, classColor(c.class))
			if c.main then GameTooltip:AddLine(L.TWINK_OF:format(c.main), 0.7, 0.7, 0.7) end
			local st = NS.SpecText(c, line)
			if st then GameTooltip:AddLine(st, 1, 0.82, 0) end
			if kind == "twink" then GameTooltip:AddLine(L.ON_CHAR:format(on), BLUE[1], BLUE[2], BLUE[3]) end
			if not c.addon then GameTooltip:AddLine(L.NO_RECIPES_NOADDON, 0.7, 0.7, 0.7, true) end
			if c.ext then GameTooltip:AddLine(L.EXT_OXM:format(date("%d.%m.%Y", c.updated or 0)), 0.6, 0.6, 0.6, true) end
			if #chars > 1 then GameTooltip:AddLine(L.SHIFT_MARK, 0.5, 0.8, 1) end
			GameTooltip:Show()
		end)
		r:SetScript("OnClick", function()
			if IsShiftKeyDown() and #chars > 1 then
				-- Shift: diesen Spieler dazu nehmen oder raus, die anderen bleiben
				local set = {}
				if state.char == ALL_CHARS then
					for _, x in ipairs(chars) do set[x.name] = true end
				elseif state.char == MULTI then
					for n in pairs(state.marks or {}) do set[n] = true end
				elseif state.char then
					set[state.char] = true
				end
				set[c.name] = not set[c.name] or nil
				local all = true
				for _, x in ipairs(chars) do if not set[x.name] then all = false break end end
				if all then state.char, state.marks = ALL_CHARS, nil
				else state.char, state.marks = MULTI, set end
			else
				state.char, state.marks = c.name, nil
			end
			refresh()
		end)
	end, "")
	local filter = state.filter.prof[line]
	local recRows, emptyText = {}, L.PICK_CHAR
	if state.char == ALL_CHARS or state.char == MULTI then
		-- Rezepte aller markierten Chars zusammen, doppelte nur einmal
		local ids, seen, n = {}, {}, 0
		for _, c in ipairs(chars) do
			if marked(c.name) then
				n = n + 1
				for _, id in ipairs(NS.RecipesOf(c.name, line)) do
					if not seen[id] then
						seen[id] = true
						ids[#ids + 1] = id
					end
				end
			end
		end
		if n > 0 then
			selected = { all = true }
			recRows = recipeRows(NS.OnlySpec(ids, spec), filter)
			emptyText = L.NO_RECIPES
		end
	elseif selected then
		recRows = recipeRows(NS.OnlySpec(NS.RecipesOf(selected.name, line), spec), filter)
		emptyText = (not selected.addon) and L.NO_RECIPES_NOADDON or L.NO_RECIPES
	end
	local recCount = #recRows - (filter and 1 or 0)
	if state.pickFirst then
		state.pickFirst = nil
		for _, d in ipairs(recRows) do
			if d.id then
				state.recipe, state.count = d.id, 1
				-- Spalten fuer das Detail neu verteilen
				C_Timer.After(0, refresh)
				break
			end
		end
	end
	if selected and sfilter(line).group ~= false and recCount > 0 then
		recRows = groupRows(recRows, line, "prof", filter ~= nil)
	end
	headMid:SetText(L.PLAYERS .. " (" .. #chars .. ")")
	headRight:SetText(L.RECIPES .. (selected and (" (" .. recCount .. ")") or ""))
	fillRecipes(listRight, recRows, nil, emptyText)
end

local function drawSearchTab()
	local line = state.line
	local idx = NS.WhoIndex(line)
	-- Spezialisierung gewaehlt: nur Rezepte, die diese Spezialisierung brauchen (Liste SpecDaten.lua)
	local spec = state.spec and NS.SPEC_LINE[state.spec] == line and state.spec or nil
	local ids, seen = {}, {}
	for id in pairs(idx) do
		ids[#ids + 1] = id
		seen[id] = true
	end
	-- dazu alle Rezepte des Berufs, auch die, die in der Gilde keiner kann
	for _, id in ipairs(NS.db.all[line] or {}) do
		if not seen[id] then ids[#ids + 1] = id end
	end
	ids = NS.OnlySpec(ids, spec)
	local filter = state.filter.search[line]
	local opt = sfilter(line)
	if NS.db.opts.showMissing == false then
		-- fehlende Rezepte sind in den Einstellungen ausgeblendet
		opt = { only = true, sort = opt.sort, class = opt.class, group = opt.group, bop = opt.bop, missing = opt.missing }
	end
	local rows = recipeRows(ids, filter, idx, opt)
	local shown = #rows - (filter and 1 or 0)
	local grouped = sfilter(line).group ~= false
	if grouped and shown > 0 then rows = groupRows(rows, line, "search", filter ~= nil) end
	-- oberste Zeile: Filter und Sortierung
	local parts = { opt.sort == "guild" and L.F_S_GUILD or L.F_S_NAME }
	if not grouped then parts[#parts + 1] = L.F_S_FLAT end
	if opt.only then parts[#parts + 1] = L.F_S_ONLY end
	if opt.bop then parts[#parts + 1] = L.F_S_BOP end
	if opt.missing then parts[#parts + 1] = L.F_S_MISSING end
	if opt.class then
		local cname
		for _, id in ipairs(ids) do
			local c, n = NS.RecipeClass(id)
			if c == opt.class then cname = n or L.F_OTHER break end
		end
		parts[#parts + 1] = cname or "?"
	end
	if spec then parts[#parts + 1] = NS.SpecName(spec) end
	local active = opt.only or opt.class ~= nil or opt.bop == true or opt.missing == true or spec ~= nil
	fbar.t:SetText(L.F_BAR)
	fbar.r:SetText(table.concat(parts, ", ") .. "  |cff59a6ffv|r")
	if active then
		fbar:SetBackdropColor(0.35, 0.28, 0.02, 0.95)
		fbar:SetBackdropBorderColor(1, 0.82, 0, 1)
		fbar.r:SetTextColor(1, 0.82, 0)
	else
		fbar:SetBackdropColor(0.10, 0.16, 0.26, 0.95)
		fbar:SetBackdropBorderColor(0.35, 0.65, 1, 1)
		fbar.r:SetTextColor(0.75, 0.85, 1)
	end
	headMid:SetText(L.RECIPES .. " (" .. shown .. ")")
	fillRecipes(listMid, rows, idx, L.OPEN_HINT)
	if state.recipe and NS.LineOf(state.recipe) == line then
		local name, _, link = NS.RecipeInfo(state.recipe)
		local n = fillWho(listRight, line, state.recipe, link, name, L.NOBODY)
		headRight:SetText(L.WHO_CAN .. " (" .. n .. ")")
	else
		listRight:Set(0, nil, L.PICK_RECIPE)
		headRight:SetText(L.WHO_CAN)
	end
end

------------------------------------------------------------
-- Filter Fenster der Suche
------------------------------------------------------------
local fmenu = CreateFrame("Frame", "KeineZeitGPFilterMenu", win, "BackdropTemplate")
fmenu:SetFrameStrata("DIALOG")
fmenu:SetSize(250, 200)
fmenu:EnableMouse(true)
skin(fmenu, "menu")
NS.Popup(fmenu)
fmenu:Hide()
local fTitle = fmenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
fTitle:SetPoint("TOPLEFT", 8, -7)
local fClose = NS.MakeClose(fmenu)
fClose:SetPoint("TOPRIGHT", 2, 2)
local fBox = panel(fmenu)
fBox:SetPoint("TOPLEFT", 6, -24)
fBox:SetPoint("BOTTOMRIGHT", -6, 6)
local listFilter = makeList(fBox, 20)

local function drawFilterMenu()
	local line = state.line
	if not fmenu:IsShown() or not line then return end
	fTitle:SetText(L.F_TITLE)
	local opt = sfilter(line)
	-- Typen, die es in diesem Beruf gibt
	local classes, order = {}, {}
	local idx = NS.WhoIndex(line)
	local function note(id)
		local c, n = NS.RecipeClass(id)
		if c and not classes[c] then
			classes[c] = n or L.F_OTHER
			order[#order + 1] = c
		end
	end
	for id in pairs(idx) do note(id) end
	for _, id in ipairs(NS.db.all[line] or {}) do note(id) end
	table.sort(order, function(a, b) return classes[a] < classes[b] end)
	local function setAll(closed)
		for _, tab in ipairs({ "prof", "search" }) do
			state.collapsed[tab][line] = {}
			if closed then
				-- alle bekannten Gruppen dieses Berufs zuklappen
				local col = state.collapsed[tab][line]
				for _, cat in pairs(NS.db.rcat[line] or {}) do col["c" .. cat] = true end
				col.zz, col.zy = true, true
			else
				state.collapsed[tab][line].zz = false
			end
		end
	end
	local rows = {
		{ text = L.F_GROUP, on = opt.group ~= false, click = function() opt.group = opt.group == false end },
		{ text = L.F_EXPAND, click = function() setAll(false) end },
		{ text = L.F_COLLAPSE, click = function() setAll(true) end },
		{ text = L.F_ONLY, on = opt.only, click = function() opt.only = not opt.only end },
		{ text = L.F_MISSING, on = opt.missing == true, click = function() opt.missing = not opt.missing end },
		{ text = L.F_BOP, on = opt.bop == true, click = function() opt.bop = not opt.bop end },
		{ text = L.F_SORT_GUILD, on = opt.sort == "guild", click = function() opt.sort = "guild" end },
		{ text = L.F_SORT_NAME, on = opt.sort == "name", click = function() opt.sort = "name" end },
		{ text = L.F_ALL, on = opt.class == nil, click = function() opt.class = nil end },
	}
	for _, c in ipairs(order) do
		rows[#rows + 1] = { text = L.F_TYPE:format(classes[c]), on = opt.class == c, click = function() opt.class = c end }
	end
	-- Spezialisierungen dieses Berufs (gleicher Filter wie links in der Liste)
	if NS.SPECS[line] then
		local cur = state.spec and NS.SPEC_LINE[state.spec] == line and state.spec or nil
		rows[#rows + 1] = { text = L.F_SPEC_ALL, on = cur == nil, click = function() state.spec = nil end }
		for _, s in ipairs(NS.SPECS[line]) do
			rows[#rows + 1] = { text = L.F_SPEC:format(NS.SpecName(s.id)), on = cur == s.id, click = function() state.spec = s.id end }
			for _, sub in ipairs(s.sub or {}) do
				rows[#rows + 1] = { text = "   " .. NS.SpecName(sub), on = cur == sub, click = function() state.spec = sub end }
			end
		end
	end
	local function resetFilter()
		state.spec = nil
		opt.only, opt.class, opt.group, opt.bop, opt.missing = false, nil, true, false, false
		opt.sort = NS.db.opts.defSort == "name" and "name" or "guild"
		state.filter.search[line] = nil
		state.collapsed.search[line], state.collapsed.prof[line] = nil, nil
	end
	-- ganz oben, damit man es sofort findet
	table.insert(rows, 1, { text = L.F_RESET, reset = true, click = resetFilter })
	-- Hoehe so, dass auch die letzte Zeile (zuruecksetzen) ohne Scrollen sichtbar ist
	fmenu:SetHeight(math.min(520, 46 + #rows * 20))
	listFilter:Set(#rows, function(r, i)
		local d = rows[i]
		r.hasIcon = false
		r.text:SetText((d.on and "|cff40ff40>|r " or "   ") .. d.text)
		if d.reset then r.text:SetTextColor(1, 0.5, 0.5) else r.text:SetTextColor(1, 1, 1) end
		if d.on then r.sel:Show() end
		r:SetScript("OnClick", function()
			d.click()
			refresh()
		end)
	end, "")
end

function NS.ToggleFilterMenu()
	if fmenu:IsShown() then
		fmenu:Hide()
		return
	end
	fmenu:ClearAllPoints()
	fmenu:SetPoint("TOPLEFT", fbar, "BOTTOMLEFT", 0, -2)
	fmenu:Show()
	drawFilterMenu()
end

local CD_STAND_X, CD_LEFT_X, CD_REMIND_X = 4, 122, 236
------------------------------------------------------------
-- Erinnern: Warntext mitten im Bild oder ein Fenster, das mit X geschlossen wird
------------------------------------------------------------
do -- F6: eigener Block, spart lokale Namen
local rwin = CreateFrame("Frame", "KeineZeitGPRemind", UIParent, "BackdropTemplate")
rwin:SetFrameStrata("DIALOG")
rwin:SetSize(360, 100)
rwin:SetClampedToScreen(true)
rwin:SetMovable(true)
rwin:EnableMouse(true)
rwin:RegisterForDrag("LeftButton")
rwin:SetScript("OnDragStart", rwin.StartMoving)
rwin:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	local p, _, rp, x, y = self:GetPoint()
	NS.db.opts.remindPos = { p, rp, math.floor(x + 0.5), math.floor(y + 0.5) }
end)
skin(rwin, "detail")
rwin:Hide()
local rTitle = rwin:CreateFontString(nil, "OVERLAY", "GameFontNormal")
rTitle:SetPoint("TOPLEFT", 12, -10)
local rClose = NS.MakeClose(rwin)
rClose:SetPoint("TOPRIGHT", 2, 2)
local rText = rwin:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
rText:SetPoint("TOPLEFT", 14, -34)
rText:SetPoint("RIGHT", -14, 0)
rText:SetJustifyH("LEFT")
rText:SetSpacing(4)

function NS.ShowReminder(list)
	local lines = {}
	for _, e in ipairs(list) do
		lines[#lines + 1] = e.study and L.STUDY_WARN:format(e.name) or L.CD_WARN:format(NS.ProfName(e.line), e.label, e.name)
	end
	if NS.db.opts.remindStyle == "window" then
		rTitle:SetText(L.CD_POPUP)
		rText:SetText(table.concat(lines, "\n"))
		rwin:SetHeight(46 + rText:GetStringHeight())
		rwin:ClearAllPoints()
		local p = NS.db.opts.remindPos
		if type(p) == "table" and p[1] then
			rwin:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
		else
			rwin:SetPoint("CENTER", 0, 120)
		end
		rwin:Show()
	else
		-- wie eine Schlachtzugswarnung, dazu eine Zeile im Chat
		for _, line in ipairs(lines) do
			if RaidNotice_AddMessage and RaidWarningFrame then
				RaidNotice_AddMessage(RaidWarningFrame, line, ChatTypeInfo and ChatTypeInfo["RAID_WARNING"] or { r = 1, g = 0.82, b = 0 })
			end
			print(NS.CHAT_PROF .. line)
		end
	end
	NS.PlayRemindSound()
end

-- Menue unter der Ueberschrift Erinnern
local rmenu = CreateFrame("Frame", "KeineZeitGPRemindMenu", win, "BackdropTemplate")
rmenu:SetFrameStrata("DIALOG")
rmenu:SetSize(260, 160)
rmenu:EnableMouse(true)
skin(rmenu, "menu")
NS.Popup(rmenu)
rmenu:Hide()
local rmTitle = rmenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
rmTitle:SetPoint("TOPLEFT", 8, -7)
local rmClose = NS.MakeClose(rmenu)
rmClose:SetPoint("TOPRIGHT", 2, 2)
local rmBox = panel(rmenu)
rmBox:SetPoint("TOPLEFT", 6, -24)
rmBox:SetPoint("BOTTOMRIGHT", -6, 6)
local listRemind = makeList(rmBox, 20)

local function myCdKeys()
	local keys = {}
	for _, g in ipairs(NS.Cooldowns()) do
		if NS.db.myChars[g.name] then keys[#keys + 1] = NS.RemindKey(g.name, g.line) end
	end
	for _, g in ipairs(NS.StudyList()) do keys[#keys + 1] = NS.RemindKey(g.name, g.line) end
	return keys
end
local rmSoundOpen = false
local function drawRemindMenu()
	if not rmenu:IsShown() then return end
	local o = NS.db.opts
	o.remind = o.remind or {}
	rmTitle:SetText(L.REMIND)
	local keys, all = myCdKeys(), true
	for _, k in ipairs(keys) do if not o.remind[k] then all = false break end end
	local rows = {
		{ text = all and L.REMIND_NONE or L.REMIND_ALL, click = function()
			for _, k in ipairs(keys) do o.remind[k] = (not all) or nil end
		end },
		{ text = L.REMIND_WHEN, head = true },
		{ text = L.REMIND_LOGIN, on = o.remindLogin ~= false, click = function() o.remindLogin = o.remindLogin == false end },
		{ text = L.REMIND_LIVE, on = o.remindLive ~= false, click = function() o.remindLive = o.remindLive == false end },
		{ text = L.REMIND_SHOW, head = true },
		{ text = L.REMIND_WARN, on = o.remindStyle ~= "window", click = function() o.remindStyle = "warn" end },
		{ text = L.REMIND_WINDOW, on = o.remindStyle == "window", click = function() o.remindStyle = "window" end },
		{ text = L.REMIND_TEST, test = true, click = function()
			NS.ShowReminder({ { line = 171, label = L.REMIND_SAMPLE, name = NS.Me() } })
		end },
	}
	-- Ton: ausfahrbar, Klick waehlt und spielt ihn gleich ab
	local cur, curName = NS.RemindSoundId(), nil
	for _, s in ipairs(NS.REMIND_SOUNDS) do if s[1] == cur then curName = L[s[2]] end end
	rows[#rows + 1] = { text = L.REMIND_SOUND:format(curName or "?") .. (rmSoundOpen and "  |cff59a6ff[-]|r" or "  |cff59a6ff[+]|r"),
		fold = true, click = function() rmSoundOpen = not rmSoundOpen end }
	if rmSoundOpen then
		for _, s in ipairs(NS.REMIND_SOUNDS) do
			rows[#rows + 1] = { text = "   " .. L[s[2]], on = s[1] == cur, click = function()
				o.remindSound = s[1]
				NS.PlayRemindSound(s[1])
			end }
		end
	end
	rmenu:SetHeight(46 + #rows * 20)
	listRemind:Set(#rows, function(r, i)
		local d = rows[i]
		r.hasIcon = false
		-- graue Trennzeile, nicht klickbar
		if d.head then
			r.text:SetText(d.text)
			r.text:SetTextColor(0.6, 0.6, 0.6)
			return
		end
		local mark = d.on == nil and "   " or (d.on and "|cff40ff40>|r " or "   ")
		r.text:SetText(mark .. d.text)
		if d.test then r.text:SetTextColor(0.5, 0.8, 1) elseif d.fold then r.text:SetTextColor(1, 0.82, 0) else r.text:SetTextColor(1, 1, 1) end
		if d.on then r.sel:Show() end
		r:SetScript("OnClick", function()
			d.click()
			refresh()
			drawRemindMenu()
		end)
	end, "")
end
function NS.ToggleRemindMenu(anchor)
	if rmenu:IsShown() then
		rmenu:Hide()
		return
	end
	-- fest am Hauptfenster, nicht an der Zeile: die Zeilen der Liste werden beim Neuzeichnen
	-- wiederverwendet und verschoben, dann sprang das Menue mit
	rmenu:ClearAllPoints()
	local ar, ab = anchor:GetRight(), anchor:GetBottom()
	local wl, wt = win:GetLeft(), win:GetTop()
	if ar and ab and wl and wt then
		local s = anchor:GetEffectiveScale() / win:GetEffectiveScale()
		rmenu:SetPoint("TOPRIGHT", win, "TOPLEFT", ar * s - wl - CD_REMIND_X + 120, ab * s - wt - 2)
	else
		rmenu:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", -CD_REMIND_X + 120, -2)
	end
	rmenu:SetClampedToScreen(true)
	rmenu:Show()
	drawRemindMenu()
end
end -- Erinnern

-- Abklingzeiten in festen Spalten von rechts: Stand, Restzeit, Haken Erinnern
local function colText(r, key, x)
	if not r[key] then
		local t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		t:SetPoint("RIGHT", r, "RIGHT", -x, 0)
		t:SetJustifyH("RIGHT")
		r[key] = t
		r.xb = r.xb or {}
		r.xb[key] = t
	end
	r[key]:Show()
	return r[key]
end
local function drawCooldowns()
	local cds, now = NS.Cooldowns(), NS.Now()
	-- ganz oben die eigenen Chars, bereit zuerst, dann was bald frei wird
	local rows, last, mine, others = {}, nil, {}, {}
	state.cdOpen = state.cdOpen or {}
	-- mehrere Rezepte mit einer Abklingzeit (Transmutieren) lassen sich aufklappen
	local function addGroup(g)
		rows[#rows + 1] = g
		g.key = g.name .. ":" .. g.line
		if #g.recipes > 1 and state.cdOpen[g.key] then
			for _, id in ipairs(g.recipes) do rows[#rows + 1] = { sub = true, id = id, g = g } end
		end
	end
	for _, g in ipairs(cds) do
		if NS.db.myChars[g.name] then mine[#mine + 1] = g else others[#others + 1] = g end
	end
	-- Engagiertes Studium: nur eigene Chars, ganz oben
	local study = NS.StudyList()
	if #mine > 0 or #study > 0 then
		table.sort(mine, function(a, b)
			if a.ready ~= b.ready then return a.ready end
			if a.finish ~= b.finish then return a.finish < b.finish end
			return a.name < b.name
		end)
		rows[#rows + 1] = { header = L.CD_MINE, icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", remindHead = true }
		for _, g in ipairs(study) do rows[#rows + 1] = g end
		for _, g in ipairs(mine) do addGroup(g) end
	end
	-- danach die Gilde mit einer Ueberschrift pro Beruf: Anzahl, wie viele bereit, auf und zu klappbar (gemerkt)
	-- in der Einfuehrung (Demo Gilde) nur voruebergehend, damit nichts zurueckbleibt
	local profOpen
	if NS.demoWorld then
		state.cdProfDemo = state.cdProfDemo or {}
		profOpen = state.cdProfDemo
	else
		NS.db.opts.cdProfOpen = NS.db.opts.cdProfOpen or {}
		profOpen = NS.db.opts.cdProfOpen
	end
	state.cdProfT = profOpen
	local cnt, rdy = {}, {}
	for _, g in ipairs(others) do
		cnt[g.line] = (cnt[g.line] or 0) + 1
		if g.ready then rdy[g.line] = (rdy[g.line] or 0) + 1 end
	end
	for _, g in ipairs(others) do
		if g.line ~= last then
			rows[#rows + 1] = { header = NS.ProfName(g.line), line = g.line, prof = true, n = cnt[g.line], r = rdy[g.line] or 0 }
			last = g.line
		end
		if profOpen[g.line] then addGroup(g) end
	end
	listWide:Set(#rows, function(r, i)
		local d = rows[i]
		if d.header then
			r.icon:SetTexture(d.icon or NS.ProfIcon(d.line))
			r.text:SetText(d.header)
			r.text:SetTextColor(1, 0.82, 0)
			if d.prof then
				local open = state.cdProfT[d.line]
				r.text:SetText((open and "|cff59a6ff[-]|r " or "|cff59a6ff[+]|r ") .. d.header .. "  |cffffffff" .. d.n .. "|r" ..
					(d.r > 0 and ("   |cff4dff4d" .. L.CD_READY_N:format(d.r) .. "|r") or ""))
				r:SetScript("OnClick", function()
					state.cdProfT[d.line] = not open or nil
					refresh()
				end)
				r:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
					GameTooltip:AddLine(open and L.CLICK_CLOSE or L.CD_PROF_OPEN, 0.5, 0.8, 1)
					GameTooltip:Show()
				end)
			end
			if d.remindHead then
				-- mittig ueber den Haken
				local h = colText(r, "cdHead", 0)
				h:ClearAllPoints()
				h:SetPoint("CENTER", r, "RIGHT", -CD_REMIND_X - 10, 0)
				-- klickbar: Menue fuer alle an oder aus, waehrend dem Spielen, Art der Erinnerung
				h:SetText("|cff66bbff" .. L.REMIND .. " +|r")
				r:SetScript("OnClick", function(self) NS.ToggleRemindMenu(self) end)
				r:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
					GameTooltip:AddLine(L.REMIND_MENU_TIP, 0.5, 0.8, 1)
					GameTooltip:Show()
				end)
			end
			return
		end
		-- einzelnes Rezept einer aufgeklappten Gruppe
		if d.sub then
			local g = d.g
			local name, icon, link = NS.RecipeInfo(d.id)
			local gk, on = NS.Presence(g.name)
			local target = on or g.name
			r.indent, r.h = 40, 20
			r.icon:SetTexture(icon)
			r.text:SetText(name)
			r.text:SetTextColor(0.85, 0.85, 0.85)
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
				if link then GameTooltip:SetHyperlink(link) else GameTooltip:AddLine(name, 1, 1, 1) end
				GameTooltip:AddLine(L.CLICK_WHISPER:format(target), 0.5, 0.8, 1)
				GameTooltip:AddLine(L.CLICK_DETAIL, 0.5, 0.8, 1)
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", function(_, button)
				if button == "RightButton" then
					state.tab, state.line, state.recipe, state.count = "search", g.line, d.id, 1
					wipe(history)
					refresh()
				elseif not gk then
					print("|cffffd100Keine Zeit:|r " .. L.CD_OFF_NOTE:format(g.name))
				else
					NS.Whisper(target, link, name, 1)
				end
			end)
			return
		end
		local isGroup = #d.recipes > 1
		local open = isGroup and state.cdOpen[d.key]
		local study = d.study
		-- eigene Chars: rechts ein Haken, ob einmal pro Login erinnert wird
		if NS.db.myChars[d.name] then
			if not r.remind then
				local c = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
				c:SetSize(20, 20)
				c:SetPoint("RIGHT", -CD_REMIND_X, 0)
				c:SetScript("OnLeave", function() GameTooltip:Hide() end)
				r.remind = c
				r.xb = r.xb or {}
				r.xb.remind = c
			end
			local key = NS.RemindKey(d.name, d.line)
			r.remind:SetChecked(NS.db.opts.remind and NS.db.opts.remind[key] or false)
			r.remind:SetScript("OnClick", function(self)
				NS.db.opts.remind = NS.db.opts.remind or {}
				NS.db.opts.remind[key] = self:GetChecked() and true or nil
			end)
			r.remind:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:AddLine(L.REMIND_TIP, 1, 1, 1, true)
				GameTooltip:Show()
			end)
			r.remind:Show()
		end
		local _, icon, link
		if study then
			icon = NS.Call("GetSpellTexture", NS.STUDY_SPELL)
			if not icon then
				local i = NS.Call("C_Spell.GetSpellInfo", NS.STUDY_SPELL)
				icon = type(i) == "table" and i.iconID or nil
			end
			icon = icon or 134915
		else
			_, icon, link = NS.RecipeInfo(d.recipes[1])
		end
		r.indent = 18
		r.icon:SetTexture(icon)
		local kind, on = NS.Presence(d.name)
		local dot = kind == "on" and "|cff40ff40•|r " or (kind == "twink" and "|cff59a6ff•|r " or "|cff666666•|r ")
		local where = kind == "twink" and ("  |cff59a6ff(" .. L.ONLINE_TWINK .. ")|r") or (kind ~= "on" and not study and ("  |cff808080(" .. L.OFFLINE .. ")|r") or "")
		local mark = isGroup and (open and "|cff59a6ff[-]|r " or "|cff59a6ff[+]|r ") or ""
		r.text:SetText(mark .. d.label .. "   " .. dot .. classHex(NS.ClassOf(d.name)) .. d.name .. "|r" .. where)
		r.text:SetTextColor(1, 1, 1)
		local st = d.ready and ("|cff4dff4d" .. L.READY .. "|r") or ("|cffff9933" .. L.CD_LEFT:format(duration(d.finish - now)) .. "|r")
		r.right:SetText("")
		colText(r, "cdLeft", CD_LEFT_X):SetText(st)
		colText(r, "cdStand", CD_STAND_X):SetText(study and "" or ("|cff808080" .. L.STAND:format(date("%d.%m. %H:%M", d.updated or now)) .. "|r"))
		local target = on or d.name
		if study then
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
				if not pcall(GameTooltip.SetSpellByID, GameTooltip, NS.STUDY_SPELL) or GameTooltip:NumLines() == 0 then
					GameTooltip:AddLine(d.label, 1, 0.82, 0)
				end
				GameTooltip:AddLine(L.STUDY_TIP, 0.5, 0.8, 1, true)
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", nil)
			return
		end
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
			GameTooltip:AddLine(d.label, 1, 0.82, 0)
			-- alle Rezepte, die sich diese Abklingzeit teilen
			for _, id in ipairs(d.recipes) do
				local n = NS.RecipeInfo(id)
				GameTooltip:AddLine(n, 1, 1, 1)
			end
			if kind == "twink" then GameTooltip:AddLine(L.ON_CHAR:format(on), BLUE[1], BLUE[2], BLUE[3]) end
			if isGroup then
				GameTooltip:AddLine(open and L.CLICK_CLOSE or L.CLICK_OPEN, 0.5, 0.8, 1)
			else
				GameTooltip:AddLine(L.CLICK_WHISPER:format(target), 0.5, 0.8, 1)
			end
			GameTooltip:AddLine(L.CLICK_DETAIL, 0.5, 0.8, 1)
			GameTooltip:Show()
		end)
		r:SetScript("OnClick", function(_, button)
			if button == "LeftButton" and isGroup then
				-- Gruppe auf und zu, flüstern geht dann pro Rezept
				state.cdOpen[d.key] = not open or nil
				refresh()
			elseif button == "RightButton" then
				-- Rechtsklick springt in die Suche zu diesem Rezept
				state.tab, state.line, state.recipe, state.count = "search", d.line, d.recipes[1], 1
				wipe(history)
				refresh()
			elseif not kind then
				-- offline und kein Twink online: Fluestern ginge ins Leere
				print("|cffffd100Keine Zeit:|r " .. L.CD_OFF_NOTE:format(d.name))
			else
				-- bei mehreren Rezepten nur den Namen der Gruppe nennen
				local name = #d.recipes == 1 and d.label or d.label:gsub(" %(%d+%)$", "")
				NS.Whisper(target, #d.recipes == 1 and link or nil, name, 1)
			end
		end)
	end, L.CD_NONE)
end


-- Mitglieder: alle Gildies nach Main sortiert, Twinks eingerueckt darunter, mit den Symbolen ihrer Berufe
local function profList(name)
	-- eigene Chars auch dann, wenn sie fuer die Gilde gerade unsichtbar sind
	local c = NS.Chars()[name] or (NS.db.myChars[name] and NS.db.chars[name])
	local out = {}
	if c then
		for line, p in pairs(c.profs or {}) do
			local sp = NS.SpecFor(c, line)
			out[#out + 1] = { line = line, rank = p.rank or 0, max = p.max, count = #(p.recipes or {}), spec = sp,
				spec2 = sp and NS.SPEC_PARENT[sp] or nil, specText = NS.SpecText(c, line) }
		end
	else
		local b = NS.db.opts.showNoAddon ~= false and (NS.Blizz() or {})[name]
		for line in pairs(b and b.profs or {}) do out[#out + 1] = { line = line } end
	end
	-- Platz 1 und 2: Hauptberufe, dann Farmberufe. Danach feste Plaetze fuer Angeln, Erste Hilfe, Kochkunst
	table.sort(out, function(x, y)
		local gx, gy = NS.ProfGroup(x.line), NS.ProfGroup(y.line)
		if gx ~= gy then return gx < gy end
		return NS.ProfName(x.line) < NS.ProfName(y.line)
	end)
	local SIDE_SLOT = { [356] = 3, [129] = 4, [185] = 5 }
	local nextMain, nextExtra = 1, 6
	for _, p in ipairs(out) do
		if NS.ProfGroup(p.line) < 3 then
			p.slot = nextMain
			nextMain = nextMain + 1
			-- mehr als zwei gibt es eigentlich nicht, sonst hinten anhaengen
			if p.slot > 2 then
				p.slot = nextExtra
				nextExtra = nextExtra + 1
			end
		elseif SIDE_SLOT[p.line] then
			p.slot = SIDE_SLOT[p.line]
		else
			p.slot = nextExtra
			nextExtra = nextExtra + 1
		end
	end
	return out
end

-- kleiner Knopf pro Beruf in der Mitgliederzeile: Klick springt genau zu diesem Beruf
local PROF_X, PROF_W = 240, 58
local function profButton(r, k)
	r.pb = r.pb or {}
	local b = r.pb[k]
	if not b then
		b = CreateFrame("Button", nil, r)
		b:SetSize(PROF_W - 4, 18)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetSize(16, 16)
		b.icon:SetPoint("LEFT", 0, 0)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		-- kleines zweites Symbol unten rechts am Berufssymbol: die Spezialisierung
		b.spec = b:CreateTexture(nil, "OVERLAY")
		b.spec:SetSize(10, 10)
		b.spec:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 4, -3)
		b.spec:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		-- beim Meister: Waffenschmied unten links, der Meister unten rechts
		b.spec2 = b:CreateTexture(nil, "OVERLAY")
		b.spec2:SetSize(10, 10)
		b.spec2:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMLEFT", -4, -3)
		b.spec2:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		b.t:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.18)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r.pb[k] = b
	end
	return b
end

-- Haken bei den eigenen Chars: Abstand vom rechten Rand, rechts davon bleibt Platz fuer online und offline
local MEM_GUILD_X, MEM_LINK_X = 100, 180

do -- F6: eigener Block, spart lokale Namen
-- Fenster: fuer welche Gilden ein eigener Char freigegeben ist
local gpop = CreateFrame("Frame", "KeineZeitGPGuildShare", win, "BackdropTemplate")
gpop:SetFrameStrata("DIALOG")
gpop:SetToplevel(true)
gpop:EnableMouse(true)
skin(gpop, "menu")
gpop:Hide()
NS.Popup(gpop)
local gpTitle = gpop:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
gpTitle:SetPoint("TOPLEFT", 8, -7)
local gpClose = NS.MakeClose(gpop)
gpClose:SetPoint("TOPRIGHT", 2, 2)
local gpHint = gpop:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
gpHint:SetPoint("BOTTOMLEFT", 8, 8)
gpHint:SetPoint("RIGHT", -8, 0)
gpHint:SetJustifyH("LEFT")
local gpRows = {}
local gpName, gpMode
-- Anfluestern pro Gilde: alte Einstellung (ein Haken) einmal uebernehmen
local function linksOf(my, c)
	if my.links == nil then
		my.links = {}
		if my.link and c and type(c.guild) == "string" then my.links[c.guild] = true end
		my.link = nil
	end
	return my.links
end
NS.LinksOf = linksOf
local function drawGuildPop()
	if not gpop:IsShown() or not gpName then return end
	local my, c = NS.db.myChars[gpName], NS.db.chars[gpName]
	if not my then gpop:Hide() return end
	my.guilds = my.guilds or {}
	local links = linksOf(my, c)
	local linkMode = gpMode == "link"
	gpTitle:SetText((linkMode and L.MEM_LINK_FOR or L.MEM_GUILDS_FOR):format(gpName))
	local list = NS.KnownGuilds()
	for i, g in ipairs(list) do
		local b = gpRows[i]
		if not b then
			b = NS.MakeButton(gpop, 236, 20, true)
			b:SetPoint("TOPLEFT", 8, -26 - (i - 1) * 22)
			gpRows[i] = b
		end
		local member = c and c.guild == g and not c.noGuild
		local on, note, can
		if linkMode then
			-- geht nur in der Gilde, in der der Char Mitglied ist. Dort freigegeben heisst immer auch erkennbar
			-- freigegeben heisst immer auch erreichbar. Mitglied: ueber die Gildenliste, sonst ueber den versteckten Kanal
			if my.guilds[g] then
				on, note, can = true, L.MEM_LINK_SHARED, false
			else
				on, note, can = links[g] == true, member and L.MEM_MEMBER or L.MEM_LINK_CHAN, true
			end
		else
			on, note, can = my.guilds[g] == true, member and L.MEM_MEMBER or nil, true
		end
		b:SetText((on and "|cff40ff40>|r " or "   ") .. NS.GuildLabel(g) .. (note and ("  |cff9d9d9d" .. note .. "|r") or ""))
		b:SetActive(on)
		b:SetEnabled(can)
		b:SetAlpha(can and 1 or 0.6)
		b:SetScript("OnClick", function()
			if linkMode then
				links[g] = (not on) or nil
			else
				-- nein heisst nein: die Loeschung ist neuer als alles, was andere noch haben
				my.guilds[g] = not on
			end
			NS.OwnChanged(true)
			if NS.UpdateChannels then NS.UpdateChannels() end
			drawGuildPop()
			refresh()
		end)
		b:Show()
	end
	for i = #list + 1, #gpRows do gpRows[i]:Hide() end
	gpHint:SetText(linkMode and L.MEM_LINK_HINT or L.MEM_GUILDS_HINT)
	gpop:SetSize(252, 26 + #list * 22 + 10 + gpHint:GetStringHeight() + 12)
end
function NS.ToggleGuildPop(anchor, name, mode)
	if gpop:IsShown() and gpName == name and gpMode == mode then gpop:Hide() return end
	gpName, gpMode = name, mode
	gpop:ClearAllPoints()
	gpop:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2)
	gpop:Show()
	drawGuildPop()
	NS.Pin(gpop, "TOPRIGHT")
end
end -- Freigabe pro Gilde
local function drawMembers()
	local chars = NS.Chars()
	-- Spieler mit Addon: Chars nach Besitzer zusammenfassen
	local groups, seen = {}, {}
	-- eigene Chars immer, auch Twinks ausserhalb der Gilde oder nicht geteilte
	local myNames = {}
	for name in pairs(NS.db.myChars) do
		myNames[#myNames + 1] = name
		seen[name] = true
	end
	if #myNames > 0 then groups["\1mine"] = { names = myNames, addon = true, mine = true } end
	for name, c in pairs(chars) do
		-- eigene stehen schon oben
		if not seen[name] then
			local key = c.owner or name
			groups[key] = groups[key] or { names = {}, addon = true }
			table.insert(groups[key].names, name)
			seen[name] = true
		end
	end
	local entries = {}
	for _, g in pairs(groups) do
		table.sort(g.names)
		local main = g.names[1]
		for _, n in ipairs(g.names) do
			if g.mine then
				if NS.db.main == n then main = n break end
			elseif chars[n].main == n then
				main = n
				break
			end
		end
		g.main = main
		entries[#entries + 1] = g
	end
	-- alle anderen aus der Gildenliste, auch ohne Addon und ohne bekannten Beruf
	for name in pairs(NS.roster) do
		if not seen[name] then
			entries[#entries + 1] = { main = name, names = { name }, addon = false }
			seen[name] = true
		end
	end
	if NS.db.opts.showNoAddon ~= false then
		for name in pairs(NS.Blizz() or {}) do
			if not seen[name] and (not next(NS.roster) or NS.roster[name]) then
				entries[#entries + 1] = { main = name, names = { name }, addon = false }
				seen[name] = true
			end
		end
	end
	-- eigene Chars ganz oben, danach alle anderen
	table.sort(entries, function(a, b)
		if (a.mine or false) ~= (b.mine or false) then return a.mine == true end
		return a.main:lower() < b.main:lower()
	end)
	local filter = state.memFilter
	local rows, shownPlayers, headMine, headRest = {}, 0, false, false
	if filter then rows[1] = { notice = true } end
	for _, g in ipairs(entries) do
		local match = not filter
		if filter then
			for _, n in ipairs(g.names) do
				if n:lower():find(filter, 1, true) then match = true break end
			end
		end
		if match then
			shownPlayers = shownPlayers + 1
			if g.mine and not headMine then
				rows[#rows + 1] = { header = L.CD_MINE, guildHead = true }
				headMine = true
			elseif not g.mine and headMine and not headRest then
				rows[#rows + 1] = { header = L.MEM_REST }
				headRest = true
			end
			rows[#rows + 1] = { name = g.main, addon = g.addon, twinks = #g.names - 1, mine = g.mine }
			for _, n in ipairs(g.names) do
				if n ~= g.main then rows[#rows + 1] = { name = n, addon = true, twink = true, main = g.main, mine = g.mine } end
			end
		end
	end
	headWide:SetText(L.MEMBERS .. " (" .. shownPlayers .. ")")
	listWide:Set(#rows, function(r, i)
		local d = rows[i]
		r.hasIcon = false
		if d.header then
			r.text:SetText(d.header)
			r.text:SetTextColor(1, 0.82, 0)
			if d.guildHead then
				-- Ueberschriften mittig ueber ihren Haken
				if not r.hLink then
					r.xb = r.xb or {}
					r.hLink = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
					r.hLink:SetPoint("CENTER", r, "RIGHT", -MEM_LINK_X - 10, 0)
					r.xb.hLink = r.hLink
					r.hGuild = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
					r.hGuild:SetPoint("CENTER", r, "RIGHT", -MEM_GUILD_X - 10, 0)
					r.xb.hGuild = r.hGuild
				end
				r.hLink:SetText("|cff9d9d9d" .. L.MEM_LINK .. "|r")
				r.hGuild:SetText("|cff9d9d9d" .. L.MEM_GUILD .. "|r")
				r.hLink:Show()
				r.hGuild:Show()
			end
			return
		end
		-- eigene Chars leicht golden hinterlegt, rechts ein Haken: fuer die Gilde sichtbar oder nicht
		local inGuild, shared
		if d.mine then
			r.sel:SetColorTexture(1, 0.82, 0, 0.07)
			r.sel:Show()
			local my, c = NS.db.myChars[d.name], NS.db.chars[d.name]
			my.guilds = my.guilds or {}
			-- Anfluestern gilt fuer die Gilde, in der der Char selbst ist
			local home = c and type(c.guild) == "string" and c.guild or nil
			inGuild = home ~= nil and not (c and c.noGuild)
			shared = NS.SharedIn(d.name, NS.ViewGuild())
			local homeShared = home and my.guilds[home] == true
			local nGuilds = 0
			for _, on in pairs(my.guilds) do if on then nGuilds = nGuilds + 1 end end
			if not r.gcheck then
				-- Knopf statt Haken: oeffnet die Liste der Gilden
				local cb = NS.MakeButton(r, 80, 18)
				cb:SetPoint("CENTER", r, "RIGHT", -MEM_GUILD_X - 10, 0)
				cb:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_LEFT")
					GameTooltip:AddLine(L.MEM_GUILD_TIP, 1, 1, 1, true)
					GameTooltip:Show()
				end)
				cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
				r.gcheck = cb
				r.xb = r.xb or {}
				r.xb.gcheck = cb
				-- zweiter Knopf: nicht geteilt, aber zum Anfluestern als Twink erkennbar, pro Gilde
				local lb = NS.MakeButton(r, 80, 18)
				lb:SetPoint("CENTER", r, "RIGHT", -MEM_LINK_X - 10, 0)
				lb:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_LEFT")
					GameTooltip:AddLine(L.MEM_LINK_TIP, 1, 1, 1, true)
					GameTooltip:Show()
				end)
				lb:SetScript("OnLeave", function() GameTooltip:Hide() end)
				r.lcheck = lb
				r.xb.lcheck = lb
			end
			-- erreichbar in jeder Gilde, in der er freigegeben ist oder Anfluestern gewaehlt ist
			local links = NS.LinksOf(my, c)
			local nLink = 0
			for _, g in ipairs(NS.KnownGuilds()) do
				if my.guilds[g] or links[g] then nLink = nLink + 1 end
			end
			r.lcheck:SetText(nLink == 0 and L.MEM_GUILDS_NONE or L.MEM_GUILDS_N:format(nLink))
			r.lcheck:SetActive(nLink > 0)
			local lname = d.name
			r.lcheck:SetScript("OnClick", function(self) NS.ToggleGuildPop(self, lname, "link") end)
			r.lcheck:Show()
			r.gcheck:SetText(nGuilds == 0 and L.MEM_GUILDS_NONE or L.MEM_GUILDS_N:format(nGuilds))
			r.gcheck:SetActive(nGuilds > 0)
			local name = d.name
			r.gcheck:SetScript("OnClick", function(self) NS.ToggleGuildPop(self, name, "share") end)
			r.gcheck:Show()
		end
		if d.notice then
			r.text:SetText(L.FILTERED:format(filter, shownPlayers, #entries))
			r.text:SetTextColor(YELLOW[1], YELLOW[2], YELLOW[3])
			r:SetScript("OnClick", function()
				state.memFilter = nil
				refresh()
			end)
			return
		end
		local kind, on = NS.Presence(d.name)
		-- bei den eigenen Chars ist nur der online, auf dem du gerade bist
		if d.mine then kind, on = d.name == NS.Me() and "on" or nil, d.name end
		local dot = kind == "on" and "|cff40ff40•|r " or (kind == "twink" and "|cff59a6ff•|r " or "|cff666666•|r ")
		if d.twink then
			r.indent, r.h = 26, 20
		end
		local priv = (d.mine and not shared) and ("  |cff808080(" .. L.MEM_PRIVATE .. ")|r") or ""
		local xc = chars[d.name]
		local isExt = xc and xc.ext
		if isExt then priv = " |cff808080(" .. L.EXT_TAG .. ")|r" end
		r.text:SetText(dot .. classHex(NS.ClassOf(d.name)) .. d.name .. "|r" .. priv)
		r.text:SetTextColor(0.8, 0.8, 0.8)
		-- Berufe als einzelne Knoepfe in einer festen Spalte, damit sie untereinander stehen
		for k, p in ipairs(profList(d.name)) do
			local b = profButton(r, k)
			b:ClearAllPoints()
			b:SetPoint("LEFT", r, "LEFT", PROF_X - r.indent + (p.slot - 1) * PROF_W, 0)
			b.icon:SetTexture(NS.ProfIcon(p.line))
			b.spec:SetShown(p.spec ~= nil)
			if p.spec then b.spec:SetTexture(NS.SpecIcon(p.spec)) end
			b.spec2:SetShown(p.spec2 ~= nil)
			if p.spec2 then b.spec2:SetTexture(NS.SpecIcon(p.spec2)) end
			b.t:SetText(p.rank and tostring(p.rank) or "")
			-- externe Quelle: leicht grau, damit man es sofort sieht
			if isExt then
				b.icon:SetVertexColor(0.6, 0.6, 0.6)
				b.t:SetTextColor(0.6, 0.6, 0.6)
			else
				b.icon:SetVertexColor(1, 1, 1)
				b.t:SetTextColor(1, 1, 1)
			end
			b:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(NS.ProfName(p.line), 1, 0.82, 0)
				if p.specText then GameTooltip:AddLine(p.specText, 1, 1, 1) end
				if p.rank then
					GameTooltip:AddLine(p.rank .. (p.max and ("/" .. p.max) or "") .. ", " .. p.count .. " " .. L.RECIPES, 1, 1, 1)
				else
					GameTooltip:AddLine(L.NO_ADDON, 0.6, 0.6, 0.6)
				end
				if isExt then GameTooltip:AddLine(L.EXT_OXM:format(date("%d.%m.%Y", xc.updated or 0)), 0.6, 0.6, 0.6, true) end
				GameTooltip:AddLine(L.CLICK_PROF, 0.5, 0.8, 1)
				GameTooltip:Show()
			end)
			b:SetScript("OnClick", function() NS.JumpToProf(d.name, p.line) end)
			b:Show()
		end
		if kind == "on" then
			r.right:SetText(L.ONLINE)
			r.right:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
		elseif kind == "twink" then
			r.right:SetText(L.ONLINE_TWINK)
			r.right:SetTextColor(BLUE[1], BLUE[2], BLUE[3])
		elseif not d.addon then
			r.right:SetText(L.NO_ADDON)
			r.right:SetTextColor(0.5, 0.5, 0.5)
		elseif isExt then
			r.right:SetText(L.EXT_RIGHT)
			r.right:SetTextColor(0.5, 0.5, 0.5)
		else
			r.right:SetText(L.OFFLINE)
			r.right:SetTextColor(GREY[1], GREY[2], GREY[3])
		end
		local c = chars[d.name] or (d.mine and NS.db.chars[d.name])
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
			GameTooltip:AddLine(d.name, classColor(NS.ClassOf(d.name)))
			if d.twink then GameTooltip:AddLine(L.TWINK_OF:format(d.main), 0.7, 0.7, 0.7) end
			if kind == "twink" then GameTooltip:AddLine(L.ON_CHAR:format(on), BLUE[1], BLUE[2], BLUE[3]) end
			if c then
				for line, p in pairs(c.profs or {}) do
					GameTooltip:AddLine(NS.ProfName(line) .. " " .. (p.rank or 0) .. (p.max and ("/" .. p.max) or "") .. ", " .. #(p.recipes or {}) .. " " .. L.RECIPES, 1, 1, 1)
				end
				if c.ext then GameTooltip:AddLine(L.EXT_OXM:format(date("%d.%m.%Y", c.updated or 0)), 0.6, 0.6, 0.6, true) end
			else
				local b = (NS.Blizz() or {})[d.name]
				for line in pairs(b and b.profs or {}) do GameTooltip:AddLine(NS.ProfName(line), 1, 1, 1) end
				GameTooltip:AddLine(L.NO_RECIPES_NOADDON, 0.7, 0.7, 0.7, true)
			end
			GameTooltip:AddLine(d.mine and L.RCLICK_MINE or L.RCLICK_MEMBER, 0.5, 0.8, 1)
			GameTooltip:Show()
		end)
		-- Linksklick macht nichts, Rechtsklick oeffnet das kleine Menue
		local hasRecipes = c ~= nil and next(c.profs or {}) ~= nil
		r:SetScript("OnClick", function(_, btn)
			if btn ~= "RightButton" then return end
			GameTooltip:Hide()
			local online = kind == "on" or kind == "twink"
			showMemberMenu(d.name, (kind == "twink" and on) or d.name, online, d.mine,
				hasRecipes and function() NS.OpenMemberView(d.name, d.mine) end or nil)
		end)
	end, L.MEM_NONE)
end

local function hideAll()
	for _, b in pairs(tabs) do b:Hide() end
	syncBtn:Hide() shopBtn:Hide() helpBtn:Hide() status:Hide() stand:Hide()
	colProf:Hide() colMid:Hide() colRight:Hide() colWide:Hide()
	NS.PlaceSplitters(false, false)
	headProf:Hide() headMid:Hide() headRight:Hide() headWide:Hide()
	listWide:Shown(false)
	skillBg:Hide() skillLabel:Hide() filterBg:Hide() filterLabel:Hide() fbar:Hide() fmenu:Hide() wmenu:Hide() mmenu:Hide()
	if NS.OptionsPage then NS.OptionsPage:Hide() end
	if NS.HelpPage then NS.HelpPage:Hide() end
	detail:Hide()
	profToggle:Hide()
end

-- Mitglieder ist ein eigener Teil in der Leiste (und eine eigene Karte in OneForAll), ohne die Reiter der Berufe
local memMode = false
local function drawAll()
	if not NS.db then return end
	profToggle:SetShown(detailOn())
	for key, b in pairs(tabs) do b:SetShown(not memMode and key ~= "mem") end
	syncBtn:Show() shopBtn:Show() helpBtn:Show() status:Show() stand:Show()
	syncBtn:SetText(L.SYNC .. ((NS.CommBusy and NS.CommBusy()) and " ..." or ""))
	local nShop = NS.ShopCount and NS.ShopCount() or 0
	shopBtn:SetText(L.SHOP_BTN .. (nShop > 0 and (" (" .. nShop .. ")") or ""))
	helpBtn:SetActive(state.tab == "help")
	for key, b in pairs(tabs) do
		local active = state.tab == key
		b.t:SetText(key == "prof" and L.TAB_PROF or (key == "search" and L.TAB_SEARCH or (key == "cd" and L.TAB_CD or L.TAB_MEM)))
		-- aktiver Reiter ist hell, die anderen dunkel
		b:SetActive(active)
	end
	local a, b = NS.Counts()
	status:SetText(L.STATUS:format(a, b))
	local ls = NS.db.lastSync
	stand:SetText(ls and L.STAND:format(date("%H:%M", ls)) or L.STAND_NONE)

	local cd = state.tab == "cd"
	local op = state.tab == "opt"
	local hp = state.tab == "help"
	local mem = state.tab == "mem"
	local cols = not cd and not op and not hp and not mem
	headWide:SetShown(mem)
	-- Spalten neu verteilen: mit oder ohne Detail rechts
	layout()
	if NS.HelpPage then NS.HelpPage:SetShown(hp) end
	if hp then
		colProf:Hide() colMid:Hide() colRight:Hide() colWide:Hide()
		NS.PlaceSplitters(false, false)
		headProf:Hide() headMid:Hide() headRight:Hide()
		listWide:Shown(false)
		skillBg:Hide() skillLabel:Hide() filterBg:Hide() filterLabel:Hide() fbar:Hide() fmenu:Hide()
		if NS.OptionsPage then NS.OptionsPage:Hide() end
		if NS.RefreshHelp then NS.RefreshHelp() end
		showDetail()
		return
	end
	colProf:SetShown(cols)
	colMid:SetShown(cols)
	colRight:SetShown(cols)
	NS.PlaceSplitters(not profSmall(), true, cols and detailOn())
	colWide:SetShown(cd or mem)
	headProf:SetShown(cols)
	headMid:SetShown(cols)
	headRight:SetShown(cols)
	listWide:Shown(cd or mem)
	local showSkill = state.tab == "prof"
	skillBg:SetShown(showSkill)
	skillLabel:SetShown(showSkill)
	filterBg:SetShown(cols or mem)
	filterLabel:SetShown(cols or mem)
	fbar:SetShown(state.tab == "search")
	listMid:SetTop(state.tab == "search" and 32 or 0)
	if NS.OptionsPage then NS.OptionsPage:SetShown(op) end
	if op then
		fmenu:Hide()
		if NS.RefreshOptions then NS.RefreshOptions() end
		showDetail()
		return
	end
	if cd then
		fmenu:Hide()
		drawCooldowns()
		showDetail()
		return
	end
	if mem then
		fmenu:Hide()
		filterLabel:SetText(L.FILTER)
		filterBg:ClearAllPoints()
		filterBg:SetPoint("BOTTOMRIGHT", colWide, "TOPRIGHT", 0, 4)
		loading = true
		local f = state.memFilter or ""
		if not filterBox:HasFocus() and (filterBox:GetText() or ""):lower() ~= f then filterBox:SetText(f) end
		loading = false
		drawMembers()
		showDetail()
		return
	end

	headProf:SetText(profSmall() and "" or L.PROFESSIONS)
	profToggle:SetShown(detailOn())
	profToggle:SetText(state.profOpen and "<" or ">")
	skillLabel:SetText(L.MIN_SKILL)
	filterLabel:SetText(L.FILTER)
	drawProfessions()

	-- Suchfeld sitzt ueber der Rezept Spalte: rechts bei Berufe, Mitte bei Suche
	filterBg:ClearAllPoints()
	filterBg:SetPoint("BOTTOMRIGHT", state.tab == "prof" and colRight or colMid, "TOPRIGHT", 0, 4)
	skillBg:ClearAllPoints()
	skillBg:SetPoint("BOTTOMRIGHT", colMid, "TOPRIGHT", 0, 4)

	-- Felder zeigen den gemerkten Filter des gewaehlten Berufs
	loading = true
	local f = state.line and state.filter[state.tab][state.line] or ""
	if not filterBox:HasFocus() and (filterBox:GetText() or ""):lower() ~= f then filterBox:SetText(f) end
	local ms = state.line and state.minSkill[state.line]
	if not skillBox:HasFocus() and tonumber(skillBox:GetText()) ~= ms then skillBox:SetText(ms and tostring(ms) or "") end
	loading = false

	if not state.line then
		listMid:Set(0, nil, "")
		listRight:Set(0, nil, L.OPEN_HINT)
		headMid:SetText("")
		headRight:SetText("")
		showDetail()
		return
	end
	if state.tab == "prof" then
		fmenu:Hide()
		drawProfTab()
	else
		drawSearchTab()
		drawFilterMenu()
	end
	-- schmale Spalte: Beschriftung weg, Feld schmaler, Ueberschrift gekuerzt (nichts ueberlappt)
	fitHeads()
	showDetail()
end


win:HookScript("OnSizeChanged", function()
	if NS.CurrentModule() == "prof" and NS.db then layout() end
end)
win:HookScript("OnShow", function()
	if not NS.db then return end
	NS.ScanProfessions()
	NS.ScanBlizzard()
	NS.ScanRoster()
	refresh()
end)

-- aus Mitglieder zu einem Beruf von einem Char springen. Mitglieder ist ein eigener Teil
-- (in OneForAll eine eigene Karte), darum richtig zu Berufe wechseln. Nur state.tab setzen reicht nicht,
-- Mitglieder setzt den Reiter beim Zeichnen wieder auf sich
function NS.JumpToProf(name, line)
	if not line then return end
	state.tab, state.profTab = "prof", "prof"
	state.line, state.char, state.recipe = line, name, nil
	NS.Open("prof")
end
function NS.OpenAt(line)
	if line then
		state.tab = "prof"
		state.line = line
		state.char = nil
	end
	NS.Open("prof")
end
function NS.ToggleProf()
	if win:IsShown() and NS.CurrentModule() == "prof" then
		NS.CloseMain()
	else
		NS.Open("prof")
	end
end
function NS.ShowTab(tab, line, recipe, spec)
	state.tab = tab
	if line then state.line = line end
	if recipe then state.recipe = recipe end
	-- Spezialisierung (zb fuer die Bilder vom Test Addon), false = keine
	if spec ~= nil then
		state.spec = spec or nil
		state.char, state.recipe = nil, recipe
	end
	NS.SelectModule(tab == "mem" and "mem" or "prof")
	refresh()
end

-- eigener Teil Mitglieder: Main, Twinks, Freigabe pro Gilde, Anfluestern
NS.AddModule({ key = "mem", order = 2, icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
	name = function() return L.TAB_MEM end,
	refresh = function()
		memMode = true
		if state.tab ~= "opt" and state.tab ~= "help" then state.tab = "mem" end
		drawAll()
	end,
	hide = function()
		-- nur aufraeumen, wenn Mitglieder wirklich offen war. Sonst versteckt das bei jedem Neuzeichnen
		-- auch das Suchfeld der Berufe, und das verliert nach jedem Buchstaben den Cursor
		if not memMode then return end
		memMode = false
		hideAll()
	end,
	settings = function()
		if state.tab == "opt" then
			state.tab = "mem"
		else
			state.tab = "opt"
		end
	end,
	settingsOn = function() return state.tab == "opt" end,
})

local profMode = false
NS.AddModule({ key = "prof", order = 1, icon = "Interface\\Icons\\Trade_BlackSmithing",
	name = function() return L.PROFESSIONS end,
	refresh = function()
		memMode = false
		profMode = true
		if state.tab == "mem" then state.tab = state.profTab or "prof" end
		drawAll()
	end,
	hide = function()
		-- wie bei Mitglieder: nur aufraeumen, wenn Berufe wirklich offen war. Sonst versteckt das bei jedem
		-- Neuzeichnen von Mitglieder das gemeinsame Suchfeld, und das verliert nach jedem Buchstaben den Cursor
		if not profMode then return end
		profMode = false
		hideAll()
	end,
	-- Einstellungen der Berufe sind eine Seite im Fenster, nochmal klicken geht zurueck
	settings = function()
		if state.tab == "opt" then
			state.tab = state.prevTab or "prof"
		else
			if state.tab ~= "help" then state.prevTab = state.tab end
			state.tab = "opt"
		end
	end,
	settingsOn = function() return state.tab == "opt" end,
})

------------------------------------------------------------
-- OneForAll Infoleiste: eigene Abklingzeiten auf einen Blick. Ob es angezeigt wird, entscheidet der Spieler dort
------------------------------------------------------------
do
local IB_KEY = "keinezeit_cds"
local function myCooldowns()
	local list, ready = {}, 0
	if not NS.db then return list, ready end
	local all = NS.Cooldowns(true)
	for _, g in ipairs(NS.StudyList()) do all[#all + 1] = g end
	for _, g in ipairs(all) do
		if NS.db.myChars[g.name] then
			list[#list + 1] = g
			if g.ready then ready = ready + 1 end
		end
	end
	return list, ready
end
-- Text und Tooltip fuer Infoleisten (OneForAll und ElvUI und andere ueber LibDataBroker)
local function ibText()
	local list, ready = myCooldowns()
	if #list == 0 then return L.IB_NONE end
	if ready > 0 then return "|cff4dff4d" .. L.IB_READY:format(ready) .. "|r" end
	local nxt
	for _, g in ipairs(list) do
		if not nxt or g.finish < nxt then nxt = g.finish end
	end
	return L.IB_NEXT:format(duration(nxt - NS.Now()))
end
local function ibTooltip(tt)
	tt:AddLine(L.IB_LABEL, 1, 0.82, 0)
	local list = myCooldowns()
	if #list == 0 then tt:AddLine(L.IB_NONE, 0.6, 0.6, 0.6) end
	for _, g in ipairs(list) do
		local st = g.ready and ("|cff4dff4d" .. L.READY .. "|r") or ("|cffff9933" .. duration(g.finish - NS.Now()) .. "|r")
		tt:AddDoubleLine(g.label .. "  |cff808080" .. g.name .. "|r", st, 1, 1, 1, 1, 1, 1)
	end
	tt:AddLine(L.IB_CLICK, 0.5, 0.8, 1)
end
local function ibClick()
	state.tab = "cd"
	NS.Open("prof")
end
local ibEv = CreateFrame("Frame")
ibEv:RegisterEvent("PLAYER_LOGIN")
ibEv:SetScript("OnEvent", function()
	local updates = {}
	-- ElvUI, Titan Panel und andere: ein Feld ueber LibDataBroker, Klick oeffnet das eigene Fenster
	local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
	if LDB then
		local obj = LDB:NewDataObject("KeineZeitGuild", {
			type = "data source", label = L.IB_LABEL, icon = NS.ICON, text = L.IB_LABEL,
			OnClick = function()
				state.tab = "cd"
				NS.SelectModule("prof")
				if NS.OpenOwn then NS.OpenOwn() else NS.Open("prof") end
			end,
			OnTooltipShow = function(tt) pcall(ibTooltip, tt) end,
		})
		if obj then
			updates[#updates + 1] = function()
				local ok, t = pcall(ibText)
				if ok then obj.text = t end
			end
		end
	end
	local api = NS.OneForAll and NS.OneForAll()
	if api and type(api.RegisterInfoBarElement) == "function" then
		local ok = api.RegisterInfoBarElement({
			addon = "Keine Zeit Guild",
			key = IB_KEY,
			label = L.IB_LABEL,
			icon = "Interface\\Icons\\Spell_Nature_TimeStop",
			text = ibText,
			tooltip = ibTooltip,
			onClick = ibClick,
		})
		if ok then updates[#updates + 1] = function() pcall(api.RefreshInfoBarElement, IB_KEY) end end
	end
	if #updates == 0 then return end
	local function update() for _, fn in ipairs(updates) do fn() end end
	update()
	NS.OnChange(update)
	-- Restzeiten laufen ab, darum jede Minute neu
	local function every()
		update()
		C_Timer.After(60, every)
	end
	C_Timer.After(60, every)
end)
end -- Infoleiste (F6: eigener Block, spart lokale Namen)

-- Teile des Fensters fuer den Rundgang (Test Addon): wo die Maus hinfahren kann
function NS.TourParts()
	return { tabs = tabs, listProf = listProf, listMid = listMid, listRight = listRight, fbar = fbar, fmenu = fmenu,
		listFilter = listFilter, filterBox = filterBox, skillBox = skillBox, splitProf = splitProf, splitMid = splitMid,
		shopBtn = shopBtn, helpBtn = helpBtn, colMid = colMid, state = state, listWide = listWide,
		cMinus = cMinus, cPlus = cPlus, shopAdd = shopAdd, plWhisper = plWhisper, listMat = listMat, listWho = listWho }
end
