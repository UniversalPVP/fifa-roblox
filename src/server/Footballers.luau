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

local function steer(
	velocity: Vector3,
	desired: Vector3,
	acceleration: number,
	agility: number,
	dt: number
): Vector3
	local targetSpeed = desired.Magnitude
	if targetSpeed < 0.15 then
		return velocity + Math.limit(-velocity, acceleration * Tune.MatchBraking * dt)
	end

	local direction = desired / targetSpeed
	local ahead = velocity:Dot(direction)
	local lateral = velocity - direction * ahead
	local lateralSpeed = lateral.Magnitude
	local reversing = ahead < 0
	local traction = math.clamp(lateralSpeed / 14, 0, 1)
	local stride = math.clamp(ahead / math.max(targetSpeed, 5), 0, 1)
	-- Brake into the turn, push off the supporting leg, then ease towards top speed.
	local push = Tune.FirstStepDrive * (1 - stride) ^ 2
	local forwardGrip = if reversing
		then Tune.ReverseGrip - 0.18 * traction
		elseif ahead > targetSpeed then 1.42
		else 1 + push - 0.23 * traction - 0.15 * stride
	local alongStep = acceleration * forwardGrip * dt
	local lateralStep = acceleration * (1 + Tune.TurnGrip * (0.55 + 0.45 * agility)) * dt
	local along = math.clamp(targetSpeed - ahead, -alongStep, alongStep)
	local across = math.min(lateralSpeed, lateralStep)
	-- The push along the new line and the braking of sideways momentum share one planted step.
	local effort = math.max(1, math.sqrt((along / alongStep) ^ 2 + (across / lateralStep) ^ 2))
	return velocity + (direction * along - Math.unit(lateral) * across) / effort
end

function Footballers.move(actor, dt: number, time: number)
	if actor.sentOff then
		return
	end
	local stats = actor.stats
	local intent = Math.limit(actor.intent or Vector3.zero, 1)
	local stamina = actor.stamina
	local pace = actor.matchPace or 1
	local matchMovement = pace < 1
	local speed = (13.6 + stats.speed * 7.8) * pace
	if matchMovement then
		local requestedSprint = if actor.sprint
				and not actor.protect
				and not actor.jockey
				and not (actor.stunUntil and actor.stunUntil > time)
				and not (actor.slideUntil and actor.slideUntil > time)
			then math.clamp((intent.Magnitude - 0.32) / 0.55, 0, 1)
			else 0
		local effort = requestedSprint * math.clamp((stamina - 0.06) / 0.17, 0, 1)
		speed *= 1 + Tune.MatchSprintBoost * effort
		local recovery = 0.074 + 0.06 * stats.stamina
		local expenditure = 0.12 - 0.045 * stats.stamina
		stamina += dt * (recovery - requestedSprint * (recovery + expenditure))
	elseif actor.sprint and stamina > 0.06 and intent.Magnitude > 0.2 then
		speed *= 1.32
		stamina -= dt * (0.12 - 0.045 * stats.stamina)
	else
		stamina += dt * (0.074 + 0.06 * stats.stamina)
	end
	actor.stamina = math.clamp(stamina, 0, 1)
	speed *= 0.75 + 0.25 * actor.stamina
	if actor.protect then
		speed *= 0.68
	elseif actor.jockey then
		speed *= 0.63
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
	if matchMovement and not sliding then
		actor.vel = steer(actor.vel, desired, acceleration * Tune.MatchAcceleration, stats.agility, dt)
	else
		if desired.Magnitude < 0.15 then
			acceleration *= 1.9
		end
		actor.vel += Math.limit(desired - actor.vel, acceleration * dt)
	end
	-- Only a deliberate cut or a release creates a braking touch.
	local braking = matchMovement
		and not sliding
		and not actor.pendingFeint
		and not actor.pendingTackle
		and previous.Magnitude > 3
		and previous:Dot(desired) < previous.Magnitude ^ 2 * 0.68
	actor.launch = if matchMovement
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
		local turnLoad = math.clamp(actor.vel.Magnitude / 21, 0, 1)
		local rate = Tune.TurnSpeed + stats.agility * 3.2 - turnLoad * 2.7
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
