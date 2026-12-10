-- Keine Zeit Guild Tools: Raid Check (nur Offiziere). Betrachtet im Raid einen nach dem anderen, merkt sich Gear und
-- Verzauberungen und gleicht sie ab: gegen eine Vorlage pro Klasse und Talentbaum (WowSims, RaidCheckDaten.lua).
-- Vorlagen lassen sich als Kopie bearbeiten, das WowSims Original bleibt. Ohne Vorlage zaehlt nur "etwas drauf".
-- Dazu: in BiS Listen ein Knopf, der die geplanten Verzauberungen eines Spielers gegen die Vorlage prueft.
local G = KeineZeitGuild
if not G or not G.Tools then return end
local T, L = G.Tools, G.L
local D = KeineZeitRaidCheck_Daten or { presets = {} }

G.AddTexts({
	RC_NAME = "Raid Check", RC_DESC = "Gear und Verzauberungen vom Raid prüfen (nur Offiziere)",
	RC_SCAN = "Raid scannen", RC_SCAN_TIP = "Betrachtet alle in der Gruppe neu, einen nach dem anderen. Geht nur ausserhalb vom Kampf und in etwa 30 Metern.",
	RC_SCANNING = "Scanne, %d offen", RC_GEAR = "Gear", RC_VZ = "VZ", RC_EDIT_BTN = "BiS VZ", RC_SEARCH = "Spieler suchen", RC_CHOOSE = "BiS VZ wählen", RC_SCANNED = "gescannt vor %s",
	RC_ED_COPYROW = "bearbeitet", RC_ED_USE_TIP = "Haken: diese bearbeitete Version gilt. Ohne Haken gilt die von WowSims.",
	RC_SUM = "Raid: %d von %d Verzauberungen, %d Spieler komplett, %d nicht gescannt",
	RC_NOGROUP = "Nicht im Schlachtzug: zuletzt gescannte Spieler.",
	RC_NONE = "Noch niemand gescannt. Im Schlachtzug auf Raid scannen klicken.",
	RC_NOTYET = "noch nicht gescannt", RC_AGO = "vor %s", RC_ENCH = "%d/%d",
	RC_ANY = "Nur prüfen, ob etwas drauf ist", RC_AUTO = "Automatisch (nach Talenten)",
	RC_FOR_ONE = "Vorlage nur für %s", RC_FOR_ALL = "Vorlage für alle %s, %s", RC_TREE = "Baum %d",
	RC_TIP_WANT = "soll: %s", RC_TIP_NONE = "keine Verzauberung", RC_TIP_CLICK = "Klick: Spieler ansehen. Rechtsklick: Vorlage wählen",
	RC_NODATA = "Keine Vorlagen gefunden. WowSims Daten holen.bat starten, dann liegt RaidCheckDaten.lua im Tools Ordner.",
	RC_STAND = "Vorlagen von WowSims, Stand %s",
	RC_PARTY = "Auch in Gruppen", RC_PARTY_TIP = "Scannt nicht nur im Schlachtzug, sondern auch in einer normalen Gruppe. Allein dann dich selbst und dein Ziel, zum Ausprobieren.",
	RC_FOOT = "Rot fehlt, gelb ist eine andere Verzauberung als in der Vorlage. Ohne Vorlage zählt nur, ob etwas drauf ist.",
	RC_BACK = "< Übersicht", RC_PRESET = "Vorlage: %s", RC_NOPRESET = "ohne Vorlage",
	-- Vorlagen bearbeiten
	RC_ED_TITLE = "BiS Verzauberungen anpassen", RC_ED_PICK = "Links eine Vorlage wählen.",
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
	RC_SCAN = "Scan raid", RC_SCAN_TIP = "Inspects everyone in the group again, one after another. Only out of combat and within about 30 yards.",
	RC_SCANNING = "Scanning, %d left", RC_GEAR = "Gear", RC_VZ = "Ench", RC_EDIT_BTN = "BiS ench", RC_SEARCH = "Search player", RC_CHOOSE = "Choose BiS ench", RC_SCANNED = "scanned %s ago",
	RC_ED_COPYROW = "edited", RC_ED_USE_TIP = "Check: this edited version applies. Without check the WowSims one applies.",
	RC_SUM = "Raid: %d of %d enchants, %d players complete, %d not scanned",
	RC_NOGROUP = "Not in a raid: players scanned last.",
	RC_NONE = "Nobody scanned yet. Click Scan raid while in a group.",
	RC_NOTYET = "not scanned yet", RC_AGO = "%s ago", RC_ENCH = "%d/%d",
	RC_ANY = "Only check that something is on", RC_AUTO = "Automatic (by talents)",
	RC_FOR_ONE = "Template only for %s", RC_FOR_ALL = "Template for all %s, %s", RC_TREE = "Tree %d",
	RC_TIP_WANT = "wanted: %s", RC_TIP_NONE = "no enchant", RC_TIP_CLICK = "Click: view player. Right click: choose template",
	RC_NODATA = "No templates found. Run WowSims Daten holen.bat, then RaidCheckDaten.lua is in the Tools folder.",
	RC_STAND = "Templates from WowSims, as of %s",
	RC_PARTY = "Also in groups", RC_PARTY_TIP = "Scans not only in a raid but also in a normal group. Alone it scans you and your target, to try it out.",
	RC_FOOT = "Red is missing, yellow is a different enchant than the template. Without a template it only counts whether something is on.",
	RC_BACK = "< Overview", RC_PRESET = "Template: %s", RC_NOPRESET = "no template",
	RC_ED_TITLE = "Adjust BiS enchants", RC_ED_PICK = "Pick a template on the left.",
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
	r.copy = r.copy or {} -- Vorlage -> { e = bearbeitet, base = WowSims beim Kopieren }
	r.use = r.use or {}   -- Vorlage -> "copy", wenn die Kopie gilt
	if not r.v2 then r.p, r.pre, r.v2 = {}, {}, true end -- ab jetzt mit vollem Namen
	return r
end
local presetByKey = {}
for _, p in ipairs(D.presets or {}) do presetByKey[p.key] = p end
-- Verzauberungen, die fuer eine Vorlage gelten: die aktive Kopie oder WowSims
function RC.Ench(p)
	if not p then return nil end
	local d = db()
	local c = d and d.copy[p.key]
	if c and d.use[p.key] == "copy" then return c.e end
	return p.e
end
local function className(cls)
	return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]) or cls or "?"
end
local function classColor(cls)
	local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
	if c then return c.r, c.g, c.b end
	return 0.8, 0.8, 0.8
end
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
-- Kosten einer Verzauberung zum aktuellen Preis (Mats aus den Berufen), nil wenn unbekannt
local function cost(slot, e)
	local b = B()
	if not b or not e or e == true or not G.RecipeMats or not G.Price then return nil end
	if b.EnchantIsItem and b.EnchantIsItem(slot) then return nil end
	local rid = b.EnchantCraft and b.EnchantCraft(slot, e)
	local ok, mats = pcall(G.RecipeMats, rid or 0)
	if not rid or not ok or type(mats) ~= "table" or #mats == 0 then return nil end
	local c = 0
	for _, x in ipairs(mats) do
		local p = G.Price(x.id)
		if not p then return nil end
		c = c + p * (x.count or 1)
	end
	return c
end
local function money(c) return G.Money and G.Money(math.floor(c + 0.5)) or tostring(c) end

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
local function store(name, class, gear, tree)
	local d = db()
	if not d or not name then return end
	local old = d.p[name] or {}
	d.p[name] = { c = class or old.c, t = time(), g = gear, tree = tree or old.tree }
end
local fullName -- weiter unten, braucht die Gildenliste
local function readSelf()
	local _, cls = UnitClass("player")
	store(fullName("player") or short(UnitName("player")), cls, readGear("player"), readTree(false))
end
-- Gildenliste: Vorname -> voller Name mit Nachname (Forever), nur wer in der Gilde ist, wird gescannt
local roster, rosterT = {}, -100
local function guildRoster()
	if GetTime() - rosterT < 5 then return roster end
	rosterT = GetTime()
	local n = G.Call("GetNumGuildMembers")
	if type(n) ~= "number" or n == 0 then return roster end
	local r = {}
	for i = 1, n do
		local name, _, _, _, _, _, _, _, _, _, cls = G.Call("GetGuildRosterInfo", i)
		if type(name) == "string" and not (G.Secret and G.Secret(name)) then
			name = short(name)
			r[name] = { full = name, cls = cls }
			local first = name:match("^(%S+)%s")
			if first then
				-- gleicher Vorname zweimal: nur mit passender Klasse eindeutig
				local old = r["\1" .. first]
				if old == nil then r["\1" .. first] = { full = name, cls = cls } else r["\1" .. first] = false end
			end
		end
	end
	roster = r
	return roster
end
-- voller Name einer Einheit, nil wenn nicht in der Gilde
fullName = function(u)
	local n = short(UnitName(u))
	if not n then return nil end
	local r = guildRoster()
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
	for _, u in ipairs(units()) do
		local name = fullName(u)
		if name and UnitExists(u) then
			if UnitIsUnit(u, "player") then
				if force[name] or not d.p[name] or now - d.p[name].t > 60 then
					readSelf()
					force[name] = nil
				end
			else
				local info = d.p[name]
				local stale = force[name] or not info or now - info.t > KEEP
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
		local name = fullName(u)
		if name and (force[name] or not d.p[name]) then n = n + 1 end
	end
	return n
end
function RC.ScanAll()
	for _, u in ipairs(units()) do
		local name = fullName(u)
		if name then force[name], fails[name] = true, nil end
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
				store(cur.name, cls, gear, tree)
				-- unvollstaendig: beim naechsten Durchgang nochmals betrachten, aber nicht endlos
				fails[cur.name] = complete and nil or (fails[cur.name] or 0) + 1
				force[cur.name] = (not complete and fails[cur.name] < 3) or nil
			end
			if ClearInspectPlayer then pcall(ClearInspectPlayer) end
			if RC.draw then RC.draw() end
		end
		local function attempt()
			local u = cur.unit
			if inspecting ~= cur or not UnitExists(u) or fullName(u) ~= cur.name then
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
-- Abgleich
------------------------------------------------------------
function RC.PresetFor(name, info)
	local d = db() or { pre = {}, cls = {} }
	local pick = name and d.pre[name]
	if pick == "any" then return nil, "any" end
	if pick and presetByKey[pick] then return presetByKey[pick], "one" end
	if info and info.c and info.tree then
		local k = d.cls[info.c .. ":" .. info.tree]
		if k == "any" then return nil, "any" end
		if k and presetByKey[k] then return presetByKey[k], "cls" end
		for _, p in ipairs(D.presets or {}) do
			if p.cls == info.c then
				for _, t in ipairs(p.trees or {}) do
					if t == info.tree then return p, "auto" end
				end
			end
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
			elseif w ~= true and e ~= w then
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
	for _, p in ipairs(D.presets or {}) do
		if not info.c or p.cls == info.c then add(p.label, p.key, cur == p.key, setOne) end
	end
	if info.c and info.tree then
		local ck = info.c .. ":" .. info.tree
		local curC = d.cls[ck]
		entries[#entries + 1] = { head = true, text = L.RC_FOR_ALL:format(className(info.c), L.RC_TREE:format(info.tree)) }
		local setCls = function(k) d.cls[ck] = k end
		add(L.RC_AUTO, nil, curC == nil, setCls)
		add(L.RC_ANY, "any", curC == "any", setCls)
		for _, p in ipairs(D.presets or {}) do
			if p.cls == info.c then add(p.label, p.key, curC == p.key, setCls) end
		end
	end
	openMenu(entries)
end

------------------------------------------------------------
-- Auswahl einer Verzauberung (Liste mit Suche, ohne Berufe)
------------------------------------------------------------
local picker = CreateFrame("Frame", "KeineZeitRCPick", UIParent, "BackdropTemplate")
picker:SetSize(320, 380)
picker:SetFrameStrata("FULLSCREEN_DIALOG")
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
		r:SetScript("OnClick", function()
			picker:Hide()
			if picker.onPick then picker.onPick(e.eff or nil) end
		end)
	end)
end
pickSearch:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	pickFilter = t ~= "" and t:lower() or nil
	pickDraw()
end)
local function openPicker(slot, cur, onPick)
	picker.slot, picker.cur, picker.onPick = slot, cur, onPick
	picker.head:SetText(slotName(slot))
	pickSearch:SetText("")
	pickFilter = nil
	picker:ClearAllPoints()
	local x, cy = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	picker:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s + 10, cy / s)
	picker:Show()
	pickDraw()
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
	if not p then
		for _, x in ipairs(D.presets or {}) do
			if x.cls == class then p = x break end
		end
	end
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
			elseif plan ~= w then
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
	if not p then
		for _, x in ipairs(D.presets or {}) do
			if x.cls == lc.class then p = x break end
		end
	end
	lc.title:SetText(L.RC_LIST_TITLE:format(name or "?"))
	lcPreset:SetText(L.RC_PRESET:format(p and p.label or L.RC_NOPRESET))
	lcPreset:SetScript("OnClick", function() presetMenu(name, { c = lc.class, tree = info.tree }, lc.Draw) end)
	local want = p and RC.Ench(p) or {}
	local slots, ok = {}, 0
	for _, s in ipairs(SLOTS) do
		if want[s] then slots[#slots + 1] = s end
	end
	for _, s in ipairs(slots) do
		if list.e[s] == want[s] then ok = ok + 1 end
	end
	lcSum:SetText(L.RC_LIST_SUM:format(ok, #slots))
	lcList:Set(#slots, function(r, i)
		local s = slots[i]
		local plan, w = list.e[s], want[s]
		r.hasIcon = false
		r.two = true
		r.text:SetText("|cffffd100" .. slotName(s) .. "|r   " .. L.RC_TIP_WANT:format(enchName(s, w)))
		local c
		if plan == w then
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
local scanBtn = G.MakeButton(main, 130, 24)
scanBtn:SetPoint("TOPLEFT", 10, -10)
scanBtn:SetScript("OnClick", function() RC.ScanAll() end)
G.Tip(scanBtn, function() return L.RC_SCAN_TIP end)
local mGear = G.MakeToggle(main, 70, 24)
mGear:SetPoint("LEFT", scanBtn, "RIGHT", 10, 0)
mGear:SetScript("OnClick", function() state.mode = "gear" RC.draw() end)
local mVz = G.MakeToggle(main, 70, 24)
mVz:SetPoint("LEFT", mGear, "RIGHT", 4, 0)
mVz:SetScript("OnClick", function() state.mode = "vz" RC.draw() end)
local edBtn = G.MakeToggle(main, 90, 24)
edBtn:SetPoint("LEFT", mVz, "RIGHT", 4, 0)
edBtn:SetScript("OnClick", function() state.mode = "bisvz" state.view = nil RC.draw() end)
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
local searchBg, search = G.EditBox(main, 150, true)
searchBg:SetPoint("TOPRIGHT", -10, -12)
search:HookScript("OnTextChanged", function(self)
	local t = self:GetText() or ""
	state.filter = t ~= "" and t:lower() or nil
	if RC.draw then RC.draw() end
end)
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
local foot = main:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
foot:SetPoint("BOTTOMLEFT", 10, 10)
foot:SetPoint("RIGHT", -10, 0)
foot:SetJustifyH("LEFT")

------------------------------------------------------------
-- Reiter BiS VZ: links Klassen und Vorlagen (bearbeitete Kopie darunter, mit Haken = gilt), rechts die Plaetze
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
local epMake = G.MakeButton(ep, 130, 22)
epMake:SetPoint("TOPLEFT", epLeft, "TOPRIGHT", 14, -30)
local epNote = ep:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
epNote:SetPoint("TOPLEFT", epMake, "BOTTOMLEFT", 0, -8)
epNote:SetPoint("RIGHT", -10, 0)
epNote:SetJustifyH("LEFT")
local epArea = CreateFrame("Frame", nil, ep)
epArea:SetPoint("TOPLEFT", epLeft, "TOPRIGHT", 8, -78)
epArea:SetPoint("BOTTOMRIGHT", 0, 28)
local epRows = G.MakeList(epArea, 26)
local epCost = ep:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
epCost:SetPoint("BOTTOMLEFT", epLeft, "BOTTOMRIGHT", 14, 6)
epCost:SetPoint("RIGHT", -10, 0)
epCost:SetJustifyH("LEFT")
local esel = { key = nil, copy = false }
local function epDraw()
	local d = db()
	if not d then return end
	-- links: Klassen, darunter ihre Vorlagen, eine bearbeitete Kopie eingerueckt darunter
	local rows, lastCls, plist = {}, nil, {}
	for _, p in ipairs(D.presets or {}) do plist[#plist + 1] = p end
	table.sort(plist, function(a, b)
		if a.cls ~= b.cls then return className(a.cls) < className(b.cls) end
		return a.label < b.label
	end)
	for _, p in ipairs(plist) do
		if p.cls ~= lastCls then
			rows[#rows + 1] = { head = true, cls = p.cls }
			lastCls = p.cls
		end
		rows[#rows + 1] = { p = p }
		if d.copy[p.key] then rows[#rows + 1] = { p = p, copy = true } end
	end
	epList:Set(#rows, function(r, i)
		local e = rows[i]
		r.hasIcon = false
		if e.head then
			r.text:SetText(className(e.cls))
			r.text:SetTextColor(classColor(e.cls))
			return
		end
		local selected = esel.key == e.p.key and esel.copy == (e.copy or false)
		if selected then r.sel:Show() end
		if e.copy then
			-- Haken links: diese Kopie gilt
			r.indent = 22
			r.xb = r.xb or {}
			local c = r.rcUse
			if not c then
				c = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
				c:SetSize(20, 20)
				c:SetPoint("LEFT", 2, 0)
				r.rcUse = c
				r.xb.rcUse = c
			end
			c:SetChecked(d.use[e.p.key] == "copy")
			c:SetScript("OnClick", function(self)
				d.use[e.p.key] = self:GetChecked() and "copy" or nil
				if RC.draw then RC.draw() end
			end)
			c:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(L.RC_ED_USE_TIP, 1, 1, 1, true)
				GameTooltip:Show()
			end)
			c:SetScript("OnLeave", function() GameTooltip:Hide() end)
			c:Show()
			r.text:SetText("      " .. L.RC_ED_COPYROW)
			r.text:SetTextColor(1, 0.82, 0)
		else
			r.indent = 10
			r.text:SetText(e.p.label)
			r.text:SetTextColor(0.9, 0.9, 0.9)
		end
		r:SetScript("OnClick", function()
			esel.key, esel.copy = e.p.key, e.copy or false
			RC.draw()
		end)
	end, L.RC_NODATA)
	local p = esel.key and presetByKey[esel.key]
	local copy = p and d.copy[p.key]
	if esel.copy and not copy then esel.copy = false end
	epRows:Shown(p ~= nil)
	epMake:SetShown(p ~= nil)
	if not p then
		epHead:SetText(L.RC_ED_PICK)
		epNote:SetText("")
		epCost:SetText("")
		return
	end
	epHead:SetText((G.ClassHex and G.ClassHex(p.cls) or "") .. className(p.cls) .. "|r  " .. p.label .. (esel.copy and ("  |cffffd100(" .. L.RC_ED_COPYROW .. ")|r") or ""))
	if esel.copy then
		epMake:SetText(L.RC_ED_DEL)
		epMake:SetScript("OnClick", function()
			d.copy[p.key], d.use[p.key] = nil, nil
			esel.copy = false
			RC.draw()
		end)
	elseif copy then
		epMake:SetText(L.RC_ED_COPY .. " >")
		epMake:SetScript("OnClick", function() esel.copy = true RC.draw() end)
	else
		epMake:SetText(L.RC_ED_MAKE)
		epMake:SetScript("OnClick", function()
			local e, base = {}, {}
			for sl, v in pairs(p.e) do e[sl], base[sl] = v, v end
			d.copy[p.key] = { e = e, base = base }
			esel.copy = true
			RC.draw()
		end)
	end
	local note = ""
	if not esel.copy then
		note = L.RC_ED_RO
	else
		local changed = {}
		for _, sl in ipairs(SLOTS) do
			if (copy.base[sl] or 0) ~= (p.e[sl] or 0) then changed[#changed + 1] = slotName(sl) end
		end
		if #changed > 0 then note = "|cffff9933" .. L.RC_ED_CHANGED:format(table.concat(changed, ", ")) .. "|r" end
	end
	epNote:SetText(note)
	local cur = esel.copy and copy.e or p.e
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
		r.text:SetText("|cffffd100" .. slotName(sl) .. ":|r  " .. (e and enchName(sl, e) or ("|cff808080" .. L.RC_ED_NONE .. "|r")))
		r.text:SetTextColor(1, 1, 1)
		local c = e and cost(sl, e)
		r.right:SetText(c and money(c) or "")
		local differs = esel.copy and (e or 0) ~= (p.e[sl] or 0)
		if differs then
			r.sel:SetColorTexture(1, 0.6, 0.1, 0.15)
			r.sel:Show()
		end
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(slotName(sl), 1, 0.82, 0)
			GameTooltip:AddLine(e and enchName(sl, e) or L.RC_ED_NONE, 1, 1, 1)
			if differs then GameTooltip:AddLine(L.RC_ED_WAS:format(p.e[sl] and enchName(sl, p.e[sl]) or L.RC_ED_NONE), 1, 0.6, 0.2) end
			if esel.copy then GameTooltip:AddLine(L.RC_ED_CLICK, 0.5, 0.8, 1) end
			GameTooltip:Show()
		end)
		r:SetScript("OnClick", function()
			if not esel.copy or not copy then return end
			openPicker(sl, e, function(eff)
				copy.e[sl] = eff
				RC.draw()
			end)
		end)
	end)
end

local function ago(t)
	local s = time() - (t or 0)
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
local function rowIcon(r, i)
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
		r.rc[i] = b
		r.xb = r.xb or {}
		r.xb["rc" .. i] = b
	end
	b:ClearAllPoints()
	b:SetPoint("LEFT", r, "LEFT", NAME_W + (i - 1) * (ICON + GAP), 0)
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

local function drawPlayer(name)
	local d = db()
	local info = d and d.p[name]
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
	foot:SetText(L.RC_AGO:format(ago(info.t)))
	return true
end

local function draw()
	if not page:IsVisible() then return end
	local d = db()
	if not d then return end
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
	for _, f in ipairs({ scanBtn, mGear, mVz, edBtn }) do f:SetShown(not inView) end
	local showParty = not inView and state.mode ~= "bisvz"
	cParty:SetShown(showParty)
	cParty.text:SetShown(showParty)
	backBtn:SetShown(inView and true or false)
	vPreset:SetShown(inView and true or false)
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
		foot:SetText(L.RC_STAND:format(D.stand or "?"))
		return
	end
	ep:Hide()
	list:Shown(true)
	local hasData = D.presets and #D.presets > 0
	foot:SetText(hasData and (L.RC_FOOT .. "  " .. L.RC_STAND:format(D.stand or "?")) or L.RC_NODATA)
	-- wer: aktuelle Gruppe, sonst alle gemerkten
	local rows, inGroup = {}, inRaid()
	if inGroup then
		for _, u in ipairs(units()) do
			local name = fullName(u)
			if name and UnitExists(u) then
				local _, cls = UnitClass(u)
				rows[#rows + 1] = { name = name, cls = cls, info = d.p[name] }
			end
		end
	else
		for name, info in pairs(d.p) do rows[#rows + 1] = { name = name, cls = info.c, info = info } end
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
		if not state.filter or r.name:lower():find(state.filter, 1, true) then shown[#shown + 1] = r end
	end
	table.sort(shown, function(a, b)
		local x = a.res and (a.res.total - a.res.ok) or -1
		local y = b.res and (b.res.total - b.res.ok) or -1
		if x ~= y then return x > y end
		return a.name < b.name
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
			r.right:SetText((okAll and "|cff40ff40" or "|cffffd100") .. L.RC_ENCH:format(res.ok, res.total) .. "|r")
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
				cb:SetText(L.RC_CHOOSE)
				cb:SetScript("OnClick", function() presetMenu(e.name, info) end)
				cb:Show()
				r.rightPad = 118
			end
			local n = 0
			for _, slot in ipairs(SLOTS) do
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
				presetMenu(e.name, info or { c = e.cls })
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
			if info and info.t then GameTooltip:AddLine(L.RC_SCANNED:format(ago(info.t)), 0.6, 0.6, 0.6) end
			GameTooltip:AddLine(L.RC_TIP_CLICK, 0.5, 0.8, 1)
			GameTooltip:Show()
		end)
	end, L.RC_NONE)
end
RC.draw = draw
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
		{ "Vorlagen", "Pro Klasse und Talentbaum kommt die Vorlage aus WowSims. Rechtsklick auf einen Spieler: andere Vorlage für ihn oder für alle seiner Klasse und seines Baums. Ohne Vorlage zählt nur, ob etwas drauf ist." },
		{ "Anpassen", "BiS VZ anpassen: Vorlage wählen, Bearbeiten macht eine Kopie, in der du jede Verzauberung tauschen kannst. Das WowSims Original bleibt. Mit dem Haken wählst du, welche Version gilt. Unten stehen die Kosten aller Verzauberungen." },
		{ "BiS Listen", "In BiS Listen beim Spieler: BiS VZ prüfen zeigt, ob seine geplanten Verzauberungen zur Vorlage passen." },
	} or {
		{ "What is it", "Checks gear and enchants of everyone in the raid. Others need no addon: the tool inspects one after another, out of combat and within about 30 yards." },
		{ "Gear and Ench", "Gear shows all slots per player, hover for the item. Ench shows only slots with an enchant: green fits, red missing, yellow different. Click a player to view them like in BiS lists." },
		{ "Templates", "Per class and talent tree the template comes from WowSims. Right click a player: other template for them or for all of their class and tree. Without a template it only counts whether something is on." },
		{ "Adjust", "Adjust BiS enchants: pick a template, Edit makes a copy where you can swap every enchant. The WowSims original stays. The check picks which version applies. The bottom shows the cost of all enchants." },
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
