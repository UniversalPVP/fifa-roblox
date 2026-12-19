-- Original club sculpt. Front half of the head, in thousandths of
-- head-local units. Each transverse section is carved from the sagittal
-- centre to the temple. The two sides share a border with the scalp.
-- These are mesh coordinates, independent of the career appearance codec.
local Sculpt = {}
Sculpt.id = "J342229"
local xStations = { 0, 18, 38, 56, 75, 105, 143, 176, 208 }
-- Height, then anterior depths at the nine stations.
-- stylua: ignore
local face = {
	{  94, 292, 291, 287, 282, 278, 269, 251, 226, 192 },
	{  55, 306, 305, 302, 299, 297, 290, 268, 236, 199 },
	{  36, 308, 306, 302, 299, 296, 288, 267, 238, 200 },
	{  17, 302, 298, 289, 282, 278, 272, 255, 229, 195 },
	{   0, 299, 293, 278, 267, 256, 248, 240, 218, 191 },
	{ -17, 304, 295, 274, 258, 244, 234, 229, 216, 189 },
	{ -33, 314, 303, 280, 263, 249, 239, 234, 222, 196 },
	{ -48, 326, 314, 291, 273, 260, 254, 250, 239, 208 },
	{ -64, 335, 322, 301, 282, 271, 267, 263, 246, 217 },
	{ -81, 346, 335, 311, 292, 282, 278, 272, 251, 222 },
	{ -95, 357, 346, 322, 305, 290, 286, 277, 253, 226 },
	{ -115, 371, 364, 344, 326, 306, 292, 278, 254, 223 },
	{ -128, 377, 373, 357, 344, 316, 294, 276, 252, 215 },
	{ -139, 378, 374, 364, 354, 319, 294, 273, 248, 208 },
	{ -150, 374, 368, 361, 353, 320, 294, 271, 244, 204 },
	{ -160, 366, 357, 349, 343, 317, 295, 268, 239, 196 },
	{ -177, 354, 351, 339, 328, 313, 295, 265, 231, 184 },
	{ -196, 349, 349, 341, 332, 316, 294, 261, 223, 166 },
	{ -212,351, 352, 345, 337, 324, 297, 260, 218, 154 },
	{ -229,350, 349, 343, 336, 324, 298, 259, 217, 141 },
	{ -242,348, 347, 341, 335, 323, 298, 258, 215, 128 },
	{ -255,343, 342, 336, 330, 319, 295, 255, 211, 107 },
	{ -273,329, 328, 325, 319, 311, 289, 250, 205,  24 },
	{ -294,318, 318, 315, 310, 301, 282, 244, 195,  34 },
	{ -315,322, 321, 316, 308, 297, 276, 240, 183,  48 },
	{ -335,327, 324, 317, 309, 294, 274, 235, 154,  68 },
}

-- Interpolate the same surface at the positions of skin, lids, lips and
-- nostrils, including the much sparser mesh used from the TV camera.
local function sectionDepth(row, j, u)
	local a, b = row[j], row[j + 1]
	local left = if j == 2 then b else row[j - 1]
	local right = row[j + 2] or b
	return a
		+ u
			* (0.5 * (b - left) + u * (left - 2.5 * a + 2 * b - 0.5 * right + u * 0.5 * (3 * (a - b) + right - left)))
end
local function fade(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
function Sculpt.surface(x, y, base)
	local a, h = math.abs(x) * 1000, y * 1000
	if a >= 208 or h >= 94 or h <= -335 then
		return base
	end
	local j = 2
	while a > xStations[j] do
		j += 1
	end
	local u = (a - xStations[j - 1]) / (xStations[j] - xStations[j - 1])
	local i = 2
	while h < face[i][1] do
		i += 1
	end
	local top, bottom = face[i - 1], face[i]
	local v = (h - top[1]) / (bottom[1] - top[1])
	local z = sectionDepth(top, j, u) * (1 - v) + sectionDepth(bottom, j, u) * v
	local mix = fade((208 - a) / 48) * fade((94 - h) / 39) * fade((h + 335) / 20)
	return base + (-z * 0.001 - base) * mix
end

-- Landmarks of the facial rig and the common occipital seam.
Sculpt.rig = {
	cut = 57,
	submental = { { 14, 4 }, { 28, 9 }, { 27, 12 }, { 17, 7 }, { 11, 0 }, { 6, -2 }, { 2, -2 }, { 1, -1 } },
	rootCurve = 0.004,
	lipArch = 0.85,
	tipRound = 0.0075,
	tipBreadth = 1.16,
	septum = 0.016,
	hinge = -0.129,
	rake = 0.412,
	definition = 0.00565,
	throatSet = 0.012,
	noseRoot = 0.952,
	jawEdge = 0.001,
	eyeCurve = 0.0013,
	irisSize = 1.128,
	browBlend = 0.24,
	archCurve = 0.001,
	projectionLip = 0.007,
	darkEdge = 0.04,
	eyeSink = 0.003,
	cheekIn = 0.0019,
	sideIn = 0.0009,
	angleIn = 0.0001,
	chinIn = 0.001,
	throatIn = 0.033,
	cheekPeak = 0.048,
	upperLip = 1.03,
	archScale = 0.765,
	alaScale = 1.024,
	flare = 0.012,
	liftJaw = 0.019,
	lipTilt = 0.003,
	masseter = 0.006,
	gonion = 0.006,
	corner = 0.002,
	sweep = 1.63,
	padY = 0.002,
	padZ = -0.005,
	flat = 0.251,
	widths = { 0.059, 0.103, 0.136, 0.169, 0.196, 0.211, 0.228, 0.249, 0.271, 0.272, 0.262, 0.256 },
	lift = 0.030,
	back = 0.032,
	retract = 0.019,
	length = -0.040,
	angle = 0.064,
	chin = 0.72,
	neck = 1.035,
	eye = 0.107,
	span = 0.114,
	tilt = -0.0005,
	aperture = 0.93,
	brow = 0.007,
	mouth = 0.246,
	lips = 1.54,
	nose = 0.848,
	bridge = 0.892,
	cheek = 1.1,
	mouthY = -0.227,
}

function Sculpt.bind(t)
	table.clear(t)
	local key = "club/J342229/head2/"
	t.key, t.surfaceKey, t.lidKey, t.lineKey, t.hairKey = key, key, key, key, key
	t.variant, t.sculpt, t.sculptId = 1, true, Sculpt.id
	t.warp = { height = -0.0115, x = 0.0067, front = 0, lift = -0.0068 }
	t.slope, t.asym, t.temple = -0.0128, -0.00336, 0
	t.jaw, t.ala, t.brow, t.rootWidth = 1, 1.10, 1.08, 0.041
	t.y, t.orbit, t.length = -0.022, 0.0064, -0.002
	t.arch, t.weight, t.irisScale = 0.001, 1.21, 1.053
	t.iris, t.browColor = Color3.fromRGB(47, 30, 20), Color3.fromRGB(31, 23, 22)
	t.ear, t.earTilt, t.flare, t.bow = 0.99, -0.002, 1.14, 0
	t.profileLift, t.profilePart = -0.032, 0.0024
	t.fuzz, t.stache = 1, 1
end
return table.freeze(Sculpt)
