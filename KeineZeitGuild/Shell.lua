-- Keine Zeit Guild: Bausteine in beiden Aussehen, das Fenster, die Leiste links mit den Teilen, allgemeine Einstellungen
local _, NS = ...
local L = NS.L

local DEF_W, DEF_H, MIN_W, MIN_H = 1030, 570, 950, 540
-- links im Fenster steht die Leiste mit den Teilen, der Inhalt beginnt rechts davon
local RAIL = 48
local LEFT = 8 + RAIL
local BOTTOM = 34

------------------------------------------------------------
-- Bausteine
------------------------------------------------------------
-- Aussehen: "classic" wie die Fenster vom Spiel (rote Knoepfe, runde Rahmen), "elvui" flach und dunkel
local WHITE = "Interface\\Buttons\\WHITE8x8"
local FLAT = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 }
local ROUND = { bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
	insets = { left = 3, right = 3, top = 3, bottom = 3 } }
local ROUND_S = { bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
	insets = { left = 2, right = 2, top = 2, bottom = 2 } }
local LOOK = {
	elvui = {
		win = { bg = { 0.05, 0.05, 0.05, 0.97 }, edge = { 0, 0, 0, 1 } },
		panel = { bg = { 0, 0, 0, 0.35 }, edge = { 0.25, 0.25, 0.25, 1 } },
		edit = { bg = { 0, 0, 0, 0.35 }, edge = { 0.25, 0.25, 0.25, 1 } },
		detail = { bg = { 0.09, 0.09, 0.10, 1 }, edge = { 0.35, 0.35, 0.35, 1 } },
		menu = { bg = { 0.08, 0.08, 0.08, 1 }, edge = { 0.35, 0.65, 1, 1 } },
		sel = { 0.77, 0.12, 0.23, 0.35 },
		line = { 0.35, 0.65, 1 }, mark = { 1, 0.82, 0 },
	},
	classic = {
		win = { bg = { 0.11, 0.09, 0.07, 0.98 }, edge = { 0.85, 0.72, 0.45, 1 } },
		panel = { bg = { 0.04, 0.03, 0.02, 0.60 }, edge = { 0.60, 0.56, 0.50, 1 } },
		edit = { bg = { 0, 0, 0, 0.60 }, edge = { 0.60, 0.56, 0.50, 1 } },
		detail = { bg = { 0.13, 0.10, 0.07, 1 }, edge = { 0.70, 0.62, 0.45, 1 } },
		menu = { bg = { 0.10, 0.08, 0.05, 1 }, edge = { 1, 0.82, 0, 1 } },
		sel = { 1, 0.82, 0, 0.22 },
		line = { 1, 0.82, 0 }, mark = { 1, 1, 1 },
	},
	-- nachgebaut nach OneForAll: fast schwarz, braun goldene Linien, goldene Schrift
	ofa = {
		win = { bg = { 0.045, 0.045, 0.055, 0.96 }, edge = { 0.50, 0.42, 0.30, 0.85 } },
		panel = { bg = { 0.035, 0.038, 0.048, 0.92 }, edge = { 0.28, 0.25, 0.20, 0.90 } },
		edit = { bg = { 0.02, 0.02, 0.03, 0.85 }, edge = { 0.40, 0.32, 0.20, 0.70 } },
		detail = { bg = { 0.060, 0.062, 0.074, 0.97 }, edge = { 0.55, 0.42, 0.20, 0.95 } },
		menu = { bg = { 0.06, 0.05, 0.04, 0.98 }, edge = { 0.80, 0.60, 0.24, 0.95 } },
		sel = { 0.90, 0.66, 0.22, 0.20 },
		line = { 0.96, 0.78, 0.34 }, mark = { 1, 1, 1 },
		btn = { bg = { 0.075, 0.065, 0.050, 0.98 }, edge = { 0.72, 0.50, 0.16, 0.72 }, text = { 0.96, 0.78, 0.34 },
			dim = { 0.72, 0.60, 0.36 }, onBg = { 0.22, 0.155, 0.055, 0.98 }, onEdge = { 1, 0.80, 0.34, 1 }, onText = { 1, 0.93, 0.66 } },
	},
	elvBtn = { bg = { 0.12, 0.12, 0.12, 0.95 }, edge = { 0.3, 0.3, 0.3, 1 }, text = { 0.9, 0.9, 0.9 },
		dim = { 0.65, 0.65, 0.65 }, onBg = { 0.77, 0.12, 0.23, 0.95 }, onEdge = { 1, 0.4, 0.45, 1 }, onText = { 1, 1, 1 } },
}
-- liegt das Fenster in OneForAll, gilt dort automatisch dessen Aussehen
local docked
local function ofaAPI()
	local api = _G.OneForAll_API
	return type(api) == "table" and (tonumber(api.version) or 0) >= 1 and api or nil
end
NS.OneForAll = ofaAPI
-- in OneForAll anzeigen ist an, solange man es nicht selbst ausschaltet
local function hostOn() return NS.gdb ~= nil and NS.gdb.host ~= false end
function NS.Theme()
	local t = NS.gdb and NS.gdb.theme
	if t == "classic" or t == "elvui" or t == "ofa" then return t end
	-- ohne Auswahl: in OneForAll dessen Aussehen, sonst wer ElvUI hat das flache
	if hostOn() and ofaAPI() then return "ofa" end
	return _G.ElvUI and "elvui" or "classic"
end
local function selColor()
	local c = LOOK[NS.Theme()].sel
	return c[1], c[2], c[3], c[4]
end

-- Farben fuer Kurven: die Linie und der Strich unter der Maus
function NS.LineColor()
	local l = LOOK[NS.Theme()]
	return l.line, l.mark
end

local styled = {}
local function paintFrame(f)
	local th = NS.Theme()
	local kind = f.lookKind
	if f.noBackdrop and f.noBackdrop() then
		f:SetBackdrop(nil)
		return
	elseif th == "classic" then
		f:SetBackdrop((kind == "edit" or kind == "bar") and ROUND_S or ROUND)
	else
		f:SetBackdrop(FLAT)
	end
	local c = LOOK[th][kind]
	if c then
		f:SetBackdropColor(c.bg[1], c.bg[2], c.bg[3], c.bg[4])
		f:SetBackdropBorderColor(c.edge[1], c.edge[2], c.edge[3], c.edge[4])
	end
end
local function skin(f, kind)
	f.lookKind = kind or "win"
	f.paint = paintFrame
	styled[#styled + 1] = f
	paintFrame(f)
end
NS.Skin = skin

-- Knopf fuer beide Aussehen. dim = Auswahlknopf (Reiter, Sprache usw), der nicht gewaehlte ist dunkler
local function paintButton(b)
	local classic = NS.Theme() == "classic"
	local active = b.isActive
	for _, t in ipairs(b.tpl) do t:SetAlpha(classic and 1 or 0) end
	b.flatHl:SetAlpha(classic and 0 or 1)
	if classic then
		b:SetBackdrop(nil)
		local v = (b.dim and not active) and 0.55 or 1
		for _, t in ipairs(b.tpl) do t:SetVertexColor(v, v, v) end
		b.t:SetFontObject(b.small and "GameFontNormalSmall" or "GameFontNormal")
		if active then
			b:LockHighlight()
			b.t:SetTextColor(1, 1, 1)
		else
			b:UnlockHighlight()
			if b.dim then b.t:SetTextColor(0.80, 0.66, 0.10) else b.t:SetTextColor(1, 0.82, 0) end
		end
	else
		b:UnlockHighlight()
		b:SetBackdrop(FLAT)
		local c = LOOK[NS.Theme()].btn or LOOK.elvBtn
		b.t:SetFontObject("GameFontHighlightSmall")
		local bg, edge, text
		if active then
			bg, edge, text = c.onBg, c.onEdge, c.onText
		else
			bg, edge, text = c.bg, c.edge, b.dim and c.dim or c.text
		end
		b:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
		b:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4])
		b.t:SetTextColor(text[1], text[2], text[3])
	end
end
local function setActive(b, active)
	b.isActive = active and true or false
	paintButton(b)
end
function NS.MakeButton(parent, w, h, dim)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate,BackdropTemplate")
	b:SetSize(w, h or 22)
	-- die Bilder der Vorlage merken, im flachen Aussehen werden sie unsichtbar
	b.tpl = {}
	local regions = { b:GetRegions() }
	for i = 1, #regions do
		local r = regions[i]
		if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "Texture" then b.tpl[#b.tpl + 1] = r end
	end
	b.flatHl = b:CreateTexture(nil, "HIGHLIGHT")
	b.flatHl:SetAllPoints()
	b.flatHl:SetColorTexture(1, 1, 1, 0.10)
	b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.t:SetPoint("CENTER")
	local fs, fsSet = b.t, b.t.SetText
	b.SetText = function(_, text) fsSet(fs, text) end
	b:HookScript("OnMouseDown", function(self) self.t:SetPoint("CENTER", 1, -1) end)
	b:HookScript("OnMouseUp", function(self) self.t:SetPoint("CENTER", 0, 0) end)
	b.dim = dim
	b.small = dim or (h or 22) < 22
	b.SetActive = setActive
	b.paint = paintButton
	styled[#styled + 1] = b
	paintButton(b)
	return b
end
-- zu langer Text im Knopf wird mit "..." gekuerzt statt ueber den Rand zu laufen
function NS.FitText(b)
	local fs = b.t
	if not fs then return end
	fs:SetWordWrap(false)
	local function fit()
		local w = b:GetWidth()
		if type(w) == "number" and w > 20 then fs:SetWidth(w - 10) end
	end
	local set = b.SetText
	b.SetText = function(self, text)
		fit()
		set(self, text)
	end
	b:HookScript("OnSizeChanged", fit)
	fit()
end
function NS.MakeToggle(parent, w, h)
	return NS.MakeButton(parent, w, h, true)
end

-- Schliessen Knopf: classic das rote X vom Spiel, elvui ein schlichtes x
local function paintClose(b)
	local classic = NS.Theme() == "classic"
	for _, t in ipairs(b.tpl) do t:SetAlpha(classic and 1 or 0) end
	b.t:SetShown(not classic)
end
function NS.MakeClose(parent)
	local b = CreateFrame("Button", nil, parent, "UIPanelCloseButton")
	b.tpl = {}
	local regions = { b:GetRegions() }
	for i = 1, #regions do
		local r = regions[i]
		if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "Texture" then b.tpl[#b.tpl + 1] = r end
	end
	b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	b.t:SetPoint("CENTER", 0, 1)
	b.t:SetText("x")
	b.t:SetTextColor(0.8, 0.8, 0.8)
	b:HookScript("OnEnter", function(self) self.t:SetTextColor(1, 0.3, 0.3) end)
	b:HookScript("OnLeave", function(self) self.t:SetTextColor(0.8, 0.8, 0.8) end)
	b.paint = paintClose
	styled[#styled + 1] = b
	paintClose(b)
	return b
end

local appliedTheme
local function applyTheme()
	appliedTheme = NS.Theme()
	for i = 1, #styled do styled[i]:paint() end
end

local function classColor(class)
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end
local function classHex(class)
	local r, g, b = classColor(class)
	return ("|cff%02x%02x%02x"):format(math.floor(r * 255), math.floor(g * 255), math.floor(b * 255))
end

local function panel(parent, kind)
	local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	skin(f, kind or "panel")
	return f
end
NS.Panel = panel

local function tip(frame, textFn)
	frame:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(type(textFn) == "function" and textFn() or textFn, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
NS.Tip = tip

-- Liste mit Zeilen: Icon, Text links, Text rechts, auf Wunsch zweite Zeile. Breite folgt dem Rahmen.
local function makeList(parent, rowH, twoLine)
	local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", 4, -4)
	sf:SetPoint("BOTTOMRIGHT", -26, 4)
	-- der Balken verschwindet, wenn alles reinpasst
	sf.scrollBarHideable = true
	local content = CreateFrame("Frame", nil, sf)
	content:SetSize(100, 10)
	sf:SetScrollChild(content)
	local list = { rows = {}, sf = sf, h = {}, n = 0 }
	local empty = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	empty:SetPoint("TOPLEFT", 10, -10)
	empty:SetPoint("RIGHT", -30, 0)
	empty:SetJustifyH("LEFT")
	-- nur die Zeilen im sichtbaren Bereich (mit Puffer) bekommen ein Element. Die Hoehe jeder Zeile wird gemerkt,
	-- unbekannte zaehlen mit der Standardhoehe. So bleibt es auch bei 500 Rezepten fluessig
	local pool, used = {}, {}
	-- sichtbare Zeilen, fuer den Rundgang (Maus zu einer Zeile fahren)
	list.used = used
	local function newRow()
		local r
		r = CreateFrame("Button", nil, content)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r.sel = r:CreateTexture(nil, "BACKGROUND")
		r.sel:SetAllPoints()
		r.sel:SetColorTexture(selColor())
		local hl = r:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 1, 1, 0.08)
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.right:SetJustifyH("RIGHT")
		r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.text:SetJustifyH("LEFT")
		r.text:SetWordWrap(false)
		r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		r.sub:SetJustifyH("LEFT")
		r.sub:SetWordWrap(false)
		r.price = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.price:SetJustifyH("RIGHT")
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		return r
	end
	local BUFFER = 150
	local width = 100
	local function render()
		local n, fill = list.n, list.fill
		local top = sf:GetVerticalScroll()
		local viewH = sf:GetHeight()
		if type(top) ~= "number" then top = 0 end
		-- Groesse noch unbekannt: lieber alles zeichnen
		if type(viewH) ~= "number" or viewH < 10 then viewH = 100000 end
		local lo, hi = top - BUFFER, top + viewH + BUFFER
		for _, r in pairs(used) do r:Hide() pool[#pool + 1] = r end
		wipe(used)
		local y, changed = 0, false
		for i = 1, n do
			local hh = list.h[i] or rowH
			if fill and y + hh >= lo and y <= hi then
				local r = table.remove(pool) or newRow()
				r.sel:Hide()
				r.sel:SetColorTexture(selColor())
				r.right:SetText("")
				r.sub:SetText("")
				r.price:SetText("")
				r.icon:Show()
				r.icon:SetDesaturated(false)
				r.icon:SetAlpha(1)
				r.hasIcon = true
				r.h, r.two, r.indent, r.rightPad = rowH, twoLine, 0, 0
				r.kzLinked = nil
				if r.pb then
					for _, b in ipairs(r.pb) do b:Hide() end
				end
				if r.xb then
					for _, b in pairs(r.xb) do
						if type(b) == "table" and b.Hide then b:Hide() end
					end
				end
				r:SetScript("OnEnter", nil)
				r:SetScript("OnClick", nil)
				fill(r, i)
				if r.h ~= hh then
					list.h[i] = r.h
					hh = r.h
					changed = true
				end
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", r.indent, -y)
				r:SetSize(width - r.indent, r.h)
				local isz = math.min(r.h - 4, 26)
				r.icon:ClearAllPoints()
				r.icon:SetPoint("LEFT", 2, 0)
				r.icon:SetSize(isz, isz)
				local left = r.hasIcon and (isz + 7) or 6
				r.icon:SetShown(r.hasIcon)
				r.text:ClearAllPoints()
				r.sub:ClearAllPoints()
				r.right:ClearAllPoints()
				r.price:ClearAllPoints()
				if r.two then
					-- oben rechts der Bestand, unten rechts der Preis
					r.right:SetPoint("TOPRIGHT", -4 - (r.rightPad or 0), -3)
					r.price:SetPoint("BOTTOMRIGHT", -4 - (r.rightPad or 0), 3)
					r.text:SetPoint("TOPLEFT", left, -3)
					r.text:SetPoint("RIGHT", r.right, "LEFT", -4, 0)
					r.sub:SetPoint("BOTTOMLEFT", left, 3)
					r.sub:SetPoint("RIGHT", r.price, "LEFT", -4, 0)
				else
					r.right:SetPoint("RIGHT", -4 - (r.rightPad or 0), 0)
					r.price:SetPoint("RIGHT", -4, 0)
					r.text:SetPoint("LEFT", left, 0)
					r.text:SetPoint("RIGHT", r.right, "LEFT", -4, 0)
				end
				r:Show()
				-- abgeschnittener Text ohne eigenen Tooltip: ganzer Text beim Drueberfahren
				if not r:GetScript("OnEnter") and r.text.IsTruncated and r.text:IsTruncated() then
					r:SetScript("OnEnter", function(self)
						GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
						GameTooltip:AddLine(self.text:GetText() or "", 1, 1, 1, true)
						local sub = self.sub:GetText()
						if sub and sub ~= "" then GameTooltip:AddLine(sub, 0.7, 0.7, 0.7, true) end
						GameTooltip:Show()
					end)
				end
				used[i] = r
			end
			y = y + hh
		end
		content:SetHeight(math.max(1, y))
		if sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end
		return y, changed
	end
	function list:Set(n, fill, emptyText)
		width = math.max(60, (parent:GetWidth() or 100) - 32)
		content:SetWidth(width)
		-- andere Anzahl: gemerkte Hoehen gelten nicht mehr
		if n ~= self.n then wipe(self.h) end
		self.n, self.fill = n, fill
		local y, changed = render()
		-- hat sich eine Hoehe geaendert, stimmen die Positionen darunter nicht: einmal nachziehen
		if changed then y = render() end
		empty:SetText(n == 0 and (emptyText or "") or "")
		local bar = sf.ScrollBar
		local h = sf:GetHeight() or 0
		if bar and h > 0 then
			local fits = y <= h + 1
			bar:SetShown(not fits)
			if fits then sf:SetVerticalScroll(0) end
		end
	end
	-- beim Scrollen die neu sichtbaren Zeilen fuellen
	sf:HookScript("OnVerticalScroll", function()
		if list.fill and list.n > 0 then
			local _, changed = render()
			if changed then render() end
		end
	end)
	-- ganz nach oben, zb wenn eine andere Ansicht in die gleiche Liste kommt
	function list:ScrollTop()
		sf:SetVerticalScroll(0)
	end
	function list:SetTop(off)
		sf:SetPoint("TOPLEFT", 4, -4 - off)
		empty:SetPoint("TOPLEFT", 10, -10 - off)
	end
	function list:Shown(show)
		sf:SetShown(show)
		empty:SetShown(show)
	end
	return list
end
NS.MakeList = makeList

-- Eingabefeld mit kleinem x zum Leeren
local edits = {}
local function editBox(parent, width, withClear)
	local bg = panel(parent, "edit")
	bg:SetSize(width, 20)
	local e = CreateFrame("EditBox", nil, bg)
	e:SetPoint("TOPLEFT", 5, 0)
	e:SetPoint("BOTTOMRIGHT", withClear and -18 or -5, 0)
	e:SetFontObject("ChatFontSmall")
	e:SetAutoFocus(false)
	edits[#edits + 1] = e
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnEnterPressed", e.ClearFocus)
	if withClear then
		local x = CreateFrame("Button", nil, bg)
		x:SetSize(16, 18)
		x:SetPoint("RIGHT", -1, 0)
		x.t = x:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		x.t:SetPoint("CENTER", 0, 0)
		x.t:SetText("x")
		x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.3, 0.3) end)
		x:SetScript("OnLeave", function(self) self.t:SetTextColor(0.5, 0.5, 0.5) end)
		x:SetScript("OnClick", function()
			e:SetText("")
			e:ClearFocus()
		end)
		x:Hide()
		e.clear = x
	end
	return bg, e
end
NS.EditBox = editBox

local function duration(sec)
	sec = math.max(0, sec)
	local d = math.floor(sec / 86400)
	local h = math.floor((sec % 86400) / 3600)
	local m = math.floor((sec % 3600) / 60)
	if d > 0 then return d .. L.DAY .. " " .. h .. L.HOUR end
	if h > 0 then return h .. L.HOUR .. " " .. m .. L.MIN end
	return math.max(1, m) .. " " .. L.MIN
end

NS.SelColor, NS.Edits, NS.ClassColor, NS.ClassHex, NS.Duration = selColor, edits, classColor, classHex, duration

------------------------------------------------------------
-- Fenster
------------------------------------------------------------
local win = CreateFrame("Frame", "KeineZeitGPMain", UIParent, "BackdropTemplate")
win:SetSize(DEF_W, DEF_H)
win:SetPoint("CENTER", 0, 0)
win:SetFrameStrata("HIGH")
win:SetClampedToScreen(true)
win:SetMovable(true)
win:EnableMouse(true)
win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", win.StartMoving)
win:SetScript("OnDragStop", win.StopMovingOrSizing)
win:Hide()
win.noBackdrop = function() return docked ~= nil end
skin(win)
tinsert(UISpecialFrames, "KeineZeitGPMain")
pcall(win.SetResizable, win, true)
if win.SetResizeBounds then
	pcall(win.SetResizeBounds, win, MIN_W, MIN_H, 1600, 1100)
elseif win.SetMinResize then
	pcall(win.SetMinResize, win, MIN_W, MIN_H)
end

-- Banner der Gilde oben links, das Bild liegt oben in einer 1024 x 512 Datei
local BANNER = "Interface\\AddOns\\KeineZeitGuild\\Media\\banner.png"
local BANNER_V = 358 / 512
NS.BANNER, NS.BANNER_V = BANNER, BANNER_V
local logo = win:CreateTexture(nil, "ARTWORK")
logo:SetSize(143, 50)
logo:SetPoint("TOPLEFT", 8, -2)
logo:SetTexture(BANNER)
logo:SetTexCoord(0, 1, 0, BANNER_V)
local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("LEFT", logo, "RIGHT", 8, 0)

local close = NS.MakeClose(win)
-- etwas hoeher und kleiner: darunter hat oben rechts das ? der Teile Platz
close:SetSize(24, 24)
close:SetPoint("TOPRIGHT", 2, 6)
close:SetHitRectInsets(0, 0, 0, 6)

-- Klappfenster (Filter, Menues): alle gleich gebaut. Fester dunkler Grund, damit nichts durchscheint,
-- und immer ueber dem Fenster, auch wenn es in OneForAll liegt
local popups = {}
-- ueber allem, auch ueber OneForAll, und nicht mit dem Fenster mitwandern
local function front(f)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	if f.SetFixedFrameStrata then pcall(f.SetFixedFrameStrata, f, true) end
	f:SetFrameLevel(50)
end
function NS.Popup(f)
	front(f)
	f:SetToplevel(true)
	f:EnableMouse(true)
	if not f.solidBack then
		f.solidBack = f:CreateTexture(nil, "BACKGROUND", nil, -8)
		f.solidBack:SetPoint("TOPLEFT", 2, -2)
		f.solidBack:SetPoint("BOTTOMRIGHT", -2, 2)
		f.solidBack:SetColorTexture(0.04, 0.04, 0.05, 1)
	end
	f:HookScript("OnShow", function(self)
		-- gerade durch Klick daneben zu gegangen (zb Klick auf den eigenen Knopf): zu lassen
		if GetTime() - (self.closedAt or -10) < 0.3 then
			self:Hide()
			return
		end
		front(self)
		self:Raise()
	end)
	-- Escape schliesst, alle anderen Tasten gehen normal ans Spiel
	if f.EnableKeyboard and f.SetPropagateKeyboardInput then
		pcall(f.EnableKeyboard, f, true)
		f:SetScript("OnKeyDown", function(self, key)
			if key == "ESCAPE" then
				pcall(self.SetPropagateKeyboardInput, self, false)
				self:Hide()
			else
				pcall(self.SetPropagateKeyboardInput, self, true)
			end
		end)
	end
	popups[#popups + 1] = f
	return f
end
-- Klick irgendwo daneben schliesst offene Popups
local clickEv = CreateFrame("Frame")
pcall(clickEv.RegisterEvent, clickEv, "GLOBAL_MOUSE_DOWN")
clickEv:SetScript("OnEvent", function()
	for _, f in ipairs(popups) do
		if f:IsShown() and not f:IsMouseOver() then
			f.closedAt = GetTime()
			f:Hide()
		end
	end
end)
local function popupsFront()
	for _, f in ipairs(popups) do front(f) end
end

-- Gilden Auswahl rechts vom Titel, nur wenn man Chars in mehreren Gilden hat
local guildBtn = NS.MakeButton(win, 200, 22)
guildBtn:SetPoint("LEFT", title, "RIGHT", 24, 0)
guildBtn:Hide()
local guildMenu = CreateFrame("Frame", "KeineZeitGuildViewMenu", win, "BackdropTemplate")
skin(guildMenu, "menu")
NS.Popup(guildMenu)
guildMenu:Hide()
local gmRows = {}
local function drawGuildMenu()
	local list, cur, view = NS.KnownGuilds(), NS.CurGuild(), NS.ViewGuild()
	guildMenu:SetSize(220, 12 + #list * 22)
	for i, g in ipairs(list) do
		local b = gmRows[i]
		if not b then
			b = NS.MakeButton(guildMenu, 208, 20, true)
			b:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 22)
			gmRows[i] = b
		end
		b:SetText(NS.GuildLabel(g) .. (g == cur and ("  " .. L.GUILD_NOW) or ""))
		b:SetActive(g == view)
		b:SetScript("OnClick", function()
			guildMenu:Hide()
			NS.SetViewGuild(g)
		end)
		b:Show()
	end
	for i = #list + 1, #gmRows do gmRows[i]:Hide() end
end
guildBtn:SetScript("OnClick", function()
	if guildMenu:IsShown() then guildMenu:Hide() return end
	guildMenu:ClearAllPoints()
	guildMenu:SetPoint("TOPLEFT", guildBtn, "BOTTOMLEFT", 0, -2)
	drawGuildMenu()
	guildMenu:Show()
end)
win:HookScript("OnHide", function() guildMenu:Hide() end)
tip(guildBtn, function() return L.GUILD_VIEW_TIP end)


local shell = { module = nil, cur = nil }
local refresh

-- der Knopf Einstellungen gehoert immer zum gerade gewaehlten Teil
local setBtn = NS.MakeButton(win, 120, 22)
-- fuer den Rundgang (Test Addon)
NS.GuildBtn, NS.SetBtn = guildBtn, setBtn
setBtn:SetPoint("TOPRIGHT", -34, -15)
setBtn:SetScript("OnClick", function()
	local m = shell.cur
	if m and m.settings then m.settings() end
	refresh()
end)
NS.SettingsButton = setBtn

-- Leiste links: ein viereckiges Bild pro Teil. Allgemeines steht unten
local rail = panel(win)
rail:SetPoint("TOPLEFT", 8, -54)
-- unten bleibt Platz fuer die Version
rail:SetPoint("BOTTOMLEFT", 8, 22)
rail:SetWidth(RAIL - 4)
local modules, modButtons = {}, {}
local function modName(m)
	return type(m.name) == "function" and m.name() or tostring(m.name or m.key)
end
local function drawRail()
	local top, bottom = 0, 0
	for i, m in ipairs(modules) do
		local b = modButtons[i]
		if not b then
			b = CreateFrame("Button", nil, rail)
			b:SetSize(36, 36)
			b.edge = b:CreateTexture(nil, "BACKGROUND")
			b.edge:SetAllPoints()
			b.icon = b:CreateTexture(nil, "ARTWORK")
			b.icon:SetPoint("TOPLEFT", 2, -2)
			b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
			b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			local hl = b:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(1, 1, 1, 0.15)
			b:SetScript("OnLeave", function() GameTooltip:Hide() end)
			modButtons[i] = b
		end
		b:ClearAllPoints()
		if m.bottom then
			b:SetPoint("BOTTOM", 0, 4 + bottom * 40)
			bottom = bottom + 1
		else
			b:SetPoint("TOP", 0, -4 - top * 40)
			top = top + 1
		end
		b.icon:SetTexture(m.icon)
		-- der gewaehlte Teil hat einen farbigen Rand: gold bei classic, rot bei elvui
		if shell.cur == m then
			local r, g, bl = selColor()
			b.edge:SetColorTexture(r, g, bl, 1)
		else
			b.edge:SetColorTexture(0.25, 0.25, 0.25, 1)
		end
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(modName(m), 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnClick", function()
			shell.module = m.key
			refresh()
		end)
		b:Show()
	end
end

-- Knopf eines Teils in der Leiste (fuer die Einfuehrungen)
function NS.RailButton(key)
	for i, m in ipairs(modules) do
		if m.key == key then return modButtons[i] end
	end
end

-- Ein Teil traegt sich ein:
-- key      eindeutiger Name
-- icon     viereckiges Bild fuer die Leiste
-- name     Text oder Funktion, die den Text liefert
-- order    Platz in der Leiste, kleiner steht weiter oben
-- frame    Seite des Teils, das Fenster setzt sie rechts neben die Leiste (oder der Teil zeichnet selbst)
-- refresh  wird aufgerufen, wenn der Teil gewaehlt ist und neu gezeichnet werden soll
-- hide     wird aufgerufen, wenn ein anderer Teil gewaehlt ist
-- settings Funktion fuer den Knopf Einstellungen, settingsOn sagt, ob sie gerade offen sind
function NS.AddModule(m)
	if type(m) ~= "table" or not m.key then return end
	for _, o in ipairs(modules) do
		if o.key == m.key then return end
	end
	if m.frame then
		m.frame:SetParent(win)
		m.frame:ClearAllPoints()
		-- oben rechts Platz fuer das ? und darunter den Knopf der Einfuehrung
		m.frame:SetPoint("TOPLEFT", win, "TOPLEFT", LEFT, -68)
		m.frame:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -8, 8)
		m.frame:Hide()
	end
	modules[#modules + 1] = m
	m.seq = #modules
	table.sort(modules, function(a, b)
		local oa, ob = (a.bottom and 1000 or 0) + (a.order or 50), (b.bottom and 1000 or 0) + (b.order or 50)
		if oa ~= ob then return oa < ob end
		return a.seq < b.seq
	end)
	if refresh and win:IsShown() then refresh() end
end
function NS.SelectModule(key) shell.module = key end
function NS.CurrentModule() return shell.cur and shell.cur.key or shell.module end
NS.Window = win
NS.Open = function(key)
	if key then shell.module = key end
	-- ist das eigene Fenster schon offen, bleibt es dort (nicht nach OneForAll springen)
	if NS.Hosted() and not (win:IsShown() and not docked) then
		-- Teile ohne Karte (Allgemein) laufen im eigenen Fenster
		if NS.HasCard(shell.module) then
			NS.OpenInOFA(shell.module)
		else
			NS.OpenOwn()
		end
		return
	end
	win:Show()
	if refresh then refresh() end
end

local grip = CreateFrame("Button", nil, win)
grip:SetSize(16, 16)
grip:SetPoint("BOTTOMRIGHT", -2, 2)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
grip:SetScript("OnMouseDown", function() pcall(win.StartSizing, win, "BOTTOMRIGHT") end)
grip:SetScript("OnMouseUp", function()
	win:StopMovingOrSizing()
	if NS.gdb then NS.gdb.w, NS.gdb.h = math.floor(win:GetWidth()), math.floor(win:GetHeight()) end
	refresh()
end)

refresh = function()
	if not win:IsShown() then return end
	-- in OneForAll ist die Leiste links weg, die Karten von OneForAll uebernehmen das
	rail:SetShown(docked == nil)
	if appliedTheme ~= NS.Theme() then applyTheme() end
	local cur
	for _, m in ipairs(modules) do
		if m.key == shell.module then cur = m end
	end
	-- nichts gewaehlt oder der Teil fehlt: der oberste in der Leiste
	cur = cur or modules[1]
	shell.cur = cur
	for _, m in ipairs(modules) do
		if m.frame then m.frame:SetShown(m == cur) end
		if m ~= cur and m.hide then m.hide() end
	end
	-- der Banner sagt schon, wer wir sind, daneben nur der Teil
	title:SetText(cur and modName(cur) or L.TITLE)
	local guilds = NS.KnownGuilds()
	-- immer da, sobald man eine Gilde kennt
	guildBtn:SetShown(#guilds > 0)
	if #guilds > 0 then
		local v = NS.ViewGuild()
		guildBtn:SetText(L.GUILD_VIEW:format(v and NS.GuildLabel(v) or "?"))
		-- eine andere Gilde als die aktuelle anschauen: Knopf leuchtet
		guildBtn:SetActive(v ~= NS.CurGuild())
	end
	setBtn:SetText(L.SETTINGS)
	setBtn:SetShown(cur ~= nil and cur.settings ~= nil)
	setBtn:SetActive(cur ~= nil and cur.settingsOn ~= nil and cur.settingsOn() or false)
	drawRail()
	if cur and cur.refresh then cur.refresh() end
end
NS.Refresh = refresh

function NS.ApplyWindow()
	local o = NS.gdb or {}
	if docked then
		refresh()
		return
	end
	win:SetScale(o.scale or 1)
	win:SetSize(math.max(MIN_W, o.w or DEF_W), math.max(MIN_H, o.h or DEF_H))
	refresh()
end
function NS.ResetWindow()
	local o = NS.gdb or {}
	o.scale, o.w, o.h = nil, nil, nil
	win:ClearAllPoints()
	win:SetPoint("CENTER", 0, 0)
	NS.ApplyWindow()
end
win:SetScript("OnShow", function() NS.ApplyWindow() end)
-- Restzeiten und aehnliches laufen weiter, darum jede halbe Minute neu zeichnen
local tick = 0
win:SetScript("OnUpdate", function(_, elapsed)
	tick = tick + elapsed
	if tick > 30 then
		tick = 0
		refresh()
	end
end)
NS.OnChange(function() refresh() end)

NS.MainWin = win
NS.MAIN_TOP, NS.MAIN_BOTTOM, NS.MAIN_LEFT = 54, BOTTOM, LEFT
function NS.MainShown() return win:IsShown() end

------------------------------------------------------------
-- OneForAll: auf Wunsch laeuft alles im Fenster von OneForAll, eine Karte pro Teil im Reiter Plugins
------------------------------------------------------------
------------------------------------------------------------
-- Shift Klick (Chat, Suche im AH) und Strg Klick (Anprobe) auf alles, was in unseren Fenstern einen
-- Item Tooltip zeigt. Gemerkt wird, welches Item der Tooltip gerade zeigt, beim Klick wird es verlinkt.
-- Zeilen mit eigenem Shift Klick setzen r.kzLinked, dann macht das hier nichts
------------------------------------------------------------
local function ourFrame(f)
	for _ = 1, 16 do
		if not f then return false end
		if f == win or f == _G.KeineZeitCSShop or f == _G.KeineZeitCSWin or f == _G.KeineZeitGuildNews or f == _G.KeineZeitGPShop then return true end
		f = f.GetParent and f:GetParent()
	end
	return false
end
local function itemLink(v)
	if type(v) == "string" then return v end
	if type(v) ~= "number" then return nil end
	local _, link = NS.Call("C_Item.GetItemInfo", v)
	if type(link) ~= "string" then _, link = NS.Call("GetItemInfo", v) end
	return (type(link) == "string" and not NS.Secret(link)) and link or nil
end
local function linkClick(self)
	if self.kzLinked or not self.kzLink or not IsModifiedClick() then return end
	local l = itemLink(self.kzLink)
	if not l then return end
	if l:find("|Hitem:") and HandleModifiedItemClick then
		HandleModifiedItemClick(l)
	elseif IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
		ChatEdit_InsertLink(l)
	end
end
local function remember(tt, v)
	local o = tt.GetOwner and tt:GetOwner()
	if not o or NS.Secret(v) or not ourFrame(o) then return end
	o.kzLink = v
	if not o.kzLinkHook and o.HookScript then
		o.kzLinkHook = true
		o:HookScript("OnMouseDown", linkClick)
	end
end
if GameTooltip and hooksecurefunc then
	-- neuer Tooltip: altes Item vergessen (Zeilen werden wiederverwendet)
	hooksecurefunc(GameTooltip, "SetOwner", function(_, owner) if owner then owner.kzLink = nil end end)
	hooksecurefunc(GameTooltip, "SetItemByID", function(tt, id) remember(tt, id) end)
	hooksecurefunc(GameTooltip, "SetHyperlink", function(tt, link) remember(tt, link) end)
	if GameTooltip.SetSpellByID then
		hooksecurefunc(GameTooltip, "SetSpellByID", function(tt, id)
			local l = NS.Call("C_Spell.GetSpellLink", id) or NS.Call("GetSpellLink", id)
			if type(l) == "string" then remember(tt, l) end
		end)
	end
end

local cards = {}
-- in OneForAll: unsere Version unten rechts neben der Version von OneForAll (ausserhalb vom eigenen Bereich)
-- im eigenen Fenster klein unter der Leiste links
local verText = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
verText:Hide()
-- die Versionsanzeige von OneForAll suchen, damit unsere genau auf gleicher Hoehe daneben steht
local function ofaVersion(p)
	local top = p
	for _ = 1, 8 do
		local par = top.GetParent and top:GetParent()
		if not par or par == UIParent then break end
		top = par
	end
	local function scan(f, depth)
		for _, r in ipairs({ f:GetRegions() }) do
			if r ~= verText and r.GetObjectType and r:GetObjectType() == "FontString" then
				local t = r:GetText()
				if type(t) == "string" and not NS.Secret(t) and t:find("Version") and t:find("%d+%.%d+") then return r end
			end
		end
		if depth > 0 then
			for _, c in ipairs({ f:GetChildren() }) do
				if c ~= win then
					local hit = scan(c, depth - 1)
					if hit then return hit end
				end
			end
		end
	end
	local ok, hit = pcall(scan, top, 4)
	return ok and hit or nil
end
local function showVersion(hosted)
	verText:ClearAllPoints()
	if hosted and docked then
		verText:SetText("Keine Zeit Guild " .. tostring(NS.VERSION or ""))
		local v = ofaVersion(docked)
		if v then
			verText:SetPoint("RIGHT", v, "LEFT", -24, 0)
		else
			verText:SetPoint("TOPRIGHT", win, "BOTTOMRIGHT", -140, -4)
		end
	else
		verText:SetText(tostring(NS.VERSION or ""))
		verText:SetPoint("TOP", rail, "BOTTOM", 0, -4)
	end
	verText:Show()
end
-- eigenes Fenster: Version beim Oeffnen setzen (auch wenn nie angedockt war)
win:HookScript("OnShow", function() if not docked then showVersion(false) end end)
function NS.Hosted()
	return (hostOn() and ofaAPI() and next(cards) ~= nil) and true or false
end
function NS.HasCard(key) return key ~= nil and cards[key] == true end
local function cardKey(key) return "keinezeit_" .. (tostring(key):gsub("[^%w_]", "_")) end
local function dock(p, key)
	docked = p
	win:SetParent(p)
	win:SetScale(1)
	win:ClearAllPoints()
	-- die Inhalte beginnen bei LEFT, die leere Leiste ragt nach links hinaus und nimmt keine Klicks
	win:SetPoint("TOPLEFT", p, "TOPLEFT", 8 - LEFT, 8)
	win:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 0)
	win:SetFrameStrata(p:GetFrameStrata())
	popupsFront()
	win:SetFrameLevel(p:GetFrameLevel() + 2)
	win:EnableMouse(false)
	win:SetMovable(false)
	-- Banner auch in OneForAll, dort beginnt er buendig mit dem Inhalt
	logo:ClearAllPoints()
	logo:SetPoint("TOPLEFT", win, "TOPLEFT", LEFT, -2)
	close:Hide()
	grip:Hide()
	for i = #UISpecialFrames, 1, -1 do
		if UISpecialFrames[i] == "KeineZeitGPMain" then table.remove(UISpecialFrames, i) end
	end
	shell.module = key
	applyTheme()
	showVersion(true)
	win:Show()
	refresh()
	-- OneForAll setzt seine Versionszeile manchmal erst etwas spaeter
	C_Timer.After(0.3, function() if docked then showVersion(true) end end)
end
function NS.OpenInOFA(key)
	local api = ofaAPI()
	if not api then return end
	local m = key and cards[key] and key or nil
	if not m then
		-- ohne passende Karte die erste nehmen
		for _, mm in ipairs(modules) do
			if cards[mm.key] then m = mm.key break end
		end
	end
	if m then api.OpenPanel(cardKey(m)) end
end
function NS.ToggleMain()
	if NS.Hosted() then
		local api = ofaAPI()
		if win:IsShown() and docked and api.IsWindowShown() then
			api.ToggleWindow()
		else
			NS.OpenInOFA(shell.module)
		end
		return
	end
	win:SetShown(not win:IsShown())
end
-- eigenes Fenster, auch wenn OneForAll eingestellt ist: der Minimap Knopf bleibt so immer ein Rueckweg
local function undock()
	if not docked then return end
	local api = ofaAPI()
	local p = docked
	docked = nil
	-- OneForAll zeigt sonst eine leere Seite
	if api and p:IsShown() and api.IsWindowShown() then api.ToggleWindow() end
	win:SetParent(UIParent)
	win:ClearAllPoints()
	win:SetPoint("CENTER", 0, 0)
	win:SetFrameStrata("HIGH")
	popupsFront()
	win:EnableMouse(true)
	win:SetMovable(true)
	logo:ClearAllPoints()
	logo:SetPoint("TOPLEFT", 8, -2)
	close:Show()
	grip:Show()
	showVersion(false)
	tinsert(UISpecialFrames, "KeineZeitGPMain")
	applyTheme()
end
function NS.OpenOwn()
	undock()
	win:Show()
	NS.ApplyWindow()
end
function NS.ToggleOwn()
	if win:IsShown() and not docked then
		win:Hide()
		return
	end
	NS.OpenOwn()
end
function NS.CloseMain()
	local api = ofaAPI()
	if docked and api and api.IsWindowShown() then api.ToggleWindow() else win:Hide() end
end
local function registerCards()
	local api = ofaAPI()
	if not api or not hostOn() then return end
	for _, m in ipairs(modules) do
		local key = m.key
		-- Allgemein (unten in der Leiste) bekommt keine Karte, das gibt es im eigenen Fenster ueber den Minimap Knopf
		local ok = not m.bottom and api.RegisterPanel({
			addon = "Keine Zeit Guild",
			key = cardKey(key),
			label = modName(m):sub(1, 40),
			desc = (L.TITLE .. ": " .. modName(m)):sub(1, 120),
			icon = m.icon,
			create = function(p)
				p:HookScript("OnShow", function(self) dock(self, key) end)
				p:HookScript("OnHide", function(self)
					if docked == self then win:Hide() end
				end)
				-- beim ersten Oeffnen ist die Seite schon sichtbar
				if p:IsShown() then dock(p, key) end
			end,
		})
		if ok then cards[key] = true end
	end
end
local hostEv = CreateFrame("Frame")
hostEv:RegisterEvent("PLAYER_LOGIN")
-- erst beim Login sind alle Teile geladen
hostEv:SetScript("OnEvent", registerCards)
function NS.RefreshMain() refresh() end

------------------------------------------------------------
-- Allgemeine Einstellungen: gelten fuer alle Teile, darum gehoeren sie zum Grundfenster
------------------------------------------------------------
local gen = CreateFrame("Frame")
local genBox = panel(gen)
genBox:SetAllPoints()
local function gLabel(key, y, font)
	local t = genBox:CreateFontString(nil, "OVERLAY", font or "GameFontNormalSmall")
	t:SetPoint("TOPLEFT", 14, y)
	t.key = key
	return t
end
-- grosser Banner rechts oben, neben Sprache und Aussehen
local genBanner = genBox:CreateTexture(nil, "ARTWORK")
genBanner:SetSize(320, 112)
genBanner:SetPoint("TOPRIGHT", -14, -12)
genBanner:SetTexture(BANNER)
genBanner:SetTexCoord(0, 1, 0, BANNER_V)
local gTexts = {
	gLabel("GENERAL_HINT", -14, "GameFontDisableSmall"),
	gLabel("OPT_LANG", -42), gLabel("OPT_THEME", -90), gLabel("OPT_SCALE", -138),
}
local function toggles(keys, y, onPick)
	local t = {}
	for i, key in ipairs(keys) do
		local b = NS.MakeToggle(genBox, 112)
		b:SetPoint("TOPLEFT", 14 + (i - 1) * 116, y)
		b:SetScript("OnClick", function()
			onPick(key ~= "auto" and key or nil)
			NS.Changed()
		end)
		t[key] = b
	end
	return t
end
local langBtns = toggles({ "auto", "de", "en" }, -58, function(v) NS.gdb.lang = v end)
local themeBtns = toggles({ "auto", "classic", "elvui", "ofa" }, -106, function(v) NS.gdb.theme = v end)
local function step(d)
	local s = math.floor(((NS.gdb.scale or 1) + d * 0.05) * 20 + 0.5) / 20
	NS.gdb.scale = math.max(0.6, math.min(1.6, s))
	NS.ApplyWindow()
end
local minus = NS.MakeButton(genBox, 24, 22)
minus:SetPoint("TOPLEFT", 14, -154)
minus:SetText("-")
minus:SetScript("OnClick", function() step(-1) end)
local scaleText = genBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
scaleText:SetPoint("LEFT", minus, "RIGHT", 6, 0)
scaleText:SetWidth(70)
local plus = NS.MakeButton(genBox, 24, 22)
plus:SetPoint("LEFT", scaleText, "RIGHT", 6, 0)
plus:SetText("+")
plus:SetScript("OnClick", function() step(1) end)
local resetBtn = NS.MakeButton(genBox, 190, 22)
resetBtn:SetPoint("LEFT", plus, "RIGHT", 16, 0)
resetBtn:SetScript("OnClick", function() NS.ResetWindow() end)
local mmCheck = CreateFrame("CheckButton", nil, genBox, "UICheckButtonTemplate")
mmCheck:SetSize(22, 22)
mmCheck:SetPoint("TOPLEFT", 12, -190)
local mmText = genBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
mmText:SetPoint("LEFT", mmCheck, "RIGHT", 2, 0)
mmCheck:SetScript("OnClick", function(self)
	NS.gdb.minimap = self:GetChecked() and true or false
	if NS.ApplyMinimap then NS.ApplyMinimap() end
end)
tip(mmCheck, function() return L.OPT_MINIMAP_TIP end)
-- nur wer OneForAll hat, sieht den Schalter. Wechsel braucht ein Neuladen, weil sich Karten nicht abmelden lassen
local ofaCheck = CreateFrame("CheckButton", nil, genBox, "UICheckButtonTemplate")
ofaCheck:SetSize(22, 22)
ofaCheck:SetPoint("TOPLEFT", 300, -190)
local ofaText = genBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
ofaText:SetPoint("LEFT", ofaCheck, "RIGHT", 2, 0)
ofaCheck:SetScript("OnClick", function(self)
	NS.gdb.host = self:GetChecked() and true or false
	NS.Ask(L.OPT_OFA_RELOAD, function() ReloadUI() end, { yes = ACCEPT or "OK", no = CANCEL or "Cancel" })
end)
tip(ofaCheck, function() return L.OPT_OFA_TIP end)
-- Versionsverlauf: zugeklappt, auf Klick ein Kasten mit Scrollbalken
local histOpen = false
local histBtn = NS.MakeToggle(genBox, 220, 22)
histBtn:SetPoint("TOPLEFT", 14, -232)
local histBox = panel(genBox)
histBox:SetPoint("TOPLEFT", 14, -260)
histBox:SetPoint("BOTTOMRIGHT", -14, 12)
histBox:Hide()
local histScroll = CreateFrame("ScrollFrame", nil, histBox, "UIPanelScrollFrameTemplate")
histScroll:SetPoint("TOPLEFT", 6, -6)
histScroll:SetPoint("BOTTOMRIGHT", -28, 6)
local histChild = CreateFrame("Frame", nil, histScroll)
histChild:SetSize(100, 10)
histScroll:SetScrollChild(histChild)
local histText = histChild:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
histText:SetPoint("TOPLEFT", 4, -4)
histText:SetJustifyH("LEFT")
histBtn:SetScript("OnClick", function()
	histOpen = not histOpen
	refresh()
end)
histText:SetJustifyV("TOP")
histText:SetSpacing(3)
-- letzter Fehler: zum Kopieren in ein Feld, damit man ihn weitergeben kann
local errLabel = genBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
errLabel:SetPoint("LEFT", histBtn, "RIGHT", 20, 0)
local errBg, errBox = editBox(genBox, 300, false)
errBg:SetPoint("LEFT", errLabel, "RIGHT", 6, 0)
errBg:SetPoint("RIGHT", genBox, "RIGHT", -14, 0)
errBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
errBox:SetScript("OnTextChanged", function(self, user)
	-- nur zum Kopieren: Tippen stellt den Text wieder her
	if user then self:SetText(self.full or "") self:HighlightText() end
end)
local function drawGeneral()
	if not NS.gdb then return end
	for _, t in ipairs(gTexts) do t:SetText(L[t.key]) end
	langBtns.auto:SetText(L.OPT_AUTO)
	langBtns.de:SetText("Deutsch")
	langBtns.en:SetText("English")
	themeBtns.auto:SetText(L.OPT_AUTO)
	themeBtns.classic:SetText("Classic")
	themeBtns.elvui:SetText("ElvUI")
	themeBtns.ofa:SetText("OneForAll")
	ofaCheck:SetShown(ofaAPI() ~= nil)
	ofaText:SetShown(ofaAPI() ~= nil)
	ofaText:SetText(L.OPT_OFA)
	ofaCheck:SetChecked(hostOn())
	local lang, th = NS.gdb.lang or "auto", NS.gdb.theme or "auto"
	for key, b in pairs(langBtns) do b:SetActive(key == lang) end
	for key, b in pairs(themeBtns) do b:SetActive(key == th) end
	scaleText:SetText(math.floor((NS.gdb.scale or 1) * 100 + 0.5) .. "%")
	-- Grösse und Position gibt in OneForAll das Fenster von OneForAll vor
	local free = docked == nil
	minus:SetEnabled(free) plus:SetEnabled(free) resetBtn:SetEnabled(free)
	resetBtn:SetText(L.OPT_RESET_WIN)
	mmText:SetText(L.OPT_MINIMAP)
	mmCheck:SetChecked(NS.gdb.minimap ~= false)
	errLabel:SetText(L.LAST_ERROR)
	local err = NS.gdb.lastError
	errBox.full = err and (date("%d.%m. %H:%M", NS.gdb.lastErrorT or 0) .. "  " .. err) or L.NO_ERROR
	if not errBox:HasFocus() then errBox:SetText(errBox.full) end
	histBtn:SetText((histOpen and "- " or "+ ") .. L.HISTORY)
	histBtn:SetActive(histOpen)
	histBox:SetShown(histOpen)
	local out = {}
	for _, v in ipairs(NS.History or {}) do
		out[#out + 1] = "|cffffd100" .. v[1] .. "|r"
		for _, line in ipairs(v[NS.Lang()] or v.en or {}) do out[#out + 1] = "  - " .. line end
	end
	local w = math.max(100, (histBox:GetWidth() or 400) - 40)
	histChild:SetWidth(w)
	histText:SetWidth(w - 8)
	histText:SetText(table.concat(out, "\n"))
	histChild:SetHeight(math.max(10, (histText:GetStringHeight() or 10) + 12))
end
-- fuer die Einfuehrung Mitglieder und Allgemein
function NS.GeneralParts()
	return { lang = langBtns, theme = themeBtns, minus = minus, plus = plus, reset = resetBtn, minimap = mmCheck,
		ofa = ofaCheck, hist = histBtn, err = errBg }
end
NS.AddModule({ key = "general", bottom = true, icon = "Interface\\Icons\\INV_Misc_Gear_01",
	name = function() return L.GENERAL end, frame = gen, refresh = drawGeneral })

------------------------------------------------------------
-- Hilfe mit Bildern, fuer alle Teile gleich: Abschnitte { "Titel", "Text", ..., img = "name" }.
-- Bilder liegen als help_<name>_<elvui|classic>.png im Media Ordner (OneForAll Look nimmt die dunklen von ElvUI).
-- imgs = { ["name_elvui"] = { w =, h =, u =, v = } }: Groesse des Inhalts und wie viel der Datei er fuellt.
-- Gibt die Hoehe zurueck
------------------------------------------------------------
function NS.RenderHelp(parent, w, secs, imgs, dir)
	parent.kzTexts = parent.kzTexts or {}
	parent.kzImgs = parent.kzImgs or {}
	local th = NS.Theme() == "ofa" and "elvui" or NS.Theme()
	local y, ti, ii = 0, 0, 0
	for _, sec in ipairs(secs or {}) do
		ti = ti + 1
		local fs = parent.kzTexts[ti]
		if not fs then
			fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			fs:SetJustifyH("LEFT")
			fs:SetJustifyV("TOP")
			fs:SetSpacing(3)
			parent.kzTexts[ti] = fs
		end
		local out = { "|cffffd100" .. sec[1] .. "|r" }
		for i = 2, #sec do out[#out + 1] = (sec[i]:gsub("%[(.-)%]", "|cff7fc8ff%1|r")) end
		fs:SetWidth(w)
		fs:SetText(table.concat(out, "\n"))
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", 0, -y)
		fs:Show()
		y = y + (fs:GetStringHeight() or 60) + 8
		local key = sec.img and (sec.img .. "_" .. th)
		local im = key and imgs and imgs[key]
		if im then
			ii = ii + 1
			local tex = parent.kzImgs[ii]
			if not tex then
				tex = parent:CreateTexture(nil, "ARTWORK")
				parent.kzImgs[ii] = tex
			end
			local dw = math.min(w - 12, im.w)
			local dh = dw * im.h / im.w
			tex:SetTexture(dir .. "help_" .. key .. ".png")
			tex:SetTexCoord(0, im.u, 0, im.v)
			tex:SetSize(dw, dh)
			tex:ClearAllPoints()
			tex:SetPoint("TOPLEFT", 12, -y)
			tex:Show()
			y = y + dh + 8
		end
		y = y + 10
	end
	for i = ti + 1, #parent.kzTexts do parent.kzTexts[i]:Hide() end
	for i = ii + 1, #parent.kzImgs do parent.kzImgs[i]:Hide() end
	return y
end

------------------------------------------------------------
-- Was ist neu: einmal nach einem Update ein Fenster mit allem seit der zuletzt gesehenen Version
------------------------------------------------------------
local function vnum(v)
	local a, b, c = tostring(v or "0"):match("^(%d+)%.?(%d*)%.?(%d*)")
	return (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
end
local news = CreateFrame("Frame", "KeineZeitGuildNews", UIParent, "BackdropTemplate")
news:SetSize(700, 540)
news:SetPoint("CENTER", 0, 60)
-- ueber allem, auch ueber OneForAll (sonst liegt es offen hinter dessen Fenster)
front(news)
news:SetClampedToScreen(true)
news:SetMovable(true)
news:EnableMouse(true)
news:RegisterForDrag("LeftButton")
news:SetScript("OnDragStart", news.StartMoving)
news:SetScript("OnDragStop", news.StopMovingOrSizing)
news:Hide()
tinsert(UISpecialFrames, "KeineZeitGuildNews")
if news.SetBackdrop then
	news:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	news:SetBackdropColor(0.04, 0.04, 0.05, 1)
	news:SetBackdropBorderColor(0.77, 0.12, 0.23, 0.9)
end
local newsTitle = news:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
newsTitle:SetPoint("TOPLEFT", 14, -12)
newsTitle:SetPoint("RIGHT", -14, 0)
newsTitle:SetJustifyH("LEFT")
local newsScroll = CreateFrame("ScrollFrame", nil, news, "UIPanelScrollFrameTemplate")
newsScroll:SetPoint("TOPLEFT", 10, -40)
newsScroll:SetPoint("BOTTOMRIGHT", -30, 44)
newsScroll.scrollBarHideable = true
local newsChild = CreateFrame("Frame", nil, newsScroll)
newsChild:SetSize(400, 10)
newsScroll:SetScrollChild(newsChild)
-- pro Version ein Text und darunter evtl. ein Bild (Media\news_<name>.png)
local NEWS_IMG = {
	news_141 = { w = 620, h = 377, u = 0.6055, v = 0.7363 },
	news_135 = { w = 620, h = 422, u = 0.6055, v = 0.8242 },
	news_134 = { w = 620, h = 407, u = 0.6055, v = 0.7949 },
	news_132 = { w = 620, h = 453, u = 0.6055, v = 0.8848 },
}
local newsTexts, newsImgs = {}, {}
local newsOk = NS.MakeButton(news, 120, 24)
newsOk:SetPoint("BOTTOMRIGHT", -12, 12)
newsOk:SetScript("OnClick", function() news:Hide() end)
local newsOpen = NS.MakeButton(news, 160, 24)
newsOpen:SetPoint("RIGHT", newsOk, "LEFT", -8, 0)
newsOpen:SetScript("OnClick", function()
	news:Hide()
	if NS.ToggleOwn then NS.ToggleOwn() end
end)
news:SetScript("OnHide", function()
	if NS.gdb then NS.gdb.newsSeen = NS.VERSION end
end)

-- seen: zuletzt gesehene Version. Ohne (neu installiert) nur die aktuelle Version zeigen
function NS.ShowNews(seen)
	local cur = vnum(NS.VERSION)
	local from = seen and vnum(seen) or (cur - 1)
	local blocks = {}
	for _, v in ipairs(NS.History or {}) do
		local n = vnum(v[1])
		if n > from and n <= cur then
			local out = { "|cffffd100" .. v[1] .. "|r" }
			for _, line in ipairs(v[NS.Lang()] or v.en or {}) do out[#out + 1] = "- " .. line end
			blocks[#blocks + 1] = { text = table.concat(out, "\n"), img = v.img }
		end
	end
	if #blocks == 0 then return false end
	newsTitle:SetText(L.NEWS_TITLE:format(NS.VERSION))
	newsOk:SetText(L.NEWS_OK)
	newsOpen:SetText(L.NEWS_OPEN)
	local w = 640
	newsChild:SetWidth(w)
	news:Show()
	news:Raise()
	local function layout()
		local y, ii = 4, 0
		for i, b in ipairs(blocks) do
			local fs = newsTexts[i]
			if not fs then
				fs = newsChild:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
				fs:SetJustifyH("LEFT")
				fs:SetSpacing(3)
				newsTexts[i] = fs
			end
			fs:SetWidth(w - 8)
			fs:SetText(b.text)
			fs:ClearAllPoints()
			fs:SetPoint("TOPLEFT", 4, -y)
			fs:Show()
			y = y + (fs:GetStringHeight() or 20) + 8
			local im = b.img and (NEWS_IMG[b.img] or (NS.NEWS_IMG_EXTRA or {})[b.img])
			if im then
				ii = ii + 1
				local tex = newsImgs[ii]
				if not tex then
					tex = newsChild:CreateTexture(nil, "ARTWORK")
					newsImgs[ii] = tex
				end
				local dw = math.min(w - 12, im.w)
				local dh = dw * im.h / im.w
				tex:SetTexture("Interface\\AddOns\\KeineZeitGuild\\Media\\" .. b.img .. ".png")
				tex:SetTexCoord(0, im.u, 0, im.v)
				tex:SetSize(dw, dh)
				tex:ClearAllPoints()
				tex:SetPoint("TOPLEFT", 8, -y)
				tex:Show()
				y = y + dh + 8
			end
			y = y + 12
		end
		for i = #blocks + 1, #newsTexts do newsTexts[i]:Hide() end
		for i = ii + 1, #newsImgs do newsImgs[i]:Hide() end
		newsChild:SetHeight(math.max(10, y))
	end
	layout()
	-- Texthoehe steht erst nach dem ersten Zeichnen fest
	C_Timer.After(0.05, function() if news:IsShown() then layout() end end)
	return true
end

NS.OnStart(function()
	local seen = NS.gdb and NS.gdb.newsSeen
	if seen and vnum(seen) >= vnum(NS.VERSION) then
		-- war kurz eine hoehere Test Version drauf, zaehlt ab jetzt wieder diese, sonst fehlt spaeter "Was ist neu"
		NS.gdb.newsSeen = NS.VERSION
		return
	end
	-- etwas warten, nicht im Kampf
	local function show()
		if InCombatLockdown and InCombatLockdown() then
			C_Timer.After(10, show)
			return
		end
		-- wer schon eine Version vor 1.3.0 hatte (alte Daten da), bekommt alles seit 1.2.0 zu sehen:
		-- die Gildenbank war bei CurseForge bis 1.3.0 nicht dabei
		local from = seen
		if not from and NS.gdb and NS.gdb.guilds and next(NS.gdb.guilds) then from = "1.1.1" end
		if not NS.ShowNews(from) and NS.gdb then NS.gdb.newsSeen = NS.VERSION end
	end
	C_Timer.After(6, show)
end)

------------------------------------------------------------
-- Eigenes Frage Fenster statt StaticPopup. StaticPopup von Addons aus kann die Fenster vom Spiel
-- "anstecken" (Taint): dann blockiert das Spiel spaeter zb die Bestaetigung beim Looten von gebundenen Items.
-- NS.Ask(text, onYes, opt): opt.edit = Eingabefeld, opt.numeric, opt.default, opt.max (Zeichen),
-- opt.yes / opt.no (Knopftext), opt.onNo. onYes bekommt bei Eingabe den Text (oder die Zahl)
------------------------------------------------------------
do
local ask
local function build()
	ask = CreateFrame("Frame", "KeineZeitGuildAsk", UIParent, "BackdropTemplate")
	ask:SetSize(340, 120)
	ask:SetPoint("TOP", 0, -160)
	ask:SetFrameStrata("FULLSCREEN_DIALOG")
	ask:SetToplevel(true)
	ask:EnableMouse(true)
	ask:SetMovable(true)
	ask:RegisterForDrag("LeftButton")
	ask:SetScript("OnDragStart", ask.StartMoving)
	ask:SetScript("OnDragStop", ask.StopMovingOrSizing)
	ask:SetClampedToScreen(true)
	ask:Hide()
	NS.Skin(ask, "menu")
	tinsert(UISpecialFrames, "KeineZeitGuildAsk")
	ask.text = ask:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	ask.text:SetPoint("TOPLEFT", 14, -14)
	ask.text:SetPoint("TOPRIGHT", -14, -14)
	ask.text:SetJustifyH("CENTER")
	ask.text:SetSpacing(2)
	ask.edit = CreateFrame("EditBox", nil, ask, "InputBoxTemplate")
	ask.edit:SetSize(220, 22)
	ask.edit:SetAutoFocus(false)
	ask.yes = NS.MakeButton(ask, 110, 22)
	ask.no = NS.MakeButton(ask, 110, 22)
	ask.alt = NS.MakeButton(ask, 110, 22)
	ask.alt:SetScript("OnClick", function()
		local fn = ask.opt.onAlt
		ask:Hide()
		if fn then fn() end
	end)
	local function value()
		local t = (ask.edit:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if ask.opt.numeric then return tonumber(t) or 0 end
		return t
	end
	local function accept()
		local fn, hasEdit = ask.onYes, ask.opt.edit
		local v = hasEdit and value() or nil
		ask:Hide()
		if fn then fn(v) end
	end
	ask.yes:SetScript("OnClick", accept)
	ask.no:SetScript("OnClick", function()
		local fn = ask.opt.onNo
		ask:Hide()
		if fn then fn() end
	end)
	ask.edit:SetScript("OnEnterPressed", accept)
	ask.edit:SetScript("OnEscapePressed", function() ask:Hide() end)
end
function NS.Ask(text, onYes, opt)
	if not ask then build() end
	opt = opt or {}
	ask.opt, ask.onYes = opt, onYes
	ask.text:SetText(text or "")
	ask.yes:SetText(opt.yes or YES or "Ja")
	ask.no:SetText(opt.no or NO or "Nein")
	-- dritter Knopf in der Mitte (zb "Nein, nur neue"), sonst zwei Knoepfe
	ask.yes:ClearAllPoints() ask.no:ClearAllPoints() ask.alt:ClearAllPoints()
	if opt.alt then
		ask:SetWidth(380)
		ask.alt:SetText(opt.alt)
		ask.alt:SetPoint("BOTTOM", ask, "BOTTOM", 0, 12)
		ask.yes:SetPoint("RIGHT", ask.alt, "LEFT", -6, 0)
		ask.no:SetPoint("LEFT", ask.alt, "RIGHT", 6, 0)
		ask.alt:Show()
	elseif opt.single then
		-- nur ein Knopf (Hinweis)
		ask:SetWidth(340)
		ask.yes:SetPoint("BOTTOM", ask, "BOTTOM", 0, 12)
		ask.alt:Hide()
	else
		ask:SetWidth(340)
		ask.yes:SetPoint("BOTTOMRIGHT", ask, "BOTTOM", -4, 12)
		ask.no:SetPoint("BOTTOMLEFT", ask, "BOTTOM", 4, 12)
		ask.alt:Hide()
	end
	ask.no:SetShown(not opt.single)
	ask.edit:SetShown(opt.edit and true or false)
	local h = (ask.text:GetStringHeight() or 14) + 62
	if opt.edit then
		ask.edit:ClearAllPoints()
		ask.edit:SetPoint("TOP", ask.text, "BOTTOM", 0, -10)
		ask.edit:SetMaxLetters(opt.max or 40)
		if ask.edit.SetNumeric then ask.edit:SetNumeric(opt.numeric and true or false) end
		ask.edit:SetText(opt.default and tostring(opt.default) or "")
		h = h + 30
	end
	ask:SetHeight(h)
	ask:Show()
	ask:Raise()
	if opt.edit then
		ask.edit:SetFocus()
		ask.edit:HighlightText()
	end
	return ask
end
end

-- Aufklapp Fenster, die an einer Listen Zeile haengen: nach dem Oeffnen an der aktuellen Stelle festmachen.
-- Zeilen werden beim Neuzeichnen fuer andere Eintraege benutzt, das Fenster wuerde sonst mitwandern.
-- point: "TOPLEFT" oder "TOPRIGHT" (welche Ecke fest bleibt, wenn die Groesse sich aendert)
function NS.Pin(f, point)
	if not f then return end
	local function pin()
		local p = f:GetParent() or UIParent
		local x = point == "TOPRIGHT" and f:GetRight() or f:GetLeft()
		local t = f:GetTop()
		local px = point == "TOPRIGHT" and p:GetRight() or p:GetLeft()
		local pt = p:GetTop()
		if not (x and t and px and pt) then return false end
		local k = p:GetEffectiveScale() / f:GetEffectiveScale()
		f:ClearAllPoints()
		f:SetPoint(point or "TOPLEFT", p, point or "TOPLEFT", x - px * k, t - pt * k)
		return true
	end
	f:SetClampedToScreen(true)
	if not pin() then C_Timer.After(0, pin) end
end
