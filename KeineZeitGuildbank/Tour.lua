-- Keine Zeit Guild Gildenbank: Drehbuch der Einfuehrung, mit einer erfundenen Gildenbank der Demo Gilde.
-- Die Demo Daten stehen nur waehrend der Einfuehrung im Speicher und werden danach wieder entfernt
-- (auch bei Abbruch, Ausloggen oder /reload). Verschickt wird nichts (Demo Welt sperrt den Abgleich).
local G = KeineZeitGuild
if not G or not G.Bank or not G.Tour or not G.TourKit then return end
local GB, Tour, H = G.Bank, G.Tour, G.TourKit
local T, say, wait, moveTo, click, pulse = H.T, H.say, H.wait, H.moveTo, H.click, H.pulse
local row, rowsOf, clickRow, plain, typeInto = H.row, H.rowsOf, H.clickRow, H.plain, H.typeInto

local DE = GetLocale() == "deDE"
local showFakeBank, hideFakeBank -- nachgebaute Gildenbank, weiter unten
local NAMES = { "Lunara Mondblatt", "Thorgal Hammerschlag", "Mirella Sonnwind", "Sanja Funkenflug", "Borgo Amboss",
	"Talya Federkiel", "Brakka Eisenfaust", "Grimbart Wolfsfell", "Feyra Zahnrad", "Nala Morgentau" }
-- Faecher: Name, Items { Item = Anzahl }
local TABS = {
	{ DE and "Stoffe und Leder" or "Cloth and leather", { [2589] = 160, [2592] = 85, [4306] = 140, [4338] = 210, [14047] = 320,
		[2318] = 60, [2319] = 45, [4234] = 38, [4304] = 72, [8170] = 120 } },
	{ DE and "Erze und Barren" or "Ore and bars", { [2770] = 40, [2771] = 25, [2772] = 60, [3858] = 55, [10620] = 90,
		[2840] = 80, [3575] = 30, [3860] = 44, [12359] = 66, [7912] = 120 } },
	{ DE and "Kräuter" or "Herbs", { [765] = 20, [2447] = 35, [785] = 28, [3820] = 40, [3355] = 18, [3818] = 50,
		[8836] = 24, [13463] = 48, [13464] = 36, [13467] = 22 } },
	{ DE and "Verzauberkunst" or "Enchanting", { [10940] = 140, [11083] = 60, [11137] = 45, [16204] = 120, [11176] = 70,
		[14344] = 12, [7910] = 6, [12361] = 4, [12800] = 3 } },
	{ DE and "Tränke und Essen" or "Potions and food", { [13446] = 40, [13444] = 35, [3928] = 20, [6149] = 18,
		[13452] = 10, [13445] = 8, [12451] = 15, [13810] = 40, [13813] = 30 } },
	{ DE and "Rezepte" or "Recipes", { [13501] = 1, [13485] = 2, [12728] = 1, [12713] = 1, [14483] = 1, [16216] = 1 } },
}

local function demoGuild()
	return (G.Demo and G.Demo.WORLD_NAME) or (DE and "Demo Gilde" or "Demo Guild")
end
local function icon(id)
	local f = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
	return f or (GetItemIcon and GetItemIcon(id)) or 134400
end
-- immer dieselben "Zufallszahlen", damit die Einfuehrung immer gleich aussieht
local seed = 1
local function rnd(n)
	seed = (seed * 1103515245 + 12345) % 2147483648
	return 1 + math.floor(seed / 65536) % n
end
local function buildBank(g)
	local now = G.Now()
	local b = { guild = g, updated = now - 2 * 3600, by = NAMES[2], money = 1234 * 10000 + 56 * 100 + 78, tabs = {} }
	for t, def in ipairs(TABS) do
		local first
		for id in pairs(def[2]) do if not first or id < first then first = id end end
		b.tabs[t] = { name = def[1], icon = icon(first), items = H.copy(def[2]) }
	end
	return b
end
local function buildLogs()
	seed = 7
	local now = G.Now()
	local logs = {}
	local function add(key, e)
		logs[key] = logs[key] or { seq = 0, first = 1, e = {} }
		local tl = logs[key]
		tl.seq = tl.seq + 1
		tl.e[tl.seq] = e
	end
	-- 40 Tage zurueck, aelteste zuerst
	for day = 40, 0, -1 do
		local base = now - day * 86400
		for _ = 1, rnd(4) - 1 do
			local t = base - rnd(20) * 3600
			local who = NAMES[rnd(#NAMES)]
			local r = rnd(10)
			if r <= 3 then
				-- Gold: einzahlen, abheben, reparieren
				local k = r == 1 and "deposit" or (r == 2 and "withdraw" or "repair")
				local c = (k == "deposit" and (rnd(40) + 5) or (rnd(15) + 2)) * 10000 + rnd(99) * 100
				add("g", { k = k, n = who, c = c, t = t })
			else
				local tab = rnd(#TABS)
				local ids = {}
				for id in pairs(TABS[tab][2]) do ids[#ids + 1] = id end
				table.sort(ids)
				local id = ids[rnd(#ids)]
				add(tostring(tab), { k = r <= 7 and "deposit" or "withdraw", n = who, i = id, c = rnd(20), t = t })
			end
		end
	end
	return logs
end

-- an: Demo Bank und Verlauf eintragen, angeschaute Gilde auf die Demo Gilde
local saved
local function demoOn()
	local db = KeineZeitGuildbankDB
	if not db then error(T("Gildenbank Daten fehlen", "Guild bank data missing"), 0) end
	saved = { worldWas = G.Demo and G.Demo.world or false }
	if G.Demo and G.Demo.World then
		G.Demo.World(true)
	else
		-- ohne Berufe: Gilde selbst umbiegen und den Abgleich sperren
		saved.fn = { ViewGuild = G.ViewGuild, KnownGuilds = G.KnownGuilds }
		G.ViewGuild = function() return demoGuild() end
		G.KnownGuilds = function() return { demoGuild() } end
		saved.demoWorld = G.demoWorld
		G.demoWorld = true
	end
	local g = demoGuild()
	db.banks = db.banks or {}
	db.logs = db.logs or {}
	db.marks = db.marks or {}
	saved.g, saved.bank, saved.logs, saved.marks = g, db.banks[g], db.logs[g], db.marks[g]
	db.banks[g] = buildBank(g)
	db.logs[g] = buildLogs()
	db.marks[g] = nil
	GB.logVersion = (GB.logVersion or 0) + 1
	local P = GB.TourParts and GB.TourParts()
	if P then
		saved.state = { tab = P.state.tab, fach = P.state.fach, histMode = P.state.histMode, marking = P.state.marking }
		P.state.tab, P.state.fach, P.state.marking, P.state.export = "stock", 0, false, false
	end
end
local function demoOff()
	if hideFakeBank then hideFakeBank() end
	GameTooltip:Hide()
	if not saved then return end
	local db = KeineZeitGuildbankDB
	if db and saved.g then
		if db.banks then db.banks[saved.g] = saved.bank end
		if db.logs then db.logs[saved.g] = saved.logs end
		if db.marks then db.marks[saved.g] = saved.marks end
	end
	GB.logVersion = (GB.logVersion or 0) + 1
	local P = GB.TourParts and GB.TourParts()
	if P then
		if P.searchBox then P.searchBox:SetText("") end
		if P.histBox then P.histBox:SetText("") end
		if P.fmenu then P.fmenu:Hide() end
		if saved.state then
			P.state.tab, P.state.fach = saved.state.tab or "stock", saved.state.fach or 0
			P.state.histMode, P.state.marking, P.state.export = saved.state.histMode, saved.state.marking, false
		end
	end
	if saved.fn then
		for k, f in pairs(saved.fn) do G[k] = f end
		G.demoWorld = saved.demoWorld
	elseif saved.worldWas == false and G.Demo and G.Demo.World then
		G.Demo.World(false)
	end
	saved = nil
end

------------------------------------------------------------
-- nachgebaute Gildenbank fuer das Markieren: links die Faecher, rechts die Plaetze
------------------------------------------------------------
local fTabs = H.fakeWin(T("Fächer", "Tabs"), 1, 6)
fTabs:SetWidth(64)
local fBankWin = H.fakeWin(T("Gildenbank  (nur vorgespielt)", "Guild bank  (only simulated)"), 7, 4)
local glows = {}
local glowDrv = CreateFrame("Frame")
glowDrv:Hide()
local gt = 0
glowDrv:SetScript("OnUpdate", function(_, el)
	gt = gt + el
	-- Tuerkis zu Weiss, einmal pro Sekunde
	local p = (1 - math.cos(gt * 2 * math.pi)) / 2
	for _, g in ipairs(glows) do
		if g:IsShown() then g.edge:SetVertexColor(0.25 + 0.75 * p, 0.95, 0.9 + 0.1 * p, 1) end
	end
end)
local function glowOn(sl)
	local g = sl.kzGlow
	if not g then
		g = CreateFrame("Frame", nil, sl)
		g:SetPoint("TOPLEFT", -3, 3)
		g:SetPoint("BOTTOMRIGHT", 3, -3)
		g:SetFrameLevel(sl:GetFrameLevel() + 5)
		g.edge = g:CreateTexture(nil, "OVERLAY")
		g.edge:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		g.edge:SetBlendMode("ADD")
		g.edge:SetPoint("CENTER")
		g.edge:SetSize(sl:GetWidth() * 1.9, sl:GetHeight() * 1.9)
		g.star = g:CreateTexture(nil, "OVERLAY")
		g.star:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
		g.star:SetSize(16, 16)
		g.star:SetPoint("TOPRIGHT", 4, 4)
		sl.kzGlow = g
		glows[#glows + 1] = g
	end
	g:Show()
end
showFakeBank = function(marked)
	fBankWin:ClearAllPoints()
	fBankWin:SetPoint("TOP", G.MainWin, "TOP", 30, -90)
	fTabs:ClearAllPoints()
	fTabs:SetPoint("TOPRIGHT", fBankWin, "TOPLEFT", -6, 0)
	fBankWin:Clear()
	fTabs:Clear()
	for t, def in ipairs(TABS) do
		local first
		for id in pairs(def[2]) do if not first or id < first then first = id end end
		fTabs:Put(t, icon(first))
	end
	-- ein paar Items, die markierten mittendrin
	local ids = {}
	for id in pairs(TABS[1][2]) do ids[#ids + 1] = id end
	table.sort(ids)
	for i = 1, math.min(#ids, 20) do fBankWin:Put(i, icon(ids[i]), 20) end
	for _, g in ipairs(glows) do g:Hide() end
	for i, tex in ipairs(marked) do
		if tex then
			fBankWin:Put(5 + i * 4, tex, 10)
			glowOn(fBankWin.slots[5 + i * 4])
		end
	end
	glowOn(fTabs.slots[2])
	fBankWin:Show()
	fTabs:Show()
	gt = 0
	glowDrv:Show()
end
hideFakeBank = function()
	fBankWin:Hide()
	fTabs:Hide()
	glowDrv:Hide()
end

local function gildenbank()
	local P = GB.TourParts()
	if G.SelectModule then G.SelectModule("bank") end
	if G.OpenOwn then G.OpenOwn() end
	G.Refresh()
	wait(0.5)
	H.jump(G.MainWin, 0, -40)
	say(T("Gildenbank: was in der Gildenbank liegt, auch wenn du nicht davor stehst", "Guild bank: what is in the guild bank, even when you are not standing at it"), 4)
	say(T("Wer mit dem Addon an der Bank ist, liest sie ein und teilt den Stand mit allen. Unten rechts steht, von wann er ist", "Whoever opens the bank with the addon reads it and shares it with everyone. Bottom right shows how old it is"), 5)

	-- Faecher
	local tabs = rowsOf(P.listTabs, function(r) return r.hasIcon end)
	if tabs[2] then
		say(T("Links die Fächer. Klick zeigt nur dieses Fach", "The tabs on the left. Click shows only that tab"))
		moveTo(tabs[2])
		click(tabs[2])
		wait(3)
		local all = rowsOf(P.listTabs)[1]
		if all then
			moveTo(all)
			click(all)
			say(T("Ganz oben wieder alle Fächer zusammen. Hinter jedem Item steht klein, in welchem Fach es liegt", "At the top all tabs together again. Behind each item it says in small which tab it is in"), 4)
		end
	end

	-- Items nach Art gruppiert
	local grp = row(P.listItems, nil, function(r) return not r.hasIcon end)
	if grp then
		moveTo(grp)
		say(T("Die Items stehen nach Art zusammen. Klick auf eine Überschrift klappt sie zu und wieder auf", "Items are grouped by kind. Click a heading to fold it and open it again"), 1)
		click(grp)
		wait(1.5)
		grp = row(P.listItems, nil, function(r) return not r.hasIcon end)
		if grp then click(grp) end
		wait(1.5)
	end
	local it = row(P.listItems, nil, function(r) return r.hasIcon end)
	if it then
		moveTo(it)
		say(T("Fährst du mit der Maus auf ein Item, siehst du, in welchem Fach es liegt und wie viel du selbst in Taschen und Bank hast", "Hover an item to see which tab it is in and how many you have in bags and bank"), 1)
		local fn = it:GetScript("OnEnter")
		if fn then pcall(fn, it) end
		wait(5)
		GameTooltip:Hide()
		say(T("Ein Klick auf das Item zeigt rechts den Verlauf: wer wann wie viel rein oder raus genommen hat. Das x oben rechts macht ihn wieder zu", "Clicking the item shows its history on the right: who put in or took out how many and when. The x at the top right closes it"), 1)
		click(it)
		wait(5)
		if P.state then P.state.item = nil end
		G.Refresh()
	end

	-- Suche und Filter
	if P.searchBox and P.searchBox:IsVisible() then
		say(T("Das Suchfeld findet Items nach Namen", "The search field finds items by name"))
		if moveTo(P.searchBox) then pulse() end
		typeInto(P.searchBox, T("erz", "ore"))
		wait(2.5)
		P.searchBox:SetText("")
		wait(0.5)
	end
	if P.fltBtn and P.fltBtn:IsVisible() then
		say(T("Filter: nach Qualität, Art oder nur was du selbst brauchst, dazu die Sortierung. Rechtsklick setzt zurück", "Filter: by quality, kind or only what you need, plus sorting. Right click resets"), 1)
		moveTo(P.fltBtn)
		click(P.fltBtn)
		wait(2.5)
		-- Rezepte, dann nur die eines Berufs
		local recName = GetItemClassInfo and GetItemClassInfo(9)
		local bsName = GetItemSubClassInfo and GetItemSubClassInfo(9, 4)
		if recName and P.listFlt and P.fmenu and P.fmenu:IsShown() then
			local rr = row(P.listFlt, nil, function(r, t) return t:find(recName, 1, true) and not t:find("^%s%s%s%s") end)
			if rr then
				say(T("Zum Beispiel Rezepte: darunter kannst du nach Beruf filtern", "Recipes for example: below you can filter by profession"), 1)
				moveTo(rr)
				click(rr)
				wait(1.5)
				local br = bsName and row(P.listFlt, bsName)
				if br then
					moveTo(br)
					click(br)
					say(T("Jetzt stehen nur noch die Pläne für Schmiede da", "Now only the plans for blacksmiths are left"), 3.5)
				end
			end
			-- wieder alles
			moveTo(P.fltBtn)
			click(P.fltBtn, "RightButton")
			say(T("Rechtsklick auf Filter setzt alles zurück", "Right click on filter resets everything"), 2)
		end
		if P.fmenu then P.fmenu:Hide() end
		wait(0.5)
	end

	-- Markieren
	if P.markBtn and P.markBtn:IsVisible() then
		say(T("Markieren: Knopf an, dann Items anklicken. Sie bekommen einen Stern", "Mark: switch the button on, then click items. They get a star"), 1)
		moveTo(P.markBtn)
		click(P.markBtn)
		wait(1)
		local its = rowsOf(P.listItems, function(r) return r.hasIcon end)
		for i = 1, math.min(2, #its) do
			moveTo(its[i])
			click(its[i])
			wait(0.6)
		end
		moveTo(P.markBtn)
		click(P.markBtn)
		wait(0.5)
		-- nachgebaute Gildenbank: Fach und Platz leuchten
		local marked = {}
		for i = 1, math.min(2, #its) do marked[#marked + 1] = its[i].icon and its[i].icon:GetTexture() end
		showFakeBank(marked)
		say(T("Stehst du dann an der Gildenbank, leuchten das Fach und der Platz mit Stern, bis du es rausgenommen hast", "At the guild bank the tab and the slot light up with a star until you take it out"), 6)
		say(T("Was du rausgenommen hast, verliert den Stern von selbst. Rechtsklick auf Markieren löscht alle", "What you took out loses its star by itself. Right click on mark clears all"), 3.5)
		hideFakeBank()
	end

	-- Verlauf
	local lb = P.logBtns and P.logBtns.items
	if lb and lb:IsVisible() then
		say(T("Unten links der Verlauf: wer was rein und raus genommen hat, mit Namen und Zeit", "Bottom left the history: who put in or took out what, with name and time"), 1)
		moveTo(lb)
		click(lb)
		wait(4)
		if P.modeBtns and P.modeBtns.gold then
			moveTo(P.modeBtns.gold)
			say(T("Gold: Einzahlungen, Abhebungen und Reparaturen. Rechts zusammengezählt pro Spieler", "Gold: deposits, withdrawals and repairs. Added up per player on the right"), 1)
			click(P.modeBtns.gold)
			wait(4)
		end
		if P.modeBtns and P.modeBtns.stats then
			moveTo(P.modeBtns.stats)
			say(T("Statistik: wie sich Gold und Items über 14, 30 oder 90 Tage entwickelt haben", "Statistics: how gold and items developed over 14, 30 or 90 days"), 1)
			click(P.modeBtns.stats)
			wait(3)
			local r30 = P.rangeBtns and P.rangeBtns[30]
			if r30 and r30:IsVisible() then
				moveTo(r30)
				click(r30)
				wait(2.5)
			end
		end
		if P.exportBtn and P.exportBtn:IsVisible() then
			moveTo(P.exportBtn)
			say(T("Export gibt den Verlauf als Text zum Kopieren, zb für eine Tabelle", "Export gives the history as text to copy, for a spreadsheet for example"), 3.5)
		end
		if P.backBtn and P.backBtn:IsVisible() then
			moveTo(P.backBtn)
			click(P.backBtn)
			wait(1)
		end
	end

	-- Abgleich
	if P.syncBtn and P.syncBtn:IsVisible() then
		moveTo(P.syncBtn)
		say(T("Sync holt sofort den neuesten Stand von den anderen. Das passiert sonst auch von selbst", "Sync gets the newest state from the others right away. Otherwise that also happens by itself"), 4)
	end
	say(T("Das war die Einführung in die Gildenbank (alles erfundene Demo Daten)", "That was the tour through the guild bank (all made up demo data)"), 3)
end

Tour.Register("gildenbank", {
	title = T("Gildenbank", "Guild bank"),
	minutes = 2,
	start = demoOn,
	run = gildenbank,
	stop = demoOff,
})
Tour.KeyFor("bank", function() return "gildenbank" end)

-- in der Hilfe gleich nach "Worum geht es" ein Hinweis auf die Einfuehrung
local LL = G.L
if LL and type(LL.GB_HELP) == "table" then
	table.insert(LL.GB_HELP, math.min(2, #LL.GB_HELP + 1), { T("Einführung", "Tour"),
		T("Oben rechts unter dem [?] zeigt dir der Knopf mit dem Pfeil die Gildenbank in etwa 2 Minuten, mit einer erfundenen Demo Gildenbank. Es wird nichts verschickt.",
		"The arrow button below the [?] at the top right shows you the guild bank in about 2 minutes, with a made up demo bank. Nothing is sent.") })
end
