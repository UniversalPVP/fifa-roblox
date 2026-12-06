local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Replay = require(script.Parent.Replay)
local Field = require(ReplicatedStorage:WaitForChild("PleinAxe"):WaitForChild("Constants")).Field

local Camera = {}
Camera.__index = Camera

local views = {
	{ height = 68, distance = 76, field = 41, offset = 0 },
	{ height = 102, distance = 72, field = 48, offset = 0 },
	{ height = 64, distance = 72, field = 44, offset = -28 },
}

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
		ballSampleTime = 0,
		velocity = Vector3.zero,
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
	self.lastBall, self.velocity, self.ballSampleTime = nil, Vector3.zero, 0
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

function Camera:trackBall(position: Vector3?, dt: number)
	if not position then
		self.lastBall, self.velocity, self.ballSampleTime = nil, Vector3.zero, 0
		return
	end
	local previous = self.lastBall
	self.ballSampleTime += dt
	if previous == nil or (position - previous).Magnitude > 23 then
		self.lastBall, self.velocity, self.ballSampleTime = position, Vector3.zero, 0
	elseif self.ballSampleTime >= 1 / 15 then
		local span = self.ballSampleTime
		self.velocity = self.velocity:Lerp((position - previous) / span, 1 - math.exp(-span * 8))
		self.lastBall, self.ballSampleTime = position, 0
	end
end

local function cinematic(elapsed)
	local pan = math.sin(elapsed / 16)
	local lift = math.sin(elapsed / 21 + 0.8)
	local eye = Vector3.new(-69 + pan * 29, 42 + lift * 9, 61 - 8 * pan)
	local target = Vector3.new(12 + pan * 13, 4.3 + lift * 1.8, -14)
	return eye, target, 56
end

local function replayView(ball: Vector3, goalSide: number, lateral: number, aspect: number)
	local target = Vector3.new(math.clamp(ball.X, -Field.HalfLength, Field.HalfLength), 1.9, ball.Z * 0.78)
	local width = 29 * math.clamp(1.48 / math.max(aspect, 0.7), 1, 1.35)
	local eye = target + Vector3.new(-goalSide * 17, 26, lateral * width)
	return eye, target, 40
end

function Camera:broadcast(ball: Vector3, player: Vector3?, aspect: number, academy: boolean)
	local anchor, spread = ball, 0
	if player then
		spread = (player - ball).Magnitude
		local influence = if academy
			then math.clamp(0.42 - spread * 0.004, 0.18, 0.42)
			else math.clamp(0.25 - spread * 0.003, 0.075, 0.25)
		anchor = ball:Lerp(player, influence)
	end
	local velocity = self.velocity
	anchor += Vector3.new(math.clamp(velocity.X * 0.19, -10, 10), 0, math.clamp(velocity.Z * 0.16, -7, 7))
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

function Camera:update(dt, phase, selected, mode, state)
	self.elapsed += dt
	local camera = workspace.CurrentCamera
	local ball = self:getBall()
	local academy = mode == "Academy" or mode == "FreeArena"
	local presentation = state and state.presentation
	local entering = presentation ~= nil and presentation <= 2.12 and phase == "Kickoff"
	local changedPresentation = entering ~= self.entering
	self.entering = entering
	local active = phase ~= "Menu"
	local playback, goalSide, lateral =
		self.replay:update(dt, phase, ball, self:getFootballers(), self.replayEnabled and not academy)
	local replaying = playback ~= nil
	local enterReplay = replaying and not self.replaying
	local leaveReplay = not replaying and self.replaying
	self.replaying = replaying
	if not camera then
		return
	end
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local eye, target, fov
	self:trackBall(if active and ball then ball.Position else nil, dt)
	if playback then
		eye, target, fov = replayView(playback, goalSide, lateral, aspect)
	elseif entering then
		target = Vector3.new(0, 2.7, -78 + presentation * 4.8)
		eye = target + Vector3.new(-15 + presentation * 2.4, 8.8 + presentation, 22)
		fov = 48
	elseif active and ball then
		local model = self:getModel(selected)
		local focus = model and model.PrimaryPart
		local point = ball.Position
		local drill = state and state.academy
		if focus and drill and (drill.id == "movement" or drill.id == "sprint" or drill.id == "switch") then
			point = if drill.zone then focus.Position:Lerp(drill.zone, 0.49) else focus.Position
		end
		eye, target, fov = self:broadcast(point, focus and focus.Position, aspect, academy)
	else
		eye, target, fov = cinematic(self.elapsed)
	end

	local rate = 1 - math.exp(-dt * (if replaying then 12 elseif active then 6.3 else 3.5))
	if not self.target or enterReplay or leaveReplay or changedPresentation then
		self.target = target
		self.eye = eye
		self.field = fov
	else
		self.target = self.target:Lerp(target, rate)
		self.eye = self.eye:Lerp(eye, rate)
		self.field += (fov - self.field) * rate
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(self.eye, self.target)
	camera.Focus = CFrame.new(self.target)
	camera.FieldOfView = self.field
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
