local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Architecture = require(script.Parent.MenuArchitecture)
local MenuIcons = require(script.Parent.MenuIcons)
local Config = require(ReplicatedStorage:WaitForChild("PleinAxe").Config)

local Rooms = {}
local colors = Architecture.colors
local material = Enum.Material
local front, below = Enum.NormalId.Front, Enum.NormalId.Bottom

local chalk = Color3.fromRGB(211, 221, 212)
local acoustic = Color3.fromRGB(58, 76, 72)
local dark = Color3.fromRGB(25, 34, 33)
local wall = Color3.fromRGB(122, 138, 128)
local rubber = Color3.fromRGB(55, 62, 60)
local oak = Color3.fromRGB(159, 123, 80)
local honey = Color3.fromRGB(224, 172, 103)
local warmWhite = Color3.fromRGB(251, 228, 199)

local function slab(parent, name, size, x, y, z, color, surface, shadow)
	return Architecture.part(parent, name, size, CFrame.new(x, y, z), color, surface, shadow)
end

local function opening(room, x, width, title, floorColor)
	slab(room, "Dalle du local", Vector3.new(width, 0.18, 20.25), x, -0.10, 82.96, floorColor, material.Concrete)
	local span = (width - 5.2) / 2
	for _, side in { -1, 1 } do
		local panelX = x + side * (span / 2 + 2.6)
		slab(
			room,
			"Cloison du couloir",
			Vector3.new(span, 8.85, 0.32),
			panelX,
			4.42,
			73.11,
			acoustic,
			material.Concrete,
			true
		)
		slab(
			room,
			"Montant de porte",
			Vector3.new(0.19, 6.40, 0.54),
			x + side * 2.69,
			3.2,
			73.0,
			colors.metal,
			material.Metal
		)
	end
	slab(room, "Linteau", Vector3.new(5.42, 2.48, 0.32), x, 7.64, 73.11, acoustic, material.Concrete)
	local sign =
		slab(room, "Plaque d’accès", Vector3.new(4.25, 0.44, 0.08), x, 7.18, 72.9, colors.pine, material.Metal)
	Architecture.sign(sign, front, title, colors.paper, Enum.Font.BuilderSansBold, 43)
	slab(room, "Seuil", Vector3.new(5.30, 0.04, 0.72), x, 0.011, 73, oak, material.WoodPlanks)
end

local function ceiling(room, x, z, span, name, brightness, color, shadows)
	slab(room, "Rail de plafond", Vector3.new(span + 0.24, 0.22, 0.62), x, 8.44, z, colors.metal, material.Metal)
	local light = slab(room, name, Vector3.new(span, 0.09, 0.30), x, 8.275, z, color, material.Neon)
	Architecture.light(light, below, color, brightness, 23, 104, shadows)
end

local function roomFill(room, x, brightness)
	local origin = Vector3.new(x - 5.2, 7.72, 76.8)
	local focus = Vector3.new(x + 2.8, 3.2, 90.2)
	local source = Architecture.part(
		room,
		"Réflexion chaude du plafond",
		Vector3.one,
		CFrame.lookAt(origin, focus),
		warmWhite,
		material.SmoothPlastic
	)
	source.Transparency = 1
	Architecture.light(source, front, warmWhite, brightness, 25, 106, false)
end

local function panel(parent, name, color, size, position, border)
	local frame = Instance.new("Frame")
	frame.Name, frame.BackgroundColor3, frame.Size, frame.Position = name, color, size, position
	frame.BorderSizePixel, frame.Interactable, frame.Parent = 0, false, parent
	if border then
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode, edge.Thickness = Enum.ApplyStrokeMode.Border, 3
		edge.Color, edge.Parent = border, frame
	end
	return frame
end

local function screenText(parent, name, value, size, position, ink, font, align)
	local label = Instance.new("TextLabel")
	label.Name, label.Size, label.Position = name, size, position
	label.BackgroundTransparency, label.Interactable, label.TextScaled = 1, false, true
	label.TextColor3, label.Font = ink, font
	label.TextXAlignment = align or Enum.TextXAlignment.Center
	label.Text, label.Parent = value, parent
	return label
end

local function formation(board)
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face, gui.CanvasSize = "Schéma de match", front, Vector2.new(1040, 420)
	gui.LightInfluence, gui.Active, gui.Parent = 0.28, false, board
	local background =
		panel(gui, "Ardoise", Color3.fromRGB(21, 47, 44), UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	screenText(
		background,
		"Titre",
		"PLAN DE JEU",
		UDim2.fromOffset(510, 49),
		UDim2.fromOffset(32, 19),
		chalk,
		Enum.Font.BuilderSansBold,
		Enum.TextXAlignment.Left
	)
	screenText(
		background,
		"Système",
		"4–3–3",
		UDim2.fromOffset(155, 44),
		UDim2.fromOffset(690, 21),
		chalk,
		Enum.Font.BuilderSansBold,
		Enum.TextXAlignment.Right
	)
	local lines = Color3.fromRGB(128, 164, 146)
	local mesh = panel(
		background,
		"Terrain de travail",
		Color3.fromRGB(35, 83, 64),
		UDim2.fromOffset(676, 282),
		UDim2.fromOffset(32, 92),
		lines
	)
	for col = 0, 7 do
		local strip = panel(
			mesh,
			"Tonte",
			Color3.fromRGB(81, 132, 98),
			UDim2.fromScale(1 / 8, 1),
			UDim2.fromScale(col / 8, 0)
		)
		strip.BackgroundTransparency = if col % 2 == 0 then 0.78 else 0.91
	end
	panel(mesh, "Ligne médiane", lines, UDim2.new(0, 3, 1, 0), UDim2.new(0.5, -1, 0, 0))
	local center =
		panel(mesh, "Rond central", lines, UDim2.fromOffset(88, 88), UDim2.new(0.5, -44, 0.5, -44), lines)
	center.BackgroundTransparency = 1
	local round = Instance.new("UICorner")
	round.CornerRadius, round.Parent = UDim.new(0.5), center
	for _, side in { 0, 1 } do
		for _, box in { { 94, 139 }, { 37, 71 } } do
			local area = panel(
				mesh,
				"Surface",
				lines,
				UDim2.fromOffset(box[1], box[2]),
				UDim2.new(side, -side * box[1], 0.5, -box[2] / 2),
				lines
			)
			area.BackgroundTransparency = 1
		end
	end
	local number = 0
	for _, line in { { 0.073, 1 }, { 0.28, 4 }, { 0.52, 3 }, { 0.76, 3 } } do
		for slot = 1, line[2] do
			number += 1
			local badge = panel(
				mesh,
				"Joueur",
				if number == 1 then honey else colors.signal,
				UDim2.fromOffset(34, 34),
				UDim2.new(line[1], -17, slot / (line[2] + 1), -17)
			)
			local rounding = Instance.new("UICorner")
			rounding.CornerRadius, rounding.Parent = UDim.new(0.5), badge
			screenText(
				badge,
				"Numéro",
				tostring(number),
				UDim2.fromOffset(23, 25),
				UDim2.fromOffset(5, 4),
				colors.pine,
				Enum.Font.BuilderSansBold
			)
		end
	end
	local note = panel(
		background,
		"Séance collective",
		Color3.fromRGB(39, 61, 58),
		UDim2.fromOffset(284, 282),
		UDim2.fromOffset(725, 92)
	)
	panel(note, "Accent", colors.signal, UDim2.fromOffset(33, 3), UDim2.fromOffset(21, 20))
	local secondaryText = Color3.fromRGB(162, 181, 170)
	for row, message in
		{ "Séance collective", "01   Sortie de balle", "02   Appels croisés", "03   Pressing en bloc" }
	do
		screenText(
			note,
			"Ordre du jour",
			message,
			UDim2.fromOffset(241, 30),
			UDim2.fromOffset(21, 30 + (row - 1) * 55),
			if row == 1 then chalk else secondaryText,
			Enum.Font.BuilderSans,
			Enum.TextXAlignment.Left
		)
	end
end

local function chair(room, x, z)
	slab(room, "Pied du siège", Vector3.new(0.75, 0.78, 0.86), x, 0.39, z, colors.metal, material.Metal, true)
	slab(room, "Assise textile", Vector3.new(1.63, 0.21, 1.51), x, 0.87, z, acoustic, material.Fabric)
	Architecture.part(
		room,
		"Dossier textile",
		Vector3.new(1.6, 1.02, 0.22),
		CFrame.new(x, 1.44, z - 0.68) * CFrame.Angles(math.rad(9), 0, 0),
		acoustic,
		material.Fabric
	)
end

local function tactics(parent)
	local room = Architecture.group(parent, "Salle tactique")
	local x = -34.5
	opening(room, x, 31, "SALLE TACTIQUE", rubber)
	slab(room, "Mur de projection", Vector3.new(30.65, 8.84, 0.34), x, 4.42, 92.74, wall, material.Concrete, true)
	for _, side in { -1, 1 } do
		slab(
			room,
			"Contre-cloison",
			Vector3.new(0.28, 8.84, 19.65),
			x + side * 15.26,
			4.42,
			82.91,
			wall,
			material.Concrete,
			true
		)
		for index = 0, 3 do
			slab(
				room,
				"Traitement acoustique",
				Vector3.new(0.19, 5.1, 3.97),
				x + side * 15.02,
				4.35,
				76.8 + index * 4.24,
				acoustic,
				material.Fabric
			)
		end
		local rackX = x + side * 11.84
		slab(room, "Bibliothèque", Vector3.new(5.05, 2.05, 1.28), rackX, 1.025, 91.25, dark, material.Wood, true)
		slab(room, "Dessus en chêne", Vector3.new(5.17, 0.15, 1.39), rackX, 2.11, 91.25, oak, material.WoodPlanks)
		for book = 1, 3 do
			slab(
				room,
				"Dossier de match",
				Vector3.new(0.36, 0.71 - book * 0.045, 0.72),
				rackX + book * 0.45 - 1.45,
				2.49,
				91.16,
				if book == 2 then colors.signal else acoustic,
				material.Fabric
			)
		end
	end
	slab(room, "Socle mural", Vector3.new(17.92, 0.49, 1.1), x, 0.245, 91.97, colors.pine, material.Metal)
	slab(
		room,
		"Ossature de l’écran",
		Vector3.new(18.9, 7.05, 0.36),
		x,
		4.59,
		92.15,
		colors.metal,
		material.Metal,
		true
	)
	local board = slab(
		room,
		"Écran tactique mural",
		Vector3.new(18.16, 6.45, 0.13),
		x,
		4.59,
		91.88,
		colors.pine,
		material.SmoothPlastic
	)
	formation(board)
	slab(room, "Bandeau bois", Vector3.new(30.43, 0.30, 0.27), x, 1.32, 92.42, oak, material.WoodPlanks)
	slab(
		room,
		"Moquette",
		Vector3.new(21.33, 0.035, 13.7),
		x,
		-0.002,
		83.91,
		Color3.fromRGB(44, 56, 55),
		material.Fabric
	)
	for row = 1, 2 do
		local z = 78.9 + row * 3.12
		for _, side in { -1, 1 } do
			for seat = 1, 2 do
				chair(room, x + side * (seat * 2.09 + 1.45), z)
			end
		end
	end
	slab(room, "Table de briefing", Vector3.new(11.62, 0.23, 2.22), x, 1.38, 88.11, oak, material.WoodPlanks, true)
	for _, side in { -1, 1 } do
		slab(
			room,
			"Pied de table",
			Vector3.new(0.31, 1.24, 1.69),
			x + side * 4.15,
			0.62,
			88.11,
			colors.metal,
			material.Metal
		)
	end
	slab(
		room,
		"Carnet du staff",
		Vector3.new(0.75, 0.09, 0.49),
		x + 1.8,
		1.539,
		88.10,
		colors.paper,
		material.SmoothPlastic
	)
	ceiling(room, x, 78.6, 13.92, "Luminaire de briefing", 1.65, Color3.fromRGB(218, 234, 224), true)
	ceiling(room, x, 87.6, 12.22, "Éclairage de tableau", 1.03, Color3.fromRGB(242, 209, 157), false)
	roomFill(room, x, 1.11)
	return room
end

local function jersey(parent, x, y, z, club, number)
	local shirt = slab(
		parent,
		"Maillot suspendu",
		Vector3.new(1.68, 1.59, 0.14),
		x,
		y,
		z,
		club.color,
		material.SmoothPlastic,
		true
	)
	for _, side in { -1, 1 } do
		local rotation = CFrame.new(x + side * 0.98, y + 0.39, z) * CFrame.Angles(0, 0, side * math.rad(27))
		Architecture.part(
			parent,
			"Manche",
			Vector3.new(0.55, 0.59, 0.13),
			rotation,
			club.color,
			material.SmoothPlastic
		)
		Architecture.part(
			parent,
			"Liseré de manche",
			Vector3.new(0.55, 0.094, 0.15),
			rotation * CFrame.new(0, -0.23, 0),
			club.accent,
			material.SmoothPlastic
		)
	end
	local backing = Instance.new("SurfaceGui")
	backing.Name, backing.Face, backing.CanvasSize = "Sérigraphie du maillot", front, Vector2.new(160, 150)
	backing.LightInfluence, backing.Active, backing.Parent = 0.48, false, shirt
	local collar = panel(backing, "Col", dark, UDim2.fromOffset(43, 21), UDim2.fromOffset(59, -9))
	local round = Instance.new("UICorner")
	round.CornerRadius, round.Parent = UDim.new(0.5), collar
	local crest = Instance.new("ImageLabel")
	crest.Name, crest.BackgroundTransparency = "Écusson", 1
	crest.Size, crest.Position = UDim2.fromOffset(27, 27), UDim2.fromOffset(103, 22)
	MenuIcons.club(crest, club)
	crest.Parent = backing
	local light = club.color.R * 0.30 + club.color.G * 0.59 + club.color.B * 0.11 > 0.60
	screenText(
		backing,
		"Marquage",
		tostring(number),
		UDim2.fromOffset(108, 78),
		UDim2.fromOffset(26, 52),
		if light then dark else colors.paper,
		Enum.Font.Oswald
	)
end

local function locker(parent)
	local room = Architecture.group(parent, "Vestiaire")
	local x = 35
	opening(room, x, 34, "VESTIAIRE 01", Color3.fromRGB(91, 101, 96))
	slab(room, "Fond en béton", Vector3.new(33.7, 8.84, 0.32), x, 4.42, 92.73, wall, material.Concrete, true)
	for _, side in { -1, 1 } do
		slab(
			room,
			"Contre-cloison",
			Vector3.new(0.27, 8.82, 19.78),
			x + side * 16.8,
			4.41,
			82.91,
			wall,
			material.Concrete,
			true
		)
		slab(
			room,
			"Protection murale",
			Vector3.new(0.26, 2.49, 18.42),
			x + side * 16.58,
			1.42,
			83.32,
			acoustic,
			material.SmoothPlastic
		)
		slab(
			room,
			"Main courante",
			Vector3.new(0.21, 0.12, 18.53),
			x + side * 16.36,
			2.67,
			83.32,
			oak,
			material.Wood
		)
	end
	local carpet = slab(
		room,
		"Allée antidérapante",
		Vector3.new(11.04, 0.039, 19.7),
		x,
		0.016,
		82.95,
		rubber,
		material.Rubber
	)
	carpet.CastShadow = false
	slab(room, "Fond des casiers", Vector3.new(27.5, 5.70, 0.56), x, 3.53, 91.95, acoustic, material.Wood, true)
	slab(room, "Banc continu", Vector3.new(27.62, 0.27, 2.58), x, 1.09, 90.56, oak, material.WoodPlanks, true)
	slab(room, "Socle des casiers", Vector3.new(27.52, 1.00, 1.79), x, 0.54, 91.09, colors.metal, material.Metal)
	slab(room, "Corniche en chêne", Vector3.new(27.58, 0.36, 2.14), x, 6.41, 90.82, oak, material.WoodPlanks)
	slab(room, "Soffite", Vector3.new(27.5, 0.92, 1.88), x, 7.39, 91.75, dark, material.Metal)
	local fascia = slab(
		room,
		"Bandeau du vestiaire",
		Vector3.new(11.75, 0.83, 0.08),
		x,
		7.39,
		90.79,
		colors.pine,
		material.Metal
	)
	Architecture.sign(fascia, front, "VESTIAIRE   •   GROUPE A", colors.paper, Enum.Font.BuilderSansBold, 44)
	for boundary = 0, 6 do
		slab(
			room,
			"Joue en chêne",
			Vector3.new(0.25, 5.08, 1.88),
			x - 13.64 + boundary * 4.55,
			3.85,
			90.84,
			oak,
			material.Wood,
			true
		)
	end
	local club = Config.Clubs[1]
	local awayKit = { id = club.id, color = club.awayColor, accent = club.awayAccent }
	for slot, number in { 1, 4, 6, 8, 10, 11 } do
		local space = x + (slot - 3.5) * 4.55
		local tag = slab(
			room,
			"Numéro de casier",
			Vector3.new(2.84, 0.40, 0.14),
			space,
			5.92,
			90.33,
			acoustic,
			material.Metal
		)
		Architecture.sign(tag, front, ("%02d"):format(number), colors.paper, Enum.Font.BuilderSansBold, 43)
		local led = slab(
			room,
			"Éclairage de case",
			Vector3.new(3.84, 0.06, 0.17),
			space,
			5.52,
			90.64,
			honey,
			material.Neon
		)
		led.CastShadow = false
		if slot ~= 3 and slot ~= 5 then
			jersey(room, space, 4.13, 91.51, if slot == 1 then awayKit else club, number)
		else
			slab(
				room,
				"Veste pliée",
				Vector3.new(1.52, 0.24, 0.99),
				space - 0.17,
				1.35,
				90.41,
				if slot == 5 then club.color else acoustic,
				material.Fabric
			)
		end
		if slot % 2 == 0 then
			slab(
				room,
				"Serviette",
				Vector3.new(1.00, 0.15, 0.82),
				space + 0.58,
				1.31,
				89.96,
				chalk,
				material.Fabric
			)
		else
			local bottle = slab(
				room,
				"Gourde",
				Vector3.new(0.54, 0.23, 0.23),
				space + 1.11,
				1.50,
				90.38,
				acoustic,
				material.SmoothPlastic
			)
			bottle.Shape = Enum.PartType.Cylinder
			bottle.CFrame *= CFrame.Angles(0, 0, math.rad(90))
		end
	end
	for _, side in { -1, 1 } do
		local benchX = x + side * 9.85
		slab(
			room,
			"Banc central",
			Vector3.new(2.42, 0.29, 7.54),
			benchX,
			1.01,
			82.88,
			oak,
			material.WoodPlanks,
			true
		)
		for _, leg in { -1, 1 } do
			slab(
				room,
				"Pied du banc",
				Vector3.new(1.73, 0.89, 0.29),
				benchX,
				0.45,
				82.88 + leg * 2.65,
				colors.metal,
				material.Metal
			)
		end
	end
	slab(
		room,
		"Sac d’équipement",
		Vector3.new(1.33, 0.66, 1.72),
		x + 9.75,
		1.47,
		84.28,
		acoustic,
		material.Fabric
	)
	slab(room, "Sangle", Vector3.new(1.37, 0.07, 0.21), x + 9.75, 1.828, 84.06, colors.signal, material.Fabric)
	ceiling(room, x, 79.9, 17.50, "Rail principal des vestiaires", 1.62, Color3.fromRGB(227, 236, 229), true)
	ceiling(room, x, 88.9, 23.00, "Rail chaud des vestiaires", 1.61, Color3.fromRGB(250, 225, 185), false)
	roomFill(room, x, 1.54)
	return room
end

Rooms.tactics = tactics
Rooms.locker = locker

return Rooms
