local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local MenuPlayer = require(script.Parent.MenuPlayer)
local Venue = require(script.Parent.MenuVenue)
local Theme = require(script.Parent.Theme)

local MenuScene = {}
MenuScene.__index = MenuScene

local TRANSITION = TweenInfo.new(0.19, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local ground = Venue.origin + Vector3.new(-3.22, 0.016, -2.7)
local playerOrientation = CFrame.lookAt(ground, ground + Vector3.new(0.20, 0, -1))
local dusk = {
	ClockTime = 17.72,
	Brightness = 1.7,
	ExposureCompensation = 0.06,
	Ambient = Color3.fromRGB(128, 132, 150),
	OutdoorAmbient = Color3.fromRGB(111, 130, 148),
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
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.24, 0.27),
		NumberSequenceKeypoint.new(0.43, 0.60),
		NumberSequenceKeypoint.new(0.68, 0.93),
		NumberSequenceKeypoint.new(1, 1),
	})
	local edges = layer(canvas, "OmbreVerticale", 0)
	shade(edges, 90, {
		NumberSequenceKeypoint.new(0, 0.54),
		NumberSequenceKeypoint.new(0.40, 0.91),
		NumberSequenceKeypoint.new(0.68, 1),
		NumberSequenceKeypoint.new(1, 0.18),
	})
	local venue = Venue.new()
	local player = MenuPlayer.new(canvas, { parent = venue, transform = playerOrientation })
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AtmosphereAccueil"
	atmosphere.Color = Color3.fromRGB(179, 207, 240)
	atmosphere.Decay = Color3.fromRGB(124, 150, 195)
	atmosphere.Density, atmosphere.Offset, atmosphere.Haze, atmosphere.Glare = 0.25, 0.13, 1.22, 0.13
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ÉtalonnageAccueil"
	grade.Saturation, grade.Contrast = -0.085, 0.075
	grade.TintColor = Color3.fromRGB(219, 238, 255)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "HalosAccueil"
	bloom.Intensity, bloom.Threshold, bloom.Size = 0.25, 0.86, 22
	local veil = layer(canvas, "VoileInterieur", 1)
	local self = setmetatable({
		venue = venue,
		player = player,
		ball = venue:FindFirstChild("Ballon de présentation"),
		atmosphere = atmosphere,
		grade = grade,
		bloom = bloom,
		veil = veil,
		time = 0,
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
	end)
	return self
end

function MenuScene:show(pageKey: string, reducedMotion: boolean)
	local transparency = if pageKey == "Match" then 1 elseif pageKey == "MatchSetup" then 0.57 else 0.42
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
		self.time = (self.time + dt) % 60
	end
	local drift = if self.reducedMotion then 0 else math.sin(self.time * math.pi / 30)
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local fov = 39
	local shift = math.tan(math.rad(fov / 2)) * (ground.Z + 13.2) * math.min(aspect, 2.45) * 0.55
	local x = (ground - Venue.origin).X + shift + drift * 0.20
	local eye = Venue.origin + Vector3.new(x, 2.37, -13.33 - drift * 0.11)
	local subject = Venue.origin + Vector3.new(x + drift * 0.1, 1.88, 5)
	camera.CFrame = CFrame.lookAt(eye, subject)
	camera.Focus = CFrame.new(subject)
	camera.FieldOfView = fov
end

return MenuScene
