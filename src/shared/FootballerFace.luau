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
local faceScale = 0.84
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

local function buildHair(head, hair, style, sweep)
	local close = style == 1 or style == 5
	hairOval(
		head,
		hair,
		"Implantation",
		if style == 5 then 0.635 else 0.683,
		if close then 0.29 else 0.33,
		if style == 1 then 0.67 else 0.71,
		0,
		if close then 0.217 else 0.233,
		0.048,
		-0.17
	)
	local taper = if close then 0.13 else 0.22
	hairOval(head, hair, "Nuque", 0.566, taper + 0.11, 0.44, 0, 0.142, 0.151, 0.20, 0, 0, 0.068)
	if style == 1 then
		return
	end
	if style == 4 then
		for i = 0, 10 do
			local turn = i * (math.pi * 2 / 11)
			local x, z = math.sin(turn), math.cos(turn)
			local wave = math.sin(i * 2.45)
			hairOval(
				head,
				hair,
				"Boucle",
				0.21 + wave * 0.019,
				0.176,
				0.239,
				x * 0.242,
				0.320 + wave * 0.020,
				0.037 + z * 0.222,
				wave * 0.16,
				turn,
				-wave * 0.14,
				(i % 3) * 0.029
			)
		end
		hairOval(
			head,
			hair,
			"Boucles de la couronne",
			0.52,
			0.19,
			0.54,
			0.025,
			0.339,
			0.047,
			0.08,
			-0.2,
			0.07,
			0.012
		)
		return
	end
	if style == 5 then
		hairOval(head, hair, "Dessus du dégradé", 0.58, 0.33, 0.66, 0.011, 0.286, -0.012, -0.17, 0.13, 0.025)
		for index = 1, 3 do
			hairOval(
				head,
				hair,
				"Mèche courte",
				0.19,
				0.14,
				0.28,
				(index - 2) * 0.132,
				0.338,
				-0.207 + index * 0.018,
				-0.25,
				0.24,
				-0.19,
				index * 0.019
			)
		end
		return
	end
	if style == 6 then
		for index = 1, 3 do
			hairOval(
				head,
				hair,
				"Mèche ramenée",
				0.287,
				0.205 + index * 0.019,
				0.57,
				(index - 2) * 0.171,
				0.30 + index * 0.025,
				0.045,
				-0.24,
				-0.08,
				index * 0.029,
				index * 0.02
			)
		end
		return
	end
	local quiff = style == 3
	for index = 1, 4 do
		local height = if quiff then 0.30 - index * 0.025 else 0.17 - index * 0.008
		local x = (index - 2.55) * 0.142 * sweep
		local y = (if quiff then 0.393 else 0.325) - index * 0.022
		local z = -0.244 + index * 0.025
		hairOval(
			head,
			hair,
			"Mèche coiffée",
			0.36 - index * 0.018,
			height,
			0.31,
			x,
			y,
			z,
			if quiff then -0.46 else -0.13,
			0.14 * sweep,
			-0.31 * sweep,
			0.048 - index * 0.008
		)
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
	local warmth = math.clamp((hair.G - 0.33) * 1.55, 0.075, 0.64)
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
			and plan <= 6
			and plan % 1 == 0
		then plan
		else (identity % 6) + 1
	model:SetAttribute("HairStyle", style)
	oval(model, "Cou", Vector3.new(0.282, 0.467, 0.289), CFrame.new(0, 0.681, 0.025), skin, torso)
	local width = 0.68 + (identity % 4) * 0.009
	local head = oval(
		model,
		"Tête",
		Vector3.new(width, 0.85, 0.704) * faceScale,
		torso.CFrame * CFrame.new(0, 1.02, 0),
		skin
	)
	local sweep = if identity % 2 == 0 then 1 else -1
	buildHair(head, hairColor, style, sweep)
	local earTint = skin:Lerp(lipTint, 0.17)
	local iris = irisColors[identity % #irisColors + 1]
	local browTint = hairColor:Lerp(shadow, 0.62)
	local face = { eyes = {}, corners = {}, pose = poses.focus, factor = faceScale, gaze = Vector3.zero }
	for index, side in { -1, 1 } do
		local rotation = if side == 1 then eyeBasis else eyeBasis:Inverse()
		local earX = side * width * 0.482
		piece(
			head,
			"Oreille",
			Vector3.new(0.115, 0.209, 0.143),
			Vector3.new(earX, -0.023, 0.008),
			skin,
			CFrame.Angles(0.06, 0, -side * 0.18)
		)
		piece(
			head,
			"Conque",
			Vector3.new(0.063, 0.109, 0.038),
			Vector3.new(earX + side * 0.027, -0.024, -0.053),
			earTint,
			CFrame.Angles(0, -side * 0.43, -side * 0.18)
		)
		local x, y, z = side * 0.133, 0.049, -0.321
		local tilt = rotation * CFrame.Angles(0, 0, 0.043 * side)
		local _, white =
			piece(head, "Blanc de l’œil", Vector3.new(0.123, 0.053, 0.027), Vector3.new(x, y, z), sclera, tilt)
		local _, irisMesh = piece(
			head,
			"Iris",
			Vector3.new(0.056, 0.048, 0.021),
			Vector3.new(x - side * 0.005, y, z - 0.008),
			iris,
			tilt
		)
		local _, pupil = piece(
			head,
			"Pupille",
			Vector3.new(0.030, 0.034, 0.014),
			Vector3.new(x - side * 0.005, y, z - 0.014),
			shadow,
			tilt
		)
		local _, brow = piece(
			head,
			"Sourcil",
			Vector3.new(0.123, 0.022, 0.028),
			Vector3.new(x + side * 0.011, y + 0.064, z + 0.002),
			browTint,
			tilt
		)
		local _, inner = piece(
			head,
			"Tête du sourcil",
			Vector3.new(0.053, 0.023, 0.026),
			Vector3.new(x - side * 0.041, y + 0.062, z - 0.012),
			browTint,
			tilt
		)
		face.eyes[index] = { white = white, iris = irisMesh, pupil = pupil, brow = brow, innerBrow = inner }
	end
	piece(
		head,
		"Arête du nez",
		Vector3.new(0.091, 0.163, 0.094),
		Vector3.new(0, -0.031, -0.326),
		skin,
		CFrame.Angles(-0.15, 0, 0)
	)
	piece(head, "Pointe du nez", Vector3.new(0.111, 0.080, 0.081), Vector3.new(0, -0.088, -0.357), skin)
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
