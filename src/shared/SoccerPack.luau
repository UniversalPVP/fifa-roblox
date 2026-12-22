-- Anderson Rohr, Soccer 05. Only the keep-up clips are replicated.
-- Take 1 begins at source frame 1. Frame 0 is a calibration pose.
local Encoding = game:GetService("EncodingService")
local Pose = require(script.Parent.AthletePose)
local Pack = {}
local buffers = {}
local stride = 96

local function data(id)
	local saved = buffers[id]
	if saved then
		return saved
	end
	local folder = if id >= 4 and id <= 6
		then script.Parent.SoccerPoses
		else game:GetService("ServerScriptService").PleinAxeServer.SoccerPoses
	local source = require(folder[string.format("Take%02d", id)])
	local b = Encoding:Base64Decode(buffer.fromstring(source))
	assert(buffer.len(b) % stride == 0, "Invalid Soccer 05 pose buffer")
	buffers[id] = b
	return b
end

function Pack.length(id)
	return (buffer.len(data(id)) / stride - 1) / 60
end

local function read(b, offset, sign)
	return Vector3.new(
		buffer.readi16(b, offset) * sign,
		buffer.readi16(b, offset + 2),
		buffer.readi16(b, offset + 4)
	)
end

local function vec(b, i, t, sign)
	return read(b, i, sign):Lerp(read(b, i + stride, sign), t) / 16384
end

local function limb(b, i, t, sign)
	return vec(b, i, t, sign).Unit, vec(b, i + 6, t, sign).Unit, vec(b, i + 12, t, sign).Unit
end

-- Cache the output table per actor when sampling continuously (never share
-- an output table between two live poses being blended).
function Pack.at(id, seconds, mirror, output)
	local b = data(id)
	local last = buffer.len(b) / stride - 1
	local frame = math.clamp(seconds * 60, 0, last)
	local index = math.min(math.floor(frame), last - 1)
	local i, t = index * stride, frame - index
	local sign = if mirror then -1 else 1
	local s = output or {}
	local up = vec(b, i + 6, t, sign).Unit
	local right = vec(b, i, t, sign) * sign
	right = (right - up * right:Dot(up)).Unit
	s.id, s.frame, s.mirror = id, frame + 1, mirror == true
	s.torso = CFrame.fromMatrix(Vector3.zero, right, up)
	s.up = vec(b, i + 12, t, sign).Unit
	s.hip = vec(b, i + 18, t, sign) * 16
	local l, r = i + 24, i + 60
	if mirror then
		l, r = r, l
	end
	s.lArm, s.lFore, s.lGrip = limb(b, l, t, sign)
	s.rArm, s.rFore, s.rGrip = limb(b, r, t, sign)
	s.leftKnee, s.leftShin, s.leftToe = limb(b, l + 18, t, sign)
	s.rightKnee, s.rightShin, s.rightToe = limb(b, r + 18, t, sign)
	s.left = s.leftKnee * Pose.UpperLeg + s.leftShin * Pose.LowerLeg
	s.right = s.rightKnee * Pose.UpperLeg + s.rightShin * Pose.LowerLeg
	return s
end

-- Parallel transport of the roll prevents a twist when the elbow crosses
-- the body's lateral axis. Rotate around the socket, not the limb's centre.
local function aim(cf, goal, weight)
	local axis = cf.UpVector:Cross(goal)
	local sine = axis.Magnitude
	local cosine = math.clamp(cf.UpVector:Dot(goal), -1, 1)
	if sine < 0.00001 then
		if cosine > 0 then
			return cf.Rotation
		end
		axis = cf.RightVector
	end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(sine, cosine) * weight) * cf.Rotation
end

function Pack.upper(s, basis, _torso, side, upper, lower, hand, weight)
	if weight <= 0 then
		return upper, lower, hand
	end
	local a, b, c = s.lArm, s.lFore, s.lGrip
	if side > 0 then
		a, b, c = s.rArm, s.rFore, s.rGrip
	end
	local socket = upper.Position + upper.UpVector * (Pose.UpperArm * 0.5)
	local arm = aim(upper, basis:VectorToWorldSpace(a), weight)
	local fore = aim(lower, basis:VectorToWorldSpace(b), weight)
	local grip =
		aim(fore * lower.Rotation:ToObjectSpace(hand.Rotation), basis:VectorToWorldSpace(c), weight * 0.68)
	local elbow = socket - arm.UpVector * Pose.UpperArm
	local wrist = elbow - fore.UpVector * Pose.LowerArm
	return CFrame.new((socket + elbow) * 0.5) * arm,
		CFrame.new((elbow + wrist) * 0.5) * fore,
		CFrame.new(wrist) * grip * CFrame.new(-Pose.Wrist)
end

function Pack.chest(s, basis, torso, weight)
	local rotation = torso.Rotation:Lerp(basis.Rotation * s.torso, weight)
	return CFrame.new(torso.Position + (rotation.UpVector - torso.UpVector) * -Pose.HipY) * rotation
end

function Pack.head(s, basis, torso, head, weight)
	return torso
		* CFrame.new(0, 0.64, 0)
		* torso.Rotation:Inverse()
		* aim(head, basis:VectorToWorldSpace(s.up), weight)
		* Pose.HeadOffset
end

function Pack.pose(frames, s, basis, weight)
	local torso = Pack.chest(s, basis, frames[1], weight)
	local change = torso * frames[1]:Inverse()
	frames[1] = torso
	frames[15] = Pack.head(s, basis, torso, change * frames[15], weight)
	for i = 1, 2 do
		frames[i + 1], frames[i + 10], frames[i + 12] = Pack.upper(
			s,
			basis,
			torso,
			2 * i - 3,
			change * frames[i + 1],
			change * frames[i + 10],
			change * frames[i + 12],
			weight
		)
	end
end

return table.freeze(Pack)
