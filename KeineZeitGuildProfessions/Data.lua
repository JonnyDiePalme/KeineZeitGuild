-- Keine Zeit Guild Professions: Datenbank der Berufe, Befehle
local ADDON = ...
local NS = KeineZeitGuild
NS.CHAT = "|cffc41e3aKeine Zeit Berufe:|r "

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
		db.blizz = db.blizz or {}     -- aus der Gildenliste des Spiels: Name -> { profs, class, seen }
		db.names = db.names or {}     -- Berufsname pro Linie, in der Sprache des Clients
		db.icons = db.icons or {}     -- Berufs Icon pro Linie
		db.opts = db.opts or {}
		db.all = db.all or {}         -- alle Rezepte eines Berufs, auch die, die keiner kann: Linie -> IDs
		db.rcat = db.rcat or {}       -- Kategorie eines Rezepts: Linie -> Rezept -> Kategorie
		db.cats = db.cats or {}       -- Kategorien: Nummer -> { n = Name, o = Reihenfolge }
		db.out = db.out or {}         -- welches Item ein Rezept herstellt: Rezept -> Item (0 = keins)
		NS.db = db
		-- Sprache, Aussehen, Groesse und Minimap Knopf gehoeren jetzt zum Grundfenster: einmal uebernehmen
		local g = KeineZeitGuildDB
		if type(g) == "table" then
			for _, k in ipairs({ "lang", "theme", "scale", "w", "h", "minimap", "angle" }) do
				if g[k] == nil and db.opts[k] ~= nil then g[k] = db.opts[k] end
				db.opts[k] = nil
			end
			if NS.ApplyMinimap then NS.ApplyMinimap() end
		end
	end
end)
-- Start der Berufe, sobald der Charakter in der Welt ist
NS.OnStart(function() if NS.Start then NS.Start() end end)

SLASH_KEINEZEITGP1 = "/gildenberufe"
SLASH_KEINEZEITGP2 = "/guildprof"
SlashCmdList["KEINEZEITGP"] = function() if NS.ToggleProf then NS.ToggleProf() end end
