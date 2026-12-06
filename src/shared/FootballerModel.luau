local AthletePose = require(script.Parent.AthletePose)
local FootballerFace = require(script.Parent.FootballerFace)

local FootballerModel = {}
local INK = Color3.fromRGB(20, 34, 41)
local MINT = Color3.fromRGB(94, 247, 200)
local WHITE = Color3.fromRGB(242, 245, 234)
local UP = Vector3.yAxis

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
	local radiusX, radiusY, radiusZ, centerY = 0.704 * breadth, 0.493, 0.334, 0.088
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
	mark("Galon haut", -0.275, 0.327, 0.187, 0.035, -0.42)
	mark("Galon bas", -0.271, 0.256, 0.137, 0.027, -0.42)

	local figures = tostring(number)
	local name = "Numéro poitrine"
	local y = -0.02
	for index = 1, #figures do
		local mask = sevenSegments[tonumber(figures:sub(index, index))]
		if not mask then
			continue
		end
		local x = (index - (#figures + 1) / 2) * 0.236
		for _, horizontal in { { 0x01, 0.16 }, { 0x40, 0 }, { 0x08, -0.16 } } do
			if bit32.btest(mask, horizontal[1]) then
				mark(name, x, y + horizontal[2], 0.158, 0.033)
			end
		end
		for _, vertical in { { 0x20, 0x10, -0.076 }, { 0x02, 0x04, 0.076 } } do
			local upper, lower = bit32.btest(mask, vertical[1]), bit32.btest(mask, vertical[2])
			if upper or lower then
				local shift = if upper == lower then 0 elseif upper then 0.08 else -0.08
				local height = if upper == lower then 0.31 else 0.15
				mark(name, x + vertical[3], y + shift, 0.033, height)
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
		Vector3.new(1.408 * breadth, 0.986, 0.668),
		CFrame.new(0, 0.088, 0),
		shirt,
		"shirt"
	)
	chest.CastShadow = true
	local middle = roundedVolume(
		model,
		torso,
		"Taille du maillot",
		Vector3.new(1.05 * breadth, 0.711, 0.651),
		CFrame.new(0, -0.293, 0.02),
		shirt,
		"shirt"
	)
	middle.CastShadow = true
	local pelvis = tube(
		model,
		torso,
		"Ceinture du short",
		Vector3.new(1.13 * breadth, 0.245, 0.69),
		CFrame.new(0, -0.602, 0.010),
		shorts,
		"shorts"
	)
	pelvis.CastShadow = true
	roundedVolume(
		model,
		torso,
		"Bassin",
		Vector3.new(1.04 * breadth, 0.40, 0.64),
		CFrame.new(0, -0.623, 0.027),
		shorts,
		"shorts"
	)
	for _, side in { -1, 1 } do
		roundedVolume(
			model,
			torso,
			"Jonction d’épaule",
			Vector3.new(0.56, 0.439, 0.498),
			CFrame.new(side * 0.463, 0.333, -0.005) * CFrame.Angles(0, 0, -side * 0.365),
			shirt,
			"shirt"
		)
		roundedVolume(
			model,
			torso,
			"Empiècement latéral",
			Vector3.new(0.077, 0.53, 0.078),
			CFrame.new(side * 0.445 * breadth, -0.171, -0.146) * CFrame.Angles(0, -0.57 * side, -0.08 * side),
			shirt:Lerp(INK, 0.20),
			"panel"
		)
	end
	roundedVolume(model, torso, "Col", Vector3.new(0.47, 0.09, 0.40), CFrame.new(0, 0.529, -0.052), trim, "accent")
	-- ViewportFrames render geometry. Keep the front print as welded shirt pieces.
	jerseyPrint(model, torso, actor.number, trim, breadth)
	local backNumber = panelText(torso, Enum.NormalId.Back, tostring(actor.number), trim)
	backNumber.Parent.PixelsPerStud = 144
	backNumber.Size = UDim2.fromScale(0.78, 0.66)
	backNumber.Position = UDim2.fromScale(0.11, 0.15)
end

local function makeArm(model, torso, actor, start, side, breadth)
	local shirt, skin, trim = actor.color, actor.skin, actor.accent
	local suffix = if side < 0 then " gauche" else " droit"
	local upper, lower, palm = AthletePose.arm(CFrame.new(start), side, 0.01, 0.18, 0.34)
	local shoulder = upper * Vector3.new(0, AthletePose.UpperArm / 2, 0) - start
	roundedVolume(
		model,
		torso,
		"Épaule",
		Vector3.new(0.39, 0.345, 0.403),
		CFrame.new(shoulder - Vector3.new(side * 0.057, 0.026, 0.012)) * CFrame.Angles(0, 0, -side * 0.19),
		shirt,
		"shirt"
	)
	local arm = block(model, "Bras" .. suffix, Vector3.new(0.305 * breadth, 0.61, 0.305 * breadth), upper, skin)
	local sleeveWidth = 0.409 * breadth
	tube(model, arm, "Manche", Vector3.new(sleeveWidth, 0.335, 0.396), CFrame.new(0, 0.083, 0), shirt, "shirt")
	tube(
		model,
		arm,
		"Ourlet",
		Vector3.new(sleeveWidth + 0.006, 0.045, 0.402),
		CFrame.new(0, -0.074, 0),
		trim,
		"accent"
	)
	roundedDetail(arm)
	local forearm = block(model, "Avant-bras" .. suffix, Vector3.new(0.249 * breadth, 0.598, 0.273), lower, skin)
	roundedDetail(forearm)
	roundedVolume(model, forearm, "Coude", Vector3.new(0.244, 0.258, 0.254), CFrame.new(0, 0.201, 0), skin)
	local hand = block(
		model,
		"Main" .. suffix,
		if actor.keeper then Vector3.new(0.305, 0.289, 0.244) else Vector3.new(0.202, 0.254, 0.163),
		palm,
		if actor.keeper then trim else skin
	)
	roundedDetail(hand)
	roundedVolume(model, hand, "Poignet", Vector3.new(0.163, 0.205, 0.165), CFrame.new(0, 0.100, 0.00), skin)
	if actor.keeper then
		roundedDetail(
			detail(
				model,
				hand,
				"Paume du gant",
				Vector3.new(0.253, 0.218, 0.045),
				CFrame.new(0, -0.019, -0.099),
				INK
			)
		)
	else
		roundedDetail(
			detail(
				model,
				hand,
				"Pouce",
				Vector3.new(0.077, 0.161, 0.103),
				CFrame.new(-side * 0.092, 0.004, -0.031) * CFrame.Angles(0.14, 0, -side * 0.24),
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
	local thigh = block(model, "Cuisse" .. suffix, Vector3.new(0.414 * breadth, 0.913, 0.423), upper, actor.skin)
	roundedDetail(thigh)
	tube(
		model,
		thigh,
		"Jambe du short",
		Vector3.new(0.506 * breadth, 0.581, 0.492),
		CFrame.new(0, 0.143, 0),
		shorts,
		"shorts"
	)
	roundedVolume(
		model,
		thigh,
		"Haut du short",
		Vector3.new(0.506 * breadth, 0.50, 0.521),
		CFrame.new(side * 0.012, AthletePose.UpperLeg / 2 - 0.061, 0.017),
		shorts,
		"shorts"
	)
	tube(
		model,
		thigh,
		"Liseré du short",
		Vector3.new(0.512 * breadth, 0.037, 0.502),
		CFrame.new(0, -0.131, 0),
		trim,
		"accent"
	)
	local shin = block(model, "Mollet" .. suffix, Vector3.new(0.291 * breadth, 0.915, 0.315), lower, shirt)
	shin:SetAttribute("KitTint", "shirt")
	roundedDetail(shin)
	roundedVolume(
		model,
		shin,
		"Genou",
		Vector3.new(0.26, 0.281, 0.273),
		CFrame.new(0, AthletePose.LowerLeg / 2 - 0.039, 0.006),
		actor.skin
	)
	roundedVolume(
		model,
		shin,
		"Haut de chaussette",
		Vector3.new(0.353 * breadth, 0.61, 0.37),
		CFrame.new(0, 0.081, 0.014),
		shirt,
		"shirt"
	)
	tube(
		model,
		shin,
		"Bord de chaussette",
		Vector3.new(0.308 * breadth, 0.044, 0.313),
		CFrame.new(0, 0.265, 0.007),
		trim,
		"accent"
	)
	roundedVolume(
		model,
		shin,
		"Cheville",
		Vector3.new(0.211, 0.373, 0.222),
		CFrame.new(0, -AthletePose.LowerLeg / 2 + 0.055, 0.01),
		shirt,
		"shirt"
	)
	local boot = block(model, "Crampon" .. suffix, Vector3.new(0.363, 0.225, 0.653), shoe, INK)
	roundedDetail(boot)
	roundedVolume(model, boot, "Talonnette", Vector3.new(0.269, 0.241, 0.326), CFrame.new(0, 0.055, 0.124), INK)
	tube(model, boot, "Semelle", Vector3.new(0.370, 0.060, 0.644), CFrame.new(0, -0.099, -0.019), trim, "accent")
	roundedVolume(
		model,
		boot,
		"Empeigne",
		Vector3.new(0.209, 0.093, 0.303),
		CFrame.new(0, 0.074, -0.054) * CFrame.Angles(-0.17, 0, 0),
		INK:Lerp(WHITE, 0.105)
	)
	detail(
		model,
		boot,
		"Lacets",
		Vector3.new(0.117, 0.012, 0.024),
		CFrame.new(0, 0.119, -0.049) * CFrame.Angles(-0.18, 0, 0),
		INK:Lerp(WHITE, 0.40)
	)
	return thigh, shin, boot
end

local roleHeight = { GB = 0.036, DC = 0.019, BU = 0.009, AG = -0.014, AD = -0.014 }
local roleBreadth = { GB = 0.035, DC = 0.048, BU = 0.024, AG = -0.04, AD = -0.04 }

local function proportions(actor)
	-- A custom footballer's role can differ from their current formation slot.
	local role = actor.bodyRole or (if actor.hairStyle then nil else actor.preferredRole or actor.role)
	local seed = actor.number * 11
	local identity = actor.name or ""
	for index = 1, #identity do
		seed = (seed * 31 + string.byte(identity, index)) % 65521
	end
	local scale = 1 + ((seed % 89) / 88 - 0.5) * 0.048 + (roleHeight[role] or 0)
	local breadth = 1 + ((math.floor(seed / 101) % 31) / 30 - 0.5) * 0.09 + (roleBreadth[role] or 0)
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
	local torso = block(model, "Root", Vector3.new(0.88 * breadth, 1.03, 0.72), start, actor.color)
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
		strideBlend = 0,
		sprintBlend = 0,
		jockeyBlend = 0,
		carryBlend = 0,
		turnBlend = 0,
		accelBlend = 0,
		feet = { {}, {} },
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
