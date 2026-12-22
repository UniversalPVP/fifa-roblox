local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)

local Field, Tune = Constants.Field, Constants.Player
local Footballers = {}

function Footballers.action(
	actor,
	name: string,
	time: number,
	duration: number,
	contact: number?,
	direction: Vector3?
)
	actor.action = name
	actor.kickStyle, actor.kickPower = nil, nil
	actor.actionStart = time
	actor.actionEnd = time + duration
	actor.actionDirection = direction or actor.face
	actor.actionContact, actor.actionBall, actor.actionFoot = contact, nil, nil
end

function Footballers.nearest(team, point: Vector3, excluded, allowKeeper: boolean?)
	local best, smallest
	for _, actor in team do
		if not actor.sentOff and actor ~= excluded and (allowKeeper or not actor.keeper) then
			local distance = Math.planar(actor.pos - point).Magnitude
			if not smallest or distance < smallest then
				best, smallest = actor, distance
			end
		end
	end
	return best, smallest or math.huge
end

-- Resolve the braking and pushing forces in the new running direction.
-- No delay on input. A loaded leg can spend its grip on the turn or the push,
-- but cannot apply both at full strength in the same step.
local function steer(
	velocity: Vector3,
	desired: Vector3,
	acceleration: number,
	agility: number,
	carrying: boolean,
	dt: number
): Vector3
	local target = desired.Magnitude
	local speed = velocity.Magnitude
	if target < 0.15 then
		if speed < 0.001 then
			return Vector3.zero
		end
		local planting = 0.46 + 0.54 * math.min(1, speed / Tune.BrakeEase)
		return velocity * math.max(0, 1 - acceleration * Tune.MatchBraking * planting * dt / speed)
	end

	local axis = desired / target
	local ahead = velocity:Dot(axis)
	local side = velocity - axis * ahead
	local across = side.Magnitude
	local load = math.min(1, speed / 20)
	local grip = 0.87 + 0.18 * agility
	local weight = if carrying then 0.93 else 1
	local speedRatio = math.clamp(ahead / math.max(target, Tune.FootworkSpeed), 0, 1)
	-- As the cut closes beyond 90°, load the old support foot before
	-- pushing out. Brake along the old path so the first step never
	-- kicks sideways *away* from the requested turn on diagonal reversals.
	local reverse = math.clamp(-ahead / math.max(speed, Tune.FootworkSpeed), 0, 1)
	local push
	if ahead > target then
		-- Easing off sprint keeps more momentum than releasing the stick.
		push = 0.60 + 0.68 * math.clamp((ahead - target) / 12, 0, 1)
	else
		push = (1 + Tune.FirstStepDrive * (1 - speedRatio) ^ 2 - Tune.TopSpeedFalloff * speedRatio ^ 2) * weight
		push *= 1 - 0.30 * math.min(1, across / 15)
	end
	local alongStep = acceleration * push * dt
	local lateralStep = acceleration * Tune.TurnGrip * grip * (1 - 0.10 * load) * weight * dt
	-- Near the requested speed, ease out of the push. A small stick input
	-- must still take several steps to redirect a full sprint. For hard
	-- cuts the grip limits above take over immediately.
	local settling = if ahead > target then Tune.CoastResponse else Tune.RunResponse
	local response = (Tune.SteeringResponse + (Tune.SprintSteering - Tune.SteeringResponse) * load) * grip * weight
	local along = math.clamp((target - ahead) * (1 - math.exp(-settling * dt)), -alongStep, alongStep)
	local lateral = math.min(across * (1 - math.exp(-response * dt)), lateralStep)
	local budget = math.max(1, math.sqrt((along / alongStep) ^ 2 + (lateral / lateralStep) ^ 2))
	local correction = if across > 0.001 then side * (lateral / across) else side
	local change = (axis * along - correction) / budget
	if reverse > 0 then
		local planting = (axis * 0.34 - velocity.Unit * 0.66) * (acceleration * Tune.ReverseGrip * grip * dt)
		change = Math.limit(change:Lerp(planting, reverse), (desired - velocity).Magnitude)
	elseif speed > 1 and ahead > speed * Tune.BendStart then
		-- On a running arc the planted foot turns momentum. Repeated small
		-- course corrections should not spend a full braking impulse each.
		local cosine = math.min(1, ahead / speed)
		local mix = math.min(1, (cosine - Tune.BendStart) / (Tune.BendFull - Tune.BendStart))
		mix = mix * mix * (3 - 2 * mix) * math.min(1, across / 1.4)
		local directed = velocity + change
		local length = directed.Magnitude
		if mix > 0 and length > 0.1 then
			local cruising = target * (1 - Tune.BendCost * load * (1 - cosine * cosine))
			local reserve = 1 - 0.66 * lateral / lateralStep
			local drive =
				math.clamp((cruising - speed) * (1 - math.exp(-settling * dt)), -alongStep, alongStep * reserve)
			local keep = speed + drive - length
			if keep > 0 then
				return directed * (1 + mix * keep / length)
			end
		end
	end
	return velocity + change
end

function Footballers.runSpeed(actor): number
	return (Tune.BaseSpeed + actor.stats.speed * Tune.SpeedRange)
		* (actor.matchPace or Tune.MatchPace)
		* (0.75 + 0.25 * actor.stamina)
end

function Footballers.move(actor, dt: number, time: number, hasBall: boolean?)
	if actor.sentOff then
		return
	end
	local stats = actor.stats
	local intent = Math.limit(actor.intent or Vector3.zero, 1)
	local stamina = actor.stamina
	local carrying = hasBall == true and not actor.keeper
	local speed = Footballers.runSpeed(actor)
	local requestedSprint = if actor.sprint
			and not actor.protect
			and not actor.jockey
			and not (actor.stunUntil and actor.stunUntil > time)
			and not (actor.slideUntil and actor.slideUntil > time)
		then math.clamp((intent.Magnitude - 0.32) / 0.55, 0, 1)
		else 0
	-- Avoid a noticeable gear change near the sprint trigger threshold.
	requestedSprint = requestedSprint * requestedSprint * (3 - 2 * requestedSprint)
	local effort = requestedSprint * math.clamp((stamina - 0.06) / 0.17, 0, 1)
	speed *= 1 + Tune.MatchSprintBoost * effort
	if carrying then
		-- A close walk needs no speed penalty. A full push exposes the ball.
		local demand = math.clamp((intent.Magnitude - 0.28) / 0.72, 0, 1)
		local cost = Tune.ControlCost + (1 - stats.dribble) * Tune.TechniqueCost + effort * Tune.SprintCost
		speed *= 1 - demand * cost
	end
	local recovery = 0.074 + 0.06 * stats.stamina
	local expenditure = 0.12 - 0.045 * stats.stamina
	stamina += dt * (recovery - requestedSprint * (recovery + expenditure))
	actor.stamina = math.clamp(stamina, 0, 1)
	if actor.protect then
		speed = if carrying and actor.retreatAt == time then math.min(speed * 0.68, Tune.RetreatSpeed) else speed * 0.68
	elseif actor.jockey then
		local look = actor.lookAt or actor.face
		local alignment = if intent.Magnitude > 0.01 then math.clamp(look:Dot(intent.Unit), -1, 1) else 0
		local cost = Tune.StrafeCost * (1 - alignment * alignment) + Tune.BackpedalCost * math.max(0, -alignment)
		speed *= 0.67 * (1 - cost)
	end
	local previous = actor.vel
	local desired = intent * speed
	local sliding = actor.slideUntil and actor.slideUntil > time
	if sliding then
		desired = (actor.slideDirection or actor.face) * (18 + 7 * stats.speed)
	elseif actor.stunUntil and actor.stunUntil > time then
		desired = Vector3.zero
	end
	local acceleration = 26 + 36 * stats.acceleration
	if not sliding then
		actor.vel = steer(actor.vel, desired, acceleration * Tune.MatchAcceleration, stats.agility, carrying, dt)
	else
		actor.vel += Math.limit(desired - actor.vel, acceleration * dt)
	end
	-- Only a deliberate cut or a release creates a braking touch.
	local braking = carrying
		and not sliding
		and not actor.pendingFeint
		and not actor.pendingTackle
		and previous.Magnitude > 3
		and previous:Dot(desired) < previous.Magnitude ^ 2 * 0.68
	actor.launch = if carrying
			and not sliding
			and desired.Magnitude > actor.vel.Magnitude + 1
			and actor.vel:Dot(desired) > 0
		then (actor.vel - previous) / math.max(0.001, dt)
		else nil
	actor.brakeTarget = if braking then desired else nil
	actor.deceleration = if braking then (actor.vel - previous) / math.max(0.001, dt) else nil
	local position = actor.pos + actor.vel * dt
	actor.pos = Math.point(
		math.clamp(position.X, -Field.HalfLength - 1, Field.HalfLength + 1),
		math.clamp(position.Z, -Field.HalfWidth - 1, Field.HalfWidth + 1)
	)
	local facing = if actor.pendingTackle
		then actor.actionDirection
		elseif actor.lookAt then actor.lookAt
		else if intent.Magnitude > 0.12 then intent.Unit else actor.face
	local face = actor.face
	local alignment = math.clamp(face:Dot(facing), -1, 1)
	if alignment < 0.99999 and facing.Magnitude > 0.001 then
		local cross = face.Z * facing.X - face.X * facing.Z
		local angle = if math.abs(cross) < 0.00001 and alignment < 0
			then (actor.turnSide or 1) * math.pi
			else math.atan2(cross, alignment)
		if math.abs(angle) > 0.18 then
			actor.turnSide = math.sign(angle)
		end
		local turnLoad = math.clamp(actor.vel.Magnitude / 20, 0, 1)
		local rate = Tune.TurnSpeed + stats.agility * 3.2 - turnLoad * (if carrying then 3.65 else 3.1)
		local turn = math.clamp(angle * (1 - math.exp(-dt * (13 + stats.agility * 4))), -rate * dt, rate * dt)
		local cosine, sine = math.cos(turn), math.sin(turn)
		actor.face = Math.point(face.X * cosine + face.Z * sine, face.Z * cosine - face.X * sine)
	end
	actor.lookAt = nil
end

function Footballers.separate(actors)
	for i, first in actors do
		if first.sentOff then
			continue
		end
		for j = i + 1, #actors do
			local second = actors[j]
			if not second.sentOff and not (first.wallJumpAt and second.wallJumpAt) then
				local offset = second.pos - first.pos
				local distance = offset.Magnitude
				if distance < 2.5 then
					local separation = Math.unit(offset, Vector3.zAxis) * ((2.5 - distance) * 0.17)
					if not first.wallJumpAt then
						first.pos -= separation
					end
					if not second.wallJumpAt then
						second.pos += separation
					end
				end
			end
		end
	end
end

return Footballers
