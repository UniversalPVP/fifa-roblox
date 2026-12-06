local Mesh = require(script.Parent.CharacterMesh)

local Kit = {}
local INK = Color3.fromRGB(20, 34, 41)
local WHITE = Color3.fromRGB(242, 245, 234)
local FABRIC, SKIN = Enum.Material.Plastic, Enum.Material.SmoothPlastic
local LEATHER, RUBBER = Enum.Material.Leather, Enum.Material.Rubber

local function weld(driver, part)
	part.Anchored, part.Massless = false, true
	local link = Instance.new("WeldConstraint")
	link.Part0, link.Part1, link.Parent = driver, part, part
end

local function tint(part, role)
	if role then
		part:SetAttribute("KitTint", role)
		local fallback = part:FindFirstChild("Volume de secours")
		if fallback then
			fallback:SetAttribute("KitTint", role)
		end
	end
	return part
end

local function mark(model, driver, name, size, offset, color, material, role)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Color = name, size, driver.CFrame * offset, color
	part.Material = material
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = model
	weld(driver, part)
	return tint(part, role)
end

local function outline(angle, exponent)
	local x, z = math.cos(angle), math.sin(angle)
	return math.sign(x) * math.abs(x) ^ exponent, math.sign(z) * math.abs(z) ^ exponent
end

local function band(model, driver, key, label, rows, width, material, color, role, shade, exponent, offset)
	local bottom, top = rows[1][1], rows[#rows][1]
	local middle = (top + bottom) * 0.5
	local radiusX, radiusZ = 0, 0
	for _, row in rows do
		radiusX, radiusZ = math.max(radiusX, row[2]), math.max(radiusZ, row[3])
	end
	local size = Vector3.new(2 * radiusX * width, top - bottom, 2 * radiusZ)
	local shape = Mesh.create(
		key,
		model,
		label,
		size,
		driver.CFrame * CFrame.new(0, middle, offset or 0),
		color,
		material,
		function(mesh)
			Mesh.surface(mesh, #rows, 24, function(index, angle)
				local row = rows[index]
				local x, z = outline(angle, row[4] or exponent or 0.84)
				return Vector3.new(row[2] * x, row[1] - middle, row[3] * z)
			end, shade, nil, material == FABRIC)
		end,
		Enum.PartType.Ball,
		material == FABRIC
	)
	weld(driver, shape)
	return tint(shape, role)
end

local torso = {
	{ -0.62, 0.418, 0.232 },
	{ -0.58, 0.441, 0.255 },
	{ -0.48, 0.431, 0.246 },
	{ -0.32, 0.405, 0.225 },
	{ -0.18, 0.428, 0.243 },
	{ -0.02, 0.473, 0.263 },
	{ 0.15, 0.517, 0.282 },
	{ 0.30, 0.580, 0.291 },
	{ 0.40, 0.602, 0.266 },
	{ 0.47, 0.528, 0.225 },
	{ 0.52, 0.305, 0.166 },
	{ 0.55, 0.177, 0.155 },
}

function Kit.chestFrame(breadth: number, x: number, y: number): CFrame
	local index = 2
	while index < #torso and y > torso[index][1] do
		index += 1
	end
	local lower, upper = torso[index - 1], torso[index]
	local alpha = math.clamp((y - lower[1]) / (upper[1] - lower[1]), 0, 1)
	local xRadius, zRadius =
		(lower[2] + (upper[2] - lower[2]) * alpha) * breadth, lower[3] + (upper[3] - lower[3]) * alpha
	local u = math.clamp(x / xRadius, -0.94, 0.94)
	local front = (1 - math.abs(u) ^ (2 / 0.69)) ^ (0.69 * 0.5)
	return CFrame.new(x, y, -zRadius * front) * CFrame.Angles(0, -u * math.abs(u) * 0.86, 0)
end

local function weave(pattern)
	return function(index, angle, column)
		local x, z = outline(angle, 1)
		local y = torso[index][1]
		local value = if math.abs(x) > 0.86 then 0.61 else 0.96
		if z < -0.06 then
			local stroke = if pattern == 1
				then math.abs(y - (0.12 - 0.38 * math.abs(x)))
				elseif pattern == 2 then math.abs(y - 0.34 * x - 0.05)
				elseif pattern == 3 then math.abs(y + 0.12)
				else math.abs(math.abs(x) - 0.46)
			if stroke < 0.155 then
				value *= 0.68
			elseif stroke < 0.245 then
				value *= 0.87
			end
		end
		if index >= 9 then
			value *= 0.86
		end
		value *= if (index + column) % 4 == 0 then 0.965 else 1
		return Color3.new(value, value, value)
	end
end

local figures = {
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

local function shirtNumber(model, driver, breadth, number, color, back)
	local text = tostring(number)
	local size = if back then 1.48 else 0.75
	for digit = 1, #text do
		local mask = figures[tonumber(text:sub(digit, digit))]
		if not mask then
			continue
		end
		local x0 = (digit - (#text + 1) * 0.5) * 0.19
		local name = if back then "Numéro dos" else "Numéro poitrine"
		local function stroke(x, y, w, h, tilt)
			local tangent = Kit.chestFrame(breadth, (x0 + x + y * 0.14) * size, -0.045 + y * size)
			if back then
				tangent = CFrame.Angles(0, math.pi, 0) * tangent
			end
			mark(
				model,
				driver,
				name,
				Vector3.new(w * size, h * size, 0.008),
				tangent * CFrame.new(0, 0, -0.005) * CFrame.Angles(0, 0, tilt),
				color,
				FABRIC,
				"accent"
			)
		end
		if text:sub(digit, digit) == "1" then
			stroke(0.018, 0.005, 0.033, 0.268, -0.14)
			stroke(-0.020, 0.111, 0.092, 0.023, 0.48)
			stroke(0.011, -0.128, 0.102, 0.021, 0)
			continue
		end
		for _, line in { { 1, 0.139 }, { 64, 0 }, { 8, -0.139 } } do
			if bit32.btest(mask, line[1]) then
				stroke(0, line[2], 0.130, 0.027, 0)
			end
		end
		for _, line in { { 32, -0.063, 0.069 }, { 16, -0.063, -0.069 }, { 2, 0.063, 0.069 }, { 4, 0.063, -0.069 } } do
			if bit32.btest(mask, line[1]) then
				stroke(line[2], line[3], 0.032, 0.144, -0.14)
			end
		end
	end
end

function Kit.torso(model, driver, actor, shorts, breadth)
	local shirt, trim = actor.color, actor.accent
	local pattern = if actor.official then 3 elseif actor.keeper then 1 else actor.clubIndex or 1
	band(
		model,
		driver,
		"jersey/" .. pattern,
		"Maillot sculpté",
		torso,
		breadth,
		FABRIC,
		shirt,
		"shirt",
		weave(pattern),
		0.69
	)
	band(model, driver, "waistband", "Taille et bassin", {
		{ -0.86, 0.347, 0.201 },
		{ -0.82, 0.397, 0.249 },
		{ -0.70, 0.447, 0.273 },
		{ -0.62, 0.445, 0.261 },
		{ -0.56, 0.425, 0.247 },
	}, breadth, FABRIC, shorts, "shorts", nil, 0.77)
	band(model, driver, "neckBand", "Col tricoté", {
		{ 0.493, 0.197, 0.157 },
		{ 0.51, 0.207, 0.163 },
		{ 0.548, 0.197, 0.157 },
	}, 1, FABRIC, trim, "accent", nil, 0.86, -0.016)
	if actor.official then
		return
	end
	local function badge(label, x, y, w, h, angle, color, role)
		mark(
			model,
			driver,
			label,
			Vector3.new(w, h, 0.012),
			Kit.chestFrame(breadth, x, y) * CFrame.new(0, 0, -0.008) * CFrame.Angles(0, 0, angle),
			color,
			FABRIC,
			role
		)
	end
	badge("Écusson tissé", 0.28, 0.267, 0.125, 0.125, math.pi * 0.25, trim, "accent")
	badge("Fil de l’écusson", 0.28, 0.267, 0.052, 0.052, math.pi * 0.25, shirt:Lerp(INK, 0.46), "panel")
	badge("Galon haut", -0.274, 0.278, 0.124, 0.021, 0.28, trim, "accent")
	badge("Galon bas", -0.282, 0.245, 0.083, 0.015, 0.28, trim, "accent")
	shirtNumber(model, driver, breadth, actor.number, trim, false)
	shirtNumber(model, driver, breadth, actor.number, trim, true)
end

local function palm(model, hand, side, keeper, skin, trim)
	local sculpt = Mesh.create(
		(if keeper then "glove/" else "hand/") .. side,
		model,
		if keeper then "Gant de gardien sculpté" else "Main sculptée",
		if keeper then Vector3.new(0.255, 0.321, 0.164) else Vector3.new(0.226, 0.303, 0.138),
		hand.CFrame,
		if keeper then trim else skin,
		if keeper then LEATHER else SKIN,
		function(mesh)
			local profile = {
				{ -0.115, 0.066, 0.034 },
				{ -0.086, 0.083, 0.048 },
				{ -0.027, 0.086, 0.065 },
				{ 0.042, 0.071, 0.062 },
				{ 0.111, 0.058, 0.055 },
				{ 0.137, 0.052, 0.046 },
			}
			local function material(_, angle)
				local value = if math.sin(angle) < -0.16 and keeper then 0.64 else 1
				return Color3.new(value, value, value)
			end
			Mesh.surface(mesh, #profile, 16, function(index, angle)
				local row = profile[index]
				local x, z = outline(angle, 0.68)
				return Vector3.new(row[2] * x, row[1], row[3] * z)
			end, material)
			for index = 1, 4 do
				local x = (index - 2.5) * 0.037
				local length = ({ 0.146, 0.165, 0.157, 0.134 })[index]
				local bumps = { 0.30, 0.86, 1, 0.92 }
				Mesh.surface(mesh, 4, 8, function(row, angle)
					local ratio = (row - 1) / 3
					return Vector3.new(
						x * (1.025 - ratio * 0.05) + math.cos(angle) * 0.0195 * bumps[row],
						-length + (length - 0.064) * ratio,
						-0.014 * (1 - ratio) + math.sin(angle) * 0.027 * bumps[row]
					)
				end, material)
			end
			local thumb = {
				{ -0.086, 0.091, 0.010 },
				{ -0.071, 0.099, 0.029 },
				{ -0.036, 0.089, 0.035 },
				{ 0.020, 0.056, 0.039 },
			}
			Mesh.surface(mesh, #thumb, 10, function(index, angle)
				local row = thumb[index]
				return Vector3.new(
					-side * row[2] + math.cos(angle) * row[3],
					row[1],
					-0.019 + math.sin(angle) * row[3]
				)
			end, material)
		end
	)
	weld(hand, sculpt)
	if keeper then
		tint(sculpt, "accent")
	end
end

function Kit.arm(model, arm, forearm, hand, actor, side, breadth, seed)
	local shirt, skin, trim = actor.color, actor.skin, actor.accent
	local keeper = actor.keeper
	local flesh, material, role =
		if keeper then shirt else skin, if keeper then FABRIC else SKIN, if keeper then "shirt" else nil
	if not keeper then
		band(model, arm, "bicep", "Biceps", {
			{ -0.33, 0.076, 0.081 },
			{ -0.266, 0.101, 0.109 },
			{ -0.16, 0.119, 0.134 },
			{ 0.055, 0.129, 0.135 },
		}, breadth, SKIN, skin)
	end
	local sleeveEnd = if keeper then -0.271 else -0.076
	band(
		model,
		arm,
		(if keeper then "sleeve/long/" else "sleeve/short/") .. side,
		"Manche sculptée",
		{
			{ sleeveEnd, 0.146, 0.140 },
			{ sleeveEnd + 0.023, 0.152, 0.153 },
			{ 0.095, 0.173, 0.177 },
			{ 0.225, 0.181, 0.177 },
			{ 0.284, 0.157, 0.151 },
			{ 0.343, 0.091, 0.100 },
		},
		breadth,
		FABRIC,
		shirt,
		"shirt",
		function(index, angle)
			local amount = if index < 3 or math.cos(angle) * side > 0.63 then 0.76 else 0.98
			return Color3.new(amount, amount, amount)
		end
	)
	if not keeper then
		band(model, arm, "sleeve/trim", "Ourlet renforcé", {
			{ -0.087, 0.147, 0.145 },
			{ -0.072, 0.152, 0.149 },
			{ -0.054, 0.151, 0.148 },
		}, breadth, FABRIC, trim, "accent")
	end
	band(model, forearm, if keeper then "arm/glove" else "arm/skin", "Avant-bras anatomique", {
		{ -0.289, 0.064, 0.070 },
		{ -0.187, 0.068, 0.079 },
		{ -0.076, 0.089, 0.097 },
		{ 0.075, 0.109, 0.121 },
		{ 0.214, 0.104, 0.112 },
		{ 0.283, 0.082, 0.094 },
	}, breadth, material, flesh, role)
	if keeper or (seed % 5 == 0 and side > 0 and not actor.official) then
		band(model, forearm, "wristBand", if keeper then "Sangle du gant" else "Bande de poignet", {
			{ -0.245, 0.091, 0.092 },
			{ -0.233, 0.101, 0.099 },
			{ -0.169, 0.105, 0.101 },
			{ -0.155, 0.098, 0.096 },
		}, 1, FABRIC, if keeper then INK else trim, if keeper then nil else "accent")
	end
	palm(model, hand, side, keeper, skin, trim)
	if keeper then
		mark(
			model,
			hand,
			"Renfort du gant",
			Vector3.new(0.177, 0.093, 0.031),
			CFrame.new(0, -0.066, 0.053),
			INK,
			RUBBER
		)
	end
end

local shoe = {
	{ -0.317, 0.085, 0.037, -0.045 },
	{ -0.281, 0.130, 0.061, -0.023 },
	{ -0.208, 0.148, 0.070, -0.021 },
	{ -0.100, 0.141, 0.089, -0.008 },
	{ 0.024, 0.115, 0.111, 0.009 },
	{ 0.129, 0.117, 0.106, 0.011 },
	{ 0.235, 0.106, 0.099, 0.018 },
	{ 0.276, 0.081, 0.084, 0.014 },
}

local function bootShell(model, boot, color)
	local shape = Mesh.create(
		"boot",
		model,
		"Crampon profilé",
		Vector3.new(0.296, 0.227, 0.593),
		boot.CFrame * CFrame.new(0, 0.003, -0.020),
		color,
		LEATHER,
		function(mesh)
			Mesh.surface(mesh, #shoe, 20, function(index, angle)
				local row = shoe[index]
				local across, rise = outline(-angle, 0.74)
				return Vector3.new(row[2] * across, math.max(-0.102, row[4] + row[3] * rise), row[1])
			end, function(index, angle)
				local side = math.abs(math.cos(angle))
				local shade = if math.sin(angle) > 0.45
					then 0.51
					elseif side > 0.85 and index >= 3 and index <= 6 then 0.71
					else 0.98
				return Color3.new(shade, shade, shade)
			end)
		end
	)
	weld(boot, shape)
end

function Kit.leg(model, thigh, shin, boot, actor, shorts, side, breadth, seed)
	local shirt, skin, trim = actor.color, actor.skin, actor.accent
	band(model, thigh, "thigh", "Cuisse et genou", {
		{ -0.490, 0.084, 0.091 },
		{ -0.437, 0.112, 0.126 },
		{ -0.323, 0.124, 0.140 },
		{ -0.18, 0.149, 0.154 },
		{ 0.105, 0.164, 0.178 },
	}, breadth, SKIN, skin)
	band(
		model,
		thigh,
		"shortLeg/" .. side,
		"Short à empiècements",
		{
			{ -0.16, 0.165, 0.171 },
			{ -0.14, 0.185, 0.200 },
			{ -0.080, 0.194, 0.202 },
			{ 0.043, 0.207, 0.220 },
			{ 0.225, 0.222, 0.229 },
			{ 0.371, 0.211, 0.232 },
			{ 0.493, 0.156, 0.175 },
		},
		breadth,
		FABRIC,
		shorts,
		"shorts",
		function(index, angle)
			local shade = if index == 2 or math.cos(angle) * side > 0.62 then 0.73 else 0.97
			return Color3.new(shade, shade, shade)
		end,
		0.76
	)
	mark(
		model,
		thigh,
		"Galon extérieur du short",
		Vector3.new(0.022, 0.223, 0.047),
		CFrame.new(side * 0.192 * breadth, -0.015, -0.079) * CFrame.Angles(0.08, side * -0.27, side * -0.12),
		trim,
		FABRIC,
		"accent"
	)
	band(model, shin, "ankle", "Zone du genou", {
		{ 0.193, 0.101, 0.108 },
		{ 0.290, 0.114, 0.127 },
		{ 0.405, 0.117, 0.114 },
		{ 0.501, 0.104, 0.105 },
		{ 0.549, 0.078, 0.086 },
	}, breadth, SKIN, skin)
	band(
		model,
		shin,
		"sock",
		"Chaussette côtelée",
		{
			{ -0.539, 0.073, 0.078 },
			{ -0.477, 0.087, 0.095 },
			{ -0.335, 0.089, 0.101 },
			{ -0.207, 0.114, 0.116 },
			{ -0.075, 0.133, 0.143 },
			{ 0.053, 0.143, 0.144 },
			{ 0.189, 0.124, 0.127 },
			{ 0.242, 0.119, 0.122 },
			{ 0.277, 0.115, 0.114 },
		},
		breadth,
		FABRIC,
		shirt,
		"shirt",
		function(index, _angle, column)
			local amount = (if column % 2 == 0 then 0.88 else 0.99) * (if index < 3 then 0.77 else 1)
			return Color3.new(amount, amount, amount)
		end
	)
	band(model, shin, "sockBand", "Galon de chaussette", {
		{ 0.192, 0.124, 0.127 },
		{ 0.210, 0.127, 0.130 },
		{ 0.233, 0.123, 0.124 },
	}, breadth, FABRIC, trim, "accent")
	local finish = (seed % 4)
	local upper = if finish == 0 then WHITE:Lerp(trim, 0.22) elseif finish == 1 then INK:Lerp(trim, 0.36) else INK
	local studs = if finish == 3 then WHITE else trim
	bootShell(model, boot, upper)
	mark(
		model,
		boot,
		"Plaque de semelle",
		Vector3.new(0.235, 0.027, 0.51),
		CFrame.new(0, -0.095, 0.003),
		INK,
		RUBBER
	)
	for _, z in { -0.217, -0.089, 0.165 } do
		for _, lateral in { -1, 1 } do
			local lug = mark(
				model,
				boot,
				"Crampon moulé",
				Vector3.new(0.039, 0.025, 0.052),
				CFrame.new(lateral * 0.082, -0.120, z),
				studs,
				RUBBER
			)
			lug.Shape = Enum.PartType.Ball
		end
	end
	for index = 1, 3 do
		mark(
			model,
			boot,
			"Lacet tissé",
			Vector3.new(0.121 - 0.009 * index, 0.010, 0.022),
			CFrame.new(0, 0.097 - index * 0.011, -0.026 - index * 0.043) * CFrame.Angles(0, -0.12 * side, 0),
			WHITE:Lerp(upper, 0.34),
			FABRIC
		)
	end
end

return table.freeze(Kit)
