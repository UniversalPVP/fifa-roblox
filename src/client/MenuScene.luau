local TweenService = game:GetService("TweenService")

local MenuArtwork = require(script.Parent.MenuArtwork)
local MenuPlayer = require(script.Parent.MenuPlayer)
local Theme = require(script.Parent.Theme)

local MenuScene = {}
MenuScene.__index = MenuScene

local TRANSITION = TweenInfo.new(0.23, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local center = UDim2.fromScale(0.5, 0.5)

local function layer(parent, name, color, transparency)
	local result = Instance.new("Frame")
	result.Name = name
	result.Size = UDim2.fromScale(1, 1)
	result.BackgroundColor3 = color
	result.BackgroundTransparency = transparency
	result.BorderSizePixel = 0
	result.Interactable = false
	result.Parent = parent
	return result
end

local function shade(frame, rotation, stops)
	local points = {}
	for index, stop in ipairs(stops) do
		points[index] = NumberSequenceKeypoint.new(stop[1], stop[2])
	end
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation
	gradient.Transparency = NumberSequence.new(points)
	gradient.Parent = frame
end

function MenuScene.new(parent)
	local canvas = layer(parent, "ArrierePlan", Theme.ink, 0.60)
	canvas.ClipsDescendants = true
	local art = layer(canvas, "Panorama", Theme.ink, 1)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = center
	art.Size = UDim2.fromScale(1.045, 1.045)

	local picture = Instance.new("ImageLabel")
	picture.Name = "Illustration"
	picture.Size = UDim2.fromScale(1, 1)
	picture.ScaleType = Enum.ScaleType.Crop
	picture.BackgroundTransparency = 1
	picture.Interactable = false
	picture.Parent = art
	MenuArtwork.attach(picture)

	local left = layer(canvas, "OmbreNavigation", Theme.ink, 0)
	left.ZIndex = 2
	shade(left, 0, {
		{ 0, 0.10 },
		{ 0.23, 0.24 },
		{ 0.43, 0.47 },
		{ 0.66, 0.85 },
		{ 1, 1 },
	})
	local edges = layer(canvas, "OmbreVerticale", Theme.ink, 0)
	edges.ZIndex = 2
	shade(edges, 90, {
		{ 0, 0.48 },
		{ 0.20, 0.85 },
		{ 0.50, 1 },
		{ 0.75, 0.78 },
		{ 1, 0.07 },
	})
	local player = MenuPlayer.new(canvas)
	player.view.AnchorPoint = Vector2.new(0.5, 0.5)
	player.view.Position = UDim2.fromScale(0.79, 0.51)
	player.view.Size = UDim2.fromScale(0.36, 0.67)
	player.view.ZIndex = 3
	local veil = layer(canvas, "VoileInterieur", Theme.ink, 1)
	veil.ZIndex = 4

	return setmetatable({
		art = art,
		player = player,
		veil = veil,
		time = 0,
		visible = true,
	}, MenuScene)
end

function MenuScene:show(pageKey: string, reducedMotion: boolean)
	local transparency = if pageKey == "Match" then 1 elseif pageKey == "MatchSetup" then 0.63 else 0.47
	if transparency == self.transparency and reducedMotion == self.reducedMotion then
		return
	end
	local animate = self.transparency ~= nil and not reducedMotion
	self.transparency, self.reducedMotion = transparency, reducedMotion
	if self.transition then
		self.transition:Cancel()
	end
	if animate then
		self.transition = TweenService:Create(self.veil, TRANSITION, { BackgroundTransparency = transparency })
		self.transition:Play()
	else
		self.veil.BackgroundTransparency = transparency
	end
	if reducedMotion then
		self.art.Position = center
	end
	self.player:setVisible(self.visible, reducedMotion)
end

function MenuScene:setVisible(visible: boolean)
	self.visible = visible
	self.player:setVisible(visible, self.reducedMotion == true)
end

function MenuScene:update(dt: number)
	if not self.visible then
		return
	end
	self.player:update(dt)
	if self.reducedMotion then
		return
	end
	self.time = (self.time + dt) % 70
	local phase = self.time * math.pi / 35
	self.art.Position = UDim2.fromScale(0.5 + 0.007 * math.sin(phase), 0.5 + 0.005 * math.sin(phase * 2))
end

return MenuScene
