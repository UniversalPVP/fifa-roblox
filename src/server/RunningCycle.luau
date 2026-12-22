--!native
-- Quaternius UAL Standard. In-place anatomical cycles, rephased separately
-- at touchdown and toe-off so the stance never fights the match foot pins.
local Encoding = game:GetService("EncodingService")
local Assets = require(script.Parent.RunningPoses)
local Cycle = {}
local channels = {
	"shoulders",
	"spine",
	"up",
	"pelvis",
	"root",
	"lArm",
	"lFore",
	"lGrip",
	"leftKnee",
	"leftShin",
	"leftToe",
	"rArm",
	"rFore",
	"rGrip",
	"rightKnee",
	"rightShin",
	"rightToe",
}

local function decode(name, length, landing, toeOff)
	local data = Encoding:Base64Decode(buffer.fromstring(Assets[name]))
	assert(buffer.len(data) == (length + 1) * 102, "Invalid cycle")
	local keys = {}
	-- Retarget each captured key once. Pitch and yaw are bounded here so
	-- interpolation across a toe-off never wraps at the source's shoe axis.
	local correct = CFrame.Angles(if name == "Walk_Loop" then 0.13 elseif name == "Sprint_Loop" then 0.30 else 0.32, 0, 0)
	for i = 0, length do
		local item = {}
		for j, field in channels do
			local p = i * 102 + (j - 1) * 6
			item[field] = Vector3.new(
				buffer.readi16(data, p),
				buffer.readi16(data, p + 2),
				buffer.readi16(data, p + 4)
			) / 16384
		end
		for _, field in { "lArm", "lFore", "lGrip", "rArm", "rFore", "rGrip" } do
			item[field] = correct:VectorToWorldSpace(item[field])
		end
		for side, prefix in { [-1] = "left", [1] = "right" } do
			local digit = item[prefix .. "Toe"]
			local pitch = math.clamp(math.asin(math.clamp(digit.Y, -1, 1)) + 0.46, -1.12, 0.34)
			local yaw = math.clamp(math.atan2(-digit.X * side, math.max(0.35, -digit.Z)), -0.22, 0.12)
			local ankle = CFrame.Angles(pitch, 0, 0):VectorToWorldSpace(Vector3.new(0, 0.13, 0.14))
			item[prefix .. "Toe"] = Vector3.new(pitch, yaw, 0)
			item[prefix .. "Reach"] = item[prefix .. "Knee"] * 0.82 + item[prefix .. "Shin"] * 0.94 - ankle
		end
		keys[i] = item
	end
	return { keys = keys, n = length, start = landing, support = (toeOff - landing) / length, name = name }
end
local walk = decode("Walk_Loop", 40, 0, 23)
local jog = decode("Jog_Fwd_Loop", 28, 1.15, 5.55)
local sprint = decode("Sprint_Loop", 20, 0.6, 4.55)

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function pair(set, phase, support)
	-- The two toe-offs are half a cycle apart. Change the local clock
	-- smoothly instead of jumping to another phase when crossing an effort band.
	local delta = set.support - support
	local correction =
		math.sin(math.pi * math.min(phase / math.max(support, 0.01), (1 - phase) / (1 - support)) * 0.5)
	local frame = (set.start + set.n * (phase + delta * correction * 0.65)) % set.n
	local i = math.floor(frame)
	return set.keys[i], set.keys[i + 1], frame - i
end

local sampled = table.clone(channels)
sampled[10], sampled[16] = "leftReach", "rightReach"

function Cycle.sample(s, state, gait, freeRun)
	local running, fast = state.runBlend, state.fastBlend
	local main = if running < 1 then walk else jog
	local other = if running < 1 then jog else sprint
	local k = if running < 1 then running else fast
	if k == 1 then
		main, k = other, 0
	end
	local a, b, f = pair(main, gait, state.support)
	local c, d, g
	if k > 0 then
		c, d, g = pair(other, gait, state.support)
	end
	local base = s.base or {}
	s.base = base
	for _, name in sampled do
		local v = a[name]:Lerp(b[name], f)
		if k > 0 then
			v = v:Lerp(c[name]:Lerp(d[name], g), k)
		end
		base[name] = v
	end
	s.loop = if k > 0.5 then other.name else main.name
	s.runBlend, s.fastBlend = running, fast
	local free = 1 - math.clamp(state.shuffle + state.backward, 0, 1)
	local w = s.weight * free
	s.cycleWeight = w
	-- Keep the smaller, alert arm swing and upper body of Soccer 01/03
	-- when close dribbling. The in-place legs provide the missing reach.
	local carry = state.carrying * running
	local watch = Vector3.new(base.up.X * 0.65, 1, -0.035 - 0.085 * running - 0.08 * carry).Unit
	if freeRun then
		s.lArm, s.rArm = base.lArm, base.rArm
		s.lFore, s.rFore = base.lFore, base.rFore
		s.lGrip, s.rGrip = base.lGrip, base.rGrip
		s.up, s.rise = watch, 0
		-- Seed the blend out to stationary or lateral motion.
		s.left, s.right = base.leftReach, base.rightReach
	else
		local arm = 1 - 0.55 * carry
		s.lArm, s.rArm = s.lArm:Lerp(base.lArm, arm), s.rArm:Lerp(base.rArm, arm)
		s.lFore, s.rFore = s.lFore:Lerp(base.lFore, arm), s.rFore:Lerp(base.rFore, arm)
		s.lGrip, s.rGrip = s.lGrip:Lerp(base.lGrip, arm), s.rGrip:Lerp(base.rGrip, arm)
		s.up = s.up:Lerp(watch, 0.96 - 0.22 * carry)
	end
	-- The source measures pelvis to base of neck, whereas the game
	-- uses the sternum. Remove the forward offset of the neck socket.
	local lean = 0.06 + running * 0.17 + fast * 0.075
	local up = Vector3.new(base.spine.X, 1, base.spine.Z * 0.36 - lean * 0.31).Unit
	local line = base.shoulders:Lerp(Vector3.xAxis, running * 0.42)
	local right = (line - up * up:Dot(line)).Unit
	local chest = CFrame.fromMatrix(Vector3.zero, right, up)
	s.torso = if freeRun then chest else chest:Lerp(s.torso, 0.48 * carry)
	s.weight = w * (0.95 - running * 0.14)
end

function Cycle.chest(s, basis, torso, state)
	local a = s.base
	local hip = torso * Vector3.new(0, -0.65, 0)
	local w = s.cycleWeight
	-- The shoulders rotate around the pelvis, not around the sternum.
	-- Keep acceleration, turn lean and braking from the match.
	local source = basis.Rotation * s.torso * CFrame.Angles(-0.09 * state.accel, 0, -0.13 * state.lean)
	local rotation = torso.Rotation:Lerp(source, w * (0.79 - 0.21 * state.brake))
	local rise = (1.952 - 0.126 * s.runBlend + 0.024 * s.fastBlend + a.root.Y * (0.55 - 0.20 * s.runBlend))
	local shift = a.root.X * 0.62 - (hip - basis.Position):Dot(basis.RightVector) * 0.57
	local correction = Vector3.yAxis * (rise - (hip.Y - basis.Position.Y) - state.brake * 0.125)
		+ basis.RightVector * shift
	return rotation + hip + rotation.UpVector * 0.65 + correction * (w * 0.80)
end

function Cycle.pelvis(s, basis, torso)
	local step = s.base
	-- Opposing hip rotation follows the forward thigh. UAL's hip line
	-- has almost no yaw of its own in the in-place export.
	local hipLine = step.pelvis + Vector3.zAxis * ((step.rightKnee.Z - step.leftKnee.Z) * 0.11)
	local axis = basis:VectorToWorldSpace(hipLine.Unit)
	local f = Vector3.new(axis.Z, 0, -axis.X).Unit
	local hip = torso * Vector3.new(0, -0.65, 0)
	local ref = CFrame.fromMatrix(Vector3.zero, axis, axis:Cross(f), -f)
	local rot = torso.Rotation:Lerp(ref, s.cycleWeight * 0.88)
	return rot + hip + rot.UpVector * 0.65
end

function Cycle.boot(s, basis, side, tilt, toe, foot, tap)
	local a = s.base
	local digit = if side < 0 then a.leftToe else a.rightToe
	local thigh = if side < 0 then a.leftKnee else a.rightKnee
	local w = s.cycleWeight * (1 - tap)
	local pole = basis:VectorToWorldSpace(thigh) * (w * 0.82)
	local roll = (foot.rollWeight or 0) * w
	if not foot.planted and roll > 0.001 then
		tilt += (digit.X - tilt) * roll
		toe += (digit.Y - toe) * roll
	end
	return tilt, toe, pole
end

function Cycle.step(s, side, basis, pelvis, shoe, foot, state, tap)
	foot.rollWeight = 0
	if foot.planted or tap >= 0.99 or state.pivotFoot or not state.advancing then
		return shoe
	end
	local phase = math.clamp((foot.phase - state.support) / (1 - state.support), 0, 1)
	local release = smooth(phase / 0.22) * smooth((1 - phase) / 0.24)
	foot.rollWeight = release
	local influence = release * s.cycleWeight * (1 - tap) * (1 - state.brake * 0.68)
	if influence < 0.001 then
		return shoe
	end
	local a = s.base
	local reach = if side < 0 then a.leftReach else a.rightReach
	local hip = pelvis * Vector3.new(0.202 * side, -0.65, 0)
	local desired = hip + basis:VectorToWorldSpace(reach)
	local delta = desired - shoe
	local across = basis.RightVector
	local z = math.clamp(delta:Dot(basis.LookVector), -0.77, 0.84)
	local x = math.clamp(delta:Dot(across), -0.20, 0.20)
	local h = math.clamp(delta.Y, -0.22, 0.58) * (0.32 + s.runBlend * 0.48 + 0.16 * s.fastBlend)
	return shoe + (across * x + basis.LookVector * z + Vector3.yAxis * h) * influence
end
return table.freeze(Cycle)
