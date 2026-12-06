local UIIcons = {}

-- Paths are defined in a 24-point square and drawn with Roblox UI primitives.
local paths = {
	Play = { { 8, 4, 20, 12, 8, 20, 8, 4 } },
	Pause = { { 8, 5, 8, 19 }, { 16, 5, 16, 19 } },
	ChevronRight = { { 9, 6, 15, 12, 9, 18 } },
	ArrowLeft = { { 10, 5, 3, 12, 10, 19 }, { 3, 12, 21, 12 } },
	Swap = { { 3, 8, 20, 8, 16, 4 }, { 21, 16, 4, 16, 8, 20 } },
	Pitch = {
		{ 2, 5, 22, 5, 22, 19, 2, 19, 2, 5 },
		{ 12, 5, 12, 19 },
		{ 2, 9, 5, 9, 5, 15, 2, 15 },
		{ 22, 9, 19, 9, 19, 15, 22, 15 },
	},
	Briefcase = {
		{ 3, 8, 21, 8, 21, 20, 3, 20, 3, 8 },
		{ 8, 8, 8, 4, 16, 4, 16, 8 },
		{ 3, 12, 9, 14, 15, 14, 21, 12 },
	},
	Player = { { 4, 21, 4, 18, 7, 15, 17, 15, 20, 18, 20, 21 } },
	Shield = { { 12, 3, 21, 6, 20, 14, 17, 18, 12, 22, 7, 18, 4, 14, 3, 6, 12, 3 }, { 8, 12, 11, 15, 16, 9 } },
	Target = { { 12, 2, 12, 5 }, { 12, 19, 12, 22 }, { 2, 12, 5, 12 }, { 19, 12, 22, 12 } },
	Settings = {
		{ 3, 6, 21, 6 },
		{ 3, 12, 21, 12 },
		{ 3, 18, 21, 18 },
		{ 8, 4, 8, 8 },
		{ 16, 10, 16, 14 },
		{ 11, 16, 11, 20 },
	},
	Gamepad = {
		{ 6, 6, 18, 6, 21, 9, 22, 16, 20, 19, 15, 15, 9, 15, 4, 19, 2, 16, 3, 9, 6, 6 },
		{ 5, 10, 11, 10 },
		{ 8, 7, 8, 13 },
		{ 15, 10, 16, 10 },
		{ 18, 12, 19, 12 },
	},
	Sound = {
		{ 3, 9, 7, 9, 12, 5, 12, 19, 7, 15, 3, 15, 3, 9 },
		{ 16, 8, 18, 12, 16, 16 },
		{ 19, 5, 22, 12, 19, 19 },
	},
	Camera = { { 3, 7, 16, 7, 16, 17, 3, 17, 3, 7 }, { 16, 10, 21, 7, 21, 17, 16, 14 } },
	Stats = { { 3, 3, 3, 21, 22, 21 }, { 8, 17, 8, 12 }, { 13, 17, 13, 8 }, { 18, 17, 18, 5 } },
	Clock = { { 12, 6, 12, 12, 16, 14 } },
	Flag = { { 5, 21, 5, 3, 20, 3, 16, 8, 20, 13, 5, 13 } },
	Whistle = { { 3, 10, 19, 5, 21, 9, 15, 13, 15, 17, 11, 21, 5, 20, 2, 16, 3, 10 }, { 6, 13, 10, 12 } },
	Bolt = { { 13, 2, 5, 14, 11, 14, 10, 22, 20, 9, 14, 9, 13, 2 } },
}
local circles = {
	Player = { { 12, 7, 4 } },
	Target = { { 12, 12, 8 }, { 12, 12, 2 } },
	Clock = { { 12, 12, 9 } },
}

function UIIcons.mount(parent, name: string, x: number, y: number, size: number, color: Color3): Frame
	local icon = Instance.new("Frame")
	icon.Name = "Icone" .. name
	icon.BackgroundTransparency, icon.Interactable = 1, false
	icon.Position, icon.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(size, size)
	icon.ZIndex = parent.ZIndex
	icon.Parent = parent
	local thickness = math.max(1.25, size / 13)
	for _, path in paths[name] or {} do
		for i = 1, #path - 2, 2 do
			local a = Vector2.new(path[i], path[i + 1]) * (size / 24)
			local b = Vector2.new(path[i + 2], path[i + 3]) * (size / 24)
			local middle, delta = (a + b) * 0.5, b - a
			local segment = Instance.new("Frame")
			segment.Name = "Trait"
			segment.BackgroundColor3, segment.BorderSizePixel, segment.Interactable = color, 0, false
			segment.AnchorPoint = Vector2.new(0.5, 0.5)
			segment.Position = UDim2.fromOffset(middle.X, middle.Y)
			segment.Size = UDim2.fromOffset(delta.Magnitude + thickness * 0.3, thickness)
			segment.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			segment.ZIndex = icon.ZIndex
			segment.Parent = icon
		end
	end
	for _, ring in circles[name] or {} do
		local shape = Instance.new("Frame")
		shape.Name = "Cercle"
		shape.BackgroundTransparency, shape.Interactable = 1, false
		shape.AnchorPoint = Vector2.new(0.5, 0.5)
		shape.Position = UDim2.fromScale(ring[1] / 24, ring[2] / 24)
		shape.Size = UDim2.fromScale(ring[3] / 12, ring[3] / 12)
		shape.ZIndex = icon.ZIndex
		shape.Parent = icon
		local corner = Instance.new("UICorner")
		corner.CornerRadius, corner.Parent = UDim.new(0.5, 0), shape
		local stroke = Instance.new("UIStroke")
		stroke.Color, stroke.Thickness, stroke.Parent = color, thickness, shape
	end
	return icon
end

return UIIcons
