-- Match-only, in-place retargeting. The server already drives each frame
-- of this custom skeleton. A second Animator would compete for its joints.
local Pose = require(game:GetService("ReplicatedStorage").PleinAxe.AthletePose)
local Pack = require(game:GetService("ReplicatedStorage").PleinAxe.SoccerPack)
local clips = {
	[7] = { impact = 394, side = 0 },
	[8] = { impact = 83, side = 1 },
	[9] = { impact = 155, side = -1 },
	[10] = { impact = 393, side = 1 },
	[11] = { impact = 294, side = 1 },
}
local Motion = {}
local actions = {
	shoot = 9,
	shot = 9,
	clear = 9,
	finesse = 11,
	cross = 11,
	lob = 11,
	pass = 8,
	throw = 7,
	freeKickStraight = 9,
	freeKickDrive = 10,
	freeKickCurl = 11,
	freeKickChip = 11,
	penaltyDrive = 10,
	penaltySideFoot = 11,
	penaltyChip = 11,
}
local deadBall = {
	freeKickStraight = true,
	freeKickDrive = true,
	freeKickCurl = true,
	freeKickChip = true,
	penaltyDrive = true,
	penaltySideFoot = true,
	penaltyChip = true,
}

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Resolve the source toe direction once for the kicking side. Its neutral
-- marker lies below the ankle. Bound yaw when the toe is nearly vertical.
local function orientation(c, side)
	local toe = if side < 0 then c.leftToe else c.rightToe
	local tilt = math.clamp(math.asin(math.clamp(toe.Y, -1, 1)) + 0.39, -0.75, 0.81)
	local turn = math.atan2(-toe.X * side, math.max(0.38, -toe.Z))
	return tilt, math.clamp(turn, -0.58, 0.43)
end

function Motion.sample(visual, style, age, motion, foot)
	local id = actions[style]
	local old = visual.soccerCapture
	if old then
		old.weight = 0
	end
	if not id or not motion or not motion.contactTime or not motion.actionDuration then
		return nil
	end
	local at, duration = motion.contactTime, motion.actionDuration
	if age <= 0 or age >= duration or at <= 0 or duration <= at then
		return nil
	end
	local clip = clips[id]
	local hit = clip.impact
	local length = 1 + Pack.length(id) * 60
	-- Do not compress an entire run-up into the game's 50/83 ms wind-up.
	-- Start in the backswing. After release the captured follow-through
	-- crosses the contact zone, then fades into the current stride.
	local before = math.min(at, (hit - 1) / 60)
	local after = math.min(duration - at, (length - hit) / 60)
	local t = age - at
	if t <= -before or t >= after then
		return nil
	end
	-- Take 09 has the high heel at 146 and its fastest forward swing at
	-- 154-156. Spend the timing compression on the high heel, not on the
	-- last two frames where the boot is covering the most ground.
	local shooting = id >= 9
	local short = shooting and before < 0.175
	local quick = short and id == 9 and not deadBall[style]
	local start = if short
		then hit - 12
		else math.max(1, hit - before * (if id == 7 then 94 elseif shooting then 63 else 84))
	local frame = if t < 0
		then hit + (hit - start) * t / before
		else hit + math.min(length - hit, after * (if shooting then 60 else 66)) * t / after
	if quick and t < 0 then
		-- Cubic time map with unit playback speed on both sides of the
		-- marker. Keep more of a long backswing when the player has time.
		local remaining = -t / before
		local extra = math.clamp(10.5 - before * 60, 0, 7)
		frame = hit + t * 60 - extra * remaining * remaining * remaining
	end
	local fade = if quick then 0.76 elseif short then 0.60 else 0.77
	local entry = smooth((before + t) / math.min(0.135, before * fade))
	local exit = smooth((after - t) / (after * (if shooting then 0.53 else 0.60)))
	local cursor = Pack.at(id, (frame - 1) / 60, clip.side ~= 0 and clip.side ~= foot, old)
	visual.soccerCapture = cursor
	cursor.sign = if cursor.mirror then -1 else 1
	cursor.weight = entry * exit
	cursor.relative = t
	cursor.foot = foot
	cursor.quick = quick
	if shooting then
		cursor.pitch, cursor.turn = orientation(cursor, foot)
	end
	cursor.setPiece = deadBall[style] == true
	cursor.axis = motion.actionDirection
	cursor.chip = style == "penaltyChip" or style == "freeKickChip" or style == "lob"
	cursor.strength = if cursor.chip then 0.40 else 0.79 + 0.21 * (motion.kickPower or 1)
	return cursor
end

local function orient(up, right)
	local axis = up.Unit
	local lateral = right - axis * axis:Dot(right)
	if lateral.Magnitude < 0.001 then
		lateral = axis:Cross(if math.abs(axis.X) > 0.9 then Vector3.yAxis else Vector3.xAxis)
	end
	return CFrame.fromMatrix(Vector3.zero, lateral.Unit, axis)
end

function Motion.torso(c, basis, torso)
	local rotation = basis.Rotation * c.torso
	local weight = c.weight * (if c.id == 7 then 0.32 elseif c.id == 8 then 0.64 else 0.65 + 0.23 * c.strength)
	local blended = torso.Rotation:Lerp(rotation, weight)
	local delta = (blended.UpVector - torso.UpVector) * -Pose.HipY
	if c.id < 9 then
		return CFrame.new(torso.Position + delta * 0.72) * blended
	end
	-- Transfer the load over the supporting boot, preserve the actor's
	-- compression and rise. Forward motion belongs to the match simulation.
	local load = smooth((c.relative + 0.21) / 0.14) * (1 - smooth((c.relative - 0.035) / 0.23))
	local hip = torso.Position + torso.UpVector * Pose.HipY
	local target = basis.Position.Y + math.clamp(c.hip.Y + 0.13, 1.68, 1.96)
	local rise = (target - hip.Y) * weight * 0.80
	local transfer = -basis.RightVector * (c.foot * load * weight * 0.082)
	return CFrame.new(torso.Position + delta + Vector3.yAxis * rise + transfer) * blended
end

-- Convert an interrupted follow-through into a short angular release.
-- A goal, a deflection or a lost ball may end the event between two poses.
-- Only the rotation is eased around the same hip; the root never lags.
function Motion.settle(visual, torso, take, state)
	local current = take and take.id >= 9
	if state.reset then
		visual.lastStrike = nil
	end
	if current then
		visual.lastStrike = state.time
	end
	local last = visual.lastStrike
	if not last or state.time - last > 0.135 then
		visual.lastStrike, visual.strikeRotation = nil, nil
		return torso
	end
	local prev = visual.strikeRotation or (visual.frames[1] or torso).Rotation
	local _, angle = prev:ToObjectSpace(torso.Rotation):ToAxisAngle()
	local limit = math.rad(16 + math.min(4, state.elapsed * 75))
	if take and take.quick and state.elapsed > 0 then
		limit = math.min(limit, 11.5 * state.elapsed)
	end
	if angle > limit then
		local step = prev:Lerp(torso.Rotation, limit / angle)
		torso = step + torso.Position + (torso.UpVector - step.UpVector) * Pose.HipY
	end
	visual.strikeRotation = torso.Rotation
	return torso
end

function Motion.head(c, basis, torso, head)
	local up = basis:VectorToWorldSpace(c.up)
	local right = head.RightVector
	if c.id >= 9 then
		-- The roll of the recorded head is independent of the shoulder line.
		-- Lower the chin on the last step, then look back up along the flight.
		local down = smooth((c.relative + 0.32) / 0.21) * (1 - smooth((c.relative - 0.015) / 0.16))
		up = up:Lerp(Vector3.yAxis + basis.LookVector * (0.62 * down), 0.56)
		right = basis.RightVector
	end
	local desired = orient(up, right)
	local pivot = torso * CFrame.new(0, 0.64, 0)
	local weight = c.weight * (if c.id >= 9 then 0.64 else 0.32)
	return CFrame.new(pivot.Position) * head.Rotation:Lerp(desired, weight) * Pose.HeadOffset
end

local ankleOffset = Vector3.new(0, 0.13, 0.14)

function Motion.boot(c, basis, side, tilt, toe, contact)
	if c.id < 9 or c.weight <= 0 then
		return tilt, toe, nil
	end
	-- Both the ankle transform and the knee solve use the same source
	-- sample. The kicking boot is the only one evaluated by Motion.shoe.
	local pitch, turn = c.pitch, c.turn
	local w = c.weight * c.strength * (1 - contact)
	local thigh = if side < 0 then c.leftKnee else c.rightKnee
	local pole = basis:VectorToWorldSpace(thigh) * (c.weight * 0.80)
	return tilt + (pitch - tilt) * w, toe + (turn - toe) * w, pole
end

function Motion.shoe(c, basis, torso, side, shoe, contact)
	if c.id == 7 then
		return shoe
	end
	local hip = torso * Vector3.new(side * Pose.HipX, Pose.HipY, 0)
	local ankle = hip + basis:VectorToWorldSpace(if side < 0 then c.left else c.right)
	if c.id == 8 then
		return shoe:Lerp(ankle - basis:VectorToWorldSpace(ankleOffset), c.weight * (1 - contact) * 0.56)
	end
	local wanted = ankle - (basis * CFrame.Angles(c.pitch, side * c.turn, 0)):VectorToWorldSpace(ankleOffset)
	if c.quick and c.relative > 0 then
		-- The original performer jumps clear after the drive. Our runner
		-- stays over the support leg. Preserve the instep through release
		-- and shorten the high arc into the first recovery stride.
		local landing = smooth((c.relative - 0.055) / 0.19)
		wanted = wanted:Lerp(shoe, landing * 0.35)
	end
	-- The contact solve follows this one. Applying (1-contact) here too
	-- hid most of the backswing before the strike had even begun.
	return shoe:Lerp(wanted, c.weight * c.strength * 0.94)
end

-- Only for dead balls. At a penalty or a free kick the last step has a
-- known target independent of the current stride. Bring the support foot
-- through from the captured run-up and pin its sole next to the ball.
function Motion.support(c, basis, torso, side, shoe, position, scale, ball, foot)
	if not ball then
		return shoe
	end
	local axis = c.axis
	local aim = if axis then Vector3.new(axis.X, 0, axis.Z) else Vector3.zero
	aim = if aim.Magnitude > 0.1 then aim.Unit else basis.LookVector
	local across = Vector3.new(-aim.Z, 0, aim.X)
	local hip = torso * Vector3.new(side * Pose.HipX, Pose.HipY, 0)
	local ankle = hip + basis:VectorToWorldSpace(if side < 0 then c.left else c.right)
	local swing = ankle - basis:VectorToWorldSpace(ankleOffset)
	local point = (ball - position) / scale - aim * 0.58 + across * (side * 0.54)
	local target = position + Vector3.new(point.X, Pose.BootHeight, point.Z)
	local lead = smooth((c.relative + 0.26) / 0.18)
	local release = smooth((c.relative - 0.085) / 0.125)
	local plant = lead * (1 - release) * (1 - smooth((point.Magnitude - 1.12) / 0.62))
	local flight = shoe:Lerp(swing, c.weight * 0.84 * (1 - release))
	if plant > 0 then
		foot.tilt *= 1 - plant
		foot.facing = (foot.facing or basis.Rotation):Lerp(CFrame.lookAt(Vector3.zero, aim), plant)
	end
	return flight:Lerp(target, plant)
end

-- A ball can reach the net during the follow-through. The celebration
-- then replaces the strike in the same tick. Recover from the last solved
-- boot in actor space, never from a stale world-space ball target.
function Motion.release(foot, take, preferred, time, position, shoe, reset, contact)
	if reset or take or contact > 0.02 then
		foot.strikeExit = nil
		foot.recoverUntil = if preferred and take and take.quick and take.relative > 0 and not reset
			then time + 0.135 else nil
		foot.strikeAt = if take
				and take.id >= 9
				and take.relative >= 0
				and take.weight > 0.06
				and preferred
			then time
			else nil
		return shoe
	end
	if not foot.strikeAt then
		return shoe
	end
	local elapsed = time - foot.strikeAt
	if elapsed >= 0.115 or elapsed < 0 or not foot.lastOffset then
		foot.strikeExit, foot.strikeAt = nil, nil
		return shoe
	end
	foot.strikeExit = foot.strikeExit or foot.lastOffset
	return (position + foot.strikeExit):Lerp(shoe, smooth(elapsed / 0.115))
end

local function tracked(frame, goal, weight, pole)
	-- Transport the existing twist instead of abruptly selecting a new axis
	-- when the arm swings past the old lateral axis.
	local axis = frame.UpVector:Cross(goal)
	local magnitude = axis.Magnitude
	local cosine = math.clamp(frame.UpVector:Dot(goal), -1, 1)
	if magnitude < 1e-5 then
		if cosine > 0 then
			return frame.Rotation
		end
		axis = frame.UpVector:Cross(pole)
		if axis.Magnitude < 1e-5 then
			axis = frame.RightVector
		end
	end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(magnitude, cosine) * weight) * frame.Rotation
end

local function limited(previous, goal, step)
	local _, angle = previous:ToObjectSpace(goal):ToAxisAngle()
	if angle > step then
		return previous.Rotation:Lerp(goal, step / angle)
	end
	return goal
end

function Motion.arm(c, basis, side, upper, lower, hand, previousUpper, previousLower, dt)
	-- Pack.at has already mirrored and exchanged the left and right limbs.
	local first = basis:VectorToWorldSpace(if side < 0 then c.lArm else c.rArm)
	local second = basis:VectorToWorldSpace(if side < 0 then c.lFore else c.rFore)
	local last = basis:VectorToWorldSpace(if side < 0 then c.lGrip else c.rGrip)
	local w = c.weight * (if c.id == 7 then 0.76 else 0.88)
	local shoulder = upper.Position + upper.UpVector * (Pose.UpperArm * 0.5)
	local humerus = tracked(upper, first, w, basis.LookVector * side)
	local forearm = tracked(lower, second, w, basis.LookVector * side)
	-- When a full stride has the counter-arm behind the runner at input,
	-- bound the shoulder rotation per second. Contacts retain priority.
	if c.id ~= 7 and previousUpper and previousLower and dt > 0 then
		local limit = 22 * dt
		humerus = limited(previousUpper, humerus, limit)
		forearm = limited(previousLower, forearm, limit)
	end
	local elbow = shoulder - humerus.UpVector * Pose.UpperArm
	local wrist = elbow - forearm.UpVector * Pose.LowerArm
	local palm = forearm * lower.Rotation:ToObjectSpace(hand.Rotation)
	local bend = tracked(palm, last, w * 0.48, basis.LookVector)
	return CFrame.new(shoulder - humerus.UpVector * (Pose.UpperArm * 0.5)) * humerus,
		CFrame.new(elbow - forearm.UpVector * (Pose.LowerArm * 0.5)) * forearm,
		CFrame.new(wrist) * bend * CFrame.new(-Pose.Wrist)
end

return table.freeze(Motion)
