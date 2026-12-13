-- Studio, serveur. Vérifie les prix du plus petit club de la division et le passage à la saison suivante.
local c = require(game.ReplicatedStorage.PleinAxe.Config)
local m = require(game.ServerScriptService.PleinAxeServer.ManagerCareer)
local career = m.new(8, 203)
local bad, good = 0, 0
for _, id in c.ClubIds do
	if id ~= 8 then
		for n = 1, 26 do
			local price = c.fee(c.player(8, n), c.player(id, n))
			local exchanged = m.trade(career, id, n, 0)
			if price > career.budget then
				assert(exchanged == nil, "Dépassement du budget")
				bad += 1
			else
				assert(exchanged and exchanged.budget == career.budget - price, "Échange")
				good += 1
			end
		end
	end
end
local second = m.trade(career, 40, 22, 0)
for _ = 1, 6 do
	second = m.advance(second)
end
second = m.load(m.serialize(m.newSeason(second)))
assert(c.player(8, 22, second.moves).playerId == 4022, "Persistance sur deux saisons")
local ballot = require(game.ReplicatedStorage.PleinAxe.Cups)
local rng = Random.new(94)
local champions = 0
for id = 1, #c.Clubs do
	local draw = ballot.new(id, if c.Clubs[id].national then 3 else 2)
	for _ = 1, 4 do
		ballot.advance(draw, true, rng)
	end
	local before = draw.round
	ballot.advance(draw, false, rng)
	assert(draw.round == before and draw.result == "Trophée remporté", "Double résultat")
	champions += 1
end
return { rejected = bad, approved = good, season = second.season, champions = champions }
