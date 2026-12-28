-- Keine Zeit Guild Tools: Loot Regeln (hiess waehrend dem Testen Trash Loot).
-- Pro Item eine Regel: beim Wuerfelfenster vom Spiel automatisch Bedarf, Gier oder Passen, beim Haendler verkaufen
-- oder per Knopf aus den Taschen loeschen (automatisch laesst das Spiel nicht zu).
-- Dazu: Gruppen zum schnellen Ein und Ausschalten, Ausnahmen pro Char, Warnung bei wertvollen Items, Teilen und Import.
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T, L = G.Tools, G.L

G.AddTexts({
	LR_NAME = "Loot Regeln", LR_DESC = "Pro Item festlegen, was beim Würfeln passiert, verkaufen oder aus den Taschen löschen",
	LR_DROP = "Item hier reinziehen oder Shift Klick auf ein Item", LR_SEARCH = "Suchen", LR_COUNT = "%d Items auf der Liste",
	LR_COL_ITEM = "Item", LR_COL_RULE = "Wenn es droppt", LR_EMPTY = "Noch nichts auf der Liste. Zieh ein Item ins Feld oben.",
	LR_NEED = "Bedarf", LR_GREED = "Gier", LR_PASS = "Passen", LR_DEL = "Löschen", LR_SELL = "Verkaufen", LR_REMOVE = "Von der Liste nehmen",
	LR_FROMCHAR = "Von anderem Char holen", LR_FROMCHAR_TAB = "Von anderem Char", LR_FROMCHAR_TIP = "Jeder Char hat seine eigene Liste. Hier holst du Regeln von einem anderen Char und wählst aus, was du willst.",
	LR_PICKCHAR = "Char: %s", LR_PICKCHAR_NONE = "Char wählen", LR_FROMCHAR_TITLE = "Von anderem Char holen", LR_NOCHARS = "Noch keine anderen Chars mit Liste. Jeder Char bekommt seine Liste, sobald du ihn einloggst.", LR_CHAT = "Hinweise im Chat",
	LR_INST = "Würfeln nur in Instanzen",
	LR_DEL_BTN = "%d Items löschen", LR_DEL_TIP = "Löscht alle Items aus den Taschen, die auf der Liste auf Löschen stehen. Nie Epics, nie angezogene Items.",
	LR_FOOT = "Würfelt automatisch beim Würfelfenster vom Spiel (Gruppenloot), beim Plündermeister nicht. Verkaufen beim Öffnen eines Händlers. Löschen nie ab Episch.",
	LR_ROLLED = "%s: %s gewählt (Loot Regeln)", LR_DELETED = "%s gelöscht (Loot Regeln)", LR_SOLD = "%d Items verkauft für %s (Loot Regeln)", LR_NOSELL = "%s kann man beim Händler nicht verkaufen, bleibt liegen (Loot Regeln)",
	LR_CONFIRM_DEL = "Loot Regeln löscht jetzt %d Items aus deinen Taschen, die auf der Liste auf Löschen stehen. Das kann man nicht rückgängig machen. Weiter?",
	LR_CONFIRM_EXP = "Achtung, darunter sind wertvolle Items:\n\n%s\n\nTrotzdem alle %d löschen?",
	LR_EPIC = "Epics werden nie gelöscht.",
	LR_SORT = "Sortieren: %s", LR_SORT_TIP = "Reihenfolge der Liste wählen",
	LR_SORT_H_ADD = "Hinzugefügt", LR_SORT_H_NAME = "Name", LR_SORT_H_RULE = "Regel zuerst", LR_SORT_H_Q = "Seltenheit",
	LR_SORT_NEW = "Neueste zuerst", LR_SORT_OLD = "Älteste zuerst", LR_SORT_AZ = "A bis Z", LR_SORT_ZA = "Z bis A",
	LR_SORT_QHI = "Selten zuerst", LR_SORT_QLO = "Gewöhnlich zuerst",
	LR_KEEP_HEAD = "Anzahl behalten", LR_KEEPR = "Behalten", LR_KEEP_ASK = "Anzahl einstellen ...", LR_KEEP_SET = "%d behalten (ändern)", LR_KEEP_Q = "Wie viele davon behalten? Angelegte und auf der Bank zählen mit. Der Rest wird verkauft oder gelöscht. 0 = keins.", LR_KEEP_NONE = "Nichts behalten", LR_KEEP_MARK = "behält %d", LR_KEEP_TIP = "Du behältst mindestens %d, angelegte und auf der Bank zählen mit. Ganze Stapel werden nicht geteilt, darum können es ein paar mehr sein.",
	LR_FOR_CHAR = "Nur für %s", LR_LIKE_ALL = "Wie alle anderen Chars", LR_EXC = "Ausnahmen:",
	LR_GROUP = "Gruppe", LR_NOGROUP = "Ohne Gruppe", LR_NEWGROUP = "Neue Gruppe", LR_NEWGROUP_ASK = "Name der neuen Gruppe:",
	LR_RENAME = "Umbenennen", LR_RENAME_ASK = "Neuer Name der Gruppe:", LR_GDEL = "Gruppe löschen (Items bleiben)",
	LR_ON = "Aktiv", LR_OFF = "Aus", LR_GROUP_TIP = "Klick: auf und zu. Rechtsklick: umbenennen oder löschen. Items mit der Maus hierher ziehen.",
	LR_GROUP_OFF = "Gruppe ist aus: keine Regel darin greift.",
	LR_ROW_TIP = "Rechtsklick: Gruppe oder Behalten. Ziehen: in eine Gruppe verschieben.",
	LR_WARN = "Löschen: warnen bei Wert über", LR_GOLD = "Gold", LR_WARN_TIP = "Vor dem Löschen kommt eine Warnung, wenn ein Item mehr wert ist. 0 = nie warnen.", LR_WORTH = "Wert etwa %s",
	LR_SHARE = "Teilen", LR_IMPORT = "Import", LR_SHARE_TITLE = "Loot Regeln teilen", LR_IMPORT_TITLE = "Loot Regeln importieren",
	LR_ALL_ON = "Alle an", LR_ALL_OFF = "Alle aus", LR_FILTER = "Filter: %s", LR_F_ALL = "Alles",
	LR_SHARE_HINT = "Auf Kopieren klicken, dann Strg+C drücken und zb in Discord einfügen.", LR_IMPORT_HINT = "Auf Einfügen klicken, dann Strg+V drücken",
	LR_MINE = "Bei dir: %s", LR_SAME = "Schon gleich bei dir", LR_ASK_OVER = "%d davon hast du schon mit einer anderen Regel oder Gruppe. Überschreiben?", LR_OVER_YES = "Überschreiben", LR_OVER_NO = "Nur neue", LR_TAKE = "%d übernehmen", LR_IMPORTED = "%d Regeln übernommen (Loot Regeln)",
	LR_BAD = "Text nicht erkannt.",
	LR_NEWCOND = "Neue Bedingung", LR_CONDS = "Bedingungen", LR_ITEMS = "Einzelne Items",
	LR_CONDS_TIP = "Regeln für ganze Arten von Items. Von oben nach unten gilt die erste passende. Steht ein Item selbst auf der Liste, gilt dessen Regel. Nie Epics, nie Questitems, nie Items ohne Händlerpreis.",
	LR_C_TITLE_EDIT = "Bedingung bearbeiten", LR_C_NAME = "Name (frei)", LR_C_Q = "Qualität", LR_C_PRICE = "Händlerpreis", LR_C_ANY = "egal", LR_C_LT = "unter", LR_C_GE = "ab",
	LR_C_CLS = "Itemart", LR_C_ALL = "Alle", LR_C_LVL = "Itemstufe", LR_C_TO = "bis", LR_C_BOUND = "Gebunden", LR_C_YES = "ja", LR_C_NO = "nein", LR_C_ACT = "Aktion",
	LR_C_LVL_FT = "Stufe %d bis %d", LR_C_LVL_F = "ab Stufe %d", LR_C_LVL_T = "bis Stufe %d", LR_C_BD_Y = "gebunden", LR_C_BD_N = "nicht gebunden",
	LR_C_HITS = "Trifft gerade %d Items in deinen Taschen", LR_C_NOQ = "Mindestens eine Qualität wählen", LR_SAVE = "Speichern",
	LR_C_EDIT = "Bearbeiten", LR_C_DEL = "Bedingung löschen", LR_C_DEL_ASK = "Bedingung \"%s\" löschen?", LR_C_OFF = "Bedingung ist aus.",
	LR_C_ROW_TIP = "Rechtsklick: bearbeiten oder löschen. Ziehen: Reihenfolge ändern, die oberste passende gilt.",
	LR_C_SELLASK = "Die Bedingung \"%s\" verkauft jetzt zum ersten Mal:\n\n%s\n\nDer Händler kauft nur die letzten 12 zurück. Danach verkauft sie ohne zu fragen.", LR_C_NOTNOW = "Diesmal nicht",
	LR_Q0 = "Grau", LR_Q1 = "Weiss", LR_Q2 = "Grün", LR_Q3 = "Blau",
	LR_C_NEWH = "Beute", LR_C_NEW = "nur neu geplündert", LR_C_NEWL = "nur neue Beute", LR_C_NEW_TIP = "Zählt nur, was du nach dem Speichern aus dem Loot bekommst. Was schon in den Taschen liegt, per Post, Handel, Quest oder Herstellen kommt, bleibt in Ruhe.", LR_COPY = "Kopieren", LR_PASTE = "Einfügen", LR_PRESS_C = "Jetzt Strg+C", LR_PRESS_V = "Jetzt Strg+V", LR_CHOSEN = "%d von %d gewählt",
}, {
	LR_NAME = "Loot Rules", LR_DESC = "Set per item what happens when rolling, sell it or delete it from your bags",
	LR_DROP = "Drag an item here or shift click an item", LR_SEARCH = "Search", LR_COUNT = "%d items on the list",
	LR_COL_ITEM = "Item", LR_COL_RULE = "When it drops", LR_EMPTY = "Nothing on the list yet. Drag an item into the field above.",
	LR_NEED = "Need", LR_GREED = "Greed", LR_PASS = "Pass", LR_DEL = "Delete", LR_SELL = "Sell", LR_REMOVE = "Remove from the list",
	LR_FROMCHAR = "Take from another char", LR_FROMCHAR_TAB = "From another char", LR_FROMCHAR_TIP = "Every char has its own list. Here you take rules from another char and pick what you want.",
	LR_PICKCHAR = "Char: %s", LR_PICKCHAR_NONE = "Pick a char", LR_FROMCHAR_TITLE = "Take from another char", LR_NOCHARS = "No other chars with a list yet. Every char gets its list as soon as you log it in.", LR_CHAT = "Notes in chat",
	LR_INST = "Roll only in instances",
	LR_DEL_BTN = "Delete %d items", LR_DEL_TIP = "Deletes all items from your bags that are set to delete on the list. Never epics, never equipped items.",
	LR_FOOT = "Rolls automatically in the game's roll window (group loot), not with master loot. Sells when you open a vendor. Never deletes epics.",
	LR_ROLLED = "%s: chose %s (Loot Rules)", LR_DELETED = "%s deleted (Loot Rules)", LR_SOLD = "Sold %d items for %s (Loot Rules)", LR_NOSELL = "%s cannot be sold to a vendor, it stays (Loot Rules)",
	LR_CONFIRM_DEL = "Loot Rules now deletes %d items from your bags that are set to delete on the list. This cannot be undone. Continue?",
	LR_CONFIRM_EXP = "Careful, valuable items among them:\n\n%s\n\nDelete all %d anyway?",
	LR_EPIC = "Epics are never deleted.",
	LR_SORT = "Sort: %s", LR_SORT_TIP = "Choose the order of the list",
	LR_SORT_H_ADD = "Added", LR_SORT_H_NAME = "Name", LR_SORT_H_RULE = "Rule first", LR_SORT_H_Q = "Rarity",
	LR_SORT_NEW = "Newest first", LR_SORT_OLD = "Oldest first", LR_SORT_AZ = "A to Z", LR_SORT_ZA = "Z to A",
	LR_SORT_QHI = "Rare first", LR_SORT_QLO = "Common first",
	LR_KEEP_HEAD = "Keep amount", LR_KEEPR = "Keep", LR_KEEP_ASK = "Set amount ...", LR_KEEP_SET = "Keep %d (change)", LR_KEEP_Q = "How many to keep? Equipped and in the bank count too. The rest is sold or deleted. 0 = none.", LR_KEEP_NONE = "Keep none", LR_KEEP_MARK = "keeps %d", LR_KEEP_TIP = "You keep at least %d, equipped and in the bank count too. Whole stacks are not split, so it can be a few more.",
	LR_FOR_CHAR = "Only for %s", LR_LIKE_ALL = "Same as the other chars", LR_EXC = "Exceptions:",
	LR_GROUP = "Group", LR_NOGROUP = "No group", LR_NEWGROUP = "New group", LR_NEWGROUP_ASK = "Name of the new group:",
	LR_RENAME = "Rename", LR_RENAME_ASK = "New name of the group:", LR_GDEL = "Delete group (items stay)",
	LR_ON = "Active", LR_OFF = "Off", LR_GROUP_TIP = "Click: open and close. Right click: rename or delete. Drag items here with the mouse.",
	LR_GROUP_OFF = "Group is off: no rule in it applies.",
	LR_ROW_TIP = "Right click: group or keep. Drag: move into a group.",
	LR_WARN = "Delete: warn when worth over", LR_GOLD = "gold", LR_WARN_TIP = "Before deleting you get a warning if an item is worth more. 0 = never warn.", LR_WORTH = "Worth about %s",
	LR_SHARE = "Share", LR_IMPORT = "Import", LR_SHARE_TITLE = "Share loot rules", LR_IMPORT_TITLE = "Import loot rules",
	LR_ALL_ON = "All on", LR_ALL_OFF = "All off", LR_FILTER = "Filter: %s", LR_F_ALL = "Everything",
	LR_SHARE_HINT = "Click Copy, then press Ctrl+C and paste it on Discord for example.", LR_IMPORT_HINT = "Click Paste, then press Ctrl+V",
	LR_MINE = "Yours: %s", LR_SAME = "Already the same for you", LR_ASK_OVER = "You already have %d of them with a different rule or group. Overwrite?", LR_OVER_YES = "Overwrite", LR_OVER_NO = "Only new ones", LR_TAKE = "Take %d", LR_IMPORTED = "%d rules taken over (Loot Rules)",
	LR_BAD = "Text not recognized.",
	LR_NEWCOND = "New condition", LR_CONDS = "Conditions", LR_ITEMS = "Single items",
	LR_CONDS_TIP = "Rules for whole kinds of items. From top to bottom the first match applies. If an item is on the list itself, its own rule applies. Never epics, never quest items, never items without a vendor price.",
	LR_C_TITLE_EDIT = "Edit condition", LR_C_NAME = "Name (free)", LR_C_Q = "Quality", LR_C_PRICE = "Vendor price", LR_C_ANY = "any", LR_C_LT = "under", LR_C_GE = "from",
	LR_C_CLS = "Item type", LR_C_ALL = "All", LR_C_LVL = "Item level", LR_C_TO = "to", LR_C_BOUND = "Bound", LR_C_YES = "yes", LR_C_NO = "no", LR_C_ACT = "Action",
	LR_C_LVL_FT = "level %d to %d", LR_C_LVL_F = "from level %d", LR_C_LVL_T = "up to level %d", LR_C_BD_Y = "bound", LR_C_BD_N = "not bound",
	LR_C_HITS = "Matches %d items in your bags right now", LR_C_NOQ = "Choose at least one quality", LR_SAVE = "Save",
	LR_C_EDIT = "Edit", LR_C_DEL = "Delete condition", LR_C_DEL_ASK = "Delete condition \"%s\"?", LR_C_OFF = "Condition is off.",
	LR_C_ROW_TIP = "Right click: edit or delete. Drag: change the order, the top match applies.",
	LR_C_SELLASK = "The condition \"%s\" sells for the first time now:\n\n%s\n\nThe vendor only buys back the last 12. After this it sells without asking.", LR_C_NOTNOW = "Not this time",
	LR_Q0 = "Grey", LR_Q1 = "White", LR_Q2 = "Green", LR_Q3 = "Blue",
	LR_C_NEWH = "Loot", LR_C_NEW = "only newly looted", LR_C_NEWL = "only new loot", LR_C_NEW_TIP = "Only counts what you get from loot after saving. What is already in your bags or comes by mail, trade, quest or crafting stays alone.", LR_COPY = "Copy", LR_PASTE = "Paste", LR_PRESS_C = "Now Ctrl+C", LR_PRESS_V = "Now Ctrl+V", LR_CHOSEN = "%d of %d chosen",
})

local LR = {}
local CD = { cache = {}, no = {}, targets = {}, QMAX = 3 }  -- Bedingungen (eigene Tabelle, spart lokale Namen)
T.LootRules = LR
local RULES = { "need", "greed", "pass", "sell", "del", "keep" }
local RULE_TEXT = { need = "LR_NEED", greed = "LR_GREED", pass = "LR_PASS", sell = "LR_SELL", del = "LR_DEL", keep = "LR_KEEPR" }
local ROLL = { need = 1, greed = 2, pass = 0, sell = 2, del = 0 } -- Verkaufen: Gier, Loeschen: passen. Behalten: nicht wuerfeln, nie verkaufen oder loeschen
local COLORS = { need = { 0.55, 0.9, 0.4 }, greed = { 0.95, 0.8, 0.35 }, pass = { 0.85, 0.85, 0.85 }, sell = { 0.4, 0.8, 1 }, del = { 1, 0.4, 0.4 }, keep = { 0.75, 0.6, 1 } }
local CODE = { need = "n", greed = "g", pass = "p", sell = "s", del = "d", keep = "k" }
local DECODE = { n = "need", g = "greed", p = "pass", s = "sell", d = "del", k = "keep" }
local EPIC = 4

------------------------------------------------------------
-- Daten: ab 1.4.4 hat jeder Char alles fuer sich (Liste, Gruppen, Behalten, Einstellungen).
-- Alles liegt im Konto unter chars[Name-Realm], damit man von einem anderen Char Regeln holen kann.
-- Bis 1.4.3 gab es eine Liste fuer alle: die bleibt als legacy liegen, jeder Char startet einmal mit einer Kopie.
------------------------------------------------------------
-- der Name aendert sich nicht waehrend man spielt: einmal bilden (wird bei jedem Taschen Scan gebraucht)
-- mit Vor und Nachnamen (frueher nur Vorname, siehe oldCharKey)
local myKey
local function fullMe()
	local n = (G.RealMe or G.Me)()
	if type(n) ~= "string" or n == "" then n = UnitName("player") end
	return G.Short and G.Short(n) or n
end
local function charKey()
	if myKey then return myKey end
	local n, r = fullMe(), GetRealmName()
	if not n or not r or r == "" then return (n or "?") .. "-" .. (r or "") end
	myKey = n .. "-" .. r
	return myKey
end
local function oldCharKey() return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "") end
LR.CharKey = charKey
local function me() return G.Short and G.Short((G.RealMe or G.Me)()) or UnitName("player") end
local function deep(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = deep(v) end
	return o
end
local function root()
	local d = KeineZeitGuildToolsDB
	if not d then return nil end
	-- alte Daten aus der Testzeit von Trash Loot wegraeumen
	d.trash = nil
	d.loot = d.loot or {}
	if not d.loot.v2 then
		local old = d.loot
		d.loot = { v2 = true, chars = {}, legacy = next(old) and old or nil }
	end
	d.loot.chars = d.loot.chars or {}
	return d.loot
end
local function fill(t)
	t.list = t.list or {}
	t.groups = t.groups or {}   -- Nummer -> { name, off, closed }
	t.grp = t.grp or {}         -- Item -> Gruppe
	t.exc = t.exc or {}         -- alt, bleibt leer (frueher Ausnahmen pro Char)
	t.keep = t.keep or {}       -- Item -> so viele behalten, der Rest wird verkauft oder geloescht
	t.conds = t.conds or {}     -- Bedingungen, oberste passende gilt
	if t.chat == nil then t.chat = true end
	if t.warn == nil then t.warn = 5 end
	return t
end
local function adb()
	local r = root()
	if not r then return nil end
	local key = charKey()
	local t = r.chars[key]
	-- frueher nur mit Vorname gespeichert: einmal uebernehmen
	local ok = oldCharKey()
	if not t and ok ~= key and type(r.chars[ok]) == "table" then
		t = r.chars[ok]
		r.chars[key], r.chars[ok] = t, nil
	end
	if not t then
		t = {}
		local old = r.legacy
		if type(old) == "table" then
			t = deep(old)
			-- war die Liste bisher pro Char, gilt die eigene Liste von diesem Char
			local c = KeineZeitGuildToolsCharDB
			local own = c and type(c.loot) == "table" and c.loot.list
			if old.all == false and type(own) == "table" then t.list = deep(own) end
			-- Ausnahmen fuer diesen Char werden zu seiner Regel
			local my = me()
			for id, e in pairs(old.exc or {}) do
				if type(e) == "table" and e[my] and t.list[id] then t.list[id] = e[my] end
			end
		end
		t.exc, t.all = {}, nil
		r.chars[key] = t
	end
	return fill(t)
end
LR.DB = adb
function LR.List()
	local a = adb()
	return a and a.list or {}
end
-- andere Chars mit eigener Liste: { key, name, n }
function LR.OtherChars()
	local r = root()
	local out = {}
	if not r then return out end
	local mine = charKey()
	for key, t in pairs(r.chars) do
		if key ~= mine and type(t) == "table" and type(t.list) == "table" then
			local n = 0
			for _ in pairs(t.list) do n = n + 1 end
			out[#out + 1] = { key = key, name = key, n = n, t = t }
		end
	end
	table.sort(out, function(x, y) return x.key < y.key end)
	return out
end
function LR.Opt() return adb() or {} end
function LR.GroupOf(id)
	local a = adb()
	local gid = a and a.grp[id]
	if gid and a.groups[gid] then return gid, a.groups[gid] end
	return nil
end
-- Ausnahmen pro Char gibt es nicht mehr, jeder Char hat seine eigene Liste
function LR.Exception() return nil end
-- Regel, die wirklich gilt: Gruppe aus heisst keine Regel, Ausnahme fuer diesen Char geht vor
-- Einzelne Items gehen immer vor, sonst die oberste passende Bedingung (gibt dann auch die Bedingung zurueck).
-- bound: "y" oder "n" beim Wuerfeln, in den Taschen bag und slot
function LR.Rule(id, bound, bag, slot)
	if not id then return nil end
	local base = LR.List()[id]
	if not base then
		if LR.CondRule then return LR.CondRule(id, bound, bag, slot) end
		return nil
	end
	local _, g = LR.GroupOf(id)
	if g and g.off then return nil end
	return LR.Exception(id) or base
end
function LR.Set(id, rule)
	if not id then return end
	LR.List()[id] = rule
	local a = adb()
	if a then
		-- wann es auf die Liste kam, fuer die Sortierung "Hinzugefuegt"
		a.added = a.added or {}
		if rule and not a.added[id] then
			a.seq = (a.seq or 0) + 1
			a.added[id] = a.seq
		elseif not rule then
			a.added[id], a.grp[id], a.exc[id], a.keep[id] = nil, nil, nil, nil
		end
	end
	G.Changed()
end
function LR.SetException(id, rule)
	local a = adb()
	if not a then return end
	a.exc[id] = a.exc[id] or {}
	a.exc[id][me()] = rule
	if not next(a.exc[id]) then a.exc[id] = nil end
	G.Changed()
end
function LR.SetGroup(id, gid)
	local a = adb()
	if not a then return end
	a.grp[id] = (gid and a.groups[gid]) and gid or nil
	G.Changed()
end
local function cleanName(s)
	s = tostring(s or ""):gsub("[|;,:\n\r]", ""):gsub("^%s+", ""):gsub("%s+$", "")
	return s:sub(1, 30)
end
function LR.NewGroup(name)
	local a = adb()
	name = cleanName(name)
	if not a or name == "" then return nil end
	for gid, g in pairs(a.groups) do
		if g.name:lower() == name:lower() then return gid end
	end
	a.gseq = (a.gseq or 0) + 1
	a.groups[a.gseq] = { name = name }
	G.Changed()
	return a.gseq
end
function LR.DeleteGroup(gid)
	local a = adb()
	if not a then return end
	a.groups[gid] = nil
	for id, g in pairs(a.grp) do
		if g == gid then a.grp[id] = nil end
	end
	G.Changed()
end

local function chat(text)
	if LR.Opt().chat then print("|cffffd100Keine Zeit:|r " .. text) end
end
local function active()
	if LR.Opt().inst then
		local inInst = IsInInstance and IsInInstance()
		return inInst and true or false
	end
	return true
end
local function itemName(id)
	if G.ItemName then return G.ItemName(id, "#" .. id) end
	local n = G.Call("C_Item.GetItemNameByID", id) or G.Call("GetItemInfo", id)
	return type(n) == "string" and n or ("#" .. id)
end
local function itemIcon(id)
	return G.Call("C_Item.GetItemIconByID", id) or 134400
end
local function itemQuality(id)
	local q = G.Call("C_Item.GetItemQualityByID", id)
	if type(q) ~= "number" then q = select(3, G.Call("GetItemInfo", id)) end
	return type(q) == "number" and q or 1
end
-- Verkaufspreis beim Haendler. nil = das Spiel kennt das Item noch nicht (Laden wird angestossen)
local function sellPrice(id)
	local p = select(11, G.Call("C_Item.GetItemInfo", id))
	if type(p) ~= "number" then p = select(11, G.Call("GetItemInfo", id)) end
	if type(p) ~= "number" then
		G.Call("C_Item.RequestLoadItemDataByID", id)
		return nil
	end
	return p
end
-- Wert eines Items: Auktionshaus (aus den Berufen, wenn da), sonst Haendler Verkaufspreis
local function worth(id)
	local p = 0
	if G.Price then
		local ok, v = pcall(G.Price, id)
		if ok and type(v) == "number" then p = v end
	end
	return math.max(p, sellPrice(id) or 0)
end
local function expensive(id)
	local w = tonumber(LR.Opt().warn) or 0
	if w <= 0 then return false end
	return worth(id) > w * 10000
end
local function money(c)
	if G.Money then return G.Money(c) end
	return (G.Call("GetCoinTextureString", c)) or tostring(c)
end
local function qColor(q)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end

------------------------------------------------------------
-- Bedingungen: Regeln fuer ganze Arten von Items (Qualitaet bis blau, Haendlerpreis, Itemart, Stufe, gebunden).
-- Nie Epics, nie Questitems, nie Items ohne Haendlerpreis. Nur Wuerfeln und Taschen, nie angezogene Items
------------------------------------------------------------
function CD.info(id)
	local c = CD.cache[id]
	if c then return c end
	local n, _, q, lvl, _, _, _, _, _, _, price, cls, sub, bind = G.Call("GetItemInfo", id)
	if not n then
		-- noch nicht im Speicher vom Spiel: laden lassen, geprueft wird danach
		G.Call("C_Item.RequestLoadItemDataByID", id)
		CD.missing = true
		return nil
	end
	c = { q = q, lvl = tonumber(lvl) or 0, price = tonumber(price) or 0, cls = cls, sub = sub, bind = bind }
	CD.cache[id] = c
	return c
end
function CD.boundAt(bag, slot, inf)
	if bag and ItemLocation and ItemLocation.CreateFromBagAndSlot and C_Item and C_Item.IsBound then
		local ok, loc = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
		if ok and loc then
			local ok2, v = pcall(C_Item.IsBound, loc)
			if ok2 and v ~= nil then
				if v then return "y" end
				return "n"
			end
		end
	end
	if inf.bind == 1 then return "y" end
	if inf.bind == 0 then return "n" end
	return nil
end
-- Berufswerkzeuge fallen nie unter eine Bedingung (Angeln dazu ueber die Waffenart)
CD.TOOLS = { [5956] = true, [2901] = true, [7005] = true, [6219] = true, [10498] = true, [9149] = true, [20815] = true,
	[5060] = true, [15846] = true, [4471] = true, [6218] = true, [6339] = true, [11130] = true, [11145] = true, [16207] = true,
	[22461] = true, [22462] = true, [22463] = true, [6256] = true, [6365] = true, [6366] = true, [6367] = true, [12225] = true,
	[19970] = true, [19022] = true, [25978] = true }
function CD.match(c, inf, bound, bag, slot, id)
	if type(inf.q) ~= "number" or inf.q > CD.QMAX then return false end
	if (id and CD.TOOLS[id]) or (inf.cls == 2 and inf.sub == 20) then return false end
	if inf.cls == 12 or inf.bind == 4 or inf.price <= 0 then return false end
	if not (c.q and c.q[inf.q]) then return false end
	if c.pm == "lt" and not (inf.price < (c.pr or 0)) then return false end
	if c.pm == "ge" and not (inf.price >= (c.pr or 0)) then return false end
	if c.cls and inf.cls ~= c.cls then return false end
	if c.l1 and inf.lvl < c.l1 then return false end
	if c.l2 and inf.lvl > c.l2 then return false end
	if c.bd then
		local b = bound or CD.boundAt(bag, slot, inf)
		if b ~= c.bd then return false end
	end
	-- nur neu Gepluendertes: beim Wuerfeln ist es immer neu, in den Taschen nur, was seit dem Speichern aus dem Loot kam
	if c.new and not bound then
		local a = adb()
		local t = a and a.looted and id and a.looted[id]
		if not t or t < (c.newSince or 0) then return false end
	end
	return true
end
function LR.Conds()
	local a = adb()
	return a and a.conds or {}
end
function LR.CondRule(id, bound, bag, slot)
	local cs = LR.Conds()
	if #cs == 0 or not id then return nil end
	local inf = CD.info(id)
	if not inf then return nil end
	for _, c in ipairs(cs) do
		if not c.off and c.act and CD.match(c, inf, bound, bag, slot, id) then return c.act, c end
	end
	return nil
end
function CD.short(cp)
	cp = tonumber(cp) or 0
	local g, si, co = math.floor(cp / 10000), math.floor(cp / 100) % 100, cp % 100
	local t = {}
	if g > 0 then t[#t + 1] = g .. "g" end
	if si > 0 then t[#t + 1] = si .. "s" end
	if co > 0 or #t == 0 then t[#t + 1] = co .. "c" end
	return table.concat(t, " ")
end
CD.QCOL = { [0] = "9d9d9d", [1] = "ffffff", [2] = "1eff00", [3] = "0070dd" }
CD.CLASSES = { 0, 2, 4, 5, 7, 9, 1, 15 }
function CD.className(cls)
	local n = G.Call("C_Item.GetItemClassInfo", cls)
	if type(n) ~= "string" then n = G.Call("GetItemClassInfo", cls) end
	return type(n) == "string" and n or ("#" .. tostring(cls))
end
-- Beschreibung aus den Angaben (plain: ohne Farben)
function CD.label(c, plain)
	local qs, parts = {}, {}
	for q = 0, CD.QMAX do
		if c.q and c.q[q] then
			if plain then qs[#qs + 1] = L["LR_Q" .. q] else qs[#qs + 1] = "|cff" .. CD.QCOL[q] .. L["LR_Q" .. q] .. "|r" end
		end
	end
	parts[1] = table.concat(qs, ", ")
	if c.pm == "lt" then parts[#parts + 1] = L.LR_C_LT .. " " .. CD.short(c.pr) end
	if c.pm == "ge" then parts[#parts + 1] = L.LR_C_GE .. " " .. CD.short(c.pr) end
	if c.cls then parts[#parts + 1] = CD.className(c.cls) end
	if c.l1 and c.l2 then parts[#parts + 1] = L.LR_C_LVL_FT:format(c.l1, c.l2)
	elseif c.l1 then parts[#parts + 1] = L.LR_C_LVL_F:format(c.l1)
	elseif c.l2 then parts[#parts + 1] = L.LR_C_LVL_T:format(c.l2) end
	if c.bd == "y" then parts[#parts + 1] = L.LR_C_BD_Y end
	if c.bd == "n" then parts[#parts + 1] = L.LR_C_BD_N end
	if c.new then parts[#parts + 1] = L.LR_C_NEWL end
	return table.concat(parts, ", ")
end
function CD.title(c, plain)
	if c.name and c.name ~= "" then return c.name end
	return CD.label(c, plain)
end
-- Text fuer Teilen: C + Qualitaeten, Preisart, Preis, Itemart, Stufe von, bis, gebunden, Regel, Name
function CD.enc(c, noName)
	local qs = ""
	for q = 0, CD.QMAX do if c.q and c.q[q] then qs = qs .. q end end
	local pm = "-"
	if c.pm == "lt" then pm = "l" elseif c.pm == "ge" then pm = "g" end
	local s = "C" .. qs .. "," .. pm .. "," .. (c.pm and (c.pr or 0) or "") .. "," .. (c.cls or "") .. "," .. (c.l1 or "") .. ","
		.. (c.l2 or "") .. "," .. (c.bd or "-") .. "," .. (c.new and "n" or "-") .. "," .. (CODE[c.act] or "g")
	if noName then return s end
	return s .. "," .. cleanName(c.name or "")
end
function CD.dec(s)
	local qs, pm, pr, cls, l1, l2, bd, nw, act, name = s:match("^%s*C(%d*),([lg%-]),(%d*),(%d*),(%d*),(%d*),([yn%-]),([n%-]),(%a),?(.*)$")
	if not qs or qs == "" or not DECODE[act] then return nil end
	local c = { q = {}, act = DECODE[act] }
	for d in qs:gmatch("%d") do
		local q = tonumber(d)
		if q <= CD.QMAX then c.q[q] = true end
	end
	if not next(c.q) then return nil end
	if pm == "l" then c.pm = "lt" elseif pm == "g" then c.pm = "ge" end
	if c.pm then c.pr = tonumber(pr) or 0 end
	c.cls, c.l1, c.l2 = tonumber(cls), tonumber(l1), tonumber(l2)
	if bd ~= "-" then c.bd = bd end
	if nw == "n" then c.new = true end
	name = cleanName(name)
	if name ~= "" then c.name = name end
	return c
end
function CD.copy(c)
	local o = {}
	for k, v in pairs(c) do o[k] = v end
	o.q = {}
	for q, v in pairs(c.q or {}) do o.q[q] = v end
	o.off, o.ok = nil, nil
	return o
end
-- gibt es die gleiche Bedingung (ohne Name) schon?
function CD.have(c)
	local k = CD.enc(c, true)
	for _, x in ipairs(LR.Conds()) do
		if CD.enc(x, true) == k then return true end
	end
	return false
end

------------------------------------------------------------
-- Wuerfeln: beim Wuerfelfenster vom Spiel
------------------------------------------------------------
local function linkId(link)
	if type(link) ~= "string" or (G.Secret and G.Secret(link)) then return nil end
	return tonumber(link:match("item:(%d+)"))
end
local function onRoll(rollID, tries)
	if not active() then return end
	local id = linkId(G.Call("GetLootRollItemLink", rollID))
	if not id then return end
	local info = { G.Call("GetLootRollItemInfo", rollID) }
	-- info[5]: wird beim Aufheben gebunden
	local rule = LR.Rule(id, info[5] and "y" or "n")
	if not rule then
		-- Bedingungen: kennt das Spiel das Item noch nicht, kurz warten und nochmal
		if not LR.List()[id] and #LR.Conds() > 0 and not CD.cache[id] and (tries or 0) < 6 then
			C_Timer.After(0.5, function() onRoll(rollID, (tries or 0) + 1) end)
		end
		return
	end
	local canNeed, canGreed = info[6], info[7]
	local how = ROLL[rule]
	if how == nil then return end
	if how == 1 and canNeed == false then how = canGreed == false and 0 or 2 end
	if how == 2 and canGreed == false then how = 0 end
	if RollOnLoot then pcall(RollOnLoot, rollID, how) end
	local word = how == 1 and L.LR_NEED or how == 2 and L.LR_GREED or L.LR_PASS
	chat(L.LR_ROLLED:format(itemName(id), word))
end
-- Nachfrage bei Items, die beim Aufheben gebunden werden: nur fuer Items von der Liste bestaetigen
local function onConfirm(rollID, rollType)
	local id = linkId(G.Call("GetLootRollItemLink", rollID))
	if not LR.Rule(id, "y") then return end
	-- das Fenster vom Spiel nicht selbst schliessen (StaticPopup_Hide von einem Addon steckt die Fenster an,
	-- danach blockiert das Spiel die Bestaetigung beim Looten von gebundenen Items)
	if ConfirmLootRoll then pcall(ConfirmLootRoll, rollID, rollType) end
end

------------------------------------------------------------
-- Taschen
------------------------------------------------------------
local function numSlots(bag)
	return G.Call("C_Container.GetContainerNumSlots", bag) or G.Call("GetContainerNumSlots", bag) or 0
end
local function slotItem(bag, slot)
	local i = G.Call("C_Container.GetContainerItemInfo", bag, slot)
	if type(i) == "table" then return i.itemID, i.isLocked, i.quality, i.stackCount end
	local _, count, locked, q, _, _, _, _, _, id = G.Call("GetContainerItemInfo", bag, slot)
	return id, locked, q, count
end
-- alle Plaetze mit einer Regel: { bag, slot, id, count }
function LR.Keep(id)
	local a = adb()
	return a and a.keep[id] or 0
end
function LR.SetKeep(id, n)
	local a = adb()
	if not a then return end
	a.keep[id] = (n and n > 0) and n or nil
	G.Changed()
end
-- Was ausserhalb der Taschen schon da ist: angelegt und auf der Bank (Bank nur, soweit das Spiel sie kennt,
-- also nachdem man sie einmal offen hatte). Zaehlt beim Behalten mit.
local function elsewhere(id)
	local n = 0
	for slot = 1, 19 do
		if G.Call("GetInventoryItemID", "player", slot) == id then n = n + 1 end
	end
	local fn = _G.GetItemCount and "GetItemCount" or "C_Item.GetItemCount"
	local bags = tonumber(G.Call(fn, id)) or 0
	local all = tonumber(G.Call(fn, id, true)) or 0
	if all > bags then n = n + (all - bags) end
	return n
end
LR.Elsewhere = elsewhere
local function bagsWith(rule, noEpic)
	local found, total = {}, {}
	for _, bag in ipairs(G.BagIds()) do
		for slot = 1, numSlots(bag) do
			local id, locked, q, count = slotItem(bag, slot)
			local r, cond
			if id and not locked then r, cond = LR.Rule(id, nil, bag, slot) end
			if r and r == rule then
				q = type(q) == "number" and q or itemQuality(id)
				if not noEpic or q < EPIC then
					count = tonumber(count) or 1
					found[#found + 1] = { bag, slot, id, count, cond }
					total[id] = (total[id] or 0) + count
				end
			end
		end
	end
	-- "behalten": kleine Stapel zuerst weg, solange danach noch genug uebrig bleibt
	table.sort(found, function(x, y)
		if x[3] ~= y[3] then return x[3] < y[3] end
		return x[4] < y[4]
	end)
	local out, gone, extra = {}, {}, {}
	for _, p in ipairs(found) do
		local keep = LR.Keep(p[3])
		if keep > 0 and not extra[p[3]] then extra[p[3]] = elsewhere(p[3]) end
		local left = total[p[3]] + (extra[p[3]] or 0) - (gone[p[3]] or 0) - p[4]
		if keep == 0 or left >= keep then
			out[#out + 1] = p
			gone[p[3]] = (gone[p[3]] or 0) + p[4]
		end
	end
	return out
end
function LR.Pending() return bagsWith("del", true) end

------------------------------------------------------------
-- Verkaufen: beim Haendler, nacheinander, solange der Haendler offen ist
------------------------------------------------------------
local merchantOpen, selling = false, false
local function useItem(bag, slot)
	if C_Container and C_Container.UseContainerItem then return C_Container.UseContainerItem(bag, slot) end
	return UseContainerItem(bag, slot)
end
local sellRound, sellSkip = 0, {}
local function sellAll()
	if selling or not merchantOpen then return end
	local list = bagsWith("sell", false)
	-- Bedingung, die zum ersten Mal verkauft: einmal fragen (der Haendler kauft nur die letzten 12 zurueck)
	local rest, askC, askL = {}, nil, {}
	for _, p in ipairs(list) do
		local c = p[5]
		if c and not c.ok then
			if not CD.no[c] and (not askC or askC == c) then
				askC = c
				askL[#askL + 1] = p
			end
		else
			rest[#rest + 1] = p
		end
	end
	if askC and not CD.asking then
		CD.asking = true
		local names, seen = {}, {}
		for _, p in ipairs(askL) do
			if not seen[p[3]] and #names < 12 then
				seen[p[3]] = true
				names[#names + 1] = itemName(p[3])
			end
		end
		G.Ask(L.LR_C_SELLASK:format(CD.title(askC, true), table.concat(names, "\n")), function()
			askC.ok = true
			CD.asking = false
			G.Changed()
			sellAll()
		end, { yes = L.LR_SELL, alt = L.LR_C_NOTNOW, no = CANCEL,
			onAlt = function() CD.no[askC] = true CD.asking = false end,
			onNo = function() CD.no[askC] = true CD.asking = false end })
	end
	list = rest
	if #list == 0 then return end
	selling = true
	sellRound = sellRound + 1
	local i, n, sum, later = 0, 0, 0, false
	local noPrice = {}
	local function step()
		i = i + 1
		local p = list[i]
		if not p or not merchantOpen then
			selling = false
			if n > 0 then chat(L.LR_SOLD:format(n, money(sum))) end
			-- Items ohne Haendlerpreis einmal pro Besuch melden, damit klar ist, warum sie liegen bleiben
			for id in pairs(noPrice) do
				if not sellSkip[id] then
					sellSkip[id] = true
					chat(L.LR_NOSELL:format(itemName(id)))
				end
			end
			-- Items, die das Spiel noch nicht kannte (oder noch gesperrt waren): kurz warten, nochmals
			if (later or n > 0) and merchantOpen and sellRound < 3 then C_Timer.After(1, sellAll) end
			return
		end
		local id, locked = slotItem(p[1], p[2])
		local price = sellPrice(p[3])
		if id == p[3] and not locked and price and price > 0 then
			pcall(useItem, p[1], p[2])
			n = n + 1
			sum = sum + price * p[4]
		elseif id == p[3] and price == 0 then
			noPrice[p[3]] = true
		elseif id == p[3] then
			later = true
		end
		C_Timer.After(0.2, step)
	end
	step()
end

------------------------------------------------------------
-- Loeschen
------------------------------------------------------------
local function pickup(bag, slot)
	if C_Container and C_Container.PickupContainerItem then return C_Container.PickupContainerItem(bag, slot) end
	return PickupContainerItem(bag, slot)
end
-- loescht alles; gibt false zurueck, wenn das Spiel es blockiert hat
local function deleteAll(list)
	if InCombatLockdown() then return true end
	for _, p in ipairs(list) do
		ClearCursor()
		pickup(p[1], p[2])
		local kind, cid = GetCursorInfo()
		if kind == "item" and cid == p[3] then
			pcall(DeleteCursorItem)
			-- liegt es noch am Mauszeiger, hat das Spiel das Loeschen nicht zugelassen
			if GetCursorInfo() then
				ClearCursor()
				return false
			end
			chat(L.LR_DELETED:format(itemName(p[3])))
		else
			ClearCursor()
		end
	end
	return true
end

-- shown: was in der Frage stand. Was waehrend der Frage dazukam, bleibt liegen und kommt mit der naechsten
local function delYes(shown)
	local left, list = {}, {}
	for _, p in ipairs(shown) do left[p[3]] = (left[p[3]] or 0) + 1 end
	for _, p in ipairs(LR.Pending()) do
		if (left[p[3]] or 0) > 0 then
			left[p[3]] = left[p[3]] - 1
			list[#list + 1] = p
		end
	end
	LR.Opt().confirmed = true
	deleteAll(list)
	G.Changed()
end
function LR.DeleteNow()
	local list = LR.Pending()
	if #list == 0 then return end
	-- wertvolle Items: jedes Mal nachfragen, mit Namen und Wert
	local lines, seen = {}, {}
	for _, p in ipairs(list) do
		if not seen[p[3]] and expensive(p[3]) then
			seen[p[3]] = true
			lines[#lines + 1] = itemName(p[3]) .. "  " .. money(worth(p[3]))
		end
	end
	if #lines > 0 then
		G.Ask(L.LR_CONFIRM_EXP:format(table.concat(lines, "\n"), #list), function() delYes(list) end)
		return
	end
	if not LR.Opt().confirmed then
		G.Ask(L.LR_CONFIRM_DEL:format(#list), function() delYes(list) end)
		return
	end
	deleteAll(list)
	G.Changed()
end

-- kleiner Knopf auf dem Bildschirm, wenn etwas zum Loeschen in den Taschen liegt (verschiebbar)
local float = G.MakeButton(UIParent, 200, 26)
float:SetPoint("TOP", UIParent, "TOP", 0, -140)
float:SetFrameStrata("HIGH")
float:SetMovable(true)
float:RegisterForDrag("LeftButton")
float:SetScript("OnDragStart", function(self) if IsShiftKeyDown() then self:StartMoving() end end)
float:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	local o = LR.Opt()
	local p, _, rp, x, y = self:GetPoint()
	o.pos = { p, rp, x, y }
end)
float:SetScript("OnClick", function() LR.DeleteNow() end)
G.Tip(float, function() return L.LR_DEL_TIP end)
float:Hide()
local function placeFloat()
	local p = LR.Opt().pos
	if p then
		float:ClearAllPoints()
		float:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	end
end

local running = false
function LR.Check()
	if not running then
		float:Hide()
		return
	end
	-- gemerkte Beute, die nicht mehr da ist (verkauft, geloescht, weg), vergessen
	local a = adb()
	if a and a.looted then
		local fn = _G.GetItemCount and "GetItemCount" or "C_Item.GetItemCount"
		local old = time() - 60
		for id, t in pairs(a.looted) do
			if t < old and (tonumber(G.Call(fn, id)) or 0) == 0 then a.looted[id] = nil end
		end
	end
	local list = LR.Pending()
	if #list > 0 and not InCombatLockdown() then
		float:SetText(L.LR_DEL_BTN:format(#list))
		float:Show()
	else
		float:Hide()
	end
	if LR.drawCount then LR.drawCount(#list) end
end

------------------------------------------------------------
-- Ereignisse
------------------------------------------------------------
-- eigene Beute merken (fuer "nur neu gepluendert"): Item -> Zeit
function CD.pat(fmt)
	if type(fmt) ~= "string" then return nil end
	local p = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
	p = p:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
	return "^" .. p
end
function CD.onLoot(msg)
	if type(msg) ~= "string" or (G.Secret and G.Secret(msg)) then return end
	CD.pats = CD.pats or { CD.pat(LOOT_ITEM_SELF_MULTIPLE), CD.pat(LOOT_ITEM_SELF) }
	for _, p in ipairs(CD.pats) do
		local link = p and msg:match(p)
		if link then
			local id = linkId(link)
			local a = adb()
			if id and a then
				a.looted = a.looted or {}
				a.looted[id] = time()
			end
			return
		end
	end
end
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event, a1, a2)
	if event == "CHAT_MSG_LOOT" then
		CD.onLoot(a1)
	elseif event == "START_LOOT_ROLL" then
		onRoll(a1)
	elseif event == "CONFIRM_LOOT_ROLL" then
		onConfirm(a1, a2)
	elseif event == "MERCHANT_SHOW" then
		merchantOpen = true
		sellRound, sellSkip = 0, {}
		CD.no, CD.asking = {}, false
		C_Timer.After(0.3, sellAll)
	elseif event == "MERCHANT_CLOSED" then
		merchantOpen = false
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		if LR.page and LR.page:IsVisible() and not LR.infoLater then
			LR.infoLater = true
			C_Timer.After(0.5, function()
				LR.infoLater = nil
				if LR.draw then LR.draw() end
			end)
		end
		-- Bedingungen: Item war noch nicht geladen, jetzt nochmal pruefen
		if CD.missing and not LR.bagLater then
			CD.missing = false
			LR.bagLater = true
			C_Timer.After(0.5, function()
				LR.bagLater = nil
				LR.Check()
				if merchantOpen then sellAll() end
			end)
		end
	else
		if not LR.bagLater then
			LR.bagLater = true
			C_Timer.After(0.5, function()
				LR.bagLater = nil
				LR.Check()
			end)
		end
	end
end)
function LR.Enable(on)
	if on and not running then
		running = true
		for _, e in ipairs({ "START_LOOT_ROLL", "CONFIRM_LOOT_ROLL", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED",
			"PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED", "MERCHANT_SHOW", "MERCHANT_CLOSED", "CHAT_MSG_LOOT" }) do
			pcall(ev.RegisterEvent, ev, e)
		end
		placeFloat()
		C_Timer.After(2, LR.Check)
	elseif not on and running then
		running = false
		ev:UnregisterAllEvents()
		float:Hide()
	end
end

------------------------------------------------------------
-- kleines Menue (Rechtsklick, Filter): Eintraege { text, fn, active, head }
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
				b = G.MakeButton(menu, 180, 20)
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
	menu:SetSize(196, -y + 4)
	menu:ClearAllPoints()
	if anchor then
		menu:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2)
	else
		local x, cy = GetCursorPosition()
		local s = UIParent:GetEffectiveScale()
		menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s, cy / s)
	end
	menu:Show()
	if anchor then G.Pin(menu, "TOPRIGHT") end
end

-- Name und Zahl abfragen: eigenes Fenster (kein StaticPopup, siehe G.Ask)
local function askNumber(question, old, fn)
	G.Ask(question, fn, { edit = true, numeric = true, max = 4, default = (old and old > 0) and old or nil, yes = OKAY, no = CANCEL })
end
local function askName(question, old, fn)
	G.Ask(question, fn, { edit = true, max = 30, default = old, yes = OKAY, no = CANCEL })
end
LR.AskFrame = function() return _G.KeineZeitGuildAsk end
local function sortedGroups()
	local a = adb() or { groups = {} }
	local out = {}
	for gid, g in pairs(a.groups) do out[#out + 1] = { gid = gid, g = g } end
	table.sort(out, function(x, y) return x.gid < y.gid end)
	return out
end

------------------------------------------------------------
-- Seite im Tools Fenster
------------------------------------------------------------
local page = CreateFrame("Frame")
LR.page = page
local main = G.Panel(page)
main:SetAllPoints()
-- Ablagefeld: reinziehen oder Shift Klick
local drop = CreateFrame("Button", nil, main, "BackdropTemplate")
drop:SetPoint("TOPLEFT", 10, -10)
drop:SetPoint("RIGHT", -240, 0)
drop:SetHeight(44)
G.Skin(drop, "menu")
drop.t = drop:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
drop.t:SetPoint("CENTER")
drop.t:SetTextColor(0.75, 0.75, 0.75)
local hl = drop:CreateTexture(nil, "HIGHLIGHT")
hl:SetAllPoints()
hl:SetColorTexture(1, 1, 1, 0.08)
local function addCursor()
	local kind, id = GetCursorInfo()
	if kind == "item" and id then
		ClearCursor()
		if not LR.List()[id] then LR.Set(id, "greed") end
	end
end
drop:SetScript("OnReceiveDrag", addCursor)
drop:SetScript("OnClick", addCursor)
-- Suche: das Feld wird beim Neuzeichnen nie versteckt oder neu gezeigt, damit es den Cursor behaelt
local searchBg, search = G.EditBox(main, 220, true)
searchBg:SetPoint("TOPRIGHT", -10, -10)
local countText = main:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
countText:SetPoint("TOPLEFT", searchBg, "BOTTOMLEFT", 2, -6)
-- Sortierung: Knopf in der Zeile mit "Wenn es droppt", oeffnet ein kleines Menue mit Unterpunkten
local SORTS = {
	{ head = "LR_SORT_H_ADD", { "new", "LR_SORT_NEW" }, { "old", "LR_SORT_OLD" } },
	{ head = "LR_SORT_H_NAME", { "az", "LR_SORT_AZ" }, { "za", "LR_SORT_ZA" } },
	{ head = "LR_SORT_H_RULE", { "need", "LR_NEED" }, { "greed", "LR_GREED" }, { "pass", "LR_PASS" }, { "sell", "LR_SELL" }, { "del", "LR_DEL" }, { "keep", "LR_KEEPR" } },
	{ head = "LR_SORT_H_Q", { "qhi", "LR_SORT_QHI" }, { "qlo", "LR_SORT_QLO" } },
}
local function sortKey() return LR.Opt().sort or "new" end
local function sortLabel(k)
	for _, grp in ipairs(SORTS) do
		for _, e in ipairs(grp) do
			if e[1] == k then
				return grp.head == "LR_SORT_H_RULE" and (L[e[2]] .. " " .. L.LR_SORT_H_RULE:match("%S+$")) or L[e[2]]
			end
		end
	end
	return k
end
local sortBtn = G.MakeButton(main, 150, 20)
sortBtn:SetPoint("TOPRIGHT", main, "TOPRIGHT", -10, -57)
G.Tip(sortBtn, function() return L.LR_SORT_TIP end)
sortBtn:SetScript("OnClick", function(self)
	if menu:IsShown() then menu:Hide() return end
	local cur, entries = sortKey(), {}
	for _, grp in ipairs(SORTS) do
		entries[#entries + 1] = { head = true, text = L[grp.head] }
		for _, e in ipairs(grp) do
			local key = e[1]
			entries[#entries + 1] = { text = L[e[2]], active = key == cur, fn = function()
				LR.Opt().sort = key
				if LR.draw then LR.draw() end
			end }
		end
	end
	openMenu(entries, self)
end)
local filter
search:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	filter = t ~= "" and t:lower() or nil
	if LR.draw then LR.draw() end
end)
-- Kopfzeile
local hItem = main:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hItem:SetPoint("TOPLEFT", drop, "BOTTOMLEFT", 40, -10)
local hRule = main:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hRule:SetPoint("TOPLEFT", main, "TOPRIGHT", -380, -64)
hRule:SetJustifyH("LEFT")
local listArea = CreateFrame("Frame", nil, main)
listArea:SetPoint("TOPLEFT", 6, -80)
listArea:SetPoint("BOTTOMRIGHT", -6, 140)
local list = G.MakeList(listArea, 28)
-- unten: Einstellungen, Knoepfe, Hinweis
local cChat = T.UI.check(main, function(on) LR.Opt().chat = on G.Changed() end)
cChat:SetPoint("BOTTOMLEFT", 10, 110)
local cInst = T.UI.check(main, function(on) LR.Opt().inst = on G.Changed() end)
cInst:SetPoint("TOPLEFT", cChat, "BOTTOMLEFT", 0, -2)
-- Warnung ab x Gold
local warnText = main:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
warnText:SetPoint("TOPLEFT", cInst, "BOTTOMLEFT", 6, -8)
local warnBg, warnBox = G.EditBox(main, 50)
warnBg:SetPoint("LEFT", warnText, "RIGHT", 6, 0)
warnBox:SetNumeric(true)
warnBox:SetMaxLetters(5)
local warnUnit = main:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
warnUnit:SetPoint("LEFT", warnBg, "RIGHT", 6, 0)
G.Tip(warnBg, function() return L.LR_WARN_TIP end)
warnBox:HookScript("OnEnter", function() local f = warnBg:GetScript("OnEnter") if f then f(warnBg) end end)
warnBox:HookScript("OnLeave", function() GameTooltip:Hide() end)
warnBox:HookScript("OnTextChanged", function(self, user)
	if not user then return end
	local a = adb()
	if a then a.warn = tonumber(self:GetText()) or 0 end
	if LR.draw then LR.draw() end
end)
local delBtn = G.MakeButton(main, 200, 24)
delBtn:SetPoint("BOTTOMRIGHT", -10, 40)
delBtn:SetScript("OnClick", function() LR.DeleteNow() end)
G.Tip(delBtn, function() return L.LR_DEL_TIP end)
-- vier Knoepfe als Block: oben Neue Bedingung, Neue Gruppe, unten Teilen, Import
local importBtn = G.MakeButton(main, 130, 22)
importBtn:SetPoint("BOTTOMRIGHT", -10, 72)

local shareBtn = G.MakeButton(main, 130, 22)
shareBtn:SetPoint("RIGHT", importBtn, "LEFT", -6, 0)
local groupBtn = G.MakeButton(main, 130, 22)
groupBtn:SetPoint("BOTTOMRIGHT", importBtn, "TOPRIGHT", 0, 4)
groupBtn:SetScript("OnClick", function()
	askName(L.LR_NEWGROUP_ASK, "", function(text) LR.NewGroup(text) end)
end)
local condBtn = G.MakeButton(main, 130, 22)
condBtn:SetPoint("RIGHT", groupBtn, "LEFT", -6, 0)
condBtn:SetScript("OnClick", function() if CD.edit then CD.edit(nil) end end)
local foot = main:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot:SetPoint("BOTTOMLEFT", 10, 10)
foot:SetPoint("RIGHT", -10, 0)
foot:SetJustifyH("LEFT")

LR.drawCount = function(n)
	if not page:IsVisible() then return end
	if n > 0 then
		delBtn:SetText(L.LR_DEL_BTN:format(n))
		delBtn:Show()
	else
		delBtn:Hide()
	end
end

------------------------------------------------------------
-- Ziehen mit der Maus: Item auf eine Gruppe (Ueberschrift oder Zeile darin)
------------------------------------------------------------
local dropTargets = {}   -- Zeile -> Gruppe (0 = ohne)
local ghost = CreateFrame("Frame", nil, UIParent)
ghost:SetFrameStrata("TOOLTIP")
ghost:SetSize(220, 20)
ghost.icon = ghost:CreateTexture(nil, "ARTWORK")
ghost.icon:SetSize(18, 18)
ghost.icon:SetPoint("LEFT")
ghost.t = ghost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
ghost.t:SetPoint("LEFT", ghost.icon, "RIGHT", 4, 0)
ghost:Hide()
ghost:SetScript("OnUpdate", function(self)
	local x, y = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	self:ClearAllPoints()
	self:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / s + 14, y / s)
end)
local dragId
local function startDrag(id)
	dragId = id
	ghost.icon:SetTexture(itemIcon(id))
	ghost.t:SetText(itemName(id))
	ghost:Show()
	GameTooltip:Hide()
end
local function stopDrag()
	-- Bedingung verschieben: auf eine andere Bedingung ziehen
	if CD.drag then
		local from = CD.drag
		CD.drag = nil
		ghost:Hide()
		for r, to in pairs(CD.targets) do
			if r:IsVisible() and r:IsMouseOver() and to ~= from then
				local cs = LR.Conds()
				local c = table.remove(cs, from)
				if c then table.insert(cs, math.min(to, #cs + 1), c) end
				G.Changed()
				return
			end
		end
		return
	end
	local id = dragId
	dragId = nil
	ghost:Hide()
	if not id then return end
	for r, gid in pairs(dropTargets) do
		if r:IsVisible() and r:IsMouseOver() then
			LR.SetGroup(id, gid ~= 0 and gid or nil)
			return
		end
	end
end

-- Rechtsklick auf ein Item: Ausnahme fuer diesen Char, Gruppe
local function itemMenu(id)
	local a = adb()
	local entries = {}
	if false then
		local cur = LR.Exception(id)
		entries[#entries + 1] = { head = true, text = L.LR_FOR_CHAR:format(me()) }
		for _, k in ipairs(RULES) do
			entries[#entries + 1] = { text = L[RULE_TEXT[k]], active = cur == k, fn = function() LR.SetException(id, k) end }
		end
		entries[#entries + 1] = { text = L.LR_LIKE_ALL, active = cur == nil, fn = function() LR.SetException(id, nil) end }
	end
	local curK = LR.Keep(id)
	entries[#entries + 1] = { head = true, text = L.LR_KEEP_HEAD }
	entries[#entries + 1] = { text = curK > 0 and L.LR_KEEP_SET:format(curK) or L.LR_KEEP_ASK, active = curK > 0, fn = function()
		askNumber(L.LR_KEEP_Q, curK, function(n) LR.SetKeep(id, n) end)
	end }
	if curK > 0 then entries[#entries + 1] = { text = L.LR_KEEP_NONE, fn = function() LR.SetKeep(id, 0) end } end
	local curG = LR.GroupOf(id)
	entries[#entries + 1] = { head = true, text = L.LR_GROUP }
	for _, e in ipairs(sortedGroups()) do
		local gid = e.gid
		entries[#entries + 1] = { text = e.g.name, active = curG == gid, fn = function() LR.SetGroup(id, gid) end }
	end
	entries[#entries + 1] = { text = L.LR_NOGROUP, active = curG == nil, fn = function() LR.SetGroup(id, nil) end }
	entries[#entries + 1] = { text = L.LR_NEWGROUP .. " ...", fn = function()
		askName(L.LR_NEWGROUP_ASK, "", function(text)
			local gid = LR.NewGroup(text)
			if gid then LR.SetGroup(id, gid) end
		end)
	end }
	openMenu(entries)
end
local function groupMenu(gid)
	local a = adb()
	local g = a and a.groups[gid]
	if not g then return end
	openMenu({
		{ head = true, text = g.name },
		{ text = L.LR_RENAME, fn = function()
			askName(L.LR_RENAME_ASK, g.name, function(text)
				text = cleanName(text)
				if text ~= "" then g.name = text G.Changed() end
			end)
		end },
		{ text = L.LR_GDEL, fn = function() LR.DeleteGroup(gid) end },
	})
end

-- Knoepfe einer Zeile: fuenf Wahlen und x (in r.xb, damit sie bei anderen Zeilen von selbst weg sind)
local BW = 62
local function rowButtons(r)
	if r.tl then return r.tl end
	local b = {}
	r.xb = r.xb or {}
	b.x = G.MakeButton(r, 22, 20)
	b.x:SetPoint("RIGHT", -4, 0)
	b.x:SetText("x")
	r.xb.tlx = b.x
	local prev = b.x
	for i = #RULES, 1, -1 do
		local k = RULES[i]
		local t = G.MakeToggle(r, BW, 20)
		t:SetPoint("RIGHT", prev, "LEFT", i == #RULES and -8 or -2, 0)
		b[k] = t
		r.xb["tl" .. k] = t
		prev = t
	end
	b.gOn = G.MakeToggle(r, 60, 18)
	b.gOn:SetPoint("RIGHT", -4, 0)
	r.xb.tlg = b.gOn
	b.cOn = G.MakeToggle(r, 50, 20)
	b.cOn:SetPoint("RIGHT", b.need, "LEFT", -6, 0)
	r.xb.tlc = b.cOn
	r:RegisterForDrag("LeftButton")
	r.tl = b
	return b
end

-- Bedingungen: Zeile in der Liste, Rechtsklick Menue, Ziehen
function CD.startDrag(i)
	local c = LR.Conds()[i]
	if not c then return end
	CD.drag = i
	ghost.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
	ghost.t:SetText(CD.title(c, true))
	ghost:Show()
	GameTooltip:Hide()
end
function CD.hits(c)
	local n = 0
	for _, bag in ipairs(G.BagIds()) do
		for slot = 1, numSlots(bag) do
			local id = slotItem(bag, slot)
			if id and not LR.List()[id] then
				local inf = CD.info(id)
				if inf and CD.match(c, inf, nil, bag, slot, id) then n = n + 1 end
			end
		end
	end
	return n
end
function CD.menu(c)
	openMenu({
		{ head = true, text = CD.title(c, true) },
		{ text = L.LR_C_EDIT, fn = function()
			for j, x in ipairs(LR.Conds()) do if x == c then CD.edit(j) end end
		end },
		{ text = L.LR_C_DEL, fn = function()
			G.Ask(L.LR_C_DEL_ASK:format(CD.title(c, true)), function()
				local cs = LR.Conds()
				for j = #cs, 1, -1 do if cs[j] == c then table.remove(cs, j) end end
				G.Changed()
			end)
		end },
	})
end
function CD.row(r, d, b, indent)
	local c = d.cond
	r.indent = indent
	r.hasIcon = true
	r.two = false
	r.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
	r.icon:SetDesaturated(c.off and true or false)
	if c.off then
		r.text:SetText(CD.title(c, true))
		r.text:SetTextColor(0.5, 0.5, 0.5)
	else
		r.text:SetText(CD.title(c))
		r.text:SetTextColor(1, 1, 1)
	end
	r.rightPad = #RULES * (BW + 2) + 96
	for _, k in ipairs(RULES) do
		local t = b[k]
		t:SetText(L[RULE_TEXT[k]])
		t:SetActive(c.act == k)
		t:SetScript("OnClick", function()
			if c.act ~= k then
				c.act = k
				-- auf Verkaufen: beim ersten Verkauf wieder einmal fragen
				if k == "sell" then c.ok = nil end
				G.Changed()
			end
		end)
		t:Show()
	end
	b.cOn:SetText(c.off and L.LR_OFF or L.LR_ON)
	b.cOn:SetActive(not c.off)
	b.cOn:SetScript("OnClick", function()
		c.off = not c.off or nil
		G.Changed()
	end)
	G.Tip(b.cOn, function() return c.off and L.LR_C_OFF or L.LR_ON end)
	b.cOn:Show()
	r:SetScript("OnClick", function(_, btn) if btn == "RightButton" then CD.menu(c) end end)
	r:SetScript("OnDragStart", function() CD.startDrag(d.ci) end)
	r:SetScript("OnDragStop", stopDrag)
	r:SetScript("OnEnter", function(self)
		if CD.drag or dragId then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(CD.title(c, true), 1, 0.82, 0)
		if c.name and c.name ~= "" then GameTooltip:AddLine(CD.label(c), 1, 1, 1, true) end
		GameTooltip:AddLine(L.LR_C_HITS:format(CD.hits(c)), 0.6, 1, 0.6)
		if c.off then GameTooltip:AddLine(L.LR_C_OFF, 1, 0.5, 0.5) end
		GameTooltip:AddLine(L.LR_C_ROW_TIP, 0.5, 0.8, 1, true)
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Fenster zum Einstellen einer Bedingung (neu oder bearbeiten). Gearbeitet wird auf einer Kopie (CD.w)
function CD.build()
	local f = CreateFrame("Frame", "KeineZeitLootCond", UIParent, "BackdropTemplate")
	f:SetSize(530, 360)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:Hide()
	G.Skin(f, "menu")
	G.Popup(f)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.title:SetPoint("TOPLEFT", 12, -10)
	local close = G.MakeClose(f)
	close:SetPoint("TOPRIGHT", -4, -4)
	close:SetScript("OnClick", function() f:Hide() end)
	f.labels = {}
	local y = -40
	local function label(key)
		local t = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		t:SetPoint("TOPLEFT", 14, y - 4)
		t:SetWidth(100)
		t:SetJustifyH("LEFT")
		f.labels[#f.labels + 1] = { t, key }
	end
	local function toggles(n, w)
		local out = {}
		for i = 1, n do
			local b = G.MakeToggle(f, w, 20)
			if i == 1 then b:SetPoint("TOPLEFT", 118, y) else b:SetPoint("LEFT", out[i - 1], "RIGHT", 4, 0) end
			out[i] = b
		end
		return out
	end
	label("LR_C_NAME")
	f.nameBg, f.name = G.EditBox(f, 300)
	f.nameBg:SetPoint("TOPLEFT", 118, y)
	f.name:SetMaxLetters(30)
	y = y - 28
	label("LR_C_Q")
	f.q = toggles(4, 64)
	y = y - 28
	label("LR_C_PRICE")
	f.pm = toggles(3, 50)
	f.money = {}
	for i, u in ipairs({ "g", "s", "c" }) do
		local bg, e = G.EditBox(f, 40)
		bg:SetPoint("LEFT", i == 1 and f.pm[3] or f.money[i - 1].unit, "RIGHT", 8, 0)
		e:SetNumeric(true)
		e:SetMaxLetters(i == 1 and 4 or 2)
		local ut = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		ut:SetPoint("LEFT", bg, "RIGHT", 2, 0)
		ut:SetText(u)
		f.money[i] = { bg = bg, e = e, unit = ut }
	end
	y = y - 28
	label("LR_C_CLS")
	f.cls = G.MakeButton(f, 200, 20)
	f.cls:SetPoint("TOPLEFT", 118, y)
	y = y - 28
	label("LR_C_LVL")
	f.l1bg, f.l1 = G.EditBox(f, 44)
	f.l1bg:SetPoint("TOPLEFT", 118, y)
	f.to = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.to:SetPoint("LEFT", f.l1bg, "RIGHT", 6, 0)
	f.l2bg, f.l2 = G.EditBox(f, 44)
	f.l2bg:SetPoint("LEFT", f.to, "RIGHT", 6, 0)
	for _, e in ipairs({ f.l1, f.l2 }) do
		e:SetNumeric(true)
		e:SetMaxLetters(3)
	end
	y = y - 28
	label("LR_C_BOUND")
	f.bd = toggles(3, 60)
	y = y - 28
	label("LR_C_NEWH")
	f.nw = toggles(2, 60)
	f.nw[2]:SetWidth(170)
	y = y - 28
	label("LR_C_ACT")
	f.act = toggles(#RULES, 62)
	y = y - 32
	f.hits = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.hits:SetPoint("TOPLEFT", 14, y)
	f.hits:SetPoint("RIGHT", -14, 0)
	f.hits:SetJustifyH("LEFT")
	f.save = G.MakeButton(f, 110, 22)
	f.save:SetPoint("BOTTOMRIGHT", -12, 12)
	f.cancel = G.MakeButton(f, 110, 22)
	f.cancel:SetPoint("RIGHT", f.save, "LEFT", -6, 0)
	f.cancel:SetScript("OnClick", function() f:Hide() end)
	f:SetHeight(-y + 60)
	-- Eingaben
	for i, b in ipairs(f.q) do
		b:SetScript("OnClick", function()
			local q = i - 1
			CD.w.q[q] = not CD.w.q[q] or nil
			CD.fdraw()
		end)
	end
	local function readMoney()
		local v = 0
		for i, mul in ipairs({ 10000, 100, 1 }) do v = v + (tonumber(f.money[i].e:GetText()) or 0) * mul end
		CD.w.pr = v
	end
	for i, b in ipairs(f.pm) do
		b:SetScript("OnClick", function()
			if i == 2 then CD.w.pm = "lt" elseif i == 3 then CD.w.pm = "ge" else CD.w.pm = nil end
			readMoney()
			CD.fdraw()
		end)
	end
	for _, m in ipairs(f.money) do
		m.e:HookScript("OnTextChanged", function(_, user) if user then readMoney() CD.fdraw() end end)
	end
	f.l1:HookScript("OnTextChanged", function(self, user) if user then CD.w.l1 = tonumber(self:GetText()) CD.fdraw() end end)
	f.l2:HookScript("OnTextChanged", function(self, user) if user then CD.w.l2 = tonumber(self:GetText()) CD.fdraw() end end)
	f.name:HookScript("OnTextChanged", function(self, user) if user then CD.w.name = cleanName(self:GetText()) end end)
	f.cls:SetScript("OnClick", function(self)
		if menu:IsShown() then menu:Hide() return end
		local entries = { { text = L.LR_C_ALL, active = CD.w.cls == nil, fn = function() CD.w.cls = nil CD.fdraw() end } }
		for _, cls in ipairs(CD.CLASSES) do
			entries[#entries + 1] = { text = CD.className(cls), active = CD.w.cls == cls, fn = function() CD.w.cls = cls CD.fdraw() end }
		end
		openMenu(entries, self)
	end)
	for i, b in ipairs(f.bd) do
		b:SetScript("OnClick", function()
			if i == 2 then CD.w.bd = "y" elseif i == 3 then CD.w.bd = "n" else CD.w.bd = nil end
			CD.fdraw()
		end)
	end
	for i, b in ipairs(f.act) do
		b:SetScript("OnClick", function() CD.w.act = RULES[i] CD.fdraw() end)
	end
	f.nw[1]:SetScript("OnClick", function() CD.w.new = nil CD.fdraw() end)
	f.nw[2]:SetScript("OnClick", function() CD.w.new = true CD.fdraw() end)
	G.Tip(f.nw[2], function() return L.LR_C_NEW_TIP end)
	f.save:SetScript("OnClick", function()
		local w = CD.w
		if not next(w.q) then CD.fdraw() return end
		if not adb() then return end
		local c = { q = w.q, pm = w.pm, pr = w.pm and (w.pr or 0) or nil, cls = w.cls, l1 = w.l1, l2 = w.l2, bd = w.bd,
			act = w.act or "greed", name = (w.name and w.name ~= "") and w.name or nil, new = w.new or nil }
		local cs = LR.Conds()
		local old = CD.editI and cs[CD.editI]
		-- ab wann neue Beute zaehlt: beim ersten Setzen vom Haken
		if c.new then c.newSince = (old and old.new and old.newSince) or time() end
		if old then
			c.off = old.off
			-- schon einmal bestaetigt und nichts Wichtiges geaendert: bleibt bestaetigt
			if old.ok and CD.enc(old, true) == CD.enc(c, true) then c.ok = true end
			cs[CD.editI] = c
		else
			cs[#cs + 1] = c
		end
		f:Hide()
		G.Changed()
	end)
	CD.f = f
end
function CD.fdraw()
	local f, w = CD.f, CD.w
	if not (f and w) then return end
	f.title:SetText(CD.editI and L.LR_C_TITLE_EDIT or L.LR_NEWCOND)
	for _, e in ipairs(f.labels) do e[1]:SetText(L[e[2]]) end
	for i, b in ipairs(f.q) do
		local q = i - 1
		b:SetText("|cff" .. CD.QCOL[q] .. L["LR_Q" .. q] .. "|r")
		b:SetActive(w.q[q] and true or false)
	end
	f.pm[1]:SetText(L.LR_C_ANY) f.pm[1]:SetActive(w.pm == nil)
	f.pm[2]:SetText(L.LR_C_LT) f.pm[2]:SetActive(w.pm == "lt")
	f.pm[3]:SetText(L.LR_C_GE) f.pm[3]:SetActive(w.pm == "ge")
	for _, m in ipairs(f.money) do
		m.bg:SetShown(w.pm ~= nil)
		m.unit:SetShown(w.pm ~= nil)
	end
	local clsText = L.LR_C_ALL
	if w.cls then clsText = CD.className(w.cls) end
	f.cls:SetText(clsText)
	f.to:SetText(L.LR_C_TO)
	f.bd[1]:SetText(L.LR_C_ANY) f.bd[1]:SetActive(w.bd == nil)
	f.bd[2]:SetText(L.LR_C_YES) f.bd[2]:SetActive(w.bd == "y")
	f.bd[3]:SetText(L.LR_C_NO) f.bd[3]:SetActive(w.bd == "n")
	f.nw[1]:SetText(L.LR_C_ANY) f.nw[1]:SetActive(not w.new)
	f.nw[2]:SetText(L.LR_C_NEW) f.nw[2]:SetActive(w.new and true or false)
	for i, b in ipairs(f.act) do
		b:SetText(L[RULE_TEXT[RULES[i]]])
		b:SetActive(w.act == RULES[i])
	end
	f.save:SetText(L.LR_SAVE)
	f.cancel:SetText(CANCEL or "Abbrechen")
	if not next(w.q) then
		f.hits:SetText("|cffff6060" .. L.LR_C_NOQ .. "|r")
	else
		f.hits:SetText("|cff8fd18f" .. L.LR_C_HITS:format(CD.hits(w)) .. "|r")
	end
end
function CD.edit(i)
	if not CD.f then CD.build() end
	local c = i and LR.Conds()[i]
	CD.editI = c and i or nil
	local w
	if c then
		w = CD.copy(c)
	else
		-- Vorgabe wie im Beispiel: grau, unter 30 Silber, Loeschen
		w = { q = { [0] = true }, pm = "lt", pr = 3000, act = "del" }
	end
	CD.w = w
	local f = CD.f
	f.name:SetText(w.name or "")
	local pr = w.pr or 0
	f.money[1].e:SetText(tostring(math.floor(pr / 10000)))
	f.money[2].e:SetText(tostring(math.floor(pr / 100) % 100))
	f.money[3].e:SetText(tostring(pr % 100))
	f.l1:SetText(w.l1 and tostring(w.l1) or "")
	f.l2:SetText(w.l2 and tostring(w.l2) or "")
	f:Show()
	f:Raise()
	CD.fdraw()
end

local function sortRows(rows)
	local sk = sortKey()
	local added = (adb() or {}).added or {}
	local function byName(a, b) return a.name:lower() < b.name:lower() end
	local cmp
	if sk == "az" then
		cmp = byName
	elseif sk == "za" then
		cmp = function(a, b) return a.name:lower() > b.name:lower() end
	elseif sk == "old" or sk == "new" then
		cmp = function(a, b)
			local x, y = added[a.id] or 0, added[b.id] or 0
			if x ~= y then
				if sk == "new" then return x > y end
				return x < y
			end
			return byName(a, b)
		end
	elseif sk == "qhi" or sk == "qlo" then
		cmp = function(a, b)
			local x, y = itemQuality(a.id) or 0, itemQuality(b.id) or 0
			if x ~= y then
				if sk == "qhi" then return x > y end
				return x < y
			end
			return byName(a, b)
		end
	else
		-- gewaehlte Regel zuerst, danach die anderen in der gewohnten Reihenfolge
		local rank = {}
		for i, k in ipairs(RULES) do rank[k] = i end
		rank[sk] = 0
		cmp = function(a, b)
			local x, y = rank[a.rule] or 9, rank[b.rule] or 9
			if x ~= y then return x < y end
			return byName(a, b)
		end
	end
	table.sort(rows, cmp)
end

local function draw()
	if not page:IsVisible() then return end
	drop.t:SetText(L.LR_DROP)
	hItem:SetText(L.LR_COL_ITEM)
	hRule:SetText(L.LR_COL_RULE)
	if search.SetPlaceholder then pcall(search.SetPlaceholder, search, L.LR_SEARCH) end
	local o = LR.Opt()
	cChat.text:SetText(L.LR_CHAT)
	cChat:SetChecked(o.chat and true or false)
	cInst.text:SetText(L.LR_INST)
	cInst:SetChecked(o.inst and true or false)
	warnText:SetText(L.LR_WARN)
	warnUnit:SetText(L.LR_GOLD)
	if not warnBox:HasFocus() then warnBox:SetText(tostring(tonumber(o.warn) or 0)) end
	groupBtn:SetText(L.LR_NEWGROUP)
	condBtn:SetText(L.LR_NEWCOND)
	shareBtn:SetText(L.LR_SHARE)
	importBtn:SetText(L.LR_IMPORT)
	foot:SetText(L.LR_FOOT)
	sortBtn:SetText(L.LR_SORT:format(sortLabel(sortKey())))
	-- Items nach Gruppe sammeln
	local a = adb() or { groups = {}, grp = {}, exc = {} }
	local byGroup, n = {}, 0
	for id, rule in pairs(LR.List()) do
		n = n + 1
		local name = itemName(id)
		if not filter or name:lower():find(filter, 1, true) then
			local gid = LR.GroupOf(id) or 0
			byGroup[gid] = byGroup[gid] or {}
			table.insert(byGroup[gid], { id = id, rule = rule, name = name, gid = gid })
		end
	end
	countText:SetText(L.LR_COUNT:format(n))
	local groups = sortedGroups()
	local rows = {}
	-- Bedingungen ganz oben, mit eigener Ueberschrift
	local conds = LR.Conds()
	local hasC = #conds > 0
	if hasC then
		rows[1] = { chead = true, count = #conds }
		if not a.condClosed or filter then
			for ci, c in ipairs(conds) do
				if not filter or CD.title(c, true):lower():find(filter, 1, true) then rows[#rows + 1] = { cond = c, ci = ci } end
			end
		end
	end
	if #groups == 0 and not hasC then
		rows = byGroup[0] or {}
		sortRows(rows)
	else
		local function section(gid, g, name)
			local items = byGroup[gid] or {}
			if filter and #items == 0 then return end
			rows[#rows + 1] = { head = true, gid = gid, g = g, name = name, count = #items }
			if not (g and g.closed) or filter then
				sortRows(items)
				for _, it in ipairs(items) do rows[#rows + 1] = it end
			end
		end
		for _, e in ipairs(groups) do section(e.gid, e.g, e.g.name) end
		section(0, nil, #groups > 0 and L.LR_NOGROUP or L.LR_ITEMS)
	end
	local indent = (#groups > 0 or hasC) and 14 or 0
	wipe(dropTargets)
	wipe(CD.targets)
	list:Set(#rows, function(r, i)
		local d = rows[i]
		local b = rowButtons(r)
		if d.cond or d.chead then dropTargets[r] = nil else dropTargets[r] = d.gid or 0 end
		CD.targets[r] = d.ci
		if d.chead then
			-- Ueberschrift der Bedingungen: auf und zu
			r.hasIcon = false
			r.h = 24
			r.text:SetText(((a.condClosed and not filter) and "+ " or "- ") .. L.LR_CONDS .. "  |cff808080(" .. d.count .. ")|r")
			r.text:SetTextColor(1, 0.82, 0)
			r.sel:SetColorTexture(1, 1, 1, 0.05)
			r.sel:Show()
			r:SetScript("OnClick", function(_, btn)
				if btn ~= "RightButton" then
					a.condClosed = not a.condClosed or nil
					draw()
				end
			end)
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(L.LR_CONDS, 1, 0.82, 0)
				GameTooltip:AddLine(L.LR_CONDS_TIP, 0.8, 0.8, 0.8, true)
				GameTooltip:Show()
			end)
			r:SetScript("OnDragStart", nil)
			r:SetScript("OnDragStop", nil)
			return
		end
		if d.cond then
			CD.row(r, d, b, indent)
			return
		end
		if d.head then
			-- Ueberschrift einer Gruppe: auf und zu, Aktiv oder Aus, Ziel zum Hineinziehen
			r.hasIcon = false
			r.h = 24
			local off = d.g and d.g.off
			local sign = (d.g and d.g.closed and not filter) and "+ " or "- "
			r.text:SetText(sign .. d.name .. "  |cff808080(" .. d.count .. ")|r")
			if off then r.text:SetTextColor(0.5, 0.5, 0.5) else r.text:SetTextColor(1, 0.82, 0) end
			r.sel:SetColorTexture(1, 1, 1, 0.05)
			r.sel:Show()
			if d.g then
				b.gOn:SetText(off and L.LR_OFF or L.LR_ON)
				b.gOn:SetActive(not off)
				b.gOn:SetScript("OnClick", function()
					d.g.off = not d.g.off or nil
					G.Changed()
				end)
				G.Tip(b.gOn, function() return off and L.LR_GROUP_OFF or L.LR_ON end)
				b.gOn:Show()
			end
			r:SetScript("OnClick", function(_, btn)
				if btn == "RightButton" then
					if d.g then groupMenu(d.gid) end
				elseif d.g then
					d.g.closed = not d.g.closed or nil
					draw()
				end
			end)
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(d.name, 1, 0.82, 0)
				if off then GameTooltip:AddLine(L.LR_GROUP_OFF, 1, 0.5, 0.5, true) end
				if d.g then GameTooltip:AddLine(L.LR_GROUP_TIP, 0.7, 0.7, 0.7, true) end
				GameTooltip:Show()
			end)
			r:SetScript("OnDragStart", nil)
			r:SetScript("OnDragStop", nil)
			return
		end
		r.indent = indent
		r.hasIcon = true
		r.two = false
		r.icon:SetTexture(itemIcon(d.id))
		local _, g = LR.GroupOf(d.id)
		local off = g and g.off
		local exc = a.all and a.exc[d.id]
		local mark = ""
		if exc and next(exc) then mark = mark .. " |cff59a6ff*|r" end
		local eff = LR.Exception(d.id) or d.rule
		if eff == "del" and expensive(d.id) then mark = mark .. " |cffff4040!|r" end
		local keep = LR.Keep(d.id)
		if keep > 0 then mark = mark .. " |cff808080(" .. L.LR_KEEP_MARK:format(keep) .. ")|r" end
		r.text:SetText(d.name .. mark)
		if off then
			r.text:SetTextColor(0.5, 0.5, 0.5)
			r.icon:SetDesaturated(true)
		else
			r.text:SetTextColor(qColor(itemQuality(d.id)))
		end
		r.rightPad = #RULES * (BW + 2) + 40
		for _, k in ipairs(RULES) do
			local t = b[k]
			t:SetText(L[RULE_TEXT[k]])
			t:SetActive(d.rule == k)
			t:SetScript("OnClick", function() LR.Set(d.id, k) end)
			t:Show()
		end
		b.x:SetScript("OnClick", function() LR.Set(d.id, nil) end)
		G.Tip(b.x, function() return L.LR_REMOVE end)
		b.x:Show()
		r:SetScript("OnClick", function(_, btn)
			if btn == "RightButton" then itemMenu(d.id) end
		end)
		r:SetScript("OnDragStart", function() startDrag(d.id) end)
		r:SetScript("OnDragStop", stopDrag)
		r:SetScript("OnEnter", function(self)
			if dragId then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			pcall(GameTooltip.SetItemByID, GameTooltip, d.id)
			if exc and next(exc) then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L.LR_EXC, 0.35, 0.65, 1)
				for who, rule in pairs(exc) do GameTooltip:AddLine(who .. ": " .. L[RULE_TEXT[rule]], 1, 1, 1) end
			end
			if eff == "del" then
				if itemQuality(d.id) >= EPIC then GameTooltip:AddLine(L.LR_EPIC, 1, 0.4, 0.4) end
				if expensive(d.id) then GameTooltip:AddLine(L.LR_WORTH:format(money(worth(d.id))), 1, 0.4, 0.4) end
			end
			if off then GameTooltip:AddLine(L.LR_GROUP_OFF, 1, 0.5, 0.5, true) end
			if keep > 0 then GameTooltip:AddLine(L.LR_KEEP_TIP:format(keep), 0.7, 0.7, 0.7, true) end
			GameTooltip:AddLine(L.LR_ROW_TIP, 0.5, 0.8, 1, true)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end, L.LR_EMPTY)
	LR.drawCount(#LR.Pending())
end
LR.draw = draw
page:SetScript("OnShow", draw)
T.AddPage("lr", page, draw)

------------------------------------------------------------
-- Teilen und Import: eigenes Fenster mit Suche, Filter, Haken pro Item
-- Text: LootRegeln1:Item,Regel,Gruppe;Item,Regel,Gruppe
------------------------------------------------------------
local TAG = "LootRegeln1:"
local function exportText(rows, sel)
	local parts = {}
	for _, d in ipairs(rows) do
		if sel[d.id] and d.cond then
			parts[#parts + 1] = CD.enc(d.cond)
		elseif sel[d.id] then
			parts[#parts + 1] = d.id .. "," .. CODE[d.rule] .. "," .. cleanName(d.gname) .. ((d.keep or 0) > 0 and ("," .. d.keep) or "")
		end
	end
	return TAG .. table.concat(parts, ";")
end
local function parseText(text)
	text = tostring(text or ""):gsub("%s", " ")
	local body = text:match("LootRegeln1:(.*)$")
	if not body then return nil end
	local out = {}
	for entry in body:gmatch("[^;]+") do
		-- Bedingungen fangen mit C an (aeltere Versionen ueberspringen sie einfach)
		local c = entry:match("^%s*C") and CD.dec(entry)
		if c then out[#out + 1] = { id = "C" .. (#out + 1), cond = c, rule = c.act, name = CD.title(c, true), gname = "" } end
		local id, code, gname, keep = entry:match("^%s*(%d+),(%a),?([^,]*),?(%d*)%s*$")
		id = tonumber(id)
		if id and DECODE[code] then out[#out + 1] = { id = id, rule = DECODE[code], gname = cleanName(gname), keep = tonumber(keep) or 0 } end
	end
	return out
end

local share = CreateFrame("Frame", "KeineZeitLootShare", UIParent, "BackdropTemplate")
share:SetSize(560, 500)
share:SetPoint("CENTER")
share:Hide()
G.Skin(share, "menu")
G.Popup(share)
share:SetMovable(true)
share:RegisterForDrag("LeftButton")
share:SetScript("OnDragStart", share.StartMoving)
share:SetScript("OnDragStop", share.StopMovingOrSizing)
share.title = share:CreateFontString(nil, "OVERLAY", "GameFontNormal")
share.title:SetPoint("TOPLEFT", 12, -10)
local shareClose = G.MakeClose(share)
shareClose:SetPoint("TOPRIGHT", -4, -4)
shareClose:SetScript("OnClick", function() share:Hide() end)
-- Import: Feld zum Einfuegen ganz oben
local pasteBg, paste = G.EditBox(share, 426)
pasteBg:SetPoint("TOPLEFT", 12, -34)
-- Addons duerfen die Zwischenablage nicht lesen oder schreiben: der Knopf setzt den Cursor ins Feld
-- und sagt, welche Tasten jetzt zu druecken sind
local pasteBtn = G.MakeButton(share, 104, 20)
pasteBtn:SetPoint("LEFT", pasteBg, "RIGHT", 6, 0)
pasteBtn:SetScript("OnClick", function(self)
	paste:SetFocus()
	paste:HighlightText()
	self:SetText(L.LR_PRESS_V)
end)
paste:HookScript("OnEditFocusLost", function() pasteBtn:SetText(L.LR_PASTE) end)
paste:SetMaxLetters(0)
local pasteHint = share:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
pasteHint:SetPoint("LEFT", pasteBg, "LEFT", 8, 0)
-- Von anderem Char: Knopf zum Waehlen an der Stelle vom Feld zum Einfuegen
local charPick = G.MakeButton(share, 300, 20)
charPick:SetPoint("TOPLEFT", 12, -34)
charPick:Hide()
-- beim Import oben rechts: Text einfuegen oder von einem anderen eigenen Char holen
local tabText = G.MakeToggle(share, 90, 20)
local tabChar = G.MakeToggle(share, 130, 20)
tabChar:SetPoint("TOPRIGHT", -32, -8)
tabText:SetPoint("RIGHT", tabChar, "LEFT", -4, 0)
if G.FitText then G.FitText(tabChar) end
-- Suche, Filter, alle an und aus
local sSearchBg, sSearch = G.EditBox(share, 180, true)
sSearchBg:SetPoint("TOPLEFT", 12, -64)
local sFilter = G.MakeButton(share, 150, 20)
sFilter:SetPoint("LEFT", sSearchBg, "RIGHT", 8, 0)
local sAllOff = G.MakeButton(share, 80, 20)
sAllOff:SetPoint("TOPRIGHT", -12, -64)
local sAllOn = G.MakeButton(share, 80, 20)
sAllOn:SetPoint("RIGHT", sAllOff, "LEFT", -6, 0)
local sArea = CreateFrame("Frame", nil, share)
sArea:SetPoint("TOPLEFT", 6, -90)
sArea:SetPoint("BOTTOMRIGHT", -6, 96)
local sList = G.MakeList(sArea, 24)
local sCount = share:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
sCount:SetPoint("BOTTOMLEFT", 12, 76)
-- Teilen: Text zum Kopieren unten
local outBg, out = G.EditBox(share, 426)
outBg:SetPoint("BOTTOMLEFT", 12, 44)
local copyBtn = G.MakeButton(share, 104, 20)
copyBtn:SetPoint("LEFT", outBg, "RIGHT", 6, 0)
copyBtn:SetScript("OnClick", function(self)
	out:SetFocus()
	out:HighlightText()
	self:SetText(L.LR_PRESS_C)
end)
out:HookScript("OnEditFocusLost", function() copyBtn:SetText(L.LR_COPY) end)
out:SetMaxLetters(0)
out:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
out:SetScript("OnMouseUp", function(self) self:SetFocus() self:HighlightText() end)
local outHint = share:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
outHint:SetPoint("BOTTOMLEFT", 12, 20)
-- Import: ueberschreiben und uebernehmen
local takeBtn = G.MakeButton(share, 160, 24)
takeBtn:SetPoint("BOTTOMRIGHT", -12, 12)

local sState = { mode = "export", rows = {}, sel = {}, f = "all", search = nil }
local function filterLabel(f)
	if f == "all" then return L.LR_F_ALL end
	if RULE_TEXT[f] then return L[RULE_TEXT[f]] end
	local g = f:match("^g:(.*)$")
	if g then return g ~= "" and g or L.LR_NOGROUP end
	return f
end
local function shown()
	local out2 = {}
	for _, d in ipairs(sState.rows) do
		local ok = true
		if sState.search and not d.name:lower():find(sState.search, 1, true) then ok = false end
		local f = sState.f
		if ok and f ~= "all" then
			if RULE_TEXT[f] then
				ok = d.rule == f
			else
				ok = d.gname == (f:match("^g:(.*)$") or "")
			end
		end
		if ok then out2[#out2 + 1] = d end
	end
	return out2
end
-- Import: wie steht das Item schon bei dir? nil = neu, "same" = gleich, sonst Text mit deiner Regel und Gruppe
local function mineDiff(d)
	if d.cond then return CD.have(d.cond) and "same" or nil end
	local mine = LR.List()[d.id]
	if not mine then return nil end
	local _, g = LR.GroupOf(d.id)
	local mg = g and g.name or ""
	if mine == d.rule and (d.gname == "" or d.gname:lower() == mg:lower()) then return "same" end
	return L[RULE_TEXT[mine]] .. (mg ~= "" and (", " .. mg) or "")
end
local function sDraw()
	if not share:IsShown() then return end
	local fromChar = sState.mode == "char"
	local imp = sState.mode == "import" or fromChar
	share.title:SetText(imp and L.LR_IMPORT_TITLE or L.LR_SHARE_TITLE)
	charPick:SetShown(fromChar)
	tabText:SetShown(imp)
	tabChar:SetShown(imp)
	tabText:SetText(L.LR_IMPORT)
	tabChar:SetText(L.LR_FROMCHAR_TAB)
	tabText:SetActive(not fromChar)
	tabChar:SetActive(fromChar)
	charPick:SetText(sState.char and L.LR_PICKCHAR:format(sState.char) or L.LR_PICKCHAR_NONE)
	pasteBg:SetShown(imp and not fromChar)
	pasteBtn:SetShown(imp and not fromChar)
	copyBtn:SetShown(not imp)
	if not paste:HasFocus() then pasteBtn:SetText(L.LR_PASTE) end
	if not out:HasFocus() then copyBtn:SetText(L.LR_COPY) end
	pasteHint:SetShown(imp and not fromChar and (paste:GetText() or "") == "")
	pasteHint:SetText(L.LR_IMPORT_HINT)
	outBg:SetShown(not imp)
	outHint:SetShown(not imp)
	outHint:SetText(L.LR_SHARE_HINT)
	-- ohne Feld zum Einfuegen rueckt alles nach oben
	local top = imp and -64 or -34
	sSearchBg:SetPoint("TOPLEFT", 12, top)
	sAllOff:SetPoint("TOPRIGHT", -12, top)
	sArea:SetPoint("TOPLEFT", 6, top - 26)
	takeBtn:SetShown(imp)
	sAllOn:SetText(L.LR_ALL_ON)
	sAllOff:SetText(L.LR_ALL_OFF)
	sFilter:SetText(L.LR_FILTER:format(filterLabel(sState.f)))
	if sSearch.SetPlaceholder then pcall(sSearch.SetPlaceholder, sSearch, L.LR_SEARCH) end
	local rows = shown()
	local chosen = 0
	for _, d in ipairs(sState.rows) do if sState.sel[d.id] then chosen = chosen + 1 end end
	sCount:SetText(L.LR_CHOSEN:format(chosen, #sState.rows))
	takeBtn:SetText(L.LR_TAKE:format(chosen))
	if imp and sState.bad then sCount:SetText("|cffff6060" .. (fromChar and L.LR_NOCHARS or L.LR_BAD) .. "|r") end
	sList:Set(#rows, function(r, i)
		local d = rows[i]
		r.hasIcon = true
		local box = sState.sel[d.id] and "|TInterface\\Buttons\\UI-CheckBox-Check:16:16|t " or "|TInterface\\Buttons\\UI-CheckBox-Up:16:16|t "
		if d.cond then
			r.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
			r.text:SetText(box .. CD.title(d.cond))
			r.text:SetTextColor(1, 1, 1)
		else
			r.icon:SetTexture(itemIcon(d.id))
			r.text:SetText(box .. itemName(d.id))
			r.text:SetTextColor(qColor(itemQuality(d.id)))
		end
		local c = COLORS[d.rule] or { 1, 1, 1 }
		r.right:SetText(L[RULE_TEXT[d.rule]] .. (d.gname ~= "" and ("  |cff808080" .. d.gname .. "|r") or ""))
		r.right:SetTextColor(c[1], c[2], c[3])
		-- beim Import: zweite Zeile, wenn du das Item schon hast
		local diff = imp and mineDiff(d)
		if diff then
			r.two, r.h = true, 34
			r.price:SetText("")
			if diff == "same" then
				r.sub:SetText(L.LR_SAME)
			else
				r.sub:SetText("|cffff9933" .. L.LR_MINE:format(diff) .. "|r")
			end
		end
		r:SetScript("OnClick", function()
			sState.sel[d.id] = not sState.sel[d.id] or nil
			sDraw()
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if d.cond then
				GameTooltip:AddLine(L.LR_CONDS, 1, 0.82, 0)
				GameTooltip:AddLine(CD.label(d.cond), 1, 1, 1, true)
			else
				pcall(GameTooltip.SetItemByID, GameTooltip, d.id)
			end
			GameTooltip:Show()
		end)
	end)
	if not imp and not out:HasFocus() then out:SetText(exportText(sState.rows, sState.sel)) end
end
sSearch:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	sState.search = t ~= "" and t:lower() or nil
	sDraw()
end)
local function setAll(on)
	for _, d in ipairs(shown()) do sState.sel[d.id] = on or nil end
	sDraw()
end
sAllOn:SetScript("OnClick", function() setAll(true) end)
sAllOff:SetScript("OnClick", function() setAll(false) end)
sFilter:SetScript("OnClick", function(self)
	if menu:IsShown() then menu:Hide() return end
	local entries = { { text = L.LR_F_ALL, active = sState.f == "all", fn = function() sState.f = "all" sDraw() end } }
	entries[#entries + 1] = { head = true, text = L.LR_COL_RULE }
	for _, k in ipairs(RULES) do
		entries[#entries + 1] = { text = L[RULE_TEXT[k]], active = sState.f == k, fn = function() sState.f = k sDraw() end }
	end
	local names, seen = {}, {}
	for _, d in ipairs(sState.rows) do
		if not seen[d.gname] then
			seen[d.gname] = true
			names[#names + 1] = d.gname
		end
	end
	table.sort(names)
	if #names > 1 or (names[1] and names[1] ~= "") then
		entries[#entries + 1] = { head = true, text = L.LR_GROUP }
		for _, gname in ipairs(names) do
			local key = "g:" .. gname
			entries[#entries + 1] = { text = gname ~= "" and gname or L.LR_NOGROUP, active = sState.f == key, fn = function() sState.f = key sDraw() end }
		end
	end
	openMenu(entries, self)
end)
paste:HookScript("OnTextChanged", function(self, user)
	if sState.mode ~= "import" then return end
	local rows = parseText(self:GetText())
	sState.bad = (self:GetText() or "") ~= "" and (not rows or #rows == 0)
	sState.rows, sState.sel = {}, {}
	for _, d in ipairs(rows or {}) do
		d.name = d.name or itemName(d.id)
		sState.rows[#sState.rows + 1] = d
		sState.sel[d.id] = true
	end
	sDraw()
end)
local function takeOver(over)
	local n = 0
	for _, d in ipairs(sState.rows) do
		if sState.sel[d.id] and d.cond then
			-- Bedingung: nur wenn es die gleiche noch nicht gibt, hinten anhaengen
			if not CD.have(d.cond) and adb() then
				local cs = LR.Conds()
				local c = CD.copy(d.cond)
				if c.new then c.newSince = time() end
				cs[#cs + 1] = c
				n = n + 1
			end
		elseif sState.sel[d.id] and (over or not LR.List()[d.id]) then
			LR.Set(d.id, d.rule)
			if d.gname ~= "" then
				local gid = LR.NewGroup(d.gname)
				if gid then LR.SetGroup(d.id, gid) end
			end
			if (d.keep or 0) > 0 then LR.SetKeep(d.id, d.keep)
			end
			n = n + 1
		end
	end
	print("|cffffd100Keine Zeit:|r " .. L.LR_IMPORTED:format(n))
	share:Hide()
	G.Changed()
end
takeBtn:SetScript("OnClick", function()
	-- abweichende, die du schon hast: nachfragen
	local diff = 0
	for _, d in ipairs(sState.rows) do
		if sState.sel[d.id] then
			local m = mineDiff(d)
			if m and m ~= "same" then diff = diff + 1 end
		end
	end
	if diff == 0 then
		takeOver(false)
		return
	end
	G.Ask(L.LR_ASK_OVER:format(diff), function() takeOver(true) end,
		{ yes = L.LR_OVER_YES, alt = L.LR_OVER_NO, onAlt = function() takeOver(false) end, no = CANCEL })
end)
-- Bedingungen vorne in die Liste zum Teilen, in ihrer Reihenfolge
function CD.front(cs)
	for i = #cs, 1, -1 do
		local c = cs[i]
		local d = { id = "C" .. i, cond = c, rule = c.act, name = CD.title(c, true), gname = "" }
		table.insert(sState.rows, 1, d)
		sState.sel[d.id] = true
	end
end
-- text: beim Import gleich einfuegen (fuer die Bilder vom Test Addon)
local function openShare(mode, text)
	sState.mode, sState.f, sState.search, sState.bad = mode, "all", nil, nil
	sState.rows, sState.sel = {}, {}
	sSearch:SetText("")
	paste:SetText("")
	if mode == "export" then
		for id, rule in pairs(LR.List()) do
			local _, g = LR.GroupOf(id)
			local d = { id = id, rule = rule, name = itemName(id), gname = g and g.name or "", keep = LR.Keep(id) }
			sState.rows[#sState.rows + 1] = d
			sState.sel[id] = true
		end
		table.sort(sState.rows, function(x, y) return x.name:lower() < y.name:lower() end)
		CD.front(LR.Conds())
	end
	share:Show()
	sDraw()
	if mode == "import" then
		if text then paste:SetText(text) else paste:SetFocus() end
	end
end
shareBtn:SetScript("OnClick", function() openShare("export") end)
-- Von anderem Char: dessen Liste wie einen Import zeigen, dann wie beim Import auswaehlen und uebernehmen
local function loadChar(c)
	sState.char = c and G.Short(c.key) or nil
	sState.rows, sState.sel = {}, {}
	if c then
		local t = c.t
		for id, rule in pairs(t.list) do
			local g = t.grp and t.grp[id] and t.groups and t.groups[t.grp[id]]
			sState.rows[#sState.rows + 1] = { id = id, rule = rule, name = itemName(id), gname = g and g.name or "",
				keep = t.keep and t.keep[id] or 0 }
			sState.sel[id] = true
		end
		table.sort(sState.rows, function(x, y) return x.name:lower() < y.name:lower() end)
		CD.front(t.conds or {})
	end
	sDraw()
end
local function openFromChar()
	openShare("char")
	local chars = LR.OtherChars()
	sState.bad = #chars == 0
	sState.char = nil
	-- nur einer da: gleich den nehmen
	if #chars == 1 then loadChar(chars[1]) else sDraw() end
end
charPick:SetScript("OnClick", function(self)
	if menu:IsShown() then menu:Hide() return end
	local entries = {}
	for _, c in ipairs(LR.OtherChars()) do
		entries[#entries + 1] = { text = G.Short(c.key) .. "  |cff808080(" .. c.n .. ")|r", active = sState.char == G.Short(c.key),
			fn = function() loadChar(c) end }
	end
	if #entries > 0 then openMenu(entries, self) end
end)
tabChar:SetScript("OnClick", openFromChar)
tabText:SetScript("OnClick", function() openShare("import") end)
LR.OpenFromChar = openFromChar
LR.OpenShare = openShare
importBtn:SetScript("OnClick", function() openShare("import") end)
G.OnChange(function()
	if share:IsShown() then sDraw() end
end)

-- Shift Klick auf ein Item, waehrend die Seite offen ist: auf die Liste (nicht, wenn gerade ein Feld schreibt)
local lastId, lastT = nil, 0
local function linkInto(link)
	if share:IsShown() and sState.mode == "char" then return end
	if not page:IsVisible() or search:HasFocus() or warnBox:HasFocus() or sSearch:HasFocus() or paste:HasFocus() then return end
	local id = linkId(link)
	if not id then return end
	if id == lastId and GetTime() - lastT < 0.3 then return end
	lastId, lastT = id, GetTime()
	if not LR.List()[id] then LR.Set(id, "greed") end
end
if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", linkInto) end
if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", linkInto) end
if HandleModifiedItemClick then
	hooksecurefunc("HandleModifiedItemClick", function(link)
		if IsModifiedClick and IsModifiedClick("CHATLINK") then linkInto(link) end
	end)
end

-- Hilfe zum Tool
if type(L.KT_HELP) == "table" then
	local de = not G.Lang or G.Lang() == "de"
	L.KT_HELP.lr = de and {
		{ img = "lr", "Worum geht es", "Items kommen mit einer Regel auf diese Liste. Beim Würfelfenster vom Spiel (Gruppenloot) wählt Loot Regeln automatisch Bedarf, Gier oder Passen. Beim Plündermeister greift es nicht." },
		{ "Items dazu", "Ein Item ins Feld oben ziehen oder bei offener Seite mit Shift auf ein Item klicken (Taschen, Chat, Tooltip). Neue Items stehen zuerst auf Gier." },
		{ "Regeln", "Pro Zeile Bedarf, Gier, Passen, Verkaufen oder Löschen. Verkaufen würfelt Gier und verkauft beim nächsten Händler von selbst. Das x nimmt das Item von der Liste." },
		{ "Löschen", "Items auf Löschen werden beim Würfeln gepasst. Landen sie trotzdem in deinen Taschen, erscheint oben ein Knopf zum Löschen (mit Shift verschiebbar). Ohne Klick lässt das Spiel nicht löschen. Epics und angezogene Items werden nie gelöscht. Items, die mehr wert sind als die Grenze unten, bekommen ein rotes ! und vor dem Löschen eine Warnung." },
		{ "Gruppen", "Mit Neue Gruppe anlegen. Items per Rechtsklick oder mit der Maus auf die Gruppe ziehen. Aktiv oder Aus schaltet alle Regeln der Gruppe auf einmal. Klick auf die Gruppe klappt sie zu, Rechtsklick zum Umbenennen oder Löschen." },
		{ "Bedingungen", "Neue Bedingung legt eine Regel für ganze Arten von Items an: Qualität (grau bis blau), Händlerpreis unter oder ab einem Betrag, dazu wenn du willst Itemart, Itemstufe und gebunden. Die Bedingungen stehen oben in der Liste, die oberste passende gilt, ziehen ändert die Reihenfolge. Steht ein Item selbst auf der Liste, gilt immer dessen Regel. Epics, Questitems, Items ohne Händlerpreis und Berufswerkzeuge (Schmiedehammer, Spitzhacke, Angeln usw.) nie. Mit nur neu geplündert zählt nur, was nach dem Speichern aus dem Loot kommt. Verkauft eine Bedingung zum ersten Mal, fragt das Addon einmal nach. Ein Item auf Behalten wird nie verkauft oder gelöscht, auch nicht über eine Bedingung, und es wird nicht gewürfelt." },
		{ "Pro Char", "Jeder Char hat seine eigene Liste mit Gruppen, Behalten und Einstellungen. Unter Import, Von anderem Char wählst du einen Char und übernimmst, was du willst." },
		{ "Behalten", "Rechtsklick auf ein Item, Behalten: so viele behältst du immer, nur der Rest wird verkauft oder gelöscht. Angelegte und welche auf der Bank zählen mit (die Bank, sobald du sie einmal offen hattest). Kleine Stapel gehen zuerst, ganze Stapel werden nicht geteilt. In der Liste steht dann zb (behält 20)." },
		{ img = "lrimp", "Teilen", "Teilen öffnet ein Fenster mit Suche, Filter und Haken. Den Text unten kopieren und zb in Discord posten. Mit Import fügt ein anderer den Text ein und wählt aus, was er übernimmt." },
		{ "Einstellungen", "Hinweise im Chat, würfeln nur in Instanzen und die Warnung beim Löschen gelten für den Char, auf dem du gerade bist." },
	} or {
		{ img = "lr", "What is it", "Items go on this list with a rule. In the game's roll window (group loot) Loot Rules picks need, greed or pass automatically. It does not apply with master loot." },
		{ "Adding items", "Drag an item into the field at the top or shift click an item while the page is open (bags, chat, tooltip). New items start on greed." },
		{ "Rules", "Per row need, greed, pass, sell or delete. Sell rolls greed and sells at the next vendor by itself. The x removes the item from the list." },
		{ "Deleting", "Items on delete are passed when rolling. If they still land in your bags, a button to delete them shows at the top (shift drag to move). The game does not allow deleting without a click. Epics and equipped items are never deleted. Items worth more than the limit below get a red ! and a warning before deleting." },
		{ "Groups", "Create one with New group. Move items with right click or drag them onto the group. Active or Off switches all rules of the group at once. Click the group to fold it, right click to rename or delete." },
		{ "Conditions", "New condition adds a rule for whole kinds of items: quality (grey to blue), vendor price under or from an amount, and if you want item type, item level and bound. Conditions are at the top of the list, the top match applies, dragging changes the order. If an item is on the list itself, its own rule always applies. Never epics, quest items, items without a vendor price or profession tools (blacksmith hammer, mining pick, fishing poles and so on). With only newly looted, only what you loot after saving counts. The first time a condition sells, the addon asks once. An item on Keep is never sold or deleted, not by a condition either, and is not rolled on." },
		{ "Per char", "Every char has its own list with groups, keep and settings. Under Import, From another char you pick a char and take what you want." },
		{ "Keep", "Right click an item, Keep: you always keep that many, only the rest is sold or deleted. Equipped ones and ones in the bank count too (the bank once you had it open). Small stacks go first, whole stacks are not split. The list then shows eg (keeps 20)." },
		{ img = "lrimp", "Sharing", "Share opens a window with search, filter and checks. Copy the text at the bottom and post it on Discord. With Import someone else pastes the text and picks what to take." },
		{ "Settings", "Chat notes, roll only in instances and the delete warning apply to the char you are on." },
	}
end

T.Register({
	key = "lr",
	order = 6,
	icon = "Interface\\Buttons\\UI-GroupLoot-Dice-Up",
	name = function() return L.LR_NAME end,
	desc = function() return L.LR_DESC end,
	enable = function(on) LR.Enable(on) end,
})

-- fuer die Einfuehrung (Tour.lua)
function LR.TourParts()
	return { drop = drop, search = search, sortBtn = sortBtn, list = list, cChat = cChat, cInst = cInst,
		warnBox = warnBox, delBtn = delBtn, importBtn = importBtn, shareBtn = shareBtn, groupBtn = groupBtn, menu = menu,
		share = share, warnBg = warnBg }
end
