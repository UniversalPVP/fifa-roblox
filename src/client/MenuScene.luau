local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local MenuPlayer = require(script.Parent.MenuPlayer)
local Venue = require(script.Parent.MenuVenue)
local Theme = require(script.Parent.Theme)

local MenuScene = {}
MenuScene.__index = MenuScene

local TRANSITION = TweenInfo.new(0.19, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local ground = Venue.origin + Vector3.new(-3.2, 0.016, -2.7)
local playerOrientation = CFrame.lookAt(ground, ground + Vector3.new(0.20, 0, -1))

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
		NumberSequenceKeypoint.new(0, 0.09),
		NumberSequenceKeypoint.new(0.24, 0.20),
		NumberSequenceKeypoint.new(0.44, 0.47),
		NumberSequenceKeypoint.new(0.68, 0.91),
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
	atmosphere.Color = Color3.fromRGB(180, 201, 220)
	atmosphere.Decay = Color3.fromRGB(138, 146, 174)
	atmosphere.Density, atmosphere.Offset, atmosphere.Haze = 0.18, 0.23, 0.90
	local veil = layer(canvas, "VoileInterieur", 1)
	local self = setmetatable({
		venue = venue,
		player = player,
		ball = venue:FindFirstChild("Ballon de présentation"),
		atmosphere = atmosphere,
		veil = veil,
		time = 0,
		home = true,
	}, MenuScene)
	self:setVisible(true)
	canvas.Destroying:Once(function()
		if self.ball and not self.ball.Parent then
			self.ball:Destroy()
		end
		venue:Destroy()
		atmosphere:Destroy()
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
	self.player:setVisible(visible and self.home, self.reducedMotion == true)
end

function MenuScene:update(dt: number)
	local camera = workspace.CurrentCamera
	if not self.visible or not camera then
		return
	end
	self.player:update(dt)
	if not self.reducedMotion then
		self.time = (self.time + dt) % 40
	end
	local sway = if self.reducedMotion then 0 else math.sin(self.time * math.pi / 20) * 0.21
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local fov = 39
	local shift = math.tan(math.rad(fov / 2)) * (ground.Z + 13.2) * math.min(aspect, 2.45) * 0.55
	local x = (ground - Venue.origin).X + shift + sway
	local eye = Venue.origin + Vector3.new(x, 2.39, -13.2)
	local subject = Venue.origin + Vector3.new(x, 1.90, 5)
	camera.CFrame = CFrame.lookAt(eye, subject)
	camera.Focus = CFrame.new(subject)
	camera.FieldOfView = fov
end

return MenuScene
