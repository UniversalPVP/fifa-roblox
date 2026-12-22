-- Shared index. Only stable keys cross the network. Building this list never
-- requires the portrait geometry, textures, or models of the whole database.
local QuickSquad = {}
local legends = require(script.Parent.LegendYears).bySlot
local retro = require(script.Parent.RetroPortraits)
local retroSkills = require(script.Parent.RetroSkills)
local byConfig = setmetatable({}, { __mode = "k" })
local aliases = {
	["S137-07"] = "Cristiano Ronaldo CR7",
	["S137-11"] = "João Félix",
	["S142-10"] = "Sadio Mané",
	["S137-24"] = "Samu Costa",
	["J342229"] = "Mbappé",
	["J28003"] = "Messi",
	["J418560"] = "Haaland",
	["J68290"] = "Neymar",
	["J598577"] = "Wirtz",
	["J293385"] = "Olmo",
	["J240306"] = "Bruno Fernandes",
	["J241641"] = "Bernardo Silva",
	["S143-13"] = "Ochoa",
	["VLG-02"] = "Maldini",
	["VLG-03"] = "Koeman",
	["VLG-04"] = "Cruyff",
	["VLG-05"] = "Beckham",
	["VLG-06"] = "Zidane",
	["VLG-07"] = "Ronaldinho",
	["VLG-08"] = "Maradona",
	["VLG-09"] = "Henry",
	["VLG-10"] = "Ronaldo Nazario R9",
	["VLG-11"] = "Pelé",
}

local function build(config)
	local list, byId = {}, {}
	local function add(uid, name, role, rating, club, label, slot, edition, former, profile)
		assert(not byId[uid], "Fiche en double " .. uid)
		local entry = table.freeze({
			id = uid,
			name = name,
			role = role,
			rating = rating,
			club = club,
			clubName = label,
			slot = slot,
			edition = edition,
			profile = profile,
			legend = former == true,
			alias = aliases[uid],
		})
		byId[uid] = entry
		table.insert(list, entry)
	end
	for slot = 2, 11 do
		local item = legends[slot]
		add(
			item.uid,
			item.name,
			config.positions(config.LegendFormation)[slot].role,
			item.grade,
			1,
			"Légendes · " .. item.year,
			slot,
			"LG",
			true
		)
	end
	for _, era in { "90", "00" } do
		for i, pos in config.Formations["4-3-3"] do
			local uid = string.format("V%s-%02d", era, i)
			add(uid, retro[uid].name, pos.role, retroSkills[uid].rating, 1, "Onze rétro " .. era, i, era, true)
		end
	end
	for _, id in config.QuickClubIds do
		local club = config.Clubs[id]
		for index, p in ipairs(club.players) do
			add(p.uid, p.name, p.role, p.rating, id, club.name, index, nil, false, p)
		end
		for _, reserve in club.reserves do
			local p = reserve.profile
			add(p.uid, p.name, p.role, p.rating, id, club.name .. " B", reserve.slot, "B", false, p)
		end
	end
	for _, id in config.NationalIds do
		for slot, p in config.Clubs[id].players do
			if not byId[p.uid] then
				assert(p.retired, "Sans club " .. p.uid)
				add(
					p.uid,
					p.name,
					p.role,
					p.rating,
					id,
					"Anciens · " .. config.Clubs[id].name,
					slot,
					nil,
					true,
					p
				)
			end
		end
	end
	local index = { list = table.freeze(list), byId = table.freeze(byId) }
	byConfig[config] = index
	return index
end

function QuickSquad.catalog(config)
	return (byConfig[config] or build(config)).list
end

function QuickSquad.lookup(config, uid)
	return (byConfig[config] or build(config)).byId[uid]
end

function QuickSquad.default(config, club)
	local keys = table.create(config.SquadSize)
	for slot = 1, config.SquadSize do
		keys[slot] = config.Clubs[club].players[slot].uid
	end
	return keys
end

function QuickSquad.validate(config, ids)
	if type(ids) ~= "table" or #ids ~= config.SquadSize then
		return false, "Effectif incomplet"
	end
	local seen = {}
	local byId = (byConfig[config] or build(config)).byId
	for slot = 1, config.SquadSize do
		local uid = ids[slot]
		local player = type(uid) == "string" and #uid <= 24 and byId[uid]
		if not player then
			return false, "Joueur introuvable"
		end
		if seen[uid] then
			return false, "Joueur déjà présent"
		end
		if (player.role == "GB") ~= (config.Clubs[1].players[slot].role == "GB") then
			return false, "Emplacement incompatible avec ce poste"
		end
		seen[uid] = true
	end
	return true
end

-- Never persist extra keys, metadata or a reference to a caller's mutable table.
function QuickSquad.copy(config, ids)
	if QuickSquad.validate(config, ids) then
		return table.move(ids, 1, config.SquadSize, 1, {})
	end
	return nil
end
return table.freeze(QuickSquad)
