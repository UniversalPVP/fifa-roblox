local Camera = {}
Camera.__index = Camera

local views = {
	{ height = 72, distance = 79, field = 41, offset = 0 },
	{ height = 101, distance = 76, field = 47, offset = 0 },
	{ height = 89, distance = 75, field = 43, offset = -29 },
}

function Camera.new()
	return setmetatable({
		view = 1,
		zoom = 1,
		elapsed = 0,
		target = nil,
		eye = nil,
		field = 46,
		lastBall = nil,
		velocity = Vector3.zero,
		arena = nil,
		ball = nil,
		footballers = nil,
		inMatch = false,
	}, Camera)
end

function Camera:refreshArena()
	if self.arena and self.arena.Parent then
		return
	end
	self.arena = workspace:FindFirstChild("PleinAxeArena")
	self.ball = self.arena and self.arena:FindFirstChild("Ball")
	self.footballers = self.arena and self.arena:FindFirstChild("Footballers")
end

function Camera:getBall()
	self:refreshArena()
	if self.arena and (not self.ball or not self.ball.Parent) then
		self.ball = self.arena:FindFirstChild("Ball")
	end
	return self.ball
end

function Camera:getModel(id)
	self:refreshArena()
	if self.arena and (not self.footballers or not self.footballers.Parent) then
		self.footballers = self.arena:FindFirstChild("Footballers")
	end
	return self.footballers and id and self.footballers:FindFirstChild(id)
end

function Camera:update(dt, phase, selected)
	local active = phase ~= "Menu"
	self.elapsed += dt
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	local eye, target, fov
	local ball = self:getBall()
	if active and ball then
		local currentBall = ball.Position
		if self.lastBall and dt > 0 then
			local delta = currentBall - self.lastBall
			if delta.Magnitude > 23 then
				self.velocity = Vector3.zero
			else
				self.velocity = self.velocity:Lerp(delta / dt, 1 - math.exp(-dt * 5))
			end
		end
		self.lastBall = currentBall

		local model = self:getModel(selected)
		local focus = model and model.PrimaryPart
		local anchor = currentBall:Lerp(focus and focus.Position or currentBall, 0.23)
		anchor += Vector3.new(
			math.clamp(self.velocity.X * 0.28, -12, 12),
			0,
			math.clamp(self.velocity.Z * 0.24, -10, 10)
		)
		target = Vector3.new(math.clamp(anchor.X, -83, 83), 1.8, math.clamp(anchor.Z * 0.72, -43, 43))

		local view = views[self.view] or views[1]
		local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
		local verticalFactor = math.clamp(1.6 / math.max(aspect, 0.7), 1, 1.5)
		local spread = focus and (focus.Position - currentBall).Magnitude or 0
		local follow = math.clamp(spread * 0.12 + currentBall.Y * 0.12, 0, 9)
		local distance = self.zoom * verticalFactor
		eye = target
			+ Vector3.new(
				view.offset * distance,
				(view.height + follow) * distance,
				(view.distance + follow) * distance
			)
		fov = view.field + math.clamp(self.velocity.Magnitude * 0.055, 0, 4)
	else
		self.lastBall = nil
		self.velocity = Vector3.zero
		local drift = math.sin(self.elapsed / 22)
		target = Vector3.new(12 + drift * 12, 3.5, -12)
		eye = Vector3.new(-75 + drift * 16, 43, 64 - drift * 8)
		fov = 60
	end

	local rate = 1 - math.exp(-dt * (active and 5.5 or 2.4))
	if not self.target or self.inMatch ~= active then
		self.target = target
		self.eye = eye
		self.field = fov
	else
		self.target = self.target:Lerp(target, rate)
		self.eye = self.eye:Lerp(eye, rate)
		self.field += (fov - self.field) * rate
	end
	self.inMatch = active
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
	local planarRight = Vector3.new(right.X, 0, right.Z).Unit
	local planarForward = Vector3.new(forward.X, 0, forward.Z).Unit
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
