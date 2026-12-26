local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.PleinAxe
local Constants = require(Shared.Constants)
local AthletePose = require(Shared.AthletePose)
local FootballerModel = require(Shared.FootballerModel)
local FootballerFace = require(Shared.FootballerFace)
local FootballerSkeleton = require(Shared.FootballerSkeleton)
local FootballModel = require(Shared.FootballModel)
local FootballGesture = require(script.Parent.FootballGesture)
local SoccerMotion = require(script.Parent.SoccerMotion)
local SoccerScene = require(script.Parent.SoccerScene)
local Pack = require(Shared.SoccerPack)
local Stride = require(script.Parent.StrideCapture)
local KeeperCapture = require(script.Parent.KeeperCapture)
local RefereeReactions = require(script.Parent.RefereeReactions)
local Locomotion = require(script.Parent.FootballerLocomotion)
local StadiumLighting = require(script.Parent.StadiumLighting)
local StadiumPitch = require(script.Parent.StadiumPitch)
local Arena = {}

local HALF_LENGTH = Constants.Field.HalfLength
local HALF_WIDTH = Constants.Field.HalfWidth
local CIRCLE_RADIUS = Constants.Field.CenterCircleRadius
local GOAL_HALF_WIDTH = Constants.Field.GoalHalfWidth
local GOAL_HEIGHT = Constants.Field.GoalHeight
local GOAL_DEPTH = Constants.Field.GoalDepth
local MotionTune = Constants.Animation
local BALL_RADIUS = Constants.Ball.Radius
local POST_WIDTH = Constants.Ball.PostRadius * 2
local PENALTY_DEPTH = Constants.Field.PenaltyDepth
local PENALTY_HALF_WIDTH = Constants.Field.PenaltyHalfWidth

local AMBER = Color3.fromRGB(252, 183, 99)
local ICE = Color3.fromRGB(225, 238, 222)
local WHITE = Color3.fromRGB(242, 245, 234)
local UP = Vector3.yAxis

local function makeFolder(parent, name)
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = parent
	return result
end

local function block(parent, name, size, transform, color, material)
	local result = Instance.new("Part")
	result.Name = name
	result.Size = size
	result.CFrame = typeof(transform) == "CFrame" and transform or CFrame.new(transform)
	result.Color = color
	result.Material = material or Enum.Material.SmoothPlastic
	result.Anchored = true
	result.CanCollide = false
	result.CanTouch = false
	result.CanQuery = false
	result.CastShadow = false
	result.TopSurface = Enum.SurfaceType.Smooth
	result.BottomSurface = Enum.SurfaceType.Smooth
	result.Parent = parent
	return result
end

local function beam(parent, name, a, b, width, color, material, thickness)
	local delta = b - a
	local up = math.abs(delta.Unit:Dot(UP)) > 0.99 and Vector3.xAxis or UP
	local size = Vector3.new(width, thickness or width, delta.Magnitude)
	return block(parent, name, size, CFrame.lookAt((a + b) / 2, b, up), color, material)
end

local function mark(parent, a, b, width)
	beam(
		parent,
		"Peinture",
		Vector3.new(a.X, 0.019, a.Y),
		Vector3.new(b.X, 0.019, b.Y),
		width or 0.29,
		ICE,
		nil,
		0.035
	)
end

local function arc(parent, center, radius, startAngle, endAngle, count)
	local previous
	for index = 0, count do
		local angle = startAngle + (endAngle - startAngle) * index / count
		local point = center + Vector2.new(math.cos(angle), math.sin(angle)) * radius
		if previous then
			mark(parent, previous, point)
		end
		previous = point
	end
end

local function spot(parent, x, z, width)
	local dot = block(
		parent,
		"Point",
		Vector3.new(0.036, width, width),
		CFrame.new(x, 0.022, z) * CFrame.Angles(0, 0, math.pi / 2),
		ICE
	)
	dot.Shape = Enum.PartType.Cylinder
end

local function field(model)
	local pitch = makeFolder(model, "Pelouse")
	StadiumPitch.build(pitch, Constants.Field, block)

	local lines = makeFolder(pitch, "Tracés")
	mark(lines, Vector2.new(0, -HALF_WIDTH), Vector2.new(0, HALF_WIDTH))
	arc(lines, Vector2.zero, CIRCLE_RADIUS, 0, 2 * math.pi, 48)
	spot(lines, 0, 0, 0.62)

	for _, side in { -1, 1 } do
		local goalX = HALF_LENGTH * side
		mark(lines, Vector2.new(goalX, -HALF_WIDTH), Vector2.new(goalX, HALF_WIDTH))
		mark(lines, Vector2.new(-HALF_LENGTH, HALF_WIDTH * side), Vector2.new(HALF_LENGTH, HALF_WIDTH * side))
		for _, box in { { PENALTY_DEPTH, PENALTY_HALF_WIDTH }, { 11, 18.3 } } do
			local front = goalX - box[1] * side
			mark(lines, Vector2.new(front, -box[2]), Vector2.new(front, box[2]))
			mark(lines, Vector2.new(front, -box[2]), Vector2.new(goalX, -box[2]))
			mark(lines, Vector2.new(front, box[2]), Vector2.new(goalX, box[2]))
		end
		local penaltyX = goalX - Constants.Field.PenaltyDistance * side
		local angle = math.acos((PENALTY_DEPTH - Constants.Field.PenaltyDistance) / CIRCLE_RADIUS)
		local heading = side == 1 and math.pi or 0
		arc(lines, Vector2.new(penaltyX, 0), CIRCLE_RADIUS, heading - angle, heading + angle, 14)
		spot(lines, penaltyX, 0, 0.53)

		for _, widthSide in { -1, 1 } do
			local corner = Vector2.new(goalX, HALF_WIDTH * widthSide)
			local centerAngle = math.atan2(-widthSide, -side)
			arc(lines, corner, 2, centerAngle - math.pi / 4, centerAngle + math.pi / 4, 5)
			local pole = block(
				pitch,
				"Poteau de corner",
				Vector3.new(0.13, 3.75, 0.13),
				Vector3.new(corner.X, 1.875, corner.Y),
				WHITE
			)
			pole.CastShadow = true
			local flag = block(
				pitch,
				"Drapeau de corner",
				Vector3.new(1.05, 0.63, 0.075),
				CFrame.new(corner.X + 0.46, 3.46, corner.Y) * CFrame.Angles(0, -0.33 * widthSide, 0),
				AMBER,
				Enum.Material.Fabric
			)
			flag.CastShadow = true
		end
	end
end

local function goals(model)
	local root = makeFolder(model, "Cages")
	for _, side in { -1, 1 } do
		local goal = makeFolder(root, if side == -1 then "Ouest" else "Est")
		local function round(name, a, b, width, color)
			local delta = b - a
			local axis = delta.Unit
			local perp = if math.abs(axis.Y) > 0.95 then Vector3.zAxis else UP
			local p = block(
				goal,
				name,
				Vector3.new(delta.Magnitude, width, width),
				CFrame.fromMatrix((a + b) * 0.5, axis, perp),
				color
			)
			p.Shape = Enum.PartType.Cylinder
			p.CastShadow = width >= 0.1
		end
		local front = side * HALF_LENGTH
		local function at(u, y, z)
			return Vector3.new(front + side * u, y, z)
		end
		local w, h, d = GOAL_HALF_WIDTH, GOAL_HEIGHT, GOAL_DEPTH
		local net = Color3.fromRGB(211, 216, 205)
		round("Transversale", at(0, h, -w - POST_WIDTH * 0.5), at(0, h, w + POST_WIDTH * 0.5), POST_WIDTH, WHITE)
		round("Ancrage", at(d, 0.08, -w), at(d, 0.08, w), 0.14, WHITE)
		for _, i in { -1, 1 } do
			local z = w * i
			round("Montant", at(0, 0, z), at(0, h, z), POST_WIDTH, WHITE)
			round("Ancrage", at(0, 0.08, z), at(d, 0.08, z), 0.14, WHITE)
			round("Piquet tendeur", at(d + 0.9, 0, z + 0.41 * i), at(d + 0.9, h + 0.32, z + 0.41 * i), 0.087, net)
			round(
				"Câble",
				at(d - Constants.Ball.NetInset, h - Constants.Ball.NetDrop, z),
				at(d + 0.9, h + 0.32, z + 0.41 * i),
				0.049,
				net
			)
			round(
				"Ralingue",
				at(0, h, z),
				at(d - Constants.Ball.NetInset, h - Constants.Ball.NetDrop, z),
				0.075,
				WHITE
			)
		end
		-- Lightweight backup until the tensioned mesh has been baked locally.
		for j = 0, 26 do
			local z = w * (j / 13 - 1)
			beam(
				goal,
				"Filet de secours",
				at(d, 0, z),
				at(d - Constants.Ball.NetInset, h - Constants.Ball.NetDrop, z),
				0.043,
				net
			)
			beam(
				goal,
				"Filet de secours",
				at(0, h, z),
				at(d - Constants.Ball.NetInset, h - Constants.Ball.NetDrop, z),
				0.043,
				net
			)
		end
		for k = 1, 8 do
			local f = k / 9
			beam(
				goal,
				"Filet de secours",
				at(d - Constants.Ball.NetInset * f, (h - Constants.Ball.NetDrop) * f, -w),
				at(d - Constants.Ball.NetInset * f, (h - Constants.Ball.NetDrop) * f, w),
				0.043,
				net
			)
			for _, i in { -1, 1 } do
				beam(
					goal,
					"Filet de secours",
					at(0, h * f, w * i),
					at(d - Constants.Ball.NetInset * f, (h - Constants.Ball.NetDrop) * f, w * i),
					0.043,
					net
				)
				beam(
					goal,
					"Filet de secours",
					at(d * f, 0, w * i),
					at((d - Constants.Ball.NetInset) * f, h - Constants.Ball.NetDrop * f, w * i),
					0.043,
					net
				)
			end
		end
	end
end

local function makeBall(model)
	local ball = FootballModel.make(model, "Ball", CFrame.new(0, BALL_RADIUS, 0), BALL_RADIUS)
	local locator = Instance.new("BillboardGui")
	locator.Name = "Locator"
	locator.Size = UDim2.fromOffset(8, 8)
	locator.StudsOffsetWorldSpace = UP * (BALL_RADIUS * 0.83)
	locator.AlwaysOnTop = true
	locator.MaxDistance = 205
	locator.Parent = ball
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.fromScale(1, 1)
	ring.Parent = locator
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius = UDim.new(0.5, 0)
	rounded.Parent = ring
	local line = Instance.new("UIStroke")
	line.Color = WHITE
	line.Thickness = 1
	line.Transparency = 0.45
	line.Parent = ring
	return ball
end

function Arena.build()
	local previous = Workspace:FindFirstChild("PleinAxeArena")
	if previous then
		previous:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "PleinAxeArena"
	field(model)
	goals(model)
	local venue = makeFolder(model, "Stade")
	local V, R = Vector3.new, Color3.fromRGB
	local outside = makeFolder(venue, "Parvis")
	-- A continuous footprint behind the pitch, even before any decorative meshes stream in.
	local h = Constants.Stadium.Horizon
	block(outside, "Plaine", V(2 * h, 1, 2 * h), V(0, -2.1, 0), R(84, 106, 65), Enum.Material.Grass)
	block(outside, "Quartier", V(756, 1.3, 708), V(0, -1.7, 0), R(99, 115, 75), Enum.Material.Grass)
	block(outside, "Parvis", V(365, 1.06, 284), V(0, -0.96, 0), R(145, 139, 125), Enum.Material.Concrete)
	block(outside, "Piste", V(252, 0.32, 175), V(0, -0.32, 0), R(97, 108, 102), Enum.Material.Asphalt)

	StadiumLighting.install(venue, Constants.Field, block, beam)
	local footballers = makeFolder(model, "Footballers")
	local ball = makeBall(model)
	model.Parent = Workspace
	StadiumLighting.apply()

	return { model = model, footballers = footballers, ball = ball }
end

local RIG_HEIGHT = AthletePose.Height
local SHOE_HEIGHT = AthletePose.BootHeight

local nextMotionId = 0
function Arena.spawnFootballer(arena, actor)
	local visual = FootballerModel.new(actor, true)
	nextMotionId = nextMotionId % 65535 + 1
	visual.motionId = nextMotionId
	visual.model:SetAttribute("MotionId", nextMotionId)
	visual.model:SetAttribute("LaunchId", actor.launchId)
	visual.model.Parent = arena.footballers
	return visual
end

local function smoothStep(alpha)
	alpha = math.clamp(alpha, 0, 1)
	return alpha * alpha * (3 - 2 * alpha)
end

-- Poses for short, stoppable interactions. Normalize a shared field target
-- into this rig's unscaled coordinates; personal gestures use the chest.
local function handGoal(pose, side, torso, head, thigh, position, scale)
	if pose.armTarget and side == pose.mirror and pose.reach > 0.001 then
		return position + (pose.armTarget - position) / scale, pose.reach
	elseif pose.clap then
		return torso * Vector3.new(side * pose.open, 0.42, -0.83), pose.clap
	elseif pose.temples then
		return head * Vector3.new(0.39 * side, 0.39, -0.14), pose.temples
	elseif pose.brow and side == pose.mirror then
		return head * Vector3.new(0.15 * side, 0.42, -0.39), pose.brow
	elseif pose.chest and side == pose.mirror then
		return torso * Vector3.new(-0.15 * side, 0.26, -0.35), pose.chest
	elseif pose.knees then
		return thigh * Vector3.new(0.13 * side, -0.26, -0.19), pose.knees
	end
	return nil
end

-- Only the upper body anticipates a reception. Read the actual incoming
-- pass, check the free shoulder, then face the contact before the trap IK.
local function attention(visual, state, motion, action, reaction, time, position)
	local turn, pitch, wave, settle = 0, 0, 0, 0
	local side = visual.preferredLeg
	local runner = motion and motion.checkRun
	if runner ~= state.runOwner then
		state.runOwner = runner
		if runner and time >= (state.nextSignal or 0) then
			state.signalAt = time + 0.06 + (visual.idleOffset % 0.21)
			state.nextSignal = time + 3.4
		else
			state.signalAt = nil
		end
	end
	if motion and not action and not reaction and not motion.keeperReady and not motion.heldBall then
		if motion.approach and motion.ballVelocity then
			local offset = motion.approach - position
			local drift = motion.ballVelocity - (motion.velocity or Vector3.zero)
			local closing = -offset:Dot(drift)
			if closing > 0 and drift.Magnitude > 5 then
				local eta = (offset.Magnitude - Constants.Ball.ControlRadius) / drift.Magnitude
				local shoulder = if offset:Dot(state.basis.RightVector) < 0 then -1 else 1
				turn = shoulder * 0.99 * smoothStep((0.83 - eta) / 0.26) * smoothStep((eta - 0.16) / 0.22)
				pitch = -0.11 * smoothStep((0.32 - eta) / 0.18)
			end
		elseif motion.penaltyWait then
			local t = math.max(0, motion.penaltyWait + 0.24) % 4.65
			local check = smoothStep((t - 0.38) / 0.36) * smoothStep((1.79 - t) / 0.36)
			pitch = 0.038 - 0.32 * check
			turn = side * 0.116 * smoothStep((t - 1.65) / 0.42) * smoothStep((3.86 - t) / 0.41)
			settle = math.sin(math.pi * math.min(t / 1.7, 1)) ^ 2
		elseif motion.carrying and state.move < 0.25 then
			local t = (time + visual.idleOffset) % 3.78
			pitch = -0.25 * smoothStep(t / 0.22) * smoothStep((0.64 - t) / 0.24)
		elseif motion.calling then
			wave = 1
		elseif motion.watchPass then
			local delta = motion.watchPass - position
			local lateral = delta:Dot(state.basis.RightVector)
			local forward = delta:Dot(state.basis.LookVector)
			-- A runner checks one shoulder before raising his arm. A passer
			-- follows the flight without turning his feet or asking again.
			turn = -math.atan2(lateral, math.max(4, forward)) * (if runner then 0.50 else 0.38)
			if runner and state.signalAt and delta.Magnitude > 9 then
				local age = time - state.signalAt
				wave = 0.82 * smoothStep(age / 0.22) * smoothStep((0.82 - age) / 0.37)
			end
		elseif state.move < 0.28 and state.defense < 0.1 and motion.footfalls then
			local t = (time + visual.idleOffset * 1.77) % (5.9 + math.cos(visual.idleOffset))
			turn = side * 0.42 * smoothStep(t / 0.46) * smoothStep((1.18 - t) / 0.47)
		end
	end
	local blend = if state.reset then 1 else 1 - math.exp(-17 * state.elapsed)
	state.glance = (state.glance or 0) * (1 - blend) + turn * blend
	state.nod = (state.nod or 0) * (1 - blend) + pitch * blend
	state.request = (state.request or 0) * (1 - blend) + wave * blend
	return state.glance, state.nod, state.request, settle
end

local function ballTouchPose(motion, time, position, basis, preferredSide)
	if not motion then
		return 0, nil, nil, false
	end
	-- Open the receiving foot as the pass arrives. This is only a target for IK,
	-- never a claim on the ball or a prediction of which team owns it.
	if motion.approach and motion.ballVelocity then
		local delta = motion.approach - position
		local drift = motion.ballVelocity - (motion.velocity or Vector3.zero)
		local speed = drift.Magnitude
		if speed > 5 and delta.Magnitude < 8 and delta.Y < 1.4 and delta:Dot(drift) < 0 then
			local wait = (delta.Magnitude - Constants.Ball.ControlRadius) / speed
			if wait >= 0 and wait < MotionTune.TrapLead then
				local point = motion.approach + drift * wait
				local lateral = basis.RightVector:Dot(point - position)
				local side = if math.abs(lateral) < 0.23 then preferredSide else math.sign(lateral)
				return 0.92 * smoothStep(1 - wait / MotionTune.TrapLead), side, point, true
			end
		end
	end
	local receiving = motion.receiveTime
		and time - motion.receiveTime <= 0.145
		and (not motion.touchTime or motion.receiveTime > motion.touchTime)
	local contactAt = if receiving then motion.receiveTime else motion.touchTime
	local best, foot, point, absorbing = 0, nil, nil, false
	if contactAt and time >= contactAt and time - contactAt <= 0.145 then
		local age = time - contactAt
		local atBall = if receiving then motion.receiveBall else motion.touchBall
		local side = (if receiving then motion.receiveFoot else motion.touchFoot) or preferredSide
		if atBall then
			local advance = motion.ballVelocity or Vector3.zero
			local relative = advance - (motion.velocity or Vector3.zero)
			atBall += (advance - relative * math.clamp(age / 0.115, 0, 1) * 0.46) * math.min(age, 0.091)
			if receiving then
				atBall -= basis.LookVector * (smoothStep(age / 0.12) * 0.20)
			end
			best = 1 - smoothStep((age - 0.017) / (if receiving then 0.125 else 0.098))
			foot, point, absorbing = side, atBall, receiving == true
		end
	end
	-- The next stride may start before the previous touch has faded.
	-- A zero-weight old touch must not silence its approach.
	if motion.carrying and motion.nextTouchTime and motion.ballPosition then
		local wait = motion.nextTouchTime - time
		local offset = motion.ballPosition - position
		if wait >= 0 and wait < MotionTune.CarryLead and offset.Magnitude < 2.7 then
			local rolling = motion.ballVelocity or Vector3.zero
			local drag = Constants.Ball.Friction
			local target = motion.ballPosition
				+ rolling * ((1 - math.exp(-drag * wait)) / drag)
				- (motion.velocity or Vector3.zero) * wait
			local lateral = basis.RightVector:Dot(target - position)
			local side = if math.abs(lateral) < 0.18
				then motion.predictedFoot or preferredSide
				else math.sign(lateral)
			local weight = 0.96 * smoothStep(1 - wait / MotionTune.CarryLead)
			if weight > best then
				return weight, side, target, false
			end
		end
	end
	return best, foot, point, absorbing
end

local function reachBall(shoe, ball, strikeDirection, position, basis, side, scale, weight, receiving)
	local offset = (ball - position) / scale
	local heightLimit = if receiving then 1.10 else 0.86
	if offset.Y > heightLimit or offset.Magnitude > 3 or basis.LookVector:Dot(offset) < -0.75 then
		return shoe
	end
	local direction = if strikeDirection
		then Vector3.new(strikeDirection.X, 0, strikeDirection.Z)
		else Vector3.zero
	if direction.Magnitude < 0.1 then
		local toward = Vector3.new(offset.X, 0, offset.Z)
		direction = if toward.Magnitude > 0.1 then toward.Unit else basis.LookVector
	else
		direction = direction.Unit
	end
	local facing = basis.RightVector
	local point = offset - direction * (0.32 + BALL_RADIUS * 0.91 / scale)
	local lateral = facing:Dot(point) * side
	-- The instep can reach across the center line without crossing the support leg.
	point += facing * ((math.clamp(lateral, -0.12, 1.37) - lateral) * side)
	local target = position + Vector3.new(point.X, math.max(SHOE_HEIGHT, offset.Y - 0.10), point.Z)
	return shoe:Lerp(target, weight)
end

@native
function Arena.pose(visual, position, face, speed, time, action, actionTime, motion)
	local scale = visual.scale or 1
	local locomotion = Locomotion.sample(visual, position, face, speed, time, motion)
	local basis, travel = locomotion.basis, locomotion.travel
	local sprint, jockey = locomotion.sprint, locomotion.defense
	local gestureFoot = (motion and motion.actionFoot) or visual.preferredLeg
	local style = (motion and motion.kickStyle) or action
	local gesture, contact = FootballGesture.sample(
		style,
		actionTime or 0,
		motion and motion.actionDuration,
		motion and motion.contactTime,
		gestureFoot,
		motion and motion.kickPower
	)
	gesture, gestureFoot = FootballGesture.transition(
		locomotion,
		action,
		actionTime or 0,
		gestureFoot,
		gesture,
		contact,
		motion and motion.contactTime
	)
	-- Do not pull back a foot already offered to an incoming pass. Meet it on
	-- the instep and guide it through the strike as the ball slows in the trap.
	if motion and motion.oneTouch and motion.ballPosition and (action == "pass" or action == "shoot") then
		local gap = (motion.ballPosition - position).Magnitude
		local cushion = smoothStep((3.0 - gap) / (3.0 - Constants.Ball.ControlRadius))
		contact = math.max(contact, 0.96 * cushion)
	end
	local reach, diving = FootballGesture.keeperReach(action, actionTime or 0, motion and motion.contactTime)
	local gloveBall = if reach > 0
			and motion
			and motion.ballPosition
		then position + (motion.ballPosition - position) / scale
		else nil
	local alert = if motion and motion.keeperReady then motion.keeperAlert or 1 else 0
	local readyTarget = if motion and motion.keeperReady
		then (0.32 + alert * 0.68) * (1 - smoothStep((speed - 2) / 13))
		else 0
	local spring = if gloveBall and action == "saveJump"
		then math.clamp((gloveBall.Y - position.Y - 4.32) * 0.45, 0, 0.54) * reach
		else 0
	local punch = if motion and motion.keeperPunch then reach else 0
	local previousReady = if locomotion.reset then readyTarget else locomotion.ready or 0
	local ready = previousReady + (readyTarget - previousReady) * (1 - math.exp(-locomotion.elapsed * 13))
	locomotion.ready = ready
	ready *= 1 - gesture.brace
	local reaction = (motion and motion.reaction) or RefereeReactions.Neutral
	local prep = ready * (0.6 + alert * 0.4)
	local balance = if ready > 0.01
		then (math.sin((time + visual.idleOffset) * 2.65) * 0.73 + math.sin(time * 1.17) * 0.27)
			* prep
			* (1 - smoothStep(speed / 4))
		else 0
	local lookYaw = if motion and motion.keeperReady then motion.keeperScan or 0 else 0
	if reaction.lookAt then
		local towards = reaction.lookAt - position
		local lateral, ahead = basis.RightVector:Dot(towards), basis.LookVector:Dot(towards)
		if math.abs(lateral) + math.abs(ahead) > 0.1 then
			if math.abs(lateral) < 0.15 and ahead < 0 then
				lateral = reaction.mirror * 0.15
			end
			lookYaw = -math.atan2(lateral, ahead) * reaction.lookWeight
		end
	end
	local previousLook = visual.reactionLookYaw or 0
	if not locomotion.reset and (math.abs(previousLook) > 0.001 or math.abs(lookYaw) > 0.001) then
		lookYaw = previousLook + (lookYaw - previousLook) * (1 - math.exp(-17 * locomotion.elapsed))
	end
	visual.reactionLookYaw = if math.abs(lookYaw) > 0.001 then lookYaw else nil
	local mirror = reaction.mirror or 1
	local scan, nod, signal, exhale = attention(visual, locomotion, motion, action, motion and motion.reaction, time, position)
	local touch, touchSide, touchBall, receiving =
		ballTouchPose(motion, time, position, basis, visual.preferredLeg)
	local brace, raise = math.max(gesture.brace, reaction.brace), gesture.raise
	local touchWeight = touch * (1 - brace)
	local cushion = if receiving then touchWeight else 0
	local sideOfBall = touchSide or visual.preferredLeg
	local support = math.max(gesture.support, touchWeight * 0.72)
	local supportSide = if gesture.support > 0.22 then -gestureFoot else -sideOfBall
	local strike = math.max(contact, gesture.support * 0.84, math.abs(gesture.leg) * 0.45)
	local driving = motion
		and motion.contactTime
		and (action == "pass" or action == "shoot" or action == "tackle" or action == "slide")
	if driving and actionTime and actionTime < motion.contactTime then
		local remaining = motion.contactTime - actionTime
		-- Short passes allow only three simulation steps. Start releasing the
		-- swing foot on the first one, without bringing contact forward.
		strike = math.max(strike, 0.26 * smoothStep(1 - remaining / 0.115))
	end
	local grounded = reaction.ground or 0
	local glide = if action == "slide"
		then smoothStep((actionTime or 0) / 0.105) * (1 - smoothStep(
			((actionTime or 0) - MotionTune.SlideRise) / 0.34
		))
		else 0
	local fall = math.max(grounded, glide)
	local detached = if diving or action == "smother"
		then smoothStep(gesture.brace) * smoothStep(math.abs(gesture.roll) + math.abs(gesture.pitch))
		else 0
	Locomotion.planFeet(
		visual,
		locomotion,
		brace,
		touchSide,
		touchWeight,
		support,
		supportSide,
		math.max(fall, detached),
		gestureFoot,
		strike
	)
	local torso, run, stride, breath = Locomotion.torso(
		visual,
		locomotion,
		RIG_HEIGHT,
		gesture.pitch - cushion * 0.065 + reaction.pitch - prep * 0.145 - exhale * 0.044,
		gesture.rise
			+ spring
			- touchWeight * 0.06
			- cushion * 0.095
			+ reaction.rise
			- prep * 0.225
			- math.abs(balance) * 0.037,
		gesture.roll + balance * 0.031 - cushion * sideOfBall * 0.06 + reaction.roll * mirror,
		gesture.yaw
			+ scan * 0.24
			- cushion * sideOfBall * 0.215
			+ touchWeight * sideOfBall * 0.064
			+ math.clamp(lookYaw * 0.55, -0.56, 0.56),
		gesture.advance + reaction.advance + punch * 0.14,
		brace
	)
	local body = visual.body
	if body then
		torso *= CFrame.Angles(body.lean * (1 - brace), 0, 0)
	end
	local take = SoccerMotion.sample(visual, style, actionTime or 0, motion, gestureFoot)
	local strideSample = Stride.sample(visual, locomotion, action, motion, brace, signal)
	local stop, strength = KeeperCapture.sample(visual, action, actionTime, motion, gestureFoot, reach)
	if strideSample then
		torso = Stride.chest(strideSample, basis, torso, locomotion)
	elseif stop then
		local chest = Pack.chest(stop, basis, torso, strength * (if diving then 0.28 else 0.40))
		torso = CFrame.new(torso.Position) * chest.Rotation
	end
	if take then
		torso = SoccerMotion.torso(take, basis, torso)
	end
	if take or visual.lastStrike then
		torso = SoccerMotion.settle(visual, torso, take, locomotion)
	end
	local pelvis = if strideSample and strideSample.loop then Stride.pelvis(strideSample, basis, torso) else torso
	local pivot = locomotion.pivotFoot
	local shift = Vector3.zero
	if pivot then
		local foot = visual.feet[pivot]
		local side = if pivot == 1 then -1 else 1
		shift = AthletePose.supportShift(pelvis, foot.facing, side, foot.target + UP * SHOE_HEIGHT)
	end
	local drift = Locomotion.shift(locomotion, shift)
	torso += drift
	pelvis += drift
	local neededDrop = 0
	for index = 1, 2 do
		local side = if index == 1 then -1 else 1
		local foot = visual.feet[index]
		local kicking = side == gestureFoot and gesture.support > 0.22
		if foot.planted ~= false and foot.lift < 0.015 and not kicking and brace < 0.91 then
			local drop = AthletePose.supportDrop(pelvis, foot.facing, side, foot.target + UP * SHOE_HEIGHT)
			neededDrop = math.max(neededDrop, drop)
		elseif not kicking and brace < 0.85 and foot.lift < 0.14 and foot.phase and foot.phase > 0.83 then
			local load = AthletePose.supportDrop(pelvis, foot.facing, side, foot.target + UP * SHOE_HEIGHT)
			neededDrop = math.max(neededDrop, math.min(0.23, load) * smoothStep((foot.phase - 0.83) / 0.16))
		end
	end
	local hipDrop = UP * Locomotion.drop(locomotion, neededDrop)
	torso -= hipDrop
	pelvis -= hipDrop
	if gloveBall then
		local side = if diving or action == "keeperThrow" then gestureFoot else 0
		local shoulder = torso * Vector3.new(side * AthletePose.ShoulderX, AthletePose.ShoulderY, -0.015)
		local offset = gloveBall - shoulder
		local distance = offset.Magnitude
		local freeReach = (AthletePose.UpperArm + AthletePose.LowerArm) * 0.8
		if distance > freeReach then
			local shiftToBall = offset.Unit * math.min(1.05, distance - freeReach) * reach
			torso += Vector3.new(shiftToBall.X, math.max(0.82 - torso.Position.Y, shiftToBall.Y), shiftToBall.Z)
		end
	end
	local armSwing = stride
		* (0.29 + locomotion.run * 0.25 + sprint * 0.28)
		* (1 - jockey * 0.53 - locomotion.backward * 0.22)
	local armSpread = 0.118
		+ raise * 0.28
		+ gesture.spread
		+ jockey * 0.28
		+ math.abs(locomotion.lean) * 0.13
		+ reaction.spread
		+ prep * 0.285
		+ locomotion.shuffle * 0.075 * (1 - brace)
		+ touchWeight * 0.085
		+ balance * 0.024
	visual.frames[1] = torso
	visual.frames[6] = CFrame.new(position.X, 0.023, position.Z)
		* basis.Rotation
		* CFrame.Angles(0, 0, math.pi / 2)
	visual.frames[15] = torso
		* CFrame.new(0, 0.64, 0)
		* CFrame.Angles(
			-run * (0.04 + sprint * 0.09)
				+ nod
				- gesture.pitch * 0.32
				- cushion * 0.17
				+ reaction.headPitch
				+ gesture.headPitch,
			gesture.headYaw
				+ scan * 0.78
				- 0.12 * stride
				+ breath * (0.054 + 0.048 * math.sin(time * 0.73 + visual.idleOffset))
				- locomotion.lean * 0.1
				- cushion * sideOfBall * 0.14
				+ reaction.headYaw * mirror
				+ math.clamp(lookYaw * 0.61, -0.79, 0.79),
			-gesture.roll * 0.22 + reaction.headRoll * mirror
		)
		* AthletePose.HeadOffset
	if take then
		visual.frames[15] = SoccerMotion.head(take, basis, torso, visual.frames[15])
	elseif strideSample or stop then
		visual.frames[15] = Pack.head(strideSample or stop, basis, torso, visual.frames[15],
			(if stop then strength * 0.35 else strideSample.weight * (if strideSample.loop then 0.88 else 0.35)))
	end
	if not (strideSample and strideSample.loop) then
		pelvis = torso
	end
	local footfall
	for index = 1, 2 do
		local side = if index == 1 then -1 else 1
		local preferred = side == gestureFoot
		local calling = if side == -visual.preferredLeg then signal * (1 - brace) else 0
		local counter = if not preferred and (action == "shoot" or action == "pass")
			then math.clamp(gesture.support * (if action == "shoot" then 0.31 else 0.145), 0, 0.34)
			else 0
		local tap = if touchSide == side then touchWeight else 0
		local kick = if preferred then gesture.leg else gesture.trailing
		local loading = side == mirror
		kick += if loading then (reaction.extension or 0) else -(reaction.tuck or 0)
		local foot = visual.feet[index]
		local shoe = foot.target
		local elevation = SHOE_HEIGHT + foot.lift + math.max(0, gesture.rise) * 0.75 + spring
		elevation += (if preferred then gesture.lift else gesture.trailingLift) + tap * (if receiving
			then 0.11
			else 0.075)
		shoe += travel * (tap * (if receiving then 0.07 else 0.22)) + basis.LookVector * kick + UP * elevation
		if grounded > 0 then
			shoe += basis.RightVector * (mirror * grounded * (if loading then 0.30 else 0.07)) + UP * (grounded * (if loading
				then 0.115
				else 0.02))
		end
		if diving then
			local extension = math.abs(gesture.roll)
			shoe -= basis.RightVector * (gestureFoot * extension * (if preferred then 0.44 else 0.68))
			shoe += UP * (extension * (if preferred then 0.115 else 0.34))
		end
		if preferred then
			shoe += basis.RightVector * (side * gesture.across)
		end
		if strideSample then
			if strideSample.loop then
				shoe = Stride.step(strideSample, side, basis, pelvis, shoe, foot, locomotion, tap)
			else
				local release = math.sin(math.pi * math.clamp((foot.phase - locomotion.support) / (1 - locomotion.support), 0, 1))
				shoe = Stride.swing(strideSample, side, basis, torso, shoe, foot, release * strideSample.weight * 0.68 * (1 - tap))
			end
		elseif stop and (diving or action == "saveJump") then
			shoe = Stride.swing(stop, side, basis, torso, shoe, foot, strength * 0.35)
		end
		if preferred and take then
			shoe = SoccerMotion.shoe(take, basis, torso, side, shoe, contact)
		elseif take and take.setPiece then
			shoe = SoccerMotion.support(take, basis, torso, side, shoe, position, scale, motion.ballPosition, foot)
		end
		if preferred and motion and motion.ballPosition and contact > 0 then
			-- After release, the contact is a historical point in world space.
			-- Unwind the plant in the runner's frame instead of pulling the boot
			-- back towards that point as the hips travel past it.
			local target = motion.ballPosition
			if (action == "shoot" or action == "pass") and motion.contactTime then
				local elapsed = math.max(0, (actionTime or 0) - motion.contactTime)
				local drive = smoothStep(elapsed / 0.065)
				target += (motion.velocity or Vector3.zero) * elapsed
				target += (basis.LookVector * 0.22 + UP * 0.17) * (drive * scale * (if action == "shoot" then 1 else 0.55))
			end
			if take and (take.id == 10 or take.id == 11) then
				local elapsed = math.max(0, actionTime - motion.contactTime)
				local drive = smoothStep(elapsed / 0.048)
				local depth = if take.id == 11 then -0.027 else 0
				target += (basis.LookVector * (depth + drive * 0.25) + UP * (drive * 0.14)) * scale
			end
			shoe = reachBall(
				shoe,
				target,
				motion.actionDirection,
				position,
				basis,
				side,
				scale,
				contact,
				false
			)
		elseif touchBall and tap > 0 then
			if motion and motion.retreat and motion.ballPosition and not receiving then
				shoe = Stride.roll(shoe,basis,side,position,scale,motion,tap)
			else
				shoe = reachBall(shoe, touchBall, nil, position, basis, side, scale, tap, receiving)
			end
		end
		-- Preserve clearance on the last approach. The captured instep may be
		-- ahead of a close-controlled ball before the authoritative release.
		if preferred and take and take.id ~= 7 and motion and motion.ballPosition then
			local remaining = motion.contactTime - actionTime
			if remaining > 1e-5 and remaining < 0.11 then
				local target = (motion.ballPosition - position) / scale + position
				local delta = target - shoe
				local room = 0.32 + BALL_RADIUS / scale + math.min(0.29, remaining * (if take.id == 8 then 3.8 else 6))
				if math.abs(delta:Dot(basis.RightVector)) < 0.52 and math.abs(delta.Y) < 0.56 then
					shoe -= basis.LookVector * math.clamp(room - delta:Dot(basis.LookVector), 0, 0.52)
				end
			end
		end
		-- Keep the swing continuous when a running gait is interrupted mid-step.
		-- Release the previous swing relative to the hips, never slow the root or
		-- miss an actual impact. A load-bearing sole stays in world space.
		shoe = SoccerMotion.release(foot, take, preferred, time, position, shoe, locomotion.reset, math.max(tap, contact))
		local reaching = math.max(tap, if preferred then strike else 0)
		local peakContact = math.max(if preferred then contact else 0, tap)
		local localBoot = shoe - position
		-- Only limit the airborne recovery, after the contact marker.
		-- Do not apply a second filter to a locked foot or to the ball.
		local recovering = foot.recoverUntil and time < foot.recoverUntil and not action and not locomotion.reset
		if
			not foot.planted
			and foot.lastOffset
			and locomotion.elapsed > 0
			and (recovering or reaching > 0 or foot.guided or touchWeight > 0.02 or strike > 0.02 or diving or locomotion.shuffle > 0.35 or locomotion.backward > 0.35)
			and fall < 0.7
		then
			local delta = localBoot - foot.lastOffset
			local distance = delta.Magnitude
			local permitted = (
				if recovering and reaching == 0 then math.max(19, locomotion.pace * 1.18)
				elseif reaching > 0 then 20
					elseif diving then 24
					elseif locomotion.shuffle > 0.35 or locomotion.backward > 0.35 then 22
					else 17
			) * locomotion.elapsed
			if distance > permitted then
				local alpha = math.max(permitted / distance, smoothStep((peakContact - 0.60) / 0.38))
				localBoot = foot.lastOffset:Lerp(localBoot, alpha)
				shoe = position + localBoot
				reaching = math.max(reaching, 0.01)
			end
		end
		foot.lastOffset, foot.guided = localBoot, reaching > 0
		if diving and gesture.rise > -0.75 then
			-- Let trailing boots follow the airborne pelvis. If the leg would
			-- be fully extended, lift the ankle instead of snapping it under the hip.
			local hip = torso * Vector3.new(side * AthletePose.HipX, AthletePose.HipY, 0)
			local gap = shoe - hip
			local span = AthletePose.UpperLeg + AthletePose.LowerLeg - 0.08
			local drop = math.sqrt(math.max(0.20, span * span - gap.X * gap.X - gap.Z * gap.Z))
			local raiseBoot = math.max(0, hip.Y - drop - 0.1 - shoe.Y)
			shoe += UP * raiseBoot * smoothStep((gesture.rise + 0.75) / 0.69)
		end
		if not foot.planted and not diving and fall < 0.01 and strike < 0.01 and tap < 0.01 and brace < 0.35 then
			local gap = basis.RightVector:Dot(shoe - position) * side
			if gap < 0.105 then
				shoe += basis.RightVector * side * (0.105 - gap)
			end
		end
		local ankle = if preferred then gesture.ankle else 0
		local instep = if action == "pass" and preferred
			then gesture.brace * (if style == "through" then 0.13 else 0.31)
			else 0
		local toe = -0.09 + instep + tap * (if receiving then 0.22 else 0.055)
		local tilt = foot.tilt * (1 - math.max(tap, gesture.brace)) + ankle
		local kneeGuide
		if preferred and take then
			tilt, toe, kneeGuide = SoccerMotion.boot(take, basis, side, tilt, toe, contact)
		elseif strideSample and strideSample.loop then
			tilt, toe, kneeGuide = Stride.boot(strideSample, basis, side, tilt, toe, foot, tap)
		end
		visual.frames[index + 3], visual.frames[index + 6], visual.frames[index + 8] = AthletePose.leg(
			pelvis, basis, side, shoe, tilt, toe, foot.facing, body, kneeGuide
		)
		local elbowFlex = math.clamp(
			0.22
				+ run * (0.22 + locomotion.run * 0.28 + sprint * 0.48)
				+ side * armSwing * 0.24
				+ jockey * 0.22
				+ reaction.flex
				+ gesture.flex
				+ (if side == 1 then gesture.rightFlex else 0)
				- raise * 0.21
				+ prep * 0.285
				+ calling * 0.34
				- counter * 0.4
				+ balance * side * 0.055
				- punch * 0.11,
			0.11,
			1.27
		)
		local previousUpper, previousLower = visual.frames[index + 1], visual.frames[index + 10]
		visual.frames[index + 1], visual.frames[index + 10], visual.frames[index + 12] = AthletePose.arm(
			torso,
			side,
			side * (armSwing - gesture.arm * gestureFoot)
				- run * (0.08 + 0.16 * sprint) * (1 - brace)
				+ raise * 1.65
				+ (if side == 1 then gesture.rightArm else gesture.leftArm)
				+ breath * 0.053
				+ calling * 0.83
				- counter * 0.31
				+ prep * 0.37
				+ side * locomotion.sideways * 0.065 * ready
				- side * balance * 0.056
				- jockey * 0.14
				+ (if side == mirror then reaction.arm else reaction.counterArm),
			armSpread + (if body then body.stance else 0) + counter + calling * 1.12,
			elbowFlex
		)
		if take then
			local f = visual.frames
			f[index + 1], f[index + 10], f[index + 12] =
				SoccerMotion.arm(take, basis, side, f[index + 1], f[index + 10], f[index + 12],
					previousUpper, previousLower, if locomotion.reset then 0 else locomotion.elapsed)
		elseif strideSample or stop then
			local f = visual.frames
			f[index + 1], f[index + 10], f[index + 12] = Pack.upper(strideSample or stop, basis, torso, side,
				f[index + 1], f[index + 10], f[index + 12], if stop then strength else strideSample.weight)
		end
		local throwTail = if action == "throw" and motion and motion.contactTime
			then (actionTime or 0) - motion.contactTime
			else -1
		if motion and ((motion.heldBall and (motion.holdWeight or 0) > 0.01)
			or (throwTail >= -0.00001 and throwTail < 0.096 and motion.ballPosition)) then
			local heldBall = position + ((motion.heldBall or motion.ballPosition) - position) / scale
			local weight = motion.holdWeight or 1
			if not motion.heldBall then
				-- Hands continue through the release plane, never chase the airborne ball.
				local u = math.max(0, throwTail) / 0.096
				heldBall += basis.LookVector * (0.25 * u) - UP * (0.28 * u)
				weight = 1 - smoothStep(u)
			end
			if action == "keeperThrow" and not preferred then
				weight *= 1 - 0.94 * smoothStep((actionTime or 0) / 0.18)
			end
			if action == "keeperPunt" then
				weight *= 1 - smoothStep(((actionTime or 0) - 0.165) / 0.13)
			end
			visual.frames[index + 1], visual.frames[index + 10], visual.frames[index + 12] = AthletePose.holdBall(
				torso,
				side,
				heldBall,
				basis.RightVector,
				BALL_RADIUS / scale,
				weight,
				visual.frames[index + 1],
				visual.frames[index + 10],
				visual.frames[index + 12],
				body,
				visual.palmPad,
				action == "throw"
			)
		elseif gloveBall and (not (diving or action == "keeperThrow") or preferred) then
			visual.frames[index + 1], visual.frames[index + 10], visual.frames[index + 12] = AthletePose.holdBall(
				torso,
				side,
				gloveBall,
				basis.RightVector,
				BALL_RADIUS / scale,
				reach,
				visual.frames[index + 1],
				visual.frames[index + 10],
				visual.frames[index + 12],
				body,
				visual.palmPad
			)
		end
		if motion and motion.reaction and not gloveBall and not motion.heldBall then
			local grip, weight =
				handGoal(reaction, side, torso, visual.frames[15], visual.frames[index + 3], position, scale)
			if grip and weight and weight > 0.001 then
				visual.frames[index + 1], visual.frames[index + 10], visual.frames[index + 12] =
					AthletePose.reachHand(
						torso,
						side,
						grip,
						weight,
						visual.frames[index + 1],
						visual.frames[index + 10],
						visual.frames[index + 12]
					)
			end
		end
		-- Load the lower palm, then release it as the knees come under the hips.
		local palm = if not loading then reaction.braceHand or 0 else 0
		if action == "slide" and side == -gestureFoot then
			palm = smoothStep((glide - 0.22) / 0.75)
		end
		if diving and preferred and not (motion and motion.heldBall) then
			palm = smoothStep((math.abs(gesture.roll) - 0.55) / 0.65)
				* (1 - reach)
				* smoothStep((-gesture.rise - 0.45) / 0.98)
		end
		if palm > 0.01 then
			local pt = torso.Position + basis.RightVector * (side * 0.78) + basis.LookVector * 0.41
			visual.frames[index + 1], visual.frames[index + 10], visual.frames[index + 12] = AthletePose.reachHand(
				torso,
				side,
				Vector3.new(pt.X, position.Y + 0.12, pt.Z),
				palm,
				visual.frames[index + 1],
				visual.frames[index + 10],
				visual.frames[index + 12]
			)
		end
		if foot.landing and not foot.planted then
			foot.landing = false
		end
		if foot.landing and speed > 1.8 and brace < 0.36 and tap < 0.21 and motion and motion.footfalls then
			footfall = side
		end
	end

	if reaction.soccerScene then
		SoccerScene.apply(visual, position, basis, reaction, body)
		torso = visual.frames[1]
	end
	if motion and motion.adjustArms then
		motion.adjustArms(visual)
	end
	if body then
		local f = visual.frames
		for i = 1, 2 do
			f[i + 1], f[i + 10], f[i + 12] =
				AthletePose.fitArm(body, torso, if i == 1 then -1 else 1, f[i + 1], f[i + 10], f[i + 12])
		end
	end
	if scale ~= 1 then
		for i, frame in visual.frames do
			visual.frames[i] = AthletePose.scaleFrame(frame, position, scale)
		end
	end
	if motion and motion.wallLift and motion.wallLift > 0 then
		local jumpOffset = UP * motion.wallLift
		for i, frame in visual.frames do
			if i ~= 6 then
				visual.frames[i] = frame + jumpOffset
			end
		end
	end
	if not (motion and motion.stream) then
		FootballerSkeleton.move(visual)
	end
	local preparingStrike = (action == "shoot" or action == "pass" or action == "keeperPunt" or (take and take.setPiece))
		and motion
		and motion.contactTime
		and (actionTime or 0) + 0.00001 < motion.contactTime
	local effort = speed > 14.5 or action == "tackle" or action == "slide" or reach > 0.3 or contact > 0.6
	local mood = reaction.mood
		or (motion and motion.mood)
		or (
			if action == "celebrate"
				then "satisfied"
				elseif preparingStrike then "windup"
				elseif effort then "effort"
				else "focus"
		)
	if visual.expression ~= mood then
		visual.expression = mood
		FootballerFace.expression(visual.head, mood)
	end
	if action == "slide" and motion and motion.footfalls and actionTime >= 0.105 and actionTime <= 0.46 then
		if not visual.inSlide then
			visual.inSlide = true
			local shoe = visual.frames[if gestureFoot == -1 then 9 else 10]
			visual.model:SetAttribute("SlideOrigin", shoe.Position)
			visual.model:SetAttribute("SlideDirection", travel)
			visual.slideId = (visual.slideId or 0) + 1
			visual.model:SetAttribute("SlideSequence", visual.slideId)
		end
	else
		visual.inSlide = nil
	end
	if footfall then
		visual.footfall += 1
		visual.model:SetAttribute("FootfallSide", footfall)
		visual.model:SetAttribute(
			"FootfallStrength",
			math.clamp(0.13 + speed * 0.025 + locomotion.brake * 0.29, 0, 1)
		)
		visual.model:SetAttribute("FootfallSequence", visual.footfall)
	end
end

return Arena
