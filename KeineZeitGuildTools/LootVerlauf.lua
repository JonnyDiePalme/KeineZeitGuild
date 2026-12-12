-- Keine Zeit Guild Tools: Loot Verlauf (nur Offiziere). Speichert jede Vergabe aus Gargul fuer immer,
-- mit allen Teilnehmern vom Raid Abend. Warnt den Pluendermeister, wenn jemand auf ein Item rollt, das er schon hat.
-- Gargul oeffnet sich selbst fuer andere Addons (_G.Gargul): wir hoeren nur auf seine Ereignisse und lesen
-- seinen Verlauf, es wird kein Code von Gargul uebernommen.
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.AddPage then return end
local T, L = G.Tools, G.L

G.AddTexts({
	LV_NAME = "Loot Verlauf", LV_DESC = "Wer hat was bekommen: alle Vergaben aus Gargul, mit Raid Abenden (nur Offiziere)",
	LV_SEARCH = "Spieler oder Item", LV_ALL = "Vergaben", LV_PLAYERS = "Pro Spieler", LV_IMPORT = "Aus Gargul holen", LV_EXPORT = "Export",
	LV_SUM = "%d Vergaben, %d Spieler, %d Raid Abende", LV_NONE = "Noch nichts gespeichert. Vergaben aus Gargul kommen von selbst, alte holt Aus Gargul holen.",
	LV_NOGARGUL = "Gargul ist nicht geladen. Der Verlauf füllt sich, sobald jemand mit Gargul verteilt.",
	LV_IMPORTED = "%d Vergaben aus Gargul übernommen.", LV_DE = "entzaubert", LV_MS = "MS", LV_OS = "OS",
	LV_P_ROW = "%d MS, %d OS, %d Raid Abende",
	LV_WARN = "%s hat %s schon am %s bekommen", LV_WARN_N = " (%d mal)",
	LV_M_DE = "Als entzaubert markieren", LV_M_UNDE = "Nicht mehr entzaubert", LV_M_WINNER = "Anderer Gewinner ...", LV_M_DEL = "Löschen",
	LV_ASK_WINNER = "Neuer Gewinner (Name):", LV_ASK_DEL = "Diese Vergabe löschen?", LV_EDITED = "geändert von %s",
	LV_EXPORT_T = "Export für Sheets", LV_EXPORT_HINT = "Strg+A, dann Strg+C. In Google Sheets einfach einfügen.",
	LV_TIP_ROW = "Rechtsklick: entzaubert, anderer Gewinner oder löschen",
	LV_HEAD = "Datum\tSpieler\tItem\tItemID\tArt",
}, {
	LV_NAME = "Loot History", LV_DESC = "Who got what: every award from Gargul, with raid nights (officers only)",
	LV_SEARCH = "Player or item", LV_ALL = "Awards", LV_PLAYERS = "Per player", LV_IMPORT = "Take from Gargul", LV_EXPORT = "Export",
	LV_SUM = "%d awards, %d players, %d raid nights", LV_NONE = "Nothing saved yet. Awards from Gargul come in by themselves, old ones with Take from Gargul.",
	LV_NOGARGUL = "Gargul is not loaded. The history fills as soon as someone hands out loot with Gargul.",
	LV_IMPORTED = "%d awards taken from Gargul.", LV_DE = "disenchanted", LV_MS = "MS", LV_OS = "OS",
	LV_P_ROW = "%d MS, %d OS, %d raid nights",
	LV_WARN = "%s already got %s on %s", LV_WARN_N = " (%d times)",
	LV_M_DE = "Mark as disenchanted", LV_M_UNDE = "Not disenchanted", LV_M_WINNER = "Other winner ...", LV_M_DEL = "Delete",
	LV_ASK_WINNER = "New winner (name):", LV_ASK_DEL = "Delete this award?", LV_EDITED = "changed by %s",
	LV_EXPORT_T = "Export for sheets", LV_EXPORT_HINT = "Ctrl+A, then Ctrl+C. Just paste it into Google Sheets.",
	LV_TIP_ROW = "Right click: disenchanted, other winner or delete",
	LV_HEAD = "Date\tPlayer\tItem\tItemID\tType",
})

local LV = {}
T.LootHistory = LV
local function B() return T.BiS end
local function short(n) return type(n) == "string" and G.Short(n) or n end

------------------------------------------------------------
-- Daten im Konto: e = Vergaben (Schluessel = Pruefsumme von Gargul), n = Raid Abende (Tag und Instanz)
------------------------------------------------------------
local function db()
	local d = KeineZeitGuildToolsDB
	if not d then return nil end
	d.lootlog = d.lootlog or {}
	local o = d.lootlog
	o.e = o.e or {}
	o.n = o.n or {}
	return o
end
local function night(t)
	local inst = G.Call("GetInstanceInfo")
	return date("%Y-%m-%d", t or time()) .. "|" .. (type(inst) == "string" and inst or "?")
end
-- Teilnehmer vom Raid Abend merken (jeder, der bei einer Vergabe im Raid war)
local function noteRoster(key)
	local d = db()
	if not d or not (IsInRaid and IsInRaid()) then return end
	local n = d.n[key]
	if not n then
		n = { t = time(), m = {} }
		d.n[key] = n
	end
	for i = 1, (GetNumGroupMembers() or 0) do
		local name = G.Call("GetUnitName", "raid" .. i, true) or UnitName("raid" .. i)
		if type(name) == "string" and not G.Secret(name) then n.m[short(name)] = true end
	end
end
local function isDE(to)
	local GL = _G.Gargul
	local de = GL and GL.Exporter and GL.Exporter.disenchantedItemIdentifier
	return de and to == de
end
local function store(e, live)
	if type(e) ~= "table" or type(e.itemID) ~= "number" then return false end
	local d = db()
	if not d then return false end
	local key = tostring(e.checksum or (e.itemID .. ":" .. tostring(e.awardedTo) .. ":" .. tostring(e.timestamp)))
	local old = d.e[key]
	-- von Hand geaendert: die Aenderung bleibt
	if old and old.ed then return false end
	local de = isDE(e.awardedTo)
	d.e[key] = {
		i = e.itemID, l = e.itemLink, t = tonumber(e.timestamp) or time(),
		to = de and (old and old.to) or short(e.awardedTo), by = short(e.awardedBy),
		os = e.OS and true or nil, de = de or nil, c = e.winnerClass,
		n = old and old.n or (live and night()) or nil,
	}
	if live then noteRoster(d.e[key].n) end
	return not old
end
local isOfficer
function LV.FromGargul(e)
	-- nur Offiziere speichern (der Gildenrang ist bei einer Vergabe sicher geladen)
	if not (isOfficer and isOfficer()) then return end
	store(e, true)
	G.Changed()
end
function LV.Import()
	local hist = type(GargulDB) == "table" and GargulDB.AwardHistory
	if type(hist) ~= "table" then return 0 end
	local n = 0
	for _, e in pairs(hist) do
		if store(e, false) then n = n + 1 end
	end
	G.Changed()
	return n
end
-- alle Vergaben eines Spielers fuer ein Item (ohne entzaubert)
function LV.Got(player, itemID)
	local d = db()
	local out = {}
	if not d then return out end
	player = short(player)
	for _, v in pairs(d.e) do
		if v.i == itemID and v.to == player and not v.de then out[#out + 1] = v end
	end
	table.sort(out, function(a, b) return a.t < b.t end)
	return out
end

------------------------------------------------------------
-- Gargul: Vergaben mitschreiben und den Pluendermeister warnen
------------------------------------------------------------
local warned = {}
local function checkRoll()
	local GL = _G.Gargul
	local ro = GL and GL.RollOff
	local cur = ro and ro.CurrentRollOff
	if not cur or type(cur.Rolls) ~= "table" or not cur.itemID then return end
	local ok, mine = pcall(ro.startedByMe, ro)
	if not ok or not mine then return end
	local roll = cur.Rolls[#cur.Rolls]
	local who = roll and short(roll.player)
	if not who then return end
	local k = tostring(cur.uuid or cur.itemID) .. who
	if warned[k] then return end
	warned[k] = true
	local got = LV.Got(who, cur.itemID)
	if #got == 0 then return end
	local link = cur.itemLink or select(2, G.Call("GetItemInfo", cur.itemID)) or ("#" .. cur.itemID)
	local msg = L.LV_WARN:format(who, link, date("%d.%m.%Y", got[#got].t)) .. (#got > 1 and L.LV_WARN_N:format(#got) or "")
	print("|cffff8800Keine Zeit:|r " .. msg)
	if RaidNotice_AddMessage and RaidWarningFrame then
		RaidNotice_AddMessage(RaidWarningFrame, msg, { r = 1, g = 0.55, b = 0 })
	end
end
local hooked = false
local function hook()
	local GL = _G.Gargul
	if hooked or not GL or not GL.Events or not GL.Events.register then return end
	hooked = true
	local E = GL.Events
	pcall(E.register, E, "KeineZeitLV_Award", "GL.ITEM_AWARDED", function(_, e) pcall(LV.FromGargul, e) end)
	pcall(E.register, E, "KeineZeitLV_Edit", "GL.ITEM_AWARD_EDITED", function(_, e) pcall(LV.FromGargul, e) end)
	pcall(E.register, E, "KeineZeitLV_Unaward", "GL.ITEM_UNAWARDED", function(_, e)
		local d = db()
		if d and type(e) == "table" and e.checksum and d.e[tostring(e.checksum)] and not d.e[tostring(e.checksum)].ed then
			d.e[tostring(e.checksum)] = nil
			G.Changed()
		end
	end)
	pcall(E.register, E, "KeineZeitLV_Roll", "GL.ROLLOFF_ROLL_ACCEPTED", function() pcall(checkRoll) end)
end
local hev = CreateFrame("Frame")
hev:RegisterEvent("PLAYER_LOGIN")
hev:RegisterEvent("ADDON_LOADED")
hev:SetScript("OnEvent", function(_, event, name)
	if event == "PLAYER_LOGIN" or name == "Gargul" then
		C_Timer.After(5, function()
			if T.Enabled("lv") then hook() end
		end)
	end
end)

------------------------------------------------------------
-- Rechte: wie BiS Listen und Raid Check
------------------------------------------------------------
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
isOfficer = function()
	local b = B()
	if not (b and b.MyRank) then return false end
	local r = b.MyRank()
	return r ~= nil and r <= rankSetting()
end

------------------------------------------------------------
-- Seite
------------------------------------------------------------
local state = { mode = "all", filter = nil }
local page = CreateFrame("Frame")
local main = G.Panel(page)
main:SetAllPoints()
local mAll = G.MakeToggle(main, 110, 24)
mAll:SetPoint("TOPLEFT", 10, -10)
mAll:SetScript("OnClick", function() state.mode = "all" LV.draw() end)
local mPl = G.MakeToggle(main, 110, 24)
mPl:SetPoint("LEFT", mAll, "RIGHT", 4, 0)
mPl:SetScript("OnClick", function() state.mode = "players" LV.draw() end)
local impBtn = G.MakeButton(main, 130, 24)
impBtn:SetPoint("LEFT", mPl, "RIGHT", 10, 0)
impBtn:SetScript("OnClick", function()
	print("|cffffd100Keine Zeit:|r " .. L.LV_IMPORTED:format(LV.Import()))
end)
local expBtn = G.MakeButton(main, 80, 24)
expBtn:SetPoint("LEFT", impBtn, "RIGHT", 4, 0)
local searchBg, search = G.EditBox(main, 160, true)
searchBg:SetPoint("TOPRIGHT", -10, -12)
search:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	state.filter = t ~= "" and t:lower() or nil
	if LV.draw then LV.draw() end
end)
local sum = main:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
sum:SetPoint("TOPLEFT", 12, -44)
sum:SetPoint("RIGHT", -12, 0)
sum:SetJustifyH("LEFT")
local listArea = CreateFrame("Frame", nil, main)
listArea:SetPoint("TOPLEFT", 6, -64)
listArea:SetPoint("BOTTOMRIGHT", -6, 30)
local list = G.MakeList(listArea, 26)
local foot = main:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot:SetPoint("BOTTOMLEFT", 10, 10)
foot:SetPoint("RIGHT", -10, 0)
foot:SetJustifyH("LEFT")

local function itemName(v)
	local n = G.Call("GetItemInfo", v.i)
	if type(n) == "string" then return n end
	if type(v.l) == "string" then return v.l:match("%[(.-)%]") or ("#" .. v.i) end
	return "#" .. v.i
end
local function classColor(c)
	local cc = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
	if cc then return cc.r, cc.g, cc.b end
	return 1, 1, 1
end
local function sorted()
	local d = db()
	local out = {}
	for key, v in pairs(d and d.e or {}) do
		local name = itemName(v)
		if not state.filter or (v.to or ""):lower():find(state.filter, 1, true) or name:lower():find(state.filter, 1, true) then
			out[#out + 1] = { key = key, v = v, name = name }
		end
	end
	table.sort(out, function(a, b) return a.v.t > b.v.t end)
	return out
end

-- Gewinner aendern und loeschen: mit Name und Zeit festhalten
local editKey
StaticPopupDialogs["KEINEZEIT_LV_WINNER"] = {
	text = "%s", button1 = OKAY, button2 = CANCEL, hasEditBox = 1, maxLetters = 40,
	timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function(self)
		local eb = self.editBox or (self.GetEditBox and self:GetEditBox())
		local t = eb and eb:GetText() or ""
		t = t:gsub("^%s+", ""):gsub("%s+$", "")
		local d = db()
		local v = d and editKey and d.e[editKey]
		if v and t ~= "" then
			v.to, v.de = t, nil
			v.ed = { by = short((G.RealMe or G.Me)()), t = time() }
			G.Changed()
		end
	end,
	EditBoxOnEnterPressed = function(self)
		local p = self:GetParent()
		local b = p.button1 or (p.GetButton1 and p:GetButton1())
		if b then b:Click() end
	end,
}
StaticPopupDialogs["KEINEZEIT_LV_DEL"] = {
	text = "%s", button1 = YES, button2 = NO, timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function()
		local d = db()
		if d and editKey then d.e[editKey] = nil G.Changed() end
	end,
}
local function rowMenu(row, key, v)
	if not (T.Share and T.Share.Menu) then return end
	T.Share.Menu({
		{ head = true, text = itemName(v) },
		{ text = v.de and L.LV_M_UNDE or L.LV_M_DE, fn = function()
			v.de = (not v.de) or nil
			v.ed = { by = short((G.RealMe or G.Me)()), t = time() }
			G.Changed()
		end },
		{ text = L.LV_M_WINNER, fn = function() editKey = key StaticPopup_Show("KEINEZEIT_LV_WINNER", L.LV_ASK_WINNER) end },
		{ text = L.LV_M_DEL, fn = function() editKey = key StaticPopup_Show("KEINEZEIT_LV_DEL", L.LV_ASK_DEL) end },
	}, row)
end

-- Export: eine Zeile pro Vergabe, mit Tabs getrennt (fuer Google Sheets)
local ex = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
ex:SetSize(560, 400)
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
exBox:SetWidth(500)
exBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
exScroll:SetScrollChild(exBox)
expBtn:SetScript("OnClick", function()
	local lines = { L.LV_HEAD }
	local rows = sorted()
	for i = #rows, 1, -1 do
		local v = rows[i].v
		lines[#lines + 1] = table.concat({ date("%d.%m.%Y", v.t), v.to or "", rows[i].name, tostring(v.i),
			v.de and L.LV_DE or (v.os and L.LV_OS or L.LV_MS) }, "\t")
	end
	ex.title:SetText(L.LV_EXPORT_T)
	ex.hint:SetText(L.LV_EXPORT_HINT)
	exBox:SetText(table.concat(lines, "\n"))
	ex:Show()
	exBox:SetFocus()
	exBox:HighlightText()
end)

local function draw()
	if not page:IsVisible() then return end
	-- beim ersten Oeffnen einmal den alten Verlauf aus Gargul holen
	local d0 = db()
	if d0 and not d0.imported and type(GargulDB) == "table" then
		d0.imported = true
		pcall(LV.Import)
	end
	mAll:SetText(L.LV_ALL)
	mPl:SetText(L.LV_PLAYERS)
	mAll:SetActive(state.mode == "all")
	mPl:SetActive(state.mode == "players")
	impBtn:SetText(L.LV_IMPORT)
	expBtn:SetText(L.LV_EXPORT)
	if search.SetPlaceholder then pcall(search.SetPlaceholder, search, L.LV_SEARCH) end
	local d = db()
	local rows = sorted()
	local players, nights = {}, 0
	for _ in pairs(d and d.n or {}) do nights = nights + 1 end
	for _, r in ipairs(rows) do if r.v.to then players[r.v.to] = players[r.v.to] or { ms = 0, os = 0, c = r.v.c } end end
	local np = 0
	for _ in pairs(players) do np = np + 1 end
	sum:SetText(L.LV_SUM:format(#rows, np, nights))
	foot:SetText(_G.Gargul and L.LV_TIP_ROW or L.LV_NOGARGUL)
	if state.mode == "players" then
		for _, r in ipairs(rows) do
			local p = players[r.v.to]
			if p and not r.v.de then
				if r.v.os then p.os = p.os + 1 else p.ms = p.ms + 1 end
			end
		end
		local names = {}
		for n in pairs(players) do names[#names + 1] = n end
		table.sort(names, function(a, b)
			local x, y = players[a], players[b]
			if x.ms ~= y.ms then return x.ms > y.ms end
			return a < b
		end)
		list:Set(#names, function(r, i)
			local n, p = names[i], players[names[i]]
			local cnt = 0
			for _, ni in pairs(d.n) do if ni.m and ni.m[n] then cnt = cnt + 1 end end
			r.hasIcon = false
			r.text:SetText(n)
			r.text:SetTextColor(classColor(p.c))
			r.right:SetText(L.LV_P_ROW:format(p.ms, p.os, cnt))
			r:SetScript("OnClick", function()
				state.mode = "all"
				search:SetText(n)
			end)
		end, L.LV_NONE)
		return
	end
	list:Set(#rows, function(r, i)
		local e, v = rows[i], rows[i].v
		r.hasIcon = true
		r.icon:SetTexture(G.Call("C_Item.GetItemIconByID", v.i) or 134400)
		r.text:SetText(itemName(v))
		local q = select(3, G.Call("GetItemInfo", v.i))
		local qc = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
		if qc then r.text:SetTextColor(qc.r, qc.g, qc.b) else r.text:SetTextColor(1, 1, 1) end
		local kind = v.de and ("|cff808080" .. L.LV_DE .. "|r") or (v.os and ("|cffffd100" .. L.LV_OS .. "|r") or ("|cff40ff40" .. L.LV_MS .. "|r"))
		local cr, cg, cb = classColor(v.c)
		r.right:SetText(("|cff%02x%02x%02x%s|r   %s   |cff808080%s|r"):format(cr * 255, cg * 255, cb * 255, v.to or "?", kind, date("%d.%m.%Y", v.t)))
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r:SetScript("OnClick", function(self, btn)
			if btn == "RightButton" then rowMenu(self, e.key, v) end
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			pcall(GameTooltip.SetItemByID, GameTooltip, v.i)
			if v.by then GameTooltip:AddLine("Gargul: " .. v.by, 0.6, 0.6, 0.6) end
			if v.ed then GameTooltip:AddLine(L.LV_EDITED:format(v.ed.by or "?"), 1, 0.6, 0.2) end
			GameTooltip:AddLine(L.LV_TIP_ROW, 0.5, 0.8, 1)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end, L.LV_NONE)
end
LV.draw = draw
page:SetScript("OnShow", draw)
T.AddPage("lv", page, draw)
G.OnChange(function() if page:IsVisible() then draw() end end)

T.Register({
	key = "lv",
	order = 8,
	icon = "Interface\\Icons\\INV_Misc_Bag_10_Blue",
	name = function() return L.LV_NAME end,
	desc = function() return L.LV_DESC end,
	enable = function(on) if on then hook() end end,
	visible = function() return isOfficer() end,
	rank = {
		get = function() return rankSetting() end,
		set = function(n)
			local d, b = db(), B()
			local g = b and b.Guild and b.Guild()
			if not d or not g then return end
			d.rank = d.rank or {}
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
