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
	LR_KEEP_HEAD = "Behalten", LR_KEEP_ASK = "Anzahl einstellen ...", LR_KEEP_SET = "%d behalten (ändern)", LR_KEEP_Q = "Wie viele davon behalten? Angelegte und auf der Bank zählen mit. Der Rest wird verkauft oder gelöscht. 0 = keins.", LR_KEEP_NONE = "Nichts behalten", LR_KEEP_MARK = "behält %d", LR_KEEP_TIP = "Du behältst mindestens %d, angelegte und auf der Bank zählen mit. Ganze Stapel werden nicht geteilt, darum können es ein paar mehr sein.",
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
	LR_BAD = "Text nicht erkannt.", LR_COPY = "Kopieren", LR_PASTE = "Einfügen", LR_PRESS_C = "Jetzt Strg+C", LR_PRESS_V = "Jetzt Strg+V", LR_CHOSEN = "%d von %d gewählt",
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
	LR_KEEP_HEAD = "Keep", LR_KEEP_ASK = "Set amount ...", LR_KEEP_SET = "Keep %d (change)", LR_KEEP_Q = "How many to keep? Equipped and in the bank count too. The rest is sold or deleted. 0 = none.", LR_KEEP_NONE = "Keep none", LR_KEEP_MARK = "keeps %d", LR_KEEP_TIP = "You keep at least %d, equipped and in the bank count too. Whole stacks are not split, so it can be a few more.",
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
	LR_BAD = "Text not recognized.", LR_COPY = "Copy", LR_PASTE = "Paste", LR_PRESS_C = "Now Ctrl+C", LR_PRESS_V = "Now Ctrl+V", LR_CHOSEN = "%d of %d chosen",
})

local LR = {}
T.LootRules = LR
local RULES = { "need", "greed", "pass", "sell", "del" }
local RULE_TEXT = { need = "LR_NEED", greed = "LR_GREED", pass = "LR_PASS", sell = "LR_SELL", del = "LR_DEL" }
local ROLL = { need = 1, greed = 2, pass = 0, sell = 2, del = 0 } -- Verkaufen: Gier, Loeschen: passen
local COLORS = { need = { 0.55, 0.9, 0.4 }, greed = { 0.95, 0.8, 0.35 }, pass = { 0.85, 0.85, 0.85 }, sell = { 0.4, 0.8, 1 }, del = { 1, 0.4, 0.4 } }
local CODE = { need = "n", greed = "g", pass = "p", sell = "s", del = "d" }
local DECODE = { n = "need", g = "greed", p = "pass", s = "sell", d = "del" }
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
function LR.Rule(id)
	if not id then return nil end
	local base = LR.List()[id]
	if not base then return nil end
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
-- Wuerfeln: beim Wuerfelfenster vom Spiel
------------------------------------------------------------
local function linkId(link)
	if type(link) ~= "string" or (G.Secret and G.Secret(link)) then return nil end
	return tonumber(link:match("item:(%d+)"))
end
local function onRoll(rollID)
	if not active() then return end
	local id = linkId(G.Call("GetLootRollItemLink", rollID))
	local rule = LR.Rule(id)
	if not rule then return end
	local info = { G.Call("GetLootRollItemInfo", rollID) }
	local canNeed, canGreed = info[6], info[7]
	local how = ROLL[rule]
	if how == 1 and canNeed == false then how = canGreed == false and 0 or 2 end
	if how == 2 and canGreed == false then how = 0 end
	if RollOnLoot then pcall(RollOnLoot, rollID, how) end
	local word = how == 1 and L.LR_NEED or how == 2 and L.LR_GREED or L.LR_PASS
	chat(L.LR_ROLLED:format(itemName(id), word))
end
-- Nachfrage bei Items, die beim Aufheben gebunden werden: nur fuer Items von der Liste bestaetigen
local function onConfirm(rollID, rollType)
	local id = linkId(G.Call("GetLootRollItemLink", rollID))
	if not LR.Rule(id) then return end
	if ConfirmLootRoll then pcall(ConfirmLootRoll, rollID, rollType) end
	if StaticPopup_Hide then pcall(StaticPopup_Hide, "CONFIRM_LOOT_ROLL", rollID) end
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
			if id and not locked and LR.Rule(id) == rule then
				q = type(q) == "number" and q or itemQuality(id)
				if not noEpic or q < EPIC then
					count = tonumber(count) or 1
					found[#found + 1] = { bag, slot, id, count }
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

StaticPopupDialogs["KEINEZEIT_LOOT_DELETE"] = {
	text = "%s", button1 = YES, button2 = NO, timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function()
		local o = LR.Opt()
		o.confirmed = true
		deleteAll(LR.Pending())
		G.Changed()
	end,
}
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
		StaticPopup_Show("KEINEZEIT_LOOT_DELETE", L.LR_CONFIRM_EXP:format(table.concat(lines, "\n"), #list))
		return
	end
	if not LR.Opt().confirmed then
		StaticPopup_Show("KEINEZEIT_LOOT_DELETE", L.LR_CONFIRM_DEL:format(#list))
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
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event, a1, a2)
	if event == "START_LOOT_ROLL" then
		onRoll(a1)
	elseif event == "CONFIRM_LOOT_ROLL" then
		onConfirm(a1, a2)
	elseif event == "MERCHANT_SHOW" then
		merchantOpen = true
		sellRound, sellSkip = 0, {}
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
			"PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED", "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do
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
end

-- Name abfragen (neue Gruppe, umbenennen)
StaticPopupDialogs["KEINEZEIT_LOOT_NAME"] = {
	text = "%s", button1 = OKAY, button2 = CANCEL, hasEditBox = 1, maxLetters = 30,
	timeout = 0, whileDead = true, hideOnEscape = true,
	OnShow = function(self)
		local eb = self.editBox or (self.GetEditBox and self:GetEditBox())
		if eb then eb:SetFocus() end
	end,
	OnAccept = function(self)
		local eb = self.editBox or (self.GetEditBox and self:GetEditBox())
		local text = eb and eb:GetText() or ""
		if self.data and self.data.fn then self.data.fn(text) end
	end,
	EditBoxOnEnterPressed = function(eb)
		local p = eb:GetParent()
		local text = eb:GetText() or ""
		if p.data and p.data.fn then p.data.fn(text) end
		p:Hide()
	end,
	EditBoxOnEscapePressed = function(eb) eb:GetParent():Hide() end,
}
-- Zahl abfragen (wie viele behalten)
StaticPopupDialogs["KEINEZEIT_LOOT_NUM"] = {
	text = "%s", button1 = OKAY, button2 = CANCEL, hasEditBox = 1, maxLetters = 4,
	timeout = 0, whileDead = true, hideOnEscape = true,
	OnShow = function(self)
		local eb = self.editBox or (self.GetEditBox and self:GetEditBox())
		if eb then
			if eb.SetNumeric then eb:SetNumeric(true) end
			eb:SetFocus()
		end
	end,
	OnAccept = function(self)
		local eb = self.editBox or (self.GetEditBox and self:GetEditBox())
		if self.data and self.data.fn then self.data.fn(tonumber(eb and eb:GetText() or "") or 0) end
	end,
	EditBoxOnEnterPressed = function(eb)
		local p = eb:GetParent()
		if p.data and p.data.fn then p.data.fn(tonumber(eb:GetText() or "") or 0) end
		p:Hide()
	end,
	EditBoxOnEscapePressed = function(eb) eb:GetParent():Hide() end,
}
local function askNumber(question, old, fn)
	local d = StaticPopup_Show("KEINEZEIT_LOOT_NUM", question, nil, { fn = fn })
	if d then
		d.data = { fn = fn }
		local eb = d.editBox or (d.GetEditBox and d:GetEditBox())
		if eb then
			eb:SetText(old and old > 0 and tostring(old) or "")
			eb:HighlightText()
		end
	end
end
local function askName(question, old, fn)
	local d = StaticPopup_Show("KEINEZEIT_LOOT_NAME", question, nil, { old = old, fn = fn })
	if d then
		d.data = { old = old, fn = fn }
		local eb = d.editBox or (d.GetEditBox and d:GetEditBox())
		if eb then
			eb:SetText(old or "")
			eb:HighlightText()
		end
	end
end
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
	{ head = "LR_SORT_H_RULE", { "need", "LR_NEED" }, { "greed", "LR_GREED" }, { "pass", "LR_PASS" }, { "sell", "LR_SELL" }, { "del", "LR_DEL" } },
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
local importBtn = G.MakeButton(main, 110, 22)
importBtn:SetPoint("BOTTOMRIGHT", -10, 72)

local shareBtn = G.MakeButton(main, 110, 22)
shareBtn:SetPoint("RIGHT", importBtn, "LEFT", -6, 0)
local groupBtn = G.MakeButton(main, 130, 22)
groupBtn:SetPoint("RIGHT", shareBtn, "LEFT", -6, 0)
groupBtn:SetScript("OnClick", function()
	askName(L.LR_NEWGROUP_ASK, "", function(text) LR.NewGroup(text) end)
end)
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
	r:RegisterForDrag("LeftButton")
	r.tl = b
	return b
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
	if #groups == 0 then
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
		section(0, nil, L.LR_NOGROUP)
	end
	local indent = #groups > 0 and 14 or 0
	wipe(dropTargets)
	list:Set(#rows, function(r, i)
		local d = rows[i]
		local b = rowButtons(r)
		dropTargets[r] = d.gid or 0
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
		if sel[d.id] then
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
		r.icon:SetTexture(itemIcon(d.id))
		local box = sState.sel[d.id] and "|TInterface\\Buttons\\UI-CheckBox-Check:16:16|t " or "|TInterface\\Buttons\\UI-CheckBox-Up:16:16|t "
		r.text:SetText(box .. itemName(d.id))
		r.text:SetTextColor(qColor(itemQuality(d.id)))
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
			pcall(GameTooltip.SetItemByID, GameTooltip, d.id)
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
		d.name = itemName(d.id)
		sState.rows[#sState.rows + 1] = d
		sState.sel[d.id] = true
	end
	sDraw()
end)
local function takeOver(over)
	local n = 0
	for _, d in ipairs(sState.rows) do
		if sState.sel[d.id] and (over or not LR.List()[d.id]) then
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
StaticPopupDialogs["KEINEZEIT_LOOT_OVER"] = {
	text = "%s", button1 = "", button2 = CANCEL, button3 = "", timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function() takeOver(true) end,
	OnAlt = function() takeOver(false) end,
}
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
	local dlg = StaticPopupDialogs["KEINEZEIT_LOOT_OVER"]
	dlg.button1, dlg.button3 = L.LR_OVER_YES, L.LR_OVER_NO
	StaticPopup_Show("KEINEZEIT_LOOT_OVER", L.LR_ASK_OVER:format(diff))
end)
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
