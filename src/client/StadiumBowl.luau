local Identity = require(script.Parent.VenueIdentity)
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

local Envelope = require(script.Parent.StadiumEnvelope)
local Bay = require(script.Parent.ArchitecturalBay)
local function gallery(g)
	for j = 0, 2 do
		local function at(u, y, d)
			return V(-9.45 + 6.3 * j + u, 13.32 + y, 26.24 + d)
		end
		Bay.opening(g, at, 6.3, 4.24, "Bureau", stone, 0.64, j)
	end
end
local function terrace(parent, st, text, id)
	local bandColor = Envelope.fascia[id]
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
	local back = S.Back
	local y = if st.covered then S.UpperDeck + (S.Upper - 1) * S.Rise else S.First + (S.Rows - 1) * S.Rise
	local z = if st.covered then S.UpperStart + S.Tread * S.Upper else S.Rows * S.Tread
	make("Façade", 0, y * 0.5 - 0.3, (z + back) / 2, width, y + 0.6, back - z, steel, concrete)
	make("Coursive", 0, y, back - 1, width, 0.14, 2.35, limestone, concrete)
	make("Balustrade", 0, y + 0.87, back, width, 1.82, 0.32, ink, metal)
	if st.covered then
		local deck = S.First + (S.Rows - 1) * S.Rise
		make("Palier", 0, deck * 0.5 - 0.3, 26, width, deck + 0.6, 3, steel, concrete)
		make("Coursive basse", 0, deck + 1.94, 27.28, width, 3.9, 0.45, dark)
		make("Auvent", 0, 17.92, 26.37, width, 0.68, 3.0, limestone, concrete)
		make("Bandeau", 0, 18.33, 24.85, width, 1.42, 0.3, bandColor)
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
	end
	for bay = 1, st.count do
		local x = (bay - (st.count + 1) * 0.5) * st.width
		if st.covered then
			Mesh.put(
				Mesh:bake("Baies de la coursive", gallery),
				root,
				Plan.place(st, bay),
				V(st.width / S.Bay, 1, 1)
			)
			local mark = make("Accès", x + st.width * 0.5 - 1.6, 17.18, 26.83, 3.82, 1.18, 0.19, trim)
			text(mark, front, string.format("%02d", bay), paper, Enum.Font.GothamBold)
			if bay % 2 == 0 then
				local band = make("Secteur", x, 18.31, 24.63, st.width * 1.63, 1.36, 0.1, bandColor)
				local label = text(
					band,
					front,
					if bay == 2
						then string.upper(st.name)
						elseif bay == 4 then Venues.list[id].title
						else "PLEIN  AXE     /     1928",
					paper
				)
				if bay == 4 then
					Identity.registerGround(parent, label)
				end
			end
		end
		if not Plan.isPortal(st, bay) then
			local shade = if bay % 3 == 0
				then bandColor:Lerp(paper, 0.12)
				elseif st.side == "H" then bandColor
				else R(37, 56, 94)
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
local partners = {
	[3] = {
		{ "LES DOCKS", trim, paper },
		{ "TRANSIT   /   03", dark, paper },
		{ "QUAI NORD", paper, ink },
		{ "PLEIN AXE", R(41, 63, 132), paper },
	},
	[4] = {
		{ "LA COURONNE", R(21, 35, 63), paper },
		{ "ÉDITION   /   OR", R(214, 179, 114), dark },
		{ "PLEIN  AXE", dark, paper },
		{ "ATELIER  XI", R(23, 50, 82), paper },
	},
}
local function boards(venue, text, id)
	local circuit = partners[id] or sponsors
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
			local sponsor = circuit[(i + n * 2 - 1) % #circuit + 1]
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

local function shell(g, ribs)
	local edge = {
		V(0, 0.22, -3.94),
		V(0, 2.52, -3.99),
		V(0, 3.54, -4.18),
		V(0, 4.27, -4.65),
		V(0, 4.8, -5.43),
		V(0, 5.08, -6.29),
		V(0, 5.19, -7.42),
		V(0, 5.16, -9),
	}
	local endPost = V(0, 0.23, -8.99)
	local span = V(8.42, 0, 0)
	for i = 2, #edge do
		local a, b = edge[i - 1], edge[i]
		if ribs then
			for j = -2, 2 do
				g:bar(a + span * j / 2, b + span * j / 2, 0.139, steel)
			end
			if i == 2 or i == 6 then
				g:bar(b - span, b + span, 0.103, steel)
			end
		else
			g:face(a - span, b - span, b + span, a + span, R(180, 204, 205))
			for _, s in { -1, 1 } do
				g:tri(
					g:vertex(endPost + span * s),
					g:vertex(a + span * s),
					g:vertex(b + span * s),
					R(173, 200, 206)
				)
			end
		end
	end
	if not ribs then
		return
	end
	for _, s in { -1, 1 } do
		g:bar(endPost + span * s, edge[#edge] + span * s, 0.164, steel)
		g:box(V(s * 8.46, 0.55, -6.48), 0.18, 0.71, 5.08, steel)
	end
	-- Insulated crate and a removable rack of six bottles.
	g:box(V(6.76, 0.64, -8.39), 2.72, 1.08, 1.31, R(194, 74, 43))
	g:box(V(6.76, 1.19, -8.39), 2.83, 0.19, 1.41, paper)
	for k = 1, 6 do
		local x = 5.28 + k * 0.42
		g:loft(C(x, 1.28, -8.4), 7, {
			{ 0, 0.16, 0.16, ink },
			{ 0.62, 0.16, 0.16, ink },
			{ 0.69, 0.11, 0.11, paper },
			{
				0.81,
				0.07,
				0.07,
				trim,
			},
		})
	end
end
local function dugouts(root, make, text, id, tone)
	local glass = Mesh:bake("Polycarbonate cintré", function(g)
		shell(g, false)
	end)
	local frame = Mesh:bake("Arceaux et bidons", function(g)
		shell(g, true)
	end)
	for _, s in { -1, 1 } do
		local x = s * 20.85
		local seat = Plan.stands[1].frame * C(x, 0, 0)
		local pane = Mesh.put(glass, root, seat)
		pane.Transparency, pane.DoubleSided = 0.46, true
		Mesh.put(frame, root, seat)
		make("Estrade", x, 0.056, -6.5, 17, 0.24, 5.44, steel, metal)
		local label = make("Abri", x, 4.89, -9, 17.05, 0.73, 0.27, tone)
		text(label, front, if id == 5 then "LES RIVES" elseif s == 1 then "DOMICILE" else "VISITEURS", paper)
		for _, sign in { -1, 1 } do
			make("Zone technique", x + 9.1 * sign, 0.023, -9.6, 0.12, 0.028, 5.6, paper)
		end
		make("Zone technique", x, 0.023, -12.4, 18.3, 0.028, 0.12, paper)
	end
end
local function cut(parent, id)
	if id < 3 then
		return
	end
	local f = Constants.Field
	local nx, nz =
		if id == 3 then 12 elseif id == 4 then 14 else 1, if id == 3 then 8 elseif id == 4 then 8 else 10
	local w, l = 2 * f.HalfLength / nx, 2 * f.HalfWidth / nz
	local light = if id == 5 then R(61, 131, 84) else R(74, 137, 77)
	local deep = if id == 5 then R(56, 122, 78) else R(55, 116, 68)
	local turf = group(parent, "Tonte")
	for i = 1, nx do
		for j = 1, nz do
			local t = if id == 4 then (i % 2 * 0.7 + j % 2 * 0.3) else (i + j) % 2
			block(
				turf,
				"Coupe",
				V(w, 0.12, l),
				V((i - 0.5) * w - f.HalfLength, -0.06, (j - 0.5) * l - f.HalfWidth),
				deep:Lerp(light, t),
				Enum.Material.Grass
			)
		end
	end
end
local function touchline(parent, text, id)
	local root = group(parent, "Tunnel et bancs")
	local make = builder(root, Plan.stands[1].frame)
	local tone = Envelope.fascia[id] or ink
	dugouts(root, make, text, id, tone)
	if id == 5 then
		make("Allée du centre", 0, 0.01, 13.25, 13, 0.11, 33.5, tone, Enum.Material.Concrete)
		for _, s in { -1, 1 } do
			make("Liseré", s * 6.28, 0.08, 13.25, 0.16, 0.025, 33.5, paper)
			for j = 0, 3 do
				local z = j * 6 + 2
				make("Borne", s * 6.69, 0.97, z, 0.43, 2.1, 0.43, dark, metal)
				make("Balise", s * 6.69, 1.82, z, 0.45, 0.33, 0.45, paper, Enum.Material.Neon)
			end
		end
		return
	end
	make("Moquette", 0, 0.01, 8, 15.2, 0.09, 39, tone, Enum.Material.Fabric)
	make("Plafond", 0, 8.22, 10.36, 24, 0.84, 26, dark, metal)
	make("Vestiaire", 0, 4.35, 23, 24, 9, 0.5, dark)

	local lintel = make("Fronton", 0, 9.21, 6.45, 24, 2.4, 18, tone, metal)
	Identity.registerGround(parent, text(lintel, front, Venues.list[id].title, paper, Enum.Font.GothamBlack))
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
		make("Voile de béton", side * 9.85, 3.8, 10.3, 4.32, 8.4, 26, steel, concrete)
		for j = 0, 9 do
			make(
				"Lame verticale",
				side * (8.44 + j * 0.37),
				3.96,
				-2.8,
				0.17,
				7.77,
				0.29,
				if j < 2 then tone else R(163, 173, 177),
				metal
			)
		end
		make("Pilier de l’entrée", side * 7.8, 3.8, -2.67, 1, 8.3, 0.8, limestone, concrete)
		make("Bande de rive", side * 6.8, 0.081, 8, 0.21, 0.03, 39, paper)
		make("Parement", side * 7.6, 2.13, 10, 0.34, 4.3, 24, tone)
		make("Rampe d’accès", side * 7.16, 2.42, 10, 0.14, 0.14, 24, limestone, metal)
		make("Encadrement intérieur", side * 5, 3.5, 22.64, 6, 7, 0.25, steel, metal)
		make("Vantail", side * 0.94, 3.35, 22.58, 1.82, 6.6, 0.22, ink, metal)
		make("Poignée de sortie", side * 0.33, 3.25, 22.39, 0.12, 1.21, 0.13, paper, metal)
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
function Bowl.build(venue, id)
	if id == 1 or id == 5 then
		Grounds.build(venue, id, builder, block, panelText)
	else
		for i, base in Plan.stands do
			local st = table.clone(base)
			st.covered = base.covered or id >= 3
			terrace(venue, st, panelText, id)
			if i % 2 == 0 then
				task.wait()
			end
		end
		Envelope.build(venue, id)
		for i, origin in Plan.corners do
			local r = Plan.radius + (if id == 4 then 59 else 45.1)
			local frame = origin * CFrame.Angles(0, math.pi / 4, 0)
			local hood = frame * C(0, 8.35, r + 4.18) * CFrame.Angles(0, math.pi, 0)
			local name = ({ "SUD-EST", "NORD-EST", "NORD-OUEST", "SUD-OUEST" })[i]
			local plate = block(venue, "Marquise " .. name, V(20, 1.96, 0.29), hood, Envelope.fascia[id], metal)
			panelText(plate, front, "PORTE   " .. i .. "    /    " .. name, paper)
			block(venue, "Seuil " .. name, V(26, 0.14, 9), frame * C(0, -0.34, r + 5.1), stone, concrete)
			for _, s in { -1, 1 } do
				block(
					venue,
					"Chant de marquise",
					V(0.22, 1.95, 3.8),
					frame * C(s * 9.91, 8.35, r + 2.2),
					steel,
					metal
				)
			end
			block(venue, "Couvert de porte", V(20, 0.24, 3.8), frame * C(0, 9.21, r + 2.22), steel, metal)
		end
		if id == 3 then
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
		boards(venue, panelText, id)
	end
	touchline(venue, panelText, id)
	cut(venue, id)
	Identity.build(venue, id, builder, panelText)
end
return Bowl
