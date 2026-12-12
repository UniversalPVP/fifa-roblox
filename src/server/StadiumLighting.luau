local Lighting = game:GetService("Lighting")

local StadiumLighting = {}

local METAL = Enum.Material.Metal
local NEON = Enum.Material.Neon
local FRAME = Color3.fromRGB(57, 78, 93)
local HOUSING = Color3.fromRGB(33, 50, 64)
local COOL_WHITE = Color3.fromRGB(221, 240, 255)
local WARM_WHITE = Color3.fromRGB(255, 246, 221)
local MAST_HEIGHT = 49

local function spot(part, name, color, range, angle, brightness)
	local light = Instance.new("SpotLight")
	light.Name = name
	light.Face = Enum.NormalId.Front
	light.Color = color
	light.Range = range
	light.Angle = angle
	light.Brightness = brightness
	light.Parent = part
end

local function tower(parent, field, x, z, block, beam)
	local xSide, zSide = math.sign(x), math.sign(z)
	local ground = Vector3.new(x, 0, z)
	local target = Vector3.new(xSide * field.HalfLength * 0.66, 0, zSide * field.HalfWidth * 0.42)
	local cf = CFrame.lookAt(ground, target)
	local bankPosition = cf:PointToWorldSpace(Vector3.new(0, MAST_HEIGHT + 0.1, -0.75))
	local bank = CFrame.lookAt(bankPosition, target)
	local fixture = Instance.new("Folder")
	fixture.Name = "Pylône d’angle"
	fixture.Parent = parent

	block(
		fixture,
		"Embase",
		Vector3.new(6.6, 1.1, 3.8),
		cf * CFrame.new(0, 0.15, 0),
		FRAME,
		Enum.Material.Concrete
	)
	for _, side in { -1, 1 } do
		local base = cf:PointToWorldSpace(Vector3.new(side * 2.45, 0.42, 0))
		local head = cf:PointToWorldSpace(Vector3.new(side * 1.35, MAST_HEIGHT, 0))
		beam(fixture, "Montant porteur", base, head, 0.68, FRAME, METAL, 0.96).CastShadow = true
	end
	for index = 0, 5 do
		local direction = if index % 2 == 0 then -1 else 1
		local low = index * 7.6 + 1.8
		local high = low + 7.6
		local a = cf:PointToWorldSpace(Vector3.new(direction * math.lerp(2.45, 1.35, low / MAST_HEIGHT), low, 0))
		local b =
			cf:PointToWorldSpace(Vector3.new(-direction * math.lerp(2.45, 1.35, high / MAST_HEIGHT), high, 0))
		beam(fixture, "Renfort de pylône", a, b, 0.3, FRAME, METAL)
	end

	block(
		fixture,
		"Passerelle technique",
		Vector3.new(10.3, 0.34, 3.0),
		cf * CFrame.new(0, MAST_HEIGHT - 2.8, 0),
		HOUSING,
		METAL
	)
	block(fixture, "Châssis de projecteurs", Vector3.new(9.8, 3.68, 0.71), bank, HOUSING, METAL)
	for row = -1, 1 do
		for column = -2, 2 do
			local offset = CFrame.new(column * 1.70, row * 1.03, -0.42)
			local lensColor = if column % 2 == 0 then COOL_WHITE else WARM_WHITE
			block(fixture, "Optique de projecteur", Vector3.new(1.40, 0.78, 0.22), bank * offset, FRAME, METAL)
			block(
				fixture,
				"Lentille LED",
				Vector3.new(1.18, 0.59, 0.06),
				bank * offset * CFrame.new(0, 0, -0.135),
				lensColor,
				NEON
			)
		end
	end
	local emitter =
		block(fixture, "Émetteur d’angle", Vector3.one * 0.18, bank * CFrame.new(0, 0, -0.68), COOL_WHITE)
	emitter.Transparency = 1
	spot(emitter, "Faisceau d’angle", COOL_WHITE, 118, 93, 1.92)
end

function StadiumLighting.install(venue, field, block, beam)
	local illuminators = Instance.new("Folder")
	illuminators.Name = "Projecteurs"
	illuminators.Parent = venue
	for _, side in { -1, 1 } do
		tower(illuminators, field, side * (field.HalfLength + 22), -field.HalfWidth - 28, block, beam)
		tower(illuminators, field, side * (field.HalfLength + 22), field.HalfWidth + 28, block, beam)
	end

	-- Broad pools overlap toward the centre because the corner fixtures only reach the ends.
	for _, side in { -1, 1 } do
		local origin = Vector3.new(0, 27, side * field.HalfWidth * 0.67)
		local target = Vector3.new(0, 0, side * field.HalfWidth * 0.25)
		local color = if side == -1 then COOL_WHITE else WARM_WHITE
		local emitter =
			block(illuminators, "Émetteur de terrain", Vector3.one * 0.18, CFrame.lookAt(origin, target), color)
		emitter.Transparency = 1
		spot(emitter, "Éclairage de terrain", color, 86, 116, 0.84)
	end
end

function StadiumLighting.apply()
	Lighting.ClockTime = 15.95
	Lighting.Brightness = 2.3
	Lighting.ExposureCompensation = 0.13
	Lighting.Ambient = Color3.fromRGB(133, 139, 151)
	Lighting.OutdoorAmbient = Color3.fromRGB(164, 170, 179)
	Lighting.EnvironmentDiffuseScale = 0.27
	Lighting.EnvironmentSpecularScale = 0.31
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35

	local atmosphere = Lighting:FindFirstChild("PleinAxeStadiumAtmosphere") or Instance.new("Atmosphere")
	atmosphere.Name = "PleinAxeStadiumAtmosphere"
	atmosphere.Color = Color3.fromRGB(180, 203, 233)
	atmosphere.Decay = Color3.fromRGB(181, 154, 174)
	atmosphere.Density, atmosphere.Offset, atmosphere.Haze, atmosphere.Glare = 0.285, 0.09, 1.62, 0.16
	atmosphere:SetAttribute("StadiumEffect", true)
	atmosphere.Parent = Lighting

	local grade = Lighting:FindFirstChild("PleinAxeGrade") or Instance.new("ColorCorrectionEffect")
	grade.Name = "PleinAxeGrade"
	grade.Saturation, grade.Contrast = 0.035, 0.036
	grade.TintColor = Color3.fromRGB(248, 252, 255)
	grade:SetAttribute("StadiumEffect", true)
	grade.Parent = Lighting

	local bloom = Lighting:FindFirstChild("PleinAxeStadiumBloom") or Instance.new("BloomEffect")
	bloom.Name = "PleinAxeStadiumBloom"
	bloom.Intensity, bloom.Threshold, bloom.Size = 0.085, 1.62, 14
	bloom:SetAttribute("StadiumEffect", true)
	bloom.Parent = Lighting
end

return StadiumLighting
