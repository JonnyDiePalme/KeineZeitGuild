-- Keine Zeit Guild: Grundfenster der Gilde. Start, Hilfen, Texte, Minimap Knopf.
-- Die einzelnen Teile (Berufe, Gildenbank ...) sind eigene Addons und tragen sich hier ein.
local ADDON, NS = ...
-- alle Teile arbeiten mit derselben Tabelle
KeineZeitGuild = NS

NS.CHAT = "|cffc41e3aKeine Zeit:|r "
NS.CHAT_BASE = NS.CHAT
NS.ICON = "Interface\\AddOns\\KeineZeitGuild\\Media\\minimap.png"

function NS.Secret(v) return issecretvalue ~= nil and issecretvalue(v) end

local function pack(...) return { n = select("#", ...), ... } end

-- diese alten Funktionen fehlen auf Forever, gleichwertig sind die in C_Item (gleiche Werte in gleicher Reihenfolge)
local ALT = { GetItemInfo = true, GetItemCount = true, GetItemSpell = true }
-- sicherer Aufruf ueber den Pfad, gibt bei Fehler oder fehlender Funktion nichts zurueck
function NS.Call(path, ...)
	local f = _G
	for part in path:gmatch("[^%.]+") do
		f = type(f) == "table" and f[part] or nil
	end
	if type(f) ~= "function" and ALT[path] and type(C_Item) == "table" then f = C_Item[path] end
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
-- der echte eigene Name, auch waehrend einer Tour. Die Demo Welt der Berufe ersetzt NS.Me durch einen
-- erfundenen Namen, alles was etwas speichert oder verschickt, nimmt deshalb diesen hier
NS.RealMe = NS.Me

function NS.Now() return NS.Call("GetServerTime") or time() end

------------------------------------------------------------
-- Taschen Nummern fuer alle Teile. Forever hat zusaetzlich eine Reagenzientasche (eigener Platz),
-- dann fangen die Bank Taschen eine Nummer spaeter an
------------------------------------------------------------
local function bagEnum(k) return Enum and Enum.BagIndex and Enum.BagIndex[k] end
function NS.LastBag()
	local last = NUM_BAG_SLOTS or 4
	local reagent = bagEnum("ReagentBag") or NUM_TOTAL_EQUIPPED_BAG_SLOTS
	if type(reagent) == "number" and reagent > last then last = reagent end
	-- ohne Angabe: liegt die erste Bank Tasche weiter hinten, ist der Platz dazwischen die Reagenzientasche
	local bank1 = bagEnum("BankBag_1")
	if type(bank1) == "number" and bank1 - 1 > last then last = bank1 - 1 end
	return last
end
-- eigene Taschen (Rucksack, Taschen, Reagenzientasche)
function NS.BagIds()
	local out = {}
	for b = 0, NS.LastBag() do out[#out + 1] = b end
	return out
end
-- Bank: Hauptfach und Bank Taschen
function NS.BankBagIds()
	local out = { BANK_CONTAINER or -1 }
	local first = bagEnum("BankBag_1") or (NS.LastBag() + 1)
	for b = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do out[#out + 1] = b end
	return out
end

-- Name ohne Realm Anhang
function NS.Short(name)
	if type(name) ~= "string" then return name end
	return (name:gsub("%-[^%-]+$", ""))
end

------------------------------------------------------------
-- Meldungen an die Fenster (entprellt)
------------------------------------------------------------
-- P5: NS.Changed(kind) sagt, was sich geaendert hat ("prof" Berufe aus der Gilde, "bank" Gildenbank aus der Gilde).
-- Ohne Angabe gilt alles. Ein Teil kann mit NS.OnChange(fn, { prof = true }) Arten auslassen, die ihn nicht angehen
local listeners, pending, dirty = {}, false, {}
function NS.OnChange(fn, ignore) listeners[#listeners + 1] = { fn = fn, ignore = ignore } end
local function fire()
	local d = dirty
	dirty = {}
	for _, l in ipairs(listeners) do
		local skip = l.ignore ~= nil and not d.all
		if skip then
			for k in pairs(d) do
				if not l.ignore[k] then skip = false break end
			end
		end
		if not skip then pcall(l.fn) end
	end
end
-- Items, die gerade in Massen gelesen werden (Item Daten): dafuer zeichnet kein Teil etwas neu
NS.bulkItem = {}
function NS.Changed(kind)
	NS.version = (NS.version or 0) + 1
	dirty[kind or "all"] = true
	if pending then return end
	pending = true
	C_Timer.After(0.2, function()
		pending = false
		-- im Kampf nicht neu zeichnen, das holt der Kampfende nach
		if InCombatLockdown and InCombatLockdown() then
			NS.combatDirty = true
			return
		end
		fire()
	end)
end
local cev = CreateFrame("Frame")
cev:RegisterEvent("PLAYER_REGEN_ENABLED")
cev:SetScript("OnEvent", function()
	if NS.combatDirty then
		NS.combatDirty = false
		NS.version = (NS.version or 0) + 1
		fire()
	end
end)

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
	NEWS_TITLE = "Keine Zeit Guild %s: Was ist neu", NEWS_OK = "Alles klar", NEWS_OPEN = "Fenster öffnen",
	OPT_LANG = "Sprache", OPT_AUTO = "Automatisch", OPT_THEME = "Aussehen", OPT_SCALE = "Grösse",
	OPT_RESET_WIN = "Fenster zurücksetzen", OPT_MINIMAP = "Minimap Knopf anzeigen",
	GUILD_VIEW = "Gilde: %s", GUILD_VIEW_TIP = "Welche Gilde du anschaust. Online und offline gibt es nur für die Gilde, in der du gerade bist, bei der anderen siehst du den letzten Stand.", GUILD_NOW = "(hier eingeloggt)",
	OPT_OFA = "In OneForAll anzeigen",
	OPT_OFA_TIP = "Alles läuft dann im Fenster von OneForAll, im Reiter Plugins (Puzzle Symbol) gibt es eine Karte pro Teil. Der Minimap Knopf, /keinezeit oder /kg öffnen weiterhin das eigene Fenster, falls dort mal etwas nicht geht.",
	OPT_OFA_RELOAD = "Damit das wirkt, muss das Interface neu geladen werden. Jetzt neu laden?",
	OPT_MINIMAP_TIP = "Ohne Knopf öffnest du das Fenster mit /keinezeit oder kurz /kg.",
	GENERAL_HINT = "Diese Einstellungen gelten für alle Teile vom Gilden Addon.",
	HISTORY = "Versionsverlauf",
	NEW_VERSION = "Jemand in der Gilde hat schon Version %s, du hast %s. Bitte auf CurseForge aktualisieren, sonst fehlen dir Funktionen.",
	LAST_ERROR = "Letzter Fehler", NO_ERROR = "keiner",
}, {
	TITLE = "Keine Zeit Guild", SETTINGS = "Settings", GENERAL = "General",
	MM_LEFT = "Left click: window", MM_DRAG = "Drag: move",
	NEWS_TITLE = "Keine Zeit Guild %s: what is new", NEWS_OK = "Got it", NEWS_OPEN = "Open window",
	OPT_LANG = "Language", OPT_AUTO = "Automatic", OPT_THEME = "Look", OPT_SCALE = "Size",
	OPT_RESET_WIN = "Reset window", OPT_MINIMAP = "Show minimap button",
	GUILD_VIEW = "Guild: %s", GUILD_VIEW_TIP = "Which guild you look at. Online and offline only exist for the guild you are in right now, for the other one you see the last known state.", GUILD_NOW = "(logged in here)",
	OPT_OFA = "Show inside OneForAll",
	OPT_OFA_TIP = "Everything then runs in the OneForAll window, the Plugins tab (jigsaw symbol) gets one card per part. The minimap button, /keinezeit or /kg still open the own window, in case something does not work there.",
	OPT_OFA_RELOAD = "The interface has to be reloaded for this. Reload now?",
	OPT_MINIMAP_TIP = "Without the button, open the window with /keinezeit or short /kg.",
	GENERAL_HINT = "These settings apply to all parts of the guild addon.",
	HISTORY = "Version history",
	NEW_VERSION = "Someone in the guild already has version %s, you have %s. Please update on CurseForge, otherwise you miss features.",
	LAST_ERROR = "Last error", NO_ERROR = "none",
})

-- Versionsverlauf: sehr knapp, nur was fuer die Spieler wichtig ist. Neueste Version zuoberst
NS.History = {
	{ "1.7.6",
		de = {
			"AH Preise: Dein eigener Scan mit Auctionator gilt sofort, auch wenn das Auktionshaus noch offen ist. Der offene Einkaufszettel zieht von selbst nach",
			"AH Preise: Alte Preise überschreiben keine neueren aus der Gilde mehr. Ganz wirkt das, wenn alle diese Version haben",
		},
		en = {
			"AH prices: your own Auctionator scan counts right away, even while the auction house is still open. The open shopping list updates by itself",
			"AH prices: old prices no longer overwrite newer ones from the guild. This works fully once everyone has this version",
		},
	},
	{ "1.7.5",
		de = {
			"BiS Gear: Bei über 200 Items steht jetzt, woher sie kommen, die meisten aus BD, Hyjal und Onyxia. PvP Items sind als PvP angeschrieben",
			"Raid Consumables: Mehr Vorschläge für Schutz Krieger und Magier, eine neue Rolle, Werte auf dem neusten Stand",
			"Daten aus WowSims Forever vom 30.12.2026. Neue Daten kommen ab jetzt von selbst über die Gilde, ohne neue Version vom Addon",
			"Einkaufszettel: Stellt ein Twink etwas für dich her, bleibt bei ihm, was er dafür schon hat. Es geht nur noch hin, was ihm fehlt, und was unterwegs ist, zählt mit",
			"Weniger Datenverkehr: In den ersten Minuten nach dem Einloggen, beim Bauen einer Gruppe und beim Flüstern wartet das Addon mit allem, was Zeit hat. Dazu wird viel weniger doppelt geschickt",
			"Einkaufszettel: Stellt ein Twink Consumables für dich her, steht der Auftrag jetzt auf seinem Zettel, mit Material und Knopf. Was er gemacht hat, zählt sofort bei dir, und er schickt es mit einem Klick zurück",
		},
		en = {
			"BiS Gear: more than 200 items now show where they come from, most of them from The Barrow Deeps, Hyjal and Onyxia. PvP items are marked as PvP",
			"Raid Consumables: more suggestions for Protection Warriors and Mages, one new scroll, updated values",
			"Data from WowSims Forever as of 30.12.2026. From now on new data arrives through the guild, without a new addon version",
			"Shopping list: when an alt crafts something for you, he keeps the mats he already has. Only what he is missing gets sent, and mail on its way counts",
			"Less traffic: during the first minutes after logging in, while a group is forming and while you whisper, the addon holds back everything that can wait. Far less data is sent twice",
			"Shopping list: when an alt crafts consumables for you, his list now shows the order with its mats and a button. What he crafted counts for you right away and he can mail it back with one click",
		},
	},
	{ "1.7.4",
		de = {
			"Einkaufszettel: Schickt dir ein Hersteller etwas per Post, sind seine Mats jetzt abgebucht, nicht nur beim Handeln",
			"Einkaufszettel: Im Menü vom grünen + kannst du vergessen, was noch bei jemandem liegt",
			"Einkaufszettel: Den Knopf für den Brief gibt es jetzt auch bei Material, das jemand für dich herstellt",
			"Handel: Der Knopf Mats einlegen nimmt jetzt die richtige Menge, auch bei Rezepten und Consumables zusammen",
			"Einkaufszettel: Holt nicht mehr aus Bank und Post, was schon beim Hersteller liegt",
			"Kleine Fehler behoben, kleine Verbesserungen",
		},
		en = {
			"Shopping list: when a crafter mails you the finished items, their mats are now taken off the list, not only when trading",
			"Shopping list: the menu of the green + lets you forget what is still with someone",
			"Shopping list: materials someone crafts for you now also get the button for the letter",
			"Trading: the button Put mats in now uses the right amount, also for recipes and consumables together",
			"Shopping list: no longer takes from bank and mail what the crafter already has",
			"Small bug fixes and improvements",
		},
	},
	{ "1.7.3",
		de = {
			"Neu: BiS Gear unter Tools. Deine Wunschausrüstung pro Char, eine Liste für MS und eine für OS, mit Verzauberungen. Erscheint, sobald ein Offizier online ist",
			"BiS Gear: Liste aus WowSims importieren oder Items mit Shift Klick in die Plätze legen. Rot fehlt dir noch, ein Klick auf den Platz zeigt, woher es kommt und wer es herstellen kann",
			"BiS Gear: Droppt etwas von deiner Liste, bekommst du einen Hinweis. Die Liste sehen nur du und die Offiziere, ihre Vorschläge nimmst du an oder lehnst ab",
			"Consumables, Raid Consumables und Raidbuffs: Der Import prüft jetzt alles genau, ein kaputter Text kann keine Fenster mehr verstellen",
			"Raidbuffs: Hat ein Import das Fenster schon kaputt gemacht, stellt es sich beim Einloggen selbst zurück",
		},
		en = {
			"New: BiS Gear under Tools. Your wish gear per char, one list for MS and one for OS, with enchants. Shows up as soon as an officer is online",
			"BiS Gear: import a list from WowSims or put items into the slots with shift click. Red is still missing, a click on the slot shows where it comes from and who can craft it",
			"BiS Gear: you get a hint when something from your list drops. Only you and the officers see the list, you accept or reject their suggestions",
			"Consumables, raid consumables and raid buffs: the import now checks everything, a broken text can no longer mess up your windows",
			"Raid buffs: if an import already broke the window, it resets itself when you log in",
		},
	},
	{ "1.7.2",
		de = {
			"Einkaufszettel: Händler Ware kommt nur noch aus dem Auktionshaus, wenn dort viel davon liegt und sie dort meistens günstiger ist",
			"Einkaufszettel: Ware in Packungen kauft das Addon beim Händler auch einzeln, wenn das Gold nicht für die ganze Packung reicht",
			"Berufe: Verzauberungen zeigen keine falsche Stückzahl mehr",
		},
		en = {
			"Shopping list: vendor goods only come from the auction house if there are plenty and they are usually cheaper there",
			"Shopping list: goods sold in packs are bought one by one at the vendor if your gold is not enough for a full pack",
			"Professions: enchants no longer show a wrong amount",
		},
	},
	{ "1.7.1",
		de = {
			"Einkaufszettel: neuer Knopf Import Export, bringt deine Liste auf die Webseite, von dort ins Spiel oder zu jemand anderem",
			"Einkaufszettel: Menge bei Consumables mit + und - ändern, Rechtsklick für 10",
			"Einkaufszettel, Planen: Maus auf dem Preis zeigt die Kurve mit dem günstigsten Wochentag",
			"Consumables: Schalter Beide Specs für die Einkaufsliste",
			"Kleine Verbesserungen und kleine Fehler behoben",
		},
		en = {
			"Shopping list: new button Import Export, takes your list to the website, from there into the game or to someone else",
			"Shopping list: change the amount of consumables with + and -, right click for 10",
			"Shopping list, Plan: mouse over the price shows the curve with the cheapest weekday",
			"Consumables: switch Both specs for the shopping list",
			"Small improvements and small bug fixes",
		},
	},
	{ "1.7.0",
		de = {
			"Einkaufszettel: neuer Reiter Planen, zeigt den günstigsten Weg und den besten Tag zum Kaufen",
			"Einkaufszettel: Import von der Webseite, mit einer Auctionator Liste pro Tag",
			"AH Preis Verlauf: die ganze Gilde hat jetzt die gleichen Preise und die gleiche Prognose, dazu feinere Stufen",
			"Gildenbank: Statistik als Kurve für Gold und Items, Bestand mit Unterkategorien",
			"Loot Regeln: Bedingungen wirken jetzt",
			"Kleine Verbesserungen und kleine Fehler behoben",
		},
		en = {
			"Shopping list: new tab Plan, shows the cheapest way and the best day to buy",
			"Shopping list: import from the website, with one Auctionator list per day",
			"AH price history: the whole guild now has the same prices and the same forecast, with finer steps",
			"Guild bank: statistics as a curve for gold and items, stock with subcategories",
			"Loot Rules: conditions work now",
			"Small improvements and small bug fixes",
		},
	},
	{ "1.6.10",
		de = {
			"AH Preis Verlauf: zeigt unten, wie lange der letzte Scan her ist",
			"Kleine Verbesserungen",
		},
		en = {
			"AH price history: shows at the bottom how long ago the last scan was",
			"Small improvements",
		},
	},
	{ "1.6.9",
		de = {
			"Einkaufszettel: zeigt Consumables, die schon in der Post oder bei einem Twink liegen",
			"\"Aus Post holen\" nimmt sie gleich mit, vom Twink lassen sie sich anfordern",
		},
		en = {
			"Shopping list: shows consumables that are already in your mail or with an alt",
			"\"Take from mail\" gets them too, and you can have an alt send them",
		},
	},
	{ "1.6.8",
		de = {
			"AH Preis Verlauf: Maus auf einen Preis zeigt die Linie, 3 bis 30 Tage",
			"Dazu eine Prognose, wie tief der Preis bald fällt",
			"Brief an den Hersteller: Anfang und Schluss in den Einstellungen änderbar",
			"Einkaufszettel: vergisst nicht mehr, was schon beim Hersteller liegt",
			"Einkaufszettel: von Hand eintragen, dass einer schon alle Mats hat",
			"Kleine Verbesserungen",
		},
		en = {
			"AH price history: hover a price to see the line, 3 to 30 days",
			"Plus a forecast of how low the price will drop soon",
			"Mail to the crafter: first and last line can be changed in the settings",
			"Shopping list: no longer forgets what the crafter already has",
			"Shopping list: mark by hand that someone already has all mats",
			"Small improvements",
		},
	},
	{ "1.6.7",
		de = {
			"Einkaufszettel: Rezepte aufklappen zeigt, was sie brauchen",
			"Einkaufszettel: bei Material zeigt der Pfeil, wofür es gebraucht wird",
		},
		en = {
			"Shopping list: open a recipe to see what it needs",
			"Shopping list: the arrow at materials shows what they are needed for",
		},
	},
	{ "1.6.6",
		de = {
			"Einkaufszettel: Material, das jemand aus der Gilde herstellen kann, lässt sich herstellen lassen, mit Handeln",
			"Einkaufszettel: alles Herstellbare steht oben bei den Zwischenprodukten",
			"Händlerpreise: der günstigste gesehene Preis zählt, beim H mit Preis pro Händler",
			"Kleine Verbesserungen",
		},
		en = {
			"Shopping list: material a guild member can craft can be crafted by them, with Trade",
			"Shopping list: everything craftable is shown at the top under intermediates",
			"Vendor prices: the cheapest price seen counts, H shows the price per vendor",
			"Small improvements",
		},
	},
	{ "1.6.5",
		de = {
			"Loot Regeln: Bedingungen für ganze Arten von Items, zb grau unter 30 Silber löschen",
			"Loot Regeln: neue Regel Behalten, solche Items werden nie verkauft oder gelöscht",
			"Loot Regeln: Berufswerkzeuge sind vor Bedingungen geschützt",
		},
		en = {
			"Loot Rules: conditions for whole kinds of items, eg delete grey under 30 silver",
			"Loot Rules: new rule Keep, such items are never sold or deleted",
			"Loot Rules: profession tools are protected from conditions",
		},
	},
	{ "1.6.4",
		de = {
			"Kleine Verbesserungen",
		},
		en = {
			"Small improvements",
		},
	},
	{ "1.6.3",
		de = {
			"Einkaufszettel: Klick auf H zeigt die Händler, der nächste ist markiert",
		},
		en = {
			"Shopping list: click H to see the vendors, the nearest one is marked",
		},
	},
	{ "1.6.2",
		de = {
			"Gildenbank: Klick auf ein Item zeigt rechts seinen Verlauf mit rein, raus und Ausgleich",
			"Gildenbank: doppelte Einträge im Verlauf werden einmal aufgeräumt und kommen nicht mehr dazu",
			"Berufe: Klick auf H zeigt die Händler für das Rezept, der nächste ist markiert",
			"Berufe: gelernte Händler werden mit der Gilde geteilt",
			"Kleine Verbesserungen",
		},
		en = {
			"Guild bank: click an item to see its history on the right with in, out and adjustment",
			"Guild bank: duplicate history entries are cleaned up once and no longer added",
			"Professions: click H to see the vendors for a recipe, the nearest one is marked",
			"Professions: learned vendors are shared with the guild",
			"Small improvements",
		},
	},
	{ "1.6.1",
		de = {
			"Berufe: Oben in der Spielerliste steht Alle. Standard sind alle markiert, Klick schaltet alle an oder aus, Shift Klick nimmt einzelne Spieler dazu oder raus",
			"Der Reiter Suche heisst jetzt Suche Rezept",
		},
		en = {
			"Professions: the player list starts with All. By default everyone is marked, click turns all on or off, shift click adds or removes single players",
			"The Search tab is now called Find recipe",
		},
	},
	{ "1.6.0",
		de = {
			"Raid Consumables: Stapelregeln kommen nur noch aus WowSims. Das Lernen im Spiel und das Teilen mit der Gilde sind weg, Gelerntes wird gelöscht",
			"WowSims Daten aktualisiert",
			"Kleine Verbesserungen",
		},
		en = {
			"Raid Consumables: stacking rules now come from WowSims only. Learning in game and sharing with the guild are gone, learned rules are deleted",
			"WowSims data updated",
			"Small improvements",
		},
	},
	{ "1.5.9",
		de = {
			"Berufe: AH Preise werden mit der Gilde geteilt. Wer kein Auctionator hat, sieht trotzdem Preise (nur Scans der letzten 24 Stunden). Abschaltbar in den Einstellungen",
			"Berufe: Alter der Preise in Stunden und Minuten",
			"Berufe: Spalten lassen sich viel weiter ziehen, die Kopfzeilen passen sich an. Rezept Detail hat oben rechts ein x zum Schliessen",
			"Aufklapp Fenster rutschen nicht mehr weg, wenn die Liste neu gezeichnet wird",
			"Kleine Verbesserungen",
		},
		en = {
			"Professions: AH prices are shared with the guild. Without Auctionator you still see prices (only scans from the last 24 hours). Can be turned off in the settings",
			"Professions: price age in hours and minutes",
			"Professions: columns can be dragged much further, the headers adapt. Recipe detail has an x at the top right to close it",
			"Popups no longer slide away when the list is redrawn",
			"Small improvements",
		},
	},
	{ "1.5.8",
		de = {
			"Abklingzeiten: Berufe sind zuklappbar und zeigen wie viele es sind und wie viele bereit sind",
			"Abklingzeiten: Offline steht jetzt beim Namen, wer erreichbar ist steht oben. Kein Flüstern mehr ins Leere",
			"Raid Consumables: Die aktive Spec wird jetzt richtig erkannt und die Seite springt beim Talentwechsel mit",
			"Kleine Verbesserungen",
		},
		en = {
			"Cooldowns: professions can be collapsed and show how many there are and how many are ready",
			"Cooldowns: offline is now shown next to the name, reachable players are listed first. No more whispers to offline players",
			"Raid Consumables: the active spec is now detected correctly and the page follows a talent switch",
			"Small improvements",
		},
	},
	{ "1.5.7",
		de = {
			"Kleine Fehler behoben",
		},
		en = {
			"Small fixes",
		},
	},
	{ "1.5.6",
		de = {
			"Fix: beim Looten vom Boss meldete das Spiel manchmal, dass Addons blockiert wurden. Alle Fragen vom Addon kommen jetzt in einem eigenen Fenster",
			"Kleine Verbesserungen",
		},
		en = {
			"Fix: when looting a boss the game sometimes said addons were blocked. All questions from the addon now use their own window",
			"Small improvements",
		},
	},
	{ "1.5.5",
		de = {
			"Einkaufszettel: neuer Knopf Brief vorbereiten am Briefkasten. Legt die Mats für deinen Hersteller aus der Gilde in einen Brief, abschicken machst du selbst, danach zählt es wie beim Handeln",
			"Einkaufszettel: Mats, die deine Twinks haben, zählen beim Vergleich Herstellen oder Kaufen als gratis",
			"Kleine Verbesserungen",
		},
		en = {
			"Shopping list: new Prepare mail button at the mailbox. Puts the mats for your guild crafter into a mail, you send it yourself, then it counts like a trade",
			"Shopping list: mats your alts have count as free when comparing crafting and buying",
			"Small improvements",
		},
	},
	{ "1.5.4",
		de = {
			"Kleine Verbesserungen",
		},
		en = {
			"Small improvements",
		},
	},
	{ "1.5.3",
		de = {
			"Wichtiger Fix: seit 1.5.0 wurde die Gilde nicht erkannt, weil Forever keinen Realm Namen liefert. Gildenbank, Abgleich der Berufe und alles andere mit der Gilde lief darum nicht. Deine Daten sind noch da und kommen von selbst zurück",
			"Engagiertes Studium: der Hinweis kam manchmal nach dem Kampf oder beim Einloggen, obwohl es noch nicht bereit war",
		},
		en = {
			"Important fix: since 1.5.0 the guild was not recognized because Forever gives no realm name. Guild bank, profession sync and everything else with the guild did not work. Your data is still there and comes back by itself",
			"Engaged Study: the hint sometimes came after combat or at login although it was not ready yet",
		},
	},
	{ "1.5.2", img = "news_152",
		de = {
			"Berufe Abklingzeiten: Engagiertes Studium steht ganz oben bei deinen eigenen Chars, mit Erinnern wie bei den anderen Abklingzeiten. Die Gilde sieht das nicht",
			"Erinnern bei den Abklingzeiten: die Erinnerung beim Einloggen lässt sich abschalten, dazu gibt es 10 Töne zur Auswahl",
			"Einkaufszettel: fehlende Mats für Consumables kommen jetzt auch von deinen Twinks, wie bei den Rezepten",
			"Raid Consumables: Elixier der Phalanx stapelt nicht mit anderen Elixieren und Tränken für Rüstung oder Leben, das wird jetzt rot angezeigt",
			"Daten von WowSims neu geholt, viele Elixiere halten jetzt 1 Stunde",
		},
		en = {
			"Profession cooldowns: Engaged Study shows at the top for your own chars, with remind like the other cooldowns. The guild does not see it",
			"Remind for cooldowns: the reminder at login can be turned off, and there are 10 sounds to choose from",
			"Shopping list: missing mats for consumables now also come from your alts, like for recipes",
			"Raid Consumables: Elixir of the Phalanx does not stack with other armor or health elixirs and potions, this now shows in red",
			"WowSims data updated, many elixirs now last 1 hour",
		},
	},
	{ "1.5.1",
		de = {
			"Einkaufszettel: Verzauberungen werden erkannt. Macht dir jemand im Handel die Verzauberung drauf oder machst du sie selbst, ist der Eintrag erledigt und im Chat steht ein Hinweis",
			"Handeln auf dem Einkaufszettel und bei den Consumables erkennt den Hersteller jetzt sicher am vollen Namen mit Nachnamen",
		},
		en = {
			"Shopping list: enchants are recognized. If someone puts the enchant on your item in a trade or you do it yourself, the entry is done and a note shows in chat",
			"Trade on the shopping list and in Consumables now reliably recognizes the crafter by the full name with surname",
		},
	},
	{ "1.5.0",
		de = {
			"Gleichnamige Gilden auf anderen Realms oder Fraktionen werden jetzt sauber getrennt. Gibt es einen Gildennamen mehrfach, steht in der Auswahl der Realm dabei. Deine Daten ziehen beim ersten Login einmal von selbst um",
			"Abgleich in der Gilde sicherer: Daten werden nur noch von Leuten angenommen, die sie auch schicken dürfen, Stände aus der Zukunft zählen nicht mehr",
			"Abgleich schneller und mit weniger doppelten Nachrichten, besonders wenn viele online sind",
			"Gildenbank: im Verlauf steht bei Einträgen, die von einem anderen Spieler kamen, von wem",
			"Gildenbank: nach einem Raid oder Login kommt der neue Stand schneller an, der Verlauf geht nicht mehr mehrfach an alle",
			"Fix: nach einer Einführung blieben manchmal Reste der Demo Gilde zurück",
		},
		en = {
			"Guilds with the same name on other realms or factions are now kept apart. If a guild name exists more than once, the realm is shown in the selection. Your data moves over by itself once at the first login",
			"Safer guild sync: data is only accepted from people who are allowed to send it, timestamps from the future no longer count",
			"Faster sync with fewer duplicate messages, especially when many are online",
			"Guild bank: history entries that came from another player show who sent them",
			"Guild bank: after a raid or login the new state arrives faster, the history is no longer sent to everyone several times",
			"Fix: after an introduction, leftovers of the demo guild sometimes stayed behind",
		},
	},
	{ "1.4.8",
		de = {
			"Einkaufszettel: kann keiner deiner Chars ein Rezept, wählst du mit dem grünen + beim Namen, wer aus der Gilde es herstellt. Handeln legt im Handel seine Mats ein, der Zettel merkt sich, was er schon hat, und ist erledigt, wenn das fertige Item zurückkommt",
			"Einkaufszettel: Auctionator und Noch zu kaufen richten sich nach dem offenen Reiter (Alles, Rezepte oder Consumables)",
			"Item Namen, die das Spiel noch nicht geladen hat, werden nachgeladen und gemerkt, statt Item 12345",
			"Fix: der Einkaufszettel wollte manchmal Sachen an Twinks schicken, die gar nichts bestellt hatten",
		},
		en = {
			"Shopping list: if none of your chars can craft a recipe, choose who in the guild crafts it with the green + next to the name. Trade puts their mats into the trade, the list remembers what they already have and is done when the finished item comes back",
			"Shopping list: Auctionator and Still to buy follow the open tab (All, Recipes or Consumables)",
			"Item names the game has not loaded yet are loaded and remembered, instead of Item 12345",
			"Fix: the shopping list sometimes wanted to send things to alts that had not ordered anything",
		},
	},
	{ "1.4.7",
		de = {
			"Fix: nach der Berufe Tour konnten Daten unter dem erfundenen Demo Namen hängen bleiben, zb ein Twink Brakka in den Consumables. Touren speichern jetzt nichts mehr unter dem Demo Namen, alte Reste werden beim Einloggen entfernt",
			"Raidbuffs: bei Debuffs mit Stapeln steht die Anzahl jetzt auch im Kampf unten rechts im Symbol",
			"Einkaufszettel: Shift Klick setzt Gegenstände in den Chat",
		},
		en = {
			"Fix: after the Professions tour, data could stay under the made up demo name, e.g. an alt Brakka in Consumables. Tours no longer save anything under the demo name, old leftovers are removed at login",
			"Raid buffs: debuffs with stacks now show the count at the bottom right of the icon, also in combat",
			"Shopping list: shift click puts items into chat",
		},
	},
	{ "1.4.6",
		de = {
			"Kleine Fehler behoben",
		},
		en = {
			"Small bug fixes",
		},
	},
	{ "1.4.5",
		de = {
			"Berufe: Lehrer Symbol oben rechts am Rezept. Es zeigt, welcher Lehrer das Rezept lehrt und wo er steht (nur deine Fraktion), ein Klick markiert ihn auf der Karte. Das Addon liest einen Lehrer, sobald jemand aus der Gilde sein Fenster öffnet, egal welche Filter an sind, und teilt das sparsam mit der Gilde",
			"Berufe: kleines Rezept Symbol neben dem Namen zeigt das Rezept wie im Berufsfenster, Shift Klick setzt es in den Chat",
			"Berufe: beim Suchen erscheinen auch Rezepte, die beim Aufheben gebunden sind, mit dem Hinweis (gebunden)",
			"Bereitschaftscheck: das Fenster aktualisiert sich sofort, wenn du etwas nimmst. Fehlt nichts mehr, steht Alles da und es geht von selbst zu",
		},
		en = {
			"Professions: trainer icon at the top right of a recipe. It shows which trainer teaches it and where he stands (only your faction), a click marks him on the map. The addon reads a trainer as soon as someone in the guild opens his window, whatever filters are on, and shares it with the guild with little traffic",
			"Professions: small recipe icon next to the name shows the recipe like the profession window, shift click puts it into chat",
			"Professions: while searching, recipes that bind on pickup show up too, marked (bind on pickup)",
			"Ready check: the window updates right away when you take something. When nothing is missing it says All set and closes by itself",
		},
	},
	{ "1.4.4",
		de = {
			"Loot Regeln: jeder Char hat jetzt seine eigene Liste mit Gruppen, Behalten und Einstellungen. Beim ersten Einloggen startet jeder Char mit einer Kopie der bisherigen Liste. Unter Import kannst du jetzt auch Regeln von deinen anderen Chars holen",
			"Berufe: die Balken zwischen den Spalten lassen sich jetzt auch in der Suche ziehen, dazu gibt es einen neuen Balken links am Rezept",
			"Bereitschaftscheck: ein kleines Fenster zeigt, was dir noch fehlt (Consumables, Raidbuffs) und was in den nächsten 5 Minuten ausläuft",
			"Tools: deine Einstellungen der Tools werden einmal am Tag beim Einloggen gesichert, 30 Tage lang. Wiederherstellen pro Tool unter Einstellungen, Sicherungen",
			"Consumables, Raid Consumables und Raidbuffs: neuer Knopf Import Export oben rechts. Darin Teilen, Import und Von anderem Char, auswählen wie bei den Loot Regeln. Bei Raidbuffs gehen auch die Fenster und ihre Position mit",
			"Raid Consumables: Box auch Immer zeigen, nicht nur in Raid oder Dungeon. Eigene Items per Rechtsklick auf Haupthand oder Nebenhand legen oder entfernen. Essen, das nicht in der Liste steht, zählt nach dem Essen als Satt",
			"Consumables: Rechtsklick auf den Minimap Knopf öffnet immer die Einkaufsliste",
			"Im Raid ruhiger: was im Kampf ankommt, wird erst danach verarbeitet",
		},
		en = {
			"Loot Rules: every char now has its own list with groups, keep and settings. On the first login each char starts with a copy of the old list. Under Import you can now also take rules from your other chars",
			"Professions: the bars between the columns can be dragged in the search too, and there is a new bar left of the recipe details",
			"Ready check: a small window shows what you are still missing (consumables, raid buffs) and what runs out in the next 5 minutes",
			"Tools: your tools settings are backed up once a day at login, for 30 days. Restore per tool under Settings, Backups",
			"Consumables, Raid Consumables and Raid buffs: new button Import Export at the top right. Inside: share, import and from another char, pick what you want like in Loot Rules. Raid buffs can take the windows and their position too",
			"Raid Consumables: show the box Always, not only in raids or dungeons. Put own items on main hand or off hand or remove them with a right click. Food that is not on the list counts as Well Fed after eating",
			"Consumables: right click on the minimap button always opens the shopping list",
			"Smoother in raids: what arrives in combat is handled afterwards",
		},
	},
	{ "1.4.3",
		de = {
			"Fehler behoben: nach einer Einführung der Tools konnten deine Einstellungen der Tools (Consumables, Raid Consumables, Raidbuffs, Loot Regeln) durch die Demo Daten ersetzt sein. Die Einführungen legen jetzt eine volle Kopie an und holen immer alles zurück, auch nach einem Absturz. Übrig gebliebene Demo Listen aus 1.4.2 werden beim Einloggen entfernt",
			"Einführungen stellen Fenster genau an die alte Stelle und in die alte Grösse zurück",
		},
		en = {
			"Fixed: after a tour of the tools, your tools settings (consumables, raid consumables, raid buffs, loot rules) could be replaced by the demo data. Tours now keep a full copy and always put everything back, also after a crash. Leftover demo lists from 1.4.2 are removed at login",
			"Tours put windows back to the exact place and size they had before",
		},
	},
	{ "1.4.2", img = "news_142",
		de = {
			"Neu: Einführungen für Berufe, Mitglieder mit Allgemein, Gildenbank und die Tools Consumables, Raid Consumables, Raidbuffs und Loot Regeln. Oben rechts unter dem ? zeigt dir der Knopf mit dem Pfeil alles Schritt für Schritt, mit erfundenen Demo Daten. Es wird nichts verschickt und nichts an deinen Daten geändert",
			"Berufe: Spezialisierungen (Waffenschmied und seine Meister, Rüstungsschmied, Drachenschuppen, Elementar, Stammes, Gnom, Goblin). Links unter dem Beruf zum Anklicken, dann sieht man nur die Leute damit und nur die Rezepte, die sie brauchen. Auch im Filter der Suche, als Symbol beim Skill und bei den Mitgliedern am Berufssymbol",
			"Berufe: die Spalten lassen sich mit der Maus breiter oder schmaler ziehen, die Breite wird gemerkt (Rechtsklick = Standard)",
			"Einkaufszettel: neuer Knopf Hier kaufen beim Händler, kauft genau was noch fehlt. Magieerfüllte Phiolen stehen mit dem richtigen Händlerpreis drauf",
			"Einkaufszettel: kann einer deiner Chars ein Material selbst herstellen (Erz zu Barren, Stoff zu Ballen, auch lange Ketten), rechnet der Zettel, ob Kaufen oder Herstellen günstiger ist. Pro Item umschaltbar, wählbar welcher Char herstellt, Herstellen mit einem Knopf. Aufgeteilt in Material und Zwischenprodukte (in der Reihenfolge zum Herstellen), beides zuklappbar",
			"Einkaufszettel: die Post zählt mit. Am Briefkasten holt Aus Post holen genau die Anhänge, die noch fehlen (ganze Stapel, nie Nachnahme)",
			"Einkaufszettel: gilt jetzt für alle deine Chars und bleibt gespeichert, auch nach dem Ausloggen. Merken fällt weg, dafür gibt es Alles löschen",
			"Einkaufszettel: stellt ein Twink etwas her, schickst du ihm am Briefkasten mit einem Klick alles, was er dafür braucht. Hat er es hergestellt, schickt ein Klick das Ergebnis an den Char zurück, der es bestellt hat",
			"Einkaufszettel: Reiter Alles, Rezepte und Consumables. Musst du etwas kaufen, das jemand in der Gilde herstellen kann, springt ein Klick auf Gilde zum Rezept in den Berufen",
			"Einkaufszettel: nur noch einer. Die Einkaufsliste der Consumables ist jetzt ein Teil davon, mit allem was der Zettel kann (Händler, Post, selbst herstellen). Twinks behalten ihre Consumables, ausser du erlaubst es pro Item",
			"Einkaufszettel: Taschen, Bank und Post deiner Twinks zählen mit (mit den Tools). Was ein Twink hat, schickt er dir mit einem Klick, ein fertiges Item muss nicht nochmals hergestellt werden",
			"Loot Regeln: bei Behalten zählen auch angelegte Items und die auf der Bank mit. Verkaufen versucht es nochmals, wenn ein Item noch nicht geladen war, und meldet Items, die man nicht verkaufen kann",
			"Berufe: verlernte Berufe von Leuten ohne Addon verschwinden wieder",
			"Consumables: das Fenster auf dem Bildschirm zeigt auf Wunsch nur, was nicht grün ist (Grenze Gelb unter), ein paar fehlende stören nicht mehr",
		},
		en = {
			"New: tours for Professions, Members with General, Guild bank and the tools Consumables, Raid consumables, Raid buffs and Loot rules. The arrow button below the ? at the top right shows you everything step by step, with made up demo data. Nothing is sent and none of your data changes",
			"Professions: specializations (weaponsmith and its masters, armorsmith, dragonscale, elemental, tribal, gnomish, goblin). Click them under the profession on the left to see only the people who have it and only the recipes that need it. Also in the search filter, as an icon next to the skill and on the profession icon in members",
			"Professions: drag the columns wider or narrower with the mouse, the width is remembered (right click = default)",
			"Shopping list: new Buy here button at the vendor, buys exactly what is still missing. Imbued vials show the right vendor price",
			"Shopping list: if one of your chars can make a material (ore to bars, cloth to bolts, also long chains), the list works out whether buying or making is cheaper. Switchable per item, pick which char crafts, craft with one button. Split into Materials and Intermediates (in crafting order), both foldable",
			"Shopping list: mail counts too. At the mailbox Take from mail takes exactly the attachments that are still missing (whole stacks, never COD)",
			"Shopping list: now one list for all your chars that stays saved, also after logout. Keep is gone, instead there is Clear all",
			"Shopping list: if an alt crafts something, one click at the mailbox sends it everything it needs. Once crafted, one click sends the result back to the char who ordered it",
			"Shopping list: tabs All, Recipes and Consumables. If you have to buy something someone in the guild can craft, a click on Guild jumps to the recipe in Professions",
			"Shopping list: only one now. The consumables shopping list is part of it, with everything the list can do (vendor, mail, crafting). Alts keep their consumables unless you allow it per item",
			"Shopping list: bags, bank and mail of your alts count too (with the Tools). What an alt has it sends you with one click, a finished item is not crafted again",
			"Loot Rules: Keep also counts equipped items and those in the bank. Selling tries again when an item was not loaded yet and reports items that cannot be sold",
			"Professions: unlearned professions of people without the addon disappear again",
			"Consumables: the on screen window can show only what is not green (Yellow below limit), a few missing no longer show up",
		},
	},
	{ "1.4.1", img = "news_141",
		de = {
			"Neues Tool Loot Regeln: Items kommen mit einer Regel auf eine Liste. Beim Würfelfenster wählt es automatisch Bedarf, Gier oder Passen, beim Händler wird verkauft (auf Wunsch bleiben ein paar in den Taschen), oder das Item wird per Knopf aus den Taschen gelöscht (nie Epics, Warnung bei wertvollen). Gruppen zum schnellen Ein und Ausschalten, Ausnahmen pro Char, Liste teilen und importieren, sortierbar",
			"Tools: die Reihenfolge links lässt sich mit der Maus ziehen",
			"Berufe: Verzauberungen zeigen in der Rezeptliste kurz, was sie bringen (zb +7 Bew), die Suche findet das auch",
		},
		en = {
			"New tool Loot Rules: items go on a list with a rule. In the roll window it picks need, greed or pass automatically, sells at the vendor (keeping a few in your bags if you like), or deletes the item from your bags with a button (never epics, warning for valuable ones). Groups to switch on and off quickly, exceptions per char, share and import lists, sortable",
			"Tools: drag the tools on the left into your own order",
			"Professions: enchants show in short what they give in the recipe list (eg +7 Agi), search finds it too",
		},
	},
	{ "1.4.0",
		de = {
			"Kurzbefehl /kg öffnet das Fenster, wie /keinezeit",
			"Berufe: Einkaufszettel im eigenen Fenster. Rezepte aus dem Detail draufsetzen, Mats werden zusammengezählt, Taschen und Bank abgezogen, mit Kosten und Auctionator Liste. An der Bank holt ein Knopf genau die fehlenden Mats in die Taschen, und kannst du das Rezept selbst, stellt ein Knopf es gleich her",
			"Berufe: Mats, die beim Händler günstiger sind (Phiolen, Faden, Fluss ...), zählen mit dem Händlerpreis. Der Knopf am Berufe Fenster sitzt sauber, auch im Berufebuch (K)",
			"Raidbuffs: im Kampf und in Instanzen zeigt das Spiel die Buffs und Debuffs selbst an, nichts steht mehr fälschlich auf fehlt. Alle Ränge, Einzel und Gruppen Version, Grösse der Restzeit Zahlen einstellbar",
			"Raidbuffs: Segen, Auren und Totems zählen gegen die Paladine und Schamanen im Raid (zb 1/2), Totems und Auren wirken raidweit. Debuffs und Buffs aus Talenten (Volltreffer, Rudelführer, Könige ...) nur, wenn es jemand geben kann",
			"Raidbuffs: Totem der Flammenzunge immer sichtbar, rot und blinkend, wenn es drauf ist",
			"Consumables: bei Alternativen steht der Bestand darunter wie überall. Mitglieder: das Suchfeld verliert den Cursor nicht mehr",
		},
		en = {
			"Short command /kg opens the window, same as /keinezeit",
			"Professions: shopping list in its own window. Add recipes from the detail, materials are added up with bags and bank subtracted, with costs and Auctionator list. At the bank a button takes exactly the missing materials into your bags, and if you know the recipe yourself, a button crafts it right away",
			"Professions: materials cheaper at a vendor (vials, thread, flux ...) count with the vendor price. The button on the profession window sits properly, also on the profession book (K)",
			"Raidbuffs: in combat and in instances the game shows buffs and debuffs itself, nothing shows falsely as missing anymore. All ranks, single and group versions, size of the time numbers adjustable",
			"Raidbuffs: blessings, auras and totems are counted against the paladins and shamans in the raid (eg 1/2), totems and auras work raid wide. Debuffs and buffs from talents (Trueshot, Leader of the Pack, Kings ...) only if someone can give them",
			"Raidbuffs: Flametongue Totem always visible, red and blinking when it is on",
			"Consumables: alternatives show their stock below like everywhere. Members: the search field no longer loses the cursor",
		},
	},
	{ "1.3.5", img = "news_135",
		de = {
			"Consumables: ist etwas fertig im AH günstiger als die Mats, kommt es selbst auf die Auctionator Liste statt der Mats",
			"Überall: Shift Klick auf ein Item verlinkt es im Chat oder sucht es im AH, Strg Klick probiert es an",
			"Raidbuffs: Totem der Flammenzunge mit rotem X im eigenen Teil \"Darf nicht drauf sein\", im Debuff Fenster als Warnung, es überschreibt Windzorn. Die grossen Segen zeigen jetzt Name und Bild",
			"Mitglieder: Rechtsklick zum Anflüstern, Einladen oder Rezepte einsehen. Rezepte einsehen öffnet Berufe nur mit diesem Spieler: Main und Twinks, alle Chars zusammen, Kategorien, Filter und Detail mit Knopf zum Anflüstern",
			"Mitglieder: Klick auf ein Berufssymbol springt wieder zu diesem Beruf",
			"Berufe: in schmaler Ansicht steht \"Suchen\" nicht mehr über der Überschrift",
			"Version: in OneForAll auf gleicher Höhe wie die von OneForAll, im eigenen Fenster klein unten links",
			"Tools: Spec Knöpfe kürzer (\"1: Tierherrschaft\"), die aktive Spec mit grünem Punkt, zu lange Namen laufen nicht mehr über den Rand",
		},
		en = {
			"Consumables: if something is cheaper finished in the AH than its mats, it goes to the Auctionator list instead of the mats",
			"Everywhere: shift click on an item links it in chat or searches it in the AH, ctrl click tries it on",
			"Raid buffs: Flametongue Totem with a red X in its own part \"Must not be on\", a warning in the debuff window, it overwrites Windfury. The greater blessings now show name and icon",
			"Members: right click to whisper, invite or view recipes. View recipes opens professions for just this player: main and alts, all chars together, categories, filter and detail with a whisper button",
			"Members: clicking a profession icon jumps to that profession again",
			"Professions: in a narrow view \"Search\" no longer covers the heading",
			"Version: in OneForAll on the same height as the OneForAll one, in the own window small at the bottom left",
			"Tools: shorter spec buttons (\"1: Beast Mastery\"), the active spec with a green dot, long names no longer run over the edge",
		},
	},
	{ "1.3.4", img = "news_134",
		de = {
			"Consumables: zählt auch deine Twinks (Taschen, Bank, Post) auf dem gleichen Realm und der gleichen Fraktion, darunter steht, wer was hat",
			"Consumables: Alternativen mit dem + Knopf, zb mehrere Sorten Buff Food. Gezählt wird alles zusammen, nachgekauft nur die günstigste",
			"Consumables: was grün ist (Taschen und Bank über \"Gelb unter\"), wird nicht mehr nachgekauft. Darunter wird bis zur vollen Menge aufgefüllt",
			"Consumables: Händlerpreise. Das Addon merkt sich die Preise beim Händler, Phiolen und Co. kommen nicht mehr auf die Auctionator Liste",
			"Raid Consumables: Oder Felder. In der Auswahl mit dem + neben dem Stern Alternativen dazu nehmen, eins davon reicht",
			"Einkaufsliste: Namen wie \"Item 8846\" werden jetzt nachgeladen",
			"Hilfe: das \"?\" gibt es jetzt auch bei den Tools, überall mit Bildern. Dieses Fenster zeigt jetzt auch Bilder",
			"In OneForAll steht die Version unten rechts",
		},
		en = {
			"Consumables: also counts your alts (bags, bank, mail) on the same realm and faction, with who has what below",
			"Consumables: alternatives with the + button, eg several kinds of buff food. Everything counts together, only the cheapest is bought",
			"Consumables: green items (bags and bank above \"Yellow below\") are no longer bought. Below that it fills up to the full amount",
			"Consumables: vendor prices. The addon remembers prices at vendors, vials and the like no longer go to the Auctionator list",
			"Raid Consumables: or fields. Add alternatives with the + next to the star in the list, one of them is enough",
			"Shopping list: names like \"Item 8846\" now load properly",
			"Help: the \"?\" is now also in the tools, with pictures everywhere. This window now shows pictures too",
			"In OneForAll the version shows at the bottom right",
		} },
	{ "1.3.3",
		de = {
			"Berufe: der Salzstreuer zeigte manchmal rund 50 Tage Abklingzeit statt der richtigen Zeit",
		},
		en = {
			"Professions: the Salt Shaker sometimes showed about 50 days of cooldown instead of the real time",
		} },
	{ "1.3.2", img = "news_132",
		de = {
			"Raid Consumables: Austausch mit WowSims. Ein Set dort exportieren und hier importieren oder umgekehrt, Knopf WowSims oben rechts",
			"Raid Consumables: Elixiere mit gleich viel vom selben Wert wie bei WowSims, das mit weniger Werten bringt nichts (zb Grosse Beweglichkeit neben Mungo)",
			"Raid Consumables: die Box ist am Anfang aus und erscheint erst, wenn du sie einschaltest",
		},
		en = {
			"Raid Consumables: exchange with WowSims. Export a set there and import it here or the other way round, WowSims button at the top right",
			"Raid Consumables: elixirs with the same amount of a stat work like in WowSims, the one with fewer stats gives nothing (eg Greater Agility next to Mongoose)",
			"Raid Consumables: the box starts switched off and only shows once you turn it on",
		} },
	{ "1.3.0",
		de = {
			"Neu: Tools. Ein eigener Teil mit Zusatz Tools, jedes einzeln ein und aus schaltbar",
			"Raid Consumables: Flasks, Elixiere, Essen, Rollen und Waffenbuffs pro Spec planen wie bei WowSims, mit Stapelregeln. Box auf dem Bildschirm mit Restzeit, Klick benutzt das Item",
			"Consumables: Vorrat pro Spec, was du dabei hast, was fehlt. Herstellen mit Mats, Kosten und wer es kann, Einkaufsliste, Mats im Handel einlegen, Liste an Auctionator",
			"Raidbuffs: fehlende Buffs vor dem Kampf, Klick fragt im Raid Chat danach. Debuffs auf dem Boss im Kampf",
			"Gildenbank ist jetzt im CurseForge Paket dabei (stand schon bei 1.2.0, fehlte aber im Paket)",
			"Minimap Knopf: Rechtsklick für das Consumables Fenster und die Spec",
		},
		en = {
			"New: Tools. Its own part with extra tools, each can be switched on and off",
			"Raid Consumables: plan flasks, elixirs, food, scrolls and weapon buffs per spec like in WowSims, with stacking rules. On screen box with time left, click uses the item",
			"Consumables: supply per spec, what you carry, what is missing. Crafting with mats, costs and who can make it, shopping list, put mats into trades, list to Auctionator",
			"Raid buffs: missing buffs before the pull, click asks for them in raid chat. Debuffs on the boss in combat",
			"Guild bank is now part of the CurseForge package (listed under 1.2.0, but it was missing from the package)",
			"Minimap button: right click for the Consumables window and spec",
		} },
	{ "1.2.0",
		de = {
			"Neu: Gildenbank. Bestand, Gold, Verlauf mit Diagrammen, auch unterwegs. Offiziere können Fächer nur für Offiziere teilen",
			"Gildenbank: Items markieren, sie leuchten dann an der Bank. Im Item Tooltip steht überall, wie viel in der Gildenbank liegt",
			"Mehrere Gilden: jeder Char wird pro Gilde freigegeben, die Daten bleiben sauber getrennt",
			"Anflüstern: Twinks ausserhalb der Gilde lassen sich pro Gilde erkennbar machen, auch online",
			"Berufe: Abklingzeiten in festen Spalten, Erinnern als Warntext oder Fenster, Filter für Rezepte, die dir fehlen",
			"Berufe: Stern bei Rezepten. Kann es noch keiner, kommt ein Fenster, sobald es jemand lernt",
			"Mitglieder ist ein eigener Teil in der Leiste und in OneForAll. Abklingzeiten auch in der Leiste von ElvUI",
			"OneForAll ist standardmässig an, wenn es installiert ist",
			"Hinweis, wenn jemand in der Gilde eine neuere Version hat. Schnellere Listen, sichererer Abgleich",
		},
		en = {
			"New: guild bank. Stock, gold, history with charts, anywhere. Officers can share tabs with officers only",
			"Guild bank: mark items, they glow at the bank. Item tooltips everywhere show how many are in the guild bank",
			"Several guilds: each char is shared per guild, the data stays cleanly separated",
			"Whisper: alts outside the guild can be made recognisable per guild, including online state",
			"Professions: cooldowns in fixed columns, reminders as warning text or window, filter for recipes you lack",
			"Professions: star recipes. If nobody knows one yet, a window appears once someone learns it",
			"Members is its own part in the bar and in OneForAll. Cooldowns also in the ElvUI data bar",
			"OneForAll is on by default when it is installed",
			"Notice when someone in the guild has a newer version. Faster lists, safer syncing",
		} },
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
mb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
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
-- Rechtsklick: Teile koennen sich hier anhaengen (zb Tools: Fenster ein und aus)
NS.mmRight = {}
function NS.AddMinimapRight(label, fn)
	NS.mmRight[#NS.mmRight + 1] = { label = label, fn = fn }
end
mb:SetScript("OnClick", function(_, button)
	if button == "RightButton" then
		for _, r in ipairs(NS.mmRight) do pcall(r.fn) end
		return
	end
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
	for _, r in ipairs(NS.mmRight or {}) do
		local t = type(r.label) == "function" and r.label() or r.label
		if t then GameTooltip:AddLine(t, 0.7, 0.7, 0.7) end
	end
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
		NS.gdb.guilds = NS.gdb.guilds or {}
		-- Rest aus frueheren Einfuehrungen: die Demo Gilde gehoert nicht in die Liste
		NS.gdb.guilds["Demo Gilde"], NS.gdb.guilds["Demo Guild"] = nil, nil
		if NS.gdb.view == "Demo Gilde" or NS.gdb.view == "Demo Guild" then NS.gdb.view = nil end
		place()
		NS.ApplyMinimap()
		-- die Teile haengen ihren Start hier an
		for _, fn in ipairs(NS.starts) do pcall(fn) end
	end
end)
NS.starts = {}

------------------------------------------------------------
-- Item Namen: das Spiel kennt nicht jeden Namen sofort. Fehlende werden angefordert, sobald sie da sind
-- zeichnen die angemeldeten Fenster neu. Bekannte Namen bleiben gemerkt (pro Sprache), dann stehen sie
-- auch beim naechsten Einloggen gleich da, bevor das Spiel sie wieder geladen hat
------------------------------------------------------------
do
	local asked, waiters, queued = {}, {}, false
	local function ok(n) return type(n) == "string" and n ~= "" and not NS.Secret(n) end
	local function known()
		local db = NS.gdb
		if not db then return nil end
		local lang = NS.Call("GetLocale") or "x"
		db.itemNames = db.itemNames or {}
		db.itemNames[lang] = db.itemNames[lang] or {}
		return db.itemNames[lang]
	end
	local function fire()
		if queued then return end
		queued = true
		C_Timer.After(0.3, function()
			queued = false
			for _, fn in ipairs(waiters) do pcall(fn) end
		end)
	end
	-- ein Fenster meldet sich an: fn kommt, wenn angeforderte Namen nachgeladen sind
	function NS.OnItemNames(fn) waiters[#waiters + 1] = fn end
	local function ask(id)
		local now = GetTime()
		if asked[id] and now - asked[id] < 10 then return end
		asked[id] = now
		NS.Call("C_Item.RequestLoadItemDataByID", id)
		NS.Call("GetItemInfo", id)
		if Item and Item.CreateFromItemID then
			pcall(function()
				local it = Item:CreateFromItemID(id)
				if it and not it:IsItemEmpty() then
					it:ContinueOnItemLoad(function() asked[id] = nil fire() end)
				end
			end)
		end
	end
	-- Name eines Items. Ist er noch nicht geladen: gemerkter Name, sonst fallback (oder "Item 123")
	function NS.ItemName(id, fallback)
		id = tonumber(id)
		if not id then return fallback end
		local n = NS.Call("C_Item.GetItemNameByID", id)
		if not ok(n) then n = NS.Call("C_Item.GetItemInfo", id) end
		if not ok(n) then n = NS.Call("GetItemInfo", id) end
		local t = known()
		if ok(n) then
			if t and t[id] ~= n then t[id] = n end
			return n
		end
		ask(id)
		return t and t[id] or fallback or ("Item " .. id)
	end
	local f = CreateFrame("Frame")
	f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	pcall(f.RegisterEvent, f, "ITEM_DATA_LOAD_RESULT")
	f:SetScript("OnEvent", function(_, _, id)
		-- nur fuer selbst angeforderte Items neu zeichnen, das Ereignis kommt sonst sehr oft
		if id and asked[id] then
			asked[id] = nil
			fire()
		end
	end)
end

------------------------------------------------------------
-- Gilden: alle Gilden, in denen man selbst Chars hat. Angeschaut wird eine davon (Standard: die aktuelle)
------------------------------------------------------------
-- Ab 1.5.0 ist eine Gilde Name, Realm und Fraktion ("Keine Zeit@Realm@Horde"). So mischen sich gleichnamige Gilden
-- auf anderen Realms oder der anderen Fraktion nicht. Gespeichert wird unter diesem Schluessel, im Gildenkanal
-- und im Fenster steht weiter nur der Name (NS.GuildNameOf, NS.GuildLabel)
function NS.CurGuildName()
	local g = NS.Call("GetGuildInfo", "player")
	return type(g) == "string" and not NS.Secret(g) and g ~= "" and g or nil
end
-- Forever hat keinen Realm Namen. Bis 1.6.10 stand hier, was UnitFullName statt dem Realm lieferte: der Nachname.
-- Chars mit verschiedenen Nachnamen hatten so fuer dieselbe Gilde verschiedene Schluessel. Jetzt immer derselbe Text
local REALM = "Forever"
local facC
local function myRealm() return REALM end
local function myFaction()
	if facC then return facC end
	local f = NS.Call("UnitFactionGroup", "player")
	facC = type(f) == "string" and not NS.Secret(f) and f ~= "" and f ~= "Neutral" and f or nil
	return facC
end
NS.MyRealm, NS.MyFaction = myRealm, myFaction
function NS.GuildKey(name, realm, fac)
	if not name or not realm or not fac then return nil end
	return name .. "@" .. realm .. "@" .. fac
end
local runMoves
function NS.CurGuild()
	local name = NS.CurGuildName()
	local key = NS.GuildKey(name, myRealm(), myFaction())
	-- bevor irgendwer unter dem neuen Schluessel speichert, ziehen die alten Daten um
	if key and runMoves then runMoves(name, key) end
	return key
end
-- Name der Gilde aus dem Schluessel (alte Daten ohne Realm: der ganze Text)
function NS.GuildNameOf(key)
	if type(key) ~= "string" then return key end
	return key:match("^(.-)@[^@]*@[^@]*$") or key
end
local function partsOf(key)
	local n, r, f = tostring(key):match("^(.-)@([^@]*)@([^@]*)$")
	return n or key, r, f
end
-- Anzeige: nur der Name, ausser es gibt ihn mehrfach. Dann der Realm dazu, bei gleichem Realm die Fraktion
function NS.GuildLabel(key)
	if type(key) ~= "string" then return key end
	local name, realm, fac = partsOf(key)
	local sameName, sameRealm = false, false
	for _, other in ipairs(NS.KnownGuilds and NS.KnownGuilds() or {}) do
		if other ~= key then
			local n2, r2 = partsOf(other)
			if n2 == name then
				sameName = true
				if r2 == realm then sameRealm = true end
			end
		end
	end
	if not sameName or not realm then return name end
	if sameRealm and fac then
		local fl = (fac == "Horde" and FACTION_HORDE) or (fac == "Alliance" and FACTION_ALLIANCE) or fac
		return ("%s (%s, %s)"):format(name, realm, tostring(fl))
	end
	return ("%s (%s)"):format(name, realm)
end
-- Umzug: Daten, die noch unter dem blossen Namen liegen, gehoeren zur Gilde, in der man gerade ist.
-- Jeder Teil meldet seine Tabellen mit NS.OnGuildKey(fn(name, key)) an. fn gibt false zurueck, solange seine
-- Daten noch nicht geladen sind, dann kommt er beim naechsten Mal nochmal dran. Laeuft beim ersten Abfragen der
-- Gilde, macht aber nur etwas, solange es noch Daten unter dem Namen gibt (so landet alles bei der ersten Gilde
-- mit diesem Namen, in der man sich nach dem Update einloggt)
NS.keyMoves = {}
function NS.OnGuildKey(fn) NS.keyMoves[#NS.keyMoves + 1] = fn end
-- dieselbe Gilde unter einem alten Schluessel (Nachname statt Realm)
function NS.SameGuild(k, key)
	if k == key then return true end
	local n, r, f = partsOf(key)
	local n2, _, f2 = partsOf(k)
	return r == REALM and f2 ~= nil and n2 == n and f2 == f
end
-- auch die alten Schluessel ziehen um. Gibt es unter dem neuen schon etwas, entscheidet merge(neu, alt), ohne merge bleibt das Neue
function NS.MoveKey(t, name, key, merge)
	if type(t) ~= "table" or key == nil then return false end
	local old = {}
	for k in pairs(t) do
		if k ~= key and (k == name or NS.SameGuild(k, key)) then old[#old + 1] = k end
	end
	table.sort(old)
	for _, k in ipairs(old) do
		if t[key] == nil then
			t[key] = t[k]
		elseif merge then
			t[key] = merge(t[key], t[k])
		end
		t[k] = nil
	end
	return #old > 0
end
local doneMoves, moving = {}, false
function runMoves(name, key)
	local done = doneMoves[key]
	-- erledigt nur, wenn seither kein Teil neu dazugekommen ist (die Addons laden nacheinander)
	if moving or (done and done.all and done.n == #NS.keyMoves) then return end
	moving = true
	done = done or {}
	doneMoves[key] = done
	local all, any = true, false
	if not done.base then
		if NS.gdb then
			if NS.MoveKey(NS.gdb.guilds, name, key) then any = true end
			if NS.gdb.view and (NS.gdb.view == name or NS.SameGuild(NS.gdb.view, key)) then NS.gdb.view = key end
			done.base = true
		else
			all = false
		end
	end
	for i, fn in ipairs(NS.keyMoves) do
		if not done[i] then
			local ok, res = pcall(fn, name, key)
			if not ok then
				if NS.SetError then NS.SetError("Umzug " .. tostring(res)) end
				done[i] = true
			elseif res == false then
				all = false
			else
				done[i] = true
				any = true
			end
		end
	end
	done.all, done.n = all, #NS.keyMoves
	moving = false
	if any then NS.Changed() end
end
-- die Teile melden Gilden, die sie aus ihren Daten kennen (zb die Gilde eines Twinks)
NS.guildSources = {}
function NS.AddGuildSource(fn) NS.guildSources[#NS.guildSources + 1] = fn end
local kgCache, kgVersion, kgCur
function NS.KnownGuilds()
	local cur0 = NS.CurGuild()
	if kgCache and kgVersion == NS.version and kgCur == cur0 then return kgCache end
	local set = {}
	for g in pairs(NS.gdb and NS.gdb.guilds or {}) do set[g] = true end
	local cur = NS.CurGuild()
	if cur then set[cur] = true end
	for _, fn in ipairs(NS.guildSources) do
		local ok, list = pcall(fn)
		if ok and type(list) == "table" then
			for _, g in ipairs(list) do
				if type(g) == "string" and g ~= "" then set[g] = true end
			end
		end
	end
	local out = {}
	for g in pairs(set) do out[#out + 1] = g end
	table.sort(out)
	kgCache, kgVersion, kgCur = out, NS.version, cur0
	return out
end
-- angeschaut wird: die gewaehlte Gilde, sonst die aktuelle. Ohne Gilde (zb Bank Twink) die Gilde vom Main
function NS.ViewGuild()
	local v = NS.gdb and NS.gdb.view
	local list = NS.KnownGuilds()
	if v then
		for _, g in ipairs(list) do if g == v then return v end end
	end
	local cur = NS.CurGuild()
	if cur then return cur end
	if NS.HomeGuild then
		local h = NS.HomeGuild()
		if h then return h end
	end
	return list[1]
end
function NS.SetViewGuild(g)
	NS.gdb.view = g
	NS.Changed()
	if NS.Refresh then NS.Refresh() end
end
-- aktuelle Gilde merken, sobald das Spiel sie kennt
local gev = CreateFrame("Frame")
gev:RegisterEvent("PLAYER_GUILD_UPDATE")
gev:RegisterEvent("GUILD_ROSTER_UPDATE")
gev:RegisterEvent("PLAYER_ENTERING_WORLD")
gev:SetScript("OnEvent", function(_, event)
	-- waehrend einer Einfuehrung ist die Gilde erfunden, die wird nicht gemerkt
	if NS.demoWorld then return end
	local g = NS.CurGuild()
	if g and NS.gdb then
		NS.gdb.guilds = NS.gdb.guilds or {}
		if not NS.gdb.guilds[g] then
			NS.gdb.guilds[g] = true
			NS.Changed()
		end
	end
	if event == "PLAYER_GUILD_UPDATE" then NS.Changed() end
end)
function NS.OnStart(fn) NS.starts[#NS.starts + 1] = fn end

SLASH_KEINEZEITGUILD1 = "/keinezeit"
SLASH_KEINEZEITGUILD2 = "/kg"
SlashCmdList["KEINEZEITGUILD"] = function() if NS.ToggleOwn then NS.ToggleOwn() end end

------------------------------------------------------------
-- Verzauberungen und Co.: aus der Beschreibung eines Zaubers die Wirkung ganz kurz ("+7 Bew", "+1% Hast")
------------------------------------------------------------
local ABBR = {
	["beweglichkeit"] = "Bew", ["stärke"] = "Str", ["intelligenz"] = "Int", ["ausdauer"] = "Ausd", ["willenskraft"] = "Wil",
	["angriffskraft"] = "AK", ["trefferchance"] = "Treffer", ["trefferwertung"] = "Treffer",
	["hast"] = "Hast", ["tempo"] = "Hast", ["beschleunigung"] = "Hast", ["angriffstempo"] = "Tempo", ["verteidigung"] = "Vert", ["verteidigungsfertigkeit"] = "Vert",
	["verteidigungswertung"] = "Vert", ["zauberschaden"] = "ZS", ["heilung"] = "Heil", ["heilungs"] = "Heil", ["heilkraft"] = "Heil", ["rüstung"] = "Rüst",
	["gesundheit"] = "Leben", ["mana"] = "Mana", ["ausweichen"] = "Ausw", ["parieren"] = "Par", ["blocken"] = "Block", ["blockwert"] = "Block",
	["bedrohung"] = "Bedr", ["zaubermacht"] = "ZM", ["waffenschaden"] = "Schaden", ["werte"] = "Werte",
	["agility"] = "Agi", ["strength"] = "Str", ["intellect"] = "Int", ["stamina"] = "Sta", ["spirit"] = "Spi", ["haste"] = "Haste",
	["defense"] = "Def", ["healing"] = "Heal", ["armor"] = "Armor", ["health"] = "HP", ["dodge"] = "Dodge", ["parry"] = "Parry", ["threat"] = "Threat",
}
local W = "[%a\128-\255][%a\128-\255%-]*"
local VERB = { bis = true, von = true, ["für"] = true, chance = true, ["erhöhen"] = true, ["erhöht"] = true, verleihen = true, verleiht = true, ["gewährt"] = true, hinzu = true, und = true, ["and"] = true, to = true, zu = true, bei = true, increased = true, by = true }
local UNIT = { sek = true, sekunden = true, min = true, minuten = true, sec = true, ["meter"] = true, yards = true, ["mal"] = true }
local ARTICLE = { die = true, der = true, das = true, den = true, dem = true, the = true, ihre = true, seine = true }
local function abbr(w)
	local low = w:lower():gsub("%-$", "")
	if low == "alle" then return nil end
	if ABBR[low] then return ABBR[low] end
	if low:find("widerstand") then return (low:gsub("widerstand.*$", "")):gsub("^%l", string.upper) .. "Wid" end
	if low:find("resistance") then return (w:gsub("[Rr]esistance", "Res")) end
	local pre = low:match("^(%a+)schaden$")
	if pre then return (pre:gsub("^%l", string.upper)) end
	return w
end
local function shortFx(desc)
	if type(desc) ~= "string" then return nil end
	local parts, pos = {}, 1
	while #parts < 2 do
		local s, e, plus, num = desc:find("(%+?)(%d+%%?)", pos)
		if not s then break end
		pos = e + 1
		local prevChar = desc:sub(s - 1, s - 1)
		local after = desc:sub(e + 1)
		local ws = {}
		do
			local rest = after
			for i = 1, 3 do
				local w, r = rest:match("^%s+(" .. W .. ")(.*)$")
				if not w then break end
				ws[i], rest = w, r
			end
		end
		if ws[1] and (ws[1]:lower() == "auf" or ws[1]:lower() == "to") then table.remove(ws, 1) end
		local w1, w2 = ws[1], ws[2]
		local stat
		if w1 and UNIT[w1:lower()] then
			stat = false
		elseif w1 and w1:lower() == "alle" and w2 then
			stat = (w2:lower() == "werte" or w2:lower() == "attribute") and "Werte" or abbr(w2)
		elseif w1 and not VERB[w1:lower()] and w1:lower() ~= "auf" then
			stat = abbr(w1)
		end
		if stat == nil and prevChar ~= "," then
			-- Wert steht vor "um": "sodass die Ausdauer um 5 erhöht", Artikel + Wort davor
			local head = desc:sub(1, s - 1)
			local seg = head:match("([^%.,]*)um%s*$") or head:match("([^%.,]*)um%s+bis%s+zu%s*$") or head:match("([^%.,]*)by%s*$")
			if seg then
				local words, last = {}, nil
				for w in seg:gmatch(W) do words[#words + 1] = w end
				for i = 1, #words - 1 do
					if ARTICLE[words[i]:lower()] then last = words[i + 1] end
				end
				if not last then last = words[#words] end
				if last then stat = abbr(last) end
			end
		end
		if stat then parts[#parts + 1] = "+" .. num .. " " .. stat end
	end
	return #parts > 0 and table.concat(parts, ", ") or nil
end
NS.EffectAbbr = abbr
NS.EffectShort = shortFx
-- Wirkung eines Zaubers (Rezept einer Verzauberung) kurz, gemerkt
local fxCache = {}
function NS.SpellEffect(id)
	if type(id) ~= "number" then return nil end
	if fxCache[id] then return fxCache[id] end
	local t = NS.Call("C_Spell.GetSpellDescription", id)
	if type(t) ~= "string" or t == "" then t = NS.Call("GetSpellDescription", id) end
	if type(t) ~= "string" or t == "" or (NS.Secret and NS.Secret(t)) then return nil end
	local fx = shortFx(t)
	if fx then fxCache[id] = fx end
	return fx
end
