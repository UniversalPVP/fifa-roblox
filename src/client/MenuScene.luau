local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MenuPlayer = require(script.Parent.MenuPlayer)
local Venue = require(script.Parent.MenuVenue)

local MenuScene = {}
MenuScene.__index = MenuScene

local TRANSITION = TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local sceneInk = Color3.fromRGB(11, 29, 25)
local ground = Venue.origin + Venue.playerPosition
local playerOrientation = CFrame.lookAt(ground, ground + Vector3.new(0.45, 0, -1))
local dusk = {
	ClockTime = 18.15,
	Brightness = 2.08,
	ExposureCompensation = 0.13,
	Ambient = Color3.fromRGB(104, 120, 125),
	OutdoorAmbient = Color3.fromRGB(129, 157, 157),
	EnvironmentDiffuseScale = 0.39,
	EnvironmentSpecularScale = 0.17,
}

local function layer(parent, name, transparency)
	local result = Instance.new("Frame")
	result.Name = name
	result.Size = UDim2.fromScale(1, 1)
	result.BackgroundColor3 = sceneInk
	result.BackgroundTransparency = transparency
	result.BorderSizePixel = 0
	result.Interactable = false
	result.Parent = parent
	return result
end

local function shade(frame, rotation, points)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation
	gradient.Transparency = NumberSequence.new(points)
	gradient.Parent = frame
end

function MenuScene.new(parent)
	local canvas = layer(parent, "ArrierePlan", 1)
	local surround = layer(canvas, "OmbreNavigation", 0)
	shade(surround, 0, {
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.27, 0.33),
		NumberSequenceKeypoint.new(0.52, 0.89),
		NumberSequenceKeypoint.new(0.70, 0.99),
		NumberSequenceKeypoint.new(0.76, 0.90),
		NumberSequenceKeypoint.new(0.82, 0.43),
		NumberSequenceKeypoint.new(1, 0.24),
	})
	local edges = layer(canvas, "OmbreVerticale", 0)
	shade(edges, 90, {
		NumberSequenceKeypoint.new(0, 0.49),
		NumberSequenceKeypoint.new(0.18, 0.96),
		NumberSequenceKeypoint.new(0.69, 1),
		NumberSequenceKeypoint.new(0.87, 0.80),
		NumberSequenceKeypoint.new(1, 0.32),
	})
	local venue, flags = Venue.new()
	local ball = venue:FindFirstChild("Ballon de présentation")
	local player = MenuPlayer.new(canvas, { parent = venue, transform = playerOrientation, ball = ball })
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AtmosphereAccueil"
	atmosphere.Color = Color3.fromRGB(175, 198, 208)
	atmosphere.Decay = Color3.fromRGB(175, 146, 122)
	atmosphere.Density, atmosphere.Offset, atmosphere.Haze, atmosphere.Glare = 0.32, 0.08, 1.32, 0.12
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ÉtalonnageAccueil"
	grade.Saturation, grade.Contrast = -0.05, 0.07
	grade.TintColor = Color3.fromRGB(250, 254, 250)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "HalosAccueil"
	bloom.Intensity, bloom.Threshold, bloom.Size = 0.16, 1.64, 21
	local focus = Instance.new("DepthOfFieldEffect")
	focus.Name = "ProfondeurAccueil"
	focus.FocusDistance, focus.InFocusRadius, focus.FarIntensity = 9.0, 17, 0.17
	local veil = layer(canvas, "VoileInterieur", 1)
	local self = setmetatable({
		venue = venue,
		flags = flags,
		player = player,
		ball = ball,
		atmosphere = atmosphere,
		grade = grade,
		bloom = bloom,
		focus = focus,
		stadiumEffects = {},
		veil = veil,
		time = 0,
		ambientSample = 0,
		pointer = Vector2.zero,
		shot = 0,
		home = true,
	}, MenuScene)
	local stadiumConnection = Lighting.ChildAdded:Connect(function(effect)
		if self.visible then
			self:suspendStadiumEffect(effect)
		end
	end)
	self:setVisible(true)
	canvas.Destroying:Once(function()
		stadiumConnection:Disconnect()
		self:setVisible(false)
		if self.ball and not self.ball.Parent then
			self.ball:Destroy()
		end
		venue:Destroy()
		atmosphere:Destroy()
		grade:Destroy()
		bloom:Destroy()
		focus:Destroy()
	end)
	return self
end

function MenuScene:setSubjectVisible(visible: boolean)
	self.ball.Parent = if visible then self.venue else nil
	self.player:setVisible(visible, self.reducedMotion == true)
end

function MenuScene:show(pageKey: string, reducedMotion: boolean)
	local transparency = if pageKey == "Match" then 1 elseif pageKey == "MatchSetup" then 0.56 else 0.43
	if transparency == self.transparency and reducedMotion == self.reducedMotion then
		return
	end
	if self.transition then
		self.transition:Cancel()
	end
	if self.transparency and not reducedMotion then
		self.transition = TweenService:Create(self.veil, TRANSITION, { BackgroundTransparency = transparency })
		self.transition:Play()
	else
		self.veil.BackgroundTransparency = transparency
	end
	self.transparency, self.reducedMotion = transparency, reducedMotion
	self.home = pageKey == "Match"
	if self.home or reducedMotion then
		self:setSubjectVisible(self.visible and self.home)
	end
end

function MenuScene:suspendStadiumEffect(effect: Instance)
	if effect:GetAttribute("StadiumEffect") == true then
		table.insert(self.stadiumEffects, effect)
		effect.Parent = nil
	end
end

function MenuScene:setVisible(visible: boolean)
	if self.visible == visible then
		return
	end
	self.visible = visible
	self.venue.Parent = if visible then workspace else nil
	if visible then
		for _, effect in Lighting:GetChildren() do
			self:suspendStadiumEffect(effect)
		end
	end
	self.atmosphere.Parent = if visible then Lighting else nil
	self.grade.Parent = if visible then Lighting else nil
	self.bloom.Parent = if visible then Lighting else nil
	self.focus.Parent = if visible then Lighting else nil
	if visible then
		self.matchLighting = {}
		for property, value in dusk do
			self.matchLighting[property] = Lighting[property]
			Lighting[property] = value
		end
	elseif self.matchLighting then
		for property, value in self.matchLighting do
			Lighting[property] = value
		end
		self.matchLighting = nil
	end
	if not visible then
		for _, effect in self.stadiumEffects do
			effect.Parent = Lighting
		end
		table.clear(self.stadiumEffects)
	end
	self:setSubjectVisible(visible and self.home)
end

function MenuScene:update(dt: number)
	local camera = workspace.CurrentCamera
	if not self.visible or not camera then
		return
	end
	self.player:update(dt)
	local viewport = camera.ViewportSize
	local pointer = Vector2.zero
	if not self.reducedMotion and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		if mouse.X >= 0 and mouse.Y >= 0 and mouse.X <= viewport.X and mouse.Y <= viewport.Y then
			pointer = Vector2.new(mouse.X / math.max(viewport.X, 1) - 0.5, mouse.Y / math.max(viewport.Y, 1) - 0.5)
		end
	end
	local blend = 1 - math.exp(-math.min(dt, 0.1) * 3.2)
	self.pointer = if self.reducedMotion then Vector2.zero else self.pointer:Lerp(pointer, blend)
	local shot = if self.home then 0 else 1
	local shotBlend = 1 - math.exp(-math.min(dt, 0.1) * 8.2)
	self.shot = if self.reducedMotion then shot else self.shot + (shot - self.shot) * shotBlend
	if not self.home and self.shot >= 0.73 and self.player.visible then
		self:setSubjectVisible(false)
	end
	if not self.reducedMotion then
		self.time += math.min(dt, 0.1)
		self.ambientSample += dt
		if self.ambientSample >= 1 / 20 then
			self.ambientSample %= 1 / 20
			Venue.animate(self.flags, self.time)
		end
	end
	local angle = if self.reducedMotion then 0 else self.time * math.pi / 25
	local drift = math.sin(angle)
	local aspect = viewport.X / math.max(viewport.Y, 1)
	local compact = math.clamp((1.07 - aspect) / 0.28, 0, 1)
	compact = compact * compact * (3 - 2 * compact)
	local fov = 42 + compact * 3 + self.shot * 2.6
	local distance = 7.7 + math.clamp((1.55 - aspect) * 3.2, 0, 1.42) + compact * 2.52 + self.shot * 1.65
	local wideOffset = math.clamp(0.149 + aspect * 0.017, 0.168, 0.187)
	local offset = wideOffset + (0.225 - wideOffset) * compact
	local horizontalSpan = math.tan(math.rad(fov / 2)) * distance * math.min(aspect, 3.2) * 2
	local x = ground.X + horizontalSpan * (offset + self.shot * 0.38) + drift * 0.078
	local eye = Vector3.new(
		x + self.pointer.X * 0.21,
		2.02 + self.shot * 0.73 + math.sin(angle * 0.74) * 0.068,
		ground.Z - distance - drift * 0.12
	)
	local subject = Vector3.new(
		x + drift * 0.065 - self.pointer.X * 0.22,
		1.76 - compact * 1.44 + self.shot * 0.90 + self.pointer.Y * 0.18,
		ground.Z + 0.45
	)
	camera.CFrame = CFrame.lookAt(eye, subject)
	camera.Focus = CFrame.new(ground + Vector3.yAxis * 2.10)
	camera.FieldOfView = fov
end

return MenuScene
