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
	pass = 8,
	throw = 7,
	penaltyDrive = 10,
	penaltySideFoot = 11,
}

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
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
	local start = math.max(1, hit - before * (if id == 7 then 94 elseif id >= 10 then 72 else 84))
	local frame = if t < 0
		then hit + (hit - start) * t / before
		else hit + math.min(length - hit, after * 66) * t / after
	local entry = smooth((before + t) / math.min(0.135, before * 0.77))
	local exit = smooth((after - t) / (after * 0.60))
	local cursor = Pack.at(id, (frame - 1) / 60, clip.side ~= 0 and clip.side ~= foot, old)
	visual.soccerCapture = cursor
	cursor.sign = if cursor.mirror then -1 else 1
	cursor.weight = entry * exit
	return cursor
end

local function direction(c, channel)
	if channel == 1 then
		return c.torso.RightVector * c.sign
	end
	if channel == 2 then
		return c.torso.UpVector
	end
	if channel == 3 then
		return c.up
	end
	if channel == 10 then
		local left = clips[c.id].side * c.sign < 0
		return if left then c.left else c.right
	end
	local left = (channel < 7) == (c.sign > 0)
	if channel == 4 or channel == 7 then
		return if left then c.lArm else c.rArm
	end
	if channel == 5 or channel == 8 then
		return if left then c.lFore else c.rFore
	end
	return if left then c.lGrip else c.rGrip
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
	local rotation = basis.Rotation * orient(direction(c, 2), direction(c, 1) * c.sign)
	-- Bending a single rigid shirt around its midpoint displaces both hips.
	local weight = c.weight * (if c.id == 7 then 0.32 else 0.64)
	local blended = torso.Rotation:Lerp(rotation, weight)
	local delta = (blended.UpVector - torso.UpVector) * -Pose.HipY
	return CFrame.new(torso.Position + delta * 0.72) * blended
end

function Motion.head(c, basis, torso, head)
	local desired = orient(basis:VectorToWorldSpace(direction(c, 3)), head.RightVector)
	local pivot = torso * CFrame.new(0, 0.64, 0)
	return CFrame.new(pivot.Position) * head.Rotation:Lerp(desired, c.weight * 0.32) * Pose.HeadOffset
end

function Motion.shoe(c, basis, torso, side, shoe, contact)
	if c.id == 7 then
		return shoe
	end
	local hip = torso * Vector3.new(side * Pose.HipX, Pose.HipY, 0)
	local ankle = hip + basis:VectorToWorldSpace(direction(c, 10))
	local wanted = ankle - basis:VectorToWorldSpace(Vector3.new(0, 0.13, 0.14))
	-- Keep the ball-facing toe and planted support under the gameplay solver.
	return shoe:Lerp(wanted, c.weight * (1 - contact) * (if c.id == 8 then 0.56 else 0.76))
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
	local channel = if side * c.sign < 0 then 4 else 7
	local first = basis:VectorToWorldSpace(direction(c, channel))
	local second = basis:VectorToWorldSpace(direction(c, channel + 1))
	local last = basis:VectorToWorldSpace(direction(c, channel + 2))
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
