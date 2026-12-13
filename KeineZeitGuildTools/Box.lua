-- Keine Zeit Guild Tools: Box auf dem Bildschirm. Zeigt die Verbrauchsgueter des aktiven Sets,
-- verschiebbar, Rechtsklick fixiert. Klick auf ein Icon benutzt das Item (nicht im Kampf, das verbietet das Spiel).
-- Aufbau: was man sieht (Bilder) ist getrennt von den Klickknoepfen. Die Bilder duerfen jederzeit umgestellt werden,
-- auch im Kampf (nur erinnern: der Reihe nach). Die Klickknoepfe liegen ausserhalb vom Kampf genau darueber,
-- im Kampf sind sie weg (das Spiel erlaubt dann keine Aenderung an ihnen).
local G = KeineZeitGuild
if not G or not G.Tools or not G.Tools.Planer then return end
local T, L, P = G.Tools, G.L, G.Tools.Planer

local GAP = 4
local box = CreateFrame("Frame", "KeineZeitGTBox", UIParent, "BackdropTemplate")
box:SetSize(120, 40)
box:SetPoint("CENTER", 0, -180)
box:SetClampedToScreen(true)
box:SetMovable(true)
box:EnableMouse(true)
box:RegisterForDrag("LeftButton")
box:SetFrameStrata("MEDIUM")
box:Hide()
P.Box = box

local function opts()
	local cp = P.CharDB()
	return cp and cp.box
end
local function inCombat() return InCombatLockdown and InCombatLockdown() end

-- Zeit: ab einer Stunde 2h, 1h, darunter 59min bis 2min, dann m:ss zum Runterzaehlen (unter 1 Minute rot)
function P.FormatTime(sec)
	if not sec then return "" end
	if sec <= 0 then return "" end
	if sec >= 3600 then return math.floor(sec / 3600) .. "h" end
	if sec >= 120 then return math.floor(sec / 60) .. "min" end
	local t = ("%d:%02d"):format(math.floor(sec / 60), math.floor(sec % 60))
	return sec < 60 and ("|cffff5050" .. t .. "|r") or t
end

local function paintBack()
	local o = opts()
	local free = o and not o.locked
	if box.SetBackdrop then
		box:SetBackdrop(free and { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 } or nil)
		if free then
			box:SetBackdropColor(0, 0, 0, 0.45)
			box:SetBackdropBorderColor(0.77, 0.12, 0.23, 0.9)
		end
	end
end
local placeSecure
local function toggleLock()
	local o = opts()
	if not o then return end
	o.locked = not o.locked
	paintBack()
	print(G.CHAT_BASE .. (o.locked and L.CP_BOX_LOCKED or L.CP_BOX_FREE))
	G.Changed()
end
P.ToggleBoxLock = toggleLock
box:SetScript("OnDragStart", function(self)
	local o = opts()
	if o and not o.locked and not inCombat() then
		self.moving = true
		placeSecure()
		self:StartMoving()
	end
end)
box:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	self.moving = false
	local o = opts()
	if not o then return end
	local p, _, rp, x, y = self:GetPoint()
	o.pos = { p, rp, x, y }
	placeSecure()
end)
box:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then toggleLock() end end)

------------------------------------------------------------
-- Bilder: Icon, Rahmen, Zeit, MH oder OH darueber
------------------------------------------------------------
local vis = {}
local function tooltip(self)
	if not self.id then return end
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:SetItemByID(self.id)
	GameTooltip:AddLine(" ")
	if self.rem then
		GameTooltip:AddLine(P.FormatTime(self.rem), 0.4, 1, 0.4)
	else
		GameTooltip:AddLine(L.CP_BOX_MISS, 1, 0.4, 0.4)
	end
	if (G.Call("GetItemCount", self.id) or 0) == 0 then GameTooltip:AddLine(L.CP_BOX_NOBAG, 1, 0.4, 0.4) end
	if self.reason then GameTooltip:AddLine(self.reason, 1, 0.82, 0, true) end
	GameTooltip:AddLine(L.CP_BOX_USE .. "   " .. L.CP_BOX_TIP, 0.5, 0.8, 1, true)
	GameTooltip:Show()
end
local function makeVis(i)
	local v = CreateFrame("Frame", nil, box)
	v:EnableMouse(true)
	v.icon = v:CreateTexture(nil, "ARTWORK")
	v.icon:SetAllPoints()
	v.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	v.border = v:CreateTexture(nil, "BACKGROUND")
	v.border:SetPoint("TOPLEFT", -1, 1)
	v.border:SetPoint("BOTTOMRIGHT", 1, -1)
	v.border:SetColorTexture(0, 0, 0, 1)
	v.time = v:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	v.time:SetPoint("TOP", v, "BOTTOM", 0, -1)
	v.warn = v:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	v.warn:SetPoint("TOPRIGHT", 2, 2)
	v.warn:SetText("|cffffd100!|r")
	v.hand = v:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	v.hand:SetPoint("BOTTOM", v, "TOP", 0, 1)
	v:SetScript("OnEnter", tooltip)
	v:SetScript("OnLeave", function() GameTooltip:Hide() end)
	v:SetScript("OnMouseUp", function(_, b) if b == "RightButton" then toggleLock() end end)
	-- ziehen geht auch ueber den Icons
	v:RegisterForDrag("LeftButton")
	v:SetScript("OnDragStart", function() box:GetScript("OnDragStart")(box) end)
	v:SetScript("OnDragStop", function() box:GetScript("OnDragStop")(box) end)
	vis[i] = v
	return v
end

------------------------------------------------------------
-- Klickknoepfe: unsichtbar ueber den Bildern, haengen nicht an der Box (sonst waere die im Kampf gesperrt)
------------------------------------------------------------
local sec = {}
local function makeSec(i)
	local b = CreateFrame("Button", "KeineZeitGTBoxB" .. i, UIParent, "SecureActionButtonTemplate")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetFrameStrata("MEDIUM")
	b:HookScript("OnMouseUp", function(_, btn) if btn == "RightButton" then toggleLock() end end)
	-- fuer das Lernen von Satt bei eigenem Essen: welches Item gerade benutzt wurde
	b:HookScript("PreClick", function(self, btn) if btn == "LeftButton" and self.v and P.NoteUse then P.NoteUse(self.v.id) end end)
	b:SetScript("OnEnter", function(self) if self.v then tooltip(self.v) end end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:Hide()
	sec[i] = b
	return b
end
local function macroFor(id, row)
	local r = P.ROW[row]
	if r and r.weapon then return "/use item:" .. id .. "\n/use " .. r.weapon end
	-- eigenes Item, das auf die Waffe kommt
	local hand = P.HandOf and P.HandOf(id, row)
	if hand then return "/use item:" .. id .. "\n/use " .. hand end
	return "/use item:" .. id
end
local function hideSecure()
	if inCombat() then return end
	for _, b in ipairs(sec) do b:Hide() end
end
-- Klickknoepfe genau auf die Bilder legen (nur ausserhalb vom Kampf)
placeSecure = function()
	if inCombat() then return end
	local o = opts()
	local ui = UIParent:GetEffectiveScale()
	local n = 0
	if box:IsShown() and not box.moving and o and o.locked ~= nil then
		for i, v in ipairs(vis) do
			if v:IsShown() and v.id and v:GetLeft() then
				n = i
				local b = sec[i] or makeSec(i)
				local s = v:GetEffectiveScale() / ui
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", v:GetLeft() * s, v:GetTop() * s)
				b:SetSize(v:GetWidth() * s, v:GetHeight() * s)
				b:SetFrameLevel(box:GetFrameLevel() + 10)
				b:SetAttribute("type1", "macro")
				b:SetAttribute("macrotext1", macroFor(v.id, v.row))
				b.v = v
				b:Show()
			end
		end
	end
	for i = n + 1, #sec do sec[i]:Hide() end
end

------------------------------------------------------------
-- Was in der Box steht und wo
------------------------------------------------------------
local shown = {}
local lastSig = ""
local function entries()
	local set = P.UseSet()
	local out = {}
	if not set then return out end
	local o = opts()
	for _, p in ipairs(P.Picks(set)) do
		local rem = P.RemainingAny(set, p.id, p.row)
		local want = true
		if o.mode == "remind" then want = rem == nil or (rem > 0 and rem < 300) end
		if want then out[#out + 1] = p end
	end
	return out, set
end
local function where()
	local o = opts()
	if not o or not o.show or not T.Enabled("cp") then return false end
	-- nur im Raid oder Dungeon, je nach Haken. Lose oder bei offener Planer Seite immer, damit man sie hinschieben kann
	if o.locked and not P.EditOpen and not o.always and (o.raid or o.dungeon) then
		local inInst, kind = false, nil
		if IsInInstance then inInst, kind = IsInInstance() end
		return inInst and ((kind == "raid" and o.raid) or (kind == "party" and o.dungeon)) or false
	end
	return true
end
local function layout()
	local o = opts()
	if not where() then
		box:Hide()
		hideSecure()
		lastSig = ""
		return
	end
	if o.pos and not box.moving then
		box:ClearAllPoints()
		box:SetPoint(o.pos[1], UIParent, o.pos[2], o.pos[3], o.pos[4])
	end
	local list, set = entries()
	local sig = {}
	wipe(shown)
	local size = o.size or 32
	local per = math.max(1, math.min(12, o.cols or 8))
	-- Platz fuer MH und OH ueber den Waffen
	local top = 0
	for _, p in ipairs(list) do
		if (P.ROW[p.row] and P.ROW[p.row].weapon) or P.HandOf(p.id, p.row) then top = 12 end
	end
	local rowH = size + 14 + GAP + top
	for i, p in ipairs(list) do
		local v = vis[i] or makeVis(i)
		v:SetSize(size, size)
		v:ClearAllPoints()
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		v:SetPoint("TOPLEFT", 4 + col * (size + GAP), -4 - top - row * rowH)
		-- Oder Feld: zeigt und benutzt das, was wirkt oder in den Taschen ist
		local use = P.UseId(set, p.id, p.row)
		v.id, v.row, v.main, v.set = use, p.row, p.id, set
		v.icon:SetTexture(P.Icon(use))
		local hand = P.HandOf(p.id, p.row)
		v.hand:SetText((p.row == "mh" or hand == 16) and L.CP_BOX_MH or (p.row == "oh" or hand == 17) and L.CP_BOX_OH or "")
		local lvl, why = P.Check(set, p.id, p.row)
		v.reason = why
		v.warn:SetShown(lvl ~= nil)
		v:Show()
		shown[#shown + 1] = v
		sig[#sig + 1] = p.id
	end
	for i = #list + 1, #vis do
		vis[i]:Hide()
		vis[i].id = nil
	end
	local n = #list
	local cols = math.max(1, math.min(n, per))
	local rows = math.max(1, math.ceil(n / per))
	box:SetSize(8 + cols * (size + GAP) - GAP, 8 + rows * rowH - GAP)
	paintBack()
	-- leer: nur zeigen, solange sie lose ist (damit man sie hinschieben kann)
	box:SetShown(n > 0 or not o.locked)
	lastSig = table.concat(sig, ",")
	P.UpdateTimers(true)
	placeSecure()
end
P.LayoutBox = layout

-- Timer und Farben. Im Erinnern Modus rueckt die Liste nach, sobald sich etwas aendert (auch im Kampf)
function P.UpdateTimers(noLayout)
	local o = opts()
	if not noLayout and o and o.mode == "remind" and box:IsShown() ~= nil then
		local list = entries()
		local sig = {}
		for _, p in ipairs(list) do sig[#sig + 1] = p.id end
		if table.concat(sig, ",") ~= lastSig then
			layout()
			return
		end
	end
	-- Oder Feld: ist jetzt ein anderes Item dran (getrunken, in die Taschen gekommen), neu aufbauen.
	-- Nur ausserhalb vom Kampf, die Klickknoepfe sind im Kampf gesperrt
	if not noLayout and not inCombat() then
		for _, v in ipairs(shown) do
			if v.id and v.main and v.set and P.Alts(v.set, v.main) and P.UseId(v.set, v.main, v.row) ~= v.id then
				layout()
				return
			end
		end
	end
	for _, v in ipairs(shown) do
		if v.id then
			local rem = v.main and v.set and P.RemainingAny(v.set, v.main, v.row) or P.Remaining(v.id, v.row)
			v.rem = rem
			local on = rem ~= nil
			v.icon:SetDesaturated(not on)
			v.icon:SetAlpha(on and 1 or 0.55)
			v.time:SetText(on and P.FormatTime(rem) or "")
			local soon = on and rem > 0 and rem < 300
			v.border:SetColorTexture(soon and 1 or 0, soon and 0.6 or (on and 0.6 or 0), 0, 1)
		end
	end
end

local acc = 0
box:SetScript("OnUpdate", function(_, e)
	acc = acc + (e or 0)
	-- zweimal pro Sekunde reicht fuer die Zeitanzeige
	if acc < 0.5 then return end
	acc = 0
	P.UpdateTimers()
end)

local bev = CreateFrame("Frame")
bev:RegisterEvent("PLAYER_REGEN_ENABLED")
bev:RegisterEvent("PLAYER_REGEN_DISABLED")
bev:RegisterEvent("PLAYER_ENTERING_WORLD")
bev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
bev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_DISABLED" then
		-- kurz vor dem Kampf duerfen die Klickknoepfe noch weg, danach nicht mehr
		for _, b in ipairs(sec) do b:Hide() end
	elseif event == "PLAYER_REGEN_ENABLED" then
		layout()
	else
		C_Timer.After(event == "PLAYER_ENTERING_WORLD" and 2 or 1, layout)
	end
end)
P.OnAuras = function()
	if not box:IsShown() then return end
	P.UpdateTimers()
end
G.OnChange(function() layout() end, { prof = true, bank = true })
P.OnEnable = function() layout() end

function P.ResetBox()
	local o = opts()
	if not o or inCombat() then return end
	o.pos = nil
	o.locked = false
	box:ClearAllPoints()
	box:SetPoint("CENTER", 0, -180)
	layout()
end
