local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.PleinAxe.Config)

local ManagerCareer = {}
local version = 1
local clubCount = Config.LeagueSize
local function member(club, slot)
	return Config.Leagues[Config.Clubs[club].league].members[slot]
end
local roundsPerLeg = clubCount - 1
local totalRounds = roundsPerLeg * 2
local maxScore = 199
local maxSeason = 1000000
local historyLimit = 12
local seedLimit = 2147483646
local fixtures = {}
local strength = {}

local function integer(value, minimum, maximum): boolean
	return type(value) == "number" and value >= minimum and value <= maximum and value % 1 == 0
end

local function quality(club, moves)
	local attack, defense = 0, 0
	local roster = Config.newTeam("H", club, 1, "4-3-3", moves)
	for _, player in roster do
		local stats = player.stats
		attack += (stats.shooting + stats.passing + stats.dribble) / 3
		defense += if player.keeper then stats.keeping else (stats.defense + stats.positioning) / 2
	end
	return { attack = attack / #roster, defense = defense / #roster }
end
do
	local clubs = {}
	for club = 1, Config.ClubCount do
		if club <= clubCount then
			clubs[club] = club
		end
		strength[club] = quality(club)
	end
	for round = 1, roundsPerLeg do
		local first, second = {}, {}
		for slot = 1, clubCount / 2 do
			local home, away = clubs[slot], clubs[clubCount + 1 - slot]
			if (round + slot) % 2 == 1 then
				home, away = away, home
			end
			first[slot], second[slot] = { home = home, away = away }, { home = away, away = home }
		end
		fixtures[round], fixtures[round + roundsPerLeg] = first, second
		table.insert(clubs, 2, table.remove(clubs))
	end
end

local function fixtureFor(career, round: number, slot: number)
	local pair = fixtures[round][slot]
	local fixture = { home = member(career.club, pair.home), away = member(career.club, pair.away) }
	local item = {
		id = string.format("%d:%d:%d", career.season, round, slot),
		round = round,
		home = fixture.home,
		away = fixture.away,
	}
	if fixture.home == career.club or fixture.away == career.club then
		item.clubAtHome = fixture.home == career.club
		item.opponent = if item.clubAtHome then fixture.away else fixture.home
	end
	return item
end

local function randomFor(career, round: number, slot: number)
	local seed = (career.seed + career.season * 40103 + round * 521 + slot * 1013) % seedLimit + 1
	return Random.new(seed)
end

local function simulatedGoals(random, attack: number, defense: number, home: boolean): number
	local expected = math.clamp(1.25 + (attack - defense) * 2.2 + (if home then 0.30 else 0), 0.5, 2.65)
	local threshold = math.exp(-expected)
	local roll = random:NextNumber()
	local score = 0
	while roll > threshold do
		score += 1
		roll *= random:NextNumber()
	end
	return score
end

local function simulate(career, fixture, slot: number): (number, number)
	local random = randomFor(career, fixture.round, slot)
	local ratings = career.ratings or {}
	local home, away =
		ratings[fixture.home] or strength[fixture.home], ratings[fixture.away] or strength[fixture.away]
	return simulatedGoals(random, home.attack, away.defense, true),
		simulatedGoals(random, away.attack, home.defense, false)
end

local function addResult(club, goals: number, conceded: number)
	club.played += 1
	club.goalsFor += goals
	club.goalsAgainst += conceded
	club.difference = club.goalsFor - club.goalsAgainst
	if goals > conceded then
		club.wins += 1
		club.points += 3
	elseif goals == conceded then
		club.draws += 1
		club.points += 1
	else
		club.losses += 1
	end
end

local function copyRows(rows)
	local copy = {}
	for index, row in rows do
		copy[index] = table.clone(row)
	end
	return copy
end

local function savedScores(raw, round: number, club: number)
	if type(raw) ~= "table" then
		return nil
	end
	local scores = {}
	for slot, fixture in fixtures[round] do
		local score = raw[tostring(slot)]
		if member(club, fixture.home) ~= club and member(club, fixture.away) ~= club then
			if
				type(score) ~= "table"
				or not integer(score.home, 0, maxScore)
				or not integer(score.away, 0, maxScore)
			then
				return nil
			end
			scores[tostring(slot)] = { home = score.home, away = score.away }
		end
	end
	return scores
end

function ManagerCareer.new(club: number, seed: number?)
	if not integer(club, 1, Config.ClubCount) or (seed ~= nil and not integer(seed, 1, seedLimit)) then
		return nil
	end
	return {
		club = club,
		seed = seed or Random.new():NextInteger(1, seedLimit),
		season = 1,
		results = {},
		history = {},
		deals = {},
		moves = {},
		ratings = {},
		budget = Config.Clubs[club].budget * 10,
	}
end

-- Store only validated exchanges. No prices or stats accepted from the client.
local function exchange(career, target, slot)
	if
		not integer(target, 1, Config.ClubCount)
		or target == career.club
		or not integer(slot, 1, Config.SquadSize)
		or #career.deals >= 128
	then
		return false
	end
	local own = career.club
	local a = Config.player(own, slot, career.moves)
	local b = Config.player(target, slot, career.moves)
	local fee = Config.fee(a, b)
	if fee > career.budget or a.role ~= b.role then
		return false
	end
	career.budget -= fee
	career.moves[tostring(own * 100 + slot)] = math.floor(b.playerId / 100)
	career.moves[tostring(target * 100 + slot)] = math.floor(a.playerId / 100)
	table.insert(career.deals, { target = target, slot = slot })
	return true
end
function ManagerCareer.trade(career, target, slot, revision)
	if revision ~= #career.deals then
		return nil
	end
	local copy = table.clone(career)
	copy.moves, copy.deals, copy.ratings =
		table.clone(career.moves), table.clone(career.deals), table.clone(career.ratings)
	if not exchange(copy, target, slot) then
		return nil
	end
	copy.ratings[career.club] = quality(career.club, copy.moves)
	copy.ratings[target] = quality(target, copy.moves)
	return copy
end

function ManagerCareer.load(raw)
	if
		type(raw) ~= "table"
		or raw.version ~= version
		or not integer(raw.club, 1, Config.ClubCount)
		or not integer(raw.seed, 1, seedLimit)
		or not integer(raw.season, 1, maxSeason)
		or type(raw.results) ~= "table"
		or type(raw.history) ~= "table"
		or #raw.results > totalRounds
		or #raw.history ~= math.min(raw.season - 1, historyLimit)
	then
		return nil
	end
	local career = ManagerCareer.new(raw.club, raw.seed)
	career.season = raw.season
	if raw.deals ~= nil then
		if type(raw.deals) ~= "table" or #raw.deals > 128 then
			return nil
		end
		for i = 1, #raw.deals do
			local deal = raw.deals[i]
			if type(deal) ~= "table" or not exchange(career, deal.target, deal.slot) then
				return nil
			end
			career.ratings[deal.target] = true
		end
		career.ratings[career.club] = true
		for team in career.ratings do
			career.ratings[team] = quality(team, career.moves)
		end
	end
	for index, result in raw.results do
		if
			not integer(index, 1, #raw.results)
			or type(result) ~= "table"
			or not integer(result.goals, 0, maxScore)
			or not integer(result.conceded, 0, maxScore)
			or type(result.played) ~= "boolean"
		then
			return nil
		end
		local otherScores = savedScores(result.otherScores, index, raw.club)
		if not otherScores then
			return nil
		end
		career.results[index] =
			{ goals = result.goals, conceded = result.conceded, played = result.played, otherScores = otherScores }
	end
	for index = 1, #raw.results do
		if not career.results[index] then
			return nil
		end
	end
	for index = 1, #raw.history do
		local row = raw.history[index]
		if
			type(row) ~= "table"
			or row.season ~= raw.season - #raw.history + index - 1
			or not integer(row.champion, 1, Config.ClubCount)
			or Config.Clubs[row.champion].league ~= Config.Clubs[raw.club].league
			or not integer(row.position, 1, clubCount)
			or (row.champion == raw.club) ~= (row.position == 1)
		then
			return nil
		end
		career.history[index] = { season = row.season, champion = row.champion, position = row.position }
	end
	return career
end

function ManagerCareer.serialize(career)
	local results = copyRows(career.results)
	for _, result in results do
		result.otherScores = copyRows(result.otherScores)
	end
	return {
		version = version,
		deals = copyRows(career.deals),
		club = career.club,
		seed = career.seed,
		season = career.season,
		results = results,
		history = copyRows(career.history),
	}
end

function ManagerCareer.nextFixture(career)
	local round = #career.results + 1
	if round > totalRounds then
		return nil
	end
	for slot in fixtures[round] do
		local fixture = fixtureFor(career, round, slot)
		if fixture.opponent then
			return fixture, slot
		end
	end
	return nil
end

function ManagerCareer.advance(career, fixtureId: string?, clubGoals: number?, opponentGoals: number?)
	local fixture, slot = ManagerCareer.nextFixture(career)
	if not fixture then
		return nil
	end
	if fixtureId == nil and clubGoals == nil and opponentGoals == nil then
		local home, away = simulate(career, fixture, slot)
		clubGoals, opponentGoals =
			if fixture.clubAtHome then home else away, if fixture.clubAtHome then away else home
	elseif
		fixtureId ~= fixture.id
		or not integer(clubGoals, 0, maxScore)
		or not integer(opponentGoals, 0, maxScore)
	then
		return nil
	end
	local nextCareer = table.clone(career)
	nextCareer.results = table.clone(career.results)
	local otherScores = {}
	for otherSlot in fixtures[fixture.round] do
		if otherSlot ~= slot then
			local other = fixtureFor(career, fixture.round, otherSlot)
			local home, away = simulate(career, other, otherSlot)
			otherScores[tostring(otherSlot)] = { home = home, away = away }
		end
	end
	table.insert(
		nextCareer.results,
		{ goals = clubGoals, conceded = opponentGoals, played = fixtureId ~= nil, otherScores = otherScores }
	)
	return nextCareer
end

function ManagerCareer.snapshot(career)
	local standings, byClub = {}, {}
	for i = 1, clubCount do
		local club = member(career.club, i)
		standings[i] = {
			club = club,
			played = 0,
			wins = 0,
			draws = 0,
			losses = 0,
			goalsFor = 0,
			goalsAgainst = 0,
			difference = 0,
			points = 0,
		}
		byClub[club] = standings[i]
	end
	local calendar = {}
	local lastResult
	for round, roundFixtures in fixtures do
		local result = career.results[round]
		for slot in roundFixtures do
			local fixture = fixtureFor(career, round, slot)
			if result then
				local homeGoals, awayGoals
				if fixture.opponent then
					homeGoals = if fixture.clubAtHome then result.goals else result.conceded
					awayGoals = if fixture.clubAtHome then result.conceded else result.goals
					fixture.played = result.played
					lastResult = fixture
				else
					local score = result.otherScores[tostring(slot)]
					homeGoals, awayGoals = score.home, score.away
					fixture.played = false
				end
				fixture.homeGoals, fixture.awayGoals = homeGoals, awayGoals
				addResult(byClub[fixture.home], homeGoals, awayGoals)
				addResult(byClub[fixture.away], awayGoals, homeGoals)
			end
			table.insert(calendar, fixture)
		end
	end
	table.sort(standings, function(a, b)
		if a.points ~= b.points then
			return a.points > b.points
		elseif a.difference ~= b.difference then
			return a.difference > b.difference
		elseif a.goalsFor ~= b.goalsFor then
			return a.goalsFor > b.goalsFor
		end
		return a.club < b.club
	end)
	local position
	for index, entry in standings do
		entry.position = index
		if entry.club == career.club then
			position = index
		end
	end
	local nextFixture = ManagerCareer.nextFixture(career)
	return {
		club = career.club,
		season = career.season,
		budget = career.budget,
		moves = table.clone(career.moves),
		revision = #career.deals,
		round = math.min(#career.results + 1, totalRounds),
		totalRounds = totalRounds,
		complete = nextFixture == nil,
		objectiveRank = 2,
		position = position,
		next = nextFixture,
		standings = standings,
		fixtures = calendar,
		lastResult = lastResult,
		history = copyRows(career.history),
	}
end

function ManagerCareer.newSeason(career)
	if #career.results < totalRounds or career.season == maxSeason then
		return nil
	end
	local tableAtFinish = ManagerCareer.snapshot(career)
	local history = table.clone(career.history)
	if #history >= historyLimit then
		table.remove(history, 1)
	end
	table.insert(
		history,
		{ season = career.season, champion = tableAtFinish.standings[1].club, position = tableAtFinish.position }
	)
	local nextSeason = table.clone(career)
	nextSeason.season, nextSeason.results, nextSeason.history = career.season + 1, {}, history
	return nextSeason
end

return table.freeze(ManagerCareer)
