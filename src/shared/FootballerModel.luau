local AthletePose = require(script.Parent.AthletePose)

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

local function makeFace(model, torso, actor)
	local skin, hair = actor.skin, actor.hair
	local choice = actor.hairStyle
	local style = if type(choice) == "number"
			and choice >= 1
			and choice <= 6
			and choice % 1 == 0
		then choice
		else nil
	if style then
		model:SetAttribute("HairStyle", style)
	end
	local pattern = actor.number % 6
	local neck = detail(model, torso, "Cou", Vector3.new(0.37, 0.41, 0.36), CFrame.new(0, 0.66, 0), skin)
	roundedDetail(neck)
	local head = block(model, "Tête", Vector3.new(0.85, 0.91, 0.82), torso.CFrame * CFrame.new(0, 1.02, 0), skin)
	local headMesh = Instance.new("SpecialMesh")
	headMesh.MeshType = Enum.MeshType.Head
	headMesh.Scale = Vector3.new(1, 0.99, 0.98)
	headMesh.Parent = head
	if style == 1 or (not style and (pattern == 0 or pattern == 3)) then
		local cap = detail(model, head, "Cheveux", Vector3.new(0.87, 0.31, 0.80), CFrame.new(0, 0.34, 0.028), hair)
		roundedDetail(cap)
	elseif style == 3 then
		roundedDetail(
			detail(model, head, "Cheveux", Vector3.new(0.87, 0.30, 0.82), CFrame.new(0, 0.33, 0.025), hair)
		)
		for i = 0, 2 do
			local lock = detail(
				model,
				head,
				"Houppette",
				Vector3.new(0.28 + i * 0.07, 0.32 - i * 0.024, 0.43),
				CFrame.new(-0.15 + i * 0.157, 0.49 - i * 0.018, -0.216) * CFrame.Angles(-0.48, -0.21, -0.18),
				hair:Lerp(WHITE, i * 0.025)
			)
			roundedDetail(lock)
		end
	elseif style == 4 then
		roundedDetail(
			detail(model, head, "Cheveux", Vector3.new(0.88, 0.36, 0.84), CFrame.new(0, 0.33, 0.032), hair)
		)
		for i = 0, 5 do
			local angle = i * (math.pi / 3)
			local x, z = math.sin(angle), math.cos(angle)
			roundedDetail(
				detail(
					model,
					head,
					"Boucle",
					Vector3.new(0.33, 0.29, 0.34),
					CFrame.new(x * 0.27, 0.42 + x * 0.014, z * 0.29),
					hair:Lerp(WHITE, (i % 3) * 0.022)
				)
			)
		end
	elseif style == 5 or (not style and pattern == 5) then
		local cap =
			detail(model, head, "Coupe courte", Vector3.new(0.86, 0.32, 0.82), CFrame.new(0, 0.34, 0.040), hair)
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
	elseif style == 6 then
		local swept = detail(
			model,
			head,
			"Cheveux coiffés en arrière",
			Vector3.new(0.90, 0.37, 0.92),
			CFrame.new(0, 0.34, 0.09) * CFrame.Angles(-0.25, 0, 0),
			hair
		)
		roundedDetail(swept)
	else
		local swept = if style == 2 or pattern == 1 then -1 else 1
		roundedDetail(
			detail(model, head, "Dessus coiffé", Vector3.new(0.88, 0.37, 0.82), CFrame.new(0, 0.35, 0.02), hair)
		)
		roundedDetail(
			detail(
				model,
				head,
				"Mèche",
				Vector3.new(0.53, 0.15, 0.16),
				CFrame.new(swept * 0.15, 0.29, -0.353) * CFrame.Angles(0, 0, swept * 0.27),
				hair:Lerp(WHITE, 0.055)
			)
		)
	end
	roundedDetail(
		detail(model, head, "Nez", Vector3.new(0.126, 0.145, 0.096), CFrame.new(0, -0.034, -0.397), skin)
	)
	for _, side in { -1, 1 } do
		roundedDetail(
			detail(
				model,
				head,
				"Oreille",
				Vector3.new(0.14, 0.24, 0.16),
				CFrame.new(side * 0.402, -0.037, 0.01),
				skin
			)
		)
		roundedDetail(
			detail(
				model,
				head,
				"Œil",
				Vector3.new(0.085, 0.10, 0.027),
				CFrame.new(side * 0.15, 0.056, -0.405),
				INK
			)
		)
		detail(
			model,
			head,
			"Sourcil",
			Vector3.new(0.14, 0.035, 0.029),
			CFrame.new(side * 0.153, 0.151, -0.394)
				* CFrame.Angles(0, 0, side * (if pattern % 2 == 0 then 0.14 else -0.16)),
			hair
		)
	end
	local mouth = detail(
		model,
		head,
		"Bouche",
		Vector3.new(0.19 + pattern * 0.015, 0.049, 0.035),
		CFrame.new(0, -0.173, -0.409) * CFrame.Angles(0, 0, (pattern - 2) * 0.045),
		skin:Lerp(INK, 0.52)
	)
	roundedDetail(mouth)
	return head
end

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

local function jerseyPrint(model, torso, number, tint)
	local front = -torso.Size.Z / 2 - 0.002
	local function mark(name, x, y, width, height, rotation)
		local piece = detail(
			model,
			torso,
			name,
			Vector3.new(width, height, 0.014),
			CFrame.new(-x, y, front) * CFrame.Angles(0, 0, -(rotation or 0)),
			tint
		)
		piece:SetAttribute("KitAccent", true)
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

local function dressTorso(model, torso, actor, shorts)
	local shirt, trim = actor.color, actor.accent
	roundedDetail(
		detail(model, torso, "Ceinture du short", Vector3.new(1.17, 0.54, 0.78), CFrame.new(0, -0.61, 0), shorts)
	)
	roundedDetail(
		detail(model, torso, "Taille du maillot", Vector3.new(1.13, 0.64, 0.72), CFrame.new(0, -0.36, 0), shirt)
	)
	roundedDetail(detail(model, torso, "Col", Vector3.new(0.49, 0.10, 0.44), CFrame.new(0, 0.58, -0.046), trim))
	for _, side in { -1, 1 } do
		roundedDetail(
			detail(
				model,
				torso,
				"Empiècement latéral",
				Vector3.new(0.24, 0.68, 0.51),
				CFrame.new(side * 0.49, -0.16, 0) * CFrame.Angles(0, 0, -side * 0.18),
				shirt:Lerp(INK, 0.20)
			)
		)
	end
	-- ViewportFrames render geometry. Keep the front print as welded shirt pieces.
	jerseyPrint(model, torso, actor.number, trim)
	local backNumber = panelText(torso, Enum.NormalId.Back, tostring(actor.number), trim)
	backNumber.Parent.PixelsPerStud = 144
	backNumber.Size = UDim2.fromScale(0.78, 0.66)
	backNumber.Position = UDim2.fromScale(0.11, 0.15)
end

local function makeArm(model, torso, actor, start, side)
	local shirt, skin, trim = actor.color, actor.skin, actor.accent
	local suffix = if side < 0 then " gauche" else " droit"
	local upper, lower, palm = AthletePose.arm(CFrame.new(start), side, 0.01, 0.18, 0.34)
	local shoulder = upper * Vector3.new(0, AthletePose.UpperArm / 2, 0) - start
	-- The fixed shoulder fills the hinge while the sleeve deforms around it.
	roundedDetail(
		detail(
			model,
			torso,
			"Épaule",
			Vector3.new(0.57, 0.49, 0.54),
			CFrame.new(shoulder - Vector3.new(side * 0.063, 0.072, 0)) * CFrame.Angles(0, 0, -side * 0.27),
			shirt
		)
	)
	local arm = block(model, "Bras" .. suffix, Vector3.new(0.43, AthletePose.UpperArm + 0.26, 0.45), upper, shirt)
	roundedDetail(arm)
	roundedDetail(detail(model, arm, "Ourlet", Vector3.new(0.377, 0.085, 0.401), CFrame.new(0, -0.202, 0), trim))
	local forearm =
		block(model, "Avant-bras" .. suffix, Vector3.new(0.29, AthletePose.LowerArm + 0.19, 0.31), lower, skin)
	roundedDetail(forearm)
	roundedDetail(detail(model, forearm, "Coude", Vector3.new(0.295, 0.27, 0.31), CFrame.new(0, 0.22, 0), skin))
	local hand = block(
		model,
		"Main" .. suffix,
		if actor.keeper then Vector3.new(0.35, 0.34, 0.28) else Vector3.new(0.249, 0.28, 0.22),
		palm,
		if actor.keeper then trim else skin
	)
	roundedDetail(hand)
	roundedDetail(
		detail(model, hand, "Poignet", Vector3.new(0.189, 0.22, 0.194), CFrame.new(0, 0.098, 0.01), skin)
	)
	if actor.keeper then
		roundedDetail(
			detail(
				model,
				hand,
				"Paume du gant",
				Vector3.new(0.28, 0.255, 0.067),
				CFrame.new(0, -0.017, -0.122),
				INK
			)
		)
	else
		roundedDetail(
			detail(
				model,
				hand,
				"Pouce",
				Vector3.new(0.10, 0.15, 0.12),
				CFrame.new(-side * 0.101, 0.005, -0.046) * CFrame.Angles(0.14, 0, -side * 0.24),
				skin
			)
		)
	end
	return arm, forearm, hand
end

local function makeLeg(model, actor, shorts, start, side)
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
	local thigh =
		block(model, "Cuisse" .. suffix, Vector3.new(0.54, AthletePose.UpperLeg + 0.15, 0.55), upper, shorts)
	roundedDetail(thigh)
	roundedDetail(
		detail(
			model,
			thigh,
			"Haut du short",
			Vector3.new(0.52, 0.42, 0.56),
			CFrame.new(0, AthletePose.UpperLeg / 2 - 0.045, 0),
			shorts
		)
	)
	roundedDetail(
		detail(
			model,
			thigh,
			"Liseré du short",
			Vector3.new(0.44, 0.071, 0.46),
			CFrame.new(0, -AthletePose.UpperLeg / 2 + 0.104, 0),
			trim
		)
	)
	local shin =
		block(model, "Mollet" .. suffix, Vector3.new(0.376, AthletePose.LowerLeg + 0.20, 0.41), lower, shirt)
	roundedDetail(shin)
	roundedDetail(
		detail(
			model,
			shin,
			"Genou",
			Vector3.new(0.395, 0.43, 0.398),
			CFrame.new(0, AthletePose.LowerLeg / 2 - 0.012, -0.006),
			actor.skin
		)
	)
	roundedDetail(
		detail(
			model,
			shin,
			"Bord de chaussette",
			Vector3.new(0.363, 0.088, 0.394),
			CFrame.new(0, AthletePose.LowerLeg / 2 - 0.195, 0),
			trim
		)
	)
	roundedDetail(
		detail(
			model,
			shin,
			"Cheville",
			Vector3.new(0.235, 0.30, 0.27),
			CFrame.new(0, -AthletePose.LowerLeg / 2 + 0.025, 0),
			shirt
		)
	)
	local boot = block(model, "Crampon" .. suffix, Vector3.new(0.40, 0.22, 0.72), shoe, INK)
	roundedDetail(boot)
	roundedDetail(
		detail(model, boot, "Talonnette", Vector3.new(0.30, 0.256, 0.368), CFrame.new(0, 0.065, 0.118), INK)
	)
	roundedDetail(detail(model, boot, "Semelle", Vector3.new(0.411, 0.083, 0.732), CFrame.new(0, -0.09, 0), trim))
	roundedDetail(
		detail(
			model,
			boot,
			"Empeigne",
			Vector3.new(0.285, 0.087, 0.31),
			CFrame.new(0, 0.087, -0.09) * CFrame.Angles(-0.15, 0, 0),
			shirt:Lerp(WHITE, 0.34)
		)
	)
	return thigh, shin, boot
end

function FootballerModel.new(actor)
	local model = Instance.new("Model")
	model.Name = actor.id or "Joueur"
	model:SetAttribute("DisplayName", actor.name)
	model:SetAttribute("Number", actor.number)
	model:SetAttribute("Keeper", actor.keeper == true)
	model:SetAttribute("PreferredFoot", actor.foot)
	model:SetAttribute("FootfallSequence", 0)

	local start = UP * RIG_HEIGHT
	local shorts = actor.color:Lerp(INK, 0.72)
	local torso = block(model, "Root", Vector3.new(1.47, 1.29, 0.78), start, actor.color, Enum.Material.Fabric)
	local chest = Instance.new("SpecialMesh")
	chest.MeshType = Enum.MeshType.Head
	chest.Scale = Vector3.new(1, 0.99, 1)
	chest.Parent = torso
	torso.CastShadow = true
	model.PrimaryPart = torso
	dressTorso(model, torso, actor, shorts)
	local head = makeFace(model, torso, actor)
	local arms, forearms, hands, legs, shins, boots = {}, {}, {}, {}, {}, {}
	for index, side in { -1, 1 } do
		arms[index], forearms[index], hands[index] = makeArm(model, torso, actor, start, side)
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
	local torso = basis * root
	rig.root.CFrame = torso
	rig.head.CFrame = torso
		* CFrame.new(0, 0.64, 0)
		* CFrame.Angles(breath * 0.031, -0.14 + math.sin(elapsed * 0.66) * 0.095, -shift * 0.032)
		* CFrame.new(0, 0.38, 0)
	for index, side in { -1, 1 } do
		rig.arms[index].CFrame, rig.forearms[index].CFrame, rig.hands[index].CFrame = AthletePose.arm(
			torso,
			side,
			side * (0.12 + shift * 0.062) + breath * 0.04,
			0.19 + side * 0.035,
			0.42 + side * 0.10 + breath * 0.03
		)
		local shoe = Vector3.new(0.35 * side, SHOE_HEIGHT, -0.15 * side)
		local thigh, shin, boot = AthletePose.leg(root, CFrame.identity, side, shoe, 0, -0.15)
		rig.legs[index].CFrame, rig.shins[index].CFrame, rig.boots[index].CFrame =
			basis * thigh, basis * shin, basis * boot
	end
	for _, link in ipairs(rig.displayDetails) do
		link.part.CFrame = link.driver.CFrame * link.offset
	end
end

return table.freeze(FootballerModel)
