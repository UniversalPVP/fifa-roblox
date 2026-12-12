-- The live page owns input. Its predecessor only paints its last few frames.
local Motion = {}
Motion.__index = Motion

local resting = UDim2.fromOffset(0, 0)
local exitTime, entryTime = 0.10, 0.16

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function Motion.new(content, scale, location)
	local exit = Instance.new("CanvasGroup")
	exit.Name = "SortieRubrique"
	exit.BackgroundTransparency, exit.BorderSizePixel = 1, 0
	exit.Interactable, exit.Active, exit.Selectable, exit.Visible = false, false, false, false
	exit.ZIndex = content.ZIndex
	exit.Parent = content.Parent
	local exitScale = Instance.new("UIScale")
	exitScale.Parent = exit
	return setmetatable({
		content = content,
		scale = scale,
		exit = exit,
		exitScale = exitScale,
		location = location,
		titlePosition = location.Position,
		lift = 0,
		progress = 1,
	}, Motion)
end

function Motion:clearExit()
	if self.previous then
		self.previous.Visible = false
		self.previous.Position = resting
		self.previous.Parent = self.content
		self.previous = nil
	end
	self.exit.Visible = false
end

function Motion:finish()
	self:clearExit()
	self.progress = 1
	self.content.GroupTransparency = 0
	self.active.Position = resting
	self.location.Text = self.title
	self.location.TextTransparency = 0
	self.location.Position = self.titlePosition
end

function Motion:present(layer, title, instant, back)
	self.title = title
	if self.active == layer then
		return
	end
	local carry = if self.previous == layer and layer.Name ~= "Career" then 1 - self.exit.GroupTransparency else 0
	local visible = 1 - self.content.GroupTransparency
	if self.previous == layer or (self.active and visible > 0) then
		self:clearExit()
	end
	if self.active and visible > 0 and not instant then
		self.previous = self.active
		self.exit.Position, self.exit.Size = self.content.Position, self.content.Size
		self.exitScale.Scale = self.scale.Scale
		self.exit.GroupTransparency = 1 - visible
		self.exitStart, self.exitElapsed = visible, 0
		self.previous.Parent = self.exit
		self.exit.Visible = true
	elseif self.active then
		self.active.Visible = false
	end
	self.active = layer
	self.progress, self.lift = 0, if back then -5 else 7
	self.entryAlpha = 1 - carry
	self.content.GroupTransparency = self.entryAlpha
	layer.Position = UDim2.fromOffset(0, self.lift * self.content.GroupTransparency)
	layer.Visible = true
	if instant then
		self:finish()
	end
end

function Motion:update(dt, scene, direct)
	dt = math.min(dt, 0.05)
	if self.previous then
		self.exitElapsed += dt
		local t = self.exitElapsed / exitTime
		self.exit.GroupTransparency = 1 - self.exitStart * (1 - smooth(t))
		if t >= 1 then
			self:clearExit()
		end
	end
	local label = self.location
	if label.Text ~= self.title then
		label.TextTransparency = math.min(1, label.TextTransparency + dt / 0.065)
		if label.TextTransparency == 1 then
			label.Text = self.title
		end
	elseif label.TextTransparency > 0 then
		label.TextTransparency = math.max(0, label.TextTransparency - dt / 0.12)
	end
	if label.TextTransparency > 0 or label.Position ~= self.titlePosition then
		label.Position = self.titlePosition
			+ UDim2.fromOffset(0, (if label.Text == self.title then 4 else -2) * label.TextTransparency)
	end
	if self.progress >= 1 then
		return
	end
	local nextProgress = self.progress + dt / entryTime
	if scene:waitingForTactics() then
		self.entryAlpha = 1
		nextProgress = 0
	elseif scene.showcase and not direct then
		local travel = if scene.travel.tween then scene.travel.fraction else 0
		if scene.shot == "Gallery" or scene.shot == "Locker" then
			-- Keep the establishing shot and close-up clear. Reveal into the final framing.
			nextProgress = if scene.detail then math.min(nextProgress, (travel - 0.55) / 0.40) else 0
		else
			-- Pick up the first camera movement, with a short upper bound for long routes.
			nextProgress = self.progress + dt / 0.25 + math.min(travel, 0.25) * dt / entryTime
		end
	end
	self.progress = math.clamp(nextProgress, self.progress, 1)
	-- Fast legible reveal, soft landing. The incoming position and opacity
	-- stay on the same curve even when reversing an unfinished transition.
	local alpha = self.entryAlpha * (1 - self.progress) ^ 2
	self.content.GroupTransparency = alpha
	self.active.Position = UDim2.fromOffset(0, self.lift * alpha)
end

return Motion
