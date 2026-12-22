-- Keine Zeit Guild Professions: Einstellungen als Seite im Hauptfenster, dazu das Menue am Minimap Knopf
local NS = KeineZeitGuild
local L = NS.L

local win = NS.MainWin
local page = CreateFrame("Frame", nil, win)
page:SetPoint("TOPLEFT", NS.MAIN_LEFT, -NS.MAIN_TOP - (NS.PROF_TOP_EXTRA or 0))
page:SetPoint("BOTTOMRIGHT", -8, NS.MAIN_BOTTOM)
page:Hide()
NS.OptionsPage = page

local LEFT_W = 380
local left = NS.Panel(page)
left:SetPoint("TOPLEFT", 0, 0)
left:SetPoint("BOTTOMLEFT", 0, 0)
left:SetWidth(LEFT_W)
local right = NS.Panel(page)
right:SetPoint("TOPLEFT", left, "TOPRIGHT", 4, 0)
right:SetPoint("BOTTOMRIGHT", 0, 0)

local refresh
local texts = {}   -- Beschriftungen, die bei Sprachwechsel neu gesetzt werden

local function label(parent, key, x, y, font)
	local t = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormalSmall")
	t:SetPoint("TOPLEFT", x, y)
	texts[#texts + 1] = { t, key }
	return t
end

local function check(parent, key, x, y, get, set, tipKey)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetSize(22, 22)
	c:SetPoint("TOPLEFT", x, y)
	local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	t:SetPoint("LEFT", c, "RIGHT", 2, 0)
	texts[#texts + 1] = { t, key }
	c.get = get
	c:SetScript("OnClick", function(self)
		set(self:GetChecked() and true or false)
		NS.Changed()
	end)
	if tipKey then
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L[tipKey], 1, 1, 1, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return c
end

local function button(parent, key, w, x, y, onClick)
	local b = NS.MakeButton(parent, w, 22)
	b:SetPoint("TOPLEFT", x, y)
	b:SetScript("OnClick", onClick)
	if key then texts[#texts + 1] = { b, key } end
	return b
end

local function stepper(parent, x, y, onStep)
	local minus = button(parent, nil, 24, x, y, function() onStep(-1) end)
	minus:SetText("-")
	local t = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	t:SetPoint("LEFT", minus, "RIGHT", 6, 0)
	t:SetWidth(70)
	local plus = NS.MakeButton(parent, 24, 22)
	plus:SetPoint("LEFT", t, "RIGHT", 6, 0)
	plus:SetText("+")
	plus:SetScript("OnClick", function() onStep(1) end)
	return t
end

local opts = function() return NS.db.opts end
local checks = {}

------------------------------------------------------------
-- linke Spalte: Allgemein
------------------------------------------------------------
label(left, "OPT_VIEW", 10, -10)
checks[#checks + 1] = check(left, "OPT_NOADDON", 8, -24, function() return opts().showNoAddon ~= false end, function(v) opts().showNoAddon = v end)
checks[#checks + 1] = check(left, "OPT_MISSING", 8, -46, function() return opts().showMissing ~= false end, function(v) opts().showMissing = v end)
checks[#checks + 1] = check(left, "OPT_CHAT", 8, -68, function() return opts().chatScan ~= false end, function(v) opts().chatScan = v end)

checks[#checks + 1] = check(left, "OPT_PROFBTN", 8, -90, function() return opts().profButton ~= false end, function(v)
	opts().profButton = v
	if NS.AttachProfButton then NS.AttachProfButton() end
end)
checks[#checks + 1] = check(left, "OPT_PRICES", 8, -112, function() return opts().prices ~= false end, function(v) opts().prices = v end)
checks[#checks + 1] = check(left, "OPT_PSHARE", 8, -134, function() return opts().priceShare ~= false end, function(v)
	opts().priceShare = v
	if v and NS.PriceShareCheck then NS.PriceShareCheck() end
	NS.Changed()
end, "OPT_PSHARE_TIP")
label(left, "OPT_PRICE_SRC", 10, -164)
local srcBtns = {}
for i, key in ipairs({ "auto", "auctionator", "tsm" }) do
	local b = NS.MakeToggle(left, 112)
	b:SetPoint("TOPLEFT", 10 + (i - 1) * 116, -180)
	b:SetScript("OnClick", function()
		opts().priceSource = key ~= "auto" and key or nil
		NS.Changed()
	end)
	srcBtns[key] = b
end

label(left, "OPT_SORT", 10, -212)
local sortBtns = {}
for i, key in ipairs({ "guild", "name" }) do
	local b = NS.MakeToggle(left, 170)
	b:SetPoint("TOPLEFT", 10 + (i - 1) * 174, -228)
	b:SetScript("OnClick", function()
		opts().defSort = key
		NS.Changed()
	end)
	sortBtns[key] = b
end

label(left, "OPT_WHISPER", 10, -260)
local wBg, wBox = NS.EditBox(left, LEFT_W - 20)
wBg:SetPoint("TOPLEFT", 10, -276)
wBox:SetScript("OnTextChanged", function(self, user)
	if not user then return end
	local t = self:GetText() or ""
	opts().whisper = t ~= "" and t or nil
end)

-- Brief an den Hersteller: erste und letzte Zeile, dazwischen steht immer, was er herstellen soll
local function mailBox(key, opt, std, y)
	label(left, key, 10, y)
	local bg, box = NS.EditBox(left, LEFT_W - 20)
	bg:SetPoint("TOPLEFT", 10, y - 15)
	if box.SetMaxLetters then box:SetMaxLetters(120) end
	box:SetScript("OnTextChanged", function(self, user)
		if not user then return end
		local t = self:GetText() or ""
		-- leer oder unveraendert: wieder der normale Text
		if t == "" or t == L[std] then t = nil end
		opts()[opt] = t
	end)
	box.fill = function()
		if not box:HasFocus() then box:SetText(opts()[opt] or L[std]) end
	end
	return box
end
local hiBox = mailBox("OPT_MAIL_HI", "mailHi", "SHOP_PREP_HI", -304)
local byeBox = mailBox("OPT_MAIL_BYE", "mailBye", "SHOP_PREP_BYE", -347)

-- nur Offiziere: Preis Verlauf fuer die Webseite behalten, bis der Server die Daten hat
local arch = check(left, "OPT_ARCH", 8, -390, function() return opts().histArchive == true end, function(v) opts().histArchive = v or nil end, "OPT_ARCH_TIP")
checks[#checks + 1] = arch
local archText = texts[#texts][1]

------------------------------------------------------------
-- rechte Spalte: Daten und eigene Charaktere
------------------------------------------------------------
label(right, "OPT_DATA", 10, -10)
checks[#checks + 1] = check(right, "OPT_SHARE_CD", 8, -24, function() return opts().shareCD ~= false end, function(v)
	opts().shareCD = v
	NS.OwnChanged(true)
end)
label(right, "OPT_PURGE", 10, -54, "GameFontHighlightSmall")
local PURGE = { 30, 60, 90, 180, 365, 0 }   -- 0 = nie aufraeumen
local purgeText = stepper(right, 10, -70, function(d)
	local cur, idx = opts().purgeDays or 90, 3
	for i, v in ipairs(PURGE) do
		if v == cur then idx = i end
	end
	opts().purgeDays = PURGE[math.max(1, math.min(#PURGE, idx + d))]
	refresh()
end)

label(right, "OPT_CHARS", 10, -104)
local hMain = label(right, "OPT_MAIN", 0, 0, "GameFontDisableSmall")
local hShare = label(right, "OPT_SHARE", 0, 0, "GameFontDisableSmall")
local hExtra = label(right, "OPT_EXTRA", 0, 0, "GameFontDisableSmall")
local charBox = NS.Panel(right)
charBox:SetPoint("TOPLEFT", 8, -122)
charBox:SetPoint("BOTTOMRIGHT", -8, 38)
hMain:ClearAllPoints()
-- Ueberschriften mittig ueber ihren Haken, mit genug Abstand
hMain:SetPoint("BOTTOM", charBox, "TOPRIGHT", -194, 3)
hShare:Hide()
hExtra:Hide()
hShare:ClearAllPoints()
hShare:SetPoint("BOTTOM", charBox, "TOPRIGHT", -124, 3)
hExtra:ClearAllPoints()
hExtra:SetPoint("BOTTOM", charBox, "TOPRIGHT", -50, 3)
local rows = {}

local resend = NS.MakeButton(right, 150, 22)
resend:SetPoint("BOTTOMLEFT", 8, 8)
resend:SetScript("OnClick", function()
	if NS.ResendAll then NS.ResendAll() end
	print(NS.CHAT_PROF .. L.SYNC_OK)
end)
texts[#texts + 1] = { resend, "OPT_RESEND" }
local wipeBtn = NS.MakeButton(right, 150, 22)
wipeBtn:SetPoint("LEFT", resend, "RIGHT", 6, 0)
wipeBtn:SetScript("OnClick", function()
	-- Text in der gerade gewaehlten Sprache
	NS.Ask(L.OPT_WIPE_ASK, function() NS.WipeData() end)
end)
texts[#texts + 1] = { wipeBtn, "OPT_WIPE" }
-- Notfall fuer Offiziere: neuer versteckter Kanal, falls jemand Fremdes den alten uebernommen hat
local chanBtn = NS.MakeButton(right, 150, 22)
chanBtn:SetPoint("LEFT", wipeBtn, "RIGHT", 6, 0)
chanBtn:SetScript("OnClick", function() if NS.NewPingChannel then NS.NewPingChannel() end end)
chanBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.OPT_CHAN, 1, 1, 1)
	GameTooltip:AddLine(L.OPT_CHAN_TIP, 1, 0.82, 0, true)
	GameTooltip:Show()
end)
chanBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
texts[#texts + 1] = { chanBtn, "OPT_CHAN" }
-- die Knoepfe teilen sich die Breite, damit keiner ueber den Rand geht
local function fitButtons()
	local w = right:GetWidth()
	if type(w) ~= "number" or w < 100 then return end
	local n = chanBtn:IsShown() and 3 or 2
	local bw = math.min(150, math.floor((w - 16 - (n - 1) * 6) / n))
	for _, b in ipairs({ resend, wipeBtn, chanBtn }) do b:SetWidth(bw) end
end
right:HookScript("OnSizeChanged", fitButtons)

function NS.WipeData()
		local db = NS.db
		-- Einstellungen und die Liste der eigenen Chars bleiben, alles Gesammelte geht weg
		-- eigene Chars und ihre Freigaben bleiben
		local own = {}
		for n, c in pairs(db.chars) do if db.myChars[n] then own[n] = c end end
		db.chars, db.g, db.all, db.out, db.names, db.icons = own, {}, {}, {}, {}, {}
		db.rcat, db.cats, db.trainer, db.tnpc, db.vnpc, db.vsell = {}, {}, {}, {}, {}, {}
		db.lastSync = nil
		NS.ScanProfessions()
		NS.ScanBlizzard()
		NS.Changed()
		print(NS.CHAT_PROF .. L.OPT_WIPE_DONE)
end

local function smallCheck(parent, tipKey)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetSize(22, 22)
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L[tipKey], 1, 1, 1, true)
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return c
end

refresh = function()
	if not page:IsShown() then return end
	local db = NS.db
	for _, e in ipairs(texts) do e[1]:SetText(L[e[2]]) end
	for _, c in ipairs(checks) do c:SetChecked(c.get()) end
	srcBtns.auto.t:SetText(L.OPT_AUTO)
	srcBtns.auctionator.t:SetText("Auctionator")
	srcBtns.tsm.t:SetText("TSM")
	local psrc = db.opts.priceSource or "auto"
	for key, b in pairs(srcBtns) do b:SetActive(key == psrc) end
	sortBtns.guild.t:SetText(L.F_S_GUILD)
	sortBtns.name.t:SetText(L.F_S_NAME)
	local sort = db.opts.defSort == "name" and "name" or "guild"
	for key, b in pairs(sortBtns) do b:SetActive(key == sort) end
	local pd = db.opts.purgeDays or 90
	purgeText:SetText(pd == 0 and L.NEVER or (pd .. " " .. L.DAYS))
	chanBtn:SetShown(NS.CanOfficer and NS.CanOfficer() or false)
	fitButtons()
	arch:SetShown(chanBtn:IsShown())
	archText:SetShown(chanBtn:IsShown())
	if not wBox:HasFocus() then wBox:SetText(db.opts.whisper or L.WHISPER) end
	hiBox.fill()
	byeBox.fill()

	local names = {}
	for name in pairs(db.myChars) do names[#names + 1] = name end
	table.sort(names)
	for i, name in ipairs(names) do
		local r = rows[i]
		if not r then
			r = CreateFrame("Frame", nil, charBox)
			r:SetHeight(24)
			r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 24)
			r:SetPoint("RIGHT", -4, 0)
			r:EnableMouse(true)
			r.extra = smallCheck(r, "OPT_EXTRA_TIP")
			r.extra:SetPoint("RIGHT", -35, 0)
			r.share = smallCheck(r, "OPT_SHARE_TIP")
			r.share:SetPoint("RIGHT", -109, 0)
			r.main = smallCheck(r, "OPT_MAIN_TIP")
			r.main:SetPoint("RIGHT", -179, 0)
			r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			r.text:SetPoint("LEFT", 4, 0)
			r.text:SetPoint("RIGHT", r.main, "LEFT", -4, 0)
			r.text:SetJustifyH("LEFT")
			r.text:SetWordWrap(false)
			rows[i] = r
		end
		r.share:Hide()
		r.extra:Hide()
		local c = db.chars[name]
		local profs = {}
		for line, p in pairs(c and c.profs or {}) do profs[#profs + 1] = NS.ProfName(line) .. " " .. (p.rank or 0) end
		table.sort(profs)
		r.text:SetText(name)
		r.main:SetChecked(db.main == name)
		r.share:SetChecked(db.myChars[name].share ~= false)
		r.extra:SetChecked(c and c.extra == true)
		r.main:SetScript("OnClick", function()
			db.main = name
			for n in pairs(db.myChars) do
				if db.chars[n] then db.chars[n].main = name end
			end
			NS.OwnChanged(true)
		end)
		r.share:SetScript("OnClick", function(self)
			db.myChars[name].share = self:GetChecked() and true or false
			NS.OwnChanged(true)
		end)
		r.extra:SetScript("OnClick", function(self)
			if c then c.extra = self:GetChecked() and true or nil end
			NS.OwnChanged(true)
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
			GameTooltip:AddLine(name)
			for _, p in ipairs(profs) do GameTooltip:AddLine(p, 1, 1, 1) end
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:Show()
	end
	for i = #names + 1, #rows do rows[i]:Hide() end
end
NS.RefreshOptions = function() refresh() end

------------------------------------------------------------
-- Hilfe Seite im Hauptfenster
------------------------------------------------------------
local help = NS.Panel(win)
help:SetPoint("TOPLEFT", NS.MAIN_LEFT, -NS.MAIN_TOP - (NS.PROF_TOP_EXTRA or 0))
help:SetPoint("BOTTOMRIGHT", -8, NS.MAIN_BOTTOM)
help:Hide()
NS.HelpPage = help
local hScroll = CreateFrame("ScrollFrame", nil, help, "UIPanelScrollFrameTemplate")
hScroll:SetPoint("TOPLEFT", 10, -8)
hScroll:SetPoint("BOTTOMRIGHT", -28, 8)
local hContent = CreateFrame("Frame", nil, hScroll)
hContent:SetSize(100, 100)
hScroll:SetScrollChild(hContent)
-- Bilder der Hilfe, je eins pro Aussehen: Breite und Hoehe des Inhalts, der Rest der Datei ist schwarzer Rand
local HELP_IMG = {
	berufe_elvui = { w = 1024, h = 623, u = 1, v = 0.6084 },
	berufe_classic = { w = 1024, h = 623, u = 1, v = 0.6084 },
	suche_elvui = { w = 1024, h = 623, u = 1, v = 0.6084 },
	suche_classic = { w = 1024, h = 623, u = 1, v = 0.6084 },
	cd_elvui = { w = 1024, h = 366, u = 1, v = 0.7148 },
	cd_classic = { w = 1024, h = 366, u = 1, v = 0.7148 },
	mitglieder_elvui = { w = 1024, h = 326, u = 1, v = 0.6367 },
	mitglieder_classic = { w = 1024, h = 326, u = 1, v = 0.6367 },
}
-- neue Bilder aus dem Test Addon (HilfeBilder.lua, schreibt zusatz tools\screenshots_zuschneiden.py)
for k, v in pairs(NS.PROF_HELP_IMG or {}) do HELP_IMG[k] = v end
local hTexts, hImages = {}, {}

local function layoutHelp()
	local w = math.max(200, (help:GetWidth() or 600) - 44)
	hContent:SetWidth(w)
	local y, ti, ii = 0, 0, 0
	for _, sec in ipairs(NS.HelpText()) do
		ti = ti + 1
		local fs = hTexts[ti]
		if not fs then
			fs = hContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			fs:SetJustifyH("LEFT")
			fs:SetJustifyV("TOP")
			fs:SetSpacing(3)
			hTexts[ti] = fs
		end
		-- Ueberschrift gelb, Stichworte hellblau
		local out = { "|cffffd100" .. sec[1] .. "|r" }
		for i = 2, #sec do out[#out + 1] = "  " .. sec[i]:gsub("%[(.-)%]", "|cff7fc8ff%1|r") end
		fs:SetWidth(w)
		fs:SetText(table.concat(out, "\n"))
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", 0, -y)
		fs:Show()
		y = y + (fs:GetStringHeight() or 60) + 8
		-- das Bild passt zum gewaehlten Aussehen
		-- zum Aussehen OneForAll passen die dunklen Bilder von ElvUI
		local th = NS.Theme() == "ofa" and "elvui" or NS.Theme()
		local imgName = sec.img and (sec.img .. "_" .. th)
		local im = imgName and HELP_IMG[imgName]
		if im then
			ii = ii + 1
			local tex = hImages[ii]
			if not tex then
				tex = hContent:CreateTexture(nil, "ARTWORK")
				hImages[ii] = tex
			end
			local dw = math.min(w - 12, im.w)
			local dh = dw * im.h / im.w
			tex:SetTexture("Interface\\AddOns\\KeineZeitGuildProfessions\\Media\\help_" .. imgName .. ".png")
			tex:SetTexCoord(0, im.u, 0, im.v)
			tex:SetSize(dw, dh)
			tex:ClearAllPoints()
			tex:SetPoint("TOPLEFT", 12, -y)
			tex:Show()
			y = y + dh + 8
		end
		y = y + 10
	end
	for i = ti + 1, #hTexts do hTexts[i]:Hide() end
	for i = ii + 1, #hImages do hImages[i]:Hide() end
	hContent:SetHeight(math.max(100, y))
end

NS.RefreshHelp = function()
	if not help:IsShown() then return end
	layoutHelp()
	-- die Texthoehe steht erst nach dem ersten Zeichnen fest, darum einmal nachziehen
	C_Timer.After(0.05, function()
		if help:IsShown() then layoutHelp() end
	end)
end

-- Teile der Einstellungen fuer den Rundgang (Test Addon)
function NS.OptParts()
	return { wBox = wBox, hMain = hMain, rows = rows }
end
