local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Replay = require(script.Parent.Replay)
local Constants = require(ReplicatedStorage:WaitForChild("PleinAxe"):WaitForChild("Constants"))
local Field = Constants.Field

local Camera = {}
Camera.__index = Camera

local views = {
	{ height = 68, distance = 76, field = 41, offset = 0 },
	{ height = 102, distance = 72, field = 48, offset = 0 },
	{ height = 64, distance = 72, field = 44, offset = -28 },
}
local movingPhases = { Playing = true, Shootout = true, Goal = true }
local BALL_SAMPLE_INTERVAL = 1 / 20
local BALL_JUMP_DISTANCE = 23
local BALL_SPEED_LIMIT = 140
local TV_PAN_SPEED = 120
local PRESENTATION_WALK_END = 2.12
local PRESENTATION_BLEND_START = 1.63
local PRESENTATION_PREDICTION = 0.12
local FREE_KICK_FLIGHT = 0.72
local PENALTY_FLIGHT = 0.84

local function blendRate(speed: number, dt: number): number
	return 1 - math.exp(-speed * dt)
end

function Camera.new()
	return setmetatable({
		view = 1,
		zoom = 1,
		height = 0,
		elapsed = 0,
		target = nil,
		eye = nil,
		field = 46,
		lastBall = nil,
		smoothedBall = nil,
		ballSampleTime = 0,
		observedVelocity = Vector3.zero,
		velocity = Vector3.zero,
		focusOffset = Vector3.zero,
		focusSpread = 0,
		arena = nil,
		ball = nil,
		footballers = nil,
		replay = Replay.new(),
		replayEnabled = true,
		replaying = false,
	}, Camera)
end

function Camera:refreshArena()
	if self.arena and self.arena.Parent == workspace then
		return
	end
	self.arena = workspace:FindFirstChild("PleinAxeArena")
	self.ball = self.arena and self.arena:FindFirstChild("Ball")
	self.footballers = self.arena and self.arena:FindFirstChild("Footballers")
	self:trackBall(nil, 0, false)
end

function Camera:getBall()
	self:refreshArena()
	if self.arena and (not self.ball or not self.ball.Parent) then
		self.ball = self.arena:FindFirstChild("Ball")
	end
	return self.ball
end

function Camera:getFootballers()
	self:refreshArena()
	if self.arena and (not self.footballers or not self.footballers.Parent) then
		self.footballers = self.arena:FindFirstChild("Footballers")
	end
	return self.footballers
end

function Camera:getModel(id)
	local footballers = self:getFootballers()
	return footballers and id and footballers:FindFirstChild(id)
end

function Camera:decisionFocus(decision)
	local point = decision.point
	local officials = self.arena and self.arena:FindFirstChild("Officiels")
	if decision.kind == "Offside" then
		local official = officials
			and officials:FindFirstChild(if decision.assistantSide == 1 then "Assistant bas" else "Assistant haut")
		local actor = official and official.PrimaryPart
		if actor then
			local signal = math.clamp((0.79 - decision.age) / 0.27, 0, 1)
			point = point:Lerp(actor.Position, 0.84 * signal)
		end
	elseif officials then
		local referee = officials:FindFirstChild("Arbitre")
		local actor = referee and referee.PrimaryPart
		if actor then
			local offset = actor.Position - point
			point += offset * math.min(0.39, 12 / math.max(1, offset.Magnitude))
		end
	end
	return Vector3.new(point.X, 2.7, point.Z)
end

function Camera:preparationFocus(restart, preparation)
	local point = preparation.point
	local model = self:getModel(restart.takerId)
	local player = model and model.PrimaryPart
	if player then
		local subject = player.Position
		local ball = self.ball
		if ball and (ball.Position - subject).Magnitude < 12 then
			subject = subject:Lerp(ball.Position, 0.30)
		end
		local progress = if preparation.stage == "Recover"
			then 0.10
			elseif preparation.stage == "Approach" then 0.24
			else 0.48
		point = subject:Lerp(point, progress)
	end
	return Vector3.new(point.X, 2.2, point.Z)
end

function Camera:frameDecision(decision, state, dt, preparation)
	local target = self.target
	local eye = self.eye
	local fov = self.field
	-- Before the restart is playable, the view can move without rotating the controls.
	local waiting = state
		and state.restart
		and not state.restart.ready
		and state.phase ~= "Paused"
		and not GuiService.ReducedMotionEnabled
	if not waiting then
		self.decisionWeight, self.decisionPoint, self.decisionZoom = nil, nil, nil
		return eye, target, fov
	end
	local ageWeight = 0
	local targetZoom = 0
	if decision and decision.kind ~= "Advantage" and typeof(decision.point) == "Vector3" then
		self.decisionPoint = self:decisionFocus(decision)
		ageWeight = math.clamp((decision.duration - decision.age) / 0.27, 0, 1)
		targetZoom = 0.65
	elseif preparation and typeof(preparation.point) == "Vector3" then
		local focus = self:preparationFocus(state.restart, preparation)
		if self.decisionPoint and (focus - self.decisionPoint).Magnitude < 18 then
			self.decisionPoint = self.decisionPoint:Lerp(focus, blendRate(12, dt))
		else
			self.decisionPoint = focus
		end
		ageWeight = math.clamp((preparation.duration - preparation.elapsed - 0.06) / 0.38, 0, 1)
		targetZoom = if state.restart.kind == "Corner" or state.restart.kind == "Touch" then 0.71 else 0.61
	end
	local previous = self.decisionWeight or 0
	self.decisionWeight = previous
		+ (ageWeight - previous) * blendRate(if ageWeight > previous then 11 else 17, dt)
	local zoom = self.decisionZoom or 0
	self.decisionZoom = zoom + (targetZoom - zoom) * blendRate(12, dt)
	local weight = self.decisionWeight
	if self.decisionPoint and weight > 0.01 then
		local focused = target:Lerp(self.decisionPoint, weight)
		return focused + (eye - target) * (1 - self.decisionZoom * weight), focused, fov - 3 * weight
	end
	return eye, target, fov
end

function Camera:trackBall(position: Vector3?, dt: number, moving: boolean, discontinuity: boolean?): Vector3?
	local previous = self.lastBall
	if not position or not previous or discontinuity or (position - previous).Magnitude > BALL_JUMP_DISTANCE then
		self.lastBall, self.smoothedBall = position, position
		self.observedVelocity, self.velocity, self.ballSampleTime = Vector3.zero, Vector3.zero, 0
		return position
	end

	self.ballSampleTime += dt
	if not moving then
		self.lastBall, self.observedVelocity, self.ballSampleTime = position, Vector3.zero, 0
	elseif self.ballSampleTime >= BALL_SAMPLE_INTERVAL then
		local observed = (position - previous) / self.ballSampleTime
		self.observedVelocity = if observed.Magnitude > BALL_SPEED_LIMIT
			then observed.Unit * BALL_SPEED_LIMIT
			else observed
		self.lastBall, self.ballSampleTime = position, 0
	end
	self.velocity = self.velocity:Lerp(self.observedVelocity, blendRate(if moving then 9 else 14, dt))
	self.smoothedBall = self.smoothedBall:Lerp(position, blendRate(if moving then 16 else 22, dt))
	return self.smoothedBall
end

function Camera:trackPresentation(observed: number?, phase: string, dt: number): number?
	if phase == "Paused" then
		return self.presentation
	end
	if phase ~= "Kickoff" or type(observed) ~= "number" then
		self.presentation, self.observedPresentation = nil, nil
		return nil
	end
	if not self.presentation or observed < self.observedPresentation - 0.16 then
		self.presentation = observed
	else
		local drift = self.presentation - observed
		local pace = math.clamp(1 - drift * 3, 0.76, 1.34)
		local predicted = math.min(self.presentation + dt * pace, observed + PRESENTATION_PREDICTION)
		self.presentation = math.max(self.presentation, predicted)
	end
	self.observedPresentation = observed
	return self.presentation
end

local function cinematic(elapsed)
	local pan = math.sin(elapsed / 16)
	local lift = math.sin(elapsed / 21 + 0.8)
	local eye = Vector3.new(-69 + pan * 29, 42 + lift * 9, 61 - 8 * pan)
	local target = Vector3.new(12 + pan * 13, 4.3 + lift * 1.8, -14)
	return eye, target, 56
end

local function replayView(ball: Vector3, goalSide: number, lateral: number, aspect: number, angle: string?)
	local target = Vector3.new(math.clamp(ball.X, -Field.HalfLength, Field.HalfLength), 1.9, ball.Z * 0.78)
	local width = 29 * math.clamp(1.48 / math.max(aspect, 0.7), 1, 1.35)
	local near = angle == "touchline"
	local eye = target
		+ Vector3.new(-goalSide * (if near then 12 else 19), if near then 13 else 25, lateral * width)
	return eye, target, if near then 35 else 40
end

local function presentationView(presentation, broadcastEye, broadcastTarget, broadcastFov)
	local walk = math.min(presentation, PRESENTATION_WALK_END)
	local target = Vector3.new(0, 2.7, -76 + walk * 6.9)
	local eye = target + Vector3.new(-15 + walk * 2.4, 9.3 + walk * 1.3, 22)
	local blendEnd = math.max(PRESENTATION_WALK_END + 0.1, Constants.Match.PresentationTime - 0.33)
	local progress =
		math.clamp((presentation - PRESENTATION_BLEND_START) / (blendEnd - PRESENTATION_BLEND_START), 0, 1)
	local blend = progress * progress * (3 - 2 * progress)
	return eye:Lerp(broadcastEye, blend), target:Lerp(broadcastTarget, blend), 48 + (broadcastFov - 48) * blend
end

function Camera:followPlayer(ball: Vector3, player: Vector3?, dt: number, academy: boolean, discontinuity: boolean)
	local offset, spread = Vector3.zero, 0
	if player then
		local difference = Vector3.new(player.X - ball.X, 0, player.Z - ball.Z)
		spread = difference.Magnitude
		local influence = if academy
			then math.clamp(0.42 - spread * 0.004, 0.18, 0.42)
			else math.clamp(0.25 - spread * 0.003, 0.075, 0.25)
		offset = difference * influence
	end
	if discontinuity then
		self.focusOffset, self.focusSpread = offset, spread
	else
		local rate = blendRate(7, dt)
		self.focusOffset = self.focusOffset:Lerp(offset, rate)
		self.focusSpread += (spread - self.focusSpread) * rate
	end
	return self.focusOffset, self.focusSpread
end

function Camera:broadcast(ball: Vector3, focusOffset: Vector3, spread: number, aspect: number, academy: boolean)
	local velocity = self.velocity
	local anchor = ball
		+ focusOffset
		+ Vector3.new(math.clamp(velocity.X * 0.19, -10, 10), 0, math.clamp(velocity.Z * 0.16, -7, 7))
	local target = Vector3.new(
		math.clamp(anchor.X, -Field.HalfLength + 13, Field.HalfLength - 13),
		if academy then 2.2 else 1.55 + math.clamp(anchor.Y * 0.13, 0, 1.6),
		math.clamp(anchor.Z * (if academy then 0.87 else 0.70), -Field.HalfWidth + 26, Field.HalfWidth - 26)
	)
	local view = views[self.view] or views[1]
	local verticalFactor = math.clamp(1.57 / math.max(aspect, 0.7), 1, 1.49)
	local follow = math.clamp(spread * 0.09, 0, 8)
	local zoom = (self.zoom or 1) * verticalFactor * (if academy then 0.72 else 1)
	local height = math.clamp(view.height + (self.height or 0), 43, 124)
	local eye = target + Vector3.new(view.offset * zoom, (height + follow) * zoom, (view.distance + follow) * zoom)
	local fov = view.field + math.clamp(Vector3.new(velocity.X, 0, velocity.Z).Magnitude * 0.036, 0, 3.2)
	return eye, target, fov
end

local function television(ball, selected, focusOffset, spread, velocity, aspect, zoom, height)
	local anchor = ball + focusOffset
	local lead = math.clamp(velocity.X * 0.24, -15, 15)
	local target = Vector3.new(
		math.clamp(anchor.X + lead, -Field.HalfLength + 16, Field.HalfLength - 16),
		1.8 + math.clamp(ball.Y * 0.10, 0, 1.4),
		22 + math.clamp((anchor.Z + velocity.Z * 0.10) * 0.17, -10, 10)
	)
	local scale = zoom * math.clamp(1.50 / math.max(aspect, 0.65), 1, 1.52)
	local follow = math.clamp((spread - 12) * 0.10, 0, 6)
	local eye = target + Vector3.new(0, (81 + height + follow) * scale, (98 + follow) * scale)
	local fov = 46 + math.clamp(math.abs(velocity.X) * 0.018, 0, 2)

	-- Leave room for the visible play when the ball and selected player separate.
	local view = CFrame.lookAt(eye, target)
	local slope = math.tan(math.rad(fov * 0.5))
	local horizontal = slope * math.max(0.55, aspect) * 0.82
	local function roomFor(point)
		local localPoint = view:PointToObjectSpace(point)
		local vertical = slope * (if localPoint.Y > 0 then 0.84 else 0.70)
		return math.max(math.abs(localPoint.X) / horizontal, math.abs(localPoint.Y) / vertical) + localPoint.Z
	end
	local backing = roomFor(ball)
	if selected and (selected - ball).Magnitude <= 54 then
		backing = math.max(backing, roomFor(selected))
	end
	return eye - view.LookVector * math.clamp(backing, 0, 29), target, fov
end

function Camera:playerView(playerPosition: Vector3, ballPosition: Vector3, aspect: number)
	local offset = Vector3.new(ballPosition.X - playerPosition.X, 0, ballPosition.Z - playerPosition.Z)
	if offset.Magnitude > 38 then
		offset = offset.Unit * 38
	end
	local target = Vector3.new(playerPosition.X, 1.65, playerPosition.Z) + offset * 0.34
	local scale = self.zoom * math.clamp(1.48 / math.max(aspect, 0.65), 1, 1.66)
	local view = views[self.view] or views[1]
	local eye = target + Vector3.new(view.offset, view.height * 0.78 + self.height, view.distance * 0.85) * scale
	return eye, target, 45
end

local function fitAcademy(eye, target, fov, ball, zone, aspect, strength)
	local view = CFrame.lookAt(eye, target)
	local slope = math.tan(math.rad(fov * 0.5))
	-- Keep the ball and exercise marker between the guide and the bottom controls.
	local top, bottom = slope * 0.22, -slope * 0.62
	local lower, upper, backing = -math.huge, math.huge, 0
	for _, point in { ball, zone } do
		local p = view:PointToObjectSpace(point)
		local depth = -p.Z
		lower = math.max(lower, p.Y - top * depth)
		upper = math.min(upper, p.Y - bottom * depth)
		backing = math.max(backing, math.abs(p.X) / (slope * math.max(0.7, aspect) * 0.88) - depth)
	end
	backing = math.max(backing, (lower - upper) / (top - bottom) + 0.001)
	local shift = math.max(lower - top * backing, math.min(0, upper - bottom * backing))
	local offset = (view.UpVector * shift - view.LookVector * backing) * strength
	return eye + offset, target + offset
end

local function restartView(eye, target, fov, ball, goal, aspect)
	local view = CFrame.lookAt(eye, target)
	local slope = math.tan(math.rad(fov * 0.5))
	local sideLimit = slope * math.max(0.55, aspect) * 0.89
	local function roomFor(point)
		local localPoint = view:PointToObjectSpace(point)
		local heightLimit = slope * (if localPoint.Y > 0 then 0.83 else 0.66)
		return math.max(math.abs(localPoint.X) / sideLimit, math.abs(localPoint.Y) / heightLimit) + localPoint.Z
	end
	local post = Vector3.zAxis * Field.GoalHalfWidth + Vector3.yAxis * Field.GoalHeight
	local backing = math.max(roomFor(ball), roomFor(goal + post), roomFor(goal + post * Vector3.new(1, 1, -1)))
	return eye - view.LookVector * math.clamp(backing, 0, 27), target, fov
end

local function setPieceContext(state, ball)
	if not state or state.phase == "Menu" or state.phase == "Fulltime" then
		return nil
	end
	local shootout = state.shootout
	if shootout and (shootout.stage == "Aim" or shootout.stage == "Flight") then
		return {
			key = "Shootout" .. shootout.side,
			penalty = true,
			defending = shootout.side == "A",
			forward = shootout.facing or Vector3.xAxis,
			runup = shootout.runup,
			flying = shootout.stage == "Flight",
		}
	end
	local restart = state.restart
	if restart and restart.ready and (restart.kind == "FreeKick" or restart.kind == "Penalty") then
		local penalty = restart.kind == "Penalty"
		local aim = restart.aim
		if not penalty and (not restart.canTake or not aim) then
			return nil
		end
		return {
			key = restart.id,
			penalty = penalty,
			defending = restart.side == "A",
			taker = restart.takerId,
			forward = aim and aim.facing or Vector3.xAxis * (if ball.X >= 0 then 1 else -1),
			runup = aim and (aim.runup or aim.windup),
		}
	end
	return nil
end

function Camera:setPieceView(state, ball: Vector3, aspect: number)
	local phase = state and state.phase
	local nextPiece = setPieceContext(state, ball)
	local piece = self.setPiece
	if nextPiece then
		if not piece or piece.key ~= nextPiece.key then
			nextPiece.spot = Vector3.new(ball.X, ball.Y, ball.Z)
			piece = nextPiece
		else
			piece.runup = piece.runup or nextPiece.runup
		end
		if nextPiece.flying then
			piece.flightAt = piece.flightAt or self.elapsed
		end
		self.setPiece = piece
	elseif piece and not (state and state.restart) and (phase == "Playing" or phase == "Goal") then
		if piece.runup or (state and state.kickCue) then
			piece.flightAt = piece.flightAt or self.elapsed
		end
	elseif phase ~= "Paused" and not (state and state.shootout and state.shootout.stage == "Result") then
		self.setPiece = nil
		return nil
	elseif piece and phase ~= "Paused" then
		piece.flightAt = piece.flightAt or self.elapsed
	end
	if not piece then
		return nil
	end
	local flight = piece.flightAt and self.elapsed - piece.flightAt
	if
		(flight and not nextPiece and flight > (if piece.penalty then PENALTY_FLIGHT else FREE_KICK_FLIGHT))
		or (flight and not nextPiece and GuiService.ReducedMotionEnabled)
		or (not nextPiece and phase ~= "Paused" and not flight)
	then
		self.setPiece = nil
		return nil
	end
	-- A paused camera retains its angle, while the match UI receives focus.
	local spot = piece.spot
	local attack = if piece.forward.X >= 0 then 1 else -1
	local goal = Vector3.new(Field.HalfLength * attack, 0, 0)
	local offset = goal - Vector3.new(spot.X, 0, spot.Z)
	local forward = if offset.Magnitude > 0.001 then offset.Unit else Vector3.xAxis * attack
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local fit = math.clamp(1.40 / math.max(aspect, 0.65), 1, 1.50)
	local eye, target, fov
	if piece.penalty and piece.defending then
		-- Behind the keeper, the two screen directions match the goal line.
		eye = goal + forward * (8.5 * fit) + Vector3.yAxis * (6.6 * fit) + right * 1.4
		target = goal:Lerp(spot, 0.48) + Vector3.yAxis * 0.90
		fov = 46
	elseif piece.penalty then
		eye = spot - forward * (14.2 * fit) + Vector3.yAxis * (6.5 * fit) - right * 0.46
		target = spot + forward * 11.6 + Vector3.yAxis * 1.4
		fov = 42
	else
		if not piece.shoulder then
			local taker = self:getModel(piece.taker)
			local root = taker and taker.PrimaryPart
			local lateral = if root then (root.Position - spot):Dot(right) else 0
			piece.shoulder = if math.abs(lateral) > 0.18
				then -math.sign(lateral)
				elseif spot.Z * attack >= 0 then -1
				else 1
		end
		eye = spot - forward * (20.6 * fit) + Vector3.yAxis * (8.4 * fit) + right * (4.4 * piece.shoulder)
		target = spot + forward * math.clamp(offset.Magnitude * 0.47, 10.1, 24.5) + Vector3.yAxis * 1.7
		fov = 47
	end
	if flight and phase ~= "Paused" and not GuiService.ReducedMotionEnabled then
		local follow = math.clamp(flight / 0.45, 0, 1)
		local travel = ball - spot
		if travel.Magnitude < 68 then
			target += travel * (0.32 * follow)
			eye += travel * (0.13 * follow)
		end
	elseif piece.runup then
		target += forward * 1.15
	end
	return restartView(eye, target, fov, if flight then ball else spot, goal, aspect)
end

function Camera:update(dt, phase, selected, mode, state, decision, preparation)
	self.elapsed += dt
	local camera = workspace.CurrentCamera
	local ball = self:getBall()
	local academy = mode == "Academy" or mode == "FreeArena"
	local presentation = self:trackPresentation(state and state.presentation, phase, dt)
	if phase == "Paused" and self.setPiece and self.setPiece.flightAt then
		self.setPiece.flightAt += dt
	end
	local phaseChanged = phase ~= self.phase
	local menuHandoff = phaseChanged and (self.phase == "Menu" or phase == "Menu")
	self.phase = phase
	local active = phase ~= "Menu"
	local playback, goalSide, lateral =
		self.replay:update(dt, phase, ball, self:getFootballers(), self.replayEnabled and not academy, state)
	local replaying = playback ~= nil
	local enterReplay = replaying and not self.replaying
	local leaveReplay = not replaying and self.replaying
	self.replaying = replaying
	if not camera then
		return
	end
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local eye, target, fov
	local wide = self.view == 1 and not academy and phase ~= "Penalty" and not (state and state.shootout)
	local dedicated = false
	local tracked = self:trackBall(
		if active and ball then ball.Position else nil,
		dt,
		movingPhases[phase] == true,
		phaseChanged
	)
	if playback then
		self.setPiece = nil
		eye, target, fov = replayView(playback, goalSide, lateral, aspect, self.replay.angle)
	elseif tracked then
		local restart = state and state.restart
		local career = state and state.isPlayerCareer
		local model = self:getModel(if restart and not career then restart.takerId else selected)
		local focus = model and model.PrimaryPart
		local point = tracked
		local focusPosition = focus and focus.Position
		local drill = state and state.academy
		if focus and drill and (drill.id == "movement" or drill.id == "sprint" or drill.id == "switch") then
			point = if drill.zone then focus.Position:Lerp(drill.zone, 0.49) else focus.Position
		end
		if presentation and presentation <= PRESENTATION_WALK_END then
			focusPosition = nil
		end
		local offset, spread =
			self:followPlayer(point, focusPosition, dt, academy, phaseChanged and restart ~= nil)
		eye, target, fov = self:setPieceView(state, tracked, aspect)
		if eye then
			dedicated = true
		elseif career and focusPosition then
			eye, target, fov = self:playerView(focusPosition, tracked, aspect)
		elseif wide then
			eye, target, fov =
				television(point, focusPosition, offset, spread, self.velocity, aspect, self.zoom, self.height)
		else
			eye, target, fov = self:broadcast(point, offset, spread, aspect, academy)
		end
		if drill and not drill.free and drill.zone and (drill.zone - point).Magnitude < 66 then
			local compact = math.clamp((600 - camera.ViewportSize.Y) / 110, 0, 1)
			if compact > 0 then
				eye, target = fitAcademy(eye, target, fov, point, drill.zone, aspect, compact)
			end
		end
		if presentation then
			eye, target, fov = presentationView(presentation, eye, target, fov)
		end
	else
		self.setPiece = nil
		eye, target, fov = cinematic(self.elapsed)
	end

	local speed = if replaying
		then 12
		elseif leaveReplay or presentation then 8.5
		elseif dedicated then 8.8
		elseif active then (if wide then 5.2 else 6.3)
		else 3.5
	local rate = blendRate(speed, dt)
	if not self.target or enterReplay or menuHandoff then
		self.target = target
		self.eye = eye
		self.field = fov
	else
		local movement = (target - self.target) * rate
		if
			wide
			and phase == "Playing"
			and not dedicated
			and not leaveReplay
			and movement.Magnitude > TV_PAN_SPEED * dt
		then
			movement = movement.Unit * TV_PAN_SPEED * dt
		end
		local angle = (self.eye - self.target):Lerp(eye - target, rate)
		self.target += movement
		self.eye = self.target + angle
		self.field += (fov - self.field) * rate
	end
	local visibleEye, visibleTarget, visibleField = self.eye, self.target, self.field
	if not playback then
		visibleEye, visibleTarget, visibleField = self:frameDecision(decision, state, dt, preparation)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(visibleEye, visibleTarget)
	camera.Focus = CFrame.new(visibleTarget)
	camera.FieldOfView = visibleField
end

function Camera:worldDirection(screenVector)
	local camera = workspace.CurrentCamera
	if not camera then
		return Vector3.zero
	end
	local right = camera.CFrame.RightVector
	local forward = camera.CFrame.LookVector
	local side = Vector3.new(right.X, 0, right.Z)
	local ahead = Vector3.new(forward.X, 0, forward.Z)
	local planarRight = if side.Magnitude > 0.001 then side.Unit else Vector3.xAxis
	local planarForward = if ahead.Magnitude > 0.001
		then ahead.Unit
		else Vector3.new(planarRight.Z, 0, -planarRight.X)
	return planarRight * screenVector.X + planarForward * screenVector.Y
end

function Camera:aimAt(screenPoint, origin)
	local camera = workspace.CurrentCamera
	if not camera or not origin then
		return Vector3.zero
	end
	local ray = camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)
	if math.abs(ray.Direction.Y) < 0.03 then
		return Vector3.zero
	end
	local time = -ray.Origin.Y / ray.Direction.Y
	if time < 0 then
		return Vector3.zero
	end
	local point = ray.Origin + ray.Direction * time
	local delta = Vector3.new(point.X - origin.X, 0, point.Z - origin.Z)
	return delta.Magnitude > 0.01 and delta.Unit or Vector3.zero
end

return Camera
