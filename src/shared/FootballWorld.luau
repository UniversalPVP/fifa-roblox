local data = require(script.Parent.WorldCatalog)
local names = require(script.Parent.RosterNames)
local bindings = require(script.Parent.PortraitData.Bindings)
local extras = require(script.Parent.RosterData.Extra)
local reserves = require(script.Parent.ReserveData)
local visitors = require(script.Parent.GuestClubs)
local squads = require(script.Parent.GuestSquads)

local function displayName(id, fallback)
	return names[bindings[id] or extras[id]] or fallback
end

local World = {}
local traits = {
	GB = {
		{ "Gardien de ligne", { keeping = 0.055, reactions = 0.08 } },
		{
			"Libéro",
			{ speed = 0.07, passing = 0.11, positioning = 0.055 },
		},
	},
	DC = {
		{ "Stoppeur", { strength = 0.083, defense = 0.065 } },
		{
			"Relanceur",
			{ passing = 0.1, dribble = 0.04, positioning = 0.065 },
		},
	},
	DG = {
		{ "Piston", { speed = 0.07, stamina = 0.065, passing = 0.05 } },
		{
			"Latéral prudent",
			{ defense = 0.085, positioning = 0.08 },
		},
	},
	MDC = {
		{ "Sentinelle", { strength = 0.07, defense = 0.085 } },
		{
			"Organisateur",
			{ passing = 0.085, agility = 0.05, dribble = 0.06 },
		},
	},
	MC = {
		{ "Relayeur", { stamina = 0.08, defense = 0.07, speed = 0.04 } },
		{
			"Créateur",
			{ passing = 0.07, dribble = 0.09, agility = 0.055 },
		},
	},
	AG = {
		{ "Ailier de ligne", { speed = 0.075, passing = 0.08 } },
		{
			"Dribbleur",
			{ balance = 0.085, dribble = 0.095, agility = 0.065 },
		},
	},
	BU = {
		{ "Pivot", { strength = 0.145, power = 0.08, balance = 0.06, speed = -0.045 } },
		{ "Finisseur", { shooting = 0.085, acceleration = 0.08, positioning = 0.05 } },
	},
}
traits.DD, traits.AD = traits.DG, traits.AG

local function identity(club, id, style, venue, rep, ground)
	local t = data.styles[style]
	club.players, club.id, club.stadium, club.venue, club.reputation = {}, id, ground, venue, rep
	club.budget = math.floor(1.6 + (rep / 100) ^ 6 * 186)
	club.style, club.motto, club.talent = club.style or t[1], club.motto or t[2], club.talent or t[3]
	club.shape = { width = t[4], tempo = t[5], press = t[6] }
end
local function kit(name, code, city, primary, trim, away, third)
	local hex = Color3.fromHex
	local color = hex(primary)
	local function contrast(c)
		return if c.R * 0.299 + c.G * 0.587 + c.B * 0.114 > 0.58 then hex("122032") else hex("F2F4EC")
	end
	return {
		name = name,
		code = code,
		city = city,
		roster = {},
		color = color,
		accent = hex(trim),
		awayColor = hex(away),
		awayAccent = contrast(hex(away)),
		thirdColor = hex(third),
		thirdAccent = contrast(hex(third)),
	}
end

local function player(config, club, slot, role, nation, name, profiles, base, keys, skins, hairs, record)
	local id = club.id * 100 + slot
	local r = Random.new(id * 31337)
	local youth = if record then record[4] <= 20 else slot >= 22
	local age = if youth then r:NextInteger(16, 20) else r:NextInteger(20, if role == "GB" then 36 else 33)
	if record then
		age = record[4]
	end
	local form = r:NextInteger(56, 96)
	local trait = traits[role][r:NextInteger(1, 2)]
	local build = if trait[1] == "Pivot" or trait[1] == "Stoppeur"
		then 3
		elseif trait[1] == "Dribbleur" then 2
		else r:NextInteger(1, 3)
	local level = (club.reputation - 76) * 0.0042
		+ r:NextNumber(-0.056, 0.061)
		+ (form - 76) * 0.0015
		- (if youth then 0.125 elseif slot > 16 then 0.083 elseif slot > 11 then 0.045 else 0)
	if record and record[1] == "S137-07" then
		level, trait = 0.118, traits.BU[2]
	end
	local stats = {}
	for _, key in keys do
		local bonus = (profiles[role][key] or 0) + (club.talent[key] or 0) + (trait[2][key] or 0)
		stats[key] = math.clamp(base[key] + bonus + level + r:NextNumber(-0.044, 0.044), 0.04, 0.98)
	end
	local function skill(v)
		return math.clamp(v + r:NextNumber(-0.052, 0.052), 0.05, 0.99)
	end
	stats.shortPass = skill(stats.passing * 0.8 + stats.balance * 0.2)
	stats.longPass = skill(stats.passing + (role == "MDC" and 0.05 or -0.035))
	stats.crossing = skill(
		stats.passing
			+ (if role == "AG" or role == "AD" or role == "DG" or role == "DD" then 0.07 else -0.065)
			+ (club.style == "Couloirs" and 0.065 or 0)
	)
	stats.control = skill(stats.dribble * 0.62 + stats.passing * 0.38)
	stats.jump =
		skill(stats.strength * 0.64 + stats.agility * 0.36 + (if role == "DC" or role == "GB" then 0.07 else 0))
	stats.tackle = skill(stats.defense * 0.78 + stats.strength * 0.22)
	stats.anticipation = skill(stats.positioning * 0.65 + stats.reactions * 0.35)
	stats.interception = skill(stats.defense * 0.68 + stats.anticipation * 0.32)
	stats.diving = skill(stats.keeping * 0.76 + stats.agility * 0.24)
	stats.handling = skill(stats.keeping)
	stats.distribution = skill(stats.passing)
	local sum = 0
	local weights = if role == "GB"
		then { "diving", "handling", "keeping", "reactions", "positioning", "distribution" }
		elseif role == "DC" or role == "MDC" then {
			"tackle",
			"interception",
			"strength",
			"positioning",
			"anticipation",
			"passing",
		}
		elseif role == "BU" then { "shooting", "power", "positioning", "control", "acceleration", "balance" }
		elseif role == "DD" or role == "DG" then {
			"tackle",
			"speed",
			"stamina",
			"interception",
			"crossing",
			"positioning",
		}
		else { "speed", "agility", "control", "passing", "dribble", "stamina" }
	for _, k in weights do
		sum += stats[k]
	end
	local rating = math.round(sum * 100 / #weights)
	local potential = math.min(99, rating + math.floor(math.max(0, 27 - age) * r:NextNumber(0.85, 2.1)))
	local reputation = math.round(rating * 0.7 + club.reputation * 0.3)
	local value = math.max(
		1,
		math.round(
			10 ^ (1 + (rating - 55) / 22)
				* (1 + (potential - rating) * 0.034)
				* math.clamp(1 - (age - 27) * 0.081, 0.32, 1.14)
		)
	)
	local p = {
		uid = if record then record[1] else bindings[id] or extras[id],
		shirtNumber = if record then record[6] else nil,
		playerId = id,
		role = role,
		name = name,
		nation = nation,
		nationality = if record then record[5] else data.countries[nation][2],
		age = age,
		form = form,
		bodyBuild = build,
		archetype = trait[1],
		skin = skins[r:NextInteger(1, #skins)],
		hair = hairs[r:NextInteger(1, #hairs)],
		foot = if role == "DG" or r:NextNumber() < 0.27 then "G" else "D",
		rating = rating,
		potential = potential,
		reputation = reputation,
		value = value,
		stats = table.freeze(stats),
	}
	config.Players[id] = table.freeze(p)
	return p
end
function World.populate(config, bench, profiles, base, keys, skins, hairs)
	local clubs = config.Clubs
	config.Leagues, config.Players, config.LeagueSize, config.ClubCount = {}, {}, 4, #data.clubs
	-- 41–48 are the original international sides. These ids also key saved lineups.
	config.ClubIds, config.NationalIds, config.TeamIds, config.Countries = {}, {}, {}, {}
	for _, row in data.countries do
		table.insert(config.Countries, row[1])
	end
	local words, used, registered, nationalities = {}, {}, {}, {}
	for nation in data.countries do
		local team = if nation <= 8 then 40 + nation else config.ClubCount + nation
		for slot = 1, config.SquadSize do
			local ref = team * 100 + slot
			nationalities[bindings[ref] or extras[ref]] = nation
		end
	end
	for i, set in data.names do
		words[i] = { string.split(set[1], " "), string.split(set[2], " ") }
	end
	for _, club in clubs do
		for _, name in club.roster do
			used[name] = true
		end
	end
	local function unique(nation, id)
		local first, last = table.unpack(words[nation])
		for step = 0, #first * #last - 1 do
			local key = (id * 131 + step * 37) % (#first * #last)
			local name = first[key % #first + 1] .. " " .. last[math.floor(key / #first) + 1]
			if not used[name] then
				used[name] = true
				return name
			end
		end
		error("Lexique épuisé")
	end
	for l, row in data.leagues do
		local country, title, division, start = table.unpack(row)
		local league = {
			name = title,
			country = data.countries[country][1],
			nation = country,
			division = division,
			cup = data.countries[country][6],
			members = {},
		}
		config.Leagues[l] = league
		for i = start, start + config.LeagueSize - 1 do
			local c = data.clubs[if i > 48 then i - 8 else i]
			table.insert(config.ClubIds, i)
			table.insert(config.TeamIds, i)
			local club = clubs[i] or kit(table.unpack(c, 1, 7))
			identity(club, i, c[9], c[10], c[8], c[11])
			club.league, club.country, club.groupName =
				l, league.country, league.country .. "  ·  " .. league.name
			club.nation = country
			clubs[i] = club
			table.insert(league.members, i)
			for slot = 1, config.SquadSize do
				local role = if slot <= 11 then config.Formations["4-3-3"][slot].role else bench[slot - 11]
				local nation = country
				-- Keep the historic draw order for the clubs’ fictional academy players.
				if
					(i - start) ~= slot % config.LeagueSize
					and (slot * 7 + i * 11) % 10 < (if club.reputation > 81 then 5 else 3)
				then
					local size = if i <= 40 then 8 else #data.countries
					nation = (country + (slot * 11 + i * 3) % (size - 1)) % size + 1
				end
				-- Always consume the original draw so that generated players retain their names.
				local ref = i * 100 + slot
				local name = displayName(ref, club.roster[slot] or unique(nation, ref))
				local sourceNation = nationalities[bindings[ref] or extras[ref]] or nation
				local p = player(config, club, slot, role, sourceNation, name, profiles, base, keys, skins, hairs)
				club.players[slot], club.roster[slot] = p, name
				registered[p.uid] = p
			end
		end
	end
	-- Preserve league ids and the participants of saved careers. The quick
	-- selector also includes clubs outside those fixed schedules.
	config.QuickClubIds = table.clone(config.ClubIds)
	config.QuickCountries = table.clone(config.Countries)
	-- Dual registrations omitted by the original 26-player export.
	local additional = {
		[10] = { { "J598577", 7, 23, "ALL" } },
		[12] = { { "J240306", 8, 32, "POR" } },
		[17] = { { "J241641", 8, 32, "POR" } },
		[18] = { { "J293385", 8, 28, "ESP" } },
		[24] = { { "J964087", 14, 20, "ITA" } },
		[56] = { { "J988964", 14, 19, "ITA" }, { "S044-15", 24, 17, "ITA" } },
	}
	for _, id in config.ClubIds do
		local club = clubs[id]
		club.reserves = {}
		local function attach(uid, slot, age, nation)
			local p = table.clone(club.players[slot])
			p.name, p.uid = names[uid] or reserves.name[uid], uid
			if age then
				p.age, p.nationality, p.nation = age, nation, nationalities[uid]
			end
			p.playerId = id * 100 + config.SquadSize + #club.reserves + 1
			registered[uid] = table.freeze(p)
			config.Players[p.playerId] = p
			table.insert(club.reserves, { slot = slot, profile = p })
		end
		for _, uid in reserves.byTeam[id] or {} do
			attach(uid, reserves.slot[uid])
		end
		for _, spec in additional[id] or {} do
			attach(table.unpack(spec))
		end
	end
	for index, row in visitors do
		local id = 144 + index
		local club = kit(table.unpack(row, 1, 7))
		identity(club, id, row[9], row[10], row[8], row[11])
		club.country, club.leagueName, club.sourceId = row[12], row[13], row[14]
		club.exhibitionOnly, club.reserves = true, {}
		club.groupName = club.country .. "  ·  " .. club.leagueName
		if not table.find(config.QuickCountries, club.country) then
			table.insert(config.QuickCountries, club.country)
		end
		club.nation = table.find(config.QuickCountries, club.country)
		clubs[id] = club
		table.insert(config.TeamIds, id)
		table.insert(config.QuickClubIds, id)
		local shirt, occupied = {}, {}
		for _, record in squads[id] do
			if record[6] > 0 then
				shirt[record[6]] = true
			end
		end
		for slot, original in ipairs(squads[id]) do
			local record = original
			if record[6] == 0 then
				record = table.clone(original)
				local spare = 1
				while shirt[spare] do
					spare += 1
				end
				record[6], shirt[spare] = spare, true
			end
			local uid, alias, role = record[1], record[2], record[3]
			local name = names[uid]
				or (if alias ~= "" then alias else unique((id + slot) % #words + 1, id * 100 + slot))
			local p = player(
				config,
				club,
				slot,
				role,
				nationalities[uid] or club.nation,
				name,
				profiles,
				base,
				keys,
				skins,
				hairs,
				record
			)
			assert(not registered[uid], uid)
			registered[uid] = p
			if slot <= config.SquadSize then
				club.players[slot], club.roster[slot] = p, name
			else
				-- Keep the complete roster in the transfer picker even where
				-- several reserves compete for the same position in the B XI.
				local best, score = nil, -1
				for n, source in club.players do
					if not occupied[n] and (source.role == "GB") == (role == "GB") then
						local rank = (if role == source.role then 2 else 0) + (if n <= 11 then 1 else 0)
						if rank > score then
							best, score = n, rank
						end
					end
				end
				if best then
					occupied[best] = true
				end
				table.insert(club.reserves, { slot = best, profile = p })
			end
		end
	end
	-- Keep guest teams together with their domestic clubs. From the starting
	-- club one step back reaches Riyadh without scrolling through 217 others.
	table.sort(config.QuickClubIds, function(a, b)
		if a == b then
			return false
		end
		if a == 145 or b == 145 then
			return b == 145
		end
		local left, right = clubs[a], clubs[b]
		if left.nation ~= right.nation then
			return left.nation < right.nation
		end
		return a < b
	end)
	-- A call-up and the corresponding club player share the same frozen profile.
	for n, row in data.countries do
		local i = if n <= 8 then 40 + n else config.ClubCount + n
		table.insert(config.NationalIds, i)
		table.insert(config.TeamIds, i)
		local c = kit(row[1], row[2], row[1], row[3], row[4], row[5], "20212F")
		identity(c, i, row[8], 4, 90, row[7])
		c.nation = n
		c.reserves = {}
		for _, uid in reserves.byTeam[i] or {} do
			table.insert(c.reserves, { slot = reserves.slot[uid], profile = assert(registered[uid], uid) })
		end
		c.national, c.country, c.groupName, c.budget = true, row[1], "Sélections nationales", 0
		local total = 0
		for slot = 1, config.SquadSize do
			local ref = i * 100 + slot
			local uid = bindings[ref] or extras[ref]
			local best = registered[uid]
			if uid == "S143-13" then
				local record = { uid, names[uid], "GB", 41, "MEX", 13 }
				local retired = table.clone(
					player(config, c, slot, "GB", n, names[uid], profiles, base, keys, skins, hairs, record)
				)
				retired.retired = true
				best = table.freeze(retired)
				config.Players[ref] = best
			end
			assert(best, uid)
			c.players[slot], c.roster[slot] = best, best.name
			if slot <= 11 then
				total += best.rating
			end
		end
		c.reputation = math.round(total / 11)
		clubs[i] = c
	end
end
return World
