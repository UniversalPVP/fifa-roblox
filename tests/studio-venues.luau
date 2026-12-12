-- Play Solo, server. Exercise actual calendars without writing a profile.
local shared = game.ReplicatedStorage.PleinAxe
local server = game.ServerScriptService.PleinAxeServer
local V = require(shared.Venues)
local Identity = require(shared.PlayerIdentity)
local Manager = require(server.ManagerCareer)
local Player = require(server.PlayerCareer)
local clubs = #require(shared.Config).Clubs
local rounds = (clubs - 1) * 2
local m = Manager.new(1, 421)
local identity = Identity.defaults(1)
identity.name = "Alex Rives"
local p = Player.new(identity)
local report = {}
local expected = { "1,1,2,2,3,4", "2,2,3,3,3,4", "2,3,3,3,4,4", "3,3,3,4,4,4" }
for season = 1, 4 do
	local sequence = {}
	for day = 1, rounds do
		local a, b = Manager.nextFixture(m), Player.nextFixture(p)
		assert(a.round == day and b.round == day, "Journée absente")
		local ground = V.career(m.season, a.round, clubs)
		assert(ground == V.career(p.schedule.season, b.round, clubs), "Stades différents")
		assert(ground >= (sequence[day - 1] or 1) and ground <= 4, "Régression de palier")
		table.insert(sequence, ground)
		m = assert(Manager.advance(m, a.id, 2, 1), "Résultat manager")
		p = assert(Player.finish(p, b.id, { 2, 1 }, {}), "Résultat joueur")
		m = assert(Manager.load(Manager.serialize(m)), "Sauvegarde manager")
		p = assert(Player.load(Player.serialize(p)), "Sauvegarde joueur")
	end
	assert(
		sequence[1] == ({ 1, 2, 2, 3 })[season] and sequence[rounds] == 4 and table.find(sequence, 3),
		"Dernière journée"
	)
	table.insert(report, table.concat(sequence, ","))
	if rounds == 6 then
		assert(report[season] == expected[season], "Progression des enceintes")
	end
	if season < 4 then
		m = assert(Manager.newSeason(m), "Saison manager")
		p = assert(Player.newSeason(p), "Saison joueur")
	end
end
local index = 0
for _, target in { 2, 3, 1, 4, 2 } do
	local id, nextIndex = V.quick("Match", false, 0, index)
	assert(id == target, "Rotation")
	index = nextIndex
end
for _, bad in { -1, 1.5, 5, math.huge, "3", false, {}, 0 / 0 } do
	assert(V.quick("Match", false, bad, 0) == 2, "Choix invalide")
end
for id = 1, 4 do
	assert(V.quick("Match", false, id, 1) == id, "Stade explicite")
	assert(V.quick("Academy", true, id, 0) == 5, "Exercice")
	assert(V.quick("FreeArena", false, id, 0) == 5, "Arène libre")
end
assert(V.quick("Match", true, 0, 1) == 4, "Coupe")
return report
