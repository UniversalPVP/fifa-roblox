local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Footballers = require(script.Parent.Footballers)
local Goalkeeper = require(script.Parent.Goalkeeper)
local Rules = require(script.Parent.Rules)

local Field, Tune = Constants.Field, Constants.Match
local Shootout = {}
Shootout.__index = Shootout

local regulationKicks = 5
local goalX = Field.HalfLength
local spot = Math.point(goalX - Field.PenaltyDistance, 0)
local keeperX = goalX - 0.75
local cornerAim = Field.GoalHalfWidth - 1.65
local resultTime = 1.30
local shots = { shoot = true, finesse = true, lob = true }
local dives = { keeper = true, tackle = true, slide = true }

local function squad(team)
	local shooters = {}
	local keeper
	for _, actor in team do
		if not actor.sentOff then
			table.insert(shooters, actor)
			if not keeper or actor.stats.keeping > keeper.stats.keeping then
				keeper = actor
			end
		end
	end
	table.sort(shooters, function(a, b)
		if a.keeper ~= b.keeper then
			return not a.keeper
		end
		if a.stats.shooting == b.stats.shooting then
			return a.number < b.number
		end
		return a.stats.shooting > b.stats.shooting
	end)
	return shooters, keeper
end

local function winningSide(score, attempts)
	local homeKicks, awayKicks = #attempts[1], #attempts[2]
	if homeKicks <= regulationKicks and awayKicks <= regulationKicks then
		if score[1] > score[2] + regulationKicks - awayKicks then
			return "H"
		end
		if score[2] > score[1] + regulationKicks - homeKicks then
			return "A"
		end
	end
	if homeKicks == awayKicks and homeKicks >= regulationKicks and score[1] ~= score[2] then
		return if score[1] > score[2] then "H" else "A"
	end
	return nil
end

local function announce(match, message: string, cue: string)
	match.message, match.cue = message, cue
	match.event += 1
end

function Shootout.new(match)
	local home, homeKeeper = squad(match.home)
	local away, awayKeeper = squad(match.away)
	local eligible = math.min(#home, #away)
	local self = setmetatable({
		lineup = { H = home, A = away },
		keepers = { H = homeKeeper, A = awayKeeper },
		eligible = eligible,
		score = { 0, 0 },
		attempts = { {}, {} },
		side = "H",
		stage = "Result",
		seconds = 0,
		stageUntil = match.time,
		winner = if eligible == 0 then (if #home > 0 then "H" else "A") else nil,
	}, Shootout)
	if eligible > 0 then
		self:prepare(match)
	end
	return self
end

function Shootout:prepare(match)
	local attempts = self.attempts[Rules.index(self.side)]
	local taker = self.lineup[self.side][#attempts % self.eligible + 1]
	local keeper = self.keepers[Rules.other(self.side)]
	self.taker, self.keeper = taker, keeper
	self.defending = { keeper }
	local lines = { H = 0, A = 0 }
	for _, actor in match.actors do
		if not actor.sentOff then
			lines[actor.side] += 1
			local lineX = if actor.side == "H" then -5 else 5
			actor.pos = Math.point(lineX, (lines[actor.side] - 6) * 2.7)
			actor.vel, actor.intent, actor.face = Vector3.zero, Vector3.zero, Vector3.xAxis
			actor.actionEnd = nil
			actor.keeperPlay = nil
		end
	end
	taker.pos, taker.face = spot - Vector3.xAxis * 1.7, Vector3.xAxis
	keeper.pos, keeper.face = Math.point(keeperX, 0), -Vector3.xAxis
	match.ball:reset(spot)
	match:clearInput()
	match:select(if self.side == "H" then taker else keeper)
	local localShot = self.side == "H"
	local delay = if localShot then Tune.PenaltySetupLimit else match.random:NextNumber(1.15, 2.0)
	self.stage = "Aim"
	self.aimAt = match.time
	self.stageUntil = match.time + delay
	self.seconds = math.ceil(delay)
	self.pendingStrike = nil
	announce(
		match,
		if localShot then "Tirs au but  •  Vise et charge ton tir" else "Tirs au but  •  Déplace ton gardien",
		"whistle"
	)
end

function Shootout:kick(match, kind: string, power: number, aim: number, timed: boolean?): boolean
	if self.pendingStrike then
		return false
	end
	local shooter = self.taker
	local accuracy = shooter.stats.shooting
	local difficulty = match.difficulty
	local random = match.random
	local error = (1 - accuracy) * (if self.side == "H" then 3.8 else (4 - difficulty) * 2.55)
	if timed then
		local piece = Constants.SetPiece
		local pulse = Math.penaltyPulse(match.time - self.aimAt, piece.PenaltyPeriod)
		error += math.max(0, pulse - piece.PenaltyPerfectRadius) * 8.5
	end
	local placement = math.clamp(aim, -1, 1) * cornerAim + random:NextNumber(-error, error)
	local direction = Math.unit(Math.point(goalX - spot.X, placement))
	local windup = Tune.Step * Tune.StrikeWindupTicks
	shooter.face = direction
	Footballers.action(shooter, "shoot", match.time, Tune.StrikeDuration, windup)
	self.pendingStrike = {
		at = match.time + windup,
		direction = direction,
		kind = kind,
		power = math.clamp(power, 0.2, 1),
	}
	return true
end

function Shootout:cancelStrike()
	if self.pendingStrike then
		self.pendingStrike = nil
		self.taker.actionEnd, self.taker.actionContact = nil, nil
	end
end

function Shootout:releaseStrike(match)
	local strike = self.pendingStrike
	self.pendingStrike = nil
	local shooter = self.taker
	shooter.actionBall = match.ball.pos
	match.ball:kick(shooter, strike.kind, strike.power, strike.direction, match.time)
	self.stage = "Flight"
	self.stageUntil = match.time + Tune.PenaltyFlightLimit
	self.seconds = 0
	local reaction = self.keeper.stats.reactions
	self.reactAt = match.time + 0.13 + (3 - match.difficulty) * 0.035 - reaction * 0.075
	self.readError = match.random:NextNumber(-1, 1)
		* (4 - match.difficulty)
		* (1.3 - self.keeper.stats.keeping * 0.72)
	announce(match, if self.side == "H" then "Frappe" else "Frappe  •  Plonge pour arrêter le ballon", "shoot")
end

local function projectedZ(ball, x: number): number
	local vx = math.max(ball.vel.X, 1)
	return ball.pos.Z + ball.vel.Z * math.max(x - ball.pos.X, 0) / vx
end

local function projectedContact(ball, x: number)
	local linear = (x - ball.pos.X) / ball.vel.X
	local tune = Constants.Ball
	local grounded = ball.pos.Y <= tune.Radius + 0.00001 and ball.vel.Y <= 0.001
	local drag = if grounded then tune.Friction else tune.Drag
	local time = -math.log(math.max(0.01, 1 - linear * drag)) / drag
	local y = if grounded
		then tune.Radius
		else math.max(tune.Radius, ball.pos.Y + time * (ball.vel.Y - tune.Gravity * time * 0.5))
	return time, Vector3.new(x, y, ball.pos.Z + ball.vel.Z * linear)
end

function Shootout:dive(match, direction: number): boolean
	if self.keeper.keeperPlay or match.ball.vel.X <= 1 then
		return false
	end
	local keeper, ball = self.keeper, match.ball
	local time, projected = projectedContact(ball, keeperX - 1.64)
	if time < 0 or time > Constants.Keeper.MaximumLead + 0.06 then
		return false
	end
	local z = keeper.pos.Z
		+ math.clamp(direction, -Constants.Keeper.DiveReach + 0.14, Constants.Keeper.DiveReach - 0.14)
	local point = Vector3.new(projected.X, projected.Y, z)
	local plan = Goalkeeper.plan(keeper, point, -1)
	if not plan then
		return false
	end
	Goalkeeper.begin(
		keeper,
		plan,
		match.time,
		math.clamp(time, Constants.Keeper.MinimumLead, Constants.Keeper.MaximumLead),
		ball
	)
	return true
end

function Shootout:moveKeeper(match, dt: number)
	local keeper = self.keeper
	if keeper.keeperPlay and Goalkeeper.move(keeper, keeper.keeperPlay, match.time, dt) then
		return
	end
	local move = 0
	if self.side == "A" and match.time - match.inputAt < Constants.Player.InputTimeout then
		move = match.input.Z
	elseif self.side == "H" and self.stage == "Flight" and match.time >= self.reactAt then
		local separation = projectedZ(match.ball, keeperX) + self.readError - keeper.pos.Z
		move = math.clamp(separation / 2.7, -1, 1)
		self:dive(match, separation)
		if keeper.keeperPlay then
			return
		end
	end
	local speed = 10 + self.keeper.stats.agility * 6
	local bound = Field.GoalHalfWidth - 0.5
	local nextZ = math.clamp(keeper.pos.Z + move * speed * dt, -bound, bound)
	keeper.vel = Vector3.zAxis * ((nextZ - keeper.pos.Z) / dt)
	keeper.pos = Math.point(keeperX, nextZ)
end

function Shootout:result(match, scored: boolean, label: string, cue: string)
	self:cancelStrike()
	local sideIndex = Rules.index(self.side)
	table.insert(self.attempts[sideIndex], scored)
	if scored then
		self.score[sideIndex] += 1
		Footballers.action(self.taker, "celebrate", match.time, 0.9)
	elseif cue == "save" and not self.keeper.keeperPlay then
		local plan = Goalkeeper.plan(self.keeper, match.ball.pos, -1)
		if plan then
			Goalkeeper.begin(self.keeper, plan, match.time - 0.076, 0.076, match.ball)
		end
	end
	match.ball.owner, match.ball.vel = nil, Vector3.zero
	self.keeper.vel = Vector3.zero
	self.stage = "Result"
	self.stageUntil = match.time + resultTime
	self.seconds = 0
	self.winner = winningSide(self.score, self.attempts)
	match:clearInput()
	announce(match, label, cue)
end

function Shootout:advanceBall(match, dt: number)
	local ball = match.ball
	local keeper = self.keeper
	local plan = keeper.keeperPlay
	if plan and not plan.attempted and ball.vel.X > 1 then
		local before = ball.pos
		local time, point = projectedContact(ball, plan.point.X)
		if time >= 0 and time <= dt then
			ball.pos = point
			if Goalkeeper.contact(plan, keeper, ball, match.time, -1) then
				keeper.actionBall = ball.pos
				ball:recordContact("save", keeper)
				self:result(match, false, "Arrêt du gardien", "save")
				return
			end
			ball.pos = before
		end
	end
	local _, _, boundary = ball:step(self.defending, match.time, dt, Rules.boundary, self.side)
	if ball.owner == keeper then
		keeper.actionBall = ball.pos
		ball:recordContact("save", keeper)
		self:result(match, false, "Arrêt du gardien", "save")
		return
	end
	if boundary == "Goal" then
		self:result(match, true, "Tir au but réussi", "goal")
		return
	end
	if boundary or ball.vel.X < 0 or match.time >= self.stageUntil then
		local touchedByKeeper = ball.lastTouch == keeper
		self:result(
			match,
			false,
			if touchedByKeeper then "Arrêt du gardien" else "Tir au but manqué",
			if touchedByKeeper then "save" else "whistle"
		)
	end
end

function Shootout:action(match, name: string, power: number, direction: Vector3): boolean
	if self.side == "H" and self.stage == "Aim" and shots[name] then
		local aim = direction.Z / math.max(0.55, math.abs(direction.X))
		return self:kick(match, name, power, aim, true)
	end
	if self.side == "A" and self.stage == "Flight" and dives[name] then
		local aim = if math.abs(direction.Z) > 0.08 then direction.Z else match.input.Z
		if math.abs(aim) <= 0.08 then
			aim = projectedZ(match.ball, keeperX) - self.keeper.pos.Z
		else
			aim *= 3.65
		end
		return self:dive(match, aim)
	end
	return false
end

function Shootout:step(match, dt: number)
	if self.stage == "Result" then
		if match.time >= self.stageUntil then
			if self.winner then
				return self.winner
			end
			self.side = Rules.other(self.side)
			self:prepare(match)
		end
		return nil
	end
	self:moveKeeper(match, dt)
	if self.pendingStrike then
		if match.time + 0.00001 >= self.pendingStrike.at then
			self:releaseStrike(match)
		end
		return nil
	end
	if self.stage == "Flight" then
		self:advanceBall(match, dt)
	elseif match.time < self.stageUntil then
		self.seconds = math.ceil(self.stageUntil - match.time)
	elseif self.side == "H" then
		self:result(match, false, "Délai de tir dépassé", "whistle")
	else
		local spread = match.difficulty * 0.11 + 0.61
		local aim = match.random:NextNumber(-spread, spread)
		local power = match.random:NextNumber(0.55, 0.88)
		self:kick(match, "shoot", power, aim)
	end
	return nil
end

function Shootout:snapshot(time: number)
	return {
		score = self.score,
		attempts = self.attempts,
		side = self.side,
		stage = self.stage,
		seconds = self.seconds,
		winner = self.winner,
		age = if self.stage == "Aim" and not self.pendingStrike then time - self.aimAt else nil,
	}
end

return Shootout
