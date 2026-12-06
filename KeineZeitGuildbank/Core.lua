-- Keine Zeit Guildbank, Etappe 0: Test, was WoW Forever fuer die Gildenbank hergibt.
-- Liest Rang, Faecher, Protokoll fuer Items und Gold, und schreibt mit, was bei Handel und Post passiert.
-- Das ist nur der Test. Die richtigen Seiten kommen danach und ersetzen diese Datei.
local ADDON = ...
local G = KeineZeitGuild
if not G or not G.AddModule then return end

local MAX_LINES = 700
local lines = {}
local page, edit, scroll

local function S(v)
	if G.Secret and G.Secret(v) then return "<geheim>" end
	if type(v) == "string" then return (v:gsub("|", "||")) end
	return tostring(v)
end
local function add(...)
	local t = {}
	for i = 1, select("#", ...) do t[i] = S((select(i, ...))) end
	lines[#lines + 1] = date("%H:%M:%S") .. "  " .. table.concat(t, " ")
	while #lines > MAX_LINES do table.remove(lines, 1) end
	if KeineZeitGuildbankTestDB then KeineZeitGuildbankTestDB.lines = lines end
	if edit and page and page:IsShown() then edit:SetText(table.concat(lines, "\n")) end
end
-- ein Fehler in einem Abschnitt soll den Rest nicht aufhalten
local function section(name, fn)
	add("== " .. name)
	local ok, err = pcall(fn)
	if not ok then add("FEHLER in", name, err) end
end
local function has(path)
	local f = _G
	for part in path:gmatch("[^%.]+") do f = type(f) == "table" and f[part] or nil end
	return type(f)
end

------------------------------------------------------------
-- Was gibt es ueberhaupt
------------------------------------------------------------
local FUNCS = {
	"GetNumGuildBankTabs", "GetGuildBankTabInfo", "GetGuildBankMoney", "GetGuildBankWithdrawMoney", "CanWithdrawGuildBankMoney",
	"QueryGuildBankLog", "GetNumGuildBankTransactions", "GetGuildBankTransaction",
	"GetNumGuildBankMoneyTransactions", "GetGuildBankMoneyTransaction", "GetGuildBankTabPermissions",
	"C_GuildBank.IsGuildBankEnabled", "C_GuildBank.FetchNumTabs",
	"GetGuildInfo", "IsGuildLeader", "C_GuildInfo.IsGuildOfficer", "GuildControlGetNumRanks", "GuildControlGetRankName",
	"GetNumGuildMembers", "GetGuildRosterInfo", "C_GuildInfo.GuildRoster",
	"GetTradePlayerItemInfo", "GetTradePlayerItemLink", "GetTradeTargetItemInfo", "GetTradeTargetItemLink",
	"GetPlayerTradeMoney", "GetTargetTradeMoney",
	"SendMail", "GetSendMailItem", "GetSendMailItemLink", "GetSendMailMoney", "GetSendMailCOD", "C_Mail.HasInboxMoney",
}
local function funcReport()
	section("Funktionen", function()
		local yes, no = {}, {}
		for _, f in ipairs(FUNCS) do
			if has(f) == "function" then yes[#yes + 1] = f else no[#no + 1] = f .. "(" .. has(f) .. ")" end
		end
		add("vorhanden:", table.concat(yes, ", "))
		add("fehlt:", #no > 0 and table.concat(no, ", ") or "nichts")
		add("MAX_GUILDBANK_TABS", MAX_GUILDBANK_TABS, "ATTACHMENTS_MAX_SEND", ATTACHMENTS_MAX_SEND, "MAX_TRADE_ITEMS", MAX_TRADE_ITEMS)
	end)
end

------------------------------------------------------------
-- Rang
------------------------------------------------------------
local function rankReport()
	section("Rang", function()
		local me = G.Me and G.Me() or UnitName("player")
		add("Ich:", me)
		add("GetGuildInfo(player):", G.Call("GetGuildInfo", "player"))
		add("IsGuildLeader:", G.Call("IsGuildLeader"), " IsGuildOfficer:", G.Call("C_GuildInfo.IsGuildOfficer"))
		local nr = tonumber(G.Call("GuildControlGetNumRanks")) or 0
		for i = 1, nr do add("Rang Nummer", i - 1, "heisst", G.Call("GuildControlGetRankName", i)) end
		G.Call("C_GuildInfo.GuildRoster")
		local n = tonumber(G.Call("GetNumGuildMembers")) or 0
		local counts, found, secret = {}, false, 0
		for i = 1, n do
			local name, rank, rankIndex = G.Call("GetGuildRosterInfo", i)
			if G.Secret(name) or G.Secret(rankIndex) then
				secret = secret + 1
			else
				if type(rankIndex) == "number" then counts[rankIndex] = (counts[rankIndex] or 0) + 1 end
				if type(name) == "string" and (name == me or name:gsub("%-[^%-]+$", "") == me) then
					found = true
					add("Ich in der Gildenliste:", name, "Rang", rank, "Nummer", rankIndex)
				end
			end
		end
		local out = {}
		for r = 0, 12 do
			if counts[r] then out[#out + 1] = r .. "=" .. counts[r] end
		end
		add("Mitglieder:", n, " pro Rang Nummer:", table.concat(out, " "), " geheim:", secret, " mich gefunden:", found)
	end)
end

------------------------------------------------------------
-- Gildenbank: Faecher und Protokoll
------------------------------------------------------------
local function readLogs()
	section("Protokoll Items", function()
		local tabs = tonumber(G.Call("GetNumGuildBankTabs")) or 0
		for t = 1, tabs do
			local n = tonumber(G.Call("GetNumGuildBankTransactions", t)) or 0
			add("Fach", t, "Einträge:", n)
			-- der erste und die letzten vier, so sieht man Reihenfolge und Zeitangabe
			local show = {}
			if n >= 1 then show[#show + 1] = 1 end
			for i = math.max(2, n - 3), n do show[#show + 1] = i end
			for _, i in ipairs(show) do
				add("  ", i, ":", G.Call("GetGuildBankTransaction", t, i))
			end
		end
	end)
	section("Protokoll Gold", function()
		local n = tonumber(G.Call("GetNumGuildBankMoneyTransactions")) or 0
		add("Einträge:", n)
		local show = {}
		if n >= 1 then show[#show + 1] = 1 end
		for i = math.max(2, n - 5), n do show[#show + 1] = i end
		for _, i in ipairs(show) do
			add("  ", i, ":", G.Call("GetGuildBankMoneyTransaction", i))
		end
	end)
	add("Reihenfolge der Werte Items: Art, Name, Link, Anzahl, Fach1, Fach2, Jahr, Monat, Tag, Stunde (jeweils: wie lange her)")
	add("Reihenfolge der Werte Gold: Art, Name, Betrag in Kupfer, Jahre, Monate, Tage, Stunden")
end
local function bankReport()
	section("Gildenbank", function()
		local tabs = tonumber(G.Call("GetNumGuildBankTabs")) or 0
		add("Fächer:", tabs, " Gold in Kupfer:", G.Call("GetGuildBankMoney"),
			" ich darf abheben:", G.Call("GetGuildBankWithdrawMoney"), " CanWithdraw:", G.Call("CanWithdrawGuildBankMoney"))
		if tabs == 0 then add("Keine Fächer gelesen. Steht das Fenster der Gildenbank offen?") end
		for t = 1, tabs do
			add("Fach", t, ":", G.Call("GetGuildBankTabInfo", t))
			G.Call("QueryGuildBankLog", t)
		end
		add("Werte pro Fach: Name, Bild, sichtbar, einlegen erlaubt, Entnahmen pro Tag, heute noch übrig")
		-- das Gold Protokoll haengt hinter dem letzten Fach
		G.Call("QueryGuildBankLog", (MAX_GUILDBANK_TABS or 6) + 1)
		add("Protokoll angefragt, wird in 2 Sekunden gelesen")
		C_Timer.After(2, readLogs)
	end)
end

------------------------------------------------------------
-- Handel
------------------------------------------------------------
local function tradeSnapshot(why)
	section("Handel " .. why, function()
		add("Partner UnitName(NPC):", G.Call("UnitName", "NPC"), " voller Name:", G.Call("GetUnitName", "NPC", true),
			" Text im Fenster:", TradeFrameRecipientNameText and TradeFrameRecipientNameText.GetText and TradeFrameRecipientNameText:GetText())
		add("Gold von mir:", G.Call("GetPlayerTradeMoney"), " Gold vom Partner:", G.Call("GetTargetTradeMoney"))
		for i = 1, (MAX_TRADE_ITEMS or 7) do
			local name, _, qty = G.Call("GetTradePlayerItemInfo", i)
			if name then add("  ich gebe Platz", i, ":", name, "x", qty, G.Call("GetTradePlayerItemLink", i)) end
			local tname, _, tqty = G.Call("GetTradeTargetItemInfo", i)
			if tname then add("  ich bekomme Platz", i, ":", tname, "x", tqty, G.Call("GetTradeTargetItemLink", i)) end
		end
	end)
end

------------------------------------------------------------
-- Post
------------------------------------------------------------
if type(SendMail) == "function" then
	pcall(hooksecurefunc, "SendMail", function(recipient, subject)
		section("Post wird gesendet", function()
			add("Empfänger:", recipient, " Betreff:", subject)
			add("Gold:", G.Call("GetSendMailMoney"), " Nachnahme:", G.Call("GetSendMailCOD"))
			for i = 1, (ATTACHMENTS_MAX_SEND or 12) do
				local name, itemID, _, count = G.Call("GetSendMailItem", i)
				if name then add("  Anhang", i, ":", name, "x", count, "ID", itemID, G.Call("GetSendMailItemLink", i)) end
			end
		end)
	end)
end

------------------------------------------------------------
-- Ereignisse mitschreiben
------------------------------------------------------------
local EVENTS = {
	"GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "GUILDBANKLOG_UPDATE", "GUILDBANK_UPDATE_MONEY",
	"GUILDBANK_UPDATE_WITHDRAWMONEY", "GUILDBANK_UPDATE_TABS", "GUILDBANKBAGSLOTS_CHANGED",
	"PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
	"TRADE_SHOW", "TRADE_CLOSED", "TRADE_REQUEST_CANCEL", "TRADE_ACCEPT_UPDATE",
	"TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_MONEY_CHANGED", "PLAYER_TRADE_MONEY",
	"MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "MAIL_FAILED",
	"UI_INFO_MESSAGE", "UI_ERROR_MESSAGE",
}
local active = { trade = false, mail = false, bank = false }
local slotsChanged = 0
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
local registered, missing = {}, {}
for _, e in ipairs(EVENTS) do
	if pcall(ev.RegisterEvent, ev, e) then registered[#registered + 1] = e else missing[#missing + 1] = e end
end
ev:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... == ADDON then
			KeineZeitGuildbankTestDB = KeineZeitGuildbankTestDB or {}
			if type(KeineZeitGuildbankTestDB.lines) == "table" then lines = KeineZeitGuildbankTestDB.lines end
		end
		return
	end
	if event == "GUILDBANKBAGSLOTS_CHANGED" then
		-- kommt sehr oft, darum nur zaehlen
		slotsChanged = slotsChanged + 1
		return
	end
	if event == "UI_INFO_MESSAGE" or event == "UI_ERROR_MESSAGE" then
		-- nur waehrend Handel, Post oder Bank, sonst wird der Bericht zugemuellt
		if not (active.trade or active.mail or active.bank) then return end
	end
	add("Ereignis", event, ...)
	if event == "TRADE_SHOW" then
		active.trade = true
		tradeSnapshot("geöffnet")
	elseif event == "TRADE_ACCEPT_UPDATE" then
		tradeSnapshot("Annahme geändert")
	elseif event == "TRADE_CLOSED" or event == "TRADE_REQUEST_CANCEL" then
		-- kurz offen lassen, damit die Meldung "Handel abgeschlossen" noch mitkommt
		C_Timer.After(2, function() active.trade = false end)
	elseif event == "MAIL_SHOW" then
		active.mail = true
	elseif event == "MAIL_CLOSED" then
		C_Timer.After(2, function() active.mail = false end)
	elseif event == "GUILDBANKFRAME_OPENED" then
		active.bank = true
		bankReport()
	elseif event == "GUILDBANKFRAME_CLOSED" then
		add("Fächer Inhalt geändert gemeldet:", slotsChanged, "mal")
		slotsChanged = 0
		C_Timer.After(2, function() active.bank = false end)
	end
end)

------------------------------------------------------------
-- Seite im Fenster
------------------------------------------------------------
page = CreateFrame("Frame")
local box = G.Panel(page)
box:SetAllPoints()

local head = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
head:SetPoint("TOPLEFT", 12, -10)
head:SetText("Gildenbank Test, Etappe 0")
local hint = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
hint:SetPoint("TOPLEFT", 12, -30)
hint:SetPoint("RIGHT", -12, 0)
hint:SetJustifyH("LEFT")
hint:SetSpacing(2)
hint:SetText("1. Start drücken.  2. Gildenbank öffnen und 5 Sekunden warten.  3. Etwas einlegen und wieder entnehmen.\n"
	.. "4. Mit jemandem handeln und abschliessen (1 Item, 1 Kupfer).  5. Eine Post mit Anhang verschicken.\n"
	.. "6. Hierher zurück, ins Textfeld klicken, Strg+A, Strg+C und den Bericht in den Chat mit Claude einfügen.")

local function button(text, w, x, fn)
	local b = G.MakeButton(box, w, 22)
	b:SetPoint("TOPLEFT", x, -76)
	b:SetText(text)
	b:SetScript("OnClick", fn)
	return b
end
button("Start", 80, 12, function()
	add("==== Start, Addon Version 0.2, Spielversion", (select(1, GetBuildInfo())), (select(2, GetBuildInfo())), (select(4, GetBuildInfo())))
	add("Ereignisse angemeldet:", #registered, " nicht vorhanden:", #missing > 0 and table.concat(missing, ", ") or "keine")
	funcReport()
	rankReport()
end)
button("Bank lesen", 100, 98, function() bankReport() end)
button("Rang lesen", 100, 204, function() rankReport() end)
button("Leeren", 80, 310, function()
	wipe(lines)
	if edit then edit:SetText("") end
end)

local frame = G.Panel(box, "edit")
frame:SetPoint("TOPLEFT", 12, -106)
frame:SetPoint("BOTTOMRIGHT", -12, 12)
scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 6, -6)
scroll:SetPoint("BOTTOMRIGHT", -28, 6)
edit = CreateFrame("EditBox", nil, scroll)
edit:SetMultiLine(true)
edit:SetAutoFocus(false)
edit:SetFontObject("ChatFontSmall")
edit:SetWidth(600)
edit:SetScript("OnEscapePressed", edit.ClearFocus)
scroll:SetScrollChild(edit)

local function show()
	edit:SetWidth(math.max(200, (scroll:GetWidth() or 600) - 4))
	edit:SetText(table.concat(lines, "\n"))
end
page:SetScript("OnShow", show)

G.AddModule({
	key = "bank",
	order = 2,
	icon = "Interface\\Icons\\INV_Misc_Bag_10",
	name = function() return (G.Lang and G.Lang() == "de") and "Gildenbank" or "Guild bank" end,
	frame = page,
	refresh = show,
})
