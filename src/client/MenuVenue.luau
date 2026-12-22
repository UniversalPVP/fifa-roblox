local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local FootballModel = require(Shared.FootballModel)

local Venue = {}

local origin = require(script.Parent.MenuArchitecture).origin
local playerPosition = Vector3.new(-3.22, 0.015, -2.7)
-- The host stands just off centre relative to the lens. Line the footwork
-- up with that axis so a forward tap does not look like a sideways pass.
local playerPose = CFrame.lookAlong(origin + playerPosition, Vector3.new(0.135, 0, -1))
local concrete = Color3.fromRGB(102, 117, 114)
local limestone = Color3.fromRGB(181, 184, 164)
local graphite = Color3.fromRGB(26, 40, 42)
local metal = Color3.fromRGB(51, 67, 65)
local bronze = Color3.fromRGB(158, 113, 72)
local amber = Color3.fromRGB(255, 213, 164)
local chalk = Color3.fromRGB(231, 234, 213)
local cool = Color3.fromRGB(216, 236, 250)
local lime = Color3.fromRGB(65, 241, 106)
local turf = { Color3.fromRGB(72, 111, 57), Color3.fromRGB(61, 93, 49) }

local function model(parent, name)
	local result = Instance.new("Model")
	result.Name, result.Parent = name, parent
	return result
end

local function block(parent, name, size, transform, color, material)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, transform + origin
	part.Material, part.Color = material or Enum.Material.SmoothPlastic, color
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function at(parent, name, size, position, color, material)
	return block(parent, name, size, CFrame.new(position), color, material)
end

local function oval(parent, name, size, position, color, material)
	local part = at(parent, name, size, position, color, material)
	part.Shape = Enum.PartType.Ball
	return part
end

local function beam(parent, name, first, last, thickness, color)
	return block(
		parent,
		name,
		Vector3.new(thickness, thickness, (first - last).Magnitude),
		CFrame.lookAt((first + last) / 2, last),
		color,
		Enum.Material.Metal
	)
end

local function strip(parent, name, size, transform, color)
	local lens = block(parent, name, size, transform, color, Enum.Material.Neon)
	lens.CastShadow = false
	return lens
end

local function spot(source, color, face, range, angle, brightness, shadows)
	local light = Instance.new("SpotLight")
	light.Color, light.Face, light.Range = color, face, range
	light.Angle, light.Brightness, light.Shadows = angle, brightness, shadows
	light.Parent = source
end

local function pitchLine(parent, first, last)
	local start = Vector3.new(first.X, 0.016, first.Y)
	local finish = Vector3.new(last.X, 0.016, last.Y)
	local line = block(
		parent,
		"Marquage",
		Vector3.new(0.10, 0.018, (start - finish).Magnitude + 0.015),
		CFrame.lookAt((start + finish) * 0.5, finish),
		chalk
	)
	line.CastShadow = false
end

local function mark(parent, name, position, diameter)
	local line = block(
		parent,
		name,
		Vector3.new(0.021, diameter, diameter),
		CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2),
		chalk
	)
	line.Shape, line.CastShadow = Enum.PartType.Cylinder, false
end

local function circleArc(parent, center, radius, first, sweep, segments)
	local previous = center + Vector2.new(math.cos(first), math.sin(first)) * radius
	for index = 1, segments do
		local angle = first + sweep * index / segments
		local nextPoint = center + Vector2.new(math.cos(angle), math.sin(angle)) * radius
		pitchLine(parent, previous, nextPoint)
		previous = nextPoint
	end
end

local function goal(parent, x, z, direction)
	local frameHeight, frameWidth, depth = 4.65, 12.6, 2.85
	local left, right = x - frameWidth / 2, x + frameWidth / 2
	local rear = z + depth * direction
	for _, post in { left, right } do
		beam(parent, "Poteau de but", Vector3.new(post, 0, z), Vector3.new(post, frameHeight, z), 0.17, chalk)
		beam(
			parent,
			"Retour de filet",
			Vector3.new(post, frameHeight, z),
			Vector3.new(post, 0.1, rear),
			0.045,
			chalk
		)
		beam(parent, "Cadre arrière", Vector3.new(post, 0.10, rear), Vector3.new(post, 0.10, z), 0.11, chalk)
	end
	beam(
		parent,
		"Transversale",
		Vector3.new(left, frameHeight, z),
		Vector3.new(right, frameHeight, z),
		0.17,
		chalk
	)
	beam(parent, "Rail de filet", Vector3.new(left, 0.10, rear), Vector3.new(right, 0.10, rear), 0.11, chalk)
	local twine = Color3.fromRGB(185, 203, 188)
	for line = 1, 15 do
		local xOffset = left + line * frameWidth / 16
		local thread = beam(
			parent,
			"Maille verticale",
			Vector3.new(xOffset, frameHeight, z),
			Vector3.new(xOffset, 0.10, rear),
			0.021,
			twine
		)
		thread.CastShadow = false
	end
	for line = 1, 7 do
		local h = frameHeight * line / 8
		local back = z + (rear - z) * (1 - line / 8)
		local thread = beam(
			parent,
			"Maille horizontale",
			Vector3.new(left, h, back),
			Vector3.new(right, h, back),
			0.022,
			twine
		)
		thread.CastShadow = false
	end
end

local function field(parent)
	local ground = model(parent, "Terrain d’entraînement")
	local x, halfWidth, halfLength = -2, 30, 33
	at(
		ground,
		"Assiette paysagée",
		Vector3.new(354, 0.6, 310),
		Vector3.new(0, -0.46, 58),
		turf[1],
		Enum.Material.Grass
	)
	for stripe = 0, 9 do
		local lane = at(
			ground,
			"Tonte alternée",
			Vector3.new(71, 0.16, 7.3),
			Vector3.new(x, -0.08, (stripe - 4.5) * 7.3),
			turf[stripe % 2 + 1],
			Enum.Material.Grass
		)
		lane.CastShadow = false
	end
	local left, right = x - halfWidth, x + halfWidth
	pitchLine(ground, Vector2.new(left, -halfLength), Vector2.new(left, halfLength))
	pitchLine(ground, Vector2.new(right, -halfLength), Vector2.new(right, halfLength))
	pitchLine(ground, Vector2.new(left, 0), Vector2.new(right, 0))
	circleArc(ground, Vector2.new(x, 0), 6.1, 0, math.pi * 2, 32)
	mark(ground, "Point central", Vector3.new(x, 0.014, 0), 0.27)
	for _, direction in { -1, 1 } do
		local endLine = halfLength * direction
		pitchLine(ground, Vector2.new(left, endLine), Vector2.new(right, endLine))
		for _, area in { { 10.1, 8.5 }, { 7.25, 3.2 } } do
			local a, b = x - area[1], x + area[1]
			local inside = endLine - area[2] * direction
			pitchLine(ground, Vector2.new(a, endLine), Vector2.new(a, inside))
			pitchLine(ground, Vector2.new(b, endLine), Vector2.new(b, inside))
			pitchLine(ground, Vector2.new(a, inside), Vector2.new(b, inside))
		end
		local penalty = endLine - 5.85 * direction
		mark(ground, "Point de penalty", Vector3.new(x, 0.014, penalty), 0.24)
		local angle = math.asin(2.65 / 4.5)
		local start = if direction == 1 then math.pi + angle else angle
		circleArc(ground, Vector2.new(x, penalty), 4.5, start, math.pi - 2 * angle, 10)
		goal(model(ground, if direction == 1 then "But nord" else "But sud"), x, endLine, direction)
	end
end

local function projector(parent, position, target, brightness, castsShadows)
	local group = model(parent, "Mât d’éclairage")
	local base = Vector3.new(position.X, 0, position.Z)
	local arm = Vector3.new(0.75, 0, 0.24)
	for _, sign in { -1, 1 } do
		local spread = arm * sign
		beam(group, "Jambe de force", base + spread, position + spread * 0.26, 0.25, graphite)
	end
	for tier = 0, 3 do
		local a, b = (tier + 0.1) / 4, (tier + 1) / 4
		local side = if tier % 2 == 0 then 1 else -1
		beam(
			group,
			"Contreventement",
			base:Lerp(position, a) + arm * (1 - a * 0.74) * side,
			base:Lerp(position, b) - arm * (1 - b * 0.74) * side,
			0.14,
			metal
		)
	end
	at(
		group,
		"Ancrage",
		Vector3.new(1.95, 0.38, 1.28),
		base + Vector3.yAxis * 0.19,
		concrete,
		Enum.Material.Concrete
	)
	local aiming = CFrame.lookAt(position, target)
	for row = 0, 1 do
		block(
			group,
			"Rampe métallique",
			Vector3.new(5.18, 0.76, 0.38),
			aiming * CFrame.new(0, row * 0.86, 0),
			graphite,
			Enum.Material.Metal
		)
		for column = 0, 3 do
			local lens = aiming * CFrame.new((column - 1.5) * 1.25, row * 0.86, -0.206)
			strip(group, "Optique LED", Vector3.new(1.025, 0.52, 0.045), lens, cool)
		end
	end
	local source = block(group, "Faisceau principal", Vector3.one, aiming * CFrame.new(0, 0.45, -0.3), graphite)
	source.Transparency, source.CastShadow = 1, false
	spot(source, cool, Enum.NormalId.Front, 60, 94, brightness, castsShadows)
end

local function lightPlayer(scene, name, position, color, range, brightness, shadows)
	local source = at(scene, name, Vector3.one, position, chalk)
	source.Transparency, source.CastShadow = 1, false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, range, brightness, shadows
	light.Parent = source
end

local function signage(parent, x, y, z, width, title, caption)
	local plate = at(
		parent,
		"Enseigne " .. title,
		Vector3.new(width, 2.65, 0.14),
		Vector3.new(x, y, z),
		graphite,
		Enum.Material.Metal
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 26
	gui.LightInfluence, gui.Parent = 0.12, plate
	for index, content in { title, caption } do
		local text = Instance.new("TextLabel")
		text.Name, text.Text = content, content
		text.Position = UDim2.fromScale(0.04, if index == 1 then 0.10 else 0.63)
		text.Size = UDim2.fromScale(0.92, if index == 1 then 0.50 else 0.24)
		text.TextColor3 = if index == 1 then chalk else amber
		text.Font = if index == 1 then Enum.Font.BuilderSansBold else Enum.Font.Code
		text.BackgroundTransparency, text.TextScaled = 1, true
		text.TextXAlignment = Enum.TextXAlignment.Center
		text.Parent = gui
	end
end

local function wing(parent, xMin, xMax, timberOuter)
	local x = (xMin + xMax) * 0.5
	local width = xMax - xMin
	local front = 45.08
	at(
		parent,
		"Allège de travertin",
		Vector3.new(width, 0.84, 0.82),
		Vector3.new(x, 0.42, front),
		limestone,
		Enum.Material.Concrete
	)
	at(
		parent,
		"Linteau en profilé",
		Vector3.new(width, 2.18, 0.84),
		Vector3.new(x, 7.94, front),
		metal,
		Enum.Material.Metal
	)
	at(
		parent,
		"Appui de vitrage",
		Vector3.new(width, 0.14, 0.97),
		Vector3.new(x, 0.89, front),
		bronze,
		Enum.Material.Metal
	)
	at(
		parent,
		"Traverse filante",
		Vector3.new(width, 0.13, 0.24),
		Vector3.new(x, 4.58, front - 0.53),
		graphite,
		Enum.Material.Metal
	)
	local bayWidth = width / 8
	for bay = 0, 7 do
		local center = xMin + (bay + 0.5) * bayWidth
		local pane = at(
			parent,
			"Vitrage fumé",
			Vector3.new(bayWidth - 0.10, 5.93, 0.14),
			Vector3.new(center, 3.84, front),
			if bay % 3 == 0 then Color3.fromRGB(94, 123, 123) else Color3.fromRGB(134, 152, 144),
			Enum.Material.Glass
		)
		pane.Transparency, pane.CastShadow = 0.58, false
		local post = at(
			parent,
			"Montant de façade",
			Vector3.new(0.15, 6.16, 0.31),
			Vector3.new(center - bayWidth / 2, 3.85, front - 0.13),
			graphite,
			Enum.Material.Metal
		)
		post.CastShadow = false
	end
	local wood = Color3.fromRGB(123, 89, 61)
	for index = 0, 7 do
		local panelX = timberOuter + index * 0.43
		at(
			parent,
			"Claire-voie en chêne",
			Vector3.new(0.21, 5.95, 0.65),
			Vector3.new(panelX, 3.87, front - 0.54),
			wood,
			Enum.Material.Wood
		)
	end
	at(
		parent,
		"Sous-face du débord",
		Vector3.new(width, 0.21, 5.65),
		Vector3.new(x, 7.06, 47.15),
		wood,
		Enum.Material.WoodPlanks
	)
	for index = -1, 1 do
		local lens = strip(
			parent,
			"Éclairage sous auvent",
			Vector3.new(2.25, 0.08, 0.15),
			CFrame.new(x + width * 0.27 * index, 6.93, 44.65),
			amber
		)
		spot(lens, amber, Enum.NormalId.Bottom, 15, 112, 2.05, false)
	end
end

local function pavilion(parent)
	local hall = model(parent, "Pavillon du Méridien")
	wing(hall, -52, -8, -50.2)
	wing(hall, 8, 54, 48.5)
	for _, x in { -52, 54 } do
		at(
			hall,
			"Mur latéral",
			Vector3.new(0.72, 9.23, 49),
			Vector3.new(x, 4.60, 69.5),
			concrete,
			Enum.Material.Concrete
		)
	end
	at(
		hall,
		"Façade arrière",
		Vector3.new(106.7, 9.23, 0.62),
		Vector3.new(1, 4.60, 94),
		graphite,
		Enum.Material.Metal
	)
	at(
		hall,
		"Dalle du pavillon",
		Vector3.new(106, 0.19, 49),
		Vector3.new(1, -0.125, 69.5),
		concrete,
		Enum.Material.Concrete
	)
	at(
		hall,
		"Toiture mate",
		Vector3.new(108.8, 0.54, 50.2),
		Vector3.new(1, 9.53, 69.2),
		graphite,
		Enum.Material.Metal
	)
	at(
		hall,
		"Auvent filant",
		Vector3.new(109.1, 0.46, 6.4),
		Vector3.new(1, 8.91, 43.4),
		limestone,
		Enum.Material.Concrete
	)
	at(
		hall,
		"Larmier en bronze",
		Vector3.new(109.15, 0.11, 0.17),
		Vector3.new(1, 8.75, 40.14),
		bronze,
		Enum.Material.Metal
	)
	at(
		hall,
		"Cadre béton du tunnel",
		Vector3.new(18.9, 1.56, 1.34),
		Vector3.new(0, 7.79, 45.0),
		limestone,
		Enum.Material.Concrete
	)
	for _, x in { -8.65, 8.65 } do
		at(
			hall,
			"Tableau du tunnel",
			Vector3.new(1.22, 7.0, 1.48),
			Vector3.new(x, 3.50, 45.0),
			limestone,
			Enum.Material.Concrete
		)
		strip(hall, "Balise d’accès", Vector3.new(0.12, 4.32, 0.072), CFrame.new(x * 0.952, 2.62, 44.24), lime)
	end
	strip(hall, "Guide lumineux d’accès", Vector3.new(14.9, 0.07, 0.10), CFrame.new(0, 7.01, 44.31), amber)
	signage(hall, -22.3, 7.79, 44.56, 20.7, "PLEIN AXE", "CENTRE DU MÉRIDIEN")
end

local function horizon(parent)
	local group = model(parent, "Lisière du Méridien")
	for i = 0, 7 do
		local height = 18 + 13 * (0.5 + 0.5 * math.sin(i * 0.91 + 1.6))
		local hill = oval(
			group,
			"Relief",
			Vector3.new(78 + i % 4 * 13, height, 81),
			Vector3.new(-161 + i * 44, -height * 0.24, 154 + math.sin(i * 2.04) * 12),
			Color3.fromRGB(51, 72, 79)
		)
		hill.CastShadow = false
	end
	for i = 0, 14 do
		local x, z = -108 + i * 15.7 + math.sin(i * 1.77) * 2, 115 + math.cos(i * 1.93) * 11
		local height = 6.8 + (0.5 + 0.5 * math.cos(i * 2.11)) * 3.75
		local green = Color3.fromRGB(49 + (i % 3) * 5, 76 + (i % 4) * 3, 57 + (i % 3) * 5)
		local trunk = at(
			group,
			"Tronc",
			Vector3.new(0.51, height * 0.83, 0.51),
			Vector3.new(x, height * 0.41, z),
			Color3.fromRGB(64, 65, 53),
			Enum.Material.Wood
		)
		trunk.CastShadow = false
		for crown = -1, 1, 2 do
			local foliage = oval(
				group,
				"Feuillage",
				Vector3.new(height * 0.47, height * 0.65, height * 0.50),
				Vector3.new(x + crown * 1.22, height * (0.76 + crown * 0.07), z),
				green,
				Enum.Material.LeafyGrass
			)
			foliage.CastShadow = false
		end
	end
end

local function trainingEquipment(parent)
	local group = model(parent, "Atelier de conduite de balle")
	for index = 0, 5 do
		local base = Vector3.new(19.3 + math.sin(index * 1.57) * 0.86, 0.08, 8 + index * 2.25)
		oval(group, "Coupelle fluo", Vector3.new(0.50, 0.19, 0.46), base, if index % 2 == 0 then lime else amber)
	end
	for index = 0, 2 do
		local z = 10 + index * 2.8
		local first, last = Vector3.new(23, 0.54, z), Vector3.new(24.73, 0.54, z)
		beam(group, "Barre de haie", first, last, 0.10, lime)
		for _, p in { first, last } do
			beam(group, "Montant de haie", p, p * Vector3.new(1, 0, 1) + Vector3.new(0, 0.04, 0.30), 0.10, lime)
			at(
				group,
				"Pied antidérapant",
				Vector3.new(0.20, 0.10, 0.53),
				Vector3.new(p.X, 0.05, p.Z + 0.25),
				graphite,
				Enum.Material.Rubber
			)
		end
	end
	for index = 0, 2 do
		local x, z = 25.3 + index * 1.13, 21.3
		beam(group, "Jalon", Vector3.new(x, 0, z), Vector3.new(x, 2.3, z), 0.085, amber)
		oval(
			group,
			"Socle",
			Vector3.new(0.42, 0.12, 0.42),
			Vector3.new(x, 0.065, z),
			graphite,
			Enum.Material.Rubber
		)
	end
end

local function apron(parent)
	local group = model(parent, "Parvis du terrain")
	at(
		group,
		"Allée en béton balayé",
		Vector3.new(109.4, 0.21, 8.9),
		Vector3.new(1, -0.083, 40.9),
		concrete,
		Enum.Material.Concrete
	)
	at(
		group,
		"Axe d’accès au tunnel",
		Vector3.new(15.85, 0.15, 9.9),
		Vector3.new(0, -0.04, 40.12),
		graphite,
		Enum.Material.Asphalt
	)
	for _, side in { -1, 1 } do
		at(
			group,
			"Bord de voie",
			Vector3.new(0.105, 0.025, 9.9),
			Vector3.new(side * 7.82, 0.045, 40.12),
			bronze,
			Enum.Material.Metal
		)
		for bay = 0, 3 do
			local x = side * (11.8 + bay * 7.3)
			at(
				group,
				"Montant du garde-corps",
				Vector3.new(0.15, 1.42, 0.15),
				Vector3.new(x, 0.72, 38.12),
				graphite,
				Enum.Material.Metal
			)
		end
		for tier = 0, 1 do
			at(
				group,
				"Main courante",
				Vector3.new(22.1, 0.095, 0.13),
				Vector3.new(side * 22.75, 0.70 + tier * 0.69, 38.12),
				metal,
				Enum.Material.Metal
			)
		end
		at(
			group,
			"Bac de plantation",
			Vector3.new(13.45, 0.87, 2.16),
			Vector3.new(side * 43.9, 0.46, 40.0),
			graphite,
			Enum.Material.Concrete
		)
		for i = 0, 3 do
			local hedge = oval(
				group,
				"Graminées du parvis",
				Vector3.new(2.54, 1.75 + i % 2 * 0.26, 1.7),
				Vector3.new(side * 43.9 + (i - 1.5) * 3.1, 1.27, 40),
				Color3.fromRGB(78, 111 + i * 4, 66),
				Enum.Material.LeafyGrass
			)
			hedge.CastShadow = false
		end
	end
	local stand = model(group, "Abri de touche")
	for _, x in { -30, -20.5 } do
		at(
			stand,
			"Pied d’abri",
			Vector3.new(0.19, 3.1, 0.25),
			Vector3.new(x, 1.55, 42.7),
			graphite,
			Enum.Material.Metal
		)
	end
	at(
		stand,
		"Assise en chêne",
		Vector3.new(9.37, 0.17, 1.32),
		Vector3.new(-25.25, 0.84, 42.33),
		bronze,
		Enum.Material.WoodPlanks
	)
	at(
		stand,
		"Banquette",
		Vector3.new(9.36, 0.68, 0.63),
		Vector3.new(-25.25, 0.37, 42.45),
		graphite,
		Enum.Material.Metal
	)
	at(
		stand,
		"Dossier de touche",
		Vector3.new(9.37, 0.44, 0.18),
		Vector3.new(-25.25, 1.22, 42.87),
		bronze,
		Enum.Material.WoodPlanks
	)
	at(
		stand,
		"Toit de l’abri",
		Vector3.new(10.24, 0.20, 2.95),
		Vector3.new(-25.25, 3.09, 41.92),
		graphite,
		Enum.Material.Metal
	)
end

local function flags(parent)
	local animated = {}
	for index, position in { Vector3.new(10.6, 6.15, 41.0), Vector3.new(-34.4, 6.15, 39.9) } do
		beam(parent, "Hampe", Vector3.new(position.X, 0, position.Z), position + Vector3.yAxis * 0.23, 0.12, metal)
		oval(parent, "Embout de hampe", Vector3.one * 0.20, position + Vector3.yAxis * 0.30, bronze)
		local cloth = { position = position, phase = index * 2.11, segments = {} }
		for segment = 1, 5 do
			local tint = if segment == 4 then chalk else Color3.fromRGB(36, 81, 65)
			local piece = at(
				parent,
				"Fanion du centre",
				Vector3.new(0.40, 1.24, 0.043),
				position,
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
	field(scene)
	horizon(scene)
	pavilion(scene)
	apron(scene)
	trainingEquipment(scene)
	projector(scene, Vector3.new(-29.8, 16.65, 35.8), Vector3.new(-7, 0, 1.5), 1.62, true)
	projector(scene, Vector3.new(28.8, 17.7, 34.8), Vector3.new(4, 0, 4.2), 1.42, false)
	projector(scene, Vector3.new(31.5, 14.0, -11.9), Vector3.new(3, 0, -7.3), 0.92, false)

	local radius = Constants.Ball.Radius
	local ballPosition = playerPose * Vector3.new(0.38, radius, -0.76)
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
		playerPosition + Vector3.new(3.55, 5.85, -3.25),
		Color3.fromRGB(255, 229, 207),
		10,
		1.05,
		true
	)
	lightPlayer(
		scene,
		"Liseré du joueur",
		playerPosition + Vector3.new(-2.2, 5.35, 2.1),
		Color3.fromRGB(184, 224, 255),
		8,
		1.74,
		false
	)
	-- Short, soft fill below the brow. The rim alone leaves the far eye
	-- completely dark when the head turns away from the key.
	lightPlayer(
		scene,
		"Reflet du visage",
		playerPosition + Vector3.new(-0.65, 3.96, -2.05),
		Color3.fromRGB(253, 241, 223),
		4.6,
		0.36,
		false
	)
	local animated = flags(scene)
	Venue.animate(animated, 0)
	return scene, animated
end

Venue.origin = origin
Venue.playerPosition = playerPosition
Venue.playerPose = playerPose

return Venue
