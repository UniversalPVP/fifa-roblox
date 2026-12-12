local Geometry = {}

-- Cross-sections from the chin to the crown. Each section carries separate
-- dimensions for the brow and the back of the skull.
local skull = {
	{ -0.407, 0.026, 0.061, 0.037, -0.193 },
	{ -0.386, 0.119, 0.135, 0.113, -0.132 },
	{ -0.344, 0.188, 0.228, 0.163, -0.057 },
	{ -0.286, 0.237, 0.277, 0.229, -0.017 },
	{ -0.215, 0.271, 0.303, 0.276, 0.000 },
	{ -0.139, 0.299, 0.309, 0.307, 0.002 },
	{ -0.062, 0.330, 0.320, 0.329, 0.006 },
	{ 0.022, 0.335, 0.311, 0.339, 0.014 },
	{ 0.100, 0.331, 0.334, 0.339, 0.013 },
	{ 0.173, 0.325, 0.313, 0.336, 0.018 },
	{ 0.249, 0.310, 0.275, 0.322, 0.029 },
	{ 0.312, 0.279, 0.236, 0.287, 0.034 },
	{ 0.363, 0.216, 0.170, 0.228, 0.038 },
	{ 0.397, 0.151, 0.110, 0.149, 0.041 },
	{ 0.421, 0.060, 0.049, 0.066, 0.044 },
	{ 0.426, 0.009, 0.007, 0.009, 0.045 },
}

local shapes = {
	-- Width, jaw width, cheeks, nose projection, nose breadth, midface length.
	{ 0.98, 0.95, 1.03, 1.05, 0.88, 1.03 },
	{ 1.00, 1.063, 1.01, 1.01, 1.13, 0.94 },
	{ 0.97, 1.04, 0.95, 1.11, 0.88, 1.06 },
	{ 1.02, 0.96, 1.14, 0.91, 1.19, 0.99 },
	{ 1.028, 1.067, 0.96, 1.02, 1.00, 0.98 },
	{ 0.97, 0.89, 1.08, 1.13, 0.96, 1.01 },
}

Geometry.Segments = 52
Geometry.Rings = (#skull - 1) * 2 + 1
Geometry.HairRings = 15
Geometry.HairSegments = 44

local function falloff(distance: number): number
	return math.exp(-distance * distance)
end

local function signedPower(v: number, power: number): number
	return math.sign(v) * math.abs(v) ^ power
end

local function section(y: number)
	local first, second = skull[1], skull[#skull]
	for index = 2, #skull do
		if skull[index][1] >= y then
			first, second = skull[index - 1], skull[index]
			break
		end
	end
	local t = math.clamp((y - first[1]) / (second[1] - first[1]), 0, 1)
	return first[2] + (second[2] - first[2]) * t,
		first[3] + (second[3] - first[3]) * t,
		first[4] + (second[4] - first[4]) * t,
		first[5] + (second[5] - first[5]) * t
end

local function base(variant: number, y: number)
	local shape = shapes[variant]
	local width, brow, rear, center = section(y)
	local jaw = math.clamp((-y - 0.128) * 5.2, 0, 1)
	local cheek = falloff((y + 0.092) / 0.15)
	width *= shape[1] * (1 + jaw * (shape[2] - 1) + cheek * (shape[3] - 1) * 0.59)
	return width, brow, rear, center
end

local function featureDepth(variant: number, x: number, y: number)
	local shape = shapes[variant]
	local side = math.abs(x)
	local nose = falloff(x / (0.067 * shape[5]))
		* (0.038 * falloff((y - 0.009) / 0.103) + 0.057 * falloff((y + 0.076) / 0.047))
		* shape[4]
	local cheeks = falloff((side - 0.228) / 0.089) * falloff((y + 0.078) / 0.063) * 0.012 * shape[3]
	local socket = falloff((side - 0.146) / 0.079) * falloff((y - 0.040) / 0.054) * 0.013
	local mouth = falloff(x / 0.137) * falloff((y + 0.208 * shape[6]) / 0.058) * 0.019
	local ala = falloff((side - 0.051) / 0.026) * falloff((y + 0.096) / 0.027) * 0.022
	local brow = falloff((side - 0.142) / 0.103) * falloff((y - 0.097) / 0.048) * 0.014
	local lips = falloff(x / 0.098) * falloff((y + 0.204 * shape[6]) / 0.017) * 0.012
	local chin = falloff(x / 0.105) * falloff((y + 0.323) / 0.042) * 0.014
	return nose + cheeks + mouth + ala + brow + lips + chin - socket
end

function Geometry.front(variant: number, x: number, y: number): number
	local width, brow, _, center = base(variant, y)
	local sin = math.clamp(math.abs(x) / width, 0, 1) ^ (1 / 0.79)
	local cos = math.sqrt(math.max(0, 1 - sin * sin))
	return center - brow * cos ^ 0.64 - featureDepth(variant, x, y)
end

local function point(variant: number, y: number, angle: number, sculpt: boolean): Vector3
	local width, brow, rear, center = base(variant, y)
	local sin, cos = math.sin(angle), math.cos(angle)
	local x = width * signedPower(sin, 0.79)
	local z = center - (if cos >= 0 then brow else rear) * signedPower(cos, if cos >= 0 then 0.64 else 0.88)
	if sculpt and cos > 0 then
		z -= featureDepth(variant, x, y)
	end
	return Vector3.new(x, y, z)
end

function Geometry.head(variant: number, ring: number, angle: number): Vector3
	local sectionIndex = 1 + math.floor((ring - 1) / 2)
	local y = skull[sectionIndex][1]
	if ring % 2 == 0 then
		y = (y + skull[sectionIndex + 1][1]) * 0.5
	end
	return point(variant, y, angle - 0.51 * math.sin(angle), true)
end

function Geometry.skinTone(position: Vector3, angle: number, stubble: boolean): Color3
	local x, y = math.abs(position.X), position.Y
	local front = math.max(0, math.cos(angle - 0.51 * math.sin(angle))) ^ 0.62
	local eyeShade = falloff((x - 0.135) / 0.079) * falloff((y - 0.036) / 0.043)
	local cheekWarmth = falloff((x - 0.235) / 0.064) * falloff((y + 0.102) / 0.072)
	local noseShade = falloff(x / 0.086) * falloff((y + 0.114) / 0.034)
	local temple = falloff((x - 0.296) / 0.058) * falloff((y - 0.087) / 0.156)
	local beard = 0
	if stubble then
		local jaw = math.clamp((-0.232 - y + 1.18 * x * x) * 12, 0, 1)
		local sideburn = math.clamp((x - 0.244) * 13, 0, 1) * math.clamp((0.078 - y) * 8, 0, 1)
		local moustache = falloff((y + 0.178) / 0.028) * falloff(x / 0.102)
		beard = (math.max(jaw, sideburn) * 0.30 + moustache * 0.17) * (0.94 + 0.05 * math.sin(163 * x + y * 71))
	end
	local chinTint = math.clamp((-y - 0.14 + x * 0.22) * 3.1, 0, 1) * 0.18
	local shade = 0.97 - chinTint - (eyeShade * 0.16 + noseShade * 0.22 + temple * 0.14) * front - beard
	return Color3.new(shade, shade - 0.097 * cheekWarmth * front, shade - 0.116 * cheekWarmth * front)
end

local hairline = {
	{ 0.240, -0.047, 0.009 },
	{ 0.217, -0.105, 0.059 },
	{ 0.232, -0.104, 0.087 },
	{ 0.211, -0.108, 0.104 },
	{ 0.204, -0.026, 0.068 },
	{ 0.242, -0.150, 0.047 },
	{ 0.232, -0.194, 0.031 },
	{ 0.239, -0.152, 0.024 },
}

function Geometry.hair(style: number, sweep: number, ring: number, angle: number): Vector3
	local design = hairline[style]
	local front = (math.cos(angle) + 1) * 0.5
	local r = (ring - 1) / (Geometry.HairRings - 1)
	local profile = (1 - r) ^ 1.29
	local crown = math.sin(r * math.pi) ^ 0.86
	local fall = math.sin(angle * 2.0) * sweep * front
	local edge = design[2] + (design[1] - design[2]) * front ^ 1.4
	if style == 2 or style == 3 or style == 6 then
		edge += fall * (if style == 3 then 0.045 else 0.032)
	elseif style == 4 then
		edge += math.cos(angle * 10 + 0.4) * front * 0.021
	elseif style == 5 then
		edge -= 0.032 * (1 - front) * math.abs(math.sin(angle))
	end
	local temple = falloff((math.abs(math.sin(angle)) - 0.86) / 0.13) * front
	edge -= 0.046 * temple + 0.083 * (1 - front) ^ 2
	edge += 0.085 * falloff(math.cos(angle) / 0.265) - 0.068 * falloff((math.cos(angle) - 0.35) / 0.122)
	edge += 0.008 * math.cos(9 * angle) + 0.004 * math.sin(13 * angle)
	local y = 0.426 - (0.426 - edge) * profile
	local cranial = point(2, y, angle, false)
	local waves = 0.0
	local scallop = 0.0
	local swept = angle * sweep - r * 1.8
	if style == 2 then
		waves = crown * (0.034 + 0.019 * math.cos(swept * 6))
		-- An inset parting between the two swept masses.
		waves -= crown * 0.024 * falloff((math.sin(angle - sweep * 0.49) + 0.12) / 0.10)
	elseif style == 3 then
		waves = crown * front ^ 2 * (0.062 + 0.026 * math.cos(swept * 5))
	elseif style == 4 then
		scallop = (0.5 + 0.5 * math.sin(angle * 11 + r * 15)) * (0.5 + 0.5 * math.cos(angle * 7 - r * 16))
		waves = crown * (0.043 * scallop - 0.006)
	elseif style == 5 then
		waves = crown * 0.011 * math.cos(angle * 8 + r * 4)
	elseif style == 6 then
		waves = crown * (0.018 + 0.012 * math.cos(swept * 9))
	elseif style == 7 then
		local ridge = math.abs(math.cos(cranial.X * 43)) ^ 7
		waves = crown * (0.004 + ridge * (0.014 + 0.007 * math.cos(r * 36 + angle * 9)))
	elseif style == 8 then
		waves = crown * (0.014 + 0.009 * math.cos(swept * 6))
	end
	local rim = (0.018 + 0.012 * crown + waves + scallop * 0.013) * (1 - r ^ 7)
	local lift = 0.008 + design[3] * (r ^ 0.85) + waves
	return Vector3.new(cranial.X + math.sin(angle) * rim, y + lift, cranial.Z - math.cos(angle) * rim)
end

function Geometry.traits(identity: number)
	local variant = (identity % #shapes) + 1
	local shape = shapes[variant]
	return {
		variant = variant,
		width = shape[1],
		jaw = shape[2],
		eyeSpacing = 0.127 + (shape[1] - 1) * 0.36 + ((math.floor(identity / 19) % 5) - 2) * 0.005,
		eyeHeight = 0.032 + ((math.floor(identity / 29) % 5) - 2) * 0.006,
		eyeWidth = 0.104 + ((math.floor(identity / 11) % 6) - 2) * 0.004,
		brow = 0.015 + (math.floor(identity / 47) % 6) * 0.0019,
		mouthY = -0.226 * shape[6],
		mouthWidth = 0.181 + ((math.floor(identity / 43) % 7) - 3) * 0.007,
	}
end

return table.freeze(Geometry)
