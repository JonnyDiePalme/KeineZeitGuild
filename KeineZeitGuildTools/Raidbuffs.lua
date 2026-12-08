-- Keine Zeit Guild Tools: Raidbuffs. Zwei Teile:
-- Buffs: was mir fehlt (nur ausserhalb vom Kampf, nur wenn es jemand in der Gruppe geben kann), Klick fragt im Chat danach
-- Debuffs: was auf dem Ziel ist (auch im Kampf), was sich ersetzt ist ein Feld
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.AddPage then return end
local T, L, P = G.Tools, G.L, G.Tools.Planer
local U = T.UI
local D = KeineZeitRaidbuff_Daten or { buffs = {}, debuffs = {} }

local R = {}
T.Raidbuffs = R

------------------------------------------------------------
-- Speicher pro Char: Auswahl pro Spec, zwei Fenster
------------------------------------------------------------
local function winDefaults(o)
	o.raid = (o.raid == nil) and true or o.raid
	o.dungeon = o.dungeon or false
	o.size = o.size or 32
	o.cols = o.cols or 8
	return o
end
local function db()
	local c = KeineZeitGuildToolsCharDB
	if not c then return nil end
	c.rb = c.rb or {}
	local d = c.rb
	d.sel = d.sel or {}
	for s = 1, 2 do
		d.sel[s] = d.sel[s] or { b = {}, d = {} }
	end
	d.bw = winDefaults(d.bw or { show = false })
	d.bw.mode = d.bw.mode or "remind"
	d.dw = winDefaults(d.dw or { show = false })
	return d
end
R.DB = db
-- Spec, die man auf der Seite bearbeitet (Standard die aktive). Die Fenster nehmen immer die aktive
local editSpec
local function activeSpec() return (P and P.ActiveSpec and P.ActiveSpec()) or 1 end
function R.EditSpec() return editSpec or activeSpec() end
local function sel(spec)
	local d = db()
	return d and d.sel[spec or R.EditSpec()]
end

------------------------------------------------------------
-- Zauber: Name und Icon in der Sprache des Spiels (gemerkt)
------------------------------------------------------------
local nameCache = {}
local function spellName(id)
	if nameCache[id] then return nameCache[id] end
	local n = G.Call("GetSpellInfo", id)
	if type(n) ~= "string" then
		local i = G.Call("C_Spell.GetSpellInfo", id)
		n = type(i) == "table" and i.name or nil
	end
	if type(n) == "string" and not G.Secret(n) then nameCache[id] = n end
	return n
end
local function spellIcon(id)
	local i = G.Call("GetSpellTexture", id)
	if not i then i = G.Call("C_Spell.GetSpellTexture", id) end
	return i or 134400
end
-- kennt das Spiel den Zauber (noch) nicht, zb die grossen Segen: nachladen und solange die andere Version nehmen
local asked = {}
local function ask(id)
	if not id or asked[id] then return end
	asked[id] = true
	G.Call("C_Spell.RequestLoadSpellData", id)
end
function R.Icon(e)
	local i = G.Call("GetSpellTexture", e.spell) or G.Call("C_Spell.GetSpellTexture", e.spell)
	if i then return i end
	ask(e.spell)
	for _, a in ipairs(e.alts or {}) do
		i = G.Call("GetSpellTexture", a) or G.Call("C_Spell.GetSpellTexture", a)
		if i then return i end
	end
	return 134400
end
function R.Label(e)
	local n = spellName(e.spell)
	if n then return n end
	ask(e.spell)
	for _, a in ipairs(e.alts or {}) do
		n = spellName(a)
		if n then return n end
	end
	return (e.n:gsub("^Combat ", ""))
end
-- Einzel und Gruppenversion zusammen, zb "Machtwort: Seelenstärke / Gebet der Seelenstärke"
function R.FullLabel(e)
	local a = R.Label(e)
	local alt = e.alts and e.alts[1] and spellName(e.alts[1])
	if alt and alt ~= a then return a .. " / " .. alt end
	return a
end

-- was einem Spec was bringt (Werte Nummern wie bei WowSims, p = Prozentwert). all = allen
local ALL = { all = true }
local TANK = { 22, 27 }
local PHYS = { 14, 15 }
local REL = {
	["Blood Pact"] = ALL, ["Mark of the Wild"] = ALL, ["Power Word: Fortitude"] = ALL, ["Greater Blessing of Kings"] = ALL,
	["Greater Blessing of Salvation"] = ALL, ["Greater Blessing of Light"] = ALL, ["Judgement of Light"] = ALL,
	["Devotion Aura"] = { 27 }, ["Retribution Aura"] = TANK, ["Stoneskin Totem"] = TANK, ["Thorns"] = TANK,
	["Greater Blessing of Sanctuary"] = TANK,
	["Mana Spring Totem"] = { 31, 3 }, ["Greater Blessing of Wisdom"] = { 31, 3 }, ["Judgement of Wisdom"] = { 31, 3 },
	["Concentration Aura"] = { 3, 4, 5 }, ["Arcane Intellect"] = { 3 }, ["Prayer of Spirit"] = { 13 },
	["Strength of Earth Totem"] = { 0 }, ["Grace of Air Totem"] = { 1 }, ["Battle Shout"] = { 14 }, ["Greater Blessing of Might"] = { 14 },
	["Trueshot Aura"] = PHYS, ["Leader of the Pack"] = { 18, 5, p14 = true, p15 = true },
	["Hunter's Mark"] = PHYS, ["Curse of the Elements"] = { 5 }, ["Gift of Arthas"] = { 14 }, ["Judgement of the Crusader"] = { 14, 9 },
	MajorArmorReduction = PHYS, MinorArmorReduction = PHYS,
	Demoralizing = TANK, AtkSpdReduction = TANK, HitChanceReduction = TANK, CurseOfWeakness = TANK, ["Thunderfury"] = TANK,
	["Combat Windfury Totem"] = { 14 }, ["Combat Strength of Earth Totem"] = { 0 }, ["Combat Grace of Air Totem"] = { 1 },
	["Combat Mana Spring Totem"] = { 31, 3 }, ["Combat Battle Shout"] = { 14 }, ["Combat Trueshot Aura"] = PHYS,
	["Combat Leader of the Pack"] = { 18, 5, p14 = true, p15 = true },
	["Combat Flametongue Totem"] = { 14 },
}
function R.Relevant(e, spec)
	if not spec then return true end
	local r = REL[e.n] or (e.cat and REL[e.cat])
	if not r then return false end
	if r.all then return true end
	for _, v in ipairs(r) do
		if spec.st[v] then return true end
	end
	for k in pairs(r) do
		local p = type(k) == "string" and tonumber(k:match("^p(%d+)$"))
		if p and spec.ps[p] then return true end
	end
	return false
end
local function className(cls)
	local t = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]
	return t or cls
end

------------------------------------------------------------
-- Gruppe: welche Klassen sind im Raid, welche in meiner Gruppe (5er)
------------------------------------------------------------
local raidClasses, partyClasses = {}, {}
local function scanRoster()
	wipe(raidClasses)
	wipe(partyClasses)
	local _, me = UnitClass("player")
	if me then
		raidClasses[me] = true
		partyClasses[me] = true
	end
	if IsInRaid and IsInRaid() then
		local mine
		for i = 1, (GetNumGroupMembers() or 0) do
			local name, _, sub = GetRaidRosterInfo(i)
			if name and UnitIsUnit and UnitIsUnit("raid" .. i, "player") then mine = sub end
		end
		for i = 1, (GetNumGroupMembers() or 0) do
			local _, _, sub, _, _, cls = GetRaidRosterInfo(i)
			if cls then
				raidClasses[cls] = true
				if sub == mine then partyClasses[cls] = true end
			end
		end
	elseif IsInGroup and IsInGroup() then
		for i = 1, 4 do
			local _, cls = UnitClass("party" .. i)
			if cls then
				raidClasses[cls] = true
				partyClasses[cls] = true
			end
		end
	end
end
local function canGet(e)
	if e.scope == "party" then return partyClasses[e.class] == true end
	return raidClasses[e.class] == true
end

------------------------------------------------------------
-- Auren lesen: eigene Buffs, Debuffs auf dem Ziel (nach Nummer und Name, dann zaehlen alle Raenge)
------------------------------------------------------------
local myIds, myNames = {}, {}
local tgt = {} -- Nummer oder Name -> { stacks, exp }
local function scan(unit, filter, ids, names)
	local modern = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	for i = 1, 40 do
		local name, sid, cnt, exp
		if modern then
			local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
			if not ok or type(a) ~= "table" then break end
			name, sid, cnt, exp = a.name, a.spellId, a.applications, a.expirationTime
		else
			local r = { (filter == "HARMFUL" and UnitDebuff or UnitBuff)(unit, i) }
			if not r[1] then break end
			name, cnt, exp, sid = r[1], r[3], r[6], r[10]
		end
		local info = { stacks = type(cnt) == "number" and cnt or 0, exp = type(exp) == "number" and exp or 0 }
		if type(sid) == "number" and not G.Secret(sid) then ids[sid] = info end
		if type(name) == "string" and not G.Secret(name) then names[name] = info end
	end
end
local function scanMe()
	wipe(myIds)
	wipe(myNames)
	scan("player", "HELPFUL", myIds, myNames)
end
local tgtNames = {}
local function scanTarget()
	wipe(tgt)
	wipe(tgtNames)
	if UnitExists("target") then scan("target", "HARMFUL", tgt, tgtNames) end
end
-- hat der Spieler den Buff (auch eine andere Version davon)?
local function hasBuff(e)
	local ids = { e.spell }
	for _, a in ipairs(e.alts or {}) do ids[#ids + 1] = a end
	for _, id in ipairs(ids) do
		if myIds[id] then return myIds[id] end
		local n = spellName(id)
		if n and myNames[n] then return myNames[n] end
	end
	return nil
end
R.HasBuff = hasBuff
-- Totem der Flammenzunge: gibt auch eine kurze Verzauberung auf die Waffe und ueberschreibt damit Windzorn
local FLAMETONGUE = { 8227, 8249, 10526, 16387 }
local function flametongueOn()
	for _, id in ipairs(FLAMETONGUE) do
		if myIds[id] then return myIds[id] end
		local n = spellName(id)
		if n and myNames[n] then return myNames[n] end
	end
	return nil
end
-- Windzorn liegt als Verzauberung auf der Waffe: kurze Verzauberung, die kein Stein, Oel oder Gift ist
local function windfuryOn()
	-- ist Flammenzunge da, ist die kurze Verzauberung die von Flammenzunge
	if flametongueOn() then return nil end
	local has, ms, _, ench = G.Call("GetWeaponEnchantInfo")
	if not has then return nil end
	local known = P and P.Data and P.Data.enchants
	if type(ench) == "number" and known and known[ench] then return nil end
	if type(ms) == "number" and ms > 15000 then return nil end
	return { stacks = 0, exp = GetTime() + (type(ms) == "number" and ms / 1000 or 0) }
end
-- Buffs, die im Kampf am Spieler geprueft werden (Totems, Rufe)
local function selfOn(e)
	local ids = { e.spell }
	for _, a in ipairs(e.alts or {}) do ids[#ids + 1] = a end
	for _, id in ipairs(ids) do
		if myIds[id] then return myIds[id] end
		local n = spellName(id)
		if n and myNames[n] then return myNames[n] end
	end
	if e.wf then return windfuryOn() end
	return nil
end
R.FlametongueOn = flametongueOn
local function debuffOn(e)
	if e.self then return selfOn(e) end
	local hit = tgt[e.spell]
	if hit then return hit end
	local n = spellName(e.spell)
	return n and tgtNames[n]
end

-- fehlende Buffs der aktiven Spec, nur was jemand in der Gruppe geben kann
-- was ins Buff Fenster kommt. Modus "all": alles Gewaehlte (fehlt grau, da mit Zeit).
-- Modus "remind": nur was fehlt oder in weniger als 10 Minuten auslaeuft
function R.Missing()
	local s = sel(R.preview and R.EditSpec() or activeSpec())
	local d = db()
	local mode = d and d.bw.mode or "remind"
	local now = GetTime()
	local out = {}
	for _, e in ipairs(D.buffs) do
		if s and s.b[e.n] then
			local info = hasBuff(e)
			local left = info and info.exp and info.exp > 0 and (info.exp - now) or nil
			local want
			if R.preview then
				want = true
			elseif mode == "all" then
				want = info ~= nil or canGet(e)
			else
				want = (not info and canGet(e)) or (left and left < 600)
			end
			if want then out[#out + 1] = { e = e, info = info, left = left } end
		end
	end
	return out
end
-- Debuff Felder: pro Kategorie eins, mit dem, was gerade drauf ist
function R.DebuffFields()
	local s = sel(R.preview and R.EditSpec() or activeSpec())
	local fields, byCat = {}, {}
	for _, e in ipairs(D.debuffs) do
		if s and s.d[e.n] and (R.preview or not e.self or canGet({ class = e.class, scope = "party" })) then
			local f = byCat[e.cat]
			if not f then
				f = { cat = e.cat, list = {} }
				byCat[e.cat] = f
				fields[#fields + 1] = f
			end
			table.insert(f.list, e)
			local on = debuffOn(e)
			if on and not f.on then f.on, f.e = on, e end
			if e.bad then f.bad = true end
		end
	end
	-- was nicht drauf sein darf (Flammenzunge): nur zeigen, wenn es da ist
	for i = #fields, 1, -1 do
		local f = fields[i]
		if f.bad and not f.on and not R.preview then table.remove(fields, i) end
	end
	for i, f in ipairs(fields) do
		f.e = f.e or f.list[1]
		-- Vorschau: jedes zweite Feld als "drauf", damit man beide Aussehen sieht
		if R.preview and not f.on and i % 2 == 1 then f.on = { stacks = f.e.max or 0, exp = GetTime() + 25 } end
	end
	return fields
end

------------------------------------------------------------
-- Fenster: gleiche Art wie die Raid Consumables Box
------------------------------------------------------------
local function inCombat() return InCombatLockdown and InCombatLockdown() end
local function where(o)
	if not o.locked or not (o.raid or o.dungeon) then return true end
	local inInst, kind = false, nil
	if IsInInstance then inInst, kind = IsInInstance() end
	return inInst and ((kind == "raid" and o.raid) or (kind == "party" and o.dungeon)) or false
end
local function makeWin(name, key, y)
	local w = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
	w:SetSize(120, 40)
	w:SetPoint("CENTER", 0, y)
	w:SetClampedToScreen(true)
	w:SetMovable(true)
	w:EnableMouse(true)
	w:RegisterForDrag("LeftButton")
	w:SetFrameStrata("MEDIUM")
	w:Hide()
	w.key = key
	w.icons = {}
	local function o() return db()[key] end
	w.opts = o
	function w.ToggleLock()
		local op = o()
		op.locked = not op.locked
		print(G.CHAT_BASE .. (op.locked and L.RB_LOCKED or L.RB_FREE))
		G.Changed()
	end
	w:SetScript("OnDragStart", function(self)
		if not o().locked then
			self.moving = true
			self:StartMoving()
		end
	end)
	w:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self.moving = false
		local p, _, rp, x, yy = self:GetPoint()
		o().pos = { p, rp, x, yy }
	end)
	w:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then w.ToggleLock() end end)
	function w.Reset()
		local op = o()
		op.pos, op.locked = nil, false
		w:ClearAllPoints()
		w:SetPoint("CENTER", 0, y)
		G.Changed()
	end
	function w.Icon(i)
		local v = w.icons[i]
		if v then return v end
		v = CreateFrame("Button", nil, w)
		v:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		v.icon = v:CreateTexture(nil, "ARTWORK")
		v.icon:SetAllPoints()
		v.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		v.border = v:CreateTexture(nil, "BACKGROUND")
		v.border:SetPoint("TOPLEFT", -1, 1)
		v.border:SetPoint("BOTTOMRIGHT", 1, -1)
		v.border:SetColorTexture(0, 0, 0, 1)
		v.num = v:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
		v.num:SetPoint("BOTTOMRIGHT", 2, -2)
		v.time = v:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
		v.time:SetPoint("TOP", v, "BOTTOM", 0, -1)
		v:SetScript("OnLeave", function() GameTooltip:Hide() end)
		v:RegisterForDrag("LeftButton")
		v:SetScript("OnDragStart", function() w:GetScript("OnDragStart")(w) end)
		v:SetScript("OnDragStop", function() w:GetScript("OnDragStop")(w) end)
		w.icons[i] = v
		return v
	end
	-- Icons anordnen, n Stueck, fill(v, i) setzt den Inhalt
	function w.Layout(n, fill)
		local op = o()
		-- waehrend dem Ziehen nicht zuruecksetzen (die Zeit wird zweimal pro Sekunde neu gezeichnet)
		if op.pos and not w.moving then
			w:ClearAllPoints()
			w:SetPoint(op.pos[1], UIParent, op.pos[2], op.pos[3], op.pos[4])
		end
		local size, per = op.size or 32, math.max(1, math.min(12, op.cols or 8))
		for i = 1, n do
			local v = w.Icon(i)
			v:SetSize(size, size)
			v:ClearAllPoints()
			local col, row = (i - 1) % per, math.floor((i - 1) / per)
			v:SetPoint("TOPLEFT", 4 + col * (size + 4), -4 - row * (size + 16))
			fill(v, i)
			v:Show()
		end
		for i = n + 1, #w.icons do w.icons[i]:Hide() end
		local cols = math.max(1, math.min(n, per))
		local rows = math.max(1, math.ceil(n / per))
		w:SetSize(8 + cols * (size + 4) - 4, 8 + rows * (size + 16) - 4)
		local free = not op.locked
		if w.SetBackdrop then
			w:SetBackdrop(free and { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 } or nil)
			if free then
				w:SetBackdropColor(0, 0, 0, 0.45)
				w:SetBackdropBorderColor(0.77, 0.12, 0.23, 0.9)
			end
		end
	end
	return w
end
local bwin = makeWin("KeineZeitRBBuffs", "bw", 120)
local dwin = makeWin("KeineZeitRBDebuffs", "dw", 60)
R.BuffWin, R.DebuffWin = bwin, dwin

-- im Chat nach einem fehlenden Buff fragen (pro Buff hoechstens alle 15 Sekunden)
local asked = {}
local function ask(e)
	local now = GetTime()
	if asked[e.n] and now - asked[e.n] < 15 then return end
	asked[e.n] = now
	local msg = L.RB_ASK:format(R.Label(e), className(e.class))
	local chan = (IsInRaid and IsInRaid()) and "RAID" or ((IsInGroup and IsInGroup()) and "PARTY" or nil)
	if chan then
		SendChatMessage(msg, chan)
	else
		print(G.CHAT_BASE .. msg)
	end
end

function R.LayoutBuffs()
	local d = db()
	if not d then return end
	local o = d.bw
	-- Buffs nur ausserhalb vom Kampf
	if not R.preview and (not o.show or not T.Enabled("rb") or inCombat() or not where(o)) then
		bwin:Hide()
		return
	end
	local list = R.Missing()
	bwin.Layout(#list, function(v, i)
		local x = list[i]
		local e = x.e
		local on = x.info ~= nil
		v.icon:SetTexture(R.Icon(e))
		v.icon:SetDesaturated(not on)
		v.icon:SetAlpha(on and 1 or 0.55)
		local soon = x.left and x.left < 600
		v.border:SetColorTexture(soon and 1 or 0, soon and 0.6 or (on and 0.6 or 0), 0, 1)
		v.num:SetText("")
		v.time:SetText(x.left and (P.FormatTime and P.FormatTime(x.left) or "") or "")
		v:SetScript("OnClick", function(_, b)
			if b == "RightButton" then bwin.ToggleLock() else ask(e) end
		end)
		v:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(R.Label(e), 1, 0.82, 0)
			if on then
				GameTooltip:AddLine(L.RB_HAVE_TIP:format(x.left and P.FormatTime(x.left) or "-"), 0.4, 1, 0.4, true)
			else
				GameTooltip:AddLine(L.RB_MISS_TIP:format(className(e.class)), 1, 1, 1, true)
			end
			GameTooltip:AddLine(L.RB_CLICK_ASK, 0.5, 0.8, 1, true)
			GameTooltip:Show()
		end)
	end)
	bwin:SetShown(#list > 0 or not o.locked)
end

-- Ziel passt? Standard nur Bosse, mit Haken alle feindlichen
local function targetOk(o)
	if not UnitExists("target") or (UnitIsDead and UnitIsDead("target")) then return false end
	if UnitCanAttack and not UnitCanAttack("player", "target") then return false end
	if o.all then return true end
	local cls = UnitClassification and UnitClassification("target")
	return cls == "worldboss" or (UnitLevel and UnitLevel("target") == -1)
end
local function fmtTime(sec)
	if not sec or sec <= 0 then return "" end
	if sec >= 60 then return math.floor(sec / 60) .. "m" end
	return tostring(math.floor(sec))
end
function R.LayoutDebuffs()
	local d = db()
	if not d then return end
	local o = d.dw
	if not R.preview and (not o.show or not T.Enabled("rb") or not where(o) or (o.locked and not targetOk(o))) then
		dwin:Hide()
		return
	end
	local fields = R.DebuffFields()
	local now = GetTime()
	dwin.Layout(#fields, function(v, i)
		local f = fields[i]
		v.icon:SetTexture(R.Icon(f.e))
		v.icon:SetDesaturated(not f.on and not f.bad)
		v.icon:SetAlpha((f.on or f.bad) and 1 or 0.45)
		if f.bad then
			-- darf nicht drauf sein: roter Rand
			v.border:SetColorTexture(0.9, 0.1, 0.1, 1)
		else
			v.border:SetColorTexture(0, f.on and 0.6 or 0, 0, 1)
		end
		local st = f.on and f.on.stacks or 0
		v.num:SetText(st > 1 and (f.e.max and (st .. "/" .. f.e.max) or tostring(st)) or "")
		v.time:SetText(f.on and fmtTime(f.on.exp > 0 and (f.on.exp - now) or 0) or "")
		v:SetScript("OnClick", function(_, b) if b == "RightButton" then dwin.ToggleLock() end end)
		v:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(R.Label(f.e), 1, 0.82, 0)
			if f.bad then
				GameTooltip:AddLine(L.RB_BAD_TIP, 1, 0.3, 0.3, true)
			else
				GameTooltip:AddLine(f.on and L.RB_ON or L.RB_OFF, 1, 1, 1)
			end
			if #f.list > 1 then
				local names = {}
				for _, e in ipairs(f.list) do names[#names + 1] = R.Label(e) end
				GameTooltip:AddLine(L.RB_SAME_CAT:format(table.concat(names, ", ")), 0.7, 0.7, 0.7, true)
			end
			GameTooltip:Show()
		end)
	end)
	dwin:SetShown(#fields > 0 or not o.locked)
end
function R.LayoutAll()
	R.LayoutBuffs()
	R.LayoutDebuffs()
end
-- Restzeit der Buffs zweimal pro Sekunde (nur solange das Fenster da ist)
local bacc = 0
bwin:SetScript("OnUpdate", function(_, e)
	bacc = bacc + (e or 0)
	if bacc < 0.5 then return end
	bacc = 0
	R.LayoutBuffs()
end)
-- Restzeit der Debuffs zweimal pro Sekunde
local acc = 0
dwin:SetScript("OnUpdate", function(_, e)
	acc = acc + (e or 0)
	if acc < 0.5 then return end
	acc = 0
	R.LayoutDebuffs()
end)

------------------------------------------------------------
-- Ereignisse: nur eigene und Ziel Auren, gebuendelt
------------------------------------------------------------
local ev = CreateFrame("Frame")
local queued = {}
local function later(key, fn)
	if queued[key] then return end
	queued[key] = true
	C_Timer.After(0.2, function()
		queued[key] = nil
		fn()
	end)
end
ev:SetScript("OnEvent", function(_, event, unit)
	if event == "UNIT_AURA" then
		if unit == "player" then
			later("me", function()
				scanMe()
				R.LayoutBuffs()
				R.LayoutDebuffs()
			end)
		elseif unit == "target" then
			later("tgt", function()
				scanTarget()
				R.LayoutDebuffs()
			end)
		end
	elseif event == "PLAYER_TARGET_CHANGED" then
		scanTarget()
		R.LayoutDebuffs()
	elseif event == "GROUP_ROSTER_UPDATE" then
		later("roster", function()
			scanRoster()
			R.LayoutBuffs()
		end)
	elseif event == "PLAYER_REGEN_DISABLED" then
		bwin:Hide()
	elseif event == "PLAYER_REGEN_ENABLED" then
		R.LayoutBuffs()
	else
		C_Timer.After(1, function()
			scanRoster()
			scanMe()
			scanTarget()
			R.LayoutAll()
		end)
	end
end)
local running = false
function R.Enable(on)
	if on and not running then
		running = true
		if ev.RegisterUnitEvent then
			pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player", "target")
		else
			pcall(ev.RegisterEvent, ev, "UNIT_AURA")
		end
		for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
			"PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
			pcall(ev.RegisterEvent, ev, e)
		end
		C_Timer.After(1, function()
			scanRoster()
			scanMe()
			scanTarget()
			R.LayoutAll()
		end)
	elseif not on and running then
		running = false
		ev:UnregisterAllEvents()
		bwin:Hide()
		dwin:Hide()
	end
end
G.OnChange(function() R.LayoutAll() end)

------------------------------------------------------------
-- Seite: oben Buffs oder Debuffs und die Spec, links die Liste zum Anhaken, rechts das Fenster
------------------------------------------------------------
local SIDE_W = 210
local page = CreateFrame("Frame")
local state = { part = "b" }
R.state = state
local top = CreateFrame("Frame", nil, page)
top:SetPoint("TOPLEFT")
top:SetPoint("TOPRIGHT", -SIDE_W - 4, 0)
top:SetHeight(26)
local partBtns = {}
for i, k in ipairs({ "b", "d" }) do
	local b = G.MakeToggle(top, 100, 22)
	if i == 1 then b:SetPoint("TOPLEFT", 0, 0) else b:SetPoint("LEFT", partBtns[1], "RIGHT", 4, 0) end
	b:SetScript("OnClick", function()
		state.part = k
		G.Refresh()
	end)
	b.k = k
	partBtns[i] = b
end
local specBtn = G.MakeToggle(top, 200, 22)
G.FitText(specBtn)
specBtn:SetPoint("LEFT", partBtns[2], "RIGHT", 4, 0)
specBtn:SetScript("OnClick", function()
	editSpec = (R.EditSpec() == 1) and 2 or 1
	G.Changed()
end)
specBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	if self.full then GameTooltip:AddLine(self.full, 1, 0.82, 0) end
	GameTooltip:AddLine(L.RB_SPEC_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
specBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local main = G.Panel(page)
main:SetPoint("TOPLEFT", 0, -28)
main:SetPoint("BOTTOMRIGHT", -SIDE_W - 4, 0)
local searchBg, search = G.EditBox(main, 220, true)
searchBg:SetPoint("TOPLEFT", 8, -6)
search:SetScript("OnTextChanged", function(self)
	self.clear:SetShown((self:GetText() or "") ~= "")
	if page:IsVisible() and R.drawList then R.drawList() end
end)
local listArea = CreateFrame("Frame", nil, main)
listArea:SetPoint("TOPLEFT", 0, -32)
listArea:SetPoint("BOTTOMRIGHT")
local list = G.MakeList(listArea, 26)
local side = G.Panel(page)
side:SetPoint("TOPLEFT", main, "TOPRIGHT", 4, 28)
side:SetPoint("BOTTOMRIGHT")

-- rechts: Einstellungen des Fensters vom gewaehlten Teil
local sideHead = side:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sideHead:SetPoint("TOPLEFT", 12, -12)
local function wo() return db()[state.part == "b" and "bw" or "dw"] end
local cShow = U.check(side, function(on)
	wo().show = on
	G.Changed()
end)
cShow:SetPoint("TOPLEFT", 10, -36)
cShow.text:SetWidth(SIDE_W - 50)
local cRaid = U.check(side, function(on)
	wo().raid = on
	G.Changed()
end)
cRaid:SetPoint("TOPLEFT", 28, -60)
local cDung = U.check(side, function(on)
	wo().dungeon = on
	G.Changed()
end)
cDung:SetPoint("TOPLEFT", 110, -60)
local cAll = U.check(side, function(on)
	db().dw.all = on
	G.Changed()
end)
cAll:SetPoint("TOPLEFT", 10, -86)
cAll.text:SetWidth(SIDE_W - 50)
-- Buffs: immer alle oder nur erinnern
local modeBtns = {}
for i, m in ipairs({ "all", "remind" }) do
	local b = G.MakeToggle(side, SIDE_W - 24, 22)
	b:SetPoint("TOPLEFT", 12, -86 - (i - 1) * 26)
	b:SetScript("OnClick", function()
		db().bw.mode = m
		G.Changed()
	end)
	b.mode = m
	modeBtns[i] = b
end
local function stepper(y, labelKey, get, set)
	local lab = side:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	lab:SetPoint("TOPLEFT", 14, y)
	local minus, plus = G.MakeButton(side, 24, 20), G.MakeButton(side, 24, 20)
	minus:SetPoint("TOPLEFT", 12, y - 16)
	plus:SetPoint("LEFT", minus, "RIGHT", 40, 0)
	local txt = side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	txt:SetPoint("LEFT", minus, "RIGHT", 4, 0)
	txt:SetWidth(32)
	minus:SetText("-")
	plus:SetText("+")
	minus:SetScript("OnClick", function() set(-1) end)
	plus:SetScript("OnClick", function() set(1) end)
	return function()
		lab:SetText(L[labelKey])
		txt:SetText(tostring(get()))
	end
end
local drawSize = stepper(-142, "CP_SIZE", function() return wo().size end, function(dv)
	wo().size = math.max(20, math.min(56, wo().size + dv * 4))
	G.Changed()
end)
local drawCols = stepper(-184, "CP_COLS", function() return wo().cols end, function(dv)
	wo().cols = math.max(1, math.min(12, wo().cols + dv))
	G.Changed()
end)
local lockBtn = G.MakeButton(side, SIDE_W - 24, 22)
lockBtn:SetPoint("TOPLEFT", 12, -230)
lockBtn:SetScript("OnClick", function() (state.part == "b" and bwin or dwin).ToggleLock() end)
local resetBtn = G.MakeButton(side, SIDE_W - 24, 22)
resetBtn:SetPoint("TOPLEFT", 12, -256)
resetBtn:SetScript("OnClick", function() (state.part == "b" and bwin or dwin).Reset() end)
-- Vorschau: beide Fenster mit allem Ausgewaehlten, zum Anschauen und Hinschieben
local prevBtn = G.MakeToggle(side, SIDE_W - 24, 22)
prevBtn:SetPoint("TOPLEFT", 12, -286)
prevBtn:SetScript("OnClick", function()
	R.preview = not R.preview
	G.Changed()
	R.LayoutAll()
end)
prevBtn:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:AddLine(L.RB_PREVIEW_TIP, 1, 1, 1, true)
	GameTooltip:Show()
end)
prevBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
local sideTip = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
sideTip:SetPoint("TOPLEFT", 14, -320)
sideTip:SetPoint("RIGHT", -12, 0)
sideTip:SetJustifyH("LEFT")
local credit = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
credit:SetPoint("BOTTOMLEFT", 14, 12)
credit:SetPoint("RIGHT", -12, 0)
credit:SetJustifyH("LEFT")

local CHECK = "|TInterface\\Buttons\\UI-CheckBox-Check:16:16|t"
local CROSS = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:16:16|t"
local function drawList()
	local s = sel()
	local isB = state.part == "b"
	local src = isB and D.buffs or D.debuffs
	local spec = P.SpecInfo and P.SpecInfo(R.EditSpec())
	local f = (search:GetText() or ""):lower()
	-- oben was dem Spec was bringt, darunter der Rest. Debuffs nach Kategorie, damit zusammen steht, was sich ersetzt
	local order = {}
	for i, e in ipairs(src) do order[e.cat or e.n] = order[e.cat or e.n] or i end
	local top, rest, bad = {}, {}, {}
	for _, e in ipairs(src) do
		local label = isB and R.FullLabel(e) or R.Label(e)
		if f == "" or label:lower():find(f, 1, true) then
			-- was nicht drauf sein darf, steht ganz unten in einem eigenen Teil
			if e.bad then bad[#bad + 1] = e
			elseif R.Relevant(e, spec) then top[#top + 1] = e else rest[#rest + 1] = e end
		end
	end
	local function sorter(a, b)
		local oa, ob = order[a.cat or a.n], order[b.cat or b.n]
		if oa ~= ob then return oa < ob end
		return R.Label(a) < R.Label(b)
	end
	table.sort(top, sorter)
	table.sort(rest, sorter)
	-- Debuffs: was sich ersetzt, ist eine Zeile (wie Einzel und Gruppe bei den Buffs)
	if not isB then
		local function merge(list)
			local out, byCat = {}, {}
			for _, e in ipairs(list) do
				local g = byCat[e.cat]
				if not g then
					g = { grp = true, cat = e.cat, list = {}, spell = e.spell, n = e.n, self = e.self, class = e.class, bad = e.bad, alts = e.alts }
					byCat[e.cat] = g
					out[#out + 1] = g
				end
				table.insert(g.list, e)
			end
			return out
		end
		top, rest, bad = merge(top), merge(rest), merge(bad)
	end
	local rows = {}
	if #top > 0 and spec then rows[#rows + 1] = { head = L.RB_FOR_SPEC } end
	for _, e in ipairs(top) do rows[#rows + 1] = e end
	if #rest > 0 and #top > 0 and spec then rows[#rows + 1] = { head = L.RB_OTHERS } end
	for _, e in ipairs(rest) do rows[#rows + 1] = e end
	if #bad > 0 then
		rows[#rows + 1] = { head = L.RB_BAD_HEAD }
		for _, e in ipairs(bad) do rows[#rows + 1] = e end
	end
	local catCount = {}
	if not isB then
		for _, e in ipairs(src) do catCount[e.cat] = (catCount[e.cat] or 0) + 1 end
	end
	list:Set(#rows, function(r, i)
		local e = rows[i]
		if e.head then
			r.hasIcon = false
			r.text:SetText(e.head)
			r.text:SetTextColor(1, 0.82, 0)
			return
		end
		local on, label
		if e.grp then
			local names = {}
			for _, x in ipairs(e.list) do
				if s and s.d[x.n] then on = true end
				names[#names + 1] = x.self and R.FullLabel(x) or R.Label(x)
			end
			label = table.concat(names, " / ")
		else
			on = s and s.b[e.n]
			label = R.FullLabel(e)
		end
		r.icon:SetTexture(R.Icon(e))
		r.icon:SetDesaturated(not on)
		if e.bad then
			-- rotes X statt Haken: wird gewarnt, wenn es drauf ist
			r.text:SetText((on and (CROSS .. " ") or "") .. label)
			r.text:SetTextColor(on and 1 or 0.6, on and 0.35 or 0.6, on and 0.35 or 0.6)
		else
			r.text:SetText((on and (CHECK .. " ") or "") .. label)
			r.text:SetTextColor(on and 1 or 0.6, on and 0.82 or 0.6, on and 0 or 0.6)
		end
		if isB then
			r.right:SetText(className(e.class) .. (e.scope == "party" and (" " .. L.RB_PARTY) or ""))
		elseif e.bad then
			r.right:SetText("|cffff5050" .. L.RB_COMBAT_SELF:format(className(e.class)) .. "|r")
		elseif e.self then
			r.right:SetText(L.RB_COMBAT_SELF:format(className(e.class)))
		else
			r.right:SetText(#e.list > 1 and L.RB_SHARED or "")
		end
		r.right:SetTextColor(0.6, 0.6, 0.6)
		r:SetScript("OnClick", function()
			if e.grp then
				-- ganze Gruppe an oder aus
				for _, x in ipairs(e.list) do s.d[x.n] = (not on) or nil end
			else
				s.b[e.n] = (not s.b[e.n]) or nil
			end
			G.Changed()
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetSpellByID(e.spell)
			if isB and e.alts and e.alts[1] then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L.RB_BOTH:format(R.FullLabel(e)), 0.7, 0.7, 0.7, true)
			end
			if e.self then GameTooltip:AddLine(L.RB_SELF_TIP, 0.7, 0.7, 0.7, true) end
			if e.grp and #e.list > 1 then
				local names = {}
				for _, x in ipairs(e.list) do names[#names + 1] = R.Label(x) end
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(L.RB_SAME_CAT:format(table.concat(names, ", ")), 0.7, 0.7, 0.7, true)
			end
			GameTooltip:Show()
		end)
	end, L.RB_NO_DATA)
end

local function draw()
	local isB = state.part == "b"
	for _, b in ipairs(partBtns) do
		b:SetText(b.k == "b" and L.RB_BUFFS or L.RB_DEBUFFS)
		b:SetActive(state.part == b.k)
	end
	local es = R.EditSpec()
	local stxt, sfull = P.SpecLabel(es)
	specBtn:SetText(stxt)
	specBtn.full = sfull
	local o = wo()
	sideHead:SetText(L.CP_OPT)
	cShow.text:SetText(isB and L.RB_SHOW_B or L.RB_SHOW_D)
	cShow:SetChecked(o.show)
	cRaid.text:SetText(L.CP_IN_RAID)
	cRaid:SetChecked(o.raid)
	cDung.text:SetText(L.CP_IN_DUNGEON)
	cDung:SetChecked(o.dungeon)
	cAll.text:SetText(L.RB_ALL_TARGETS)
	cAll:SetChecked(db().dw.all and true or false)
	cAll:SetShown(not isB)
	cAll.text:SetShown(not isB)
	for _, b in ipairs(modeBtns) do
		b:SetText(b.mode == "all" and L.RB_MODE_ALL or L.RB_MODE_REMIND)
		b:SetActive((db().bw.mode or "remind") == b.mode)
		b:SetShown(isB)
	end
	drawSize()
	drawCols()
	lockBtn:SetText(o.locked and L.RB_LOCKED or L.RB_FREE)
	resetBtn:SetText(L.RB_RESET)
	prevBtn:SetText(R.preview and L.RB_PREVIEW_OFF or L.RB_PREVIEW)
	prevBtn:SetActive(R.preview and true or false)
	sideTip:SetText(isB and L.RB_TIP_B or L.RB_TIP_D)
	credit:SetText(L.RB_CREDIT)
	drawList()
end
R.drawList = drawList
page:SetScript("OnShow", draw)
T.AddPage("rb", page, draw)

T.Register({
	key = "rb",
	order = 3,
	icon = "Interface\\Icons\\Spell_Holy_WordFortitude",
	name = function() return L.RB_NAME end,
	desc = function() return L.RB_DESC end,
	enable = function(on) R.Enable(on) end,
})
