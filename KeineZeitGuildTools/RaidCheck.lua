-- Keine Zeit Guild Tools: Raid Check (nur Offiziere). Betrachtet im Raid einen nach dem anderen, merkt sich Gear und
-- Verzauberungen und gleicht sie ab: gegen eigene Listen pro Klasse (mit Haken gilt eine Liste fuer eine Skillung).
-- Ohne Liste zaehlt nur "etwas drauf".
-- Dazu: in BiS Listen ein Knopf, der die geplanten Verzauberungen eines Spielers gegen die Vorlage prueft.
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T, L = G.Tools, G.L

G.AddTexts({
	RC_NAME = "Raid Check", RC_DESC = "Gear und Verzauberungen vom Raid prüfen (nur Offiziere)",
	RC_SCAN = "Scannen", RC_SCAN_TIP = "Wer gescannt wird und Scan starten. Betrachtet einen nach dem anderen, nur ausserhalb vom Kampf und in etwa 30 Metern.", RC_SCAN_NOW = "Jetzt alle scannen", RC_ONLY_MAX = "Nur maximale Stufe", RC_ONLY_GUILD = "Nur Gilde", RC_AUTO = "Automatisch im Raid", RC_AUTO_TIP = "Scannt im Raid von selbst, wer noch fehlt oder älter als 30 Minuten ist. Aus: nur mit Jetzt alle scannen.",
	RC_SCANNING = "Scanne, %d offen", RC_GEAR = "Gear", RC_VZ = "VZ", RC_EDIT_BTN = "BiS VZ", RC_SEARCH = "Spieler suchen", RC_CHOOSE = "BiS VZ wählen", RC_SCANNED = "gescannt vor %s",
	RC_ED_COPYROW = "bearbeitet", RC_ED_USE_TIP = "Haken: diese bearbeitete Version gilt. Ohne Haken gilt die von WowSims.",
	RC_SUM = "Raid: %d von %d Verzauberungen, %d Spieler komplett, %d nicht gescannt",
	RC_NOGROUP = "Nicht im Schlachtzug: zuletzt gescannte Spieler.",
	RC_NONE = "Noch niemand gescannt. Im Schlachtzug auf Scannen klicken.", RC_BUFF_NONE = "Niemand da. Im Schlachtzug erscheinen hier alle von selbst.",
	RC_NOTYET = "noch nicht gescannt", RC_AGO = "vor %s", RC_ENCH = "%d/%d",
	RC_ANY = "Nur prüfen, ob etwas drauf ist", RC_AUTO = "Automatisch (nach Talenten)",
	RC_FOR_ONE = "Liste nur für %s", RC_FOR_ALL = "Liste für alle %s, %s", RC_TREE = "Baum %d",
	RC_TIP_WANT = "soll: %s", RC_TIP_NONE = "keine Verzauberung", RC_TIP_CLICK = "Klick: Spieler ansehen. Rechtsklick: Liste wählen oder Text zum Schicken",
	RC_NODATA = "Noch keine eigenen Listen, es zählt nur, ob etwas drauf ist. Unter BiS VZ bei einer Klasse auf + klicken.",
	RC_ED_FOOT = "Eigene Listen pro Klasse. Mit Haken bei der Skillung gilt eine Liste automatisch.",
	RC_ED_NEWNAME = "Name der neuen Liste (%s)", RC_ED_ADD_TIP = "Neue Liste für %s", RC_ED_RENAME = "Umbenennen", RC_ED_DELETE = "Löschen",
	RC_ASK = "Alle mit Addon abfragen", RC_ASK_GOT = "Abgefragt, %d Antworten",
	RC_ASK_TIP = "Alle in der Gilde mit Addon und maximaler Stufe schicken ihr Gear, auch wer nicht im Raid ist. Die Offiziere teilen es untereinander beim Einloggen (bis 24 Stunden alt). Höchstens einmal pro Minute.",
	RC_ANY_SHORT = "Nur ob drauf", RC_CHOOSE_TIP = "Klick: andere Liste wählen",
	RC_ALT_TAG = "Alternative", RC_ALT_OR = "oder %s", RC_ALT_ADD = "Als Alternative dazu, zählt dann auch grün", RC_ALT_DEL = "Alternative entfernen",
	RC_IMP_BTN = "Import", RC_IMP_BTN_TIP = "VZ aus einem WowSims Export holen, das Gear wird nicht genommen.", RC_IMP_HEAD = "Import von WowSims",
	RC_IMP_TIP = "In WowSims oben Export, JSON wählen, kopieren und hier einfügen. Nur die VZ werden genommen und ersetzen die Liste.",
	RC_IMP_OKBTN = "Übernehmen", RC_IMP_BAD = "Keine Ausrüstung gefunden. Bitte den JSON Export von WowSims einfügen.", RC_IMP_OK = "%d VZ in %s übernommen.",
	RC_ED_DEL_ASK = "Liste %s löschen?", RC_ED_AUTO = "Gilt automatisch für:", RC_ED_TREE_TIP = "Spieler mit dieser Skillung bekommen die Liste von selbst. Pro Skillung eine Liste.",
	RC_T_DRUID = "Gleichgewicht,Wilder Kampf,Wiederherstellung", RC_T_HUNTER = "Tierherrschaft,Treffsicherheit,Überleben", RC_T_MAGE = "Arkan,Feuer,Frost",
	RC_T_PALADIN = "Heilig,Schutz,Vergeltung", RC_T_PRIEST = "Disziplin,Heilig,Schatten", RC_T_ROGUE = "Meucheln,Kampf,Täuschung",
	RC_T_SHAMAN = "Elementar,Verstärkung,Wiederherstellung", RC_T_WARLOCK = "Gebrechen,Dämonologie,Zerstörung", RC_T_WARRIOR = "Waffen,Furor,Schutz",
	RC_F_BTN = "Filter", RC_F_TIP = "Sortieren, nur offene, günstige VZ suchen, Text zum Schicken", RC_F_SORT = "Sortieren nach",
	RC_F_S_open = "Offen", RC_F_S_cost = "Kosten", RC_F_S_name = "Name", RC_F_S_class = "Klasse",
	RC_F_OPEN = "Nur mit offenen VZ", RC_F_CHEAP = "Günstige VZ bis", RC_F_CHEAP_TIP = "Zeigt pro Spieler nur fehlende oder falsche VZ bis zu diesem Preis pro VZ. Preis aus den Mats.",
	RC_F_EXPORT = "Text zum Schicken", RC_F_SUMROW = "zusammen %s", RC_M_TEXT = "Text zum Schicken",
	RC_X_TITLE = "Text zum Schicken", RC_X_HINT = "Strg+A, Strg+C. Eine Zeile pro Gegenstand.", RC_X_EMPTY = "Nichts offen.",
	RC_X_INSTEAD = " statt %s", RC_X_NONE = "keine VZ drauf", RC_X_SUM = "Zusammen ca %s", RC_X_CA = "ca %s",
	RC_CLEAR = "Liste leeren", RC_CLEAR_TIP = "Löscht alle gescannten Spieler aus der Liste. Vorlagen und BiS VZ bleiben. Danach einfach neu scannen.", RC_CLEAR_ASK = "Alle gescannten Spieler aus dem Raid Check löschen?",
	RC_BUFFS = "Buffs", RC_BUFF_PICK = "Buffs wählen", RC_BUFF_PICK_T = "Welche Buffs prüfen?",
	RC_OXM_SHOW = "Externe Daten anzeigen", RC_OXM_SHOW_TIP = "Zeigt in Gear und VZ auch die Aufstellung aus externer Quelle mit Gear und VZ, wie gescannte Spieler. Wer im Spiel neuer gescannt ist, zählt mit dem eigenen Scan. Neu holen: auf dem PC das Script für die Aufstellung starten, dann /reload.",
	RC_OXM_GEAR = "Gear aus externer Quelle, vor %s", RC_SPEC_UNKNOWN = "Skillung unbekannt", RC_LEVEL = "Stufe %d", RC_LEVEL_UNKNOWN = "Stufe unbekannt",
	RC_BUFF_SUM = "%d von %d Spielern haben alle Buffs", RC_BUFF_WAIT = "Prüft alle 30 Sekunden, nie im Kampf.",
	RC_BUFF_FOOT = "Grün da, gelb halb, rot fehlt, grau nicht zu sehen oder keiner im Raid kann es geben. Segen zählen pro Paladin. Rechts alles, was drin ist, ganz rechts Waffenbuffs (nur mit Addon, zählen nicht). Alle 30 Sekunden, nie im Kampf.",
	RC_NOGIVER = "Keiner im Raid kann das geben, zählt nicht.",
	RC_BUFF_NOCLASS = "Für die gewählten Buffs ist keine passende Klasse im Raid.", RC_C_flask = "Fläschchen oder 2 Elixiere", RC_C_food = "Satt (Buff Essen)",
	RC_C_HAS_FLASK = "Fläschchen drauf", RC_C_ELIXIRS = "%d Elixiere drauf", RC_GROUP_NEED = "Braucht %d (Geber im Raid: %d)",
	RC_BUFF_NONE = "Noch keine Buffs gewählt. Oben rechts auf Buffs wählen.", RC_BUFF_AGO = "geprüft vor %s",
	RC_LOG = "Verlauf", RC_LOG_ON = "Aufnahmen: an", RC_LOG_OFF = "Aufnahmen: aus", RC_LOG_RC = "Bereitschaftscheck", RC_LOG_INT = "Alle 10 Min", RC_LOG_EXP = "Export",
	RC_LOG_TOP = "Aufnahmen pro Raid", RC_LOG_NONE = "Noch keine Aufnahmen. Oben rechts Aufnahmen an, dann kommen sie im Raid von selbst.",
	RC_LOG_COUNT = "%d Aufnahmen, %d Spieler", RC_LOG_W_r = "Bereitschaftscheck", RC_LOG_W_i = "10 Min", RC_LOG_W_c = "nach Kampf",
	RC_LOG_WS_r = "Bereit", RC_LOG_WS_i = "10 Min", RC_LOG_WS_c = "Kampf", RC_LOG_WS_b = "Pull", RC_LOG_W_b = "Pull Boss",
	RC_LOG_WIPE = "Wipe", RC_LOG_V_C = "Consumables", RC_LOG_V_B = "Raidbuffs", RC_LOG_NO = "Fehlt: %s",
	RC_LOG_PICK = "Auswahl", RC_LOG_PICK_TIP = "Selbst wählen, was bei diesem Spieler angezeigt wird. Fehlt etwas davon, ist es rot und ein Klick darauf trägt es von Hand ein.", RC_LOG_PICK_HEAD = "Anzeigen bei %s", RC_LOG_PICK_AUTO = "Automatisch", RC_LOG_FIX = "Klick: hatte er doch", RC_LOG_FIXED = "%s (von Hand)", RC_LOG_FIX_UNDO = "Klick: wieder weg", RC_LOG_HOLE = "Klick: Auswahl öffnen",
	RC_LOG_S_a = "da", RC_LOG_S_d = "gestorben", RC_LOG_S_x = "nicht zu sehen", RC_LOG_FOOD = "Satt", RC_LOG_MISS = "fehlt: %s",
	RC_LOG_LINE = "Fläschchen %s   Satt %s   Waffe %s   Raidbuffs %s", RC_LOG_DEAD = "%dx gestorben",
	RC_LOG_FOOT = "Erst mit Aufnahmen an. Dann beim Bereitschaftscheck, beim Pull jedes Bosses und alle 10 Minuten (im Kampf gleich danach), nur im Raid. Gestorbene und nicht Sichtbare zählen nicht mit. 60 Tage, Offiziere gleichen nach dem Raid die letzten 14 Tage ab.",
	RC_LOG_X_TITLE = "Export %s %s", RC_LOG_X_HINT = "Strg+C und in Google Sheets oder Excel einfügen, die Spalten sind mit Semikolon getrennt (Text in Spalten aufteilen).",
	RC_LOG_H_DATE = "Datum", RC_LOG_H_RAID = "Raid", RC_LOG_H_TIME = "Uhrzeit", RC_LOG_H_WHY = "Anlass", RC_LOG_H_NAME = "Spieler",
	RC_LOG_H_CLASS = "Klasse", RC_LOG_H_STATUS = "Status", RC_LOG_H_FLASK = "Fläschchen", RC_LOG_H_ELIX = "Elixiere", RC_LOG_H_FOOD = "Essen",
	RC_LOG_H_OTHER = "Sonstiges", RC_LOG_H_WEAP = "Waffenbuff", RC_LOG_H_MISS = "Raidbuffs fehlen",
	RC_LEFT = "noch %s", RC_W_TITLE = "Waffenbuff", RC_W_MH = "Waffenhand", RC_W_OH = "Schildhand", RC_W_UNKNOWN = "Waffenbuff",
	RC_W_NONE_DATA = "Nicht zu sehen: das Spiel zeigt Öle, Steine und Gifte bei anderen nicht. Nur wer das Addon hat, schickt es mit (alle 5 Minuten, solange du hier bist). Zählt nicht mit.",
	RC_W_EMPTY = "Kein Waffenbuff drauf (Stand vor %s). Zählt nicht mit.",
	RC_PARTY = "Auch in Gruppen", RC_PARTY_TIP = "Scannt nicht nur im Schlachtzug, sondern auch in einer normalen Gruppe. Allein dann dich selbst und dein Ziel, zum Ausprobieren.",
	RC_FOOT = "Rot fehlt, gelb ist eine andere VZ als in der Liste. Ohne Liste zählt nur, ob etwas drauf ist.",
	RC_BACK = "< Übersicht", RC_PRESET = "Liste: %s", RC_NOPRESET = "ohne Liste",
	-- Vorlagen bearbeiten
	RC_ED_TITLE = "BiS Verzauberungen anpassen", RC_ED_PICK = "Links bei einer Klasse auf + klicken oder eine Liste wählen.",
	RC_ED_ORIG = "WowSims", RC_ED_COPY = "Bearbeitet", RC_ED_MAKE = "Bearbeiten", RC_ED_DEL = "Kopie löschen",
	RC_ED_ACTIVE = "Diese Version gilt", RC_ED_ACTIVE_TIP = "Der Raid Check nimmt für diese Vorlage die Version mit dem Haken.",
	RC_ED_COST = "Alle Verzauberungen kosten etwa %s", RC_ED_NOPRICE = "ohne Preis: %s",
	RC_ED_CHANGED = "WowSims hat die Vorlage seit deiner Kopie geändert: %s", RC_ED_RO = "Das Original von WowSims bleibt, wie es ist. Zum Ändern auf Bearbeiten klicken.",
	RC_ED_CLICK = "Klick: Verzauberung wählen", RC_ED_WAS = "WowSims: %s", RC_ED_NONE = "keine",
	RC_PICK_SEARCH = "Verzauberung suchen", RC_PICK_NONE = "Keine Verzauberung",
	-- BiS Listen
	RC_LIST_BTN = "BiS VZ prüfen", RC_LIST_TITLE = "Geplante Verzauberungen: %s",
	RC_LIST_SUM = "%d von %d wie in der Vorlage", RC_LIST_PLAN = "geplant: %s", RC_LIST_NOPLAN = "nichts geplant",
	RC_LIST_NOITEM = "kein Item auf der Liste",
	RC_MK_WANT = "Vorlage: %s", RC_MK_OK = "passt, ist drauf", RC_MK_OTHER = "andere Verzauberung geplant", RC_MK_NOITEM = "geplant, Item fehlt noch", RC_MK_NOTON = "geplant, aber nicht drauf",
}, {
	RC_NAME = "Raid Check", RC_DESC = "Check gear and enchants of the raid (officers only)",
	RC_SCAN = "Scan", RC_SCAN_TIP = "Who gets scanned and start a scan. Inspects one after another, only out of combat and within about 30 yards.", RC_SCAN_NOW = "Scan everyone now", RC_ONLY_MAX = "Max level only", RC_ONLY_GUILD = "Guild only", RC_AUTO = "Automatic in raids", RC_AUTO_TIP = "Scans by itself in raids who is missing or older than 30 minutes. Off: only with Scan everyone now.",
	RC_SCANNING = "Scanning, %d left", RC_GEAR = "Gear", RC_VZ = "Ench", RC_EDIT_BTN = "BiS ench", RC_SEARCH = "Search player", RC_CHOOSE = "Choose BiS ench", RC_SCANNED = "scanned %s ago",
	RC_ED_COPYROW = "edited", RC_ED_USE_TIP = "Check: this edited version applies. Without check the WowSims one applies.",
	RC_SUM = "Raid: %d of %d enchants, %d players complete, %d not scanned",
	RC_NOGROUP = "Not in a raid: players scanned last.",
	RC_NONE = "Nobody scanned yet. Click Scan while in a raid.", RC_BUFF_NONE = "Nobody here. In a raid everyone shows up here on their own.",
	RC_NOTYET = "not scanned yet", RC_AGO = "%s ago", RC_ENCH = "%d/%d",
	RC_ANY = "Only check that something is on", RC_AUTO = "Automatic (by talents)",
	RC_FOR_ONE = "List only for %s", RC_FOR_ALL = "List for all %s, %s", RC_TREE = "Tree %d",
	RC_TIP_WANT = "wanted: %s", RC_TIP_NONE = "no enchant", RC_TIP_CLICK = "Click: view player. Right click: choose list or text to send",
	RC_NODATA = "No own lists yet, it only counts whether something is on. Under BiS ench click + at a class.",
	RC_ED_FOOT = "Own lists per class. Check a spec and a list applies by itself.",
	RC_ED_NEWNAME = "Name of the new list (%s)", RC_ED_ADD_TIP = "New list for %s", RC_ED_RENAME = "Rename", RC_ED_DELETE = "Delete",
	RC_ASK = "Ask everyone with the addon", RC_ASK_GOT = "Asked, %d answers",
	RC_ASK_TIP = "Everyone in the guild with the addon at max level sends their gear, also outside the raid. Officers share it among each other at login (up to 24 hours old). At most once per minute.",
	RC_ANY_SHORT = "Only if on", RC_CHOOSE_TIP = "Click: choose another list",
	RC_ALT_TAG = "alternative", RC_ALT_OR = "or %s", RC_ALT_ADD = "Add as alternative, then it counts green too", RC_ALT_DEL = "Remove alternative",
	RC_IMP_BTN = "Import", RC_IMP_BTN_TIP = "Take the enchants from a WowSims export, the gear is ignored.", RC_IMP_HEAD = "Import from WowSims",
	RC_IMP_TIP = "In WowSims click Export at the top, choose JSON, copy and paste it here. Only the enchants are taken and replace the list.",
	RC_IMP_OKBTN = "Take over", RC_IMP_BAD = "No equipment found. Please paste the JSON export from WowSims.", RC_IMP_OK = "%d enchants taken into %s.",
	RC_ED_DEL_ASK = "Delete list %s?", RC_ED_AUTO = "Applies by itself to:", RC_ED_TREE_TIP = "Players with this spec get the list by themselves. One list per spec.",
	RC_T_DRUID = "Balance,Feral Combat,Restoration", RC_T_HUNTER = "Beast Mastery,Marksmanship,Survival", RC_T_MAGE = "Arcane,Fire,Frost",
	RC_T_PALADIN = "Holy,Protection,Retribution", RC_T_PRIEST = "Discipline,Holy,Shadow", RC_T_ROGUE = "Assassination,Combat,Subtlety",
	RC_T_SHAMAN = "Elemental,Enhancement,Restoration", RC_T_WARLOCK = "Affliction,Demonology,Destruction", RC_T_WARRIOR = "Arms,Fury,Protection",
	RC_F_BTN = "Filter", RC_F_TIP = "Sort, only open ones, find cheap enchants, text to send", RC_F_SORT = "Sort by",
	RC_F_S_open = "Open", RC_F_S_cost = "Cost", RC_F_S_name = "Name", RC_F_S_class = "Class",
	RC_F_OPEN = "Only with open enchants", RC_F_CHEAP = "Cheap enchants up to", RC_F_CHEAP_TIP = "Shows per player only missing or wrong enchants up to this price each. Price from the mats.",
	RC_F_EXPORT = "Text to send", RC_F_SUMROW = "together %s", RC_M_TEXT = "Text to send",
	RC_X_TITLE = "Text to send", RC_X_HINT = "Ctrl+A, Ctrl+C. One line per item.", RC_X_EMPTY = "Nothing open.",
	RC_X_INSTEAD = " instead of %s", RC_X_NONE = "no enchant on", RC_X_SUM = "Together about %s", RC_X_CA = "about %s",
	RC_CLEAR = "Clear list", RC_CLEAR_TIP = "Removes all scanned players from the list. Templates and BiS enchants stay. Then just scan again.", RC_CLEAR_ASK = "Remove all scanned players from the raid check?",
	RC_BUFFS = "Buffs", RC_BUFF_PICK = "Pick buffs", RC_BUFF_PICK_T = "Which buffs to check?",
	RC_OXM_SHOW = "Show external data", RC_OXM_SHOW_TIP = "Also shows the roster from an external source with gear and enchants in Gear and Ench, like scanned players. Whoever was scanned in game more recently counts with that scan. To refresh: run the roster script on the PC, then /reload.",
	RC_OXM_GEAR = "Gear from an external source, %s ago", RC_SPEC_UNKNOWN = "spec unknown", RC_LEVEL = "Level %d", RC_LEVEL_UNKNOWN = "level unknown",
	RC_BUFF_SUM = "%d of %d players have all buffs", RC_BUFF_WAIT = "Checks every 30 seconds, never in combat.",
	RC_BUFF_FOOT = "Green on, yellow half, red missing, grey not visible or nobody in the raid can give it. Blessings count per paladin. Right: everything active, far right weapon buffs (addon only, do not count). Every 30 seconds, never in combat.",
	RC_NOGIVER = "Nobody in the raid can give this, does not count.",
	RC_BUFF_NOCLASS = "No fitting class in the raid for the picked buffs.", RC_C_flask = "Flask or 2 elixirs", RC_C_food = "Well Fed (buff food)",
	RC_C_HAS_FLASK = "Flask on", RC_C_ELIXIRS = "%d elixirs on", RC_GROUP_NEED = "Needs %d (givers in raid: %d)",
	RC_BUFF_NONE = "No buffs picked yet. Click Pick buffs at the top right.", RC_BUFF_AGO = "checked %s ago",
	RC_LOG = "History", RC_LOG_ON = "Recording: on", RC_LOG_OFF = "Recording: off", RC_LOG_RC = "Ready check", RC_LOG_INT = "Every 10 min", RC_LOG_EXP = "Export",
	RC_LOG_TOP = "Snapshots per raid", RC_LOG_NONE = "No snapshots yet. Turn recording on at the top right, then they come by themselves in raids.",
	RC_LOG_COUNT = "%d snapshots, %d players", RC_LOG_W_r = "Ready check", RC_LOG_W_i = "10 min", RC_LOG_W_c = "after combat",
	RC_LOG_WS_r = "Ready", RC_LOG_WS_i = "10 min", RC_LOG_WS_c = "Combat", RC_LOG_WS_b = "Pull", RC_LOG_W_b = "Boss pull",
	RC_LOG_WIPE = "Wipe", RC_LOG_V_C = "Consumables", RC_LOG_V_B = "Raid buffs", RC_LOG_NO = "Missing: %s",
	RC_LOG_PICK = "Choose", RC_LOG_PICK_TIP = "Choose yourself what is shown for this player. Missing ones are red, a click on one sets it by hand.", RC_LOG_PICK_HEAD = "Show for %s", RC_LOG_PICK_AUTO = "Automatic", RC_LOG_FIX = "Click: did have it", RC_LOG_FIXED = "%s (by hand)", RC_LOG_FIX_UNDO = "Click: remove again", RC_LOG_HOLE = "Click: open choice",
	RC_LOG_S_a = "present", RC_LOG_S_d = "died", RC_LOG_S_x = "not visible", RC_LOG_FOOD = "Well Fed", RC_LOG_MISS = "missing: %s",
	RC_LOG_LINE = "Flask %s   Fed %s   Weapon %s   Raid buffs %s", RC_LOG_DEAD = "died %dx",
	RC_LOG_FOOT = "Only with recording on. Then at ready checks, at every boss pull and every 10 minutes (in combat right after), raids only. Dead and not visible players do not count. 60 days, officers sync the last 14 days after the raid.",
	RC_LOG_X_TITLE = "Export %s %s", RC_LOG_X_HINT = "Ctrl+C and paste into Google Sheets or Excel, columns are separated by semicolons (split text to columns).",
	RC_LOG_H_DATE = "Date", RC_LOG_H_RAID = "Raid", RC_LOG_H_TIME = "Time", RC_LOG_H_WHY = "Reason", RC_LOG_H_NAME = "Player",
	RC_LOG_H_CLASS = "Class", RC_LOG_H_STATUS = "Status", RC_LOG_H_FLASK = "Flask", RC_LOG_H_ELIX = "Elixirs", RC_LOG_H_FOOD = "Food",
	RC_LOG_H_OTHER = "Other", RC_LOG_H_WEAP = "Weapon buff", RC_LOG_H_MISS = "Raid buffs missing",
	RC_LEFT = "%s left", RC_W_TITLE = "Weapon buff", RC_W_MH = "Main hand", RC_W_OH = "Off hand", RC_W_UNKNOWN = "Weapon buff",
	RC_W_NONE_DATA = "Not visible: the game does not show oils, stones and poisons on others. Only players with the addon send it (every 5 minutes while you are here). Does not count.",
	RC_W_EMPTY = "No weapon buff (as of %s ago). Does not count.",
	RC_PARTY = "Also in groups", RC_PARTY_TIP = "Scans not only in a raid but also in a normal group. Alone it scans you and your target, to try it out.",
	RC_FOOT = "Red is missing, yellow is a different enchant than the list. Without a list it only counts whether something is on.",
	RC_BACK = "< Overview", RC_PRESET = "List: %s", RC_NOPRESET = "no list",
	RC_ED_TITLE = "Adjust BiS enchants", RC_ED_PICK = "Click + at a class on the left or pick a list.",
	RC_ED_ORIG = "WowSims", RC_ED_COPY = "Edited", RC_ED_MAKE = "Edit", RC_ED_DEL = "Delete copy",
	RC_ED_ACTIVE = "This version applies", RC_ED_ACTIVE_TIP = "The raid check uses the checked version for this template.",
	RC_ED_COST = "All enchants cost about %s", RC_ED_NOPRICE = "no price: %s",
	RC_ED_CHANGED = "WowSims changed the template since your copy: %s", RC_ED_RO = "The WowSims original stays as it is. Click Edit to change it.",
	RC_ED_CLICK = "Click: choose enchant", RC_ED_WAS = "WowSims: %s", RC_ED_NONE = "none",
	RC_PICK_SEARCH = "Search enchant", RC_PICK_NONE = "No enchant",
	RC_LIST_BTN = "Check BiS enchants", RC_LIST_TITLE = "Planned enchants: %s",
	RC_LIST_SUM = "%d of %d as in the template", RC_LIST_PLAN = "planned: %s", RC_LIST_NOPLAN = "nothing planned",
	RC_LIST_NOITEM = "no item on the list",
	RC_MK_WANT = "Template: %s", RC_MK_OK = "fits, is on", RC_MK_OTHER = "other enchant planned", RC_MK_NOITEM = "planned, item still missing", RC_MK_NOTON = "planned, but not on",
})

local RC = {}
T.RaidCheck = RC
local SLOTS = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
-- Plaetze, die ohne Vorlage zaehlen (Forever: keine Schultern). Nebenhand nur mit Waffe oder Schild, Fernkampf nur Jaeger
local BASE = { 1, 2, 15, 5, 9, 10, 7, 8, 16 }
local KEEP = 30 * 60
local GREEN, RED, YELLOW = { 0.35, 0.9, 0.35 }, { 1, 0.25, 0.25 }, { 1, 0.85, 0.1 }
local function B() return T.BiS end
local function short(n) return n and G.Short(n) or nil end
local function slotName(s) local b = B() return b and b.SlotName(s) or tostring(s) end
local function db()
	local d = KeineZeitGuildToolsDB
	if not d then return nil end
	d.rcheck = d.rcheck or {}
	local r = d.rcheck
	r.p = r.p or {}       -- Spieler -> { c = Klasse, t = Zeit, tree, g = { [Platz] = { Item, Verzauberung } } }
	r.pre = r.pre or {}   -- Spieler -> Vorlage (key, "any" oder nil = automatisch)
	r.cls = r.cls or {}   -- "KLASSE:Baum" -> Vorlage
	r.own = r.own or {}   -- eigene Listen: key -> { key, cls, label, trees = { Baum = true }, e = { [Platz] = Verzauberung } }
	r.vzf = r.vzf or {}   -- Filter der VZ Uebersicht
	if not r.v2 then r.p, r.pre, r.v2 = {}, {}, true end -- ab jetzt mit vollem Namen
	-- ohne WowSims Vorlagen: alte Kopien und Zuordnungen weg ("any" bleibt)
	if not r.v3 then
		r.copy, r.use = nil, nil
		for k, v in pairs(r.pre) do if v ~= "any" then r.pre[k] = nil end end
		for k, v in pairs(r.cls) do if v ~= "any" then r.cls[k] = nil end end
		r.v3 = true
	end
	return r
end
local function byKey(k)
	local d = db()
	return d and k and d.own[k] or nil
end
local function presets(cls)
	local d, out = db(), {}
	for _, p in pairs(d and d.own or {}) do
		if not cls or p.cls == cls then out[#out + 1] = p end
	end
	table.sort(out, function(a, b)
		if a.cls ~= b.cls then return a.cls < b.cls end
		return (a.label or "") < (b.label or "")
	end)
	return out
end
function RC.Ench(p) return p and p.e or nil end
-- passt eine Verzauberung: die gewollte oder eine Alternative der Liste (p.alt[Platz][Verzauberung])
local function fits(p, slot, e, w)
	if e == w then return true end
	local a = p and p.alt and p.alt[slot]
	return a and e and a[e] and true or false
end
local function className(cls)
	return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]) or cls or "?"
end
local function classColor(cls)
	local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
	if c then return c.r, c.g, c.b end
	return 0.8, 0.8, 0.8
end
local CLASSES = { "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }
-- Name eines Talentbaums (Reihenfolge wie im Spiel)
local function treeName(cls, t)
	local s = cls and L["RC_T_" .. cls]
	if type(s) == "string" then
		local i = 0
		for n in s:gmatch("[^,]+") do
			i = i + 1
			if i == t then return n end
		end
	end
	return L.RC_TREE:format(t or 0)
end
RC.TreeName = treeName
local function enchEffect(slot, e)
	local b = B()
	return b and b.EnchantEffect and b.EnchantEffect(slot, e) or nil
end
RC.EnchEffect = enchEffect
local function enchName(slot, e)
	if not e or e == true then return L.RC_TIP_NONE end
	local b = B()
	local name = b and b.EnchantName and b.EnchantName(slot, e) or tostring(e)
	local eff = enchEffect(slot, e)
	return eff and (name .. "  |cff9d9d9d(" .. eff .. ")|r") or name
end
local function plainEnch(slot, e)
	local b = B()
	local n = b and b.EnchantName and b.EnchantName(slot, e) or tostring(e)
	return (tostring(n):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
-- Kosten einer Verzauberung zum aktuellen Preis (Mats aus den Berufen), nil wenn unbekannt
-- Preis eines Items: Auktionshaus (Berufe oder Auctionator), sonst gelernter Haendler Preis
local function priceOf(id)
	local p = G.Price and G.Price(id)
	if not p then
		local C = T.Consumables
		p = C and C.VendorPrice and C.VendorPrice(id)
	end
	return p
end
local cost
do
-- Arkanum (Kopf und Beine) gibt es nur per Quest: Libram, Mats und Gebuehr. Nur was handelbar ist, steht hier drin
-- { Gebuehr in Kupfer, { Item, Anzahl }, ... }. Wirkung der Verzauberung wie bei WowSims
local ARCANUM = {}
do
	local BD, PBD, LBS = 11754, 18335, 14344
	ARCANUM[1483] = { 300000, { 11732, 1 }, { BD, 1 }, { 8424, 1 } }                -- Rumination: Gizzard Gum
	ARCANUM[1503] = { 300000, { 11733, 1 }, { BD, 1 }, { 8411, 1 }, { 11952, 4 } }  -- Konstitution: Lung Juice, Night Dragon's Breath
	ARCANUM[1504] = { 300000, { 11734, 1 }, { BD, 1 } }                             -- Hartnaeckigkeit
	ARCANUM[1505] = { 300000, { 11736, 1 }, { BD, 1 } }                             -- Widerstandskraft
	for eff = 1506, 1510 do
		ARCANUM[eff] = { 300000, { 11737, 1 }, { BD, 1 }, { 11951, 4 } }           -- Gefraessigkeit: Whipper Root Tuber
	end
	ARCANUM[2543] = { 0, { 18332, 1 }, { PBD, 1 }, { LBS, 2 } }                     -- Schnelligkeit
	ARCANUM[2544] = { 0, { 18333, 1 }, { PBD, 1 }, { LBS, 4 } }                     -- Fokus
	ARCANUM[2545] = { 0, { 18334, 1 }, { PBD, 1 }, { LBS, 2 }, { 12735, 1 } }       -- Schutz: Frayed Abomination Stitching
end
-- Summe der Mats, nur die mit Preis zaehlen (nil, wenn keiner einen Preis hat)
local function matsCost(list, from)
	local c, any = 0, false
	for i = from or 1, #list do
		local x = list[i]
		local id, n = x.id or x[1], x.count or x[2] or 1
		local p = id and priceOf(id)
		if p then
			c = c + p * n
			any = true
		end
	end
	return any and c or nil
end
-- Kopf und Beine (Arkanum, Ruestungsset): erst das Item selbst, beim Arkanum dann Libram und Mats.
-- Sonst die Mats vom Rezept, dabei zaehlen nur die Mats mit Preis. Zuletzt das Item selbst (zb Ruestungsset)
function cost(slot, e)
	local b = B()
	if not b or not e or e == true then return nil end
	local en = b.Enchant and b.Enchant(slot, e)
	local item = en and (en[2] or 0) > 0 and en[2] or nil
	if b.EnchantIsItem and b.EnchantIsItem(slot) then
		local p = item and priceOf(item)
		if p then return p end
		local a = ARCANUM[e]
		if a then
			local m = matsCost(a, 2)
			if m or a[1] > 0 then return (m or 0) + a[1] end
		end
	end
	if G.RecipeMats then
		local rid = b.EnchantCraft and b.EnchantCraft(slot, e)
		local ok, mats = pcall(G.RecipeMats, rid or 0)
		if rid and ok and type(mats) == "table" and #mats > 0 then
			local m = matsCost(mats)
			if m then return m end
		end
	end
	return item and priceOf(item) or nil
end
end
local function money(c) return G.Money and G.Money(math.floor(c + 0.5)) or tostring(c) end
-- Tooltip einer Verzauberung: Zauber oder Item aus dem Spiel, sonst Name und Wirkung, dazu der Preis
local function enchTip(owner, slot, e, extra)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if not e or e == true then
		GameTooltip:AddLine(slotName(slot), 1, 0.82, 0)
		GameTooltip:AddLine(L.RC_ED_NONE, 1, 1, 1)
	else
		local b = B()
		local en = b and b.Enchant and b.Enchant(slot, e)
		local shown = false
		if en and (en[1] or 0) > 0 then shown = pcall(GameTooltip.SetSpellByID, GameTooltip, en[1]) end
		if (not shown or GameTooltip:NumLines() == 0) and en and (en[2] or 0) > 0 then
			GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
			pcall(GameTooltip.SetItemByID, GameTooltip, en[2])
		end
		if GameTooltip:NumLines() == 0 then
			GameTooltip:AddLine(enchName(slot, e), 1, 1, 1, true)
		else
			local fx = enchEffect(slot, e)
			if fx then GameTooltip:AddLine(fx, 0.6, 1, 0.6, true) end
		end
		local c = cost(slot, e)
		if c then GameTooltip:AddLine(L.RC_X_CA:format(money(c)), 1, 0.82, 0) end
	end
	if extra then extra() end
	GameTooltip:Show()
end

------------------------------------------------------------
-- Lesen: eigener Char direkt, andere ueber Betrachten
------------------------------------------------------------
local function linkParts(link)
	if type(link) ~= "string" or (G.Secret and G.Secret(link)) then return nil end
	local id, e = link:match("item:(%d+):(%d*)")
	e = tonumber(e)
	return tonumber(id), (e and e > 0) and e or nil
end
local function readGear(unit)
	local g = {}
	for slot = 1, 18 do
		local id, e = linkParts(G.Call("GetInventoryItemLink", unit, slot))
		if id then g[slot] = { id, e } end
	end
	return g
end
-- Plaetze, an denen etwas angezogen ist, das noch keinen Link hat (Item noch nicht geladen).
-- Fuer die fehlenden Items wird das Laden gleich angestossen.
local function unloaded(unit, g)
	local n = 0
	for slot = 1, 18 do
		if not g[slot] then
			local id = G.Call("GetInventoryItemID", unit, slot)
			local tex = G.Call("GetInventoryItemTexture", unit, slot)
			if id or tex then
				n = n + 1
				if type(id) == "number" and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
			end
		end
	end
	return n
end
-- Talentbaum mit den meisten Punkten
local function readTree(inspect)
	local best, bestN = nil, 0
	if GetNumTalentTabs and GetTalentTabInfo then
		local ok, tabs = pcall(GetNumTalentTabs, inspect)
		for tab = 1, (ok and tabs or 0) do
			local r = { pcall(GetTalentTabInfo, tab, inspect) }
			local n = (type(r[6]) == "number" and r[6]) or (type(r[4]) == "number" and r[4]) or 0
			if n > bestN then best, bestN = tab, n end
		end
		if best then return best end
	end
	if GetNumTalentTabs and GetTalentInfo then
		local ok, tabs = pcall(GetNumTalentTabs, inspect)
		for tab = 1, (ok and tabs or 0) do
			local okN, n = pcall(GetNumTalents, tab, inspect)
			local sum = 0
			for i = 1, (okN and n or 0) do
				local r = { pcall(GetTalentInfo, tab, i, inspect) }
				if r[1] and type(r[6]) == "number" then sum = sum + r[6] end
			end
			if sum > bestN then best, bestN = tab, sum end
		end
	end
	return best
end
local fullName -- weiter unten, braucht die Gildenliste
-- Zeit vom Server, damit Daten von anderen Spielern vergleichbar sind
local function stamp() return (GetServerTime and GetServerTime()) or time() end
local function maxLevel() return (GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60 end
local function store(name, class, gear, tree, unit)
	local d = db()
	if not d or not name then return end
	local old = d.p[name] or {}
	local lvl = unit and UnitLevel(unit)
	local gu = old.gu
	if unit then gu = fullName(unit) ~= nil end
	d.p[name] = { c = class or old.c, t = stamp(), g = gear, tree = tree or old.tree,
		lvl = (type(lvl) == "number" and lvl > 0) and lvl or old.lvl, gu = gu }
end
-- Einstellungen zum Scannen: nur maximale Stufe, nur Gilde (Standard beides an)
local function onlyMax() local d = db() return not d or d.onlyMax ~= false end
local function onlyGuild() local d = db() return not d or d.onlyGuild ~= false end
-- Name einer Einheit: in der Gilde der volle Name, sonst (wenn erlaubt) der Name aus dem Spiel
local function nameOf(u)
	local n = fullName(u)
	if n then return n end
	if onlyGuild() then return nil end
	return short(G.Call("GetUnitName", u, true) or UnitName(u))
end
local function levelOk(u)
	if not onlyMax() then return true end
	local l = UnitLevel(u)
	return type(l) ~= "number" or l <= 0 or l >= maxLevel()
end
-- gemerkter Eintrag (ausserhalb vom Raid): mit Stufe und Gilde, falls bekannt
-- Stufe und Gilde: die aktuelle Gildenliste geht vor dem gemerkten Wert (Scans ohne Stufe, alte Scans)
local function infoOk(info, name)
	if type(info) ~= "table" then return true end
	local r = name and RC.Roster and RC.Roster()
	local g = r and r[name]
	local lvl = (g and g.lvl) or info.lvl
	if onlyMax() and lvl and lvl < maxLevel() then return false end
	if onlyGuild() and (info.gu == false or (name and RC.InGuild and RC.InGuild(name) == false)) then return false end
	return true
end
local function readSelf()
	local _, cls = UnitClass("player")
	local name = fullName("player") or short((G.RealMe or G.Me)())
	-- Twinks unter der maximalen Stufe gar nicht erst merken
	if not levelOk("player") then
		local d = db()
		if d and name then d.p[name] = nil end
		return
	end
	store(name, cls, readGear("player"), readTree(false), "player")
end
-- Gildenliste: Vorname -> voller Name mit Nachname (Forever), nur wer in der Gilde ist, wird gescannt
local roster, rosterT = {}, -100
local function guildRoster()
	if GetTime() - rosterT < 5 then return roster end
	rosterT = GetTime()
	local n = G.Call("GetNumGuildMembers")
	if type(n) ~= "number" or n == 0 then return roster end
	local r, got = {}, 0
	for i = 1, n do
		local name, _, _, lvl, _, _, _, _, _, _, cls = G.Call("GetGuildRosterInfo", i)
		if type(name) == "string" and not (G.Secret and G.Secret(name)) then
			name = short(name)
			r[name] = { full = name, cls = cls, lvl = type(lvl) == "number" and lvl > 0 and lvl or nil }
			got = got + 1
			local first = name:match("^(%S+)%s")
			if first then
				-- gleicher Vorname zweimal: nur mit passender Klasse eindeutig
				local old = r["\1" .. first]
				if old == nil then r["\1" .. first] = { full = name, cls = cls } else r["\1" .. first] = false end
			end
		end
	end
	roster = r
	-- nur wenn wirklich alle Mitglieder drin sind (auch die offline), darf "nicht in der Gilde" gelten
	RC.rosterFull = got >= n
	return roster
end
-- voller Name einer Einheit, nil wenn nicht in der Gilde
fullName = function(u)
	local r = guildRoster()
	-- zuerst der Name mit Nachnamen direkt vom Spiel, sonst ueber den Vornamen aus der Gildenliste
	local f = short(G.Call("GetUnitName", u, true))
	if f and r[f] then return r[f].full end
	local n = short(UnitName(u))
	if not n then return nil end
	if r[n] then return r[n].full end
	local hit = r["\1" .. n]
	if hit then return hit.full end
	if hit == false then
		local _, cls = UnitClass(u)
		for k, v in pairs(r) do
			if type(v) == "table" and k:sub(1, 1) ~= "\1" and k:match("^(%S+)%s") == n and v.cls == cls then return v.full end
		end
	end
	return nil
end
RC.FullName = fullName
RC.Roster = guildRoster
-- in der Gilde? true, false (sicher nicht) oder nil (Gildenliste nicht vollstaendig)
function RC.InGuild(name)
	local r = guildRoster()
	if not name or not next(r) then return nil end
	if r[name] then return true end
	if RC.rosterFull then return false end
	return nil
end
-- Standard nur im Schlachtzug. Mit der Einstellung "Auch in Gruppen" auch in einer 5er Gruppe,
-- allein dann du selbst und dein Ziel (zum Ausprobieren)
local function partyOk()
	local d = db()
	return d and d.party and true or false
end
local function inRaid()
	if IsInRaid and IsInRaid() then return true end
	return partyOk()
end
local function units()
	local out = {}
	if IsInRaid and IsInRaid() then
		for i = 1, (GetNumGroupMembers() or 0) do out[#out + 1] = "raid" .. i end
	elseif partyOk() and IsInGroup and IsInGroup() then
		out[1] = "player"
		for i = 1, 4 do out[#out + 1] = "party" .. i end
	elseif partyOk() then
		-- allein: du selbst und dein Ziel (wenn es ein Spieler aus der Gilde ist)
		out[1] = "player"
		if UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player") then out[2] = "target" end
	end
	return out
end

local inspecting, force, fails = nil, {}, {}
local running = false
-- ab welchem Rang man den Raid Check sieht (Standard: Offiziere), einstellen koennen nur Offiziere
local function rankSetting()
	local d, b = db(), B()
	local g = b and b.Guild and b.Guild()
	local th = b and b.Threshold and b.Threshold() or 1
	if d and g then
		d.rank = d.rank or {}
		return d.rank[g] or th
	end
	return th
end
local function isOfficer()
	local b = B()
	if not (b and b.MyRank) then return false end
	local r = b.MyRank()
	return r ~= nil and r <= rankSetting()
end
local function inspectNext()
	if not running or not isOfficer() then return end
	if inspecting and GetTime() - inspecting.t < 5 then return end
	if inspecting then
		inspecting = nil
		if T.InspectDone then T.InspectDone("rc") end
	end
	if InCombatLockdown() or not inRaid() then return end
	if InspectFrame and InspectFrame:IsShown() then return end
	local d = db()
	if not d then return end
	local now = time()
	local auto = d.auto ~= false
	for _, u in ipairs(units()) do
		local name = nameOf(u)
		if name and UnitExists(u) and levelOk(u) then
			if UnitIsUnit(u, "player") then
				if force[name] or not d.p[name] or now - d.p[name].t > 60 then
					readSelf()
					force[name] = nil
				end
			else
				local info = d.p[name]
				local stale = force[name] or (auto and (not info or now - info.t > KEEP))
				if stale and UnitIsConnected(u) and UnitIsVisible(u) and CanInspect and CanInspect(u, false)
					and (not CheckInteractDistance or CheckInteractDistance(u, 1)) then
					if T.InspectFree and not T.InspectFree("rc") then return end
					inspecting = { unit = u, name = name, t = GetTime() }
					NotifyInspect(u)
					return
				end
			end
		end
	end
end
function RC.Pending()
	local d, n = db(), 0
	if not d then return 0 end
	for _, u in ipairs(units()) do
		local name = nameOf(u)
		if name and levelOk(u) and (force[name] or not d.p[name]) then n = n + 1 end
	end
	return n
end
function RC.ScanAll()
	for _, u in ipairs(units()) do
		local name = nameOf(u)
		if name and levelOk(u) then force[name], fails[name] = true, nil end
	end
	inspectNext()
	if RC.draw then RC.draw() end
end

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event)
	if event == "INSPECT_READY" then
		local cur = inspecting
		if not cur or cur.reading then return end
		cur.reading = true
		-- Beim ersten Betrachten sind oft noch nicht alle Items geladen, dann fehlen Links.
		-- Darum kurz warten und nochmals lesen, bis alles da ist (hoechstens etwa 3 Sekunden).
		local tries = 0
		local function finish(gear, tree, cls, complete)
			inspecting = nil
			if T.InspectDone then T.InspectDone("rc") end
			if gear and next(gear) then
				store(cur.name, cls, gear, tree, cur.unit)
				-- unvollstaendig: beim naechsten Durchgang nochmals betrachten, aber nicht endlos
				if complete then fails[cur.name] = nil else fails[cur.name] = (fails[cur.name] or 0) + 1 end
				force[cur.name] = (not complete and fails[cur.name] < 3) or nil
			end
			if ClearInspectPlayer then pcall(ClearInspectPlayer) end
			if RC.draw then RC.draw() end
		end
		local function attempt()
			local u = cur.unit
			if inspecting ~= cur or not UnitExists(u) or nameOf(u) ~= cur.name then
				if inspecting == cur then finish() end
				return
			end
			local _, cls = UnitClass(u)
			local okG, gear = pcall(readGear, u)
			if not okG then gear = {} end
			local miss = unloaded(u, gear)
			if miss > 0 and tries < 6 then
				tries = tries + 1
				cur.t = GetTime() -- Sperre fuer den naechsten Spieler verlaengern
				C_Timer.After(0.5, attempt)
				return
			end
			local okT, tree = pcall(readTree, true)
			finish(gear, okT and tree or nil, cls, miss == 0)
		end
		attempt()
	elseif event == "PLAYER_EQUIPMENT_CHANGED" then
		C_Timer.After(1, function()
			readSelf()
			if RC.draw then RC.draw() end
		end)
	elseif event == "GROUP_ROSTER_UPDATE" then
		if RC.draw then RC.draw() end
	end
end)
local ticker
function RC.Enable(on)
	if on and not running then
		running = true
		for _, e in ipairs({ "INSPECT_READY", "PLAYER_EQUIPMENT_CHANGED", "GROUP_ROSTER_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
		ticker = C_Timer.NewTicker(3, function() pcall(inspectNext) end)
		C_Timer.After(3, readSelf)
	elseif not on and running then
		running = false
		ev:UnregisterAllEvents()
		if ticker then ticker:Cancel() ticker = nil end
	end
end

------------------------------------------------------------
-- Abfrage: ein Offizier fragt per Knopf, alle mit Addon (maximale Stufe) schicken ihr Gear an die Gilde, die Offiziere
-- merken es sich. Beim Einloggen holt sich ein Offizier von den anderen, was er nicht hat (nur die letzten 24 Stunden).
-- Wer seit 14 Tagen nicht mehr gescannt wurde, fliegt raus
------------------------------------------------------------
local rcomm
local DAY = 24 * 3600
local function prune()
	local d = db()
	if not d then return end
	local cut = stamp() - 14 * DAY
	for n, info in pairs(d.p) do
		if type(info) ~= "table" or (info.t or 0) < cut then d.p[n] = nil end
	end
	RC.pruneT = GetTime()
end
RC.Prune = prune
local function senderOfficer(sender)
	local b = B()
	local r = b and b.RankOf and b.RankOf(sender)
	return r ~= nil and r <= rankSetting()
end
local function clsIdx(c)
	for i, x in ipairs(CLASSES) do
		if x == c then return i end
	end
	return 0
end
-- ein Spieler in zwei kleinen Nachrichten (Plaetze 1 bis 9 und 10 bis 18), kleine Nachrichten gehen auch im Raid
local function encode(name, info)
	local head = table.concat({ name, clsIdx(info.c), tonumber(info.lvl) or 0, tonumber(info.tree) or 0, G.to36(info.t or 0) }, "~")
	local out = {}
	for part = 1, 2 do
		local sl = {}
		for slot = (part == 1 and 1 or 10), (part == 1 and 9 or 18) do
			local v = info.g and info.g[slot]
			if v and v[1] then sl[#sl + 1] = G.to36(slot) .. "." .. G.to36(v[1]) .. (v[2] and ("." .. G.to36(v[2])) or "") end
		end
		out[part] = head .. "~" .. part .. "~" .. table.concat(sl, ",")
	end
	return out
end
local function decode(payload)
	local name, c, lvl, tree, t, part, list = payload:match("^([^~]+)~(%d+)~(%d+)~(%d+)~(%w+)~([12])~(.*)$")
	if not name or #name > 40 or name:find("[%c|]") then return nil end
	local x = { name = name, c = CLASSES[tonumber(c)], lvl = tonumber(lvl), tree = tonumber(tree), t = G.from36(t), part = tonumber(part), g = {} }
	for piece in list:gmatch("[^,]+") do
		local sl, id, e = piece:match("^(%w+)%.(%w+)%.?(%w*)$")
		sl, id = sl and G.from36(sl), id and G.from36(id)
		if sl and sl >= 1 and sl <= 18 and id and id > 0 then
			local en = e ~= "" and G.from36(e) or nil
			x.g[sl] = { id, (en and en > 0) and en or nil }
		end
	end
	return x
end
-- Gear von einem anderen: nur wenn es neuer ist als unseres, die zweite Haelfte kommt zum selben Eintrag
local function storeRemote(x)
	local d = db()
	if not d then return false end
	local old = d.p[x.name]
	if old and (old.t or 0) > x.t then return false end
	local e = old
	if not (old and old.t == x.t and old.src == "a") then
		e = { c = x.c or (old and old.c), t = x.t, g = {}, src = "a", gu = RC.InGuild(x.name) ~= false,
			tree = (x.tree and x.tree > 0) and x.tree or (old and old.tree),
			lvl = (x.lvl and x.lvl > 0) and x.lvl or (old and old.lvl) }
		d.p[x.name] = e
	end
	for slot = (x.part == 1 and 1 or 10), (x.part == 1 and 9 or 18) do e.g[slot] = x.g[slot] end
	return true
end
-- erst wenn es ruhig ist: nie im Kampf, fuer den Abgleich unter Offizieren auch nicht in Dungeons oder Raids.
-- Wartet hoechstens 30 Minuten, sonst faellt es weg
local function whenQuiet(fn, noInstance, tries)
	tries = tries or 0
	local busy = (InCombatLockdown and InCombatLockdown()) or (noInstance and G.InInstance and G.InInstance())
	if busy then
		if tries < 120 then C_Timer.After(15, function() whenQuiet(fn, noInstance, tries + 1) end) end
		return
	end
	fn()
end
local function sendSelf()
	if not rcomm then return end
	local _, cls = UnitClass("player")
	local okT, tree = pcall(readTree, false)
	local info = { c = cls, lvl = UnitLevel("player"), tree = okT and tree or nil, t = stamp(), g = readGear("player") }
	-- nur wer in der Gilde ist, schickt sein Gear
	local name = fullName("player")
	if not name then return end
	local parts = encode(name, info)
	-- gleiches Gear vor kurzem schon geschickt: nicht nochmal (Zeit und Stand zaehlen dabei nicht)
	local same = table.concat(encode(name, { c = info.c, lvl = info.lvl, tree = info.tree, t = 0, g = info.g }), "#")
	if RC.lastSent and RC.lastSent.h == same and GetTime() - RC.lastSent.t < 1800 then return end
	RC.lastSent = { h = same, t = GetTime() }
	for _, part in ipairs(parts) do rcomm.Send("G", part, "GUILD", true) end
end
local answering = {} -- Offizier, dem wir gleich den Abgleich schicken
local function redrawSoon()
	if RC.drawPend then return end
	RC.drawPend = true
	C_Timer.After(1, function()
		RC.drawPend = nil
		G.Changed()
		if RC.draw then RC.draw() end
		if RC.AskShow then RC.AskShow() end
	end)
end
local function onMsg(kind, payload, sender, chan)
	if kind == "Q" then
		-- ein Offizier fragt: eigenes Gear schicken, nur maximale Stufe, zufaellig verteilt
		if not senderOfficer(sender) or RC.qWait then return end
		local l = UnitLevel("player")
		if type(l) == "number" and l > 0 and l < maxLevel() then return end
		RC.qWait = true
		C_Timer.After(1 + math.random() * 14, function()
			whenQuiet(function()
				RC.qWait = nil
				pcall(sendSelf)
			end)
		end)
	elseif kind == "G" or kind == "D" then
		if not isOfficer() then return end
		local x = decode(payload)
		if not x or x.t > stamp() + 600 then return end
		if kind == "G" then
			-- jeder schickt nur sein eigenes Gear (S9: ganzer Name, nur ueber den Gildenkanal)
			if chan ~= "GUILD" or x.name ~= sender then return end
		else
			if not senderOfficer(sender) or stamp() - x.t > DAY then return end
		end
		if storeRemote(x) then
			if kind == "G" and RC.qGot then RC.qGot[x.name] = true end
			redrawSoon()
		end
	elseif kind == "S" then
		-- ein anderer Offizier ist eingeloggt: was er nicht oder aelter hat, aus den letzten 24 Stunden
		if not isOfficer() or not senderOfficer(sender) then return end
		local have = {}
		for n, t in payload:gmatch("([^~,]+)~(%w+)") do have[n] = G.from36(t) end
		-- nur ein Offizier antwortet: wer zuerst dran ist, meldet sich kurz, die anderen lassen es
		answering[sender] = true
		C_Timer.After(5 + math.random() * 25, function()
			whenQuiet(function()
			if not answering[sender] then return end
			answering[sender] = nil
			local d = db()
			if not d or not rcomm then return end
			rcomm.Send("A", sender, "GUILD", true)
			local cut = stamp() - DAY
			for name, info in pairs(d.p) do
				-- nur Gilde und volle Stufe weitergeben, keine Twinks von ausserhalb
				if type(info) == "table" and info.g and (info.t or 0) > cut and (have[name] or 0) < info.t
					and info.gu ~= false and RC.InGuild(name) ~= false and not (info.lvl and info.lvl < maxLevel()) then
					for _, part in ipairs(encode(name, info)) do rcomm.Send("D", part, "WHISPER", true, sender) end
				end
			end
			end, true)
		end)
	elseif kind == "A" then
		-- ein anderer Offizier antwortet schon
		answering[payload] = nil
	elseif kind == "WQ" then
		-- Offizier im selben Raid fragt nach Waffenbuffs (Oele, Steine, Gifte sieht das Spiel bei anderen nicht)
		if not senderOfficer(sender) or RC.wqWait or not RC.InMyRaid(sender) then return end
		RC.wqWait = true
		C_Timer.After(1 + math.random() * 9, function()
			whenQuiet(function()
				RC.wqWait = nil
				local p = RC.WeaponPayload()
				if p and rcomm then rcomm.Send("W", p, "GUILD", true) end
			end)
		end)
	elseif kind == "W" then
		if not isOfficer() or chan ~= "GUILD" then return end
		local x = RC.WeaponDecode(payload)
		if x and x.name == sender then
			RC.wb[x.name] = x
			if not RC.wDrawPend and RC.draw then
				RC.wDrawPend = true
				C_Timer.After(2, function() RC.wDrawPend = nil RC.draw() end)
			end
		end
	elseif kind == "LS" or kind == "LR" or kind == "LD" or kind == "LT" then
		if RC.LogMsg then RC.LogMsg(kind, payload, sender, chan) end
	end
end
-- Waffenbuffs: Name -> { mh, mhEnd, oh, ohEnd, at } (Zeiten in GetTime), nur im Speicher
RC.wb = RC.wb or {}
function RC.InMyRaid(who)
	for _, u in ipairs(units()) do
		if UnitExists(u) and nameOf(u) == who then return true end
	end
	return false
end
-- eigener Waffenbuff: Verzauberung und Restzeit in Sekunden fuer Haupt und Nebenhand
function RC.ReadWeapon()
	local hm, mms, _, mid, ho, oms, _, oid = G.Call("GetWeaponEnchantInfo")
	local now = GetTime()
	return {
		mh = (hm and tonumber(mid)) or 0, mhEnd = hm and now + (tonumber(mms) or 0) / 1000 or 0,
		oh = (ho and tonumber(oid)) or 0, ohEnd = ho and now + (tonumber(oms) or 0) / 1000 or 0, at = now,
	}
end
function RC.WeaponPayload()
	local name = fullName("player")
	if not name then return nil end
	local w, now = RC.ReadWeapon(), GetTime()
	local function left(e) return math.max(0, math.floor(e - now)) end
	return table.concat({ name, G.to36(w.mh), G.to36(left(w.mhEnd)), G.to36(w.oh), G.to36(left(w.ohEnd)) }, "~")
end
function RC.WeaponDecode(payload)
	local name, mh, ml, oh, ol = payload:match("^([^~]+)~(%w+)~(%w+)~(%w+)~(%w+)$")
	if not name or #name > 40 or name:find("[%c|]") then return nil end
	local now = GetTime()
	mh, ml, oh, ol = G.from36(mh), G.from36(ml), G.from36(oh), G.from36(ol)
	if not (mh and ml and oh and ol) or ml > 86400 or ol > 86400 then return nil end
	return { name = name, mh = mh, mhEnd = now + ml, oh = oh, ohEnd = now + ol, at = now }
end
-- im Buffs Reiter: hoechstens alle 5 Minuten die Leute im Raid fragen
function RC.AskWeapons(force)
	if not rcomm or not isOfficer() or not inRaid() then return false end
	if not force and RC.wqT and GetTime() - RC.wqT < 300 then return false end
	RC.wqT = GetTime()
	rcomm.Send("WQ", "", "GUILD", true)
	return true
end
-- Knopf: alle mit Addon fragen (hoechstens einmal pro Minute)
function RC.AskAll()
	if not rcomm or not isOfficer() then return false end
	if RC.qT and GetTime() - RC.qT < 60 then return false end
	RC.qT, RC.qGot = GetTime(), {}
	rcomm.Send("Q", "", "GUILD", true)
	return true
end
function RC.AskCount()
	local n = 0
	for _ in pairs(RC.qGot or {}) do n = n + 1 end
	return n
end
local cev = CreateFrame("Frame")
cev:RegisterEvent("PLAYER_LOGIN")
cev:SetScript("OnEvent", function()
	if G.NewComm then rcomm = G.NewComm("KeineZeitRC", onMsg, { whisper = true, officer = true }) end
	C_Timer.After(10, prune)
	-- Offizier: bei den anderen Offizieren nachfragen, was in den letzten 24 Stunden dazugekommen ist
	C_Timer.After(45, function() whenQuiet(function()
		if not rcomm or not isOfficer() then return end
		local d = db()
		if not d then return end
		local cut, list = stamp() - DAY, {}
		for name, info in pairs(d.p) do
			if type(info) == "table" and (info.t or 0) > cut then list[#list + 1] = name .. "~" .. G.to36(info.t) end
		end
		rcomm.Send("S", table.concat(list, ","), "GUILD")
	end, true) end)
end)

------------------------------------------------------------
-- Abgleich
------------------------------------------------------------
function RC.PresetFor(name, info)
	local d = db() or { pre = {}, cls = {} }
	local pick = name and d.pre[name]
	if pick == "any" then return nil, "any" end
	if byKey(pick) then return byKey(pick), "one" end
	if info and info.c and info.tree then
		local k = d.cls[info.c .. ":" .. info.tree]
		if k == "any" then return nil, "any" end
		if byKey(k) then return byKey(k), "cls" end
		for _, p in ipairs(presets(info.c)) do
			if p.trees and p.trees[info.tree] then return p, "auto" end
		end
	end
	return nil, "none"
end
local function equipLoc(id)
	local r = { G.Call("C_Item.GetItemInfoInstant", id) }
	if type(r[4]) ~= "string" then r = { G.Call("GetItemInfoInstant", id) } end
	return r[4]
end
local OFF_OK = { INVTYPE_WEAPON = true, INVTYPE_SHIELD = true, INVTYPE_WEAPONOFFHAND = true }
-- Ergebnis: ok, total, state = { [Platz] = "ok"/"miss"/"wrong" }, want = { [Platz] = Verzauberung oder true }
function RC.Check(name, info)
	local res = { ok = 0, total = 0, state = {}, want = {}, miss = {}, wrong = {} }
	if not info or not info.g then return res end
	local g = info.g
	local preset = RC.PresetFor(name, info)
	local want = {}
	res.alt = preset and preset.alt
	if preset then
		for slot, e in pairs(RC.Ench(preset)) do want[slot] = e end
	else
		for _, slot in ipairs(BASE) do want[slot] = true end
		local off = g[17] and equipLoc(g[17][1])
		if off and OFF_OK[off] then want[17] = true end
		if info.c == "HUNTER" and g[18] then want[18] = true end
	end
	for slot, w in pairs(want) do
		-- leerer Platz (zb Nebenhand bei Zweihaender) zaehlt nicht
		if g[slot] then
			res.total = res.total + 1
			res.want[slot] = w
			local e = g[slot][2]
			if not e then
				res.state[slot] = "miss"
				res.miss[#res.miss + 1] = slot
			elseif w ~= true and not fits(preset, slot, e, w) then
				res.state[slot] = "wrong"
				res.wrong[#res.wrong + 1] = slot
			else
				res.state[slot] = "ok"
				res.ok = res.ok + 1
			end
		end
	end
	return res
end

------------------------------------------------------------
-- kleines Menue
------------------------------------------------------------
local menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
menu:SetFrameStrata("FULLSCREEN_DIALOG")
menu:Hide()
G.Skin(menu, "menu")
G.Popup(menu)
menu.btn, menu.heads = {}, {}
local function openMenu(entries)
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
				b = G.MakeButton(menu, 240, 20)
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
	menu:SetSize(256, -y + 4)
	menu:ClearAllPoints()
	local x, cy = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s, cy / s)
	menu:Show()
end
local function presetMenu(name, info, onDone)
	local d = db()
	if not d then return end
	local entries = { { head = true, text = L.RC_FOR_ONE:format(name) } }
	local function add(text, key, active, set)
		entries[#entries + 1] = { text = text, active = active, fn = function()
			set(key)
			if onDone then onDone() end
			if RC.draw then RC.draw() end
		end }
	end
	local cur = d.pre[name]
	local setOne = function(k) d.pre[name] = k end
	add(L.RC_AUTO, nil, cur == nil, setOne)
	add(L.RC_ANY, "any", cur == "any", setOne)
	for _, p in ipairs(presets(info.c)) do add(p.label, p.key, cur == p.key, setOne) end
	if info.c and info.tree then
		local ck = info.c .. ":" .. info.tree
		local curC = d.cls[ck]
		entries[#entries + 1] = { head = true, text = L.RC_FOR_ALL:format(className(info.c), treeName(info.c, info.tree)) }
		local setCls = function(k) d.cls[ck] = k end
		add(L.RC_AUTO, nil, curC == nil, setCls)
		add(L.RC_ANY, "any", curC == "any", setCls)
		for _, p in ipairs(presets(info.c)) do add(p.label, p.key, curC == p.key, setCls) end
	end
	openMenu(entries)
end

------------------------------------------------------------
-- Auswahl einer Verzauberung (Liste mit Suche, ohne Berufe)
------------------------------------------------------------
local picker = CreateFrame("Frame", "KeineZeitRCPick", UIParent, "BackdropTemplate")
picker:SetSize(320, 380)
picker:SetFrameStrata("FULLSCREEN_DIALOG")
picker:SetClampedToScreen(true)
picker:SetMovable(true)
picker:EnableMouse(true)
picker:RegisterForDrag("LeftButton")
picker:SetScript("OnDragStart", picker.StartMoving)
-- einmal verschoben bleibt es dort (bis zum Neuladen)
picker:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	self.moved = true
end)
picker:Hide()
G.Skin(picker, "menu")
G.Popup(picker)
picker.head = picker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
picker.head:SetPoint("TOPLEFT", 10, -8)
local pickSearchBg, pickSearch = G.EditBox(picker, 300, true)
pickSearchBg:SetPoint("TOPLEFT", 10, -28)
local pickArea = CreateFrame("Frame", nil, picker)
pickArea:SetPoint("TOPLEFT", 4, -52)
pickArea:SetPoint("BOTTOMRIGHT", -4, 6)
local pickList = G.MakeList(pickArea, 22)
local pickFilter
local function pickDraw()
	if not picker:IsShown() then return end
	local b = B()
	local all = b and b.EnchantsFor and b.EnchantsFor(picker.slot) or {}
	local rows = { { eff = false, name = L.RC_PICK_NONE } }
	for _, e in ipairs(all) do
		local fx = enchEffect(picker.slot, e.eff)
		if not pickFilter or e.name:lower():find(pickFilter, 1, true) or (fx and fx:lower():find(pickFilter, 1, true)) then rows[#rows + 1] = e end
	end
	if pickSearch.SetPlaceholder then pcall(pickSearch.SetPlaceholder, pickSearch, L.RC_PICK_SEARCH) end
	pickList:Set(#rows, function(r, i)
		local e = rows[i]
		r.hasIcon = false
		local fx = e.eff and enchEffect(picker.slot, e.eff)
		r.text:SetText(e.name .. (fx and ("  |cff9d9d9d(" .. fx .. ")|r") or ""))
		local cur = picker.cur
		if (e.eff or nil) == cur then r.sel:Show() end
		local c = e.eff and cost(picker.slot, e.eff)
		r.right:SetText(c and money(c) or "")
		-- kleines + rechts: als Alternative, zaehlt dann auch gruen
		if picker.onAlt and e.eff and cur and e.eff ~= cur then
			local on = picker.alts and picker.alts[e.eff] and true or false
			if on then r.text:SetText(r.text:GetText() .. "  |cff40ff40" .. L.RC_ALT_TAG .. "|r") end
			r.xb = r.xb or {}
			local b = r.rcAlt
			if not b then
				b = G.MakeButton(r, 20, 18)
				b:SetPoint("RIGHT", -2, 0)
				r.rcAlt = b
				r.xb.rcAlt = b
			end
			b:SetText(on and "-" or "+")
			b:SetActive(on)
			b:SetScript("OnClick", function()
				picker.onAlt(e.eff, not on)
				pickDraw()
			end)
			G.Tip(b, function() return on and L.RC_ALT_DEL or L.RC_ALT_ADD end)
			b:Show()
			r.rightPad = 22
		end
		r:SetScript("OnClick", function()
			picker:Hide()
			if picker.onPick then picker.onPick(e.eff or nil) end
		end)
		r:SetScript("OnEnter", function(self) enchTip(self, picker.slot, e.eff) end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end)
end
pickSearch:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	pickFilter = t ~= "" and t:lower() or nil
	pickDraw()
end)
local function openPicker(slot, cur, onPick, alts, onAlt, anchor)
	picker.slot, picker.cur, picker.onPick, picker.alts, picker.onAlt = slot, cur, onPick, alts, onAlt
	picker.head:SetText(slotName(slot))
	pickSearch:SetText("")
	pickFilter = nil
	if not picker.moved then
		picker:ClearAllPoints()
		if anchor then
			picker:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 10, 0)
		else
			local x, cy = GetCursorPosition()
			local s = UIParent:GetEffectiveScale()
			picker:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s + 10, cy / s)
		end
	end
	picker:Show()
	pickDraw()
	if anchor and not picker.moved then G.Pin(picker) end
end

-- Plaetze, fuer die es ueberhaupt Verzauberungen gibt
local function enchSlots()
	local b, out = B(), {}
	for _, sl in ipairs(SLOTS) do
		if sl ~= 3 and b and b.EnchantsFor and #b.EnchantsFor(sl) > 0 then out[#out + 1] = sl end
	end
	return out
end

------------------------------------------------------------
-- BiS Listen: jedes Feld farbig umrandet (gruen passt, rot nichts geplant oder nicht drauf, gelb Item fehlt noch,
-- orange andere Verzauberung geplant als in der Vorlage)
------------------------------------------------------------
local ORANGE = { 1, 0.55, 0.1 }
local function listPreset(name, class)
	local d = db() or { p = {} }
	local info = d.p and d.p[name] or {}
	local p = RC.PresetFor(name, { c = info.c or class, tree = info.tree })
	if not p and class then p = presets(class)[1] end
	return p
end
function RC.PresetLabel(name, class)
	local p = listPreset(name, class)
	return L.RC_PRESET:format(p and p.label or L.RC_NOPRESET)
end
function RC.ChoosePreset(name, class, onDone)
	local d = db() or { p = {} }
	local info = d.p and d.p[name] or {}
	presetMenu(name, { c = info.c or class, tree = info.tree }, onDone)
end
-- have(id): true/false/nil (unbekannt), enchOn(id, e): true/false oder nil
function RC.ListMarks(name, class, list, have, enchOn)
	local p = listPreset(name, class)
	if not p or not list then return nil end
	local want = RC.Ench(p)
	-- Spieler ohne Addon: Stand vom letzten Scan im Raid Check
	local scan = (db() or { p = {} }).p[name]
	local out = {}
	for _, s in ipairs(SLOTS) do
		local w = want[s]
		if w then
			local id, plan = list.s[s], list.e[s]
			local owned = id and have and have(id)
			local on = id and plan and enchOn and enchOn(id, plan)
			if scan and scan.g then
				local g = scan.g[s]
				if owned == nil and id then owned = g ~= nil and g[1] == id end
				if on == nil and g and g[1] == id then on = g[2] == plan end
			end
			local c, short
			if not id then
				c, short = RED, L.RC_LIST_NOITEM
			elseif not plan then
				c, short = RED, L.RC_LIST_NOPLAN
			elseif not fits(p, s, plan, w) then
				c, short = ORANGE, L.RC_MK_OTHER
			elseif owned == false then
				c, short = YELLOW, L.RC_MK_NOITEM
			elseif on == false then
				c, short = RED, L.RC_MK_NOTON
			else
				c, short = GREEN, L.RC_MK_OK
			end
			out[s] = { c = c, short = short, wantText = L.RC_MK_WANT:format(enchName(s, w)), lines = {
				L.RC_TIP_WANT:format(enchName(s, w)),
				plan and L.RC_LIST_PLAN:format(enchName(s, plan)) or L.RC_LIST_NOPLAN,
				L.RC_PRESET:format(p.label),
			} }
		end
	end
	return out
end

------------------------------------------------------------
-- BiS Listen: geplante Verzauberungen gegen die Vorlage
------------------------------------------------------------
local lc = CreateFrame("Frame", "KeineZeitRCList", UIParent, "BackdropTemplate")
lc:SetSize(460, 460)
lc:SetPoint("CENTER")
lc:Hide()
G.Skin(lc, "menu")
G.Popup(lc)
lc:SetMovable(true)
lc:RegisterForDrag("LeftButton")
lc:SetScript("OnDragStart", lc.StartMoving)
lc:SetScript("OnDragStop", lc.StopMovingOrSizing)
lc.title = lc:CreateFontString(nil, "OVERLAY", "GameFontNormal")
lc.title:SetPoint("TOPLEFT", 12, -10)
local lcClose = G.MakeClose(lc)
lcClose:SetPoint("TOPRIGHT", -4, -4)
lcClose:SetScript("OnClick", function() lc:Hide() end)
local lcPreset = G.MakeButton(lc, 436, 22)
lcPreset:SetPoint("TOPLEFT", 12, -32)
if G.FitText then G.FitText(lcPreset) end
local lcSum = lc:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
lcSum:SetPoint("TOPLEFT", 14, -62)
local lcArea = CreateFrame("Frame", nil, lc)
lcArea:SetPoint("TOPLEFT", 4, -80)
lcArea:SetPoint("BOTTOMRIGHT", -4, 8)
local lcList = G.MakeList(lcArea, 34, true)
function lc.Draw()
	if not lc:IsShown() then return end
	local name, list = lc.name, lc.list or { s = {}, e = {} }
	local info = (db() or { p = {} }).p[name] or { c = lc.class }
	if not info.c then info = { c = lc.class, tree = info.tree } end
	local p = RC.PresetFor(name, info)
	-- ohne Baum: erste Vorlage der Klasse
	if not p and lc.class then p = presets(lc.class)[1] end
	lc.title:SetText(L.RC_LIST_TITLE:format(name or "?"))
	lcPreset:SetText(L.RC_PRESET:format(p and p.label or L.RC_NOPRESET))
	lcPreset:SetScript("OnClick", function() presetMenu(name, { c = lc.class, tree = info.tree }, lc.Draw) end)
	local want = p and RC.Ench(p) or {}
	local slots, ok = {}, 0
	for _, s in ipairs(SLOTS) do
		if want[s] then slots[#slots + 1] = s end
	end
	for _, s in ipairs(slots) do
		if fits(p, s, list.e[s], want[s]) then ok = ok + 1 end
	end
	lcSum:SetText(L.RC_LIST_SUM:format(ok, #slots))
	lcList:Set(#slots, function(r, i)
		local s = slots[i]
		local plan, w = list.e[s], want[s]
		r.hasIcon = false
		r.two = true
		r.text:SetText("|cffffd100" .. slotName(s) .. "|r   " .. L.RC_TIP_WANT:format(enchName(s, w)))
		local c
		if fits(p, s, plan, w) then
			c = GREEN
			r.sub:SetText(L.RC_LIST_PLAN:format(enchName(s, plan)))
		elseif not plan then
			c = RED
			r.sub:SetText(list.s[s] and L.RC_LIST_NOPLAN or L.RC_LIST_NOITEM)
		else
			c = YELLOW
			r.sub:SetText(L.RC_LIST_PLAN:format(enchName(s, plan)))
		end
		r.sub:SetTextColor(c[1], c[2], c[3])
	end)
end
function RC.OpenListCheck(name, class, list)
	lc.name, lc.class, lc.list = name, class, list
	lc:Show()
	lc.Draw()
end

------------------------------------------------------------
-- Seite
------------------------------------------------------------
local state = { mode = "gear", view = nil, filter = nil }
local page = CreateFrame("Frame")
local main = G.Panel(page)
main:SetAllPoints()
local scanBtn = G.MakeButton(main, 92, 24)
scanBtn:SetPoint("TOPLEFT", 10, -10)
if G.FitText then G.FitText(scanBtn) end
G.Tip(scanBtn, function() return L.RC_SCAN_TIP end)
local scanPop = CreateFrame("Frame", nil, main, "BackdropTemplate")
scanPop:SetSize(250, 168)
scanPop:SetPoint("TOPLEFT", scanBtn, "BOTTOMLEFT", 0, -4)
scanPop:SetFrameStrata("DIALOG")
scanPop:Hide()
G.Skin(scanPop, "menu")
G.Popup(scanPop)
local function popCheck(key, y, label, tip)
	local c = T.UI.check(scanPop, function(on)
		local d = db()
		if d then d[key] = on end
		if key ~= "auto" then wipe(force) end
		G.Changed()
		if RC.draw then RC.draw() end
	end)
	c:SetPoint("TOPLEFT", 8, y)
	c.key, c.label = key, label
	if tip then G.Tip(c, function() return L[tip] end) end
	return c
end
local cMax = popCheck("onlyMax", -8, "RC_ONLY_MAX")
local cGuild = popCheck("onlyGuild", -32, "RC_ONLY_GUILD")
local cAuto = popCheck("auto", -56, "RC_AUTO", "RC_AUTO_TIP")
scanPop.oxm = popCheck("oxmShow", -80, "RC_OXM_SHOW", "RC_OXM_SHOW_TIP")
local scanNow = G.MakeButton(scanPop, 230, 22)
scanNow:SetPoint("BOTTOMLEFT", 10, 10)
local askBtn = G.MakeButton(scanPop, 230, 22)
askBtn:SetPoint("BOTTOMLEFT", scanNow, "TOPLEFT", 0, 6)
if G.FitText then G.FitText(askBtn) end
G.Tip(askBtn, function() return L.RC_ASK_TIP end)
function RC.AskShow()
	if not scanPop:IsShown() then return end
	if RC.qT and GetTime() - RC.qT < 120 then
		askBtn:SetText(L.RC_ASK_GOT:format(RC.AskCount()))
	else
		askBtn:SetText(L.RC_ASK)
	end
end
askBtn:SetScript("OnClick", function()
	RC.AskAll()
	RC.AskShow()
end)
scanNow:SetScript("OnClick", function()
	scanPop:Hide()
	RC.ScanAll()
end)
scanPop:SetScript("OnShow", function()
	local d = db() or {}
	for _, c in ipairs({ cMax, cGuild, cAuto }) do
		c.text:SetText(L[c.label])
		c:SetChecked(d[c.key] ~= false)
	end
	-- OXM Daten: nur sichtbar, wenn das lokale Extern Addon eine Aufstellung hat, Standard aus
	scanPop.oxm.text:SetText(L[scanPop.oxm.label])
	scanPop.oxm:SetChecked(d.oxmShow == true)
	local has = type(KeineZeitGuildExtern_OXMRoster) == "table"
	scanPop.oxm:SetShown(has)
	scanPop.oxm.text:SetShown(has)
	scanPop:SetHeight(has and 168 or 144)
	scanNow:SetText(L.RC_SCAN_NOW)
	RC.AskShow()
end)
scanBtn:SetScript("OnClick", function() scanPop:SetShown(not scanPop:IsShown()) end)
local mGear = G.MakeToggle(main, 60, 24)
mGear:SetPoint("LEFT", scanBtn, "RIGHT", 8, 0)
mGear:SetScript("OnClick", function() state.mode = "gear" RC.draw() end)
local mVz = G.MakeToggle(main, 60, 24)
mVz:SetPoint("LEFT", mGear, "RIGHT", 4, 0)
mVz:SetScript("OnClick", function() state.mode = "vz" RC.draw() end)
local edBtn = G.MakeToggle(main, 90, 24)
edBtn:SetPoint("LEFT", mVz, "RIGHT", 4, 0)
edBtn:SetScript("OnClick", function() state.mode = "bisvz" state.view = nil RC.draw() end)
local mBuff = G.MakeToggle(main, 60, 24)
mBuff:SetPoint("LEFT", edBtn, "RIGHT", 4, 0)
mBuff:SetScript("OnClick", function() state.mode = "buff" state.view = nil if RC.BuffScan then RC.BuffScan() end RC.draw() end)
local mLog = G.MakeToggle(main, 70, 24)
mLog:SetPoint("LEFT", mBuff, "RIGHT", 4, 0)
mLog:SetScript("OnClick", function() state.mode = "log" state.view = nil RC.draw() end)
-- Einstellung: auch in Gruppen scannen (Standard nur Schlachtzug)
local cParty = T.UI.check(main, function(on)
	local d = db()
	if d then d.party = on or nil end
	G.Changed()
	if RC.draw then RC.draw() end
end)
-- rechts in der Zeile mit der Zusammenfassung, oben ist neben der Suche zu wenig Platz
cParty.text:ClearAllPoints()
cParty.text:SetPoint("TOPRIGHT", main, "TOPRIGHT", -12, -45)
cParty:SetPoint("RIGHT", cParty.text, "LEFT", -2, 0)
G.Tip(cParty, function() return L.RC_PARTY_TIP end)
-- Suche: das Feld wird beim Neuzeichnen nie versteckt, damit es den Cursor behaelt
local searchBg, search = G.EditBox(main, 140, true)
searchBg:SetPoint("TOPRIGHT", -10, -12)
search:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	state.filter = t ~= "" and t:lower() or nil
	if RC.draw then RC.draw() end
end)
-- VZ Uebersicht: sortieren, nur offene, guenstige VZ bis x Gold, Text zum Schicken
local fBtn = G.MakeButton(main, 60, 24)
fBtn:SetPoint("LEFT", mLog, "RIGHT", 8, 0)
G.Tip(fBtn, function() return L.RC_F_TIP end)
local fPop = CreateFrame("Frame", nil, main, "BackdropTemplate")
fPop:SetSize(284, 150)
fPop:SetPoint("TOPRIGHT", fBtn, "BOTTOMRIGHT", 0, -4)
fPop:SetFrameStrata("DIALOG")
fPop:Hide()
G.Skin(fPop, "menu")
G.Popup(fPop)
fPop.head = fPop:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
fPop.head:SetPoint("TOPLEFT", 10, -10)
local fExp
do -- F6: eigener Block, spart lokale Namen
local function fChanged()
	G.Changed()
	if RC.draw then RC.draw() end
	if fPop:IsShown() then fPop:GetScript("OnShow")(fPop) end
end
local function fSet(k, v)
	local d = db()
	if d then d.vzf[k] = v end
	fChanged()
end
local fSort = {}
for i, k in ipairs({ "open", "cost", "name", "class" }) do
	local b = G.MakeToggle(fPop, 63, 20)
	b:SetPoint("TOPLEFT", 10 + (i - 1) * 66, -26)
	b:SetScript("OnClick", function() fSet("sort", k) end)
	b.key = k
	fSort[i] = b
end
local fOpen = T.UI.check(fPop, function(on) fSet("open", on or nil) end)
fOpen:SetPoint("TOPLEFT", 8, -52)
local fCheap = T.UI.check(fPop, function(on) fSet("cheap", on or nil) end)
fCheap:SetPoint("TOPLEFT", 8, -78)
G.Tip(fCheap, function() return L.RC_F_CHEAP_TIP end)
local fMaxBg, fMax = G.EditBox(fPop, 50)
fMaxBg:SetPoint("LEFT", fCheap.text, "RIGHT", 6, 0)
fMax:SetMaxLetters(5)
pcall(fMax.SetNumeric, fMax, true)
local fG = fPop:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
fG:SetPoint("LEFT", fMaxBg, "RIGHT", 4, 0)
fG:SetText("g")
fMax:HookScript("OnTextChanged", function(self, user)
	if not user then return end
	local n, d = tonumber(self:GetText()), db()
	if d and n and n > 0 then
		d.vzf.max = n
		G.Changed()
		if RC.draw then RC.draw() end
	end
end)
fExp = G.MakeButton(fPop, 264, 22)
fExp:SetPoint("BOTTOMLEFT", 10, 10)
fPop:SetScript("OnShow", function()
	local d = db()
	local f = d and d.vzf or {}
	fPop.head:SetText(L.RC_F_SORT)
	for _, b in ipairs(fSort) do
		b:SetText(L["RC_F_S_" .. b.key])
		b:SetActive((f.sort or "open") == b.key)
	end
	fOpen.text:SetText(L.RC_F_OPEN)
	fOpen:SetChecked(f.open and true or false)
	fCheap.text:SetText(L.RC_F_CHEAP)
	fCheap:SetChecked(f.cheap and true or false)
	if not fMax:HasFocus() then fMax:SetText(tostring(f.max or 10)) end
	fExp:SetText(L.RC_F_EXPORT)
end)
fBtn:SetScript("OnClick", function() fPop:SetShown(not fPop:IsShown()) end)
end -- Filter
-- Fenster mit Text zum Kopieren
local showText
do -- F6: eigener Block, spart lokale Namen
local ex = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
ex:SetSize(600, 380)
ex:SetPoint("CENTER")
ex:SetFrameStrata("DIALOG")
ex:Hide()
G.Skin(ex, "menu")
G.Popup(ex)
ex.title = ex:CreateFontString(nil, "OVERLAY", "GameFontNormal")
ex.title:SetPoint("TOPLEFT", 12, -10)
local exClose = G.MakeClose(ex)
exClose:SetPoint("TOPRIGHT", -4, -4)
exClose:SetScript("OnClick", function() ex:Hide() end)
ex.hint = ex:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ex.hint:SetPoint("BOTTOMLEFT", 12, 10)
local exScroll = CreateFrame("ScrollFrame", nil, ex, "UIPanelScrollFrameTemplate")
exScroll:SetPoint("TOPLEFT", 12, -32)
exScroll:SetPoint("BOTTOMRIGHT", -32, 30)
local exBox = CreateFrame("EditBox", nil, exScroll)
exBox:SetMultiLine(true)
exBox:SetAutoFocus(false)
exBox:SetFontObject(ChatFontNormal)
exBox:SetWidth(540)
exBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
exScroll:SetScrollChild(exBox)
function showText(lines, title, hint, sep)
	ex.title:SetText(title or L.RC_X_TITLE)
	ex.hint:SetText(hint or L.RC_X_HINT)
	exBox:SetText(#lines > 0 and table.concat(lines, sep or "\n\n") or L.RC_X_EMPTY)
	ex:Show()
	exBox:SetFocus()
	exBox:HighlightText()
end
RC.ShowText = showText
end -- Text zum Kopieren
local backBtn = G.MakeButton(main, 120, 24)
backBtn:SetPoint("TOPLEFT", 10, -10)
backBtn:SetScript("OnClick", function() state.view = nil RC.draw() end)
backBtn:Hide()
local vPreset = G.MakeButton(main, 300, 24)
vPreset:SetPoint("LEFT", backBtn, "RIGHT", 12, 0)
if G.FitText then G.FitText(vPreset) end
vPreset:Hide()
local sum = main:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
sum:SetPoint("TOPLEFT", 12, -44)
sum:SetPoint("RIGHT", cParty, "LEFT", -10, 0)
sum:SetJustifyH("LEFT")
local listArea = CreateFrame("Frame", nil, main)
listArea:SetPoint("TOPLEFT", 6, -64)
listArea:SetPoint("BOTTOMRIGHT", -6, 44)
local list = G.MakeList(listArea, 30)
local doll
-- Liste leeren: unten rechts, oben ist bei kleinem Fenster kein Platz
local clearBtn = G.MakeButton(main, 110, 22)
clearBtn:SetPoint("BOTTOMRIGHT", -10, 10)
clearBtn:SetScript("OnClick", function()
	G.Ask(L.RC_CLEAR_ASK, function()
		local d = db()
		if d then wipe(d.p) end
		G.Changed()
		if RC.draw then RC.draw() end
	end)
end)
G.Tip(clearBtn, function() return L.RC_CLEAR_TIP end)
local foot = main:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot:SetPoint("BOTTOMLEFT", 10, 10)
foot:SetPoint("RIGHT", clearBtn, "LEFT", -10, 0)
foot:SetJustifyH("LEFT")

------------------------------------------------------------
-- Reiter BiS VZ: links alle Klassen mit +, darunter die eigenen Listen, rechts die Plaetze und fuer welche Skillung
------------------------------------------------------------
local ep = CreateFrame("Frame", nil, main)
ep:SetPoint("TOPLEFT", 6, -42)
ep:SetPoint("BOTTOMRIGHT", -6, 36)
ep:Hide()
local epLeft = CreateFrame("Frame", nil, ep)
epLeft:SetPoint("TOPLEFT")
epLeft:SetPoint("BOTTOMLEFT")
epLeft:SetWidth(280)
local epList = G.MakeList(epLeft, 22)
local epHead = ep:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
epHead:SetPoint("TOPLEFT", epLeft, "TOPRIGHT", 14, -4)
epHead:SetPoint("RIGHT", -10, 0)
epHead:SetJustifyH("LEFT")
local epMake = G.MakeButton(ep, 110, 22)
epMake:SetPoint("TOPLEFT", epLeft, "TOPRIGHT", 14, -30)
local epDel = G.MakeButton(ep, 90, 22)
epDel:SetPoint("LEFT", epMake, "RIGHT", 6, 0)
local epImp = G.MakeButton(ep, 90, 22)
epImp:SetPoint("LEFT", epDel, "RIGHT", 6, 0)
local epNote = ep:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
epNote:SetPoint("TOPLEFT", epMake, "BOTTOMLEFT", 0, -10)
local epTree = {}
local epArea = CreateFrame("Frame", nil, ep)
epArea:SetPoint("TOPLEFT", epLeft, "TOPRIGHT", 8, -100)
epArea:SetPoint("BOTTOMRIGHT", 0, 28)
local epRows = G.MakeList(epArea, 26)
local epCost = ep:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
epCost:SetPoint("BOTTOMLEFT", epLeft, "BOTTOMRIGHT", 14, 6)
epCost:SetPoint("RIGHT", -10, 0)
epCost:SetJustifyH("LEFT")
local esel = { key = nil }
-- Name einer Liste: Fenster mit Eingabe, fuer neu und umbenennen
local function askName(title, default, fn)
	G.Ask(title, function(t) if t and t ~= "" then fn(t) end end, { edit = true, default = default, max = 40, yes = OKAY, no = CANCEL })
end
local function listDel()
		local d = db()
		local k = esel.key
		if not d or not k then return end
		d.own[k] = nil
		for n, v in pairs(d.pre) do if v == k then d.pre[n] = nil end end
		for n, v in pairs(d.cls) do if v == k then d.cls[n] = nil end end
		esel.key = nil
		G.Changed()
		if RC.draw then RC.draw() end
end
local function newList(cls)
	askName(L.RC_ED_NEWNAME:format(className(cls)), className(cls), function(name)
		local d = db()
		if not d then return end
		d.ownN = (d.ownN or 0) + 1
		local k = "o" .. d.ownN .. "_" .. time()
		d.own[k] = { key = k, cls = cls, label = name, trees = {}, e = {} }
		esel.key = k
		G.Changed()
		if RC.draw then RC.draw() end
	end)
end
for i = 1, 3 do
	local c = T.UI.check(ep, function(on)
		local p = byKey(esel.key)
		if not p then return end
		p.trees = p.trees or {}
		-- ein Baum gilt nur fuer eine Liste der Klasse
		if on then
			for _, o in ipairs(presets(p.cls)) do
				if o ~= p and o.trees then o.trees[i] = nil end
			end
		end
		p.trees[i] = on or nil
		G.Changed()
		if RC.draw then RC.draw() end
	end)
	-- nebeneinander, jeder Haken hinter dem Text vom vorigen
	if i == 1 then
		c:SetPoint("TOPLEFT", epLeft, "TOPRIGHT", 12, -76)
	else
		c:SetPoint("LEFT", epTree[i - 1].text, "RIGHT", 14, 0)
	end
	G.Tip(c, function() return L.RC_ED_TREE_TIP end)
	epTree[i] = c
end
-- Import von WowSims: Export als JSON, nur die Verzauberungen werden genommen, Gear ist egal
local imp
do -- F6: eigener Block, spart lokale Namen
local WS_ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
function RC.ParseWS(text)
	if type(text) ~= "string" then return nil end
	local from = text:find('"equipment"', 1, true) or 1
	local _, open = text:find('"items"%s*:%s*%[', from)
	if not open then return nil end
	local e, n, depth, start, inStr, esc = {}, 0, 0, nil, false, false
	for i = open + 1, #text do
		local ch = text:sub(i, i)
		if inStr then
			if esc then esc = false
			elseif ch == "\\" then esc = true
			elseif ch == '"' then inStr = false end
		elseif ch == '"' then
			inStr = true
		elseif ch == "{" then
			depth = depth + 1
			if depth == 1 then start = i end
		elseif ch == "}" then
			depth = depth - 1
			if depth == 0 and start then
				n = n + 1
				local slot = WS_ORDER[n]
				local v = tonumber(text:sub(start, i):match('"enchant"%s*:%s*(%d+)'))
				if slot and slot ~= 3 and v and v > 0 then e[slot] = v end
				start = nil
			end
		elseif ch == "]" and depth == 0 then
			break
		end
	end
	if n == 0 then return nil end
	return e
end
imp = CreateFrame("Frame", nil, ep, "BackdropTemplate")
imp:SetSize(440, 300)
imp:SetPoint("TOPLEFT", epImp, "BOTTOMLEFT", 0, -4)
imp:SetFrameStrata("DIALOG")
imp:Hide()
G.Skin(imp, "menu")
G.Popup(imp)
imp.head = imp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
imp.head:SetPoint("TOPLEFT", 10, -8)
imp.tip = imp:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
imp.tip:SetPoint("TOPLEFT", 10, -26)
imp.tip:SetPoint("RIGHT", -10, 0)
imp.tip:SetJustifyH("LEFT")
local impFrame = G.Panel(imp, "edit")
impFrame:SetPoint("TOPLEFT", 8, -58)
impFrame:SetPoint("BOTTOMRIGHT", -8, 56)
local impScroll = CreateFrame("ScrollFrame", nil, impFrame, "UIPanelScrollFrameTemplate")
impScroll:SetPoint("TOPLEFT", 6, -6)
impScroll:SetPoint("BOTTOMRIGHT", -28, 6)
local impEdit = CreateFrame("EditBox", nil, impScroll)
impEdit:SetMultiLine(true)
impEdit:SetAutoFocus(false)
impEdit:SetFontObject("ChatFontSmall")
impEdit:SetWidth(380)
impEdit:SetScript("OnEscapePressed", function(self)
	self:ClearFocus()
	imp:Hide()
end)
impScroll:SetScrollChild(impEdit)
impFrame:EnableMouse(true)
impFrame:SetScript("OnMouseDown", function() impEdit:SetFocus() end)
imp.status = imp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
imp.status:SetPoint("BOTTOMLEFT", 10, 36)
imp.status:SetPoint("RIGHT", -10, 0)
imp.status:SetJustifyH("LEFT")
local impOk = G.MakeButton(imp, 130, 22)
impOk:SetPoint("BOTTOMLEFT", 8, 8)
local impClose = G.MakeButton(imp, 90, 22)
impClose:SetPoint("BOTTOMRIGHT", -8, 8)
impClose:SetScript("OnClick", function() imp:Hide() end)
impOk:SetScript("OnClick", function()
	local p = byKey(esel.key)
	if not p then return end
	local e = RC.ParseWS(impEdit:GetText())
	if not e or not next(e) then
		imp.status:SetText("|cffff6060" .. L.RC_IMP_BAD .. "|r")
		return
	end
	local n = 0
	for _ in pairs(e) do n = n + 1 end
	p.e = e
	G.Changed()
	imp.status:SetText(L.RC_IMP_OK:format(n, p.label))
	impEdit:SetText("")
	if RC.draw then RC.draw() end
end)
imp:SetScript("OnShow", function()
	imp.head:SetText(L.RC_IMP_HEAD)
	imp.tip:SetText(L.RC_IMP_TIP)
	imp.status:SetText("")
	impOk:SetText(L.RC_IMP_OKBTN)
	impClose:SetText(CLOSE or "Schliessen")
	impEdit:SetText("")
	impEdit:SetFocus()
end)
epImp:SetScript("OnClick", function() imp:SetShown(not imp:IsShown()) end)
G.Tip(epImp, function() return L.RC_IMP_BTN_TIP end)
end -- Import

local function epDraw()
	local d = db()
	if not d then return end
	-- links: alle Klassen mit + , darunter die eigenen Listen
	local rows = {}
	local order = {}
	for _, c in ipairs(CLASSES) do order[#order + 1] = c end
	table.sort(order, function(a, b) return className(a) < className(b) end)
	for _, cls in ipairs(order) do
		rows[#rows + 1] = { head = true, cls = cls }
		for _, p in ipairs(presets(cls)) do rows[#rows + 1] = { p = p } end
	end
	epList:Set(#rows, function(r, i)
		local e = rows[i]
		r.hasIcon = false
		if e.head then
			r.indent = 6
			r.text:SetText(className(e.cls))
			r.text:SetTextColor(classColor(e.cls))
			r.xb = r.xb or {}
			local b = r.rcAdd
			if not b then
				b = G.MakeButton(r, 24, 18)
				b:SetPoint("RIGHT", -6, 0)
				b:SetText("+")
				r.rcAdd = b
				r.xb.rcAdd = b
			end
			b:SetScript("OnClick", function() newList(e.cls) end)
			G.Tip(b, function() return L.RC_ED_ADD_TIP:format(className(e.cls)) end)
			b:Show()
			r:SetScript("OnClick", function() newList(e.cls) end)
			return
		end
		r.indent = 18
		if esel.key == e.p.key then r.sel:Show() end
		local tr = {}
		for t = 1, 3 do if e.p.trees and e.p.trees[t] then tr[#tr + 1] = treeName(e.p.cls, t) end end
		r.text:SetText(e.p.label .. (#tr > 0 and ("  |cff808080(" .. table.concat(tr, ", ") .. ")|r") or ""))
		r.text:SetTextColor(0.9, 0.9, 0.9)
		r:SetScript("OnClick", function()
			esel.key = e.p.key
			RC.draw()
		end)
	end)
	local p = byKey(esel.key)
	epRows:Shown(p ~= nil)
	epMake:SetShown(p ~= nil)
	epDel:SetShown(p ~= nil)
	epImp:SetShown(p ~= nil)
	if not p then imp:Hide() end
	epNote:SetShown(p ~= nil)
	for _, c in ipairs(epTree) do
		c:SetShown(p ~= nil)
		c.text:SetShown(p ~= nil)
	end
	if not p then
		epHead:SetText(L.RC_ED_PICK)
		epCost:SetText("")
		return
	end
	epHead:SetText((G.ClassHex and G.ClassHex(p.cls) or "") .. className(p.cls) .. "|r  " .. p.label)
	epMake:SetText(L.RC_ED_RENAME)
	epMake:SetScript("OnClick", function()
		askName(L.RC_ED_RENAME, p.label, function(name)
			p.label = name
			G.Changed()
			RC.draw()
		end)
	end)
	epDel:SetText(L.RC_ED_DELETE)
	epImp:SetText(L.RC_IMP_BTN)
	epDel:SetScript("OnClick", function() G.Ask(L.RC_ED_DEL_ASK:format(p.label), listDel) end)
	epNote:SetText(L.RC_ED_AUTO)
	for t, c in ipairs(epTree) do
		c.text:SetText(treeName(p.cls, t))
		c:SetChecked(p.trees and p.trees[t] and true or false)
	end
	local cur = p.e
	local slots = enchSlots()
	local total, skip = 0, {}
	for _, sl in ipairs(slots) do
		if cur[sl] then
			local c = cost(sl, cur[sl])
			if c then total = total + c else skip[#skip + 1] = slotName(sl) end
		end
	end
	local txt = L.RC_ED_COST:format(money(total))
	if #skip > 0 then txt = txt .. "   |cff808080" .. L.RC_ED_NOPRICE:format(table.concat(skip, ", ")) .. "|r" end
	epCost:SetText(txt)
	epRows:Set(#slots, function(r, i)
		local sl = slots[i]
		local e = cur[sl]
		r.hasIcon = false
		local alts = {}
		for a in pairs(p.alt and p.alt[sl] or {}) do alts[#alts + 1] = plainEnch(sl, a) end
		table.sort(alts)
		local altTxt = #alts > 0 and ("  |cff40ff40" .. L.RC_ALT_OR:format(table.concat(alts, ", ")) .. "|r") or ""
		r.text:SetText("|cffffd100" .. slotName(sl) .. ":|r  " .. (e and enchName(sl, e) or ("|cff808080" .. L.RC_ED_NONE .. "|r")) .. altTxt)
		r.text:SetTextColor(1, 1, 1)
		local c = e and cost(sl, e)
		r.right:SetText(c and money(c) or "")
		r:SetScript("OnEnter", function(self)
			enchTip(self, sl, e, function()
				for _, a in ipairs(alts) do GameTooltip:AddLine(L.RC_ALT_OR:format(a), 0.25, 1, 0.25) end
				GameTooltip:AddLine(L.RC_ED_CLICK, 0.5, 0.8, 1)
			end)
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnClick", function()
			openPicker(sl, e, function(eff)
				cur[sl] = eff or nil
				local a = p.alt and p.alt[sl]
				if a then
					if not eff then p.alt[sl] = nil else a[eff] = nil end
				end
				G.Changed()
				RC.draw()
			end, p.alt and p.alt[sl], function(eff, on)
				p.alt = p.alt or {}
				p.alt[sl] = p.alt[sl] or {}
				p.alt[sl][eff] = on or nil
				if not next(p.alt[sl]) then p.alt[sl] = nil end
				picker.alts = p.alt[sl]
				G.Changed()
				RC.draw()
			end, epImp)
		end)
	end)
end

local function ago(t)
	local s = stamp() - (t or 0)
	if s < 3600 then return math.floor(s / 60) .. " min" end
	if s < 86400 then return math.floor(s / 3600) .. " h" end
	return math.floor(s / 86400) .. " d"
end
local function itemIcon(id)
	return G.Call("C_Item.GetItemIconByID", id) or 134400
end
local function qColor(id)
	local q = G.Call("C_Item.GetItemQualityByID", id)
	local c = type(q) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c then return c.r, c.g, c.b end
	return 0.4, 0.4, 0.4
end
-- kleine Symbole in einer Zeile (in r.xb, damit sie bei anderen Zeilen von selbst weg sind)
local ICON, GAP, NAME_W = 20, 2, 120
local function rowIcon(r, i, x)
	r.rc = r.rc or {}
	local b = r.rc[i]
	if not b then
		b = CreateFrame("Button", nil, r)
		b:SetSize(ICON, ICON)
		b.bg = b:CreateTexture(nil, "BACKGROUND")
		b.bg:SetAllPoints()
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 2, -2)
		b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		b.cost = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		b.cost:SetPoint("LEFT", b, "RIGHT", 3, 0)
		r.rc[i] = b
		r.xb = r.xb or {}
		r.xb["rc" .. i] = b
	end
	b:ClearAllPoints()
	b:SetPoint("LEFT", r, "LEFT", NAME_W + (x or (i - 1) * (ICON + GAP)), 0)
	b.cost:SetText("")
	b:SetAlpha(1)
	return b
end
local function iconTip(b, slot, item, have, want)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if item then
			pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. item .. ":" .. (have or 0))
		else
			GameTooltip:AddLine(slotName(slot), 1, 0.82, 0)
		end
		if want ~= nil then
			GameTooltip:AddLine(" ")
			if not have then
				GameTooltip:AddLine(slotName(slot) .. ": " .. L.RC_TIP_NONE, RED[1], RED[2], RED[3])
			else
				local ok = want == true or have == want
				local c = ok and GREEN or YELLOW
				GameTooltip:AddLine(slotName(slot) .. ": " .. enchName(slot, have), c[1], c[2], c[3])
			end
			if want ~= true then GameTooltip:AddLine(L.RC_TIP_WANT:format(enchName(slot, want)), 0.8, 0.8, 0.8) end
		end
		GameTooltip:Show()
	end)
end

-- offene VZ eines Spielers (rot und gelb) mit fester Vorgabe aus der Liste, mit Preis
local function openList(info, res)
	local out, sum = {}, 0
	for _, slot in ipairs(SLOTS) do
		local st, w = res.state[slot], res.want[slot]
		if (st == "miss" or st == "wrong") and w and w ~= true then
			local g = info.g and info.g[slot]
			local c = cost(slot, w)
			-- Alternativen der Liste mit Preis, guenstigste zuerst
			local alts = {}
			for a in pairs(res.alt and res.alt[slot] or {}) do
				if a ~= w then alts[#alts + 1] = { e = a, c = cost(slot, a) } end
			end
			table.sort(alts, function(x, y) return (x.c or math.huge) < (y.c or math.huge) end)
			out[#out + 1] = { slot = slot, want = w, have = g and g[2], item = g and g[1], st = st, c = c, alts = alts }
			if c then sum = sum + c end
		end
	end
	return out, sum
end
local function gold(c)
	if c >= 10000 then return math.floor(c / 10000 + 0.5) .. "g" end
	return math.max(1, math.floor(c / 100 + 0.5)) .. "s"
end
-- Block pro Spieler: Name, dann eine Zeile pro Gegenstand (einzeln zum Fluestern), zum Schluss die Summe
local function textLine(name, info, res, maxC)
	local parts, sum = { name }, 0
	for _, it in ipairs((openList(info, res))) do
		if not maxC or (it.c and it.c <= maxC) then
			local t = slotName(it.slot) .. ": " .. plainEnch(it.slot, it.want)
			if it.have then t = t .. L.RC_X_INSTEAD:format(plainEnch(it.slot, it.have)) end
			if it.c then
				t = t .. " (" .. L.RC_X_CA:format(gold(it.c)) .. ")"
				sum = sum + it.c
			end
			for _, a in ipairs(it.alts or {}) do
				t = t .. ", " .. L.RC_ALT_OR:format(plainEnch(it.slot, a.e)) .. (a.c and (" (" .. L.RC_X_CA:format(gold(a.c)) .. ")") or "")
			end
			parts[#parts + 1] = t
		end
	end
	if not maxC then
		for _, slot in ipairs(res.miss) do
			if res.want[slot] == true then parts[#parts + 1] = slotName(slot) .. ": " .. L.RC_X_NONE end
		end
	end
	if #parts == 1 then return nil end
	if sum > 0 then parts[#parts + 1] = L.RC_X_SUM:format(gold(sum)) end
	return table.concat(parts, "\n")
end
local function maxCost()
	local d = db()
	local f = d and d.vzf or {}
	return f.cheap and (tonumber(f.max) or 10) * 10000 or nil
end
local function rowMenu(name, info)
	local entries = { { head = true, text = name } }
	entries[#entries + 1] = { text = L.RC_CHOOSE, fn = function() presetMenu(name, info) end }
	if info and info.g then
		entries[#entries + 1] = { text = L.RC_M_TEXT, fn = function()
			local line = textLine(name, info, RC.Check(name, info), maxCost())
			showText(line and { line } or {})
		end }
	end
	openMenu(entries)
end

local function drawPlayer(name)
	local d = db()
	-- gescannt oder Gear aus OXM, das neuere
	local info = d and (RC.BestInfo and RC.BestInfo(name) or d.p[name])
	if not info then state.view = nil return false end
	list:Shown(false)
	sum:SetText("")
	if not doll then
		local b = B()
		if b and b.MakeDoll then
			doll = b.MakeDoll(main)
			doll:SetPoint("TOPLEFT", 10, -44)
			doll:SetPoint("BOTTOMRIGHT", -10, 40)
		end
	end
	if not doll then return true end
	doll:Show()
	local res = RC.Check(name, info)
	local p, how = RC.PresetFor(name, info)
	vPreset:SetText(L.RC_PRESET:format(p and p.label or (how == "any" and L.RC_ANY or L.RC_NOPRESET)))
	vPreset:SetScript("OnClick", function() presetMenu(name, info) end)
	local l = { s = {}, e = {} }
	local actual = {}
	for slot, v in pairs(info.g or {}) do
		l.s[slot] = v[1]
		actual[v[1]] = v[2]
		local w = res.want[slot]
		-- "nur etwas drauf": 0 heisst gewuenscht, aber unbekannt welche
		if w and w ~= true then l.e[slot] = w elseif w == true then l.e[slot] = v[2] or 0 end
	end
	doll.Set({
		list = l, have = function() return true end, who = name, class = info.c,
		title = (G.ClassHex and G.ClassHex(info.c) or "") .. name .. "|r",
		enchOk = function(id, e) return actual[id] ~= nil and (e == 0 or actual[id] == e) end,
	})
	-- unter dem Namen: Klasse und Skillung (aus den Talenten beim Scannen oder aus OXM)
	if doll.title then
		if not doll.rcSpec then
			doll.rcSpec = doll.title:GetParent():CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			doll.rcSpec:SetPoint("TOP", doll.title, "BOTTOM", 0, -3)
		end
		local tn = info.tree and treeName(info.c, info.tree)
		doll.rcSpec:SetText("|cffb0b0b0" .. className(info.c) .. ", " .. (tn or L.RC_SPEC_UNKNOWN) .. "|r")
		doll.rcSpec:Show()
		-- darunter die Stufe: aktuelle Gildenliste, sonst gemerkt
		if not doll.rcLvl then
			doll.rcLvl = doll.title:GetParent():CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			doll.rcLvl:SetPoint("TOP", doll.rcSpec, "BOTTOM", 0, -2)
		end
		local r = RC.Roster and RC.Roster()
		local lvl = (r and r[name] and r[name].lvl) or info.lvl
		doll.rcLvl:SetText("|cffb0b0b0" .. (lvl and L.RC_LEVEL:format(lvl) or L.RC_LEVEL_UNKNOWN) .. "|r")
		doll.rcLvl:Show()
	end
	foot:SetText(L.RC_AGO:format(ago(info.t)))
	return true
end

local function draw()
	if not page:IsVisible() then return end
	local d = db()
	if not d then return end
	if not RC.pruneT or GetTime() - RC.pruneT > 3600 then prune() end
	local pend = running and RC.Pending() or 0
	scanBtn:SetText(pend > 0 and L.RC_SCANNING:format(pend) or L.RC_SCAN)
	mGear:SetText(L.RC_GEAR)
	mVz:SetText(L.RC_VZ)
	mGear:SetActive(state.mode == "gear")
	mVz:SetActive(state.mode == "vz")
	edBtn:SetActive(state.mode == "bisvz")
	edBtn:SetText(L.RC_EDIT_BTN)
	backBtn:SetText(L.RC_BACK)
	if search.SetPlaceholder then pcall(search.SetPlaceholder, search, L.RC_SEARCH) end
	-- Ansicht eines Spielers
	local inView = state.view and drawPlayer(state.view)
	cParty.text:SetText(L.RC_PARTY)
	cParty:SetChecked(d.party and true or false)
	for _, f in ipairs({ scanBtn, mGear, mVz, edBtn, mBuff, mLog }) do f:SetShown(not inView) end
	mBuff:SetText(L.RC_BUFFS)
	mBuff:SetActive(state.mode == "buff")
	mLog:SetText(L.RC_LOG)
	mLog:SetActive(state.mode == "log")
	if RC.LogWidgets then RC.LogWidgets(not inView and state.mode == "log") end
	if RC.BuffPickBtn then RC.BuffPickBtn:SetShown(not inView and state.mode == "buff") end
	clearBtn:SetText(L.RC_CLEAR)
	clearBtn:SetShown(not inView and state.mode ~= "bisvz" and state.mode ~= "buff" and state.mode ~= "log")
	local showParty = not inView and state.mode ~= "bisvz" and state.mode ~= "buff" and state.mode ~= "log"
	cParty:SetShown(showParty)
	cParty.text:SetShown(showParty)
	backBtn:SetShown(inView and true or false)
	vPreset:SetShown(inView and true or false)
	local vzMode = not inView and state.mode == "vz"
	fBtn:SetText(L.RC_F_BTN)
	fBtn:SetShown(vzMode)
	if not vzMode then fPop:Hide() end
	if inView then
		ep:Hide()
		return
	end
	if doll then doll:Hide() end
	if state.mode == "bisvz" then
		list:Shown(false)
		sum:SetText("")
		ep:Show()
		epDraw()
		foot:SetText(L.RC_ED_FOOT)
		return
	end
	ep:Hide()
	list:Shown(true)
	if state.mode == "buff" and RC.DrawBuffs then
		RC.DrawBuffs(list, sum, foot)
		return
	end
	if state.mode == "log" and RC.DrawLog then
		RC.DrawLog(list, sum, foot)
		return
	end
	foot:SetText(next(d.own) and L.RC_FOOT or L.RC_NODATA)
	local f = d.vzf
	local maxC = vzMode and maxCost() or nil
	-- wer: aktuelle Gruppe, sonst alle gemerkten
	local rows, inGroup = {}, inRaid()
	if inGroup then
		for _, u in ipairs(units()) do
			local name = nameOf(u)
			if name and UnitExists(u) and levelOk(u) then
				local _, cls = UnitClass(u)
				rows[#rows + 1] = { name = name, cls = cls, info = RC.BestInfo and RC.BestInfo(name) or d.p[name] }
			end
		end
	else
		-- gemerkte Spieler, mit Haken OXM Daten dazu (das neuere Gear zaehlt)
		local seen = {}
		for name, info in pairs(d.p) do
			seen[name] = true
			local best = RC.BestInfo and RC.BestInfo(name) or info
			if infoOk(info, name) and infoOk(best, name) then rows[#rows + 1] = { name = name, cls = best.c, info = best } end
		end
		for name, info in pairs(RC.OxmInfos and RC.OxmInfos() or {}) do
			if not seen[name] and infoOk(info, name) then rows[#rows + 1] = { name = name, cls = info.c, info = info } end
		end
	end
	local tOk, tAll, complete, unscanned = 0, 0, 0, 0
	local shown = {}
	for _, r in ipairs(rows) do
		if r.info and r.info.g then
			r.res = RC.Check(r.name, r.info)
			tOk, tAll = tOk + r.res.ok, tAll + r.res.total
			if r.res.ok == r.res.total then complete = complete + 1 end
		else
			unscanned = unscanned + 1
		end
		local keep = not state.filter or r.name:lower():find(state.filter, 1, true)
		if keep and vzMode then
			if r.res then r.ol, r.osum = openList(r.info, r.res) end
			if f.open and r.res and r.res.ok == r.res.total then keep = false end
			if maxC then
				-- Preise immer auf ganze Gold aufgerundet (mindestens 1g), die Summe aus den gerundeten Preisen
				r.cheap, r.csum, r.cgold = {}, 0, 0
				for _, it in ipairs(r.ol or {}) do
					if it.c and it.c <= maxC then
						r.cheap[#r.cheap + 1] = it
						r.csum = r.csum + it.c
						r.cgold = r.cgold + math.max(1, math.ceil(it.c / 10000))
					end
				end
				if #r.cheap == 0 then keep = false end
			end
		end
		if keep then shown[#shown + 1] = r end
	end
	local sortK = vzMode and f.sort or "open"
	table.sort(shown, function(a, b)
		if sortK == "class" then
			local x, y = className(a.cls), className(b.cls)
			if x ~= y then return x < y end
		elseif sortK == "cost" then
			local x = (maxC and a.csum) or a.osum or -1
			local y = (maxC and b.csum) or b.osum or -1
			if x ~= y then return x > y end
		elseif sortK ~= "name" then
			local x = a.res and (a.res.total - a.res.ok) or -1
			local y = b.res and (b.res.total - b.res.ok) or -1
			if x ~= y then return x > y end
		end
		return a.name < b.name
	end)
	fExp:SetScript("OnClick", function()
		fPop:Hide()
		local lines = {}
		for _, r in ipairs(shown) do
			local line = r.res and textLine(r.name, r.info, r.res, maxC)
			if line then lines[#lines + 1] = line end
		end
		showText(lines)
	end)
	sum:SetText(#rows == 0 and "" or (L.RC_SUM:format(tOk, tAll, complete, unscanned) .. (inGroup and "" or ("   |cff808080" .. L.RC_NOGROUP .. "|r"))))
	list:Set(#shown, function(r, i)
		local e = shown[i]
		r.hasIcon = false
		r.text:SetText(e.name)
		r.text:SetTextColor(classColor(e.cls))
		r.rightPad = 0
		local info, res = e.info, e.res
		if not res then
			r.right:SetText("|cff808080" .. L.RC_NOTYET .. "|r")
		else
			local okAll = res.ok == res.total
			local rt = (okAll and "|cff40ff40" or "|cffffd100") .. L.RC_ENCH:format(res.ok, res.total) .. "|r"
			if state.mode == "vz" then
				if e.cheap then
					rt = L.RC_F_SUMROW:format("|cffffd100" .. e.cgold .. "g|r")
				elseif e.osum and e.osum > 0 then
					rt = "|cffb0b0b0" .. L.RC_X_CA:format(money(e.osum)) .. "|r   " .. rt
				end
			end
			r.right:SetText(rt)
			if state.mode == "vz" then
				-- ganz rechts: Vorlage fuer diesen Spieler waehlen (nur seine Klasse)
				r.xb = r.xb or {}
				local cb = r.rcChoose
				if not cb then
					cb = G.MakeButton(r, 110, 20)
					cb:SetPoint("RIGHT", -4, 0)
					r.rcChoose = cb
					r.xb.rcChoose = cb
				end
				-- auf dem Knopf steht die gewaehlte Liste, gekuerzt wenn zu lang
				local pp, how = RC.PresetFor(e.name, info)
				local full = pp and pp.label or (how == "any" and L.RC_ANY_SHORT or L.RC_CHOOSE)
				cb:SetText(full)
				local fs = cb.GetFontString and cb:GetFontString()
				if fs and fs:GetStringWidth() > 100 then
					local t = full
					while #t > 1 and fs:GetStringWidth() > 96 do
						t = t:sub(1, -2)
						-- keine halben Umlaute stehen lassen
						while #t > 1 and t:byte(-1) >= 128 and t:byte(-1) < 192 do t = t:sub(1, -2) end
						if t:byte(-1) and t:byte(-1) >= 192 then t = t:sub(1, -2) end
						cb:SetText(t .. "..")
					end
				end
				cb:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_LEFT")
					GameTooltip:AddLine(L.RC_PRESET:format(full), 1, 1, 1)
					GameTooltip:AddLine(L.RC_CHOOSE_TIP, 0.5, 0.8, 1)
					GameTooltip:Show()
				end)
				cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
				cb:SetScript("OnClick", function() presetMenu(e.name, info) end)
				cb:Show()
				r.rightPad = 118
			end
			local n = 0
			-- guenstige VZ: nur diese, jede mit Preis daneben
			-- eng nebeneinander: Symbol, Preis in ganzen Gold, kleiner Abstand. Reicht der Platz bis zum
			-- "zusammen" nicht, geht es auf der naechsten Zeile weiter (die Zeile wird dann hoeher)
			local cx, line, placed = 0, 1, {}
			local rowW = list.sf and list.sf:GetWidth() or 0
			if rowW < 200 then rowW = 700 end
			local avail = rowW - NAME_W - (r.rightPad or 0) - 4 - (r.right:GetStringWidth() or 0) - 14
			for k, it in ipairs(e.cheap or {}) do
				local b = rowIcon(r, k, 0)
				b.icon:SetTexture(it.item and itemIcon(it.item) or 134400)
				b.icon:SetDesaturated(false)
				local c = it.st == "wrong" and YELLOW or RED
				b.bg:SetColorTexture(c[1], c[2], c[3], 1)
				b.cost:SetText("|cffffd100" .. math.max(1, math.ceil(it.c / 10000)) .. "g|r")
				local w = ICON + 3 + math.ceil(b.cost:GetStringWidth())
				if cx > 0 and cx + w > avail then cx, line = 0, line + 1 end
				placed[k] = { b = b, x = cx, line = line }
				cx = cx + w + 8
				iconTip(b, it.slot, it.item, it.have, it.want)
				b:SetScript("OnClick", function() state.view = e.name RC.draw() end)
				b:Show()
			end
			if line > 1 then r.h = r.h + (line - 1) * (ICON + 4) end
			for _, pl in ipairs(placed) do
				pl.b:ClearAllPoints()
				pl.b:SetPoint("LEFT", r, "LEFT", NAME_W + pl.x, ((line - 1) / 2 - (pl.line - 1)) * (ICON + 4))
			end
			for _, slot in ipairs(e.cheap and {} or SLOTS) do
				local g = info.g[slot]
				local want = res.want[slot]
				if state.mode == "gear" or want ~= nil then
					n = n + 1
					local b = rowIcon(r, n)
					if g then
						b.icon:SetTexture(itemIcon(g[1]))
						b.icon:SetDesaturated(false)
					else
						b.icon:SetTexture(134400)
						b.icon:SetDesaturated(true)
					end
					if state.mode == "vz" then
						local st = res.state[slot]
						local c = st == "ok" and GREEN or st == "wrong" and YELLOW or RED
						b.bg:SetColorTexture(c[1], c[2], c[3], 1)
					elseif g then
						local rr, gg, bb = qColor(g[1])
						b.bg:SetColorTexture(rr, gg, bb, 0.9)
					else
						b.bg:SetColorTexture(0.2, 0.2, 0.2, 1)
					end
					iconTip(b, slot, g and g[1], g and g[2], state.mode == "vz" and want or nil)
					b:SetScript("OnClick", function() state.view = e.name RC.draw() end)
					b:Show()
				end
			end
		end
		r:SetScript("OnClick", function(_, btn)
			if btn == "RightButton" then
				rowMenu(e.name, info or { c = e.cls })
			elseif info then
				state.view = e.name
				RC.draw()
			end
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(e.name, classColor(e.cls))
			local p, how = RC.PresetFor(e.name, info)
			GameTooltip:AddLine(L.RC_PRESET:format(p and p.label or (how == "any" and L.RC_ANY or L.RC_NOPRESET)), 0.8, 0.8, 0.8)
			if info and info.t then GameTooltip:AddLine((info.src == "oxm" and L.RC_OXM_GEAR or L.RC_SCANNED):format(ago(info.t)), 0.6, 0.6, 0.6) end
			GameTooltip:AddLine(L.RC_TIP_CLICK, 0.5, 0.8, 1)
			GameTooltip:Show()
		end)
	end, L.RC_NONE)
end
RC.draw = draw

------------------------------------------------------------
-- Reiter Buffs: gewaehlte Buffs bei allen im Raid pruefen (Auren lesen, kein Addon noetig).
-- Hoechstens alle 30 Sekunden, nie im Kampf, nur solange die Seite offen ist
------------------------------------------------------------
do -- eigener Block, sonst zu viele lokale Namen in der Datei
local RBD = KeineZeitRaidbuff_Daten or { buffs = {} }
local BUFF_DEFAULT = { "Arcane Intellect", "Mark of the Wild", "Power Word: Fortitude", "Greater Blessing of Kings", "Prayer of Spirit", "_flask", "_food" }
local CONS = { "_flask", "_food" } -- keine Buffs aus den Raidbuff Daten: Flaeschchen oder Elixiere, Satt
local bscan = { t = 0, p = {} }  -- Name -> { [Buff] = true / false, _flask = true / "half" / false } oder false = nicht zu sehen
local function buffSel()
	local d = db()
	if not d then return {} end
	if not d.buffSel then
		d.buffSel = {}
		for _, n in ipairs(BUFF_DEFAULT) do d.buffSel[n] = true end
	end
	-- alter Name aus 1.4.4: Koenige heissen in den Daten Grosser Segen der Koenige; Consumables einmal dazu
	if not d.buffSelV2 then
		if d.buffSel["Blessing of Kings"] then d.buffSel["Blessing of Kings"], d.buffSel["Greater Blessing of Kings"] = nil, true end
		d.buffSel._flask, d.buffSel._food, d.buffSelV2 = true, true, true
	end
	return d.buffSel
end
local function buffList()
	local out, s = {}, buffSel()
	for _, e in ipairs(RBD.buffs or {}) do
		if s[e.n] then out[#out + 1] = e end
	end
	return out
end
local function rbApi() return T.Raidbuffs end
local function spellName(id)
	local R = rbApi()
	return R and R.SpellName and R.SpellName(id) or nil
end
-- Namen eines Buffs (alle Raenge und die Gruppenversion tragen denselben Namen wie ihr Zauber)
local function namesOf(e)
	local out = {}
	local function add(id)
		local n = spellName(id)
		if n then out[n] = true end
	end
	add(e.spell)
	for _, a in ipairs(e.alts or {}) do add(a) end
	return out
end
-- Namen der Auren von Flaeschchen und Elixieren, aus den Raid Consumables Daten (einmal, sobald das Spiel sie kennt)
local consNames
local function consSets()
	if consNames then return consNames end
	local V = KeineZeitVerbrauch_Daten
	local flask, elixir, n = {}, {}, 0
	for _, it in pairs(V and V.items or {}) do
		if (it.t == "flask" or it.t == "elixir") and it.b then
			local nm = spellName(it.b)
			if nm then
				if it.t == "flask" then flask[nm] = true else elixir[nm] = true end
				n = n + 1
			end
		end
	end
	if n > 0 then consNames = { flask = flask, elixir = elixir } end
	return { flask = flask, elixir = elixir }
end
local function wellFed()
	local n = spellName(19705)
	if type(n) ~= "string" then n = GetLocale() == "deDE" and "Satt" or "Well Fed" end
	return n
end
-- Auren eines Spielers: Namen (fuer die Raidbuffs) und dazu die Liste mit Zauber, Symbol und Ablauf
local function aurasOf(u)
	local have, list = {}, {}
	local modern = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	for i = 1, 40 do
		local name, icon, exp, sid
		if modern then
			local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, u, i, "HELPFUL")
			if not ok or type(a) ~= "table" then break end
			name, icon, exp, sid = a.name, a.icon, a.expirationTime, a.spellId
		elseif UnitBuff then
			local _
			name, icon, _, _, _, exp, _, _, _, sid = UnitBuff(u, i)
			if not name then break end
		else
			break
		end
		if type(name) == "string" and not G.Secret(name) then
			have[name] = true
			if type(sid) == "number" and not G.Secret(sid) then
				list[#list + 1] = { n = name, icon = icon, exp = (type(exp) == "number" and not G.Secret(exp)) and exp or 0, sid = sid }
			end
		end
	end
	return have, list
end
-- Zauber der Buffs von Consumables (Flaeschchen, Elixiere, Rollen, Traenke mit Dauer, Sonstiges) -> Sortierung
local consById
local CONS_ORDER = { flask = 1, elixir = 2, scroll = 4, potion = 5, other = 6 }
local function consBuffs()
	if consById then return consById end
	consById = {}
	local V = KeineZeitVerbrauch_Daten
	for id, it in pairs(V and V.items or {}) do
		if it.b and CONS_ORDER[it.t] and not consById[it.b] then consById[it.b] = { item = id, o = CONS_ORDER[it.t] } end
	end
	return consById
end
function RC.BuffScan(force)
	if InCombatLockdown() or not inRaid() then return false end
	if not force and GetTime() - bscan.t < 30 then return false end
	bscan.t = GetTime()
	wipe(bscan.p)
	-- alle Buffs pruefen (auch nicht gewaehlte): Segen zaehlen in der Gruppe, egal welcher
	local all, names = RBD.buffs or {}, {}
	for _, e in ipairs(all) do names[e.n] = namesOf(e) end
	local cs, fed = consSets(), wellFed()
	for _, u in ipairs(units()) do
		local name = nameOf(u)
		if name and UnitExists(u) and levelOk(u) then
			if UnitIsConnected(u) and (UnitIsVisible(u) or UnitIsUnit(u, "player")) then
				local have, list = aurasOf(u)
				local res = {}
				for _, e in ipairs(all) do
					local ok = false
					for n in pairs(names[e.n]) do
						if have[n] then ok = true break end
					end
					res[e.n] = ok
				end
				-- Flaeschchen oder zwei Elixiere, eins ist halb
				local fl, el = false, 0
				for n in pairs(have) do
					if cs.flask[n] then fl = true elseif cs.elixir[n] then el = el + 1 end
				end
				res._flask = (fl or el >= 2) and true or (el == 1 and "half" or false)
				res._flaskN = fl and -1 or el
				res._food = have[fed] and true or false
				-- alles, was drin ist, einzeln: Consumables und Satt
				local cb, got = consBuffs(), {}
				for _, a in ipairs(list) do
					local c = cb[a.sid]
					if c then got[#got + 1] = { n = a.n, icon = a.icon, exp = a.exp, o = c.o, item = c.item, sid = a.sid }
					elseif a.n == fed then got[#got + 1] = { n = a.n, icon = a.icon, exp = a.exp, o = 3, sid = a.sid } end
				end
				table.sort(got, function(x, y) if x.o ~= y.o then return x.o < y.o end return x.n < y.n end)
				res._list = got
				if UnitIsUnit(u, "player") then
					local w = RC.ReadWeapon()
					w.name = name
					RC.wb[name] = w
				end
				bscan.p[name] = res
			else
				bscan.p[name] = false
			end
		end
	end
	return true
end
-- Spalten wie bei Raidbuffs: ohne passende Klasse im Raid faellt ein Buff weg, Segen (und Auren, Totems je Element)
-- sind ein Feld: so viele wie Paladine da sind, hoechstens so viele wie gewaehlt
local function buffCols()
	local R = rbApi()
	local GROUP = R and R.GroupOf or {}
	local cnt = {}
	for _, u in ipairs(units()) do
		if UnitExists(u) then
			local _, c = UnitClass(u)
			if c then cnt[c] = (cnt[c] or 0) + 1 end
		end
	end
	local cols, groups = {}, {}
	for _, e in ipairs(buffList()) do
		local gk = GROUP[e.n]
		-- alle gewaehlten bleiben sichtbar; kann keiner im Raid den Buff geben, wird das Feld grau und zaehlt nicht
		local can = (cnt[e.class] or 0) > 0 and (not R or not R.TalentAvail or R.TalentAvail(e.n, e.class, "raid") ~= false)
		if gk then
			local g = groups[gk]
			if not g then
				g = { kind = "group", key = gk, e = e, sel = {}, all = {}, prov = cnt[e.class] or 0 }
				for _, a in ipairs(RBD.buffs or {}) do
					if GROUP[a.n] == gk then g.all[#g.all + 1] = a end
				end
				groups[gk] = g
				cols[#cols + 1] = g
			end
			if can then g.sel[#g.sel + 1] = e end
		else
			cols[#cols + 1] = { kind = "buff", e = e, noGiver = not can }
		end
	end
	for _, g in pairs(groups) do
		g.need = math.min(g.prov, #g.sel)
		g.noGiver = g.need == 0
	end
	local s = buffSel()
	for _, k in ipairs(CONS) do
		if s[k] then cols[#cols + 1] = { kind = "cons", key = k } end
	end
	return cols
end
local CONS_ICON = { _flask = 13510, _food = 13931 }
local function consIcon(k)
	local i = G.Call("C_Item.GetItemIconByID", CONS_ICON[k])
	if not i then i = G.Call("GetItemIcon", CONS_ICON[k]) end
	return i or 134400
end
-- Zustand einer Spalte bei einem Spieler: true, "half", false oder nil (nicht zu sehen)
local function colState(c, res)
	if type(res) ~= "table" then return nil end
	if c.noGiver then return res[c.e.n] and true or "none" end
	if c.kind == "buff" then return res[c.e.n] end
	if c.kind == "cons" then return res[c.key] end
	local have = 0
	for _, a in ipairs(c.all) do if res[a.n] then have = have + 1 end end
	if have >= c.need then return true end
	return have > 0 and "half" or false
end
C_Timer.NewTicker(5, function()
	if page:IsVisible() and state.mode == "buff" and not state.view then
		if RC.BuffScan(false) then draw() end
		if not InCombatLockdown() then RC.AskWeapons(false) end
	end
end)
-- Auswahl der Buffs (oben Consumables, darunter die Raidbuffs)
local bpick = CreateFrame("Frame", nil, main, "BackdropTemplate")
bpick:SetSize(330, 400)
bpick:SetFrameStrata("DIALOG")
bpick:Hide()
G.Skin(bpick, "menu")
G.Popup(bpick)
bpick.title = bpick:CreateFontString(nil, "OVERLAY", "GameFontNormal")
bpick.title:SetPoint("TOPLEFT", 10, -8)
local bpClose = G.MakeClose(bpick)
bpClose:SetPoint("TOPRIGHT", -2, -2)
bpClose:SetScript("OnClick", function() bpick:Hide() end)
local bpArea = CreateFrame("Frame", nil, bpick)
bpArea:SetPoint("TOPLEFT", 4, -30)
bpArea:SetPoint("BOTTOMRIGHT", -4, 6)
local bpList = G.MakeList(bpArea, 24)
local function bpDraw()
	if not bpick:IsShown() then return end
	bpick.title:SetText(L.RC_BUFF_PICK_T)
	local s, R = buffSel(), rbApi()
	local all = {}
	for _, k in ipairs(CONS) do all[#all + 1] = { cons = k } end
	for _, e in ipairs(RBD.buffs or {}) do all[#all + 1] = { e = e } end
	bpList:Set(#all, function(r, i)
		local x = all[i]
		local key = x.cons or x.e.n
		r.hasIcon = true
		r.icon:SetTexture(x.cons and consIcon(x.cons) or (R and R.Icon and R.Icon(x.e) or 134400))
		local box = s[key] and "|TInterface\\Buttons\\UI-CheckBox-Check:16:16|t " or "|TInterface\\Buttons\\UI-CheckBox-Up:16:16|t "
		r.text:SetText(box .. (x.cons and L["RC_C" .. x.cons] or (R and R.FullLabel and R.FullLabel(x.e) or x.e.n)))
		r.text:SetTextColor(1, 1, 1)
		r.right:SetText("")
		r:SetScript("OnClick", function()
			s[key] = (not s[key]) or nil
			bscan.t = 0
			bpDraw()
			G.Changed()
		end)
	end)
end
local bpBtn = G.MakeButton(main, 120, 20)
bpBtn:SetPoint("TOPRIGHT", main, "TOPRIGHT", -12, -42)
bpBtn:SetScript("OnClick", function()
	if bpick:IsShown() then bpick:Hide() return end
	bpick:ClearAllPoints()
	bpick:SetPoint("TOPRIGHT", bpBtn, "BOTTOMRIGHT", 0, -4)
	bpick:Show()
	bpDraw()
end)
bpBtn:SetScript("OnShow", function(self) self:SetText(L.RC_BUFF_PICK) end)
bpBtn:Hide()
bpick:SetScript("OnHide", function() if RC.BuffScan(true) then draw() end end)
RC.BuffPickBtn = bpBtn
local function colTip(owner, c, res)
	local R = rbApi()
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if c.kind == "cons" then
		GameTooltip:AddLine(L["RC_C" .. c.key], 1, 1, 1)
		if c.key == "_flask" and type(res) == "table" then
			local n = res._flaskN or 0
			GameTooltip:AddLine(n < 0 and L.RC_C_HAS_FLASK or L.RC_C_ELIXIRS:format(n), 0.8, 0.8, 0.8)
		end
	elseif c.kind == "group" then
		GameTooltip:AddLine(L.RC_GROUP_NEED:format(c.need, c.prov), 1, 1, 1)
		for _, a in ipairs(c.all) do
			local on = type(res) == "table" and res[a.n]
			local sel = false
			for _, x in ipairs(c.sel) do if x == a then sel = true end end
			if on or sel then
				GameTooltip:AddLine((R and R.FullLabel and R.FullLabel(a) or a.n), on and 0.35 or 0.6, on and 0.9 or 0.6, on and 0.35 or 0.6)
			end
		end
	else
		GameTooltip:AddLine(R and R.FullLabel and R.FullLabel(c.e) or c.e.n, 1, 1, 1)
	end
	if c.noGiver then GameTooltip:AddLine(L.RC_NOGIVER, 0.6, 0.6, 0.6) end
	GameTooltip:Show()
end
-- fuer den Verlauf: ein Bild aller im Raid (Status a da, x nicht zu sehen, d tot), nie im Kampf
function RC.SnapData()
	if not inRaid() then return nil end
	RC.BuffScan(true)
	local cols, out, now = buffCols(), {}, GetTime()
	for _, u in ipairs(units()) do
		local name = nameOf(u)
		if name and UnitExists(u) and levelOk(u) then
			local _, cls = UnitClass(u)
			local res = bscan.p[name]
			local e = { c = cls }
			if UnitIsDeadOrGhost(u) then
				e.s = "d"
			elseif type(res) ~= "table" then
				e.s = "x"
			else
				e.s = "a"
				e.fl = res._flask == true and 2 or (res._flask == "half" and 1 or 0)
				e.fd = res._food and 1 or 0
				e.b, e.m, e.r = {}, {}, {}
				for _, a in ipairs(res._list or {}) do e.b[#e.b + 1] = a.sid end
				for _, c in ipairs(cols) do
					if c.kind ~= "cons" and not c.noGiver then
						local st = colState(c, res)
						if (st == false or st == "half") and c.e.spell then e.m[#e.m + 1] = c.e.spell end
					end
				end
				for _, b in ipairs(RBD.buffs or {}) do
					if res[b.n] and b.spell then e.r[#e.r + 1] = b.spell end
				end
				local w = RC.wb[name]
				if w then e.w = { (w.mhEnd or 0) > now and w.mh or 0, (w.ohEnd or 0) > now and w.oh or 0 } end
			end
			out[name] = e
		end
	end
	return out
end
-- Art eines Consumable Buffs: 1 Flaeschchen, 2 Elixier, 3 Essen, 4 Rolle, 5 Trank, 6 Sonstiges
function RC.ConsKind(sid)
	local c = consBuffs()[sid]
	return c and c.o or 3
end
function RC.IsCons(sid) return consBuffs()[sid] ~= nil end
RC.SpellName = spellName
-- fuer alte Aufnahmen in der Verlauf Anzeige, kurz zwischengespeichert
local bcT, bcV = 0, nil
RC.BuffColsNow = function()
	if not bcV or GetTime() - bcT > 2 then bcT, bcV = GetTime(), buffCols() end
	return bcV
end
-- Zeit lesbar: 1h 51min, 12min, 40s
local function ago(sec)
	sec = math.max(0, math.floor(sec))
	if sec >= 3600 then return ("%dh %dmin"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60)) end
	if sec >= 60 then return ("%dmin"):format(math.floor(sec / 60)) end
	return sec .. "s"
end
-- Waffenbuff: Symbol und Name ueber das Item zur Verzauberung (Oel, Stein, Gift)
RC.Ago = ago
local function weaponInfo(ench)
	local V = KeineZeitVerbrauch_Daten
	local item = V and V.enchants and V.enchants[ench]
	local icon = item and (G.Call("C_Item.GetItemIconByID", item) or G.Call("GetItemIcon", item))
	local nm = item and G.Call("GetItemInfo", item)
	if not nm and item and V.items[item] then nm = V.items[item].n end
	return icon or 135225, nm or L.RC_W_UNKNOWN
end
RC.WeaponInfo = weaponInfo
local function tipLeft(self, title, endT, extra)
	GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
	GameTooltip:AddLine(title, 1, 1, 1)
	if endT and endT > GetTime() then GameTooltip:AddLine(L.RC_LEFT:format(ago(endT - GetTime())), 0.8, 0.8, 0.8) end
	if extra then GameTooltip:AddLine(extra, 0.6, 0.6, 0.6, true) end
	GameTooltip:Show()
end
function RC.DrawBuffs(lst, sumText, footText)
	local cols = buffCols()
	local R = rbApi()
	footText:SetText(L.RC_BUFF_FOOT)
	if #cols == 0 then
		sumText:SetText("")
		lst:Set(0, function() end, #buffList() > 0 and L.RC_BUFF_NOCLASS or L.RC_BUFF_NONE)
		return
	end
	local rows = {}
	for _, u in ipairs(units()) do
		local name = nameOf(u)
		if name and UnitExists(u) and levelOk(u) then
			local _, cls = UnitClass(u)
			if not state.filter or name:lower():find(state.filter, 1, true) then
				rows[#rows + 1] = { name = name, cls = cls, res = bscan.p[name] }
			end
		end
	end
	local full, miss = 0, {}
	for _, r in ipairs(rows) do
		local m = 0
		if type(r.res) == "table" then
			for _, c in ipairs(cols) do
				local st = colState(c, r.res)
				if st ~= true and st ~= "none" then m = m + 1 end
			end
			if m == 0 then full = full + 1 end
		else
			m = -1
		end
		miss[r] = m
	end
	table.sort(rows, function(a, b)
		if miss[a] ~= miss[b] then return miss[a] > miss[b] end
		return a.name < b.name
	end)
	local agoT = bscan.t > 0 and ago(GetTime() - bscan.t) or nil
	sumText:SetText(#rows == 0 and L.RC_BUFF_WAIT or (L.RC_BUFF_SUM:format(full, #rows) .. (agoT and ("   |cff808080" .. L.RC_BUFF_AGO:format(agoT) .. "|r") or "")))
	lst:Set(#rows, function(r, i)
		local e = rows[i]
		r.hasIcon = false
		r.text:SetText(e.name)
		r.text:SetTextColor(classColor(e.cls))
		r.rightPad = 0
		local m = miss[e]
		r.right:SetText(m == -1 and ("|cff808080" .. L.RC_NOTYET .. "|r") or (m == 0 and "|cff40ff40OK|r" or ("|cffff4040" .. m .. "|r")))
		-- links die Raidbuffs, dann mit Abstand alles, was drin ist, und ganz rechts die Waffen
		local k, x = 0, 0
		local function put(tex, col, desat, alpha, onEnter)
			k = k + 1
			local ic = rowIcon(r, k, x)
			x = x + ICON + GAP
			ic.icon:SetTexture(tex)
			ic.bg:SetColorTexture(col[1], col[2], col[3], 1)
			ic.icon:SetDesaturated(desat)
			ic:SetAlpha(alpha or 1)
			ic:SetScript("OnEnter", onEnter)
			ic:SetScript("OnClick", nil)
			ic:Show()
		end
		local GREY = { 0.3, 0.3, 0.3 }
		local consCols = {}
		for _, c in ipairs(cols) do
			if c.kind == "cons" then
				consCols[#consCols + 1] = c
			else
				local st = colState(c, e.res)
				local col = st == true and GREEN or st == "half" and YELLOW or st == false and RED or GREY
				put(R and R.Icon and R.Icon(c.e) or 134400, col, st ~= true, st == "none" and 0.5 or 1, function(self) colTip(self, c, e.res) end)
			end
		end
		x = x + 10
		local res = e.res
		if type(res) == "table" then
			for _, a in ipairs(res._list or {}) do
				put(a.icon or 134400, GREEN, false, 1, function(self) tipLeft(self, a.n, a.exp) end)
			end
			-- gewaehlte Pflicht (Flaeschchen oder 2 Elixiere, Satt) fehlt oder halb: Platzhalter in Rot oder Gelb
			for _, c in ipairs(consCols) do
				local st = colState(c, res)
				if st ~= true then
					put(consIcon(c.key), st == "half" and YELLOW or RED, true, 1, function(self) colTip(self, c, res) end)
				end
			end
		else
			for _, c in ipairs(consCols) do put(consIcon(c.key), GREY, true, 1, function(self) colTip(self, c, res) end) end
		end
		-- Waffenbuffs: kommen nur ueber das Addon (das Spiel zeigt sie bei anderen nicht), zaehlen nicht mit
		x = x + 10
		local w, now = RC.wb[e.name], GetTime()
		if not w then
			put(135225, GREY, true, 0.6, function(self) tipLeft(self, L.RC_W_TITLE, nil, L.RC_W_NONE_DATA) end)
		else
			local any = false
			for _, hand in ipairs({ "mh", "oh" }) do
				local id, en = w[hand], w[hand .. "End"]
				if id and id > 0 and en > now then
					any = true
					local icon, nm = weaponInfo(id)
					put(icon, GREEN, false, 1, function(self) tipLeft(self, nm, en, hand == "mh" and L.RC_W_MH or L.RC_W_OH) end)
				end
			end
			if not any then put(135225, RED, true, 1, function(self) tipLeft(self, L.RC_W_TITLE, nil, L.RC_W_EMPTY:format(ago(now - (w.at or now)))) end) end
		end
		r:SetScript("OnClick", nil)
		r:SetScript("OnEnter", nil)
	end, L.RC_BUFF_NONE)
end
end
------------------------------------------------------------
-- Verlauf: Aufnahmen von Buffs und Consumables pro Raid (nur Offiziere). Beim Bereitschaftscheck und alle
-- 10 Minuten (im Kampf gleich danach). Wer im Kampf stirbt, zaehlt in der Aufnahme danach als gestorben.
-- 60 Tage, Abgleich nur unter Offizieren und erst ausserhalb der Instanz
------------------------------------------------------------
do -- eigener Block, sonst zu viele lokale Namen in der Datei
local X = { fight = {}, fightEnd = 0, lastInt = 0, pend = false }
local function logs()
	local d = db()
	if not d then return nil end
	d.rlog = d.rlog or {}
	if d.rlogRC == nil then d.rlogRC = true end
	if d.rlogInt == nil then d.rlogInt = true end
	return d.rlog, d
end
function X.zone()
	local name, typ = GetInstanceInfo()
	if typ ~= "raid" or type(name) ~= "string" or name == "" then return nil end
	return (name:gsub("[~;:,@|]", ""))
end
function X.key(zone, t) return date("%Y-%m-%d", t) .. "@" .. zone end
-- gleiche Aufnahme: gleicher Anlass und hoechstens 60 Sekunden auseinander (zwei Offiziere im selben Raid)
function X.addSnap(lg, sn)
	for _, o in ipairs(lg.s) do
		if o.w == sn.w and math.abs(o.t - sn.t) <= 60 then
			if sn.boss and not o.boss then o.boss, o.wipe = sn.boss, sn.wipe end
			for name, e in pairs(sn.p) do
				local old = o.p[name]
				if not old or (old.s ~= "a" and e.s == "a") then o.p[name] = e end
			end
			return false
		end
	end
	lg.s[#lg.s + 1] = sn
	table.sort(lg.s, function(a, b) return a.t < b.t end)
	return true
end
-- pre: Daten vom Pull (schon gelesen), boss: Name dazu
function X.snap(why, pre, boss)
	if not isOfficer() or (InCombatLockdown() and not pre) then return end
	local zone = X.zone()
	if not zone then return end
	local all, d = logs()
	if not all or not d.rlogOn then return end
	local data = pre or RC.SnapData()
	if not data or not next(data) then return end
	-- kurz nach dem Kampf: wer darin gestorben ist, hat seine Buffs verloren
	if why ~= "b" and GetTime() - X.fightEnd < 120 then
		for name in pairs(X.fight) do
			if data[name] then data[name] = { c = data[name].c, s = "d" } end
		end
	end
	local t = stamp()
	local key = X.key(zone, t)
	local lg = all[key] or { z = zone, t0 = t, s = {}, dead = {} }
	all[key] = lg
	local sn = { t = t, w = why, by = fullName("player"), p = data }
	-- nach dem Kampf: war es ein Boss (hoechstens 2 Minuten her), dann mit Namen und Wipe
	if why == "c" and X.boss and GetTime() - X.boss.t < 120 then sn.boss, sn.wipe = X.boss.n, (not X.boss.ok) or nil end
	if boss then sn.boss = boss X.lastPull = sn end
	X.addSnap(lg, sn)
	-- im Kampf nichts neu zeichnen und nichts abgleichen, das kommt danach
	if InCombatLockdown() then X.dirty = true return end
	G.Changed()
	if RC.draw then RC.draw() end
end
-- Pull: der Stand wird beim Kampfbeginn gelesen (da geht es noch), gespeichert nur bei einem Boss
function X.pullBoss()
	local p, b = X.pull, X.encStart
	if not p or not b or b.done or math.abs(p.t - b.t) > 15 then return end
	b.done = true
	X.snap("b", p.data, b.n)
end
function X.prune()
	local all = logs()
	if not all then return end
	local cut = stamp() - 60 * DAY
	for k, lg in pairs(all) do
		if type(lg) ~= "table" or (lg.t0 or 0) < cut then all[k] = nil end
	end
end
-- Tode im Kampf ueber das Kampflog (Totstellen zaehlt nicht)
function X.died(guid)
	for _, u in ipairs(units()) do
		if UnitGUID(u) == guid then
			if UnitIsFeignDeath and UnitIsFeignDeath(u) then return end
			local name = nameOf(u)
			if not name then return end
			X.fight[name] = true
			local zone, all = X.zone(), logs()
			if zone and all then
				local key = X.key(zone, stamp())
				local lg = all[key] or { z = zone, t0 = stamp(), s = {}, dead = {} }
				all[key] = lg
				lg.dead[name] = (lg.dead[name] or 0) + 1
			end
			return
		end
	end
end
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "READY_CHECK_FINISHED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do ev:RegisterEvent(e) end
-- Bosskampf: Name und ob gelegt, fuer die Aufnahme nach dem Kampf
pcall(ev.RegisterEvent, ev, "ENCOUNTER_END")
pcall(ev.RegisterEvent, ev, "ENCOUNTER_START")
-- Kampflog nur, wenn Aufnahmen an sind und man im Raid ist (das Ereignis kommt im Raid sehr oft)
-- manche Clients sperren das Kampflog, dann zaehlen die Tode ueber einen Blick auf den Raid (jede Sekunde)
function X.reg()
	local _, d = logs()
	local want = d and d.rlogOn and X.zone() and isOfficer() and true or false
	if want and not X.cleu and not X.noCleu then
		local ok = pcall(ev.RegisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
		if ok and (not ev.IsEventRegistered or ev:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED")) then X.cleu = true
		else X.noCleu = true end
	elseif not want and X.cleu then
		pcall(ev.UnregisterEvent, ev, "COMBAT_LOG_EVENT_UNFILTERED")
		X.cleu = false
	end
	X.poll = want and X.noCleu or false
end
X.deadNow = {}
function X.scanDead()
	for _, u in ipairs(units()) do
		local name = nameOf(u)
		if name then
			if UnitIsDeadOrGhost(u) and not (UnitIsFeignDeath and UnitIsFeignDeath(u)) then
				if not X.deadNow[name] then
					X.deadNow[name] = true
					X.died(UnitGUID(u))
				end
			else
				X.deadNow[name] = nil
			end
		end
	end
end
C_Timer.NewTicker(1, function() if X.poll then pcall(X.scanDead) end end)
ev:SetScript("OnEvent", function(self, event, a1, a2, a3, a4, a5)
	if event == "ENCOUNTER_START" then
		if type(a2) == "string" and a2 ~= "" then
			X.encStart = { n = (a2:gsub("[~;:,@|%^]", "")):sub(1, 40), t = GetTime() }
			X.pullBoss()
		end
	elseif event == "ENCOUNTER_END" then
		if type(a2) == "string" and a2 ~= "" then
			X.boss = { n = (a2:gsub("[~;:,@|%^]", "")):sub(1, 40), ok = a5 == 1 or a5 == true, t = GetTime() }
			-- Wipe beim Pull vermerken
			local lp = X.lastPull
			if lp and lp.boss == X.boss.n and not X.boss.ok then lp.wipe = true end
		end
	elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
		local _, sub, _, _, _, _, _, dguid = CombatLogGetCurrentEventInfo()
		if sub == "UNIT_DIED" and dguid and isOfficer() then X.died(dguid) end
	elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_LOGIN" then
		C_Timer.After(5, X.reg)
		if event == "PLAYER_LOGIN" then C_Timer.After(20, X.prune) end
		-- aus der Instanz raus: Offiziere gleichen ab (nur wer Aufnahmen an hat)
		local _, d = logs()
		if d and d.rlogOn and not X.zone() then C_Timer.After(30 + math.random() * 30, function() X.announce() end) end
	elseif event == "READY_CHECK_FINISHED" then
		local _, d = logs()
		if d and d.rlogOn and d.rlogRC then C_Timer.After(1, function() X.snap("r") end) end
	elseif event == "PLAYER_REGEN_DISABLED" then
		if next(X.fight) then wipe(X.fight) end
		-- noch nicht gesperrt: Stand fuer einen moeglichen Boss lesen (hoechstens alle 20 Sekunden)
		local _, d = logs()
		if d and d.rlogOn and isOfficer() and X.zone() and not (X.pull and GetTime() - X.pull.t < 20) then
			local ok, data = pcall(RC.SnapData)
			if ok and data and next(data) then
				X.pull = { t = GetTime(), data = data }
				X.pullBoss()
			end
		end
	elseif event == "PLAYER_REGEN_ENABLED" then
		X.fightEnd = GetTime()
		if X.dirty then
			X.dirty = false
			C_Timer.After(1, function() G.Changed() if RC.draw then RC.draw() end end)
		end
		if X.pend then
			X.pend = false
			C_Timer.After(3, function() X.snap("c") end)
		end
	end
end)
C_Timer.NewTicker(30, function()
	local _, d = logs()
	if not d or not d.rlogOn or not d.rlogInt or not X.zone() or not isOfficer() then
		X.lastInt = GetTime()
		return
	end
	if GetTime() - X.lastInt < 600 then return end
	X.lastInt = GetTime()
	if InCombatLockdown() then X.pend = true else X.snap("i") end
end)

-- Abgleich unter Offizieren: LS (Uebersicht im Offizierskanal), LR (Antwort per Fluestern),
-- LD (eine Aufnahme), LT (Tode eines Raids)
function X.summary()
	local all = logs()
	local parts = {}
	for key, lg in pairs(all or {}) do
		local ts = {}
		for _, sn in ipairs(lg.s) do ts[#ts + 1] = G.to36(sn.t) end
		parts[#parts + 1] = key .. "~" .. table.concat(ts, ".")
	end
	return table.concat(parts, ";")
end
function X.parseSummary(p)
	local out = {}
	for key, list in p:gmatch("([^~;]+)~([%w%.]*)") do
		local ts = {}
		for t in list:gmatch("%w+") do ts[#ts + 1] = G.from36(t) end
		out[key] = ts
	end
	return out
end
local function has(ts, t)
	for _, x in ipairs(ts or {}) do if math.abs(x - t) <= 60 then return true end end
	return false
end
function X.encSnap(key, sn)
	local ps = {}
	for name, e in pairs(sn.p) do
		local b = {}
		for _, sid in ipairs(e.b or {}) do b[#b + 1] = G.to36(sid) end
		local m = {}
		for _, sid in ipairs(e.m or {}) do m[#m + 1] = G.to36(sid) end
		local w = e.w and (G.to36(e.w[1] or 0) .. "." .. G.to36(e.w[2] or 0)) or ""
		ps[#ps + 1] = table.concat({ name, clsIdx(e.c), e.s, e.fl or 0, e.fd or 0, w, table.concat(b, "."), table.concat(m, ".") }, ":")
	end
	local by = (sn.by or "") .. (sn.boss and ("^" .. sn.boss .. (sn.wipe and "^w" or "")) or "")
	return table.concat({ key, G.to36(sn.t), sn.w, by, table.concat(ps, ";") }, "~")
end
function X.decSnap(p)
	local key, t, w, by, list = p:match("^([^~]+)~(%w+)~([ricb])~([^~]*)~(.*)$")
	if not key or not key:match("^%d%d%d%d%-%d%d%-%d%d@") then return nil end
	t = G.from36(t)
	if not t or t > stamp() + 600 or t < stamp() - 61 * DAY then return nil end
	local b1, boss, wp = by:match("^([^%^]*)%^([^%^]+)%^?(w?)$")
	if b1 then by = b1 end
	local sn = { t = t, w = w, by = by, p = {}, boss = boss and #boss <= 40 and boss or nil, wipe = (boss and wp == "w") or nil }
	for piece in list:gmatch("[^;]+") do
		local name, c, s, fl, fd, wp, b, m = piece:match("^([^:]+):(%d+):([adx]):(%d):(%d):([%w%.]*):([%w%.]*):([%w%.]*)$")
		if name and #name <= 40 and not name:find("[%c|]") then
			local e = { c = CLASSES[tonumber(c)], s = s }
			if s == "a" then
				e.fl, e.fd, e.b, e.m = tonumber(fl), tonumber(fd), {}, {}
				for x in b:gmatch("%w+") do e.b[#e.b + 1] = G.from36(x) end
				for x in m:gmatch("%w+") do e.m[#e.m + 1] = G.from36(x) end
				local w1, w2 = wp:match("^(%w+)%.(%w+)$")
				if w1 then e.w = { G.from36(w1), G.from36(w2) } end
			end
			sn.p[name] = e
		end
	end
	return key, sn
end
-- schickt dem anderen, was er nicht hat
function X.sendMissing(theirs, to)
	local all = logs()
	if not all or not rcomm then return false end
	local any, cut = false, stamp() - 14 * DAY
	for key, lg in pairs(all) do
		local ts = theirs[key]
		if (lg.t0 or 0) < cut then ts = ts or {} end
		local sent = false
		for _, sn in ipairs(lg.s) do
			if (lg.t0 or 0) >= cut and not has(ts, sn.t) then
				rcomm.Send("LD", X.encSnap(key, sn), "WHISPER", false, to)
				any, sent = true, true
			end
		end
		if (sent or not theirs[key]) and (lg.t0 or 0) >= cut and next(lg.dead) then
			local dl = {}
			for n, c in pairs(lg.dead) do dl[#dl + 1] = n .. ":" .. c end
			rcomm.Send("LT", key .. "~" .. lg.z .. "~" .. table.concat(dl, ";"), "WHISPER", false, to)
		end
	end
	return any
end
-- fehlt mir etwas, das der andere hat?
function X.lacking(theirs)
	local all = logs() or {}
	for key, ts in pairs(theirs) do
		local lg = all[key]
		for _, t in ipairs(ts) do
			if not lg or not has((function() local o = {} for _, sn in ipairs(lg.s) do o[#o + 1] = sn.t end return o end)(), t) then return true end
		end
	end
	return false
end
function X.announce()
	if not rcomm or not isOfficer() or X.zone() then return end
	if X.annT and GetTime() - X.annT < 600 then return end
	X.annT = GetTime()
	whenQuiet(function()
		local sum = X.summary()
		if sum ~= "" then rcomm.Send("LS", sum, "OFFICER", false) end
	end, true)
end
function RC.LogMsg(kind, payload, sender, chan)
	if not isOfficer() or not senderOfficer(sender) or sender == fullName("player") then return end
	if kind == "LS" or kind == "LR" then
		if kind == "LS" and chan ~= "OFFICER" then return end
		local theirs = X.parseSummary(payload)
		C_Timer.After(3 + math.random() * 20, function()
			whenQuiet(function()
				X.sendMissing(theirs, sender)
				-- hat er etwas, das mir fehlt: meine Uebersicht zurueck, dann schickt er es
				if kind == "LS" and X.lacking(theirs) then rcomm.Send("LR", X.summary(), "WHISPER", false, sender) end
			end, true)
		end)
	elseif kind == "LD" then
		local key, sn = X.decSnap(payload)
		local all = logs()
		if not key or not all then return end
		local zone = key:match("@(.+)$")
		local lg = all[key] or { z = zone, t0 = sn.t, s = {}, dead = {} }
		all[key] = lg
		if sn.t < lg.t0 then lg.t0 = sn.t end
		X.addSnap(lg, sn)
		redrawSoon()
	elseif kind == "LT" then
		local key, zone, list = payload:match("^(%d%d%d%d%-%d%d%-%d%d@[^~]+)~([^~]+)~(.*)$")
		local all = logs()
		if not key or not all then return end
		local lg = all[key] or { z = zone, t0 = stamp(), s = {}, dead = {} }
		all[key] = lg
		for n, c in list:gmatch("([^:;]+):(%d+)") do
			c = tonumber(c)
			if c and c < 100 and (lg.dead[n] or 0) < c then lg.dead[n] = c end
		end
		redrawSoon()
	end
end

-- Anzeige: Liste der Raids, dann Spieler mit Zusammenfassung, dann die Aufnahmen eines Spielers
local cRC = T.UI.check(main, function(on)
	local _, d = logs()
	if d then d.rlogRC = on and true or false end
end)
local cInt = T.UI.check(main, function(on)
	local _, d = logs()
	if d then d.rlogInt = on and true or false end
end)
local lOn = G.MakeToggle(main, 130, 20)
lOn:SetPoint("TOPRIGHT", main, "TOPRIGHT", -12, -42)
cInt.text:ClearAllPoints()
cInt.text:SetPoint("RIGHT", lOn, "LEFT", -14, 0)
cInt:SetPoint("RIGHT", cInt.text, "LEFT", -2, 0)
cRC.text:ClearAllPoints()
cRC.text:SetPoint("RIGHT", cInt, "LEFT", -14, 0)
cRC:SetPoint("RIGHT", cRC.text, "LEFT", -2, 0)
lOn:SetScript("OnClick", function()
	local _, d = logs()
	if not d then return end
	d.rlogOn = (not d.rlogOn) or nil
	X.reg()
	G.Changed()
	RC.draw()
end)
local lBack = G.MakeButton(main, 90, 20)
lBack:SetPoint("TOPRIGHT", main, "TOPRIGHT", -12, -42)
lBack:SetScript("OnClick", function()
	if state.logWho then state.logWho = nil else state.logKey = nil end
	RC.draw()
end)
local lExp = G.MakeButton(main, 90, 20)
lExp:SetPoint("RIGHT", lBack, "LEFT", -6, 0)
-- Einzelansicht: Consumables oder Raidbuffs
local lVB = G.MakeToggle(main, 90, 20)
lVB:SetPoint("RIGHT", lBack, "LEFT", -6, 0)
local lVC = G.MakeToggle(main, 100, 20)
lVC:SetPoint("RIGHT", lVB, "LEFT", -4, 0)
local lPick = G.MakeButton(main, 80, 20)
lPick:SetPoint("RIGHT", lVC, "LEFT", -4, 0)
lPick:SetScript("OnClick", function(self) X.pickMenu(self) end)
lPick:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.RC_LOG_PICK_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
lPick:SetScript("OnLeave", function() GameTooltip:Hide() end)
lVC:SetScript("OnClick", function() state.logView = nil RC.draw() end)
lVB:SetScript("OnClick", function() state.logView = "b" RC.draw() end)
function RC.LogWidgets(show)
	local _, d = logs()
	local top = show and not state.logKey
	local on = top and d and d.rlogOn
	lOn:SetShown(top)
	cRC:SetShown(on) cRC.text:SetShown(on)
	cInt:SetShown(on) cInt.text:SetShown(on)
	if top and d then
		lOn:SetText(d.rlogOn and L.RC_LOG_ON or L.RC_LOG_OFF)
		lOn:SetActive(d.rlogOn and true or false)
	end
	lBack:SetShown(show and state.logKey and true or false)
	lExp:SetShown(show and state.logKey and not state.logWho and true or false)
	local one = show and state.logKey and state.logWho and true or false
	lVC:SetShown(one) lVB:SetShown(one) lPick:SetShown(one)
	if one then
		local pk = X.pick(state.logWho, state.logView)
		lPick:SetText(L.RC_LOG_PICK .. (pk and (" (" .. #pk .. ")") or ""))
		lPick:SetActive(pk and true or false)
		lVC:SetText(L.RC_LOG_V_C) lVC:SetActive(state.logView ~= "b")
		lVB:SetText(L.RC_LOG_V_B) lVB:SetActive(state.logView == "b")
	end
	if top and d then
		cRC.text:SetText(L.RC_LOG_RC) cRC:SetChecked(d.rlogRC)
		cInt.text:SetText(L.RC_LOG_INT) cInt:SetChecked(d.rlogInt)
	end
	lBack:SetText(L.RC_BACK)
	lExp:SetText(L.RC_LOG_EXP)
end
function X.dayText(lg) return date("%d.%m.%y", lg.t0 or 0) end
function X.whyText(w) return L["RC_LOG_W_" .. w] or w end
-- Anlass mit Boss: "Kampf: Azgalor (Wipe)"
function X.whyLong(sn, plain)
	local w = plain and X.whyText(sn.w) or (L["RC_LOG_WS_" .. sn.w] or "")
	if not sn.boss then return w end
	local wipe = sn.wipe and (plain and (" (" .. L.RC_LOG_WIPE .. ")") or (" |cffff4040" .. L.RC_LOG_WIPE .. "|r")) or ""
	return w .. ": " .. (plain and sn.boss or ("|cffffd100" .. sn.boss .. "|r")) .. wipe
end
function X.sname(sid)
	local n = RC.SpellName and RC.SpellName(sid)
	return n or ("#" .. tostring(sid))
end
function X.sicon(sid)
	local i = G.Call("C_Spell.GetSpellTexture", sid)
	if not i then i = G.Call("GetSpellTexture", sid) end
	return i or 134400
end
-- alle Raidbuffs einer Aufnahme: was jemand hatte oder wem es fehlte
function X.buffSet(e)
	local miss, out, seen = {}, {}, {}
	for _, sid in ipairs(e.m or {}) do miss[sid] = true end
	local have = e.r
	if not have then
		have = {}
		for _, c in ipairs(RC.BuffColsNow()) do
			if c.kind ~= "cons" and c.e and c.e.spell and not miss[c.e.spell] then have[#have + 1] = c.e.spell end
		end
	end
	for _, sid in ipairs(have) do
		if not seen[sid] and not miss[sid] then seen[sid] = true out[#out + 1] = { sid, true } end
	end
	for _, sid in ipairs(e.m or {}) do
		if not seen[sid] then seen[sid] = true out[#out + 1] = { sid, false } end
	end
	return out
end
-- Auswahl pro Spieler und Ansicht ("c" Consumables, "b" Raidbuffs): Liste von Spell IDs, nil = automatisch
function X.pick(who, view)
	local _, d = logs()
	local p = who and d and d.rlogPick and d.rlogPick[who]
	local l = p and p[view == "b" and "b" or "c"]
	return (l and #l > 0) and l or nil
end
-- von Hand eingetragen: pro Raid, Spieler und Aufnahme
function X.fix(lg, who, t, sid, on)
	if sid == nil then return lg.fx and lg.fx[who] and lg.fx[who][t] end
	lg.fx = lg.fx or {}
	lg.fx[who] = lg.fx[who] or {}
	local f = lg.fx[who][t] or {}
	f[sid] = on or nil
	lg.fx[who][t] = next(f) and f or nil
	if not next(lg.fx[who]) then lg.fx[who] = nil end
	if not next(lg.fx) then lg.fx = nil end
	G.Changed()
end
-- alles, was in diesem Raid bei irgendwem vorkam (zum Auswaehlen)
function X.cands(lg, view)
	local seen, out = {}, {}
	local function add(sid) if sid and not seen[sid] then seen[sid] = true out[#out + 1] = sid end end
	for _, sn in ipairs(lg.s) do
		for _, e in pairs(sn.p) do
			if e.s == "a" then
				if view == "b" then for _, b in ipairs(X.buffSet(e)) do add(b[1]) end
				else for _, sid in ipairs(e.b or {}) do add(sid) end end
			end
		end
	end
	local function kind(sid) return view == "b" and 0 or (RC.ConsKind(sid) or 4) end
	table.sort(out, function(a, b)
		local ka, kb = kind(a), kind(b)
		if ka ~= kb then return ka < kb end
		return X.sname(a) < X.sname(b)
	end)
	return out
end
function X.pickMenu(anchor)
	local all = logs()
	local lg = all and state.logKey and all[state.logKey]
	local who, view = state.logWho, state.logView == "b" and "b" or "c"
	local _, d = logs()
	if not (lg and who and d) then return end
	local cur = X.pick(who, view) or {}
	local on = {}
	for _, sid in ipairs(cur) do on[sid] = true end
	local list = X.cands(lg, view)
	for _, sid in ipairs(cur) do
		local found = false
		for _, x in ipairs(list) do if x == sid then found = true break end end
		if not found then list[#list + 1] = sid end
	end
	local function save(newList)
		d.rlogPick = d.rlogPick or {}
		d.rlogPick[who] = d.rlogPick[who] or {}
		d.rlogPick[who][view] = (newList and #newList > 0) and newList or nil
		if not next(d.rlogPick[who]) then d.rlogPick[who] = nil end
		G.Changed()
		RC.draw()
	end
	local m = { { head = true, text = L.RC_LOG_PICK_HEAD:format(who) },
		{ text = L.RC_LOG_PICK_AUTO, active = #cur == 0, fn = function() save(nil) end } }
	for _, sid in ipairs(list) do
		m[#m + 1] = { text = X.sname(sid), active = on[sid], fn = function()
			local nl = {}
			-- Reihenfolge wie in der Liste, damit die Symbole immer gleich stehen
			for _, x in ipairs(list) do
				local want = on[x]
				if x == sid then want = not want end
				if want then nl[#nl + 1] = x end
			end
			save(nl)
			X.pickMenu(anchor)
		end }
	end
	T.Share.Menu(m, anchor)
end
-- Zusammenfassung eines Spielers in einem Raid
function X.stats(lg, name)
	local r = { n = 0, fl = 0, fd = 0, w = 0, wn = 0, rb = 0, dead = lg.dead[name] or 0, seen = 0, cls = nil }
	for _, sn in ipairs(lg.s) do
		local e = sn.p[name]
		if e then
			r.seen = r.seen + 1
			r.cls = r.cls or e.c
			if e.s == "a" then
				r.n = r.n + 1
				-- von Hand eingetragen zaehlt mit
				local fx = X.fix(lg, name, sn.t)
				local fl, fd, el, mi = e.fl, e.fd, 0, #(e.m or {})
				if fx then
					for _, sid in ipairs(e.b or {}) do if RC.ConsKind(sid) == 2 then el = el + 1 end end
					for sid in pairs(fx) do
						local k = RC.IsCons(sid) and RC.ConsKind(sid)
						if k == 1 then fl = 2 elseif k == 2 then el = el + 1 elseif k == 3 then fd = 1 end
					end
					if el >= 2 then fl = 2 end
					for _, sid in ipairs(e.m or {}) do if fx[sid] then mi = mi - 1 end end
				end
				if fl == 2 then r.fl = r.fl + 1 end
				if fd == 1 then r.fd = r.fd + 1 end
				if e.w then
					r.wn = r.wn + 1
					if (e.w[1] or 0) > 0 or (e.w[2] or 0) > 0 then r.w = r.w + 1 end
				end
				if mi <= 0 then r.rb = r.rb + 1 end
			end
		end
	end
	return r
end
function X.export(key, lg)
	local tab = ";"
	local lines = { table.concat({ L.RC_LOG_H_DATE, L.RC_LOG_H_RAID, L.RC_LOG_H_TIME, L.RC_LOG_H_WHY, L.RC_LOG_H_NAME, L.RC_LOG_H_CLASS,
		L.RC_LOG_H_STATUS, L.RC_LOG_H_FLASK, L.RC_LOG_H_ELIX, L.RC_LOG_H_FOOD, L.RC_LOG_H_OTHER, L.RC_LOG_H_WEAP, L.RC_LOG_H_MISS }, tab) }
	for _, sn in ipairs(lg.s) do
		local names = {}
		for n in pairs(sn.p) do names[#names + 1] = n end
		table.sort(names)
		for _, n in ipairs(names) do
			local e = sn.p[n]
			local kinds = { {}, {}, {}, {} }
			for _, sid in ipairs(e.b or {}) do
				local k = RC.ConsKind(sid)
				local col = k == 1 and 1 or k == 2 and 2 or k == 3 and 3 or 4
				kinds[col][#kinds[col] + 1] = X.sname(sid)
			end
			local wl = {}
			for _, id in ipairs(e.w or {}) do
				if id > 0 then local _, nm = RC.WeaponInfo(id) wl[#wl + 1] = nm end
			end
			local ml = {}
			for _, sid in ipairs(e.m or {}) do ml[#ml + 1] = X.sname(sid) end
			local row = { date("%d.%m.%Y", sn.t), lg.z, date("%H:%M", sn.t), X.whyLong(sn, true), n, e.c or "",
				L["RC_LOG_S_" .. e.s], table.concat(kinds[1], ", "), table.concat(kinds[2], ", "), table.concat(kinds[3], ", "),
				table.concat(kinds[4], ", "), e.s == "a" and (e.w and table.concat(wl, ", ") or "?") or "", table.concat(ml, ", ") }
			for i, v in ipairs(row) do row[i] = tostring(v):gsub(";", ",") end
			lines[#lines + 1] = table.concat(row, tab)
		end
	end
	RC.ShowText(lines, L.RC_LOG_X_TITLE:format(lg.z, X.dayText(lg)), L.RC_LOG_X_HINT, "\n")
end
lExp:SetScript("OnClick", function()
	local all = logs()
	local lg = all and state.logKey and all[state.logKey]
	if lg then X.export(state.logKey, lg) end
end)
function RC.DrawLog(lst, sumText, footText)
	local all = logs() or {}
	footText:SetText(L.RC_LOG_FOOT)
	local lg = state.logKey and all[state.logKey]
	if state.logKey and not lg then state.logKey, state.logWho = nil, nil end
	RC.LogWidgets(true)
	if not lg then
		local keys = {}
		for k in pairs(all) do keys[#keys + 1] = k end
		table.sort(keys, function(a, b) return (all[a].t0 or 0) > (all[b].t0 or 0) end)
		sumText:SetText(L.RC_LOG_TOP)
		lst:Set(#keys, function(r, i)
			local x = all[keys[i]]
			local ppl = {}
			for _, sn in ipairs(x.s) do for n in pairs(sn.p) do ppl[n] = true end end
			local np = 0
			for _ in pairs(ppl) do np = np + 1 end
			r.hasIcon = false
			r.rightPad = 0
			r.text:SetText(x.z .. "   |cff808080" .. X.dayText(x) .. "|r")
			r.text:SetTextColor(1, 0.82, 0)
			r.right:SetText(L.RC_LOG_COUNT:format(#x.s, np))
			r:SetScript("OnEnter", nil)
			r:SetScript("OnClick", function() state.logKey, state.logWho = keys[i], nil RC.draw() end)
		end, L.RC_LOG_NONE)
		return
	end
	if state.logWho then
		local who = state.logWho
		local snaps = {}
		for _, sn in ipairs(lg.s) do if sn.p[who] then snaps[#snaps + 1] = sn end end
		sumText:SetText(who .. "   |cff808080" .. lg.z .. " " .. X.dayText(lg) .. "|r")
		lst:Set(#snaps, function(r, i)
			local sn = snaps[i]
			local e = sn.p[who]
			r.hasIcon = false
			r.rightPad = 0
			r.text:SetText(date("%H:%M", sn.t) .. "  " .. (L["RC_LOG_WS_" .. sn.w] or ""))
			-- Boss rechts, damit die Symbole Platz haben
			local bossTx = sn.boss and ("|cffffd100" .. sn.boss .. "|r" .. (sn.wipe and ("  |cffff4040" .. L.RC_LOG_WIPE .. "|r") or "")) or ""
			r.text:SetTextColor(1, 1, 1)
			local k, x = 0, 0
			local function put(tex, col, tip)
				k = k + 1
				local ic = rowIcon(r, k, x)
				x = x + ICON + GAP
				ic.icon:SetTexture(tex)
				ic.bg:SetColorTexture(col[1], col[2], col[3], 1)
				ic.icon:SetDesaturated(false)
				ic:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
					GameTooltip:AddLine(tip, 1, 1, 1)
					GameTooltip:Show()
				end)
				ic:SetScript("OnClick", nil)
				ic:Show()
				return ic
			end
			local fx = e.s == "a" and X.fix(lg, who, sn.t) or nil
			-- fehlt: rot, Klick traegt es von Hand ein. Von Hand eingetragen: gruen, Klick nimmt es wieder weg
			local function miss(sid)
				if fx and fx[sid] then
					local ic = put(X.sicon(sid), GREEN, L.RC_LOG_FIXED:format(X.sname(sid)) .. "\n|cff888888" .. L.RC_LOG_FIX_UNDO .. "|r")
					ic:SetScript("OnClick", function() X.fix(lg, who, sn.t, sid, false) RC.draw() end)
				else
					local ic = put(X.sicon(sid), RED, L.RC_LOG_NO:format(X.sname(sid)) .. "\n|cff888888" .. L.RC_LOG_FIX .. "|r")
					ic.icon:SetDesaturated(true)
					ic:SetScript("OnClick", function() X.fix(lg, who, sn.t, sid, true) RC.draw() end)
				end
			end
			local pk = e.s == "a" and X.pick(who, state.logView) or nil
			if pk then
				-- selbst gewaehlt: genau diese, in fester Reihenfolge
				local has = {}
				if state.logView == "b" then
					for _, b in ipairs(X.buffSet(e)) do if b[2] then has[b[1]] = true end end
				else
					for _, sid in ipairs(e.b or {}) do has[sid] = true end
				end
				for _, sid in ipairs(pk) do
					if has[sid] then put(X.sicon(sid), GREEN, X.sname(sid)) else miss(sid) end
				end
				if state.logView ~= "b" and e.w then
					for _, id in ipairs(e.w) do
						if id > 0 then
							local ic, nm = RC.WeaponInfo(id)
							put(ic, GREEN, nm)
						end
					end
				end
				r.right:SetText(bossTx)
			elseif e.s == "a" and state.logView == "b" then
				-- nur Raidbuffs: was er hatte gruen, was fehlte rot (Reihenfolge fest ueber alle Aufnahmen)
				for _, b in ipairs(X.buffSet(e)) do
					local sid = b[1]
					if b[2] then put(X.sicon(sid), GREEN, X.sname(sid))
					else miss(sid) end
				end
				r.right:SetText(bossTx)
			elseif e.s == "a" then
				-- Consumables: immer alle Plaetze (Flaeschchen oder 2 Elixiere, Essen, Waffe), fehlende als rotes Fragezeichen
				local Q = "Interface\\Icons\\INV_Misc_QuestionMark"
				local function hole(text)
					local ic = put(Q, RED, L.RC_LOG_NO:format(text) .. "\n|cff888888" .. L.RC_LOG_HOLE .. "|r")
					ic.icon:SetDesaturated(true)
					ic:SetScript("OnClick", function() X.pickMenu(lPick) end)
				end
				local by = { {}, {}, {}, {} }
				for _, sid in ipairs(e.b or {}) do
					local kd = RC.ConsKind(sid)
					local t = kd == 1 and by[1] or kd == 2 and by[2] or kd == 3 and by[3] or by[4]
					t[#t + 1] = sid
				end
				for _, sid in ipairs(by[1]) do put(X.sicon(sid), GREEN, X.sname(sid)) end
				for _, sid in ipairs(by[2]) do put(X.sicon(sid), GREEN, X.sname(sid)) end
				if #by[1] == 0 and #by[2] == 0 then hole(L.RC_C_flask) end
				if #by[3] > 0 then for _, sid in ipairs(by[3]) do put(X.sicon(sid), GREEN, X.sname(sid)) end
				else hole(L.RC_C_food) end
				if e.w then
					local any = false
					for _, id in ipairs(e.w) do
						if id > 0 then
							local ic, nm = RC.WeaponInfo(id)
							put(ic, GREEN, nm)
							any = true
						end
					end
					if not any then hole(L.RC_LOG_H_WEAP) end
				end
				for _, sid in ipairs(by[4]) do put(X.sicon(sid), GREEN, X.sname(sid)) end
				r.right:SetText(bossTx)
			else
				r.right:SetText((bossTx ~= "" and (bossTx .. "   ") or "") .. "|cff808080" .. L["RC_LOG_S_" .. e.s] .. "|r")
			end
			r:SetScript("OnEnter", nil)
			r:SetScript("OnClick", nil)
		end, L.RC_NONE)
		return
	end
	local names = {}
	for _, sn in ipairs(lg.s) do
		for n in pairs(sn.p) do
			if not names[n] and (not state.filter or n:lower():find(state.filter, 1, true)) then names[n] = true end
		end
	end
	local rows = {}
	for n in pairs(names) do rows[#rows + 1] = { name = n, st = X.stats(lg, n) } end
	table.sort(rows, function(a, b) return a.name < b.name end)
	sumText:SetText(lg.z .. "   |cff808080" .. X.dayText(lg) .. "   " .. L.RC_LOG_COUNT:format(#lg.s, #rows) .. "|r")
	lst:Set(#rows, function(r, i)
		local e = rows[i]
		local st = e.st
		r.hasIcon = false
		r.rightPad = 0
		r.text:SetText(e.name)
		r.text:SetTextColor(classColor(st.cls))
		local function frac(a, b)
			if b == 0 then return "|cff808080-|r" end
			local q = a / b
			local c = q >= 0.9 and "40ff40" or q >= 0.6 and "ffd100" or "ff4040"
			return "|cff" .. c .. a .. "/" .. b .. "|r"
		end
		r.right:SetText(L.RC_LOG_LINE:format(frac(st.fl, st.n), frac(st.fd, st.n), frac(st.w, st.wn), frac(st.rb, st.n))
			.. (st.dead > 0 and ("  |cffff4040" .. L.RC_LOG_DEAD:format(st.dead) .. "|r") or ""))
		r:SetScript("OnEnter", nil)
		r:SetScript("OnClick", function() state.logWho = e.name RC.draw() end)
	end, L.RC_NONE)
end
end
------------------------------------------------------------
-- OXM Daten: die Aufstellung aus OXM mit Gear und VZ. Die Daten holt ein Script auf dem PC
-- (zusatz tools, OXM Aufstellung holen) ins lokale Addon KeineZeitGuildExtern. Nichts davon kommt ins Paket.
-- Mit Haken unter Scannen erscheinen sie in Gear und VZ wie gescannte Spieler
------------------------------------------------------------
do -- eigener Block, sonst zu viele lokale Namen in der Datei
local function oxm()
	local d = db()
	local x = KeineZeitGuildExtern_OXMRoster
	if not (d and d.oxmShow) then return nil end
	return type(x) == "table" and type(x.members) == "table" and x or nil
end
-- Spec aus OXM zum Talentbaum (Reihenfolge wie im Spiel), damit die eigenen BiS VZ Listen greifen
local TREES = {
	WARRIOR = { "arms", "fury", "prot" }, PALADIN = { "holy", "prot", "retri" }, HUNTER = { "beast", "marks", "surv" },
	ROGUE = { "assa", "combat", "sub" }, PRIEST = { "disc", "holy", "shadow" }, SHAMAN = { "elem", "enh", "resto" },
	MAGE = { "arcane", "fire", "frost" }, WARLOCK = { "affl", "demo", "destr" }, DRUID = { "bal", "feral|guardian|bear|cat", "resto" },
}
local function treeOf(cls, spec)
	local s = (spec or ""):lower()
	for i, pat in ipairs(TREES[cls] or {}) do
		for p in pat:gmatch("[^|]+") do
			if s:find(p, 1, true) then return i end
		end
	end
	return nil
end
-- Gear aus OXM als Eintrag wie ein Scan: { c, tree, g = { [Platz] = { Item, VZ } }, t, src = "oxm" }
local cache
function RC.OxmInfos()
	local x = oxm()
	if not x then return {} end
	if cache and cache.x == x then return cache.p end
	local p = {}
	for _, m in ipairs(x.members) do
		local name, cls, spec, gear, gt, lvl = m[1], m[2], m[3], m[6], m[7], m[8]
		if type(name) == "string" and type(gear) == "table" and next(gear) then
			local g = {}
			for slot, v in pairs(gear) do
				if type(slot) == "number" and slot >= 1 and slot <= 18 and type(v) == "table" and v[1] then
					g[slot] = { v[1], (v[2] and v[2] > 0) and v[2] or nil }
				end
			end
			p[name] = { c = cls, tree = treeOf(cls, spec), g = g, t = (type(gt) == "number" and gt > 0) and gt or x.t, src = "oxm",
				lvl = (type(lvl) == "number" and lvl > 0) and lvl or nil, gu = true }
		end
	end
	cache = { x = x, p = p }
	return p
end
-- gescannt oder aus OXM: das neuere zaehlt (OXM nur mit Haken)
function RC.BestInfo(name)
	local d = db()
	local mine = d and d.p[name]
	local ox = RC.OxmInfos()[name]
	if mine and mine.g and (not ox or (mine.t or 0) >= (ox.t or 0)) then return mine end
	return ox or mine
end
end
page:SetScript("OnShow", draw)
T.AddPage("rcheck", page, draw)
-- waehrend gescannt wird, die Anzeige nachziehen
C_Timer.NewTicker(2, function()
	if page:IsVisible() and running and not state.view then draw() end
end)
G.OnChange(function()
	if lc:IsShown() then lc.Draw() end
end)

if type(L.KT_HELP) == "table" then
	local de = not G.Lang or G.Lang() == "de"
	L.KT_HELP.rcheck = de and {
		{ "Worum geht es", "Prüft im Raid Gear und Verzauberungen von allen. Die anderen brauchen kein Addon: das Tool betrachtet einen nach dem anderen, ausserhalb vom Kampf und in etwa 30 Metern." },
		{ "Gear und VZ", "Gear zeigt pro Spieler alle Plätze, mit der Maus darüber das Item. VZ zeigt nur die Plätze mit Verzauberung: grün passt, rot fehlt, gelb ist eine andere. Klick auf einen Spieler zeigt ihn wie bei BiS Listen." },
		{ "Eigene Listen", "Unter BiS VZ bei einer Klasse auf + klicken, Namen geben, dann jeden Platz einstellen. Mit Haken bei der Skillung gilt die Liste automatisch. Beim Wählen macht das kleine + eine Alternative, die auch grün zählt. Import holt die VZ aus einem WowSims Export." },
		{ "Filter", "Im Reiter VZ: sortieren, nur offene zeigen oder günstige VZ bis zu einem Preis suchen. Text zum Schicken macht pro Spieler einen Block, eine Zeile pro Gegenstand mit ca Kosten. Rechtsklick auf einen Spieler: nur seine Zeile." },
		{ "Abfragen", "Unter Scannen fragt Alle mit Addon abfragen die ganze Gilde: wer das Addon hat und maximale Stufe ist, schickt sein Gear, sobald er nicht im Kampf ist. Offiziere teilen sich beim Einloggen, was bis 24 Stunden alt ist. Wer 14 Tage nicht gescannt wurde, fliegt aus der Liste." },
		{ "BiS Listen", "In BiS Listen beim Spieler: BiS VZ prüfen zeigt, ob seine geplanten Verzauberungen zur Vorlage passen." },
	} or {
		{ "What is it", "Checks gear and enchants of everyone in the raid. Others need no addon: the tool inspects one after another, out of combat and within about 30 yards." },
		{ "Gear and Ench", "Gear shows all slots per player, hover for the item. Ench shows only slots with an enchant: green fits, red missing, yellow different. Click a player to view them like in BiS lists." },
		{ "Own lists", "Under BiS ench click + at a class, give a name, then set each slot. Check a spec and the list applies by itself. When choosing, the small + adds an alternative that counts green too. Import takes the enchants from a WowSims export." },
		{ "Filter", "In the Ench tab: sort, show only open ones or find cheap enchants up to a price. Text to send makes a block per player, one line per item with rough cost. Right click a player: only their line." },
		{ "Ask", "Under Scan, Ask everyone with the addon asks the whole guild: whoever has the addon and is max level sends their gear once out of combat. Officers share what is up to 24 hours old at login. Whoever was not scanned for 14 days drops off the list." },
		{ "BiS lists", "In BiS lists on a player: Check BiS enchants shows whether their planned enchants match the template." },
	}
end

T.Register({
	key = "rcheck",
	order = 7,
	icon = "Interface\\Icons\\INV_Enchant_EssenceMagicLarge",
	name = function() return L.RC_NAME end,
	desc = function() return L.RC_DESC end,
	enable = function(on) RC.Enable(on) end,
	officer = true,
	visible = function() return isOfficer() end,
	rank = {
		get = function() return rankSetting() end,
		set = function(n)
			local d, b = db(), B()
			local g = b and b.Guild and b.Guild()
			if not d or not g then return end
			d.rank = d.rank or {}
			-- nie unter den eigenen Rang, sonst sperrt man sich aus
			local mine = b.MyRank and b.MyRank() or 0
			d.rank[g] = math.max(mine, math.min(n, b.MaxRank and b.MaxRank() or n))
			G.Changed()
		end,
		canEdit = function() local b = B() return b and b.IsOfficer and b.IsOfficer() or false end,
		label = function()
			local b = B()
			return (L.KT_RANK_SEE or "%s"):format(b and b.RankName and b.RankName(rankSetting()) or "?")
		end,
	},
})

-- fuer die Einfuehrung (Tour.lua)
function RC.TourParts()
	return { scanBtn = scanBtn, mGear = mGear, mVz = mVz, edBtn = edBtn, cParty = cParty, search = search,
		backBtn = backBtn, vPreset = vPreset, list = list, ep = ep, epList = epList, menu = menu, state = state,
		epMake = epMake, epRows = epRows }
end
