local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.PleinAxe.Constants)
local Arena = {}

local HALF_LENGTH = Constants.Field.HalfLength
local HALF_WIDTH = Constants.Field.HalfWidth
local CIRCLE_RADIUS = Constants.Field.CenterCircleRadius
local GOAL_HALF_WIDTH = Constants.Field.GoalHalfWidth
local GOAL_HEIGHT = Constants.Field.GoalHeight
local GOAL_DEPTH = Constants.Field.GoalDepth
local BALL_RADIUS = Constants.Ball.Radius
local POST_WIDTH = Constants.Ball.PostRadius * 2
local PENALTY_DEPTH = Constants.Field.PenaltyDepth
local PENALTY_HALF_WIDTH = Constants.Field.PenaltyHalfWidth

local INK = Color3.fromRGB(20, 34, 41)
local CONCRETE = Color3.fromRGB(48, 69, 76)
local CANOPY = Color3.fromRGB(30, 55, 62)
local METAL = Color3.fromRGB(91, 123, 123)
local MINT = Color3.fromRGB(94, 247, 200)
local AMBER = Color3.fromRGB(252, 183, 99)
local ICE = Color3.fromRGB(225, 238, 222)
local WHITE = Color3.fromRGB(242, 245, 234)
local UP = Vector3.yAxis

local function makeFolder(parent, name)
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = parent
	return result
end

local function block(parent, name, size, transform, color, material)
	local result = Instance.new("Part")
	result.Name = name
	result.Size = size
	result.CFrame = typeof(transform) == "CFrame" and transform or CFrame.new(transform)
	result.Color = color
	result.Material = material or Enum.Material.SmoothPlastic
	result.Anchored = true
	result.CanCollide = false
	result.CanTouch = false
	result.CanQuery = false
	result.CastShadow = false
	result.TopSurface = Enum.SurfaceType.Smooth
	result.BottomSurface = Enum.SurfaceType.Smooth
	result.Parent = parent
	return result
end

local function beam(parent, name, a, b, width, color, material, thickness)
	local delta = b - a
	local up = math.abs(delta.Unit:Dot(UP)) > 0.99 and Vector3.xAxis or UP
	local size = Vector3.new(width, thickness or width, delta.Magnitude)
	return block(parent, name, size, CFrame.lookAt((a + b) / 2, b, up), color, material)
end

local function panelText(parent, face, value, color, font)
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.LightInfluence = 0
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 24
	surface.Parent = parent
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(0.94, 0.72)
	text.Position = UDim2.fromScale(0.03, 0.14)
	text.Text = value
	text.TextColor3 = color
	text.TextScaled = true
	text.Font = font or Enum.Font.GothamBold
	text.Parent = surface
	return text
end

local function mark(parent, a, b, width)
	beam(
		parent,
		"Peinture",
		Vector3.new(a.X, 0.019, a.Y),
		Vector3.new(b.X, 0.019, b.Y),
		width or 0.29,
		ICE,
		nil,
		0.035
	)
end

local function arc(parent, center, radius, startAngle, endAngle, count)
	local previous
	for index = 0, count do
		local angle = startAngle + (endAngle - startAngle) * index / count
		local point = center + Vector2.new(math.cos(angle), math.sin(angle)) * radius
		if previous then
			mark(parent, previous, point)
		end
		previous = point
	end
end

local function spot(parent, x, z, width)
	local dot = block(
		parent,
		"Point",
		Vector3.new(0.036, width, width),
		CFrame.new(x, 0.022, z) * CFrame.Angles(0, 0, math.pi / 2),
		ICE
	)
	dot.Shape = Enum.PartType.Cylinder
end

local function field(model)
	local pitch = makeFolder(model, "Pelouse")
	local turf = block(
		pitch,
		"Pelouse périphérique",
		Vector3.new(236, 1, 154),
		Vector3.new(0, -0.54, 0),
		Color3.fromRGB(43, 108, 73),
		Enum.Material.Grass
	)
	turf.CanCollide = true
	turf.CanQuery = true

	-- The stripes are flush with the playable surface, above the single support slab.
	local stripeWidth = HALF_LENGTH / 7
	for stripe = 0, 13 do
		local light = stripe % 2 == 0
		local color = light and Color3.fromRGB(77, 146, 72) or Color3.fromRGB(62, 130, 65)
		block(
			pitch,
			"Bande de tonte",
			Vector3.new(stripeWidth, 0.20, HALF_WIDTH * 2),
			Vector3.new(-HALF_LENGTH + stripeWidth * (stripe + 0.5), -0.10, 0),
			color,
			Enum.Material.Grass
		)
	end

	local lines = makeFolder(pitch, "Tracés")
	mark(lines, Vector2.new(0, -HALF_WIDTH), Vector2.new(0, HALF_WIDTH))
	arc(lines, Vector2.zero, CIRCLE_RADIUS, 0, 2 * math.pi, 48)
	spot(lines, 0, 0, 0.62)

	for _, side in { -1, 1 } do
		local goalX = HALF_LENGTH * side
		mark(lines, Vector2.new(goalX, -HALF_WIDTH), Vector2.new(goalX, HALF_WIDTH))
		mark(lines, Vector2.new(-HALF_LENGTH, HALF_WIDTH * side), Vector2.new(HALF_LENGTH, HALF_WIDTH * side))
		for _, box in { { PENALTY_DEPTH, PENALTY_HALF_WIDTH }, { 11, 18.3 } } do
			local front = goalX - box[1] * side
			mark(lines, Vector2.new(front, -box[2]), Vector2.new(front, box[2]))
			mark(lines, Vector2.new(front, -box[2]), Vector2.new(goalX, -box[2]))
			mark(lines, Vector2.new(front, box[2]), Vector2.new(goalX, box[2]))
		end
		local penaltyX = goalX - Constants.Field.PenaltyDistance * side
		local angle = math.acos((PENALTY_DEPTH - Constants.Field.PenaltyDistance) / CIRCLE_RADIUS)
		local heading = side == 1 and math.pi or 0
		arc(lines, Vector2.new(penaltyX, 0), CIRCLE_RADIUS, heading - angle, heading + angle, 14)
		spot(lines, penaltyX, 0, 0.53)

		for _, widthSide in { -1, 1 } do
			local corner = Vector2.new(goalX, HALF_WIDTH * widthSide)
			local centerAngle = math.atan2(-widthSide, -side)
			arc(lines, corner, 2, centerAngle - math.pi / 4, centerAngle + math.pi / 4, 5)
			local pole = block(
				pitch,
				"Poteau de corner",
				Vector3.new(0.13, 3.75, 0.13),
				Vector3.new(corner.X, 1.875, corner.Y),
				WHITE
			)
			pole.CastShadow = true
			local flag = block(
				pitch,
				"Drapeau de corner",
				Vector3.new(1.05, 0.63, 0.075),
				CFrame.new(corner.X + 0.46, 3.46, corner.Y) * CFrame.Angles(0, -0.33 * widthSide, 0),
				AMBER,
				Enum.Material.Fabric
			)
			flag.CastShadow = true
		end
	end
	return turf
end

local function goals(model)
	local goalFolder = makeFolder(model, "Cages")
	local netColor = Color3.fromRGB(174, 202, 189)

	for _, side in { -1, 1 } do
		local goal = makeFolder(goalFolder, side == -1 and "Ouest" or "Est")
		local front = side * HALF_LENGTH
		local back = front + side * GOAL_DEPTH
		local netHeight = GOAL_HEIGHT - 1.3
		beam(
			goal,
			"Transversale",
			Vector3.new(front, GOAL_HEIGHT, -GOAL_HALF_WIDTH),
			Vector3.new(front, GOAL_HEIGHT, GOAL_HALF_WIDTH),
			POST_WIDTH,
			WHITE
		).CastShadow =
			true
		for _, endSide in { -1, 1 } do
			local z = endSide * GOAL_HALF_WIDTH
			beam(goal, "Montant", Vector3.new(front, 0, z), Vector3.new(front, GOAL_HEIGHT, z), POST_WIDTH, WHITE).CastShadow =
				true
			beam(goal, "Hauban", Vector3.new(front, GOAL_HEIGHT, z), Vector3.new(back, netHeight, z), 0.16, ICE)
			beam(goal, "Ancrage", Vector3.new(front, 0.12, z), Vector3.new(back, 0.12, z), 0.16, WHITE)
			for index = 1, 6 do
				local ratio = index / 6
				local x = front + side * GOAL_DEPTH * ratio
				beam(
					goal,
					"Filet latéral",
					Vector3.new(x, 0.1, z),
					Vector3.new(x, GOAL_HEIGHT - 1.3 * ratio, z),
					0.052,
					netColor
				)
			end
			for index = 1, 7 do
				local ratio = index / 8
				beam(
					goal,
					"Filet latéral",
					Vector3.new(front, GOAL_HEIGHT * ratio, z),
					Vector3.new(back, netHeight * ratio, z),
					0.057,
					netColor
				)
			end
		end

		for index = 0, 23 do
			local z = -GOAL_HALF_WIDTH + 2 * GOAL_HALF_WIDTH * index / 23
			beam(
				goal,
				"Filet arrière",
				Vector3.new(back, 0.05, z),
				Vector3.new(back, netHeight, z),
				0.055,
				netColor
			)
			beam(
				goal,
				"Filet supérieur",
				Vector3.new(front, GOAL_HEIGHT, z),
				Vector3.new(back, netHeight, z),
				0.054,
				netColor
			)
		end
		for index = 0, 8 do
			local y = netHeight * index / 8
			beam(
				goal,
				"Filet arrière",
				Vector3.new(back, y, -GOAL_HALF_WIDTH),
				Vector3.new(back, y, GOAL_HALF_WIDTH),
				0.055,
				netColor
			)
		end
		for index = 1, 6 do
			local ratio = index / 6
			local x = front + side * GOAL_DEPTH * ratio
			local y = GOAL_HEIGHT - 1.3 * ratio
			beam(
				goal,
				"Filet supérieur",
				Vector3.new(x, y, -GOAL_HALF_WIDTH),
				Vector3.new(x, y, GOAL_HALF_WIDTH),
				0.052,
				netColor
			)
		end
	end
end

local crowdColors = {
	Color3.fromRGB(126, 181, 165),
	Color3.fromRGB(87, 116, 149),
	Color3.fromRGB(189, 113, 93),
	Color3.fromRGB(194, 177, 115),
	Color3.fromRGB(118, 120, 157),
	Color3.fromRGB(179, 196, 187),
	Color3.fromRGB(56, 84, 99),
}

local crowdSkin = {
	Color3.fromRGB(218, 172, 125),
	Color3.fromRGB(161, 106, 77),
	Color3.fromRGB(102, 71, 61),
	Color3.fromRGB(237, 199, 157),
}

local function stand(parent, crowd, name, transform, length, rows, seed, roof)
	local section = makeFolder(parent, name)
	local spectators = makeFolder(crowd, name)
	local rng = Random.new(seed)
	local rowDepth = 3.3
	local rise = 1.73
	local colorFrom = Color3.fromRGB(58, 84, 82)
	local colorTo = Color3.fromRGB(30, 49, 61)

	local function piece(label, size, cf, color, material)
		local localCf = typeof(cf) == "CFrame" and cf or CFrame.new(cf)
		return block(section, label, size, transform * localCf, color, material)
	end

	piece("Mur du parvis", Vector3.new(length, 2.45, 0.7), Vector3.new(0, 0.8, -0.35), INK, Enum.Material.Concrete)
	piece("Main courante", Vector3.new(length, 0.14, 0.17), Vector3.new(0, 2.35, -0.45), METAL)

	for row = 1, rows do
		local top = row * rise
		local z = (row - 0.5) * rowDepth
		local rowColor = colorFrom:Lerp(colorTo, (row - 1) / math.max(1, rows - 1))
		piece(
			"Gradin",
			Vector3.new(length, top, rowDepth),
			Vector3.new(0, top * 0.5, z),
			rowColor,
			Enum.Material.Concrete
		)
		piece("Rangée", Vector3.new(length - 0.3, 0.25, 0.69), Vector3.new(0, top + 0.12, z + 0.73), INK)
		piece(
			"Nez de marche",
			Vector3.new(length, 0.095, 0.17),
			Vector3.new(0, top - 0.05, z - rowDepth / 2),
			METAL
		)
		local seatPitch = roof and 2.4 or 3.5
		for seat = math.ceil(-length / (2 * seatPitch) + 1), math.floor(length / (2 * seatPitch) - 1) do
			local x = seat * seatPitch + rng:NextNumber(-0.57, 0.57)
			local aisle = math.abs((x + 14) % 28 - 14) < 1.8
			if not aisle and rng:NextNumber() > 0.43 then
				local tall = rng:NextNumber(0.75, 1.25)
				local width = rng:NextNumber(0.52, 0.85)
				local jacket = crowdColors[rng:NextInteger(1, #crowdColors)]
				local lean = rng:NextNumber(-0.14, 0.14)
				block(
					spectators,
					"Spectateur",
					Vector3.new(width, tall, 0.46),
					transform * CFrame.new(x, top + 0.53, z + 0.40) * CFrame.Angles(0, lean, lean),
					jacket
				)
				if roof or row > 1 then
					local head = block(
						spectators,
						"Tête",
						Vector3.new(0.42, 0.43, 0.42),
						transform * CFrame.new(x - lean * 0.3, top + 0.67 + tall / 2, z + 0.37),
						crowdSkin[rng:NextInteger(1, #crowdSkin)]
					)
					head.Shape = Enum.PartType.Ball
				end
			end
		end
	end

	local topY = rows * rise
	local backZ = rows * rowDepth
	piece(
		"Coursive",
		Vector3.new(length, 0.8, 3),
		Vector3.new(0, topY - 0.4, backZ + 1.5),
		CONCRETE,
		Enum.Material.Concrete
	)
	piece("Garde-corps arrière", Vector3.new(length, 1.15, 0.32), Vector3.new(0, topY + 0.58, backZ + 3), INK)
	piece(
		"Liseré",
		Vector3.new(length, 0.12, 0.18),
		Vector3.new(0, topY + 1.15, backZ + 2.82),
		MINT,
		Enum.Material.Neon
	)

	if roof then
		local roofDepth = backZ - 1
		local roofY = topY + 12.5
		local roofZ = backZ * 0.55
		local tilt = math.rad(10)
		local roofCF = CFrame.new(0, roofY, roofZ) * CFrame.Angles(-tilt, 0, 0)
		piece("Toit", Vector3.new(length + 4, 0.84, roofDepth), roofCF, CANOPY, Enum.Material.Metal)
		piece(
			"Bandeau du toit",
			Vector3.new(length + 4, 1.2, 0.68),
			roofCF * CFrame.new(0, -0.28, -roofDepth * 0.5),
			CONCRETE,
			Enum.Material.Metal
		)
		piece(
			"Lumière du toit",
			Vector3.new(length + 4, 0.13, 0.29),
			roofCF * CFrame.new(0, -0.88, -roofDepth * 0.5 - 0.19),
			MINT,
			Enum.Material.Neon
		)
		for x = -length * 0.5 + 2, length * 0.5 - 2, 13 do
			local outer = transform * Vector3.new(x, topY + 0.3, backZ + 2.4)
			local upper = transform * Vector3.new(x, roofY - 1.1, roofZ + roofDepth * 0.46)
			local inner = transform * Vector3.new(x, roofY - 3.8, roofZ - roofDepth * 0.36)
			beam(section, "Mât d’acier", outer, upper, 0.69, METAL, Enum.Material.Metal)
			beam(section, "Contrefiche", outer, inner, 0.29, METAL, Enum.Material.Metal)
			piece(
				"Traverse",
				Vector3.new(0.43, 0.79, roofDepth + 0.2),
				roofCF * CFrame.new(x, -0.49, 0),
				METAL,
				Enum.Material.Metal
			)
		end
	end
end

local sponsors = {
	{ "MÉRIDIEN", MINT },
	{ "COBALT ATELIER", ICE },
	{ "CHAMP LIBRE", AMBER },
	{ "VECTEUR", ICE },
}

local function advert(parent, position, yaw, width, index)
	local cf = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	local sponsor = sponsors[(index - 1) % #sponsors + 1]
	local board = block(parent, "Panneau", Vector3.new(width - 0.22, 2.46, 0.44), cf, INK)
	panelText(board, Enum.NormalId.Front, sponsor[1], sponsor[2])
	block(
		parent,
		"Bande LED",
		Vector3.new(width - 0.64, 0.12, 0.10),
		cf * CFrame.new(0, -1.02, -0.25),
		sponsor[2],
		Enum.Material.Neon
	)
end

local function floodlight(parent, x, z, angle)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, angle, 0)
	local support = block(
		parent,
		"Pylône",
		Vector3.new(1.12, 33, 1.12),
		cf * CFrame.new(0, 16.5, 0),
		CONCRETE,
		Enum.Material.Metal
	)
	support.CastShadow = true
	local bank = cf * CFrame.new(0, 33, -0.9) * CFrame.Angles(math.rad(-19), 0, 0)
	block(parent, "Rampe des projecteurs", Vector3.new(9.2, 3.5, 0.86), bank, CANOPY, Enum.Material.Metal)
	for row = -1, 1 do
		for col = -2, 2 do
			block(
				parent,
				"Projecteur",
				Vector3.new(1.25, 0.62, 0.18),
				bank * CFrame.new(col * 1.66, row * 0.91, -0.51),
				WHITE,
				Enum.Material.Neon
			)
		end
	end
end

local function stands(model)
	local venue = makeFolder(model, "Stade du Méridien")
	local crowd = makeFolder(model, "Spectators")
	block(
		venue,
		"Esplanade",
		Vector3.new(302, 2, 235),
		Vector3.new(0, -1.54, 0),
		Color3.fromRGB(46, 65, 65),
		Enum.Material.Concrete
	)
	block(
		venue,
		"Anneau intérieur",
		Vector3.new(249, 0.36, 166),
		Vector3.new(0, -0.40, 0),
		Color3.fromRGB(48, 72, 76),
		Enum.Material.Concrete
	)

	stand(
		venue,
		crowd,
		"Tribune Nord Ouest",
		CFrame.new(-60.5, -0.2, -86) * CFrame.Angles(0, math.pi, 0),
		99,
		7,
		24,
		true
	)
	stand(
		venue,
		crowd,
		"Tribune Nord Est",
		CFrame.new(60.5, -0.2, -86) * CFrame.Angles(0, math.pi, 0),
		99,
		7,
		33,
		true
	)
	stand(
		venue,
		crowd,
		"Virage Ouest",
		CFrame.new(-125, -0.2, 0) * CFrame.Angles(0, -math.pi / 2, 0),
		136,
		5,
		84,
		false
	)
	stand(
		venue,
		crowd,
		"Virage Est",
		CFrame.new(125, -0.2, 0) * CFrame.Angles(0, math.pi / 2, 0),
		136,
		5,
		54,
		false
	)
	stand(venue, crowd, "Tribune Sud", CFrame.new(0, -0.2, 90), 202, 3, 76, false)

	local northBoards = makeFolder(venue, "Panneaux piste")
	for index = 1, 11 do
		local x = -100 + 20 * (index - 1)
		advert(northBoards, Vector3.new(x, 1.06, -74), math.pi, 20, index)
		advert(northBoards, Vector3.new(x, 1.06, 74), 0, 20, index + 2)
	end
	for index = 1, 7 do
		local z = -60 + 20 * (index - 1)
		advert(northBoards, Vector3.new(115, 1.06, z), math.pi / 2, 20, index + 4)
		advert(northBoards, Vector3.new(-115, 1.06, z), -math.pi / 2, 20, index + 1)
	end

	local dugouts = makeFolder(venue, "Bancs")
	for _, side in { -1, 1 } do
		local x = 25 * side
		local shell = block(
			dugouts,
			"Toit de l’abri",
			Vector3.new(13.5, 0.3, 3.7),
			CFrame.new(x, 4.1, -80.3) * CFrame.Angles(0.1, 0, 0),
			CONCRETE,
			Enum.Material.Metal
		)
		shell.CastShadow = true
		block(dugouts, "Dossier de l’abri", Vector3.new(13.5, 4.0, 0.3), Vector3.new(x, 2.05, -82), INK)
		block(
			dugouts,
			"Traverse",
			Vector3.new(13.9, 0.18, 0.3),
			Vector3.new(x, 3.97, -78.3),
			MINT,
			Enum.Material.Neon
		)
		for seat = -3, 3 do
			local seatX = x + seat * 1.72
			block(dugouts, "Assise", Vector3.new(1.3, 0.28, 0.95), Vector3.new(seatX, 1.01, -79.9), METAL)
			block(dugouts, "Dossier", Vector3.new(1.3, 0.89, 0.28), Vector3.new(seatX, 1.58, -80.34), METAL)
		end
	end

	local entrance = makeFolder(venue, "Tunnel central")
	local void = block(entrance, "Entrée du tunnel", Vector3.new(16, 8, 23), Vector3.new(0, 4, -99.5), INK)
	void.CastShadow = true
	block(
		entrance,
		"Cadre du tunnel",
		Vector3.new(21, 0.85, 1.2),
		Vector3.new(0, 7.7, -87),
		METAL,
		Enum.Material.Metal
	)
	for _, side in { -1, 1 } do
		block(
			entrance,
			"Jambe de cadre",
			Vector3.new(0.7, 8.5, 1.2),
			Vector3.new(side * 9.75, 4.1, -87),
			METAL,
			Enum.Material.Metal
		)
		block(
			entrance,
			"Lumière du tunnel",
			Vector3.new(0.15, 7, 0.13),
			Vector3.new(side * 9.35, 3.6, -86.3),
			MINT,
			Enum.Material.Neon
		)
	end

	local press = block(entrance, "Écran du stade", Vector3.new(33, 7.2, 1.3), Vector3.new(0, 16.3, -95), INK)
	panelText(press, Enum.NormalId.Back, "PLEIN  AXE", MINT, Enum.Font.GothamBlack)
	block(
		entrance,
		"Liseré de l’écran",
		Vector3.new(32.4, 0.17, 0.16),
		Vector3.new(0, 12.98, -94.26),
		MINT,
		Enum.Material.Neon
	)
	for _, side in { -1, 1 } do
		floodlight(venue, side * 111, -96, math.pi - side * 0.37)
		floodlight(venue, side * 114, 91, side * 0.37)
	end
end

local function setLighting()
	Lighting.ClockTime = 16.2
	Lighting.Brightness = 2.6
	Lighting.ExposureCompensation = 0.13
	Lighting.Ambient = Color3.fromRGB(139, 151, 156)
	Lighting.OutdoorAmbient = Color3.fromRGB(162, 167, 162)
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.25
	Lighting.GlobalShadows = true

	local grade = Lighting:FindFirstChild("PleinAxeGrade") or Instance.new("ColorCorrectionEffect")
	grade.Name = "PleinAxeGrade"
	grade.Saturation = 0.08
	grade.Contrast = 0.045
	grade.TintColor = Color3.fromRGB(250, 255, 247)
	grade.Parent = Lighting
end

local function weld(part, attached)
	attached.Anchored = false
	attached.Massless = true
	local constraint = Instance.new("WeldConstraint")
	constraint.Part0 = part
	constraint.Part1 = attached
	constraint.Parent = attached
end

local function makeBall(model)
	local ball = block(model, "Ball", Vector3.one * (BALL_RADIUS * 2), Vector3.new(0, BALL_RADIUS, 0), WHITE)
	ball.Shape = Enum.PartType.Ball
	ball.CastShadow = true
	local logo = Color3.fromRGB(24, 47, 51)
	local panelSize = Vector3.new(0.59, 0.57, 0.20) * BALL_RADIUS
	local phi = (1 + math.sqrt(5)) / 2
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			for _, vector in { Vector3.new(0, a, b * phi), Vector3.new(a, b * phi, 0), Vector3.new(a * phi, 0, b) } do
				local direction = vector.Unit
				local center = ball.Position + direction * (BALL_RADIUS * 0.908)
				local patch =
					block(ball, "Panneau sombre", panelSize, CFrame.lookAt(center, center + direction), logo)
				patch.Shape = Enum.PartType.Ball
				weld(ball, patch)
			end
		end
	end
	local locator = Instance.new("BillboardGui")
	locator.Name = "Locator"
	locator.Size = UDim2.fromOffset(8, 8)
	locator.StudsOffsetWorldSpace = UP * (BALL_RADIUS * 0.83)
	locator.AlwaysOnTop = true
	locator.MaxDistance = 205
	locator.Parent = ball
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.fromScale(1, 1)
	ring.Parent = locator
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius = UDim.new(0.5, 0)
	rounded.Parent = ring
	local line = Instance.new("UIStroke")
	line.Color = WHITE
	line.Thickness = 1
	line.Transparency = 0.45
	line.Parent = ring
	return ball
end

function Arena.build()
	local previous = Workspace:FindFirstChild("PleinAxeArena")
	if previous then
		previous:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "PleinAxeArena"
	field(model)
	goals(model)
	stands(model)
	local footballers = makeFolder(model, "Footballers")
	local ball = makeBall(model)
	model.Parent = Workspace
	setLighting()

	return { model = model, footballers = footballers, ball = ball }
end

local function detail(parent, root, name, size, offset, color)
	local piece = block(parent, name, size, root.CFrame * offset, color)
	weld(root, piece)
	return piece
end

local function roundedDetail(part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

local function selectionMarker(root)
	local marker = Instance.new("BillboardGui")
	marker.Name = "Selected"
	marker.Size = UDim2.fromOffset(19, 19)
	marker.StudsOffsetWorldSpace = Vector3.new(0, 2.52, 0)
	marker.AlwaysOnTop = true
	marker.Enabled = false
	marker.Parent = root

	local diamond = Instance.new("Frame")
	diamond.AnchorPoint = Vector2.new(0.5, 0.5)
	diamond.Size = UDim2.fromScale(0.62, 0.62)
	diamond.Position = UDim2.fromScale(0.5, 0.5)
	diamond.Rotation = 45
	diamond.BackgroundColor3 = MINT
	diamond.BorderSizePixel = 0
	diamond.Parent = marker
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.Thickness = 1.6
	edge.Parent = diamond
	return marker
end

local RIG_HEIGHT = 2.43
local UPPER_LEG = 0.73
local LOWER_LEG = 0.91
local ROOT_TO_HIP = 0.77
local SHOE_HEIGHT = 0.165

local function makeFace(model, torso, actor)
	local skin, hair = actor.skin, actor.hair
	local style = actor.number % 6
	local neck = detail(model, torso, "Cou", Vector3.new(0.38, 0.29, 0.35), CFrame.new(0, 0.63, 0), skin)
	neck.Shape = Enum.PartType.Ball
	local head = detail(model, torso, "Tête", Vector3.new(0.95, 0.94, 0.91), CFrame.new(0, 1.01, 0), skin)
	local headMesh = Instance.new("SpecialMesh")
	headMesh.MeshType = Enum.MeshType.Head
	headMesh.Scale = Vector3.new(1.02, 0.98, 0.98)
	headMesh.Parent = head
	if style == 0 or style == 3 then
		local cap = detail(model, head, "Cheveux", Vector3.new(0.99, 0.40, 0.91), CFrame.new(0, 0.35, 0.035), hair)
		roundedDetail(cap)
	elseif style == 5 then
		local cap =
			detail(model, head, "Coupe courte", Vector3.new(0.98, 0.34, 0.91), CFrame.new(0, 0.34, 0.040), hair)
		roundedDetail(cap)
		for i = 0, 2 do
			local lock = detail(
				model,
				head,
				"Mèche courte",
				Vector3.new(0.49 - i * 0.05, 0.20, 0.48),
				CFrame.new(-0.20 + i * 0.18, 0.37 + i * 0.011, -0.18 + i * 0.033) * CFrame.Angles(0, -0.38, 0.19),
				hair:Lerp(WHITE, 0.02 + i * 0.024)
			)
			roundedDetail(lock)
		end
	else
		local swept = if style == 1 then -1 else 1
		detail(model, head, "Dessus coiffé", Vector3.new(0.97, 0.27, 0.88), CFrame.new(0, 0.36, 0.02), hair)
		detail(
			model,
			head,
			"Mèche",
			Vector3.new(0.53, 0.15, 0.16),
			CFrame.new(swept * 0.18, 0.27, -0.365) * CFrame.Angles(0, 0, swept * 0.27),
			hair
		)
	end
	for _, side in { -1, 1 } do
		detail(model, head, "Œil", Vector3.new(0.093, 0.120, 0.034), CFrame.new(side * 0.18, 0.04, -0.445), INK)
		detail(
			model,
			head,
			"Sourcil",
			Vector3.new(0.14, 0.035, 0.029),
			CFrame.new(side * 0.18, 0.148, -0.436)
				* CFrame.Angles(0, 0, side * (if style % 2 == 0 then 0.14 else -0.16)),
			hair
		)
	end
	local mouth = detail(
		model,
		head,
		"Bouche",
		Vector3.new(0.19 + style * 0.015, 0.049, 0.035),
		CFrame.new(0, -0.177, -0.453) * CFrame.Angles(0, 0, (style - 2) * 0.045),
		skin:Lerp(INK, 0.52)
	)
	roundedDetail(mouth)
end

local function dressTorso(model, torso, actor, shorts)
	local shirt, trim = actor.color, actor.accent
	local seam = trim:Lerp(shirt, 0.32)
	detail(model, torso, "Ceinture du short", Vector3.new(1.22, 0.31, 0.72), CFrame.new(0, -0.64, 0), shorts)
	detail(model, torso, "Col", Vector3.new(0.49, 0.082, 0.43), CFrame.new(0, 0.56, -0.042), trim)
	for _, side in { -1, 1 } do
		detail(
			model,
			torso,
			"Empiècement latéral",
			Vector3.new(0.17, 0.98, 0.69),
			CFrame.new(side * 0.57, -0.02, 0),
			shirt:Lerp(INK, 0.20)
		)
	end
	detail(
		model,
		torso,
		"Ligne diagonale",
		Vector3.new(0.12, 0.80, 0.035),
		CFrame.new(-0.36, -0.02, -0.362) * CFrame.Angles(0, 0, math.rad(-19)),
		seam
	)
	detail(
		model,
		torso,
		"Écusson tissé",
		Vector3.new(0.14, 0.14, 0.047),
		CFrame.new(0.29, 0.24, -0.359) * CFrame.Angles(0, 0, math.pi / 4),
		trim
	)
	local backNumber = panelText(torso, Enum.NormalId.Back, tostring(actor.number), trim)
	backNumber.Size = UDim2.fromScale(0.78, 0.66)
	backNumber.Position = UDim2.fromScale(0.11, 0.15)
	local frontNumber = panelText(torso, Enum.NormalId.Front, tostring(actor.number), trim)
	frontNumber.Size = UDim2.fromScale(0.26, 0.31)
	frontNumber.Position = UDim2.fromScale(0.58, 0.53)
end

local function makeArm(model, actor, start, side)
	local arm = block(
		model,
		if side < 0 then "Bras gauche" else "Bras droit",
		Vector3.new(0.42, 0.49, 0.47),
		start + Vector3.new(side * 0.82, 0.31, 0),
		actor.color
	)
	detail(model, arm, "Ourlet", Vector3.new(0.43, 0.072, 0.478), CFrame.new(0, -0.207, 0), actor.accent)
	detail(
		model,
		arm,
		"Avant-bras",
		Vector3.new(0.32, 0.56, 0.34),
		CFrame.new(0, -0.447, -0.056) * CFrame.Angles(0.15, 0, 0),
		actor.skin
	)
	if actor.keeper then
		detail(model, arm, "Gant", Vector3.new(0.438, 0.39, 0.42), CFrame.new(0, -0.753, -0.13), actor.accent)
		detail(model, arm, "Paume du gant", Vector3.new(0.34, 0.285, 0.045), CFrame.new(0, -0.75, -0.354), INK)
	end
	return arm
end

local function makeLeg(model, actor, shorts, start, side)
	local shirt, trim = actor.color, actor.accent
	local x = side * 0.33
	local suffix = if side < 0 then " gauche" else " droit"
	local thigh = block(
		model,
		"Cuisse" .. suffix,
		Vector3.new(0.49, UPPER_LEG, 0.53),
		start + Vector3.new(x, -ROOT_TO_HIP - UPPER_LEG / 2, 0),
		shorts
	)
	detail(
		model,
		thigh,
		"Liseré du short",
		Vector3.new(0.508, 0.078, 0.54),
		CFrame.new(0, -UPPER_LEG / 2 + 0.09, 0),
		trim
	)
	local shin = block(
		model,
		"Mollet" .. suffix,
		Vector3.new(0.352, LOWER_LEG, 0.369),
		start + Vector3.new(x, -ROOT_TO_HIP - UPPER_LEG - LOWER_LEG / 2, 0),
		shirt
	)
	detail(
		model,
		shin,
		"Genou",
		Vector3.new(0.366, 0.205, 0.394),
		CFrame.new(0, LOWER_LEG / 2 - 0.02, 0),
		actor.skin
	)
	detail(
		model,
		shin,
		"Bord de chaussette",
		Vector3.new(0.368, 0.105, 0.386),
		CFrame.new(0, LOWER_LEG / 2 - 0.195, 0),
		trim
	)
	local boot =
		block(model, "Crampon" .. suffix, Vector3.new(0.41, 0.202, 0.70), Vector3.new(x, SHOE_HEIGHT, -0.17), INK)
	detail(model, boot, "Semelle", Vector3.new(0.418, 0.065, 0.714), CFrame.new(0, -0.109, 0), trim)
	detail(
		model,
		boot,
		"Empeigne",
		Vector3.new(0.355, 0.047, 0.34),
		CFrame.new(0, 0.10, -0.115),
		shirt:Lerp(WHITE, 0.34)
	)
	return thigh, shin, boot
end

function Arena.spawnFootballer(arena, actor)
	local model = Instance.new("Model")
	model.Name = actor.id
	model:SetAttribute("DisplayName", actor.name)
	model:SetAttribute("Number", actor.number)
	model:SetAttribute("Keeper", actor.keeper == true)

	local start = UP * RIG_HEIGHT
	local shorts = actor.color:Lerp(INK, 0.72)
	local torso = block(model, "Root", Vector3.new(1.31, 1.13, 0.71), start, actor.color, Enum.Material.Fabric)
	torso.CastShadow = true
	model.PrimaryPart = torso
	dressTorso(model, torso, actor, shorts)
	makeFace(model, torso, actor)
	local arms, legs, shins, boots = {}, {}, {}, {}
	for index, side in { -1, 1 } do
		arms[index] = makeArm(model, actor, start, side)
		legs[index], shins[index], boots[index] = makeLeg(model, actor, shorts, start, side)
	end

	local shadow = block(
		model,
		"Ombre de contact",
		Vector3.new(0.025, 1.47, 1.86),
		CFrame.new(0, 0.021, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(23, 54, 43)
	)
	shadow.Shape = Enum.PartType.Cylinder
	shadow.Transparency = 0.60
	local marker = selectionMarker(torso)
	model.Parent = arena.footballers

	return {
		model = model,
		root = torso,
		arms = arms,
		legs = legs,
		shins = shins,
		boots = boots,
		marker = marker,
		parts = { torso, arms[1], arms[2], legs[1], legs[2], shadow, shins[1], shins[2], boots[1], boots[2] },
		frames = table.create(10),
		preferredLeg = if actor.foot == "G" then -1 else 1,
		gait = (actor.number * 0.37) % 1,
		strideBlend = 0,
		sprintBlend = 0,
		jockeyBlend = 0,
		carryBlend = 0,
		turnBlend = 0,
	}
end

local gestures = {
	pass = { length = 0.34, peak = 0.047, pitch = -0.08, rise = 0.02, leg = 0.69, arm = 0.30, brace = 0.64 },
	shoot = { length = 0.41, peak = 0.055, pitch = -0.17, rise = 0.08, leg = 0.97, arm = 0.65, brace = 0.82 },
	throw = { length = 0.41, peak = 0.09, pitch = 0.18, arm = 0.1, raise = 1.15, brace = 0.7 },
	header = { length = 0.39, peak = 0.095, pitch = 0.39, rise = 0.43, leg = 0.12, raise = 0.37, brace = 0.8 },
	tackle = { length = 0.35, peak = 0.075, pitch = 0.16, rise = -0.19, leg = 0.76, arm = 0.30, brace = 0.79 },
	slide = {
		length = 0.57,
		peak = 0.13,
		pitch = -0.52,
		rise = -0.94,
		leg = 1.05,
		arm = -0.25,
		roll = 0.50,
		brace = 1,
	},
	save = {
		length = 0.47,
		peak = 0.12,
		pitch = 0.12,
		rise = -0.38,
		arm = -0.29,
		roll = 0.62,
		raise = 0.72,
		brace = 1,
	},
	dive = {
		length = 0.61,
		peak = 0.16,
		pitch = 0.13,
		rise = -0.62,
		arm = -0.36,
		roll = 0.88,
		raise = 0.88,
		brace = 1,
	},
	celebrate = { length = 0.88, peak = 0.29, pitch = -0.09, rise = 0.48, raise = 0.83, brace = 0.7 },
	feint = {
		length = 0.36,
		peak = 0.1,
		pitch = -0.10,
		rise = -0.19,
		leg = 0.25,
		arm = 0.26,
		roll = -0.29,
		brace = 0.55,
	},
}
gestures.shot = gestures.shoot
gestures.lob, gestures.clear = gestures.shoot, gestures.shoot

local function smoothStep(alpha)
	alpha = math.clamp(alpha, 0, 1)
	return alpha * alpha * (3 - 2 * alpha)
end

local function pulse(elapsed, peak, length)
	return if elapsed < peak
		then smoothStep(elapsed / peak)
		else 1 - smoothStep((elapsed - peak) / (length - peak))
end

local function damp(value, target, frequency, elapsed)
	return value + (target - value) * (1 - math.exp(-frequency * elapsed))
end

local function actionPose(action, elapsed)
	local gesture = gestures[action]
	if gesture then
		local weight = pulse(elapsed, gesture.peak, gesture.length)
		return (gesture.pitch or 0) * weight,
			(gesture.rise or 0) * weight,
			(gesture.leg or 0) * weight,
			(gesture.arm or 0) * weight,
			(gesture.roll or 0) * weight,
			(gesture.raise or 0) * weight,
			gesture.brace * weight
	end
	return 0, 0, 0, 0, 0, 0, 0
end

local function segmentFrame(first, last, side)
	local up = (first - last).Unit
	local right = side - up * side:Dot(up)
	if right.Magnitude < 0.001 then
		right = UP:Cross(up)
	end
	return CFrame.fromMatrix((first + last) / 2, right.Unit, up)
end

local function poseLeg(visual, index, torso, facing, shoe, tilt)
	local side = if index == 1 then -1 else 1
	local localSide = facing.RightVector
	local hip = torso * Vector3.new(0.33 * side, -ROOT_TO_HIP, 0)
	local ankleOffset = -facing.LookVector * 0.16 + UP * 0.12
	local offset = shoe + localSide * (0.32 * side) + ankleOffset - hip
	local maxReach = UPPER_LEG + LOWER_LEG - 0.008
	local distance = offset.Magnitude
	if distance > maxReach then
		-- Shorten the step along the ground first. The shoe follows the solved ankle.
		local height = math.clamp(offset.Y, -maxReach, maxReach)
		local plane = Vector3.new(offset.X, 0, offset.Z)
		if plane.Magnitude > 0.001 then
			offset = plane.Unit * math.sqrt(math.max(0, maxReach ^ 2 - height ^ 2)) + UP * height
		else
			offset = UP * height
		end
		distance = offset.Magnitude
	end
	local axis = if distance > 0.001 then offset / distance else -UP
	distance = math.max(distance, 0.24)
	local bend = facing.LookVector - axis * facing.LookVector:Dot(axis)
	if bend.Magnitude < 0.001 then
		bend = localSide - axis * localSide:Dot(axis)
	end
	local height = (UPPER_LEG ^ 2 - LOWER_LEG ^ 2 + distance ^ 2) / (2 * distance)
	local knee = hip + axis * height + bend.Unit * math.sqrt(math.max(0, UPPER_LEG ^ 2 - height ^ 2))
	local joint = hip + axis * distance
	visual.frames[index + 3] = segmentFrame(hip, knee, localSide)
	visual.frames[index + 6] = segmentFrame(knee, joint, localSide)
	visual.frames[index + 8] = CFrame.new(joint - ankleOffset) * facing.Rotation * CFrame.Angles(tilt, 0, 0)
end

local function stepPose(phase, support)
	if phase < support then
		return 1 - 2 * phase / support, 0, 0
	end
	local swing = (phase - support) / (1 - support)
	local lift = math.sin(math.pi * swing) ^ 2
	return 2 * smoothStep(swing) - 1, lift, math.sin(swing * (2 * math.pi)) * 0.22 * lift
end

function Arena.pose(visual, position, face, speed, time, action, actionTime, selected, motion)
	local direction = Vector3.new(face.X, 0, face.Z)
	if direction.Magnitude < 0.01 then
		direction = Vector3.xAxis
	end

	local elapsed = visual.lastTime and math.clamp(time - visual.lastTime, 0, 0.12) or 0
	local targetMove = smoothStep(speed / 15)
	local targetSprint = smoothStep((speed - 15) / (if motion and motion.sprint then 7 else 11))
	if visual.lastPosition and (visual.lastPosition - position).Magnitude > 6 + speed * elapsed then
		visual.strideBlend, visual.sprintBlend, visual.turnBlend = targetMove, targetSprint, 0
	end
	visual.lastTime, visual.lastPosition = time, position
	visual.strideBlend = damp(visual.strideBlend, targetMove, 12, elapsed)
	visual.sprintBlend = damp(visual.sprintBlend, targetSprint, 9, elapsed)
	visual.jockeyBlend = damp(visual.jockeyBlend, if motion and motion.jockey then 1 else 0, 10, elapsed)
	visual.carryBlend = damp(visual.carryBlend, if motion and motion.carrying then 1 else 0, 12, elapsed)
	local move = visual.strideBlend
	local sprint, jockey, carrying = visual.sprintBlend, visual.jockeyBlend, visual.carryBlend
	visual.gait = (visual.gait + elapsed * math.min(speed * 0.082, 2.45)) % 1
	local wave = visual.gait * (2 * math.pi)
	local pitch, rise, driveLeg, driveArm, roll, raise, brace = actionPose(action, actionTime or 0)
	local run = move * (1 - brace)
	local stride = math.cos(wave) * run
	local bob = (1 - math.cos(2 * wave)) * (0.025 + sprint * 0.035) * run
	local stance = RIG_HEIGHT + bob + rise - move * (0.075 + sprint * 0.07) - jockey * 0.15
	local rootPosition = position + UP * stance
	local basis = CFrame.lookAt(rootPosition, rootPosition + direction)
	local velocity = if motion then motion.velocity else Vector3.zero
	local travel = if speed > 1 and velocity.Magnitude > 1 then velocity.Unit else basis.LookVector
	local lateral = basis.RightVector:Dot(travel)
	visual.turnBlend = damp(visual.turnBlend, lateral * run * (1 - jockey * 0.64), 10, elapsed)
	local torso = basis
		* CFrame.Angles(
			pitch - run * (0.07 + sprint * 0.17 + carrying * 0.045) + jockey * 0.12,
			0.10 * stride,
			roll - 0.17 * visual.turnBlend
		)
	local reach = (0.54 + sprint * 0.34) * run * (1 - jockey * 0.32 - carrying * 0.13)
	local support = 0.57 - sprint * 0.18 + jockey * 0.07
	local touchTime = if motion and motion.carrying then motion.touchTime else nil
	local touch = if touchTime then pulse(time - touchTime, 0.038, 0.15) else 0
	if touchTime ~= visual.lastTouchTime then
		visual.lastTouchTime = touchTime
		local foot = if visual.preferredLeg == -1 then 1 else 2
		if move > 0.5 and jockey < 0.5 then
			foot = if visual.gait < 0.5 then 2 else 1
		end
		visual.touchFoot = foot
	end
	local armSwing = stride * (0.42 + sprint * 0.24) * (1 - jockey * 0.5)
	local armSpread = 0.12 + raise * 0.47 + jockey * 0.24
	visual.frames[1] = torso
	visual.frames[2] = torso
		* CFrame.new(-0.82, 0.31, 0)
		* CFrame.Angles(-armSwing - driveArm + raise * 2.1, 0, -armSpread)
	visual.frames[3] = torso
		* CFrame.new(0.82, 0.31, 0)
		* CFrame.Angles(armSwing + driveArm + raise * 2.1, 0, armSpread)
	visual.frames[6] = CFrame.new(position.X, 0.023, position.Z)
		* basis.Rotation
		* CFrame.Angles(0, 0, math.pi / 2)
	for index = 1, 2 do
		local phase = (visual.gait + (index - 1) * 0.5) % 1
		local stridePosition, lift, tilt = stepPose(phase, support)
		local preferred = (index == 1) == (visual.preferredLeg == -1)
		local tap = if visual.touchFoot == index then touch * (1 - brace) else 0
		local kick = if preferred then driveLeg else -driveLeg * 0.15
		local elevation = SHOE_HEIGHT + lift * run * (0.24 + sprint * 0.19) + math.max(0, rise) * 0.72
		elevation += (if preferred then driveLeg * 0.12 else 0) + tap * 0.09
		local shoe = position
			+ travel * (stridePosition * reach + tap * 0.23)
			+ basis.LookVector * kick
			+ UP * elevation
		poseLeg(visual, index, torso, basis, shoe, tilt * run - kick * 0.12)
	end

	Workspace:BulkMoveTo(visual.parts, visual.frames, Enum.BulkMoveMode.FireCFrameChanged)
	if visual.marker.Enabled ~= (selected == true) then
		visual.marker.Enabled = selected == true
	end
end

return Arena
