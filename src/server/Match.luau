local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Config = require(Shared.Config)
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Academy = require(script.Parent.Academy)
local Arena = require(script.Parent.Arena)
local Ball = require(script.Parent.Ball)
local FootballAI = require(script.Parent.FootballAI)
local Passing = require(script.Parent.Passing)
local Footballers = require(script.Parent.Footballers)
local Goalkeeper = require(script.Parent.Goalkeeper)
local Lineup = require(script.Parent.Lineup)
local MatchScenes = require(script.Parent.MatchScenes)
local Officials = require(script.Parent.Officials)
local RefereeReactions = require(script.Parent.RefereeReactions)
local Restarts = require(script.Parent.Restarts)
local RestartLayout = require(script.Parent.RestartLayout)
local Rules = require(script.Parent.Rules)
local Shootout = require(script.Parent.Shootout)
local Penalty = require(script.Parent.Penalty)
local Substitutions = require(script.Parent.Substitutions)

local Field, Tune, Piece = Constants.Field, Constants.Match, Constants.SetPiece
local Skill, Selection, BallTune = Constants.Skill, Constants.Selection, Constants.Ball
local Celebration = Constants.Celebration
local Scenes = Constants.Cinematics
local ReplayTune = Constants.Replay
local RequestTune = Constants.PlayerCareerRequest
local Match = {}
Match.__index = Match

local labels = {
	Kickoff = "Coup d’envoi",
	Goal = "But !",
	Touch = "Touche",
	Corner = "Corner",
	GoalKick = "Six mètres",
	Offside = "Hors-jeu",
	FreeKick = "Coup franc",
	Penalty = "Penalty",
	Halftime = "Mi-temps",
	Fulltime = "Fin du match",
}
local shot = { shoot = true, finesse = true, lob = true }
local pass = { pass = true, through = true, cross = true, throw = true }
local careerCalls = { call = "pass", askThrough = "through", askCross = "cross", askShot = "shoot" }
local celebrations = { "Arms", "Fist", "Jump", "Salute" }
local noOffside = { Touch = true, Corner = true, GoalKick = true }
local replayPriority = { Chance = 1, Save = 2, Post = 3, Foul = 4, Goal = 5 }
local kickoffPause = Tune.KickoffPause

local function newStats()
	return {
		shots = { 0, 0 },
		passes = { 0, 0 },
		possession = { 0, 0 },
		fouls = { 0, 0 },
		saves = { 0, 0 },
		interceptions = { 0, 0 },
	}
end

function Match.new(arena, previewOnly: boolean?)
	local self = setmetatable({
		arena = arena,
		ball = Ball.new(),
		ai = FootballAI.new(),
		phase = "Menu",
		time = 0,
		clock = 0,
		stoppageSeconds = 0,
		half = 1,
		duration = 4,
		difficulty = 2,
		homeClub = 1,
		awayClub = 2,
		homeKit = 1,
		awayKit = 1,
		homeTactic = "Balanced",
		awayTactic = "Balanced",
		width = 2,
		depth = 2,
		press = 2,
		formation = "4-3-3",
		mode = "Match",
		message = "",
		score = { 0, 0 },
		stats = newStats(),
		academyRecords = {},
		matchRecords = { played = 0, wins = 0, draws = 0, losses = 0, goals = 0 },
		actors = {},
		home = {},
		away = {},
		random = Random.new(),
		selectionLock = 0,
		pressUntil = 0,
		keeperUntil = 0,
		callUntil = 0,
		aiTime = 0,
		input = Vector3.zero,
		inputAt = -1,
		sprint = false,
		protect = false,
		event = 0,
		decisionId = 0,
		restartId = 0,
	}, Match)
	self.kick = function(...)
		return self:performKick(...)
	end
	self.tackle = function(...)
		return self:performTackle(...)
	end
	self.save = function(...)
		return self:performSave(...)
	end
	self.attackDir = function(side)
		local direction = if side == "H" then 1 else -1
		return if self.half % 2 == 1 then direction else -direction
	end
	if arena.model and not previewOnly then
		self.officials = Officials.new(arena.model)
	end
	self:createTeams(previewOnly)
	if self.officials then
		self.officials:reset(self)
	end
	return self
end

function Match:team(side: string)
	return if side == "H" then self.home else self.away
end

-- The menu renders its own local previews. The server still owns both rosters.
local function spawnVisual(match, actor)
	actor.visual = Arena.spawnFootballer(match.arena, actor)
	Arena.pose(actor.visual, actor.pos, actor.face, 0, match.time)
end

function Match:createTeams(previewOnly: boolean?)
	self.selectionPreview = nil
	self.arena.footballers:ClearAllChildren()
	local moves = self.options and self.options.moves
	local homeEdition = self.options and self.options.homeEdition
	local awayEdition = self.options and self.options.awayEdition
	self.home = Config.newTeam("H", self.homeClub, self.homeKit, self.formation, moves, homeEdition, self.options and self.options.quickSquad)
	local awayFormation = if awayEdition == "LG" and not moves then Config.LegendFormation else "4-3-3"
	self.away = Config.newTeam("A", self.awayClub, self.awayKit, awayFormation, moves, awayEdition)
	local bench = Config.newBench("H", self.homeClub, self.homeKit, moves, homeEdition, self.options and self.options.quickSquad)
	if self.options and self.mode == "Match" then
		self.home, bench =
			Lineup.apply(self.home, bench, self.options.lineup, self.options.instructions, self.formation)
	end
	-- Reserve and academy players may start through the saved XI. Only five substitutes travel.
	local awayBench = Config.newBench("A", self.awayClub, self.awayKit, moves, awayEdition)
	for i = #bench, Config.SubstitutionLimit + 1, -1 do
		bench[i], awayBench[i] = nil, nil
	end
	self.playerCareerActor = if self.playerCareer
		then Config.customizeCareerPlayer(self.home, bench, self.playerCareer)
		else nil
	self.substitutions = Substitutions.new(bench, awayBench)
	self.actors = table.clone(self.home)
	for _, actor in self.away do
		table.insert(self.actors, actor)
	end
	for _, actor in self.actors do
		actor.intent = Vector3.zero
		actor.cards = 0
		actor.launchId = self.launchId
		actor.matchPace = Constants.Player.MatchPace
		if not previewOnly then
			spawnVisual(self, actor)
		end
	end
	self.selected = self.playerCareerActor or self.home[#self.home]
end

function Match:clearInput()
	self.interception = nil
	self.nextKick = nil
	self.input = Vector3.zero
	self.inputAt = -1
	self.sprint = false
	self.protect = false
end

function Match:careerRequestCarrier()
	local player, carrier = self.playerCareerActor, self.ball.owner
	return if self.phase == "Playing"
			and not self.restart
			and not self.penaltyShot
			and player
			and self.selected == player
			and not player.sentOff
			and carrier
			and carrier ~= player
			and carrier.side == player.side
			and not carrier.sentOff
			and not carrier.keeperPlay
			and not (carrier.keeper and self.ball.catchUntil > self.time)
		then carrier
		else nil
end

function Match:resolveCareerRequest(request, status: string, reason: string?)
	if request and self.careerRequest == request and request.status == "Pending" then
		request.status, request.reason, request.resolvedAt = status, reason, self.time
	end
end

function Match:openCareerRequest(kind: string)
	if self.careerRequest and self.careerRequest.status == "Pending" then
		return
	end
	if self.time - (self.careerRequestAt or -math.huge) < RequestTune.Cooldown then
		return
	end
	local carrier = self:careerRequestCarrier()
	self.careerRequestId = (self.careerRequestId or 0) + 1
	self.careerRequestAt = self.time
	local request = {
		id = self.careerRequestId,
		kind = kind,
		status = "Pending",
		at = self.time,
		carrier = carrier,
		untilTime = self.time + RequestTune.Window,
	}
	self.careerRequest = request
	if not carrier then
		self:resolveCareerRequest(request, "Declined", "NoTeammate")
	elseif self.pendingKick then
		self:resolveCareerRequest(request, "Declined", "BetterOption")
	end
end

function Match:markCareerKick(request)
	local kick = self.pendingKick
	if
		kick
		and request
		and self.careerRequest == request
		and request.status == "Pending"
		and kick.actor == request.carrier
	then
		local matches = if request.kind == "shoot"
			then shot[kick.kind] and not kick.target
			else kick.kind == request.kind and kick.target == self.playerCareerActor
		if matches then
			kick.careerRequest = request
		end
	end
end

function Match:updateCareerRequest()
	local request = self.careerRequest
	if not request then
		return
	end
	if request.status ~= "Pending" then
		if self.time - request.resolvedAt > RequestTune.FeedbackTime then
			self.careerRequest = nil
		end
	elseif self.phase ~= "Playing" then
		self:resolveCareerRequest(request, "Declined", "Interrupted")
	elseif self:careerRequestCarrier() ~= request.carrier then
		self:resolveCareerRequest(request, "Declined", "PossessionChanged")
	elseif
		self.time >= request.untilTime and not (self.pendingKick and self.pendingKick.careerRequest == request)
	then
		self:resolveCareerRequest(request, "Declined", request.assessment or "Expired")
	end
end

local function careerRequestSnapshot(match)
	local request = match.careerRequest
	if not request or not match.playerCareerActor then
		return nil
	end
	return {
		id = request.id,
		kind = request.kind,
		status = request.status,
		reason = request.reason,
		age = match.time - (request.resolvedAt or request.at),
		carrierId = request.carrier and request.carrier.id,
		playerId = request.carrier and request.carrier.id,
		playerName = request.carrier and request.carrier.name,
	}
end

function Match:select(actor, lock: number?)
	if self.playerCareerActor and actor ~= self.playerCareerActor then
		return
	end
	if actor and actor.side == "H" and not actor.sentOff then
		if self.selected ~= actor then
			if self.selected then
				self.selected.protect, self.selected.jockey = false, false
				self.selected.intent, self.selected.sprint = Vector3.zero, false
			end
			self.selected = actor
			self.interception = nil
			self.nextKick = nil
			self.selectionPreview = nil
			if self.phase == "Playing" and not self.academy then
				actor.lookAt = nil
				self:applyPlayerInput()
			end
		end
		self.selectionLock = self.time + (lock or 0.62)
	end
end

local function inOwnBox(point: Vector3, attack: number): boolean
	return point.X * attack <= -Field.HalfLength + Field.PenaltyDepth
		and math.abs(point.Z) <= Field.PenaltyHalfWidth
end

local function arrival(actor, target: Vector3, samples, time: number): number
	local recovery = math.max(0, (actor.stunUntil or 0) - time, (actor.slideUntil or 0) - time)
	if #samples == 0 then
		return FootballAI.travelTime(actor, target) + recovery
	end
	local best = math.huge
	for _, sample in samples do
		local eta = FootballAI.travelTime(actor, sample.point) + recovery
		local lateness = math.max(0, eta - sample.time)
		best = math.min(best, math.max(eta, sample.time) + 0.9 * lateness)
	end
	return best
end

function Match:switchCandidate(direction: Vector3, preferred)
	if self.playerCareerActor or not self.selected or (self.academy and not self.academy:canSwitch()) then
		return nil
	end
	local current, ball = self.selected, self.ball
	local carrier = ball.owner
	local attacking = carrier and carrier.side == "H"
	if attacking and carrier ~= current and not carrier.sentOff and direction.Magnitude <= 0.1 then
		return carrier, 0, math.huge
	end
	local attack = self.attackDir("H")
	local directional = direction.Magnitude > 0.1
	local aim = Math.unit(Math.planar(direction))
	local target = FootballAI.projectBall(ball, Selection.CarrierLead)
	local samples = {}
	if not carrier and (ball.vel.Magnitude > 4 or ball.pos.Y > BallTune.ControlHeight) then
		for i = 1, Selection.PredictionSteps do
			local time = i * Selection.PredictionStep
			local point = FootballAI.projectBall(ball, time)
			if math.abs(point.X) > Field.HalfLength or math.abs(point.Z) > Field.HalfWidth then
				break
			end
			target = point
			if point.Y <= BallTune.ControlHeight + BallTune.ThighReceptionMargin then
				table.insert(samples, { time = time, point = point })
			end
		end
	end
	target = Math.point(
		math.clamp(target.X, -Field.HalfLength, Field.HalfLength),
		math.clamp(target.Z, -Field.HalfWidth, Field.HalfWidth)
	)
	local ownArea = inOwnBox(target, attack)
	local chosen, best, currentCost = nil, math.huge, math.huge
	for _, actor in self.home do
		if
			actor.sentOff
			or (
				actor ~= current
				and ((actor.stunUntil or 0) > self.time + 0.12 or (actor.slideUntil or 0) > self.time + 0.12)
			)
		then
			continue
		end
		local offset = Math.planar(actor.pos - current.pos)
		local alignment = if directional then Math.unit(offset):Dot(aim) else 0
		if directional and (actor == current or alignment < Selection.DirectionCone) then
			continue
		end
		local cost = arrival(actor, target, samples, self.time)
		if not directional and actor.keeper and actor ~= carrier then
			local distance = Math.planar(actor.pos - target).Magnitude
			cost += if ownArea and distance <= Selection.KeeperReach then 0.32 else Selection.KeeperPenalty
		elseif carrier and not attacking then
			-- A defender between the attacker and the goal can close the route without circling back.
			cost += math.clamp((actor.pos.X - target.X) * attack * 0.022, 0, 0.64)
		elseif attacking then
			cost += math.clamp((target.X - actor.pos.X) * attack * 0.012, 0, 0.35)
		end
		if actor == current then
			currentCost = cost
			continue
		end
		if directional then
			cost = cost * 0.16 + offset.Magnitude / Selection.DirectionRange + (1 - alignment) * 3.2
			cost += if actor.keeper and not ownArea then 0.40 else 0
		elseif actor == preferred then
			cost -= Selection.PreviewMargin
		end
		if cost < best then
			chosen, best = actor, cost
		end
	end
	return chosen, best, currentCost
end

function Match:validSelectionPreview()
	local preview = self.selectionPreview
	if
		preview
		and self.selected == preview.from
		and self.time - preview.time <= Selection.PreviewAge
		and self.ball.owner == preview.owner
		and not preview.target.sentOff
		and (preview.target.stunUntil or 0) <= self.time + 0.12
		and (preview.target.slideUntil or 0) <= self.time + 0.12
		and not (self.academy and not self.academy:canSwitch())
	then
		return preview.target
	end
	return nil
end

function Match:changePlayer(direction: Vector3)
	local preview = if direction.Magnitude <= 0.1 then self:validSelectionPreview() else nil
	self:select(preview or self:switchCandidate(direction), Selection.ManualLock)
end

function Match:start(options, stageLineups: boolean?, coordinate: boolean?)
	self.launchId = (self.launchId or 0) + 1
	self.stageDeadline, self.viewerReady, self.nextVisual = nil, nil, nil
	self:cancelKick()
	self:clearScene()
	self.decision, self.advantage = nil, nil
	if self.academy then
		self.academy:destroy()
		self.academy = nil
	end
	self.homeClub, self.awayClub = options.home, options.away
	self.homeKit, self.awayKit = options.homeKit, options.awayKit
	self.difficulty, self.duration = options.difficulty, options.duration
	self.formation, self.homeTactic = options.formation, options.tactic
	self.width, self.depth, self.press = options.width, options.depth, options.press
	self.mode = options.mode
	self.careerRequest, self.careerRequestAt = nil, nil
	self.options = options
	self.playerCareer = if self.mode == "Match" and type(options.playerCareer) == "table"
		then options.playerCareer
		else nil
	self.playerCareerStats = if self.playerCareer
		then { minutes = 0, shots = 0, goals = 0, assists = 0, passes = 0, tackles = 0, rating = 6.0 }
		else nil
	self.playerCareerSeconds, self.playerCareerAssist = 0, nil
	self.overtime = options.overtime == true and not self.playerCareer and self.mode ~= "Training"
	self.shootout = nil
	self.half, self.clock = 1, 0
	self.periodStarted, self.stoppageSeconds, self.addedTime = false, 0, nil
	self.penaltyFlightUntil = nil
	self.penaltyShot = nil
	self.goalCelebration, self.missReaction, self.shotReaction = nil, nil, nil
	self.replayIncident = nil
	self.score, self.stats = { 0, 0 }, newStats()
	self.pressUntil, self.keeperUntil, self.callUntil = 0, 0, 0
	self.ai = FootballAI.new()
	if self.arena.model and not self.officials then
		self.officials = Officials.new(self.arena.model)
	end
	-- Build the two lines before allocating a scene, clock or restart.
	local staged = stageLineups and (self.phase == "Menu" or self.phase == "Fulltime") and self.mode == "Match"
	self:createTeams(staged)
	if staged then
		if coordinate then
			self.phase, self.message = "Preparing", ""
			self.restart, self.offside, self.cue = nil, nil, nil
			self:clearInput()
			self.ball:reset(Vector3.zero)
			self:resetPositions()
		end
		self.nextVisual = 1
		return
	end
	self:finishLineups()
end

function Match:prepareLineups()
	local index = self.nextVisual
	-- Dress both files from the front of the tunnel. Keep the simulation
	-- roster unchanged and send just one rig per heartbeat.
	local team = if index % 2 == 1 then self.home else self.away
	spawnVisual(self, team[math.ceil(index / 2)])
	if index < #self.actors then
		self.nextVisual = index + 1
	else
		self.nextVisual = nil
		if self.phase == "Preparing" then
			self.stageDeadline = os.clock() + Scenes.PrepareLimit
			if self.officials then
				self.officials:reset(self)
			end
		else
			self:finishLineups()
		end
	end
end

-- Only the host of this generation can shorten the bounded wait. The
-- server still starts the presentation and computes both restart dates.
function Match:lineupReady(id)
	if self.phase == "Preparing" and self.stageDeadline and id == self.launchId and not self.viewerReady then
		self.viewerReady = true
		return true
	end
	return false
end

function Match:releaseLineups(now)
	if self.phase ~= "Preparing" or not self.stageDeadline or (not self.viewerReady and now < self.stageDeadline) then
		return false
	end
	self.stageDeadline, self.viewerReady = nil, nil
	self:finishLineups()
	return true
end

function Match:finishLineups()
	local options = self.options
	if self.mode == "Academy" or self.mode == "FreeArena" then
		self.academy = Academy.new(self, options.drill, self.academyRecords)
	else
		local showIntro = options.presentation and self.mode == "Match"
		self:queueRestart("Kickoff", "H", Vector3.zero, if showIntro then Scenes.IntroTime else kickoffPause, true)
		if showIntro and self.restart then
			local taker = self.restart.taker
			self.cue = nil
			local intro = self:beginScene("Intro", { duration = Scenes.IntroTime, actorId = taker and taker.id })
			MatchScenes.planIntro(intro, self.home)
		end
	end
	if self.officials then
		self.officials:reset(self)
	end
end

function Match:menu()
	self.nextVisual, self.stageDeadline, self.viewerReady = nil, nil, nil
	self:cancelKick()
	self:clearScene()
	self:finishDecision()
	local rebuildTeams = self.academy ~= nil or self.playerCareerActor ~= nil
	self.playerCareer, self.playerCareerStats, self.playerCareerAssist = nil, nil, nil
	self.careerRequest, self.careerRequestAt = nil, nil
	self.playerCareerSeconds = 0
	if self.academy then
		self.academy:destroy()
		self.academy = nil
	end
	if rebuildTeams then
		self:createTeams()
	end
	self.phase, self.message = "Menu", ""
	self.goalCelebration, self.missReaction, self.shotReaction = nil, nil, nil
	self.replayIncident = nil
	self.restart, self.offside, self.decision, self.advantage = nil, nil, nil, nil
	self.shootout = nil
	self.penaltyFlightUntil = nil
	self.penaltyShot = nil
	self.ball:reset(Vector3.zero)
	self:clearInput()
	self:resetPositions()
	if self.officials then
		self.officials:reset(self)
	end
	self:render()
end

function Match:pause()
	if
		self.phase == "Playing"
		or (self.restart and self.phase == Restarts.Phases[self.restart.kind])
		or self.phase == "Goal"
		or self.phase == "Halftime"
		or self.phase == "Shootout"
	then
		self.previousPhase = self.phase
		self.phase = "Paused"
		self:cancelKick()
		self:resolveCareerRequest(self.careerRequest, "Declined", "Interrupted")
		for _, actor in self.actors do
			if actor.pendingTackle then
				actor.pendingTackle, actor.actionEnd, actor.slideUntil = nil, nil, nil
			end
			if actor.pendingFeint then
				actor.pendingFeint, actor.actionEnd = nil, nil
			end
		end
		if self.shootout then
			self.shootout:cancelStrike()
		end
		self:clearInput()
	end
end

function Match:resume()
	if self.phase == "Paused" then
		self.phase = self.previousPhase
		if self.restart and self:applyPendingChanges() > 0 then
			Restarts.arrange(self, self.restart)
		end
	end
end

function Match:applyTactics(settings)
	if self.playerCareerActor then
		return
	end
	self.homeTactic, self.width, self.depth, self.press =
		settings.tactic, settings.width, settings.depth, settings.press
	if self.formation ~= settings.formation then
		self.formation = settings.formation
		Config.applyFormation(self.home, self.formation, self.attackDir("H"))
		if self.restart and not self.pendingKick then
			if self.restart.kind == "Kickoff" and self.restart.side == "H" then
				local taker = Restarts.assignTaker(self, self.restart, self.restart.point)
				self:select(taker, 1.65)
				if self.scene and self.scene.kind == "Intro" then
					self.scene.actorId = taker.id
				end
			end
			Restarts.arrange(self, self.restart)
		end
	end
end

function Match:resetPositions()
	for _, actor in self.actors do
		if not actor.sentOff then
			actor.pos, actor.vel = actor.base, Vector3.zero
			actor.intent, actor.face = Vector3.zero, Vector3.xAxis * self.attackDir(actor.side)
			actor.protect, actor.jockey = false, false
			actor.lookAt = nil
			actor.pendingTackle, actor.slideUntil = nil, nil
			if actor.keeperPlay then
				actor.actionEnd = nil
			end
			actor.keeperPlay, actor.keeperHoldPoint, actor.saveAt = nil, nil, nil
		end
	end
end

function Match:queueRestart(
	kind: string,
	side: string,
	point: Vector3,
	delay: number,
	reset: boolean?,
	message: string?,
	decision
)
	self:cancelKick()
	self:resolveCareerRequest(self.careerRequest, "Declined", "Interrupted")
	self:clearScene()
	if self.decision and self.decision ~= decision then
		self:finishDecision()
	end
	for _, keeper in { self.home[1], self.away[1] } do
		if keeper.keeperPlay then
			keeper.keeperPlay, keeper.actionEnd, keeper.keeperHoldPoint = nil, nil, nil
		end
	end
	self.decision, self.advantage = decision, nil
	self.phase = assert(Restarts.Phases[kind], "Reprise inconnue")
	self.message = message or labels[kind]
	self.cue = "whistle"
	self.restart = Restarts.new(kind, side, point, self.time, delay)
	self.restartId += 1
	self.restart.id = self.restartId
	local oldBall = self.ball.pos
	self.penaltyFlightUntil = nil
	self.penaltyShot = nil
	self.shotSide = nil
	self.event += 1
	self.offside = nil
	self.reception = nil
	self.playerCareerAssist = nil
	self:clearInput()
	if reset then
		self:resetPositions()
	end
	self.ball:reset(point)
	self:applyPendingChanges()
	local target = if self.mode == "Match" then Restarts.recoveryTarget(self.restart, oldBall) else point
	local taker = Restarts.assignTaker(self, self.restart, target)
	if not taker then
		self:finishDecision()
		self:finish()
		return
	end
	if self.playerCareerActor and taker ~= self.playerCareerActor then
		self.restart.autoAt = self.restart.readyAt + Tune.AIRestartWait
	end
	Restarts.prepare(self, self.restart, oldBall)
	Restarts.arrange(self, self.restart)
	if taker.side == "H" then
		self:select(taker, 1.65)
	elseif kind == "Penalty" then
		self:select(self.restart.penaltyKeeper, 2.4)
	elseif kind == "Kickoff" and not self.playerCareerActor then
		-- A goalkeeper selected during the previous period may now be a full half away.
		self:select(Footballers.nearest(self.home, point, nil, false), 0.46)
	end
end

function Match:restartReady()
	local r = self.restart
	local kick = self.pendingKick
	local runPosition = if kick and kick.freeKickRunUp then Restarts.freeKickRunUpPose(kick, self.time) else nil
	return r ~= nil
		and self.phase == Restarts.Phases[r.kind]
		and not self.decision
		and not self:sceneBlocksRestart()
		and self.time >= r.readyAt
		and RestartLayout.aligned(self, r, runPosition)
end

function Match:penaltyDefender()
	local restart = self.restart
	local keeper = restart and restart.penaltyKeeper
	return if self.phase == "Penalty"
			and restart
			and not self:sceneBlocksRestart()
			and restart.side == "A"
			and self:restartReady()
			and keeper ~= nil
			and keeper == self.selected
			and not keeper.sentOff
		then keeper
		else nil
end

function Match:skipPreparation(id): boolean
	local restart = self.restart
	if
		not restart
		or restart.id ~= id
		or self.decision
		or self:sceneBlocksRestart()
		or self.phase ~= Restarts.Phases[restart.kind]
	then
		return false
	end
	return Restarts.skipPreparation(restart, self.time)
end

function Match:sceneBlocksRestart(): boolean
	local scene = self.scene
	return scene ~= nil and scene.phase == self.phase and scene.restart ~= nil and scene.restart == self.restart
end

function Match:beginScene(kind: string, data)
	self:clearScene()
	data = data or {}
	self.sceneId = (self.sceneId or 0) + 1
	local scene = table.clone(data)
	scene.id, scene.kind, scene.at, scene.phase = self.sceneId, kind, self.time, self.phase
	scene.duration = data.duration
		or (if kind == "Goal" then math.max(Tune.Step, self.phaseAt - self.time) else 1.15)
	if kind == "Intro" or kind == "Substitution" then
		scene.restart = self.restart
	end
	self.scene = scene
	return scene
end

function Match:clearScene()
	local scene = self.scene
	if not scene then
		return
	end
	if scene.kind == "Substitution" and scene.restart and self.restart == scene.restart then
		local restart = scene.restart
		local waited = math.max(0, self.time - math.max(scene.at, restart.readyAt))
		restart.readyAt = math.max(restart.readyAt, self.time)
		restart.autoAt += waited
	end
	self.scene = nil
	if scene.restart then
		scene.restart.refresh = true
	end
	if scene.kind == "Miss" then
		self.missReaction = nil
	elseif scene.kind == "Goal" then
		self.goalCelebration = nil
	end
	MatchScenes.destroy(scene)
end

function Match:skipScene(id): boolean
	local scene = self.scene
	if not scene or scene.id ~= id or scene.phase ~= self.phase or self.time - scene.at >= scene.duration then
		return false
	end
	if scene.kind == "Intro" and scene.restart and self.restart == scene.restart then
		local restart = self.restart
		local wait = restart.autoAt - restart.readyAt
		restart.readyAt, restart.autoAt = self.time, self.time + wait
		self.cue, self.event = "whistle", self.event + 1
	elseif scene.kind == "Halftime" or scene.kind == "Goal" then
		self.phaseAt = math.min(self.phaseAt, self.time)
	end
	self:clearScene()
	return true
end

-- The host may shorten only the replay interval for the already awarded goal.
function Match:skipReplay(id): boolean
	local replay = self.replayIncident
	if
		self.phase ~= "Goal"
		or self.scene
		or not replay
		or replay.kind ~= "Goal"
		or replay.id ~= id
		or self.time - replay.at < Celebration.SceneDuration
		or self.time >= self.phaseAt
	then
		return false
	end
	self.phaseAt = self.time
	self.replayIncident = nil
	return true
end

function Match:updateScene()
	local scene = self.scene
	if scene and (scene.phase ~= self.phase or self.time - scene.at + 0.00001 >= scene.duration) then
		if scene.kind == "Intro" and self.phase == scene.phase and self.restart == scene.restart then
			self.cue, self.event = "whistle", self.event + 1
		end
		self:clearScene()
	end
end

function Match:newDecision(kind, side, point, offender, victim, card, slide, duration)
	self.decisionId += 1
	local contact = if victim then victim.pos elseif offender then offender.pos else point
	local facing = if offender then offender.face else Vector3.xAxis
	local positions = {}
	if kind ~= "Advantage" then
		for _, actor in self.actors do
			if
				not actor.sentOff
				and (actor == offender or actor == victim or (actor.pos - contact).Magnitude < 10)
			then
				positions[actor] = { pos = actor.pos, face = actor.face }
			end
		end
	end
	local calming, nearest = nil, 8.5
	if offender and kind == "FreeKick" then
		for _, member in self:team(offender.side) do
			if positions[member] and member ~= offender and member ~= victim and not member.keeper then
				local dist = (member.pos - offender.pos).Magnitude
				if dist < nearest then
					calming, nearest = member, dist
				end
			end
		end
	end
	local style = (self.decisionId + (if offender then offender.index or 0 else 0)) % 5 + 1
	local exchange = kind == "FreeKick" and victim ~= nil and offender ~= nil and not card and style == 5
	duration = if card
		then Tune.DisciplinePresentationTime
		elseif exchange then Tune.ExchangePresentationTime
		else duration
	local direction = self.attackDir(side)
	return {
		id = self.decisionId,
		kind = kind,
		side = side,
		direction = direction,
		assistantSide = -direction,
		point = point,
		restartPoint = point,
		contactPoint = contact,
		foulPoint = contact,
		offenderPoint = offender and offender.pos,
		victimPoint = victim and victim.pos,
		contactDirection = Math.unit(if offender then contact - offender.pos else facing, facing),
		positions = positions,
		at = self.time,
		duration = duration,
		offender = offender,
		victim = victim,
		card = card,
		slide = slide,
		warning = kind == "FreeKick" and not card and not exchange and style ~= 2,
		exchange = exchange,
		calming = if exchange or card then calming else nil,
		style = style,
	}
end

function Match:stopForDecision(decision)
	if decision.card or decision.kind == "Penalty" then
		self:markReplay("Foul", decision.contactPoint, decision.offender, decision.victim, decision.side)
	end
	local message = labels[decision.kind]
	if decision.card then
		message ..= if decision.card == "Red" then "  •  Carton rouge" else "  •  Carton jaune"
	end
	self:queueRestart(
		decision.kind,
		decision.side,
		decision.restartPoint,
		decision.duration,
		false,
		message,
		decision
	)
	if self.restart then
		self.restart.offender, self.restart.card = decision.offender, decision.card
		self.cue = nil
	end
end

function Match:finishDecision()
	local decision = self.decision
	local offender = decision and decision.offender
	if decision and decision.card == "Red" and offender and offender.sentOff then
		local model = offender.visual and offender.visual.model
		if model then
			model:Destroy()
		end
	end
	self.decision = nil
end

function Match:skipDecision(id): boolean
	local decision, restart = self.decision, self.restart
	if
		not decision
		or not restart
		or decision.id ~= id
		or decision.kind == "Advantage"
		or self.phase ~= Restarts.Phases[restart.kind]
		or self.time - decision.at + 0.00001 < Tune.DecisionSkipAfter
	then
		return false
	end
	self:updateDecision()
	self:finishDecision()
	if not restart.preparation then
		local delay = restart.autoAt - restart.readyAt
		restart.readyAt = math.min(restart.readyAt, self.time + Tune.DecisionExitTime)
		restart.autoAt = restart.readyAt + delay
	else
		Restarts.skipPreparation(restart, self.time)
	end
	return true
end

function Match:updateDecision()
	local decision = self.decision
	if not decision then
		return
	end
	local age = self.time - decision.at
	if
		decision.kind ~= "Advantage"
		and self.restart
		and not decision.whistled
		and age + 0.00001 >= Tune.DecisionWhistleTime
	then
		decision.whistled = true
		self.cue, self.event = "whistle", self.event + 1
	end
	if age >= decision.duration then
		self:finishDecision()
	end
end

function Match:canPlayAdvantage(victim, offender, kind, playable, card)
	local direction = self.attackDir(victim.side)
	if
		self.mode ~= "Match"
		or self.advantage
		or kind ~= "FreeKick"
		or not playable
		or card
		or victim.pos.X * direction < 3
		or victim.vel.X * direction < 6
	then
		return false
	end
	for _, opponent in self:team(offender.side) do
		local gap = opponent.pos - victim.pos
		if
			opponent ~= offender
			and not opponent.sentOff
			and gap.X * direction > -1
			and math.abs(gap.Z) < 5
			and gap.Magnitude < 9
		then
			return false
		end
	end
	return true
end

function Match:resolveAdvantage(boundary, side)
	local pending = self.advantage
	if not pending then
		return false
	end
	if (boundary == "Goal" and side == pending.side) or pending.played then
		self.advantage = nil
		return false
	end
	local owner = self.ball.owner
	local contested = owner and owner.side ~= pending.side
	local expired = self.time >= pending.at + Tune.AdvantageTime
	if boundary or contested or expired then
		local advanced = not contested and (self.ball.pos.X - pending.point.X) * pending.direction >= 3
		self.advantage = nil
		if contested or boundary or not advanced then
			local recall = self:newDecision(
				"FreeKick",
				pending.side,
				pending.point,
				pending.offender,
				pending.victim,
				nil,
				false,
				Tune.FoulPresentationTime
			)
			recall.contactPoint, recall.foulPoint, recall.offenderPoint =
				pending.contactPoint, pending.foulPoint, pending.offenderPoint
			recall.exchange, recall.recalled = false, true
			self:stopForDecision(recall)
			return true
		end
	end
	return false
end

function Match:applyPendingChanges()
	local present = self.mode == "Match" and self.options and self.options.presentation and self.restart ~= nil
	if (present and self.decision) or self:sceneBlocksRestart() or self.pendingKick then
		return 0
	end
	local changes, pairs = self.substitutions:atStoppage(self, present)
	if changes > 0 then
		self.message ..= if changes == 1 then "  •  1 remplacement" else "  •  " .. changes .. " remplacements"
		self.substitutionId = (self.substitutionId or 0) + 1
		if pairs then
			local list, entrants = {}, {}
			for index, pair in pairs do
				local outgoing, incoming = pair.outgoing, pair.incoming
				pair.x = (index - 1) * 4.5
				entrants[incoming] = pair
				list[index] = {
					side = incoming.side,
					outId = outgoing.id,
					inId = incoming.id,
					outName = outgoing.name,
					inName = incoming.name,
					outNumber = outgoing.shirtNumber or outgoing.number,
					inNumber = incoming.shirtNumber or incoming.number,
				}
			end
			local first = list[1]
			self:beginScene("Substitution", {
				duration = Scenes.SubstitutionTime,
				point = Math.point(0, -Field.HalfWidth),
				side = first.side,
				actorId = first.inId,
				otherId = first.outId,
				changes = list,
				substitutes = pairs,
				entrants = entrants,
			})
		end
	end
	return changes
end

function Match:stepRestart()
	local restart = self.restart
	if self:applyPendingChanges() > 0 then
		Restarts.arrange(self, restart)
	end
	if self:sceneBlocksRestart() then
		return
	end
	if
		not self.pendingKick
		and self.time >= restart.readyAt
		and not self.decision
		and not RestartLayout.aligned(self, restart)
	then
		-- Never execute an expired automatic command on the repair tick.
		if not RestartLayout.ballSet(self.ball, restart) then
			self.ball:reset(restart.point)
		end
		if
			not restart.taker
			or restart.taker.sentOff
			or restart.taker.side ~= restart.side
			or not table.find(self.actors, restart.taker)
		then
			local taker = Restarts.assignTaker(self, restart, restart.point)
			if not taker then
				self:finish()
				return
			end
			if taker.side == "H" then
				self:select(taker, 1.65)
			end
		end
		Restarts.arrange(self, restart)
		if restart.kind == "Penalty" and restart.side == "A" then
			self:select(restart.penaltyKeeper, 2.4)
		end
		restart.autoAt = math.max(restart.autoAt, self.time + Tune.AIRestartWait)
		return
	end
	local keeper = self:penaltyDefender()
	if keeper then
		Penalty.keeperShuffle(
			keeper,
			self.attackDir(restart.side),
			if self.time - self.inputAt < Constants.Player.InputTimeout then self.input.Z else 0,
			Tune.Step
		)
	end
	if self.time >= restart.autoAt then
		local kind, power = Restarts.defaultKick(restart)
		self:performKick(restart.taker, kind, power, restart.taker.face, nil, 2, true)
	end
end

function Match:getTarget(actor, kind: string, wanted: Vector3, cursor: Vector3?, assist: number?)
	-- Kickoffs and keeper throws still need a valid teammate. Prefer the
	-- clicked receiver, keeping the normal support option on a miss.
	local picked, radius = nil, Constants.Desktop.SnapRadius[assist or 2]
	local best, utility = nil, -math.huge
	local range = if kind == "cross" then 61 elseif kind == "through" then 51 else 38
	for _, mate in self:team(actor.side) do
		if mate == actor or mate.sentOff then
			continue
		end
		local offset = mate.pos - actor.pos
		local distance = offset.Magnitude
		if distance < 3 or distance > range then
			continue
		end
		if cursor and not mate.keeperPlay and (mate.stunUntil or 0) <= self.time then
			local gap = Math.planar(mate.pos - cursor).Magnitude
			if gap < radius then
				picked, radius = mate, gap
			end
		end
		local alignment = Math.unit(offset):Dot(wanted)
		local score = alignment * 52 - distance * 0.28 - (if mate.keeper then 13 else 0)
		local square = offset:Dot(offset)
		for _, defender in self:team(Rules.other(actor.side)) do
			if not defender.sentOff then
				local relative = defender.pos - actor.pos
				local along = relative:Dot(offset) / square
				if along > 0.10 and along < 0.95 and (relative - offset * along).Magnitude < 3.1 then
					score -= if kind == "cross" then 3 else 11
				end
			end
		end
		if kind == "through" then
			local direction = self.attackDir(actor.side)
			score += math.clamp(offset.X * direction, -16, 16) * 0.47 + math.max(0, mate.vel.X * direction) * 0.34
		end
		if alignment > 0.12 and score > utility then
			best, utility = mate, score
		end
	end
	return picked or best
end

function Match:authorizeKick(actor, kind: string): (string?, boolean?)
	local deadBall = self.restart
	local ball = self.ball
	if deadBall then
		if not self:restartReady() then
			return nil
		end
		return Restarts.authorize(deadBall, actor, kind, self.time), false
	end
	if
		self.phase ~= "Playing"
		or actor.sentOff
		or actor.keeperPlay ~= nil
		or (actor.kickAt or 0) > self.time
		or (not shot[kind] and not pass[kind] and kind ~= "clear")
	then
		return nil
	end
	local offset = ball.pos - actor.pos
	if ball.owner == actor and not actor.keeper and Math.planar(offset).Magnitude > Constants.Ball.TouchReach then
		return nil
	end
	local heading = not actor.keeper
		and not ball.owner
		and (kind == "shoot" or kind == "pass")
		and offset.Y >= 2.65
		and offset.Y <= 4.23
		and Math.planar(offset).Magnitude <= 1.53
	if
		ball.owner ~= actor
		and (
			ball.owner
			or (offset.Y > 2.25 and not heading)
			or Math.planar(offset).Magnitude > 2.95
			or (ball.blockedActor == actor and ball.freeUntil > self.time)
		)
	then
		return nil
	end
	return kind, heading == true
end

function Match:performKick(
	actor,
	kind: string,
	power: number,
	wanted: Vector3?,
	target,
	assist: number?,
	automatic: boolean?,
	plannedPass: Vector3?,
	curve: number?,
	style: string?,
	cursor: Vector3?
)
	if self.pendingKick then
		return false
	end
	local authorized, heading = self:authorizeKick(actor, kind)
	if not authorized then
		return false
	end
	local isShot = shot[authorized] and not (authorized == "lob" and target)
	local restart = self.restart
	local penalty
	if isShot and restart and restart.kind == "Penalty" then
		local attack = self.attackDir(actor.side)
		local localAttempt = actor.side == "H" and not automatic
		penalty = Penalty.commit(
			actor,
			self.ball.pos,
			attack,
			if localAttempt
				then Math.penaltyAim(wanted or Vector3.zero, attack)
				else Penalty.computerAim(self.difficulty, self.random),
			authorized,
			power,
			self.time,
			if localAttempt then self.time - restart.readyAt else nil,
			self.random,
			self.difficulty
		)
	end
	local freeKick = restart ~= nil and restart.kind == "FreeKick"
	local freeKickProfile
	if freeKick and isShot and (not self.academy or curve ~= nil or style ~= nil) then
		local technique = if authorized == "finesse"
			then "Curl"
			elseif authorized == "lob" then "Chip"
			elseif style == "Drive" then "Drive"
			else "Straight"
		freeKickProfile = Piece.FreeKick.Profiles[technique]
	end
	local held = actor.keeper and self.ball.owner == actor and self.ball.catchUntil > self.time
	local action = if heading
		then "header"
		elseif held and authorized == "throw" then "keeperThrow"
		elseif held then "keeperPunt"
		elseif actor.keeper and authorized == "clear" then "keeperClear"
		elseif freeKickProfile then freeKickProfile.action
		elseif isShot then "shoot"
		elseif authorized == "throw" then "throw"
		else "pass"
	local ticks = if authorized == "throw"
			and self.restart
			and self.restart.preparation
		then Tune.ThrowWindupTicks
		elseif heading or authorized == "throw" then Tune.AerialWindupTicks
		elseif freeKickProfile then freeKickProfile.ticks
		elseif freeKick and restart.preparation then Piece.FreeKick.PassTicks
		elseif freeKick and isShot then Piece.FreeKick.PracticeTicks
		elseif authorized == "pass" or authorized == "through" then Tune.PassWindupTicks
		else Tune.StrikeWindupTicks
	local windup = if penalty then penalty.at - penalty.start else Tune.Step * ticks
	if held then
		windup = Constants.Keeper.ReleaseTime
	elseif action == "keeperClear" then
		windup = 0.24
	end
	local direction = if penalty
		then penalty.direction
		else Math.unit(wanted and Math.planar(wanted) or actor.face, actor.face)
	if freeKickProfile then
		local facing =
			Math.unit(Math.point(Field.HalfLength * self.attackDir(actor.side), 0) - restart.point, actor.face)
		direction = Math.freeKickAim(facing, Math.freeKickLateral(facing, direction))
	end
	self.pendingKick = {
		actor = actor,
		cursor = cursor,
		kind = authorized,
		heading = heading,
		power = power,
		direction = direction,
		target = target,
		assist = assist,
		automatic = automatic,
		plannedPass = plannedPass,
		freeKickProfile = freeKickProfile,
		freeKickCurve = if Math.finite(curve)
			then math.clamp(curve, -1, 1)
			elseif authorized == "finesse" then (if actor.foot == "G" or actor.foot == "Left"
				then -0.75
				else 0.75)
			else 0,
		freeKickRunUp = if freeKick and (restart.preparation or freeKickProfile)
			then Restarts.freeKickRunUp(restart, direction)
			else nil,
		placementPulse = penalty and penalty.pulse,
		penalty = penalty,
		restart = self.restart,
		resetCount = self.ball.resetCount,
		wasOwner = self.ball.owner == actor,
		-- A first-time gesture must not survive a deflection during its wind-up.
		incomingFrom = if not self.ball.owner
				and self.reception
				and self.reception.target == actor
			then self.reception.from
			else nil,
		start = self.time,
		at = self.time + windup,
		keeperRelease = held and action or nil,
	}
	if heading then
		self.ball.preparingHeader = actor
	end
	if penalty then
		return true
	end
	actor.face = if self.restart then Restarts.direction(self.restart, direction) else direction
	Footballers.action(
		actor,
		action,
		self.time,
		if held or action == "keeperClear"
			then 0.74
			elseif self.pendingKick.freeKickRunUp then windup + Piece.FreeKick.FollowTime
			elseif action == "pass" and not restart then Tune.PassDuration
			else Tune.StrikeDuration,
		windup,
		actor.face
	)
	-- Preserve the rules' action category and wind-up. The pose can still
	-- distinguish a chip, driven pass or curling strike.
	if (action == "pass" or action == "shoot") and not penalty then
		actor.kickStyle = if authorized == "lob" and target then "cross" else authorized
		actor.kickPower = math.clamp(power, 0, 1)
	end
	if not self.restart and not held and not heading and authorized ~= "throw" then
		local lateral = (self.ball.pos - actor.pos):Dot(Vector3.new(-direction.Z, 0, direction.X))
		if math.abs(lateral) > 0.20 then
			actor.actionFoot = math.sign(lateral)
		end
	elseif action == "keeperThrow" then
		actor.actionFoot = if actor.foot == "G" or actor.foot == "Left" then -1 else 1
	end
	return true
end

function Match:cancelKick()
	local kick = self.pendingKick
	if kick then
		self:resolveCareerRequest(
			kick.careerRequest,
			"Declined",
			if self.phase == "Playing" and self.ball.owner ~= kick.actor
				then "PossessionChanged"
				else "Interrupted"
		)
		self.pendingKick = nil
		self.ball.preparingHeader = nil
		if kick.restart and kick.restart == self.restart then
			local mark = kick.restart.marks[kick.actor]
			if mark then
				kick.actor.face = mark.face
			end
		end
		if kick.freeKickRunUp and kick.restart == self.restart then
			kick.actor.pos, kick.actor.vel = kick.freeKickRunUp.start, Vector3.zero
		end
		if kick.actor.actionStart == kick.start and kick.actor.actionContact then
			kick.actor.actionEnd, kick.actor.actionContact = nil, nil
		end
	end
end

function Match:stepKick()
	local kick = self.pendingKick
	if not kick then
		return
	end
	local actor = kick.actor
	if
		kick.restart ~= self.restart
		or kick.resetCount ~= self.ball.resetCount
		or (kick.wasOwner and self.ball.owner ~= actor)
		or (kick.incomingFrom and self.ball.owner ~= actor and self.ball.lastTouch ~= kick.incomingFrom)
		or actor.actionStart ~= kick.start
		or not actor.actionContact
	then
		self:cancelKick()
		return
	end
	if kick.freeKickRunUp then
		actor.pos, actor.vel = Restarts.freeKickRunUpPose(kick, self.time)
	end
	if self.time + 0.00001 >= kick.at then
		local kind, heading = self:authorizeKick(actor, kick.kind)
		if kind ~= kick.kind or heading ~= kick.heading then
			self:cancelKick()
			return
		end
		self.pendingKick = nil
		self.ball.preparingHeader = nil
		self:releaseKick(kick)
	end
end

function Match:releaseKick(kick)
	local actor, kind, heading = kick.actor, kick.kind, kick.heading
	local power, direction, target = kick.power, kick.direction, kick.target
	local assist, automatic, plannedPass = kick.assist, kick.automatic, kick.plannedPass
	local deadBall, ball = kick.restart, self.ball
	if kick.keeperRelease then
		self:updateKeeperHold(actor, kick)
		ball.pos = actor.keeperHoldPoint or ball.pos
	end
	local restart = deadBall and deadBall.kind
	local help = (assist or 2) / 3
	local aerialPass = kind == "lob" and target ~= nil
	local curveSide
	local profile, duration, distanceToGoal
	local openPass = not deadBall
		and (not self.academy or self.academy.expectedReceiver ~= nil or (self.academy.intro and self.academy.freePlay))
		and not heading
		and not automatic
		and actor == self.selected
		and not target
		and not plannedPass
		and Constants.Passing.Range[kind] ~= nil
	if kick.keeperRelease == "keeperThrow" and plannedPass and target and not target.sentOff then
		local lead = math.clamp(Math.planar(target.pos - ball.pos).Magnitude / 38, 0.14, 0.56)
		profile, direction = ball:keeperThrow(actor, target.pos + Math.limit(target.vel * lead, 6), direction)
	elseif
		openPass
		or (
			kick.cursor
			and deadBall
			and Constants.Passing.Range[kind]
			and not self.academy
			and restart ~= "Kickoff"
		)
	then
		target, direction, power, profile, duration, distanceToGoal = Passing.prepare(self, kick)
	elseif pass[kind] or aerialPass then
		target = target or self:getTarget(actor, kind, direction, kick.cursor, assist)
		local kickoffSupport = kind == "pass" and restart == "Kickoff" and not target
		if kickoffSupport then
			target = Footballers.nearest(self:team(actor.side), actor.pos, actor, false)
		end
		if target and not target.sentOff and not plannedPass then
			local lead = if kind == "through" then 0.72 elseif kind == "cross" then 0.42 else 0.24
			local goal = target.pos + target.vel * lead
			if kind == "through" then
				goal += Vector3.xAxis * self.attackDir(actor.side) * 3.4
			end
			local assistance = if kickoffSupport then 1 else math.min(1, 0.62 + help * 0.55)
			local fromBall = Math.unit(Math.planar(goal - ball.pos), direction)
			direction = Math.unit(direction:Lerp(fromBall, assistance), direction)
			power = math.clamp(power * 0.75 + (goal - actor.pos).Magnitude / 210, 0, 1)
			-- Low-power assisted passes should roll to the receiver despite turf drag.
			-- Leave free aim, drills and deliberate passes into space alone.
			if
				kind == "pass"
				and not automatic
				and (assist or 2) >= 2
				and not self.academy
				and (not restart or restart == "Kickoff")
				and direction:Dot(fromBall) > 0.94
			then
				power = math.max(power, ball:groundPassCharge(actor, kind, goal, Tune.PassArrivalSpeed))
			end
		end
	elseif shot[kind] then
		local sign = self.attackDir(actor.side)
		local goalX = sign * Field.HalfLength
		local distance = math.abs(goalX - actor.pos.X)
		local goal = Math.point(goalX, math.clamp(actor.pos.Z * 0.2 + direction.Z * 8, -8.7, 8.7))
		local toward = Math.unit(goal - actor.pos)
		if kick.penalty then
			direction = kick.penalty.direction
		elseif kick.freeKickProfile then
			curveSide = kick.freeKickCurve
		elseif kick.cursor and not heading and not automatic then
			direction = Math.unit(Math.planar(kick.cursor - ball.pos), direction)
		elseif actor == self.selected and direction:Dot(toward) > 0.12 and distance < 79 then
			direction = Math.unit(direction:Lerp(toward, 0.37 + help * 0.59), toward)
		end
	end
	local isShot = shot[kind] and not aerialPass
	local request = kick.careerRequest
	if request and not isShot then
		local marked = Rules.offsideList(
			actor,
			self:team(actor.side),
			self:team(Rules.other(actor.side)),
			ball.pos.X,
			self.attackDir(actor.side)
		)
		local offside = target and marked[target]
		if not target or target.sentOff or offside then
			actor.actionEnd, actor.actionContact = nil, nil
			self:resolveCareerRequest(request, "Declined", if offside then "Offside" else "Interrupted")
			return false
		end
	end
	local quality = if isShot
		then actor.stats.shooting
		else Config.passRating(actor, kind, if target then (target.pos - ball.pos).Magnitude else power * 76)
	local error = (1 - quality)
		* (
			if plannedPass
				then 0.032
				elseif actor.side == "A" then (4 - self.difficulty) * 0.052
				else 0.12 - 0.07 * help
		)
	if not kick.penalty then
		local jitter = self.random:NextNumber(-error, error)
		direction = Math.unit(direction + Vector3.new(-direction.Z, 0, direction.X) * jitter, direction)
	end
	if deadBall then
		direction = Restarts.direction(deadBall, direction)
		if restart == "Touch" then
			local height = if deadBall.preparation then Restarts.releaseHeight() else 2.65
			ball.pos += Vector3.yAxis * height
		end
	end
	if kick.penalty then
		Penalty.release(kick.penalty, ball, self.time)
		local keeper = deadBall.penaltyKeeper
		if not self.academy then
			self.penaltyShot = Penalty.read(
				kick.penalty,
				keeper,
				keeper ~= nil and keeper.side == "H" and keeper == self.selected,
				ball,
				self.time,
				if actor.side == "A" then 2 else self.difficulty,
				self.random
			)
		end
	elseif
		not ball:kick(
			actor,
			if heading then "header" else kind,
			power,
			direction,
			self.time,
			if isShot then "shoot" else "pass",
			curveSide,
			profile or kick.freeKickProfile,
			if kick.cursor and kick.cursor.Y > 0 and not deadBall and not heading then kick.cursor else nil
		)
	then
		self:resolveCareerRequest(request, "Declined", "Interrupted")
		return false
	end
	if request then
		self:resolveCareerRequest(request, "Accepted")
	elseif self.careerRequest and self.careerRequest.carrier == actor then
		self:resolveCareerRequest(self.careerRequest, "Declined", self.careerRequest.assessment or "BetterOption")
	end
	actor.face = direction
	actor.actionDirection = direction
	actor.kickAt = self.time + 0.35
	actor.actionBall = ball.pos
	-- The simulation advances the released ball within this same 60 Hz
	-- tick. Retain the actual boot sample in the visual timeline too.
	self.strikeView = if isShot and not heading and ball.contactKind == "shoot"
		then {
			at = self.time,
			sequence = ball.contactSequence,
			reset = ball.resetCount,
			taker = actor,
			actionStart = actor.actionStart,
			origin = ball.pos,
		}
		else nil
	self.shotSide = if isShot then actor.side else nil
	local attack = self.attackDir(actor.side)
	self.shotReaction = if isShot
			and self.mode == "Match"
			and direction.X * attack > 0.42
			and math.abs(attack * Field.HalfLength - ball.pos.X) <= Celebration.MissRange
		then {
			actor = actor,
			attack = attack,
			time = self.time,
			reset = ball.resetCount,
			sequence = ball.contactSequence,
		}
		else nil
	if
		self.advantage
		and self.advantage.side == actor.side
		and isShot
		and direction.X * self.advantage.direction > 0.25
	then
		self.advantage.played = true
	end
	local careerAssist = self.playerCareerAssist
	if careerAssist and (not isShot or actor ~= careerAssist.receiver) then
		self.playerCareerAssist = nil
	end
	if deadBall then
		if restart == "FreeKick" and isShot then
			Restarts.jumpWall(deadBall, self.time)
		end
		self.phase, self.message, self.restart = "Playing", "", nil
		self.periodStarted = true
	end
	if restart == "Penalty" then
		self.penaltyFlightUntil = self.time + Tune.PenaltyFlightLimit
		self.message = ""
	end
	self.stats.possession[Rules.index(actor.side)] += 0.03
	if isShot then
		self.stats.shots[Rules.index(actor.side)] += 1
		if actor == self.playerCareerActor then
			self.playerCareerStats.shots += 1
		end
	end
	self.reception = if pass[kind] or aerialPass
		then { side = actor.side, from = actor, target = target, untilTime = self.time + 4 }
		else nil
	if self.reception and not restart and not heading and Constants.Passing.Range[kind] then
		ball.passFrom = actor
		if openPass then
			Passing.track(self, self.reception, duration, kind, assist or 2, distanceToGoal)
		end
	end
	self.offside = nil
	if not self.academy and not noOffside[restart] then
		local marked, line = Rules.offsideList(
			actor,
			self:team(actor.side),
			self:team(Rules.other(actor.side)),
			ball.pos.X,
			self.attackDir(actor.side)
		)
		self.offside = { side = actor.side, marked = marked, line = line }
	end
	if target and actor.side == "H" and target.side == "H" and actor == self.selected then
		self:select(target, 1.8)
	end
	self.cue = if isShot then "shoot" else "pass"
	self.event += 1
	local switch = target and math.abs(target.pos.Z - actor.pos.Z) > 40 and target.pos.Z * actor.pos.Z < 0
	self.kickCue, self.kickCueEvent = if switch and not deadBall and not isShot then "switch" else kind, self.event
	if self.academy then
		self.academy:onKick(self, actor, kind, power, target, restart, automatic)
	end
	return true
end

function Match:performTackle(actor, slide: boolean, fromPlayer: boolean?, direction: Vector3?)
	if
		self.phase ~= "Playing"
		or actor.sentOff
		or self.ball.owner == actor
		or actor.pendingTackle
		or (actor.stunUntil or 0) > self.time
		or (self.pendingKick and self.pendingKick.actor == actor)
		or (actor.tackleAt or 0) > self.time
	then
		return false
	end
	local duration = if slide then Tune.SlidingTackleDuration else Tune.StandingTackleDuration
	local ticks = if slide then Tune.SlidingTackleWindupTicks else Tune.StandingTackleWindupTicks
	local windup = ticks * Tune.Step
	local facing = if direction then Math.unit(Math.planar(direction), actor.face) else actor.face
	actor.tackleAt = self.time + (if slide then 1.2 else 0.54)
	Footballers.action(actor, if slide then "slide" else "tackle", self.time, duration, windup, facing)
	local lateral = (self.ball.pos - actor.pos):Dot(Vector3.new(-facing.Z, 0, facing.X))
	actor.actionFoot = if math.abs(lateral) > 0.23 then math.sign(lateral) elseif actor.foot == "G" then -1 else 1
	actor.pendingTackle = {
		at = self.time + windup,
		expires = self.time + windup + Tune.Step * (if slide
			then Constants.Tackle.SlidingExtraTicks
			else Constants.Tackle.StandingExtraTicks),
		start = self.time,
		reset = self.ball.resetCount,
		slide = slide,
		fromPlayer = fromPlayer,
	}
	if slide then
		actor.slideUntil, actor.slideDirection = self.time + 0.32, facing
		actor.stamina = math.max(0, actor.stamina - 0.055)
	end
	return true
end

function Match:resolveTackle(actor, slide: boolean, sweep)
	local victim = self.ball.owner
	if
		(victim and victim.side == actor.side)
		or self.ball.catchUntil > self.time
		or (self.ball.blockedActor == actor and self.ball.freeUntil > self.time)
	then
		return false
	end
	local contact, playable, reckless = Rules.tackleContact(actor, victim, self.ball.pos, slide, sweep)
	if contact == "miss" then
		return false
	end
	if contact == "foul" and self.academy and self.academy.intro then
		-- An illegal recovery cannot validate a duel or start a full-team restart.
		return false
	end
	if contact == "foul" then
		self.stats.fouls[Rules.index(actor.side)] += 1
		local carded = reckless and not self.academy
		if carded then
			actor.cards += 1
		end
		local kind, point = Rules.foulRestart(victim.pos, self.attackDir(victim.side))
		local card = if actor.cards >= 2 then "Red" elseif carded then "Yellow" else nil
		if self:canPlayAdvantage(victim, actor, kind, playable, card) then
			local advantage =
				self:newDecision("Advantage", victim.side, point, actor, victim, nil, slide, Tune.AdvantageTime)
			self.advantage, self.decision = advantage, advantage
			return true
		end
		local decision = if not self.academy
			then self:newDecision(kind, victim.side, point, actor, victim, card, slide, Tune.FoulPresentationTime)
			else nil
		if actor.cards >= 2 then
			actor.sentOff = true
			if not decision then
				actor.visual.model:Destroy()
			end
			if self.selected == actor then
				self:select(Footballers.nearest(self.home, victim.pos, actor, true))
			end
		end
		if decision then
			self:stopForDecision(decision)
		else
			self:queueRestart(kind, victim.side, point, Tune.FoulPresentationTime)
		end
		return true
	end
	if actor.pendingTackle then
		actor.actionContact = self.time - actor.pendingTackle.start
	end
	actor.actionBall = self.ball.pos
	if not victim and (slide or self.ball.vel.Magnitude > Constants.Tackle.LooseTrapSpeed) then
		local offside = self.offside
		if offside and actor.side == offside.side and offside.marked[actor] then
			self:collected(actor)
			return true
		end
		local direction = Math.unit(Math.planar(actor.actionDirection or actor.face), actor.face)
		self.ball:release(
			actor,
			direction * (if slide then 16 else 10) + Math.planar(self.ball.vel) * 0.32,
			self.time
		)
		self.ball:footContact(actor, "tackle", self.time, actor.actionBall, actor.actionFoot)
		self.offside, self.reception, self.shotSide = nil, nil, nil
		return true
	end
	self.ball:take(actor, self.time)
	self.ball.vel = actor.vel * 0.65 + Math.planar(self.ball.vel) * 0.20
	self.ball.touchAt = self.time + Constants.Ball.ControlSettleTime
	self.ball:footContact(actor, "tackle", self.time, actor.actionBall, actor.actionFoot)
	if victim and actor == self.playerCareerActor then
		self.playerCareerStats.tackles += 1
	end
	if victim then
		victim.stunUntil = self.time + 0.30
		self.ball.blockedActor, self.ball.freeUntil = victim, victim.stunUntil
	end
	if actor.side == "H" then
		self:select(actor, 0.9)
	end
	self:collected(actor)
	return true
end

function Match:stepTackles()
	for _, actor in self.actors do
		local tackle = actor.pendingTackle
		if not tackle then
			continue
		end
		if
			actor.sentOff
			or tackle.reset ~= self.ball.resetCount
			or tackle.start ~= actor.actionStart
			or actor.action ~= (if tackle.slide then "slide" else "tackle")
			or (self.academy and not self.academy:isActive())
		then
			actor.pendingTackle = nil
		else
			local success = false
			if self.time + 0.00001 >= tackle.at then
				success = self:resolveTackle(actor, tackle.slide, tackle.sweep)
			end
			if success or self.time + 0.00001 >= tackle.expires then
				actor.pendingTackle = nil
				if self.academy and tackle.fromPlayer then
					self.academy:onTackle(self, actor, tackle.slide, success)
				end
				if self.phase ~= "Playing" then
					return
				end
			else
				local carrier = self.ball.owner
				tackle.sweep = {
					ball = Math.planar(self.ball.pos - actor.pos),
					body = carrier and Math.planar(carrier.pos - actor.pos),
					carrier = carrier,
				}
			end
		end
	end
end

function Match:performFeint(actor, wanted: Vector3)
	local ball = self.ball
	if
		ball.owner ~= actor
		or actor.sentOff
		or ball.catchUntil > self.time
		or (actor.feintAt or 0) > self.time
		or (actor.stunUntil or 0) > self.time
		or actor.pendingTackle
		or self.pendingKick
	then
		return
	end
	if Math.planar(ball.pos - actor.pos).Magnitude > Skill.Reach or ball.pos.Y > Skill.Height then
		return
	end
	local aim = Math.planar(wanted)
	local direction = Math.unit(aim, actor.face)
	local heading = direction:Dot(actor.face)
	local style, move
	if aim.Magnitude < 0.08 then
		style, move = "soleStop", Skill.SoleStop
	elseif heading <= -0.42 then
		style, move = "dragBack", Skill.DragBack
	elseif heading < 0.48 then
		style, move = "rollOver", Skill.RollOver
	elseif heading < 0.91 then
		style, move = "stepOver", Skill.StepOver
	else
		style, move = "feint", Skill.BodyFeint
	end
	local right = Vector3.new(-actor.face.Z, 0, actor.face.X)
	local lateral = direction:Dot(right)
	local foot = if math.abs(lateral) > 0.23
		then math.sign(lateral)
		else (if actor.foot == "G" or actor.foot == "Left" then -1 else 1)
	actor.feintAt = self.time + Skill.Cooldown
	actor.stamina = math.max(0, actor.stamina - 0.035)
	Footballers.action(actor, style, self.time, move.duration, move.contact, direction)
	actor.actionFoot = foot
	actor.pendingFeint = {
		at = self.time + move.contact,
		reset = ball.resetCount,
		style = style,
		start = self.time,
		direction = direction,
		move = move,
	}
end

function Match:stepFeint(actor)
	local skill = actor.pendingFeint
	if not skill then
		return
	end
	local ball = self.ball
	if
		ball.owner ~= actor
		or skill.reset ~= ball.resetCount
		or actor.actionStart ~= skill.start
		or actor.action ~= skill.style
	then
		actor.pendingFeint = nil
	elseif self.time + 0.00001 >= skill.at then
		actor.pendingFeint = nil
		if Math.planar(ball.pos - actor.pos).Magnitude <= Skill.Reach and ball.pos.Y <= Skill.Height then
			local move = skill.move
			local inherited = Math.planar(ball.vel) * (move.keep * 0.38)
			local momentum = actor.vel * move.keep
			local drive = skill.direction * move.push * (0.86 + actor.stats.dribble * 0.26)
			actor.vel = momentum + drive * 0.27
			ball.vel = Math.limit(inherited + momentum * 0.40 + drive, 18)
			ball.touchAt = self.time + Skill.TouchRecovery
			actor.actionBall = ball.pos
			ball:footContact(actor, "dribble", self.time, ball.pos, actor.actionFoot)
			self.cue, self.event = "skill", self.event + 1
			if self.academy then
				self.academy:onFeint(self, actor)
			end
		end
	end
end

function Match:performSave(
	actor,
	catch: boolean,
	direction: Vector3?,
	point: Vector3?,
	lead: number?,
	smother: boolean?,
	modifier: number?
)
	local ball = self.ball
	if
		self.phase ~= "Playing"
		or not actor.keeper
		or actor.sentOff
		or actor.keeperPlay
		or Goalkeeper.backpass(actor, ball)
		or (ball.owner and (not smother or ball.owner.side == actor.side))
		or (actor.saveAt or 0) > self.time
	then
		return false
	end
	local keeperTune = Constants.Keeper
	local attack = self.attackDir(actor.side)
	local plan = Goalkeeper.plan(actor, point or ball.pos, attack, smother, modifier)
	if not plan then
		return false
	end
	plan.grip, plan.parry = catch, direction
	Goalkeeper.begin(
		actor,
		plan,
		self.time,
		math.clamp(lead or 0.12, keeperTune.MinimumLead, keeperTune.MaximumLead),
		ball
	)
	return true
end

function Match:stepKeeperSave(actor, plan, predictedContact: Vector3?)
	local ball, time = self.ball, self.time
	local forward = Vector3.xAxis * self.attackDir(actor.side)
	if Goalkeeper.backpass(actor, ball) then
		plan.attempted = true
		return
	end
	local previous = ball.pos
	if predictedContact then
		ball.pos = predictedContact
	end
	if not Goalkeeper.contact(plan, actor, ball, time, forward.X) then
		ball.pos = previous
		return
	end
	plan.attempted = true
	actor.actionBall = ball.pos
	local keeperTune = Constants.Keeper
	local speed = ball.vel.Magnitude
	local defendedShot = self.shotSide and self.shotSide ~= actor.side
	if
		defendedShot
		and (
			plan.dive
			or plan.style == "saveJump"
			or speed >= ReplayTune.MinimumSaveSpeed and (plan.smother or plan.style == "saveHigh")
		)
	then
		self:markReplay("Save", ball.pos, actor, ball.lastTouch, actor.side)
	end
	if plan.grip and (speed < 48 + (actor.stats.handling or actor.stats.keeping) * 13 or plan.smother) then
		plan.caught = ball.pos
		plan.gripAt = time
		actor.keeperHoldPoint = ball.pos
		if ball.owner then
			ball.owner.stunUntil = time + 0.20
		end
		ball:take(actor, time, true)
		ball.vel = Vector3.zero
		self:collected(actor)
	else
		local away = Math.unit(plan.parry and Math.planar(plan.parry) or forward, forward)
		local rebound = math.clamp(speed * 0.46, 14, keeperTune.ParrySpeed)
		local lift = if plan.punch then 10 elseif ball.pos.Y > keeperTune.HighBall then 4.0 else 6.0
		if plan.punch then
			rebound = math.clamp(speed * 0.60 + 5, 20, keeperTune.ParrySpeed)
		end
		ball:release(actor, away * rebound + Vector3.yAxis * lift, time)
		self.offside, self.reception = nil, nil
	end
	ball:recordContact("save", actor, actor.actionBall)
	if self.shotSide and self.shotSide ~= actor.side then
		self.stats.saves[Rules.index(actor.side)] += 1
	end
	self.shotSide = nil
	self.cue, self.event = "save", self.event + 1
end

function Match:updateKeeperHold(actor, release)
	local ball, kick = self.ball, release or self.pendingKick
	if ball.owner ~= actor or ball.catchUntil <= self.time then
		actor.keeperHoldPoint = nil
		return
	end
	local point = Goalkeeper.carryPoint(actor, self.time)
	if kick and kick.actor == actor and kick.keeperRelease then
		local progress = math.clamp((self.time - kick.start) / (kick.at - kick.start), 0, 1)
		local advance = progress * progress
		if kick.keeperRelease == "keeperThrow" then
			local shoulder = Vector3.new(-kick.direction.Z, 0, kick.direction.X)
				* (actor.actionFoot or 1)
				* (math.sin(math.pi * progress) * 0.32 + advance * 0.46)
			point = actor.pos
				+ kick.direction * (0.65 - math.sin(math.pi * progress) * 0.88 + advance * 0.15)
				+ shoulder
				+ Vector3.yAxis * (2.56 + advance * 0.64)
		else
			point = actor.pos + kick.direction * (0.68 + advance * 0.46) + Vector3.yAxis * (2.56 - advance * 2.10)
		end
	end
	actor.keeperHoldPoint = point
end

function Match:collected(actor)
	local offside = self.offside
	if offside and actor.side == offside.side and offside.marked[actor] then
		local decision = self:newDecision(
			"Offside",
			Rules.other(actor.side),
			actor.pos,
			actor,
			nil,
			nil,
			false,
			Tune.OffsidePresentationTime
		)
		decision.offsideLine = offside.line
		self:stopForDecision(decision)
		return
	end
	self.offside = nil
	self.playerCareerAssist = nil
	local reception = self.reception
	if reception and self.time <= reception.untilTime and actor ~= reception.from then
		local index = Rules.index(actor.side)
		if reception.side == actor.side then
			self.stats.passes[index] += 1
			if reception.from == self.playerCareerActor then
				self.playerCareerStats.passes += 1
				self.playerCareerAssist =
					{ receiver = actor, untilTime = self.time + Tune.PlayerCareerAssistWindow }
			end
		elseif not actor.keeper then
			self.stats.interceptions[index] += 1
		end
	end
	self.reception = nil
	if actor.side == "H" then
		self:select(actor, 0.75)
	end
end

function Match:markReplay(kind: string, point: Vector3, actor, other, side: string?)
	if self.mode ~= "Match" or not self.options or not self.options.presentation then
		return
	end
	local previous = self.replayIncident
	if
		previous
		and self.time - previous.at < ReplayTune.ConflictWindow
		and replayPriority[previous.kind] >= replayPriority[kind]
	then
		return
	end
	self.replayId = (self.replayId or 0) + 1
	self.replayIncident = {
		id = self.replayId,
		kind = kind,
		at = self.time,
		point = point,
		ballPoint = self.ball.pos,
		actorId = actor and actor.id,
		otherId = other and other.id,
		side = side,
	}
end

local function replaySnapshot(match)
	local incident = match.replayIncident
	if
		not incident
		or match.phase == "Menu"
		or match.phase == "Paused"
		or match.phase == "Fulltime"
		or match.phase == "Halftime"
	then
		return nil
	end
	local age = math.max(0, match.time - incident.at)
	local goal = incident.kind == "Goal"
	local duration = if goal then ReplayTune.GoalWindow else ReplayTune.LiveWindow
	local remaining = if goal then match.phaseAt - match.time else duration - age
	if remaining <= 0 or (goal and match.phase ~= "Goal") then
		return nil
	end
	return {
		id = incident.id,
		kind = incident.kind,
		age = age,
		point = incident.point,
		ballPoint = incident.ballPoint,
		actorId = incident.actorId,
		otherId = incident.otherId,
		side = incident.side,
		ready = not goal or age >= Celebration.SceneDuration,
		fullScreen = goal,
		duration = duration,
		availableFor = remaining,
	}
end

function Match:goal(side: string, position: Vector3)
	self:cancelKick()
	self.decision, self.advantage = nil, nil
	local index = Rules.index(side)
	self.score[index] += 1
	local scorer = self.ball.lastTouch
	if side == "H" and self.playerCareerStats then
		local assist = self.playerCareerAssist
		if scorer == self.playerCareerActor then
			self.playerCareerStats.goals += 1
		elseif assist and scorer == assist.receiver and self.time <= assist.untilTime then
			self.playerCareerStats.assists += 1
		end
	end
	self.playerCareerAssist = nil
	local label = labels.Goal
	self.goalScorer, self.celebrated = if scorer and scorer.side == side then scorer else nil, false
	if scorer then
		label ..= "  " .. scorer.name
		if scorer.side ~= side then
			label ..= " (c.s.c.)"
		end
	end
	self.phase, self.message, self.cue = "Goal", label, "goal"
	self.event += 1
	self.goalNext = Rules.other(side)
	local duration = Celebration.SceneDuration
	self.phaseAt = self.time
		+ duration
		+ (if self.options and self.options.presentation then ReplayTune.GoalWindow else 0)
	local leader = self.goalScorer or Footballers.nearest(self:team(side), position, nil, false)
	self:markReplay("Goal", position, scorer or leader, self:team(self.goalNext)[1], side)
	local emote =
		celebrations[(self.score[1] + self.score[2] + (leader and leader.index or 1) - 2) % #celebrations + 1]
	local margin = self.score[index] - self.score[3 - index]
	local variant = if scorer and scorer.side ~= side then "OwnGoal"
		elseif margin < 0 then "Chasing"
		elseif margin == 0 then "Equalizer"
		elseif margin == 1 and self.half >= 2 and self:nominalLimit() - self.clock <= 600 then "Winner"
		else "Goal"
	if variant == "OwnGoal" or variant == "Chasing" then
		emote = "Arms"
	end
	local scene = self:beginScene("Goal", {
		duration = duration,
		side = side,
		variant = variant,
		net = position,
		unlucky = if variant == "OwnGoal" then scorer else nil,
		actorId = leader and leader.id,
		point = leader and leader.pos or position,
		displayName = self.goalScorer and self.goalScorer.name,
	})
	MatchScenes.planGoal(scene, leader, self:team(side), self:team(self.goalNext), emote)
	-- A shot, header or volley can still be in follow-through as it crosses
	-- the line. Leave its timing, contact and leg data intact in that case.
	if leader and not scene.followThrough then
		local pose = Celebration.Poses[emote]
		Footballers.action(leader, pose.action, self.time, pose.duration)
	end
	self.goalCelebration = {
		id = scene.id,
		side = side,
		leader = leader,
		staging = scene,
		start = self.time,
		duration = duration,
		point = leader and leader.pos or position,
		emote = emote,
	}
	self.shotReaction, self.missReaction = nil, nil
	self.ball.owner = nil
	self.goalNetSide = math.sign(position.X)
	self:clearInput()
end

function Match:canChooseCelebration(): boolean
	local celebration, scorer = self.goalCelebration, self.goalScorer
	return self.phase == "Goal"
		and celebration ~= nil
		and scorer ~= nil
		and scorer.side == "H"
		and not self.celebrated
		and math.min(celebration.start + celebration.duration, self.phaseAt) - self.time
			>= Celebration.MinimumRemaining - 0.00001
end

function Match:chooseCelebration(id: number, emote: string): boolean
	if not self:canChooseCelebration() or id ~= self.goalCelebration.id then
		return false
	end
	local pose = Celebration.Poses[emote]
	if not pose then
		return false
	end
	local scene = self.goalCelebration.staging
	self.celebrated, self.goalCelebration.emote = true, emote
	scene.lateChoice = self.time - scene.at > 0.24
	-- Confirming the running gesture consumes the choice but never rewinds
	-- the capture, cancels the partner or changes the scoring clock.
	if scene.action ~= pose.action or scene.reserved then
		MatchScenes.chooseGoal(scene, pose.action, self.time)
		if not scene.followThrough then
			Footballers.action(self.goalScorer, pose.action, self.time, pose.duration)
		end
	end
	return true
end

function Match:resolveMiss(kind: string?, side: string?, collected)
	local shotReaction, ball = self.shotReaction, self.ball
	if not shotReaction then
		return nil
	end
	if ball.resetCount ~= shotReaction.reset or self.time - shotReaction.time > Celebration.MissWindow then
		self.shotReaction = nil
		return nil
	end
	local shooter = shotReaction.actor
	if ball.contactSequence > shotReaction.sequence and ball.contactKind == "post" then
		shotReaction.frame = ball.contactPosition
	end
	local recipient = collected or ball.owner
	local missed
	if kind == "GoalKick" and side ~= shooter.side then
		if math.abs(ball.pos.Z) <= Field.GoalHalfWidth + Celebration.MissLateralMargin then
			missed = if shotReaction.frame then "Post" else "Wide"
		end
	elseif shotReaction.frame and (kind or recipient or ball.vel.X * shotReaction.attack < -5) then
		missed = "Post"
	elseif
		ball.contactKind == "save"
		and ball.contactSequence > shotReaction.sequence
		and ball.contactActor ~= shooter.id
	then
		missed = "Saved"
	end
	if kind or recipient or missed then
		self.shotReaction = nil
	end
	if missed and not shooter.sentOff then
		local point = shotReaction.frame or (if missed == "Saved" then ball.contactPosition else ball.pos)
		return { cause = missed, actor = shooter, point = point }
	end
	return nil
end

function Match:presentMiss(miss)
	if not miss or self:sceneBlocksRestart() then
		return
	end
	local scene = self:beginScene("Miss", {
		duration = Celebration.MissDuration,
		actorId = miss.actor.id,
		face = miss.actor.face,
		side = miss.actor.side,
		point = miss.point,
		variant = miss.cause,
		displayName = miss.actor.name,
	})
	miss.id, miss.start = scene.id, self.time
	MatchScenes.planMiss(miss, self:team(miss.actor.side), self:team(Rules.other(miss.actor.side)))
	self.missReaction = miss
end

function Match:computePlayerCareerRating()
	local stats = self.playerCareerStats
	if stats then
		local rating = 6
			+ stats.goals * 1.15
			+ stats.assists * 0.85
			+ stats.shots * 0.10
			+ stats.passes * 0.045
			+ stats.tackles * 0.16
		if self.playerCareerActor and self.playerCareerActor.sentOff then
			rating -= 1.4
		end
		stats.rating = math.round(math.clamp(rating, 1, 10) * 10) / 10
	end
	return stats
end

function Match:finish()
	if self.phase == "Fulltime" then
		return
	end
	self:clearScene()
	self.decision, self.advantage = nil, nil
	self:cancelKick()
	local winner = if self.shootout
		then self.shootout.winner
		elseif self.score[1] > self.score[2] then "H"
		elseif self.score[2] > self.score[1] then "A"
		else nil
	if self.playerCareerStats then
		self:computePlayerCareerRating()
	elseif self.mode == "Match" then
		local records = self.matchRecords
		records.played += 1
		records.goals += self.score[1]
		local outcome = if winner == "H" then "wins" elseif winner == "A" then "losses" else "draws"
		records[outcome] += 1
	end
	self.phase, self.message, self.cue = "Fulltime", labels.Fulltime, "whistle"
	self.event += 1
	self.restart = nil
	self:clearInput()
	if self.mode == "Match" and self.options and self.options.presentation then
		local side = winner or "H"
		local leader = Footballers.nearest(self:team(side), self.ball.pos:Lerp(Vector3.zero, 0.35), nil, false)
		local other = leader and Footballers.nearest(self:team(Rules.other(side)), leader.pos, nil, false)
		local ending = self:beginScene("Fulltime", {
			duration = Scenes.FulltimeTime,
			side = winner,
			actorId = leader and leader.id,
			otherId = other and other.id,
			otherFacing = other and other.face,
			point = leader and leader.pos or Vector3.zero,
		})
		MatchScenes.planBreak(ending, leader, self:team(side), self:team(Rules.other(side)))
	end
end

function Match:nominalLimit(): number
	return if self.half <= 2
		then Tune.HalfSeconds * self.half
		else 2 * Tune.HalfSeconds + Tune.ExtraHalfSeconds * (self.half - 2)
end

function Match:advanceClock(dt: number, stopped: boolean)
	local elapsed = if stopped then dt else dt * (Tune.HalfSeconds * 2 / (self.duration * 60))
	local limit = self:nominalLimit()
	local previous = self.clock
	if stopped and self.addedTime == nil and self.clock < limit then
		self.stoppageSeconds += math.min(elapsed, limit - self.clock)
	end
	self.clock += elapsed
	if self.mode == "Match" and self.addedTime == nil and self.clock >= limit then
		self.addedTime = math.min(Tune.MaxAddedTime, math.round(self.stoppageSeconds / 60) * 60)
	end
	if self.playerCareerActor and not self.playerCareerActor.sentOff then
		local periodEnd = limit + (self.addedTime or 0)
		self.playerCareerSeconds += math.min(self.clock, periodEnd) - math.min(previous, periodEnd)
		self.playerCareerStats.minutes = math.floor(self.playerCareerSeconds / 60 + 0.00001)
	end
end

function Match:checkClock()
	if self.mode ~= "Match" then
		return false
	end
	local limit = self:nominalLimit() + (self.addedTime or 0)
	local penaltyPending = self.restart and self.restart.kind == "Penalty"
	local penaltyInFlight = self.penaltyFlightUntil and self.time < self.penaltyFlightUntil and not self.ball.owner
	if self.clock < limit or penaltyPending or penaltyInFlight then
		return false
	end
	self.clock = limit
	self:clearScene()
	self.restart, self.decision, self.advantage = nil, nil, nil
	local drawnCup = self.overtime and self.score[1] == self.score[2]
	if self.half == 1 or self.half == 3 or (self.half == 2 and drawnCup) then
		local message = if self.half == 2
			then "Prolongations"
			elseif self.half == 3 then "Mi-temps des prolongations"
			else labels.Halftime
		self.phase, self.message, self.cue = "Halftime", message, "whistle"
		self.event += 1
		self.phaseAt = self.time + Scenes.HalftimeTime
		self:clearInput()
		if self.options and self.options.presentation then
			local leader = Footballers.nearest(self.home, Math.point(0, -Field.HalfWidth), nil, false)
			local interval = self:beginScene("Halftime", {
				duration = Scenes.HalftimeTime,
				actorId = leader and leader.id,
				point = leader and leader.pos or Math.point(0, -32),
				variant = message,
			})
			MatchScenes.planBreak(interval, leader, self.home, self.away)
		else
			self.substitutions:atStoppage(self)
		end
	elseif self.half == 4 and drawnCup then
		self.phase = "Shootout"
		self:clearInput()
		self.shootout = Shootout.new(self)
	else
		self:finish()
	end
	return true
end

function Match:nextPeriod()
	self.clock = self:nominalLimit()
	self.half += 1
	self.periodStarted, self.stoppageSeconds, self.addedTime = false, 0, nil
	for _, actor in self.actors do
		actor.base = -actor.base
		actor.stamina = math.min(1, actor.stamina + (if self.half == 2 then 0.31 else 0.16))
	end
	self:queueRestart("Kickoff", if self.half % 2 == 1 then "H" else "A", Vector3.zero, kickoffPause, true)
end

function Match:render(cohort: number?, stream: boolean?)
	local ball = self.ball
	local restart = self.restart
	local displayBall, holder, holdWeight
	if self.academy and self.academy.intro and self.academy.refresh then
		cohort = nil
		self.academy.refresh = nil
	end
	if restart then
		displayBall, holder, holdWeight = Restarts.displayBall(restart, self.time, self.pendingKick)
	elseif ball.owner and ball.owner.keeper and ball.catchUntil > self.time then
		displayBall, holder, holdWeight = ball.pos, ball.owner, 1
	end
	-- The 30 Hz stream can sample either parity of a 60 Hz kick. Pair the
	-- first visible pose with the point of impact, even on a double tick.
	-- Catch up along the flight, never after a save, deflection or reset.
	local view = self.strikeView
	local strikeDelay = 0
	if view then
		local age = self.time - view.at
		if displayBall or restart or ball.owner or ball.pocket or ball.contactSequence ~= view.sequence
			or ball.resetCount ~= view.reset or age < 0 or age >= 0.145
			or (not view.first and age > Tune.Step + 0.00001)
		then
			self.strikeView = nil
		else
			view.first = view.first or age
			local t = math.clamp((age - view.first) / 0.12, 0, 1)
			local fade = 1 - t * t * (3 - 2 * t)
			local progress = 1 - fade * (view.first + Tune.Step) / (age + Tune.Step)
			displayBall = view.origin:Lerp(ball.pos, progress)
			strikeDelay = view.first * fade
		end
	end
	self.displayBall = ball:render(self.arena.ball, displayBall, stream)
	if self.officials and (not cohort or cohort % 2 == 0) then
		self.officials:render(self)
	end
	local scene = if self.scene and self.scene.phase == self.phase then self.scene else nil
	MatchScenes.renderOutgoing(scene, self.time)
	local decision = self.decision
	local goalCelebration = self.phase == "Goal" and self.goalCelebration
	local missedShot = scene and scene.kind == "Miss" and self.missReaction
	-- Do not keep one third of the squad at the old marks across a camera cut.
	local plan = restart and restart.preparation
	local cut = plan and (plan.skipCut or plan.cutAt)
	if cut and cut ~= restart.lastCut and self.time >= plan.start + cut then
		restart.lastCut, restart.refresh = cut, true
	end
	if restart and (restart.refresh or (not restart.settled and self.time >= restart.readyAt)) then
		cohort = nil
		restart.refresh = nil
		restart.settled = self.time >= restart.readyAt
	end
	for index, actor in self.actors do
		-- Visual cadence only. Six ticks cover both the 30 and 20 Hz cycles.
		-- Slow, distant off-ball actors can skip two poses. Moving back into
		-- contention, a strike, reception or save restores full rate immediately.
		if
			cohort
			and actor ~= self.selected
			and actor ~= ball.owner
			and not actor.keeperPlay
			and not (actor.actionEnd and actor.actionEnd > self.time)
			and (not self.reception or self.reception.target ~= actor)
			and not (scene and (actor.id == scene.actorId or actor.id == scene.partnerId or actor.id == scene.otherId or actor == scene.support or (scene.kind == "Intro" and actor.index <= 3)))
			and not decision
		then
			local distance = (actor.pos - ball.pos).Magnitude
			local slow = distance > Tune.DistantPoseRange and actor.vel.Magnitude < Tune.DistantPoseSpeed
			if distance > Tune.CloseActionRange and (index + cohort) % (if slow then 3 else 2) ~= 0 then
				continue
			end
		end
		if self.phase == "Menu" and not actor.visual then
			continue
		end
		local dismissed = actor.sentOff and decision and decision.card == "Red" and decision.offender == actor
		if not actor.sentOff or dismissed then
			local performing = actor.actionEnd and actor.actionEnd > self.time
			local speed = if self.phase == "Playing"
					or self.phase == "Shootout"
					or self.phase == "Penalty"
				then actor.vel.Magnitude
				else 0
			local origin, face, velocity = actor.pos, actor.face, actor.vel
			if actor.keeperPlay then
				speed, velocity = 0, Vector3.zero
			end
			local original = decision and decision.positions[actor]
			if dismissed and original then
				local age = self.time - decision.at
				local turn = math.clamp((age - 1.64) / 0.78, 0, 1)
				local settle = math.clamp((age - 0.26) / 0.46, 0, 1)
				local flank = if original.pos.Z < 0 then -Vector3.zAxis else Vector3.zAxis
				local awayFromContact =
					Math.unit(Math.planar(original.pos - decision.contactPoint), -original.face)
				local separation = awayFromContact * 1.44
				origin = original.pos + separation * (settle ^ 2 * (3 - 2 * settle)) + flank * (turn ^ 2 * 3.9)
				face = Math.unit(original.face:Lerp(flank, turn), flank)
				velocity = separation * (6 * settle * (1 - settle) / 0.46) + flank * (turn * 10)
				speed = velocity.Magnitude
			elseif original then
				local move = math.clamp(
					(self.time - decision.at - decision.duration * 0.43) / (decision.duration * 0.53),
					0,
					1
				)
				local ease = move * move * (3 - 2 * move)
				origin = original.pos:Lerp(actor.pos, ease)
				face = Math.unit(original.face:Lerp(actor.face, ease), actor.face)
				velocity = (actor.pos - original.pos) * (6 * move * (1 - move) / (decision.duration * 0.53))
				origin, face, velocity =
					RefereeReactions.blocking(decision, actor, self.time, origin, face, velocity)
				speed = math.min(22, velocity.Magnitude)
			end
			local contact, receive = actor.ballContact, actor.receiveContact
			local dribbled = if contact
					and contact.reset == ball.resetCount
					and contact.kind == "dribble"
				then contact
				else nil
			local received = if receive and receive.reset == ball.resetCount then receive else nil
			local tackle = actor.action == "tackle" or actor.action == "slide"
			local target = actor.actionBall
			if performing and actor.actionContact and not target then
				if not tackle or (actor.pendingTackle and ball.owner and ball.owner.side ~= actor.side) then
					target = ball.pos
				end
			end
			local mood
			if self.phase == "Goal" then
				mood = if self.goalNext == actor.side then "disappointed" else "satisfied"
			elseif self.phase == "Fulltime" then
				local margin = (self.score[1] - self.score[2]) * (if actor.side == "H" then 1 else -1)
				mood = if margin > 0 then "satisfied" elseif margin < 0 then "disappointed" else nil
			end
			local reaction = RefereeReactions.sample(
				decision,
				actor,
				self.time,
				self.phase,
				self.officials and self.officials.center.pos
			)
			if restart then
				local stagedPos, stagedFace, stagedVel, stagedReaction =
					Restarts.actorPose(restart, actor, self.time, self.pendingKick)
				if stagedPos and not original then
					origin, face, velocity = stagedPos, stagedFace, stagedVel
					speed = math.min(22, stagedVel.Magnitude)
				end
				reaction = reaction or stagedReaction
			end
			local scenePos, sceneFace, sceneVelocity, sceneReaction = MatchScenes.pose(scene, actor, self.time)
			if scenePos then
				origin, face, velocity = scenePos, sceneFace, sceneVelocity
				speed, performing = math.min(22, sceneVelocity.Magnitude), false
				reaction = sceneReaction or reaction
			end
			reaction = reaction or Restarts.wallPose(restart, actor, self.time)
			local kick = self.pendingKick
			if kick and kick.actor == actor and kick.freeKickRunUp then
				origin, velocity = Restarts.freeKickRunUpPose(kick, self.time)
				face = kick.direction
				speed = velocity.Magnitude
			elseif kick and kick.actor == actor and kick.penalty then
				origin, face, velocity = Penalty.runupPose(kick.penalty, self.time)
				speed = velocity.Magnitude
			end
			local shootoutStrike = self.shootout and self.shootout.pendingStrike
			if shootoutStrike and shootoutStrike.taker == actor then
				origin, face, velocity = Penalty.runupPose(shootoutStrike, self.time)
				speed = velocity.Magnitude
			end
			local visualAction = if performing then actor.action else nil
			local visualActionAge = if performing then self.time - actor.actionStart else nil
			if strikeDelay > 0 and visualActionAge and actor == view.taker and actor.actionStart == view.actionStart then
				visualActionAge -= strikeDelay
			end
			if goalCelebration then
				local spot, heading, movement, pose =
					MatchScenes.goalPose(goalCelebration.staging, actor, self.time)
				if spot then
					origin, face, velocity = spot, heading, movement
					speed = velocity.Magnitude
					if actor == goalCelebration.leader or not performing then
						reaction = pose
					end
					if actor == goalCelebration.leader and not goalCelebration.staging.followThrough then
						-- The celebration is entirely driven by the staging timeline.
						-- Mixing FootballGesture with the capture caused double jumps.
						visualAction, visualActionAge, performing = nil, nil, false
					end
				end
			elseif
				missedShot
				and not performing
				and not reaction
				and not (kick and kick.actor == actor)
				and not (self.reception and self.reception.target == actor)
				and not (restart and restart.taker == actor)
			then
				reaction = MatchScenes.missPose(
					missedShot,
					actor,
					self.time,
					self.phase == "Playing",
					speed,
					ball.owner,
					ball.pos
				)
			end
			-- Read the existing tactical plan. This layer must never select
			-- another receiver or generate an extra command for the AI.
			local support = self.phase == "Playing" and self.ai.support and self.ai.support[actor.side]
			local run = support and support.owner == ball.owner and support.runs and support.runs[actor]
			local following = self.phase == "Playing" and self.reception and self.reception.from == actor and not ball.owner
			Arena.pose(actor.visual, origin, face, speed, self.time, visualAction, visualActionAge, {
				stream = stream,
				checkRun = if run and actor ~= self.selected and speed > 6 and ball.owner
					then ball.owner.visual and ball.owner.visual.motionId else nil,
				watchPass = if following or run then ball.pos else nil,
				velocity = velocity,
				mood = mood,
				reaction = reaction,
				wallLift = Math.freeKickWallLift(actor.wallJumpAt, self.time),
				heldBall = if holder == actor then displayBall else nil,
				holdWeight = if holder == actor then holdWeight else nil,
				carrying = ball.owner == actor,
				retreat = ball.owner == actor and actor.retreatAt == self.time and actor.protect,
				calling = self.phase == "Playing" and self.selected == actor and ball.owner ~= nil
					and ball.owner ~= actor and ball.owner.side == actor.side
					and ((not self.playerCareerActor and self.callUntil > self.time)
						or (self.playerCareerActor == actor and self.careerRequest ~= nil
							and self.careerRequest.status == "Pending" and self.careerRequest.kind ~= "shoot")),
				penaltyWait = restart and restart.kind == "Penalty" and restart.taker == actor and not kick
					and self.time - restart.readyAt,
				keeperReady = actor.keeper and not performing and self.phase == "Playing" and ball.owner ~= actor,
				keeperAlert = actor.keeperAlert,
				keeperScan = actor.keeperScan,
				keeperPunch = actor.keeperPlay and actor.keeperPlay.punch,
				sprint = actor.sprint,
				jockey = actor.jockey,
				touchTime = dribbled and dribbled.time,
				touchBall = dribbled and dribbled.position,
				touchFoot = dribbled and dribbled.foot,
				nextTouchTime = if ball.owner == actor then ball.touchAt else nil,
				predictedFoot = if ball.owner == actor then ball.touchLeg else nil,
				approach = if self.reception
						and self.reception.target == actor
						and not ball.owner
						and not performing
					then ball.pos
					else nil,
				ballVelocity = if ball.owner == actor or (self.reception and self.reception.target == actor)
					then ball.vel
					else nil,
				receiveTime = received and received.time,
				receiveBall = received and received.position,
				receiveFoot = received and received.foot,
				footfalls = self.phase == "Playing",
				oneTouch = performing
					and self.pendingKick ~= nil
					and self.pendingKick.actor == actor
					and not self.pendingKick.wasOwner
					and not self.pendingKick.heading
					and not self.pendingKick.restart,
				contactTime = if performing then actor.actionContact else nil,
				actionDuration = if performing then actor.actionEnd - actor.actionStart else nil,
				actionDirection = if performing then actor.actionDirection else nil,
				actionFoot = if performing then actor.actionFoot else nil,
				kickStyle = if performing then actor.kickStyle else nil,
				kickPower = if performing then actor.kickPower else nil,
				ballPosition = if performing then target elseif ball.owner == actor then ball.pos else nil,
			})
		end
	end
end

-- Intercept with the normal locomotion and contact rules. Never grant the ball,
-- and never issue a tackle against a carrier who has just received it.
local function cutLane(match, actor)
	local order, ball = match.interception, match.ball
	if
		match.time >= order.expires
		or order.turn ~= ball.controlTurn
		or actor ~= order.actor
		or (actor.stunUntil or 0) > match.time
		or actor.pendingTackle
		or (ball.owner and ball.owner.side == "H")
	then
		match.interception = nil
		return
	end
	local gap = Math.planar(ball.pos - actor.pos)
	if gap.Magnitude > Constants.Desktop.InterceptionRange then
		return
	end
	local approach
	if ball.owner then
		approach = gap + ball.owner.vel * 0.11 - Math.unit(gap) * 1.4
	else
		local speed = Math.planar(ball.vel)
		local t = math.clamp(-gap:Dot(speed) / math.max(speed:Dot(speed), 1), 0, 0.46)
		approach = Math.planar(FootballAI.projectBall(ball, t) - actor.pos)
	end
	local intent = actor.intent
	if intent:Dot(Math.unit(approach)) < -0.6 then
		match.interception = nil
		return
	end
	actor.intent = Math.limit(approach * 0.65 + intent * 0.35, 1)
	actor.jockey = true
end

function Match:applyPlayerInput()
	local selected = self.selected
	if not selected or selected.sentOff then
		return
	end
	local active = self.time - self.inputAt < Constants.Player.InputTimeout
	local possession = self.ball.owner
	selected.intent = if active then self.input else Vector3.zero
	selected.sprint = active and self.sprint
	selected.protect = active and self.protect and possession == selected
	selected.jockey = active and self.protect and possession ~= selected
	-- Pull back on the protection control to give ground while still
	-- looking at the defender. A regular directional turn stays free.
	if selected.protect and selected.intent:Dot(selected.face) < -0.22 and not self.pendingKick then
		local aim = selected.face
		local best = Constants.Player.RetreatMark
		for _, other in self.actors do
			if other.side ~= selected.side and not other.sentOff then
				local delta = other.pos - selected.pos
				local d = delta.Magnitude
				if d > 0.1 and d < best and delta:Dot(selected.face) > d * 0.52
					and delta:Dot(selected.intent) < -0.22 * d then
					aim, best = delta.Unit, d
				end
			end
		end
		selected.lookAt = aim
		selected.retreatAt = self.time
	end
	if not possession and not self.academy and not self.playerCareerActor then
		Passing.approach(self, selected)
	end
	if self.interception then
		cutLane(self, selected)
	end
	if selected.jockey then
		local about = if possession and possession.side ~= selected.side then possession.pos else self.ball.pos
		selected.lookAt = Math.unit(Math.planar(about - selected.pos), selected.face)
		selected.sprint = false
	end
end

-- A short first-time command is tied to one intended receiver and one ball flight.
-- Authorisation is still checked here, at the beginning of the gesture, and at impact.
function Match:stepFirstTouch()
	local order = self.nextKick
	if not order then
		return
	end
	local actor, ball = order.actor, self.ball
	if
		self.phase ~= "Playing"
		or self.restart
		or self.time > order.expires
		or actor ~= self.selected
		or ball.resetCount ~= order.reset
		or actor.sentOff
		or self.pendingKick
		or (ball.owner and ball.owner ~= actor)
		or (not ball.owner and (self.reception ~= order.flight or ball.lastTouch ~= order.from))
		or (actor.stunUntil or 0) > self.time
		or (actor.slideUntil or 0) > self.time
	then
		self.nextKick = nil
		return
	end
	if
		self:performKick(
			actor,
			order.kind,
			order.power,
			order.direction,
			nil,
			order.assist,
			nil,
			nil,
			nil,
			nil,
			order.cursor
		)
	then
		self.nextKick = nil
	end
end

function Match:step(dt: number)
	if self.phase == "Preparing" then
		return
	end
	if self.phase == "Paused" or self.phase == "Menu" or (self.phase == "Fulltime" and not self.scene) then
		return
	end
	if self.academy and self.academy.intro then
		dt *= self.academy:tempo(self)
	end
	self.time += dt
	self:updateScene()
	if self.careerRequest then
		self:updateCareerRequest()
	end
	if self.phase == "Fulltime" then
		return
	end
	self:updateDecision()
	-- Account for the interval preceding the contact using the phase it actually occupied.
	if not self.academy then
		if self.phase == "Playing" then
			self:advanceClock(dt, false)
		elseif self.periodStarted and (self.restart or self.phase == "Goal") then
			self:advanceClock(dt, true)
		end
	end
	if self.academy and self.academy:checkTime(self, dt) then
		self:cancelKick()
		return
	end
	if self.officials then
		self.officials:step(self, dt)
	end
	if self.phase == "Shootout" then
		if self.shootout:step(self, dt) then
			self:finish()
		end
		return
	end
	self:stepFirstTouch()
	self:stepKick()
	if self.phase == "Playing" then
		self:stepTackles()
	end
	if self.phase ~= "Playing" then
		if self.restart then
			if self.decision or not self:checkClock() then
				self:stepRestart()
			end
		elseif self.phase == "Goal" then
			self.ball:stepGoal(self.goalNetSide, self.time, dt)
			if self.time >= self.phaseAt and not self:checkClock() then
				self:queueRestart("Kickoff", self.goalNext, Vector3.zero, kickoffPause, true)
			end
		elseif self.phase == "Halftime" and self.time >= self.phaseAt then
			self:nextPeriod()
		end
		return
	end
	self:applyPlayerInput()
	if self.academy then
		if self.selected then
			self:stepFeint(self.selected)
		end
		self.academy:step(self, dt)
		return
	end
	local selected = self.selected
	local penalty = self.penaltyShot
	if not Penalty.isInFlight(penalty, self.ball, self.time) then
		self.penaltyShot, penalty = nil, nil
	end
	if self.time >= self.aiTime then
		self.aiTime = self.time + Tune.AIInterval
		debug.profilebegin("PleinAxe AI")
		self.ai:think(self, Tune.AIInterval)
		debug.profileend()
		if self.phase ~= "Playing" then
			return
		end
		if
			not self.playerCareerActor
			and not self.ball.owner
			and self.time >= self.selectionLock
			and self.ball.vel.Magnitude < Selection.AutoBallSpeed
			and self.ball.pos.Y <= BallTune.ControlHeight
			and selected
			and not selected.keeper
			and (
				self.input.Magnitude <= Selection.AutoMovementLimit
				or self.time - self.inputAt >= Constants.Player.InputTimeout
			)
		then
			local nextActor, cost, currentCost = self:switchCandidate(Vector3.zero)
			if nextActor and not nextActor.keeper and cost + Selection.AutoMargin < currentCost then
				self:select(nextActor, Selection.AutoLock)
			end
		end
	end
	for _, actor in self.actors do
		self:stepFeint(actor)
		if penalty and actor == penalty.keeper and not actor.keeperPlay then
			local lateral = if penalty.defending
					and self.time - self.inputAt < Constants.Player.InputTimeout
				then self.input.Z
				else 0
			Penalty.keeperShuffle(actor, penalty.attack, lateral, dt)
			if not penalty.defending and self.time >= penalty.reactAt then
				Penalty.dive(penalty, self.ball, self.time)
			end
			continue
		end
		if self.pendingKick and self.pendingKick.actor == actor then
			actor.lookAt = self.pendingKick.direction
		elseif actor.keeper then
			self.ai:faceKeeper(self, actor)
		end
		if actor.wallJumpAt and self.time < actor.wallJumpAt + Piece.FreeKick.WallJumpTime then
			actor.vel = Vector3.zero
		elseif not actor.keeperPlay or not Goalkeeper.move(actor, actor.keeperPlay, self.time, dt) then
			actor.wallJumpAt = nil
			Footballers.move(actor, dt, self.time, self.ball.owner == actor)
		end
	end
	debug.profilebegin("PleinAxe Separation")
	Footballers.separate(self.actors)
	debug.profileend()
	for _, actor in { self.home[1], self.away[1] } do
		if actor.keeperPlay then
			local contact = if penalty and actor == penalty.keeper
				then Penalty.atPlane(penalty, self.ball, actor.keeperPlay.point.X, dt)
				else nil
			self:stepKeeperSave(actor, actor.keeperPlay, contact)
		end
		self:updateKeeperHold(actor)
	end
	if not penalty then
		self.ai:reactKeepers(self)
	end
	local contact = self.ball.contactSequence
	debug.profilebegin("PleinAxe Ball")
	local _, collected, kind, side, point =
		self.ball:step(self.actors, self.time, dt, Rules.boundary, if self.attackDir("H") == 1 then "H" else "A")
	debug.profileend()
	if self.playerCareerAssist and self.ball.lastTouch and self.ball.lastTouch.side ~= "H" then
		self.playerCareerAssist = nil
	end
	if self:resolveAdvantage(kind, side) then
		return
	end
	if kind ~= "Goal" and self.ball.contactSequence > contact and self.ball.contactKind == "post" then
		local shooter = (self.shotReaction and self.shotReaction.actor) or self.ball.lastTouch
		self:markReplay("Post", self.ball.contactPosition, shooter, nil, shooter and shooter.side)
	end
	if kind == "Goal" then
		self:goal(side, point)
	elseif kind then
		local miss = self:resolveMiss(kind, side, collected)
		local crossing = self.ball.pos
		if
			miss
			and miss.cause == "Wide"
			and math.abs(crossing.Z) <= Field.GoalHalfWidth + ReplayTune.ChanceMargin
			and crossing.Y <= Field.GoalHeight + ReplayTune.ChanceMaxHeightAboveBar
		then
			self:markReplay("Chance", crossing, miss.actor, self:team(side)[1], miss.actor.side)
		end
		self:queueRestart(kind, side, point, Tune.KickoffPause)
		self:presentMiss(miss)
		self.cue = "whistle"
	elseif collected then
		self:presentMiss(self:resolveMiss(nil, nil, collected))
		self:collected(collected)
	else
		self:presentMiss(self:resolveMiss(nil, nil, nil))
	end
	if self.ball.owner then
		self.stats.possession[Rules.index(self.ball.owner.side)] += dt
	end
	if self.phase == "Playing" then
		self:checkClock()
	end
end

function Match:action(
	name: string,
	power: number,
	direction: Vector3,
	assist: number,
	curve: number?,
	style: string?,
	cursor: Vector3?
)
	if self.phase == "Goal" and name == "celebrate" then
		if self:canChooseCelebration() then
			local current = self.goalCelebration
			local emote = if direction.Z > 0.23
				then "Arms"
				elseif direction.Z < -0.23 then "Fist"
				elseif current.emote == "Jump" then "Salute"
				else "Jump"
			self:chooseCelebration(current.id, emote)
		end
		return
	end
	if self.phase == "Shootout" then
		self.shootout:action(self, name, power, direction)
		return
	end
	local actor = self.selected
	if not actor or actor.sentOff then
		return
	end
	if self.restart and actor == self.restart.taker then
		local freeKick = self.restart.kind == "FreeKick"
		self:performKick(
			actor,
			name,
			power,
			direction,
			nil,
			assist,
			nil,
			nil,
			if freeKick then curve else nil,
			if freeKick then style else nil,
			cursor
		)
		return
	end
	if self.academy and self.academy.intro and not self.academy:allows(name) then
		return
	end
	if self.phase ~= "Playing" or (self.academy and not self.academy:isActive()) then
		return
	end
	local penalty = self.penaltyShot
	if
		penalty
		and penalty.defending
		and actor == penalty.keeper
		and Penalty.isInFlight(penalty, self.ball, self.time)
	then
		if name == "keeper" or name == "tackle" or name == "slide" then
			local aim = if math.abs(direction.Z) > 0.06 then direction.Z else self.input.Z
			Penalty.dive(penalty, self.ball, self.time, math.clamp(aim, -1, 1))
		end
		return
	end
	self.nextKick = nil
	if name == "switch" then
		self:changePlayer(direction)
		if self.academy and self.selected ~= actor then
			self.academy:onSwitch(self, actor, self.selected, direction)
		end
	elseif name == "intercept" then
		local ball = self.ball
		local last = ball.owner or ball.lastTouch
		if
			last
			and last.side == "A"
			and not actor.keeper
			and (actor.interceptAt or 0) <= self.time
			and not self.pendingKick
			and (ball.pos - actor.pos).Magnitude <= Constants.Desktop.InterceptionRange
		then
			actor.interceptAt = self.time + Constants.Desktop.InterceptionCooldown
			self.interception =
				{ actor = actor, turn = ball.controlTurn, expires = self.time + Constants.Desktop.ApproachWindow }
		end
	elseif name == "tackle" or name == "slide" then
		self.interception = nil
		self:performTackle(actor, name == "slide", true, direction)
	elseif name == "press" then
		self.pressUntil = self.time + 2.3
	elseif name == "keeper" then
		self.keeperUntil = self.time + 2.5
	elseif careerCalls[name] and self.playerCareerActor then
		if actor == self.playerCareerActor then
			self:openCareerRequest(careerCalls[name])
		end
	elseif name == "call" then
		self.callUntil = self.time + 2.1
	elseif name == "feint" then
		self:performFeint(actor, direction)
	elseif actor.keeper and self.ball.owner == actor and self.ball.catchUntil > self.time then
		if name == "pass" or name == "through" then
			local target = self:getTarget(actor, name, direction, cursor, assist)
			self:performKick(actor, "throw", math.min(power, 0.62), direction, target, assist)
		elseif shot[name] or pass[name] or name == "clear" then
			self:performKick(actor, "clear", power, direction, nil, assist)
		end
	else
		if not self:performKick(actor, name, power, direction, nil, assist, nil, nil, nil, nil, cursor) then
			local ball, flight = self.ball, self.reception
			local relay = name == "pass" or name == "through" or name == "cross"
			local window = if relay then Constants.Passing.BufferTime else Tune.FirstTouchWindow
			local range = if relay then Constants.Passing.BufferRange else Tune.FirstTouchRange
			if
				not self.academy
				and not self.pendingKick
				and not actor.keeper
				and (shot[name] or name == "pass" or name == "through" or name == "cross")
				and not ball.owner
				and flight
				and flight.target == actor
				and flight.side == "H"
				and flight.untilTime >= self.time
				and ball.lastTouch == flight.from
				and (actor.pos - ball.pos).Magnitude <= range
				and (actor.pos - ball.pos):Dot(ball.vel - actor.vel) > 0
			then
				self.nextKick = {
					actor = actor,
					flight = flight,
					cursor = cursor,
					from = flight.from,
					reset = ball.resetCount,
					kind = name,
					power = power,
					direction = direction,
					assist = assist,
					expires = self.time + window,
				}
			end
		end
	end
end

function Match:snapshot(compact: boolean?)
	local selected = self.selected
	local owner = self.ball.owner
	local total = math.max(0.001, self.stats.possession[1] + self.stats.possession[2])
	local percentage = if total > 0.001 then math.floor(self.stats.possession[1] / total * 100 + 0.5) else 50
	local displayClock = if self.addedTime
		then math.min(self.clock, self:nominalLimit() + self.addedTime)
		else self.clock
	local restart = self.restart
	local penaltyStrike = restart
		and self.pendingKick
		and self.pendingKick.restart == restart
		and self.pendingKick.penalty
	local penaltyFlight = if self.phase == "Playing"
			and Penalty.isInFlight(self.penaltyShot, self.ball, self.time)
		then self.penaltyShot
		else nil
	local careerStats = self:computePlayerCareerRating()
	local decision = self.decision
	local scene = if self.scene and self.scene.phase == self.phase then self.scene else nil
	local restartBlocked = self:sceneBlocksRestart()
	local nextActor = if self.phase == "Playing"
			and not (penaltyFlight and penaltyFlight.defending)
			and not (self.academy and not self.academy:isActive())
		then self:switchCandidate(Vector3.zero, self:validSelectionPreview())
		else nil
	self.selectionPreview = if nextActor
		then { from = selected, target = nextActor, owner = owner, time = self.time }
		else nil
	local goal = self.goalCelebration
	local showingGoal = self.phase == "Goal"
		and goal
		and self.time < math.min(goal.start + goal.duration, self.phaseAt)
	local miss = self.missReaction
	local showingMiss = miss
		and self.time - miss.start < Celebration.MissDuration
		and (self.phase == "Playing" or self.phase == "GoalKick" or self.phase == "Corner")
	return {
		phase = self.phase,
		launchId = self.launchId,
		squadStaged = self.stageDeadline ~= nil,
		clock = math.floor(displayClock + 0.000001),
		addedTime = self.addedTime or 0,
		half = self.half,
		scene = scene and MatchScenes.snapshot(scene, self.time),
		replay = replaySnapshot(self),
		breakSeconds = if self.phase == "Halftime" then math.ceil(math.max(0, self.phaseAt - self.time)) else nil,
		score = self.score,
		home = self.homeClub,
		away = self.awayClub,
		homeKit = self.homeKit,
		awayKit = self.awayKit,
		selected = selected and selected.id,
		nextSelected = nextActor and nextActor.id,
		selectedName = selected and selected.name,
		selectedNumber = selected and (selected.shirtNumber or selected.number),
		stamina = selected and selected.stamina or 1,
		possession = owner and owner.side,
		lastSide = if not owner and self.ball.lastTouch then self.ball.lastTouch.side else nil,
		controlTurn = self.ball.controlTurn,
		ownerId = owner and owner.id,
		message = self.message,
		event = self.event,
		substitutionId = self.substitutionId,
		canCelebrate = self:canChooseCelebration(),
		goalCelebration = if showingGoal
			then {
				id = goal.id,
				side = goal.side,
				actorId = goal.leader and goal.leader.id,
				age = self.time - goal.start,
				duration = goal.duration,
				emote = goal.emote,
				canChoose = self:canChooseCelebration(),
				point = goal.point,
			}
			else nil,
		missReaction = if showingMiss
			then {
				id = miss.id,
				actorId = miss.actor.id,
				age = self.time - miss.start,
				cause = miss.cause,
				point = miss.point,
			}
			else nil,
		cue = self.cue,
		kickCue = if self.kickCueEvent == self.event then self.kickCue else nil,
		decision = if decision
			then {
				id = decision.id,
				kind = decision.kind,
				side = decision.side,
				direction = decision.direction,
				assistantSide = decision.assistantSide,
				point = decision.contactPoint,
				restartPoint = decision.restartPoint,
				age = self.time - decision.at,
				duration = decision.duration,
				stage = RefereeReactions.stage(decision, self.time - decision.at),
				canSkip = decision.kind ~= "Advantage" and self.time - decision.at >= Tune.DecisionSkipAfter,
				card = decision.card,
				warning = decision.warning,
				offender = decision.offender and decision.offender.name,
				offenderId = decision.offender and decision.offender.id,
				victim = decision.victim and decision.victim.name,
				victimId = decision.victim and decision.victim.id,
				exchange = decision.exchange,
			}
			else nil,
		mode = self.mode,
		records = if self.phase == "Menu" then self.academyRecords else nil,
		matchRecords = if self.phase == "Menu" or self.phase == "Fulltime" then self.matchRecords else nil,
		restart = if restart
			then {
				kind = restart.kind,
				id = restart.id,
				preparation = if restartBlocked then nil else Restarts.presentation(restart, self.time),
				opening = restart.kind == "Kickoff" and self.half == 1 and not self.periodStarted,
				side = restart.side,
				takerId = restart.taker and restart.taker.id,
				ready = self:restartReady(),
				wallCount = if restart.wall then #restart.wall else nil,
				aim = if (restart.kind == "FreeKick" and (not self.academy or self.academy.id == "free_kick"))
						or restart.kind == "Penalty"
					then {
						facing = Math.unit(
							Math.point(Field.HalfLength * self.attackDir(restart.side), 0) - restart.point,
							Vector3.xAxis * self.attackDir(restart.side)
						),
						age = math.max(0, self.time - restart.readyAt),
						windup = self.pendingKick ~= nil and self.pendingKick.restart == restart,
						runup = penaltyStrike ~= nil and penaltyStrike ~= false,
						direction = penaltyStrike and penaltyStrike.direction,
						pulse = penaltyStrike and penaltyStrike.pulse,
						grade = penaltyStrike and penaltyStrike.grade,
						defending = self:penaltyDefender() ~= nil,
					}
					else nil,
				seconds = math.ceil(math.max(0, restart.autoAt - self.time)),
				canTake = self.phase ~= "Paused"
					and not restartBlocked
					and restart.side == "H"
					and self.selected == restart.taker,
			}
			else nil,
		academy = self.academy and self.academy:snapshot(),
		substitutions = if self.phase == "Paused"
				and not self.shootout
				and not self.academy
				and not self.playerCareerActor
			then self.substitutions:snapshot(self)
			else nil,
		shootout = self.shootout and self.shootout:snapshot(self.time),
		penaltyFlight = if penaltyFlight
			then {
				side = penaltyFlight.taker.side,
				facing = Vector3.xAxis * penaltyFlight.attack,
				keeperId = penaltyFlight.keeper.id,
				pulse = penaltyFlight.pulse,
				grade = penaltyFlight.grade,
				defending = penaltyFlight.defending,
			}
			else nil,
		playerCareerMatch = careerStats and table.clone(careerStats),
		playerCareerRequest = careerRequestSnapshot(self),
		playerCareerRequestCanAsk = if self.playerCareerActor then self:careerRequestCarrier() ~= nil else nil,
		stats = if compact and self.phase == "Playing"
			then nil
			else {
				shots = self.stats.shots,
				passes = self.stats.passes,
				fouls = self.stats.fouls,
				saves = self.stats.saves,
				interceptions = self.stats.interceptions,
				possession = { percentage, 100 - percentage },
			},
	}
end

return Match
