--!native
-- Match locomotion, using the original foot plants of the three carries and
-- two defensive takes. Phase comes from distance covered in FootballerLocomotion.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Pack = require(Shared.SoccerPack)
local Pose = require(Shared.AthletePose)
local C = require(Shared.Constants)
local Cycle = require(script.Parent.RunningCycle)
local Stride = { step = Cycle.step, boot = Cycle.boot, pelvis = Cycle.pelvis }
local channels = { "up", "lArm", "rArm", "lFore", "rFore", "lGrip", "rGrip", "left", "right" }
-- Reuse the same decoded and reoriented running keys across both teams.
-- Only the short gait windows are cached. Long saves, cards and celebrations
-- stay in packed buffers and are decoded on demand.
local running = { {}, {}, {} }
local function key(id, frame, turn)
	local hit = running[id][frame]
	if hit then
		return hit
	end
	local p = Pack.at(id, (frame - 1) / 60, false)
	local heading = CFrame.Angles(0, turn, 0)
	local k = { torso = heading * p.torso, hip = p.hip }
	for _, c in channels do
		k[c] = heading:VectorToWorldSpace(p[c])
	end
	running[id][frame] = k
	return k
end

local function drive(state, visual, motion)
	local gait = visual.gait
	if motion and motion.retreat and state.speed > 0.18 then
		-- Sole comes down on the right at 240, rolls back to 249 and
		-- gives way to the left foot at 303. Lock that pair to real impulses.
		local dt = state.time - (motion.touchTime or state.time)
		local span = (motion.nextTouchTime or state.time) - (motion.touchTime or state.time)
		local cycle = math.clamp(dt / math.max(0.1, span), 0, 1)
		local right = motion.touchFoot ~= -1
		return 2, if right then 240 + 63 * cycle else 205 + 35 * cycle, math.pi, false, 0.94
	elseif not state.advancing or state.goalie > 0.6 then
		return nil
	elseif (motion and motion.jockey) or state.backward > 0.45 or state.shuffle > 0.66 then
		local shuffle = state.shuffle > 0.5
		local id = if shuffle then 19 else 18
		local phase = (state.coverage or 0)
		return id, if shuffle then 44 + phase % 367 else 22 + phase % 245, 0, shuffle and state.lateral < 0, 0.84
	elseif state.pace > 9.2 or (state.captureFast and state.pace > 7.5) then
		-- Left plant 243, right 263. This is a carry, not a pure sprint:
		-- preserve the longer free stride and lean at maximum speed.
		state.captureFast = true
		return 1, 243 + 34 * gait, math.rad(94), false, 0.87 - 0.18 * state.sprint
	else
		state.captureFast = false
		-- 03 plants the right at 90 and the left at 123.
		return 3, 90 + 53 * ((gait + 0.5) % 1), math.rad(-8), false, 0.82
	end
end

function Stride.sample(visual, state, action, motion, brace, signal)
	local out = visual.strideCapture
	if state.reset then
		out = nil
		visual.strideCapture = nil
		state.coverage, state.captureFast = 0, false
	end
	if not out and not state.advancing then
		return
	end
	local elapsed = state.elapsed
	state.coverage = (state.coverage or 0) + elapsed * math.clamp(state.speed * 8, 22, 92)
	local id, frame, turn, mirror, strength = drive(state, visual, motion)
	if action or (motion and (motion.reaction or motion.heldBall or motion.keeperReady or motion.adjustArms)) then
		if out then
			out.blend, out.weight = 0, 0
		end
		return
	end
	if not id and not out then
		return
	end
	local s = out or {}
	s.loop = nil
	local forward = id == 1 or id == 3
	local target = if id then (if forward then 1 else strength) * state.move else 0
	local k = if not out then 1 else 1 - math.exp(-elapsed * 24)
	s.blend = (s.blend or 0) + (target - (s.blend or 0)) * k
	s.weight = s.blend * (1 - brace) * (1 - signal)
	if s.weight < 0.003 then
		s.weight = 0
		return
	end
	-- An unladen run uses a complete cycle. Avoid looking up, smoothing
	-- and then overwriting nine channels from a carry on every frame.
	if forward and state.carrying * state.runBlend < 0.001 then
		s.id, s.frame = id, frame
		Cycle.sample(s, state, visual.gait, true)
		visual.strideCapture = s
	elseif id then
		local a, b, frac
		if id <= 3 then
			local lower = math.floor(frame)
			a, b, frac = key(id, lower, turn), key(id, lower + 1, turn), frame - lower
		else
			a = Pack.at(id, (frame - 1) / 60, mirror, s.raw)
			s.raw = a
		end
		local rot = if b then a.torso:Lerp(b.torso, frac) else a.torso
		local blend = if not out then 1 else 1 - math.exp(-elapsed * (if id == 2 then 23 else 36))
		s.torso = if s.torso then s.torso:Lerp(rot, blend) else rot
		for _, c in channels do
			local v = if b then a[c]:Lerp(b[c], frac) else a[c]
			s[c] = if s[c] then s[c]:Lerp(v, blend) else v
		end
		s.id, s.frame = id, frame
		local height = if b then a.hip.Y + (b.hip.Y - a.hip.Y) * frac else a.hip.Y
		s.rise = (s.rise or 0) + (math.clamp(height - 1.74, -0.13, 0.1) - (s.rise or 0)) * blend
		if forward then
			Cycle.sample(s, state, visual.gait, false)
		end
		visual.strideCapture = s
	end
	return s
end

function Stride.chest(s, basis, torso, state)
	if s.loop then return Cycle.chest(s, basis, torso, state) end
	local w = s.weight * (0.62 - 0.21 * state.sprint)
	local target = Pack.chest(s, basis, torso, w)
	-- The support solver below remains free to lower the hip.
	return target + Vector3.yAxis * (s.rise * w * 0.52)
end

function Stride.swing(s, side, basis, torso, shoe, foot, weight)
	if foot.planted or weight <= 0 then
		return shoe
	end
	local h = torso * Vector3.new(side * Pose.HipX, Pose.HipY, 0)
	local offset = if side < 0 then s.left else s.right
	local goal = h + basis:VectorToWorldSpace(offset - Vector3.new(0, 0.13, 0.14))
	local shift = goal - shoe
	local dist = shift.Magnitude
	if dist > 0.54 then
		shift *= 0.54 / dist
	end
	return shoe + shift * weight
end

function Stride.roll(shoe, basis, side, position, scale, motion, tap)
	-- Bring the sole over the upper hemisphere. Use actual rolling ball
	-- position, not the projected contact point used for a forward push.
	local offset = (motion.ballPosition - position) / scale
	local r = C.Ball.Radius / scale
	local lateral = offset:Dot(basis.RightVector)
	local center = position + offset - basis.LookVector * 0.085
	local room = math.max(side * lateral, 0.085) - side * lateral
	local target = center + basis.RightVector * (side * room) + Vector3.yAxis * (r + 0.121)
	return shoe:Lerp(target, tap)
end

return Stride
