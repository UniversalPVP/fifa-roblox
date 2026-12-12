local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Plan = require(Shared.StadiumPlan)
local Constants = require(Shared.Constants)
local S = Constants.Stadium
local V, C, R = Vector3.new, CFrame.new, Color3.fromRGB
local steel, dark, stone, limestone, trim, ink =
	R(84, 91, 97), R(29, 40, 44), R(139, 137, 123), R(211, 201, 175), R(165, 67, 44), R(22, 63, 59)
local paper = R(246, 239, 213)
local metal, concrete = Enum.Material.Metal, Enum.Material.Concrete
local front = Enum.NormalId.Front
local Venues = require(Shared.Venues)
local Grounds = require(script.Parent.OpenGrounds)
local Mesh = require(script.Parent.VenueMesh)
local Bowl = {}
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

local function panelText(parent, face, value, color, font)
	local surface = Instance.new("SurfaceGui")
	surface.Face = face
	surface.LightInfluence = 0.4
	surface.MaxDistance = 270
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

local function group(parent, name)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end
local function builder(parent, frame)
	return function(name, x, y, z, w, h, d, color, material, tilt)
		local cf = frame * C(x, y, z)
		if tilt then
			cf *= CFrame.Angles(tilt, 0, 0)
		end
		return block(parent, name, V(w, h, d), cf, color, material)
	end
end

local function endWall(parent, cf, text, index)
	local make = builder(group(parent, "Pavillon d’angle"), cf)
	-- The sides expand into the two end walls, leaving the central access open.
	for i = 0, 3 do
		local w = 24 + i * 12
		make("Noyau en brique", 0, 10, i * 6 + 3, w, 21, 6.1, R(128, 74, 55), Enum.Material.Brick)
		make("Galerie vitrée", 0, 21.35, i * 6 + 3, w, 2.1, 6.1, R(52, 68, 70), metal)
		make("Acrotère", 0, 22.64, i * 6 + 3, w + 0.46, 0.57, 6.6, limestone, concrete)
	end
	make("Sortie", 0, 3.55, -0.26, 10, 7.2, 0.6, dark)
	make("Linteau", 0, 7.32, -0.4, 11, 0.48, 1, stone, concrete)
	for _, i in { -1, 1 } do
		make("Pilier", i * 5.25, 3.54, -0.48, 0.57, 7.1, 1, stone, concrete)
		make("Contrefort", i * 10.8, 11, -0.26, 1.3, 22.1, 1.1, limestone, concrete)
		make("Porte", i * 2.35, 3.1, -0.60, 4.52, 6.2, 0.15, ink, metal)
		make("Barre de sortie", i * 2.35, 3.35, -0.73, 3.65, 0.16, 0.12, limestone)
	end
	local sign = make("Panneau d’angle", 0, 14.4, -0.61, 18.9, 8.35, 1.44, dark)
	text(sign, front, if index % 2 == 0 then "PLEIN  AXE" else "MÉRIDIEN", paper, Enum.Font.GothamBlack)
	make("Bandeau ocre", 0, 10.42, -1.37, 18.91, 0.54, 0.11, trim)
	make("Balcon", 0, 20.33, -0.57, 23.2, 0.42, 2.0, limestone)
end

local function terrace(parent, st, text, id)
	local lift = if id == 4 then S.CrownLift else 0
	local root = group(parent, st.name)
	local make = builder(root, st.frame)
	local width = st.length
	local function across(name, y, z, h, depth, tone, mat, opening)
		if opening then
			local w = (width - S.Bay) * 0.5
			for _, i in { -1, 1 } do
				make(name, (w + S.Bay) * 0.5 * i, y, z, w, h, depth, tone, mat)
			end
		else
			make(name, 0, y, z, width, h, depth, tone, mat)
		end
	end
	for row = 1, S.Rows + (if st.covered then S.Upper else 0) do
		local y, z = Plan.row(row)
		local ground = if st.tunnel and row < 8 then -0.4 elseif st.tunnel then 8.6 else -0.4
		-- Above the tunnel the slab has a clear soffit, all other rows sit on the plinth.
		if st.tunnel and row >= 8 then
			across("Gradin", (y + ground) * 0.5, z, y - ground, S.Tread, stone, concrete)
			across("Socle", 4.1, z, 9, S.Tread, dark, concrete, true)
		else
			across("Gradin", (y + ground) * 0.5, z, y - ground, S.Tread, stone, concrete, st.tunnel)
		end
	end
	across("Mur de piste", 0.86, -0.29, 2.38, 0.58, limestone, concrete, st.tunnel)
	across("Garde-corps", 2.22, -0.27, 0.13, 0.2, steel, metal, st.tunnel)
	local back = if st.covered then S.Back else S.Rows * S.Tread + 3
	local y = if st.covered then S.UpperDeck + (S.Upper - 1) * S.Rise else S.First + (S.Rows - 1) * S.Rise
	local z = if st.covered then S.UpperStart + S.Tread * S.Upper else S.Rows * S.Tread
	make(
		"Façade",
		0,
		y * 0.5 - 0.3,
		(z + back) / 2,
		width,
		y + 0.6,
		back - z,
		R(134, 78, 61),
		Enum.Material.Brick
	)
	make("Coursive", 0, y, back - 1, width, 0.14, 2.35, limestone, concrete)
	make("Balustrade", 0, y + 0.87, back, width, 1.82, 0.32, ink, metal)
	if st.covered then
		local deck = S.First + (S.Rows - 1) * S.Rise
		make("Palier", 0, deck * 0.5 - 0.3, 26, width, deck + 0.6, 3, steel, concrete)
		make("Coursive basse", 0, deck + 1.94, 27.28, width, 3.9, 0.45, dark)
		make(
			"Loges",
			0,
			y + 3.46 + lift,
			back - 0.28 + (if id == 4 then 13 else 0),
			width,
			5.75,
			0.41,
			R(49, 67, 76),
			metal
		)
		make(
			"Corniche",
			0,
			y + 1.65 + lift,
			back - 0.55 + (if id == 4 then 13 else 0),
			width,
			0.31,
			1,
			stone,
			concrete
		)
		make("Auvent", 0, 17.92, 26.37, width, 0.68, 3.0, limestone, concrete)
		make("Bandeau", 0, 18.33, 24.85, width, 1.42, 0.3, ink)
		if id == 4 then
			for j = 1, S.CrownRows do
				local level, depth = Plan.row(S.Rows + S.Upper + j)
				across("Troisième balcon", (level - 0.4) / 2, depth, level + 0.4, S.Tread, steel, concrete)
			end
			across("Club", 27.5, 44.92, 3, 0.44, R(42, 65, 84), metal)
			across("Coursive haute", 29.1, 44.07, 0.62, 1.91, paper, metal)
			across("Bardage", 18, 58, 37, 1.5, ink, metal)
			across("Couronnement", 37, 58, 1.2, 2, limestone, metal)
		end
		local roof = make(
			"Couverture nervurée",
			0,
			32.9 + lift - (if id == 4 then 0.61 else 0),
			if id == 4 then 30.6 else 24,
			width + 0.14,
			0.7,
			if id == 4 then 57.2 else 44,
			R(145, 151, 145),
			metal,
			0.092
		)
		roof.CastShadow = true
		make("Rive", 0, 34.49 + lift, 2.09, width, 1.54, 0.56, limestone, metal)
		make("Sous-face", 0, 33.66 + lift, 2.21, width, 0.24, 0.71, ink, metal)
	end
	for bay = 1, st.count do
		local x = (bay - (st.count + 1) * 0.5) * st.width
		if st.covered then
			make("Dalle d’accès", x, 15.21, 26.99, st.width - 5, 3.22, 0.19, stone, concrete)
			make("Vitrage fumé", x, 15.86, 26.87, st.width - 5.3, 1.77, 0.16, R(73, 98, 105), metal)
			local mark = make("Accès", x + st.width * 0.5 - 1.6, 17.18, 26.83, 3.82, 1.18, 0.19, trim)
			text(mark, front, string.format("%02d", bay), paper, Enum.Font.GothamBold)
			if bay % 2 == 0 then
				local band = make("Secteur", x, 18.31, 24.63, st.width * 1.63, 1.36, 0.1, ink)
				text(
					band,
					front,
					if bay == 2
						then string.upper(st.name)
						elseif bay == 4 then Venues.list[id].title
						else "PLEIN  AXE     /     1928",
					paper
				)
			end
		end
		local height = y + lift + (if st.covered then 6 else 1.7)
		make(
			"Pilastre",
			x - st.width * 0.5 + 0.53,
			height * 0.5,
			back + (if id == 4 then 13.65 else 0.12),
			1.2,
			height,
			0.84,
			limestone,
			concrete
		)
		make("Issue extérieure", x, 3.45, back + (if id == 4 then 13.85 else 0.13), 8, 7.1, 0.55, dark, metal)
		make("Marquise", x, 7.15, back + (if id == 4 then 15.76 else 1.76), 10.3, 0.32, 4, steel, metal)
		if not Plan.isPortal(st, bay) then
			local shade = if bay % 3 == 0 then trim elseif st.side == "H" then ink else R(37, 56, 94)
			local sign =
				make("Bâche de tribune", x, 1.29, -0.63, st.width - 0.7, 1.71, 0.12, shade, Enum.Material.Fabric)
			local motto = if st.side == "A"
				then "PARCAGE VISITEUR"
				elseif bay % 3 == 1 then "ICI C’EST CHEZ NOUS"
				elseif bay % 3 == 2 then "LES FIDÈLES"
				else "TOUS ENSEMBLE"
			text(sign, front, motto, paper, Enum.Font.GothamBlack)
		end
	end
end

local sponsors = {
	{ "MÉRIDIEN", R(32, 86, 75), paper },
	{ "COBALT   /   ATELIER", R(41, 63, 132), paper },
	{ "CHAMP LIBRE", R(230, 197, 117), R(56, 44, 31) },
	{ "VECTEUR", R(159, 46, 48), paper },
	{ "PLEIN  AXE", R(231, 227, 211), ink },
}
local function boards(venue, text)
	local parent = group(venue, "Panneaux piste")
	for n, st in Plan.stands do
		local make = builder(parent, st.frame)
		local count = if st.width == S.Bay then 11 else 7
		local w = st.length / count
		for i = 1, count do
			if st.tunnel and math.abs(i - 6) <= 1 then
				continue
			end
			local x = (i - (count + 1) * 0.5) * w
			local z = if st.width == S.Bay then -10 else -9
			local sponsor = sponsors[(i + n * 2 - 1) % #sponsors + 1]
			local panel = make(
				"Annonceur",
				x,
				1.07,
				z,
				w - 0.19,
				2.21,
				0.36,
				sponsor[2],
				Enum.Material.SmoothPlastic,
				-0.087
			)
			text(panel, front, sponsor[1], sponsor[3], Enum.Font.GothamBlack)
			make("Rail", x, 0.075, z - 0.23, w - 0.17, 0.13, 0.22, dark, metal)
		end
	end
end

local function touchline(parent, text, id)
	local root = group(parent, "Tunnel et bancs")
	local make = builder(root, Plan.stands[1].frame)
	make("Moquette", 0, 0.01, 8, 15.2, 0.09, 39, ink, Enum.Material.Fabric)
	make("Plafond", 0, 8.22, 10.36, 24, 0.84, 26, dark, metal)
	make("Vestiaire", 0, 4.35, 23, 24, 9, 0.5, dark)
	local lintel = make("Fronton", 0, 9.21, 6.45, 24, 2.4, 18, ink)
	text(lintel, front, Venues.list[id].title, paper, Enum.Font.GothamBlack)
	make("Encadrement", 0, 7.94, -2.62, 24, 0.31, 0.3, limestone)
	make("Balcon du tunnel", 0, 9.57, 15.76, 24, 1.9, 3.8, stone, concrete)
	for i = 0, 4 do
		local z = 4.2 * i - 1.6
		make("Fermette", 0, 7.57, z, 15.2, 0.52, 0.52, steel, metal)
		local diffuser = make("Réglette", 0, 7.25, z, 7, 0.13, 0.5, paper, Enum.Material.Neon)
		if i == 1 or i == 3 then
			local light = Instance.new("SurfaceLight")
			light.Face = Enum.NormalId.Bottom
			light.Brightness = 1.35
			light.Range = 13
			light.Angle = 125
			light.Color = paper
			light.Parent = diffuser
		end
	end
	for _, side in { -1, 1 } do
		make("Mur en brique", side * 9.85, 3.8, 10.3, 4.32, 8.4, 26, R(138, 79, 56), Enum.Material.Brick)
		make("Pilier de l’entrée", side * 7.8, 3.8, -2.67, 1, 8.3, 0.8, limestone, concrete)
		make("Bande de rive", side * 6.8, 0.081, 8, 0.21, 0.03, 39, paper)
		make("Parement", side * 7.6, 2.13, 10, 0.34, 4.3, 24, ink)
		make("Rampe d’accès", side * 7.16, 2.42, 10, 0.14, 0.14, 24, limestone, metal)
		make("Encadrement intérieur", side * 5, 3.5, 22.64, 6, 7, 0.25, steel, metal)
		local x = side * 20.85
		local shell = make("Coque de l’abri", x, 4.86, -6.45, 17.1, 0.24, 5.1, ink, metal, -0.065)
		shell.CastShadow = true
		make("Dossier de l’abri", x, 2.04, -3.93, 17, 4.64, 0.27, dark)
		make("Estrade", x, 0.056, -6.5, 17, 0.24, 5.44, steel, metal)
		local label = make("Abri", x, 4.61, -9, 17.05, 0.86, 0.27, ink)
		text(label, front, if side == 1 then "DOMICILE" else "VISITEURS", paper)
		for _, sign in { -1, 1 } do
			make("Vitrage", x + 8.29 * sign, 2.51, -6.54, 0.18, 4.66, 4.8, R(139, 168, 173), Enum.Material.Glass).Transparency =
				0.54
			make("Montant", x + 8.29 * sign, 2.43, -8.84, 0.17, 4.77, 0.18, steel, metal)
			make("Zone technique", x + 9.1 * sign, 0.023, -9.6, 0.12, 0.028, 5.6, paper)
		end
		make("Zone technique", x, 0.023, -12.4, 18.3, 0.028, 0.12, paper)
	end
end

local function skyBoxes(parent, cf, id, index)
	local make = builder(group(parent, "Rotonde"), cf)
	local crown = id == 4
	local trimColor = if crown then R(211, 171, 98) else R(184, 83, 44)
	local levels = if crown then 6 else 4
	for j = 0, levels - 1 do
		local span = 24 + j * 9.4
		local y, z = j * 6.2 + 3, 23 + j * 3.12
		make("Baies panoramiques", 0, y, z, span, 6.32, 46, R(45 + j * 4, 64 + j * 3, 74 + j * 4), metal)
		make("Balcon", 0, y + 2.9, z - 1.6, span + 0.4, 0.68, 48, limestone, concrete)
		make("Garde-corps", 0, y + 3.45, z - 25.3, span + 0.4, 1.22, 0.25, trimColor, metal)
		for m = -2, 2 do
			make("Montant", span * 0.2 * m, y, z - 23.12, 0.52, 6, 0.45, steel, metal)
			if j > 0 and (m + j) % 3 ~= 0 then
				make(
					"Lumière des loges",
					span * 0.2 * m,
					y + 1.74,
					z - 23.45,
					span * 0.14,
					0.25,
					0.23,
					paper,
					Enum.Material.Neon
				)
			end
		end
	end
	local cap = levels * 6.2
	make("Casquette", 0, if crown then 41 else 31, 38, 91, 1.48, 62, steel, metal)
	make("Attique", 0, (if crown then 38 else 27.1), 34, 64, (if crown then 6 else 7.4), 42, dark, metal)
	for j = -4, 4 do
		make("Ailette", j * 7.2, cap + 1, 19, 1, 7.9, 9, limestone, metal)
	end
	make("Accès", 0, 3, -0.25, 12, 6, 0.4, dark)
	local sign = make("Tableau", 0, cap - 1, 3.7, 29, 9, 0.9, dark)
	panelText(
		sign,
		front,
		if index % 2 == 1 then Venues.list[id].title else "P L E I N   A X E",
		paper,
		Enum.Font.GothamBlack
	)
	make("Liseré", 0, cap - 5.3, 3.18, 29, 0.46, 0.15, trimColor)
end
local function crownRoof(parent)
	local make = builder(group(parent, "Diadème"), CFrame.identity)
	-- A continuous oval band links all four roofs above the spectator line.
	local function at(a)
		return V(math.sin(a) * 140, 44.1 + 1.45 * math.cos(2 * a), math.cos(a) * 90)
	end
	for j = 1, 64 do
		local a, b = at((j - 1) * math.pi / 32), at(j * math.pi / 32)
		local cf = CFrame.lookAt((a + b) * 0.5, b)
		local d = (a - b).Magnitude + 0.54
		block(parent, "Arc de rive", V(4, 3.8, d), cf, limestone, metal)
		block(parent, "Filet doré", V(4.1, 0.55, d), cf * C(0, -1.7, 0), R(197, 154, 78), metal)
		block(parent, "Rampe de feux", V(2.6, 0.37, d - 0.76), cf * C(0, -2.16, 0), paper, Enum.Material.Neon)
	end
	for _, sign in { -1, 1 } do
		make("Faîtage", 0, 42.4, sign * 133, 216, 1.3, 1.6, limestone, metal)
	end
end
local function quayside(g)
	local oxide = R(177, 79, 44)
	local charcoal = R(62, 71, 79)
	g:box(V(0, 6, 0), 43, 12, 22, charcoal)
	g:box(V(0, 12, 0), 44, 0.94, 24, stone)
	for _, x in { -4, 4 } do
		for _, z in { -4, 4 } do
			g:box(V(x, 40, z), 1.25, 56, 1.25, oxide)
			for j = 1, 7 do
				local y = j * 8 + 4
				g:bar(V(x, y, z), V(-x, y + 8, z), 0.53, oxide)
			end
		end
	end
	g:box(V(0, 69, 0), 14, 4, 13, oxide)
	g:box(V(5.5, 73, -4), 4, 5, 4, steel)
	g:box(V(5.5, 74, -4), 4.3, 3, 4.3, charcoal)
	g:box(V(0, 79, 0), 1.36, 20, 1.36, oxide)
	g:bar(V(-24, 72, 0), V(56, 76, 0), 2, oxide)
	g:bar(V(-24, 72, 0), V(0, 89, 0), 0.35, charcoal)
	g:bar(V(56, 76, 0), V(0, 89, 0), 0.35, charcoal)
	g:bar(V(41, 75, 0), V(41, 52, 0), 0.29, charcoal)
	g:box(V(-19, 71, 0), 10, 6, 5, stone)
	g:box(V(41, 52, 0), 3, 1.4, 1.75, oxide)
end
local function dockRoof(parent, st)
	local panel = builder(parent, st.frame)
	local rust = R(177, 77, 43)
	local function point(j)
		local t = j / st.count
		return V((t - 0.5) * st.length, 31 + math.sin(t * math.pi) * 15, 40)
	end
	for j = 1, st.count do
		local a, b = point(j - 1), point(j)
		local cf = CFrame.lookAt((a + b) * 0.5, b)
		block(parent, "Arche en acier", V(1.7, 1.32, (b - a).Magnitude + 0.2), st.frame * cf, rust, metal)
		local toe = V(b.X, 34.8, 3)
		block(
			parent,
			"Hauban",
			V(0.22, 0.22, (b - toe).Magnitude),
			st.frame * CFrame.lookAt((b + toe) * 0.5, toe),
			steel,
			metal
		)
		panel("Nervure", b.X, 33.45, 22, 0.55, 1.33, 43, rust, metal, 0.092)
	end
	panel("Bandeau portuaire", 0, 34.5, 1.7, st.length, 1.48, 0.35, rust, metal)
end
function Bowl.build(venue, id)
	if id == 1 or id == 5 then
		Grounds.build(venue, id, builder, block, panelText)
	else
		for i, base in Plan.stands do
			local st = table.clone(base)
			st.covered = base.covered or id >= 3
			terrace(venue, st, panelText, id)
			if id == 3 then
				dockRoof(venue, st)
			end
			if i % 2 == 0 then
				task.wait()
			end
		end
		for i, cf in Plan.corners do
			if id == 2 then
				endWall(venue, cf, panelText, i)
			else
				skyBoxes(venue, cf, id, i)
			end
		end
		if id == 4 then
			crownRoof(venue)
		elseif id == 3 then
			local cranes = Mesh:bake("Grues des quais", quayside)
			for n = 1, 3 do
				Mesh.put(
					cranes,
					venue,
					C(125 - n * 94, -1, -277) * CFrame.Angles(0, n * 0.82, 0),
					V(1, 0.86 + 0.13 * n, 1)
				)
			end
		end
		boards(venue, panelText)
	end
	touchline(venue, panelText, id)
end
return Bowl
