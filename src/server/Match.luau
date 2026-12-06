local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Config = require(Shared.Config)
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Academy = require(script.Parent.Academy)
local Arena = require(script.Parent.Arena)
local Ball = require(script.Parent.Ball)
local FootballAI = require(script.Parent.FootballAI)
local Footballers = require(script.Parent.Footballers)
local Goalkeeper = require(script.Parent.Goalkeeper)
local Lineup = require(script.Parent.Lineup)
local Officials = require(script.Parent.Officials)
local RefereeReactions = require(script.Parent.RefereeReactions)
local Restarts = require(script.Parent.Restarts)
local Rules = require(script.Parent.Rules)
local Shootout = require(script.Parent.Shootout)
local Penalty = require(script.Parent.Penalty)
local Substitutions = require(script.Parent.Substitutions)

local Field, Tune, Piece = Constants.Field, Constants.Match, Constants.SetPiece
local Skill, Selection, BallTune = Constants.Skill, Constants.Selection, Constants.Ball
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
local celebrations = { "celebrate", "victoryArms", "fistPump" }
local noOffside = { Touch = true, Corner = true, GoalKick = true }
local kickoffPause = 1.15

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

function Match.new(arena)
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
	if arena.model then
		self.officials = Officials.new(arena.model)
	end
	self:createTeams()
	if self.officials then
		self.officials:reset(self)
	end
	return self
end

function Match:team(side: string)
	return if side == "H" then self.home else self.away
end

function Match:createTeams()
	self.selectionPreview = nil
	self.arena.footballers:ClearAllChildren()
	self.home = Config.newTeam("H", self.homeClub, self.homeKit, self.formation)
	self.away = Config.newTeam("A", self.awayClub, self.awayKit, "4-3-3")
	local bench = Config.newBench("H", self.homeClub, self.homeKit)
	if self.options and self.mode == "Match" then
		self.home, bench =
			Lineup.apply(self.home, bench, self.options.lineup, self.options.instructions, self.formation)
	end
	self.playerCareerActor = if self.playerCareer
		then Config.customizeCareerPlayer(self.home, bench, self.playerCareer)
		else nil
	self.substitutions = Substitutions.new(bench, Config.newBench("A", self.awayClub, self.awayKit))
	self.actors = table.clone(self.home)
	for _, actor in self.away do
		table.insert(self.actors, actor)
	end
	for _, actor in self.actors do
		actor.intent = Vector3.zero
		actor.cards = 0
		actor.matchPace = if self.mode == "Match" then Constants.Player.MatchPace else nil
		actor.visual = Arena.spawnFootballer(self.arena, actor)
		Arena.pose(actor.visual, actor.pos, actor.face, 0, self.time)
	end
	self.selected = self.playerCareerActor or self.home[#self.home]
end

function Match:clearInput()
	self.input = Vector3.zero
	self.inputAt = -1
	self.sprint = false
	self.protect = false
end

function Match:select(actor, lock: number?)
	if self.playerCareerActor and actor ~= self.playerCareerActor then
		return
	end
	if actor and actor.side == "H" and not actor.sentOff then
		if self.selected ~= actor then
			if self.selected then
				self.selected.protect, self.selected.jockey = false, false
			end
			self.selected = actor
			self.selectionPreview = nil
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
		if actor.sentOff then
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

function Match:start(options)
	self:cancelKick()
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
	self.careerRequest = nil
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
	self.presentationStart = nil
	self.score, self.stats = { 0, 0 }, newStats()
	self.pressUntil, self.keeperUntil, self.callUntil = 0, 0, 0
	self.ai = FootballAI.new()
	self:createTeams()
	if self.mode == "Academy" or self.mode == "FreeArena" then
		self.academy = Academy.new(self, options.drill, self.academyRecords)
	else
		if options.presentation then
			self.presentationStart = self.time
		end
		self:queueRestart(
			"Kickoff",
			"H",
			Vector3.zero,
			if options.presentation then Tune.PresentationTime else kickoffPause,
			true
		)
	end
	if self.officials then
		self.officials:reset(self)
	end
end

function Match:menu()
	self:cancelKick()
	local rebuildTeams = self.academy ~= nil or self.playerCareerActor ~= nil
	self.playerCareer, self.playerCareerStats, self.playerCareerAssist = nil, nil, nil
	self.playerCareerSeconds = 0
	if self.academy then
		self.academy:destroy()
		self.academy = nil
	end
	if rebuildTeams then
		self:createTeams()
	end
	self.phase, self.message = "Menu", ""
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
		for _, actor in self.actors do
			if actor.keeperPlay and not actor.keeperPlay.attempted then
				actor.keeperPlay.attempted = true
			end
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
	message: string?
)
	self:cancelKick()
	for _, keeper in { self.home[1], self.away[1] } do
		if keeper.keeperPlay then
			keeper.keeperPlay, keeper.actionEnd, keeper.keeperHoldPoint = nil, nil, nil
		end
	end
	self.decision, self.advantage = nil, nil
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
	local taker
	if kind == "GoalKick" and not self:team(side)[1].sentOff then
		taker = self:team(side)[1]
	else
		taker = Footballers.nearest(self:team(side), target, nil, false)
	end
	taker = taker or Footballers.nearest(self:team(side), target, nil, true)
	if not taker then
		self:finish()
		return
	end
	self.restart.taker = taker
	if self.playerCareerActor and taker ~= self.playerCareerActor then
		self.restart.autoAt = self.restart.readyAt + Tune.AIRestartWait
	end
	Restarts.prepare(self, self.restart, oldBall)
	Restarts.arrange(self, self.restart)
	if taker.side == "H" then
		self:select(taker, 1.65)
	elseif kind == "Penalty" and self.home[1] and not self.home[1].sentOff then
		self:select(self.home[1], 2.4)
	end
end

function Match:penaltyDefender()
	local restart = self.restart
	local keeper = self.home[1]
	return if self.phase == "Penalty"
			and restart
			and restart.side == "A"
			and self.time >= restart.readyAt
			and keeper ~= nil
			and keeper == self.selected
			and not keeper.sentOff
		then keeper
		else nil
end

function Match:skipPreparation(id): boolean
	local restart = self.restart
	if not restart or restart.id ~= id or self.decision or self.phase ~= Restarts.Phases[restart.kind] then
		return false
	end
	return Restarts.skipPreparation(restart, self.time)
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
	local style = (self.decisionId + (if offender then offender.index or 0 else 0)) % 3 + 1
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
		warning = kind == "FreeKick" and not card and style ~= 2,
		exchange = kind == "FreeKick" and victim ~= nil and offender ~= nil and card ~= "Red" and style == 3,
		style = style,
	}
end

function Match:stopForDecision(decision)
	local message = labels[decision.kind]
	if decision.card then
		message ..= if decision.card == "Red" then "  •  Carton rouge" else "  •  Carton jaune"
	end
	self:queueRestart(decision.kind, decision.side, decision.restartPoint, decision.duration, false, message)
	if self.restart then
		self.restart.offender, self.restart.card = decision.offender, decision.card
		self.decision, self.cue = decision, nil
	end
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
		self.decision = nil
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
	local changes = self.substitutions:atStoppage(self)
	if changes > 0 then
		self.message ..= if changes == 1 then "  •  1 remplacement" else "  •  " .. changes .. " remplacements"
		self.substitutionId = (self.substitutionId or 0) + 1
	end
	return changes
end

function Match:stepRestart()
	local restart = self.restart
	if self:applyPendingChanges() > 0 then
		Restarts.arrange(self, restart)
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

function Match:getTarget(actor, kind: string, wanted: Vector3)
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
	return best
end

function Match:authorizeKick(actor, kind: string): (string?, boolean?)
	local deadBall = self.restart
	local ball = self.ball
	if deadBall then
		if self.phase ~= Restarts.Phases[deadBall.kind] then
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
	style: string?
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
			else Tune.StrikeDuration,
		windup,
		actor.face
	)
	if action == "keeperThrow" then
		actor.actionFoot = if actor.foot == "G" or actor.foot == "Left" then -1 else 1
	end
	return true
end

function Match:cancelKick()
	local kick = self.pendingKick
	if kick then
		self.pendingKick = nil
		self.ball.preparingHeader = nil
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
	if pass[kind] or aerialPass then
		target = target or self:getTarget(actor, kind, direction)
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
		elseif actor == self.selected and direction:Dot(toward) > 0.12 and distance < 79 then
			direction = Math.unit(direction:Lerp(toward, 0.37 + help * 0.59), toward)
		end
	end
	local isShot = shot[kind] and not aerialPass
	local quality = if isShot then actor.stats.shooting else actor.stats.passing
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
		local keeper = self:team(Rules.other(actor.side))[1]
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
			kick.freeKickProfile
		)
	then
		return false
	end
	actor.face = direction
	actor.actionDirection = direction
	actor.kickAt = self.time + 0.35
	actor.actionBall = ball.pos
	self.shotSide = if isShot then actor.side else nil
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
			actor.visual.model:Destroy()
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
	if
		ball.lastTouch
		and ball.lastTouch.side == actor.side
		and ball.lastTouch ~= actor
		and ball.contactKind == "pass"
		and ball.lastTouch.action ~= "header"
	then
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
	if plan.grip and (speed < 48 + actor.stats.keeping * 13 or plan.smother) then
		plan.caught = ball.pos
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
		local lift = if ball.pos.Y > keeperTune.HighBall then 4.0 else 6.0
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
		else
			local gesture = celebrations[(self.score[1] + self.score[2] - 1) % #celebrations + 1]
			Footballers.action(scorer, gesture, self.time, 2.3)
		end
	end
	self.phase, self.message, self.cue = "Goal", label, "goal"
	self.event += 1
	self.goalNext, self.phaseAt = Rules.other(side), self.time + 2.65
	self.ball.owner = nil
	self.goalNetSide = math.sign(position.X)
	self:clearInput()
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
	self.decision, self.advantage = nil, nil
	self:cancelKick()
	if self.playerCareerStats then
		self:computePlayerCareerRating()
	elseif self.phase ~= "Fulltime" and self.mode == "Match" then
		local records = self.matchRecords
		local winner = if self.shootout
			then self.shootout.winner
			elseif self.score[1] > self.score[2] then "H"
			elseif self.score[2] > self.score[1] then "A"
			else nil
		records.played += 1
		records.goals += self.score[1]
		local outcome = if winner == "H" then "wins" elseif winner == "A" then "losses" else "draws"
		records[outcome] += 1
	end
	self.phase, self.message, self.cue = "Fulltime", labels.Fulltime, "whistle"
	self.event += 1
	self.restart = nil
	self:clearInput()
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
	self.restart, self.decision, self.advantage = nil, nil, nil
	local drawnCup = self.overtime and self.score[1] == self.score[2]
	if self.half == 1 or self.half == 3 or (self.half == 2 and drawnCup) then
		local message = if self.half == 2
			then "Prolongations"
			elseif self.half == 3 then "Mi-temps des prolongations"
			else labels.Halftime
		self.phase, self.message, self.cue = "Halftime", message, "whistle"
		self.event += 1
		self.phaseAt = self.time + 4.5
		self:clearInput()
		self.substitutions:atStoppage(self)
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

function Match:render()
	local ball = self.ball
	local restart = self.restart
	local displayBall, holder, holdWeight
	if restart then
		displayBall, holder, holdWeight = Restarts.displayBall(restart, self.time, self.pendingKick)
	elseif ball.owner and ball.owner.keeper and ball.catchUntil > self.time then
		displayBall, holder, holdWeight = ball.pos, ball.owner, 1
	end
	ball:render(self.arena.ball, displayBall)
	if self.officials then
		self.officials:render(self)
	end
	local decision = self.decision
	for _, actor in self.actors do
		if not actor.sentOff then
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
			if original then
				local move = math.clamp(
					(self.time - decision.at - decision.duration * 0.43) / (decision.duration * 0.53),
					0,
					1
				)
				local ease = move * move * (3 - 2 * move)
				origin = original.pos:Lerp(actor.pos, ease)
				face = Math.unit(original.face:Lerp(actor.face, ease), actor.face)
				velocity = (actor.pos - original.pos) * (6 * move * (1 - move) / (decision.duration * 0.53))
				speed = math.min(22, velocity.Magnitude)
			end
			local presentation = self.presentationStart and self.time - self.presentationStart
			if self.phase == "Kickoff" and presentation and presentation <= 2.12 then
				local lane = if actor.side == "H" then -2.05 else 2.05
				local line = (actor.index - 1) * 2.02
				origin = Math.point(lane, -77 + presentation * 8.2 - line)
				face, speed = Vector3.zAxis, 8.2
				velocity = face * speed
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
			Arena.pose(
				actor.visual,
				origin,
				face,
				speed,
				self.time,
				if performing then actor.action else nil,
				if performing then self.time - actor.actionStart else nil,
				{
					velocity = velocity,
					mood = mood,
					reaction = reaction,
					wallLift = Math.freeKickWallLift(actor.wallJumpAt, self.time),
					heldBall = if holder == actor then displayBall else nil,
					holdWeight = if holder == actor then holdWeight else nil,
					carrying = ball.owner == actor,
					keeperReady = actor.keeper
						and not performing
						and self.phase == "Playing"
						and ball.owner ~= actor,
					sprint = actor.sprint,
					jockey = actor.jockey,
					touchTime = dribbled and dribbled.time,
					touchBall = dribbled and dribbled.position,
					touchFoot = dribbled and dribbled.foot,
					nextTouchTime = if ball.owner == actor then ball.touchAt else nil,
					receiveTime = received and received.time,
					receiveBall = received and received.position,
					receiveFoot = received and received.foot,
					footfalls = self.phase == "Playing",
					contactTime = if performing then actor.actionContact else nil,
					actionDuration = if performing then actor.actionEnd - actor.actionStart else nil,
					actionDirection = if performing then actor.actionDirection else nil,
					actionFoot = if performing then actor.actionFoot else nil,
					ballPosition = if performing then target elseif ball.owner == actor then ball.pos else nil,
				}
			)
		end
	end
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
	if selected.jockey then
		local about = if possession and possession.side ~= selected.side then possession.pos else self.ball.pos
		selected.lookAt = Math.unit(Math.planar(about - selected.pos), selected.face)
		selected.sprint = false
	end
end

function Match:step(dt: number)
	if self.phase == "Paused" or self.phase == "Menu" or self.phase == "Fulltime" then
		return
	end
	self.time += dt
	self:updateDecision()
	-- Account for the interval preceding the contact using the phase it actually occupied.
	if not self.academy then
		if self.phase == "Playing" then
			self:advanceClock(dt, false)
		elseif self.periodStarted and (self.restart or self.phase == "Goal") then
			self:advanceClock(dt, true)
		end
	end
	if self.academy and self.academy:checkTime(self) then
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
		self.ai:think(self, Tune.AIInterval)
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
			Footballers.move(actor, dt, self.time)
		end
	end
	Footballers.separate(self.actors)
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
	local _, collected, kind, side, point =
		self.ball:step(self.actors, self.time, dt, Rules.boundary, if self.attackDir("H") == 1 then "H" else "A")
	if self.playerCareerAssist and self.ball.lastTouch and self.ball.lastTouch.side ~= "H" then
		self.playerCareerAssist = nil
	end
	if self:resolveAdvantage(kind, side) then
		return
	elseif kind == "Goal" then
		self:goal(side, point)
	elseif kind then
		self:queueRestart(kind, side, point, 1.1)
		self.cue = "whistle"
	elseif collected then
		self:collected(collected)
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
	style: string?
)
	if self.phase == "Goal" and name == "celebrate" then
		local scorer = self.goalScorer
		if scorer and scorer.side == "H" and not self.celebrated and self.phaseAt - self.time > 0.30 then
			self.celebrated = true
			local celebration = if direction.Z > 0.23
				then "victoryArms"
				elseif direction.Z < -0.23 then "fistPump"
				elseif scorer.action == "fistPump" then "victoryArms"
				else "fistPump"
			Footballers.action(
				scorer,
				celebration,
				self.time,
				math.min(1.35, self.phaseAt - self.time),
				nil,
				scorer.face
			)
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
			if freeKick then style else nil
		)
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
	if name == "switch" then
		self:changePlayer(direction)
		if self.academy and self.selected ~= actor then
			self.academy:onSwitch(self, actor, self.selected, direction)
		end
	elseif name == "tackle" or name == "slide" then
		self:performTackle(actor, name == "slide", true, direction)
	elseif name == "press" then
		self.pressUntil = self.time + 2.3
	elseif name == "keeper" then
		self.keeperUntil = self.time + 2.5
	elseif careerCalls[name] and self.playerCareerActor then
		local owner, kind = self.ball.owner, careerCalls[name]
		if
			owner
			and owner ~= actor
			and owner.side == actor.side
			and not owner.keeper
			and (not self.careerRequest or self.time - self.careerRequest.at >= 0.55)
		then
			self.careerRequest = { kind = kind, at = self.time, untilTime = self.time + 2.1 }
			self.callUntil = self.careerRequest.untilTime
		end
	elseif name == "call" then
		self.callUntil = self.time + 2.1
	elseif name == "feint" then
		self:performFeint(actor, direction)
	elseif actor.keeper and self.ball.owner == actor and self.ball.catchUntil > self.time then
		if name == "pass" or name == "through" then
			local target = self:getTarget(actor, name, direction)
			self:performKick(actor, "throw", math.min(power, 0.62), direction, target, assist)
		elseif shot[name] or pass[name] or name == "clear" then
			self:performKick(actor, "clear", power, direction, nil, assist)
		end
	else
		self:performKick(actor, name, power, direction, nil, assist)
	end
end

function Match:snapshot()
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
	local nextActor = if self.phase == "Playing"
			and not (penaltyFlight and penaltyFlight.defending)
			and not (self.academy and not self.academy:isActive())
		then self:switchCandidate(Vector3.zero, self:validSelectionPreview())
		else nil
	self.selectionPreview = if nextActor
		then { from = selected, target = nextActor, owner = owner, time = self.time }
		else nil
	return {
		phase = self.phase,
		clock = math.floor(displayClock + 0.000001),
		addedTime = self.addedTime or 0,
		half = self.half,
		presentation = if self.phase == "Kickoff"
				and self.presentationStart
				and self.time - self.presentationStart <= Tune.PresentationTime
			then self.time - self.presentationStart
			else nil,
		breakSeconds = if self.phase == "Halftime" then math.ceil(math.max(0, self.phaseAt - self.time)) else nil,
		score = self.score,
		home = self.homeClub,
		away = self.awayClub,
		homeKit = self.homeKit,
		awayKit = self.awayKit,
		selected = selected and selected.id,
		nextSelected = nextActor and nextActor.id,
		selectedName = selected and selected.name,
		selectedNumber = selected and selected.number,
		stamina = selected and selected.stamina or 1,
		possession = owner and owner.side,
		ownerId = owner and owner.id,
		message = self.message,
		event = self.event,
		substitutionId = self.substitutionId,
		canCelebrate = self.phase == "Goal"
			and self.goalScorer ~= nil
			and self.goalScorer.side == "H"
			and not self.celebrated
			and self.phaseAt - self.time > 0.30,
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
				preparation = Restarts.presentation(restart, self.time),
				opening = restart.kind == "Kickoff" and self.half == 1 and not self.periodStarted,
				side = restart.side,
				takerId = restart.taker and restart.taker.id,
				ready = self.time >= restart.readyAt,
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
				canTake = self.phase ~= "Paused" and restart.side == "H" and self.selected == restart.taker,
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
		stats = {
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
