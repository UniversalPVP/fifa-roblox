local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MenuPlayer = require(script.Parent.MenuPlayer)
local Venue = require(script.Parent.MenuVenue)
local Theme = require(script.Parent.Theme)

local MenuScene = {}
MenuScene.__index = MenuScene

local TRANSITION = TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local ground = Venue.origin + Venue.playerPosition
local playerOrientation = CFrame.lookAt(ground, ground + Vector3.new(0.58, 0, -1))
local dusk = {
	ClockTime = 17.58,
	Brightness = 2.25,
	ExposureCompensation = 0.32,
	Ambient = Color3.fromRGB(146, 156, 176),
	OutdoorAmbient = Color3.fromRGB(148, 166, 189),
	EnvironmentDiffuseScale = 0.40,
	EnvironmentSpecularScale = 0.33,
}

local function layer(parent, name, transparency)
	local result = Instance.new("Frame")
	result.Name = name
	result.Size = UDim2.fromScale(1, 1)
	result.BackgroundColor3 = Theme.ink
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
	local left = layer(canvas, "OmbreNavigation", 0)
	shade(left, 0, {
		NumberSequenceKeypoint.new(0, 0.07),
		NumberSequenceKeypoint.new(0.24, 0.22),
		NumberSequenceKeypoint.new(0.42, 0.41),
		NumberSequenceKeypoint.new(0.71, 0.94),
		NumberSequenceKeypoint.new(1, 1),
	})
	local edges = layer(canvas, "OmbreVerticale", 0)
	shade(edges, 90, {
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(0.17, 0.87),
		NumberSequenceKeypoint.new(0.60, 1),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	local venue, flags = Venue.new()
	local ball = venue:FindFirstChild("Ballon de présentation")
	local player = MenuPlayer.new(canvas, { parent = venue, transform = playerOrientation, ball = ball })
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AtmosphereAccueil"
	atmosphere.Color = Color3.fromRGB(181, 207, 240)
	atmosphere.Decay = Color3.fromRGB(163, 143, 174)
	atmosphere.Density, atmosphere.Offset, atmosphere.Haze, atmosphere.Glare = 0.29, 0.14, 1.75, 0.24
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ÉtalonnageAccueil"
	grade.Saturation, grade.Contrast = -0.09, 0.055
	grade.TintColor = Color3.fromRGB(246, 250, 255)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "HalosAccueil"
	bloom.Intensity, bloom.Threshold, bloom.Size = 0.25, 1.68, 23
	local focus = Instance.new("DepthOfFieldEffect")
	focus.Name = "ProfondeurAccueil"
	focus.FocusDistance, focus.InFocusRadius, focus.FarIntensity = 9.5, 16, 0.10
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

function MenuScene:show(pageKey: string, reducedMotion: boolean)
	local transparency = if pageKey == "Match" then 1 elseif pageKey == "MatchSetup" then 0.54 else 0.40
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
	self.ball.Parent = if self.home then self.venue else nil
	self.player:setVisible(self.visible and self.home, reducedMotion)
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
	self.player:setVisible(visible and self.home, self.reducedMotion == true)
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
	self.shot = if self.reducedMotion then shot else self.shot + (shot - self.shot) * blend
	if not self.reducedMotion then
		self.time += math.min(dt, 0.1)
		self.ambientSample += dt
		if self.ambientSample >= 1 / 20 then
			self.ambientSample %= 1 / 20
			Venue.animate(self.flags, self.time)
		end
	end
	local angle = if self.reducedMotion then 0 else self.time * math.pi / 22
	local drift = math.sin(angle)
	local aspect = viewport.X / math.max(viewport.Y, 1)
	local fov = 39 + self.shot * 1.2
	local portrait = aspect < 1
	local distance = (if portrait then 15.0 else 9.1 + math.clamp((1.30 - aspect) * 2.0, 0, 1.5)) + self.shot * 0.9
	local offset = if portrait then 0.26 else math.clamp(0.182 + aspect * 0.057, 0.19, 0.285)
	local shift = math.tan(math.rad(fov / 2)) * distance * math.min(aspect, 3.2) * offset * 2
	local x = ground.X + shift + drift * 0.20 + self.shot * 1.2
	local eye = Vector3.new(
		x + self.pointer.X * 0.25,
		2.19 + math.sin(angle * 0.74) * 0.085,
		ground.Z - distance - drift * 0.13
	)
	local subject = Vector3.new(
		x + drift * 0.13 - self.pointer.X * 0.32,
		(if portrait then 0.82 else 2.02) + self.pointer.Y * 0.19,
		ground.Z + 0.25
	)
	camera.CFrame = CFrame.lookAt(eye, subject)
	camera.Focus = CFrame.new(subject)
	camera.FieldOfView = fov
end

return MenuScene
