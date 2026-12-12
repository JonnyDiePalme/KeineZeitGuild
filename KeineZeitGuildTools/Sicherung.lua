-- Keine Zeit Guild Tools: Sicherungen der eigenen Einstellungen, pro Char, die letzten 30 Tage.
-- Einmal pro Tag beim Einloggen, nur wenn sich etwas geaendert hat (nie waehrend einer Einfuehrung).
-- Gesichert wird nur, was man selbst einstellt. Was von der Gilde kommt (BiS Listen der anderen, gescannte Spieler),
-- kommt per Abgleich wieder und bleibt draussen. Wiederherstellen pro Tool, vorher wird der jetzige Stand gesichert.
-- Die Sicherungen liegen in der Datei vom Char (KeineZeitGuildToolsCharDB.backups).
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T, L = G.Tools, G.L
local Share = T.Share
if not Share then return end

G.AddTexts({
	BK_BTN = "Sicherungen", BK_TITLE = "Sicherungen von %s",
	BK_TIP = "Einmal am Tag beim Einloggen werden deine Einstellungen der Tools gesichert, wenn sich etwas geändert hat. 30 Tage, die letzten 5 bleiben immer.",
	BK_NONE = "Noch keine Sicherung. Die erste kommt beim nächsten Einloggen.",
	BK_PICK = "Sicherung wählen", BK_RESTORE = "Wiederherstellen",
	BK_ASK = "Die angehakten Tools auf den Stand vom %s zurücksetzen? Der jetzige Stand wird vorher gesichert, danach lädt die Oberfläche neu.",
	BK_BEFORE = "vor dem Wiederherstellen", BK_NOTHING = "Nichts angehakt.",
	BK_T_CS = "Consumables", BK_T_CP = "Raid Consumables", BK_T_RB = "Raidbuffs (mit Fenstern)", BK_T_BIS = "BiS Gear",
	BK_T_LR = "Loot Regeln", BK_T_RC = "Raid Check Vorlagen",
}, {
	BK_BTN = "Backups", BK_TITLE = "Backups of %s",
	BK_TIP = "Once a day at login your tools settings are backed up if something changed. 30 days, the last 5 always stay.",
	BK_NONE = "No backup yet. The first one comes with the next login.",
	BK_PICK = "Pick a backup", BK_RESTORE = "Restore",
	BK_ASK = "Reset the ticked tools to the state of %s? The current state is backed up first, then the interface reloads.",
	BK_BEFORE = "before restoring", BK_NOTHING = "Nothing ticked.",
	BK_T_CS = "Consumables", BK_T_CP = "Raid Consumables", BK_T_RB = "Raid buffs (with windows)", BK_T_BIS = "BiS gear",
	BK_T_LR = "Loot rules", BK_T_RC = "Raid check templates",
})

local deep, ser = Share.Copy, Share.Ser
local DAY = 86400
local KEEP_DAYS, KEEP_MIN = 30, 5
local RC_KEYS = { "cls", "own", "pre", "party", "vzf" }

-- Teile der Sicherung: Schluessel, Name, lesen, zurueckschreiben
local PARTS = {
	{ key = "cs", tool = "cs", text = "BK_T_CS", get = function(c) return c.cs end, set = function(c, v) c.cs = v end },
	{ key = "cp", tool = "cp", text = "BK_T_CP", get = function(c) return c.cp end, set = function(c, v) c.cp = v end },
	{ key = "rb", tool = "rb", text = "BK_T_RB", get = function(c) return c.rb end, set = function(c, v) c.rb = v end },
	{ key = "bis", tool = "bis", text = "BK_T_BIS", get = function(c) return c.bis end, set = function(c, v) c.bis = v end },
	{ key = "lr", tool = "lr", text = "BK_T_LR",
		get = function()
			local LR = T.LootRules
			return LR and LR.DB and LR.DB() or nil
		end,
		set = function(_, v)
			local acc = KeineZeitGuildToolsDB
			if not acc or type(v) ~= "table" then return end
			acc.loot = acc.loot or { v2 = true, chars = {} }
			acc.loot.chars = acc.loot.chars or {}
			acc.loot.chars[Share.CharKey()] = v
		end },
	{ key = "rc", tool = "rcheck",
		text = "BK_T_RC",
		get = function()
			local r = KeineZeitGuildToolsDB and KeineZeitGuildToolsDB.rcheck
			if type(r) ~= "table" then return nil end
			local o = {}
			for _, k in ipairs(RC_KEYS) do o[k] = r[k] end
			return next(o) and o or nil
		end,
		set = function(_, v)
			local acc = KeineZeitGuildToolsDB
			if not acc or type(v) ~= "table" then return end
			acc.rcheck = acc.rcheck or {}
			for _, k in ipairs(RC_KEYS) do acc.rcheck[k] = deep(v[k]) end
		end },
}
-- nur Tools, die dieser Char sieht (eingeschaltet oder einschaltbar). Offiziers Tools sonst nicht
local function avail(p)
	local t = T.Get and T.Get(p.tool)
	return t ~= nil and T.Visible(t)
end
local PART = {}
for _, p in ipairs(PARTS) do PART[p.key] = p end

-- kurzer Fingerabdruck statt dem ganzen Text, damit die Sicherung nicht doppelt Platz braucht
local function hash(str)
	local h1, h2 = 5381, 0
	for i = 1, #str do
		local b = str:byte(i)
		h1 = (h1 * 33 + b) % 4294967296
		h2 = (h2 * 31 + b) % 2147483647
	end
	return ("%x-%x-%d"):format(h1, h2, #str)
end
local function snapshot()
	local c = KeineZeitGuildToolsCharDB
	if not c then return nil end
	local data = {}
	for _, p in ipairs(PARTS) do
		local ok, v = pcall(p.get, c)
		if ok and type(v) == "table" then data[p.key] = deep(v) end
	end
	return data
end
local function list()
	local c = KeineZeitGuildToolsCharDB
	if not c then return {} end
	c.backups = c.backups or {}
	return c.backups
end
-- alte wegraeumen: aelter als 30 Tage, aber die letzten 5 bleiben immer
local function prune()
	local b = list()
	local now = time()
	while #b > KEEP_MIN and now - (b[1].t or 0) > KEEP_DAYS * DAY do table.remove(b, 1) end
end
-- force: auch am gleichen Tag (vor dem Wiederherstellen). Gibt true zurueck, wenn gesichert wurde
function T.BackupNow(force, note)
	if Share.Busy() then return false end
	local data = snapshot()
	if not data then return false end
	local b = list()
	local last = b[#b]
	local sig = hash(ser(data) or "")
	if last and last.sig == sig then return false end
	if not force and last and not last.note and date("%Y-%m-%d", last.t) == date("%Y-%m-%d") then
		-- schon heute gesichert: den Stand von heute ersetzen, damit es pro Tag nur eine gibt
		table.remove(b)
	end
	b[#b + 1] = { t = time(), sig = sig, data = data, note = note }
	prune()
	return true
end
local bev = CreateFrame("Frame")
bev:RegisterEvent("PLAYER_LOGIN")
bev:SetScript("OnEvent", function()
	-- nach dem Aufraeumen der Einfuehrung und dem Laden aller Tools
	local function try()
		-- im Kampf (zb Reload im Raid) warten, bis er vorbei ist
		if InCombatLockdown() then C_Timer.After(30, try) return end
		pcall(T.BackupNow, false)
	end
	C_Timer.After(20, try)
end)

------------------------------------------------------------
-- Fenster: links die Sicherungen, rechts die Tools zum Anhaken
------------------------------------------------------------
local win = CreateFrame("Frame", "KeineZeitToolsBackup", UIParent, "BackdropTemplate")
win:SetSize(520, 380)
win:SetPoint("CENTER")
win:Hide()
G.Skin(win, "menu")
G.Popup(win)
win:SetMovable(true)
win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", win.StartMoving)
win:SetScript("OnDragStop", win.StopMovingOrSizing)
win.title = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
win.title:SetPoint("TOPLEFT", 12, -10)
local close = G.MakeClose(win)
close:SetPoint("TOPRIGHT", -4, -4)
close:SetScript("OnClick", function() win:Hide() end)
local tip = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
tip:SetPoint("TOPLEFT", 12, -30)
tip:SetPoint("RIGHT", -12, 0)
tip:SetJustifyH("LEFT")
local area = CreateFrame("Frame", nil, win)
area:SetPoint("TOPLEFT", 6, -64)
area:SetPoint("BOTTOMLEFT", 6, 44)
area:SetWidth(240)
local blist = G.MakeList(area, 24)
local checks = {}
local st = { pick = nil, on = {} }
local restoreBtn = G.MakeButton(win, 180, 24)
restoreBtn:SetPoint("BOTTOMRIGHT", -12, 12)
local info = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
info:SetPoint("BOTTOMLEFT", 12, 18)

local function stamp(b)
	return date("%d.%m.%Y %H:%M", b.t) .. (b.note and ("  |cff808080" .. b.note .. "|r") or "")
end
local draw
draw = function()
	if not win:IsShown() then return end
	win.title:SetText(L.BK_TITLE:format(G.Short and G.Short((G.RealMe or G.Me)()) or UnitName("player")))
	tip:SetText(L.BK_TIP)
	restoreBtn:SetText(L.BK_RESTORE)
	local b = list()
	info:SetText(#b == 0 and L.BK_NONE or "")
	blist:Set(#b, function(r, i)
		local e = b[#b + 1 - i]
		r.hasIcon = false
		r.text:SetText((st.pick == e and "|cffffd100> |r" or "") .. stamp(e))
		r.text:SetTextColor(1, 1, 1)
		r.right:SetText("")
		r:SetScript("OnClick", function()
			st.pick = e
			st.on = {}
			for k in pairs(e.data or {}) do
				if PART[k] and avail(PART[k]) then st.on[k] = true end
			end
			draw()
		end)
	end)
	local y = -64
	for i, p in ipairs(PARTS) do
		local c = checks[i]
		if not c then
			c = T.UI.check(win, function(on) st.on[p.key] = on or nil end)
			checks[i] = c
		end
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", 262, y)
		c.text:SetText(L[p.text])
		local has = st.pick and st.pick.data and st.pick.data[p.key] ~= nil and avail(p)
		c:SetShown(has and true or false)
		c.text:SetShown(has and true or false)
		c:SetChecked(st.on[p.key] and true or false)
		if has then y = y - 26 end
	end
	restoreBtn:SetEnabled(st.pick ~= nil)
end
StaticPopupDialogs["KEINEZEIT_BACKUP_RESTORE"] = {
	text = "%s", button1 = YES, button2 = NO, timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function()
		local e = st.pick
		local c = KeineZeitGuildToolsCharDB
		if not e or not c then return end
		pcall(T.BackupNow, true, L.BK_BEFORE)
		for k in pairs(st.on) do
			local p = PART[k]
			if p and e.data[k] ~= nil then pcall(p.set, c, deep(e.data[k])) end
		end
		ReloadUI()
	end,
}
restoreBtn:SetScript("OnClick", function()
	if not st.pick then return end
	if not next(st.on) then
		print(G.CHAT_BASE .. L.BK_NOTHING)
		return
	end
	StaticPopup_Show("KEINEZEIT_BACKUP_RESTORE", L.BK_ASK:format(date("%d.%m.%Y %H:%M", st.pick.t)))
end)
function T.OpenBackups()
	st.pick, st.on = nil, {}
	win:Show()
	win:Raise()
	draw()
end

-- Knopf unten rechts in den Einstellungen der Tools
local setPage = T.UI and T.UI.setPage
if setPage then
	local btn = G.MakeButton(setPage, 160, 22)
	btn:SetPoint("BOTTOMRIGHT", -12, 36)
	btn:SetScript("OnClick", T.OpenBackups)
	G.Tip(btn, function() return L.BK_TIP end)
	btn:SetScript("OnShow", function(self) self:SetText(L.BK_BTN) end)
	btn:SetText(L.BK_BTN)
end
