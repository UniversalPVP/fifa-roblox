local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Config = require(Shared.Config)

local Lineup = {}
local instructions = { Balanced = true, Stay = true, Run = true, Mark = true }

function Lineup.apply(team, bench, order, choices, formation: string)
	local byNumber = {}
	for _, player in team do
		byNumber[player.number] = player
	end
	for _, player in bench do
		byNumber[player.number] = player
	end
	if type(order) == "table" and #order == #team then
		local group, listed = {}, {}
		for slot = 1, #team do
			local number = order[slot]
			local actor = if type(number) == "number" and number == number then byNumber[number] else nil
			if not actor or actor.keeper ~= (slot == 1) or listed[number] then
				break
			end
			group[slot], listed[number] = actor, true
		end
		if #group == #team then
			team, bench = group, {}
			for number = 1, Config.SquadSize do
				if not listed[number] then
					table.insert(bench, byNumber[number])
				end
			end
		end
	end
	Config.applyFormation(team, formation)
	for slot, actor in team do
		actor.index, actor.pos = slot, actor.base
	end
	if type(choices) == "table" then
		for number, actor in byNumber do
			local name = choices[tostring(number)]
			if type(name) == "string" and instructions[name] and not actor.keeper then
				actor.instruction = name
			end
		end
	end
	return team, bench
end

return Lineup
