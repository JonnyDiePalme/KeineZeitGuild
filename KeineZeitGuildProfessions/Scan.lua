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
-- Demo Welt (Test Addon): nichts vom echten Char in die erfundenen Daten schreiben
local function myChar()
	if NS.demoWorld then return nil end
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
	-- in welcher Gilde der Char ist, merkt er sich selbst. Die Gildenliste kennt offline
	-- Mitglieder nur, wenn im Gildenfenster "Offline anzeigen" an ist
	-- kurz nach dem Login kennt das Spiel die Gilde oft noch nicht, darum hier nur setzen, nie loeschen
	-- ab 1.5.0 die Gilde als Schluessel mit Realm und Fraktion, dazu Realm und Fraktion vom Char selbst
	local g = NS.CurGuild()
	if str(g) then c.guild, c.noGuild = g, nil end
	c.realm, c.fac = NS.MyRealm and NS.MyRealm() or c.realm, NS.MyFaction and NS.MyFaction() or c.fac
	db.myChars[me] = db.myChars[me] or {}
	if str(g) then NS.DefaultShare(me, g) end
	return c, me
end

------------------------------------------------------------
-- Berufe und Skill
------------------------------------------------------------
function NS.ScanProfessions()
	local c = myChar()
	if not c then return end
	local idx = { Call("GetProfessions") }
	local seen, changed, ranks = {}, false, {}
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
				-- nur der Skill hat sich bewegt: kurze Nachricht reicht
				if p.rank ~= rank or p.max ~= max then ranks[line] = {} end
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
	-- Spezialisierungen (Waffenschmied, Goblin usw.): welche Zauber der Char kennt
	if next(seen) and NS.SPECS then
		local spec = {}
		for line, list in pairs(NS.SPECS) do
			if seen[line] then
				for _, s in ipairs(list) do
					if NS.KnownSpell(s.id) then spec[#spec + 1] = s.id end
					for _, sub in ipairs(s.sub or {}) do
						if NS.KnownSpell(sub) then spec[#spec + 1] = sub end
					end
				end
			end
		end
		table.sort(spec)
		if table.concat(spec, ",") ~= table.concat(c.spec or {}, ",") then
			c.spec = #spec > 0 and spec or nil
			changed = true
		end
	end
	if changed or not c.updated then
		NS.OwnChanged()
	elseif next(ranks) then
		NS.OwnDelta(ranks)
	end
end

-- kleine eigene Aenderung (Skill, neue Rezepte): Zeitstempel setzen und merken, was neu ist,
-- damit nur das verschickt wird. Mehrere kleine Aenderungen hintereinander werden zusammengefasst
function NS.OwnDelta(lines)
	if NS.demoWorld then return end
	local db, me = NS.db, NS.Me()
	local c = db.chars[me]
	if not c then return end
	local d = NS.ownDelta
	if not (d and d.name == me and d.new == c.updated) then d = { name = me, prev = c.updated or 0, lines = {} } end
	for line, x in pairs(lines) do
		local e = d.lines[line] or { add = {} }
		for _, id in ipairs(x.add or {}) do e.add[#e.add + 1] = id end
		d.lines[line] = e
	end
	c.updated = math.max(NS.Now(), (d.new or d.prev) + 1)
	d.new = c.updated
	NS.ownDelta = d
	NS.Changed()
	if NS.QueueOwn then NS.QueueOwn() end
end

-- eigene Daten haben sich geaendert: Zeitstempel setzen, Fenster und Versand anstossen
function NS.OwnChanged(all)
	if NS.demoWorld then return end
	local db, now = NS.db, NS.Now()
	-- jetzt geht der ganze Datensatz raus, eine gemerkte kleine Aenderung ist damit erledigt
	NS.ownDelta = nil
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
	-- nur neue Rezepte dazu (nichts weg): kurze Nachricht
	local added
	if not same and not first and not cdChanged then
		local had = {}
		for _, id in ipairs(old) do had[id] = true end
		added = {}
		for _, id in ipairs(learned) do
			if not had[id] then added[#added + 1] = id end
		end
		local kept = 0
		for _, id in ipairs(learned) do if had[id] then kept = kept + 1 end end
		if kept ~= #old or #added == 0 then added = nil end
	end
	if added then
		p.recipes = learned
		NS.OwnDelta({ [line] = { add = added } })
		if NS.db.opts.chatScan ~= false then
			print(NS.CHAT_PROF .. L.SCANNED:format(NS.ProfName(line), #learned) .. " " .. L.SCANNED_CAT:format(catCount, #all))
		end
	elseif not same or first then
		p.recipes = learned
		NS.OwnChanged()
		if NS.db.opts.chatScan ~= false then
			print(NS.CHAT_PROF .. L.SCANNED:format(NS.ProfName(line), #learned) .. " " .. L.SCANNED_CAT:format(catCount, #all))
		end
	elseif cdChanged then
		NS.OwnChanged()
	end
end

-- Rezeptliste eines Berufs ergaenzen, gibt true zurueck, wenn etwas Neues dabei war
-- S14: nur bekannte Berufe, nur Nummern, die das Spiel als Zauber kennt, und eine Obergrenze pro Beruf
local LINES = { [129] = true, [164] = true, [165] = true, [171] = true, [182] = true, [185] = true, [186] = true,
	[197] = true, [202] = true, [333] = true, [356] = true, [393] = true, [755] = true, [773] = true, [794] = true }
NS.VALID_LINE = LINES
local MAX_PER_LINE = 1200
local function realRecipe(id)
	if type(id) ~= "number" or id <= 0 or id >= 2147483647 then return false end
	local n = Call("C_Spell.GetSpellName", id) or Call("GetSpellInfo", id)
	return str(n) and true or false
end
NS.RealRecipe = realRecipe
function NS.MergeAll(line, ids)
	local db = NS.db
	if not LINES[line] then return false end
	local have, set, added = db.all[line] or {}, {}, false
	for _, id in ipairs(have) do set[id] = true end
	for _, id in ipairs(ids) do
		if #have >= MAX_PER_LINE then break end
		if not set[id] and realRecipe(id) then
			set[id] = true
			have[#have + 1] = id
			added = true
		end
	end
	if added then
		table.sort(have)
		db.all[line] = have
		NS.Later("outputs", 3, NS.QueueOutputs)
		NS.Changed("prof")
	end
	return added
end

-- Rezepte vom Berufslehrer: eigene Scans und Daten der Gilde, true wenn etwas neu war.
-- db.trainer[Linie][Rezept] = { [Lehrer] = true }, db.tnpc[Lehrer] = { n = Name, z = Gebiet, x, y, f = Fraktion, m = Karte }
local function clean(v) return (tostring(v or ""):gsub("[%^~,;]", " ")) end
function NS.MergeTrainer(line, ids, key, info, quiet)
	local db = NS.db
	if not LINES[line] then return false end
	db.trainer = db.trainer or {}
	db.tnpc = db.tnpc or {}
	-- S14: hoechstens 400 Lehrer, und nur echte Rezepte (bei Daten aus der Gilde)
	if key and not db.tnpc[key] then
		local n = 0
		for _ in pairs(db.tnpc) do n = n + 1 end
		if n >= 400 then key, info = nil, nil end
	end
	local t = db.trainer[line] or {}
	local added = false
	if key and info then
		local o = db.tnpc[key]
		if not o or o.n ~= info.n or o.z ~= info.z or (info.f and o.f ~= info.f) or (info.m and o.m ~= info.m) then
			db.tnpc[key] = { n = clean(info.n), z = clean(info.z), x = info.x, y = info.y, f = info.f or (o and o.f), m = info.m or (o and o.m) }
			added = true
		end
	end
	local cnt = 0
	for _ in pairs(t) do cnt = cnt + 1 end
	for _, id in ipairs(ids) do
		local e = t[id]
		if type(e) ~= "table" and (cnt >= MAX_PER_LINE or (quiet and not realRecipe(id))) then
			e = false
		elseif type(e) ~= "table" then
			cnt = cnt + 1
			e = {}
			t[id] = e
			added = true
		end
		if e and key and not e[key] then
			e[key] = true
			added = true
		end
	end
	if added then
		db.trainer[line] = t
		NS.Changed("prof")
		-- eigener Scan: nur diesen Lehrer an die Gilde. Was von der Gilde kam, geht nicht zurueck
		if not quiet and NS.QueueTrainer then NS.QueueTrainer(line, false, key) end
	end
	return added
end
-- Lehrer, die das Rezept beibringen: Liste { n, z, x, y, f }, nil wenn kein Lehrerrezept.
-- Nur Lehrer der eigenen Fraktion (und neutrale), pro Gebiet nur einer
function NS.TrainersOf(id)
	local db = NS.db
	local mine = Call("UnitFactionGroup", "player")
	mine = str(mine) and mine:sub(1, 1) or nil
	for _, t in pairs(db and db.trainer or {}) do
		local e = t[id]
		if e then
			local all = {}
			if type(e) == "table" then
				for key in pairs(e) do
					local i = db.tnpc and db.tnpc[key]
					if i and (not i.f or i.f == "N" or not mine or i.f == mine) then all[#all + 1] = i end
				end
			end
			table.sort(all, function(a, b) return (a.z or "") .. (a.n or "") < (b.z or "") .. (b.n or "") end)
			-- bis 6 alle zeigen, erst darueber pro Gebiet nur einen (im eigenen Gebiet alle, damit der naechste dabei ist)
			if #all <= 6 then return all end
			local map = Call("C_Map.GetBestMapForUnit", "player")
			local out, seen = {}, {}
			for _, i in ipairs(all) do
				local z = i.z or ""
				if (num(map) and i.m == map) or not seen[z] then
					seen[z] = true
					out[#out + 1] = i
				end
			end
			return out
		end
	end
	return nil
end
function NS.IsTrainer(id) return NS.TrainersOf(id) ~= nil end
-- Anzahl Eintraege (Rezept und Lehrer) eines Berufs und eine Pruefsumme, fuer den Abgleich.
-- Wird gemerkt, bis sich etwas aendert
local trSum = {}
function NS.TrainerCount(line)
	local c = trSum[line]
	if c and c.v == NS.version then return c.n, c.h end
	local n, parts = 0, {}
	for id, e in pairs(NS.db and NS.db.trainer and NS.db.trainer[line] or {}) do
		n = n + 1
		local keys = {}
		if type(e) == "table" then
			for k in pairs(e) do
				n = n + 1
				keys[#keys + 1] = k
			end
		end
		table.sort(keys)
		parts[#parts + 1] = id .. "=" .. table.concat(keys, ",")
	end
	table.sort(parts)
	local h = NS.Hash and ("%x"):format(NS.Hash(table.concat(parts, ";"))) or ""
	trSum[line] = { v = NS.version, n = n, h = h }
	return n, h
end

-- Berufslehrer auslesen: kurz alle Filter an, alles lesen, Filter vom Spieler wieder so wie vorher.
-- Zuordnung zum Rezept ueber das hergestellte Item, sonst ueber den Namen (Verzauberungen)
local trainerBusy = false
function NS.ScanTrainer()
	if trainerBusy or NS.demoWorld or not NS.db then return end
	if not Call("IsTradeskillTrainer") then return end
	-- 0 Eintraege heisst nicht leer: die Filter koennen alles ausblenden (zb nur bereits bekannte)
	local n = Call("GetNumTrainerServices")
	if not num(n) then return end
	trainerBusy = true
	local F = { "available", "unavailable", "used" }
	local old = {}
	for _, f in ipairs(F) do
		local v = Call("GetTrainerServiceTypeFilter", f)
		old[f] = v == true or v == 1
	end
	-- Forever will true/false, alte Clients 1/0
	local function setF(f, on)
		if not SetTrainerServiceTypeFilter then return end
		if not pcall(SetTrainerServiceTypeFilter, f, on) then pcall(SetTrainerServiceTypeFilter, f, on and 1 or 0) end
	end
	for _, f in ipairs(F) do setF(f, true) end
	n = Call("GetNumTrainerServices") or 0
	local rows, skillName = {}, nil
	for i = 1, (num(n) and n or 0) do
		local name = Call("GetTrainerServiceInfo", i)
		local link = Call("GetTrainerServiceItemLink", i)
		local sk = Call("GetTrainerServiceSkillReq", i)
		if str(sk) and not skillName then skillName = sk end
		local item = str(link) and tonumber(link:match("item:(%d+)")) or nil
		if str(name) then rows[#rows + 1] = { name = name, item = item } end
	end
	for _, f in ipairs(F) do setF(f, old[f]) end
	trainerBusy = false
	if #rows == 0 then return end
	-- welcher Lehrer und wo er steht
	local key, info
	local guid = Call("UnitGUID", "npc")
	local npcID = str(guid) and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)")) or nil
	local nname = Call("UnitName", "npc")
	if npcID and str(nname) then
		key = npcID
		local fac = Call("UnitFactionGroup", "npc")
		info = { n = nname, f = str(fac) and fac:sub(1, 1) or "N" }
		local map = Call("C_Map.GetBestMapForUnit", "player")
		if num(map) then
			info.m = map
			local mi = Call("C_Map.GetMapInfo", map)
			if type(mi) == "table" and str(mi.name) then info.z = mi.name end
			local pos = Call("C_Map.GetPlayerMapPosition", map, "player")
			if pos and pos.GetXY then
				local ok, x, y = pcall(pos.GetXY, pos)
				if ok and num(x) and num(y) then info.x, info.y = math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10 end
			end
		end
		if not info.z then info.z = Call("GetRealZoneText") end
	end
	-- welcher Beruf: Name vom Lehrer, sonst der Beruf, zu dem die meisten Items passen.
	-- Erst nur ueber die Items (schnell), die Namen nur im gefundenen Beruf, damit nichts ruckelt
	local db = NS.db
	local lines = {}
	for line, pname in pairs(db.names) do
		if skillName and pname == skillName then lines = { line } break end
		lines[#lines + 1] = line
	end
	local best, bestIds, bestByItem = nil, nil, nil
	for _, line in ipairs(lines) do
		local byItem = {}
		for _, id in ipairs(db.all[line] or {}) do
			local it = db.out[id]
			if type(it) == "number" and it > 0 then byItem[it] = id end
		end
		local ids = {}
		for _, r in ipairs(rows) do
			if r.item and byItem[r.item] then ids[#ids + 1] = byItem[r.item] end
		end
		if not bestIds or #ids > #bestIds then best, bestIds, bestByItem = line, ids, byItem end
	end
	if best and #bestIds < #rows then
		local byName = {}
		for _, id in ipairs(db.all[best] or {}) do
			local nm = NS.RecipeInfo(id)
			if str(nm) then byName[nm] = id end
		end
		for _, r in ipairs(rows) do
			if not (r.item and bestByItem[r.item]) and byName[r.name] then bestIds[#bestIds + 1] = byName[r.name] end
		end
	end
	if best and bestIds and #bestIds > 0 then NS.MergeTrainer(best, bestIds, key, info) end
end

-- Kategorien eines Berufs ergaenzen (eigene Scans und Daten der Gilde), true wenn etwas neu war
function NS.MergeCats(line, map, info)
	local db = NS.db
	if not LINES[line] then return false end
	db.rcat[line] = db.rcat[line] or {}
	local t, added = db.rcat[line], false
	-- S14: hoechstens 80 Kategorien insgesamt pro Beruf, nur Rezepte, die es gibt
	local cats = {}
	for _, c in pairs(t) do cats[c] = true end
	local nc = 0
	for _ in pairs(cats) do nc = nc + 1 end
	for id, cat in pairs(map) do
		if not cats[cat] then
			if nc >= 80 or type(cat) ~= "number" or cat < 0 or cat > 100000 then cat = nil else cats[cat] = true nc = nc + 1 end
		end
		if cat and not realRecipe(id) then cat = nil end
		if cat and t[id] ~= cat then
			t[id] = cat
			added = true
		end
		if cat and not db.cats[cat] then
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
	if added then NS.Changed("prof") end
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
	for _, c in pairs(NS.Chars()) do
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
-- einmal eine Nachschlagetabelle Rezept -> Beruf bauen, neu nur wenn sich Daten geaendert haben
local lineIdx, lineVersion
function NS.LineOf(recipeID)
	if not lineIdx or lineVersion ~= NS.version then
		lineIdx, lineVersion = {}, NS.version
		for line, ids in pairs(NS.db.all) do
			for _, id in ipairs(ids) do lineIdx[id] = lineIdx[id] or line end
		end
		for _, c in pairs(NS.Chars()) do
			for line, p in pairs(c.profs or {}) do
				for _, id in ipairs(p.recipes or {}) do lineIdx[id] = lineIdx[id] or line end
			end
		end
	end
	return lineIdx[recipeID]
end

-- alle Rezepte, die ein Item herstellen
function NS.RecipesForItem(itemID)
	NS.RecipeFor(-1)
	return itemIndex and itemIndex[itemID] or {}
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
	if NS.demoWorld then return end
	local n = Call("GetNumGuildTradeSkill")
	if not num(n) or n == 0 then return end
	local db, now, collapsed, changed = NS.db, NS.Now(), {}, false
	local blizz = NS.Blizz(NS.CurGuild())
	if not blizz then return end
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
					local b = blizz[name]
					if not b then
						b = { profs = {} }
						blizz[name] = b
						changed = true
					end
					if not b.profs[line] then changed = true end
					b.profs[line] = now
					b.seen = now
				end
			end
		end
	end
	-- Beruf verlernt: steht nicht mehr in der Liste des Spiels. Nur wenn alles aufgeklappt war (sonst fehlen
	-- Spieler bloss, weil ihr Beruf zu ist): bei jedem, der diesmal drin war, alte Berufe entfernen
	if #collapsed == 0 then
		for _, b in pairs(blizz) do
			if b.seen == now and type(b.profs) == "table" then
				for line, t in pairs(b.profs) do
					if t ~= now then
						b.profs[line] = nil
						changed = true
					end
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
	return NS.CurGuild()
end

function NS.ScanGuildBank()
	if NS.demoWorld then return end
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
	end
end

-- wie viele Stueck liegen in der Gildenbank (nil, wenn noch nie erfasst), dazu der Zeitpunkt
function NS.GuildStock(itemID)
	-- ist die Gildenbank geladen, gilt deren Stand (der wird sauber nach Gilde und Offiziersfach getrennt geteilt)
	local GB = NS.Bank
	if GB and GB.BankOf then
		local b = GB.BankOf(guildName())
		if b and b.guild == guildName() then
			local n = 0
			for _, tab in pairs(b.tabs or {}) do n = n + (tab.items and tab.items[itemID] or 0) end
			return n, b.updated, b.by
		end
	end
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
	if NS.demoWorld then return end
	local n = Call("GetNumGuildMembers")
	if not num(n) then return end
	local r = {}
	for i = 1, n do
		local name, _, rankIndex, _, _, _, _, _, online, _, class = Call("GetGuildRosterInfo", i)
		if str(name) then
			name = NS.Short(name)
			r[name] = { online = online == true, class = class, rank = num(rankIndex) and rankIndex or nil }
			local c = NS.Others(NS.CurGuild())[name]
			if c then c.lastSeen = NS.Now() end
		end
	end
	if next(r) then
		-- nur melden, wenn sich wirklich etwas geaendert hat (online, offline, neu, weg, Rang)
		local old, changed = NS.roster, false
		for name, e in pairs(r) do
			local o = old[name]
			if not o or o.online ~= e.online or o.rank ~= e.rank then changed = true break end
		end
		if not changed then
			for name in pairs(old) do
				if not r[name] then changed = true break end
			end
		end
		NS.roster = r
		-- ist die Liste vollstaendig (auch die offline Mitglieder), fliegt raus, wer nicht in der Gilde ist:
		-- alte Daten aus der Zeit vor der Trennung nach Gilden und Leute, die die Gilde verlassen haben.
		-- Twinks, die ihr Besitzer ausdruecklich freigegeben hat, bleiben
		local count = 0
		for _ in pairs(r) do count = count + 1 end
		local cur = NS.CurGuild()
		if cur and count >= n and n > 1 then
			local others = NS.Others(cur)
			-- S13: Twinks ausserhalb der Gilde bleiben nur, wenn ein Char mit demselben Besitzer in der Gilde ist
			local owners = {}
			for name, c in pairs(others) do
				if r[name] and c.owner then owners[c.owner] = true end
			end
			for name, c in pairs(others) do
				if not r[name] and (not (c.extra or c.linkOnly) or not (c.owner and owners[c.owner])) then others[name] = nil end
			end
			local blizz = NS.Blizz(cur)
			for name in pairs(blizz or {}) do
				if not r[name] then blizz[name] = nil end
			end
		end
		if changed then NS.Changed() end
	end
end

------------------------------------------------------------
-- Abfragen fuer die Fenster
------------------------------------------------------------
-- ist einer der eigenen Chars in der Gilde: der aktuelle fragt das Spiel, die Gildenliste zaehlt,
-- sonst was der Char beim letzten Login gemeldet hat
-- "Gilde" heisst immer die Gilde des Chars, auf dem man gerade ist. Ein Twink in einer anderen Gilde zaehlt
-- hier wie einer ohne Gilde: die Gildies hier sehen nicht, ob er online ist
function NS.MyCharInGuild(name, c)
	local cur = NS.CurGuild()
	if name == NS.Me() then return str(cur) and true or false end
	if NS.roster[name] then return true end
	c = c or NS.db.chars[name]
	if c and c.noGuild then return false end
	if c and str(c.guild) then return c.guild == cur end
	-- noch unbekannt: fast alle eigenen Chars sind in der Gilde, beim naechsten Login wird es genau
	return true
end
------------------------------------------------------------
-- Pro Gilde ein eigener Speicher: Chars der anderen und Daten aus der Gildenliste des Spiels.
-- Die eigenen Chars liegen in db.chars, pro Char steht in myChars[name].guilds, welche Gilde ihn sieht
------------------------------------------------------------
local emptyStore = { chars = {}, blizz = {} }
function NS.Store(g)
	if not g or not NS.db then return emptyStore end
	NS.db.g = NS.db.g or {}
	local s = NS.db.g[g]
	if not s then
		s = { chars = {}, blizz = {} }
		NS.db.g[g] = s
	end
	return s
end
function NS.Others(g) return NS.Store(g or NS.ViewGuild()).chars end
function NS.Blizz(g)
	if g == nil then g = NS.ViewGuild() end
	return g and NS.Store(g).blizz or nil
end
-- Daten eines Chars mit Addon: eigener oder aus der angeschauten Gilde
function NS.CharData(name)
	return NS.db.chars[name] or NS.Others()[name]
end
function NS.SharedIn(name, g)
	local my = NS.db.myChars[name]
	return my ~= nil and g ~= nil and my.guilds ~= nil and my.guilds[g] == true
end
-- ein Char wird in einer Gilde, in der er zum ersten Mal auftaucht, standardmaessig freigegeben
function NS.DefaultShare(name, g)
	local my = NS.db.myChars[name]
	if not my or not g then return end
	my.guilds = my.guilds or {}
	my.seenIn = my.seenIn or {}
	if not my.seenIn[g] then
		my.seenIn[g] = true
		if my.guilds[g] == nil then my.guilds[g] = true end
	end
end
-- Kennung des Accounts pro Gilde verschieden, damit niemand Chars ueber Gilden hinweg verknuepfen kann
local function hash(s)
	local h = 5381
	for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
	return h
end
NS.Hash = hash
-- mit dem blossen Gildennamen gerechnet (wie vor 1.5.0), damit die Kennung gleich bleibt
function NS.OwnerFor(g)
	return ("%x"):format(hash((NS.db.account or "") .. "|" .. tostring(NS.GuildNameOf and NS.GuildNameOf(g) or g)))
end
-- Main pro Gilde: der eingestellte Main, wenn er dort freigegeben ist, sonst der erste freigegebene
function NS.MainFor(g)
	local db = NS.db
	if db.main and NS.SharedIn(db.main, g) then return db.main end
	local names = {}
	for name in pairs(db.myChars) do
		if NS.SharedIn(name, g) then names[#names + 1] = name end
	end
	table.sort(names)
	return names[1]
end
-- Gilden, die man aus den eigenen Daten kennt, fuer die Auswahl oben im Fenster
NS.AddGuildSource(function()
	local out, db = {}, NS.db
	if not db then return out end
	for name, my in pairs(db.myChars) do
		local c = db.chars[name]
		if c and str(c.guild) then out[#out + 1] = c.guild end
		for g in pairs(my.guilds or {}) do out[#out + 1] = g end
	end
	for g in pairs(db.g or {}) do out[#out + 1] = g end
	return out
end)
-- 1.5.0: Daten unter dem blossen Gildennamen ziehen zum Schluessel mit Realm und Fraktion um
-- was in a fehlt, aus b nehmen
local function fill(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a end
	for k, v in pairs(b) do if a[k] == nil then a[k] = v end end
	return a
end
local function newer(field)
	return function(a, b) return (b[field] or 0) > (a[field] or 0) and b or a end
end
local function mergeStore(a, b)
	a.chars = a.chars or {}
	for n, c in pairs(b.chars or {}) do
		local o = a.chars[n]
		if not o or (c.updated or 0) > (o.updated or 0) then a.chars[n] = c end
	end
	a.blizz = fill(a.blizz or {}, b.blizz)
	return fill(a, b)
end
NS.OnGuildKey(function(name, key)
	local db = NS.db
	if not db then return false end
	local realm, fac = key:match("@([^@]*)@([^@]*)$")
	NS.MoveKey(db.g, name, key, mergeStore)
	NS.MoveKey(db.chanN, name, key, newer("ts"))
	NS.MoveKey(db.ext, name, key, newer("t"))
	for _, my in pairs(db.myChars) do
		-- Freigabe: war der Char unter einem der Schluessel zurueckgezogen, bleibt er es
		local hidden = false
		for g in pairs(my.seenIn or {}) do
			if NS.SameGuild(g, key) and not (my.guilds and my.guilds[g]) then hidden = true end
		end
		for g, on in pairs(my.guilds or {}) do
			if NS.SameGuild(g, key) and on == false then hidden = true end
		end
		NS.MoveKey(my.guilds, name, key)
		NS.MoveKey(my.links, name, key)
		NS.MoveKey(my.sent, name, key)
		NS.MoveKey(my.seenIn, name, key)
		if hidden then
			my.seenIn = my.seenIn or {}
			my.seenIn[key] = true
			if my.guilds then my.guilds[key] = nil end
		end
	end
	-- eigene Chars: nur wenn Realm und Fraktion passen oder (alte Daten) noch unbekannt sind
	for n, c in pairs(db.chars) do
		if type(c.guild) == "string" and c.guild ~= key and (NS.SameGuild(c.guild, key)
			or db.myChars[n] and c.guild == name and (c.fac == nil or c.fac == fac)) then
			c.guild, c.realm = key, realm
		end
	end
	for _, x in ipairs({ { db.gbank, "guild" }, { db, "gvg" } }) do
		local v = type(x[1]) == "table" and x[1][x[2]]
		if type(v) == "string" and (v == name or NS.SameGuild(v, key)) then x[1][x[2]] = key end
	end
	return true
end)

-- Gilde vom Main, wenn man auf einem Char ohne Gilde ist
function NS.HomeGuild()
	local db = NS.db
	local c = db and db.main and db.chars[db.main]
	return c and str(c.guild) and c.guild or nil
end

-- einmalig: alte Daten der Gilde zuordnen, aus der sie kamen (sonst der Gilde vom Main)
function NS.MigrateGuilds()
	local db = NS.db
	if not db or db.multiGuild then return true end
	local cur = NS.CurGuild()
	local mainC = db.main and db.chars[db.main]
	local home = (mainC and str(mainC.guild)) and mainC.guild or cur
	-- auf einem Char ohne Gilde geht es auch, solange man die Gilde vom Main kennt
	if not home then return false end
	for name, c in pairs(db.chars) do
		if not db.myChars[name] then
			local g = str(c.rguild) and c.rguild or home
			c.rguild = nil
			NS.Store(g).chars[name] = c
			db.chars[name] = nil
		end
	end
	for name, b in pairs(db.blizz or {}) do NS.Store(home).blizz[name] = b end
	db.blizz = nil
	for name, my in pairs(db.myChars) do
		local c = db.chars[name]
		my.guilds = my.guilds or {}
		my.seenIn = my.seenIn or {}
		if c and c.guild == false then c.guild = nil end
		local g = c and str(c.guild) and c.guild or nil
		if g then my.seenIn[g] = true end
		if my.share ~= false then
			if g then my.guilds[g] = true end
			-- gildenlos und freigegeben, oder Gilde unbekannt: bei der Gilde vom Main
			if (c and c.extra) or not g then my.guilds[home] = true end
		end
		my.share = nil
		if c then c.extra = nil end
	end
	db.multiGuild = true
	NS.OwnChanged(true)
	return true
end

-- Gilde des aktuellen Chars nachfuehren, sobald das Spiel sie kennt. Ohne Gilde erst nach einer Weile als "keine" merken
local guildEv = CreateFrame("Frame")
guildEv:RegisterEvent("PLAYER_GUILD_UPDATE")
guildEv:RegisterEvent("GUILD_ROSTER_UPDATE")
guildEv:RegisterEvent("PLAYER_LOGIN")
guildEv:SetScript("OnEvent", function(_, event)
	if not NS.db or NS.demoWorld then return end
	local c = NS.db.chars[NS.Me()]
	if not c then return end
	local g = NS.CurGuild()
	if str(g) then
		NS.MigrateGuilds()
		if c.guild ~= g or c.noGuild then
			c.guild, c.noGuild = g, nil
			NS.Changed()
		end
		if NS.db.myChars[NS.Me()] then NS.DefaultShare(NS.Me(), g) end
	end
	if event == "PLAYER_LOGIN" then
		-- alter Fehler: frueher wurde "keine Gilde" zu frueh gespeichert, das gilt nicht mehr
		for _, mc in pairs(NS.db.chars) do
			if mc.guild == false then mc.guild = nil end
		end
		C_Timer.After(30, function()
			local cur = NS.db.chars[NS.Me()]
			if cur and IsInGuild and not IsInGuild() then cur.guild, cur.noGuild = nil, true end
		end)
	end
end)

function NS.Roster(name)
	return NS.roster[name]
end

-- sichtbar ist, wer in der Gilde ist, oder wen sein Besitzer ausdruecklich freigegeben hat
function NS.Visible(name, c)
	-- eigene Chars sieht man selbst immer, auch nicht geteilte und Twinks ausserhalb der Gilde
	if NS.db and NS.db.myChars[name] then return true end
	if c and c.deleted then return false end
	-- die Gildenliste gibt es nur fuer die Gilde, in der man gerade ist
	if NS.ViewGuild() ~= NS.CurGuild() then return true end
	if not next(NS.roster) then return true end
	if NS.roster[name] then return true end
	-- der Besitzer meldet mit, dass der Char in der Gilde ist (auch wenn er offline nicht in der Liste steht)
	if c and c.inGuild then return true end
	return c and c.extra == true or false
end

-- alle Chars mit Addon, die angezeigt werden: Name -> Daten
local charCache, charVersion, charRoster
function NS.Chars()
	if charCache and charVersion == NS.version and charRoster == NS.roster then return charCache end
	local out = {}
	for name, c in pairs(NS.Others()) do
		if NS.Visible(name, c) then out[name] = c end
	end
	-- eigene Chars sieht man selbst immer
	for name, c in pairs(NS.db.chars) do
		if NS.db.myChars[name] then out[name] = c end
	end
	-- Daten aus externen Quellen (Extern.lua): fuellen nur Luecken bei Leuten, von denen das Addon nichts weiss
	local ext = NS.ExtData and NS.ExtData()
	local grpAddonAll
	if type(ext) == "table" and type(ext.chars) == "table" then
		local others, blizz = NS.Others(), NS.Blizz() or {}
		-- externe Quellen kennen oft nur den Vornamen ("Luna"), in der Gilde heisst er "Luna Clemente":
		-- gleicher Vorname und gleiche Klasse, und nur wenn genau einer passt. Sonst bleibt er eigen
		local function classOfKey(k)
			local c = others[k] or NS.db.chars[k]
			local r = NS.roster[k]
			local b = blizz[k]
			local cl = (c and c.class) or (r and r.class) or (b and b.class)
			return type(cl) == "string" and cl:upper() or nil
		end
		local byFirst, seenKey = {}, {}
		local function addKey(k)
			if seenKey[k] then return end
			seenKey[k] = true
			local first = type(k) == "string" and k:match("^(%S+)%s") or nil
			local cl = first and classOfKey(k)
			if cl then
				local key = first .. "\1" .. cl
				byFirst[key] = byFirst[key] == nil and k or false
			end
		end
		for k in pairs(NS.roster) do addKey(k) end
		for k in pairs(blizz) do addKey(k) end
		for k in pairs(others) do addKey(k) end
		for k in pairs(NS.db.chars) do addKey(k) end
		local function full(n, cl)
			if NS.roster[n] or blizz[n] or others[n] or NS.db.chars[n] then return n end
			return (type(cl) == "string" and byFirst[n .. "\1" .. cl:upper()]) or n
		end
		-- info[5]: laufende Nummer pro Spieler (gleiches Konto), damit Twinks beim richtigen Spieler landen
		local grpAddon = {}
		grpAddonAll = grpAddon
		for oname, info in pairs(ext.chars) do
				local name = full(oname, info.class)
				local e = out[name]
				local g = tonumber(info.grp) or 0
				if g > 0 and e and not e.ext then grpAddon[g] = name end
				if not e and not others[name] and not NS.db.chars[name] then
					e = { ext = "oxm", class = info.class, profs = {}, updated = info.synced or 0, grp = g > 0 and g or nil }
					out[name] = e
				end
				if e and e.ext then
					if info.spec then e.spec = info.spec end
					for line, p in pairs(info.profs or {}) do
						e.profs[line] = { rank = p.rank, max = p.max, recipes = p.recipes or {}, scanned = info.synced }
					end
				end
		end
	end
	-- externe Chars eines Spielers zusammenhaengen: an seinen Char mit Addon, sonst untereinander
	if type(ext) == "table" then
		local groups = {}
		for name, e in pairs(out) do
			if e.ext and e.grp then
				groups[e.grp] = groups[e.grp] or {}
				table.insert(groups[e.grp], name)
			end
		end
		for g, names in pairs(groups) do
			table.sort(names)
			local anchor = grpAddonAll and grpAddonAll[g]
			local a = anchor and out[anchor]
			local owner = (a and a.owner) or anchor or names[1]
			local main = (a and a.main) or anchor or names[1]
			for _, n in ipairs(names) do
				out[n].owner, out[n].main = owner, main
			end
		end
	end
	charCache, charVersion, charRoster = out, NS.version, NS.roster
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
		if NS.ViewGuild() == NS.CurGuild() then
			for other, oc in pairs(NS.Others()) do
				if other ~= name and oc.owner == owner and (oc.linkOnly or NS.Visible(other, oc)) and NS.IsOnline(other) then
					return "twink", other
				end
			end
			-- Twink ausserhalb der Gilde, der sich ueber den versteckten Kanal als online gemeldet hat
			local pinged = NS.PingOnline and NS.PingOnline(owner)
			if pinged and pinged ~= name then return "twink", pinged end
		end
		-- eigener Account: man selbst ist immer online
		if owner == NS.db.account then return "twink", NS.Me() end
	end
	return nil
end

-- Main eines Chars (nur wenn es ein Twink ist), fuer andere Teile wie die Gildenbank
function NS.MainOf(name)
	local c = NS.Chars()[name]
	if c and c.main and c.main ~= name then return c.main end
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
	if NS.ViewGuild() ~= NS.CurGuild() then return true end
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

------------------------------------------------------------
-- Spezialisierungen (Stand Classic). Waffenschmied hat darunter noch die drei Meister
------------------------------------------------------------
NS.SPECS = {
	[164] = { { id = 9787, sub = { 17039, 17040, 17041 } }, { id = 9788 } }, -- Schmiedekunst: Waffen, Ruestung
	[165] = { { id = 10656 }, { id = 10658 }, { id = 10660 } },           -- Leder: Drachenschuppen, Elementar, Stammes
	[202] = { { id = 20219 }, { id = 20222 } },                           -- Ingenieur: Gnom, Goblin
}
local SPEC_LINE, SPEC_PARENT = {}, {}
for line, list in pairs(NS.SPECS) do
	for _, s in ipairs(list) do
		SPEC_LINE[s.id] = line
		for _, sub in ipairs(s.sub or {}) do SPEC_LINE[sub], SPEC_PARENT[sub] = line, s.id end
	end
end
NS.SPEC_LINE, NS.SPEC_PARENT = SPEC_LINE, SPEC_PARENT
function NS.KnownSpell(id)
	if Call("IsPlayerSpell", id) == true then return true end
	return Call("IsSpellKnown", id) == true
end
function NS.SpecName(id)
	local n = Call("C_Spell.GetSpellName", id)
	if not str(n) then n = Call("GetSpellInfo", id) end
	return str(n) and n or ("#" .. tostring(id))
end
function NS.SpecIcon(id)
	local t = Call("C_Spell.GetSpellTexture", id)
	if not t or NS.Secret(t) then t = select(3, Call("GetSpellInfo", id)) end
	return t or 134400
end
-- hat der Char diese Spezialisierung (Waffenschmied zaehlt auch, wenn er schon Meister ist)
function NS.HasSpec(c, id)
	for _, s in ipairs(c and c.spec or {}) do
		if s == id or SPEC_PARENT[s] == id then return true end
	end
	return false
end
-- genaueste Spezialisierung eines Chars in einem Beruf (Meister vor Waffenschmied)
function NS.SpecFor(c, line)
	local best
	for _, s in ipairs(c and c.spec or {}) do
		if SPEC_LINE[s] == line and (not best or SPEC_PARENT[s]) then best = s end
	end
	return best
end
-- Bauplaene und Muster (Item Nummer) -> Rezept: der Name ohne "Muster: " wird mit den Rezepten des Berufs
-- verglichen. Gefundenes wird gemerkt (db.specMap), Items, die das Spiel noch nicht kennt, werden geladen
local specTry, specRev = {}, nil
local function plainName(n)
	if not str(n) then return nil end
	return (n:match("^[^:]+:%s*(.+)$") or n):lower()
end
local function itemNameOf(id)
	local n = Call("C_Item.GetItemNameByID", id)
	if not str(n) then n = Call("GetItemInfo", id) end
	return str(n) and n or nil
end
-- alle Bauplaene mit Spezialisierung: aus der Liste und was der Tooltip im Spiel verraten hat
local function specItems()
	local out = {}
	for item, spec in pairs(NS.SPEC_ITEMS or {}) do out[item] = spec end
	for item, spec in pairs(NS.db and NS.db.specScan or {}) do
		if spec ~= 0 then out[item] = spec end
	end
	return out
end
NS.SpecItems = specItems
function NS.ResolveSpecItems()
	if not NS.db then return end
	local items = specItems()
	NS.db.specMap = NS.db.specMap or {}
	local map, byName = NS.db.specMap, {}
	for item, spec in pairs(items) do
		local line = SPEC_LINE[spec]
		if not map[item] and line and (specTry[item] or 0) < 5 then
			specTry[item] = (specTry[item] or 0) + 1
			local n = plainName(itemNameOf(item))
			if not n then
				Call("C_Item.RequestLoadItemDataByID", item)
			else
				if not byName[line] then
					local t = {}
					for _, id in ipairs(NS.db.all and NS.db.all[line] or {}) do
						local sn = plainName(Call("C_Spell.GetSpellName", id) or Call("GetSpellInfo", id))
						if sn then t[sn] = id end
						local out = NS.db.out and NS.db.out[id]
						local inn = type(out) == "number" and out > 0 and plainName(itemNameOf(out)) or nil
						if inn and not t[inn] then t[inn] = id end
					end
					byName[line] = t
				end
				local rid = byName[line][n]
				if rid then
					map[item] = rid
					specRev = nil
				end
			end
		end
	end
end
-- Bauplaene aus OXM (NS.RECIPE_ITEMS: Item -> Beruf): im Tooltip steht "Benoetigt Waffenschmied" usw.
-- Langsam im Hintergrund lesen und merken (db.specScan: Item -> Spezialisierung, 0 = keine)
local scanTry = {}
local function scanOne(item, line)
	local data = Call("C_TooltipInfo.GetItemByID", item)
	local lines = type(data) == "table" and data.lines or nil
	if not lines or #lines < 2 then
		Call("C_Item.RequestLoadItemDataByID", item)
		return false
	end
	-- Meister zuerst, die Namen sind laenger
	local cands = {}
	for _, s in ipairs(NS.SPECS[line] or {}) do
		for _, sub in ipairs(s.sub or {}) do cands[#cands + 1] = sub end
	end
	for _, s in ipairs(NS.SPECS[line] or {}) do cands[#cands + 1] = s.id end
	local found = 0
	for _, l in ipairs(lines) do
		local t = l.leftText
		if str(t) then
			for _, sp in ipairs(cands) do
				local n = NS.SpecName(sp)
				if n and t:find(n, 1, true) then found = sp break end
			end
		end
		if found ~= 0 then break end
	end
	NS.db.specScan[item] = found
	return true
end
local scanTicker
function NS.StartSpecScan()
	if scanTicker or type(NS.RECIPE_ITEMS) ~= "table" or not NS.db then return end
	NS.db.specScan = NS.db.specScan or {}
	scanTicker = C_Timer.NewTicker(1, function()
		-- im Kampf Pause, das hat Zeit
		if InCombatLockdown and InCombatLockdown() then return end
		local done, left, any = 0, false, false
		for item, line in pairs(NS.RECIPE_ITEMS) do
			if NS.db.specScan[item] == nil and NS.SPECS[line] and (scanTry[item] or 0) < 6 then
				if done >= 10 then
					left = true
					break
				end
				done = done + 1
				scanTry[item] = (scanTry[item] or 0) + 1
				if scanOne(item, line) then
					if NS.db.specScan[item] ~= 0 then any = true end
				else
					left = true
				end
			end
		end
		if any then
			specRev = nil
			NS.ResolveSpecItems()
		end
		if not left then
			scanTicker:Cancel()
			scanTicker = nil
		end
	end)
end
-- braucht dieses Rezept die Spezialisierung? Beim Waffenschmied zaehlen auch die Meister Rezepte
function NS.NeedsSpec(id, spec)
	local r = NS.SPEC_RECIPES and NS.SPEC_RECIPES[id]
	if not r then
		if not specRev then
			specRev = {}
			local items = specItems()
			for item, rid in pairs(NS.db and NS.db.specMap or {}) do
				local sp = items[item]
				if sp then specRev[rid] = sp end
			end
		end
		r = specRev[id]
	end
	return r ~= nil and (r == spec or SPEC_PARENT[r] == spec)
end
-- nur die Rezepte, die die Spezialisierung brauchen
function NS.OnlySpec(ids, spec)
	if not spec then return ids end
	NS.ResolveSpecItems()
	local out = {}
	for _, id in ipairs(ids) do
		if NS.NeedsSpec(id, spec) then out[#out + 1] = id end
	end
	return out
end
-- Symbole fuer eine Zeile: "|T..|t |T..|t " (Waffenschmied zuerst, dann Meister)
function NS.SpecIcons(c, line, size)
	local list = {}
	for _, s in ipairs(c and c.spec or {}) do
		if SPEC_LINE[s] == line then list[#list + 1] = s end
	end
	table.sort(list, function(a, b) return (SPEC_PARENT[a] and 1 or 0) < (SPEC_PARENT[b] and 1 or 0) end)
	local out = ""
	for _, s in ipairs(list) do out = out .. "|T" .. tostring(NS.SpecIcon(s)) .. ":" .. (size or 14) .. ":" .. (size or 14) .. "|t " end
	return out
end
-- Text fuer Tooltips: "Waffenschmied, Meisterschwertschmied"
function NS.SpecText(c, line)
	local out = {}
	for _, s in ipairs(c and c.spec or {}) do
		if SPEC_LINE[s] == line then out[#out + 1] = NS.SpecName(s) end
	end
	return #out > 0 and table.concat(out, ", ") or nil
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
	for name, b in pairs(NS.Blizz() or {}) do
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
				out[#out + 1] = { name = name, rank = p.rank or 0, max = p.max, addon = true, scanned = p.scanned, ext = c.ext, updated = c.updated,
					class = NS.ClassOf(name), count = #(p.recipes or {}), main = c.main ~= name and c.main or nil, spec = c.spec }
			end
		end
	end
	-- ohne Addon kennen wir keinen Skill, darum faellt die Gruppe beim Skill Filter weg
	if not minSkill then
		for name, b in pairs(NS.Blizz() or {}) do
			if b.profs and b.profs[line] and not have[name] and blizzVisible(name) and not NS.Chars()[name] then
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
function NS.Cooldowns(onlyMine)
	local out, now = {}, NS.Now()
	for name, c0 in pairs(NS.Chars()) do
		local c = c0
		if onlyMine and not NS.db.myChars[name] then c = { profs = {}, cds = {} } end
		local lineOf = {}
		for line, p in pairs(c.profs or {}) do
			for _, id in ipairs(p.recipes or {}) do lineOf[id] = line end
		end
		local groups = {}
		for id, finish in pairs(c.cds or {}) do
			-- keine Berufs Abklingzeit dauert ueber 30 Tage: alter Wert mit uebergelaufenem Start (49,7 Tage zu viel)
			if finish - now > 30 * 86400 then finish = finish - 4294967 end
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
	-- bereit: wer erreichbar ist zuerst (online, dann ueber einen Twink, dann offline)
	for _, g in ipairs(out) do
		local k = g.ready and NS.Presence(g.name)
		g.pr = k == "on" and 0 or (k == "twink" and 1 or 2)
	end
	table.sort(out, function(a, b)
		local an, bn = NS.ProfName(a.line), NS.ProfName(b.line)
		if an ~= bn then return an < bn end
		if a.ready ~= b.ready then return a.ready end
		if a.ready and a.pr ~= b.pr then return a.pr < b.pr end
		if a.finish ~= b.finish then return a.finish < b.finish end
		return a.name < b.name
	end)
	return out
end

function NS.Counts()
	local a, b = 0, 0
	for _ in pairs(NS.Chars()) do a = a + 1 end
	for name in pairs(NS.Blizz() or {}) do
		if not NS.Chars()[name] and blizzVisible(name) then b = b + 1 end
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
		return str(iname) and iname or NS.ItemName(item), iicon or 134400, str(ilink) and ilink or nil, num(iq) and iq or nil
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
	-- Verzauberung ohne Gegenstand: dort steht im Spiel eine andere Zahl (zb 65), das ist keine Menge
	if (num(sch.outputItemID) and sch.outputItemID or NS.db.out[id] or 0) == 0 then qMin, qMax = 1, 1 end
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
		if not ok and NS.SetError then NS.SetError("Berufe: " .. tostring(err)) end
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
				local left = start + duration - GetTime()
				-- lange Abklingzeiten (Salzstreuer 3 Tage): nach einem Neustart vom PC kommt der Start
				-- uebergelaufen zurueck, 2^32 Millisekunden (49,7 Tage) zu gross. Dann zurueckrechnen
				if left > duration then left = left - 4294967.296 end
				left = math.max(0, math.min(duration, left))
				finish = math.floor(now + left)
			end
			if not c.cds[key] or math.abs(c.cds[key] - finish) > 90 and (finish > now or c.cds[key] > now) then
				c.cds[key] = finish
				changed = true
			end
		end
	end
	if changed then NS.OwnChanged() end
end

------------------------------------------------------------
-- Engagiertes Studium (Zauber 1225469): nur fuer die eigenen Chars, wird nie an die Gilde geschickt.
-- Gespeichert in db.study: voller Name -> Zeitpunkt, ab dem es bereit ist
------------------------------------------------------------
NS.STUDY_SPELL = 1225469
local studyLoad = GetTime()
local function studyKnown()
	for _, f in ipairs({ "IsPlayerSpell", "IsSpellKnown", "C_SpellBook.IsSpellKnown" }) do
		if Call(f, NS.STUDY_SPELL) == true then return true end
	end
	return false
end
function NS.ScanStudy()
	local db, me = NS.db, NS.Me()
	if not db or not str(me) or not db.myChars[me] then return end
	db.study = db.study or {}
	if not studyKnown() then
		if db.study[me] then db.study[me] = nil end
		return
	end
	local start, dur
	local cd = Call("C_Spell.GetSpellCooldown", NS.STUDY_SPELL)
	if type(cd) == "table" then start, dur = cd.startTime, cd.duration
	else start, dur = Call("GetSpellCooldown", NS.STUDY_SPELL) end
	local now = NS.Now()
	local old = db.study[me]
	-- unter 2 Sekunden ist nur die globale Abklingzeit
	if num(start) and num(dur) and dur > 2 and start > 0 then
		local left = start + dur - GetTime()
		if left > dur then left = left - 4294967.296 end
		local finish = math.floor(now + math.max(0, math.min(dur, left)))
		if not old or math.abs(old - finish) > 90 then db.study[me] = finish end
		return
	end
	-- Keine Abklingzeit gemeldet. Das Spiel meldet beim Einloggen, nach Ladebildschirmen und teils nach
	-- dem Kampf kurz gar nichts, obwohl sie laeuft. Darum zaehlt "nichts" nie gegen eine gespeicherte Zeit,
	-- die noch in der Zukunft liegt. Ohne gespeicherte Zeit erst 60 Sekunden nach dem Laden als bereit
	if old then return end
	if GetTime() - studyLoad < 60 then return end
	db.study[me] = now
end
-- Eintraege wie bei NS.Cooldowns, nur eigene Chars
function NS.StudyList()
	local out, db, now = {}, NS.db, NS.Now()
	if not db or not db.study then return out end
	local name = Call("GetSpellInfo", NS.STUDY_SPELL)
	if not str(name) then
		local i = Call("C_Spell.GetSpellInfo", NS.STUDY_SPELL)
		name = type(i) == "table" and str(i.name) and i.name or L.STUDY
	end
	for who, finish in pairs(db.study) do
		if db.myChars[who] and type(finish) == "number" then
			out[#out + 1] = { study = true, name = who, line = "study", label = name, finish = finish, ready = finish <= now, recipes = {} }
		end
	end
	table.sort(out, function(a, b)
		if a.ready ~= b.ready then return a.ready end
		if a.finish ~= b.finish then return a.finish < b.finish end
		return a.name < b.name
	end)
	return out
end

-- Ton der Erinnerung: Sound Kit Nummern aus dem Spiel, 0 = kein Ton
NS.REMIND_SOUNDS = {
	{ 8959, "SND_RAID" }, { 8960, "SND_READY" }, { 12889, "SND_CLOCK" }, { 3081, "SND_WHISPER" },
	{ 888, "SND_LEVEL" }, { 880, "SND_INVITE" }, { 8459, "SND_BG" }, { 878, "SND_QUEST" },
	{ 3175, "SND_PING" }, { 120, "SND_COIN" }, { 0, "SND_NONE" },
}
function NS.RemindSoundId()
	local v = NS.db and NS.db.opts.remindSound
	return type(v) == "number" and v or 8959
end
function NS.PlayRemindSound(id)
	id = id or NS.RemindSoundId()
	if id and id > 0 and PlaySound then pcall(PlaySound, id, "Master") end
end

-- Popup einmal pro Login, ausserhalb vom Kampf, wenn eine eigene Abklingzeit bereit ist
-- Erinnern: beim Login alles Bereite, danach (wenn eingeschaltet) jede Abklingzeit, sobald sie bereit wird.
-- Immer erst ausserhalb vom Kampf. Jede Abklingzeit nur einmal, bis sie wieder neu laeuft
local remindDone, firstDone = {}, false
function NS.RemindKey(name, line) return tostring(name) .. ":" .. tostring(line) end
function NS.CheckReadyPopup()
	if not NS.db then return end
	if InCombatLockdown and InCombatLockdown() then return end
	local remind = NS.db.opts.remind or {}
	local live = NS.db.opts.remindLive ~= false
	local login = NS.db.opts.remindLogin ~= false
	if firstDone and not live then return end
	local list = {}
	local all = NS.Cooldowns(true)
	for _, g in ipairs(NS.StudyList()) do all[#all + 1] = g end
	for _, g in ipairs(all) do
		local key = NS.RemindKey(g.name, g.line)
		if g.ready and NS.db.myChars[g.name] and remind[key] then
			local id = key .. ":" .. tostring(g.finish)
			if not remindDone[id] then
				remindDone[id] = true
				list[#list + 1] = { line = g.line, label = (g.label:gsub(" %(%d+%)$", "")), name = g.name, study = g.study }
			end
		end
	end
	-- beim ersten Mal (Login) nur, wenn eingeschaltet. Sonst gilt das Bereite als erledigt
	local show = (firstDone and live) or (not firstDone and login)
	firstDone = true
	if show and #list > 0 and NS.ShowReminder then NS.ShowReminder(list) end
end

------------------------------------------------------------
-- Favoriten: Stern bei einem Rezept. Kann es noch keiner in der Gilde, wird es beobachtet:
-- sobald es jemand lernt, kommt einmal ein Fenster
------------------------------------------------------------
function NS.IsFav(id)
	local f = NS.db and NS.db.opts.fav
	return f ~= nil and f[id] == true
end
local function whoKnows(id)
	local line = NS.LineOf(id)
	local who = line and NS.WhoIndex(line)[id]
	return who or {}
end
function NS.ToggleFav(id)
	local o = NS.db.opts
	o.fav, o.favWatch = o.fav or {}, o.favWatch or {}
	if o.fav[id] then
		o.fav[id], o.favWatch[id] = nil, nil
	else
		o.fav[id] = true
		-- keiner in der Gilde (ausser eigenen Chars) kann es: beobachten
		local other = false
		for _, n in ipairs(whoKnows(id)) do if not NS.db.myChars[n] then other = true end end
		if not other then o.favWatch[id] = true end
	end
	NS.Changed()
	if NS.Refresh then NS.Refresh() end
end
function NS.CheckWatch()
	local o = NS.db and NS.db.opts
	if not o or not o.favWatch or not next(o.favWatch) then return end
	if InCombatLockdown and InCombatLockdown() then return end
	for id in pairs(o.favWatch) do
		for _, n in ipairs(whoKnows(id)) do
			if not NS.db.myChars[n] then
				o.favWatch[id] = nil
				local name = NS.RecipeInfo(id)
				NS.Ask(L.WATCH_NOW:format(n, name), nil, { single = true, yes = OKAY or "OK" })
				return
			end
		end
	end
end

-- Saison der Entdeckungen gibt es auf Forever nicht, diese Kategorie wird ueberall ausgeblendet
local SOD = { "saison der entdeckung", "season of discovery", "saison de la d", "temporada de descubrimiento", "temporada da descoberta" }
local sodCache = {}
function NS.IsSoD(recipeID)
	local hit = sodCache[recipeID]
	if hit ~= nil then return hit end
	local line = NS.LineOf(recipeID)
	local _, cname = NS.RecipeCat(line or 0, recipeID)
	if not cname then
		-- Kategorie in allen Berufen suchen
		for l in pairs(NS.db.rcat or {}) do
			_, cname = NS.RecipeCat(l, recipeID)
			if cname then break end
		end
	end
	if not cname then return false end
	local low = cname:lower()
	hit = false
	for _, k in ipairs(SOD) do
		if low:find(k, 1, true) then hit = true break end
	end
	sodCache[recipeID] = hit
	return hit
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
	local days = db.opts.purgeDays or 90
	-- 0 heisst nie aufraeumen
	local limit = days > 0 and (now - days * 86400) or -1
	for _, st in pairs(db.g or {}) do
		for name, c in pairs(st.chars) do
			if (c.lastSeen or c.updated or now) < limit or (c.updated or 0) > now + 300 then st.chars[name] = nil end
		end
		for name, b in pairs(st.blizz) do
			if (b.seen or now) < limit then st.blizz[name] = nil end
		end
	end
	-- Uebernahme in die Gilden, falls die Gilde schon bekannt ist (sonst spaeter beim Gilden Ereignis)
	NS.MigrateGuilds()
	for _, e in ipairs({ "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "NEW_RECIPE_LEARNED",
		"GUILD_TRADESKILL_UPDATE", "GUILD_ROSTER_UPDATE", "GET_ITEM_INFO_RECEIVED",
		"GUILDBANKFRAME_OPENED", "GUILDBANKBAGSLOTS_CHANGED", "BAG_UPDATE_COOLDOWN", "BAG_UPDATE_DELAYED",
		"SPELL_UPDATE_COOLDOWN", "LEARNED_SPELL_IN_TAB", "PLAYER_REGEN_ENABLED", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "TRAINER_SHOW" }) do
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
	later("study", 7, NS.ScanStudy)
	local function every()
		pcall(NS.ScanStudy)
		NS.CheckReadyPopup()
		pcall(NS.CheckWatch)
		C_Timer.After(60, every)
	end
	C_Timer.After(30, every)
	db.opts.test = nil
	if NS.StartComm then NS.StartComm() end
	if NS.StartExtern then NS.StartExtern() end
	-- Bauplaene im Hintergrund auf Spezialisierung pruefen (einmal, danach gemerkt)
	C_Timer.After(20, function() if NS.StartSpecScan then NS.StartSpecScan() end end)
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
	elseif event == "SPELL_UPDATE_COOLDOWN" or event == "LEARNED_SPELL_IN_TAB" then
		later("study", 3, NS.ScanStudy)
	elseif event == "PLAYER_REGEN_ENABLED" then
		C_Timer.After(2, NS.CheckReadyPopup)
	elseif event == "TRAINER_SHOW" or (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and arg == 7) then
		later("trainer", 0.5, NS.ScanTrainer)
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
		if not KeineZeitGuild.bulkItem[arg] and NS.MainShown and NS.MainShown() then NS.Changed() end
	end
end)
-- auch fuer Namen, die ueber den neuen Weg nachgeladen werden
if NS.OnItemNames then NS.OnItemNames(function() if NS.MainShown and NS.MainShown() then NS.Changed() end end) end
