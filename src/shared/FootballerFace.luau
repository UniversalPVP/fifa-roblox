local CharacterMesh = require(script.Parent.CharacterMesh)
local Geometry = require(script.Parent.FootballerFaceGeometry)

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
local faceScale = 0.825
local neutralScale = Vector3.one
local eyeBasis = CFrame.Angles(0, -0.22, 0)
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
		corner = 0.012,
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

local surfaces = {}

local function sculpted(head, key, name, rings, segments, vertex, tint, shades, material)
	local data = surfaces[key]
	if not data then
		local vertices = table.create(rings)
		local lower = Vector3.new(math.huge, math.huge, math.huge)
		local upper = -lower
		for row = 1, rings do
			local points = table.create(segments)
			vertices[row] = points
			for column = 1, segments do
				local position = vertex(row, (column - 1) * 2 * math.pi / segments) * faceScale
				points[column] = position
				lower = Vector3.new(
					math.min(lower.X, position.X),
					math.min(lower.Y, position.Y),
					math.min(lower.Z, position.Z)
				)
				upper = Vector3.new(
					math.max(upper.X, position.X),
					math.max(upper.Y, position.Y),
					math.max(upper.Z, position.Z)
				)
			end
		end
		data = { vertices = vertices, size = upper - lower, center = (upper + lower) * 0.5 }
		surfaces[key] = data
	end
	local surface = CharacterMesh.create(
		key,
		head,
		name,
		data.size,
		head.CFrame * CFrame.new(data.center),
		tint,
		material or Enum.Material.SmoothPlastic,
		function(mesh)
			CharacterMesh.surface(
				mesh,
				rings,
				segments,
				function(row, _, column)
					return data.vertices[row][column] - data.center
				end,
				if shades
					then function(row, angle, column)
						return shades(row, angle, data.vertices[row][column] / faceScale)
					end
					else nil
			)
		end,
		Enum.PartType.Ball
	)
	local weld = Instance.new("WeldConstraint")
	surface.Anchored, surface.Massless, surface.CastShadow = false, true, false
	weld.Part0, weld.Part1, weld.Parent = head, surface, surface
	return surface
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
	return part
end

local function fallbackHair(head, hair, style, sweep, parent)
	local function add(...)
		hairOval(head, hair, ...).Parent = parent
	end
	add("Implantation", 0.716, 0.283, 0.721, 0, 0.270, 0.035, -0.15)
	add("Nuque", 0.638, 0.252, 0.49, 0, 0.171, 0.168, 0.24, 0, 0, 0.14)
	if style == 1 then
		return
	end
	if style == 4 then
		for i = 0, 8 do
			local angle = i * 2.4
			local radius = math.sqrt(i / 9) * 0.26
			add(
				"Boucle serrée",
				0.222,
				0.195,
				0.199,
				radius * math.sin(angle),
				0.385 + (1 - radius * 2) * 0.067,
				0.035 + radius * math.cos(angle),
				angle,
				0,
				0,
				(i % 3) * 0.061
			)
		end
	elseif style == 7 then
		for i = -2, 2 do
			add(
				"Tresse plaquée",
				0.091,
				0.072,
				0.545,
				i * 0.113,
				0.414 - math.abs(i) * 0.026,
				0.018,
				0.13,
				i * 0.12,
				i * 0.12,
				0.18
			)
		end
	else
		local crest = if style == 3 then 0.19 else 0.116
		local z = if style == 6 or style == 8 then 0.108 else -0.147
		for i = -1, 1 do
			add(
				"Mèche",
				0.242,
				crest - math.abs(i) * 0.026,
				0.52,
				(i * 0.159 + 0.04) * sweep,
				0.372 + crest * 0.28,
				z + i * 0.042,
				-0.24,
				sweep * 0.18,
				sweep * 0.11,
				0.04 * (i + 1)
			)
		end
	end
end

local function buildHair(head, hair, style, sweep)
	local asymmetric = style == 2 or style == 3 or style == 6
	local direction = if asymmetric then sweep else 1
	local surface = sculpted(
		head,
		"coiffure-" .. style .. "-" .. direction,
		"Coiffure",
		Geometry.HairRings,
		Geometry.HairSegments,
		function(row, angle)
			return Geometry.hair(style, direction, row, angle)
		end,
		hair,
		function(row, angle)
			local t = (row - 1) / (Geometry.HairRings - 1)
			local band = 0.5 + 0.5 * math.cos(angle * (if style == 7 then 13 else 5) * direction - t * 5)
			local shade = 0.79 + t * 0.13 + band * (0.03 + t * 0.045)
			return Color3.new(shade, shade, shade)
		end,
		Enum.Material.Plastic
	)
	local fallback = surface:FindFirstChild("Volume de secours")
	if fallback then
		fallbackHair(head, hair, style, direction, fallback)
	end
	if style == 8 then
		hairOval(head, hair, "Attache", 0.180, 0.170, 0.089, 0.016, 0.309, 0.302, 0.17, 0, -0.14, 0.63)
		hairOval(head, hair, "Chignon", 0.279, 0.235, 0.314, 0.023, 0.319, 0.431, -0.13, 0, -0.14, 0.13)
		hairOval(head, hair, "Mèche nouée", 0.158, 0.127, 0.158, -0.044, 0.349, 0.524, 0.39, 0.18, 0, 0.10)
	end
end
local faces = setmetatable({}, { __mode = "k" })
local faceParts = {
	["Blanc de l’œil"] = "white",
	["Iris"] = "iris",
	["Pupille"] = "pupil",
	["Reflet"] = "glint",
	["Paupière"] = "lid",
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
		elseif part.Name == "Dents" then
			face.teeth = mesh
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
	if face.teeth then
		local opening = math.max(0.001, (pose.mouth - 0.56) * 1.64)
		move(face.teeth, Vector3.new(pose.width * math.min(1, opening), opening, 1), 0, pose.lip * factor * 0.52)
	end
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
		if eye.lid then
			move(eye.lid, neutralScale, 0, (-cover * 0.017 + (pose.eye - 0.95) * 0.012) * factor)
		end
		if eye.glint then
			move(eye.glint, Vector3.new(opening, opening, 1), offsetX, offsetY)
		end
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

function Face.make(model: Model, torso: BasePart, actor, driversOnly: boolean?): BasePart
	local skin, hair = actor.skin, actor.hair
	local warmth = math.clamp((hair.G - 0.34) * 0.96, 0.038, 0.28)
	local hairColor = hair:Lerp(straw, warmth)
	local plan = actor.hairStyle
	local number = if type(plan) == "number" then actor.number or 0 else actor.index or actor.number or 0
	local identity = number
	local playerName = actor.name or ""
	for index = 1, #playerName do
		identity = (identity * 33 + string.byte(playerName, index)) % 65521
	end
	local style = if type(plan) == "number"
			and plan >= 1
			and plan <= 8
			and plan % 1 == 0
		then plan
		else (identity % 8) + 1
	model:SetAttribute("HairStyle", style)
	if not driversOnly then
		oval(model, "Cou", Vector3.new(0.25, 0.483, 0.264), CFrame.new(0, 0.685, 0.017), skin, torso)
	end
	local traits = Geometry.traits(identity)
	local variant = traits.variant
	local stubble = math.floor(identity / 13) % 4 == 0
	local width = 0.67 * traits.width
	local head = oval(
		model,
		"Tête",
		Vector3.new(width, 0.813, 0.678) * faceScale,
		torso.CFrame * CFrame.new(0, 1.02, 0),
		skin
	)
	head.Transparency, head.CastShadow = 1, false
	if driversOnly then
		model:SetAttribute("FaceShape", variant)
		Face.expression(head, "focus")
		return head
	end
	sculpted(
		head,
		"visage-" .. variant .. (if stubble then "-barbe" else ""),
		"Visage sculpté",
		Geometry.Rings,
		Geometry.Segments,
		function(row, angle)
			return Geometry.head(variant, row, angle)
		end,
		skin,
		function(_, angle, point)
			return Geometry.skinTone(point, angle, stubble)
		end
	)
	local sweep = if identity % 2 == 0 then 1 else -1
	buildHair(head, hairColor, style, sweep)

	local eyeTint = sclera:Lerp(skin, 0.13)
	local earTint = skin:Lerp(lipTint, 0.24)
	local iris = irisColors[math.floor(identity / 8) % #irisColors + 1]
	local browTint = hairColor:Lerp(shadow, 0.57)
	local face = { eyes = {}, corners = {}, pose = poses.focus, factor = faceScale, gaze = Vector3.zero }
	local function feature(name, size, x, y, depth, tint, rotation)
		local front = Geometry.front(variant, x, y)
		return piece(head, name, size, Vector3.new(x, y, front + depth - 0.008), tint, rotation)
	end
	for index, side in { -1, 1 } do
		local earX = side * width * 0.484
		local x, y = side * traits.eyeSpacing, traits.eyeHeight
		local rotation = if side == 1 then eyeBasis else eyeBasis:Inverse()
		local tilt = rotation * CFrame.Angles(0, 0, side * (0.03 + (variant % 4) * 0.035))
		piece(
			head,
			"Oreille",
			Vector3.new(0.107, 0.185, 0.116),
			Vector3.new(earX, -0.051, 0.028),
			skin,
			CFrame.Angles(0.08, side * 0.08, -side * 0.20)
		)
		piece(
			head,
			"Conque",
			Vector3.new(0.059, 0.096, 0.026),
			Vector3.new(earX + side * 0.016, -0.047, -0.021),
			earTint,
			CFrame.Angles(0, -side * 0.49, -side * 0.20)
		)
		local eyeWidth = traits.eyeWidth
		local _, white =
			feature("Blanc de l’œil", Vector3.new(eyeWidth, 0.041, 0.026), x, y, -0.008, eyeTint, tilt)
		local _, irisMesh =
			feature("Iris", Vector3.new(0.041, 0.041, 0.018), x - side * 0.004, y, -0.022, iris, tilt)
		local _, pupil =
			feature("Pupille", Vector3.new(0.023, 0.026, 0.012), x - side * 0.006, y, -0.028, shadow, tilt)
		local _, lid = feature(
			"Paupière",
			Vector3.new(eyeWidth * 0.93, 0.013, 0.015),
			x,
			y + 0.021,
			-0.017,
			skin:Lerp(shadow, 0.31),
			tilt
		)
		local _, glint = feature(
			"Reflet",
			Vector3.new(0.010, 0.009, 0.007),
			x - side * 0.009 + 0.006,
			y + 0.007,
			-0.033,
			sclera,
			tilt
		)
		local _, brow = feature(
			"Sourcil",
			Vector3.new(eyeWidth * 1.30, traits.brow, 0.019),
			x + side * 0.009,
			y + 0.061,
			-0.004,
			browTint,
			tilt * CFrame.Angles(0, 0, side * -0.055)
		)
		local _, inner = feature(
			"Tête du sourcil",
			Vector3.new(0.047, traits.brow * 1.02, 0.018),
			x - side * eyeWidth * 0.34,
			y + 0.058,
			-0.006,
			browTint,
			tilt
		)
		face.eyes[index] = {
			white = white,
			iris = irisMesh,
			pupil = pupil,
			glint = glint,
			lid = lid,
			brow = brow,
			innerBrow = inner,
		}
		feature(
			"Narine",
			Vector3.new(0.029, 0.014, 0.009),
			side * (0.036 + (variant % 3) * 0.004),
			-0.109,
			-0.002,
			skin:Lerp(hairShade, 0.47),
			CFrame.Angles(-0.15, side * -0.22, side * 0.20)
		)
	end
	local mouthTint = skin:Lerp(shadow, 0.61):Lerp(lipTint, 0.17)
	local mouthY, mouthWidth = traits.mouthY, traits.mouthWidth
	local _, mouth =
		feature("Ligne de bouche", Vector3.new(mouthWidth, 0.039, 0.020), 0, mouthY, -0.006, mouthTint)
	local _, lowerLip = feature(
		"Lèvre inférieure",
		Vector3.new(mouthWidth * 0.81, 0.016, 0.025),
		0,
		mouthY - 0.024,
		-0.005,
		skin:Lerp(lipTint, 0.31)
	)
	local _, teeth =
		feature("Dents", Vector3.new(mouthWidth * 0.73, 0.010, 0.009), 0, mouthY + 0.004, -0.017, sclera)
	face.mouth, face.lowerLip, face.teeth = mouth, lowerLip, teeth
	for index, side in { -1, 1 } do
		local _, corner = feature(
			"Commissure",
			Vector3.new(0.043, 0.014, 0.011),
			side * mouthWidth * 0.42,
			mouthY - 0.001,
			-0.002,
			mouthTint,
			CFrame.Angles(0, -side * 0.22, side * 0.18)
		)
		face.corners[index] = corner
	end
	model:SetAttribute("FaceShape", variant)
	morph(face)
	eyes(face, 0)
	head:SetAttribute("FaceSeed", identity)
	Face.expression(head, "focus")
	return head
end

return table.freeze(Face)
