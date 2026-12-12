local Architecture = {}

-- A separate client-side set, beyond the match stadium and its cameras.
Architecture.origin = Vector3.new(540, 0, 0)
Architecture.colors = table.freeze({
	pine = Color3.fromRGB(15, 44, 32),
	paper = Color3.fromRGB(228, 238, 230),
	signal = Color3.fromRGB(61, 232, 111),
	concrete = Color3.fromRGB(130, 139, 131),
	oak = Color3.fromRGB(137, 98, 68),
	metal = Color3.fromRGB(37, 49, 50),
	amber = Color3.fromRGB(255, 211, 157),
	glass = Color3.fromRGB(102, 143, 148),
})

function Architecture.group(parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name, model.Parent = name, parent
	return model
end

function Architecture.part(
	parent: Instance,
	name: string,
	size: Vector3,
	transform: CFrame,
	color: Color3,
	material: Enum.Material?,
	castsShadow: boolean?
): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, transform + Architecture.origin
	part.Color, part.Material = color, material or Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow = castsShadow == true
	part.Parent = parent
	return part
end

function Architecture.sign(
	part: BasePart,
	face: Enum.NormalId,
	text: string,
	color: Color3?,
	font: Enum.Font?,
	resolution: number?
): TextLabel
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = resolution or 38
	surface.LightInfluence, surface.MaxDistance = 0.18, 110
	surface.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size, label.TextScaled = UDim2.fromScale(1, 1), true
	label.Text, label.TextColor3, label.Font = text, color or Architecture.colors.paper, font or Enum.Font.Oswald
	label.Parent = surface
	return label
end

function Architecture.light(
	part: BasePart,
	face: Enum.NormalId,
	color: Color3,
	brightness: number,
	range: number,
	angle: number?,
	shadows: boolean?
): SpotLight
	local light = Instance.new("SpotLight")
	light.Face, light.Color = face, color
	light.Brightness, light.Range, light.Angle, light.Shadows = brightness, range, angle or 85, shadows == true
	light.Parent = part
	return light
end

return table.freeze(Architecture)
