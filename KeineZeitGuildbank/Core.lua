-- Keine Zeit Guildbank: Platzhalter. Zeigt nur, wie sich ein eigenes Addon ins Fenster von Keine Zeit Guild einklinkt
local ADDON = ...
local Guild = KeineZeitGuild
if not Guild or not Guild.AddModule then return end

local de = Guild.Lang and Guild.Lang() == "de"

-- die Seite dieses Addons: das Hauptfenster setzt sie rechts neben die Leiste und zeigt sie, wenn das Bild gewaehlt ist
local page = CreateFrame("Frame")
local box = Guild.Panel(page)
box:SetAllPoints()

local head = box:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
head:SetPoint("TOP", 0, -40)
local text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
text:SetPoint("TOP", head, "BOTTOM", 0, -12)
text:SetWidth(520)

local function fill()
	de = Guild.Lang and Guild.Lang() == "de"
	head:SetText(de and "Gildenbank" or "Guild bank")
	text:SetText(de and "Hier kommt die Gildenbank hin. Dieses Addon ist im Moment nur ein Platzhalter."
		or "The guild bank will live here. This addon is only a placeholder for now.")
end
page:SetScript("OnShow", fill)

Guild.AddModule({
	key = "bank",
	order = 2,
	icon = "Interface\\Icons\\INV_Misc_Bag_10",
	name = function() return (Guild.Lang and Guild.Lang() == "de") and "Gildenbank" or "Guild bank" end,
	frame = page,
	-- settings = function() ... end   -- spaeter: eigene Einstellungen, dann erscheint der Knopf Einstellungen
})
