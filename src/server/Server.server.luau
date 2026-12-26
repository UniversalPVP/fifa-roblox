local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Config = require(Shared.Config)
local QuickSquad = require(Shared.QuickSquad)
local Catalog = require(Shared.AcademyCatalog)
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Arena = require(script.Parent.Arena)
local Match = require(script.Parent.Match)
local MatchScenes = require(script.Parent.MatchScenes)
local Profiles = require(script.Parent.Profiles)
local ManagerCareer = require(script.Parent.ManagerCareer)
local PlayerCareer = require(script.Parent.PlayerCareer)
local PlayerIdentity = require(Shared.PlayerIdentity)
local Net = Shared:WaitForChild("Net")
local Command, State, Profile = Net.Command, Net.State, Net.Profile

Players.CharacterAutoLoads = false

local motion = require(script.Parent.MotionStream).new(Net.Motion)
local arena = Arena.build()
local match = Match.new(arena, true)
local host, budgets = nil, {}
local pendingMove
local Venues = require(Shared.Venues)
local venueId, rotation = 2, 0
local Cups = require(Shared.Cups)
local cup, cupInPlay, cupOutcome, groundClub
local careerMatch
local playerCareerMatch
local accumulator, snapshotTime, renderTime = 0, 0, 0
local MatchTune = Constants.Match

local tactics = { Balanced = true, Attack = true, Defend = true }
local actionNames = {
	intercept = true,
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
	askThrough = true,
	askCross = true,
	askShot = true,
	feint = true,
	celebrate = true,
	clear = true,
}
local function number(value, fallback: number, lower: number, upper: number): number
	return if Math.finite(value) then math.clamp(value, lower, upper) else fallback
end

local function level(value, fallback: number, maximum: number): number
	return math.round(number(value, fallback, 1, maximum))
end

local function sceneId(value): boolean
	return Math.finite(value) and value > 0 and value % 1 == 0
end

local function homePlayerId(value): boolean
	return type(value) == "string" and #value == 3 and string.match(value, "^H%d%d$") ~= nil
end

local function canMove(): boolean
	return (match.phase == "Playing" and (not match.academy or match.academy.phase == "Active"))
		or (match.phase == "Penalty" and match:penaltyDefender() ~= nil)
		or (match.phase == "Shootout" and match.shootout.side == "A")
end

local function applyPendingMove(now: number)
	if not pendingMove then
		return
	end
	local budget = budgets[host]
	if not budget or not canMove() or pendingMove.epoch ~= motion.epoch then
		pendingMove = nil
		return
	end
	if now - budget.move < 1 / Constants.Player.MaxInputHz then
		return
	end
	local data = pendingMove
	pendingMove = nil
	budget.move = now
	if motion.epoch then
		motion.ack = data.seq
	end
	match.input = Math.limit(Math.point(number(data.x, 0, -1, 1), number(data.z, 0, -1, 1)), 1)
	match.inputAt, match.sprint, match.protect = match.time, data.sprint == true, data.protect == true
end

local function options(data, existing)
	local home = level(data.home, existing.homeClub, #Config.Clubs)
	local away = level(data.away, existing.awayClub, #Config.Clubs)
	local homeKit, awayKit = level(data.homeKit, existing.homeKit, 3), level(data.awayKit, existing.awayKit, 3)
	if home == away and homeKit == awayKit then
		awayKit = homeKit % 2 + 1
	end
	local duration = data.duration
	if duration ~= 1 and duration ~= 2 and duration ~= 4 and duration ~= 6 then
		duration = existing.duration
	end
	local mode, drill = "Match", nil
	if data.mode == "FreeArena" or data.mode == "Training" then
		mode, drill = "FreeArena", Catalog.FreeId
	elseif data.mode == "FirstMatch" then
		mode, drill = "Academy", Catalog.IntroId
	elseif data.mode == "Tutorial" then
		mode, drill = "Academy", Catalog.TutorialId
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
			elseif Config.Formations[existing.formation] then existing.formation else "4-3-3",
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
	debug.profilebegin("PleinAxe Snapshot")
	local data = match:snapshot(true)
	data.motionEpoch = motion:sync(match)
	debug.profileend()
	data.venue = venueId
	if data.phase ~= "Menu" then
		data.groundClub = groundClub
	end
	if data.phase == "Fulltime" then
		data.cupOutcome = cupOutcome
	end
	data.sentAt = workspace:GetServerTimeNow()
	local function to(user)
		local current = table.clone(data)
		current.isHost = user == host
		local budget = budgets[user]
		if not budget then
			return
		end
		local profile = Profiles.get(user.UserId)
		if current.isHost and data.phase == "Menu" then
			if cup then
				current.cup = Cups.view(cup)
			end
			current.introPending = profile.introStep < #Catalog.Intro
		end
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
			current.playerCareerRevision = profile.playerCareerRevision or 0
			if player or budget.playerCareerRevision ~= current.playerCareerRevision then
				budget.playerCareerRevision = current.playerCareerRevision
				current.playerCareer = profile.playerCareerSnapshot
			end
		elseif not current.isHost and data.restart then
			current.restart = table.clone(data.restart)
			current.restart.canTake = false
		end
		current.careerMatch = careerMatch ~= nil
		current.isPlayerCareer = playerCareerMatch ~= nil
		if playerCareerMatch and current.isHost and data.phase == "Fulltime" then
			current.playerCareerResult = playerCareerMatch.result
		end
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
		cup, cupInPlay, cupOutcome = nil, nil, nil
		pendingMove = nil
		careerMatch = nil
		playerCareerMatch = nil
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
		if verb == "CareerTrade" then
			local result = ManagerCareer.trade(career, data.target, data.slot, data.revision)
			if result then
				Profiles.updateCareer(player.UserId, result)
			end
		elseif verb == "CareerSim" then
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
			groundClub = fixture.home
			venueId = Config.Clubs[fixture.home].venue
			local setup = options(team, match)
			setup.moves = career.moves
			setup.awayKit = Config.awayKit(setup.home, setup.homeKit, setup.away, setup.awayKit)
			match:start(setup, true, true)
		end
	end
end

local function playerCareerCommand(player, verb, data, budget)
	local profile = Profiles.get(player.UserId)
	local function notify(message)
		Profile:FireClient(player, "PlayerCareerNotice", message)
	end
	if profile.preferenceStatus ~= "ready" or match.phase ~= "Menu" then
		notify("Le profil de carrière est momentanément indisponible.")
		return
	end
	local career = profile.playerCareer
	if verb == "PlayerNew" or verb == "PlayerEdit" then
		local creating = verb == "PlayerNew"
		if creating ~= (career == nil) or budget.playerNamePending then
			return
		end
		local identity = PlayerIdentity.validate(data)
		if not identity or (career and identity.club ~= career.identity.club) then
			notify("Vérifie le nom, le numéro et les options du joueur.")
			return
		end
		local now = os.clock()
		if now < (budget.playerNameAfter or 0) then
			notify("Attends un instant avant de réessayer.")
			return
		end
		budget.playerNamePending = true
		budget.playerNameAfter = now + 1
		local name = PlayerCareer.publicName(identity.name, player.UserId)
		budget.playerNamePending = false
		if
			budgets[player] ~= budget
			or player ~= host
			or match.phase ~= "Menu"
			or profile.playerCareer ~= career
		then
			return
		end
		if not name then
			notify("Ce nom est indisponible. Essaie un autre nom.")
			return
		end
		identity.name = name
		local updated = if creating
			then PlayerCareer.new(identity)
			else PlayerCareer.updateIdentity(career, identity)
		if not Profiles.updatePlayerCareer(player.UserId, updated, name) then
			notify("La modification du profil est indisponible.")
		end
	elseif career then
		if verb == "PlayerTrain" then
			Profiles.updatePlayerCareer(player.UserId, PlayerCareer.upgrade(career, data.stat))
		elseif verb == "PlayerSeason" then
			Profiles.updatePlayerCareer(player.UserId, PlayerCareer.newSeason(career))
		elseif verb == "PlayerPlay" then
			local fixture = PlayerCareer.nextFixture(career)
			if not fixture then
				return
			end
			local team = table.clone(profile.preferences.team)
			team.home, team.away, team.homeKit = career.identity.club, fixture.opponent, 1
			team.formation, team.overtime = "4-3-3", false
			team.lineup, team.instructions = nil, nil
			local setup = options(team, match)
			setup.playerCareer = PlayerCareer.startingPlayer(career, profile.playerCareerName)
			playerCareerMatch = { userId = player.UserId, fixture = fixture.id, career = career }
			groundClub = fixture.home
			venueId = Config.Clubs[fixture.home].venue
			setup.awayKit = Config.awayKit(setup.home, setup.homeKit, setup.away, setup.awayKit)
			match:start(setup, true, true)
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
	if player ~= host or match.nextVisual then
		return
	end
	if verb == "LineupReady" then
		if type(payload) == "table" and sceneId(payload.id) then
			match:lineupReady(payload.id)
		end
		return
	end
	if match.phase == "Preparing" and verb ~= "Menu" then
		return
	end
	if match.phase == "Menu" and Profiles.get(player.UserId).introStep < #Catalog.Intro then
		-- Opening controls when we may enter the pitch, never the checkpoint.
		if verb == "IntroReady" and budget.ready > -math.huge then
			budget.enterPitch = true
		end
		return
	end
	if
		match.academy
		and match.academy.intro
		and (verb == "RetryDrill" or (verb == "Menu" and match.academy.mandatory))
	then
		return
	end
	local data = if type(payload) == "table" then payload else {}
	if verb == "Move" then
		if data.epoch ~= motion.epoch or not canMove() then
			return
		end
		if
			motion.epoch
			and (
				not sceneId(data.seq)
				or data.seq > 4294967295
				or data.seq <= motion.ack
				or (pendingMove and pendingMove.epoch == motion.epoch and data.seq <= pendingMove.seq)
			)
		then
			return
		end
		if Math.finite(data.x) and Math.finite(data.z) then
			-- A release can arrive in the same frame as the preceding movement packet.
			pendingMove = {
				epoch = data.epoch,
				seq = data.seq,
				x = data.x,
				z = data.z,
				sprint = data.sprint == true,
				protect = data.protect == true,
			}
			applyPendingMove(now)
		end
		return
	end
	if verb == "Action" then
		if data.epoch ~= motion.epoch or type(data.name) ~= "string" or not actionNames[data.name] then
			return
		end
		-- Late releases belong to a specific player, phase and possession.
		if
			data.phase ~= match.phase
			or data.actor ~= (match.selected and match.selected.id)
			or (match.phase == "Playing" and data.turn ~= match.ball.controlTurn)
		then
			return
		end
		local cursor = data.cursor
		if cursor ~= nil then
			local field = Constants.Field
			if
				typeof(cursor) ~= "Vector3"
				or not Math.finite(cursor.X)
				or not Math.finite(cursor.Y)
				or not Math.finite(cursor.Z)
				or math.abs(cursor.X) > field.HalfLength + 0.01
				or math.abs(cursor.Z) > field.HalfWidth + 0.01
				or cursor.Y < 0
				or cursor.Y > field.GoalHeight
			then
				return
			end
			if
				cursor.Y > 0
				and (
					data.name ~= "shoot"
					or math.abs(cursor.X - field.HalfLength * match.attackDir("H")) > 0.01
					or math.abs(cursor.Z) > field.GoalHalfWidth
				)
			then
				cursor = Math.planar(cursor)
			end
		end
		-- A change of player must not consume the next tackle or pass.
		if data.name == "switch" then
			if now - (budget.switch or -math.huge) < MatchTune.SwitchCooldown then
				return
			end
			budget.switch = now
		else
			if now - budget.action < 0.085 then
				return
			end
			budget.action = now
		end
		local direction = Math.point(number(data.x, 0, -1, 1), number(data.z, 0, -1, 1))
		local shot = data.name == "shoot" or data.name == "finesse" or data.name == "lob"
		local penalty = shot and (match.phase == "Penalty" or match.phase == "Shootout")
		direction = if penalty then Math.limit(direction, 1) else Math.unit(direction)
		local freeKick = shot and match.restart and match.restart.kind == "FreeKick" and match.phase == "FreeKick"
		local curve = if freeKick and Math.finite(data.curve) then math.clamp(data.curve, -1, 1) else nil
		local style = if freeKick and data.name == "shoot" and data.style == "Drive" then "Drive" else nil
		match:action(
			data.name,
			number(data.power, 0.4, 0, 1),
			direction,
			level(data.assist, 2, 3),
			curve,
			style,
			cursor
		)
		return
	end
	if verb == "Substitute" or verb == "CancelSub" then
		if
			match.phase ~= "Paused"
			or match.shootout
			or match.academy
			or playerCareerMatch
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
	-- A gesture and a subsequent cut are independent. Each scene is
	-- consumed at most once and duplicate requests do not cause broadcasts.
	if verb == "SkipScene" then
		if sceneId(data.id) and match:skipScene(data.id) then
			if match.phase == "Kickoff" then
				match:render()
			end
			sendState()
		end
		return
	end
	if now - budget.control < 0.13 then
		return
	end
	budget.control = now
	local previousPhase = match.phase
	if verb == "Start" and (match.phase == "Menu" or match.phase == "Fulltime") then
		careerMatch = nil
		playerCareerMatch = nil
		local setup = options(data, match)
		cupInPlay, cupOutcome, groundClub = nil, nil, nil
		if setup.mode == "Match" and (data.cupKind == 1 or data.cupKind == 2 or data.cupKind == 3) then
			if not cup or cup.result or cup.home ~= setup.home or cup.kind ~= data.cupKind then
				cup = Cups.new(setup.home, data.cupKind)
			end
			if cup then
				setup.away, setup.overtime = cup.entrants[2], true
				setup.awayKit = Config.awayKit(setup.home, setup.homeKit, setup.away, setup.awayKit)
				cupInPlay = cup
			end
		end
		if setup.mode == "Match" and not cupInPlay then
			setup.homeEdition = Config.exhibition(setup.home, data.homeEdition)
			if data.homeEdition == "QS" then
				setup.quickSquad = QuickSquad.copy(Config, data.quickSquad)
				if not setup.quickSquad then return end
				setup.homeEdition = "QS"
			end
			setup.awayEdition = Config.exhibition(setup.away, data.awayEdition)
			if setup.homeEdition == "LG" then
				if not table.find(Config.FormationOrder, data.formation) then
					setup.formation = Config.LegendFormation
				end
				local n = data.openingLegend
				if type(n) == "number" and n >= 2 and n <= 11 and n % 1 == 0 then
					setup.openingLegend = n
				end
			end
			if setup.homeEdition == setup.awayEdition and setup.homeEdition ~= "B" then
				setup.awayEdition = nil
			end
		end
		venueId, rotation = Venues.quick(setup.mode, setup.overtime, data.venue, rotation)
		if setup.mode == "Match" and (not Math.finite(data.venue) or data.venue == 0) then
			if not cupInPlay or #cup.entrants > 2 then
				groundClub = setup.home
			end
			venueId = if cupInPlay and #cup.entrants == 2 then 4 else Config.Clubs[setup.home].venue
		end
		match:start(setup, true, true)
	elseif
		verb == "CareerNew"
		or verb == "CareerPlay"
		or verb == "CareerSim"
		or verb == "CareerSeason"
		or verb == "CareerTrade"
	then
		careerCommand(player, verb, data)
	elseif
		verb == "PlayerNew"
		or verb == "PlayerEdit"
		or verb == "PlayerPlay"
		or verb == "PlayerTrain"
		or verb == "PlayerSeason"
	then
		playerCareerCommand(player, verb, data, budget)
	elseif verb == "RetryDrill" and match.academy then
		match:start(match.options)
	elseif verb == "SkipReplay" and sceneId(data.id) then
		match:skipReplay(data.id)
	elseif verb == "SkipDecision" and sceneId(data.id) then
		match:skipDecision(data.id)
	elseif verb == "Celebration" and sceneId(data.id) and type(data.emote) == "string" and #data.emote <= 12 then
		match:chooseCelebration(data.id, data.emote)
	elseif verb == "SkipPrep" then
		match:skipPreparation(data.id)
	elseif verb == "Pause" then
		if motion.epoch then
			match:render()
		end
		match:pause()
	elseif verb == "Resume" then
		match:resume()
	elseif
		verb == "Tactics"
		and match.phase == "Paused"
		and not match.shootout
		and not match.academy
		and not playerCareerMatch
	then
		local settings = options(data, match)
		-- The pause menu can still point at an exhibition plan after entering a career.
		if careerMatch then
			settings.formation = match.formation
		elseif match.options and match.options.homeEdition == "LG" and data.formation == Config.LegendFormation then
			settings.formation = Config.LegendFormation
		end
		match:applyTactics(settings)
	elseif verb == "Menu" then
		cupInPlay, cupOutcome = nil, nil
		careerMatch = nil
		playerCareerMatch = nil
		match:menu()
	else
		return
	end
	if match.phase ~= previousPhase or verb == "RetryDrill" then
		pendingMove = nil
	end
	sendState()
end)

local lastSelected, lastOwner, lastPhase, lastStage
local cohort = 0
-- Menu and pause still receive profile changes. Commands and phase changes send immediately.
RunService.Heartbeat:Connect(function(frameTime)
	if host and match.phase == "Menu" and not match.nextVisual then
		local budget = budgets[host]
		if budget and budget.enterPitch and budget.profileRead > -math.huge then
			local profile = Profiles.get(host.UserId)
			if
				profile.introStep < #Catalog.Intro
				and (budget.profileLoaded or profile.preferenceStatus == "unavailable")
			then
				local setup = options({ mode = "FirstMatch", difficulty = 1 }, match)
				budget.enterPitch = nil
				setup.introProgress, setup.mandatory = profile.introStep, true
				venueId, rotation = Venues.quick(setup.mode, false, nil, rotation)
				match:start(setup, true, true)
				pendingMove = nil
				sendState()
			end
		end
	end
	if match.nextVisual then
		-- One rendered actor per heartbeat. Nothing enters the fixed-step
		-- accumulator during staging, including the frame that ends it.
		match:prepareLineups()
		if not match.nextVisual then
			pendingMove = nil
			accumulator, renderTime, snapshotTime = 0, 0, 0
			match:render()
			sendState()
		end
		return
	end
	if match.phase == "Preparing" then
		if match:releaseLineups(os.clock()) then
			pendingMove = nil
			accumulator, renderTime, snapshotTime = 0, 0, 0
			match:render()
			sendState()
		end
		return
	end
	applyPendingMove(os.clock())
	accumulator = math.min(accumulator + frameTime, 0.14)
	local step = MatchTune.Step
	local idle = match.phase == "Menu" or match.phase == "Paused"
	local ticks = math.max(0, math.floor(accumulator / step))
	-- At 60 Hz a tiny variation around the deadline used to alternate duplicate
	-- frames and double steps. Keep the fractional debt and repay genuine stalls.
	if
		frameTime >= step * 0.55
		and frameTime <= step * 1.50
		and accumulator >= step * 0.38
		and accumulator <= step * 1.90
	then
		ticks = 1
	end
	if idle then
		accumulator, ticks = 0, 0
	end
	for _ = 1, ticks do
		accumulator -= MatchTune.Step
		debug.profilebegin("PleinAxe Simulation")
		match:step(MatchTune.Step)
		debug.profileend()
	end
	local intro = match.academy
	if host and intro and intro.intro then
		if intro.mandatory and intro.progress > intro.saved then
			Profiles.checkpoint(host.UserId, intro.progress)
			intro.saved = intro.progress
		end
		if intro.done then
			pendingMove = nil
			match:menu()
			sendState()
		end
	end
	if cupInPlay and match.phase == "Fulltime" then
		local won = if match.shootout then match.shootout.winner == "H" else match.score[1] > match.score[2]
		Cups.advance(cupInPlay, won, Random.new())
		cupOutcome = Cups.view(cupInPlay)
		cupInPlay = nil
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
	if playerCareerMatch and not playerCareerMatch.recorded and match.phase == "Fulltime" then
		playerCareerMatch.recorded = true
		local profile = Profiles.get(playerCareerMatch.userId)
		if profile.playerCareer == playerCareerMatch.career then
			local result = PlayerCareer.finish(
				profile.playerCareer,
				playerCareerMatch.fixture,
				match.score,
				match.playerCareerStats
			)
			if result and Profiles.updatePlayerCareer(playerCareerMatch.userId, result) then
				playerCareerMatch.result =
					{ xp = result.last.xp, objective = result.last.objective, rating = result.last.rating }
			end
		end
	end
	local drill = match.academy
	if host and drill and not drill.tutorial and drill.phase == "Completed" and not drill.savedRecord then
		drill.savedRecord = true
		task.spawn(Profiles.save, host.UserId)
	end
	renderTime += frameTime
	local live = match.phase == "Playing" or match.phase == "Shootout" or match.phase == "Goal"
	local stage = match.scene and MatchScenes.stage(match.scene, match.time)
	local cut = stage ~= lastStage
	lastStage = stage
	local wasStreaming = motion.epoch ~= nil
	if motion:sync(match) then
		debug.profilebegin("PleinAxe Motion")
		motion:update(match, frameTime)
		debug.profileend()
		renderTime = 0
	elseif live and ticks > 0 then
		debug.profilebegin("PleinAxe Active poses")
		cohort = (cohort + 1) % 6
		match:render(if ticks == 1 and lastPhase == match.phase then cohort else nil)
		debug.profileend()
		renderTime = 0
	elseif
		not live
		and (cut or wasStreaming or renderTime >= 1 / 30)
		and match.phase ~= "Menu"
		and match.phase ~= "Paused"
	then
		renderTime %= 1 / 30
		match:render()
	end
	snapshotTime += frameTime
	local changed = lastSelected ~= match.selected or lastOwner ~= match.ball.owner or lastPhase ~= match.phase
	local interval = if idle then MatchTune.IdleSnapshotInterval else MatchTune.SnapshotInterval
	if cut or snapshotTime >= interval or (changed and snapshotTime >= MatchTune.Step) then
		snapshotTime = if changed then 0 else snapshotTime % interval
		lastSelected, lastOwner, lastPhase = match.selected, match.ball.owner, match.phase
		sendState()
	end
end)

game:BindToClose(Profiles.flushAll)
