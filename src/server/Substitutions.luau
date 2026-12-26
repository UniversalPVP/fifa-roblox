local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Config = require(Shared.Config)
local Arena = require(script.Parent.Arena)

local Substitutions = {}
Substitutions.__index = Substitutions

local stoppages = {
	Kickoff = true,
	GoalKick = true,
	ThrowIn = true,
	Corner = true,
	FreeKick = true,
	Penalty = true,
	Goal = true,
	Halftime = true,
}
local sides = { "H", "A" }

local function lookup(players, id: string)
	for index, player in ipairs(players) do
		if player.id == id then
			return player, index
		end
	end
	return nil, nil
end

local function eligible(outgoing, incoming)
	return outgoing and incoming and not outgoing.sentOff and outgoing.keeper == incoming.keeper
end

function Substitutions.new(homeBench, awayBench)
	return setmetatable({
		H = { bench = homeBench, pending = {}, used = 0 },
		A = { bench = awayBench, pending = {}, used = 0 },
	}, Substitutions)
end

function Substitutions:request(match, outId: string, inId: string, side: string?): boolean
	local teamSide = side or "H"
	local teamState = self[teamSide]
	if
		match.phase ~= "Paused"
		or not teamState
		or teamState.used + #teamState.pending >= Config.SubstitutionLimit
	then
		return false
	end
	local outgoing = lookup(match:team(teamSide), outId)
	local incoming = lookup(teamState.bench, inId)
	if outgoing == match.playerCareerActor or not eligible(outgoing, incoming) then
		return false
	end
	for _, pair in teamState.pending do
		if pair.outId == outId or pair.inId == inId then
			return false
		end
	end
	table.insert(teamState.pending, { outId = outId, inId = inId })
	return true
end

function Substitutions:cancel(match, outId: string, side: string?): boolean
	local teamState = self[side or "H"]
	if match.phase ~= "Paused" or not teamState then
		return false
	end
	for index, pair in teamState.pending do
		if pair.outId == outId then
			table.remove(teamState.pending, index)
			return true
		end
	end
	return false
end

local function enter(match, team, teamIndex: number, actorIndex: number, outgoing, incoming, keepVisual: boolean?)
	incoming.index = teamIndex
	incoming.role, incoming.base = outgoing.role, outgoing.base
	incoming.pos, incoming.face = outgoing.pos, outgoing.face
	incoming.vel, incoming.intent = Vector3.zero, Vector3.zero
	incoming.cards = 0
	incoming.matchPace = outgoing.matchPace
	incoming.launchId = match.launchId
	incoming.visual = Arena.spawnFootballer(match.arena, incoming)
	local selected = match.selected == outgoing
	Arena.pose(incoming.visual, incoming.pos, incoming.face, 0, match.time)
	team[teamIndex], match.actors[actorIndex] = incoming, incoming
	if selected then
		match:select(incoming, 0.65)
	end
	if match.ball.owner == outgoing then
		match.ball.owner = incoming
	end
	if match.restart and match.restart.taker == outgoing then
		match.restart.taker = incoming
	end
	if not keepVisual then
		outgoing.visual.model:Destroy()
	end
end

function Substitutions:atStoppage(match, keepVisual: boolean?)
	if not stoppages[match.phase] then
		return 0, nil
	end
	local count = 0
	local changes = if keepVisual then {} else nil
	for _, side in sides do
		local teamState = self[side]
		local team = match:team(side)
		for _, pair in teamState.pending do
			local outgoing, teamIndex = lookup(team, pair.outId)
			local incoming, benchIndex = lookup(teamState.bench, pair.inId)
			if outgoing == match.playerCareerActor or not eligible(outgoing, incoming) then
				continue
			end
			local actorIndex = table.find(match.actors, outgoing)
			if actorIndex then
				enter(match, team, teamIndex, actorIndex, outgoing, incoming, keepVisual)
				if changes then
					table.insert(changes, { outgoing = outgoing, incoming = incoming })
				end
				table.remove(teamState.bench, benchIndex)
				teamState.used += 1
				count += 1
			end
		end
		table.clear(teamState.pending)
	end
	return count, changes
end

local function describe(players)
	local result = {}
	for _, player in players do
		if not player.sentOff then
			table.insert(result, {
				id = player.id,
				name = player.name,
				number = player.shirtNumber or player.number,
				role = player.role,
				stamina = player.stamina,
				keeper = player.keeper,
			})
		end
	end
	return result
end

function Substitutions:snapshot(match, side: string?)
	local teamSide = side or "H"
	local teamState = self[teamSide]
	local pending = {}
	for index, pair in teamState.pending do
		pending[index] = table.clone(pair)
	end
	return {
		remaining = Config.SubstitutionLimit - teamState.used - #pending,
		active = describe(match:team(teamSide)),
		bench = describe(teamState.bench),
		pending = pending,
	}
end

return Substitutions
