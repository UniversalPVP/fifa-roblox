local Venue = {}

local concrete = Color3.fromRGB(100, 110, 117)
local metal = Color3.fromRGB(36, 46, 61)
local roof = Color3.fromRGB(59, 70, 81)
local seat = Color3.fromRGB(41, 64, 83)
local amber = Color3.fromRGB(237, 174, 60)
local chalk = Color3.fromRGB(230, 236, 214)
local turf = { Color3.fromRGB(78, 123, 52), Color3.fromRGB(72, 114, 48) }
local origin = Vector3.new(540, 0, 0)

local function block(parent, name, size, transform, color, material)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, transform + origin
	part.Material, part.Color = material or Enum.Material.SmoothPlastic, color
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function beam(model, label, first, last, thickness, color)
	return block(
		model,
		label,
		Vector3.new(thickness, thickness, (first - last).Magnitude),
		CFrame.lookAt((first + last) / 2, last),
		color,
		Enum.Material.Metal
	)
end

local function net(parent, x, z)
	local white = Color3.fromRGB(220, 226, 221)
	local frameHeight, frameWidth, depth = 4.5, 13.5, 3.2
	local left, right = x - frameWidth / 2, x + frameWidth / 2
	for _, post in { left, right } do
		beam(parent, "Poteau", Vector3.new(post, 0, z), Vector3.new(post, frameHeight, z), 0.16, white)
		beam(
			parent,
			"Filet latéral",
			Vector3.new(post, frameHeight, z),
			Vector3.new(post, 0, z + depth),
			0.045,
			white
		)
	end
	beam(
		parent,
		"Transversale",
		Vector3.new(left, frameHeight, z),
		Vector3.new(right, frameHeight, z),
		0.16,
		white
	)
	local twine = Color3.fromRGB(173, 186, 168)
	for line = 0, 18 do
		local offset = left + line * frameWidth / 18
		beam(parent, "Filet", Vector3.new(offset, frameHeight, z), Vector3.new(offset, 0, z + depth), 0.021, twine)
	end
	for line = 1, 7 do
		local h = frameHeight * line / 8
		local back = z + depth * (1 - line / 8)
		beam(parent, "Filet", Vector3.new(left, h, back), Vector3.new(right, h, back), 0.022, twine)
	end
end

local function grandstand(parent)
	local model = Instance.new("Model")
	model.Name, model.Parent = "Tribune du Méridien", parent
	local centerX, frontZ, width = 29, 66, 78
	block(model, "Soubassement", Vector3.new(width, 2.3, 17), CFrame.new(centerX, 1.15, frontZ + 7.3), concrete)
	for step = 0, 5 do
		local y, z = 2.3 + step * 0.82, frontZ + 1.0 + step * 2.25
		block(model, "Gradin", Vector3.new(width, 1.11, 2.45), CFrame.new(centerX, y, z), concrete)
		for i = 0, 28 do
			if i % 10 ~= 9 then
				local x = centerX + (i - 14) * 2.52
				block(model, "Assise", Vector3.new(1.58, 0.31, 1.08), CFrame.new(x, y + 0.72, z - 0.4), seat)
				block(model, "Dossier", Vector3.new(1.65, 0.76, 0.20), CFrame.new(x, y + 1.23, z + 0.13), seat)
			end
		end
	end
	block(model, "Club-house", Vector3.new(width, 7.4, 10), CFrame.new(centerX, 9.25, 82), metal)
	for i = -7, 7 do
		local x = centerX + i * 4.9
		local glazing = block(
			model,
			"Verrière",
			Vector3.new(4.7, 4.3, 0.21),
			CFrame.new(x, 9.8, 76.9),
			Color3.fromRGB(107, 141, 160),
			Enum.Material.Glass
		)
		glazing.Reflectance = 0.12
	end
	local cover = CFrame.new(centerX, 14.6, 70.7) * CFrame.Angles(math.rad(-5), 0, 0)
	block(model, "Auvent", Vector3.new(width + 4, 0.54, 28.7), cover, roof, Enum.Material.Metal)
	block(
		model,
		"Liseré",
		Vector3.new(width + 4, 0.32, 0.46),
		cover * CFrame.new(0, -0.07, -14.2),
		amber,
		Enum.Material.Metal
	)
	for i = -3, 3 do
		local x = centerX + i * 12
		beam(model, "Porte-à-faux", Vector3.new(x, 8, 76.9), Vector3.new(x, 13.2, 57), 0.58, metal)
		block(model, "Renfort", Vector3.new(0.7, 0.7, 27.5), cover * CFrame.new(i * 12, -0.62, 0), metal)
	end
end

function Venue.new()
	local scene = Instance.new("Folder")
	scene.Name = "PleinAxeAccueil"
	block(
		scene,
		"Terrain annexe",
		Vector3.new(370, 0.75, 320),
		CFrame.new(0, -0.5, 68),
		turf[1],
		Enum.Material.Grass
	)
	for stripe = -7, 7 do
		block(
			scene,
			"Tonte",
			Vector3.new(8, 0.18, 131),
			CFrame.new(stripe * 8, -0.09, 41),
			turf[stripe % 2 + 1],
			Enum.Material.Grass
		)
	end
	block(
		scene,
		"Ligne blanche",
		Vector3.new(45, 0.018, 0.105),
		CFrame.new(9, 0.012, -5) * CFrame.Angles(0, -0.09, 0),
		chalk
	)
	block(scene, "Ligne de but", Vector3.new(42, 0.018, 0.11), CFrame.new(10, 0.012, 46), chalk)
	net(scene, 8, 46)
	grandstand(scene)

	local ballPosition = Vector3.new(-2.01, 0.275, -3.1)
	local ball = block(scene, "Ballon de présentation", Vector3.one * 0.54, CFrame.new(ballPosition), chalk)
	ball.Shape = Enum.PartType.Ball
	for _, normal in
		{
			Vector3.yAxis,
			Vector3.new(0.65, 0.49, -0.58),
			Vector3.new(-0.88, 0.28, -0.35),
			Vector3.new(0.1, -0.36, -0.92),
		}
	do
		local direction = normal.Unit
		local center = ballPosition + direction * 0.269
		local panel = block(
			ball,
			"Panneau",
			Vector3.new(0.155, 0.155, 0.035),
			CFrame.lookAt(center, center + direction),
			metal
		)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = panel
	end
	local source = block(scene, "Éclairage du joueur", Vector3.one, CFrame.new(-5, 6, -6.2), chalk)
	source.Transparency, source.CastShadow = 1, false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 231, 195)
	light.Range, light.Brightness = 16, 1.35
	light.Parent = source

	for _, x in { -32, 67 } do
		for row = 0, 5 do
			local z = 32 + row * 16
			block(scene, "Potelet", Vector3.new(0.45, 2.26, 0.45), CFrame.new(x, 1.13, z), metal)
			block(scene, "Main courante", Vector3.new(0.14, 0.20, 16), CFrame.new(x, 2.25, z + 8), metal)
		end
	end
	for i = 0, 13 do
		local x, z = -96 + i * 13.6, 114 + math.sin(i * 2.5) * 6
		local size = 8.5 + math.cos(i * 3) * 2.3
		block(scene, "Tronc", Vector3.new(0.7, size, 0.7), CFrame.new(x, size / 2, z), metal, Enum.Material.Wood)
		for layer = 1, 3 do
			local crown = block(
				scene,
				"Cime",
				Vector3.one * (size * (0.72 - (layer - 1) * 0.15)),
				CFrame.new(x, size * (0.47 + layer * 0.18), z) * CFrame.Angles(0, layer * 0.7, 0),
				Color3.fromRGB(52 + layer * 4, 74 + layer * 4, 53 + layer * 4),
				Enum.Material.LeafyGrass
			)
			crown.Shape = Enum.PartType.Ball
		end
	end
	return scene
end

Venue.origin = origin

return Venue
