-- Keine Zeit Guild: Grundfenster der Gilde. Start, Hilfen, Texte, Minimap Knopf.
-- Die einzelnen Teile (Berufe, Gildenbank ...) sind eigene Addons und tragen sich hier ein.
local ADDON, NS = ...
-- alle Teile arbeiten mit derselben Tabelle
KeineZeitGuild = NS

NS.CHAT = "|cffc41e3aKeine Zeit:|r "
NS.ICON = "Interface\\AddOns\\KeineZeitGuild\\Media\\minimap.png"

function NS.Secret(v) return issecretvalue ~= nil and issecretvalue(v) end

local function pack(...) return { n = select("#", ...), ... } end

-- sicherer Aufruf ueber den Pfad, gibt bei Fehler oder fehlender Funktion nichts zurueck
function NS.Call(path, ...)
	local f = _G
	for part in path:gmatch("[^%.]+") do
		f = type(f) == "table" and f[part] or nil
	end
	if type(f) ~= "function" then return nil end
	-- Anzahl mitnehmen: Rueckgaben koennen mittendrin nil sein
	local r = pack(pcall(f, ...))
	if not r[1] then return nil end
	return unpack(r, 2, r.n)
end

-- voller Name mit Nachname, so wie er auch als Absender im Gildenkanal steht
function NS.Me()
	local n = NS.Call("GetUnitName", "player", true)
	if type(n) ~= "string" or NS.Secret(n) or n == "" then n = UnitName("player") end
	return n
end

function NS.Now() return NS.Call("GetServerTime") or time() end

-- Name ohne Realm Anhang
function NS.Short(name)
	if type(name) ~= "string" then return name end
	return (name:gsub("%-[^%-]+$", ""))
end

------------------------------------------------------------
-- Meldungen an die Fenster (entprellt)
------------------------------------------------------------
local listeners, pending = {}, false
function NS.OnChange(fn) listeners[#listeners + 1] = fn end
function NS.Changed()
	NS.version = (NS.version or 0) + 1
	if pending then return end
	pending = true
	C_Timer.After(0.2, function()
		pending = false
		for _, fn in ipairs(listeners) do pcall(fn) end
	end)
end

------------------------------------------------------------
-- Texte deutsch und englisch. Jeder Teil haengt seine eigenen Texte mit NS.AddTexts an
------------------------------------------------------------
local de, en = {}, {}
function NS.AddTexts(d, e)
	for k, v in pairs(d or {}) do de[k] = v end
	for k, v in pairs(e or {}) do en[k] = v end
end
function NS.Lang()
	local lang = KeineZeitGuildDB and KeineZeitGuildDB.lang
	if lang ~= "de" and lang ~= "en" then lang = (GetLocale() == "deDE") and "de" or "en" end
	return lang
end
NS.L = setmetatable({}, { __index = function(_, k)
	return (NS.Lang() == "de" and de or en)[k] or k
end })
local L = NS.L
NS.AddTexts({
	TITLE = "Keine Zeit Gilde", SETTINGS = "Einstellungen", GENERAL = "Allgemein",
	MM_LEFT = "Linksklick: Fenster", MM_DRAG = "Ziehen: verschieben",
	OPT_LANG = "Sprache", OPT_AUTO = "Automatisch", OPT_THEME = "Aussehen", OPT_SCALE = "Grösse",
	OPT_RESET_WIN = "Fenster zurücksetzen", OPT_MINIMAP = "Minimap Knopf anzeigen",
	OPT_OFA = "In OneForAll anzeigen",
	OPT_OFA_TIP = "Alles läuft dann im Fenster von OneForAll, im Reiter Plugins (Puzzle Symbol) gibt es eine Karte pro Teil. Der Minimap Knopf und /keinezeit öffnen weiterhin das eigene Fenster, falls dort mal etwas nicht geht.",
	OPT_OFA_RELOAD = "Damit das wirkt, muss das Interface neu geladen werden. Jetzt neu laden?",
	OPT_MINIMAP_TIP = "Ohne Knopf öffnest du das Fenster mit /keinezeit.",
	GENERAL_HINT = "Diese Einstellungen gelten für alle Teile vom Gilden Addon.",
	HISTORY = "Versionsverlauf",
}, {
	TITLE = "Keine Zeit Guild", SETTINGS = "Settings", GENERAL = "General",
	MM_LEFT = "Left click: window", MM_DRAG = "Drag: move",
	OPT_LANG = "Language", OPT_AUTO = "Automatic", OPT_THEME = "Look", OPT_SCALE = "Size",
	OPT_RESET_WIN = "Reset window", OPT_MINIMAP = "Show minimap button",
	OPT_OFA = "Show inside OneForAll",
	OPT_OFA_TIP = "Everything then runs in the OneForAll window, the Plugins tab (jigsaw symbol) gets one card per part. The minimap button and /keinezeit still open the own window, in case something does not work there.",
	OPT_OFA_RELOAD = "The interface has to be reloaded for this. Reload now?",
	OPT_MINIMAP_TIP = "Without the button, open the window with /keinezeit.",
	GENERAL_HINT = "These settings apply to all parts of the guild addon.",
	HISTORY = "Version history",
})

-- Versionsverlauf: sehr knapp, nur was fuer die Spieler wichtig ist. Neueste Version zuoberst
NS.History = {
	{ "1.1.1",
		de = { "Banner der Gilde oben im Fenster, auf der Seite Allgemein und in OneForAll" },
		en = { "Guild banner at the top of the window, on the General page and in OneForAll" } },
	{ "1.1",
		de = {
			"Berufe: Salzstreuer der Lederverarbeiter als Abklingzeit",
			"Berufe: deine Chars stehen bei Abklingzeiten und Mitglieder oben",
			"Berufe: Haken Erinnern pro Abklingzeit, Transmutieren aufklappbar",
			"Berufe: pro Char festlegen, ob die Gilde ihn sieht, private Chars siehst du selbst trotzdem",
			"Berufe: Rezepte, die beim Aufheben gebunden werden, sind in der Suche ausgeblendet, im Filter zuschaltbar",
			"Auf Wunsch alles im Fenster von OneForAll, Abklingzeiten auf dessen Infoleiste",
		},
		en = {
			"Professions: leatherworkers' Salt Shaker as a cooldown",
			"Professions: your chars at the top of cooldowns and members",
			"Professions: Remind box per cooldown, Transmute can be expanded",
			"Professions: choose per char whether the guild sees it, you still see your private chars",
			"Professions: bind on pickup recipes are hidden in Search, can be shown in the filter",
			"Optional: everything inside the OneForAll window, cooldowns on its info bar",
		} },
	{ "1.0",
		de = {
			"Ein Fenster für alle Teile vom Gilden Addon, links die Leiste zum Wechseln",
			"Aussehen Classic oder ElvUI, Deutsch oder Englisch, Fenster in der Grösse ziehbar",
			"Berufe: wer in der Gilde was herstellen kann, mit Material, Bestand und AH Preisen",
			"Berufe: Abklingzeiten, Mitglieder mit Main und Twinks, Anflüstern mit fertigem Text",
			"Abgleich läuft von selbst über die Gilde",
		},
		en = {
			"One window for all parts of the guild addon, switch with the bar on the left",
			"Classic or ElvUI look, German or English, resizable window",
			"Professions: who in the guild can craft what, with materials, stock and AH prices",
			"Professions: cooldowns, members with main and alts, whisper with a ready text",
			"Syncing runs by itself through the guild",
		} },
}

------------------------------------------------------------
-- Minimap Knopf
------------------------------------------------------------
local mb = CreateFrame("Button", "KeineZeitGPMinimapButton", Minimap)
mb:SetSize(31, 31)
mb:SetFrameStrata("MEDIUM")
mb:SetFrameLevel(8)
mb:RegisterForClicks("LeftButtonUp")
mb:RegisterForDrag("LeftButton")
mb:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
local mbIcon = mb:CreateTexture(nil, "BACKGROUND")
mbIcon:SetSize(20, 20)
mbIcon:SetPoint("CENTER", 0, 1)
mbIcon:SetTexture(NS.ICON)
local border = mb:CreateTexture(nil, "OVERLAY")
border:SetSize(53, 53)
border:SetPoint("TOPLEFT")
border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

local function place()
	local a = math.rad((NS.gdb and NS.gdb.angle) or 200)
	local r = (Minimap:GetWidth() / 2) + 5
	mb:ClearAllPoints()
	mb:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
mb:SetScript("OnDragStart", function(self)
	self:SetScript("OnUpdate", function()
		local mx, my = Minimap:GetCenter()
		local cx, cy = GetCursorPosition()
		local s = Minimap:GetEffectiveScale()
		NS.gdb.angle = math.deg(math.atan2(cy / s - my, cx / s - mx))
		place()
	end)
end)
mb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
mb:SetScript("OnClick", function()
	-- immer das eigene Fenster, auch wenn OneForAll eingestellt ist
	if NS.ToggleOwn then NS.ToggleOwn() end
end)
mb:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:AddLine(L.TITLE)
	if NS.Counts then
		local a, b = NS.Counts()
		GameTooltip:AddLine(L.STATUS:format(a, b), 1, 1, 1)
	end
	GameTooltip:AddLine(L.MM_LEFT, 0.7, 0.7, 0.7)
	GameTooltip:AddLine(L.MM_DRAG, 0.7, 0.7, 0.7)
	GameTooltip:Show()
end)
mb:SetScript("OnLeave", function() GameTooltip:Hide() end)
function NS.ApplyMinimap()
	mb:SetShown(not NS.gdb or NS.gdb.minimap ~= false)
end

------------------------------------------------------------
-- Start
------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, arg)
	if event == "ADDON_LOADED" and arg == ADDON then
		-- gemeinsame Einstellungen: Sprache, Aussehen, Groesse, Minimap Knopf
		KeineZeitGuildDB = KeineZeitGuildDB or {}
		NS.gdb = KeineZeitGuildDB
	elseif event == "PLAYER_LOGIN" then
		place()
		NS.ApplyMinimap()
		-- die Teile haengen ihren Start hier an
		for _, fn in ipairs(NS.starts) do pcall(fn) end
	end
end)
NS.starts = {}
function NS.OnStart(fn) NS.starts[#NS.starts + 1] = fn end

SLASH_KEINEZEITGUILD1 = "/keinezeit"
SlashCmdList["KEINEZEITGUILD"] = function() if NS.ToggleOwn then NS.ToggleOwn() end end
