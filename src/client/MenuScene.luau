local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local Cameras = require(script.Parent.MenuClubCameras)
local Gallery = require(script.Parent.MenuClubGallery)
local Rooms = require(script.Parent.MenuClubRooms)
local MenuPlayer = require(script.Parent.MenuPlayer)
local Venue = require(script.Parent.MenuVenue)

local MenuScene = {}
MenuScene.__index = MenuScene

local CUT_DARKNESS = 0.96
local sceneInk = Color3.fromRGB(11, 29, 25)
local ground = Venue.origin + Venue.playerPosition
local playerOrientation = CFrame.lookAt(ground, ground + Vector3.new(0.45, 0, -1))
local dusk = {
	ClockTime = 17.85,
	Brightness = 2.35,
	ExposureCompensation = 0.17,
	Ambient = Color3.fromRGB(114, 125, 133),
	OutdoorAmbient = Color3.fromRGB(129, 154, 165),
	EnvironmentDiffuseScale = 0.46,
	EnvironmentSpecularScale = 0.22,
}

local function trainingRoute(time: number): CFrame
	local angle = time * 0.59
	local position = Venue.origin + Vector3.new(-5.65 + math.cos(angle) * 3.35, 0.015, 13 + math.sin(angle) * 3.1)
	local direction = Vector3.new(-math.sin(angle) * 3.35, 0, math.cos(angle) * 3.1)
	return CFrame.lookAt(position, position + direction)
end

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
		NumberSequenceKeypoint.new(0, 0.54),
		NumberSequenceKeypoint.new(0.18, 0.98),
		NumberSequenceKeypoint.new(0.69, 1),
		NumberSequenceKeypoint.new(0.87, 0.80),
		NumberSequenceKeypoint.new(1, 0.32),
	})
	local venue, flags = Venue.new()
	Gallery.new(venue)
	Rooms.new(venue)
	local ball = venue:FindFirstChild("Ballon de présentation")
	local player = MenuPlayer.new(canvas, { parent = venue, transform = playerOrientation, ball = ball })
	local academyPlayer = MenuPlayer.new(canvas, {
		parent = venue,
		transform = trainingRoute(0),
		name = "Joueur à l’échauffement",
		sourceName = "H08",
		route = trainingRoute,
	})
	academyPlayer:setKit(Color3.fromRGB(42, 115, 111), Color3.fromRGB(213, 230, 211))
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "AtmosphereAccueil"
	atmosphere.Color = Color3.fromRGB(175, 198, 208)
	atmosphere.Decay = Color3.fromRGB(175, 146, 122)
	atmosphere.Density, atmosphere.Offset, atmosphere.Haze, atmosphere.Glare = 0.28, 0.10, 1.22, 0.09
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ÉtalonnageAccueil"
	grade.Saturation, grade.Contrast = -0.05, 0.07
	grade.TintColor = Color3.fromRGB(250, 254, 250)
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "HalosAccueil"
	bloom.Intensity, bloom.Threshold, bloom.Size = 0.14, 1.75, 20
	local focus = Instance.new("DepthOfFieldEffect")
	focus.Name = "ProfondeurAccueil"
	focus.FocusDistance, focus.InFocusRadius, focus.FarIntensity = 9.0, 24, 0.10
	local interiorShade = layer(canvas, "ContrasteDesRubriques", 1)
	shade(interiorShade, 0, {
		NumberSequenceKeypoint.new(0, 0.10),
		NumberSequenceKeypoint.new(0.54, 0.55),
		NumberSequenceKeypoint.new(0.74, 0.92),
		NumberSequenceKeypoint.new(1, 0.46),
	})
	local veil = layer(canvas, "FonduCamera", 1)
	local self = setmetatable({
		venue = venue,
		flags = flags,
		player = player,
		academyPlayer = academyPlayer,
		ball = ball,
		pitchBall = ball.CFrame,
		atmosphere = atmosphere,
		grade = grade,
		bloom = bloom,
		focus = focus,
		stadiumEffects = {},
		interiorShade = interiorShade,
		veil = veil,
		time = 0,
		ambientSample = 0,
		pointer = Vector2.zero,
		shot = "Pitch",
		requestedShot = "Pitch",
		darkness = 0,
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

function MenuScene:applyShot()
	local shot = self.shot
	local visible = self.visible == true
	local pitch = shot == "Pitch"
	local gallery = shot == "Gallery"
	local outdoor = pitch or shot == "Overview"
	local display = visible and (pitch or gallery)
	self.interiorShade.BackgroundTransparency = if pitch then 1 else 0.49
	self.focus.Enabled = outdoor
	if display then
		local galleryPosition = Venue.origin + Gallery.presentation
		local orientation = if gallery
			then CFrame.lookAt(galleryPosition, galleryPosition + Vector3.new(0.23, 0, -1))
			else playerOrientation
		self.ball.CFrame = if gallery
			then orientation * CFrame.new(0.68, self.ball.Size.X * 0.5, -0.62)
			else self.pitchBall
		self.player:place(orientation)
	end
	self.ball.Parent = if display then self.venue else nil
	self.player:setVisible(display, self.reducedMotion == true)
	self.academyPlayer:setVisible(visible and outdoor, self.reducedMotion == true)
end

function MenuScene:show(pageKey: string, reducedMotion: boolean): string
	local requested = Cameras.shotFor(pageKey)
	local motionChanged = reducedMotion ~= self.reducedMotion
	self.requestedShot, self.reducedMotion = requested, reducedMotion
	if reducedMotion or not self.visible then
		self.shot, self.darkness, self.veil.BackgroundTransparency = requested, 0, 1
		self:applyShot()
	elseif motionChanged then
		self:applyShot()
	end
	return Cameras.label(requested)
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
	self.shot, self.darkness, self.veil.BackgroundTransparency = self.requestedShot, 0, 1
	self:applyShot()
end

function MenuScene:update(dt: number)
	local camera = workspace.CurrentCamera
	if not self.visible or not camera then
		return
	end
	local frameTime = math.min(dt, 0.1)
	if self.shot ~= self.requestedShot then
		self.darkness = math.min(CUT_DARKNESS, self.darkness + frameTime * 9.6)
		if self.darkness >= CUT_DARKNESS then
			self.shot = self.requestedShot
			self:applyShot()
		end
	else
		self.darkness = math.max(0, self.darkness - frameTime * 5.0)
	end
	self.veil.BackgroundTransparency = 1 - self.darkness
	self.player:update(dt)
	self.academyPlayer:update(dt)
	local viewport = camera.ViewportSize
	local pointer = Vector2.zero
	if not self.reducedMotion and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		if mouse.X >= 0 and mouse.Y >= 0 and mouse.X <= viewport.X and mouse.Y <= viewport.Y then
			pointer = Vector2.new(mouse.X / math.max(viewport.X, 1) - 0.5, mouse.Y / math.max(viewport.Y, 1) - 0.5)
		end
	end
	local blend = 1 - math.exp(-frameTime * 3.2)
	self.pointer = if self.reducedMotion then Vector2.zero else self.pointer:Lerp(pointer, blend)
	if not self.reducedMotion then
		self.time += frameTime
		if self.shot == "Pitch" or self.shot == "Overview" or self.shot == "Tunnel" then
			self.ambientSample += dt
			if self.ambientSample >= 1 / 20 then
				self.ambientSample %= 1 / 20
				Venue.animate(self.flags, self.time)
			end
		end
	end
	local angle = if self.reducedMotion then 0 else self.time * math.pi / 25
	local aspect = viewport.X / math.max(viewport.Y, 1)
	local frame, fov, focusPoint = Cameras.frame(
		self.shot,
		Venue.origin,
		ground,
		aspect,
		math.sin(angle),
		math.sin(angle * 0.74),
		self.pointer
	)
	camera.CFrame = frame
	camera.Focus = CFrame.new(focusPoint)
	camera.FieldOfView = fov
end

return MenuScene
