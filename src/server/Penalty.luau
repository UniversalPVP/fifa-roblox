local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Ball = require(script.Parent.Ball)
local Footballers = require(script.Parent.Footballers)
local Goalkeeper = require(script.Parent.Goalkeeper)

local Field, Tune, BallTune, Keeper, Step =
	Constants.Field, Constants.SetPiece, Constants.Ball, Constants.Keeper, Constants.Match.Step
local Penalty = {}

local function foot(actor): number
	return if actor.foot == "G" or actor.foot == "Left" then -1 else 1
end

function Penalty.takerSpot(actor, ball: Vector3, attack: number): Vector3
	local across = Vector3.zAxis * attack * -foot(actor)
	return Math.planar(ball) - Vector3.xAxis * attack * Tune.PenaltyTakerDepth + across * Tune.PenaltyTakerOffset
end

function Penalty.keeperSpot(attack: number): Vector3
	return Math.point(attack * (Field.HalfLength - Tune.PenaltyKeeperDepth), 0)
end

function Penalty.computerAim(difficulty: number, random: Random): number
	local sign = if random:NextNumber() < 0.5 then -1 else 1
	local edge = 0.69 + difficulty * 0.08
	return sign * random:NextNumber(0.26, edge)
end

function Penalty.commit(
	taker,
	ball: Vector3,
	attack: number,
	aim: number,
	kind: string,
	power: number,
	time: number,
	age: number?,
	random: Random,
	difficulty: number
)
	local technique = Tune.PenaltyProfiles[kind]
	if not technique then
		return nil
	end
	local charge = math.clamp(power, 0.08, 1)
	local pulse = age and Math.penaltyPulse(age, Tune.PenaltyPeriod)
	local missedWindow = pulse and math.max(0, pulse - Tune.PenaltyPerfectRadius) / (1 - Tune.PenaltyPerfectRadius)
		or 0
	local quality = if age then taker.stats.shooting else taker.stats.shooting * (0.50 + difficulty * 0.16)
	local spread = (
		(1 - quality) * 0.092
		+ charge ^ 2 * 0.030
		+ missedWindow * Tune.PenaltySpread * (0.60 + charge * 0.40)
	) * technique.spread
	local direction = Math.penaltyDirection(ball, attack, aim)
	local lateral = Vector3.new(-direction.Z, 0, direction.X)
	direction = Math.unit(direction + lateral * random:NextNumber(-spread, spread), direction)
	local speed = (technique.speed + technique.gain * charge) * (0.87 + taker.stats.power * 0.23)
	local distance = math.abs(Field.HalfLength * attack - ball.X) + BallTune.Radius
	local linear = distance / math.max(1, speed * math.abs(direction.X))
	local travel = -math.log(math.max(0.04, 1 - BallTune.Drag * linear)) / BallTune.Drag
	local heightSpread = spread * 8.6
	local height = math.clamp(
		technique.height + technique.rise * charge + random:NextNumber(-heightSpread, heightSpread),
		BallTune.Radius + 0.10,
		Field.GoalHeight + 1.4
	)
	local lift = (height - ball.Y) / travel + BallTune.Gravity * travel * 0.5
	local windup = Tune.PenaltyRunupTicks * Step
	local approach = Vector3.xAxis * attack
	local across = Vector3.zAxis * attack * -foot(taker)
	local plant = Math.planar(ball) - approach * Tune.PenaltyPlantDepth + across * Tune.PenaltyPlantOffset
	Footballers.action(taker, technique.pose, time, windup + Tune.PenaltyRecovery, windup, direction)
	taker.actionFoot = foot(taker)
	return {
		start = time,
		at = time + windup,
		taker = taker,
		attack = attack,
		origin = taker.pos,
		plant = plant,
		direction = direction,
		pulse = pulse,
		grade = pulse and Math.penaltyGrade(pulse),
		velocity = direction * speed + Vector3.yAxis * lift,
	}
end

function Penalty.runupPose(strike, time: number): (Vector3, Vector3, Vector3)
	local duration = strike.at - strike.start
	local t = math.clamp((time - strike.start) / duration, 0, 1)
	local eased = t * t * (2.35 - 1.35 * t)
	local movement = strike.plant - strike.origin
	local velocity = movement * ((4.7 * t - 4.05 * t * t) / duration)
	local facing = Math.unit(movement:Lerp(strike.direction * movement.Magnitude, t ^ 2), strike.direction)
	return strike.origin + movement * eased, facing, velocity
end

function Penalty.release(strike, ball, time: number)
	local taker = strike.taker
	taker.pos, taker.face, taker.vel = strike.plant, strike.direction, Vector3.zero
	taker.actionBall, taker.actionDirection = ball.pos, strike.direction
	ball:release(taker, strike.velocity, time)
	ball:footContact(taker, "shoot", time, ball.pos, taker.actionFoot)
end

function Penalty.read(strike, keeper, defending: boolean, ball, time: number, difficulty: number, random: Random)
	if not keeper or keeper.sentOff then
		return nil
	end
	keeper.keeperPlay, keeper.actionEnd = nil, nil
	keeper.pos = Math.point(Penalty.keeperSpot(strike.attack).X, keeper.pos.Z)
	keeper.face = -Vector3.xAxis * strike.attack
	return {
		keeper = keeper,
		taker = strike.taker,
		attack = strike.attack,
		defending = defending,
		reactAt = time
			+ (Tune.PenaltyKeeperReaction + (3 - difficulty) * 0.038) * (1 - 0.52 * keeper.stats.reactions),
		anticipation = random:NextNumber(-1, 1) * (2.25 - difficulty * 0.38) * (1.36 - keeper.stats.keeping),
		probe = Ball.new(),
		reset = ball.resetCount,
		expires = time + Constants.Match.PenaltyFlightLimit,
		pulse = strike.pulse,
		grade = strike.grade,
	}
end

function Penalty.isInFlight(read, ball, time: number): boolean
	return read ~= nil
		and time < read.expires
		and not ball.owner
		and ball.resetCount == read.reset
		and ball.lastTouch == read.taker
		and ball.contactKind ~= "post"
		and ball.contactKind ~= "bounce"
		and ball.vel.X * read.attack > 4
end

function Penalty.keeperShuffle(keeper, attack: number, input: number, dt: number)
	local line = Penalty.keeperSpot(attack)
	local z = math.clamp(
		keeper.pos.Z + input * Tune.PenaltyKeeperLineSpeed * (0.78 + keeper.stats.agility * 0.34) * dt,
		-Field.GoalHalfWidth + 0.68,
		Field.GoalHalfWidth - 0.68
	)
	keeper.vel = Vector3.zAxis * ((z - keeper.pos.Z) / dt)
	keeper.pos, keeper.face = Math.point(line.X, z), -Vector3.xAxis * attack
	keeper.intent, keeper.lookAt = Vector3.zero, nil
end

-- A small reusable probe follows the same drag, spin and bounces as the match ball.
function Penalty.atPlane(read, ball, x: number, horizon: number): (Vector3?, number?)
	local attack = read.attack
	if (x - ball.pos.X) * attack <= 0 or ball.vel.X * attack <= 1 then
		return nil, nil
	end
	local probe = read.probe
	probe.pos, probe.vel, probe.spin, probe.owner = ball.pos, ball.vel, ball.spin, nil
	local time = 0
	while time < horizon - 0.00001 do
		local dt = math.min(Step, horizon - time)
		local before = probe.pos
		probe:advanceFlight(nil, time + dt, dt)
		if (probe.pos.X - x) * attack >= 0 then
			local blend = (x - before.X) / (probe.pos.X - before.X)
			return before:Lerp(probe.pos, blend), time + dt * blend
		end
		if probe.vel.X * attack <= 1 then
			break
		end
		time += dt
	end
	return nil, nil
end

function Penalty.dive(read, ball, time: number, wanted: number?): boolean
	local actor = read.keeper
	if read.committed or actor.keeperPlay then
		return false
	end
	local contact, lead = Penalty.atPlane(read, ball, actor.pos.X - read.attack * 1.56, Keeper.MaximumLead + 0.06)
	if not contact or not lead or contact.Y > Field.GoalHeight + BallTune.Radius then
		return false
	end
	local desired = if wanted
		then actor.pos.Z + wanted * (Keeper.DiveReach - 0.58)
		else contact.Z + read.anticipation
	local extent = Keeper.DiveReach - 0.34
	local point = Vector3.new(
		contact.X,
		math.min(contact.Y, Keeper.MaximumBallHeight),
		math.clamp(desired, actor.pos.Z - extent, actor.pos.Z + extent)
	)
	local plan = Goalkeeper.plan(actor, point, -read.attack)
	if not plan then
		return false
	end
	read.committed = true
	plan.grip = contact.Y < 2.9
	plan.parry = -Vector3.xAxis * read.attack + Vector3.zAxis * math.sign(point.Z) * 0.60
	Goalkeeper.begin(actor, plan, time, math.clamp(lead, Keeper.MinimumLead, Keeper.MaximumLead), ball)
	return true
end

return table.freeze(Penalty)
