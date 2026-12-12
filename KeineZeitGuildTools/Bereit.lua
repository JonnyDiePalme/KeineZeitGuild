-- Keine Zeit Guild Tools: Hilfe beim Bereitschaftscheck. Startet jemand den Check, zeigt ein kleines Fenster,
-- was dir fehlt: Consumables aus deinem Raid Consumables Set, was in den naechsten 5 Minuten auslaeuft,
-- und deine angehakten Raidbuffs. Fehlt nichts, kommt auch nichts.
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T, L = G.Tools, G.L

G.AddTexts({
	RDY_TITLE = "Bereitschaftscheck: dir fehlt noch", RDY_MISSING = "fehlt", RDY_SOON = "läuft in %s ab", RDY_DONE = "Alles da",
}, {
	RDY_TITLE = "Ready check: you are still missing", RDY_MISSING = "missing", RDY_SOON = "runs out in %s", RDY_DONE = "All set",
})

local SOON = 300
local MAX = 14

local function fmt(sec)
	if sec >= 60 then return math.floor(sec / 60 + 0.5) .. " Min" end
	return math.floor(sec) .. "s"
end

-- Liste { icon, text, soon }
local function collect()
	local out = {}
	local P = T.Planer
	if P and T.Enabled("cp") and P.UseSet and P.Picks then
		local set = P.UseSet()
		for _, p in ipairs(set and P.Picks(set) or {}) do
			local it = P.Item(p.id) or {}
			local r = P.ROW and P.ROW[p.row]
			-- nur was sich pruefen laesst: Buff, Waffe oder Essen
			local trackable = (r and r.weapon) or (P.HandOf and P.HandOf(p.id, p.row)) or it.b or it.t == "food"
			if trackable then
				local rem = P.RemainingAny(set, p.id, p.row)
				if rem == nil then
					out[#out + 1] = { icon = P.Icon(p.id), text = P.Name(p.id) }
				elseif rem > 0 and rem < SOON then
					out[#out + 1] = { icon = P.Icon(p.id), text = P.Name(p.id), soon = rem }
				end
			end
		end
	end
	local R = T.Raidbuffs
	if R and T.Enabled("rb") and R.Missing then
		local ok, list = pcall(R.Missing)
		for _, x in ipairs(ok and list or {}) do
			if not x.native then
				local label = x.group and (L["RB_GRP_" .. x.group.key] or R.Label(x.e)) or R.Label(x.e)
				if x.group then
					if (x.have or 0) < (x.need or 0) then
						out[#out + 1] = { icon = R.Icon(x.e), text = label }
					elseif x.left and x.left > 0 and x.left < SOON then
						out[#out + 1] = { icon = R.Icon(x.e), text = label, soon = x.left }
					end
				elseif not x.info then
					out[#out + 1] = { icon = R.Icon(x.e), text = label }
				elseif x.left and x.left > 0 and x.left < SOON then
					out[#out + 1] = { icon = R.Icon(x.e), text = label, soon = x.left }
				end
			end
		end
	end
	return out
end

local f = CreateFrame("Frame", "KeineZeitBereit", UIParent, "BackdropTemplate")
f:SetSize(300, 60)
f:SetFrameStrata("DIALOG")
f:Hide()
G.Skin(f, "menu")
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
f.title:SetPoint("TOPLEFT", 10, -8)
local close = G.MakeClose(f)
close:SetPoint("TOPRIGHT", -2, -2)
close:SetScript("OnClick", function() f:Hide() end)
local lines = {}
local function line(i)
	local l = lines[i]
	if not l then
		l = {}
		l.icon = f:CreateTexture(nil, "ARTWORK")
		l.icon:SetSize(18, 18)
		l.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		l.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		l.text:SetJustifyH("LEFT")
		l.right = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		l.right:SetJustifyH("RIGHT")
		lines[i] = l
	end
	local y = -30 - (i - 1) * 22
	l.icon:ClearAllPoints()
	l.icon:SetPoint("TOPLEFT", 10, y)
	l.text:ClearAllPoints()
	l.text:SetPoint("LEFT", l.icon, "RIGHT", 6, 0)
	l.text:SetPoint("RIGHT", f, "RIGHT", -96, 0)
	l.right:ClearAllPoints()
	l.right:SetPoint("RIGHT", f, "RIGHT", -10, 0)
	l.right:SetPoint("TOP", l.icon, "TOP", 0, -3)
	return l
end

local hideTimer
-- refresh: Fenster ist schon offen, nur die Liste neu (Platz und Zeit bleiben). Ist alles da, kurz "Alles da" und zu
local function show(refresh)
	if InCombatLockdown() then return end
	local ok, list = pcall(collect)
	if not ok or #list == 0 then
		if refresh and f:IsShown() and ok then
			f.title:SetText("|cff40ff40" .. L.RDY_DONE .. "|r")
			for i = 1, #lines do lines[i].icon:Hide() lines[i].text:Hide() lines[i].right:Hide() end
			f:SetHeight(32)
			if hideTimer then hideTimer:Cancel() end
			hideTimer = C_Timer.NewTimer(3, function() f:Hide() end)
		else
			f:Hide()
		end
		return
	end
	f.title:SetText(L.RDY_TITLE)
	local n = math.min(#list, MAX)
	for i = 1, n do
		local e, l = list[i], line(i)
		l.icon:SetTexture(e.icon or 134400)
		l.text:SetText(e.text or "?")
		if e.soon then
			l.right:SetText(L.RDY_SOON:format(fmt(e.soon)))
			l.right:SetTextColor(1, 0.82, 0.1)
		else
			l.right:SetText(L.RDY_MISSING)
			l.right:SetTextColor(1, 0.3, 0.3)
		end
		l.icon:Show() l.text:Show() l.right:Show()
	end
	for i = n + 1, #lines do
		lines[i].icon:Hide() lines[i].text:Hide() lines[i].right:Hide()
	end
	f:SetHeight(36 + n * 22)
	if refresh then return end
	f:ClearAllPoints()
	if ReadyCheckFrame and ReadyCheckFrame:IsShown() then
		f:SetPoint("BOTTOM", ReadyCheckFrame, "TOP", 0, 8)
	else
		f:SetPoint("TOP", UIParent, "TOP", 0, -140)
	end
	f:Show()
	if hideTimer then hideTimer:Cancel() end
	hideTimer = C_Timer.NewTimer(40, function() f:Hide() end)
end

-- solange das Fenster offen ist: nimmst du etwas, verschwindet es aus der Liste (kurz warten, bis die Raid
-- Consumables den neuen Buff kennen)
local pend
local function refreshSoon()
	if pend or not f:IsShown() then return end
	pend = true
	C_Timer.After(0.8, function()
		pend = nil
		if f:IsShown() then show(true) end
	end)
end
local upd = CreateFrame("Frame")
upd:SetScript("OnEvent", refreshSoon)
f:SetScript("OnShow", function()
	if upd.RegisterUnitEvent then
		upd:RegisterUnitEvent("UNIT_AURA", "player")
		upd:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
	else
		upd:RegisterEvent("UNIT_AURA")
		upd:RegisterEvent("UNIT_INVENTORY_CHANGED")
	end
	upd:RegisterEvent("BAG_UPDATE_DELAYED")
end)
f:SetScript("OnHide", function() upd:UnregisterAllEvents() end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("READY_CHECK")
ev:RegisterEvent("READY_CHECK_FINISHED")
ev:SetScript("OnEvent", function(_, event)
	if event == "READY_CHECK" then
		-- kurz warten, bis das Fenster vom Spiel da ist
		C_Timer.After(0.3, function() show() end)
	else
		f:Hide()
	end
end)
T.ReadyCheckPreview = function() show() end
