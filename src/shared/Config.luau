local Config = {}
local Design = require(script.Parent.PlayerDesign)

local rgb = Color3.fromRGB

Config.Clubs = {
	{
		name = "Olympique Massilia",
		code = "OM",
		city = "Marseille",
		color = rgb(249, 252, 255),
		accent = rgb(0, 151, 207),
		awayColor = rgb(16, 55, 89),
		awayAccent = rgb(106, 203, 251),
		thirdColor = rgb(244, 190, 99),
		thirdAccent = rgb(17, 43, 69),
		motto = "Le jeu entre les lignes",
		style = "Technique",
		talent = { passing = 0.07, dribble = 0.045 },
		roster = {
			"Maël Ternoy",
			"Nils Ravelin",
			"Sami Kerval",
			"Eliott Sombreuil",
			"Yanis Tolmar",
			"Naël Corven",
			"Aymen Rocherac",
			"Ilan Dumes",
			"Lucas Seranne",
			"Noé Lavène",
			"Ismaël Dorviel",
			"Jules Harmel",
			"Tiago Renac",
			"Rayan Ménor",
			"Adem Lioran",
			"Côme Valdaine",
		},
	},
	{
		name = "Racing Lensois",
		code = "RCL",
		city = "Lens",
		color = rgb(255, 207, 33),
		accent = rgb(203, 25, 43),
		awayColor = rgb(26, 34, 46),
		awayAccent = rgb(255, 205, 38),
		thirdColor = rgb(248, 246, 241),
		thirdAccent = rgb(198, 23, 48),
		motto = "Le bloc, puis la brèche",
		style = "Impact",
		talent = { strength = 0.065, defense = 0.045, power = 0.035 },
		roster = {
			"Abel Rohac",
			"Esteban Varmont",
			"Milan Castelin",
			"Dario Marnet",
			"Amin Ferrac",
			"Dylan Laroque",
			"Téo Valeir",
			"Omar Darnac",
			"Ruben Marlot",
			"Kenzo Armant",
			"Eden Sorec",
			"Marin Chevro",
			"Riad Belcourt",
			"Gabin Pradel",
			"Rafael Solères",
			"Sandro Vellerac",
		},
	},
	{
		name = "Lille Métropole",
		code = "LIL",
		city = "Lille",
		color = rgb(217, 29, 55),
		accent = rgb(21, 36, 68),
		awayColor = rgb(245, 249, 252),
		awayAccent = rgb(218, 21, 48),
		thirdColor = rgb(23, 46, 85),
		thirdAccent = rgb(240, 247, 253),
		motto = "Toujours un appel d’avance",
		style = "Vitesse",
		talent = { speed = 0.065, acceleration = 0.055, stamina = 0.027 },
		roster = {
			"Siméon Veyrac",
			"Anton Kortel",
			"Hugo Dével",
			"Idris Keroun",
			"Ezra Calor",
			"Enzo Norois",
			"Isaac Vernier",
			"Yassine Molène",
			"Luan Kersac",
			"Célian Torvel",
			"Sofiane Taldec",
			"Mathis Laour",
			"Aksel Delmaste",
			"Sohan Riouan",
			"Matéo Sorlen",
			"Léon Cressane",
		},
	},
	{
		name = "Paris Saint-Gervais",
		code = "PSG",
		city = "Paris",
		color = rgb(16, 33, 70),
		accent = rgb(230, 38, 66),
		awayColor = rgb(249, 247, 241),
		awayAccent = rgb(211, 14, 59),
		thirdColor = rgb(137, 115, 177),
		thirdAccent = rgb(246, 244, 239),
		motto = "Le retour par le jeu",
		style = "Placement",
		talent = { positioning = 0.07, reactions = 0.045, shooting = 0.035 },
		roster = {
			"Elio Orvan",
			"Noam Parvès",
			"Louka Valès",
			"Malik Castelune",
			"Milo Cordas",
			"Ilyes Benrane",
			"Victor Auradet",
			"Enis Solvane",
			"Alban Meyrial",
			"Aloïs Roudan",
			"Sacha Elvan",
			"Ibrahim Ladour",
			"Nino Valquin",
			"Paco Aubrias",
			"Livio Mirapel",
			"Elyas Vassol",
		},
	},
}

local function slot(role: string, x: number, z: number)
	return { role = role, x = x, z = z }
end

local function fourBack()
	return {
		slot("GB", -97, 0),
		slot("DG", -56, -43),
		slot("DC", -65, -16),
		slot("DC", -65, 16),
		slot("DD", -56, 43),
	}
end

local function extend(line, further)
	for _, entry in ipairs(further) do
		table.insert(line, entry)
	end
	return line
end

Config.FormationOrder = { "4-3-3", "4-4-2", "4-2-3-1", "3-5-2", "5-3-2" }
Config.Formations = {
	["4-3-3"] = extend(fourBack(), {
		slot("MDC", -31, 0),
		slot("MC", -16, -24),
		slot("MC", -16, 24),
		slot("AG", 12, -48),
		slot("BU", 28, 0),
		slot("AD", 12, 48),
	}),
	["4-4-2"] = extend(fourBack(), {
		slot("MC", -27, -17),
		slot("MC", -27, 17),
		slot("MD", -15, 47),
		slot("MG", -15, -47),
		slot("BU", 23, -15),
		slot("BU", 23, 15),
	}),
	["4-2-3-1"] = extend(fourBack(), {
		slot("MDC", -36, -19),
		slot("MDC", -36, 19),
		slot("MOC", 4, 0),
		slot("AG", 4, -44),
		slot("BU", 28, 0),
		slot("AD", 4, 44),
	}),
	["3-5-2"] = {
		slot("GB", -97, 0),
		slot("DC", -58, -28),
		slot("DC", -66, 0),
		slot("DC", -58, 28),
		slot("MD", -16, 49),
		slot("MDC", -29, 0),
		slot("MC", -12, -19),
		slot("MC", -12, 19),
		slot("MG", -16, -49),
		slot("BU", 24, -16),
		slot("BU", 24, 16),
	},
	["5-3-2"] = {
		slot("GB", -97, 0),
		slot("DG", -49, -47),
		slot("DC", -64, -22),
		slot("DC", -68, 0),
		slot("DC", -64, 22),
		slot("DD", -49, 47),
		slot("MC", -21, -25),
		slot("MDC", -29, 0),
		slot("MC", -21, 25),
		slot("BU", 23, -17),
		slot("BU", 23, 17),
	},
}

local benchRoles = { "GB", "DC", "MC", "AD", "BU", "DG", "DD", "MDC", "AG", "BU", "GB", "DC", "MC", "AD", "BU" }
Config.SquadSize = #Config.Formations["4-3-3"] + #benchRoles
Config.SubstitutionLimit = 5

local defaultStats = {
	speed = 0.68,
	acceleration = 0.68,
	stamina = 0.73,
	strength = 0.65,
	agility = 0.67,
	balance = 0.68,
	passing = 0.67,
	shooting = 0.59,
	power = 0.67,
	dribble = 0.65,
	defense = 0.63,
	reactions = 0.69,
	positioning = 0.71,
	keeping = 0.13,
}
local profiles = {
	GB = { speed = -0.07, reactions = 0.13, keeping = 0.67, strength = 0.05, shooting = -0.12 },
	DC = { strength = 0.13, defense = 0.13, positioning = 0.08, agility = -0.04, shooting = -0.08 },
	DG = { speed = 0.07, stamina = 0.1, defense = 0.07 },
	DD = { speed = 0.07, stamina = 0.1, defense = 0.07 },
	MDC = { defense = 0.085, positioning = 0.085, passing = 0.1, balance = 0.04 },
	MC = { passing = 0.12, stamina = 0.072, balance = 0.055 },
	AG = { speed = 0.12, acceleration = 0.12, agility = 0.1, dribble = 0.11, defense = -0.07 },
	AD = { speed = 0.12, acceleration = 0.12, agility = 0.1, dribble = 0.11, defense = -0.07 },
	BU = { shooting = 0.18, power = 0.095, positioning = 0.08, defense = -0.11 },
}
local statKeys = {
	"speed",
	"acceleration",
	"stamina",
	"strength",
	"agility",
	"balance",
	"passing",
	"shooting",
	"power",
	"dribble",
	"defense",
	"reactions",
	"positioning",
	"keeping",
}
local skinTones = {
	rgb(226, 179, 143),
	rgb(175, 118, 79),
	rgb(115, 73, 52),
	rgb(239, 194, 165),
	rgb(92, 56, 42),
	rgb(201, 143, 101),
	rgb(140, 91, 59),
	rgb(219, 167, 127),
}
local hairTones = {
	rgb(38, 29, 32),
	rgb(55, 37, 27),
	rgb(23, 21, 29),
	rgb(163, 106, 52),
	rgb(229, 176, 89),
	rgb(90, 50, 37),
	rgb(61, 43, 41),
}

local World = require(script.Parent.FootballWorld)
World.populate(Config, benchRoles, profiles, defaultStats, statKeys, skinTones, hairTones)

-- Preserve the private offline gallery's optional override. Standard builds
-- use the same portrait names for club, country and second-team players.
if script.Parent:FindFirstChild("LocalNames") and game.GameId == 0 and game:GetService("RunService"):IsStudio() then
	Config.LocalPortraitNames = require(script.Parent.RosterNames)
end

Config.RoleNames = table.freeze({
	GB = "Gardien",
	DC = "Défenseur central",
	DG = "Latéral gauche",
	DD = "Latéral droit",
	MDC = "Milieu défensif",
	MC = "Milieu axial",
	MG = "Milieu gauche",
	MD = "Milieu droit",
	MOC = "Milieu offensif",
	AG = "Ailier gauche",
	AD = "Ailier droit",
	BU = "Avant-centre",
})

function Config.isClub(id)
	return type(id) == "number" and id % 1 == 0 and Config.Clubs[id] ~= nil and not Config.Clubs[id].national and not Config.Clubs[id].exhibitionOnly
end
function Config.cycleTeam(id, step, clubsOnly, quick)
	local ids = if quick then Config.QuickClubIds elseif clubsOnly then Config.ClubIds else Config.TeamIds
	return ids[((table.find(ids, id) or 1) - 1 + step) % #ids + 1]
end
-- Country and division are independent of the order of the saved club ids.
function Config.browseLeague(id, delta, switchDivision, quick)
	local club = Config.Clubs[id]
	if quick and not switchDivision then
		local target = (club.nation - 1 + delta) % #Config.QuickCountries + 1
		local division = if club.league then Config.Leagues[club.league].division else 1
		local fallback
		for _, other in Config.QuickClubIds do
			local candidate = Config.Clubs[other]
			if candidate.nation == target then
				fallback = fallback or other
				if candidate.league and Config.Leagues[candidate.league].division == division then return other end
			end
		end
		if target == Config.Clubs[145].nation then return 145 end
		return fallback or id
	end
	local current = Config.Leagues[club.league]
	local nation = (club.nation - 1 + delta) % #Config.Countries + 1
	local division = if switchDivision and current
		then 3 - current.division
		elseif current then current.division
		else 1
	for _, league in Config.Leagues do
		if league.nation == nation and league.division == division then
			return league.members[1]
		end
	end
	return id
end
-- B squads share the same directory as the picker. The two retro
-- elevens bring their own profiles. Never accept a player ID from the client.
local QuickSquad = require(script.Parent.QuickSquad)
local retro = require(script.Parent.RetroPortraits)
local retroSkills = require(script.Parent.RetroSkills)
local legends = require(script.Parent.LegendYears).bySlot
local legendSkills = require(script.Parent.LegendSkills)
-- Two specialist defenders, four across midfield, a ten and three forwards.
-- This shape belongs to the exhibition, outside persistent club tactics.
Config.LegendFormation = "2-4-1-3"
Config.LegendFormations = table.clone(Config.FormationOrder)
table.insert(Config.LegendFormations, 1, Config.LegendFormation)
local legendsShape = {
	slot("GB", -97, 0),
	slot("DC", -64, -21), slot("DC", -64, 21),
	slot("MC", -24, 15), slot("MD", -23, 49),
	slot("MC", -24, -15), slot("MG", -23, -49),
	slot("MOC", 2, 0),
	slot("AG", 18, -43), slot("BU", 28, 0), slot("AD", 18, 43),
}

function Config.positions(formation)
	return if formation == Config.LegendFormation then legendsShape
		else Config.Formations[formation] or Config.Formations["4-3-3"]
end
local alternate = {}
for club, team in Config.Clubs do
	local slots = {}
	for _, reserve in team.reserves or {} do
		if reserve.slot then
			slots[reserve.slot] = reserve.profile
		end
	end
	alternate[club] = if next(slots) then slots else nil
end

function Config.reserveCount(club)
	local n = 0
	for _ in alternate[club] or {} do
		n += 1
	end
	return n
end

function Config.exhibition(club, requested)
	if requested == "B" and alternate[club] then return "B" end
	if requested == "90" or requested == "00" or requested == "LG" then return requested end
	return nil
end

function Config.nextExhibition(club, current, other, hasCustom)
	local order = if hasCustom then {"A", "QS", "LG", "B", "90", "00"} else {"A", "LG", "B", "90", "00"}
	local first = table.find(order, current) or 1
	for step = 1, #order do
		local item = order[(first - 1 + step) % #order + 1]
		if item == "A" then return nil end
		if item == "QS" then return item end
		if (item == "B" or item ~= other) and Config.exhibition(club, item) then return item end
	end
	return nil
end

function Config.editionName(club, edition)
	if edition == "QS" then return "Mon équipe" end
	if edition == "B" then return "Équipe B  ·  " .. Config.reserveCount(club) end
	if edition == "LG" then return "Légendes" end
	if edition == "90" then return "Onze rétro 90" end
	if edition == "00" then return "Onze rétro 00" end
	return "Équipe A"
end

function Config.player(club, number, moves)
	local source = if moves then moves[tostring(club * 100 + number)] else nil
	return Config.Clubs[source or club].players[number]
end

-- Market prices in tenths of a million. No cash farming by swapping twice.
function Config.fee(a, b)
	return math.max(0, b.value - a.value) + math.max(1, math.round(b.value * 0.035))
end

function Config.passRating(actor, kind, distance)
	local stats = actor.stats
	local skill = if actor.keeper
		then stats.distribution
		elseif kind == "cross" then stats.crossing
		elseif kind == "lob" or distance > 42 then stats.longPass
		else stats.shortPass
	return (skill or stats.passing) * 0.75 + stats.passing * 0.25
end

function Config.applyFormation(team, formation: string, attackDirection: number?)
	local positions = Config.positions(formation)
	for index, actor in ipairs(team) do
		local entry = positions[index]
		if entry then
			local direction = attackDirection or (actor.side == "H" and 1 or -1)
			actor.role = entry.role
			actor.base = Vector3.new(entry.x * direction, 0, entry.z * direction)
		end
	end
end

function Config.kitColors(club, kit, keeper)
	if keeper then
		local colors = if club.code == Config.Clubs[4].code
			then { rgb(26, 108, 91), rgb(106, 188, 94), rgb(187, 58, 51) }
			else { rgb(136, 182, 59), rgb(204, 89, 143), rgb(241, 133, 44) }
		return colors[kit] or colors[1], rgb(237, 247, 232)
	end
	if kit == 3 then
		return club.thirdColor, club.thirdAccent
	end
	if kit == 2 then
		return club.awayColor, club.awayAccent
	end
	return club.color, club.accent
end

function Config.awayKit(home, kit, away, preferred)
	local color = Config.kitColors(Config.Clubs[home], kit, false)
	local best, score = preferred, -1
	for i = 1, 3 do
		local c = Config.kitColors(Config.Clubs[away], i, false)
		local distance = (color.R - c.R) ^ 2 + (color.G - c.G) ^ 2 + (color.B - c.B) ^ 2
		if i == preferred and distance > 0.32 then
			return i
		end
		if distance > score then
			best, score = i, distance
		end
	end
	return best
end

local function newFootballer(side: string, clubIndex: number, kit: number, index: number, role: string, moves, edition, ids)
	local club = Config.Clubs[clubIndex] or Config.Clubs[1]
	local pick = if edition == "QS" and ids and not moves then QuickSquad.lookup(Config, ids[index]) else nil
	local choice = if pick then pick.edition elseif not moves then Config.exhibition(club.id, edition) else nil
	local sourceSlot = if pick then pick.slot else index
	local p = if pick and pick.profile then pick.profile
		elseif choice == "B" and alternate[club.id][index] then alternate[club.id][index]
		else Config.player(club.id, index, moves)
	local legend = if choice == "LG" then legends[sourceSlot] else nil
	local extraId = if legend then legend.uid
		elseif (choice == "90" or choice == "00") and sourceSlot <= 11 then string.format("V%s-%02d", choice, sourceSlot)
		else nil
	local classic = extraId and retro[extraId]
	local skills = if legend then legendSkills[legend.year] elseif classic then retroSkills[extraId] else p
	local guest = legend or classic
	local extraName = if legend then legend.name elseif classic then classic.name else nil
	local keeper = role == "GB"
	local color, accent = Config.kitColors(club, kit, keeper)
	return {
		id = string.format("%s%02d", side, index),
		side = side,
		index = index,
		name = extraName or p.name,
		playerId = p.playerId,
		-- A shirt number is cosmetic. Tactics and saves always index the 26 slots.
		portraitId = extraId or (if pick or choice == "B" or club.exhibitionOnly then p.uid
			elseif club.national then clubIndex * 100 + index else p.playerId),
		shirtNumber = if pick or guest then nil
			elseif club.exhibitionOnly then p.shirtNumber
			elseif clubIndex == 137 and index == 9 then 7
			elseif clubIndex == 137 and index == 7 then 9
			else nil,
		age = skills.age,
		nationality = if legend then legend.country elseif classic then classic.nation else p.nationality,
		bodyBuild = p.bodyBuild,
		archetype = skills.archetype,
		form = skills.form,
		rating = skills.rating,
		ratingTotal = if guest then skills.ratingTotal else nil,
		ratingCount = if guest then skills.ratingCount else nil,
		retro = if guest then choice else nil,
		legendYear = if legend then legend.year else nil,
		potential = if guest then skills.rating else p.potential,
		reputation = if guest then skills.rating else p.reputation,
		value = if guest then 0 else p.value,
		number = index,
		clubIndex = clubIndex,
		keeper = keeper,
		kit = kit,
		color = color,
		accent = accent,
		skin = p.skin,
		hair = p.hair,
		role = role,
		preferredRole = if pick then pick.role elseif guest then role else p.role,
		foot = skills.foot,
		vel = Vector3.zero,
		face = Vector3.new(side == "H" and 1 or -1, 0, 0),
		intent = Vector3.zero,
		stamina = 1,
		stats = table.clone(skills.stats),
	}
end

function Config.newTeam(side: string, clubIndex: number, kit: number, formation: string, moves, edition, ids)
	local squad = {}
	for index, entry in ipairs(Config.Formations["4-3-3"]) do
		local role = if edition == "LG" and not moves then legendsShape[index].role else entry.role
		squad[index] = newFootballer(side, clubIndex, kit, index, role, moves, edition, ids)
	end
	Config.applyFormation(squad, formation)
	for _, actor in ipairs(squad) do
		actor.pos = actor.base
	end
	return squad
end

function Config.newBench(side: string, clubIndex: number, kit: number, moves, edition, ids)
	local bench = {}
	local startingSize = #Config.Formations["4-3-3"]
	for index, role in ipairs(benchRoles) do
		bench[index] = newFootballer(side, clubIndex, kit, index + startingSize, role, moves, edition, ids)
	end
	return bench
end

local careerBoosts = {
	speed = "pace",
	acceleration = "pace",
	shooting = "shooting",
	passing = "passing",
	dribble = "dribble",
	defense = "defense",
}

function Config.customizeCareerPlayer(team, bench, profile)
	local actor
	for _, player in team do
		if player.role == profile.position then
			actor = player
			break
		end
		if player.role == "BU" then
			actor = actor or player
		end
	end
	if not actor then
		return nil
	end
	local number = profile.number
	if type(number) == "number" and number >= 1 and number <= 99 and number % 1 == 0 then
		for _, squad in { team, bench } do
			for _, other in squad do
				if other ~= actor and other.number == number then
					other.number = actor.number
				end
			end
		end
		actor.number = number
	end
	actor.name = profile.name or actor.name
	actor.portraitId = nil
	if profile.foot == "G" or profile.foot == "D" then
		actor.foot = profile.foot
	end
	actor.skin = profile.skin or actor.skin
	actor.hair = profile.hair or actor.hair
	actor.hairStyle = profile.hairStyle
	actor.bodyBuild = profile.bodyBuild
	local design = Design.decode(profile.design)
	actor.equipment = profile.equipment
	actor.design = if design then profile.design else nil
	local boosts = profile.boosts
	if type(boosts) == "table" then
		for stat, category in careerBoosts do
			local boost = boosts[category]
			if type(boost) == "number" and boost >= 0 and boost < math.huge then
				actor.stats[stat] = math.clamp(actor.stats[stat] + boost, 0.04, 0.98)
			end
		end
	end
	if design then
		Design.apply(actor.stats, design, profile.bodyBuild)
	end
	return actor
end

return Config
