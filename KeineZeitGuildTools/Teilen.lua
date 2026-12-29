-- Keine Zeit Guild Tools: Teilen, Import und "Von anderem Char holen" fuer mehrere Tools (Consumables, Raidbuffs,
-- Raid Consumables). Aufgebaut wie bei den Loot Regeln: Liste mit Haken, Suche, Filter, alle an und aus.
-- Ein Tool gibt nur an, was ein Eintrag ist (entries, rowOf, diff, apply). Der Text zum Teilen ist
-- "Name1:" plus eine einfache Schreibweise der Eintraege, gelesen wird ohne loadstring.
-- Dazu: jeder Char legt beim Einloggen und Ausloggen eine Kopie seiner Einstellungen im Konto ab, damit andere
-- Chars davon holen koennen (T.Mirror).
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T, L = G.Tools, G.L

G.AddTexts({
	SH_SHARE = "Teilen", SH_IMPORT = "Import", SH_FROMCHAR = "Von anderem Char holen", SH_TAB_CHAR = "Von anderem Char",
	SH_BTN = "Import Export", SH_BTN_TIP = "Teilen, Import und von einem anderen deiner Chars holen",
	SH_FROMCHAR_TIP = "Einstellungen von einem anderen deiner Chars holen und auswählen, was du willst.",
	SH_T_SHARE = "%s teilen", SH_T_IMPORT = "%s importieren", SH_T_CHAR = "%s von anderem Char holen",
	SH_PICKCHAR = "Char: %s", SH_PICKCHAR_NONE = "Char wählen",
	SH_NOCHARS = "Noch keine anderen Chars. Jeder Char legt seine Einstellungen ab, sobald du ihn einmal einloggst.",
	SH_SEARCH = "Suchen", SH_ALL_ON = "Alle an", SH_ALL_OFF = "Alle aus", SH_FILTER = "Filter: %s", SH_F_ALL = "Alles",
	SH_SHARE_HINT = "Auf Kopieren klicken, dann Strg+C drücken und zb in Discord einfügen.", SH_IMPORT_HINT = "Auf Einfügen klicken, dann Strg+V drücken",
	SH_COPY = "Kopieren", SH_PASTE = "Einfügen", SH_PRESS_C = "Jetzt Strg+C", SH_PRESS_V = "Jetzt Strg+V",
	SH_CHOSEN = "%d von %d gewählt", SH_TAKE = "%d übernehmen", SH_BAD = "Text nicht erkannt.",
	SH_MINE = "Bei dir: %s", SH_SAME = "Schon gleich bei dir",
	SH_ASK_OVER = "%d davon hast du schon anders. Überschreiben?", SH_OVER_YES = "Überschreiben", SH_OVER_NO = "Nur neue",
	SH_DONE = "%d übernommen.",
	SH_SPEC = "Spec %d", SH_SET = "Set %d", SH_OTHER = "anders eingestellt",
	SH_RB_BUFFS = "Buffs Spec %d", SH_RB_DEBUFFS = "Debuffs Spec %d", SH_RB_WINDOWS = "Fenster",
	SH_RB_WIN_B = "Buff Fenster: Grösse, Spalten, Anzeige", SH_RB_WIN_D = "Debuff Fenster: Grösse, Spalten, Anzeige",
	SH_RB_POS_B = "Buff Fenster: Position", SH_RB_POS_D = "Debuff Fenster: Position",
}, {
	SH_SHARE = "Share", SH_IMPORT = "Import", SH_FROMCHAR = "Take from another char", SH_TAB_CHAR = "From another char",
	SH_BTN = "Import Export", SH_BTN_TIP = "Share, import and take from another one of your chars",
	SH_FROMCHAR_TIP = "Take settings from another one of your chars and pick what you want.",
	SH_T_SHARE = "Share %s", SH_T_IMPORT = "Import %s", SH_T_CHAR = "%s from another char",
	SH_PICKCHAR = "Char: %s", SH_PICKCHAR_NONE = "Pick a char",
	SH_NOCHARS = "No other chars yet. Every char stores its settings as soon as you log it in once.",
	SH_SEARCH = "Search", SH_ALL_ON = "All on", SH_ALL_OFF = "All off", SH_FILTER = "Filter: %s", SH_F_ALL = "Everything",
	SH_SHARE_HINT = "Click Copy, then press Ctrl+C and paste it on Discord for example.", SH_IMPORT_HINT = "Click Paste, then press Ctrl+V",
	SH_COPY = "Copy", SH_PASTE = "Paste", SH_PRESS_C = "Now Ctrl+C", SH_PRESS_V = "Now Ctrl+V",
	SH_CHOSEN = "%d of %d chosen", SH_TAKE = "Take %d", SH_BAD = "Text not recognized.",
	SH_MINE = "Yours: %s", SH_SAME = "Already the same for you",
	SH_ASK_OVER = "You already have %d of them different. Overwrite?", SH_OVER_YES = "Overwrite", SH_OVER_NO = "Only new ones",
	SH_DONE = "%d taken over.",
	SH_SPEC = "Spec %d", SH_SET = "Set %d", SH_OTHER = "set differently",
	SH_RB_BUFFS = "Buffs spec %d", SH_RB_DEBUFFS = "Debuffs spec %d", SH_RB_WINDOWS = "Windows",
	SH_RB_WIN_B = "Buff window: size, columns, display", SH_RB_WIN_D = "Debuff window: size, columns, display",
	SH_RB_POS_B = "Buff window: position", SH_RB_POS_D = "Debuff window: position",
})

local Share = {}
T.Share = Share

------------------------------------------------------------
-- Schreibweise: Zahlen, Text, ja/nein und Tabellen. Text wird so verpackt, dass keine Zeichen
-- vorkommen, die im Chat oder im Feld stoeren (| : ; { })
------------------------------------------------------------
local function enc(s)
	return (tostring(s):gsub("[^%w %.%-_']", function(c) return ("%%%02X"):format(c:byte()) end))
end
local function dec(s)
	return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end
local function ser(v, depth)
	depth = depth or 0
	local t = type(v)
	if t == "number" then return "n" .. tostring(v) end
	if t == "boolean" then return v and "t" or "f" end
	if t == "string" then return "s" .. enc(v) end
	if t == "table" and depth < 12 then
		local keys = {}
		for k in pairs(v) do
			if type(k) == "number" or type(k) == "string" then keys[#keys + 1] = k end
		end
		-- feste Reihenfolge, damit gleiche Daten immer gleichen Text geben (fuer den Vergleich der Sicherungen)
		table.sort(keys, function(a, b)
			if type(a) == type(b) then return a < b end
			return type(a) == "number"
		end)
		local parts = {}
		for _, k in ipairs(keys) do
			local sv = ser(v[k], depth + 1)
			if sv then parts[#parts + 1] = ser(k) .. ":" .. sv end
		end
		return "{" .. table.concat(parts, ";") .. "}"
	end
	return nil
end
-- liest ab Stelle i, gibt Wert und naechste Stelle zurueck (nil bei Fehler)
local function readVal(s, i, depth)
	if depth > 12 then return nil end
	local c = s:sub(i, i)
	if c == "{" then
		local t = {}
		i = i + 1
		if s:sub(i, i) == "}" then return t, i + 1 end
		while true do
			local k, ni = readVal(s, i, depth + 1)
			if k == nil or type(k) == "table" or s:sub(ni, ni) ~= ":" then return nil end
			local v, nj = readVal(s, ni + 1, depth + 1)
			if v == nil then return nil end
			t[k] = v
			local d = s:sub(nj, nj)
			if d == ";" then
				i = nj + 1
			elseif d == "}" then
				return t, nj + 1
			else
				return nil
			end
		end
	elseif c == "n" then
		local num = s:match("^%-?[%d%.e%+%-]+", i + 1)
		if not num then return nil end
		return tonumber(num), i + 1 + #num
	elseif c == "s" then
		local raw = s:match("^[^:;{}]*", i + 1) or ""
		return dec(raw), i + 1 + #raw
	elseif c == "t" then
		return true, i + 1
	elseif c == "f" then
		return false, i + 1
	end
	return nil
end
local function deser(s)
	if type(s) ~= "string" or #s > 400000 then return nil end
	local ok, v, ni = pcall(readVal, s, 1, 0)
	if ok and v ~= nil and ni == #s + 1 then return v end
	return nil
end
Share.Ser, Share.Deser = ser, deser
local function deep(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = deep(v) end
	return o
end
Share.Copy = deep
-- Zahlen aus einem Import: ganze Zahl in den Grenzen
function Share.Int(v, lo, hi) return type(v) == "number" and v >= lo and v <= hi and v == math.floor(v) end
function Share.IsItem(id) return Share.Int(id, 1, 2000000) end
-- gibt es das Item im Spiel (kann der Client das nicht sagen, gilt es)
function Share.Real(id)
	if not (C_Item and C_Item.GetItemInfoInstant) then return true end
	return G.Call("C_Item.GetItemInfoInstant", id) ~= nil
end
-- Ersatz Items und Alternativen: nur echte Nummern, hoechstens 20
function Share.Alts(a)
	local o = {}
	for _, id in ipairs(type(a) == "table" and a or {}) do
		if Share.IsItem(id) and #o < 20 then o[#o + 1] = id end
	end
	return o
end
local MAX_ROWS = 600
function Share.ItemName(id)
	local n = G.Call("C_Item.GetItemNameByID", id) or G.Call("GetItemInfo", id)
	if type(n) ~= "string" then
		G.Call("C_Item.RequestLoadItemDataByID", id)
		return "#" .. tostring(id)
	end
	return n
end
function Share.ItemIcon(id) return G.Call("C_Item.GetItemIconByID", id) or 134400 end

------------------------------------------------------------
-- Kopie der Einstellungen pro Char im Konto (fuer "Von anderem Char holen")
------------------------------------------------------------
-- mit Vor und Nachnamen (frueher nur Vorname)
local function oldCharKey() return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "") end
local function charKey()
	local n = (G.RealMe or G.Me)()
	if type(n) ~= "string" or n == "" then return oldCharKey() end
	return (G.Short and G.Short(n) or n) .. "-" .. (GetRealmName() or "")
end
Share.CharKey = charKey
local MIRROR = { "cs", "cp", "rb" }
local function busy()
	local acc = KeineZeitGuildToolsDB
	-- waehrend einer Einfuehrung (Demo Daten) nichts ablegen
	return (G.Demo and G.Demo.world) or G.demoWorld or (acc and acc.tourBackup ~= nil)
end
Share.Busy = busy
function Share.SaveMirror()
	local acc, c = KeineZeitGuildToolsDB, KeineZeitGuildToolsCharDB
	if not acc or not c or busy() then return end
	acc.charCopy = acc.charCopy or {}
	local m = { t = time() }
	for _, k in ipairs(MIRROR) do m[k] = deep(c[k]) end
	local key, ok = charKey(), oldCharKey()
	acc.charCopy[key] = m
	-- alte Kopie unter dem Vornamen weg (sonst stand der Char doppelt in der Liste)
	if ok ~= key then acc.charCopy[ok] = nil end
end
-- andere Chars mit abgelegter Kopie: { key, name, data }
function Share.OtherChars()
	local acc = KeineZeitGuildToolsDB
	local out = {}
	local mine = charKey()
	for key, m in pairs(acc and acc.charCopy or {}) do
		if key ~= mine and type(m) == "table" then
			out[#out + 1] = { key = key, name = G.Short and G.Short(key) or key, data = m }
		end
	end
	table.sort(out, function(a, b) return a.key < b.key end)
	return out
end
local mev = CreateFrame("Frame")
mev:RegisterEvent("PLAYER_LOGIN")
mev:RegisterEvent("PLAYER_LOGOUT")
mev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		C_Timer.After(15, function() pcall(Share.SaveMirror) end)
	else
		pcall(Share.SaveMirror)
	end
end)

------------------------------------------------------------
-- Menue (Char Auswahl, Filter)
------------------------------------------------------------
local menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
menu:SetFrameStrata("FULLSCREEN_DIALOG")
menu:Hide()
G.Skin(menu, "menu")
G.Popup(menu)
menu.btn, menu.heads = {}, {}
local function openMenu(entries, anchor)
	for _, b in ipairs(menu.btn) do b:Hide() end
	for _, h in ipairs(menu.heads) do h:Hide() end
	local y, nb, nh = -6, 0, 0
	for _, e in ipairs(entries) do
		if e.head then
			nh = nh + 1
			local h = menu.heads[nh]
			if not h then
				h = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				menu.heads[nh] = h
			end
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", 8, y - 2)
			h:SetText(e.text)
			h:Show()
			y = y - 18
		else
			nb = nb + 1
			local b = menu.btn[nb]
			if not b then
				b = G.MakeButton(menu, 220, 20)
				if G.FitText then G.FitText(b) end
				menu.btn[nb] = b
			end
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", 8, y)
			b:SetText(e.text)
			b:SetActive(e.active and true or false)
			b:SetScript("OnClick", function()
				menu:Hide()
				if e.fn then e.fn() end
			end)
			b:Show()
			y = y - 22
		end
	end
	menu:SetSize(236, -y + 4)
	menu:ClearAllPoints()
	menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	menu:Show()
	G.Pin(menu)
end
Share.Menu = openMenu

------------------------------------------------------------
-- Fenster
------------------------------------------------------------
local win = CreateFrame("Frame", "KeineZeitToolsShare", UIParent, "BackdropTemplate")
win:SetSize(560, 500)
win:SetPoint("CENTER")
win:Hide()
G.Skin(win, "menu")
G.Popup(win)
win:SetMovable(true)
win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", win.StartMoving)
win:SetScript("OnDragStop", win.StopMovingOrSizing)
win:SetScript("OnHide", function() menu:Hide() end)
win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
win.title:SetPoint("TOPLEFT", 12, -10)
local close = G.MakeClose(win)
close:SetPoint("TOPRIGHT", -4, -4)
close:SetScript("OnClick", function() win:Hide() end)
-- Reiter oben rechts: Teilen, Import, Von anderem Char
local tabs = {}
tabs.char = G.MakeToggle(win, 130, 20)
tabs.char:SetPoint("TOPRIGHT", -32, -8)
tabs.import = G.MakeToggle(win, 90, 20)
tabs.import:SetPoint("RIGHT", tabs.char, "LEFT", -4, 0)
tabs.export = G.MakeToggle(win, 90, 20)
tabs.export:SetPoint("RIGHT", tabs.import, "LEFT", -4, 0)
for _, b in pairs(tabs) do if G.FitText then G.FitText(b) end end
local pasteBg, paste = G.EditBox(win, 426)
pasteBg:SetPoint("TOPLEFT", 12, -34)
paste:SetMaxLetters(0)
local pasteBtn = G.MakeButton(win, 104, 20)
pasteBtn:SetPoint("LEFT", pasteBg, "RIGHT", 6, 0)
pasteBtn:SetScript("OnClick", function(self)
	paste:SetFocus()
	paste:HighlightText()
	self:SetText(L.SH_PRESS_V)
end)
paste:HookScript("OnEditFocusLost", function() pasteBtn:SetText(L.SH_PASTE) end)
local pasteHint = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
pasteHint:SetPoint("LEFT", pasteBg, "LEFT", 8, 0)
local charPick = G.MakeButton(win, 300, 20)
charPick:SetPoint("TOPLEFT", 12, -34)
local searchBg, search = G.EditBox(win, 180, true)
local filterBtn = G.MakeButton(win, 150, 20)
filterBtn:SetPoint("LEFT", searchBg, "RIGHT", 8, 0)
if G.FitText then G.FitText(filterBtn) end
local allOff = G.MakeButton(win, 80, 20)
local allOn = G.MakeButton(win, 80, 20)
allOn:SetPoint("RIGHT", allOff, "LEFT", -6, 0)
local area = CreateFrame("Frame", nil, win)
area:SetPoint("BOTTOMRIGHT", -6, 96)
local list = G.MakeList(area, 24)
local count = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
count:SetPoint("BOTTOMLEFT", 12, 76)
local outBg, out = G.EditBox(win, 426)
outBg:SetPoint("BOTTOMLEFT", 12, 44)
out:SetMaxLetters(0)
out:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
out:SetScript("OnMouseUp", function(self) self:SetFocus() self:HighlightText() end)
local copyBtn = G.MakeButton(win, 104, 20)
copyBtn:SetPoint("LEFT", outBg, "RIGHT", 6, 0)
copyBtn:SetScript("OnClick", function(self)
	out:SetFocus()
	out:HighlightText()
	self:SetText(L.SH_PRESS_C)
end)
out:HookScript("OnEditFocusLost", function() copyBtn:SetText(L.SH_COPY) end)
local outHint = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
outHint:SetPoint("BOTTOMLEFT", 12, 20)
local takeBtn = G.MakeButton(win, 160, 24)
takeBtn:SetPoint("BOTTOMRIGHT", -12, 12)

-- st: was gerade offen ist. def: Beschreibung vom Tool
local st = { mode = "export", rows = {}, sel = {}, f = "all", search = nil }
local def

local function rowsFrom(entries)
	local rows = {}
	for _, e in ipairs(entries or {}) do
		local ok, r = pcall(def.rowOf, e)
		if ok and r and r.key then
			r.entry = e
			r.search = (r.text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower()
			rows[#rows + 1] = r
		end
	end
	return rows
end
local function setRows(entries)
	st.entries, st.rows, st.sel = entries, rowsFrom(entries), {}
	for _, r in ipairs(st.rows) do st.sel[r.key] = not r.off or nil end
end
local function shown()
	local o = {}
	for _, r in ipairs(st.rows) do
		local ok = true
		if st.search and not r.search:find(st.search, 1, true) then ok = false end
		if ok and st.f ~= "all" and r.group ~= st.f then ok = false end
		if ok then o[#o + 1] = r end
	end
	return o
end
local function chosen()
	local o = {}
	for _, r in ipairs(st.rows) do
		if st.sel[r.key] then o[#o + 1] = r.entry end
	end
	return o
end
local function diffOf(r)
	if not def.diff then return nil end
	local ok, d = pcall(def.diff, r.entry)
	return ok and d or nil
end

local draw
draw = function()
	if not win:IsShown() or not def then return end
	local m = st.mode
	local imp, fromChar = m ~= "export", m == "char"
	win.title:SetText(def.name())
	tabs.export:SetText(L.SH_SHARE)
	tabs.import:SetText(L.SH_IMPORT)
	tabs.char:SetText(L.SH_TAB_CHAR)
	for k, b in pairs(tabs) do
		b:SetActive(k == m)
		b:SetShown(k ~= "char" or def.fromChar ~= nil)
	end
	pasteBg:SetShown(m == "import")
	pasteBtn:SetShown(m == "import")
	if not paste:HasFocus() then pasteBtn:SetText(L.SH_PASTE) end
	pasteHint:SetShown(m == "import" and (paste:GetText() or "") == "")
	pasteHint:SetText(L.SH_IMPORT_HINT)
	charPick:SetShown(fromChar)
	charPick:SetText(st.char and L.SH_PICKCHAR:format(st.char) or L.SH_PICKCHAR_NONE)
	outBg:SetShown(not imp)
	copyBtn:SetShown(not imp)
	if not out:HasFocus() then copyBtn:SetText(L.SH_COPY) end
	outHint:SetShown(not imp)
	outHint:SetText(L.SH_SHARE_HINT)
	takeBtn:SetShown(imp)
	local top = imp and -64 or -34
	searchBg:ClearAllPoints()
	searchBg:SetPoint("TOPLEFT", 12, top)
	allOff:ClearAllPoints()
	allOff:SetPoint("TOPRIGHT", -12, top)
	area:SetPoint("TOPLEFT", 6, top - 26)
	allOn:SetText(L.SH_ALL_ON)
	allOff:SetText(L.SH_ALL_OFF)
	filterBtn:SetText(L.SH_FILTER:format(st.f == "all" and L.SH_F_ALL or st.f))
	if search.SetPlaceholder then pcall(search.SetPlaceholder, search, L.SH_SEARCH) end
	local n = 0
	for _, r in ipairs(st.rows) do if st.sel[r.key] then n = n + 1 end end
	count:SetText(L.SH_CHOSEN:format(n, #st.rows))
	if st.bad then count:SetText("|cffff6060" .. (fromChar and L.SH_NOCHARS or L.SH_BAD) .. "|r") end
	takeBtn:SetText(L.SH_TAKE:format(n))
	local rows = shown()
	list:Set(#rows, function(row, i)
		local r = rows[i]
		row.hasIcon = r.icon ~= nil
		if r.icon then row.icon:SetTexture(r.icon) end
		local box = st.sel[r.key] and "|TInterface\\Buttons\\UI-CheckBox-Check:16:16|t " or "|TInterface\\Buttons\\UI-CheckBox-Up:16:16|t "
		row.text:SetText((r.off and "" or box) .. (r.text or ""))
		row.text:SetTextColor(1, 1, 1)
		row.right:SetText((r.right or "") .. (r.group and ("  |cff808080" .. r.group .. "|r") or ""))
		row.right:SetTextColor(0.85, 0.85, 0.85)
		local d = imp and diffOf(r)
		if d then
			row.two, row.h = true, 34
			if row.price then row.price:SetText("") end
			row.sub:SetText(d == "same" and L.SH_SAME or ("|cffff9933" .. L.SH_MINE:format(d) .. "|r"))
		end
		row:SetScript("OnClick", function()
			st.sel[r.key] = not r.off and not st.sel[r.key] or nil
			draw()
		end)
		row:SetScript("OnEnter", function(self)
			if r.item then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				pcall(GameTooltip.SetItemByID, GameTooltip, r.item)
				GameTooltip:Show()
			elseif r.tip then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(r.tip, 1, 1, 1, true)
				GameTooltip:Show()
			end
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end)
	if not imp and not out:HasFocus() then out:SetText(def.tag .. "1:" .. (ser(def.pack and def.pack(chosen()) or chosen()) or "{}")) end
end
Share.Refresh = function() draw() end
search:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	st.search = t ~= "" and t:lower() or nil
	draw()
end)
local function setAll(on)
	for _, r in ipairs(shown()) do st.sel[r.key] = on and not r.off or nil end
	draw()
end
allOn:SetScript("OnClick", function() setAll(true) end)
allOff:SetScript("OnClick", function() setAll(false) end)
filterBtn:SetScript("OnClick", function(self)
	if menu:IsShown() then menu:Hide() return end
	local entries = { { text = L.SH_F_ALL, active = st.f == "all", fn = function() st.f = "all" draw() end } }
	local seen, names = {}, {}
	for _, r in ipairs(st.rows) do
		if r.group and not seen[r.group] then
			seen[r.group] = true
			names[#names + 1] = r.group
		end
	end
	for _, g in ipairs(names) do
		entries[#entries + 1] = { text = g, active = st.f == g, fn = function() st.f = g draw() end }
	end
	openMenu(entries, self)
end)
paste:HookScript("OnTextChanged", function(self)
	if st.mode ~= "import" or not def then return end
	local text = (self:GetText() or ""):gsub("%s+$", ""):gsub("^%s+", "")
	local body = text:match("^" .. def.tag .. "1:(.*)$")
	local data = body and deser(body)
	-- eigene Pruefung vom Tool: gibt die Eintraege zurueck oder nil, wenn etwas nicht stimmt
	if def.open and data ~= nil then data = def.open(data) end
	-- kein Tool hat so viele Eintraege
	if type(data) == "table" and #data > MAX_ROWS then data = nil end
	st.bad = text ~= "" and type(data) ~= "table"
	setRows(type(data) == "table" and data or {})
	draw()
end)
local function loadChar(c)
	st.char = c and c.name or nil
	setRows(c and def.fromChar and def.fromChar(c.data) or {})
	draw()
end
charPick:SetScript("OnClick", function(self)
	if menu:IsShown() then menu:Hide() return end
	local entries = {}
	for _, c in ipairs(Share.OtherChars()) do
		entries[#entries + 1] = { text = c.name, active = st.char == c.name, fn = function() loadChar(c) end }
	end
	if #entries > 0 then openMenu(entries, self) end
end)
local function take(over)
	local list2 = {}
	for _, r in ipairs(st.rows) do
		if st.sel[r.key] and (over or not diffOf(r)) then list2[#list2 + 1] = r.entry end
	end
	local ok, n, msg = pcall(def.apply, list2, over)
	print(G.CHAT_BASE .. (ok and msg or L.SH_DONE:format(ok and n or 0)))
	-- false: noch nicht moeglich, Fenster offen lassen
	if ok and n == false then return end
	win:Hide()
	G.Changed()
end
takeBtn:SetScript("OnClick", function()
	local diff = 0
	for _, r in ipairs(st.rows) do
		if st.sel[r.key] then
			local d = diffOf(r)
			if d and d ~= "same" then diff = diff + 1 end
		end
	end
	if diff == 0 then
		take(false)
		return
	end
	G.Ask(L.SH_ASK_OVER:format(diff), function() take(true) end,
		{ yes = L.SH_OVER_YES, alt = L.SH_OVER_NO, onAlt = function() take(false) end, no = CANCEL })
end)
G.OnChange(function() if win:IsShown() then draw() end end)

-- nachgeladene Item Namen in die Liste holen, die Haken bleiben
if G.OnItemNames then
	G.OnItemNames(function()
		if not win:IsShown() or not def then return end
		local sel = st.sel
		setRows(st.entries)
		st.sel = sel
		draw()
	end)
end

-- d: { tag, name(), entries(), rowOf(e), diff(e), apply(list, over), fromChar(data) }, dazu wenn der Text anders aufgebaut ist: open(data), pack(list)
function Share.Open(d, mode)
	def = d
	st.mode, st.f, st.search, st.bad, st.char = mode, "all", nil, nil, nil
	st.rows, st.sel = {}, {}
	search:SetText("")
	paste:SetText("")
	menu:Hide()
	win:Show()
	win:Raise()
	if mode == "export" then
		setRows(d.entries())
	elseif mode == "char" then
		local chars = Share.OtherChars()
		st.bad = #chars == 0
		if #chars == 1 then loadChar(chars[1]) return end
	end
	draw()
	if mode == "import" then paste:SetFocus() end
end
function Share.Hide() win:Hide() end
-- Teile vom Fenster fuer den Test Harness
Share.Parts = { win = win, paste = paste, out = out, take = takeBtn, count = count, rows = function() return st.rows, st.sel end }
for k, b in pairs(tabs) do
	b:SetScript("OnClick", function() if def then Share.Open(def, k) end end)
end
-- ein Knopf pro Tool, oben rechts in der Seitenleiste neben "Einstellungen". Oeffnet das Fenster mit den Reitern
Share.Buttons = {} -- fuer den Test Harness
function Share.Button(parent, d)
	local b = G.MakeButton(parent, 96, 20)
	b:SetPoint("TOPRIGHT", -10, -9)
	if G.FitText then G.FitText(b) end
	b:SetScript("OnClick", function() Share.Open(d, "export") end)
	G.Tip(b, function() return L.SH_BTN_TIP end)
	b:SetScript("OnShow", function(self) self:SetText(L.SH_BTN) end)
	b:SetText(L.SH_BTN)
	Share.Buttons[#Share.Buttons + 1] = b
	return b
end
