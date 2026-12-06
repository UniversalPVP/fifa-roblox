local TweenService = game:GetService("TweenService")

local MenuArtwork = require(script.Parent.MenuArtwork)
local Theme = require(script.Parent.Theme)

local MenuScene = {}
MenuScene.__index = MenuScene

local HOME_POSITION = UDim2.fromScale(1.02, 0.51)
local DETAIL_POSITION = UDim2.fromScale(1.045, 0.49)
local HOME_TINT = Color3.new(1, 1, 1)
local DETAIL_TINT = Color3.fromRGB(178, 203, 211)
local TRANSITION = TweenInfo.new(0.42, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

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
	local canvas = layer(parent, "ArrierePlan", Theme.ink, 0.21)
	canvas.ClipsDescendants = true
	local art = layer(canvas, "Panorama", Theme.ink, 1)
	art.AnchorPoint = Vector2.new(1, 0.5)
	art.Position = HOME_POSITION

	local picture = Instance.new("ImageLabel")
	picture.Name = "Illustration"
	picture.Size = UDim2.fromScale(1, 1)
	picture.ScaleType = Enum.ScaleType.Crop
	picture.BackgroundTransparency = 1
	picture.Interactable = false
	picture.Parent = art
	MenuArtwork.attach(picture)

	local join = layer(art, "BordDuStade", Theme.ink, 0)
	shade(join, 0, {
		{ 0, 0.02 },
		{ 0.08, 0.18 },
		{ 0.27, 0.84 },
		{ 0.44, 1 },
		{ 1, 1 },
	})
	local left = layer(canvas, "OmbreNavigation", Theme.ink, 0)
	shade(left, 0, {
		{ 0, 0.02 },
		{ 0.17, 0.17 },
		{ 0.34, 0.56 },
		{ 0.55, 0.94 },
		{ 1, 1 },
	})
	local edges = layer(canvas, "OmbreVerticale", Theme.ink, 0)
	shade(edges, 90, {
		{ 0, 0.32 },
		{ 0.16, 0.96 },
		{ 0.58, 1 },
		{ 0.79, 0.65 },
		{ 1, 0.09 },
	})
	local veil = layer(canvas, "VoileInterieur", Theme.ink, 1)

	local function fit()
		local viewport = canvas.AbsoluteSize
		if viewport.Y > 0 then
			-- At 16:9 and wider, preserve the player's head above the tighter crop.
			local width = math.ceil(math.min(viewport.X * 1.07, viewport.Y * 1.58))
			art.Size = UDim2.new(0, width, 1.06, 0)
		end
	end
	fit()
	canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	return setmetatable({
		art = art,
		picture = picture,
		veil = veil,
		transitions = {},
	}, MenuScene)
end

function MenuScene:show(pageKey: string, reducedMotion: boolean)
	local home = pageKey == "Match"
	local transparency = if home then 1 elseif pageKey == "MatchSetup" then 0.67 else 0.48
	if transparency == self.transparency and reducedMotion == self.reducedMotion then
		return
	end
	local animate = self.transparency ~= nil and not reducedMotion
	self.transparency, self.reducedMotion = transparency, reducedMotion
	for _, tween in ipairs(self.transitions) do
		tween:Cancel()
	end
	table.clear(self.transitions)
	local position = if home then HOME_POSITION else DETAIL_POSITION
	local tint = if home then HOME_TINT else DETAIL_TINT
	if animate then
		self.transitions[1] = TweenService:Create(self.art, TRANSITION, { Position = position })
		self.transitions[2] = TweenService:Create(self.picture, TRANSITION, { ImageColor3 = tint })
		self.transitions[3] = TweenService:Create(self.veil, TRANSITION, { BackgroundTransparency = transparency })
		for _, tween in ipairs(self.transitions) do
			tween:Play()
		end
	else
		self.art.Position = position
		self.picture.ImageColor3 = tint
		self.veil.BackgroundTransparency = transparency
	end
end

return MenuScene
