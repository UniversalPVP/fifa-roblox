local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Arena = require(script.Parent.Arena)
local SoccerScene = require(script.Parent.SoccerScene)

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

local function beat(t, start, peak, release, finish)
	return smooth((t - start) / (peak - start)) * smooth((finish - t) / (finish - release))
end

-- Interpolate heading around the vertical axis even when the two directions
-- oppose one another. A normalized linear blend would flip by 180 degrees.
local function turn(from, toward, weight)
	local angle = math.atan2(from.X * toward.Z - from.Z * toward.X, from:Dot(toward)) * weight
	local c, s = math.cos(angle), math.sin(angle)
	return Math.point(c * from.X - s * from.Z, s * from.X + c * from.Z)
end

local function right(face)
	return Math.point(-face.Z, face.X)
end

local function applause(pose, t, weight)
	-- Distances relative to the chest. Each palm has its own wrist target.
	pose.clap = weight
	pose.open = 0.095 + 0.28 * (0.5 + 0.5 * math.cos(t * 16.8))
	pose.headPitch += 0.065 * math.sin(t * 8.4) * weight
end

local function onPitch(p)
	return Math.point(
		math.clamp(p.X, -Field.HalfLength + 0.9, Field.HalfLength - 0.9),
		math.clamp(p.Z, -Field.HalfWidth + 0.9, Field.HalfWidth - 0.9)
	)
end

-- Choose nearby partners once. Never move a distant teammate across the
-- pitch to fill a shot. The tactical coordinates are read-only.
local function closest(team, lead, range, excluded)
	local best
	for _, player in team do
		if player ~= lead and player ~= excluded and not player.keeper and not player.sentOff then
			local distance = (player.pos - lead.pos).Magnitude
			if distance < range then
				best, range = player, distance
			end
		end
	end
	return best
end

local function facingStands(pos)
	local inside = if pos.X >= 0 then -1 else 1
	local flank = if pos.Z > Field.HalfWidth * 0.46 then -1 else 1
	return Math.unit(Math.point(inside, flank * 0.78))
end

-- Two paths share a clock, contact and facing, so the partner never has
-- to chase the position of a rig rendered on another frame.
local function makePair(leader, partner, face, endPoint, meet)
	if not partner then
		return nil
	end
	local lateral = right(face)
	local sign = if (partner.pos - leader.pos):Dot(lateral) < 0 then -1 else 1
	local across = lateral * sign
	local destination = endPoint + across * 1.98
	if (onPitch(destination) - destination).Magnitude > 0.15 then
		return nil
	end
	if (destination - partner.pos).Magnitude > meet * 13.4 then
		return nil
	end
	-- Do not run through the scorer from directly behind.
	local relative = partner.pos - leader.pos
	local d = across * 1.98 - relative
	local f = math.clamp(-relative:Dot(d) / math.max(0.001, d:Dot(d)), 0, 1)
	if (relative + d * f).Magnitude < 1.13 then
		return nil
	end
	return {
		leader = leader,
		partner = partner,
		face = face,
		sign = sign,
		across = across,
		goal = endPoint,
		spot = destination,
		meet = meet,
	}
end

local function partnerPose(pair, actor, t, contact, low)
	local side = if actor == pair.leader then 1 else -1
	local point = if side == 1 then pair.goal else pair.spot
	local wait = if side == 1 then 0 else 0.12
	local spot, vel = travel(actor.pos, point, t - wait, pair.meet - wait)
	local inward = pair.across * side
	local towards = Math.unit(pair.face * 0.76 + inward * 0.65, pair.face)
	local direction = Math.unit(point - actor.pos, actor.face)
	local runWeight = smooth((point - actor.pos).Magnitude / 3)
	local facing = turn(actor.face, direction, runWeight * smooth((t - wait) / 0.31))
	facing = turn(facing, towards, smooth((t - wait) / (pair.meet - wait)))
	local weight = beat(t, contact - 0.42, contact - 0.07, contact + 0.04, contact + 0.39)
	local pose = gesture(pair.sign * side, weight, 0.65, 0.19, if low then "focus" else "satisfied")
	pose.lookAt = spot + inward * 2 + pair.face * 0.3
	pose.lookWeight = 0.61 * beat(t, contact - 0.72, contact - 0.23, contact + 0.01, contact + 0.39)
	pose.pitch = weight * (if low then 0.09 else -0.035)
	pose.headPitch = (if low then 0.11 else -0.05) * weight
	pose.rise = weight * (if low then -0.08 else 0.045)
	-- Bring the inside edges of both palms together. The former target was
	-- a full palm apart before the forearm rotation and body fit offsets.
	pose.armTarget = pair.goal
		+ pair.across * 0.99
		- inward * (if low then 0.061 else 0.016)
		+ pair.face * (if low then 0.47 else 0.25)
		+ Vector3.yAxis * (if low then 2.64 else 3.57)
	pose.reach = weight
	return spot, facing, vel, pose
end

local function stillLook(actor, to, pose)
	return actor.pos, turn(actor.face, to, pose.lookWeight * 0.64), Vector3.zero, pose
end

function MatchScenes.planGoal(scene, leader, team, rivals, emote)
	if not leader then
		return
	end
	local face = facingStands(leader.pos)
	local teammate = closest(team, leader, Constants.Celebration.JoinRange)
	local advance = if emote == "Jump" then 0.34 elseif emote == "Arms" then 3.35 else 1.63
	local goal = onPitch(leader.pos + face * advance)
	local pair = makePair(leader, teammate, face, goal, Tune.GoalGather)
	scene.leader, scene.face, scene.goal, scene.pair = leader, face, goal, pair
	scene.openingAction = Constants.Celebration.Poses[emote].action
	scene.partnerId = pair and pair.partner.id
	scene.support = closest(team, leader, Constants.Celebration.JoinRange, pair and pair.partner)
	scene.marker = closest(rivals, leader, 16)
	scene.keeper = rivals[1]
	if scene.support then
		local player = scene.support
		local offset = player.pos - goal
		local distance = math.min(8.5, math.max(0, offset.Magnitude - 3.1))
		local desired = player.pos - Math.unit(offset) * distance
		if pair and offset:Dot(pair.across) > 0 then
			-- A second arrival from the same wing stays behind the first.
			if (desired - pair.spot).Magnitude < 2 then
				desired = player.pos
			end
		end
		scene.follow = desired
	end
end

function MatchScenes.goalPose(scene, actor, time)
	local t = time - scene.at
	local leader = scene.leader
	if not leader or t >= scene.duration then
		return nil
	end
	local pair = scene.pair
	if pair and (actor == leader or actor == pair.partner) then
		local spot, facing, velocity, pose = partnerPose(pair, actor, t, Tune.GoalGreeting, false)
		if scene.lateChoice then
			pose.reach, pose.arm, pose.counterArm, pose.flex, pose.spread = 0, 0, 0, 0, 0
			if actor ~= leader then
				applause(pose, t, beat(t, 1.05, 1.39, 1.98, 2.38))
			end
		end
		if actor == leader then
			facing = turn(actor.face, scene.face, smooth(t / 0.43))
			facing = turn(facing, Math.unit(scene.face * 0.76 + pair.across * 0.65), smooth((t - 0.85) / 0.31))
			SoccerScene.goal(scene, actor, time, pose)
		else
			local call = beat(t, 0.26, 0.7, 1.05, 1.41)
			pose.counterArm += 1.46 * call
			pose.spread += 0.24 * call
		end
		return spot, facing, velocity, pose
	elseif actor == leader then
		local spot, v = travel(actor.pos, scene.goal, t, 1.23)
		local w = beat(t, 1.35, 1.72, 2.01, scene.duration)
		local p = gesture(1, w, 1.45, 0.15, "satisfied")
		p.headYaw = 0.34 * w
		p.flex = 0.67 * w
		if scene.lateChoice then
			p = gesture(1, 0, 0, 0, "satisfied")
		end
		SoccerScene.goal(scene, actor, time, p)
		return spot, turn(actor.face, scene.face, smooth(t / 0.43)), v, p
	elseif actor == scene.support then
		local spot, v = travel(actor.pos, scene.follow, t - 0.26, 1.46)
		local at = Math.unit(scene.goal - spot, scene.face)
		local w = beat(t, 0.65, 1.22, 2.05, scene.duration)
		local pose = gesture(1, w, 0.88, 0.93, "satisfied", scene.goal)
		applause(pose, t + 0.12, w)
		return spot, turn(actor.face, at, smooth(t / 0.65)), v, pose
	elseif actor == scene.keeper or actor == scene.marker then
		local keeper = actor == scene.keeper
		local w = beat(t, if keeper then 0.59 else 0.19, 0.97, 1.62, scene.duration)
		local pose = gesture(-1, w, if keeper then 0.5 else 0.21, 0.18, "disappointed", scene.goal)
		pose.headYaw = 0.23 * math.sin(9 * t) * w
		pose.pitch = -w * (if keeper then 0.27 else 0.15)
		pose.spread = w * (if keeper then 0.42 else 0.08)
		return stillLook(actor, Math.unit(scene.goal - actor.pos, actor.face), pose)
	elseif actor.side == scene.side and not actor.keeper then
		local w = beat(t, 0.25 + actor.index % 4 * 0.14, 1.02, 1.37, 2.22)
		local pose = gesture(1, w, if actor.index % 2 == 0 then 1.77 else 0.53, 0.32, "satisfied", leader.pos)
		if actor.index % 2 == 1 then
			applause(pose, t + actor.index * 0.08, w)
		end
		return stillLook(actor, Math.unit(leader.pos - actor.pos, actor.face), pose)
	end
	return nil
end

function MatchScenes.planMiss(miss, team, opponents)
	miss.partner = closest(team, miss.actor, 15)
	miss.keeper = opponents[1]
	if miss.cause == "Saved" then
		miss.defender = closest(opponents, miss.keeper, 22)
	end
end

function MatchScenes.missPose(miss, actor, time, live, speed, owner, ball)
	local t = time - miss.start
	if t < 0 or t >= Constants.Celebration.MissDuration then
		return nil
	end
	local saved = miss.cause == "Saved"
	if saved and actor == miss.keeper and owner == actor then
		-- The keeper is still holding the ball. Let the normal glove IK and
		-- distribution win; only lift the chin and look upfield.
		local w = beat(t, 0.42, 0.73, 0.84, 1.12)
		local pose = gesture(1, w, 0, 0, "satisfied")
		pose.headPitch = 0.16 * w
		pose.headYaw = 0.28 * w
		return pose
	end
	if owner == actor or (live and (speed > 9 or (actor.pos - ball).Magnitude < 4)) then
		return nil
	end
	local mirror = if actor.index % 2 == 0 then -1 else 1
	local w = beat(t, 0.04, 0.36, 0.56, 1.11)
	if actor == miss.actor then
		local pose = gesture(mirror, w, 0.21, 0.3, "disappointed", miss.point)
		pose.headYaw = math.sin(t * 12.3) * 0.22 * w
		pose.lookWeight *= 0.42
		if miss.cause == "Post" then
			pose.headPitch = -0.19 * w
			pose.brow = w
			pose.pitch = 0.08 * w
		elseif saved then
			pose.pitch = -0.24 * w
			pose.spread = 0.36 * w
			pose.headPitch = -0.18 * w
			pose.arm = 0.68 * w
		elseif miss.id % 2 == 0 then
			pose.temples = w
			pose.pitch = -0.18 * w
			pose.headPitch = -0.15 * w
		else
			pose.arm = 0.97 * w
			pose.spread = 0.57 * w
			pose.flex = 0.49 * w
			pose.headPitch = -0.23 * w
		end
		return pose
	end
	local response = beat(t, 0.22, 0.56, 0.72, 1.13)
	if actor == miss.defender and (not live or owner == miss.keeper) then
		local pose = gesture(mirror, response, 1.32, 0.14, "satisfied", miss.keeper.pos)
		pose.flex = 0.66 * response
		return pose
	elseif actor == miss.partner then
		local pose = gesture(mirror, response, 0.47, 0.36, "focus", miss.actor.pos)
		if saved then
			pose.arm = response * 0.98
		else
			applause(pose, t, response)
		end
		return pose
	end
	return nil
end

local function elapsedTime(scene, time: number): number
	return math.max(0, time - scene.at)
end

function MatchScenes.stage(scene, time: number): string?
	if scene.kind ~= "Intro" then
		return nil
	end
	local elapsed = elapsedTime(scene, time)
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
		age = elapsedTime(scene, time),
		duration = scene.duration,
		stage = stage,
		side = scene.side,
		point = point,
		actorId = scene.actorId,
		otherId = scene.otherId,
		partnerId = scene.partnerId,
		otherFacing = scene.otherFacing,
		facing = scene.face,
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
		local pose = gesture(lane, glance * 0.45, 0.18, 0.1, "focus", position + Math.point(lane * 13, 14))
		local timing = elapsed - 0.085 * (index % 5)
		if actor.keeper then
			applause(pose, timing, beat(timing, 0.12, 0.5, 1.11, 1.58))
		elseif index % 4 == 2 then
			pose.arm = 1.84 * beat(timing, 0.34, 0.75, 1.15, 1.64)
			pose.headPitch = -0.1 * glance
		elseif index % 4 == 3 then
			pose.headYaw = glance * 0.62
			pose.headPitch = 0.12 * math.sin(9 * timing) * glance
		end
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
		if index % 4 == 1 then
			pose.arm = wave * (2.14 + 0.12 * math.sin(elapsed * 13))
			pose.spread = wave * (0.43 + 0.17 * math.sin(elapsed * 11))
		elseif index % 4 == 2 then
			applause(pose, elapsed - lag, wave)
		elseif index % 4 == 3 then
			pose.headPitch = 0.2 * wave
			pose.chest = wave
		else
			pose.headYaw = 0.31 * wave
			pose.rise = -0.11 * wave
		end
		return spot, -Vector3.zAxis, Vector3.zero, pose
	end
	return nil
end

function MatchScenes.planBreak(scene, leader, team, opponents)
	if not leader then
		return
	end
	scene.leader = leader
	local half = scene.kind == "Halftime"
	local matchDrawn = not half and not scene.side
	local mate = closest(if matchDrawn then opponents else team, leader, if half then 13 else 15)
	local face = if half
		then Math.unit(Math.point(-leader.pos.X * 0.52, -Field.HalfWidth - 8 - leader.pos.Z), -Vector3.zAxis)
		else Math.unit(
			Math.point(-leader.pos.X * 0.31, if leader.pos.Z < -Field.HalfWidth + 18 then 24 else -47)
		)
	local goal = onPitch(leader.pos + face * (if half then 5.3 else 1.65))
	scene.face = face
	scene.pair = makePair(leader, mate, face, goal, if half then 1.66 else Tune.FinalGather)
	scene.partnerId = scene.pair and scene.pair.partner.id
end

local function intermission(scene, actor, t)
	local index = actor.index or 1
	local lane = if actor.side == "H" then -1 else 1
	local pair = scene.pair
	if pair and (actor == pair.leader or actor == pair.partner) then
		local first = actor == pair.leader
		local side = if first then pair.sign else -pair.sign
		local destination = if first then pair.goal else pair.spot
		local spot, v = travel(actor.pos, destination, t - 0.09, pair.meet)
		local u = math.max(0, t - pair.meet - 0.09)
		local forward = math.min(1, u / 0.43)
		spot += pair.face * (5.6 * math.max(0, u - 0.215 * forward) * forward)
		v += pair.face * 5.6 * forward
		local weight = if first then beat(t, 0.64, 1.21, 1.53, 2.1) else beat(t, 1.21, 1.64, 1.92, 2.46)
		local sideways = pair.across * (if first then 1 else -1)
		local pose = gesture(
			side,
			weight,
			if first then 1.04 else 0.39,
			0.15,
			"focus",
			spot + sideways * 2 + pair.face * 0.68
		)
		pose.headPitch = if first then -0.07 * weight else 0.20 * math.sin(11 * t) * weight
		pose.flex += 0.22 * weight
		pose.lookWeight = 0.76 * beat(t, 0.59, 1.13, 1.95, 2.48)
		local direction = Math.unit(destination - actor.pos, pair.face)
		local face = turn(actor.face, direction, smooth(t / 0.45))
		return spot, turn(face, pair.face, smooth((t - 0.93) / 0.67)), v, pose
	end
	local exit = Math.point(math.clamp(actor.pos.X * 0.40, -26, 26) + lane * 2.2, -Field.HalfWidth - 8)
	local direction = Math.unit(exit - actor.pos, actor.face)
	local age = math.max(0, t - 0.1 - (index % 5) * 0.073)
	-- Integral of the speed ramp keeps the stride phase in step with the walk.
	local ramp = math.min(1, age / 0.48)
	local pace = 5.8 + (index % 4) * 0.57
	local distance = pace * (age - 0.24 * ramp) * ramp
	local spot = actor.pos + direction * math.min(distance, (exit - actor.pos).Magnitude)
	local velocity = if distance < (exit - actor.pos).Magnitude then direction * pace * ramp else Vector3.zero
	local w = beat(age, 0.08, 0.51, 0.94, 1.65)
	local pose = gesture(lane, w, 0.2, 0.08, "focus")
	if index % 3 == 0 then
		pose.brow = w
	elseif index % 3 == 1 then
		pose.headYaw = 0.55 * w
		pose.arm = 0.72 * w
	else
		pose.pitch = -0.2 * w
		pose.headPitch = -0.23 * w
	end
	return spot, turn(actor.face, direction, smooth(age / 0.48)), velocity, pose
end

local function conclusion(scene, actor, elapsed)
	local pair = scene.pair
	if pair and (actor == pair.leader or actor == pair.partner) then
		local spot, face, v, pose = partnerPose(pair, actor, elapsed, Tune.FinalGreeting, not scene.side)
		local joy = beat(elapsed, 0.04, 0.46, 0.7, 1.08)
		if scene.side then
			pose.counterArm += joy * 2.15
			pose.pitch -= 0.09 * joy
			pose.flex += 0.29 * joy
			local weight = beat(elapsed, 1.74, 2.09, 2.61, scene.duration)
			applause(pose, elapsed + (actor.index or 0) * 0.14, weight)
			pose.mood = "satisfied"
		else
			pose.headPitch += 0.14 * joy
		end
		return spot, face, v, pose
	end
	local index = actor.index or 1
	local t = elapsed - (index % 4) * 0.08
	local mirror = if index % 2 == 0 then -1 else 1
	local win = scene.side == actor.side
	local loss = scene.side and not win
	local direction =
		Math.unit(Math.point(-actor.pos.X * 0.31, if actor.pos.Z < -Field.HalfWidth + 18 then 24 else -47))
	local weight = smooth(t / 0.52)
	if loss then
		local exhausted = actor.id == scene.otherId or index % 3 == 0
		local lean = beat(elapsed, if actor.id == scene.otherId then 1.23 else 0.3, 1.96, 2.44, 3.55)
		local pose = gesture(mirror, weight, 0.21, 0.11, "disappointed")
		pose.pitch = -0.18 * weight
		pose.headPitch = -0.25 * weight
		pose.headYaw = 0.2 * math.sin(7.5 * t) * weight * (1 - lean)
		if exhausted then
			pose.pitch -= 0.46 * lean
			pose.headPitch += 0.31 * lean
			pose.advance = 0.11 * lean
			pose.rise -= 0.31 * lean
			pose.brace = 0.64 * lean
			pose.knees = lean
		elseif index % 3 == 1 then
			pose.brow = beat(t, 0.41, 0.88, 1.37, 2.21)
		else
			pose.spread = 0.3 * beat(t, 0, 0.43, 0.58, 1.2)
		end
		return actor.pos, actor.face, Vector3.zero, pose
	end
	local pose = gesture(mirror, weight, 0.41, 0.32, if win then "satisfied" else "focus")
	if win and (actor.id == scene.actorId or index % 3 == 1) then
		local pump = beat(t, 0, 0.45, 0.58, 1.09)
		pose.arm += 1.71 * pump
		pose.counterArm += 0.63 * pump
		pose.flex += 0.31 * pump
		pose.headPitch = -0.16 * pump
		applause(pose, t, beat(t, 1.02, 1.39, 2.38, 2.85))
	elseif win or index % 2 == 0 then
		applause(pose, t + index * 0.06, beat(t, 0.27, 0.7, 1.81, 2.51))
	else
		pose.headPitch = 0.14 * weight
		pose.headYaw = 0.37 * beat(t, 0.3, 0.76, 1.22, 1.91)
	end
	local spot, v = travel(actor.pos, onPitch(actor.pos + direction * (2.1 + index % 4 * 0.55)), t, 1.79)
	return spot, turn(actor.face, direction, weight), v, pose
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
	local elapsed = elapsedTime(scene, time)
	if scene.kind == "Intro" then
		if elapsed < Tune.LineupTime then
			return introduction(actor, elapsed)
		end
		local w = beat(elapsed, Tune.LineupTime, Tune.LineupTime + 0.18, Tune.LineupTime + 0.31, Tune.IntroTime)
		local pose = gesture(1, w, if actor.index % 4 == 1 then 0.91 else 0.16, 0.13, "focus", Vector3.zero)
		pose.pitch = -w * 0.13
		pose.rise = -0.065 * w
		pose.lookWeight *= 0.42
		return actor.pos, actor.face, Vector3.zero, pose
	elseif scene.kind == "Halftime" then
		return intermission(scene, actor, elapsed)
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
		local elapsed = elapsedTime(scene, time)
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
