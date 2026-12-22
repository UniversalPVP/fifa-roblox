--!native
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Tune = require(Shared.Constants).Animation
local Locomotion = {}

local TAU = 2 * math.pi

local function smooth(alpha)
	alpha = math.clamp(alpha, 0, 1)
	return alpha * alpha * (3 - 2 * alpha)
end

local function damp(value, target, frequency, elapsed)
	return value + (target - value) * (1 - math.exp(-frequency * elapsed))
end

function Locomotion.sample(visual, position: Vector3, face: Vector3, speed: number, time: number, motion)
	local direction = Vector3.new(face.X, 0, face.Z)
	direction = if direction.Magnitude > 0.01 then direction.Unit else Vector3.xAxis
	local elapsed = if visual.lastTime then math.clamp(time - visual.lastTime, 0, 0.12) else 0
	local reset = not visual.lastPosition
		or not visual.lastTime
		or time < visual.lastTime
		or time - visual.lastTime > 0.35
		or (position - visual.lastPosition).Magnitude > 4 + speed * elapsed
	local state = visual.locomotion or {}
	visual.locomotion = state
	local scale = visual.scale or 1
	local pace = speed / scale
	local velocity = motion and motion.velocity
	if not velocity or (velocity.Magnitude < 0.3 and speed > 1) then
		velocity = if not reset and elapsed > 0.001
			then (position - visual.lastPosition) / elapsed
			else direction * speed
	end
	velocity = Vector3.new(velocity.X, 0, velocity.Z)
	local previousDirection = if reset then direction else state.direction or direction
	local turnAngle = math.atan2(previousDirection:Cross(direction).Y, previousDirection:Dot(direction))
	direction = CFrame.Angles(0, damp(0, turnAngle, 18, elapsed), 0):VectorToWorldSpace(previousDirection)
	local basis = CFrame.lookAt(position, position + direction)
	local travel = if velocity.Magnitude > 0.4 then velocity.Unit else basis.LookVector
	local lateral = travel:Dot(basis.RightVector)
	local backward = smooth((-travel:Dot(basis.LookVector) - 0.1) / 0.75)
	local targetMove = smooth((pace - 0.15) / 2.85)
	local targetRun = smooth((pace - Tune.WalkEnd) / (Tune.RunEnd - Tune.WalkEnd))
	-- Animate the remaining momentum on release instead of toggling
	-- the sprint pose off with the input. Shorten steps under control.
	local targetSprint =
		smooth((pace - 12.9) / (Tune.SprintEnd - 12.9 - (if motion and motion.carrying then 1.5 else 0)))
	local targetJockey = if motion and motion.jockey then 1 else 0
	local targetCarry = if motion and motion.carrying then 1 else 0
	local keeper = if motion and motion.keeperReady then 1 else 0
	local shuffle = smooth((math.abs(lateral) - 0.25) / 0.70) * targetMove
	local targetDefense = math.max(
		keeper * (0.32 + shuffle * 0.68),
		targetJockey * (0.56 + 0.44 * targetMove),
		backward * 0.80 * targetMove,
		math.abs(lateral) * 0.62 * targetMove
	)
	if reset then
		state.move, state.run, state.sprint, state.defense, state.carrying =
			targetMove, targetRun, targetSprint, targetDefense, targetCarry
		state.accel, state.brake, state.lean, state.backward, state.drop = 0, 0, 0, backward, 0
		state.load, state.compression = 0, 0
		state.brakeUntil, state.pivotFoot, state.pivotUntil = nil, nil, nil
		state.supportShift = nil
		state.shuffle, state.goalie, state.sideways = shuffle, keeper, lateral * shuffle
		state.previousPose, state.exitPose, state.gestureId, state.blending = nil, nil, nil, nil
		visual.feet = { {}, {} }
	elseif elapsed > 0.001 then
		local accel = (velocity - state.velocity) / elapsed
		local drive = math.clamp(accel:Dot(basis.LookVector) / 54, -1, 1)
		local braking = math.clamp((state.pace - pace) / (elapsed * 55), 0, 1)
		if state.pace > 11 and braking > 0.58 then
			state.brakeUntil = time + 0.26
		end
		local sideDrive = math.clamp(accel:Dot(basis.RightVector) / 62, -1, 1)
		state.move = damp(state.move, targetMove, 15, elapsed)
		state.run = damp(state.run, targetRun, 12, elapsed)
		state.sprint = damp(state.sprint, targetSprint, 9, elapsed)
		state.defense = damp(state.defense, targetDefense, 12, elapsed)
		state.shuffle = damp(state.shuffle, shuffle, 17, elapsed)
		state.goalie = damp(state.goalie, keeper, 13, elapsed)
		state.sideways = damp(state.sideways, lateral * shuffle, 17, elapsed)
		state.carrying = damp(state.carrying, targetCarry, 12, elapsed)
		state.backward = damp(state.backward, backward, 11, elapsed)
		state.accel = damp(state.accel, drive, 11, elapsed)
		state.brake = damp(state.brake, braking, if braking > state.brake then 15 else 9, elapsed)
		local bend = math.clamp(turnAngle * 1.6, -1, 1) * smooth(pace / 9)
		state.lean = damp(state.lean, sideDrive * 0.68 - bend * 0.32, 11, elapsed)
	end

	local run, sprint, defense = state.run, state.sprint, state.defense
	local planted = state.brake * run
	local support = 0.59 - run * 0.22 - sprint * 0.095 + defense * 0.11 + planted * 0.036
	local width = state.shuffle
	local forward = (1 - math.max(width, state.backward, defense)) * (1 - state.brake * 0.86)
	-- The airborne phase is substantially longer in a running stride.
	local running = smooth((pace - 3.9) / 4.3)
	local fast = smooth((pace - 8.6) / 8.1)
	state.runBlend, state.fastBlend = running, fast
	-- Release before the ankle trails the hip by a full stud. The old
	-- 24.5% minimum stance forced a second dip at the end of each sprint step.
	support += ((0.565 - 0.30 * running - 0.054 * fast + state.carrying * 0.024) - support) * forward
	support = math.clamp(support - width * 0.093 + state.backward * 0.018, 0.245 - 0.034 * fast * forward, 0.66)
	local cycleLength = 2.54
		+ pace * 0.162
		+ run * 0.69
		+ sprint * 1.10
		- defense * 0.55
		- width * 0.72
		- state.backward * 0.18
		- state.carrying * run * 0.29
		- planted * 0.42
	local cycle = 2.71 + math.min(4, pace) * 0.13 + running * (2.84 + math.max(0, pace - 8) * 0.228)
	cycleLength += (cycle - cycleLength) * forward
	-- Count ground covered rather than integrating the last speed over a skipped sample.
	local covered = if reset or elapsed < 0.001
		then pace * elapsed
		else math.min((position - visual.lastPosition).Magnitude / scale, (pace + 2.5) * elapsed)
	local cap = Tune.MaxCadence + (Tune.ShuffleCadence - Tune.MaxCadence) * width
	local rate = math.min(pace / cycleLength, cap)
	local step = math.min(covered / cycleLength, cap * elapsed)
	visual.gait = ((visual.gait or 0) + step) % 1
	local wave = visual.gait * TAU
	state.step = step
	state.wave = wave
	state.support, state.rate = support, rate
	state.reach = math.min(1.14, pace * support / math.max(rate, 0.1) * 0.47) * state.move
	state.reach *= 1 - width * 0.245 - state.brake * 0.11 - 0.165 * state.backward
	state.direction, state.velocity, state.pace, state.speed = direction, velocity, pace, speed
	state.basis, state.position, state.travel, state.scale = basis, position, travel, scale
	state.elapsed, state.reset, state.time = elapsed, reset, time
	state.lateral = lateral
	state.advancing = state.move > 0.07 and speed > 0.52
	state.turnAngle = math.abs(turnAngle)
	visual.lastTime, visual.lastPosition = time, position
	return state
end

function Locomotion.torso(visual, state, height, pitch, rise, roll, yaw, advance, brace)
	local move, run, sprint, defense = state.move, state.run, state.sprint, state.defense
	local freedom = 1 - brace
	local swing = move * freedom
	-- Left foot forward means right arm forward. Short shuffles keep both
	-- hands available and backpedalling reverses the arm rhythm.
	local armPhase = state.wave - 0.13 - 0.17 * sprint
	local stride = (math.cos(armPhase) - math.cos(3 * armPhase) * 0.065)
		* swing
		* (1 - 0.60 * state.shuffle)
		* (1 - 1.7 * state.backward)
	local load = state.load * freedom
	local cushion = state.compression * freedom
	local bob = (0.5 - 0.5 * math.cos(2 * state.wave - 0.58))
		* (0.046 + run * 0.048 + sprint * 0.038)
		* swing
		* (1 - 0.46 * state.shuffle)
	local idle = state.time + visual.idleOffset
	local effort = math.max(sprint, run * 0.42)
	local recovery = if state.reset then effort else damp(state.recovery or 0, effort,
		if effort > (state.recovery or 0) then 4.8 else 1.28, state.elapsed)
	state.recovery = recovery
	local rate = 1.68 + 0.14 * math.sin(visual.idleOffset * 1.83)
	local breath = (math.sin(idle * rate + 0.13 * math.sin(idle * 0.61)) + 0.12 * math.sin(idle * rate * 2)
		+ recovery * (0.87 * math.sin(idle * 3.83) - 0.25)) * (1 - move) * freedom
	local idleShift = math.sin(idle * (0.92 + 0.085 * math.cos(visual.idleOffset))) * (1 - move) * freedom
	local lean = state.lean * freedom
	local lower = (
		move * 0.080
		+ run * 0.096
		+ sprint * 0.035
		+ defense * 0.13
		+ state.brake * 0.114
		+ state.shuffle * 0.05
	) * freedom
	local forward = advance + (run * 0.038 + sprint * 0.079 + state.accel * 0.087 - state.brake * 0.068) * freedom
	local torso = state.basis
		* CFrame.new(
			load * (0.094 + defense * 0.047) + idleShift * 0.046 + lean * 0.085 + state.sideways * 0.065 * freedom,
			height + rise + bob + breath * 0.019 - lower - cushion,
			-forward
		)
		* CFrame.Angles(
			pitch
				- recovery * 0.085 * (1 - move) * freedom
				- swing * (0.038 + run * 0.081 + sprint * 0.15 + state.carrying * 0.04)
				+ (state.brake * 0.12 - state.accel * 0.15) * freedom
				+ (defense * 0.08 + state.backward * 0.10) * swing,
			yaw + (0.105 + 0.084 * run - defense * 0.054) * stride - lean * 0.12 + state.sideways * 0.105 * freedom,
			roll - 0.19 * lean - load * 0.047 + idleShift * 0.026 - state.sideways * 0.082 * swing
		)
	return torso, swing, stride, breath
end

local function idleFoot(foot, state, neutral, phase, blocked)
	local previous = foot.shoe or neutral
	if
		not foot.restFrom
		and ((previous - neutral).Magnitude > 0.16 or (foot.lift or 0) > 0.015)
		and not blocked
	then
		foot.restFrom = previous
		foot.restAt = state.time
		foot.restLift = foot.lift or 0
	end
	if not foot.restFrom then
		return previous, 0, 0, false
	end
	local progress = math.clamp((state.time - foot.restAt) / (0.15 + phase * 0.03), 0, 1)
	local shoe = foot.restFrom:Lerp(neutral, smooth(progress))
	if progress >= 1 then
		foot.restFrom = nil
	end
	return shoe, foot.restLift * (1 - smooth(progress)) + 0.105 * math.sin(progress * math.pi), 0, false
end

local function neutralPoint(state, side)
	local narrow = state.move * (1 - math.max(state.defense, state.shuffle, state.backward)) * (1-state.brake)
	local width = 0.30 - 0.102 * narrow + state.defense * 0.125 + state.goalie * 0.105 + state.shuffle * 0.07
	local stagger = state.goalie * 0.07 + state.backward * 0.07 + state.sideways * 0.085
	return state.position
		+ (state.basis.RightVector * width + state.basis.LookVector * stagger) * side * state.scale
end

local function placeShoe(visual, state, index: number, brace: number, tap: number, supportHold: number)
	local side = if index == 1 then -1 else 1
	local foot = visual.feet[index]
	local basis, position, travel = state.basis, state.position, state.travel
	local scale, support = state.scale, state.support
	local phase = (visual.gait + (index - 1) * 0.5) % 1
	local neutral = neutralPoint(state, side)
	local forced = supportHold > 0.22 and (foot.lift or 0) < 0.135
	-- A boot meeting the ball is no longer a retained support. Rejoin
	-- the running cycle from the contact, never its pre-touch anchor.
	if tap > 0.02 and not forced then
		-- A light touch or the start of a strike can release this foot
		-- before the stronger whole-body pivot cancellation threshold.
		if state.pivotFoot == index then
			state.pivotFoot = nil
		end
		foot.liftOff = nil
		foot.anchor = nil
	end
	-- Do not keep a supporting boot pinned through the whole follow-through.
	if forced and ((foot.anchor or foot.shoe or neutral) - position).Magnitude > 1.04 * scale then
		foot.liftOff = true
	elseif not forced then
		foot.liftOff = nil
	end
	forced = forced and not foot.liftOff
	local pivot = state.pivotFoot == index
	local strides = state.advancing and brace < 0.91
	local shoe, lift, tilt, landing
	if not foot.phase or phase < foot.phase then
		foot.releasePhase = nil
		foot.swingFrom, foot.swingGoal = nil, nil
	end
	if pivot then
		shoe, lift, tilt, landing = foot.anchor, 0, 0, false
		foot.planted, foot.restFrom = true, nil
	elseif not strides and not forced then
		if not foot.restFrom and not foot.shoe then
			foot.shoe = neutral
		end
		local other = visual.feet[3 - index]
		shoe, lift, tilt, landing = idleFoot(foot, state, neutral, phase, other.restFrom ~= nil or brace > 0.18)
		local grounded = lift < 0.001 and not foot.restFrom and (shoe - (foot.shoe or shoe)).Magnitude < 0.001
		foot.planted = grounded
		foot.anchor = if grounded then foot.anchor or shoe else nil
	else
		foot.restFrom = nil
		if not forced and strides and foot.anchor and phase < support then
			local offset = foot.anchor - neutral
			local gap = basis.RightVector:Dot(foot.anchor - position) * side / scale
			local crossing = math.max(0, -state.lateral * side) * state.speed * state.elapsed / scale
			local close = if state.brakeUntil and state.time < state.brakeUntil
				then (gap < -0.12 and math.abs(state.lean) > 0.1)
				else gap < 0.035 + math.min(0.33, crossing)
			local maxReach = 1.08 - 0.18 * state.backward - 0.14 * state.shuffle
			-- A long sprint can cross the end of stance between two samples.
			-- Release only the trailing leg, never a planted pivot or front foot.
			if state.fastBlend > 0 and offset:Dot(travel) < 0 then
				maxReach = math.min(maxReach, 1.08 - 0.35 * state.fastBlend)
			end
			if offset.Magnitude > maxReach * scale or close then
				foot.releasePhase = phase
			end
		end
		if tap > 0.02 and phase < support then
			foot.releasePhase = foot.releasePhase or phase
		end
		if
			foot.planted == false
			and foot.shoe
			and (foot.shoe - neutral).Magnitude > 1.02 * scale
			and phase < support
			and not forced
		then
			foot.releasePhase = foot.releasePhase or phase
		end
		local planted = forced or (phase < support and not foot.releasePhase and tap <= 0.02)
		if planted then
			landing = foot.planted == false and strides and not state.reset and not forced
			if not foot.anchor then
				local offset = if forced then 0.04 else math.clamp(1 - 2 * phase / support, -1, 1) * state.reach
				local target = neutral + travel * (offset * scale)
				-- A pivot can change the gait phase without moving the last lifted pose.
				local previous = foot.shoe or target
				local adjustment = target - previous
				if landing and not foot.releasePhase then
					local distance = adjustment.Magnitude
					-- Land on the last swing arc. Short lateral corrections used to
					-- move the boot sideways on the very frame it touched the pitch.
					local settling = math.min(scale * 0.095, distance)
					foot.anchor = previous + travel * math.clamp(adjustment:Dot(travel), -settling, settling)
				else
					foot.anchor = previous
				end
			end
			shoe, lift, tilt = foot.anchor, 0, 0
			foot.releasePhase, foot.freeAt = nil, nil
		else
			if foot.planted ~= false or not foot.swingFrom then
				-- On release, start the swing where the sole actually was.
				-- A forced plant may have outlasted the nominal stance phase.
				if foot.planted and phase > support then
					foot.releasePhase = phase
					foot.freeAt = state.time
				end
				foot.swingFrom = foot.anchor or foot.shoe or neutral - travel * (state.reach * scale)
				foot.swingGoal = nil
			end
			foot.anchor = nil
			local from = foot.releasePhase or support
			local progress = math.clamp((phase - from) / (1 - from), 0, 1)
			if foot.freeAt then
				progress = math.min(progress, (state.time - foot.freeAt) / 0.114)
				if state.time - foot.freeAt >= 0.114 then
					foot.freeAt = nil
				end
			end
			local remaining = (1 - phase) / math.max(state.rate, 0.4)
			local ahead = math.min(2.4 + 2.2 * state.run, remaining * state.speed) + state.reach * scale
			local target = neutral + travel * ahead
			-- Plan the landing in the future body frame. For a side step the
			-- trailing leg comes under the hip and the lead leg opens out.
			if state.shuffle > 0.01 then
				local s = side * state.lateral
				local swingWidth = if s > 0 then 0.64 else 0.29
				target -= basis.RightVector * state.lateral * state.reach * scale * (1 - swingWidth) * state.shuffle
			end
			foot.swingGoal = if foot.swingGoal
				then foot.swingGoal:Lerp(target, 1 - math.exp(-(19 + 21 * progress) * state.elapsed))
				else target
			shoe = foot.swingFrom:Lerp(foot.swingGoal, smooth(progress))
			local gap = basis.RightVector:Dot(shoe - position) * side
			local open = smooth(progress * 3)
			local minGap = (0.16 + state.shuffle * 0.095) * scale
			shoe += basis.RightVector * side * math.max(0, minGap - gap) * math.max(open, state.shuffle * 0.96)
			shoe += basis.RightVector * side * (0.058 + 0.072 * state.shuffle) * math.sin(progress * math.pi) * scale
			local liftPhase = progress + 0.12 * math.sin(math.pi * progress) * state.run
			local swing = math.sin(math.pi * liftPhase) ^ 1.45
			lift = swing
				* (0.17 + state.run * 0.235 + state.sprint * 0.21)
				* (1 - state.defense * 0.25 - state.shuffle * 0.24)
				* (1 + 0.1 * side * state.sideways)
				* (1 - brace)
			tilt = -math.sin(progress * TAU)
				* swing
				* (0.22 + state.run * 0.23 + state.sprint * 0.09)
				* (1 - 0.58 * state.shuffle)
				* (1 - 1.6 * state.backward)
		end
		foot.planted = planted
	end
	if tap > 0.02 and not pivot and not forced then
		local carry = smooth(tap / 0.96)
		shoe = shoe:Lerp(neutral + travel * (0.4 * scale), carry)
		foot.planted, foot.anchor, landing = false, nil, false
		foot.restFrom = nil
		foot.swingFrom = shoe
		foot.swingGoal = nil
		foot.releasePhase = math.min(phase, 0.89)
	end
	if landing and not forced and strides then
		foot.heelAt = state.time
	end
	if foot.planted and not pivot and not forced and foot.heelAt and state.time then
		local fraction = math.clamp((state.time - foot.heelAt) / 0.064, 0, 1)
		tilt = 0.028 * (1 - smooth(fraction)) * (1 - state.sprint)
	end
	if foot.planted then
		foot.facing = foot.facing or basis.Rotation
	else
		local swing = if foot.facing then 1 - math.exp(-17 * state.elapsed) else 1
		foot.facing = if foot.facing then foot.facing:Lerp(basis.Rotation, swing) else basis.Rotation
	end
	foot.shoe, foot.lift, foot.tilt, foot.landing, foot.phase = shoe, lift, tilt, landing, phase
	foot.target = position + (shoe - position) / scale
end

local function updatePivot(visual, state, brace, touch)
	local footIndex = state.pivotFoot
	if footIndex then
		local foot = visual.feet[footIndex]
		if
			state.time >= state.pivotUntil
			or not foot.anchor
			or (foot.anchor - state.position).Magnitude > 1.18 * state.scale
			or brace > 0.22
			or touch > 0.22
		then
			local phase = (visual.gait + (footIndex - 1) * 0.5) % 1
			foot.releasePhase = math.min(phase, 0.72)
			state.pivotFoot = nil
		end
		return
	end
	local braking = state.brakeUntil and state.time < state.brakeUntil
	if not braking or state.pace > 10 or state.turnAngle < 0.28 or brace > 0.22 or touch > 0.22 then
		return
	end
	local bestDistance = 1.12 * state.scale
	for index, foot in visual.feet do
		if foot.planted and foot.anchor then
			local distance = (foot.anchor - state.position).Magnitude
			if distance < bestDistance then
				state.pivotFoot, bestDistance = index, distance
			end
		end
	end
	if state.pivotFoot then
		state.pivotUntil = state.time + 0.16
		state.brakeUntil = nil
	end
end

function Locomotion.planFeet(
	visual,
	state,
	brace,
	touchSide,
	touch,
	support,
	supportSide,
	slide,
	strikeSide,
	strike
)
	updatePivot(visual, state, brace, touch)
	local first = 1
	if not state.advancing and support < 0.22 then
		local left, right = visual.feet[1], visual.feet[2]
		local leftHome, rightHome = neutralPoint(state, -1), neutralPoint(state, 1)
		local leftDrift = ((left.shoe or leftHome) - leftHome).Magnitude + (left.lift or 0)
		local rightDrift = ((right.shoe or rightHome) - rightHome).Magnitude + (right.lift or 0)
		if right.restFrom or (not left.restFrom and rightDrift > leftDrift) then
			first = 2
		end
	end
	for step = 1, 2 do
		local index = if step == 1 then first else 3 - first
		local side = if index == 1 then -1 else 1
		local supportHold = if side == supportSide and (touchSide ~= side or touch < 0.23) then support else 0
		local tap = if touchSide == side then touch else 0
		if side == strikeSide then
			tap = math.max(tap, strike or 0)
		end
		placeShoe(visual, state, index, brace, tap, supportHold)
		-- During a slide the boot travels with the hips. Do not retain the last
		-- standing anchor while the gesture extends the leading leg.
		if slide and slide > 0 then
			local foot = visual.feet[index]
			foot.target = foot.target:Lerp(state.position + state.basis.RightVector * (side * 0.33), slide)
			foot.shoe = state.position + (foot.target - state.position) * state.scale
			foot.anchor, foot.restFrom, foot.planted = nil, nil, false
			foot.swingFrom, foot.swingGoal = foot.shoe, nil
			foot.facing = state.basis.Rotation
			foot.lift *= 1 - slide
			foot.landing = false
		end
	end
	local left, right = visual.feet[1], visual.feet[2]
	local load = if left.planted == right.planted then 0 elseif left.planted then -1 else 1
	if state.pivotFoot then
		load = if state.pivotFoot == 1 then -1 else 1
	elseif support > 0.32 then
		load = supportSide
	end
	state.load = damp(state.load, load * (0.29 + state.move * 0.71), 19, state.elapsed)
	state.compression *= math.exp(-17 * state.elapsed)
	if (left.landing or right.landing) and state.speed > 2.4 then
		state.compression = math.max(state.compression, 0.018 + state.run * 0.027 + state.brake * 0.046)
	end
end

function Locomotion.drop(state, needed: number): number
	local target = math.min(needed, if state.pivotFoot then 0.43 else 0.39)
	state.drop = math.max(target, damp(state.drop, target, 19, state.elapsed))
	return state.drop
end

function Locomotion.shift(state, required: Vector3): Vector3
	local current = state.supportShift or Vector3.zero
	state.supportShift = if required.Magnitude > 0.001
		then required
		else current:Lerp(Vector3.zero, 1 - math.exp(-17 * state.elapsed))
	return state.supportShift
end

return Locomotion
