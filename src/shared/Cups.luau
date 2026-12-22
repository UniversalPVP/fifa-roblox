-- Brackets last for the host session. Only the server advances a round.
local Config = require(script.Parent.Config)
local Cups = {}
function Cups.new(home, kind)
	local club = Config.Clubs[home]
	if
		not club
		or (club.exhibitionOnly and kind ~= 2)
		or (if club.national then kind ~= 3 else kind ~= 1 and kind ~= 2)
	then
		return nil
	end
	local entrants = { home }
	local name
	if kind == 1 then
		name = Config.Leagues[club.league].cup
		for _, i in Config.ClubIds do
			if i ~= home and Config.Clubs[i].country == club.country then
				table.insert(entrants, i)
			end
		end
	elseif kind == 2 then
		name = "Trophée interclubs"
		for _, league in Config.Leagues do
			if league.division == 1 and league.country ~= club.country then
				local winner = league.members[1]
				for _, id in league.members do
					if Config.Clubs[id].reputation > Config.Clubs[winner].reputation then
						winner = id
					end
				end
				table.insert(entrants, winner)
			end
		end
	else
		name = "Coupe des nations"
		for _, i in Config.NationalIds do
			if i ~= home then
				table.insert(entrants, i)
			end
		end
	end
	-- A guest from a new country replaces one of the 16 seeded sides.
	if #entrants == 17 then
		table.remove(entrants)
	end
	-- Stable draw for the preview and the server; rotate opponents by entrant.
	for _ = 1, home % (#entrants - 1) do
		table.insert(entrants, table.remove(entrants, 2))
	end
	return { home = home, kind = kind, name = name, entrants = entrants, round = 1 }
end
function Cups.view(cup)
	return {
		home = cup.home,
		kind = cup.kind,
		name = cup.name,
		opponent = cup.entrants[2],
		round = cup.round,
		stage = if cup.result
			then cup.result
			elseif #cup.entrants == 16 then "Huitième de finale"
			elseif #cup.entrants == 8 then "Quart de finale"
			elseif #cup.entrants == 4 then "Demi-finale"
			else "Finale",
		finished = cup.result ~= nil,
	}
end
function Cups.advance(cup, won, rng)
	if cup.result then
		return
	end
	local nextRound = { if won then cup.home else cup.entrants[2] }
	for i = 3, #cup.entrants, 2 do
		local a, b = cup.entrants[i], cup.entrants[i + 1]
		local difference = Config.Clubs[a].reputation - Config.Clubs[b].reputation
		table.insert(
			nextRound,
			if rng:NextNumber() < math.clamp(0.5 + difference * 0.011, 0.12, 0.88) then a else b
		)
	end
	cup.entrants = nextRound
	cup.round += 1
	if not won then
		cup.result = "Élimination"
	elseif #nextRound == 1 then
		cup.result = "Trophée remporté"
	end
end
return Cups
