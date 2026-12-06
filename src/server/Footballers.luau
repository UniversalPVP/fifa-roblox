local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)

local Field = Constants.Field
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
	actor.actionContact, actor.actionBall = contact, nil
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

function Footballers.move(actor, dt: number, time: number)
	if actor.sentOff then
		return
	end
	local stats = actor.stats
	local intent = Math.limit(actor.intent or Vector3.zero, 1)
	local stamina = actor.stamina
	local pace = actor.matchPace or 1
	local speed = (13.6 + stats.speed * 7.8) * pace
	local sprinting = actor.sprint and stamina > 0.06 and intent.Magnitude > 0.2
	if sprinting then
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
	local desired = intent * speed
	if actor.slideUntil and actor.slideUntil > time then
		desired = (actor.slideDirection or actor.face) * (18 + 7 * stats.speed)
	elseif actor.stunUntil and actor.stunUntil > time then
		desired = Vector3.zero
	end
	local acceleration = 26 + 36 * stats.acceleration
	if pace < 1 and not (actor.slideUntil and actor.slideUntil > time) then
		acceleration *= Constants.Player.MatchAcceleration
		local velocity = actor.vel
		if desired.Magnitude > 0.15 and velocity.Magnitude > 5 then
			local direction = desired.Unit
			local across = velocity - direction * velocity:Dot(direction)
			-- A planted foot sheds lateral momentum faster than a new stride builds speed.
			actor.vel -= Math.limit(
				across,
				acceleration * Constants.Player.TurnGrip * dt * (0.75 + 0.5 * stats.agility)
			)
		end
	end
	if desired.Magnitude < 0.15 then
		acceleration *= 1.9
	end
	actor.vel += Math.limit(desired - actor.vel, acceleration * dt)
	local position = actor.pos + actor.vel * dt
	actor.pos = Math.point(
		math.clamp(position.X, -Field.HalfLength - 1, Field.HalfLength + 1),
		math.clamp(position.Z, -Field.HalfWidth - 1, Field.HalfWidth + 1)
	)
	local facing = if actor.pendingTackle
		then actor.actionDirection
		elseif actor.lookAt then actor.lookAt
		else if intent.Magnitude > 0.12 then intent.Unit else actor.face
	local face, blend = actor.face, 1 - math.exp(-dt * (11 + stats.agility * 5))
	local alignment = face:Dot(facing)
	if alignment < -0.86 then
		-- Normalizing a linear blend can leave exact opposite inputs facing the old way.
		local cross = face.Z * facing.X - face.X * facing.Z
		local turn = (if math.abs(cross) < 0.00001 then math.pi else math.atan2(cross, alignment)) * blend
		local cosine, sine = math.cos(turn), math.sin(turn)
		actor.face = Math.point(face.X * cosine + face.Z * sine, face.Z * cosine - face.X * sine)
	else
		actor.face = Math.unit(face:Lerp(facing, blend), facing)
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
			if not second.sentOff then
				local offset = second.pos - first.pos
				local distance = offset.Magnitude
				if distance < 2.5 then
					local separation = Math.unit(offset, Vector3.zAxis) * ((2.5 - distance) * 0.17)
					first.pos -= separation
					second.pos += separation
				end
			end
		end
	end
end

return Footballers
