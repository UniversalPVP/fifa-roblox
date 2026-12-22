-- Run in Studio, Server DataModel. No live profile writes.
local shared = game.ReplicatedStorage.PleinAxe
local server = game.ServerScriptService.PleinAxeServer
local C = require(shared.Config)
local Cups = require(shared.Cups)
local Manager = require(server.ManagerCareer)
local Identity = require(shared.PlayerIdentity)
local Career = require(server.PlayerCareer)
local Lineup = require(server.Lineup)
local Footballers = require(server.Footballers)
local Ball = require(server.Ball)
local Portraits = require(shared.ClubPortraits)
local Aliases = require(shared.RosterNames)
local function check(value, message)
	if not value then
		error(message or "Échec de validation du catalogue", 2)
	end
	return value
end
local count, selected, draws, rounds, academy, foreign = 0, 0, 0, 0, 0, 0
local names, codes, grounds = {}, {}, {}
local slow, fast, soft, hard
check(C.ClubCount == 128 and #C.Clubs == 234 and #C.QuickClubIds == 218 and #C.Leagues == 32 and #C.ClubIds == 128 and #C.NationalIds == 16)
local skills = {
	"speed",
	"acceleration",
	"shooting",
	"power",
	"shortPass",
	"longPass",
	"crossing",
	"dribble",
	"agility",
	"balance",
	"control",
	"stamina",
	"strength",
	"jump",
	"positioning",
	"anticipation",
	"interception",
	"tackle",
	"reactions",
	"diving",
	"handling",
	"distribution",
}
for id, club in C.Clubs do
	check(not codes[club.code] and not grounds[club.stadium] and club.id == id and #club.players == 26, club.name)
	codes[club.code], grounds[club.stadium] = true, true
	for n, p in club.players do
		check(p.potential >= p.rating and p.age >= 16 and p.value > 0)
		for _, key in skills do
			check(p.stats[key] > 0 and p.stats[key] <= 1, key)
		end
		if club.national then
			local origin = C.Players[p.playerId]
			check(origin and p.nation == club.nation and p == origin and p.stats == origin.stats)
			for key, value in origin do
				check(key == "name" or p[key] == value, key)
			end
			local uid = Portraits.key(id * 100 + n)
			check(p.name == (Aliases[uid] or origin.name), "Nom en sélection")
			selected += 1
		else
			check(not names[p.name] and C.Players[id * 100 + n] == p, p.name)
			names[p.name] = true
			if n >= 22 and not club.exhibitionOnly then
				check(p.age <= 20)
				academy += 1
			end
			if p.nation ~= club.nation then
				foreign += 1
			end
			count += 1
		end
	end
	local xi = C.newTeam("H", id, 1, "4-3-3")
	local bench = C.newBench("H", id, 1)
	local squad = Lineup.apply(xi, bench, { 22, 2, 3, 4, 5, 6, 7, 8, 9, 26, 11 }, nil, "4-3-3")
	check(squad[1].keeper and squad[10].playerId == club.players[26].playerId)
	for _, a in xi do
		if a.keeper then
			continue
		end
		if not slow or slow.stats.speed > a.stats.speed then
			slow = a
		end
		if not fast or fast.stats.speed < a.stats.speed then
			fast = a
		end
		if not soft or soft.stats.power > a.stats.power then
			soft = a
		end
		if not hard or hard.stats.power < a.stats.power then
			hard = a
		end
	end
	for _, kind in if club.national then { 3 } elseif club.exhibitionOnly then { 2 } else { 1, 2 } do
		local cup = check(Cups.new(id, kind))
		local seen = {}
		for _, opponent in cup.entrants do
			check(not seen[opponent])
			seen[opponent] = true
			if kind == 1 then
				check(C.Clubs[opponent].country == club.country)
			end
		end
		local rng = Random.new(id)
		while not cup.result do
			local view = Cups.view(cup)
			check(view.opponent and view.opponent ~= id)
			Cups.advance(cup, true, rng)
			rounds += 1
		end
		check(cup.result == "Trophée remporté")
		local loss = Cups.new(id, kind)
		Cups.advance(loss, false, rng)
		check(Cups.view(loss).stage == "Élimination")
		draws += 1
	end
	if club.national or club.exhibitionOnly then
		check(not Manager.new(id))
		continue
	end
	local m = check(Manager.new(id, 8401))
	local raw = Manager.serialize(m)
	raw.deals = nil
	m = check(Manager.load(raw))
	local draft = Identity.defaults(id)
	draft.name = "Luc Rivel"
	local pro = Career.new(check(Identity.validate(draft)))
	for _ = 1, 6 do
		local nextMatch = Manager.nextFixture(m)
		check(
			C.Clubs[nextMatch.opponent].league == club.league
				and Career.nextFixture(pro).opponent == nextMatch.opponent
		)
		m = check(Manager.advance(m))
		pro = check(Career.finish(pro, Career.nextFixture(pro).id, { 1, 0 }, { goals = 1, minutes = 90 }))
	end
	local summary = Manager.snapshot(Manager.load(Manager.serialize(m)))
	check(summary.complete and #summary.standings == 4)
	for _, entry in summary.standings do
		check(entry.played == 6 and C.Clubs[entry.club].league == club.league)
	end
	check(Manager.newSeason(m).season == 2 and Career.load(Career.serialize(pro)).schedule.season == 1)
end
local current = Manager.new(17, 484)
local traded = check(Manager.trade(current, 1, 11, 0))
check(
	not Manager.trade(traded, 1, 11, 0)
		and not Manager.trade(current, 41, 11, 0)
		and not Manager.trade(current, 17, 1, 0)
)
local saved = game.HttpService:JSONDecode(game.HttpService:JSONEncode(Manager.serialize(traded)))
local restored = Manager.load(saved)
check(restored.budget == traded.budget and restored.budget < current.budget)
check(C.newTeam("H", 17, 1, "4-3-3", restored.moves)[11].playerId == 111)
check(C.player(1, 11, restored.moves).playerId == 1711 and C.player(17, 11).playerId == 1711)
local reserve = check(Manager.trade(restored, 8, 26, 1))
check(C.newBench("H", 17, 1, reserve.moves)[15].playerId == 826)
saved.deals[1].slot = -1
check(not Manager.load(saved))
local function run(a)
	a.intent, a.sprint, a.pos = Vector3.xAxis, true, Vector3.zero
	for frame = 1, 60 do
		Footballers.move(a, 1 / 60, frame / 60, true)
	end
	return a.pos.X
end
local function shoot(a)
	local ball = Ball.new()
	ball:reset(Vector3.zero)
	check(ball:kick(a, "shoot", 0.82, Vector3.xAxis, 1))
	return ball.vel.Magnitude
end
local lo, hi, lowPower, highPower = run(slow), run(fast), shoot(soft), shoot(hard)
check(hi > lo and highPower > lowPower)
return {
	players = count,
	nationalSlots = selected,
	foreign = foreign,
	under21 = academy,
	draws = draws,
	rounds = rounds,
	managerSeasons = C.ClubCount,
	playerSeasons = C.ClubCount,
	run = { lo, hi },
	shot = { lowPower, highPower },
	trades = 2,
}
