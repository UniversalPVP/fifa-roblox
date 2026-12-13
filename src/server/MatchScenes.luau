local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Arena = require(script.Parent.Arena)

local MatchScenes = {}
local Field, Tune = Constants.Field, Constants.Cinematics

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function travel(origin: Vector3, destination: Vector3, age: number, duration: number)
	local t = math.clamp(age / duration, 0, 1)
	local delta = destination - origin
	return origin + delta * smooth(t), delta * (6 * t * (1 - t) / duration)
end

local function gesture(mirror: number, amount: number, arm: number, other: number, mood: string, lookAt: Vector3?)
	return {
		pitch = (if mood == "disappointed" then 0.21 else -0.07) * amount,
		roll = 0.04 * amount,
		rise = -0.04 * amount,
		advance = 0,
		brace = 0.08 * amount,
		headYaw = 0,
		headRoll = -0.05 * amount,
		headPitch = (if mood == "disappointed" then 0.28 else -0.10) * amount,
		arm = arm * amount,
		counterArm = other * amount,
		spread = 0.21 * amount,
		flex = 0.32 * amount,
		mirror = mirror,
		mood = mood,
		lookAt = lookAt,
		lookWeight = amount,
	}
end

local function age(scene, time: number): number
	return math.max(0, time - scene.at)
end

function MatchScenes.stage(scene, time: number): string?
	if scene.kind ~= "Intro" then
		return nil
	end
	local elapsed = age(scene, time)
	return if elapsed < Tune.WalkoutTime
		then "Walkout"
		elseif elapsed < Tune.LineupTime then "Lineup"
		else "Kickoff"
end

function MatchScenes.snapshot(scene, time: number)
	local stage = MatchScenes.stage(scene, time)
	local point = if stage == "Walkout"
		then Math.point(0, Tune.WalkoutFocus)
		elseif stage == "Lineup" then Math.point(0, Tune.LineupZ)
		elseif stage == "Kickoff" then Vector3.zero
		else scene.point
	return {
		id = scene.id,
		kind = scene.kind,
		age = age(scene, time),
		duration = scene.duration,
		stage = stage,
		side = scene.side,
		point = point,
		actorId = scene.actorId,
		otherId = scene.otherId,
		displayName = scene.displayName,
		variant = scene.variant,
		skippable = true,
		changes = scene.changes,
	}
end

local function lineup(actor)
	local lane = if actor.side == "H" then -1 else 1
	local index = actor.index or 1
	return Math.point(lane * (2.9 + (index - 1) * Tune.LineupGap), Tune.LineupZ)
end

local function introduction(actor, elapsed)
	local lane = if actor.side == "H" then -1 else 1
	local index = actor.index or 1
	if elapsed < Tune.WalkoutTime then
		local speed = Tune.WalkoutSpeed + 0.24 * math.sin(index * 0.92 + lane)
		local f = math.clamp((elapsed - 0.35) / 2.05, 0, 1)
		local drift = 0.95 * smooth(f)
		local x = lane * (Tune.WalkoutLane + drift)
		local z = Tune.TunnelStart - (index - 1) * Tune.WalkoutGap + elapsed * speed
		local velocity = Math.point(lane * 0.95 * 6 * f * (1 - f) / 2.05, speed)
		local position = Math.point(x, z)
		local glance = smooth((elapsed - index * 0.052 - 0.60) / 0.38)
			* smooth((Tune.WalkoutTime - elapsed) / 0.43)
		local pose = if index % 3 == 1
			then gesture(lane, glance * 0.53, 0.22, 0.19, "focus", position + Math.point(lane * 11, 15))
			else nil
		return position, velocity.Unit, velocity, pose
	elseif elapsed < Tune.LineupTime then
		local lag = ((index * 3 + lane) % 5) * 0.065
		local wave = smooth((elapsed - Tune.WalkoutTime - lag) / 0.35) * smooth((Tune.LineupTime - elapsed) / 0.35)
		local spot = lineup(actor)
		local pose = gesture(
			lane,
			wave,
			if index % 4 == 1 then 1.42 else 0.14,
			0.11,
			if index % 4 == 1 then "satisfied" else "focus",
			spot + Math.point(lane * 7, -18)
		)
		pose.roll = wave * math.sin(index) * 0.04
		return spot, -Vector3.zAxis, Vector3.zero, pose
	end
	return nil
end

local function intermission(actor, elapsed)
	local lane = if actor.side == "H" then -1 else 1
	local index = actor.index or 1
	local toward = Math.point(math.clamp(actor.pos.X * 0.40, -26, 26) + lane * 2.2, -Field.HalfWidth - 8)
	local delta = toward - actor.pos
	local direction = Math.unit(Math.planar(delta), actor.face)
	local moving = smooth((elapsed - 0.24 - index * 0.043) / 0.76)
	local distance = math.min(delta.Magnitude, math.max(0, elapsed - 0.45 - index * 0.039) * 7.7)
	local pose = if index % 4 == 2
		then gesture(lane, math.sin(math.clamp(elapsed / 1.7, 0, 1) * math.pi) * 0.8, 0.58, 0.16, "focus", toward)
		else nil
	return actor.pos + direction * distance * moving,
		Math.unit(actor.face:Lerp(direction, moving), direction),
		direction * (if distance < delta.Magnitude - 0.1 then moving * 7.7 else 0),
		pose
end

local function conclusion(scene, actor, elapsed)
	local index = actor.index or 1
	local delay = index % 4 * 0.10
	local victorious = scene.side == actor.side
	local disappointed = scene.side ~= nil and not victorious
	local fan = Math.point(actor.pos.X * 0.48, -Field.HalfWidth + 4)
	local face = Math.unit(Math.planar(fan - actor.pos), actor.face)
	local t = math.max(0, elapsed - delay)
	local weight = smooth(t / 0.53)
	local rhythmic = if victorious
		then 0.66 + 0.34 * math.sin(math.min(t * 2.45, math.pi))
		else 0.64 + 0.18 * smooth(t / 1.6)
	local intensity = weight * rhythmic
	local mirror = if index % 2 == 0 then -1 else 1
	if victorious then
		local pose = gesture(mirror, intensity, if index % 3 == 0 then 1.35 else 1.88, 1.51, "satisfied", fan)
		pose.rise = weight * math.sin(math.min(math.pi, t * 2.25)) * 0.075
		pose.brace = weight * 0.21
		local spot, velocity = travel(actor.pos, actor.pos + face * (2.15 + index % 3 * 0.35), t, 1.6)
		return spot, Math.unit(actor.face:Lerp(face, weight), face), velocity, pose
	elseif disappointed then
		local pose = gesture(
			mirror,
			intensity,
			if index % 3 == 0 then 2.07 else 0.50,
			if index % 3 == 0 then 1.94 else 0.38,
			"disappointed"
		)
		pose.pitch, pose.rise = 0.51 * intensity, -0.25 * intensity
		pose.brace = 0.45 * intensity
		return actor.pos, actor.face, Vector3.zero, pose
	end
	local spot, velocity = travel(actor.pos, actor.pos + face * 4, t, 1.8)
	return spot,
		Math.unit(actor.face:Lerp(face, weight), face),
		velocity,
		gesture(mirror, intensity, 0.77, 0.43, "focus", fan)
end

local function substitution(lane, elapsed, entering)
	local point = Math.point(lane.x, -Field.HalfWidth)
	local inside = point + Vector3.zAxis * 6.9
	local greet = point + Math.point(if entering then 0.74 else -0.74, if entering then -1.7 else -0.6)
	local outside = point - Vector3.zAxis * 7.2
	local first, last = if entering then outside else inside, if entering then inside else outside
	local wait = if entering then 0.22 else 0
	local position, velocity
	if elapsed < Tune.SubstitutionTurn then
		position, velocity = travel(first, greet, elapsed - wait, Tune.SubstitutionTurn - wait - 0.20)
	else
		position, velocity =
			travel(greet, last, elapsed - Tune.SubstitutionTurn, Tune.SubstitutionTime - Tune.SubstitutionTurn)
	end
	local direction = if entering then Vector3.zAxis else -Vector3.zAxis
	local greeting = smooth((elapsed - Tune.SubstitutionTurn + 0.39) / 0.29)
		* smooth((Tune.SubstitutionTurn + 0.42 - elapsed) / 0.28)
	local toward = greet + Vector3.xAxis * (if entering then -1.48 else 1.48)
	return position, direction, velocity, gesture(-1, greeting, 1.32, 0.32, "satisfied", toward)
end

function MatchScenes.pose(scene, actor, time: number)
	if not scene then
		return nil
	end
	local elapsed = age(scene, time)
	if scene.kind == "Intro" then
		return introduction(actor, elapsed)
	elseif scene.kind == "Halftime" then
		return intermission(actor, elapsed)
	elseif scene.kind == "Fulltime" then
		return conclusion(scene, actor, elapsed)
	elseif scene.kind == "Substitution" then
		local entry = scene.entrants[actor]
		if entry then
			return substitution(entry, elapsed, true)
		end
	end
	return nil
end

function MatchScenes.renderOutgoing(scene, time: number)
	if scene and scene.kind == "Substitution" then
		local elapsed = age(scene, time)
		for _, change in scene.substitutes do
			local position, face, velocity, pose = substitution(change, elapsed, false)
			Arena.pose(change.outgoing.visual, position, face, velocity.Magnitude, time, nil, nil, {
				velocity = velocity,
				reaction = pose,
			})
		end
	end
end

function MatchScenes.destroy(scene)
	if scene and scene.substitutes then
		for _, change in scene.substitutes do
			change.outgoing.visual.model:Destroy()
		end
	end
end

return table.freeze(MatchScenes)
