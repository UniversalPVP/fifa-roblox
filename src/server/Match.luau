local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Config = require(Shared.Config)
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Arena = require(script.Parent.Arena)
local Ball = require(script.Parent.Ball)
local FootballAI = require(script.Parent.FootballAI)
local Footballers = require(script.Parent.Footballers)
local Officials = require(script.Parent.Officials)
local Rules = require(script.Parent.Rules)
local Shootout = require(script.Parent.Shootout)
local Substitutions = require(script.Parent.Substitutions)

local Field, Tune = Constants.Field, Constants.Match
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
local noOffside = { Touch = true, Corner = true, GoalKick = true }
local kickoffPause = 1.15

local function newStats()
	return { shots = { 0, 0 }, passes = { 0, 0 }, possession = { 0, 0 }, fouls = { 0, 0 }, saves = { 0, 0 } }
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
	self.arena.footballers:ClearAllChildren()
	self.home = Config.newTeam("H", self.homeClub, self.homeKit, self.formation)
	self.away = Config.newTeam("A", self.awayClub, self.awayKit, "4-3-3")
	self.substitutions = Substitutions.new(
		Config.newBench("H", self.homeClub, self.homeKit),
		Config.newBench("A", self.awayClub, self.awayKit)
	)
	self.actors = table.clone(self.home)
	for _, actor in self.away do
		table.insert(self.actors, actor)
	end
	for _, actor in self.actors do
		actor.intent = Vector3.zero
		actor.cards = 0
		actor.visual = Arena.spawnFootballer(self.arena, actor)
		Arena.pose(actor.visual, actor.pos, actor.face, 0, self.time)
	end
	self.selected = self.home[#self.home]
end

function Match:clearInput()
	self.input = Vector3.zero
	self.inputAt = -1
	self.sprint = false
	self.protect = false
end

function Match:select(actor, lock: number?)
	if actor and actor.side == "H" and not actor.sentOff then
		if self.selected ~= actor then
			if self.selected then
				self.selected.protect = false
			end
			self.selected = actor
		end
		self.selectionLock = self.time + (lock or 0.62)
	end
end

function Match:changePlayer(direction: Vector3)
	local origin = self.selected.pos
	local chosen, best = nil, -math.huge
	local ballTarget = self.ball.pos + self.ball.vel * 0.24
	for _, actor in self.home do
		if actor == self.selected or actor.sentOff then
			continue
		end
		local offset = actor.pos - origin
		local alignment = if direction.Magnitude > 0.1 then Math.unit(offset):Dot(direction) else 0
		local utility = 52 * alignment - Math.planar(actor.pos - ballTarget).Magnitude - offset.Magnitude * 0.12
		if actor.keeper and math.abs(ballTarget.X - actor.pos.X) > 22 then
			utility -= 48
		end
		if utility > best then
			chosen, best = actor, utility
		end
	end
	self:select(chosen, 1.5)
end

function Match:start(options)
	self.homeClub, self.awayClub = options.home, options.away
	self.homeKit, self.awayKit = options.homeKit, options.awayKit
	self.difficulty, self.duration = options.difficulty, options.duration
	self.formation, self.homeTactic = options.formation, options.tactic
	self.width, self.depth, self.press = options.width, options.depth, options.press
	self.mode = options.mode
	self.overtime = options.overtime == true and self.mode ~= "Training"
	self.shootout = nil
	self.half, self.clock = 1, 0
	self.periodStarted, self.stoppageSeconds, self.addedTime = false, 0, nil
	self.liveRestart, self.penaltyDeadline, self.penaltyFlightUntil = nil, nil, nil
	self.score, self.stats = { 0, 0 }, newStats()
	self.pressUntil, self.keeperUntil, self.callUntil = 0, 0, 0
	self.ai = FootballAI.new()
	self:createTeams()
	self:queueRestart("Kickoff", "H", Vector3.zero, kickoffPause, true)
	if self.officials then
		self.officials:reset(self)
	end
end

function Match:menu()
	self.phase, self.message = "Menu", ""
	self.restart, self.offside = nil, nil
	self.shootout = nil
	self.liveRestart, self.penaltyDeadline, self.penaltyFlightUntil = nil, nil, nil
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
		or self.phase == "Kickoff"
		or self.phase == "Restart"
		or self.phase == "Goal"
		or self.phase == "Halftime"
		or self.phase == "Shootout"
	then
		self.previousPhase = self.phase
		self.phase = "Paused"
		self:clearInput()
	end
end

function Match:resume()
	if self.phase == "Paused" then
		self.phase = self.previousPhase
	end
end

function Match:applyTactics(settings)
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
			actor.protect = false
			actor.lookAt = nil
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
	self.phase = if kind == "Kickoff" then "Kickoff" else "Restart"
	self.message = message or labels[kind]
	self.cue = "whistle"
	self.restart = { kind = kind, side = side, point = point, at = self.time + delay }
	self.liveRestart, self.penaltyDeadline, self.penaltyFlightUntil = nil, nil, nil
	self.shotSide = nil
	self.event += 1
	self.offside = nil
	self.reception = nil
	self:clearInput()
	if reset then
		self:resetPositions()
	end
	self.ball:reset(point)
	local changes = self.substitutions:atStoppage(self)
	if changes > 0 then
		self.message ..= if changes == 1 then "  •  1 remplacement" else "  •  " .. changes .. " remplacements"
	end
	local taker
	if kind == "GoalKick" and not self:team(side)[1].sentOff then
		taker = self:team(side)[1]
	else
		taker = Footballers.nearest(self:team(side), point, nil, false)
	end
	taker = taker or Footballers.nearest(self:team(side), point, nil, true)
	if not taker then
		self:finish()
		return
	end
	self.restart.taker = taker
	local direction = Vector3.xAxis * self.attackDir(side)
	if kind == "Touch" or kind == "Corner" then
		direction = Math.unit(direction * 0.35 - Vector3.zAxis * math.sign(point.Z) * 0.9)
	end
	taker.pos, taker.face, taker.vel = point - direction * 1.55, direction, Vector3.zero
	for _, actor in self.actors do
		if actor.sentOff or actor == taker then
			continue
		end
		if kind == "Kickoff" then
			local sign = self.attackDir(actor.side)
			actor.pos = Math.point(sign * math.min(actor.pos.X * sign, -2.0), actor.pos.Z)
		end
		local offset = actor.pos - point
		if kind == "Penalty" then
			if actor.side ~= side and actor.keeper then
				actor.pos = Math.point(self.attackDir(side) * 103.8, 0)
			else
				actor.pos = Math.point(
					self.attackDir(side) * math.min(actor.pos.X * self.attackDir(side), 71),
					math.clamp(actor.pos.Z, -63, 63)
				)
			end
			actor.vel = Vector3.zero
		elseif actor.side ~= side and offset.Magnitude < 8.5 then
			local backward = Vector3.xAxis * self.attackDir(side)
			local space = Math.unit(offset + backward * 0.35, backward)
			local moved = point + space * 8.8
			actor.pos = Math.point(math.clamp(moved.X, -104, 104), math.clamp(moved.Z, -67, 67))
			actor.vel = Vector3.zero
		end
	end
	if taker.side == "H" then
		self:select(taker, 1.65)
	end
end

function Match:beginRestart()
	local restart = self.restart
	self.substitutions:atStoppage(self)
	self.phase, self.message = "Playing", ""
	self.periodStarted = true
	self.liveRestart = restart.kind
	self.restart = nil
	if restart.kind == "Penalty" then
		self.penaltyDeadline = self.time + Tune.PenaltySetupLimit
		self.message = "Penalty  •  Charger un tir"
	end
	self.ball:take(restart.taker, self.time, restart.kind == "Touch")
	if restart.taker.side == "A" then
		local direction = restart.taker.face
		local mate = Footballers.nearest(self.away, restart.point + direction * 15, restart.taker, false)
		local kind = if restart.kind == "Penalty"
			then "shoot"
			elseif restart.kind == "Corner" then "cross"
			elseif restart.kind == "Touch" then "throw"
			else "pass"
		self:performKick(
			restart.taker,
			kind,
			if kind == "shoot" then 0.75 else 0.42,
			direction,
			if kind == "shoot" then nil else mate
		)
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
		local score = alignment * 49 - distance * 0.33 - (if mate.keeper then 14 else 0)
		if alignment > 0.12 and score > utility then
			best, utility = mate, score
		end
	end
	return best
end

function Match:performKick(actor, kind: string, power: number, wanted: Vector3?, target, assist: number?)
	if self.phase ~= "Playing" or actor.sentOff or (actor.kickAt or 0) > self.time then
		return false
	end
	if not shot[kind] and not pass[kind] and kind ~= "clear" then
		return false
	end
	local ball = self.ball
	local offset = ball.pos - actor.pos
	if ball.owner ~= actor then
		if
			ball.owner
			or offset.Y > 2.8
			or Math.planar(offset).Magnitude > 3.5
			or (ball.blockedActor == actor and ball.freeUntil > self.time)
		then
			return false
		end
	end
	local direction = Math.unit(wanted and Math.planar(wanted) or actor.face, actor.face)
	local help = (assist or 2) / 3
	local restart = self.liveRestart
	if restart == "Penalty" and not shot[kind] then
		return false
	end
	if restart == "Touch" then
		kind = "throw"
	end
	local aerialPass = kind == "lob" and target ~= nil
	if pass[kind] or aerialPass then
		target = target or self:getTarget(actor, kind, direction)
		local kickoffSupport = kind == "pass" and restart == "Kickoff" and not target
		if kickoffSupport then
			target = Footballers.nearest(self:team(actor.side), actor.pos, actor, false)
		end
		if target and not target.sentOff then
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
		if direction:Dot(toward) > 0.12 and distance < 79 then
			direction = Math.unit(direction:Lerp(toward, 0.37 + help * 0.59), toward)
		end
	end
	local isShot = shot[kind] and not aerialPass
	local quality = if isShot then actor.stats.shooting else actor.stats.passing
	local error = (1 - quality) * (if actor.side == "A" then (4 - self.difficulty) * 0.066 else 0.12 - 0.07 * help)
	local jitter = self.random:NextNumber(-error, error)
	direction = Math.unit(direction + Vector3.new(-direction.Z, 0, direction.X) * jitter, direction)
	actor.face = direction
	actor.kickAt = self.time + 0.35
	Footballers.action(actor, if isShot then "shoot" else "pass", self.time, 0.42)
	ball:kick(actor, kind, power, direction, self.time)
	self.shotSide = if isShot then actor.side else nil
	self.liveRestart = nil
	if restart == "Penalty" then
		self.penaltyFlightUntil = self.time + Tune.PenaltyFlightLimit
		self.message = ""
	end
	self.stats.possession[Rules.index(actor.side)] += 0.03
	if isShot then
		self.stats.shots[Rules.index(actor.side)] += 1
	end
	self.reception = if pass[kind] or aerialPass
		then { side = actor.side, from = actor, untilTime = self.time + 4 }
		else nil
	self.offside = if not noOffside[restart]
		then {
			side = actor.side,
			marked = Rules.offsideList(
				actor,
				self:team(actor.side),
				self:team(Rules.other(actor.side)),
				ball.pos.X,
				self.attackDir(actor.side)
			),
		}
		else nil
	if target and actor.side == "H" and target.side == "H" and actor == self.selected then
		self:select(target, 1.8)
	end
	self.cue = if isShot then "shoot" else "pass"
	self.event += 1
	return true
end

function Match:performTackle(actor, slide: boolean)
	if self.phase ~= "Playing" or actor.sentOff or (actor.tackleAt or 0) > self.time then
		return false
	end
	actor.tackleAt = self.time + (if slide then 1.2 else 0.54)
	Footballers.action(actor, if slide then "slide" else "tackle", self.time, if slide then 0.59 else 0.36)
	if slide then
		actor.slideUntil, actor.slideDirection = self.time + 0.32, actor.face
		actor.stamina = math.max(0, actor.stamina - 0.055)
	end
	local victim = self.ball.owner
	if not victim or victim.side == actor.side then
		return false
	end
	local offset = victim.pos - actor.pos
	local distance = offset.Magnitude
	local reach = if slide then Constants.Player.SlidingReach else Constants.Player.StandingReach
	if distance > reach or Math.unit(offset):Dot(actor.face) < -0.15 then
		return false
	end
	local behind = Math.unit(actor.pos - victim.pos):Dot(victim.face) < -0.35
	local ballReach = Math.planar(self.ball.pos - actor.pos).Magnitude
	local foul = (slide and behind)
		or (slide and ballReach > reach - 0.6)
		or (not slide and behind and victim.protect and distance < 3.2)
	if foul then
		self.stats.fouls[Rules.index(actor.side)] += 1
		if slide then
			actor.cards += 1
		end
		if actor.cards >= 2 then
			actor.sentOff = true
			actor.visual.model:Destroy()
			if self.selected == actor then
				self:select(Footballers.nearest(self.home, victim.pos, actor, true))
			end
		end
		local kind, point = Rules.foulRestart(victim.pos, self.attackDir(victim.side))
		local card = if actor.sentOff then "  •  Carton rouge" elseif slide then "  •  Carton jaune" else ""
		self:queueRestart(kind, victim.side, point, 1.55, false, labels[kind] .. card)
		if self.restart and slide then
			self.restart.offender = actor
			self.restart.card = if actor.sentOff then "Red" else "Yellow"
		end
		self.cue = "whistle"
		return true
	end
	local resistance = if victim.protect then 1.8 + victim.stats.strength * 1.5 else 0
	if distance + resistance > reach + actor.stats.defense or ballReach > reach + 1.1 then
		return false
	end
	self.ball:take(actor, self.time)
	victim.stunUntil = self.time + 0.30
	if actor.side == "H" then
		self:select(actor, 0.9)
	end
	self:collected(actor)
	return true
end

function Match:performSave(actor, catch: boolean, direction: Vector3?)
	local ball = self.ball
	if self.phase ~= "Playing" or not actor.keeper or ball.owner or (actor.saveAt or 0) > self.time then
		return false
	end
	local ownGoalSign = -self.attackDir(actor.side)
	local reach = if ball.pos.Y > 2.6 then 11.5 else 9.5
	if actor.pos.X * ownGoalSign < 70 or (ball.pos - actor.pos).Magnitude > reach or ball.pos.Y > 8.3 then
		return false
	end
	actor.saveAt = self.time + 0.85
	actor.lookAt = Math.unit(Math.planar(ball.pos - actor.pos), actor.face)
	Footballers.action(actor, "save", self.time, 0.49)
	if catch then
		ball:take(actor, self.time, true)
		self:collected(actor)
	else
		local away = Math.unit(direction and Math.planar(direction) or Vector3.xAxis * -ownGoalSign, actor.face)
		ball:release(actor, away * 39 + Vector3.yAxis * 13, self.time)
		self.offside = nil
	end
	if self.shotSide and self.shotSide ~= actor.side then
		self.stats.saves[Rules.index(actor.side)] += 1
	end
	self.shotSide = nil
	self.cue, self.event = "save", self.event + 1
	return true
end

function Match:collected(actor)
	local offside = self.offside
	if offside and actor.side == offside.side and offside.marked[actor] then
		self:queueRestart("Offside", Rules.other(actor.side), actor.pos, 1.35)
		self.cue = "whistle"
		return
	end
	self.offside = nil
	local reception = self.reception
	if
		reception
		and self.time <= reception.untilTime
		and reception.side == actor.side
		and actor ~= reception.from
	then
		self.stats.passes[Rules.index(reception.side)] += 1
	end
	self.reception = nil
	if actor.side == "H" then
		self:select(actor, 0.75)
	end
end

function Match:goal(side: string, position: Vector3)
	local index = Rules.index(side)
	self.score[index] += 1
	local scorer = self.ball.lastTouch
	local label = labels.Goal
	if scorer then
		label ..= "  " .. scorer.name
		if scorer.side ~= side then
			label ..= " (c.s.c.)"
		end
		Footballers.action(scorer, "celebrate", self.time, 2.3)
	end
	self.phase, self.message, self.cue = "Goal", label, "goal"
	self.event += 1
	self.goalNext, self.phaseAt = Rules.other(side), self.time + 2.65
	self.ball.owner, self.ball.vel = nil, Vector3.zero
	self.ball.pos = Vector3.new(math.sign(position.X) * 108.7, Constants.Ball.Radius, position.Z * 0.94)
	self:clearInput()
end

function Match:finish()
	self.phase, self.message, self.cue = "Fulltime", labels.Fulltime, "whistle"
	self.event += 1
	self.restart, self.liveRestart = nil, nil
	self:clearInput()
end

function Match:nominalLimit(): number
	return if self.half <= 2
		then Tune.HalfSeconds * self.half
		else 2 * Tune.HalfSeconds + Tune.ExtraHalfSeconds * (self.half - 2)
end

function Match:advanceClock(dt: number, stopped: boolean)
	local elapsed = dt * (Tune.HalfSeconds * 2 / (self.duration * 60))
	local limit = self:nominalLimit()
	if stopped and self.addedTime == nil and self.clock < limit then
		self.stoppageSeconds += math.min(elapsed, limit - self.clock)
	end
	self.clock += elapsed
	if self.mode ~= "Training" and self.addedTime == nil and self.clock >= limit then
		self.addedTime = math.min(Tune.MaxAddedTime, math.round(self.stoppageSeconds / 60) * 60)
	end
end

function Match:checkClock()
	if self.mode == "Training" then
		return false
	end
	local limit = self:nominalLimit() + (self.addedTime or 0)
	local penaltyPending = self.liveRestart == "Penalty" or (self.restart and self.restart.kind == "Penalty")
	local penaltyInFlight = self.penaltyFlightUntil and self.time < self.penaltyFlightUntil and not self.ball.owner
	if self.clock < limit or penaltyPending or penaltyInFlight then
		return false
	end
	self.clock = limit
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
	self.ball:render(self.arena.ball)
	if self.officials then
		self.officials:render(self)
	end
	for _, actor in self.actors do
		if not actor.sentOff then
			local performing = actor.actionEnd and actor.actionEnd > self.time
			local speed = if self.phase == "Playing" or self.phase == "Shootout" then actor.vel.Magnitude else 0
			Arena.pose(
				actor.visual,
				actor.pos,
				actor.face,
				speed,
				self.time,
				if performing then actor.action else nil,
				if performing then self.time - actor.actionStart else nil,
				actor == self.selected and self.phase ~= "Menu"
			)
		end
	end
end

function Match:step(dt: number)
	if self.phase == "Paused" or self.phase == "Menu" or self.phase == "Fulltime" then
		return
	end
	self.time += dt
	if self.officials then
		self.officials:step(self, dt)
	end
	if self.phase == "Shootout" then
		if self.shootout:step(self, dt) then
			self:finish()
		end
		return
	end
	if self.phase ~= "Playing" then
		if self.periodStarted and (self.phase == "Kickoff" or self.phase == "Restart" or self.phase == "Goal") then
			self:advanceClock(dt, true)
		end
		if (self.phase == "Kickoff" or self.phase == "Restart") and self.time >= self.restart.at then
			if not self:checkClock() then
				self:beginRestart()
			end
		elseif self.phase == "Goal" and self.time >= self.phaseAt then
			if not self:checkClock() then
				self:queueRestart("Kickoff", self.goalNext, Vector3.zero, kickoffPause, true)
			end
		elseif self.phase == "Halftime" and self.time >= self.phaseAt then
			self:nextPeriod()
		end
		return
	end
	self:advanceClock(dt, self.liveRestart == "Penalty")
	if self.liveRestart == "Penalty" then
		if self.time >= self.penaltyDeadline then
			local taker = self.ball.owner
			if taker then
				self:performKick(taker, "shoot", 0.63, taker.face)
			end
		end
		return
	end
	local selected = self.selected
	if selected then
		local active = self.time - self.inputAt < Constants.Player.InputTimeout
		selected.intent = if active then self.input else Vector3.zero
		selected.sprint = active and self.sprint
		selected.protect = active and self.protect and self.ball.owner == selected
	end
	if self.time >= self.aiTime then
		self.aiTime = self.time + Tune.AIInterval
		self.ai:think(self, Tune.AIInterval)
		if self.phase ~= "Playing" then
			return
		end
		if
			not self.ball.owner
			and self.time >= self.selectionLock
			and self.ball.vel.Magnitude < 34
			and selected
		then
			local expected = self.ball.pos + self.ball.vel * 0.13
			local nextActor, distance = Footballers.nearest(self.home, expected, nil, false)
			if
				nextActor
				and distance + 8 < Math.planar(selected.pos - expected).Magnitude
				and not selected.keeper
			then
				self:select(nextActor, 1.4)
			end
		end
	end
	for _, actor in self.actors do
		Footballers.move(actor, dt, self.time)
	end
	Footballers.separate(self.actors)
	local previous, collected = self.ball:step(self.actors, self.time, dt)
	local kind, side, point = Rules.boundary(
		previous,
		self.ball.pos,
		self.ball.lastTouch and self.ball.lastTouch.side,
		if self.attackDir("H") == 1 then "H" else "A"
	)
	if kind == "Goal" then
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

function Match:action(name: string, power: number, direction: Vector3, assist: number)
	if self.phase == "Shootout" then
		self.shootout:action(self, name, power, direction)
		return
	end
	local actor = self.selected
	if not actor or actor.sentOff then
		return
	end
	if self.phase ~= "Playing" then
		return
	end
	if self.liveRestart == "Penalty" then
		if shot[name] then
			self:performKick(actor, name, power, direction, nil, assist)
		end
		return
	end
	if name == "switch" then
		self:changePlayer(direction)
	elseif name == "tackle" or name == "slide" then
		if direction.Magnitude > 0.1 then
			actor.face = direction
		end
		self:performTackle(actor, name == "slide")
	elseif name == "press" then
		self.pressUntil = self.time + 2.3
	elseif name == "keeper" then
		self.keeperUntil = self.time + 2.5
	elseif name == "call" then
		self.callUntil = self.time + 2.1
	elseif name == "feint" and self.ball.owner == actor and (actor.feintAt or 0) <= self.time then
		actor.feintAt = self.time + 0.7
		actor.stamina = math.max(0, actor.stamina - 0.045)
		actor.vel += Math.unit(direction, actor.face) * 6.5
		Footballers.action(actor, "feint", self.time, 0.37)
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
	return {
		phase = self.phase,
		clock = math.floor(displayClock),
		addedTime = self.addedTime or 0,
		half = self.half,
		score = self.score,
		home = self.homeClub,
		away = self.awayClub,
		homeKit = self.homeKit,
		awayKit = self.awayKit,
		selected = selected and selected.id,
		selectedName = selected and selected.name,
		selectedNumber = selected and selected.number,
		stamina = selected and selected.stamina or 1,
		possession = owner and owner.side,
		message = self.message,
		event = self.event,
		cue = self.cue,
		mode = self.mode,
		substitutions = if self.phase == "Paused" and not self.shootout
			then self.substitutions:snapshot(self)
			else nil,
		shootout = self.shootout and self.shootout:snapshot(),
		stats = {
			shots = self.stats.shots,
			passes = self.stats.passes,
			fouls = self.stats.fouls,
			saves = self.stats.saves,
			possession = { percentage, 100 - percentage },
		},
	}
end

return Match
