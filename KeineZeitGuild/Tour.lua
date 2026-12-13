-- Keine Zeit Guild: Einfuehrungen (Rundgaenge) mit animierter Maus und Schriftband, fuer alle Spieler.
-- Hier der Motor fuer alle Teile: Maus, Band, nachgebaute Fenster, Start und Stop, der Knopf unter dem ?.
-- Die Drehbuecher liegen in den Teilen (Berufe, Gildenbank, Tools) und melden sich mit Tour.Register an.
-- Die Maus faehrt zu echten Knoepfen und Zeilen und loest sie aus, das Fenster reagiert also wirklich.
-- Gezeigt wird mit erfundenen Demo Daten: keine echten Leute, nichts wird verschickt oder gespeichert.
local G = KeineZeitGuild
if not G then return end
local Tour = {}
G.Tour = Tour
-- Texte deutsch und englisch: T("deutsch", "english")
local DE = GetLocale() == "deDE"
local function T(de, en) return DE and de or en end

-- Tempo: groesser = langsamer. WAIT fuer die Pausen (Lesezeit), MOVE fuer die Mausbewegung
local WAIT, MOVE = 1.6, 1
-- Tempo (Knopf ueber dem Schriftband): normal oder doppelt so schnell
Tour.speed = 1

------------------------------------------------------------
-- Maus, Klick Ring und Schriftband
------------------------------------------------------------
local cur = CreateFrame("Frame", nil, UIParent)
cur:SetFrameStrata("TOOLTIP")
cur:SetFrameLevel(9999)
cur:SetSize(32, 32)
local arrow = cur:CreateTexture(nil, "OVERLAY")
-- an der Spitze (oben links) fest, beim Klick wird nur das Bild kleiner. So springt die Maus nicht
arrow:SetPoint("TOPLEFT")
arrow:SetSize(32, 32)
arrow:SetTexture("Interface\\Cursor\\Point")
cur:Hide()

local band = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
band:SetFrameStrata("TOOLTIP")
band:SetFrameLevel(9990)
band:SetSize(760, 64)
band:SetPoint("TOP", 0, -60)
if band.SetBackdrop then
	band:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
	band:SetBackdropColor(0.05, 0.05, 0.07, 0.92)
	band:SetBackdropBorderColor(1, 0.82, 0, 0.9)
end
local bandText = band:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
bandText:SetPoint("TOPLEFT", 16, -10)
bandText:SetPoint("BOTTOMRIGHT", -16, 10)
bandText:SetJustifyH("CENTER")
bandText:SetJustifyV("MIDDLE")
bandText:SetTextColor(1, 1, 1)
band:Hide()

-- ueber dem Band: Tempo x1 oder x2, daneben Beenden
local SPEEDS = { 1, 2 }
local speedBtn = CreateFrame("Button", nil, band, "UIPanelButtonTemplate")
speedBtn:SetSize(90, 22)
speedBtn:SetPoint("BOTTOMRIGHT", band, "TOPRIGHT", -96, 4)
local function speedText() speedBtn:SetText(T("Tempo x", "Speed x") .. Tour.speed) end
speedText()
speedBtn:SetScript("OnClick", function(_, button)
	local idx = 1
	for i, v in ipairs(SPEEDS) do if v == Tour.speed then idx = i end end
	-- Linksklick schneller, Rechtsklick langsamer
	if button == "RightButton" then idx = idx - 1 else idx = idx + 1 end
	if idx > #SPEEDS then idx = 1 elseif idx < 1 then idx = #SPEEDS end
	Tour.speed = SPEEDS[idx]
	speedText()
end)
speedBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
-- daneben: Rundgang beenden, alles wieder wie vorher
local stopBtn = CreateFrame("Button", nil, band, "UIPanelButtonTemplate")
stopBtn:SetSize(90, 22)
stopBtn:SetPoint("LEFT", speedBtn, "RIGHT", 6, 0)
stopBtn:SetText(T("Beenden", "Stop"))
stopBtn:SetScript("OnClick", function() if Tour.Stop then Tour.Stop() end end)

local x, y = 0, 0
local function place()
	cur:ClearAllPoints()
	cur:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x - 4, y + 2)
end

------------------------------------------------------------
-- Ablauf: das Drehbuch laeuft als Coroutine, warten gibt die Kontrolle ab
------------------------------------------------------------
local co, wakeAt, stopped
local runner = CreateFrame("Frame")
runner:Hide()
runner:SetScript("OnUpdate", function()
	if not co then runner:Hide() return end
	if wakeAt and GetTime() < wakeAt then return end
	wakeAt = nil
	local ok, err = coroutine.resume(co)
	if not ok then
		if err ~= "abgebrochen" then print(T("|cffff8800Rundgang Fehler:|r ", "|cffff8800Tour error:|r ") .. tostring(err)) end
		Tour.Stop()
	elseif coroutine.status(co) == "dead" then
		Tour.Stop()
	end
end)

local function wait(sec)
	if stopped then error("abgebrochen", 0) end
	wakeAt = GetTime() + (sec or 0) * WAIT / Tour.speed
	coroutine.yield()
	if stopped then error("abgebrochen", 0) end
end

-- Mitte eines Frames in UIParent Koordinaten
local function centerOf(f, dx, dy)
	if not f or not f.GetCenter then return nil end
	local cx, cy = f:GetCenter()
	if not cx then return nil end
	local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return cx * s + (dx or 0), cy * s + (dy or 0)
end

local function ease(t) return t < 0.5 and 2 * t * t or 1 - (-2 * t + 2) ^ 2 / 2 end

-- weich zu einem Punkt gleiten
local function glide(tx, ty, sec)
	local sx, sy = x, y
	local dur = (sec or 0.7) * MOVE / Tour.speed
	local t0 = GetTime()
	while true do
		local t = math.min(1, (GetTime() - t0) / dur)
		local e = ease(t)
		x, y = sx + (tx - sx) * e, sy + (ty - sy) * e
		place()
		if t >= 1 then break end
		wakeAt = nil
		coroutine.yield()
		if stopped then error("abgebrochen", 0) end
	end
end

local function moveTo(f, dx, dy, sec)
	local tx, ty = centerOf(f, dx, dy)
	if not tx then return false end
	glide(tx, ty, sec)
	return true
end

-- Klick: die Maus drueckt kurz (wird kleiner), dann wird der Knopf wirklich ausgeloest
local function pulse()
	arrow:SetSize(26, 26)
	wakeAt = GetTime() + 0.15 / Tour.speed
	coroutine.yield()
	arrow:SetSize(32, 32)
	if stopped then error("abgebrochen", 0) end
end
local function click(f, button)
	pulse()
	if not f then return end
	if f.Click and button ~= "RightButton" then
		f:Click(button or "LeftButton")
	else
		local fn = f:GetScript("OnClick")
		if fn then fn(f, button or "LeftButton") end
	end
	wait(0.3)
end

local function say(text, sec)
	bandText:SetText(text)
	band:Show()
	if sec then wait(sec) end
end

-- Text Buchstabe fuer Buchstabe tippen
local function typeInto(box, text)
	box:SetText("")
	for i = 1, #text do
		box:SetText(text:sub(1, i))
		wait(0.12)
	end
end

-- sichtbare Zeile einer Liste: Text enthaelt "find" (ohne Farbcodes), oder die erste, auf die "test" passt
local function plain(t)
	return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""))
end
local function row(list, find, test)
	local best, bestY
	for _, r in pairs(list and list.used or {}) do
		if r:IsShown() and r:IsVisible() then
			local t = plain(r.text and r.text:GetText())
			local ok = (find and t:find(find, 1, true)) or (test and test(r, t))
			if ok then
				local _, ry = r:GetCenter()
				-- die oberste passende Zeile
				if ry and (not bestY or ry > bestY) then best, bestY = r, ry end
			end
		end
	end
	return best
end

-- Zeile suchen, hinfahren und direkt vor dem Klick nochmals suchen (die Liste kann sich inzwischen
-- neu gezeichnet haben, dann steht in der gleichen Zeile etwas anderes)
local function clickRow(list, find, test, dx, dy)
	local r = row(list, find, test)
	if not r or not moveTo(r, dx, dy) then return false end
	local r2 = row(list, find, test)
	if r2 and r2 ~= r then moveTo(r2, dx, dy, 0.2) end
	click(r2 or r)
	return true
end

-- Spalte ziehen: Maus faehrt den Balken entlang, die Breite folgt (key = Feld in G.db.opts der Berufe)
local function dragSplit(sp, key, col, delta)
	if not moveTo(sp, 0, 60) then return end
	pulse()
	local w0 = col:GetWidth()
	local sx = x
	local steps = 30
	for i = 1, steps do
		local e = ease(i / steps)
		x = sx + delta * e
		place()
		G.db.opts[key] = math.floor(w0 + delta * e + 0.5)
		G.Refresh()
		wait(0.03)
	end
end

------------------------------------------------------------
-- Helfer fuer die Drehbuecher
------------------------------------------------------------
local function copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = copy(v) end
	return o
end
local function closeChat()
	local eb = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
	if eb then
		eb:SetText("")
		if ChatEdit_DeactivateChat then ChatEdit_DeactivateChat(eb) end
	end
end
-- sichtbare Zeilen einer Liste von oben nach unten
local function rowsOf(list, test)
	local out = {}
	for _, r in pairs(list and list.used or {}) do
		if r:IsShown() and r:IsVisible() and (not test or test(r, plain(r.text and r.text:GetText()))) then
			out[#out + 1] = r
		end
	end
	table.sort(out, function(a, b) return select(2, a:GetCenter()) > select(2, b:GetCenter()) end)
	return out
end

-- nachgebautes Fluesterfenster: zeigt, was beim Spieler ankommt (es wird nichts verschickt)
local fw = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
fw:SetFrameStrata("TOOLTIP")
fw:SetFrameLevel(9980)
fw:SetSize(460, 96)
if fw.SetBackdrop then
	fw:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	fw:SetBackdropColor(0.03, 0.03, 0.05, 0.95)
	fw:SetBackdropBorderColor(1, 0.5, 1, 0.8)
end
local fwTitle = fw:CreateFontString(nil, "OVERLAY", "GameFontNormal")
fwTitle:SetPoint("TOPLEFT", 10, -8)
local fwText = fw:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
fwText:SetPoint("TOPLEFT", 10, -30)
fwText:SetPoint("BOTTOMRIGHT", -10, 8)
fwText:SetJustifyH("LEFT")
fwText:SetJustifyV("TOP")
fwText:SetTextColor(1, 0.5, 1)
fw:Hide()
local function fakeWhisper(target, text)
	fwTitle:SetText(T("Flüstern an ", "Whisper to ") .. target .. T("  (nur vorgespielt)", "  (only simulated)"))
	fwText:SetText(T("[An] [", "[To] [") .. target .. "]: " .. text)
	fw:ClearAllPoints()
	if G.MainWin and G.MainWin:IsShown() then
		fw:SetPoint("TOP", G.MainWin, "BOTTOM", 0, -8)
	else
		fw:SetPoint("BOTTOM", 0, 180)
	end
	fw:Show()
end

-- nachgebaute Fenster fuer Bank, Taschen und Haendler, mit Plaetzen fuer Items (alles nur zum Zeigen)
local fakes = {}
local function fakeWin(title, cols, rows)
	local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	f:SetFrameStrata("TOOLTIP")
	f:SetFrameLevel(9970)
	local SL = 40
	f:SetSize(cols * (SL + 4) + 16, rows * (SL + 4) + 40)
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
		f:SetBackdropColor(0.06, 0.05, 0.04, 0.96)
		f:SetBackdropBorderColor(0.8, 0.65, 0.3, 0.9)
	end
	local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	t:SetPoint("TOPLEFT", 8, -8)
	t:SetText(title)
	f.title = t
	f.slots = {}
	for i = 1, cols * rows do
		local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
		local sl = CreateFrame("Frame", nil, f)
		sl:SetSize(SL, SL)
		sl:SetPoint("TOPLEFT", 8 + c * (SL + 4), -30 - r * (SL + 4))
		local bg = sl:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0.15, 0.15, 0.15, 1)
		sl.icon = sl:CreateTexture(nil, "ARTWORK")
		sl.icon:SetPoint("TOPLEFT", 2, -2)
		sl.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		sl.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		sl.count = sl:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
		sl.count:SetPoint("BOTTOMRIGHT", -2, 2)
		sl.price = sl:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		sl.price:SetPoint("LEFT", sl, "RIGHT", 4, 0)
		f.slots[i] = sl
	end
	function f:Put(i, tex, n, price)
		local sl = self.slots[i]
		if not sl then return end
		sl.icon:SetTexture(tex)
		sl.icon:SetShown(tex ~= nil)
		sl.count:SetText(n and n > 1 and n or "")
		sl.price:SetText(price or "")
	end
	function f:Clear()
		for i = 1, #self.slots do self:Put(i, nil) end
	end
	f:Hide()
	fakes[#fakes + 1] = f
	return f
end
-- ein Item fliegt von einem Platz zum anderen
local flyer = CreateFrame("Frame", nil, UIParent)
flyer:SetFrameStrata("TOOLTIP")
flyer:SetFrameLevel(9985)
flyer:SetSize(36, 36)
local flyTex = flyer:CreateTexture(nil, "OVERLAY")
flyTex:SetAllPoints()
flyTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
flyer:Hide()
local function fly(tex, from, to)
	local ax, ay = centerOf(from)
	local bx, by = centerOf(to)
	if not ax or not bx then return end
	flyTex:SetTexture(tex)
	flyer:Show()
	local t0, dur = GetTime(), 0.6 * MOVE / Tour.speed
	while true do
		local t = math.min(1, (GetTime() - t0) / dur)
		local e = ease(t)
		flyer:ClearAllPoints()
		flyer:SetPoint("CENTER", UIParent, "BOTTOMLEFT", ax + (bx - ax) * e, ay + (by - ay) * e)
		if t >= 1 then break end
		wakeAt = nil
		coroutine.yield()
		if stopped then error("abgebrochen", 0) end
	end
	flyer:Hide()
end
local function hideFakes()
	for _, f in ipairs(fakes) do f:Hide() end
	flyer:Hide()
end


-- Maus an eine Stelle setzen und zeigen (Start eines Drehbuchs)
local function jump(f, dx, dy)
	local tx, ty = centerOf(f or UIParent, dx, dy)
	if tx then x, y = tx, ty end
	place()
	cur:Show()
end
local function hideWhisper() fw:Hide() end

-- alles, was die Drehbuecher brauchen
G.TourKit = {
	T = T, say = say, wait = wait, moveTo = moveTo, click = click, pulse = pulse, row = row, rowsOf = rowsOf,
	clickRow = clickRow, plain = plain, centerOf = centerOf, typeInto = typeInto, dragSplit = dragSplit,
	fakeWhisper = fakeWhisper, hideWhisper = hideWhisper, fakeWin = fakeWin, fly = fly, hideFakes = hideFakes,
	copy = copy, closeChat = closeChat, jump = jump,
	-- wo die Maus gerade ist (UIParent Koordinaten), zb um ein Menue dorthin zu setzen
	pos = function() return x, y end,
	-- ein Menue, das sich an die echte Maus haengt, an die Demo Maus setzen
	toCursor = function(f, dx, dy)
		if not f then return end
		local s2 = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (x + (dx or 4)) / s2, (y + (dy or 4)) / s2)
	end,
}

------------------------------------------------------------
-- Anmelden, Start und Stop
------------------------------------------------------------
-- Tour.Register(key, { title, minutes, run, start, stop, visible })
--   run     Drehbuch (laeuft als Coroutine, darf warten)
--   start   vor dem Drehbuch: Demo Daten an, Fenster vorbereiten
--   stop    danach oder beim Abbrechen: alles wieder wie vorher (muss auch mitten drin klappen)
--   visible wann der Knopf die Einfuehrung anbietet (zb nur fuer Offiziere)
local defs = {}
local current
function Tour.Register(key, def) defs[key] = def end
function Tour.Has(key)
	local d = key and defs[key]
	if not d then return false end
	if d.visible then
		local ok, v = pcall(d.visible)
		return ok and v and true or false
	end
	return true
end
function Tour.Running() return co ~= nil end
-- Lage und Groesse der Fenster vor der Einfuehrung, danach genau so zurueck
local geo
local function snapGeo()
	geo = {}
	for _, f in ipairs({ G.MainWin, _G.KeineZeitGPShop }) do
		if f and f.GetNumPoints then
			local pts = {}
			for i = 1, f:GetNumPoints() do pts[i] = { f:GetPoint(i) } end
			geo[f] = { pts = pts, w = f:GetWidth(), h = f:GetHeight(), shown = f:IsShown(), parent = f:GetParent() }
		end
	end
end
local function restoreGeo()
	if not geo then return end
	for f, g in pairs(geo) do
		-- nur wenn das Fenster noch am selben Platz haengt (in OneForAll eingebaut: das macht OneForAll selbst)
		if f:GetParent() == g.parent then pcall(function()
			f:ClearAllPoints()
			for _, p in ipairs(g.pts) do f:SetPoint(unpack(p)) end
			if g.w and g.w > 0 then f:SetSize(g.w, g.h) end
			if f ~= G.MainWin and not g.shown then f:Hide() end
		end) end
	end
	geo = nil
end
function Tour.Stop()
	stopped = true
	co, wakeAt = nil, nil
	runner:Hide()
	cur:Hide()
	band:Hide()
	fw:Hide()
	hideFakes()
	local d = current
	current = nil
	if d and d.stop then
		local ok, err = pcall(d.stop)
		if not ok then print(T("|cffff8800Rundgang Fehler:|r ", "|cffff8800Tour error:|r ") .. tostring(err)) end
	end
	if Tour.openWas then
		G.Open = Tour.openWas
		Tour.openWas = nil
	end
	if G.Changed then G.Changed() end
	if G.Refresh then G.Refresh() end
	restoreGeo()
	-- waehrend der Einfuehrung wurde nichts angenommen: danach einmal neu abgleichen
	C_Timer.After(3, function()
		if co then return end
		for _, fn in ipairs(G.tourEnd or {}) do pcall(fn) end
	end)
end
G.tourEnd = G.tourEnd or {}
function G.OnTourEnd(fn) table.insert(G.tourEnd, fn) end
-- Frage vor dem Start: Ja startet, Nein laesst es
StaticPopupDialogs["KEINEZEIT_TOUR_START"] = {
	text = "%s",
	button1 = YES or "Ja",
	button2 = NO or "Nein",
	OnAccept = function(_, data) Tour.Run(data) end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}
function Tour.Start(name)
	if co then
		Tour.Stop()
		return
	end
	local d = defs[name]
	if not d then return end
	local title = type(d.title) == "function" and d.title() or d.title or name
	local q = T("Nimm dir etwa %d Minuten Zeit für die Einführung in %s?", "Take about %d minutes for the introduction to %s?")
		:format(d.minutes or 3, title)
	local dlg = StaticPopup_Show("KEINEZEIT_TOUR_START", q)
	if dlg then dlg.data = name else Tour.Run(name) end
end
function Tour.Run(name)
	if co then Tour.Stop() end
	if InCombatLockdown() then
		print(T("|cffff8800Rundgang:|r nicht im Kampf", "|cffff8800Tour:|r not in combat"))
		return
	end
	local d = defs[name]
	if not d or not d.run then return end
	stopped = false
	current = d
	snapGeo()
	-- im Rundgang immer das eigene Fenster vom Addon, nie OneForAll (auch wenn ein Knopf das Fenster oeffnet)
	if not Tour.openWas and G.Open then
		Tour.openWas = G.Open
		G.Open = function(key)
			if key and G.SelectModule then G.SelectModule(key) end
			if G.OpenOwn then G.OpenOwn() end
			if G.Refresh then G.Refresh() end
		end
	end
	if d.start then
		local ok, err = pcall(d.start)
		if not ok then
			print(T("|cffff8800Rundgang Fehler:|r ", "|cffff8800Tour error:|r ") .. tostring(err))
			Tour.Stop()
			return
		end
	end
	-- kein pcall um das Drehbuch: in WoW darf man aus einem pcall heraus nicht warten (yield)
	co = coroutine.create(d.run)
	runner:Show()
end
-- Ausloggen oder /reload mitten im Rundgang: vorher alles zurueck, damit keine Demo Daten gespeichert werden
local guard = CreateFrame("Frame")
guard:RegisterEvent("PLAYER_LOGOUT")
guard:SetScript("OnEvent", function() if co or current then Tour.Stop() end end)

------------------------------------------------------------
-- Knopf unter dem ? (in allen Teilen an derselben Stelle): kleiner Pfeil, leuchtet beim ersten Mal
------------------------------------------------------------
-- welche Einfuehrung gerade passt: die Teile melden das ueber Tour.KeyFor
local keyFns = {}
function Tour.KeyFor(module, fn) keyFns[module] = fn end
local function currentKey()
	local m = G.CurrentModule and G.CurrentModule()
	local fn = m and keyFns[m]
	if not fn then return nil end
	local ok, k = pcall(fn)
	return ok and k or nil
end
Tour.CurrentKey = currentKey

local win = G.MainWin or G.Window
if not win then return end
local btn = G.MakeButton(win, 24, 22)
btn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -4, -41)
btn:SetFrameLevel(win:GetFrameLevel() + 20)
local icon = btn:CreateTexture(nil, "ARTWORK")
icon:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
icon:SetSize(14, 14)
icon:SetPoint("CENTER", 1, 0)
btn:Hide()
Tour.Button = btn

-- Leuchten: innen hell, aussen ein grosser Schein, pulsiert und wechselt von Rot zu Gelb und zurueck
local glowFrame = CreateFrame("Frame", nil, btn)
glowFrame:SetAllPoints()
glowFrame:SetFrameLevel(btn:GetFrameLevel() + 3)
local glow1 = glowFrame:CreateTexture(nil, "OVERLAY")
glow1:SetTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
glow1:SetTexCoord(0, 0.625, 0, 0.6875)
glow1:SetBlendMode("ADD")
glow1:SetPoint("TOPLEFT", -4, 4)
glow1:SetPoint("BOTTOMRIGHT", 4, -4)
local glow2 = glowFrame:CreateTexture(nil, "OVERLAY")
glow2:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
glow2:SetBlendMode("ADD")
glow2:SetPoint("CENTER")
glow2:SetSize(58, 58)
-- eine Runde Rot, Gelb, Rot: 1.4 Sekunden
local GLOW_PERIOD = 1.4
local glowT = 0
glowFrame:SetScript("OnUpdate", function(_, el)
	glowT = glowT + el
	local p = (1 - math.cos(glowT * 2 * math.pi / GLOW_PERIOD)) / 2
	local g = 0.15 + 0.7 * p
	glow1:SetVertexColor(1, g, 0.05, 0.6 + 0.4 * p)
	glow2:SetVertexColor(1, g, 0.05, 0.7 + 0.3 * p)
end)
glowFrame:Hide()
local function glowOff() glowFrame:Hide() end

local shownKey
btn:SetScript("OnClick", function()
	glowOff()
	if shownKey then Tour.Start(shownKey) end
end)
btn:SetScript("OnEnter", function(self)
	local d = shownKey and defs[shownKey]
	local title = d and (type(d.title) == "function" and d.title() or d.title) or ""
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
	GameTooltip:AddLine(T("Einführung", "Tour") .. (title ~= "" and (": " .. title) or ""), 1, 0.82, 0)
	GameTooltip:AddLine(T("Zeigt dir alles in etwa %d Minuten, mit erfundenen Demo Daten. Es wird nichts verschickt.",
		"Shows you everything in about %d minutes, with made up demo data. Nothing is sent."):format(d and d.minutes or 3), 1, 1, 1, true)
	GameTooltip:Show()
end)
btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
btn:HookScript("OnHide", glowOff)

-- schaut 5 mal pro Sekunde, ob der Knopf passt. Beim ersten Mal pro Einfuehrung leuchtet er
local watch = CreateFrame("Frame", nil, win)
local acc = 0
watch:SetScript("OnUpdate", function(_, el)
	acc = acc + el
	if acc < 0.2 then return end
	acc = 0
	local key = not co and currentKey() or nil
	if key and not Tour.Has(key) then key = nil end
	if key ~= shownKey then
		shownKey = key
		glowOff()
		btn:SetShown(key ~= nil)
		-- Leuchten nicht in der Demo Welt (Bilder fuer die Hilfe), dann auch nicht als gesehen merken
		if key and G.gdb and not G.demoWorld then
			G.gdb.tourSeen = G.gdb.tourSeen or {}
			-- Berufe: alter Merker aus 1.4.2 Test
			if key == "berufe" and G.gdb.tourHint then G.gdb.tourSeen.berufe = true end
			if not G.gdb.tourSeen[key] then
				G.gdb.tourSeen[key] = true
				glowT = 0
				glowFrame:Show()
			end
		end
	end
end)
