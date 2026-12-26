local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Replay = require(script.Parent.Replay)
local ReplayCamera = require(script.Parent.ReplayCamera)
local MatchSceneCamera = require(script.Parent.MatchSceneCamera)
local Constants = require(ReplicatedStorage:WaitForChild("PleinAxe"):WaitForChild("Constants"))
local Field = Constants.Field

local Camera = {}
Camera.__index = Camera

local Broadcast = require(script.Parent.Broadcast)
local movingPhases = { Playing = true, Shootout = true, Goal = true }
local BALL_SAMPLE_INTERVAL = 1 / 20
local BALL_JUMP_DISTANCE = 23
local BALL_SPEED_LIMIT = 140
local FREE_KICK_FLIGHT = 0.72
local PENALTY_FLIGHT = 0.84

local function blendRate(speed: number, dt: number): number
	return 1 - math.exp(-speed * dt)
end

function Camera.new()
	return setmetatable({
		view = 1,
		lens = 0,
		setback = 0,
		panVelocity = Vector3.zero,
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
			point += offset * math.min(0.39, 2.8 / math.max(1, offset.Magnitude))
		end
	end
	return Vector3.new(point.X, 2.7, point.Z)
end

-- During a foul keep the actors in frame even if the official starts on
-- the other side of the pitch. Only include him once he reaches the action.
function Camera:frameFoul(decision, dt)
	local offender = self:getModel(decision.offenderId)
	local victim = self:getModel(decision.victimId)
	local player = offender and offender.PrimaryPart
	if not player then
		return nil
	end
	local center = player.Position
	local reach = 0
	local injured = victim and victim.PrimaryPart
	if injured then
		local delta = injured.Position - center
		if delta.Magnitude < 9 then
			center += delta * 0.43
			reach = delta.Magnitude
		end
	end
	local officials = self.arena and self.arena:FindFirstChild("Officiels")
	local referee = officials and officials:FindFirstChild("Arbitre")
	if referee and referee.PrimaryPart then
		local delta = referee.PrimaryPart.Position - center
		local proximity = math.clamp((12 - delta.Magnitude) / 5, 0, 1)
		center += delta * (0.39 * proximity)
		reach = math.max(reach, delta.Magnitude * proximity)
	end
	local target = Vector3.new(center.X, 2.1, center.Z)
	local direction = if decision.point.Z > Constants.Field.HalfWidth * 0.62 then -1 else 1
	local view = workspace.CurrentCamera.ViewportSize
	local fit = math.clamp(1.48 * view.Y / math.max(1, view.X), 1, 1.8)
	local distance = (12.7 + reach * 0.82) * fit
	local side = if decision.point.X > 0 then -1 else 1
	local offset = Vector3.new(side * (3.4 - decision.age * 0.86), 3.1, direction * distance)
	local alpha = if self.foulId == decision.id and self.foulTarget then blendRate(14, dt) else 1
	self.foulId = decision.id
	self.foulTarget = (self.foulTarget or target):Lerp(target, alpha)
	self.foulOffset = (self.foulOffset or offset):Lerp(offset, alpha)
	return self.foulTarget + self.foulOffset, self.foulTarget, 40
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
		self.foulId = nil
		self.decisionWeight, self.decisionPoint, self.decisionZoom = nil, nil, nil
		return eye, target, fov
	end
	if
		decision
		and (decision.kind == "FreeKick" or decision.kind == "Penalty")
		and decision.age >= 0.085
		and decision.age < decision.duration - 0.09
	then
		local view, point, lens = self:frameFoul(decision, dt)
		if view then
			self.decisionWeight, self.decisionZoom, self.decisionPoint = nil, nil, nil
			return view, point, lens
		end
	end
	self.foulId = nil
	local ageWeight = 0
	local targetZoom = 0
	if decision and decision.kind ~= "Advantage" and typeof(decision.point) == "Vector3" then
		self.decisionPoint = self:decisionFocus(decision)
		ageWeight = math.clamp((decision.duration - decision.age) / 0.27, 0, 1)
		targetZoom = if decision.stage == "Card"
				or decision.stage == "Appeal"
				or decision.stage == "Settle"
			then 0.79
			elseif decision.stage == "Contact" then 0.69
			else 0.60
	elseif preparation and typeof(preparation.point) == "Vector3" then
		local focus = self:preparationFocus(state.restart, preparation)
		if self.decisionPoint and (focus - self.decisionPoint).Magnitude < 18 then
			self.decisionPoint = self.decisionPoint:Lerp(focus, blendRate(12, dt))
		else
			self.decisionPoint = focus
		end
		ageWeight = math.clamp((preparation.duration - preparation.elapsed - 0.06) / 0.38, 0, 1)
		targetZoom = if state.restart.kind == "Corner" or state.restart.kind == "Touch" then 0.55 else 0.46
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

local function cinematic(elapsed)
	local pan = math.sin(elapsed / 16)
	local lift = math.sin(elapsed / 21 + 0.8)
	local eye = Vector3.new(-69 + pan * 29, 42 + lift * 9, 61 - 8 * pan)
	local target = Vector3.new(12 + pan * 13, 4.3 + lift * 1.8, -14)
	return eye, target, 56
end

function Camera:followPlayer(ball: Vector3, player: Vector3?, dt: number, academy: boolean, discontinuity: boolean)
	local offset, spread = Vector3.zero, 0
	if player then
		local difference = Vector3.new(player.X - ball.X, 0, player.Z - ball.Z)
		spread = difference.Magnitude
		local influence = if academy
			then math.clamp(0.42 - spread * 0.004, 0.18, 0.42)
			else math.clamp(0.36 - math.max(0, spread - 20) * 0.007, 0.06, 0.36)
		offset = difference * influence
		if not academy then
			-- A player on the near wing occupies more of the frame than one
			-- equally far across the field. Reserve foreground space gradually.
			local reach = math.clamp((68 - spread) / 15, 0, 1)
			local depth = 0.36 + 0.27 * math.clamp((difference.Z - 10) / 29, 0, 1)
			offset = Vector3.new(offset.X, 0, difference.Z * depth * reach)
		end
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

local function fitAcademy(eye, target, fov, ball, zone, aspect, strength, player, guideBottom, lesson, rightLimit)
	local view = CFrame.lookAt(eye, target)
	local slope = math.tan(math.rad(fov * 0.5))
	-- Keep the ball and exercise marker between the guide and the bottom controls.
	local top, bottom = slope * 0.22, -slope * 0.62
	if guideBottom then
		-- Fit the controlled player and the target below the measured help panel.
		top = math.min(top, slope * math.max(-0.30, 1 - 2 * guideBottom))
	end
	local lower, upper, backing = -math.huge, math.huge, 0
	local points = { ball, zone, player }
	-- Fit the complete mouth of the goal, not just the recommended corner.
	if lesson == "shoot" then
		for _, sign in { -1, 1 } do
			local post = Vector3.new(Field.HalfLength, 0, sign * Field.GoalHalfWidth)
			table.insert(points, post)
			table.insert(points, post + Vector3.yAxis * Field.GoalHeight)
		end
	end
	local fromRight, fromLeft = -math.huge, math.huge
	local horizontal = slope * math.max(0.1, aspect)
	local right = rightLimit or 0.81
	for _, point in points do
		local p = view:PointToObjectSpace(point)
		local depth = -p.Z
		lower = math.max(lower, p.Y - top * depth)
		upper = math.min(upper, p.Y - bottom * depth)
		if lesson then
			fromRight = math.max(fromRight, p.X - horizontal * right * depth)
			fromLeft = math.min(fromLeft, p.X + horizontal * 0.76 * depth)
		else
			backing = math.max(backing, math.abs(p.X) / (slope * math.max(0.7, aspect) * 0.88) - depth)
		end
	end
	backing = math.max(backing, (lower - upper) / (top - bottom) + 0.001)
	-- Pan first. Only pull back if player and target cannot fit at this zoom.
	local pan = 0
	if lesson then
		backing = math.max(backing, (fromRight - fromLeft) / (horizontal * (0.76 + right)))
		pan =
			math.max(fromRight - horizontal * right * backing, math.min(0, fromLeft + horizontal * 0.76 * backing))
	end
	local shift = math.max(lower - top * backing, math.min(0, upper - bottom * backing))
	local offset = (view.RightVector * pan + view.UpVector * shift - view.LookVector * backing) * strength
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

function Camera:update(dt, phase, selected, mode, state, decision, preparation, replayWorld)
	self.elapsed += dt
	local camera = workspace.CurrentCamera
	local ball = self:getBall()
	local academy = mode == "Academy" or mode == "FreeArena"
	if phase == "Paused" and self.setPiece and self.setPiece.flightAt then
		self.setPiece.flightAt += dt
	end
	local phaseChanged = phase ~= self.phase
	local menuHandoff = phaseChanged and (self.phase == "Menu" or phase == "Menu")
	self.phase = phase
	local active = phase ~= "Menu"
	local _, _, _, playback = self.replay:update(
		dt,
		phase,
		ball,
		self:getFootballers(),
		self.replayEnabled and not academy,
		state,
		self.arena and self.arena:FindFirstChild("Officiels"),
		replayWorld
	)
	self.playback = playback
	local replaying = playback ~= nil and playback.fullScreen == true
	local enterReplay = replaying and not self.replaying
	local leaveReplay = not replaying and self.replaying
	self.replaying = replaying
	if not camera then
		return
	end
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local eye, target, fov
	local dedicated = false
	local lesson = state and state.academy
	local cutId = lesson and lesson.intro and lesson.cut
	local introCut = cutId and cutId ~= self.introCut
	self.introCut = cutId
	local tracked = self:trackBall(
		if active and ball then ball.Position else nil,
		dt,
		movingPhases[phase] == true,
		phaseChanged or introCut
	)
	local previousAngle = self.replayAngle
	self.replayAngle = nil
	if replaying then
		self.setPiece = nil
		eye, target, fov, self.replayAngle = ReplayCamera.frame(playback, aspect)
	elseif tracked then
		local restart = state and state.restart
		local career = state and state.isPlayerCareer
		local framingTaker = restart and not career and (restart.side == "H" or restart.kind ~= "Kickoff")
		local model = self:getModel(if framingTaker then restart.takerId else selected)
		local focus = model and model.PrimaryPart
		local point = tracked
		local focusPosition = focus and focus.Position
		local drill = state and state.academy
		-- The guided course reuses one id for every lesson. The ball can be parked out of play.
		local exercise = drill and (drill.lesson or drill.id)
		if focus and drill and drill.intro and drill.zone then
			local attention = 0.37 + 0.15 * (1 - (drill.tempo or 1))
			point = focus.Position:Lerp(drill.zone, attention):Lerp(
				tracked,
				if drill.lesson == "switch"
						or drill.lesson == "movement"
						or drill.lesson == "sprint"
					then 0
					else 0.19
			)
		elseif focus and (exercise == "movement" or exercise == "sprint" or exercise == "switch") then
			point = if drill.zone then focus.Position:Lerp(drill.zone, 0.49) else focus.Position
		end
		local offset, spread =
			self:followPlayer(point, focusPosition, dt, academy, introCut or (phaseChanged and restart ~= nil))
		eye, target, fov = self:setPieceView(state, tracked, aspect)
		if eye then
			dedicated = true
		else
			eye, target, fov =
				Broadcast.frame(self, point, focusPosition, offset, spread, aspect, academy, career, restart)
		end
		if drill and not drill.free and drill.zone and (drill.zone - point).Magnitude < 66 then
			local compact = math.clamp((600 - camera.ViewportSize.Y) / 110, 0, 1)
			if compact > 0 or drill.intro then
				local guide = self.academyGuide
				local lessonId = drill.intro and drill.lesson
				local rightLimit
				local buttonIndex = if lessonId == "through" then 4 elseif lessonId == "shoot" then 2 else nil
				local slot = buttonIndex and self.lessonButtons and self.lessonButtons[buttonIndex]
				if
					slot
					and slot.view.Visible
					and game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
				then
					local viewport = camera.ViewportSize
					local start = slot.view.AbsolutePosition + GuiService:GetGuiInset()
					if start.Y < viewport.Y * 0.65 then
						rightLimit = math.clamp(
							2 * (start.X - slot.view.AbsoluteSize.X * 0.32) / math.max(1, viewport.X) - 1,
							0.22,
							0.81
						)
					end
				end
				local limit = if not dedicated
						and guide
						and guide.Visible
						and game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
					then (guide.AbsolutePosition.Y + GuiService:GetGuiInset().Y + guide.AbsoluteSize.Y + 42)
						/ camera.ViewportSize.Y
					else nil
				eye, target = fitAcademy(
					eye,
					target,
					fov,
					point,
					drill.zone,
					aspect,
					if drill.intro then 1 else compact,
					if limit or drill.intro then focusPosition else nil,
					limit,
					lessonId,
					rightLimit
				)
			end
		end
	else
		self.setPiece = nil
		eye, target, fov = cinematic(self.elapsed)
	end

	local sceneEye, sceneTarget, sceneFov, sceneKey
	if phase == "Paused" and self.sceneKey and self.eye and not replaying then
		-- Paused snapshots omit the scene. Keep the last lens on the cast
		-- instead of cutting to a vacant centre spot underneath the menu.
		sceneEye, sceneTarget, sceneFov, sceneKey = self.eye, self.target, self.field, self.sceneKey
	elseif phase == "Preparing" or (state and state.coverLate) then
		if self.sceneKey ~= "Tribune" then
			self.coverStart = self.elapsed
		end
		local pan = if GuiService.ReducedMotionEnabled then 0 else math.sin((self.elapsed - self.coverStart) * 0.14)
		sceneEye = Vector3.new(Field.HalfLength - 31 + 12 * pan, 5 + pan, -Field.HalfWidth + 18)
		sceneTarget = Vector3.new(Field.HalfLength - 4 + 4 * pan, 10, -Field.HalfWidth - 13)
		sceneFov, sceneKey = 46, "Tribune"
	elseif not replaying then
		sceneEye, sceneTarget, sceneFov, sceneKey = MatchSceneCamera.frame(self, state, aspect)
	end
	local previousScene = self.sceneKey
	local sceneCut = sceneKey ~= nil and previousScene ~= sceneKey
	if sceneKey then
		eye, target, fov = sceneEye, sceneTarget, sceneFov
	end
	self.sceneKey = sceneKey
	-- Cut between different camera positions, then track continuously within each shot.
	-- Flying across the pitch from a goal close-up would obscure the next kick.
	local cut = not self.target
		or introCut
		or enterReplay
		or menuHandoff
		or sceneCut
		or (replaying and previousAngle ~= self.replayAngle)
		or (phaseChanged and phase == "Kickoff")
		or (previousScene and not sceneKey and phase ~= "Goal")
		or (leaveReplay and phase ~= "Goal")
	local live = phase == "Playing" and not dedicated and not replaying and not sceneKey
	if cut then
		self.target, self.eye, self.field = target, eye, fov
		self.panVelocity = Vector3.zero
	else
		local speed = if replaying
			then 23
			elseif sceneKey then 16
			elseif dedicated then 10
			elseif active then 8.5
			else 3.5
		local rate = blendRate(speed, dt)
		local oldAngle = self.eye - self.target
		if live then
			self.target, self.panVelocity = Broadcast.pan(self.target, self.panVelocity, target, dt)
		else
			self.target = self.target:Lerp(target, rate)
			self.panVelocity = Vector3.zero
		end
		local lensRate = if live then blendRate(Constants.Broadcast.LensResponse, dt) else rate
		self.eye = self.target + oldAngle:Lerp(eye - target, lensRate)
		self.field += (fov - self.field) * lensRate
	end
	local visibleEye, visibleTarget, visibleField = self.eye, self.target, self.field
	if not replaying and not sceneKey then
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

return Camera
