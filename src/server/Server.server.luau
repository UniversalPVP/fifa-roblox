local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Config = require(Shared.Config)
local Catalog = require(Shared.AcademyCatalog)
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Arena = require(script.Parent.Arena)
local Match = require(script.Parent.Match)
local Profiles = require(script.Parent.Profiles)
local ManagerCareer = require(script.Parent.ManagerCareer)
local Net = Shared:WaitForChild("Net")
local Command, State, Profile = Net.Command, Net.State, Net.Profile

Players.CharacterAutoLoads = false

local arena = Arena.build()
local match = Match.new(arena)
local host, budgets = nil, {}
local pendingMove
local careerMatch
local accumulator, snapshotTime, renderTime = 0, 0, 0
local MatchTune = Constants.Match

local tactics = { Balanced = true, Attack = true, Defend = true }
local actionNames = {
	pass = true,
	through = true,
	cross = true,
	shoot = true,
	finesse = true,
	lob = true,
	tackle = true,
	slide = true,
	switch = true,
	press = true,
	keeper = true,
	call = true,
	feint = true,
	clear = true,
}
local function number(value, fallback: number, lower: number, upper: number): number
	return if Math.finite(value) then math.clamp(value, lower, upper) else fallback
end

local function level(value, fallback: number, maximum: number): number
	return math.round(number(value, fallback, 1, maximum))
end

local function homePlayerId(value): boolean
	return type(value) == "string" and #value == 3 and string.match(value, "^H%d%d$") ~= nil
end

local function canMove(): boolean
	return (match.phase == "Playing" and (not match.academy or match.academy.phase == "Active"))
		or (match.phase == "Shootout" and match.shootout.side == "A")
end

local function applyPendingMove(now: number)
	if not pendingMove then
		return
	end
	local budget = budgets[host]
	if not budget or not canMove() then
		pendingMove = nil
		return
	end
	if now - budget.move < 1 / Constants.Player.MaxInputHz then
		return
	end
	local data = pendingMove
	pendingMove = nil
	budget.move = now
	match.input = Math.limit(Math.point(number(data.x, 0, -1, 1), number(data.z, 0, -1, 1)), 1)
	match.inputAt, match.sprint, match.protect = match.time, data.sprint == true, data.protect == true
end

local function options(data, existing)
	local home = level(data.home, existing.homeClub, #Config.Clubs)
	local away = level(data.away, existing.awayClub, #Config.Clubs)
	local homeKit, awayKit = level(data.homeKit, existing.homeKit, 2), level(data.awayKit, existing.awayKit, 2)
	if home == away and homeKit == awayKit then
		awayKit = 3 - homeKit
	end
	local duration = data.duration
	if duration ~= 1 and duration ~= 2 and duration ~= 4 and duration ~= 6 then
		duration = existing.duration
	end
	local mode, drill = "Match", nil
	if data.mode == "FreeArena" or data.mode == "Training" then
		mode, drill = "FreeArena", Catalog.FreeId
	elseif data.mode == "Academy" and type(data.drill) == "string" and Catalog.ById[data.drill] then
		mode, drill = "Academy", data.drill
	end
	return {
		home = home,
		away = away,
		homeKit = homeKit,
		awayKit = awayKit,
		duration = duration,
		difficulty = level(data.difficulty, existing.difficulty, 3),
		formation = if type(data.formation) == "string" and Config.Formations[data.formation]
			then data.formation
			else existing.formation,
		tactic = if type(data.tactic) == "string" and tactics[data.tactic]
			then data.tactic
			else existing.homeTactic,
		width = level(data.width, existing.width, 3),
		depth = level(data.depth, existing.depth, 3),
		press = level(data.press, existing.press, 3),
		mode = mode,
		drill = drill,
		lineup = data.lineup,
		instructions = data.instructions,
		overtime = data.overtime == true,
		presentation = mode == "Match",
	}
end

local function sendState(player)
	local data = match:snapshot()
	local function to(user)
		local current = table.clone(data)
		current.isHost = user == host
		local budget = budgets[user]
		if not budget then
			return
		end
		local profile = Profiles.get(user.UserId)
		if budget.profileLoaded and budget.persistence ~= profile.persistence then
			budget.persistence = profile.persistence
			Profile:FireClient(user, "Status", profile.persistence)
		end
		if data.phase == "Menu" then
			current.records, current.matchRecords = profile.academy, profile.matches
			current.careerRevision = profile.careerRevision or 0
			current.careerStatus = profile.preferenceStatus
			if player or budget.careerRevision ~= current.careerRevision then
				budget.careerRevision = current.careerRevision
				current.career = profile.careerSnapshot
			end
		elseif not current.isHost and data.restart then
			current.restart = table.clone(data.restart)
			current.restart.canTake = false
		end
		current.careerMatch = careerMatch ~= nil
		State:FireClient(user, current)
	end
	if player then
		to(player)
	else
		for _, user in Players:GetPlayers() do
			to(user)
		end
	end
end

local function considerPlayer(player)
	local profile = Profiles.join(player.UserId)
	if not host then
		host = player
		match.academyRecords, match.matchRecords = profile.academy, profile.matches
	end
	budgets[player] = {
		move = -math.huge,
		action = -math.huge,
		control = -math.huge,
		squad = -math.huge,
		ready = -math.huge,
		profileRead = -math.huge,
		profileWrite = os.clock(),
		profileCredit = 20,
	}
end

for _, player in Players:GetPlayers() do
	considerPlayer(player)
end
Players.PlayerAdded:Connect(considerPlayer)
Players.PlayerRemoving:Connect(function(player)
	budgets[player] = nil
	task.spawn(Profiles.release, player.UserId)
	if player == host then
		pendingMove = nil
		careerMatch = nil
		host = nil
		for _, candidate in Players:GetPlayers() do
			if candidate ~= player then
				host = candidate
				local profile = Profiles.get(candidate.UserId)
				match.academyRecords, match.matchRecords = profile.academy, profile.matches
				break
			end
		end
		match:menu()
	end
end)

local function careerCommand(player, verb, data)
	local profile = Profiles.get(player.UserId)
	if profile.preferenceStatus ~= "ready" or match.phase ~= "Menu" then
		return
	end
	local career = profile.career
	if verb == "CareerNew" and not career then
		Profiles.updateCareer(player.UserId, ManagerCareer.new(data.club))
	elseif career then
		if verb == "CareerSim" then
			Profiles.updateCareer(player.UserId, ManagerCareer.advance(career))
		elseif verb == "CareerSeason" then
			Profiles.updateCareer(player.UserId, ManagerCareer.newSeason(career))
		elseif verb == "CareerPlay" then
			local fixture = ManagerCareer.nextFixture(career)
			if not fixture then
				return
			end
			local team = table.clone(profile.preferences.team)
			local plan = team.plans[tostring(career.club)]
			team.lineup, team.instructions =
				if plan then plan.lineup else nil, if plan then plan.instructions else nil
			team.home, team.away, team.overtime = career.club, fixture.opponent, false
			careerMatch = { userId = player.UserId, fixture = fixture.id, career = career }
			match:start(options(team, match))
		end
	end
end

Profile.OnServerEvent:Connect(function(player, verb, payload)
	local budget = budgets[player]
	if not budget then
		return
	end
	local now = os.clock()
	if verb == "Read" then
		if now - budget.profileRead < 0.4 then
			return
		end
		budget.profileRead = now
		local profile = Profiles.get(player.UserId)
		if profile.preferenceStatus ~= "loading" then
			budget.profileLoaded = profile.preferenceStatus == "ready"
			budget.persistence = profile.persistence
			Profile:FireClient(player, "Load", profile.persistence, profile.preferences)
		end
	elseif verb == "Write" and budget.profileLoaded and type(payload) == "table" then
		budget.profileCredit = math.min(20, budget.profileCredit + (now - budget.profileWrite) * 10)
		budget.profileWrite = now
		if budget.profileCredit >= 1 then
			budget.profileCredit -= 1
			Profiles.updatePreferences(player.UserId, payload)
		end
	end
end)

Command.OnServerEvent:Connect(function(player, verb, payload)
	if type(verb) ~= "string" or #verb > 12 then
		return
	end
	local budget = budgets[player]
	if not budget then
		return
	end
	local now = os.clock()
	if verb == "Ready" then
		if now - budget.ready > 0.3 then
			budget.ready = now
			sendState(player)
		end
		return
	end
	if player ~= host then
		return
	end
	local data = if type(payload) == "table" then payload else {}
	if verb == "Move" then
		if canMove() then
			-- A release can arrive in the same frame as the preceding movement packet.
			pendingMove = data
			applyPendingMove(now)
		end
		return
	end
	if verb == "Action" then
		if now - budget.action < 0.085 or type(data.name) ~= "string" or not actionNames[data.name] then
			return
		end
		budget.action = now
		local direction = Math.unit(Math.point(number(data.x, 0, -1, 1), number(data.z, 0, -1, 1)))
		match:action(data.name, number(data.power, 0.4, 0, 1), direction, level(data.assist, 2, 3))
		return
	end
	if verb == "Substitute" or verb == "CancelSub" then
		if
			match.phase ~= "Paused"
			or match.shootout
			or match.academy
			or now - budget.squad < 0.18
			or not homePlayerId(data.outId)
			or (verb == "Substitute" and not homePlayerId(data.inId))
		then
			return
		end
		budget.squad = now
		if verb == "Substitute" then
			match.substitutions:request(match, data.outId, data.inId)
		else
			match.substitutions:cancel(match, data.outId)
		end
		sendState(player)
		return
	end
	if now - budget.control < 0.13 then
		return
	end
	budget.control = now
	local previousPhase = match.phase
	if verb == "Start" and (match.phase == "Menu" or match.phase == "Fulltime") then
		careerMatch = nil
		match:start(options(data, match))
	elseif verb == "CareerNew" or verb == "CareerPlay" or verb == "CareerSim" or verb == "CareerSeason" then
		careerCommand(player, verb, data)
	elseif verb == "RetryDrill" and match.academy then
		match:start(match.options)
	elseif verb == "Pause" then
		match:pause()
	elseif verb == "Resume" then
		match:resume()
	elseif verb == "Tactics" and match.phase == "Paused" and not match.shootout and not match.academy then
		match:applyTactics(options(data, match))
	elseif verb == "Menu" then
		careerMatch = nil
		match:menu()
	end
	if match.phase ~= previousPhase or verb == "RetryDrill" then
		pendingMove = nil
	end
	sendState()
end)

RunService.Heartbeat:Connect(function(frameTime)
	applyPendingMove(os.clock())
	accumulator = math.min(accumulator + frameTime, 0.14)
	while accumulator >= MatchTune.Step do
		accumulator -= MatchTune.Step
		match:step(MatchTune.Step)
	end
	if careerMatch and not careerMatch.recorded and match.phase == "Fulltime" then
		careerMatch.recorded = true
		local profile = Profiles.get(careerMatch.userId)
		if profile.career == careerMatch.career then
			local result =
				ManagerCareer.advance(profile.career, careerMatch.fixture, match.score[1], match.score[2])
			Profiles.updateCareer(careerMatch.userId, result)
		end
	end
	local drill = match.academy
	if host and drill and drill.phase == "Completed" and not drill.savedRecord then
		drill.savedRecord = true
		task.spawn(Profiles.save, host.UserId)
	end
	renderTime += frameTime
	if renderTime >= 1 / 30 and match.phase ~= "Menu" and match.phase ~= "Paused" then
		renderTime %= 1 / 30
		match:render()
	end
	snapshotTime += frameTime
	if snapshotTime >= MatchTune.SnapshotInterval then
		snapshotTime %= MatchTune.SnapshotInterval
		sendState()
	end
end)

game:BindToClose(Profiles.flushAll)
