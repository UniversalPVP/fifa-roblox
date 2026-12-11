local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local FootballModel = require(Shared.FootballModel)

local Venue = {}

local concrete = Color3.fromRGB(112, 128, 123)
local metal = Color3.fromRGB(31, 47, 48)
local roof = Color3.fromRGB(65, 87, 82)
local seat = Color3.fromRGB(39, 68, 61)
local brass = Color3.fromRGB(180, 130, 77)
local amber = Color3.fromRGB(242, 195, 141)
local chalk = Color3.fromRGB(231, 231, 212)
local turf = { Color3.fromRGB(69, 102, 52), Color3.fromRGB(58, 87, 47) }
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
	group.Name, group.Parent = "Mât d’éclairage", parent
	local base = Vector3.new(position.X, 0, position.Z)
	local aiming = CFrame.lookAt(position, target)
	local spread = Vector3.new(0.94, 0, 0.24)
	for _, sign in { -1, 1 } do
		local direction = spread * sign
		beam(group, "Montant du pylône", base + direction, position + direction * 0.25, 0.34, metal)
	end
	for tier = 0, 4 do
		local lower = 0.7 + tier * (position.Y - 1.7) / 5
		local upper = lower + (position.Y - 1.7) / 5
		local lowerSpan, upperSpan = 1 - lower / position.Y * 0.68, 1 - upper / position.Y * 0.68
		local side = if tier % 2 == 0 then 1 else -1
		beam(
			group,
			"Contreventement",
			base + Vector3.yAxis * lower + spread * lowerSpan * side,
			base + Vector3.yAxis * upper - spread * upperSpan * side,
			0.14,
			roof
		)
	end
	block(
		group,
		"Ancrage",
		Vector3.new(2.42, 0.34, 1.35),
		CFrame.new(base + Vector3.yAxis * 0.17),
		concrete,
		Enum.Material.Concrete
	)
	for row = 0, 1 do
		block(
			group,
			"Traverse",
			Vector3.new(5.7, 0.23, 0.32),
			aiming * CFrame.new(0, row * 0.92, 0.23),
			roof,
			Enum.Material.Metal
		)
		for column = 0, 3 do
			local housing = aiming * CFrame.new((column - 1.5) * 1.38, row * 0.92, 0)
			block(group, "Capot", Vector3.new(1.30, 0.82, 0.40), housing, metal, Enum.Material.Metal)
			local lens = block(
				group,
				"Diffuseur LED",
				Vector3.new(1.05, 0.59, 0.07),
				housing * CFrame.new(0, 0, -0.233),
				Color3.fromRGB(223, 239, 244),
				Enum.Material.Neon
			)
			lens.CastShadow = false
		end
	end
	local source = block(group, "Éclairage de la pelouse", Vector3.one, aiming, roof)
	source.Transparency, source.CastShadow = 1, false
	local light = Instance.new("SpotLight")
	light.Color = Color3.fromRGB(227, 236, 242)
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
	local white = Color3.fromRGB(206, 214, 203)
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
	local centerX, frontZ, width = 4, 45, 70
	local rearZ = frontZ + 15.5
	block(
		model,
		"Soubassement",
		Vector3.new(width, 1.45, 16),
		CFrame.new(centerX, 0.725, frontZ + 7.0),
		concrete,
		Enum.Material.Concrete
	)
	for step = 0, 3 do
		local y, z = 1.43 + step * 0.68, frontZ + 1.0 + step * 2.15
		block(
			model,
			"Gradin",
			Vector3.new(width, 0.93, 2.4),
			CFrame.new(centerX, y, z),
			concrete,
			Enum.Material.Concrete
		)
		for section = -2, 2 do
			local sectionX = centerX + section * 13.9
			block(
				model,
				"Banquette",
				Vector3.new(11.25, 0.27, 1.06),
				CFrame.new(sectionX, y + 0.69, z - 0.42),
				seat
			)
			for index = -3, 3 do
				local x = sectionX + index * 1.62
				block(model, "Dossier", Vector3.new(1.43, 0.62, 0.21), CFrame.new(x, y + 1.06, z + 0.06), seat)
			end
		end
		for _, x in { centerX - 20.86, centerX - 6.95, centerX + 6.95, centerX + 20.86 } do
			block(
				model,
				"Nez de marche",
				Vector3.new(1.66, 0.06, 0.10),
				CFrame.new(x, y + 0.48, z - 1.19),
				chalk,
				Enum.Material.Concrete
			)
		end
	end
	block(model, "Club-house", Vector3.new(width, 6.7, 9.65), CFrame.new(centerX, 7.49, rearZ), metal)
	local facadeZ = rearZ - 4.87
	for i = -6, 6 do
		local x = centerX + i * 5.26
		local pane = block(
			model,
			"Baie du club-house",
			Vector3.new(4.86, 3.4, 0.16),
			CFrame.new(x, 7.99, facadeZ),
			if i % 4 == 2 then Color3.fromRGB(53, 78, 76) else Color3.fromRGB(101, 88, 68),
			Enum.Material.SmoothPlastic
		)
		pane.Reflectance = 0.10
		pane.CastShadow = false
		block(
			model,
			"Montant de baie",
			Vector3.new(0.12, 3.42, 0.21),
			CFrame.new(x + 0.48, 7.99, facadeZ - 0.09),
			metal,
			Enum.Material.Metal
		)
		block(
			model,
			"Traverse de baie",
			Vector3.new(4.86, 0.09, 0.22),
			CFrame.new(x, 7.42, facadeZ - 0.10),
			metal,
			Enum.Material.Metal
		)
		if i % 4 ~= 2 then
			block(
				model,
				"Réglette intérieure",
				Vector3.new(3.28, 0.072, 0.06),
				CFrame.new(x, 9.21, facadeZ - 0.14),
				i % 3 == 0 and amber or chalk,
				Enum.Material.Neon
			)
		end
	end
	local cover = CFrame.new(centerX, 11.45, rearZ - 4.68) * CFrame.Angles(math.rad(-7), 0, 0)
	block(model, "Auvent", Vector3.new(width + 4, 0.36, 24.7), cover, roof, Enum.Material.Metal)
	block(
		model,
		"Rive de toiture",
		Vector3.new(width + 4, 0.56, 0.44),
		cover * CFrame.new(0, -0.06, -12.22),
		concrete,
		Enum.Material.Metal
	)
	block(
		model,
		"Joint de toiture",
		Vector3.new(width + 3.6, 0.072, 0.05),
		cover * CFrame.new(0, -0.29, -12.46),
		brass,
		Enum.Material.Metal
	)
	for i = -3, 3 do
		local x = centerX + i * 10.7
		local front = (cover * CFrame.new(i * 10.7, -0.36, -11.60)).Position
		beam(model, "Porte-à-faux", Vector3.new(x, 6.2, facadeZ), front, 0.38, metal)
		block(model, "Renfort", Vector3.new(0.39, 0.54, 23.8), cover * CFrame.new(i * 10.7, -0.48, 0), metal)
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
		Vector3.new(20.3, 1.52, 0.16),
		CFrame.new(centerX + 18.5, 2.47, frontZ - 0.78),
		metal,
		Enum.Material.Metal
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 28
	gui.LightInfluence, gui.Parent = 0.36, sign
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
	for i = 0, 9 do
		local height = 18 + 13 * (0.5 + 0.5 * math.sin(i * 0.91 + 1.6))
		local hill = oval(
			parent,
			"Relief",
			Vector3.new(74 + i % 4 * 13, height, 80),
			CFrame.new(-171 + i * 38, -height * 0.24, 152 + math.sin(i * 2.04) * 12),
			Color3.fromRGB(51, 72, 79)
		)
		hill.CastShadow = false
	end
	for i = 0, 16 do
		local x, z = -112 + i * 13.7 + math.sin(i * 1.77) * 2, 88 + math.cos(i * 1.93) * 17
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
	local x, z = -52, 64
	block(model, "Bardage", Vector3.new(33, 5.0, 13), CFrame.new(x, 2.5, z), metal, Enum.Material.Metal)
	block(
		model,
		"Toit",
		Vector3.new(34, 0.52, 14),
		CFrame.new(x, 5.68, z) * CFrame.Angles(math.rad(-5), 0, 0),
		concrete,
		Enum.Material.Metal
	)
	for i = -3, 3 do
		block(
			model,
			"Baie",
			Vector3.new(3.21, 2.05, 0.15),
			CFrame.new(x + i * 4.18, 3.37, z - 6.59),
			Color3.fromRGB(144, 128, 112)
		)
		block(
			model,
			"Ombre de baie",
			Vector3.new(0.16, 2.08, 0.25),
			CFrame.new(x + i * 4.18, 3.37, z - 6.68),
			roof
		)
	end
end

local function perimeter(parent)
	local pathColor = Color3.fromRGB(86, 103, 100)
	block(
		parent,
		"Allée périphérique",
		Vector3.new(124, 0.14, 4.9),
		CFrame.new(1, -0.06, 39),
		pathColor,
		Enum.Material.Concrete
	)
	for i = -9, 9 do
		local x = i * 6.8
		block(
			parent,
			"Montant du grillage",
			Vector3.new(0.20, 3.25, 0.20),
			CFrame.new(x, 1.625, 40),
			metal,
			Enum.Material.Metal
		)
	end
	for row = 0, 1 do
		block(
			parent,
			"Rail du terrain",
			Vector3.new(123, 0.10, 0.12),
			CFrame.new(0, 0.88 + row * 2.15, 40),
			metal,
			Enum.Material.Metal
		)
	end
	for i = 1, 5 do
		local x, z = 7.2 + i * 1.48, 11 + i * 1.85
		local color = if i % 2 == 0 then Color3.fromRGB(234, 173, 91) else Color3.fromRGB(233, 202, 132)
		oval(parent, "Coupelle d’entraînement", Vector3.new(0.50, 0.19, 0.46), CFrame.new(x, 0.078, z), color)
	end
end

local function flags(parent)
	local animated = {}
	for index, position in { Vector3.new(8.7, 7.2, 39.9), Vector3.new(-25.8, 7.2, 43.3) } do
		beam(parent, "Hampe", Vector3.new(position.X, 0, position.Z), position + Vector3.yAxis * 0.23, 0.12, roof)
		oval(parent, "Embout de hampe", Vector3.one * 0.20, CFrame.new(position + Vector3.yAxis * 0.30), brass)
		local cloth = { position = position, phase = index * 2.11, segments = {} }
		for segment = 1, 5 do
			local tint = if segment == 4 then chalk else Color3.fromRGB(36, 81, 65)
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
			Vector3.new(7.5, 0.18, 104),
			CFrame.new(stripe * 7.5, -0.09, 20),
			turf[stripe % 2 + 1],
			Enum.Material.Grass
		)
	end
	local goalX, touchline, goalLine = -10.0, -5.47, 33.25
	pitchLine(scene, Vector2.new(-34, touchline), Vector2.new(33, touchline), 0.12)
	pitchLine(scene, Vector2.new(-34, goalLine), Vector2.new(33, goalLine), 0.12)
	pitchLine(scene, Vector2.new(33, goalLine), Vector2.new(33, touchline), 0.12)
	pitchLine(scene, Vector2.new(-34, goalLine), Vector2.new(-34, touchline), 0.12)
	local boxLeft, boxRight, boxFront = goalX - 10.1, goalX + 10.1, goalLine - 8.35
	pitchLine(scene, Vector2.new(boxLeft, goalLine), Vector2.new(boxLeft, boxFront))
	pitchLine(scene, Vector2.new(boxRight, goalLine), Vector2.new(boxRight, boxFront))
	pitchLine(scene, Vector2.new(boxLeft, boxFront), Vector2.new(boxRight, boxFront))
	local penaltyMark = block(
		scene,
		"Point de penalty",
		Vector3.new(0.022, 0.22, 0.22),
		CFrame.new(goalX, 0.015, goalLine - 5.85) * CFrame.Angles(0, 0, math.rad(90)),
		chalk
	)
	penaltyMark.Shape = Enum.PartType.Cylinder
	penaltyMark.CastShadow = false
	horizon(scene)
	serviceBuilding(scene)
	grandstand(scene)
	perimeter(scene)
	net(scene, goalX, goalLine)
	projector(scene, Vector3.new(-19.1, 16.65, 36.0), Vector3.new(-5, 0, 5), 1.62)
	projector(scene, Vector3.new(25.3, 17.7, 42.5), Vector3.new(5, 0, 11), 1.45)
	projector(scene, Vector3.new(-37.1, 14.0, 63.5), Vector3.new(-16, 0, 38), 0.98)

	local radius = Constants.Ball.Radius
	local ballPosition = origin + playerPosition + Vector3.new(0.64, radius - 0.015, -0.66)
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
		Vector3.new(1.2, 4.45, -8.7),
		Color3.fromRGB(255, 240, 223),
		18,
		1.16,
		true
	)
	lightPlayer(
		scene,
		"Liseré du joueur",
		Vector3.new(-7.3, 4.85, 1.9),
		Color3.fromRGB(248, 201, 145),
		14,
		0.75,
		false
	)
	local animated = flags(scene)
	Venue.animate(animated, 0)
	return scene, animated
end

Venue.origin = origin
Venue.playerPosition = playerPosition

return Venue
