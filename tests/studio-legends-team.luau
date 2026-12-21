-- Run in Studio Play (server) alongside studio-exhibition and studio-retro-skills.
local shared = game.ReplicatedStorage.PleinAxe
local Config = require(shared.Config)
local portraits = require(shared.ClubPortraits)
local records = require(shared.LegendYears)
local skills = require(shared.LegendSkills)
local server = game.ServerScriptService
local restarts = require(server:FindFirstChild("Restarts", true))
local lineup = require(server:FindFirstChild("Lineup", true))
local result = { hosts = 0, selected = 0, ratings = {}, stats = 0, layouts = 0 }
local formation = Config.LegendFormation
local function guests(side, host, moves)
	return Config.newTeam(side, host, 1, formation, moves, "LG")
end

for _, id in Config.TeamIds do
	local team = guests("H", id)
	local opponent = guests("A", id)
	local ordinary = Config.newTeam("H", id, 1, "4-3-3")
	local career = Config.newTeam("H", id, 1, "4-3-3", {}, "LG")
	local bench = Config.newBench("H", id, 1, nil, "LG")
	assert(#team == 11 and #bench == Config.SquadSize - 11, "Effectif")
	assert(team[1].keeper and team[1].name == ordinary[1].name, "Gardien")
	assert(
		Config.nextExhibition(id, nil, nil) == "LG" and Config.nextExhibition(id, nil, "LG") ~= "LG",
		"Choix unique"
	)
	local unique = {}
	for i, actor in team do
		assert(career[i].name == ordinary[i].name and not career[i].legendYear, "Carrière")
		if i > 1 then
			local r = assert(records.bySlot[i], "Fiche absente")
			local portrait = assert(portraits.get(actor.portraitId), r.name)
			assert(actor.name == r.name and actor.legendYear == r.year and actor.number == i, "Année")
			assert(actor.name == portrait.name and portrait.uid == r.uid and not unique[r.uid], "Portrait")
			assert(actor.stats ~= opponent[i].stats and actor.stats ~= skills[r.year].stats, "Valeurs partagées")
			assert(actor.base == -opponent[i].base and actor.role == opponent[i].role, "Position")
			unique[r.uid] = true
		end
	end
	for _, reserve in bench do
		assert(not reserve.legendYear and not reserve.retro, "Banc")
	end
	result.hosts += 1
end

local team = guests("H", 1)
local bench = Config.newBench("H", 1, 1, nil, "LG")
local match = {
	half = 1,
	periodStarted = false,
	options = { homeEdition = "LG" },
	team = function()
		return team
	end,
}
local function taker()
	return restarts.assignTaker(match, restarts.new("Kickoff", "H", Vector3.zero, 0, 0), Vector3.zero)
end
for _, record in records.data do
	local actor = team[record.slot]
	local total, count = 0, 0
	for k, value in actor.stats do
		assert(value >= 0 and value <= 1, k)
		if k ~= "keeping" and k ~= "diving" and k ~= "handling" and k ~= "distribution" then
			count += 1
			total += math.round(value * 100)
		end
	end
	assert(count == 21 and actor.ratingCount == count and total == actor.ratingTotal, "Total")
	assert(math.round(total / count) == actor.rating and actor.rating == record.grade, "Moyenne")
	assert(math.round(record.total / 6) == actor.rating, "Fiche")
	result.stats += count
	result.ratings[record.name] = actor.rating
	match.options.openingLegend = record.slot
	assert(taker() == actor, record.name)
	result.selected += 1
end
match.options.openingLegend = 8
match.periodStarted = true
assert(taker() == team[10], "Autres engagements")
match.periodStarted = false
team[8].sentOff = true
assert(taker() == team[10], "Expulsion")
team[8].sentOff = nil
for _, shape in Config.LegendFormations do
	local order = { 1, 2, 3, 4, 5, 6, 8, 7, 9, 10, 11 }
	team = lineup.apply(guests("H", 1), bench, order, {}, shape)
	assert(taker() == team[7] and team[7].name == records.bySlot[8].name, "Permutation")
	for i, actor in team do
		for j = 1, i - 1 do
			assert((actor.base - team[j].base).Magnitude > 5, "Écart")
		end
	end
	result.layouts += 1
end
return game.HttpService:JSONEncode(result)
