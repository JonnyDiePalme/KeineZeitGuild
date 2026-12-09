-- Keine Zeit Guild Tools: Liste der Zusatz Tools. Jedes Tool kann einzeln ein und aus geschaltet werden
local G = KeineZeitGuild
if not G or not G.AddModule then return end

local T = { list = {} }
G.Tools = T

-- ein Tool anmelden: key, order, name(), desc(), icon, page (Frame), draw(), enable(an), visible() (optional)
function T.Register(tool)
	T.list[#T.list + 1] = tool
	table.sort(T.list, function(a, b) return (a.order or 50) < (b.order or 50) end)
end
function T.Get(key)
	for _, t in ipairs(T.list) do
		if t.key == key then return t end
	end
end
function T.Enabled(key)
	local db = KeineZeitGuildToolsDB
	return not (db and db.off and db.off[key])
end
function T.SetEnabled(key, on)
	local db = KeineZeitGuildToolsDB
	if not db then return end
	db.off[key] = (not on) or nil
	local t = T.Get(key)
	if t and t.enable then pcall(t.enable, on) end
	G.Changed()
end
-- darf man das Tool sehen (zb nur Offiziere)
function T.Visible(t)
	if not t.visible then return true end
	local ok, v = pcall(t.visible)
	return ok and v == true
end
-- sichtbare Tools in Reihenfolge
function T.Listed()
	local out = {}
	for _, t in ipairs(T.list) do
		if T.Visible(t) then out[#out + 1] = t end
	end
	return out
end
-- eingeschaltete Tools in Reihenfolge
function T.Active()
	local out = {}
	for _, t in ipairs(T.Listed()) do
		if T.Enabled(t.key) then out[#out + 1] = t end
	end
	return out
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, name)
	if event == "ADDON_LOADED" then
		if name ~= "KeineZeitGuildTools" then return end
		KeineZeitGuildToolsDB = KeineZeitGuildToolsDB or {}
		local db = KeineZeitGuildToolsDB
		db.off = db.off or {}
		db.schema = db.schema or 1
		KeineZeitGuildToolsCharDB = KeineZeitGuildToolsCharDB or {}
		for _, t in ipairs(T.list) do
			if t.load then pcall(t.load) end
		end
	elseif event == "PLAYER_LOGIN" then
		for _, t in ipairs(T.list) do
			if t.enable and T.Enabled(t.key) then
				local ok, err = pcall(t.enable, true)
				if not ok then G.SetError("Tools " .. t.key .. ": " .. tostring(err)) end
			end
		end
	end
end)
