-- Keine Zeit Guild Professions: eigene Berufe, Rezepte, Abklingzeiten lesen, Gildenliste des Spiels lesen
local NS = KeineZeitGuild
local L = NS.L
local Call = NS.Call

local function num(v) return type(v) == "number" and not NS.Secret(v) end
local function str(v) return type(v) == "string" and not NS.Secret(v) and v ~= "" end

-- Abklingzeiten, die an einem Gegenstand haengen statt an einem Rezept.
-- Gespeichert unter ITEM_CD_BASE + Item Nummer, damit sie wie Rezepte geteilt werden
NS.ITEM_CD_BASE = 90000000
local ITEM_CDS = {
	[15846] = 165,   -- Salzstreuer, Lederverarbeitung
}
function NS.ItemCD(id)
	if type(id) ~= "number" or id < NS.ITEM_CD_BASE then return nil end
	local item = id - NS.ITEM_CD_BASE
	return item, ITEM_CDS[item]
end

-- eigener Datensatz, wird bei Bedarf angelegt
local function myChar()
	local db, me = NS.db, NS.Me()
	if not db or not str(me) then return nil end
	local c = db.chars[me]
	if not c then
		c = { profs = {}, cds = {} }
		db.chars[me] = c
	end
	c.profs = c.profs or {}
	c.cds = c.cds or {}
	c.addon = true
	if not db.account then db.account = ("%x%04x"):format(NS.Now() % 0xFFFFFFF, math.random(0, 0xFFFF)) end
	c.owner = db.account
	if not db.main or not db.myChars[db.main] then db.main = me end
	c.main = db.main
	c.guid = UnitGUID("player")
	c.class = select(2, UnitClass("player"))
	c.lastSeen = NS.Now()
	db.myChars[me] = db.myChars[me] or {}
	return c, me
end

------------------------------------------------------------
-- Berufe und Skill
------------------------------------------------------------
function NS.ScanProfessions()
	local c = myChar()
	if not c then return end
	local idx = { Call("GetProfessions") }
	local seen, changed = {}, false
	for i = 1, 6 do
		local index = idx[i]
		if index ~= nil then
			local name, icon, rank, max, _, _, line = Call("GetProfessionInfo", index)
			if num(line) and num(rank) then
				seen[line] = true
				local p = c.profs[line]
				if not p then
					p = { recipes = {} }
					c.profs[line] = p
					changed = true
				end
				if p.rank ~= rank or p.max ~= max then changed = true end
				p.rank, p.max = rank, num(max) and max or p.max
				if str(name) then NS.db.names[line] = name end
				if icon and not NS.Secret(icon) then NS.db.icons[line] = icon end
			end
		end
	end
	-- nur aufraeumen, wenn das Spiel ueberhaupt Berufe geliefert hat
	if next(seen) then
		for line in pairs(c.profs) do
			if not seen[line] then
				c.profs[line] = nil
				changed = true
			end
		end
	end
	if changed or not c.updated then NS.OwnChanged() end
end

-- eigene Daten haben sich geaendert: Zeitstempel setzen, Fenster und Versand anstossen
function NS.OwnChanged(all)
	local db, now = NS.db, NS.Now()
	if all then
		for name in pairs(db.myChars) do
			if db.chars[name] then db.chars[name].updated = now end
		end
	else
		local c = db.chars[NS.Me()]
		if c then c.updated = now end
	end
	NS.Changed()
	if NS.QueueOwn then NS.QueueOwn(all) end
end

------------------------------------------------------------
-- Rezepte des offenen Berufsfensters
------------------------------------------------------------
local function belongs(recipeID, line)
	local id, _, parent = Call("C_TradeSkillUI.GetTradeSkillLineForRecipe", recipeID)
	if not num(id) then return true end
	return id == line or parent == line
end

function NS.ScanRecipes()
	local c = myChar()
	if not c then return end
	if Call("C_TradeSkillUI.IsTradeSkillReady") == false then return end
	-- ein angeklickter Berufs Link von jemand anderem ist nicht unser Beruf
	if Call("C_TradeSkillUI.IsTradeSkillLinked") or Call("C_TradeSkillUI.IsTradeSkillGuild") then return end
	local base = Call("C_TradeSkillUI.GetBaseProfessionInfo")
	local line = type(base) == "table" and base.professionID
	if not num(line) or line == 0 then return end
	local ids = Call("C_TradeSkillUI.GetAllRecipeIDs")
	if type(ids) ~= "table" or #ids == 0 then return end
	local p = c.profs[line]
	if not p then
		-- Beruf, den GetProfessions noch nicht gemeldet hat
		NS.ScanProfessions()
		p = c.profs[line]
		if not p then return end
	end
	local learned, now, cdChanged = {}, NS.Now(), false
	local all, cats, catCount = {}, {}, 0
	for _, id in ipairs(ids) do
		local info = Call("C_TradeSkillUI.GetRecipeInfo", id)
		local mine = belongs(id, line)
		if mine and num(id) then all[#all + 1] = id end
		-- Kategorie merken, wo das Spiel sie verraet (sicher bei gelernten Rezepten)
		if mine and type(info) == "table" and num(info.categoryID) and info.categoryID > 0 then
			cats[id] = info.categoryID
			catCount = catCount + 1
		end
		if type(info) == "table" and info.learned == true and mine then
			learned[#learned + 1] = id
			local cd = Call("C_TradeSkillUI.GetRecipeCooldown", id)
			-- abgelaufene Eintraege bleiben stehen, daran erkennt man Rezepte mit Abklingzeit
			if num(cd) and cd > 0 then
				local finish = math.floor(now + cd)
				if math.abs((c.cds[id] or 0) - finish) > 90 then
					c.cds[id] = finish
					cdChanged = true
				end
			end
		end
	end
	table.sort(learned)
	-- die ganze Rezeptliste des Berufs merken, damit auch fehlende Rezepte gezeigt werden koennen
	local newAll = NS.MergeAll(line, all)
	local newCats = NS.MergeCats(line, cats)
	if (newAll or newCats) and NS.QueueAll then NS.QueueAll(line) end
	local old = p.recipes or {}
	local same = #old == #learned
	if same then
		for i = 1, #learned do
			if old[i] ~= learned[i] then same = false break end
		end
	end
	local first = not p.scanned
	p.scanned = now
	if type(base.professionName) == "string" then NS.db.names[line] = base.professionName end
	if not same or first then
		p.recipes = learned
		NS.OwnChanged()
		if NS.db.opts.chatScan ~= false then
			print(NS.CHAT .. L.SCANNED:format(NS.ProfName(line), #learned) .. " " .. L.SCANNED_CAT:format(catCount, #all))
		end
	elseif cdChanged then
		NS.OwnChanged()
	end
end

-- Rezeptliste eines Berufs ergaenzen, gibt true zurueck, wenn etwas Neues dabei war
function NS.MergeAll(line, ids)
	local db = NS.db
	local have, set, added = db.all[line] or {}, {}, false
	for _, id in ipairs(have) do set[id] = true end
	for _, id in ipairs(ids) do
		if not set[id] then
			set[id] = true
			have[#have + 1] = id
			added = true
		end
	end
	if added then
		table.sort(have)
		db.all[line] = have
		NS.QueueOutputs()
		NS.Changed()
	end
	return added
end

-- Kategorien eines Berufs ergaenzen (eigene Scans und Daten der Gilde), true wenn etwas neu war
function NS.MergeCats(line, map, info)
	local db = NS.db
	db.rcat[line] = db.rcat[line] or {}
	local t, added = db.rcat[line], false
	for id, cat in pairs(map) do
		if t[id] ~= cat then
			t[id] = cat
			added = true
		end
		if not db.cats[cat] then
			-- Name und Reihenfolge vom Spiel holen, sonst das nehmen, was mitgeschickt wurde
			local ci = Call("C_TradeSkillUI.GetCategoryInfo", cat)
			local given = info and info[cat]
			if type(ci) == "table" and str(ci.name) then
				db.cats[cat] = { n = ci.name, o = num(ci.uiOrder) and ci.uiOrder or 0 }
			elseif given then
				db.cats[cat] = { n = given.n, o = given.o or 0 }
			end
		end
	end
	if added then NS.Changed() end
	return added
end

-- Kategorie eines Rezepts: Nummer, Name, Reihenfolge (nil, wenn unbekannt)
function NS.RecipeCat(line, recipeID)
	local t = NS.db.rcat[line]
	local cat = t and t[recipeID]
	if not cat then return nil end
	local c = NS.db.cats[cat]
	if not c then
		local ci = Call("C_TradeSkillUI.GetCategoryInfo", cat)
		if type(ci) == "table" and str(ci.name) then
			c = { n = ci.name, o = num(ci.uiOrder) and ci.uiOrder or 0 }
			NS.db.cats[cat] = c
		end
	end
	if not c then return nil end
	return cat, c.n, c.o or 0
end

------------------------------------------------------------
-- Welches Rezept stellt welches Item her (fuer Unterrezepte), wird im Hintergrund aufgebaut
------------------------------------------------------------
local outBusy, itemIndex, itemIndexVersion = false, nil, nil
function NS.QueueOutputs()
	if outBusy then return end
	local db, todo = NS.db, {}
	local function want(id)
		if db.out[id] == nil then todo[#todo + 1] = id end
	end
	for _, ids in pairs(db.all) do
		for _, id in ipairs(ids) do want(id) end
	end
	for _, c in pairs(db.chars) do
		for _, p in pairs(c.profs or {}) do
			for _, id in ipairs(p.recipes or {}) do want(id) end
		end
	end
	if #todo == 0 then return end
	outBusy = true
	local pos = 1
	local function step()
		for _ = 1, 40 do
			local id = todo[pos]
			if not id then break end
			pos = pos + 1
			if db.out[id] == nil then
				local sch = Call("C_TradeSkillUI.GetRecipeSchematic", id, false)
				local item = type(sch) == "table" and sch.outputItemID
				if not num(item) then
					local link = Call("C_TradeSkillUI.GetRecipeItemLink", id)
					item = str(link) and tonumber(link:match("item:(%d+)")) or nil
				end
				db.out[id] = num(item) and item or 0
			end
		end
		if pos <= #todo then
			C_Timer.After(0.1, step)
		else
			outBusy = false
			itemIndex = nil
			NS.Changed()
		end
	end
	C_Timer.After(0.1, step)
end

-- Typ des hergestellten Items (Waffe, Ruestung, Verbrauchbar ...): Nummer und Name, 0 = ohne Item
local classCache = {}
function NS.RecipeClass(recipeID)
	local hit = classCache[recipeID]
	if hit then return hit[1], hit[2] end
	local item = NS.db.out[recipeID]
	if item == nil then return nil end
	local classID, name = 0, nil
	if item > 0 then
		local r = { Call("C_Item.GetItemInfoInstant", item) }
		if not num(r[6]) then r = { Call("GetItemInfoInstant", item) } end
		if num(r[6]) then
			classID = r[6] + 1
			name = Call("C_Item.GetItemClassInfo", r[6])
			if not str(name) then name = Call("GetItemClassInfo", r[6]) end
			if not str(name) then name = str(r[2]) and r[2] or nil end
		end
	end
	classCache[recipeID] = { classID, name }
	return classID, name
end

-- Beruf eines Rezepts
function NS.LineOf(recipeID)
	for line, ids in pairs(NS.db.all) do
		for _, id in ipairs(ids) do
			if id == recipeID then return line end
		end
	end
	for _, c in pairs(NS.Chars()) do
		for line, p in pairs(c.profs or {}) do
			for _, id in ipairs(p.recipes or {}) do
				if id == recipeID then return line end
			end
		end
	end
end

-- Rezept, das ein Item herstellt: bevorzugt eines, das jemand in der Gilde kann. Gibt Rezept und Beruf zurueck
function NS.RecipeFor(itemID)
	if not itemIndex or itemIndexVersion ~= NS.version then
		itemIndex, itemIndexVersion = {}, NS.version
		for id, item in pairs(NS.db.out) do
			if item and item > 0 then
				itemIndex[item] = itemIndex[item] or {}
				table.insert(itemIndex[item], id)
			end
		end
	end
	local list = itemIndex[itemID]
	if not list then return nil end
	local best, bestLine, bestWho = nil, nil, -1
	for _, id in ipairs(list) do
		local line = NS.LineOf(id)
		if line then
			local who = NS.WhoIndex(line)[id]
			local n = who and #who or 0
			if n > bestWho then best, bestLine, bestWho = id, line, n end
		end
	end
	return best, bestLine, bestWho
end

------------------------------------------------------------
-- Gildenliste des Spiels: wer hat welchen Beruf, auch ohne Addon
------------------------------------------------------------
local expanded = false
function NS.ScanBlizzard()
	local n = Call("GetNumGuildTradeSkill")
	if not num(n) or n == 0 then return end
	local db, now, collapsed, changed = NS.db, NS.Now(), {}, false
	for i = 1, n do
		local line, isCollapsed, icon, header, _, _, _, player, full = Call("GetGuildTradeSkillInfo", i)
		if num(line) then
			if str(header) then
				db.names[line] = db.names[line] or header
				if icon and not NS.Secret(icon) then db.icons[line] = db.icons[line] or icon end
				if isCollapsed == true then collapsed[#collapsed + 1] = line end
			else
				local name = str(full) and full or player
				if str(name) then
					name = NS.Short(name)
					local b = db.blizz[name]
					if not b then
						b = { profs = {} }
						db.blizz[name] = b
						changed = true
					end
					if not b.profs[line] then changed = true end
					b.profs[line] = now
					b.seen = now
				end
			end
		end
	end
	-- zugeklappte Berufe einmal aufklappen, sonst sieht man keine Spieler
	if #collapsed > 0 and not expanded then
		expanded = true
		for _, line in ipairs(collapsed) do Call("ExpandGuildTradeSkillHeader", line) end
		C_Timer.After(2, NS.ScanBlizzard)
	end
	if changed then NS.Changed() end
end

------------------------------------------------------------
-- Gildenbank: Inhalt merken, wenn jemand mit Addon sie oeffnet
------------------------------------------------------------
local function guildName()
	local g = Call("GetGuildInfo", "player")
	return str(g) and g or nil
end

function NS.ScanGuildBank()
	local tabs = Call("GetNumGuildBankTabs")
	if not num(tabs) or tabs == 0 then return end
	local db, cur = NS.db, Call("GetCurrentGuildBankTab")
	local gb = db.gbank
	if type(gb) ~= "table" or gb.guild ~= guildName() then gb = { tabs = {}, guild = guildName() } end
	local changed = false
	for t = 1, tabs do
		local _, _, viewable = Call("GetGuildBankTabInfo", t)
		if viewable ~= false then
			local items, found = {}, 0
			for slot = 1, 98 do
				local link = Call("GetGuildBankItemLink", t, slot)
				if str(link) then
					local id = tonumber(link:match("item:(%d+)"))
					local _, count = Call("GetGuildBankItemInfo", t, slot)
					if id then
						items[id] = (items[id] or 0) + (num(count) and count or 1)
						found = found + 1
					end
				end
			end
			-- ein Fach, das noch nicht geladen ist, sieht leer aus: nur uebernehmen, wenn es das offene Fach ist oder etwas drin war
			if found > 0 or t == cur then
				local old = gb.tabs[t] or {}
				local same = true
				for id, c in pairs(items) do if old[id] ~= c then same = false break end end
				if same then for id in pairs(old) do if not items[id] then same = false break end end end
				if not same or not gb.tabs[t] then
					gb.tabs[t] = items
					changed = true
				end
			end
		end
	end
	if changed or not db.gbank then
		gb.updated = NS.Now()
		gb.by = NS.Me()
		db.gbank = gb
		NS.Changed()
		if NS.QueueBank then NS.QueueBank() end
	end
end

-- wie viele Stueck liegen in der Gildenbank (nil, wenn noch nie erfasst), dazu der Zeitpunkt
function NS.GuildStock(itemID)
	local gb = NS.db.gbank
	if type(gb) ~= "table" or not gb.updated or gb.guild ~= guildName() then return nil end
	local n = 0
	for _, items in pairs(gb.tabs or {}) do n = n + (items[itemID] or 0) end
	return n, gb.updated, gb.by
end

------------------------------------------------------------
-- Gildenliste: Klasse und online Zustand
------------------------------------------------------------
NS.roster = {}
function NS.ScanRoster()
	local n = Call("GetNumGuildMembers")
	if not num(n) then return end
	local r = {}
	for i = 1, n do
		local name, _, _, _, _, _, _, _, online, _, class = Call("GetGuildRosterInfo", i)
		if str(name) then
			name = NS.Short(name)
			r[name] = { online = online == true, class = class }
			local c = NS.db.chars[name]
			if c then c.lastSeen = NS.Now() end
		end
	end
	if next(r) then
		NS.roster = r
		NS.Changed()
	end
end

------------------------------------------------------------
-- Abfragen fuer die Fenster
------------------------------------------------------------
function NS.Roster(name)
	return NS.roster[name]
end

-- sichtbar ist, wer in der Gilde ist, oder wen sein Besitzer ausdruecklich freigegeben hat
function NS.Visible(name, c)
	-- eigene Chars sieht man selbst immer, auch nicht geteilte und Twinks ausserhalb der Gilde
	if NS.db and NS.db.myChars[name] then return true end
	if c and c.deleted then return false end
	if not next(NS.roster) then return true end
	if NS.roster[name] then return true end
	return c and c.extra == true or false
end

-- alle Chars mit Addon, die angezeigt werden: Name -> Daten
local charCache, charVersion
function NS.Chars()
	if charCache and charVersion == NS.version then return charCache end
	local out = {}
	for name, c in pairs(NS.db.chars) do
		if NS.Visible(name, c) then out[name] = c end
	end
	charCache, charVersion = out, NS.version
	return out
end

function NS.IsOnline(name)
	if name == NS.Me() then return true end
	local r = NS.Roster(name)
	return r and r.online or false
end

-- "on", Name: der Char selbst ist online. "twink", Name: ein anderer Char desselben Spielers ist online
function NS.Presence(name)
	if NS.IsOnline(name) then return "on", name end
	local c = NS.Chars()[name]
	local owner = c and c.owner
	if owner then
		-- auch Twinks, die nicht geteilt sind, aber zum Anfluestern erkannt werden duerfen
		for other, oc in pairs(NS.db.chars) do
			if other ~= name and oc.owner == owner and (oc.linkOnly or NS.Visible(other, oc)) and NS.IsOnline(other) then
				return "twink", other
			end
		end
		-- eigener Account: man selbst ist immer online
		if owner == NS.db.account then return "twink", NS.Me() end
	end
	return nil
end

function NS.ClassOf(name)
	local c = NS.Chars()[name]
	local r = NS.Roster(name)
	return (c and c.class) or (r and r.class)
end

function NS.ProfName(line)
	local db = NS.db
	if db.names[line] then return db.names[line] end
	local info = Call("C_TradeSkillUI.GetProfessionInfoBySkillLineID", line)
	local name = type(info) == "table" and info.professionName
	if not str(name) then name = Call("C_TradeSkillUI.GetTradeSkillDisplayName", line) end
	if str(name) then
		db.names[line] = name
		return name
	end
	return "Beruf " .. tostring(line)
end

function NS.ProfIcon(line)
	local db = NS.db
	if db.icons[line] then return db.icons[line] end
	local tex = Call("C_TradeSkillUI.GetTradeSkillTexture", line)
	if tex and not NS.Secret(tex) then
		db.icons[line] = tex
		return tex
	end
	return 134400
end

local function blizzVisible(name)
	if NS.db.opts.showNoAddon == false then return false end
	return not next(NS.roster) or NS.roster[name] ~= nil
end

-- Gruppe eines Berufs: 1 Hauptberuf (Herstellung), 2 Farmberuf (Sammeln), 3 Nebenberuf
local GATHER = { [186] = true, [182] = true, [393] = true }
local SECONDARY = { [356] = true, [129] = true, [185] = true, [794] = true }
function NS.ProfGroup(line)
	if GATHER[line] then return 2 end
	if SECONDARY[line] then return 3 end
	return 1
end

-- alle bekannten Berufe: { { line=, name=, count= }, ... }
function NS.Professions()
	local names = {}
	for name, c in pairs(NS.Chars()) do
		for line in pairs(c.profs or {}) do
			names[line] = names[line] or {}
			names[line][name] = true
		end
	end
	for name, b in pairs(NS.db.blizz) do
		if blizzVisible(name) then
			for line in pairs(b.profs or {}) do
				names[line] = names[line] or {}
				names[line][name] = true
			end
		end
	end
	local out = {}
	for line, set in pairs(names) do
		local n = 0
		for _ in pairs(set) do n = n + 1 end
		out[#out + 1] = { line = line, name = NS.ProfName(line), count = n, group = NS.ProfGroup(line) }
	end
	-- Hauptberufe zuerst, dann Farmberufe, dann Nebenberufe, jeweils nach Name
	table.sort(out, function(a, b)
		if a.group ~= b.group then return a.group < b.group end
		return a.name < b.name
	end)
	return out
end

-- Chars eines Berufs: { { name=, rank=, max=, addon=, class=, main= }, ... }
function NS.CharsFor(line, minSkill)
	local out, have = {}, {}
	for name, c in pairs(NS.Chars()) do
		local p = c.profs and c.profs[line]
		if p then
			have[name] = true
			if not minSkill or (p.rank or 0) >= minSkill then
				out[#out + 1] = { name = name, rank = p.rank or 0, max = p.max, addon = true, scanned = p.scanned,
					class = NS.ClassOf(name), count = #(p.recipes or {}), main = c.main ~= name and c.main or nil }
			end
		end
	end
	-- ohne Addon kennen wir keinen Skill, darum faellt die Gruppe beim Skill Filter weg
	if not minSkill then
		for name, b in pairs(NS.db.blizz) do
			if b.profs and b.profs[line] and not have[name] and blizzVisible(name) and not NS.db.chars[name] then
				out[#out + 1] = { name = name, rank = -1, addon = false, class = NS.ClassOf(name) }
			end
		end
	end
	table.sort(out, function(a, b)
		if a.addon ~= b.addon then return a.addon end
		if a.rank ~= b.rank then return a.rank > b.rank end
		return a.name < b.name
	end)
	return out
end

function NS.RecipesOf(name, line)
	local c = NS.Chars()[name]
	local p = c and c.profs and c.profs[line]
	return p and p.recipes or {}
end

-- alle Rezepte eines Berufs, die jemand kann: recipeID -> { name, ... }
local whoCache, whoVersion = {}, -1
function NS.WhoIndex(line)
	if whoVersion ~= NS.version then
		whoCache, whoVersion = {}, NS.version
	end
	local idx = whoCache[line]
	if idx then return idx end
	idx = {}
	for name, c in pairs(NS.Chars()) do
		local p = c.profs and c.profs[line]
		for _, id in ipairs(p and p.recipes or {}) do
			idx[id] = idx[id] or {}
			table.insert(idx[id], name)
		end
	end
	for _, list in pairs(idx) do table.sort(list) end
	whoCache[line] = idx
	return idx
end

-- Abklingzeiten aller sichtbaren Chars, zusammengefasst: Rezepte eines Chars im selben Beruf,
-- die zur selben Zeit fertig werden, teilen sich eine Abklingzeit (zb alle Transmutationen).
-- { { name=, line=, finish=, ready=, updated=, recipes={...}, label= }, ... }
function NS.Cooldowns()
	local out, now = {}, NS.Now()
	for name, c in pairs(NS.Chars()) do
		local lineOf = {}
		for line, p in pairs(c.profs or {}) do
			for _, id in ipairs(p.recipes or {}) do lineOf[id] = line end
		end
		local groups = {}
		for id, finish in pairs(c.cds or {}) do
			local _, itemLine = NS.ItemCD(id)
			local line = itemLine or lineOf[id] or NS.LineOf(id) or 0
			local key = line .. ":" .. math.floor(finish / 120)
			local g = groups[key]
			if not g then
				g = { name = name, line = line, finish = finish, updated = c.updated, ready = finish <= now, recipes = {} }
				groups[key] = g
				out[#out + 1] = g
			end
			g.recipes[#g.recipes + 1] = id
		end
	end
	for _, g in ipairs(out) do
		table.sort(g.recipes)
		local first = NS.RecipeInfo(g.recipes[1])
		if #g.recipes == 1 then
			g.label = first
		else
			-- gemeinsamer Anfang vor dem Doppelpunkt, zb "Transmutieren"
			local prefix = first:match("^(.-):")
			for _, id in ipairs(g.recipes) do
				local n = NS.RecipeInfo(id)
				if not prefix or n:match("^(.-):") ~= prefix then prefix = nil break end
			end
			g.label = (prefix or first) .. " (" .. #g.recipes .. ")"
		end
	end
	table.sort(out, function(a, b)
		local an, bn = NS.ProfName(a.line), NS.ProfName(b.line)
		if an ~= bn then return an < bn end
		if a.ready ~= b.ready then return a.ready end
		if a.finish ~= b.finish then return a.finish < b.finish end
		return a.name < b.name
	end)
	return out
end

function NS.Counts()
	local a, b = 0, 0
	for _ in pairs(NS.Chars()) do a = a + 1 end
	for name in pairs(NS.db.blizz) do
		if not NS.db.chars[name] and blizzVisible(name) then b = b + 1 end
	end
	return a, b
end

-- Name, Icon, Item Link, Qualitaet eines Rezepts (gemerkt, sobald alles da ist)
local infoCache = {}
function NS.RecipeInfo(id)
	local hit = infoCache[id]
	if hit then return hit[1], hit[2], hit[3], hit[4] end
	local item = NS.ItemCD(id)
	if item then
		-- Abklingzeit eines Gegenstands: Name und Bild vom Gegenstand
		local iname, ilink, iq, _, _, _, _, _, _, iicon = Call("C_Item.GetItemInfo", item)
		if not str(iname) then
			iname = Call("C_Item.GetItemNameByID", item)
			Call("C_Item.RequestLoadItemDataByID", item)
		end
		if not iicon then iicon = Call("C_Item.GetItemIconByID", item) end
		if str(iname) and str(ilink) then infoCache[id] = { iname, iicon or 134400, ilink, iq } end
		return str(iname) and iname or ("Item " .. item), iicon or 134400, str(ilink) and ilink or nil, num(iq) and iq or nil
	end
	local info = Call("C_TradeSkillUI.GetRecipeInfo", id)
	local name = type(info) == "table" and info.name
	local icon = type(info) == "table" and info.icon
	if not str(name) then name = Call("C_Spell.GetSpellName", id) end
	if not icon or NS.Secret(icon) then icon = Call("C_Spell.GetSpellTexture", id) end
	local link = Call("C_TradeSkillUI.GetRecipeItemLink", id)
	if not str(link) then link = nil end
	local quality
	if link then
		local itemID = tonumber(link:match("item:(%d+)"))
		if itemID then quality = Call("C_Item.GetItemQualityByID", itemID) end
	end
	local okName = str(name)
	name = okName and name or ("Rezept " .. id)
	quality = num(quality) and quality or nil
	-- nur merken, wenn nichts mehr nachgeladen werden muss
	if okName and (quality or not link) then infoCache[id] = { name, icon or 134400, link, quality } end
	return name, icon or 134400, link, quality
end

-- Material: { { id=, count= }, ... }, dazu Ergebnis Item und Menge
function NS.RecipeMats(id)
	local sch = Call("C_TradeSkillUI.GetRecipeSchematic", id, false)
	if type(sch) ~= "table" then return {}, nil, nil end
	local out = {}
	for _, slot in ipairs(sch.reagentSlotSchematics or {}) do
		local r = slot.reagents and slot.reagents[1]
		if r and num(r.itemID) then
			out[#out + 1] = { id = r.itemID, count = num(slot.quantityRequired) and slot.quantityRequired or 1 }
		end
	end
	local qMin, qMax = sch.quantityMin, sch.quantityMax
	return out, sch.outputItemID, num(qMin) and qMin or 1, num(qMax) and qMax or (num(qMin) and qMin or 1)
end

-- Bestand: Taschen, Bank
function NS.Stock(itemID)
	local bags = Call("GetItemCount", itemID, false)
	local all = Call("GetItemCount", itemID, true)
	if not num(bags) then bags = Call("C_Item.GetItemCount", itemID, false) end
	if not num(all) then all = Call("C_Item.GetItemCount", itemID, true) end
	if not num(bags) then return nil end
	if not num(all) then all = bags end
	return bags, math.max(0, all - bags)
end

------------------------------------------------------------
-- Ereignisse
------------------------------------------------------------
local timers = {}
local function later(key, delay, fn)
	if timers[key] then return end
	timers[key] = true
	C_Timer.After(delay, function()
		timers[key] = nil
		local ok, err = pcall(fn)
		if not ok and NS.db then NS.db.lastError = tostring(err) end
	end)
end
NS.Later = later

local ev = CreateFrame("Frame")
-- Abklingzeiten an Gegenstaenden in den Taschen lesen
function NS.ScanItemCDs()
	local c = myChar()
	if not c then return end
	local now, changed = NS.Now(), false
	for item, line in pairs(ITEM_CDS) do
		local key = NS.ITEM_CD_BASE + item
		local count = Call("C_Item.GetItemCount", item) or Call("GetItemCount", item)
		local hasProf = c.profs and c.profs[line]
		if num(count) and count > 0 and hasProf then
			local start, duration = Call("C_Container.GetItemCooldown", item)
			if not num(start) then start, duration = Call("GetItemCooldown", item) end
			local finish = now
			-- unter 2 Sekunden ist nur die globale Abklingzeit
			if num(start) and num(duration) and duration > 2 and start > 0 then
				finish = math.floor(now + start + duration - GetTime())
			end
			if not c.cds[key] or math.abs(c.cds[key] - finish) > 90 and (finish > now or c.cds[key] > now) then
				c.cds[key] = finish
				changed = true
			end
		end
	end
	if changed then NS.OwnChanged() end
end

-- Popup einmal pro Login, ausserhalb vom Kampf, wenn eine eigene Abklingzeit bereit ist
local popupDone = false
function NS.RemindKey(name, line) return tostring(name) .. ":" .. tostring(line) end
function NS.CheckReadyPopup()
	local remind = NS.db and NS.db.opts.remind
	if popupDone or not remind or not next(remind) then return end
	if InCombatLockdown and InCombatLockdown() then return end
	local ready = {}
	for _, g in ipairs(NS.Cooldowns()) do
		if g.ready and NS.db.myChars[g.name] and remind[NS.RemindKey(g.name, g.line)] then
			ready[#ready + 1] = g.label .. " (" .. g.name .. ")"
		end
	end
	if #ready == 0 then return end
	popupDone = true
	StaticPopupDialogs["KeineZeitGP_CDREADY"] = StaticPopupDialogs["KeineZeitGP_CDREADY"] or {
		text = "%s", button1 = OKAY or "OK", timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	StaticPopup_Show("KeineZeitGP_CDREADY", L.CD_POPUP .. "\n\n" .. table.concat(ready, "\n"))
end

-- gebunden beim Aufheben: aus dem Ergebnis Item, sobald das Spiel es kennt
local bopCache = {}
function NS.IsBoP(recipeID)
	local item = NS.db and NS.db.out[recipeID]
	if not num(item) or item == 0 then return false end
	local hit = bopCache[item]
	if hit ~= nil then return hit end
	local bind = select(14, Call("C_Item.GetItemInfo", item))
	if not num(bind) then
		Call("C_Item.RequestLoadItemDataByID", item)
		return false
	end
	bopCache[item] = bind == 1
	return bind == 1
end

function NS.Start()
	local db = NS.db
	-- alte Eintraege aufraeumen: 90 Tage nicht gesehen
	local now = NS.Now()
	local limit = now - (db.opts.purgeDays or 90) * 86400
	for name, c in pairs(db.chars) do
		if not db.myChars[name] and (c.lastSeen or c.updated or now) < limit then db.chars[name] = nil end
	end
	for name, b in pairs(db.blizz) do
		if (b.seen or now) < limit then db.blizz[name] = nil end
	end
	for _, e in ipairs({ "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "NEW_RECIPE_LEARNED",
		"GUILD_TRADESKILL_UPDATE", "GUILD_ROSTER_UPDATE", "GET_ITEM_INFO_RECEIVED",
		"GUILDBANKFRAME_OPENED", "GUILDBANKBAGSLOTS_CHANGED", "BAG_UPDATE_COOLDOWN", "BAG_UPDATE_DELAYED",
		"PLAYER_REGEN_ENABLED", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	later("profs", 3, NS.ScanProfessions)
	later("blizz", 5, NS.ScanBlizzard)
	later("roster", 5, function()
		Call("C_GuildInfo.GuildRoster")
		NS.ScanRoster()
	end)
	-- alle Chars dieses Accounts gehoeren zusammen
	for name in pairs(db.myChars) do
		local c = db.chars[name]
		if c then
			c.owner = db.account or c.owner
			c.main = db.main or c.main
		end
	end
	later("outputs", 8, NS.QueueOutputs)
	later("itemcd", 6, NS.ScanItemCDs)
	-- Popup erst, wenn die Daten der Gilde da sind, danach jede Minute nochmal pruefen
	local function every()
		NS.CheckReadyPopup()
		C_Timer.After(60, every)
	end
	C_Timer.After(30, every)
	db.opts.test = nil
	if NS.StartComm then NS.StartComm() end
end
ev:SetScript("OnEvent", function(_, event, arg)
	if event == "SKILL_LINES_CHANGED" then
		later("profs", 1, NS.ScanProfessions)
	elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" or event == "NEW_RECIPE_LEARNED" then
		later("recipes", 0.7, NS.ScanRecipes)
	elseif event == "GUILD_TRADESKILL_UPDATE" then
		later("blizz", 2, NS.ScanBlizzard)
	elseif event == "GUILD_ROSTER_UPDATE" then
		later("roster", 2, NS.ScanRoster)
	elseif event == "BAG_UPDATE_COOLDOWN" or event == "BAG_UPDATE_DELAYED" then
		later("itemcd", 1, NS.ScanItemCDs)
	elseif event == "PLAYER_REGEN_ENABLED" then
		C_Timer.After(2, NS.CheckReadyPopup)
	elseif event == "GUILDBANKFRAME_OPENED" or (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and arg == 10) then
		-- Forever meldet die Gildenbank als Nummer 10
		-- alle Faecher einmal anfragen, damit auch die nicht angeklickten geladen werden
		local tabs = Call("GetNumGuildBankTabs")
		for t = 1, num(tabs) and tabs or 0 do
			C_Timer.After(0.3 * t, function() Call("QueryGuildBankTab", t) end)
		end
		later("gbank", 2.5, NS.ScanGuildBank)
	elseif event == "GUILDBANKBAGSLOTS_CHANGED" then
		later("gbank", 1.5, NS.ScanGuildBank)
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		-- Itemnamen kommen verzoegert, Fenster dann einmal neu zeichnen
		if NS.MainShown and NS.MainShown() then NS.Changed() end
	end
end)
