-- Keine Zeit Guild Berufe: Drehbuecher der Einfuehrungen Berufe und Mitglieder (mit den Einstellungen Allgemein).
-- Der Motor (Maus, Band, nachgebaute Fenster, Knopf unter dem ?) liegt im Grundaddon (KeineZeitGuild\Tour.lua).
-- Beide laufen in der Demo Gilde (DemoWelt.lua): keine echten Leute, nichts wird verschickt oder gespeichert.
local G = KeineZeitGuild
if not G or not G.Tour or not G.TourKit then return end
local Tour, H = G.Tour, G.TourKit
local T, say, wait, moveTo, click, pulse = H.T, H.say, H.wait, H.moveTo, H.click, H.pulse
local row, rowsOf, clickRow, plain, centerOf = H.row, H.rowsOf, H.clickRow, H.plain, H.centerOf
local typeInto, dragSplit, fakeWhisper, fly, hideFakes = H.typeInto, H.dragSplit, H.fakeWhisper, H.fly, H.hideFakes
local copy, closeChat = H.copy, H.closeChat
-- was das Drehbuch Berufe zwischendurch aendert (fuer Stop)
local S0 = {}

-- nachgebaute Fenster fuer Bank, Taschen, Haendler, Post und Auktionshaus (alles nur zum Zeigen)
local fBank = H.fakeWin(T("Bank  (nur vorgespielt)", "Bank  (only simulated)"), 6, 3)
local fBags = H.fakeWin(T("Taschen  (nur vorgespielt)", "Bags  (only simulated)"), 4, 3)
local fShopV = H.fakeWin(T("Händler  (nur vorgespielt)", "Vendor  (only simulated)"), 1, 4)
fShopV:SetWidth(240)
local fMail = H.fakeWin(T("Briefkasten  (nur vorgespielt)", "Mailbox  (only simulated)"), 1, 4)
fMail:SetWidth(260)
local fSend = H.fakeWin(T("Brief senden  (nur vorgespielt)", "Send mail  (only simulated)"), 4, 3)
local fAH = H.fakeWin(T("Auktionshaus, Auctionator Liste Keine Zeit Zettel  (nur vorgespielt)", "Auction house, Auctionator list Keine Zeit List  (only simulated)"), 1, 5)
fAH:SetWidth(330)
local fTrade = H.fakeWin(T("Handel  (nur vorgespielt)", "Trade  (only simulated)"), 2, 3)
fTrade:SetWidth(200)

-- ein Rezept aus der Demo Gilde, das keiner der eigenen Chars kann (fuer den Hersteller aus der Gilde)
local function otherRecipe(line)
	local ok, idx = pcall(G.WhoIndex, line)
	for rid, who in pairs(ok and idx or {}) do
		local mine, other = false, false
		for _, n in ipairs(who) do
			if (G.db.myChars and G.db.myChars[n]) or n == G.Me() then mine = true else other = true end
		end
		local mats = G.RecipeMats(rid)
		if other and not mine and mats and #mats > 0 then return rid end
	end
end
-- was der Rundgang beim Hersteller aus der Gilde setzt, wieder weg (es ist die Demo Gilde, trotzdem sauber)
local function gcClean()
	local m = _G.KeineZeitGPShopGc
	if m then m:Hide() end
	if not G.db then return end
	G.db.shopGiven = nil
	for _, e in ipairs(G.db.shopList or {}) do e.gc = nil end
end

-- Zettel fuer den Rundgang: unter dem Schriftband, breit und hoch genug, dass alles zu sehen ist.
-- Danach wieder so gross und dort, wo er vorher war
local function placeShop(shop)
	if not S0.shopWas then
		local pts = {}
		for i = 1, shop:GetNumPoints() do pts[i] = { shop:GetPoint(i) } end
		S0.shopWas = { pts = pts, w = shop:GetWidth(), h = shop:GetHeight() }
	end
	local h = math.max(400, math.min(720, (UIParent:GetHeight() or 800) - 160))
	shop:SetSize(640, h)
	shop:ClearAllPoints()
	shop:SetPoint("TOP", UIParent, "TOP", 0, -136)
end
local function restoreShop()
	local w = S0.shopWas
	local shop = _G.KeineZeitGPShop
	S0.shopWas = nil
	if not (w and shop) then return end
	shop:SetSize(w.w, w.h)
	shop:ClearAllPoints()
	for _, p in ipairs(w.pts) do shop:SetPoint(unpack(p)) end
end

local function berufe()
	local P = G.TourParts and G.TourParts()
	if not P then error(T("Berufe Addon fehlt", "Professions addon missing"), 0) end
	local st = P.state
	-- Start: eigenes Fenster, Berufe, alles zurueckgesetzt
	st.spec, st.char, st.recipe = nil, nil, nil
	G.db.opts.colMid, G.db.opts.colProf = nil, nil
	if G.SelectModule then G.SelectModule("prof") end
	if G.OpenOwn then G.OpenOwn() end
	G.ShowTab("prof", 164)
	wait(0.5)
	H.jump(G.MainWin, 0, -40)

	say(T("Berufe: wer in der Gilde welchen Beruf hat und welche Rezepte kann", "Professions: who in the guild has which profession and which recipes"), 3.5)

	-- Gilde oben
	if G.GuildBtn and G.GuildBtn:IsShown() then
		say(T("Oben steht, welche Gilde du gerade siehst. Bist du mit Chars in mehreren Gilden, wechselst du hier", "At the top you see which guild you are looking at. If your chars are in several guilds, switch here"))
		moveTo(G.GuildBtn)
		wait(3)
	end

	-- Beruf anklicken
	say(T("Links einen Beruf anklicken. In der Mitte stehen alle Leute damit, mit Skill", "Click a profession on the left. The middle shows everyone who has it, with skill"))
	clickRow(P.listProf, G.ProfName(164))
	-- wie beim Spieler: der Beruf wird ueber die Daten gesetzt, nicht ueber die Zeile. Die Liste kann sich
	-- waehrend der Mausbewegung neu zeichnen, dann landet der Klick sonst auf einem anderen Beruf
	if st.line ~= 164 then
		st.line, st.char, st.recipe = 164, nil, nil
		G.Refresh()
	end
	wait(2.5)

	-- Spieler anklicken: mit Addon, nicht aus externer Quelle, nicht einer von dir (dann gibt es Anfluestern),
	-- mit den meisten Rezepten. Gesucht nach den Daten, die Zeile dann ueber den angezeigten (Demo) Namen
	say(T("Klick auf einen Spieler zeigt rechts seine Rezepte", "Click a player to see his recipes on the right"))
	local pick
	for _, c in ipairs(G.CharsFor(164) or {}) do
		if c.addon and not c.ext and (c.count or 0) > 0 and not (G.db.myChars and G.db.myChars[c.name]) then
			if not pick or c.count > pick.count then pick = c end
		end
	end
	local pr
	if pick then
		local shown = pick.name
		pr = row(P.listMid, plain(shown)) or row(P.listMid, pick.name)
	end
	-- die Liste kann sich waehrend der Mausbewegung neu zeichnen (Zeilen werden wiederverwendet),
	-- darum nach dem Klick den Spieler ueber die Daten waehlen und nicht ueber die Zeile
	if pr then moveTo(pr) end
	if pick then
		pulse()
		st.line, st.char, st.recipe = 164, pick.name, nil
		G.Refresh()
	end
	wait(2.5)

	-- Rezept anklicken
	say(T("Klick auf ein Rezept zeigt die Details: Reagenzien, wer es kann und was es kostet", "Click a recipe for the details: reagents, who can craft it and what it costs"))
	clickRow(P.listRight, nil, function(rr) return rr.hasIcon and rr.icon:IsShown() end)
	wait(3.5)

	-- Anzahl
	say(T("Mit + und - die Anzahl ändern. Reagenzien und Kosten rechnen gleich mit", "Change the amount with + and -. Reagents and costs update right away"))
	if moveTo(P.cPlus) then
		click(P.cPlus)
		wait(0.5)
		click(P.cPlus)
		wait(0.5)
		click(P.cPlus)
	end
	wait(2.5)
	if moveTo(P.cMinus) then click(P.cMinus) end
	wait(2)

	-- Zettel (danach wieder wie vorher)
	S0.savedShop = copy(G.db.shopList or {})
	say(T("Auf den Zettel: das Rezept kommt mit der gewählten Anzahl auf deinen Einkaufszettel", "Add to list: the recipe goes on your shopping list with the chosen amount"))
	if moveTo(P.shopAdd) then click(P.shopAdd) end
	wait(2)
	local S = G.ShopParts and G.ShopParts()
	if S and S.shop:IsShown() then
		placeShop(S.shop)
		-- im Rundgang Berufe nur der Reiter Rezepte (die Consumables gehoeren zu den Tools)
		S0.tabWas = G.db.shopTab or false
		G.db.shopTab = "rec"
		G.ShowShop()
		wait(0.5)
		local icons = rowsOf(S.list, function(rr) return rr.hasIcon and rr.icon:IsShown() end)
		say(T("Oben die Rezepte, darunter alle Reagenzien zusammengezählt. Was du schon in Taschen, Bank und Post hast, ist abgezogen", "Recipes at the top, below them all reagents added up. What you already have in bags, bank and mail is subtracted"))
		if icons[1] then moveTo(icons[1]) end
		wait(2)
		if icons[2] then moveTo(icons[2]) end
		wait(3)
		say(T("Rechts steht, wie viel noch fehlt und was es kostet. H heisst: beim Händler günstiger als im Auktionshaus", "On the right: how much is still missing and what it costs. H means: cheaper at the vendor than at the auction house"))
		if icons[2] then moveTo(icons[2], 150, 0) end
		wait(4)
		-- Auctionator: Knopf zeigen und das Auktionshaus mit der fertigen Liste vorspielen
		say(T("Hast du Auctionator, legt dieser Knopf daraus eine Einkaufsliste fürs Auktionshaus an", "With Auctionator, this button turns it into a shopping list for the auction house"))
		if S.auct:IsShown() and moveTo(S.auct) then pulse() end
		wait(2)
		fAH:ClearAllPoints()
		fAH:SetPoint("LEFT", S.shop, "RIGHT", 12, 0)
		fAH:Clear()
		local nAH = 0
		for i = 2, #icons do
			local t = plain(icons[i].text and icons[i].text:GetText() or "")
			local n, name = t:match("^(%d+)x%s+(.+)$")
			if name and nAH < 5 then
				nAH = nAH + 1
				fAH:Put(nAH, icons[i].icon:GetTexture(), tonumber(n), "|cffffffff" .. name .. "|r")
			end
		end
		if nAH == 0 then fAH:Put(1, 134400, 1, "|cffffffffMaterial|r") end
		fAH:Show()
		say(T("Im Auktionshaus steht dann in Auctionator die Liste Keine Zeit Zettel mit allem, was fehlt (hier nur vorgespielt)", "At the auction house, Auctionator then has the list Keine Zeit List with everything missing (only simulated here)"), 3)
		if moveTo(fAH.slots[1], 60, 0) then pulse() end
		wait(1)
		if fAH.slots[2] and fAH.slots[2].icon:IsShown() then moveTo(fAH.slots[2], 60, 0) end
		say(T("Ein Klick auf Suchen geht alles der Reihe nach durch, du musst nichts abtippen", "One click on search goes through all of it, no typing needed"), 3.5)
		fAH:Hide()
		-- Auctionator und Summe unten nehmen nur, was im Reiter offen ist
		if S.foot then moveTo(S.foot) end
		say(T("Auctionator und Noch zu kaufen unten nehmen immer nur, was im Reiter offen ist: Alles, Rezepte oder Consumables", "Auctionator and Still to buy at the bottom always take only what the open tab shows: All, Recipes or Consumables"), 4.5)

		-- Hersteller aus der Gilde (nur in der Demo Gilde, dort ist alles erfunden und wird danach weggeworfen)
		if G.demoWorld then
			local function gcRow()
				return rowsOf(S.list, function(rr) return rr.xb and rr.xb.gcPlus and rr.xb.gcPlus:IsShown() end)[1]
			end
			local gr = gcRow()
			if not gr then
				local rid = otherRecipe(st.line or 164)
				if rid then
					table.insert(G.db.shopList, { rid = rid, n = 1 })
					G.ShowShop()
					wait(0.5)
					gr = gcRow()
				end
			end
			if gr then
				moveTo(gr.xb.gcPlus)
				say(T("Kann keiner deiner Chars das Rezept, steht beim Namen ein grünes +. Klick zeigt, wer aus der Gilde es herstellen kann", "If none of your chars can craft it, a green + shows next to the name. Click shows who in the guild can make it"), 4)
				click(gr.xb.gcPlus)
				wait(0.8)
				local menu = _G.KeineZeitGPShopGc
				local first = menu and menu:IsShown() and menu.rows and menu.rows[1]
				if first and first:IsShown() then
					moveTo(first)
					say(T("Wer online ist, steht grün oben. Klick wählt ihn aus", "Who is online is green at the top. Click to choose"), 3)
					click(first)
					wait(0.8)
				elseif menu then
					menu:Hide()
				end
				-- welcher Eintrag es ist und wer ihn herstellt
				local ent
				for _, e in ipairs(G.db.shopList or {}) do
					if e.gc then ent = e end
				end
				gr = gcRow()
				if ent and gr then
					local who = (G.ShopName and G.ShopName(ent.gc)) or ent.gc
					moveTo(gr, -80, -8)
					say(T("Darunter steht jetzt stellt her und sein Name", "Below it now says made by and the name"), 3)
					-- Handeln: nur vorgespielt, mit nachgebauten Fenstern
					local mats = G.RecipeMats(ent.rid) or {}
					fBags:ClearAllPoints()
					fBags:SetPoint("RIGHT", S.shop, "LEFT", -12, 0)
					fBags:Clear()
					fTrade:ClearAllPoints()
					fTrade:SetPoint("LEFT", S.shop, "RIGHT", 12, 0)
					fTrade:Clear()
					fTrade.title:SetText(T("Handel mit ", "Trade with ") .. who .. T("  (nur vorgespielt)", "  (only simulated)"))
					local tex = {}
					for i, m in ipairs(mats) do
						if i <= 6 then
							tex[i] = G.Call("C_Item.GetItemIconByID", m.id) or 134400
							fBags:Put(i, tex[i], m.count)
						end
					end
					fBags:Show()
					fTrade:Show()
					if gr.xb.craft and gr.xb.craft:IsShown() then moveTo(gr.xb.craft) end
					say(T("Im Handel mit ihm legt Handeln seine Mats ein. Der Knopf unter dem Handelsfenster macht das auch", "In a trade with him, Trade puts his mats in. The button below the trade window does the same"), 3)
					if gr.xb.craft then pulse() end
					for i, m in ipairs(mats) do
						if tex[i] then
							fly(tex[i], fBags.slots[i], fTrade.slots[i])
							fTrade:Put(i, tex[i], m.count)
							fBags:Put(i, nil)
						end
					end
					wait(1)
					hideFakes()
					-- nach dem Handel: was er hat, merkt sich der Zettel (hier in der Demo Gilde von Hand gesetzt)
					local ps = G.Short(ent.gc)
					G.db.shopGiven = { [ps] = {} }
					for _, m in ipairs(mats) do G.db.shopGiven[ps][m.id] = m.count * (ent.n or 1) end
					G.ShowShop()
					wait(0.5)
					local gm = row(S.list, nil, function(rr) return rr.hasIcon and plain(rr.right and rr.right:GetText() or ""):find(who, 1, true) end)
					if gm then moveTo(gm, 120, 0) end
					say(T("Nach dem Handel merkt sich der Zettel, was er schon hat. Statt kaufen steht bei und sein Name, auch nach einem Reload", "After the trade the list remembers what he already has. Instead of buy it says with and his name, even after a reload"), 5)
					gr = gcRow()
					if gr then moveTo(gr.xb.gcPlus) end
					say(T("Gibt er dir das fertige Item, ist es erledigt und geht vom Zettel. Rechtsklick aufs + vergisst, was er schon hat", "When he gives you the finished item it is done and leaves the list. Right click on + forgets what he already has"), 5)
				end
				gcClean()
				G.ShowShop()
				wait(0.5)
			end
		end
		-- Bank und Haendler nur vorgespielt, mit nachgebauten Fenstern
		local mats = {}
		for i = 2, #icons do mats[#mats + 1] = icons[i].icon:GetTexture() end
		if #mats == 0 then mats = { 134400 } end
		fBank:ClearAllPoints()
		fBank:SetPoint("RIGHT", S.shop, "LEFT", -12, 0)
		fBags:ClearAllPoints()
		fBags:SetPoint("LEFT", S.shop, "RIGHT", 12, 0)
		fBank:Clear()
		fBags:Clear()
		for i, tex in ipairs(mats) do
			if i <= 3 then fBank:Put(i * 2, tex, 20) end
		end
		fBags:Put(1, "Interface\\Icons\\INV_Misc_Rune_01", 1) -- Ruhestein
		fBank:Show()
		fBags:Show()
		G.shopFake = "bank"
		G.ShowShop()
		wait(0.3)
		say(T("Stehst du an der Bank, erscheint In Taschen holen (hier nur vorgespielt)", "At the bank, To bags shows up (only simulated here)"))
		wait(2.5)
		if moveTo(S.bankBtn) then pulse() end
		for i = 1, math.min(3, #mats) do
			fly(mats[i], fBank.slots[i * 2], fBags.slots[i + 1])
			fBank:Put(i * 2, mats[i], 20 - 3 * i)
			fBags:Put(i + 1, mats[i], 3 * i)
		end
		say(T("Es holt genau so viel in die Taschen, wie für den Zettel fehlt. Der Rest bleibt auf der Bank", "It takes exactly as much as the list still needs. The rest stays in the bank"), 4)
		fBank:Hide()
		-- Haendler
		fShopV:ClearAllPoints()
		fShopV:SetPoint("RIGHT", S.shop, "LEFT", -12, 0)
		fShopV:Clear()
		fShopV:Put(1, mats[#mats], 5, "|cffffffff40|r |TInterface\\MoneyFrame\\UI-SilverIcon:0|t")
		fShopV:Put(2, "Interface\\Icons\\INV_Fabric_Linen_01", 1, "|cffffffff4|r |TInterface\\MoneyFrame\\UI-CopperIcon:0|t")
		fShopV:Put(3, "Interface\\Icons\\INV_Misc_Dust_01", 1, "|cffffffff1|r |TInterface\\MoneyFrame\\UI-SilverIcon:0|t")
		fShopV:Show()
		G.shopFake = "merch"
		G.ShowShop()
		wait(0.3)
		say(T("Beim Händler erscheint Hier kaufen. Das Addon merkt sich auch seine Preise (hier nur vorgespielt)", "At a vendor, Buy here shows up. The addon also remembers his prices (only simulated here)"))
		wait(2.5)
		if moveTo(S.merchBtn) then pulse() end
		fly(mats[#mats], fShopV.slots[1], fBags.slots[5])
		fBags:Put(5, mats[#mats], 5)
		say(T("Es kauft genau, was er hat und noch fehlt, zum Beispiel Phiolen. Am Ende steht im Chat, was es gekostet hat", "It buys exactly what he sells and is still missing, for example vials. The chat shows what it cost"), 4)
		fShopV:Hide()

		-- Post (nur vorgespielt)
		local mailTex = mats[1] or mats[#mats]
		fMail:ClearAllPoints()
		fMail:SetPoint("RIGHT", S.shop, "LEFT", -12, 0)
		fMail:Clear()
		fMail:Put(1, mailTex, 5, "|cffffffff" .. T("Auktionshaus", "Auction house") .. "|r")
		fMail:Put(2, "Interface\\Icons\\INV_Misc_Note_01", 1, "|cffff6060" .. T("Nachnahme 5", "C.O.D. 5") .. "|r |TInterface\\MoneyFrame\\UI-GoldIcon:0|t")
		fMail:Put(3, "Interface\\Icons\\INV_Fabric_Linen_01", 20, "|cffffffff" .. T("Twink", "Alt") .. "|r")
		fMail:Show()
		G.shopFake = "mail"
		G.ShowShop()
		wait(0.3)
		say(T("Was in der Post liegt, zählt der Zettel mit, sobald du den Briefkasten öffnest. Dann erscheint Aus Post holen (hier nur vorgespielt)", "What is in your mail counts as soon as you open the mailbox. Then Take from mail shows up (only simulated here)"), 4.5)
		if moveTo(S.mailBtn) then pulse() end
		fly(mailTex, fMail.slots[1], fBags.slots[6])
		fBags:Put(6, mailTex, 5)
		fMail:Put(1, nil)
		say(T("Es holt nur die Anhänge, die noch fehlen, immer ganze Stapel. Nachnahme Briefe bleiben liegen", "It only takes the attachments still missing, always whole stacks. Cash on delivery mail stays"), 4.5)
		hideFakes()
		G.shopFake = nil
		G.ShowShop()

		-- Selbst herstellen: ein Rezept, bei dem deine Chars Teile selbst machen koennen (Erz zu Barren ...)
		local chain = G.Demo and G.Demo.ShopDemo and G.Demo.ShopDemo(true)
		if chain then
			G.shopFake = nil
			G.ShowShop()
			placeShop(S.shop)
			wait(0.5)
			say(T("Kann einer deiner Chars ein Material selbst herstellen, zb Erz zu Barren, rechnet der Zettel mit", "If one of your chars can make a material himself, like ore to bars, the list counts on it"), 3.5)
			local hm = row(S.list, "Material")
			if hm then moveTo(hm) end
			say(T("Material: was du kaufst oder schon hast. Was noch fehlt, steht oben", "Materials: what you buy or already have. What is missing is shown at the top"), 3.5)
			-- was die Twinks haben: aufklappen und wieder zu
			local function linkRow(key)
				return rowsOf(S.list, function(rr) return rr.xb and rr.xb[key] and rr.xb[key]:IsShown() end)[1]
			end
			local tr = linkRow("twLink")
			if tr then
				moveTo(tr.xb.twLink)
				say(T("Haben deine Twinks etwas davon, steht hier auf Twinks. Klick zeigt, wer wie viel hat und wo es liegt", "If your alts have some of it, it says on alts. Click to see who has how many and where"), 4)
				click(tr.xb.twLink)
				wait(2.5)
				tr = linkRow("twLink")
				if tr then click(tr.xb.twLink) end
				wait(1)
			end
			-- kann es jemand in der Gilde herstellen: Klick springt zum Rezept in den Berufen
			local gr = linkRow("gLink")
			if gr then
				moveTo(gr.xb.gLink)
				say(T("Musst du etwas kaufen, das jemand in der Gilde herstellen kann, steht hier Gilde. Klick springt zum Rezept in den Berufen", "If you have to buy something someone in the guild can craft, it says Guild. Click to jump to the recipe in Professions"), 4.5)
				-- wie es vorher war: danach geht der Rundgang im Reiter Berufe weiter
				local was = { tab = st.tab, line = st.line, char = st.char, recipe = st.recipe }
				click(gr.xb.gLink)
				wait(0.5)
				-- Zettel kurz weg, damit man das Rezept im Addon Fenster sieht
				S.shop:Hide()
				wait(1)
				-- in der Suche steht Wer kann das rechts
				local wr = row(P.listRight, nil, function(rr) return rr:IsShown() end)
				if wr then
					say(T("Rechts bei Wer kann das stehen alle, die es herstellen können", "On the right, Who can craft it lists everyone who can make it"), 2.5)
					moveTo(wr)
					wait(0.5)
					pulse()
					say(T("Ein Klick auf den Namen flüstert ihn gleich an, mit dem Rezept als Link (hier nur vorgespielt)", "One click on the name whispers him right away, with the recipe as a link (only simulated here)"), 1)
					local rname, _, rlink = G.RecipeInfo and G.RecipeInfo(st.recipe)
					local tpl = G.db.opts.whisper
					if type(tpl) ~= "string" or tpl == "" then tpl = G.L.WHISPER end
					local what = rlink or rname or T("Rezept", "recipe")
					local text = tpl:find("%%s") and tpl:gsub("%%s", function() return what end) or (tpl .. " " .. what)
					fakeWhisper(plain(wr.text and wr.text:GetText() or ""):match("^(%S+)") or T("Spieler", "Player"), text)
					wait(4)
					H.hideWhisper()
				else
					say(T("Dort steht bei Wer kann das, wer es herstellen kann", "There Who can craft it shows who can make it"), 3)
				end
				st.tab, st.line, st.char, st.recipe = was.tab, was.line, was.char, was.recipe
				G.Refresh()
				G.ShowShop()
				placeShop(S.shop)
				wait(0.5)
			end
			local hz = row(S.list, nil, function(rr) return not rr.hasIcon and rr ~= hm and plain(rr.text:GetText()):find("%[") end)
			if hz then moveTo(hz) end
			say(T("Zwischenprodukte: was deine Chars selbst herstellen, schon in der Reihenfolge zum Herstellen, von oben nach unten", "Intermediates: what your chars make themselves, already in crafting order, top to bottom"), 4.5)
			local comps = rowsOf(S.list, function(rr) return (rr.indent or 0) > 0 end)
			if comps[1] then
				moveTo(comps[1], -60, 0)
				say(T("Darunter steht klein, was du dafür brauchst und woher es kommt", "Below in small: what you need for it and where it comes from"), 3.5)
			end
			local makes = rowsOf(S.list, function(rr) return rr.xb and rr.xb.mode and rr.xb.mode:IsShown() end)
			local mk = makes[1]
			if mk then
				local mb = mk.xb.mode
				moveTo(mb)
				local enter = mb:GetScript("OnEnter")
				if enter then enter(mb) end
				say(T("Selbst oder Kaufen: der Zettel nimmt von selbst das Günstigere. Klick legt es fest, Rechtsklick macht es wieder automatisch", "Make or Buy: the list picks the cheaper one by itself. Click to fix it, right click makes it automatic again"), 5)
				GameTooltip:Hide()
				local cb = mk.xb.mcraft
				if cb and cb:IsShown() then
					moveTo(cb)
					say(T("Herstellen geht mit dem Char, mit dem du spielst. Ist der Beruf noch zu, öffnet ihn der Knopf zuerst", "Crafting works with the char you are playing. If the profession is closed, the button opens it first"), 4)
				end
				-- mehrere eigene Chars: auf "stellt her" klicken wechselt den Char
				local function whoRow()
					return rowsOf(S.list, function(rr) return rr.xb and rr.xb.whoLink and rr.xb.whoLink:IsShown() end)[1]
				end
				local wr = whoRow()
				if wr then
					moveTo(wr.xb.whoLink)
					say(T("Können es mehrere deiner Chars, klickst du auf stellt her und wechselst, wer es herstellt", "If several of your chars can make it, click made by to switch who makes it"), 3.5)
					click(wr.xb.whoLink)
					wait(1)
					-- steht jetzt der eigene Char da, nochmals klicken: es soll der Twink sein
					wr = whoRow()
					if wr and wr.xb.mcraft and wr.xb.mcraft:IsShown() and wr.xb.mcraft:IsEnabled() then
						click(wr.xb.whoLink)
						wait(1)
						wr = whoRow()
					end
					if wr and wr.xb.mcraft and wr.xb.mcraft:IsShown() then
						moveTo(wr.xb.mcraft)
						say(T("Ist ein Twink gewählt, steht hier grau, auf welchem Char du es herstellst", "With an alt chosen, it says in grey on which char you make it"), 4)
						-- am Briefkasten: "An <Twink>" legt alles in einen Brief (nur vorgespielt)
						local twink = plain(wr.xb.mcraft:GetText() or ""):match("%S+%s+(%S+)") or T("Twink", "alt")
						local below = {}
						local _, wy = wr:GetCenter()
						for _, cr in ipairs(rowsOf(S.list, function(rr) return (rr.indent or 0) > 0 end)) do
							local _, cy = cr:GetCenter()
							if cy and wy and cy < wy and cy > wy - 70 then below[#below + 1] = cr.icon:GetTexture() end
						end
						if #below == 0 then below = { mats[1] } end
						fBags:ClearAllPoints()
						fBags:SetPoint("LEFT", S.shop, "RIGHT", 12, 0)
						fBags:Clear()
						for i, tex in ipairs(below) do fBags:Put(i, tex, 12) end
						fBags:Show()
						fSend:ClearAllPoints()
						fSend:SetPoint("RIGHT", S.shop, "LEFT", -12, 0)
						fSend:Clear()
						fSend.title:SetText(T("Brief an ", "Mail to ") .. twink .. T("  (nur vorgespielt)", "  (only simulated)"))
						fSend:Show()
						G.shopFake = "send"
						G.ShowShop()
						wait(0.5)
						say(T("Am Briefkasten steht dort An ", "At the mailbox it says To ") .. twink .. T(". Oben macht ein Knopf alles: Alles schicken holt zuerst aus der Post und schickt dann jedem Char einen Brief", ". One button at the top does it all: Send all first takes from the mail, then sends each char a mail"), 5)
						if S.sendAllBtn and moveTo(S.sendAllBtn) then pulse() end
						for i, tex in ipairs(below) do
							fly(tex, fBags.slots[i], fSend.slots[i])
							fSend:Put(i, tex, 12)
							fBags:Put(i, nil)
						end
						say(T("Vorher kommt eine Frage. Passt nicht alles in einen Brief, gehen von selbst mehrere raus", "It asks first. If it does not fit into one mail, several go out by themselves"), 4.5)
						say(T("Haben deine Twinks etwas davon, zählt der Zettel das mit. Beim Twink steht dann An und dein Name, ein Klick am Briefkasten schickt es dir", "If your alts have some of it, the list counts it. On the alt it then says To and your name, one click at the mailbox sends it to you"), 5)
						say(T("Stellt ", "If ") .. twink .. T(" es dann her, steht bei ihm oben Zurück an ", " then makes it, his list shows Back to ") .. ((G.Me and G.Me() or ""):match("^(%S+)") or "") .. T(". Ein Klick am Briefkasten schickt das Ergebnis zurück", ". One click at the mailbox sends the result back"), 5)
						hideFakes()
						G.shopFake = nil
						G.ShowShop()
						wait(0.5)
					end
				end
			end
			-- zu und wieder auf klappen
			say(T("Klick auf eine Überschrift klappt den Teil zu und wieder auf", "Click a heading to fold that part and open it again"))
			if clickRow(S.list, "Material") then
				wait(1.5)
				clickRow(S.list, "Material")
			end
			wait(1.5)
			local rr = rowsOf(S.list, function(x) return x.xb and x.xb.craft and x.xb.craft:IsShown() end)[1]
			if rr then moveTo(rr.xb.craft) end
			say(T("Der Knopf beim Rezept zeigt immer den nächsten Schritt: gelb in der Post, lila beim Twink, grün fertig, geschickt oder unterwegs", "The button at the recipe always shows the next step: yellow in the mail, purple on an alt, green done, sent or on its way"), 5)
			if S.clearBtn and S.clearBtn:IsShown() then
				moveTo(S.clearBtn)
				say(T("Der Zettel gilt für alle deine Chars und bleibt gespeichert. Alles löschen leert ihn", "The list is the same for all your chars and stays saved. Clear all empties it"), 4)
			end

		end

		if G.Demo and G.Demo.ShopDemo then G.Demo.ShopDemo(false) end
		hideFakes()
		G.shopFake = nil
	end
	G.db.shopList = S0.savedShop
	S0.savedShop = nil
	if S0.tabWas ~= nil then
		G.db.shopTab = S0.tabWas or nil
		S0.tabWas = nil
	end
	if _G.KeineZeitGPShop then _G.KeineZeitGPShop:Hide() end
	restoreShop()
	G.Refresh()

	-- Anfluestern: unten bei "Wer kann das" auf den Spieler, Nachricht im nachgebauten Fenster
	local function shown(n) return n end
	local target = pick and shown(pick.name) or T("Spieler", "Player")
	local tpl = G.db.opts.whisper
	if type(tpl) ~= "string" or tpl == "" then tpl = G.L.WHISPER end
	local rname, _, rlink = G.RecipeInfo and G.RecipeInfo(st.recipe)
	local what = ((st.count or 1) > 1 and (st.count .. "x ") or "") .. (rlink or rname or T("Rezept", "recipe"))
	local text = tpl:find("%%s") and tpl:gsub("%%s", function() return what end) or (tpl .. " " .. what)
	say(T("Unten bei Wer kann das: Klick auf einen Namen flüstert ihn gleich mit dem Rezept als Link an", "Below at Who can craft it: click a name to whisper him right away with the recipe as a link"))
	local who = pick and row(P.listWho, plain(target)) or row(P.listWho, nil, function(rr) return rr:IsShown() end)
	if who and moveTo(who) then pulse() end
	fakeWhisper(target, text)
	wait(4.5)
	-- ein Twink des gleichen Spielers, falls es einen gibt
	local twink
	if pick then
		local key = pick.main or pick.name
		for n, c in pairs(G.Chars() or {}) do
			if n ~= pick.name and ((c.main and c.main == key) or (c.owner and c.owner == (G.Chars()[pick.name] or {}).owner)) then
				twink = n
				break
			end
		end
	end
	say(T("Ist der Spieler gerade mit einem Twink online, geht die Nachricht an diesen Twink. So erreichst du ihn trotzdem", "If the player is online on an alt, the message goes to that alt. So you still reach him"))
	fakeWhisper(twink and shown(twink) or (target .. T(" (Twink)", " (alt)")), text)
	wait(4.5)
	say(T("Den Text stellst du in den Einstellungen ein (hier alles nur vorgespielt, es wird nichts verschickt)", "You set the text in the settings (all simulated here, nothing is sent)"), 3)
	H.hideWhisper()

	-- Spezialisierung
	say(T("Unter dem Beruf die Spezialisierungen. Klick zeigt nur die Leute damit und nur ihre Spezialrezepte", "Below the profession: the specializations. Click to show only those people and only their special recipes"))
	clickRow(P.listProf, G.SpecName(9787))
	wait(3.5)
	local sub = row(P.listProf, G.SpecName(17039))
	say(T("Beim Waffenschmied gibt es noch die Meister für Schwert, Hammer und Axt", "Weaponsmiths also have the masters for sword, hammer and axe"))
	if sub and moveTo(sub) then wait(1.5) end
	say(T("Das rote X oben in der Mitte hebt den Filter wieder auf", "The red X at the top in the middle removes the filter again"))
	clickRow(P.listMid, G.SpecName(9787), nil, 60, 0)
	wait(2)

	-- Skill Filter
	say(T("Skill ab: nur wer mindestens so weit ist", "Skill from: only those at least this far"))
	if moveTo(P.skillBox) then
		pulse()
		typeInto(P.skillBox, "250")
	end
	wait(2.5)
	P.skillBox:SetText("")
	wait(0.5)

	-- Spalten ziehen
	say(T("Die Spalten lassen sich mit der Maus breiter oder schmaler ziehen. Rechtsklick stellt den Standard her", "Drag the columns wider or narrower with the mouse. Right click restores the default"))
	dragSplit(P.splitMid, "colMid", P.colMid, 90)
	wait(1)
	dragSplit(P.splitMid, "colMid", P.colMid, -90)
	G.db.opts.colMid = nil
	G.Refresh()
	wait(1.5)

	-- Suche
	say(T("Suche: alle Rezepte des Berufs, auch die, die in der Gilde noch keiner kann", "Search: all recipes of the profession, also those nobody in the guild knows yet"))
	if moveTo(P.tabs.search) then click(P.tabs.search) end
	wait(3)
	say(T("Das Suchfeld filtert die Rezepte", "The search field filters the recipes"))
	if moveTo(P.filterBox) then
		pulse()
		typeInto(P.filterBox, T("Schleif", "Sharpening"))
	end
	wait(2.5)
	P.filterBox:SetText("")
	wait(0.5)
	say(T("Filter und Sortierung: nach Kategorie, nur was die Gilde kann, Typ oder Spezialisierung", "Filter and sorting: by category, only what the guild can craft, type or specialization"))
	if moveTo(P.fbar) then click(P.fbar) end
	wait(2)
	clickRow(P.listFilter, G.SpecName(9787))
	wait(1)
	if P.fmenu:IsShown() then P.fmenu:Hide() end
	say(T("Jetzt stehen nur noch die Rezepte, für die man Waffenschmied sein muss", "Now only the recipes that need a weaponsmith are left"), 3)
	st.spec = nil
	G.Refresh()

	-- Abklingzeiten
	say(T("Abklingzeiten: wann Transmutationen und Co bei wem wieder gehen", "Cooldowns: when transmutes and the like are ready again, and for whom"))
	if moveTo(P.tabs.cd) then click(P.tabs.cd) end
	wait(3)
	if row(P.listWide, "[+]") then
		say(T("Die Berufe sind zugeklappt, daneben steht wie viele es gibt und wie viele bereit sind. Klick klappt auf", "Professions are collapsed, next to them you see how many there are and how many are ready. Click to open"))
		clickRow(P.listWide, "[+]")
		wait(3)
		if row(P.listWide, "[+]") then
			say(T("Gleiche Abklingzeiten sind zusammengefasst, zum Beispiel alle Transmutationen. Klick klappt sie auf", "Shared cooldowns are grouped, for example all transmutes. Click to open them"))
			clickRow(P.listWide, "[+]")
			wait(3.5)
		end
	end

	-- Einstellungen
	local O = G.OptParts and G.OptParts()
	if G.SetBtn and O then
		say(T("In den Einstellungen legst du fest, wie das Addon für dich arbeitet", "In the settings you decide how the addon works for you"))
		if moveTo(G.SetBtn) then click(G.SetBtn) end
		wait(2.5)
		say(T("Hier bestimmst du pro Gilde, welcher deiner Chars der Main ist. Die anderen erscheinen als seine Twinks", "Here you set per guild which of your chars is the main. The others show up as his alts"))
		local first = O.rows and O.rows[1]
		if first and first.main and first.main:IsVisible() then moveTo(first.main) elseif O.hMain then moveTo(O.hMain) end
		wait(4)
		say(T("Und hier der Text fürs Anflüstern. Wo %s steht, setzt das Addon Anzahl und Rezept ein", "And here the whisper text. Where %s stands, the addon puts amount and recipe"))
		if O.wBox and moveTo(O.wBox) then pulse() end
		wait(4)
		G.ShowTab("prof")
		wait(0.5)
	end

	-- zurueck
	if moveTo(P.tabs.prof) then click(P.tabs.prof) end
	say(T("Das war die Einführung in die Berufe. Mitglieder, Gildenbank und Tools haben ihre eigene, immer unter dem ?", "That was the tour through Professions. Members, guild bank and tools have their own, always below the ?"), 4)
end


------------------------------------------------------------
-- Drehbuch Mitglieder, mit den Einstellungen Allgemein
------------------------------------------------------------
local function mitglieder()
	local P = G.TourParts and G.TourParts()
	if not P then error(T("Berufe Addon fehlt", "Professions addon missing"), 0) end
	local st = P.state
	st.memFilter = nil
	if G.SelectModule then G.SelectModule("mem") end
	if G.OpenOwn then G.OpenOwn() end
	G.ShowTab("mem")
	wait(0.5)
	H.jump(G.MainWin, 0, -40)
	say(T("Mitglieder: alle aus der Gilde mit ihren Berufen, Twinks eingerückt unter ihrem Main", "Members: everyone in the guild with their professions, alts indented below their main"), 4)

	-- Leiste links: hier wechselst du den Teil
	local rb = G.RailButton and G.RailButton("mem")
	if rb then
		moveTo(rb)
		say(T("Links in der Leiste wählst du den Teil: Berufe, Mitglieder, Gildenbank, Tools und unten Allgemein", "The bar on the left picks the part: professions, members, guild bank, tools and general at the bottom"), 4)
	end

	-- eigene Chars oben
	local function mineRow()
		return rowsOf(P.listWide, function(r) return r.xb and r.xb.gcheck and r.xb.gcheck:IsShown() end)[1]
	end
	local gp = _G.KeineZeitGPGuildShare
	local mr = mineRow()
	if mr then
		moveTo(mr, -120, 0)
		say(T("Oben deine eigenen Chars. Darunter alle anderen, nach Main sortiert", "Your own chars at the top. Everyone else below, sorted by main"), 3.5)
		say(T("Freigabe: für welche Gilden dieser Char seine Berufe teilt. Ein Twink in einer anderen Gilde kann so trotzdem bei deiner Gilde stehen", "Sharing: for which guilds this char shares his professions. An alt in another guild can still show up in your guild"), 1)
		moveTo(mr.xb.gcheck)
		-- direkt vor dem Klick nochmals holen, die Liste kann sich neu gezeichnet haben
		mr = mineRow()
		if mr then click(mr.xb.gcheck) end
		wait(0.5)
		if gp and gp:IsShown() then
			moveTo(gp, 0, 10)
			say(T("Hier hakst du die Gilden an. Nur dort sehen die anderen die Berufe dieses Chars", "Tick the guilds here. Only there the others see this char's professions"), 4)
			gp:Hide()
		end
		mr = mineRow()
		local lb = mr and mr.xb.lcheck
		if lb and lb:IsShown() then
			say(T("Anflüstern: in welchen Gilden man diesen Char erreicht. Wer dich dort sucht, flüstert dann den Char an, mit dem du gerade online bist, auch wenn er seine Berufe dort nicht teilt", "Whisper: in which guilds people can reach this char. Whoever looks for you there whispers the char you are online with, even if it does not share its professions there"), 1)
			moveTo(lb)
			click(lb)
			wait(0.5)
			if gp and gp:IsShown() then moveTo(gp, 0, 10) end
			wait(5)
			if gp then gp:Hide() end
		end
	end

	-- Zeichen vor dem Namen und Berufe
	local others = rowsOf(P.listWide, function(r) return r.hasIcon == false and not (r.xb and r.xb.gcheck and r.xb.gcheck:IsShown()) and (r.indent or 0) == 0 and r.right and (r.right:GetText() or "") ~= "" end)
	local pick
	for _, r in ipairs(others) do
		if not pick and (r.text:GetText() or ""):find("|cff40ff40", 1, true) then pick = r end
	end
	pick = pick or others[2] or others[1]
	local pickName = pick and plain(pick.text:GetText() or ""):gsub("^%W+%s*", "")
	if pick then
		moveTo(pick, -150, 0)
		say(T("Der Punkt vorne: grün online, blau mit einem Twink online, grau offline. Rechts steht es nochmals", "The dot in front: green online, blue online on an alt, grey offline. It says so on the right too"), 4.5)
		moveTo(pick, 40, 0)
		say(T("Die Symbole sind die Berufe mit Skill. Ein kleines Zusatzsymbol zeigt die Spezialisierung. Klick springt zu dem Beruf", "The icons are the professions with skill. A small extra icon shows the specialization. Click jumps to that profession"), 5)
		-- Rechtsklick: kleines Menue an der Demo Maus
		moveTo(pick, -150, 0)
		say(T("Rechtsklick auf einen Spieler öffnet ein kleines Menü", "Right click a player for a small menu"), 1)
		click(pick, "RightButton")
		local mm = _G.KeineZeitGPMemberMenu
		if mm and mm:IsShown() then
			H.toCursor(mm)
			wait(0.3)
			local function menuRow(text)
				for _, c in ipairs({ mm:GetChildren() }) do
					if c:IsShown() and c.text and plain(c.text:GetText() or ""):find(text, 1, true) then return c end
				end
			end
			local L = G.L
			local wr = menuRow(L.MENU_WHISPER)
			if wr then
				moveTo(wr)
				say(T("Anflüstern: öffnet den Chat mit deinem Text. Ist er mit einem Twink online, geht es an den Twink", "Whisper: opens the chat with your text. If he is online on an alt, it goes to the alt"), 1)
				fakeWhisper(pickName or T("Spieler", "Player"), T("Hey, hast du kurz Zeit?", "Hey, got a minute?"))
				wait(4)
				H.hideWhisper()
			end
			local ir = menuRow(L.MENU_INVITE)
			if ir then
				moveTo(ir)
				say(T("Einladen: direkt in die Gruppe", "Invite: straight into your group"), 2.5)
			end
			local rr = menuRow(L.MENU_RECIPES)
			if rr then
				moveTo(rr)
				say(T("Rezepte einsehen: alle Rezepte von ihm und seinen Twinks", "See recipes: all recipes of him and his alts"), 1)
				click(rr)
				wait(1.5)
				local n = row(P.listMid, nil, function(r) return r.right and (r.right:GetText() or ""):find("ReadyCheck-NotReady", 1, true) and r.sel and r.sel:IsShown() end)
				say(T("Jetzt siehst du nur seine Chars, links nur die Berufe, die er hat. Klick auf einen Char zeigt dessen Rezepte, Alle Chars zeigt alles zusammen", "Now you only see his chars, on the left only the professions he has. Click a char for its recipes, All chars shows everything together"), 5)
				if n then
					moveTo(n)
					say(T("Oben der gelbe Balken mit dem roten X: Klick darauf hebt den Filter auf, der Knopf Berufe unten macht das auch", "The yellow bar with the red X at the top: click it to remove the filter, the Professions button at the bottom does that too"), 1)
					click(n)
					wait(2)
				else
					local P2 = G.TourParts()
					if P2.tabs and P2.tabs.prof then
						moveTo(P2.tabs.prof)
						say(T("Der Knopf Berufe unten hebt den Filter wieder auf", "The Professions button at the bottom removes the filter again"), 1)
						click(P2.tabs.prof)
						wait(1.5)
					end
				end
				-- zurueck zu Mitglieder
				if G.SelectModule then G.SelectModule("mem") end
				G.ShowTab("mem")
				wait(0.8)
			else
				wait(3)
			end
			mm:Hide()
		end
	end

	-- Suche
	if P.filterBox and P.filterBox:IsVisible() then
		say(T("Das Suchfeld findet Spieler, auch ihre Twinks", "The search field finds players, also their alts"))
		if moveTo(P.filterBox) then pulse() end
		typeInto(P.filterBox, "Grim")
		wait(2.5)
		P.filterBox:SetText("")
		wait(0.5)
	end

	-- Allgemein: Einstellungen fuer alle Teile
	local grb = G.RailButton and G.RailButton("general")
	local GP = G.GeneralParts and G.GeneralParts()
	if grb and GP then
		say(T("Unten in der Leiste: Allgemein. Das gilt für alle Teile", "At the bottom of the bar: General. It applies to all parts"))
		moveTo(grb)
		click(grb)
		wait(1.5)
		if GP.lang and GP.lang.auto then
			moveTo(GP.lang.de)
			say(T("Sprache: automatisch wie das Spiel, oder fest Deutsch oder Englisch", "Language: automatic like the game, or fixed German or English"), 3.5)
		end
		if GP.theme and GP.theme.auto then
			moveTo(GP.theme.classic)
			say(T("Aussehen: automatisch, Classic wie das Spiel, ElvUI flach und dunkel, oder wie OneForAll", "Look: automatic, Classic like the game, ElvUI flat and dark, or like OneForAll"), 4)
		end
		if GP.plus then
			moveTo(GP.plus)
			say(T("Grösse des Fensters mit - und +, daneben setzt ein Knopf das Fenster zurück", "Window size with - and +, the button next to it resets the window"), 3.5)
		end
		if GP.minimap then
			moveTo(GP.minimap)
			say(T("Der Knopf an der Minimap lässt sich hier ausschalten", "The minimap button can be switched off here"), 3)
		end
		if GP.ofa and GP.ofa:IsShown() then
			moveTo(GP.ofa)
			say(T("Hast du OneForAll, legt sich das Addon dort als Karten hinein. Hier schaltest du das um", "With OneForAll, the addon sits inside it as cards. Switch that here"), 4)
		end
		if GP.hist then
			moveTo(GP.hist)
			say(T("Der Versionsverlauf: was sich in welcher Version geändert hat", "The version history: what changed in which version"), 1)
			click(GP.hist)
			wait(3)
			click(GP.hist)
		end
		if GP.err then
			moveTo(GP.err)
			say(T("Gab es einen Fehler, steht er hier zum Kopieren, damit du ihn weitergeben kannst", "If there was an error, it shows here to copy, so you can pass it on"), 4)
		end
		local mrb = G.RailButton("mem")
		if mrb then
			moveTo(mrb)
			click(mrb)
		end
	end
	say(T("Das war die Einführung in Mitglieder und Allgemein", "That was the tour through members and general"), 3)
end

------------------------------------------------------------
-- Anmelden: Demo Gilde an, danach alles wieder wie vorher
------------------------------------------------------------
local function worldOn()
	S0.worldWas = G.Demo and G.Demo.world or false
	if G.Demo and G.Demo.World then G.Demo.World(true) end
end
local function worldOff()
	if S0.worldWas == false and G.Demo and G.Demo.World then G.Demo.World(false) end
	S0.worldWas = nil
end
Tour.Register("berufe", {
	title = T("Berufe", "Professions"),
	minutes = 4,
	start = worldOn,
	run = berufe,
	stop = function()
		-- abgebrochen mitten im Zettel: wieder wie vorher
		if G.Demo and G.Demo.ShopDemo then G.Demo.ShopDemo(false) end
		G.shopFake = nil
		gcClean()
		if S0.savedShop and G.db then
			G.db.shopList = S0.savedShop
			if _G.KeineZeitGPShop then _G.KeineZeitGPShop:Hide() end
		end
		S0.savedShop = nil
		if S0.tabWas ~= nil and G.db then G.db.shopTab = S0.tabWas or nil end
		S0.tabWas = nil
		restoreShop()
		worldOff()
	end,
})
Tour.Register("mitglieder", {
	title = T("Mitglieder und Allgemein", "Members and general"),
	minutes = 2,
	start = worldOn,
	run = mitglieder,
	stop = function()
		local mm = _G.KeineZeitGPMemberMenu
		if mm then mm:Hide() end
		local gp = _G.KeineZeitGPGuildShare
		if gp then gp:Hide() end
		local P = G.TourParts and G.TourParts()
		if P and P.filterBox then P.filterBox:SetText("") end
		worldOff()
	end,
})
-- welcher Teil gerade offen ist
Tour.KeyFor("prof", function() return "berufe" end)
Tour.KeyFor("mem", function() return "mitglieder" end)
