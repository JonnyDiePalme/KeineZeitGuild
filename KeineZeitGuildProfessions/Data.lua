-- Keine Zeit Guild Professions: Datenbank der Berufe, Befehle
local ADDON = ...
local NS = KeineZeitGuild
NS.CHAT_PROF = "|cffc41e3aKeine Zeit Berufe:|r "

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, arg)
	if event == "ADDON_LOADED" and arg == ADDON then
		-- Daten aus der Zeit vor der Umbenennung uebernehmen, alter Name wird danach nicht mehr gespeichert
		local oldName = "KZ" .. "GP_DB"
		if not KeineZeitGP_DB and type(_G[oldName]) == "table" then KeineZeitGP_DB = _G[oldName] end
		_G[oldName] = nil
		KeineZeitGP_DB = KeineZeitGP_DB or {}
		local db = KeineZeitGP_DB
		db.version = 1
		db.chars = db.chars or {}     -- Chars mit Addon: voller Name -> Daten
		db.myChars = db.myChars or {} -- Chars dieses Accounts
		db.g = db.g or {}             -- pro Gilde: { chars = andere Chars mit Addon, blizz = Gildenliste des Spiels }
		db.names = db.names or {}     -- Berufsname pro Linie, in der Sprache des Clients
		db.icons = db.icons or {}     -- Berufs Icon pro Linie
		db.opts = db.opts or {}
		db.all = db.all or {}         -- alle Rezepte eines Berufs, auch die, die keiner kann: Linie -> IDs
		db.rcat = db.rcat or {}       -- Kategorie eines Rezepts: Linie -> Rezept -> Kategorie
		db.cats = db.cats or {}       -- Kategorien: Nummer -> { n = Name, o = Reihenfolge }
		db.out = db.out or {}         -- welches Item ein Rezept herstellt: Rezept -> Item (0 = keins)
		db.trainer = db.trainer or {} -- Rezepte vom Berufslehrer: Linie -> { [Rezept] = { [Lehrer] = true } }
		db.tnpc = db.tnpc or {}       -- Lehrer: NPC Nummer -> { n = Name, z = Gebiet, x, y }
		NS.db = db
		-- F5: Berufsnamen kommen in der Sprache des Spiels. Andere Sprache: einmal neu holen
		local lang = GetLocale and GetLocale() or "x"
		if db.namesLang ~= lang then
			db.names, db.namesLang = {}, lang
		end
		-- Umbauten der gespeicherten Daten der Reihe nach, jeder genau einmal.
		-- Die Aufteilung nach Gilden (NS.MigrateGuilds) braucht die Gilde und laeuft darum spaeter
		local MIGRATIONS = {
			-- 1: Sprache, Aussehen, Groesse und Minimap Knopf gehoeren jetzt zum Grundfenster
			function()
				local g = KeineZeitGuildDB
				if type(g) == "table" then
					for _, k in ipairs({ "lang", "theme", "scale", "w", "h", "minimap", "angle" }) do
						if g[k] == nil and db.opts[k] ~= nil then g[k] = db.opts[k] end
						db.opts[k] = nil
					end
					if NS.ApplyMinimap then NS.ApplyMinimap() end
				end
			end,
		}
		db.schema = db.schema or 0
		for v = db.schema + 1, #MIGRATIONS do
			local ok, err = pcall(MIGRATIONS[v])
			if not ok and NS.SetError then NS.SetError("Berufe Umbau " .. v .. ": " .. tostring(err)) end
			db.schema = v
		end
	end
end)
-- Start der Berufe, sobald der Charakter in der Welt ist
NS.OnStart(function() if NS.Start then NS.Start() end end)

SLASH_KEINEZEITGP1 = "/gildenberufe"
SLASH_KEINEZEITGP2 = "/guildprof"
SlashCmdList["KEINEZEITGP"] = function() if NS.ToggleProf then NS.ToggleProf() end end
