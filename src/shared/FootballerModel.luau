local AthletePose = require(script.Parent.AthletePose)
local FootballerFace = require(script.Parent.FootballerFace)

local FootballerModel = {}
local INK = Color3.fromRGB(20, 34, 41)
local MINT = Color3.fromRGB(94, 247, 200)
local WHITE = Color3.fromRGB(242, 245, 234)
local TEXTILE = Enum.Material.Plastic
local LEATHER = Enum.Material.Leather
local UP = Vector3.yAxis
local CHEST_X, CHEST_Y, CHEST_Z, CHEST_CENTER = 0.625, 0.535, 0.286, 0.063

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

local function weld(part, attached)
	attached.Anchored = false
	attached.Massless = true
	local constraint = Instance.new("WeldConstraint")
	constraint.Part0 = part
	constraint.Part1 = attached
	constraint.Parent = attached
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

local function roundedVolume(model, joint, name, size, offset, tint, kit)
	local part = detail(model, joint, name, size, offset, tint)
	if kit then
		part:SetAttribute("KitTint", kit)
		part.Material = TEXTILE
	end
	roundedDetail(part)
	return part
end

local function tube(model, joint, name, size, offset, tint, kit)
	local part = detail(
		model,
		joint,
		name,
		Vector3.new(size.Y, size.X, size.Z),
		offset * CFrame.Angles(0, 0, math.pi / 2),
		tint
	)
	part.Shape = Enum.PartType.Cylinder
	if kit then
		part:SetAttribute("KitTint", kit)
		part.Material = TEXTILE
	end
	return part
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

local RIG_HEIGHT = AthletePose.Height
local SHOE_HEIGHT = AthletePose.BootHeight

local makeFace = FootballerFace.make

local sevenSegments = {
	[0] = 0x3F,
	[1] = 0x06,
	[2] = 0x5B,
	[3] = 0x4F,
	[4] = 0x66,
	[5] = 0x6D,
	[6] = 0x7D,
	[7] = 0x07,
	[8] = 0x7F,
	[9] = 0x6F,
}

function FootballerModel.chestFrame(breadth: number, x: number, y: number): CFrame
	local radiusX, radiusY, radiusZ, centerY = CHEST_X * breadth, CHEST_Y, CHEST_Z, CHEST_CENTER
	local surface = math.sqrt(math.max(0.06, 1 - (x / radiusX) ^ 2 - ((y - centerY) / radiusY) ^ 2))
	local across = radiusZ * x / (radiusX ^ 2 * surface)
	local vertical = radiusZ * (y - centerY) / (radiusY ^ 2 * surface)
	return CFrame.new(x, y, -radiusZ * surface) * CFrame.Angles(math.atan(vertical), -math.atan(across), 0)
end

local function jerseyPrint(model, torso, number, tint, breadth)
	local function mark(name, x, y, width, height, rotation)
		local tangent = FootballerModel.chestFrame(breadth, -x, y)
			* CFrame.new(0, 0, 0.005)
			* CFrame.Angles(0, 0, -(rotation or 0))
		local piece = detail(model, torso, name, Vector3.new(width, height, 0.034), tangent, tint)
		piece:SetAttribute("KitTint", "accent")
	end

	mark("Écusson tissé", 0.285, 0.289, 0.115, 0.115, math.pi / 4)
	mark("Galon haut", -0.275, 0.318, 0.123, 0.028, -0.54)
	mark("Galon bas", -0.242, 0.274, 0.093, 0.019, -0.54)

	local figures = tostring(number)
	local name = "Numéro poitrine"
	local y = -0.046
	for index = 1, #figures do
		local mask = sevenSegments[tonumber(figures:sub(index, index))]
		if not mask then
			continue
		end
		local x = (index - (#figures + 1) / 2) * 0.209
		for _, horizontal in { { 0x01, 0.16 }, { 0x40, 0 }, { 0x08, -0.16 } } do
			if bit32.btest(mask, horizontal[1]) then
				mark(name, x, y + horizontal[2] * 0.88, 0.137, 0.028)
			end
		end
		for _, vertical in { { 0x20, 0x10, -0.076 }, { 0x02, 0x04, 0.076 } } do
			local upper, lower = bit32.btest(mask, vertical[1]), bit32.btest(mask, vertical[2])
			if upper or lower then
				local shift = if upper == lower then 0 elseif upper then 0.072 else -0.072
				local height = if upper == lower then 0.272 else 0.134
				mark(name, x + vertical[3] * 0.88, y + shift, 0.028, height)
			end
		end
	end
end

local function dressTorso(model, torso, actor, shorts, breadth)
	local shirt, trim = actor.color, actor.accent
	local chest = roundedVolume(
		model,
		torso,
		"Poitrine",
		Vector3.new(CHEST_X * 2 * breadth, CHEST_Y * 2, CHEST_Z * 2),
		CFrame.new(0, CHEST_CENTER, 0),
		shirt,
		"shirt"
	)
	chest.CastShadow = true
	local middle = roundedVolume(
		model,
		torso,
		"Taille du maillot",
		Vector3.new(0.947 * breadth, 0.81, 0.529),
		CFrame.new(0, -0.242, 0.018),
		shirt,
		"shirt"
	)
	middle.CastShadow = true
	local pelvis = tube(
		model,
		torso,
		"Ceinture du short",
		Vector3.new(0.955 * breadth, 0.135, 0.566),
		CFrame.new(0, -0.577, 0.018),
		shorts,
		"shorts"
	)
	pelvis.CastShadow = true
	roundedVolume(
		model,
		torso,
		"Bassin",
		Vector3.new(0.975 * breadth, 0.36, 0.59),
		CFrame.new(0, -0.635, 0.027),
		shorts,
		"shorts"
	)
	for _, side in { -1, 1 } do
		roundedVolume(
			model,
			torso,
			"Jonction d’épaule",
			Vector3.new(0.488, 0.305, 0.392),
			CFrame.new(side * (0.418 + (breadth - 1) * 0.15), 0.366, -0.006) * CFrame.Angles(0, 0, -side * 0.285),
			shirt,
			"shirt"
		)
		roundedVolume(
			model,
			torso,
			"Empiècement latéral",
			Vector3.new(0.061, 0.51, 0.060),
			CFrame.new(side * 0.397 * breadth, -0.16, -0.155) * CFrame.Angles(0, -0.60 * side, -0.10 * side),
			shirt:Lerp(INK, 0.20),
			"panel"
		)
		roundedVolume(
			model,
			torso,
			"Renfort cousu",
			Vector3.new(0.208, 0.028, 0.117),
			CFrame.new(side * 0.441 * breadth, 0.440, -0.176) * CFrame.Angles(-0.67, -side * 0.37, -side * 0.32),
			trim,
			"accent"
		)
	end
	tube(model, torso, "Col", Vector3.new(0.373, 0.074, 0.328), CFrame.new(0, 0.527, -0.035), trim, "accent")
	for _, side in { -1, 1 } do
		local seam = CFrame.new(side * 0.060, 0.494, -0.183) * CFrame.Angles(0.44, 0, side * -0.54)
		roundedVolume(model, torso, "Pointe du col", Vector3.new(0.023, 0.149, 0.029), seam, trim, "accent")
	end
	-- ViewportFrames render geometry. Keep the front print as welded shirt pieces.
	jerseyPrint(model, torso, actor.number, trim, breadth)
	local backNumber = panelText(torso, Enum.NormalId.Back, tostring(actor.number), trim)
	backNumber.Parent.PixelsPerStud = 144
	backNumber.Size = UDim2.fromScale(0.68, 0.57)
	backNumber.Position = UDim2.fromScale(0.16, 0.17)
end

local function makeArm(model, torso, actor, start, side, breadth)
	local shirt, skin, trim = actor.color, actor.skin, actor.accent
	local sleeveTone = if actor.keeper then shirt else skin
	local suffix = if side < 0 then " gauche" else " droit"
	local upper, lower, palm = AthletePose.arm(CFrame.new(start), side, 0.01, 0.18, 0.34)
	local shoulder = upper * Vector3.new(0, AthletePose.UpperArm / 2, 0) - start
	roundedVolume(
		model,
		torso,
		"Épaule",
		Vector3.new(0.351, 0.266, 0.352),
		CFrame.new(shoulder - Vector3.new(side * 0.039, 0.016, 0.012)) * CFrame.Angles(0, 0, -side * 0.16),
		shirt,
		"shirt"
	)
	local arm = block(model, "Bras" .. suffix, Vector3.new(0.263 * breadth, 0.604, 0.275), upper, sleeveTone)
	local sleeveWidth = 0.333 * breadth
	local sleeve =
		tube(model, arm, "Manche", Vector3.new(sleeveWidth, 0.34, 0.338), CFrame.new(0, 0.090, 0), shirt, "shirt")
	sleeve.CastShadow = true
	roundedVolume(
		model,
		arm,
		"Renfort de manche",
		Vector3.new(0.025, 0.285, 0.142),
		CFrame.new(side * sleeveWidth * 0.479, 0.093, 0),
		shirt:Lerp(INK, 0.20),
		"panel"
	)
	tube(
		model,
		arm,
		"Ourlet",
		Vector3.new(sleeveWidth + 0.008, 0.025, 0.344),
		CFrame.new(0, -0.077, 0),
		trim,
		"accent"
	)
	roundedDetail(arm)
	local forearm =
		block(model, "Avant-bras" .. suffix, Vector3.new(0.209 * breadth, 0.567, 0.229), lower, sleeveTone)
	roundedDetail(forearm)
	roundedVolume(model, forearm, "Coude", Vector3.new(0.221, 0.258, 0.240), CFrame.new(0, 0.201, 0), sleeveTone)
	local hand = block(
		model,
		"Main" .. suffix,
		if actor.keeper then Vector3.new(0.244, 0.302, 0.187) else Vector3.new(0.177, 0.260, 0.141),
		palm,
		if actor.keeper then trim else skin
	)
	roundedDetail(hand)
	roundedVolume(model, hand, "Poignet", Vector3.new(0.154, 0.193, 0.151), CFrame.new(0, 0.099, 0.002), skin)
	if actor.keeper then
		arm.Material, forearm.Material = TEXTILE, TEXTILE
		tube(
			model,
			forearm,
			"Bas de manche longue",
			Vector3.new(0.192, 0.069, 0.193),
			CFrame.new(0, -0.216, 0),
			trim,
			"accent"
		)
		local pad = roundedVolume(
			model,
			hand,
			"Paume du gant",
			Vector3.new(0.211, 0.226, 0.065),
			CFrame.new(0, -0.017, -0.068),
			WHITE:Lerp(trim, 0.12)
		)
		pad.Material = LEATHER
		tube(model, hand, "Sangle du gant", Vector3.new(0.192, 0.071, 0.173), CFrame.new(0, 0.091, 0), INK)
		for i = 1, 3 do
			roundedVolume(
				model,
				hand,
				"Phalange renforcée",
				Vector3.new(0.045, 0.124, 0.057),
				CFrame.new((i - 2) * 0.062, -0.073 + math.abs(i - 2) * 0.010, 0.068),
				INK:Lerp(trim, 0.32)
			)
		end
		roundedVolume(
			model,
			hand,
			"Pouce du gant",
			Vector3.new(0.081, 0.139, 0.112),
			CFrame.new(-side * 0.098, -0.011, -0.021) * CFrame.Angles(0.07, 0, -side * 0.23),
			trim
		)
	else
		roundedDetail(
			detail(
				model,
				hand,
				"Pouce",
				Vector3.new(0.059, 0.154, 0.087),
				CFrame.new(-side * 0.073, 0.000, -0.030) * CFrame.Angles(0.14, 0, -side * 0.24),
				skin
			)
		)
	end
	return arm, forearm, hand
end

local function makeLeg(model, actor, shorts, start, side, breadth)
	local shirt, trim = actor.color, actor.accent
	local suffix = if side < 0 then " gauche" else " droit"
	local upper, lower, shoe = AthletePose.leg(
		CFrame.new(start),
		CFrame.identity,
		side,
		Vector3.new(side * 0.34, SHOE_HEIGHT, -0.02),
		0,
		-0.08
	)
	local thigh = block(model, "Cuisse" .. suffix, Vector3.new(0.365 * breadth, 0.944, 0.368), upper, actor.skin)
	roundedDetail(thigh)
	local shortWidth = 0.449 * breadth
	local short = tube(
		model,
		thigh,
		"Jambe du short",
		Vector3.new(shortWidth, 0.508, 0.417),
		CFrame.new(0, 0.181, 0),
		shorts,
		"shorts"
	)
	short.CastShadow = true
	roundedVolume(
		model,
		thigh,
		"Haut du short",
		Vector3.new(0.465 * breadth, 0.409, 0.463),
		CFrame.new(side * 0.012, AthletePose.UpperLeg / 2 - 0.061, 0.017),
		shorts,
		"shorts"
	)
	tube(
		model,
		thigh,
		"Liseré du short",
		Vector3.new(shortWidth + 0.004, 0.025, 0.421),
		CFrame.new(0, -0.065, 0),
		trim,
		"accent"
	)
	roundedVolume(
		model,
		thigh,
		"Couture extérieure du short",
		Vector3.new(0.041, 0.434, 0.043),
		CFrame.new(side * shortWidth * 0.463, 0.184, -0.056),
		trim,
		"accent"
	)
	local shin = block(model, "Mollet" .. suffix, Vector3.new(0.249 * breadth, 0.924, 0.260), lower, actor.skin)
	shin.Transparency = 1
	roundedDetail(shin)
	roundedVolume(
		model,
		shin,
		"Genou",
		Vector3.new(0.251, 0.326, 0.251),
		CFrame.new(0, AthletePose.LowerLeg / 2 - 0.061, -0.008),
		actor.skin
	)
	roundedVolume(
		model,
		shin,
		"Haut de chaussette",
		Vector3.new(0.287 * breadth, 0.709, 0.299),
		CFrame.new(0, -0.025, 0.034),
		shirt,
		"shirt"
	)
	tube(
		model,
		shin,
		"Bord de chaussette",
		Vector3.new(0.245 * breadth, 0.036, 0.252),
		CFrame.new(0, 0.29, 0.028),
		trim,
		"accent"
	)
	tube(
		model,
		shin,
		"Second galon de chaussette",
		Vector3.new(0.250 * breadth, 0.017, 0.257),
		CFrame.new(0, 0.244, 0.027),
		trim,
		"accent"
	)
	roundedVolume(
		model,
		shin,
		"Cheville",
		Vector3.new(0.193, 0.363, 0.211),
		CFrame.new(0, -AthletePose.LowerLeg / 2 + 0.055, 0.01),
		shirt,
		"shirt"
	)
	local boot = block(model, "Crampon" .. suffix, Vector3.new(0.316, 0.191, 0.622), shoe, INK, LEATHER)
	roundedDetail(boot)
	local heel = roundedVolume(
		model,
		boot,
		"Talonnette",
		Vector3.new(0.245, 0.216, 0.286),
		CFrame.new(0, 0.055, 0.142),
		INK:Lerp(trim, 0.145)
	)
	heel.Material = LEATHER
	local sole = tube(
		model,
		boot,
		"Semelle",
		Vector3.new(0.319, 0.042, 0.634),
		CFrame.new(0, -0.103, -0.014),
		trim,
		"accent"
	)
	sole.Material = Enum.Material.Rubber
	roundedVolume(
		model,
		boot,
		"Pointe du crampon",
		Vector3.new(0.302, 0.128, 0.341),
		CFrame.new(side * 0.009, -0.033, -0.147),
		INK
	).Material =
		LEATHER
	roundedVolume(
		model,
		boot,
		"Empeigne",
		Vector3.new(0.192, 0.087, 0.284),
		CFrame.new(0, 0.067, -0.043) * CFrame.Angles(-0.17, 0, 0),
		INK:Lerp(WHITE, 0.105)
	)
	roundedVolume(
		model,
		boot,
		"Panneau latéral du crampon",
		Vector3.new(0.029, 0.045, 0.22),
		CFrame.new(side * 0.143, -0.015, 0.009) * CFrame.Angles(0.21, side * 0.09, 0),
		trim,
		"accent"
	).Material =
		LEATHER
	for i = 0, 2 do
		detail(
			model,
			boot,
			"Lacets",
			Vector3.new(0.111 - i * 0.007, 0.012, 0.022),
			CFrame.new(0, 0.108 - 0.009 * i, -0.025 - i * 0.046) * CFrame.Angles(-0.18, side * 0.10, 0),
			INK:Lerp(WHITE, 0.54)
		)
	end
	for _, grip in { 0.146, -0.173 } do
		local tread = detail(
			model,
			boot,
			"Griffes moulées",
			Vector3.new(0.213, 0.022, 0.043),
			CFrame.new(0, -0.122, grip),
			INK
		)
		tread.Material = Enum.Material.Rubber
	end
	return thigh, shin, boot
end

local roleHeight = { GB = 0.036, DC = 0.019, BU = 0.009, AG = -0.014, AD = -0.014 }
local roleBreadth = { GB = 0.035, DC = 0.048, BU = 0.024, AG = -0.04, AD = -0.04 }
local buildHeight = { [2] = 0.022, [3] = -0.016 }
local buildBreadth = { [2] = -0.058, [3] = 0.079 }

local function proportions(actor)
	-- A custom footballer's role can differ from their current formation slot.
	local role = actor.bodyRole or (if actor.hairStyle then nil else actor.preferredRole or actor.role)
	local seed = actor.number * 11
	local identity = actor.name or ""
	for index = 1, #identity do
		seed = (seed * 31 + string.byte(identity, index)) % 65521
	end
	local scale = 1
		+ ((seed % 89) / 88 - 0.5) * 0.066
		+ (roleHeight[role] or 0)
		+ (buildHeight[actor.bodyBuild] or 0)
	local breadth = 1
		+ ((math.floor(seed / 101) % 31) / 30 - 0.5) * 0.10
		+ (roleBreadth[role] or 0)
		+ (buildBreadth[actor.bodyBuild] or 0)
	return scale, breadth
end

function FootballerModel.new(actor)
	local model = Instance.new("Model")
	model.Name = actor.id or "Joueur"
	model:SetAttribute("DisplayName", actor.name)
	model:SetAttribute("Number", actor.number)
	model:SetAttribute("Keeper", actor.keeper == true)
	model:SetAttribute("PreferredFoot", actor.foot)
	model:SetAttribute("FootfallSequence", 0)
	local scale, breadth = proportions(actor)
	model:SetAttribute("RigScale", scale)
	model:SetAttribute("RigBreadth", breadth)

	local start = UP * RIG_HEIGHT
	local shorts = actor.color:Lerp(INK, 0.72)
	local torso = block(model, "Root", Vector3.new(0.88 * breadth, 1.03, CHEST_Z * 2 + 0.022), start, actor.color)
	torso.Transparency = 1
	dressTorso(model, torso, actor, shorts, breadth)
	local head = makeFace(model, torso, actor)
	local arms, forearms, hands, legs, shins, boots = {}, {}, {}, {}, {}, {}
	for index, side in { -1, 1 } do
		arms[index], forearms[index], hands[index] = makeArm(model, torso, actor, start, side, breadth)
		legs[index], shins[index], boots[index] = makeLeg(model, actor, shorts, start, side, breadth)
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
	model.WorldPivot = CFrame.identity
	model:ScaleTo(scale)
	model.PrimaryPart = torso

	return {
		model = model,
		root = torso,
		arms = arms,
		forearms = forearms,
		hands = hands,
		legs = legs,
		shins = shins,
		boots = boots,
		head = head,
		scale = scale,
		marker = marker,
		parts = {
			torso,
			arms[1],
			arms[2],
			legs[1],
			legs[2],
			shadow,
			shins[1],
			shins[2],
			boots[1],
			boots[2],
			forearms[1],
			forearms[2],
			hands[1],
			hands[2],
			head,
		},
		frames = table.create(15),
		preferredLeg = if actor.foot == "G" or actor.foot == "Left" then -1 else 1,
		gait = (actor.number * 0.37) % 1,
		idleOffset = actor.number * 1.37 + (if actor.side == "H" then 0 else 0.88),
		footfall = 0,
	}
end

function FootballerModel.prepareDisplay(rig)
	local details = {}
	for _, item in rig.model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			local driver, detailPart = item.Part0, item.Part1
			if driver and detailPart then
				table.insert(details, {
					driver = driver,
					part = detailPart,
					offset = driver.CFrame:ToObjectSpace(detailPart.CFrame),
				})
				detailPart.Anchored = true
			end
			item:Destroy()
		end
	end
	rig.displayDetails = details
end

function FootballerModel.stand(rig, facing: CFrame?, time: number?)
	local basis = facing or CFrame.identity
	local elapsed = time or 0
	local breath = math.sin(elapsed * 1.8)
	local shift = math.sin(elapsed * 0.83)
	local root = CFrame.new(0.055 + shift * 0.057, RIG_HEIGHT + breath * 0.021, 0)
		* CFrame.Angles(0.04 + breath * 0.022, 0.10 + shift * 0.042, -0.024 + shift * 0.023)
	local function world(frame)
		return basis * AthletePose.scaleFrame(frame, Vector3.zero, rig.scale)
	end
	rig.root.CFrame = world(root)
	rig.head.CFrame = world(
		root
			* CFrame.new(0, 0.64, 0)
			* CFrame.Angles(breath * 0.031, -0.14 + math.sin(elapsed * 0.66) * 0.095, -shift * 0.032)
			* CFrame.new(0, 0.38, 0)
	)
	for index, side in { -1, 1 } do
		local arm, forearm, hand = AthletePose.arm(
			root,
			side,
			side * (0.12 + shift * 0.062) + breath * 0.04,
			0.19 + side * 0.035,
			0.42 + side * 0.10 + breath * 0.03
		)
		rig.arms[index].CFrame, rig.forearms[index].CFrame, rig.hands[index].CFrame =
			world(arm), world(forearm), world(hand)
		local shoe = Vector3.new(0.35 * side, SHOE_HEIGHT, -0.15 * side)
		local thigh, shin, boot = AthletePose.leg(root, CFrame.identity, side, shoe, 0, -0.15)
		rig.legs[index].CFrame, rig.shins[index].CFrame, rig.boots[index].CFrame =
			world(thigh), world(shin), world(boot)
	end
	for _, link in ipairs(rig.displayDetails) do
		link.part.CFrame = link.driver.CFrame * link.offset
	end
end

return table.freeze(FootballerModel)
