-- Keine Zeit Guild Tools: Drehbuecher der Einfuehrungen fuer jedes Tool, mit erfundenen Demo Daten.
-- Solange eine Einfuehrung laeuft, liegen die Einstellungen dieses Chars und die Listen der Tools in einem
-- Demo Speicher. Danach (auch bei Abbruch, Ausloggen oder /reload) ist alles wieder wie vorher.
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tour or not G.TourKit then return end
local Tools, Tour, H = G.Tools, G.Tour, G.TourKit
local T, say, wait, moveTo, click, pulse = H.T, H.say, H.wait, H.moveTo, H.click, H.pulse
local row, rowsOf, clickRow, plain, typeInto = H.row, H.rowsOf, H.clickRow, H.plain, H.typeInto
local DE = GetLocale() == "deDE"

------------------------------------------------------------
-- Demo Daten
------------------------------------------------------------
local ME = "Brakka Eisenfaust"
local TWINK = "Erzgrim Steinbart"
local function demoGuild() return (G.Demo and G.Demo.WORLD_NAME) or (DE and "Demo Gilde" or "Demo Guild") end
-- Consumables: Liste pro Spec und Bestand { Taschen, Bank, Twink, Post }
local CS_LIST = {
	{ { id = 13452, want = 10 }, { id = 9206, want = 10 }, { id = 13446, want = 10 }, { id = 13444, want = 10 },
		{ id = 13810, want = 20, alts = { 13813 } }, { id = 12404, want = 10 }, { id = 12820, want = 10 } },
	{ { id = 13445, want = 10 }, { id = 3825, want = 10 }, { id = 13446, want = 15 }, { id = 13810, want = 20 } },
}
local STOCK = {
	[13452] = { 2, 0, 0, 0 }, [9206] = { 8, 1, 0, 0 }, [13446] = { 5, 3, 0, 0 }, [13444] = { 0, 0, 6, 0 },
	[13810] = { 12, 0, 0, 0 }, [13813] = { 6, 0, 0, 0 }, [12404] = { 4, 0, 0, 6 }, [12820] = { 0, 0, 0, 0 },
	[13445] = { 3, 0, 0, 0 }, [3825] = { 10, 0, 0, 0 },
}
-- Raid Consumables: was im Raid wirken soll
local CP_PICKS = { 13510, 13452, 9206, 10310, 13810, 12451, 12460, 8410, 12404 }
-- Raidbuffs: angehakt
local RB_B = { "Arcane Intellect", "Mark of the Wild", "Power Word: Fortitude", "Blessing of Might", "Blessing of Kings",
	"Battle Shout", "Windfury Totem", "Strength of Earth Totem", "Grace of Air Totem" }
local RB_D = { "Sunder Armor", "Faerie Fire", "Curse of Recklessness", "Expose Armor", "Demoralizing Shout" }
-- BiS: Items pro Platz und Verzauberungen (Krieger Furor)
local BIS_S = { [1] = 12640, [2] = 15411, [3] = 12927, [15] = 13340, [5] = 11726, [9] = 12936, [10] = 14551, [6] = 13959,
	[7] = 14554, [8] = 12555, [11] = 13098, [12] = 17713, [13] = 13965, [14] = 11815, [16] = 12940, [17] = 12939, [18] = 12651 }
local BIS_E = { [1] = 2543, [5] = 1891, [7] = 2543, [8] = 1887, [9] = 1885, [10] = 8207, [15] = 7667, [16] = 1900, [17] = 1900 }
local BIS_OS = { [1] = 12620, [5] = 11726, [7] = 14554, [16] = 12940, [17] = 12602, [15] = 13397 }
-- Raid: Name, Klasse, Talentbaum, welche Verzauberungen fehlen oder falsch sind
local RAID = {
	{ ME, "WARRIOR", 2, {} },
	{ "Thorgal Hammerschlag", "WARRIOR", 2, { 8, 10 } },
	{ "Borgo Amboss", "WARRIOR", 3, { 15 } },
	{ "Lunara Mondblatt", "DRUID", 3, {} },
	{ "Mirella Sonnwind", "PRIEST", 2, { 1, 7, 9 } },
	{ "Sanja Funkenflug", "SHAMAN", 3, {} },
	{ "Talya Federkiel", "HUNTER", 2, { 16 } },
	{ "Rokk Glutherz", "WARLOCK", 3, { 5 } },
	{ "Elwin Sternstaub", "MAGE", 1, {} },
	{ "Grimmi Schattenfuss", "ROGUE", 2, { 8 } },
}
-- Loot Regeln: Item -> Regel, Gruppen
local LR_ITEMS = {
	{ 14047, "need", 1 }, { 4338, "greed", 1 }, { 2589, "pass", 1 },
	{ 7909, "sell", 2 }, { 5974, "sell", 2 }, { 8766, "pass", 2 },
	{ 12811, "need", 3 }, { 7076, "greed", 3 },
	{ 3770, "del", nil },
}
local LR_GROUPS = { { name = DE and "Stoffe" or "Cloth" }, { name = DE and "Müll" or "Junk" }, { name = DE and "Raid" or "Raid" } }

local function copy(t) return H.copy(t) end

-- alles umbiegen
local S
local function presetE(cls, tree)
	local D = KeineZeitRaidCheck_Daten
	for _, p in ipairs(D and D.presets or {}) do
		if p.cls == cls then
			for _, t in ipairs(p.trees or {}) do
				if t == tree then return p.e end
			end
		end
	end
	return BIS_E
end
-- Fenster auf dem Bildschirm liegen sonst hinter dem Hauptfenster: fuer die Einfuehrung nach vorne
local raised = {}
local function raise(f)
	if not f or raised[f] then return end
	raised[f] = { f:GetFrameStrata(), f:GetFrameLevel() }
	f:SetFrameStrata("DIALOG")
	f:SetFrameLevel(50)
end
local function lowerAll()
	for f, v in pairs(raised) do
		pcall(f.SetFrameStrata, f, v[1])
		pcall(f.SetFrameLevel, f, v[2])
	end
	wipe(raised)
end
local function raiseBox()
	raise(_G.KeineZeitGTBox)
	for i = 1, 40 do
		local b = _G["KeineZeitGTBoxB" .. i]
		if not b then break end
		raise(b)
	end
end
------------------------------------------------------------
-- Schutz der echten Daten
-- 1. Die echten Tabellen werden nur einmal gemerkt (REAL), auch wenn eine Einfuehrung zweimal startet.
-- 2. Dazu eine volle Kopie auf der Platte (KeineZeitGuildToolsDB.tourBackup). Stuerzt das Spiel mitten drin ab
--    oder geht beim Zurueckholen etwas schief, holt der naechste Login alles aus dieser Kopie zurueck.
-- 3. Beim Zurueckholen wird der Inhalt der echten Tabellen aus der Kopie neu geschrieben. So bleibt nichts
--    von der Einfuehrung haengen, auch wenn etwas direkt in die echten Tabellen geschrieben haette.
------------------------------------------------------------
local function deep(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = deep(v) end
	return o
end
local function fillFrom(dst, src)
	if type(dst) ~= "table" or type(src) ~= "table" then return end
	wipe(dst)
	for k, v in pairs(src) do dst[k] = deep(v) end
end
local function charKey()
	local n = (G.RealMe or G.Me)()
	if type(n) ~= "string" or n == "" then n = UnitName("player") end
	return (GetRealmName() or "") .. "|" .. ((G.Short and G.Short(n)) or n or "")
end
-- Sicherung von vor 1.5.0 (nur Vorname) auch erkennen
local function isMyKey(k) return k == charKey() or k == (GetRealmName() or "") .. "|" .. (UnitName("player") or "") end
local REAL
local ACC_KEYS = { "loot", "bis", "rcheck", "off" }

local function demoOn()
	local acc = KeineZeitGuildToolsDB or {}
	KeineZeitGuildToolsDB = acc
	if not REAL then
		REAL = { char = KeineZeitGuildToolsCharDB or {} }
		for _, k in ipairs(ACC_KEYS) do REAL[k] = acc[k] end
		local bk = { t = time(), key = charKey(), char = deep(REAL.char) }
		for _, k in ipairs(ACC_KEYS) do bk[k] = deep(acc[k]) end
		acc.tourBackup = bk
	end
	S = { worldWas = G.Demo and G.Demo.world or false, fn = {} }
	-- Speicher dieses Chars: ab hier nur noch Demo
	KeineZeitGuildToolsCharDB = {}
	acc.off = {}
	if G.Demo and G.Demo.World then G.Demo.World(true) end
	local now = time()
	-- Consumables
	local C = Tools.Consumables
	if C and C.DB then
		local d = C.DB()
		d.lists = { copy(CS_LIST[1]), copy(CS_LIST[2]) }
		d.spec = 1
		S.fn.C = { Have = C.Have, Where = C.Where, Elsewhere = C.Elsewhere }
		C.Have = function(id)
			local s = STOCK[id] or { 0, 0, 0, 0 }
			return s[1], s[2], s[3], s[4]
		end
		C.Elsewhere = function(id) return (STOCK[id] or {})[3] or 0 end
		C.Where = function(id)
			local s = STOCK[id] or { 0, 0, 0, 0 }
			local L = G.L
			local out = {}
			if s[1] > 0 then out[#out + 1] = { ME, L.CS_AT_BAGS, s[1], true } end
			if s[2] > 0 then out[#out + 1] = { ME, L.CS_AT_BANK, s[2], true } end
			if s[4] > 0 then out[#out + 1] = { ME, L.CS_AT_MAIL, s[4], true } end
			if s[3] > 0 then out[#out + 1] = { TWINK, L.CS_AT_BANK, s[3] } end
			return out
		end
	end
	-- Raid Consumables
	local P = Tools.Planer
	if P and P.CharDB then
		local cp = P.CharDB()
		cp.auto, cp.use = false, 1
		local set = cp.sets[1]
		for _, id in ipairs(CP_PICKS) do
			local rk = P.RowOf and P.RowOf(id)
			if rk and set.rows[rk] then table.insert(set.rows[rk], id) end
		end
	end
	-- Raidbuffs
	local R = Tools.Raidbuffs
	if R and R.DB then
		local d = R.DB()
		for sp = 1, 2 do
			for _, n in ipairs(RB_B) do d.sel[sp].b[n] = true end
			for _, n in ipairs(RB_D) do d.sel[sp].d[n] = true end
		end
		S.rbPreview = R.preview
	end
	-- BiS: eigene Listen, Listen der Gilde (Offiziere)
	local B = Tools.BiS
	if B and B.Own then
		local o = B.Own()
		o.ms = { s = copy(BIS_S), e = copy(BIS_E), t = now }
		o.os = { s = copy(BIS_OS), e = {}, t = now }
		S.fn.B = { Guild = B.Guild }
		B.Guild = function() return demoGuild() end
		local players = {}
		for i, p in ipairs(RAID) do
			if p[1] ~= ME then
				local have = {}
				local n = 0
				for slot, id in pairs(BIS_S) do
					n = n + 1
					if (n + i) % 3 == 0 then have[id] = true end
				end
				players[p[1]] = { class = p[2], u = now - i * 3600, msName = "", osName = "",
					ms = { s = copy(BIS_S), e = copy(presetE(p[2], p[3])), t = now - i * 3600 },
					os = { s = {}, e = {}, t = 0 }, have = have, noAddon = i == 7 or nil,
					hist = {
						{ t = now - 6 * 86400, w = ME, l = "m", s = 16, o = 12583, n = 12940 },
						{ t = now - 4 * 86400, w = p[1], l = "m", s = 1, o = 0, n = 12640 },
						{ t = now - 2 * 86400, w = ME, l = "m", s = 16, o = 0, n = 1900, k = "e" },
						{ t = now - 86400, w = p[1], l = "m", s = 8, o = 12553, n = 12555 },
					} }
			end
		end
		acc.bis = { g = { [demoGuild()] = players }, rank = { [demoGuild()] = 1 }, popup = true }
	end
	-- Raid Check
	local rp = {}
	for i, p in ipairs(RAID) do
		local e = presetE(p[2], p[3])
		local g = {}
		for slot, id in pairs(BIS_S) do
			local en = e[slot]
			g[slot] = { id, en }
		end
		for _, slot in ipairs(p[4]) do
			if g[slot] then
				-- abwechselnd fehlt oder falsch
				g[slot][2] = (slot % 2 == 0) and nil or 1
			end
		end
		rp[p[1]] = { c = p[2], t = now - i * 600, tree = p[3], g = g }
	end
	-- eigene Demo Listen pro Klasse, gelten fuer alle Skillungen
	local own = {}
	for _, p in ipairs(RAID) do
		local k = "demo_" .. p[2]
		if not own[k] then own[k] = { key = k, cls = p[2], label = "Demo", trees = { true, true, true }, e = copy(BIS_E) } end
	end
	acc.rcheck = { p = rp, pre = {}, cls = {}, own = own, v2 = true, v3 = true }
	-- Loot Regeln
	local list, grp = {}, {}
	for _, e in ipairs(LR_ITEMS) do
		list[e[1]] = e[2]
		if e[3] then grp[e[1]] = e[3] end
	end
	-- ab 1.4.4 pro Char: die Demo Liste gehoert dem Char, auf dem die Einfuehrung laeuft
	local lrKey = Tools.LootRules and Tools.LootRules.CharKey and Tools.LootRules.CharKey() or "?"
	acc.loot = { v2 = true, chars = { [lrKey] = { list = list, groups = copy(LR_GROUPS), grp = grp, exc = {}, keep = { [7909] = 1 }, chat = true, warn = 5 } } }
	if G.Changed then G.Changed() end
end
local function restoreReal()
	if not REAL then return end
	local acc = KeineZeitGuildToolsDB
	KeineZeitGuildToolsCharDB = REAL.char
	if acc then
		for _, k in ipairs(ACC_KEYS) do acc[k] = REAL[k] end
		if acc.off == nil then acc.off = {} end
		-- Inhalt aus der Kopie: was die Einfuehrung auch immer angefasst hat, ist wieder wie vorher
		local bk = acc.tourBackup
		if bk and isMyKey(bk.key) then
			fillFrom(KeineZeitGuildToolsCharDB, bk.char)
			for _, k in ipairs(ACC_KEYS) do
				if type(acc[k]) == "table" and type(bk[k]) == "table" then fillFrom(acc[k], bk[k]) end
			end
		end
		acc.tourBackup = nil
	end
	REAL = nil
end
local function demoOff()
	lowerAll()
	pcall(restoreReal)
	-- falls das schiefging: wenigstens die echten Tabellen zurueck
	if REAL then
		KeineZeitGuildToolsCharDB = REAL.char
		REAL = nil
	end
	if not S then return end
	local acc = KeineZeitGuildToolsDB
	local C, B, R = Tools.Consumables, Tools.BiS, Tools.Raidbuffs
	if C and S.fn.C then for k, f in pairs(S.fn.C) do C[k] = f end end
	if B and S.fn.B then for k, f in pairs(S.fn.B) do B[k] = f end end
	if R then
		R.preview = S.rbPreview or nil
		if R.LayoutAll then pcall(R.LayoutAll) end
	end
	-- offene Fenster der Tools zu
	for _, n in ipairs({ "KeineZeitLootShare", "KeineZeitBiSImport", "KeineZeitBiSHist", "KeineZeitBiSProp", "KeineZeitBiSDrops",
		"KeineZeitRCPick", "KeineZeitRCList" }) do
		if _G[n] then _G[n]:Hide() end
	end
	if S.worldWas == false and G.Demo and G.Demo.World then G.Demo.World(false) end
	S = nil
	if G.Changed then G.Changed() end
end

------------------------------------------------------------
-- Helfer
------------------------------------------------------------
local function TP() return Tools.UI and Tools.UI.TourParts and Tools.UI.TourParts() end
local function openTool(key)
	local p = TP()
	if G.SelectModule then G.SelectModule("tools") end
	if G.OpenOwn then G.OpenOwn() end
	if p then
		p.state.sel, p.state.help = key, false
	end
	G.Refresh()
	wait(0.6)
	H.jump(G.MainWin, 0, -40)
	local tr = p and row(p.listTools, nil, function(r) return r.sel and r.sel:IsShown() end)
	if tr then moveTo(tr) end
end
-- Platz fuer ein Fenster auf dem Bildschirm: im Hauptfenster rechts oben, damit es gut zu sehen ist
local function nearMain(dx, dy)
	local w = G.MainWin
	local s2 = w:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return { "TOPRIGHT", "BOTTOMLEFT", (w:GetRight() or 800) * s2 + (dx or -30), (w:GetTop() or 600) * s2 + (dy or -110) }
end
local function endText(name)
	say(T("Das war die Einführung in ", "That was the tour through ") .. name .. T(" (alles erfundene Demo Daten)", " (all made up demo data)"), 3)
end
local function toolName(key)
	local t = Tools.Get(key)
	return t and t.name and t.name() or key
end

------------------------------------------------------------
-- Consumables
------------------------------------------------------------
local function consumables()
	openTool("cs")
	local C = Tools.Consumables
	local P = C.TourParts()
	C.state.craft = false
	G.Refresh()
	say(T("Consumables: deine Vorräte pro Spec. Was du dabei haben willst, was du hast und was fehlt", "Consumables: your supplies per spec. What you want to carry, what you have and what is missing"), 4.5)
	local first = rowsOf(P.list, function(r) return r.hasIcon end)
	if first[1] then
		moveTo(first[1], -60, 0)
		say(T("Die Farbe zeigt, wie viel du in Taschen und Bank hast: rot zu wenig, gelb knapp, grün genug", "The colour shows how much you have in bags and bank: red too little, yellow short, green enough"), 4.5)
	end
	local tw = row(P.list, TWINK:match("^(%S+)"))
	if tw then
		moveTo(tw, -60, 0)
		say(T("Darunter in Blau, was deine Twinks davon haben, mit Taschen, Bank und Post", "Below in blue what your alts have of it, with bags, bank and mail"), 4)
	end
	local wr = rowsOf(P.list, function(r) return r.xb and r.xb.want and r.xb.want:IsShown() end)[1]
	if wr then
		moveTo(wr.xb.want)
		say(T("Rechts die Menge, die du dabei haben willst. Einfach reinschreiben. + nimmt eine Alternative dazu, zb mehrere Sorten Essen", "On the right the amount you want to carry. Just type it. + adds an alternative, several kinds of food for example"), 5)
	end
	if P.specBtn and P.specBtn:IsShown() then
		moveTo(P.specBtn)
		say(T("Jede Spec hat ihre eigene Liste. Klick wechselt", "Each spec has its own list. Click to switch"), 1)
		click(P.specBtn)
		wait(2.5)
		click(P.specBtn)
		wait(1)
	end
	if P.addBtn then
		moveTo(P.addBtn)
		say(T("Hinzufügen zeigt rechts alles, was zu deiner Klasse passt. Oder ein Item aus der Tasche auf das Feld darunter ziehen", "Add shows everything that fits your class on the right. Or drag an item from your bag onto the field below"), 1)
		click(P.addBtn)
		wait(3.5)
		if P.pickBack and P.pickBack:IsVisible() then
			moveTo(P.pickBack)
			click(P.pickBack)
		end
		wait(0.5)
	end
	if P.craftBtn then
		moveTo(P.craftBtn)
		say(T("Herstellen: was fehlt, die Mats dafür, und ob fertig kaufen oder selbst machen günstiger ist. Rechts wer in der Gilde es kann", "Craft: what is missing, the mats for it, and whether buying or making is cheaper. On the right who in the guild can craft it"), 1)
		click(P.craftBtn)
		wait(5)
		click(P.craftBtn)
		wait(0.5)
	end
	if P.shopBtn then
		moveTo(P.shopBtn)
		say(T("Einkaufsliste öffnet den Einkaufszettel im Reiter Consumables. Dort läuft alles wie beim Zettel: Händler, Bank, Post, Auctionator", "Shopping list opens the shopping list in the Consumables tab. Everything works like the list: vendor, bank, mail, Auctionator"), 1)
		-- in der Demo Gilde gleich im Reiter Consumables
		if G.db then G.db.shopTab = "cons" end
		click(P.shopBtn)
		wait(4.5)
		if C.ShopShown and C.ShopShown() then C.ToggleShop() end
		wait(0.5)
	end
	-- Grenzen fuer die Farben
	local sb = C.stepBtns or {}
	if sb.red then
		moveTo(sb.red.plus)
		say(T("Rot unter 30 Prozent: hast du weniger als 30 Prozent deiner Menge dabei, ist der Eintrag rot", "Red below 30 percent: if you carry less than 30 percent of your amount, the entry is red"), 1)
		click(sb.red.plus)
		wait(1.5)
		moveTo(sb.red.minus)
		click(sb.red.minus)
		wait(1.5)
	end
	if sb.yellow then
		moveTo(sb.yellow.plus)
		say(T("Gelb unter 70 Prozent, ab da grün. Was grün ist, wird nicht nachgekauft und kommt nicht auf den Einkaufszettel", "Yellow below 70 percent, green from there. What is green is not restocked and does not go on the shopping list"), 1)
		click(sb.yellow.plus)
		wait(1.5)
		moveTo(sb.yellow.minus)
		click(sb.yellow.minus)
		wait(2)
	end
	if P.cWin then
		local d = C.DB()
		d.win.pos = nearMain(-30, -120)
		moveTo(P.cWin)
		say(T("Fenster auf dem Bildschirm: zeigt, was du dabei hast, mit der gleichen Farbe", "Window on screen: shows what you carry, in the same colour"), 1)
		click(P.cWin)
		wait(0.5)
		raise(C.Win)
		wait(0.5)
		if C.Win and C.Win:IsShown() then moveTo(C.Win) end
		wait(4)
		if P.cMiss then
			moveTo(P.cMiss)
			say(T("Nur zeigen, was nicht grün ist: dann siehst du im Fenster nur, was dir wirklich fehlt", "Only show what is not green: then the window only shows what you are really missing"), 1)
			click(P.cMiss)
			wait(1)
			if C.Win and C.Win:IsShown() then moveTo(C.Win) end
			wait(3.5)
			click(P.cMiss)
		end
		say(T("Rechtsklick auf das Fenster fixiert es oder löst es zum Verschieben", "Right click the window to lock it or unlock it to move"), 3)
		moveTo(P.cWin)
		click(P.cWin)
	end
	endText(toolName("cs"))
end

------------------------------------------------------------
-- Raid Consumables
------------------------------------------------------------
local function raidcons()
	openTool("cp")
	local p = TP()
	say(T("Raid Consumables: was im Raid auf dir wirken soll. Pro Spec eine Zusammenstellung", "Raid consumables: what should be active on you in raids. One set per spec"), 4.5)
	local sb = p.setBtns and p.setBtns[1]
	if sb then
		moveTo(sb)
		say(T("Oben die beiden Specs. Mit Automatisch nimmt das Addon die, die gerade aktiv ist", "The two specs at the top. With automatic the addon takes the one that is active"), 4)
	end
	if p.rowsPanel then
		moveTo(p.rowsPanel, 0, 60)
		say(T("Pro Reihe: Flask, Elixiere, Rollen, Essen, Sonstiges und Waffe. Was sich nicht stapelt, ist schon richtig sortiert", "Per row: flask, elixirs, scrolls, food, other and weapon. What does not stack is already sorted correctly"), 5)
		say(T("Klick auf ein Feld zeigt die Auswahl. Mit Stern steht drin, was WowSims für deine Spec empfiehlt", "Click a field to see the choice. A star marks what WowSims recommends for your spec"), 4.5)
	end
	if p.wsBtn and p.wsBtn:IsVisible() then
		moveTo(p.wsBtn)
		say(T("WowSims: die Zusammenstellung als Text hin und her kopieren", "WowSims: copy the set back and forth as text"), 3)
	end
	if p.raidBtn and p.raidBtn:IsVisible() then
		moveTo(p.raidBtn)
		say(T("Raid: ob du im Raid, in Dungeons oder überall erinnert wirst", "Raid: whether you get reminded in raids, dungeons or everywhere"), 3.5)
	end
	if p.sendBtn and p.sendBtn:IsVisible() then
		moveTo(p.sendBtn)
		say(T("An Consumables schickt alles als Einkaufsliste in deine Vorräte", "To consumables sends everything as a shopping list to your supplies"), 3.5)
	end
	local P = Tools.Planer
	local cp = P and P.CharDB and P.CharDB()
	if cp and cp.box then
		say(T("Dazu gibt es ein kleines Fenster auf dem Bildschirm: was fehlt oder bald ausläuft, mit Restzeit", "There is also a small window on screen: what is missing or about to run out, with time left"), 1)
		cp.box.show, cp.box.mode, cp.box.raid, cp.box.dungeon = true, "all", false, false
		cp.box.pos = nearMain(-40, -130)
		if G.Changed then G.Changed() end
		if P.UpdateTimers then pcall(P.UpdateTimers) end
		wait(0.5)
		raiseBox()
		local b1 = _G.KeineZeitGTBoxB1
		local box = _G.KeineZeitGTBox
		if box and box:IsShown() then moveTo(box) end
		wait(3)
		if b1 and b1:IsShown() then
			moveTo(b1)
			say(T("Klick auf ein Feld benutzt es gleich: Trank trinken, Essen essen, Stein auf die Waffe. Danach zählt es als aktiv, mit Restzeit", "Click a field to use it right away: drink the potion, eat the food, put the stone on the weapon. After that it counts as active, with time left"), 1)
			pulse()
			-- nur vorgespielt: das Feld wird gruen mit Restzeit (in echt benutzt der Klick das Item)
			local ov = b1.kzTour
			if not ov then
				ov = CreateFrame("Frame", nil, b1)
				ov:SetAllPoints()
				ov:SetFrameLevel(b1:GetFrameLevel() + 5)
				ov.t = ov:CreateTexture(nil, "OVERLAY")
				ov.t:SetAllPoints()
				ov.t:SetColorTexture(0.2, 0.9, 0.3, 0.35)
				ov.txt = ov:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
				ov.txt:SetPoint("BOTTOM", 0, 2)
				ov.txt:SetText("30:00")
				b1.kzTour = ov
			end
			ov:Show()
			wait(5)
			ov:Hide()
		end
		say(T("Darüber stellst du ein, ob das Fenster immer alles zeigt oder nur, was fehlt oder bald ausläuft", "Above that you set whether the window always shows everything or only what is missing or runs out soon"), 4)
		cp.box.show = false
		if G.Changed then G.Changed() end
		if P.UpdateTimers then pcall(P.UpdateTimers) end
	end
	endText(toolName("cp"))
end

------------------------------------------------------------
-- Raidbuffs
------------------------------------------------------------
local function raidbuffs()
	openTool("rb")
	local R = Tools.Raidbuffs
	local P = R.TourParts()
	P.state.part = "b"
	G.Refresh()
	wait(0.5)
	say(T("Raidbuffs: welche Buffs dir fehlen und welche Debuffs auf dem Ziel sind", "Raid buffs: which buffs you are missing and which debuffs are on the target"), 4)
	local tick = rowsOf(P.list, function(r) return r.hasIcon end)[1]
	if tick then
		moveTo(tick, -80, 0)
		say(T("Hake an, was du im Raid haben willst. Segen, Auren und Totems zählt das Addon zusammen, zb 1 von 2 Segen", "Tick what you want in raids. Blessings, auras and totems are counted together, 1 of 2 blessings for example"), 5)
	end
	local db = P.partBtns and P.partBtns[2]
	if db then
		moveTo(db)
		say(T("Debuffs: was auf dem Boss sein soll, zb Rüstung runter. Das geht auch im Kampf", "Debuffs: what should be on the boss, armor reduction for example. This also works in combat"), 1)
		click(db)
		wait(3.5)
		local bb = P.partBtns[1]
		if bb then click(bb) end
	end
	if P.prevBtn then
		local d = R.DB()
		d.bw.pos = nearMain(-40, -120)
		d.dw.pos = nearMain(-40, -300)
		moveTo(P.prevBtn)
		say(T("Vorschau: zeigt beide Fenster mit allem, was angehakt ist. So kannst du sie hinschieben, wo du willst", "Preview: shows both windows with everything ticked. So you can move them where you want"), 1)
		click(P.prevBtn)
		wait(0.5)
		raise(R.BuffWin)
		raise(R.DebuffWin)
		wait(0.5)
		if R.BuffWin and R.BuffWin:IsShown() then
			moveTo(R.BuffWin)
			say(T("Buffs: was dir fehlt, ausserhalb vom Kampf. Segen, Auren und Totems als 1 von 2. Grau heisst alles da", "Buffs: what you are missing, out of combat. Blessings, auras and totems as 1 of 2. Grey means all there"), 5)
		end
		if R.DebuffWin and R.DebuffWin:IsShown() then
			moveTo(R.DebuffWin)
			say(T("Debuffs: was auf deinem Ziel ist, auch im Kampf, mit Restzeit", "Debuffs: what is on your target, also in combat, with time left"), 4)
		end
		say(T("Rechtsklick auf ein Fenster fixiert es oder löst es zum Verschieben", "Right click a window to lock it or unlock it to move"), 3)
		moveTo(P.prevBtn)
		click(P.prevBtn)
	end
	if P.cRaid then
		moveTo(P.cRaid)
		say(T("Darüber legst du fest, wo die Fenster erscheinen: im Raid, in Dungeons oder überall", "Above it you set where the windows show up: in raids, dungeons or everywhere"), 4)
	end
	endText(toolName("rb"))
end

------------------------------------------------------------
-- Loot Regeln
------------------------------------------------------------
local function lootregeln()
	openTool("lr")
	local LR = Tools.LootRules
	local P = LR.TourParts()
	say(T("Loot Regeln: pro Item festlegen, was beim Würfeln passiert, und was beim Händler verkauft wird", "Loot rules: set per item what happens on a roll, and what gets sold at the vendor"), 4.5)
	if P.drop then
		moveTo(P.drop)
		say(T("Items hier reinziehen oder mit Shift Klick drauf. Sie kommen gleich auf die Liste", "Drag items here or shift click them. They go straight onto the list"), 4)
	end
	local it = rowsOf(P.list, function(r) return r.hasIcon end)[1]
	if it then
		moveTo(it, 120, 0)
		say(T("Pro Item: Bedarf, Gier oder Passen beim Würfeln. Verkaufen geht beim nächsten Händler weg, Löschen nur per Knopf", "Per item: need, greed or pass on rolls. Sell goes at the next vendor, delete only with the button"), 5)
	end
	local gr = rowsOf(P.list, function(r) return not r.hasIcon end)[1]
	if gr then
		moveTo(gr)
		say(T("Gruppen: Klick klappt zu, rechts schaltest du alle Regeln der Gruppe auf einmal an oder aus", "Groups: click to fold, on the right switch all rules of the group on or off at once"), 1)
		click(gr)
		wait(2)
		gr = rowsOf(P.list, function(r) return not r.hasIcon end)[1]
		if gr then click(gr) end
		wait(1)
	end
	-- Gruppe aktiv oder aus
	local gr2 = rowsOf(P.list, function(r) return not r.hasIcon and r.tl and r.tl.gOn and r.tl.gOn:IsShown() end)[1]
	if gr2 then
		moveTo(gr2.tl.gOn)
		say(T("Aktiv oder Aus: schaltet alle Regeln der Gruppe auf einmal. Aus heisst, das Addon macht mit diesen Items gar nichts", "Active or Off: switches all rules of the group at once. Off means the addon does nothing with these items"), 1)
		click(gr2.tl.gOn)
		wait(2.5)
		gr2 = rowsOf(P.list, function(r) return not r.hasIcon and r.tl and r.tl.gOn and r.tl.gOn:IsShown() end)[1]
		if gr2 then click(gr2.tl.gOn) end
		wait(1)
	end
	-- neue Gruppe anlegen
	local function popupOf(which)
		local dlg = StaticPopup_FindVisible and StaticPopup_FindVisible(which)
		if not dlg then return nil end
		return dlg, (dlg.editBox or (dlg.GetEditBox and dlg:GetEditBox())), (dlg.button1 or (dlg.GetButton1 and dlg:GetButton1()))
	end
	if P.groupBtn then
		moveTo(P.groupBtn)
		say(T("Neue Gruppe: Name eintippen, fertig. Items verschiebst du per Rechtsklick oder Ziehen hinein", "New group: type a name, done. Move items in with right click or drag"), 1)
		click(P.groupBtn)
		wait(0.8)
		local dlg, eb, ok = popupOf("KEINEZEIT_LOOT_NAME")
		if eb then
			moveTo(eb)
			typeInto(eb, T("Berufe", "Professions"))
			wait(0.5)
			if ok then moveTo(ok) click(ok) elseif dlg then dlg:Hide() end
			wait(1.5)
		end
	end
	-- Behalten bei Verkaufen: Rechtsklick auf ein Item
	local sellTex = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(5974)
	local sellRow = (sellTex and row(P.list, nil, function(r) return r.hasIcon and r.icon:GetTexture() == sellTex end))
		or rowsOf(P.list, function(r) return r.hasIcon end)[4]
	if sellRow then
		moveTo(sellRow, -100, 0)
		say(T("Rechtsklick auf ein Item: Gruppe wählen, oder wie viele du behalten willst", "Right click an item: pick a group, or how many you want to keep"), 1)
		click(sellRow, "RightButton")
		wait(0.3)
		local m = P.menu
		if m and m:IsShown() then
			H.toCursor(m)
			wait(1.5)
			local L = G.L
			local kb
			for _, c in ipairs({ m:GetChildren() }) do
				local t = c:IsShown() and c.GetText and plain(c:GetText() or "") or ""
				if t ~= "" and (t:find(plain(L.LR_KEEP_ASK), 1, true) or t:find((plain(L.LR_KEEP_SET):gsub("%%d.*", "")), 1, true)) then kb = c end
			end
			if kb then
				moveTo(kb)
				click(kb)
				wait(0.8)
				local dlg, eb, ok = popupOf("KEINEZEIT_LOOT_NUM")
				if eb then
					moveTo(eb)
					typeInto(eb, "5")
					say(T("Zum Beispiel 5 behalten: der Rest wird verkauft. Angelegte und auf der Bank zählen mit", "Keep 5 for example: the rest gets sold. Equipped and in the bank count too"), 1)
					wait(2.5)
					if ok then moveTo(ok) click(ok) elseif dlg then dlg:Hide() end
					wait(2)
				end
			else
				m:Hide()
			end
		end
	end
	-- Loeschen
	if P.delBtn and P.delBtn:IsVisible() then
		moveTo(P.delBtn)
		say(T("Löschen: wirft alles mit der Regel Löschen aus deinen Taschen. Automatisch geht das in Forever nicht, darum per Knopf", "Delete: throws away everything with the rule delete from your bags. Forever does not allow it automatically, so it is a button"), 4.5)
		if P.warnBg then
			moveTo(P.warnBg)
			say(T("Ist ein Item mehr wert als hier eingestellt, fragt das Addon vorher nach. Epische Items löscht es nie", "If an item is worth more than set here, the addon asks first. It never deletes epic items"), 4)
		end
	end
	if P.shareBtn then
		moveTo(P.shareBtn)
		say(T("Teilen macht aus der Liste einen Text für andere. Import nimmt so einen Text und zeigt vorher, was neu ist", "Share turns the list into text for others. Import takes such a text and shows what is new first"), 1)
		click(P.shareBtn)
		wait(4)
		if P.share then P.share:Hide() end
	end
	if P.importBtn then
		moveTo(P.importBtn)
		say(T("Jeder Char hat seine eigene Liste. Unter Import holst du auch Regeln von einem anderen deiner Chars", "Every char has its own list. Under Import you can also take rules from another one of your chars"), 4)
	end
	if P.cChat then
		moveTo(P.cChat)
		say(T("Darunter Hinweise im Chat, nur in Instanzen würfeln und die Warnung beim Löschen, auch die gelten pro Char", "Below: chat hints, only roll in instances and the delete warning, they are per char too"), 4)
	end
	endText(toolName("lr"))
end

------------------------------------------------------------
-- BiS Gear
------------------------------------------------------------
local function bisgear()
	openTool("bis")
	local B = Tools.BiS
	local P = B.TourParts()
	say(T("BiS Gear: deine beste Ausrüstung pro Char, eine Liste fürs Hauptgear und eine für die zweite Spec", "BiS gear: your best gear per char, one list for main gear and one for the second spec"), 4.5)
	if P.gMs then
		moveTo(P.gMs)
		say(T("Oben wechselst du zwischen den beiden Listen, die Spec dazu wählst du frei", "At the top you switch between the two lists, you pick the spec freely"), 1)
		if P.gOs then click(P.gOs) wait(2.5) click(P.gMs) end
		wait(1)
	end
	local sl = P.gDoll and P.gDoll.slots and P.gDoll.slots[16]
	if sl then
		moveTo(sl)
		say(T("Wie im Charakterfenster: grün hast du schon, rot fehlt noch. Klick auf einen Platz zeigt Item und Verzauberung zum Ändern", "Like the character window: green you already have, red is still missing. Click a slot for item and enchant to change"), 1)
		click(sl)
		wait(4.5)
		if P.pop and P.pop:IsShown() then P.pop:Hide() end
	end
	if P.gImp then
		moveTo(P.gImp)
		say(T("Import nimmt eine Liste aus WowSims. Herstellbares verlinkt auf die Berufe, wer es kann", "Import takes a list from WowSims. Craftable items link to professions, who can craft it"), 4)
	end
	if P.gProp and P.gProp:IsVisible() then
		moveTo(P.gProp)
		say(T("Vorschlag: ändert ein Offizier deine Liste, leuchtet der Knopf. Du nimmst es an oder lehnst ab", "Proposal: if an officer changes your list, the button lights up. You accept or decline"), 4.5)
	end
	if P.gHint then
		moveTo(P.gHint)
		say(T("Hinweis: droppt etwas von deiner Liste, sagt es dir das Addon. So sieht das aus", "Hint: when something from your list drops, the addon tells you. It looks like this"), 1)
		if B.ShowHint then B.ShowHint(BIS_S[16], "m") end
		raise(_G.KeineZeitBiSHint)
		wait(0.5)
		local hf = _G.KeineZeitBiSHint
		if hf and hf:IsShown() then moveTo(hf) end
		wait(4.5)
		if hf then hf:Hide() end
	end
	endText(toolName("bis"))
end

------------------------------------------------------------
-- BiS Listen (Offiziere)
------------------------------------------------------------
local function bislisten()
	openTool("bisl")
	local B = Tools.BiS
	local P = B.TourParts()
	P.lstate.view, P.lstate.filter = nil, nil
	G.Refresh()
	wait(0.5)
	say(T("BiS Listen (nur Offiziere): die Listen aller Spieler der Gilde auf einen Blick", "BiS lists (officers only): the lists of all players in the guild at a glance"), 4)
	local pr = rowsOf(P.list)[1]
	if pr then
		moveTo(pr)
		say(T("Pro Spieler: wie viel vom BiS er schon hat und welche Verzauberungen fehlen. Klick öffnet seine Liste", "Per player: how much of his BiS he has and which enchants are missing. Click opens his list"), 1)
		click(pr)
		wait(4)
		if P.lEdit and P.lEdit:IsVisible() then
			moveTo(P.lEdit)
			say(T("Bearbeiten: als Offizier änderst du die Liste. Der Spieler bekommt das als Vorschlag", "Edit: as an officer you change the list. The player gets it as a proposal"), 1)
			click(P.lEdit)
			wait(1)
			local sl = P.lDoll and P.lDoll.slots and P.lDoll.slots[1]
			if sl then
				moveTo(sl)
				say(T("Im Bearbeiten: Klick auf einen Platz ändert Item und Verzauberung, Item reinziehen oder Shift Klick geht auch. Rechtsklick leert den Platz", "While editing: click a slot to change item and enchant, dragging or shift clicking an item works too. Right click clears the slot"), 1)
				click(sl)
				wait(4)
				if P.pop and P.pop:IsShown() then P.pop:Hide() end
			end
			moveTo(P.lEdit)
			click(P.lEdit)
			wait(0.5)
		end
		if P.lHist and P.lHist:IsVisible() then
			moveTo(P.lHist)
			say(T("Verlauf: was sich an der Liste geändert hat, wer es war und wann", "History: what changed on the list, who did it and when"), 1)
			click(P.lHist)
			wait(1)
			if P.hist and P.hist:IsShown() then moveTo(P.hist) end
			wait(3)
			if P.hSlot and P.hSlot:IsVisible() then
				moveTo(P.hSlot)
				say(T("Sortieren nach Datum oder nach Platz", "Sort by date or by slot"), 1)
				click(P.hSlot)
				wait(2.5)
				click(P.hDate)
				wait(1)
			end
			if P.hist then P.hist:Hide() end
		end
		if P.lBack and P.lBack:IsVisible() then
			moveTo(P.lBack)
			click(P.lBack)
			wait(1)
		end
	end
	if P.lAdd and P.lAdd:IsVisible() then
		moveTo(P.lAdd)
		say(T("Auch für Gildies ohne Addon kannst du eine Liste anlegen", "You can also make a list for guildies without the addon"), 3.5)
	end
	if P.drop and P.drop:IsVisible() then
		moveTo(P.drop)
		say(T("Wer braucht das: ein Item reinziehen, dann siehst du alle, die es auf der Liste haben", "Who needs it: drag an item in to see everyone who has it on their list"), 4)
	end
	if P.testBtn and P.testBtn:IsVisible() then
		moveTo(P.testBtn)
		say(T("Verteilst du im Raid die Beute, zeigt dir ein Fenster, wer das Item noch braucht, MS oder OS. Test zeigt es dir", "When you hand out loot in a raid, a window shows you who still needs the item, MS or OS. Test shows it to you"), 1)
		click(P.testBtn)
		wait(5)
		if P.dw then P.dw:Hide() end
	end
	endText(toolName("bisl"))
end

------------------------------------------------------------
-- Raid Check (Offiziere)
------------------------------------------------------------
local function raidcheck()
	openTool("rcheck")
	local RC = Tools.RaidCheck
	local P = RC.TourParts()
	P.state.mode, P.state.view, P.state.filter = "gear", nil, nil
	G.Refresh()
	wait(0.5)
	say(T("Raid Check (nur Offiziere): Ausrüstung und Verzauberungen im Raid prüfen", "Raid check (officers only): check gear and enchants in the raid"), 4)
	if P.scanBtn then
		moveTo(P.scanBtn)
		say(T("Scannen betrachtet alle im Raid der Reihe nach. Das läuft im Hintergrund. Ohne Gruppe stehen hier alle, die schon gescannt sind", "Scan inspects everyone in the raid one after another. It runs in the background. Without a group everyone already scanned is listed"), 5)
	end
	-- Reiter Gear
	if P.mGear then
		moveTo(P.mGear)
		click(P.mGear)
		say(T("Reiter Gear: pro Spieler, wie viele Plätze stimmen. Rot fehlt eine Verzauberung, gelb ist sie anders als die Vorlage", "Gear tab: per player how many slots are right. Red means an enchant is missing, yellow it differs from the template"), 1)
	end
	local pr = rowsOf(P.list)[1]
	if pr then
		moveTo(pr)
		wait(4)
		say(T("Die Vorlage kommt aus WowSims, pro Klasse und Talentbaum. Rechtsklick auf einen Spieler wählt eine andere", "The template comes from WowSims, per class and talent tree. Right click a player to pick another"), 4)
		say(T("Klick zeigt den Spieler wie im Charakterfenster, mit jedem Platz", "Click shows the player like the character window, with every slot"), 1)
		click(pr)
		wait(4)
		if P.backBtn and P.backBtn:IsVisible() then
			moveTo(P.backBtn)
			click(P.backBtn)
			wait(1)
		end
	end
	-- Reiter VZ
	if P.mVz then
		moveTo(P.mVz)
		say(T("Reiter VZ: alle Verzauberungen nach Platz. Pro Platz siehst du, wer welche drauf hat und wem sie fehlt", "Enchant tab: all enchants by slot. Per slot you see who has which and who is missing it"), 1)
		click(P.mVz)
		wait(5)
	end
	-- Reiter BiS VZ: Vorlagen bearbeiten
	if P.edBtn then
		moveTo(P.edBtn)
		say(T("Reiter BiS VZ: die Vorlagen selbst. Links die Vorlagen aus WowSims", "BiS enchant tab: the templates themselves. The WowSims templates on the left"), 1)
		click(P.edBtn)
		wait(1)
		local tr = P.epList and rowsOf(P.epList)[2]
		if tr then
			moveTo(tr)
			click(tr)
			wait(1.5)
		end
		if P.epMake and P.epMake:IsVisible() then
			moveTo(P.epMake)
			say(T("Eigene Kopie: daraus machst du deine Vorlage und änderst pro Platz die Verzauberung. Sie gilt dann für alle mit dieser Vorlage", "Own copy: turn it into your template and change the enchant per slot. It then applies to everyone with this template"), 1)
			click(P.epMake)
			wait(1)
			local er = P.epRows and rowsOf(P.epRows)[1]
			if er then moveTo(er) end
			wait(4)
		end
		if P.mGear then
			moveTo(P.mGear)
			click(P.mGear)
		end
	end
	say(T("Raid Check ist noch in Arbeit (Work in Progress), da kommt noch mehr dazu", "Raid check is still a work in progress, more is coming"), 3.5)
	endText(toolName("rcheck"))
end

------------------------------------------------------------
-- Anmelden
------------------------------------------------------------
local function toolOK(key)
	local t = Tools.Get(key)
	return t and Tools.Visible(t) and Tools.Enabled(key) or false
end
local function reg(key, minutes, fn)
	Tour.Register("tools_" .. key, {
		title = function() return toolName(key) end,
		minutes = minutes,
		start = demoOn,
		run = fn,
		stop = demoOff,
		visible = function() return toolOK(key) end,
	})
end
reg("cs", 2, consumables)
reg("cp", 2, raidcons)
reg("rb", 2, raidbuffs)
reg("lr", 2, lootregeln)
reg("bis", 2, bisgear)
reg("bisl", 2, bislisten)
reg("rcheck", 2, raidcheck)
Tour.KeyFor("tools", function()
	local p = TP()
	local sel = p and p.state.sel
	if not sel or sel == "__set" then return nil end
	return "tools_" .. sel
end)

-- in der Hilfe jedes Tools gleich nach "Worum geht es" ein Hinweis auf die Einfuehrung
local HELP_TOUR = { T("Einführung", "Tour"), T("Oben rechts unter dem [?] zeigt dir der Knopf mit dem Pfeil dieses Tool in etwa 2 Minuten, mit erfundenen Demo Daten. Deine eigenen Listen und Einstellungen bleiben dabei unberührt.",
	"The arrow button below the [?] at the top right shows you this tool in about 2 minutes, with made up demo data. Your own lists and settings stay untouched.") }
local LL = G.L
for _, key in ipairs({ "cp", "cs", "rb", "lr", "bis", "bisl", "rcheck" }) do
	local h = LL and LL.KT_HELP and LL.KT_HELP[key]
	if type(h) == "table" then table.insert(h, math.min(2, #h + 1), HELP_TOUR) end
end

-- War beim letzten Mal mitten in einer Einfuehrung Schluss (Absturz), steht hier noch die Sicherung:
-- dann alles daraus zurueckholen, bevor die Tools etwas damit machen.
-- 1.4.2 hat nach einer Tools Einfuehrung die Demo Daten behalten. Sind die noch unveraendert da, raeumen wir
-- sie weg (sonst wuerden zb die Demo Loot Regeln echte Items verkaufen). Nur wenn alles genau der Demo entspricht.
local function isDemoLoot(t)
	if type(t) ~= "table" or type(t.list) ~= "table" or type(t.groups) ~= "table" then return false end
	local demo = {}
	for _, e in ipairs(LR_ITEMS) do demo[e[1]] = e[2] end
	local n = 0
	for id, rule in pairs(t.list) do
		if demo[id] == nil then return false end
		n = n + 1
	end
	if n < 5 then return false end
	for _, g in pairs(t.groups) do
		local ok = false
		for _, dg in ipairs(LR_GROUPS) do if g.name == dg.name then ok = true end end
		if not ok and g.name ~= "Berufe" and g.name ~= "Professions" then return false end
	end
	return true
end
local function isDemoCs(c)
	local d = type(c) == "table" and c.cs
	local l = d and d.lists and d.lists[1]
	if type(l) ~= "table" or #l ~= #CS_LIST[1] then return false end
	for i, e in ipairs(CS_LIST[1]) do
		if type(l[i]) ~= "table" or l[i].id ~= e.id then return false end
	end
	return true
end
local function cleanDemoLeftovers()
	local acc = KeineZeitGuildToolsDB
	local fixed = false
	local lr = acc and acc.loot
	if type(lr) == "table" and lr.v2 then
		-- ab 1.4.4: pro Char und die alte gemeinsame Liste pruefen
		for k, t in pairs(lr.chars or {}) do
			if isDemoLoot(t) then lr.chars[k] = nil fixed = true end
		end
		if isDemoLoot(lr.legacy) then lr.legacy = nil fixed = true end
	elseif isDemoLoot(lr) then
		acc.loot = nil
		fixed = true
	end
	local c = KeineZeitGuildToolsCharDB
	if isDemoCs(c) then
		c.cs = nil
		-- Fensterlagen und Haken der Einfuehrung auch weg, die Tools nehmen dann ihren Standard
		if type(c.rb) == "table" then c.rb = nil end
		if type(c.cp) == "table" then c.cp = nil end
		if type(c.bis) == "table" then c.bis = nil end
		fixed = true
	end
	-- Demo Spieler aus Raid Check und die Demo Gilde aus den BiS Listen, echte Eintraege bleiben
	local demoNames = {}
	for _, p in ipairs(RAID) do demoNames[p[1]] = true end
	local rc = acc and acc.rcheck
	if type(rc) == "table" and type(rc.p) == "table" and rc.p["Thorgal Hammerschlag"] and rc.p["Borgo Amboss"] then
		for n in pairs(demoNames) do rc.p[n] = nil end
		fixed = true
	end
	if type(rc) == "table" and type(rc.own) == "table" then
		for k in pairs(rc.own) do
			if type(k) == "string" and k:find("^demo_") then rc.own[k] = nil end
		end
	end
	local bis = acc and acc.bis
	if type(bis) == "table" then
		for _, gn in ipairs({ "Demo Gilde", "Demo Guild" }) do
			if type(bis.g) == "table" and bis.g[gn] then bis.g[gn] = nil; fixed = true end
			if type(bis.rank) == "table" then bis.rank[gn] = nil end
		end
	end
	if fixed then
		print(T("|cff33ff99Keine Zeit:|r Reste der Einführung aus 1.4.2 entfernt (Demo Listen der Tools). Bitte stell deine Tools Einstellungen neu ein, sorry für den Ärger",
			"|cff33ff99Keine Zeit:|r Removed leftovers of the 1.4.2 tour (demo lists of the tools). Please set up your tools settings again, sorry for the trouble"))
	end
end

local rescue = CreateFrame("Frame")
rescue:RegisterEvent("PLAYER_LOGIN")
rescue:SetScript("OnEvent", function()
	local acc = KeineZeitGuildToolsDB
	local bk = acc and acc.tourBackup
	if type(bk) ~= "table" then
		pcall(cleanDemoLeftovers)
		return
	end
	-- Teile fuer alle Chars nur einmal zurueck, danach aus der Sicherung nehmen
	for _, k in ipairs(ACC_KEYS) do
		if bk[k] ~= nil then
			acc[k] = deep(bk[k])
			bk[k] = nil
		end
	end
	if isMyKey(bk.key) and type(bk.char) == "table" then
		KeineZeitGuildToolsCharDB = deep(bk.char)
		acc.tourBackup = nil
	end
	print(T("|cff33ff99Keine Zeit:|r Einstellungen der Tools nach einer abgebrochenen Einführung wiederhergestellt",
		"|cff33ff99Keine Zeit:|r Tools settings restored after an interrupted tour"))
	if G.Changed then G.Changed() end
end)
