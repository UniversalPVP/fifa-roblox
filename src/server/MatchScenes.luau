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

local Celebration = Constants.Celebration

-- Take 12 travels on the knees. Its equalizer/winner variant stays upright.
local function advanceFor(action, variant)
	if action == "fistPump" and variant ~= "Equalizer" and variant ~= "Winner" then
		return 5.45
	elseif action == "celebrationJump" then
		return 0.66
	elseif action == "celebrationSalute" then
		return 1.12
	end
	return 3.14
end

-- Integrate the last real velocity over a short deceleration. The second
-- leg of the path starts from that point, not the tactical match position.
local function scorerPath(scene, t)
	if t < scene.brake then
		local fraction = t / scene.brake
		return scene.leader.pos + scene.inertia * (t * (1 - 0.5 * fraction)), scene.inertia * (1 - fraction)
	end
	return travel(scene.plant, scene.goal, t - scene.brake, Tune.GoalGather - scene.brake)
end

-- Replace only the unplayed part of the movement. Return the difference
-- from the planned route so the pair keeps its exact spacing and hand target.
local function shift(scene, t)
	local path = scene.redirect
	if not path or t <= path.at then
		return Vector3.zero, Vector3.zero
	end
	local from, velocity = scorerPath(scene, t)
	local position, speed
	if t < path.stop then
		local elapsed = t - path.at
		local fraction = elapsed / (path.stop - path.at)
		position = path.origin + path.speed * (elapsed * (1 - 0.5 * fraction))
		speed = path.speed * (1 - fraction)
	else
		position, speed = travel(path.plant, path.target, t - path.stop, path.duration)
	end
	return position - from, speed - velocity
end

local function reachable(scene, partner)
	local pair = makePair(scene.leader, partner, scene.face, scene.goal, Tune.GoalGather)
	if not pair then
		return nil
	end
	-- makePair checks the straight approach. The scorer can now follow
	-- through in a different direction, so check that curved path as well.
	for i = 0, 16 do
		local t = Tune.GoalGather * (i / 16)
		local mate = travel(partner.pos, pair.spot, t - 0.12, pair.meet - 0.12)
		if (scorerPath(scene, t) - mate).Magnitude < 1.20 then
			return nil
		end
	end
	return pair
end

function MatchScenes.planGoal(scene, leader, team, rivals, emote)
	if not leader then
		return
	end
	local chasing = scene.variant == "Chasing"
	local face = facingStands(leader.pos)
	local net = Math.planar(scene.net or scene.point)
	scene.leader, scene.net = leader, net
	scene.inertia = Math.planar(leader.vel)
	scene.brake = Celebration.Reaction
	local destination = leader.pos + scene.inertia * (0.5 * scene.brake)
	if (destination - onPitch(destination)).Magnitude > 0.001 then
		-- Stop sooner at the byline, without changing the initial tangent.
		local room = (onPitch(destination) - leader.pos):Dot(Math.unit(scene.inertia))
		scene.brake = math.clamp(2 * room / math.max(scene.inertia.Magnitude, 0.01), 0.01, scene.brake)
	end
	scene.plant = leader.pos + scene.inertia * (0.5 * scene.brake)
	scene.action = Celebration.Poses[emote].action
	local advance = advanceFor(scene.action, scene.variant)
	if chasing then
		local toBall = net - scene.plant
		advance = math.clamp(toBall.Magnitude - 3.5, 0, 9.5)
		face = Math.unit(toBall, face)
	elseif scene.variant == "OwnGoal" then
		advance = 1.45
	end
	scene.face, scene.goal = face, onPitch(scene.plant + face * advance)
	scene.reserved = chasing or scene.variant == "OwnGoal"
	scene.followThrough = leader.action ~= nil and (leader.actionEnd or 0) > scene.at
	scene.reaction = if scene.followThrough
		then math.clamp(leader.actionEnd - scene.at, Celebration.Reaction, 0.55)
		else Celebration.Reaction
	scene.start = scene.reaction
	scene.marker = closest(rivals, leader, 16)
	scene.organizer = closest(rivals, leader, 27, scene.marker)
	scene.keeper = rivals[1]
	local pair
	if not scene.reserved then
		local range = Celebration.JoinRange
		for _, player in team do
			if player == leader or player.keeper or player.sentOff then
				continue
			end
			local distance = (player.pos - leader.pos).Magnitude
			if distance < range then
				local candidate = reachable(scene, player)
				if candidate then
					pair, range = candidate, distance
				end
			end
		end
	end
	scene.pair, scene.partnerId = pair, pair and pair.partner.id
	scene.finish = if pair then Celebration.GestureEnd else scene.duration - 0.24
	scene.support = closest(team, leader, Celebration.JoinRange, pair and pair.partner)
	if scene.support then
		local player = scene.support
		local offset = player.pos - scene.goal
		local distance = math.min(8.5, math.max(0, offset.Magnitude - 3.5))
		local desired = player.pos - Math.unit(offset) * distance
		if chasing or (pair and (desired - pair.spot).Magnitude < 2.2) then
			desired = player.pos
		end
		scene.follow = desired
	end
end

function MatchScenes.chooseGoal(scene, action, time)
	local t = time - scene.at
	local advance = advanceFor(action, scene.variant)
	if scene.reserved or advance ~= advanceFor(scene.action, scene.variant) then
		local at = math.max(scene.brake, t)
		local origin, speed = scorerPath(scene, at)
		local coast = if t > scene.brake then Celebration.ChangeBlend else 0
		local plant = origin + speed * (0.5 * coast)
		local stop = at + coast
		-- The greeting is cancelled for late choices, leaving room for
		-- a full slide. Never accelerate to catch up with the old gesture.
		scene.redirect = {
			at = at, origin = origin, speed = speed, plant = plant, stop = stop,
			target = onPitch(plant + scene.face * advance),
			duration = math.max(1.16, Tune.GoalGather - stop),
		}
	end
	-- A choice during the initial follow-through changes the upcoming
	-- gesture, not the approach. A later one releases the current pose first.
	if t > scene.start then
		scene.previous = {
			action = scene.action, start = scene.start, finish = scene.finish,
			reserved = scene.reserved, at = t,
		}
		scene.start = t + Celebration.ChangeBlend
		scene.finish = scene.duration - 0.08
		scene.noContact = true
	end
	scene.action, scene.reserved = action, false
end

function MatchScenes.goalPose(scene, actor, time)
	local t = time - scene.at
	local leader = scene.leader
	if not leader or t < 0 or t >= scene.duration then
		return nil
	end
	local pair = scene.pair
	local decisive = scene.variant == "Winner"
	local chasing = scene.variant == "Chasing"
	if actor == leader then
		local spot, velocity = scorerPath(scene, t)
		local offset, delta = shift(scene, t)
		local face = turn(actor.face, scene.face, smooth((t - 0.10) / 0.68))
		local pose
		if pair and not scene.noContact then
			local _, _, _, greeting = partnerPose(pair, actor, t, Tune.GoalGreeting, false)
			pose = greeting
			pose.armTarget += offset
			pose.lookAt += offset
			face = turn(face, Math.unit(scene.face * 0.76 + pair.across * 0.65), smooth((t - 1.75) / 0.56))
		else
			pose = gesture(1, 0, 0, 0, "satisfied")
			pose.reach = 0
		end
		if t < scene.reaction + 0.13 then
			pose.lookAt, pose.lookWeight = scene.net, beat(t, 0, 0.09, scene.reaction - 0.12, scene.reaction + 0.13)
		end
		SoccerScene.goal(scene, actor, time, pose)
		return spot + offset, face, velocity + delta, pose
	elseif pair and actor == pair.partner then
		local spot, facing, velocity, pose = partnerPose(pair, actor, t, Tune.GoalGreeting, false)
		local offset, delta = shift(scene, t)
		pose.armTarget += offset
		pose.lookAt += offset
		local call = beat(t, 0.28, 0.79, 1.16, 1.69)
		if scene.noContact then
			pose.reach, pose.arm, pose.counterArm, pose.flex, pose.spread = 0, 0, 0, 0, 0
			applause(pose, t, beat(t, 1.52, 1.98, 2.70, scene.duration))
		end
		pose.counterArm += (if decisive then 1.95 else 1.46) * call
		pose.spread += 0.24 * call
		return spot + offset, facing, velocity + delta, pose
	elseif actor == scene.support then
		local spot, v = travel(actor.pos, scene.follow, t - 0.26, 1.76)
		local offset, delta = shift(scene, t)
		local at = Math.unit(scene.goal - spot, scene.face)
		local w = beat(t, 0.65, 1.19, 2.55, scene.duration)
		local pose = gesture(1, w, 0.88, 0.93, "satisfied", scene.goal + offset)
		applause(pose, t + 0.12, w)
		return spot + offset, turn(actor.face, at, smooth(t / 0.79)), v + delta, pose
	elseif actor == scene.keeper or actor == scene.marker or actor == scene.unlucky then
		local keeper = actor == scene.keeper
		local w = beat(t, if keeper then 0.46 else 0.18, 1.02, 1.82, scene.duration)
		local pose = gesture(-1, w, if keeper then 0.5 else 0.21, 0.18, "disappointed", scene.net)
		pose.headYaw = 0.22 * math.sin(7.5 * t) * w
		pose.pitch = w * (if keeper then 0.16 else 0.12)
		pose.spread = w * (if keeper then 0.42 else 0.08)
		if actor == scene.unlucky then
			pose.temples = beat(t, 0.53, 1.02, 1.84, 2.58)
		elseif keeper then
			local recover = beat(t, 0.18, 0.51, 0.68, 1.47)
			pose.brace += 0.48 * recover
			pose.rise -= 0.22 * recover
			pose.pitch += 0.24 * recover
		end
		return stillLook(actor, Math.unit(scene.net - actor.pos, actor.face), pose)
	elseif actor == scene.organizer then
		local w = beat(t, 0.74, 1.32, 2.09, 2.95)
		local pose = gesture(1, w, 1.32, 0.11, "focus", Vector3.zero)
		pose.spread = 0.57 * w
		return stillLook(actor, Math.unit(-actor.pos, actor.face), pose)
	elseif actor.side == scene.side and not actor.keeper then
		local w = beat(t, 0.25 + actor.index % 4 * 0.14, 1.02, if decisive then 2.14 else 1.37, 2.87)
		local raised = if chasing then 0.82 elseif decisive then 2.06 else 1.77
		local pose = gesture(1, w, if actor.index % 2 == 0 then raised else 0.53,
			if decisive then 1.36 else 0.32, "satisfied", leader.pos)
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
	return if elapsed < Tune.StadiumTime
		then "Stadium"
		elseif elapsed < Tune.TunnelTime then "Tunnel"
		elseif elapsed < Tune.WalkoutTime then "Walkout"
		elseif elapsed < Tune.LineupTime then "Lineup"
		elseif elapsed < Tune.BreakTime then "Break"
		else "Kickoff"
end

-- Only stage the players. The referee, clock, taker and tactical positions
-- remain those of the one restart prepared by the match.
function MatchScenes.planIntro(scene, team)
	local taker = scene.restart and scene.restart.taker
	scene.variant = 1 + ((scene.id or 1) - 1) % 4
	if taker then
		scene.partner = closest(team, taker, 21, nil)
		scene.partnerId = scene.partner and scene.partner.id
	end
end

-- Distance integral of a smooth acceleration ramp. The gait receives the
-- actual derivative, including the first step, rather than a fixed jog speed.
local function strideRamp(t, duration)
	if t <= 0 then
		return 0, 0
	elseif t >= duration then
		return t - duration * 0.5, 1
	end
	local f = t / duration
	return t * f * f * (1 - 0.5 * f), f * f * (3 - 2 * f)
end

local function filePosition(age, lane, index)
	local row = index - 1
	local offset = row * 0.052 + (if lane > 0 then 0.14 else 0)
	local walk, step = strideRamp(age - Tune.StadiumTime - 0.68 - offset, 0.64)
	local run, drive = strideRamp(age - Tune.TunnelTime - offset, 0.89)
	local walkSpeed = Constants.Animation.WalkEnd
	local extra = Tune.WalkoutSpeed - walkSpeed + 0.27 * math.sin(index * 0.63 + lane)
	local z = Tune.TunnelStart - row * Tune.WalkoutGap + walk * walkSpeed + run * extra
	local speed = step * walkSpeed + drive * extra
	-- Fan out after clearing the tunnel. Keep the two lines out of the
	-- dugouts and the gap in the advertising boards open for the rear pair.
	local f = math.clamp((z + Field.HalfWidth + 5) / 18, 0, 1)
	local fan = 1.65 + 0.45 * math.sin(index * 0.95)
	local x = lane * (Tune.WalkoutLane + fan * smooth(f))
	return Math.point(x, z), Math.point(lane * fan * f * (1 - f) * speed / 3, speed)
end

function MatchScenes.snapshot(scene, time: number)
	local stage = MatchScenes.stage(scene, time)
	local point = if stage == "Tunnel" or stage == "Walkout"
		then filePosition(elapsedTime(scene, time), if (scene.variant or 1) % 2 == 1 then -1 else 1, 1)
		elseif stage == "Lineup" or stage == "Break" then Math.point(0, Tune.LineupZ)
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
		partnerZ = if stage == "Kickoff" and scene.partner then scene.partner.pos.Z else nil,
		otherFacing = scene.otherFacing,
		facing = scene.face,
		displayName = scene.displayName,
		variant = scene.variant,
		skippable = true,
		changes = scene.changes,
	}
end

-- Keepers start at the outer edges. The row can then open into both
-- halves without the keepers running through the entire team.
local function lineup(index, lane)
	return Math.point(lane * (2.9 + (11 - index) * Tune.LineupGap), Tune.LineupZ)
end

local function tunnel(actor, age, index, lane, variant)
	local spot, velocity = filePosition(age, lane, index)
	local face = if velocity.Z > 0 then velocity.Unit else Vector3.zAxis
	local lead = if variant % 2 == 1 then -1 else 1
	local delay = if lead == lane then 0 else 0.41
	local t = age - Tune.StadiumTime - delay
	local check = beat(t, -0.15, 0.34, 0.55, 1.13)
	local outside = spot + Math.point(lane * 14, 11)
	local pose = gesture(-lane, 0, 0, 0, "focus", outside)
	if actor.keeper then
		-- Press the cuffs together, then separate the gloves before striding.
		pose.clap = check
		pose.open = 0.12 + 0.065 * (1 - check)
		pose.headPitch = 0.29 * check
		pose.pitch = 0.10 * check
		pose.roll = -0.075 * check
	elseif index == 2 then
		local overShoulder = beat(t, -0.41, 0.16, 0.30, 0.79)
		face = turn(face, Math.point(lane, -0.55).Unit, 0.54 * overShoulder)
		pose.headYaw = -0.67 * overShoulder
		pose.headPitch = beat(t, 0.20, 0.33, 0.36, 0.60) * 0.16
		pose.roll = 0.08 * overShoulder
		pose.arm = 0.31 * overShoulder
	elseif index == 3 or index == 7 then
		pose.chest = check
		pose.headPitch = 0.17 * check
		pose.rise = 0.045 * math.sin(t * 3.8) * check
	else
		local inhale = beat(t - (index % 4) * 0.19, 0, 0.52, 0.64, 1.48)
		pose.pitch = -0.055 * inhale
		pose.headPitch = 0.13 * inhale
	end
	local exit = age - Tune.TunnelTime - delay * 0.54 - (index - 1) * 0.12
	local watch = beat(exit, 0.02, 0.60, 1.25, 2.23)
	pose.lookWeight = watch * (if index % 3 == 0 then 0.09 else 0.52)
	if index == (if lead == lane then 2 else 4) then
		local salute = beat(exit, 0.43, 0.92, 1.53, 2.01)
		pose.arm += (2.05 + 0.08 * math.sin(13 * exit)) * salute
		pose.spread = 0.32 * salute
		pose.flex = 0.16 * salute
		pose.headPitch -= 0.12 * salute
		pose.roll -= 0.065 * salute
	end
	return spot, face, velocity, pose
end

local function presentation(actor, spot, index, lane, t, variant)
	local lead = if variant % 2 == 1 then -1 else 1
	local lag = ((index * 3 + lane + variant) % 7) * 0.085
	local wave = beat(t - lag, 0.01, 0.44, 1.32, 2.41)
	local pose = gesture(lane, 0, 0, 0, "focus", spot + Math.point(lane * 5, -12))
	local swap = variant > 2
	local close = (if swap then 1.53 else 0)
	if actor.keeper then
		local localTime = t - close - (if lane == lead then 0 else 0.43)
		local gloves = beat(localTime, -0.18, 0.23, 1.05, 1.54)
		applause(pose, localTime, gloves)
		pose.lookWeight = 0.41 * gloves
		pose.pitch = -0.064 * gloves
		pose.mood = "satisfied"
	elseif index == 2 or index == 3 then
		-- Answer the adjacent defender's nod. They are too far apart for
		-- a convincing handshake at this spacing, so never stretch an arm.
		local sign = if index == 2 then -1 else 1
		local localTime = t - close - (if index == 2 then 0 else 0.33)
		local notice = beat(localTime, -0.24, 0.18, 0.51, 1.13)
		pose.lookAt = spot + Math.point(lane * sign * Tune.LineupGap, 0)
		pose.lookWeight = 0.53 * notice
		pose.headPitch = 0.18 * beat(localTime, 0.22, 0.39, 0.45, 0.74)
		pose.roll = -sign * 0.056 * notice
		pose.chest = if index == 3 then 0.72 * notice else nil
	elseif index == 9 or index == 10 then
		local localTime = t - (if swap then 0 else 1.53) - (if index == 10 then 0.29 else 0)
		local focus = beat(localTime, -0.08, 0.35, 0.76, 1.32)
		pose.headPitch = 0.24 * focus
		pose.chest = if index == 9 then focus else nil
		pose.pitch = 0.075 * focus
		pose.rise = -0.044 * focus
	elseif index == 5 or index == 11 then
		pose.lookWeight = wave
		pose.arm = 2.03 * wave
		pose.flex = 0.19 * wave
		pose.spread = wave * (0.32 + 0.13 * math.sin(9 * t))
		pose.headPitch = -0.11 * wave
		pose.mood = "satisfied"
	else
		pose.roll = 0.046 * wave
		pose.lookWeight = 0.52 * wave
		pose.headPitch = 0.068 * wave
	end
	return spot, -Vector3.zAxis, Vector3.zero, pose
end

local function disperse(actor, spot, index, lane, age, variant)
	-- The first movers are those with the longest route. Widen each
	-- lane monotonically, using the player's real assignment for depth.
	local t = age - (index - 1) * 0.05 - (if lane == 1 then 0.13 else 0)
	local speed = if actor.keeper then 13.7 else 2.8 + (11 - index) * 0.89
	local depth = math.clamp((actor.pos.Z - spot.Z) * 0.56, -8.7, 9.5)
	local heading = Math.point(speed * lane, depth)
	local face = turn(-Vector3.zAxis, heading.Unit, smooth(t / 0.68))
	local distance, drive = strideRamp(t - 0.33, 0.70)
	local position = spot + heading * distance
	local organize = if index == 4 + variant % 2 then beat(t, 0.53, 1.02, 1.34, 1.89) else 0
	local pose = gesture(lane, organize, 1.22, 0.08, "focus", actor.pos)
	local plant = beat(t, 0.02, 0.27, 0.41, 0.72)
	pose.rise -= 0.069 * plant
	pose.roll += 0.085 * plant
	pose.pitch += 0.13 * plant
	pose.lookWeight *= 0.48
	return position, face, heading * drive, pose
end

local function introduction(scene, actor, elapsed)
	local lane = if actor.side == "H" then -1 else 1
	local index = actor.index or 1
	local variant = scene.variant or 1
	if elapsed < Tune.WalkoutTime then
		return tunnel(actor, elapsed, index, lane, variant)
	end
	local spot = lineup(index, lane)
	if elapsed < Tune.LineupTime then
		return presentation(actor, spot, index, lane, elapsed - Tune.WalkoutTime, variant)
	elseif elapsed < Tune.BreakTime then
		return disperse(actor, spot, index, lane, elapsed - Tune.LineupTime, variant)
	end

	-- Back on the real marks. Turn shoulders and head toward the actual
	-- receiver, lower the gaze to the ball, settle before the TV handoff.
	local t = elapsed - Tune.BreakTime
	local face = actor.face
	local pose = gesture(lane, 0, 0, 0, "focus", Vector3.zero)
	if actor.id == scene.actorId and scene.actorId then
		local glance = beat(t, -0.23, 0.18, 0.38, 0.84)
		local lean = beat(t, 0.46, 0.97, 1.26, 1.83)
		if scene.partner then
			pose.lookAt = scene.partner.pos
			pose.lookWeight = glance * 0.41
			face = turn(face, Math.unit(pose.lookAt - actor.pos, face), glance * 0.29)
		end
		pose.headPitch = 0.33 * lean
		pose.roll = 0.068 * lean
		pose.pitch = 0.14 * lean
		pose.rise = -0.071 * lean
		pose.advance = 0.075 * lean
		pose.spread = 0.12 * lean
	elseif actor == scene.partner then
		local answer = beat(t, -0.12, 0.33, 0.61, 1.06)
		pose.lookWeight = answer * 0.34
		pose.arm = 1.05 * answer
		pose.headPitch = 0.14 * answer
	else
		local ready = beat(t - ((index + lane) % 4) * 0.10, 0.16, 0.58, 0.79, 1.49)
		pose.pitch = 0.079 * ready
		pose.rise = -0.041 * ready
	end
	return actor.pos, face, Vector3.zero, pose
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
		return introduction(scene, actor, elapsed)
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
