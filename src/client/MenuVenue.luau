local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local FootballModel = require(Shared.FootballModel)

local Venue = {}

local concrete = Color3.fromRGB(121, 127, 131)
local metal = Color3.fromRGB(36, 49, 63)
local roof = Color3.fromRGB(69, 84, 96)
local seat = Color3.fromRGB(52, 73, 87)
local trim = Color3.fromRGB(127, 197, 181)
local amber = Color3.fromRGB(255, 213, 158)
local chalk = Color3.fromRGB(220, 229, 212)
local turf = { Color3.fromRGB(81, 117, 67), Color3.fromRGB(71, 108, 61) }
local origin = Vector3.new(540, 0, 0)
local playerPosition = Vector3.new(-3.22, 0.015, -2.7)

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

local function pitchLine(parent, first, last, thickness)
	local start = Vector3.new(first.X, 0.017, first.Y)
	local finish = Vector3.new(last.X, 0.017, last.Y)
	local mid = (start + finish) * 0.5
	return block(
		parent,
		"Marquage",
		Vector3.new(thickness or 0.10, 0.018, (start - finish).Magnitude),
		CFrame.lookAt(mid, finish),
		chalk
	)
end

local function projector(parent, position, target, brightness)
	local group = Instance.new("Model")
	group.Name, group.Parent = "Projecteurs", parent
	local base = Vector3.new(position.X, 0, position.Z)
	beam(group, "Mât", base, position, 0.53, metal)
	local aiming = CFrame.lookAt(position, target)
	beam(
		group,
		"Renfort du mât",
		Vector3.new(base.X, 0.52, base.Z),
		Vector3.new(base.X, position.Y * 0.62, base.Z),
		0.72,
		metal
	)
	block(
		group,
		"Ancrage",
		Vector3.new(1.45, 0.34, 1.45),
		CFrame.new(base + Vector3.yAxis * 0.17),
		concrete,
		Enum.Material.Concrete
	)
	for row = 0, 1 do
		block(
			group,
			"Traverse",
			Vector3.new(5.96, 0.21, 0.30),
			aiming * CFrame.new(0, row * 0.93, 0.27),
			roof,
			Enum.Material.Metal
		)
		for column = 0, 3 do
			local housing = aiming * CFrame.new((column - 1.5) * 1.43, row * 0.93, 0)
			block(group, "Capot", Vector3.new(1.35, 0.82, 0.40), housing, metal, Enum.Material.Metal)
			for cell = -1, 1 do
				local lens = block(
					group,
					"Diffuseur LED",
					Vector3.new(0.35, 0.64, 0.07),
					housing * CFrame.new(cell * 0.39, 0, -0.233),
					Color3.fromRGB(220, 240, 249),
					Enum.Material.Neon
				)
				lens.CastShadow = false
			end
		end
	end
	local source = block(group, "Éclairage de la pelouse", Vector3.one, aiming, roof)
	source.Transparency, source.CastShadow = 1, false
	local light = Instance.new("SpotLight")
	light.Color = Color3.fromRGB(182, 219, 247)
	light.Face, light.Angle, light.Range = Enum.NormalId.Front, 96, 60
	light.Brightness = brightness
	light.Parent = source
end

local function lightPlayer(scene, name, position, color, range, brightness, shadows)
	local source = block(scene, name, Vector3.one, CFrame.new(position), chalk)
	source.Transparency, source.CastShadow = 1, false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, range, brightness, shadows
	light.Parent = source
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
	model.Name, model.Parent = "Pavillon du Méridien", parent
	local centerX, frontZ, width = 27, 49, 56
	local rearZ = frontZ + 14.5
	block(
		model,
		"Soubassement",
		Vector3.new(width, 1.45, 16),
		CFrame.new(centerX, 0.725, frontZ + 7.0),
		concrete,
		Enum.Material.Concrete
	)
	for step = 0, 4 do
		local y, z = 1.43 + step * 0.68, frontZ + 1.0 + step * 2.15
		block(
			model,
			"Gradin",
			Vector3.new(width, 0.93, 2.4),
			CFrame.new(centerX, y, z),
			concrete,
			Enum.Material.Concrete
		)
		for i = 0, 22 do
			if i % 8 ~= 7 then
				local x = centerX + (i - 11) * 2.41
				block(model, "Assise", Vector3.new(1.58, 0.31, 1.08), CFrame.new(x, y + 0.72, z - 0.4), seat)
				block(model, "Dossier", Vector3.new(1.65, 0.76, 0.20), CFrame.new(x, y + 1.23, z + 0.13), seat)
			end
		end
	end
	block(model, "Club-house", Vector3.new(width, 7.2, 9.65), CFrame.new(centerX, 7.74, rearZ), metal)
	local facadeZ = rearZ - 4.87
	for i = -5, 5 do
		local x = centerX + i * 4.78
		local pane = block(
			model,
			"Verrière",
			Vector3.new(4.47, 3.8, 0.16),
			CFrame.new(x, 8.44, facadeZ),
			if i % 4 == 2 then Color3.fromRGB(61, 90, 116) else Color3.fromRGB(167, 146, 111),
			Enum.Material.SmoothPlastic
		)
		pane.Reflectance = 0.07
		pane.CastShadow = false
		block(
			model,
			"Montant de verrière",
			Vector3.new(0.12, 3.82, 0.21),
			CFrame.new(x + 0.48, 8.44, facadeZ - 0.09),
			metal,
			Enum.Material.Metal
		)
		block(
			model,
			"Ligne de verrière",
			Vector3.new(4.47, 0.09, 0.22),
			CFrame.new(x, 7.70, facadeZ - 0.10),
			metal,
			Enum.Material.Metal
		)
		if i % 4 ~= 2 then
			block(
				model,
				"Réglette intérieure",
				Vector3.new(3.6, 0.088, 0.06),
				CFrame.new(x, 9.65, facadeZ - 0.14),
				amber,
				Enum.Material.Neon
			)
		end
	end
	local cover = CFrame.new(centerX, 11.56, rearZ - 4.54) * CFrame.Angles(math.rad(-4), 0, 0)
	block(model, "Auvent", Vector3.new(width + 4, 0.54, 24.7), cover, roof, Enum.Material.Metal)
	block(
		model,
		"Bandeau structurel",
		Vector3.new(width + 4, 0.62, 0.44),
		cover * CFrame.new(0, -0.07, -12.22),
		metal,
		Enum.Material.Metal
	)
	block(
		model,
		"Bandeau lumineux",
		Vector3.new(width + 3.6, 0.08, 0.05),
		cover * CFrame.new(0, -0.29, -12.46),
		amber,
		Enum.Material.Neon
	)
	for i = -3, 3 do
		local x = centerX + i * 8.9
		beam(model, "Porte-à-faux", Vector3.new(x, 6.1, facadeZ), Vector3.new(x, 11.1, rearZ - 15.9), 0.45, metal)
		block(model, "Renfort", Vector3.new(0.58, 0.62, 23.8), cover * CFrame.new(i * 8.9, -0.62, 0), metal)
	end
	local wallX = centerX + width / 2 - 0.4
	for i = 0, 9 do
		block(
			model,
			"Claustra du pavillon",
			Vector3.new(0.17, 7.3, 0.13),
			CFrame.new(wallX, 5.2, frontZ + i * 1.57),
			roof,
			Enum.Material.Metal
		)
	end
	local sign = block(
		model,
		"Enseigne",
		Vector3.new(19, 1.4, 0.16),
		CFrame.new(26, 3.9, frontZ - 0.28),
		metal,
		Enum.Material.Metal
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 28
	gui.LightInfluence, gui.Parent = 0.24, sign
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 1)
	name.BackgroundTransparency, name.TextScaled = 1, true
	name.Text, name.Font = "CENTRE DU MÉRIDIEN", Enum.Font.Oswald
	name.TextColor3, name.Parent = chalk, gui
end

local function oval(parent, name, size, transform, color, material)
	local part = block(parent, name, size, transform, color, material)
	part.Shape = Enum.PartType.Ball
	return part
end

local function horizon(parent)
	for i = 0, 12 do
		local height = 20 + 15 * (0.5 + 0.5 * math.sin(i * 0.81 + 1.8))
		local hill = oval(
			parent,
			"Relief",
			Vector3.new(57 + i % 4 * 13, height, 48),
			CFrame.new(-168 + i * 28, -height * 0.21, 145 + math.sin(i * 2.04) * 9),
			Color3.fromRGB(62, 85, 102)
		)
		hill.CastShadow = false
	end
	for i = 0, 20 do
		local x, z = -109 + i * 10.1 + math.sin(i * 1.77) * 2, 90 + math.cos(i * 1.93) * 17
		local height = 7.5 + (0.5 + 0.5 * math.cos(i * 2.11)) * 5.2
		local green = Color3.fromRGB(49 + (i % 3) * 5, 76 + (i % 4) * 3, 57 + (i % 3) * 5)
		block(
			parent,
			"Tronc",
			Vector3.new(0.52, height * 0.83, 0.53),
			CFrame.new(x, height * 0.41, z),
			Color3.fromRGB(64, 65, 53),
			Enum.Material.Wood
		)
		for crown = -1, 1 do
			local arch = height * (0.68 - math.abs(crown) * 0.13)
			oval(
				parent,
				"Feuillage",
				Vector3.new(arch * 0.83, arch, arch * 0.82),
				CFrame.new(x + crown * 1.22, height * (0.76 - math.abs(crown) * 0.1), z),
				green,
				Enum.Material.LeafyGrass
			)
		end
	end
end

local function serviceBuilding(parent)
	local model = Instance.new("Model")
	model.Name, model.Parent = "Atelier des équipes", parent
	local x, z = -38, 77
	block(model, "Bardage", Vector3.new(35, 7.9, 13), CFrame.new(x, 3.95, z), metal, Enum.Material.Metal)
	block(model, "Toit", Vector3.new(36, 0.52, 14), CFrame.new(x, 7.94, z), roof, Enum.Material.Metal)
	block(
		model,
		"Auvent chaud",
		Vector3.new(35.5, 0.09, 0.27),
		CFrame.new(x, 7.55, z - 7.05),
		amber,
		Enum.Material.Neon
	)
	for i = -3, 3 do
		block(
			model,
			"Baie",
			Vector3.new(3.21, 2.48, 0.15),
			CFrame.new(x + i * 4.72, 4.1, z - 6.59),
			Color3.fromRGB(144, 128, 112)
		)
		block(model, "Ombre de baie", Vector3.new(0.16, 2.5, 0.25), CFrame.new(x + i * 4.72, 4.1, z - 6.68), roof)
	end
end

local function perimeter(parent)
	local pathColor = Color3.fromRGB(110, 117, 121)
	block(
		parent,
		"Allée périphérique",
		Vector3.new(112, 0.14, 3.1),
		CFrame.new(1, -0.018, 37),
		pathColor,
		Enum.Material.Concrete
	)
	for i = 0, 18 do
		local x = (i - 9) * 6.8
		block(
			parent,
			"Montant du grillage",
			Vector3.new(0.20, 3.25, 0.20),
			CFrame.new(x, 1.625, 40),
			metal,
			Enum.Material.Metal
		)
		for row = 0, 1 do
			block(
				parent,
				"Rail du terrain",
				Vector3.new(6.76, 0.11, 0.12),
				CFrame.new(x + 3.4, 0.88 + row * 2.15, 40),
				metal,
				Enum.Material.Metal
			)
		end
	end
	for i = 1, 5 do
		local x, z = 3.2 + i * 1.95, 10 + i * 1.65
		local color = if i % 2 == 0 then Color3.fromRGB(234, 173, 91) else Color3.fromRGB(233, 202, 132)
		oval(parent, "Coupelle d’entraînement", Vector3.new(0.50, 0.19, 0.46), CFrame.new(x, 0.078, z), color)
	end
end

local function flags(parent)
	local animated = {}
	for index, position in { Vector3.new(9.4, 6.4, 33), Vector3.new(-14.6, 6.2, 53) } do
		beam(parent, "Hampe", Vector3.new(position.X, 0, position.Z), position + Vector3.yAxis * 0.23, 0.12, roof)
		oval(parent, "Embout de hampe", Vector3.one * 0.20, CFrame.new(position + Vector3.yAxis * 0.30), trim)
		local cloth = { position = position, phase = index * 2.11, segments = {} }
		for segment = 1, 5 do
			local tint = if segment == 4 then trim else Color3.fromRGB(55, 96, 114)
			local piece = block(
				parent,
				"Fanion du centre",
				Vector3.new(0.40, 1.24, 0.043),
				CFrame.new(position),
				tint,
				Enum.Material.Fabric
			)
			piece.CastShadow = false
			cloth.segments[segment] = piece
		end
		animated[index] = cloth
	end
	return animated
end

function Venue.animate(animated, time: number)
	for _, cloth in animated do
		local previous = cloth.position + origin
		for segment, piece in cloth.segments do
			local phase = time * 1.65 - segment * 0.66 + cloth.phase
			local angle = 0.13 + math.sin(phase) * (0.12 + segment * 0.039)
			local sag = -0.03 * segment + 0.025 * math.sin(phase)
			local rotation = CFrame.Angles(0, angle, sag)
			local across = rotation.RightVector * 0.39
			piece.CFrame = CFrame.new(previous + across * 0.5) * rotation
			previous += across
		end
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
	for stripe = -8, 8 do
		block(
			scene,
			"Tonte",
			Vector3.new(7.5, 0.18, 119),
			CFrame.new(stripe * 7.5, -0.09, 30),
			turf[stripe % 2 + 1],
			Enum.Material.Grass
		)
	end
	pitchLine(scene, Vector2.new(-30, -5.3), Vector2.new(31, -6.55), 0.106)
	pitchLine(scene, Vector2.new(-25, 30), Vector2.new(33, 30), 0.095)
	pitchLine(scene, Vector2.new(33, 30), Vector2.new(33, -6.59), 0.095)
	pitchLine(scene, Vector2.new(11, 30), Vector2.new(11, 22))
	pitchLine(scene, Vector2.new(-9, 30), Vector2.new(-9, 22))
	pitchLine(scene, Vector2.new(-9, 22), Vector2.new(11, 22))
	horizon(scene)
	serviceBuilding(scene)
	grandstand(scene)
	perimeter(scene)
	net(scene, 1, 29.5)
	projector(scene, Vector3.new(-21.0, 13.1, 32), Vector3.new(-4, 0, 6), 2.4)
	projector(scene, Vector3.new(17.5, 13.9, 39), Vector3.new(4, 0, 9), 2.1)
	projector(scene, Vector3.new(-35, 14.5, 61), Vector3.new(-22, 0, 47), 1.2)

	local radius = Constants.Ball.Radius
	local ballPosition = origin + playerPosition + Vector3.new(1.13, radius - 0.015, -0.41)
	local ball = FootballModel.make(
		scene,
		"Ballon de présentation",
		CFrame.new(ballPosition) * CFrame.Angles(0.24, -0.32, 0.17),
		radius
	)
	local shell = ball:FindFirstChild("Cuir ivoire", true)
	if shell and shell:IsA("BasePart") then
		shell.CastShadow = true
	end
	lightPlayer(
		scene,
		"Lumière du joueur",
		Vector3.new(0.8, 5.0, -8.0),
		Color3.fromRGB(255, 230, 204),
		17,
		0.70,
		true
	)
	lightPlayer(
		scene,
		"Liseré du joueur",
		Vector3.new(-7.8, 4.7, 1.3),
		Color3.fromRGB(171, 224, 240),
		17,
		0.90,
		false
	)
	local animated = flags(scene)
	Venue.animate(animated, 0)
	return scene, animated
end

Venue.origin = origin
Venue.playerPosition = playerPosition

return Venue
