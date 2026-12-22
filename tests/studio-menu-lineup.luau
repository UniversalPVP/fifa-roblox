-- Studio Play client, with Match rapide open. Only synthetic lineup copies
-- change here. Never mutate the user's active team or saved order.
local client = game.Players.LocalPlayer.PlayerScripts.PleinAxeClient
local config = require(game.ReplicatedStorage.PleinAxe.Config)
local lineup = require(client.MenuLineup)
local counts = { teams = 0, editions = 0, changes = 0 }
local function check(id, edition)
	local eleven = config.newTeam("H", id, 1, "4-3-3", nil, edition)
	local roster, order = {}, {}
	for slot, actor in eleven do
		roster[actor.number] = actor
		order[slot] = actor.number
	end
	local function trio()
		local a, b, c = lineup(roster, order)
		assert(a ~= b and b ~= c and a ~= c, "Trois joueurs distincts attendus")
		for _, player in { a, b, c } do
			assert(
				not player.keeper and table.find(order, player.number) <= 11 and roster[player.number] == player,
				"Titulaire de champ attendu"
			)
		end
		return a
	end
	local lead = trio()
	assert(lead == trio(), "Instabilité au rafraîchissement")
	if edition then
		counts.editions += 1
		return
	end
	if id == 1 then
		assert(lead.number == 8, "Vedette de Marseille")
	elseif id == 4 then
		assert(lead.number == 9, "Vedette de Paris")
	end
	counts.teams += 1
	local substitute = config.newBench("H", id, 1)[1]
	roster[substitute.number] = substitute
	local slot = table.find(order, lead.number)
	order[slot], order[12] = substitute.number, lead.number
	assert(trio() ~= lead, "Le remplaçant est encore en vedette")
	counts.changes += 1
end
for id in config.Clubs do
	check(id)
	check(id, "LG")
	for _, edition in { "B", "00", "90" } do
		if config.exhibition(id, edition) == edition then
			check(id, edition)
		end
	end
	if id % 6 == 0 then
		task.wait()
	end
end
assert(counts.teams == 234 and counts.changes == 234, "Contrôle incomplet des clubs et sélections")
return game.HttpService:JSONEncode(counts)
