local Architecture = require(script.Parent.MenuArchitecture)

local Gallery = {}

local group, part, sign, light = Architecture.group, Architecture.part, Architecture.sign, Architecture.light
local colors = Architecture.colors
local floor = Color3.fromRGB(66, 75, 73)
local rubber = Color3.fromRGB(30, 43, 40)
local lining = Color3.fromRGB(47, 60, 59)
local exhibit = require(game:GetService("ReplicatedStorage").PleinAxe.Config).Clubs[1]
local fabric = exhibit.awayColor
local brass = Color3.fromRGB(172, 125, 68)
local warmWhite = Color3.fromRGB(255, 227, 188)
local coolWhite = Color3.fromRGB(203, 229, 220)
local presentation = Vector3.new(-1.85, 0.29, 86.4)
local portraits = Vector3.new(-12.02, 0.24, 86.6)

local function slab(parent, name, size, x, y, z, color, material, shadow)
	return part(parent, name, size, CFrame.new(x, y, z), color, material, shadow)
end

local function strip(parent, name, size, x, y, z, color)
	return slab(parent, name, size, x, y, z, color, Enum.Material.Neon, false)
end

local function plaque(parent, title, size, x, y, z, face, background, tone)
	local backing = slab(parent, "Plaque · " .. title, size, x, y, z, background, Enum.Material.Metal, false)
	sign(backing, face, title, tone, Enum.Font.Oswald, 34)
	return backing
end

local function plinth(parent, name, x, y, z, width, depth, height, color, material)
	local fixture = part(
		parent,
		name,
		Vector3.new(height, width, depth),
		CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		material,
		true
	)
	fixture.Shape = Enum.PartType.Cylinder
	return fixture
end

local function tunnel(parent)
	local scene = group(parent, "Tunnel des équipes")
	slab(scene, "Pavage antidérapant", Vector3.new(16, 0.22, 21), 0, -0.11, 55.5, floor, Enum.Material.Concrete)
	slab(
		scene,
		"Couloir central",
		Vector3.new(7.5, 0.025, 20.7),
		0,
		0.012,
		55.5,
		rubber,
		Enum.Material.Asphalt,
		false
	)
	for _, side in { -1, 1 } do
		slab(
			scene,
			"Voile de béton",
			Vector3.new(0.35, 8.7, 21),
			side * 7.89,
			4.35,
			55.5,
			colors.concrete,
			Enum.Material.Concrete,
			true
		)
		slab(
			scene,
			"Protection murale",
			Vector3.new(0.17, 3.0, 20.9),
			side * 7.64,
			1.51,
			55.5,
			lining,
			Enum.Material.Metal
		)
		slab(
			scene,
			"Lisse basse",
			Vector3.new(0.13, 0.19, 20.9),
			side * 7.51,
			0.19,
			55.5,
			colors.metal,
			Enum.Material.Metal
		)
		strip(scene, "Ligne lumineuse basse", Vector3.new(0.08, 0.043, 20.7), side * 7.49, 0.35, 55.5, coolWhite)
		slab(
			scene,
			"Ligne de cheminement",
			Vector3.new(0.07, 0.013, 20.7),
			side * 3.84,
			0.023,
			55.5,
			colors.paper,
			Enum.Material.SmoothPlastic,
			false
		)
		plaque(
			scene,
			"PLEIN AXE",
			Vector3.new(0.10, 0.92, 3.2),
			side * 7.48,
			3.82,
			54.0,
			if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left,
			colors.pine,
			colors.paper
		)
	end
	slab(
		scene,
		"Plafond du tunnel",
		Vector3.new(15.7, 0.19, 21.0),
		0,
		7.45,
		55.5,
		colors.metal,
		Enum.Material.Metal,
		true
	)
	for index = 0, 4 do
		local z = 46.9 + index * 4.25
		for _, x in { -7.31, 7.31 } do
			slab(
				scene,
				"Portique · montant",
				Vector3.new(0.28, 7.3, 0.43),
				x,
				3.65,
				z,
				colors.metal,
				Enum.Material.Metal
			)
		end
		slab(
			scene,
			"Portique · traverse",
			Vector3.new(14.86, 0.32, 0.43),
			0,
			7.23,
			z,
			colors.metal,
			Enum.Material.Metal
		)
		local led = strip(scene, "Portique · balisage", Vector3.new(13.9, 0.07, 0.10), 0, 7.06, z, coolWhite)
		if index % 2 == 0 then
			light(
				led,
				Enum.NormalId.Bottom,
				if index == 2 then warmWhite else coolWhite,
				1.65,
				17,
				115,
				index == 2
			)
		end
	end
	plaque(
		scene,
		"TERRAIN D’ENTRAÎNEMENT",
		Vector3.new(7.3, 0.78, 0.17),
		0,
		6.45,
		47.15,
		Enum.NormalId.Back,
		colors.pine,
		colors.paper
	)
	plaque(
		scene,
		"CENTRE DU MÉRIDIEN",
		Vector3.new(7.3, 0.78, 0.17),
		0,
		5.85,
		64.9,
		Enum.NormalId.Front,
		colors.pine,
		colors.paper
	)
	return scene
end

local function concourse(parent)
	local scene = group(parent, "Coursive du Méridien")
	slab(scene, "Dalle de la coursive", Vector3.new(104, 0.22, 7), 1, -0.11, 69.5, floor, Enum.Material.Concrete)
	slab(scene, "Cheminement", Vector3.new(102, 0.035, 3.65), 1, 0.015, 69.5, rubber, Enum.Material.Slate, false)
	for _, z in { 67.62, 71.38 } do
		slab(
			scene,
			"Filet laiton",
			Vector3.new(102.2, 0.018, 0.065),
			1,
			0.033,
			z,
			brass,
			Enum.Material.Metal,
			false
		)
	end
	for _, section in
		{
			{ x = -41.0, width = 20.4 },
			{ x = -18.0, width = 20.0 },
			{ x = 19.0, width = 21.8 },
			{ x = 44.0, width = 16.8 },
		}
	do
		slab(
			scene,
			"Allège vitrée",
			Vector3.new(section.width, 1.25, 0.24),
			section.x,
			0.625,
			65.98,
			lining,
			Enum.Material.Concrete
		)
		local pane = slab(
			scene,
			"Vitrage de la coursive",
			Vector3.new(section.width, 4.85, 0.11),
			section.x,
			3.675,
			65.98,
			colors.glass,
			Enum.Material.Glass,
			false
		)
		pane.Transparency = 0.63
		pane.Reflectance = 0.08
		slab(
			scene,
			"Traverse",
			Vector3.new(section.width, 0.18, 0.31),
			section.x,
			6.1,
			65.98,
			colors.metal,
			Enum.Material.Metal
		)
		for _, offset in { -0.48, 0, 0.48 } do
			slab(
				scene,
				"Montant vitré",
				Vector3.new(0.11, 4.95, 0.23),
				section.x + offset * section.width,
				3.65,
				65.98,
				colors.metal,
				Enum.Material.Metal
			)
		end
	end
	for _, section in
		{
			{ x = -34.5, title = "SALLE TACTIQUE" },
			{ x = 0, title = "GALERIE DES JOUEURS" },
			{ x = 35, title = "VESTIAIRE" },
		}
	do
		local x = section.x
		plaque(
			scene,
			section.title,
			Vector3.new(6.6, 0.68, 0.17),
			x,
			6.58,
			72.62,
			Enum.NormalId.Front,
			colors.pine,
			colors.paper
		)
		slab(
			scene,
			"Seuil · " .. section.title,
			Vector3.new(4.5, 0.016, 1.15),
			x,
			0.038,
			72.39,
			colors.oak,
			Enum.Material.Wood,
			false
		)
		strip(scene, "Repère de seuil", Vector3.new(4.34, 0.012, 0.035), x, 0.048, 72.95, colors.amber)
		slab(
			scene,
			"Caisson de la coursive",
			Vector3.new(16.6, 0.19, 4.8),
			x,
			7.36,
			69.2,
			colors.metal,
			Enum.Material.Metal
		)
		local diffuser =
			strip(scene, "Diffuseur de la coursive", Vector3.new(12.1, 0.041, 0.22), x, 7.237, 69.2, warmWhite)
		light(diffuser, Enum.NormalId.Bottom, warmWhite, 1.85, 23, 140, false)
	end
	for _, x in { -17, 17 } do
		local position = Vector3.new(x, 7.2, 67.55)
		local diffuser = part(
			scene,
			"Lèche-mur de la coursive",
			Vector3.new(5.6, 0.13, 0.25),
			CFrame.lookAt(position, Vector3.new(x, 2.95, 73.06)),
			colors.amber,
			Enum.Material.Neon,
			false
		)
		light(diffuser, Enum.NormalId.Front, colors.amber, 1.95, 17, 125, false)
	end
	return scene
end

local function reception(parent)
	local scene = group(parent, "Accueil du pavillon")
	for _, wing in
		{
			{ x = -29.8, width = 43.4, desk = -23.8, section = "ACCUEIL" },
			{ x = 30.7, width = 45.2, desk = 24.7, section = "ESPACE ÉQUIPES" },
		}
	do
		local x, desk = wing.x, wing.desk
		slab(
			scene,
			"Sol du foyer",
			Vector3.new(wing.width, 0.20, 20.86),
			x,
			-0.10,
			55.47,
			lining,
			Enum.Material.Concrete
		)
		slab(
			scene,
			"Piste d’accueil",
			Vector3.new(wing.width - 4.1, 0.020, 1.65),
			x,
			0.013,
			49.46,
			rubber,
			Enum.Material.Slate,
			false
		)
		slab(
			scene,
			"Comptoir",
			Vector3.new(7.84, 1.55, 1.65),
			desk,
			0.775,
			62.5,
			colors.oak,
			Enum.Material.WoodPlanks
		)
		slab(
			scene,
			"Plan de travail",
			Vector3.new(8.13, 0.16, 1.95),
			desk,
			1.63,
			62.47,
			colors.metal,
			Enum.Material.Slate
		)
		plaque(
			scene,
			wing.section,
			Vector3.new(5.3, 0.62, 0.11),
			desk,
			3.14,
			63.42,
			Enum.NormalId.Front,
			colors.pine,
			coolWhite
		)
		local lightSource =
			strip(scene, "Suspension d’accueil", Vector3.new(7.90, 0.10, 0.50), desk, 6.3, 58.55, warmWhite)
		light(lightSource, Enum.NormalId.Bottom, warmWhite, 1.62, 27, 128, false)
		local benchX = if x < 0 then -43.0 else 44.0
		slab(
			scene,
			"Assise d’attente",
			Vector3.new(6.6, 0.22, 1.73),
			benchX,
			0.71,
			52.15,
			colors.oak,
			Enum.Material.Wood
		)
		slab(
			scene,
			"Banquette",
			Vector3.new(6.35, 0.24, 1.58),
			benchX,
			0.92,
			52.15,
			colors.pine,
			Enum.Material.Fabric
		)
		for _, offset in { -2.72, 2.72 } do
			slab(
				scene,
				"Piétement d’attente",
				Vector3.new(0.13, 0.65, 1.42),
				benchX + offset,
				0.325,
				52.15,
				colors.metal,
				Enum.Material.Metal
			)
		end
	end
	return scene
end

local function exhibitKit(parent)
	local scene = group(parent, "Présentation de la tenue")
	local x, z = 8.2, 86.8
	slab(scene, "Socle en basalte", Vector3.new(5.5, 0.55, 2.85), x, 0.275, z, colors.pine, Enum.Material.Basalt)
	slab(scene, "Tablette en chêne", Vector3.new(5.55, 0.11, 2.9), x, 0.60, z, colors.oak, Enum.Material.Wood)
	slab(scene, "Fond de vitrine", Vector3.new(4.78, 4.65, 0.28), x, 2.96, z + 0.28, lining, Enum.Material.Slate)
	for _, side in { -1, 1 } do
		slab(
			scene,
			"Cadre de vitrine",
			Vector3.new(0.12, 4.70, 0.36),
			x + side * 2.42,
			2.96,
			z + 0.25,
			colors.metal,
			Enum.Material.Metal
		)
		strip(
			scene,
			"Lumière de vitrine",
			Vector3.new(0.035, 4.41, 0.05),
			x + side * 2.32,
			2.98,
			z + 0.06,
			warmWhite
		)
	end
	slab(scene, "Cimaise", Vector3.new(4.92, 0.12, 0.36), x, 5.28, z + 0.25, colors.metal, Enum.Material.Metal)
	slab(
		scene,
		"Tige de présentation",
		Vector3.new(0.08, 3.6, 0.12),
		x,
		2.42,
		z - 0.16,
		brass,
		Enum.Material.Metal
	)
	local chest = slab(
		scene,
		"Maillot · buste",
		Vector3.new(1.63, 1.67, 0.15),
		x,
		3.52,
		z - 0.21,
		fabric,
		Enum.Material.Fabric
	)
	sign(chest, Enum.NormalId.Front, "11", colors.paper, Enum.Font.Oswald, 36)
	slab(
		scene,
		"Encolure",
		Vector3.new(0.58, 0.11, 0.056),
		x,
		4.34,
		z - 0.30,
		colors.paper,
		Enum.Material.Fabric,
		false
	)
	for _, side in { -1, 1 } do
		local sleeve = CFrame.new(x + side * 0.98, 3.98, z - 0.21) * CFrame.Angles(0, 0, -side * math.rad(25))
		part(scene, "Maillot · manche", Vector3.new(0.59, 0.73, 0.15), sleeve, fabric, Enum.Material.Fabric)
		part(
			scene,
			"Maillot · galon",
			Vector3.new(0.58, 0.068, 0.034),
			sleeve * CFrame.new(0, -0.319, -0.089),
			colors.paper,
			Enum.Material.Fabric,
			false
		)
		slab(
			scene,
			"Short · jambe",
			Vector3.new(0.63, 0.64, 0.16),
			x + side * 0.34,
			2.02,
			z - 0.21,
			colors.pine,
			Enum.Material.Fabric
		)
	end
	slab(
		scene,
		"Short · ceinture",
		Vector3.new(1.31, 0.20, 0.19),
		x,
		2.41,
		z - 0.21,
		fabric,
		Enum.Material.Fabric
	)
	plaque(
		scene,
		string.upper(exhibit.name),
		Vector3.new(2.72, 0.39, 0.10),
		x,
		1.0,
		z - 0.24,
		Enum.NormalId.Front,
		colors.pine,
		colors.paper
	)
	return scene
end

local function exhibition(parent)
	local scene = group(parent, "Galerie des joueurs")
	slab(scene, "Sol : quartz poli", Vector3.new(35, 0.24, 20), -0.5, -0.115, 83, floor, Enum.Material.Slate)
	slab(
		scene,
		"Fond de scène",
		Vector3.new(34.85, 8.6, 0.32),
		-0.48,
		4.3,
		92.5,
		colors.pine,
		Enum.Material.Concrete
	)
	for _, x in { -17.85, 16.85 } do
		slab(
			scene,
			"Parement latéral",
			Vector3.new(0.27, 8.55, 19.7),
			x,
			4.28,
			82.96,
			lining,
			Enum.Material.Concrete
		)
		slab(
			scene,
			"Plinthe latérale",
			Vector3.new(0.32, 0.23, 19.7),
			x,
			0.115,
			82.96,
			colors.metal,
			Enum.Material.Metal
		)
	end
	for _, x in { -10.42, 9.91 } do
		slab(
			scene,
			"Mur d’entrée",
			Vector3.new(14.96, 7.58, 0.32),
			x,
			3.79,
			73.16,
			colors.pine,
			Enum.Material.Concrete
		)
	end
	slab(
		scene,
		"Linteau d’entrée",
		Vector3.new(35, 1.25, 0.32),
		-0.5,
		7.96,
		73.16,
		colors.metal,
		Enum.Material.Metal
	)
	for _, x in { -2.96, 2.37 } do
		strip(scene, "Joint lumineux d’entrée", Vector3.new(0.043, 6.95, 0.055), x, 3.49, 73.33, coolWhite)
	end
	local wood = slab(
		scene,
		"Boiserie de fond",
		Vector3.new(14.4, 6.84, 0.15),
		-2.25,
		3.52,
		92.24,
		colors.oak,
		Enum.Material.WoodPlanks
	)
	wood.Color = Color3.fromRGB(127, 93, 66)
	for section = -5, 5 do
		slab(
			scene,
			"Tasseau acoustique",
			Vector3.new(0.17, 6.8, 0.12),
			-2.25 + 1.25 * section,
			3.51,
			92.12,
			Color3.fromRGB(92, 67, 49),
			Enum.Material.Wood,
			false
		)
	end
	plaque(
		scene,
		"PLEIN AXE",
		Vector3.new(6.45, 1.05, 0.18),
		-2.12,
		5.57,
		91.99,
		Enum.NormalId.Front,
		colors.pine,
		colors.paper
	)
	strip(scene, "Signature verte", Vector3.new(2.25, 0.05, 0.08), -2.12, 4.98, 91.89, colors.signal)
	local stageX, stageZ = presentation.X, presentation.Z
	plinth(
		scene,
		"Podium joueur · socle",
		stageX,
		0.10,
		stageZ,
		5.65,
		4.45,
		0.20,
		colors.metal,
		Enum.Material.Metal
	)
	plinth(scene, "Podium joueur · plateau", stageX, 0.245, stageZ, 5.52, 4.32, 0.09, rubber, Enum.Material.Slate)
	strip(scene, "Repère du podium", Vector3.new(1.62, 0.014, 0.042), stageX, 0.294, stageZ - 1.95, colors.amber)

	plaque(
		scene,
		"PORTRAITS DU CLUB",
		Vector3.new(5.65, 0.65, 0.15),
		-12.02,
		5.41,
		91.98,
		Enum.NormalId.Front,
		colors.metal,
		coolWhite
	)
	slab(
		scene,
		"Fond portraits",
		Vector3.new(5.7, 4.35, 0.14),
		-12.02,
		2.46,
		92.22,
		Color3.fromRGB(65, 86, 82),
		Enum.Material.Slate
	)
	plinth(
		scene,
		"Podium portraits",
		portraits.X,
		0.12,
		portraits.Z,
		4.8,
		4.0,
		0.24,
		colors.oak,
		Enum.Material.Wood
	)
	for _, x in { -14.87, -9.17 } do
		strip(scene, "Lumière des portraits", Vector3.new(0.055, 4.34, 0.07), x, 2.46, 92.11, coolWhite)
	end
	plaque(
		scene,
		"TENUE DE MATCH",
		Vector3.new(4.40, 0.58, 0.15),
		8.2,
		5.76,
		86.96,
		Enum.NormalId.Front,
		colors.metal,
		coolWhite
	)
	exhibitKit(scene)
	for _, fixture in
		{
			{ x = -3.1, z = 82.8, width = 4.85, tint = warmWhite, power = 2.85, shadow = true },
			{ x = -12.0, z = 83.3, width = 3.64, tint = coolWhite, power = 2.00, shadow = false },
		}
	do
		slab(
			scene,
			"Luminaire sur rail",
			Vector3.new(fixture.width + 0.2, 0.22, 0.62),
			fixture.x,
			7.17,
			fixture.z,
			colors.metal,
			Enum.Material.Metal
		)
		local diffuser = strip(
			scene,
			"Diffuseur suspendu",
			Vector3.new(fixture.width, 0.048, 0.48),
			fixture.x,
			7.03,
			fixture.z,
			fixture.tint
		)
		light(diffuser, Enum.NormalId.Bottom, fixture.tint, fixture.power, 24, 112, fixture.shadow)
	end
	local kitLight = part(
		scene,
		"Projecteur de vitrine",
		Vector3.new(3.55, 0.14, 0.22),
		CFrame.lookAt(Vector3.new(8.2, 6.85, 83.25), Vector3.new(8.2, 3.25, 86.57)),
		warmWhite,
		Enum.Material.Neon,
		false
	)
	light(kitLight, Enum.NormalId.Front, warmWhite, 2.1, 12, 88, false)
	strip(scene, "Liseré de galerie", Vector3.new(32.75, 0.046, 0.060), -0.5, 6.85, 91.98, warmWhite)
	return scene
end

Gallery.tunnel = tunnel
Gallery.concourse = concourse
Gallery.reception = reception
Gallery.exhibition = exhibition

Gallery.presentation = presentation
Gallery.portraits = portraits

return Gallery
