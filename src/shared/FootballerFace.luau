local Face = {}

local shadow = Color3.fromRGB(28, 31, 39)
local sclera = Color3.fromRGB(221, 215, 200)
local straw = Color3.fromRGB(141, 103, 63)
local hairShade = Color3.fromRGB(35, 29, 30)
local lipTint = Color3.fromRGB(132, 49, 51)
local irisColors = {
	Color3.fromRGB(73, 52, 40),
	Color3.fromRGB(89, 73, 45),
	Color3.fromRGB(65, 87, 78),
	Color3.fromRGB(55, 75, 93),
}
local faceScale = 0.795
local neutralScale = Vector3.one
local eyeBasis = CFrame.Angles(0, -0.19, 0)
local poses = {
	focus = { eye = 0.95, brow = -0.003, inner = -0.004, mouth = 0.52, width = 1, corner = 0, lip = 0 },
	effort = {
		eye = 0.54,
		brow = -0.009,
		inner = -0.012,
		mouth = 1.20,
		width = 0.78,
		corner = -0.003,
		lip = -0.011,
	},
	disappointed = {
		eye = 0.75,
		brow = 0.002,
		inner = 0.019,
		mouth = 0.42,
		width = 0.93,
		corner = -0.020,
		lip = -0.005,
	},
	satisfied = {
		eye = 0.83,
		brow = 0.004,
		inner = 0.006,
		mouth = 0.68,
		width = 1.12,
		corner = 0.020,
		lip = 0.005,
	},
	protest = {
		eye = 1.12,
		brow = 0.019,
		inner = 0.015,
		mouth = 1.43,
		width = 0.93,
		corner = -0.001,
		lip = -0.015,
	},
}

local function oval(parent, name, size, transform, color, driver)
	local part = Instance.new("Part")
	part.Name, part.Size, part.Color = name, size, color
	part.CFrame = if driver then driver.CFrame * transform else transform
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Anchored, part.Massless, part.CastShadow = driver == nil, driver ~= nil, driver == nil
	part.Parent = parent
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	if driver then
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = driver, part
		weld.Parent = part
	end
	return part, mesh
end

local function piece(head, name, size, position, color, rotation)
	return oval(
		head,
		name,
		size * faceScale,
		CFrame.new(position * faceScale) * (rotation or CFrame.identity),
		color,
		head
	)
end

local function hairOval(head, hair, name, width, tall, depth, x, y, z, pitch, yaw, roll, shade)
	local part = piece(
		head,
		name,
		Vector3.new(width, tall, depth),
		Vector3.new(x, y, z),
		hair:Lerp(hairShade, shade or 0),
		CFrame.Angles(pitch or 0, yaw or 0, roll or 0)
	)
	part.Material = Enum.Material.Plastic
end

local function buildHair(head, hair, style, sweep, width)
	local close = style == 1 or style == 5 or style == 7
	hairOval(
		head,
		hair,
		"Implantation",
		width + 0.052,
		if close then 0.292 else 0.326,
		0.715,
		0,
		if close then 0.266 else 0.262,
		0.039,
		-0.18
	)
	hairOval(
		head,
		hair,
		"Nuque",
		width - 0.067,
		if close then 0.188 else 0.245,
		0.47,
		0,
		0.172,
		0.155,
		0.12,
		0,
		0,
		0.13
	)
	for _, side in { -1, 1 } do
		hairOval(
			head,
			hair,
			"Tempe",
			0.098,
			if close then 0.194 else 0.233,
			0.335,
			side * (width * 0.452),
			0.186,
			0.028,
			0.15,
			side * 0.07,
			side * 0.14,
			0.14
		)
	end
	if style == 1 then
		return
	elseif style == 4 then
		hairOval(head, hair, "Couronne bouclée", 0.538, 0.183, 0.562, 0.012, 0.352, 0.041, 0.05, 0.02, 0.04, 0.09)
		for i = 0, 7 do
			local angle = i * math.pi / 4
			local wave = math.sin(i * 2.45)
			hairOval(
				head,
				hair,
				"Boucle",
				0.211,
				0.151 + wave * 0.025,
				0.215,
				math.sin(angle) * 0.216,
				0.339 + wave * 0.021,
				0.038 + math.cos(angle) * 0.244,
				wave * 0.39,
				angle,
				-wave * 0.21,
				(i % 3) * 0.036
			)
		end
	elseif style == 5 then
		hairOval(head, hair, "Dessus du dégradé", 0.585, 0.175, 0.581, 0.011, 0.361, -0.039, -0.15, 0.13, 0.025)
		hairOval(
			head,
			hair,
			"Frange du dégradé",
			0.453,
			0.095,
			0.29,
			-0.011,
			0.361,
			-0.245,
			-0.39,
			0.09,
			0,
			0.04
		)
	elseif style == 7 then
		for lane = -2, 2 do
			local x = lane * 0.115
			for section = 1, 2 do
				hairOval(
					head,
					hair,
					"Tresse plaquée",
					0.071,
					0.058,
					0.369,
					x * (1 - section * 0.055),
					0.397 - math.abs(lane) * 0.022 - (section - 1) * 0.046,
					-0.18 + (section - 1) * 0.235,
					0.12 - (section - 1) * 0.32,
					lane * -0.06,
					lane * -0.10,
					(section % 2) * 0.07
				)
			end
		end
	elseif style == 8 then
		hairOval(head, hair, "Cheveux attachés", 0.613, 0.185, 0.533, 0, 0.306, 0.15, -0.26, 0, 0, 0.03)
		hairOval(head, hair, "Chignon", 0.287, 0.242, 0.281, 0.022, 0.316, 0.371, 0.20, 0, -0.18, 0.09)
		hairOval(head, hair, "Attache", 0.173, 0.14, 0.088, 0.020, 0.31, 0.29, 0.12, 0, -0.18, 0.48)
	else
		local quiff = style == 3
		local swept = style == 6
		hairOval(
			head,
			hair,
			"Masse coiffée",
			if quiff then 0.52 else 0.56,
			if quiff then 0.216 else 0.158,
			if swept then 0.659 else 0.56,
			0.048 * sweep,
			if quiff then 0.363 else 0.337,
			if swept then 0.105 else -0.064,
			if quiff then -0.30 elseif swept then -0.38 else -0.09,
			0.27 * sweep,
			-0.13 * sweep
		)
		for i = 1, 3 do
			hairOval(
				head,
				hair,
				"Mèche coiffée",
				0.154 + (3 - i) * 0.034,
				if quiff then 0.13 else 0.085,
				if swept then 0.465 else 0.364,
				(i - 1.65) * 0.141 * sweep,
				(if quiff then 0.405 else 0.366) - i * 0.018,
				if swept then -0.018 else -0.16,
				if quiff then -0.29 else -0.17,
				0.31 * sweep,
				-0.20 * sweep,
				i * 0.025
			)
		end
	end
end

local faces = setmetatable({}, { __mode = "k" })
local faceParts = {
	["Blanc de l’œil"] = "white",
	["Iris"] = "iris",
	["Pupille"] = "pupil",
	["Sourcil"] = "brow",
	["Tête du sourcil"] = "innerBrow",
}

local function faceData(head: BasePart)
	local face = faces[head]
	if face then
		return face
	end
	local seed = head:GetAttribute("FaceSeed")
	if type(seed) ~= "number" then
		return nil
	end
	local model = head:FindFirstAncestorOfClass("Model")
	face = {
		eyes = { {}, {} },
		corners = {},
		seed = seed,
		factor = faceScale * (if model then model:GetScale() else 1),
		pose = table.clone(poses.focus),
		target = poses.focus,
		gaze = Vector3.zero,
	}
	for _, part in head:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local mesh = part:FindFirstChildOfClass("SpecialMesh")
		local feature = faceParts[part.Name]
		if feature then
			local index = if head.CFrame:PointToObjectSpace(part.Position).X < 0 then 1 else 2
			face.eyes[index][feature] = mesh
		elseif part.Name == "Ligne de bouche" then
			face.mouth = mesh
		elseif part.Name == "Lèvre inférieure" then
			face.lowerLip = mesh
		elseif part.Name == "Commissure" and mesh then
			table.insert(face.corners, mesh)
		end
	end
	for _, eye in face.eyes do
		if not (eye.white and eye.iris and eye.pupil and eye.brow and eye.innerBrow) then
			return nil
		end
	end
	if not (face.mouth and face.lowerLip) then
		return nil
	end
	faces[head] = face
	return face
end

local function move(mesh: SpecialMesh, scale: Vector3, x: number, y: number)
	mesh.Scale = scale
	mesh.Offset = Vector3.new(x, y, 0)
end

local function morph(face)
	local pose, factor = face.pose, face.factor
	for _, eye in face.eyes do
		move(eye.brow, neutralScale, 0, pose.brow * factor)
		move(eye.innerBrow, neutralScale, 0, (pose.brow + pose.inner) * factor)
	end
	move(face.mouth, Vector3.new(pose.width, pose.mouth, 1), 0, pose.lip * factor * 0.58)
	move(face.lowerLip, Vector3.new(pose.width, 1, 1), 0, pose.lip * factor)
	for _, corner in face.corners do
		move(corner, Vector3.new(1, math.min(1.13, pose.mouth + 0.21), 1), 0, pose.corner * factor)
	end
end

local function smooth(value: number): number
	local t = math.clamp(value, 0, 1)
	return t * t * (3 - 2 * t)
end

local function blink(clock: number, seed: number): number
	local period = 2.8 + (seed % 17) * 0.105
	local offset = clock + (seed % 37) * 0.17
	local cycle = math.floor(offset / period)
	local t = offset % period - 0.62 - 0.31 * math.sin(cycle * 1.7)
	return if t < 0.059 then smooth(t / 0.059) else 1 - smooth((t - 0.059) / 0.108)
end

local function eyes(face, cover: number)
	local factor, gaze, pose = face.factor, face.gaze, face.pose
	local opening = 1 - cover * 0.98
	for _, eye in face.eyes do
		move(eye.white, Vector3.new(1, pose.eye * opening, 1), 0, -0.003 * cover * factor)
		local offsetY = (gaze.Y * opening - cover * 0.004 - 0.005 * (1 - pose.eye)) * factor
		local offsetX = gaze.X * opening * factor
		move(eye.iris, Vector3.new(1, math.min(1, pose.eye + 0.05) * opening, 1), offsetX, offsetY)
		move(eye.pupil, Vector3.new(1, math.min(1, pose.eye + 0.07) * opening, 1), offsetX, offsetY)
	end
end

-- The server publishes the emotion. Blinks, glances and blending run locally on nearby faces.
function Face.expression(head: BasePart, mood: string?)
	local valid = if mood and poses[mood] then mood else "focus"
	if head:GetAttribute("FaceExpression") ~= valid then
		head:SetAttribute("FaceExpression", valid)
	end
end

function Face.step(head: BasePart, clock: number, dt: number, worldTarget: Vector3?, still: boolean?)
	local face = faceData(head)
	if not face then
		return
	end
	local target = poses[head:GetAttribute("FaceExpression")] or poses.focus
	if face.target ~= target then
		face.target, face.blendLeft = target, 0.24
	end
	if face.blendLeft then
		face.blendLeft -= dt
		local blend = if face.blendLeft <= 0 or still then 1 else 1 - math.exp(-17 * dt)
		for field, value in target do
			face.pose[field] += (value - face.pose[field]) * blend
		end
		if blend == 1 then
			face.blendLeft = nil
		end
		morph(face)
	end
	local gaze = if still then Vector3.zero else Vector3.new(0.005 * math.sin(clock * 1.6 + face.seed), 0, 0)
	if worldTarget and not still then
		local localTarget = head.CFrame:PointToObjectSpace(worldTarget)
		local distance = localTarget.Magnitude
		if distance > 0.1 and distance < 29 and -localTarget.Z > distance * 0.14 then
			gaze = Vector3.new(
				math.clamp(localTarget.X / distance * 0.034, -0.019, 0.019),
				math.clamp(localTarget.Y / distance * 0.016, -0.009, 0.008),
				0
			)
		end
	end
	face.gaze = if still then gaze else face.gaze:Lerp(gaze, 1 - math.exp(-21 * dt))
	eyes(face, if still then 0 else blink(clock, face.seed))
end

function Face.make(model: Model, torso: BasePart, actor): BasePart
	local skin, hair = actor.skin, actor.hair
	local warmth = math.clamp((hair.G - 0.34) * 0.96, 0.038, 0.28)
	local hairColor = hair:Lerp(straw, warmth)
	local plan = actor.hairStyle
	local number = if type(plan) == "number" then actor.number or 0 else actor.index or actor.number or 0
	local identity = number
	local name = actor.name or ""
	for index = 1, #name do
		identity = (identity * 33 + string.byte(name, index)) % 65521
	end
	local style = if type(plan) == "number"
			and plan >= 1
			and plan <= 8
			and plan % 1 == 0
		then plan
		else (identity % 8) + 1
	model:SetAttribute("HairStyle", style)
	oval(model, "Cou", Vector3.new(0.25, 0.483, 0.264), CFrame.new(0, 0.685, 0.017), skin, torso)
	local width = 0.644 + (identity % 5) * 0.011
	local chin = 0.462 + ((identity % 7) - 3) * 0.016
	local head = oval(
		model,
		"Tête",
		Vector3.new(width, 0.805, 0.682) * faceScale,
		torso.CFrame * CFrame.new(0, 1.02, 0),
		skin
	)
	piece(head, "Mâchoire", Vector3.new(chin, 0.419, 0.553), Vector3.new(0, -0.216, -0.025), skin)
	piece(head, "Menton", Vector3.new(chin * 0.55, 0.136, 0.241), Vector3.new(0, -0.35, -0.153), skin)
	local sweep = if identity % 2 == 0 then 1 else -1
	buildHair(head, hairColor, style, sweep, width)
	local earTint = skin:Lerp(lipTint, 0.17)
	local iris = irisColors[identity % #irisColors + 1]
	local browTint = hairColor:Lerp(shadow, 0.73)
	local face = { eyes = {}, corners = {}, pose = poses.focus, factor = faceScale, gaze = Vector3.zero }
	for index, side in { -1, 1 } do
		local rotation = if side == 1 then eyeBasis else eyeBasis:Inverse()
		local earX = side * width * 0.478
		local cheekX = side * width * 0.26
		piece(
			head,
			"Pommette",
			Vector3.new(0.222, 0.136, 0.143),
			Vector3.new(cheekX, -0.115, -0.233),
			skin:Lerp(lipTint, 0.075),
			CFrame.Angles(0.12, -side * 0.22, -side * 0.18)
		)
		piece(
			head,
			"Oreille",
			Vector3.new(0.105, 0.171, 0.115),
			Vector3.new(earX, -0.029, 0.011),
			skin,
			CFrame.Angles(0.06, 0, -side * 0.18)
		)
		piece(
			head,
			"Conque",
			Vector3.new(0.049, 0.102, 0.032),
			Vector3.new(earX + side * 0.021, -0.023, -0.037),
			earTint,
			CFrame.Angles(0, -side * 0.43, -side * 0.18)
		)
		local x, y, z = side * width * 0.20, 0.040, -0.311
		local tilt = rotation * CFrame.Angles(0, 0, 0.077 * side)
		local _, white =
			piece(head, "Blanc de l’œil", Vector3.new(0.122, 0.047, 0.025), Vector3.new(x, y, z), sclera, tilt)
		local _, irisMesh = piece(
			head,
			"Iris",
			Vector3.new(0.050, 0.044, 0.019),
			Vector3.new(x - side * 0.005, y, z - 0.008),
			iris,
			tilt
		)
		local _, pupil = piece(
			head,
			"Pupille",
			Vector3.new(0.027, 0.031, 0.014),
			Vector3.new(x - side * 0.005, y, z - 0.014),
			shadow,
			tilt
		)
		local _, brow = piece(
			head,
			"Sourcil",
			Vector3.new(0.127, 0.019, 0.024),
			Vector3.new(x + side * 0.011, y + 0.062, z + 0.009),
			browTint,
			tilt
		)
		local _, inner = piece(
			head,
			"Tête du sourcil",
			Vector3.new(0.055, 0.023, 0.022),
			Vector3.new(x - side * 0.044, y + 0.059, z - 0.010),
			browTint,
			tilt
		)
		face.eyes[index] = { white = white, iris = irisMesh, pupil = pupil, brow = brow, innerBrow = inner }
	end
	piece(
		head,
		"Arête du nez",
		Vector3.new(0.084, 0.161, 0.103),
		Vector3.new(0, -0.029, -0.314),
		skin,
		CFrame.Angles(-0.15, 0, 0)
	)
	piece(head, "Pointe du nez", Vector3.new(0.115, 0.075, 0.087), Vector3.new(0, -0.084, -0.348), skin)
	for _, side in { -1, 1 } do
		piece(
			head,
			"Narine",
			Vector3.new(0.037, 0.022, 0.030),
			Vector3.new(side * 0.031, -0.110, -0.355),
			skin:Lerp(hairShade, 0.38)
		)
	end
	if identity % 5 == 2 then
		local stubble = skin:Lerp(hairShade, 0.34)
		piece(
			head,
			"Barbe courte",
			Vector3.new(chin * 0.87, 0.193, 0.381),
			Vector3.new(0, -0.303, -0.116),
			stubble
		)
		for _, side in { -1, 1 } do
			piece(
				head,
				"Favori",
				Vector3.new(0.049, 0.143, 0.075),
				Vector3.new(side * width * 0.464, -0.006, -0.068),
				stubble,
				CFrame.Angles(-0.15, side * 0.24, side * -0.14)
			)
		end
	end
	local mouthTint = skin:Lerp(shadow, 0.52):Lerp(lipTint, 0.23)
	local _, mouth =
		piece(head, "Ligne de bouche", Vector3.new(0.159, 0.041, 0.018), Vector3.new(0, -0.202, -0.311), mouthTint)
	local _, lowerLip = piece(
		head,
		"Lèvre inférieure",
		Vector3.new(0.122, 0.022, 0.020),
		Vector3.new(0, -0.218, -0.302),
		skin:Lerp(lipTint, 0.41)
	)
	face.mouth, face.lowerLip = mouth, lowerLip
	for index, side in { -1, 1 } do
		local _, corner = piece(
			head,
			"Commissure",
			Vector3.new(0.047, 0.022, 0.020),
			Vector3.new(side * 0.062, -0.203, -0.306),
			mouthTint,
			CFrame.Angles(0, -side * 0.22, side * 0.19)
		)
		face.corners[index] = corner
	end
	morph(face)
	eyes(face, 0)
	head:SetAttribute("FaceSeed", identity)
	Face.expression(head, "focus")
	return head
end

return table.freeze(Face)
