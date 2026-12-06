local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local MenuPlayer = require(script.Parent.MenuPlayer)
local Venue = require(script.Parent.MenuVenue)
local Theme = require(script.Parent.Theme)

local MenuScene = {}
MenuScene.__index = MenuScene

local TRANSITION = TweenInfo.new(0.19, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local ground = Venue.origin + Venue.playerPosition
local playerOrientation = CFrame.lookAt(ground, ground + Vector3.new(0.58, 0, -1))
local dusk = {
	ClockTime = 17.79,
	Brightness = 2.1,
	ExposureCompensation = 0.28,
	Ambient = Color3.fromRGB(143, 149, 164),
	OutdoorAmbient = Color3.fromRGB(144, 153, 180),
	EnvironmentDiffuseScale = 0.37,
	EnvironmentSpecularScale = 0.29,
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
		NumberSequenceKeypoint.new(0, 0.16),
		NumberSequenceKeypoint.new(0.25, 0.33),
		NumberSequenceKeypoint.new(0.44, 0.63),
		NumberSequenceKeypoint.new(0.69, 0.97),
		NumberSequenceKeypoint.new(1, 1),
	})
	local edges = layer(canvas, "OmbreVerticale", 0)
	shade(edges, 90, {
		NumberSequenceKeypoint.new(0, 0.74),
		NumberSequenceKeypoint.new(0.32, 0.97),
		NumberSequenceKeypoint.new(0.66, 1),
		NumberSequenceKeypoint.new(1, 0.32),
	})
	local venue, flags = Venue.new()
	local ball = venue:FindFirstChild("Ballon de présentation")
	local player = MenuPlayer.new(canvas, { parent = venue, transform = playerOrientation, ball = ball })
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AtmosphereAccueil"
	atmosphere.Color = Color3.fromRGB(185, 204, 244)
	atmosphere.Decay = Color3.fromRGB(157, 145, 174)
	atmosphere.Density, atmosphere.Offset, atmosphere.Haze, atmosphere.Glare = 0.285, 0.16, 1.88, 0.20
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ÉtalonnageAccueil"
	grade.Saturation, grade.Contrast = -0.11, 0.045
	grade.TintColor = Color3.fromRGB(248, 246, 255)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "HalosAccueil"
	bloom.Intensity, bloom.Threshold, bloom.Size = 0.20, 1.8, 23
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
		veil = veil,
		time = 0,
		ambientSample = 0,
		home = true,
	}, MenuScene)
	self:setVisible(true)
	canvas.Destroying:Once(function()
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
	local transparency = if pageKey == "Match" then 1 elseif pageKey == "MatchSetup" then 0.55 else 0.43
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

function MenuScene:setVisible(visible: boolean)
	if self.visible == visible then
		return
	end
	self.visible = visible
	self.venue.Parent = if visible then workspace else nil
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
	self.player:setVisible(visible and self.home, self.reducedMotion == true)
end

function MenuScene:update(dt: number)
	local camera = workspace.CurrentCamera
	if not self.visible or not camera then
		return
	end
	self.player:update(dt)
	if not self.reducedMotion then
		self.time += math.min(dt, 0.1)
		self.ambientSample += dt
		if self.ambientSample >= 1 / 20 then
			self.ambientSample %= 1 / 20
			Venue.animate(self.flags, self.time)
		end
	end
	local angle = self.time * math.pi / 22
	local drift = math.sin(angle)
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local fov = 39
	local portrait = aspect < 1
	local distance = if portrait then 14.8 else 9.6 + math.clamp((1.22 - aspect) * 2.2, 0, 1.5)
	local offset = if portrait then 0.21 else math.clamp(0.135 + aspect * 0.064, 0.17, 0.249)
	local shift = math.tan(math.rad(fov / 2)) * distance * math.min(aspect, 3.2) * offset * 2
	local x = ground.X + shift + drift * 0.22
	local eye = Vector3.new(x, 2.24 + math.sin(angle * 0.74) * 0.095, ground.Z - distance - drift * 0.14)
	local subject = Vector3.new(x + drift * 0.13, if portrait then 0.72 else 1.98, ground.Z + 0.25)
	camera.CFrame = CFrame.lookAt(eye, subject)
	camera.Focus = CFrame.new(subject)
	camera.FieldOfView = fov
end

return MenuScene
