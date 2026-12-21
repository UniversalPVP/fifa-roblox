-- Directional grooms in head space. A continuous underlayer carries the
-- hairline and colour, broad curved strips carry the comb direction. Each
-- strip has its own UVs along the guide so the fibre grain bends with it.
local Geometry = require(script.Parent.FootballerFaceGeometry)
local Blend = require(script.Parent.ScalpBlend)
local Crop = require(script.Parent.CroppedWaves)
local Sections = require(script.Parent.HairSections)
local Flow = {}
local v = Vector3.new
local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function bell(x)
	return math.exp(-x * x)
end
local function orientation(p)
	return if p.mirror then -1 else 1
end

-- A temple, sideburn, ear clearance and nape are independent of curl size.
function Flow.roots(p)
	if p.grade then
		return Blend.roots(p)
	end
	local k, sign, length = p.kind, orientation(p), p.nape
	return function(a)
		local x, z = -sin(a) * sign, cos(a)
		local back = smooth((0.05 - z) / 0.70)
		local front = smooth((z - 0.31) / 0.52)
		local sideburn = bell((z - 0.32 - 0.017 * x) / 0.153)
		local line = 0.007 + 0.026 * bell((z + 0.085) / 0.247) - 0.045 * sideburn
		local notch = 0.019 * bell((x - p.part * 3.4) / 0.22)
		local hairline = if k == 1
			then 0.209 + notch - 0.041 * abs(x)
			elseif k == 2 then 0.217 - 0.028 * x
			elseif k == 5 then 0.166
			elseif k == 6 then 0.201
			elseif k == 3 then 0.206 + 0.013 * x + 0.016 * abs(x)
			else 0.211 + notch + 0.010 * x
		-- Behind the ears the growth line dips twice around the neck.
		-- Leave the central point soft and slightly off axis.
		local nape = abs(x + 0.044 * sin(k))
		local recess = 0.024 * bell((nape - 0.39) / 0.16) - 0.009 * bell(nape / 0.25)
		line += front * (hairline + 0.009) - back * (0.123 + length * 0.055 - recess)
		if not p.direct then
			local outer = if x * sign < 0 then p.edge.X else p.edge.Z
			local fringe = p.edge.Y + (outer - p.edge.Y) * smooth(abs(x) * 1.5)
			line += front * 0.058 * fringe - (1 - front) * (1 - back) * p.side * 0.025
		end
		local fade = 0.044
			+ 0.019 * back
			+ 0.012 * sideburn
			+ (if k >= 5 or k == 3 then 0.068 * (1 - front) else 0)
		if k == 2 and p.direct then
			line -= 0.026 * front + 0.019 * back
		end
		if k == 3 then
			line -= 0.022 * front + 0.031 * (1 - front)
		end
		if k >= 5 or k == 3 then
			line -= 0.032 * (1 - front) * (1 - 0.65 * back)
		end
		if p.temple then
			local flank = (1 - front) * (1 - back * 0.58)
			line += (0.16 * front + 0.46 * flank) * p.temple
			fade += p.temple * flank
		end
		return line + 0.004 * sin(11 * a + k) + 0.0025 * sin(27 * a), fade
	end
end

-- Guide coordinates in thousandths, screen right, up and towards the
-- viewer. The first point on each guide is buried below the crown.
local function P(x, y, z)
	return v(-x, y, -z) * 0.001
end
local guides = {
	-- Unequal curtains. The shorter curl on the left rolls out, the
	-- longer one on the right turns in before being caught by the temple.
	{
		{
			57,
			P(8, 331, 108),
			P(-48, 431, 140),
			P(-138, 446, 125),
			P(-238, 387, 90),
			P(-305, 277, 49),
			P(-291, 172, 3),
		},
		{
			55,
			P(12, 327, 163),
			P(-43, 419, 191),
			P(-127, 414, 219),
			P(-224, 333, 228),
			P(-278, 274, 185),
			P(-282, 224, 144),
		},
		{
			48,
			P(16, 310, 168),
			P(-39, 386, 249),
			P(-115, 354, 285),
			P(-150, 246, 312),
			P(-225, 193, 288),
			P(-292, 225, 172),
		},
		{ 24, P(-24, 347, 197), P(-76, 361, 280), P(-89, 257, 327), P(-144, 194, 336), P(-223, 204, 288) },
		{ 9, P(-96, 340, 235), P(-119, 319, 331), P(-101, 227, 355), P(-55, 190, 348), P(-15, 219, 337) },
		{ 6, P(-100, 337, 234), P(-108, 312, 321), P(-71, 252, 354), P(-12, 214, 348), P(10, 218, 341) },
		{ 7, P(116, 312, 217), P(119, 265, 321), P(88, 204, 348), P(99, 160, 346), P(153, 139, 337) },
		{ 6, P(-138, 333, 246), P(-157, 264, 333), P(-188, 176, 319), P(-261, 176, 249) },
		{
			53,
			P(47, 339, 110),
			P(100, 438, 158),
			P(198, 394, 162),
			P(280, 311, 118),
			P(309, 216, 54),
			P(275, 137, 20),
		},
		{
			52,
			P(38, 322, 165),
			P(110, 399, 216),
			P(195, 356, 244),
			P(215, 230, 260),
			P(272, 156, 217),
			P(307, 182, 117),
		},
		{
			43,
			P(30, 311, 179),
			P(91, 358, 268),
			P(151, 307, 300),
			P(135, 207, 328),
			P(202, 145, 307),
			P(272, 164, 215),
		},
		{ 17, P(68, 320, 216), P(102, 304, 294), P(88, 234, 319), P(91, 181, 331), P(145, 151, 321) },
		{ 8, P(123, 335, 230), P(175, 309, 287), P(164, 224, 323), P(190, 158, 320), P(246, 131, 271) },
	},
	-- Loose, swept-back curls and a single hooked curl over the brow.
	{
		{ 53, P(-176, 177, 142), P(-248, 271, 151), P(-235, 339, 89), P(-162, 406, 34), P(-159, 326, -148) },
		{ 43, P(-169, 219, 185), P(-181, 344, 223), P(-149, 407, 195), P(-88, 441, 102), P(-76, 368, -91) },
		{
			46,
			P(-99, 214, 220),
			P(-106, 346, 256),
			P(-74, 425, 196),
			P(5, 462, 122),
			P(81, 420, 45),
			P(115, 354, -83),
		},
		{
			45,
			P(-37, 216, 226),
			P(-21, 322, 282),
			P(51, 419, 210),
			P(132, 407, 133),
			P(190, 358, 48),
			P(178, 282, -139),
		},
		{
			43,
			P(28, 220, 239),
			P(81, 344, 277),
			P(152, 358, 249),
			P(236, 279, 217),
			P(301, 294, 88),
			P(258, 222, -42),
		},
		{
			42,
			P(45, 253, 189),
			P(123, 303, 276),
			P(161, 208, 312),
			P(226, 177, 276),
			P(271, 231, 207),
			P(246, 312, 154),
		},
		{ 18, P(59, 243, 210), P(110, 277, 274), P(119, 204, 301), P(186, 159, 308), P(243, 204, 260) },
		{
			44,
			P(96, 334, 102),
			P(170, 414, 127),
			P(264, 356, 60),
			P(298, 239, 3),
			P(324, 170, -76),
			P(267, 177, -170),
		},
		{
			38,
			P(-164, 245, 197),
			P(-213, 353, 212),
			P(-273, 331, 153),
			P(-256, 256, 166),
			P(-305, 185, 69),
			P(-286, 120, -32),
		},
		{ 13, P(-67, 237, 216), P(-83, 303, 283), P(-64, 380, 259), P(-13, 441, 179), P(52, 441, 121) },
	},
	-- Short side part. Leave the entire forehead clear and break the comb
	-- into staggered, diagonal paths, instead of a vertical central quiff.
	{
		{ 39, P(126, 232, 133), P(66, 381, 159), P(-25, 420, 130), P(-158, 370, 54), P(-246, 223, -32) },
		{ 37, P(135, 236, 140), P(60, 369, 221), P(-41, 392, 218), P(-184, 310, 204), P(-263, 234, 109) },
		{ 27, P(103, 206, 190), P(37, 311, 262), P(-59, 339, 261), P(-179, 282, 231), P(-258, 186, 164) },
		{ 14, P(52, 216, 215), P(0, 308, 279), P(-100, 295, 276), P(-206, 245, 225), P(-266, 202, 141) },
		{ 27, P(133, 234, 140), P(190, 297, 168), P(245, 231, 118), P(269, 161, 10), P(235, 88, -156) },
		{ 11, P(142, 213, 147), P(201, 232, 213), P(250, 173, 152), P(271, 114, 42) },
		{ 8, P(108, 271, 130), P(55, 376, 193), P(-58, 427, 168), P(-172, 381, 118), P(-247, 341, 127) },
	},
	-- Two lifted wings with an offset part and outward flicked tips.
	{
		{
			59,
			P(-47, 328, 123),
			P(-130, 427, 127),
			P(-228, 366, 101),
			P(-283, 251, 48),
			P(-326, 158, -13),
			P(-294, 95, -101),
		},
		{ 48, P(-46, 298, 180), P(-122, 395, 206), P(-216, 328, 212), P(-266, 195, 169), P(-328, 110, 62) },
		{ 34, P(-42, 242, 201), P(-133, 325, 258), P(-219, 275, 227), P(-267, 140, 171), P(-310, 78, 87) },
		{
			63,
			P(-36, 333, 118),
			P(45, 474, 95),
			P(159, 430, 89),
			P(242, 326, 52),
			P(284, 197, -23),
			P(318, 140, -95),
		},
		{
			61,
			P(-30, 301, 145),
			P(30, 444, 209),
			P(145, 416, 223),
			P(250, 261, 175),
			P(331, 172, 58),
			P(357, 181, -45),
		},
		{
			45,
			P(-40, 249, 195),
			P(41, 355, 276),
			P(126, 353, 274),
			P(227, 222, 238),
			P(300, 126, 133),
			P(339, 110, 5),
		},
		{ 26, P(-40, 216, 211), P(47, 289, 294), P(147, 272, 264), P(238, 172, 214), P(262, 65, 112) },
		{ 9, P(-13, 351, 150), P(15, 472, 184), P(103, 488, 145), P(178, 419, 86) },
	},
}

local Fibres = require(game:GetService("ReplicatedStorage").PleinAxe.HairFibres)
local function sample(path, t)
	local u = t * (#path - 1)
	local i = math.min(math.floor(u) + 1, #path - 1)
	local a, b, c, d = path[math.max(1, i - 1)], path[i], path[i + 1], path[math.min(#path, i + 2)]
	local f = u + 1 - i
	return b + (c - a + ((2 * a - 5 * b + 4 * c - d) + (3 * (b - c) + d - a) * f) * f) * (0.5 * f)
end

-- Tight, high-volume curls turn underneath at the ears. Grow the sections
-- along a single continuous surface instead of hanging two separate panels.
local function haloCurls(g, scale, far, traits, point, tones)
	local p = traits.flow
	local seed = p.phase or 0
	local volume = math.clamp(p.fullness, 0.3, 1)
	local drop = if p.drape then p.drape.X else 0.3
	local brow = math.clamp(0.244 + 0.127 * p.edge.Y, 0.12, 0.26)
	local function surface(a, t)
		local c, s = cos(a), sin(a)
		local face = smooth((c - 0.35) / 0.40)
		local rim = brow * face - (drop * 0.72 - 0.022) * (1 - face)
		local bend = smooth(t / 0.20)
		local f = math.max(0, (t - 0.20) / 0.80)
		local arc = (f - 0.39) * 2.569
		local summit = 0.506 + 0.054 * volume
		local y = rim + 0.05 * (1 - bend) + (summit - rim) * (sin(arc) + 0.8425) / 1.8425
		local skull = Geometry.skull(traits, math.clamp(y, -0.024, 0.4), a)
		local foundation = v(skull.X * 0.95, y, skull.Z * 0.97)
		-- Offset the tufts in two directions. A single vertical wave on the
		-- support reads as stripes when the individual tips are sub-pixel.
		local rough = 0.010 * sin(17 * a + seed + 2.7 * sin(19 * t))
			+ 0.008 * cos(26 * a + seed - 39 * t) + 0.009 * sin(9 * a + 27 * t - seed)
		local side = 0.33 + volume * 0.101
		local frontArc = f * 1.56
		local width = cos(arc) * (1 - face) + cos(frontArc) * face
		-- Sample in Cartesian coordinates so the tuft field meets itself
		-- behind the neck. Displace the supporting mass as well as the tips.
		local clump = math.noise(4.5 * s * width + seed, 8.3 * y, 4.5 * c * width)
		rough += 0.034 * clump
		local radius = (side - 0.044 * face - 0.019 * c + rough) * width
		local height = y + (rough + 0.014 * sin(4 * a + seed) + 0.014 * s * p.lean) * width
		local mass = v(s * radius, height, 0.014 - c * radius)
		local lift = if t < 0.20 then -1 else sin(arc)
		local normal = v(s, lift * 1.65, -c).Unit
		return foundation + (mass - foundation) * bend, normal, v(c, 0, s), rough
	end
	local rows, cols = if far then 12 else 27, if far then 32 else 72
	local prev
	for y = 0, rows do
		local t = y / (rows + 0.27)
		local ring = table.create(cols)
		for x = 0, cols - 1 do
			local a = x * pi * 2 / cols
			local center, _, _, relief = surface(a, t)
			local shade = tones[math.clamp(math.round(14 + 90 * relief + 2.8 * t), 2, 26)]
			if p.lights then
				shade = shade:Lerp(p.lights, 0.21 * smooth(t * 2.0) * smooth(0.39 + 14 * relief))
			end
			ring[x+1] = point(center, shade, x / cols, t)
		end
		if far then
			if prev then
				g:sew(prev, ring)
			end
		else
			Fibres.undercoat(g, prev, ring, t, seed)
		end
		prev = ring
	end
	if far then
		g:cap(prev, true)
	else
		Fibres.crown(g, prev, scale)
	end
	local count, steps = if far then 46 else 502, if far then 5 else 15
	for i = 1, count do
		local phase = 7.319 * i + seed
		local a = i * 2.39996323 + 0.047 * sin(phase)
		local at = 0.21 + 0.77 * ((i * 0.428731 + 0.14 * sin(i * 35.9)) % 1)
		local root, axis, across = surface(a, at)
		local along = axis:Cross(across)
		local r = 0.014 + 0.005 * sin(1.7 * phase)
		local winding = (if sin(phase * 2.76) > 0 then 1 else -1) * (9.4 + 2.27 * cos(phase))
		local drape = 0.026 + 0.016 * cos(phase * 1.41)
		local reach = 0.058 + 0.014 * sin(phase) + 0.009 * cos(phase * 3.17)
		local shade = tones[math.clamp(math.round(18 + 3.8 * cos(phase)), 7, 24)]
		local gold = p.lights and smooth(0.31 + 0.58 * sin(3.2 * phase) + 0.25 * sin(7 * a)) or 0
		local width = if far then 0.020 else 0.008 + 0.0028 * cos(i * 5.2)
		local previous
		local u = 0.14 + 0.71 * ((i * 0.6387) % 1)
		for j = 0, steps do
			local t = j / steps
			local angle = phase + t * winding + 0.42 * sin(6.1 * t + phase)
			local radial = across * cos(angle) + along * (sin(angle) * (0.71 + 0.19 * cos(phase)))
			local length = -0.021 + reach * sin(2.58 * t)
			local pos = root + axis * length + radial * (r * (0.42 + 0.71 * sin(2.3 * t))) - v(0, drape * t * t, 0)
			local ink = if p.lights then shade:Lerp(p.lights, gold * smooth(t * 1.5) * 0.89) else shade
			local span = (radial + axis * 0.44) * width * (1 - 0.97 * t ^ 3)
			local row = {point(pos - span, ink, u - width, t), point(pos + span, ink, u + width, t)}
			if previous then
				local map = if far then nil else "fiber"
				g:face(previous[1], row[1], previous[2], map)
				g:face(previous[2], row[1], row[2], map)
			end
			previous = row
		end
	end
end

function Flow.build(g, scale, far, traits, color)
	Geometry.custom(g, traits, scale)
	local p = traits.flow
	if p.crop then
		return Crop.build(g, scale, far, traits, color)
	end
	local k, mirror = p.kind, orientation(p)
	local loft, length = p.volume, p.nape
	local grain = p.fibre
	if grain then
		loft = math.clamp(loft * (1 + 0.15 * p.loft), 0.54, 1.36)
	end
	local part = p.part
	local fitted = p.growth == "tie" or p.growth == "comb"
	local seed = p.phase or k
	local uv = {}
	local tones = {}
	local warm = Color3.new(math.min(1, color.R + 0.465), math.min(1, color.G + 0.40), math.min(1, color.B + 0.32))
	for i = 0, 36 do
		tones[i] = if i <= 19 then color:Lerp(Color3.new(), (19 - i) * 0.041) else color:Lerp(warm, (i - 19) / 27)
	end
	local function point(x, light, u, t)
		if p.crownTint and p.lights then
			-- A bleached fringe keeps its dark temples and nape. Evaluate
			-- the cut, not the strand phase or the colour of the key light.
			local front = smooth((0.105 - x.Z) / 0.194)
			local rise = smooth((x.Y - 0.30 + 0.14 * front) / 0.098)
			local side = smooth((0.237 - abs(x.X)) / 0.062)
			local ribbon = 0.5 + 0.5 * cos(61 * x.X + 11 * x.Z + seed + 0.88 * sin(18 * x.Z))
			local weight = rise * side * (0.46 + 0.54 * front) * (0.48 + 0.46 * ribbon)
			local base = if typeof(light) == "Color3" then light else tones[math.clamp(math.round(light), 0, 36)]
			light = base:Lerp(p.lights, weight)
		end
		if p.rollLift and (p.fullness or 0) < 0.7 then
			-- Lift the hair on each side of the part, including its backing
			-- surface. Keep the centre close to the skin at the roots.
			local arc = smooth((x.Y - 0.204) / 0.16) * smooth((0.2 - x.Z) / 0.27)
			local side = math.clamp((x.X + part + 0.01 * sin(28 * x.Z)) * 11, -1, 1)
			local lift = arc * p.rollLift * (0.32 + 0.68 * side * side)
			x += v(0.61 * lift * side, lift, -0.37 * lift)
		end
		if p.band and x.Y > -0.015 and x.Y < 0.27 then
			-- Compress the side locks under the fabric. The strands regain
			-- their original thickness on both sides of the headband.
			local az = math.atan2(x.X, 0.036 - x.Z)
			local gap = abs(x.Y - (0.117 + 0.074 * cos(az) + (p.bandLift or 0) * (0.48 + 0.52 * cos(az))))
			if gap < 0.082 then
				local h = Geometry.skull(traits, x.Y, az)
				local outward = v(sin(az), 0, -cos(az))
				local excess = math.max(0, (x - h):Dot(outward) - 0.007)
				x -= outward * excess * smooth((0.082 - gap) / 0.047)
			end
		end
		local id = g:point(
			x * scale,
			if typeof(light) == "Color3" then light else tones[math.clamp(math.round(light), 0, 36)]
		)
		if not far then
			uv[g.points[id].p] = Vector2.new(u, 0.12 + 0.86 * t)
		end
		return id
	end
	g.project = function(x)
		return uv[x]
	end
	if p.fullness and p.fullness >= 0.7 then
		return haloCurls(g, scale, far, traits, point, tones)
	end

	local roots = traits.hairRoots or Flow.roots(p)
	local section = p.section
	local surface = section and Sections.surface(section, traits, roots, Geometry.skull)
	local rows, cols = if far then 6 else 15, if far then 24 else 60
	local prev
	local waved = k == 1 or k == 2
	local loose = k == 2 and not p.direct
	-- Broad short curls spread above the temple while retaining the
	-- fitted hairline. A draped cut has a separate support over the ears.
	local puff = if loose and not p.drape and not section
		then smooth(p.width * 0.85 + p.side * 0.32) * (0.68 + 0.32 * smooth(p.curl))
		else 0
	for i = 0, rows do
		local t = (i / rows) ^ 1.19
		local ring = table.create(cols)
		for j = 0, cols - 1 do
			local a = 2 * pi * j / cols
			if surface then
				local x, value = surface(a, t)
				local shade = tones[math.clamp(math.round(value), 1, 26)]
				ring[j + 1] = point(x, shade, 0.1 + 0.8 * j / cols, t)
				continue
			end
			local c, s = cos(a), sin(a)
			local bottom, band = roots(a)
			local front = math.max(c, 0)
			local back = smooth((-c - 0.18) / 0.42)
			local edge = bottom
				+ (0.63 + 0.07 * sin(9 * a + seed)) * band
				+ 0.004 * sin(26 * a + seed)
				+ 0.003 * cos(a * 41 - seed)
			if p.grade and not fitted then
				edge = math.max(edge, 0.002 + 0.012 * c)
			elseif fitted then
				-- Below the ear the jaw blends into the neck. Use the
				-- pigment of that surface rather than a second rigid edge.
				edge = math.max(edge, 0.024)
			end
			local y = edge + (0.410 - edge) * sin(t * pi * 0.5)
			local h = Geometry.skull(traits, y, a)
			local taper = smooth(t * (4.8 + front) + 0.07)
			-- A single crown height at the pole. Carry the whorl to the
			-- back, away from the forehead, and smooth the converging ribs.
			local pole = smooth((t - 0.63) / 0.37)
			local comb = sin(16 * a + 2.2 * sin(6 * t + seed) + 4 * t + seed)
			local tuft = comb * 0.003 + 0.003 * sin(10 * a + 9 * t + seed)
			local bulk = if k >= 5 then 0.024 elseif k == 3 then 0.013 elseif k == 4 then 0.037 else 0.046
			local thick = loft * (bulk + (if waved then tuft * 1.35 else tuft * 0.6))
			local temple = 1 - front * front
			if not p.direct then
				thick *= 1 + 0.26 * temple * p.width + 0.12 * p.lean * s
			end
			thick += pole * (bulk * loft - thick)
			local seam = h.X * mirror + part + 0.012 * sin(h.Z * 19 + seed) + 0.29 * (h.Z + 0.08) * p.lean
			local split = bell(seam / 0.034) * smooth((0.11 - h.Z) / 0.18) * (1 - pole)
			if p.sweep then
				split *= p.sweep.Y
				local arc = smooth(t * 3) * (1 - pole) * front
				thick += arc * (0.019 * s * p.sweep.X + 0.006 * p.sweep.Z * comb)
			end
			if loose then
				-- Keep the volume of a wave visible behind individual fibres,
				-- particularly along the skylit edge of short curls.
				local profile = (if s > 0 then p.crown.X else p.crown.Z) - p.crown.Y
				local cluster = math.noise(h.X * 10 + seed, h.Y * 8, h.Z * 10)
				local arc = smooth(t * 4.6) * (1 - pole)
				thick += arc * (0.030 * cluster + 0.014 * profile * abs(s)
					+ puff * (0.013 + 0.034 * abs(s) + 0.022 * cluster))
			end
			if fitted then
				-- The part follows the skull from hairline to whorl. The
				-- combed crop parts at the temple, the tied style at centre.
				local path = h.X + part * smooth((0.16 - h.Z) / 0.36) + 0.003 * sin(h.Z * 31 + seed)
				split = bell(path / 0.012) * smooth((0.12 - h.Z) / 0.21)
				thick = loft * (0.010 + 0.0014 * comb * (1 - pole))
			end
			local lift = (thick * (1 - 0.68 * split) + 0.005) * sin(t * pi * 0.5)
			local folds = (0.004 + thick * (1 - 0.65 * front * front)) * taper * cos(t * pi * 0.5)
			local drop = back * length * (0.010 + 0.007 * sin(6 * a + seed)) * ((1 - t) ^ 3)
			local fan = back * length * 0.013 * (1 - t) ^ 4 * smooth(t * 9)
			-- Bridge the part towards the crown. Without this supporting
			-- volume the ridges of the high sweep end abruptly in profile.
			local roll = if k == 4 then 0.039 elseif k == 2 then 0.036 elseif k == 1 then 0.025 else 0.010
			local arch = roll
				* loft
				* smooth((y - 0.18) / 0.23)
				* smooth((0.045 - h.Z) / 0.18)
				* (1 - 0.75 * split)
			local sunk = 0.010 * (1 - smooth(t * 7))
			local pos = h
				+ v(s * (folds + fan - sunk), lift - drop + arch, -c * (folds + fan - sunk + 0.31 * arch))
				+ v(-0.022 * mirror, 0, 0.032) * pole
			if fitted then
				local reach = (thick + 0.003) * taper * (1 - 0.9 * split) - sunk
				local normal = v(h.X * 1.31, h.Y - 0.095, h.Z - 0.042).Unit
				pos = h + normal * reach
			end
			local val = 15 + 1.4 * comb * (1 - pole) + 3.2 * t - 4.2 * split
			local pigment = tones[math.round(val)]
			if traits.complexion then
				pigment = pigment:Lerp(traits.complexion, (0.31 + 0.09 * comb) * (1 - smooth(t * 6.7)))
				if fitted then
					pigment = pigment:Lerp(traits.complexion, 0.30 * split)
				end
			end
			ring[j + 1] = point(pos, pigment, 0.5 + 0.132 * math.atan2(s, c) + 0.021 * sin(a * 4 + t * 6), t)
		end
		if not far then
			Fibres.undercoat(g, prev, ring, t, seed)
		elseif prev then
			g:sew(prev, ring)
		end
		if not far and i <= 4 then
			Fibres.edge(g, ring)
		end
		prev = ring
	end
	if far then
		g:cap(prev, true)
	else
		Fibres.crown(g, prev, scale)
	end

	local serial = 0
	local function lock(path, width, offset, accent, fine, close)
		serial += 1
		local steps = if far and section then 4
			elseif far
			then 5
			elseif fine and offset == 0 then 20
			elseif fine then 10
			elseif loose then 15
			else 14
		local n = if fine or (section and far) then 1 elseif close and not far and not section then 4 else 2
		local track = if not far and not fine then {} else nil
		local phase = seed + serial * 3.721
		local u0 = 0.15 + 0.69 * ((serial * 0.61803) % 1)
		local prior, axis
		local first = #g.points + 1
		-- Pick a lock from its guide, not the number of strands built.
		-- All companions and the reduced mesh retain the same dyed tips.
		local highlight
		if p.glaze and p.lights then
			local endPoint = path[#path]
			local field = math.noise(11 * endPoint.X, 15 * endPoint.Y + seed, 8 * endPoint.Z)
			highlight = p.glaze * smooth((field + (p.scatter or 0.56) - 0.30) * 2.4)
			if section then
				highlight = p.glaze * math.clamp(0.58 + field * 0.51 + 0.26 * cos(phase), 0.13, 1)
				-- The tips catching light are on top, not down at the
				-- sideburns. Avoid drawing a bright line across a taper.
				local mid = path[math.ceil(#path / 2)]
				highlight *= 0.19 + 0.81 * smooth((math.max(endPoint.Y, mid.Y) - 0.128) / 0.19)
				if section.frostedTips then
					-- The dye is carried by individual curls. Preserve the dark
					-- roots and lowlights even at the centre of the hairline.
					local high = smooth((mid.Y - 0.153) * 5.2)
					local streak = smooth(.70 + field * .69 + .37 * cos(phase * 2.71))
					highlight = p.glaze * (.19 + .81 * high) * (.24 + .57 * streak)
				end
			end
		end
		-- Split locks share the root and separate over the roll. They
		-- finish at different stations along the same authored curve.
		local reach = if offset == 0 then 1 else 0.933 + 0.065 * sin(phase * 2.71)
		local x0 = path[1]
		local pc = x0
		for step = 0, steps do
			local t = step / steps
			local x1 = if step == steps then pc else sample(path, reach * (step + 1) / steps)
			local tangent = if (x1 - x0).Magnitude > 1e-6 then (x1 - x0).Unit else Vector3.yAxis
			local outward = v(pc.X * 1.18, pc.Y - 0.104, pc.Z - 0.039)
			local right = outward:Cross(tangent)
			if right.Magnitude < 0.015 then
				right = (axis or Vector3.xAxis)
			end
			if axis and axis:Dot(right) < 0 then
				right = -right
			end
			axis = right.Unit
			local up = tangent:Cross(axis)
			-- Change the taper and the distance from the parent guide
			-- independently. Fine tips have to split before the last ring.
			local release = (if k == 5 then 0.50 else 0.41) + 0.12 * cos(phase)
			if section then
				release = (if section.form == "crop" then 0.48 else 0.70) + 0.094 * sin(phase)
			elseif fitted and close then
				release = 0.74 + 0.06 * cos(phase)
			elseif loose and not fine then
				release = 0.76 + 0.05 * sin(phase)
			end
			local d = sin(pi * t)
			local tip = smooth((t - 0.56) / 0.44)
			local baseWidth = width
				* (0.70 + 0.313 * d + 0.072 * sin(t * 12 + phase))
				* (1 - 0.987 * smooth((t - release) / (1 - release)))
				* smooth(t * 7 + 0.15)
			local drift = if fine and offset == 0
				then 0.002 * d * sin(6 * t + phase)
				elseif fine then offset * (0.64 + 0.25 * sin(7 * t + phase)) * smooth(t * 6)
					+ (0.008 * d + 0.010 * tip) * sin(9 * t + phase)
				else offset * (0.77 + 0.24 * sin(phase + 6 * t)) * smooth(t * 5) + 0.005 * d * sin(
					t * 9 + phase
				)
			local float = if fine
				then 0.0075 * d + (0.005 * d + 0.006 * tip) * sin(t * 12 + phase)
				else (0.0035 * sin(t * 11 + phase) + (if offset ~= 0 then 0.006 else 0)) * d
			local pos = pc + axis * drift + up * float
			if fine and offset == 0 then
				pos = pc + axis * drift
			end
			local row = {}
			for j = 0, n do
				local u = j / n * 2 - 1
				-- A shallow, off-centre fold breaks up the reflected light.
				local rib = (1 - u * u) * (0.082 + 0.048 * sin(6 * t + phase))
					+ u * 0.135 * sin(t * 5 + phase)
					+ 0.027 * sin(j * 4 + phase + 2 * t)
				local light = accent
					+ 2.7 * d
					- 1.2 * u * u
					+ 1.35 * sin(j * 4 + phase)
					+ 0.89 * sin(10 * t + phase)
					- 3.2 * (1 - t) ^ 4
				local pt = pos + (axis * u + up * rib) * baseWidth
				if highlight and highlight > 0 then
					local shade = tones[math.clamp(math.round(light), 0, 36)]
					local weight = smooth((t - 0.19) / 0.55) * (1 - 0.26 * u * u)
					if section then
						local wave = 0.72 + 0.28 * sin(t * 11.3 + phase + 1.8 * u)
						weight = smooth((t - 0.10) / 0.50) * (1 - 0.45 * u * u) * wave
						if section.frostedTips then
							weight = smooth((t - .05) / .37) * (.84 + .16 * wave) * (1 - .18 * u * u)
						end
					end
					light = shade:Lerp(p.lights, highlight * weight)
				end
				if fine and not far then
					pt += axis * (0.0025 * math.sin(8 * t + phase) * d)
				end
				row[j + 1] = point(
					pt,
					light,
					u0 + u * width * (0.36 + 0.73 * baseWidth / width) + 0.002 * sin(6 * t + phase),
					t
				)
				g.points[row[j + 1]].hairWeight = t * t
				if prior and j > 0 then
					local map = if far then nil else "fiber"
					g:face(prior[j], row[j], prior[j + 1], map)
					g:face(prior[j + 1], row[j], row[j + 1], map)
				end
			end
			-- Close the large waves on the inside, including the underside of
			-- the fringe seen from the opposite touchline. Share edge vertices.
			if close then
				local inner = point(pos - up * (baseWidth * 0.25), 13, u0, t)
				g.points[inner].hairWeight = t * t
				row[n + 2] = inner
				if prior then
					for j = n + 1, n + 2 do
						local rightIndex = if j == n + 2 then 1 else n + 2
						g:face(prior[j], row[j], prior[rightIndex])
						g:face(prior[rightIndex], row[j], row[rightIndex])
					end
				end
			end
			if track then
				table.insert(track, { row[1], row[1 + math.floor(n / 2)], row[n + 1] })
			end
			prior, x0, pc = row, pc, x1
		end
		if track then
			Fibres.track(g, track)
		end
		-- A broad specular band follows the head, not each individual strip.
		for idx = first, #g.points do
			local pt = g.points[idx]
			local normal = pt.normal
			if normal.Magnitude > 1e-5 then
				local radial = (pt.p - v(0, 0.091, 0.036) * scale).Unit
				local facing = normal.Unit
				if facing:Dot(radial) < 0 then
					facing = -facing
				end
				pt.normal = radial:Lerp(facing, if fine then 0.39 else 0.55) * 9
			end
		end
	end

	if surface then
		Sections.build(section, surface, lock, far, seed, g, point)
		if not far then
			Blend.follicles(g, traits, scale, color, point, 1440)
		end
		return
	end

	if fitted then
		-- Use the same skull sections as the head at every guide station.
		-- A generic brushed fringe would turn outwards behind the ears
		-- and cast the same outline on both of these very different cuts.
		local tied = p.growth == "tie"
		local anchorY = math.clamp(p.tieHeight or 0.093, 0.05, 0.39)
		local function guide(a, y, rise)
			local h = Geometry.skull(traits, y, a)
			return h + v(h.X * 1.31, h.Y - 0.095, h.Z - 0.042).Unit * rise
		end
		local function pathLift(t, phase)
			local arch = sin(pi * t)
			return -0.003
				+ smooth(8 * t) * (0.012 + arch * (0.009 + 0.003 * sin(phase + 8 * t)))
				- 0.006 * smooth((t - 0.81) / 0.19)
		end
		if not far then
			local count = if tied then 49 else 52
			for sign = -1, 1, 2 do
				for i = 1, count do
					local phase = i * 2.4 + seed + sign * 2.3
					local q = (i - 0.58 + 0.27 * sin(phase)) / count
					local path = {}
					if tied then
						-- Each side starts on its own half of the part and
						-- converges at the fastening behind the occiput.
						local start = 2.97 * q ^ 1.31
						local a0 = sign * start - part * 3.8 * (1 - q)
						local line, band = roots(a0)
						local y0 = math.max(0.019, line + 0.45 * band)
						local crest = 0.406 - 0.329 * smooth(start / 1.94)
						local high = math.max(y0 + 0.042, crest)
						for j = 0, 15 do
							local t = j / 15
							local turn = smooth(t + 0.05 * sin(t * pi))
							local az = a0
								+ (sign * (pi - 0.043) - a0) * turn
								+ 0.017 * sin(t * 11 + phase) * sin(t * pi)
							local f = t / 0.45
							local y = if f < 1
								then y0 + (high - y0) * sin(0.5 * pi * f)
								else high + (anchorY - high) * smooth((t - 0.45) / 0.55)
							path[j + 1] = guide(az, y, pathLift(t, phase) * (0.72 + 0.25 * q))
						end
					else
						-- One transverse arc per station, from forehead to nape.
						-- Sampling a latitude avoids compressing every lock into
						-- the same pole when a guide crosses the crown.
						local whorl = smooth((q - 0.36) / 0.28)
						local a0 = -part * 3.94 * (1 - whorl) - sign * 0.29 * whorl
						local spread = sign * (1.45 + 0.063 * sin(phase)) - a0
						for j = 0, 12 do
							local t = j / 12
							local turn = a0 + spread * t
							local arc = 0.037
								+ (pi - 0.087) * q
								+ (0.156 + 0.021 * cos(phase + t * 7)) * sin(pi * t) * sin(q * pi)
							local az = math.atan2(sin(turn), cos(arc) * cos(turn))
							local low, width = roots(az)
							local edge = math.max(0.028, low + 0.78 * width)
							local y = edge + (0.410 - edge) * sin(arc) * cos(turn)
							local rise = pathLift(t, phase) * (if sign > 0 then 0.91 else 0.77)
							local h = guide(az, y, rise)
							if p.sweepFall then
								local flow = smooth((t - .31) / .69)
								local roll = sin(pi*t) * (1 - smooth(q * 2.45))
								local wave = sin(8*t + q*21 + seed + .3*sin(phase))
								local outward = flow*(.024 + .012*wave) + .029 * roll
								if p.sweepTexture then
									local arcPhase = 14 * t + phase * .43 + q * 8
									outward += p.sweepTexture * flow * (1.1 + .81 * sin(arcPhase))
									h += v(0, cos(arcPhase), sin(arcPhase + 1.7)) * (p.sweepTexture * flow)
								end
								h += v(sin(az)*outward, .027*roll - p.sweepFall*flow*(.63 + .16*sin(phase)), -cos(az)*outward)
							end
							path[j + 1] = h
						end
					end
					local width = if tied then 0.013 elseif sign == 1 then 0.018 else 0.013
					lock(path, width * (1 + 0.20 * cos(phase)), 0, 17.4 + 1.8 * sin(phase), false)
					if i % 2 == 0 then
						lock(path, 0.0015, 0.004 * sin(phase), 22 + 1.9 * cos(phase), true)
					end
				end
			end
		end
		if tied then
			-- A small gathered loop, returning into the tie. Anchor the
			-- fastening on this head instead of using a fixed world offset.
			local base = Geometry.skull(traits, anchorY, pi)
			local tilt = 1.15 * smooth((anchorY - 0.15) / 0.26)
			local co, si = cos(tilt), sin(tilt)
			local size = if p.looseTail then 1.33 else math.clamp(p.tieSize or 1, 0.8, 2.25)
			local coil = math.clamp(p.tieCurl or 0, 0, 1)
			local count = if far then 7 elseif p.looseTail then 12 else 18
			for i = 1, count do
				local path = {}
				local az = i * 2 * pi / count
				for j = 0, 8 do
					local t = j / 8
					local arc = t * pi
					local angle = az + 1.71 * t + 0.14 * sin(3 * az + arc)
					local radius = (0.012 + 0.05 * sin(arc)) * (1 + 0.13 * cos(az * 3))
					if i % 3 == 0 then
						radius *= 0.39
					end
					radius *= size * (1 + coil * (0.21 * sin(21 * t + 5 * az) + 0.12 * sin(7 * az)))
					local cross = radius * sin(angle) + 0.014 * sin(arc)
					local reach = -0.017 + t * (0.126 + 0.038 * (size - 1)) + 0.006 * sin(az + arc)
					path[j + 1] = base + v(radius * cos(angle), cross * co + reach * si, reach * co - cross * si)
				end
				lock(path, if far then 0.042 else 0.024, 0, 17.1 + 1.7 * sin(az), false, true)
			end
			if p.looseTail then
				Sections.tail(base, lock, far, seed, g, point)
			end
		end
		if p.backFlow then
			local count = if far then 12 else 27
			for j = 1, count do
				local f = ((j - 0.5) / count - 0.5) * 2
				local phase = seed + j * 2.71
				local path = {}
				for step = 0, 8 do
					local t = step / 8
					local a = pi + f * (1.90 - 0.35 * smooth(t * 2)) + 0.055 * sin(t * 6 + phase)
					local y = 0.174 - (0.174 + p.backFlow + 0.026 * sin(phase) - 0.043 * f * f) * t
					local base = Geometry.skull(traits, math.max(y, -0.042), a)
					local slide = smooth(t * 2.6)
					local spread = -0.012 + slide * (0.045 + 0.014 * sin(phase + t * 9) + 0.074 * t * t)
					if p.sweepFall then
						spread += slide * (.024 * sin(phase * .49 + t * 8) + .014 - .029*t*t)
					end
					if p.sweepTexture then
						local loop = phase + 12 * t + .49 * sin(phase + 8 * t)
						spread += p.sweepTexture * (.68 * sin(loop) + .35) * slide
						a += .116 * cos(loop) * slide
					end
					path[step + 1] = v(base.X + sin(a) * spread, y, base.Z - cos(a) * spread)
				end
				lock(path, if far then 0.051 elseif p.sweepFall then .025 else .032, 0, 16 + 1.8 * cos(phase), false, true)
			end
		end
		if not far then
			Blend.follicles(g, traits, scale, color, point, 1320)
		end
		return
	end

	local function group(path, width, primary)
		local val = 16.9 + 1.7 * cos(serial * 1.36 + seed)
		if far then
			lock(path, width, 0, val, false, true)
			return
		end
		local split = primary and width >= 0.030
		-- Only the projecting forelocks need a dark return underneath.
		-- Thinner companion locks lift away from the core before the tip.
		lock(path, width * (if split then 0.69 else 0.89), 0, val, false, primary or k >= 5)
		if split then
			local side = if sin(serial * 3.19 + seed) > 0 then 1 else -1
			lock(path, width * 0.37, width * 0.72 * side, val + 0.85, false)
		end
		local count = if primary then 4 else 2
		for i = 1, count do
			local s = if i == 1 then -0.86 elseif i == 2 then 0.93 elseif i == 3 then 0.06 else 0.46
			local tint = if i == 4 then -4.5 else 3.3 + 2.4 * sin(i + serial)
			lock(path, math.min(0.0023, width * (if i >= 3 then 0.032 else 0.068)), s * width, val + tint, true)
		end
	end

	-- On loose curls trace the measured crown down to each temple,
	-- turning some ends back up. The authored forelock belongs to one
	-- specific portrait and must not be repeated on every wavy head.
	if loose then
		local wavy = p.category == "w"
		local count = if far then 11 else 24
		for i = 1, count do
			local f = 2 * (i - 0.5) / count - 1
			-- Vary where each wave rolls over the forehead. Sample the
			-- same groups at both densities instead of reseeding by index.
			local fluct = seed + 28.7 * f
			local angle = f * (1.21 + 0.27 * puff) + 0.021 * sin(1.42 * fluct)
			local edge = p.edge.Y + ((if f > 0 then p.edge.X else p.edge.Z) - p.edge.Y) * abs(f)
			-- Adjacent bundles share a bend. Large independent oscillations
			-- used to cross three neighbouring locks and leave open loops.
			local ridge = seed + 7.1 * f + 0.31 * sin(fluct)
			local tuft = math.noise(seed, 3.37 * f, p.split)
			local tightness = math.clamp((p.curl + 0.47) * 0.73, 0, 1)
			local curl = (if wavy then 0.062 else 0.092) * (1 + 0.21 * p.curl + 0.14 * cos(fluct))
			local turnStart = 0.62 + 0.095 * tuft + 0.039 * sin(fluct)
			local cycles = 8.25 + 2.81 * tightness + 1.19 * tuft
			local carry = (0.30 + 0.58 * tightness) * (0.82 + 0.24 * sin(fluct * 0.69))
			local drop = math.clamp(
				(if wavy then 0.031 else 0.054) - 0.041 * edge + 0.024 * sin(fluct) + 0.039 * tuft,
				0.009,
				0.117
			)
			local path = {}
			for j = 0, 13 do
				local t = j / 13
				local endWeight = smooth((t - 0.66) / 0.34)
				local wave = sin(t * cycles + ridge)
				local roll = smooth((t - turnStart) / (1 - turnStart))
				local hook = (if wavy then 0.049 else 0.097) * (if sin(ridge) < 0 then -1 else 1)
				local flow = if grain then grain.Y * 0.19 else 0
				local az = angle + (0.28 * p.split + 0.16 * p.lean + flow) * (1 - t)
					+ curl * wave * smooth(4 * t) + hook * sin(roll * pi * (0.86 + carry * 0.68))
				local base = roots(az)
				-- The exposed forehead and the curls around the ears have
				-- separate lengths. Roll the tips back into the crown.
				local inset = (p.recede or 0) * (1 - smooth(abs(f))) * endWeight
				local root = math.max(base, 0.136 - 0.108 * smooth((abs(f) - 0.57) * 2.4))
				local progress = if wavy then t ^ 1.5 else smooth(math.min(1, t * 1.23))
				local y = 0.397 + (root - 0.397) * progress + inset
				local h = Geometry.skull(traits, y, az)
				local rise = loft * (0.055 + 0.011 * sin(fluct) + 0.015 * wave + 0.018 * tuft)
				local radial = v(sin(az), 0, -cos(az))
				local reach = (0.052 + 0.015 * cos(cycles * t + ridge) + 0.008 * sin(fluct)) * loft
					+ puff * (0.009 + 0.045 * abs(f) * smooth(t * 3.7) + 0.011 * wave)
				local turn = (if wavy then 0.013 else 0.056) * carry * smooth((roll - 0.47) / 0.53)
				local bend = rise * sin(t * pi * 1.09) * smooth(6 * t)
					+ puff * (0.026 + 0.011 * wave) * sin(t * pi)
				local fall = math.min(drop * (if wavy then endWeight else roll), math.max(0, y - 0.068))
				path[j + 1] = h
					+ radial * (reach * smooth(t * 3) - turn * 0.39 + 0.013 * carry * sin(pi * roll))
					+ v(0, bend - fall + turn, 0)
			end
			local width = if far then 0.048 elseif i % 4 == 0 then 0.030 else 0.020 + 0.005 * cos(fluct)
			group(path, width, i % 4 == 0)
		end
	end
	for _, guide in guides[k] or {} do
		if loose then
			break
		end
		if far and guide[1] < 22 then
			continue
		end
		local path = {}
		for j = 2, #guide do
			local b = guide[j]
			local top = smooth((b.Y - 0.233) * 4.8)
			local rel = part - ({ 0.025, 0.074, 0.157, -0.024 })[k]
			local shift = rel * bell(b.X / 0.18)
			local x = (b.X * (1 + 0.24 * (loft - 1)) - shift) * mirror
			local z = b.Z * (if k == 1 then 0.914 elseif k == 2 then 0.90 elseif k == 4 then 0.948 else 1)
				+ (loft - 1) * math.min(b.Z - 0.04, 0) * 0.17
			local lift = top * (loft - 1) * 0.085
			if k == 4 then
				x += 0.039 * mirror * top
				lift -= 0.042 * top
				x += 0.016 * mirror * top * top
				if j <= 3 then
					-- The upturned front locks emerge from inside the part.
					-- Ease them back above the brow before turning out.
					local front = smooth((-z - 0.13) / 0.095)
					z += 0.021 * front
					lift += 0.022 * front
				end
			elseif k == 1 then
				lift -= 0.029 * smooth((-z - 0.11) / 0.12) * (1 - top)
			elseif k == 3 then
				lift -= 0.015 * top
			elseif k == 2 and b.X < 0 then
				z *= 0.91
			end
			if not p.direct then
				local sx = math.clamp(abs(x) * 4, 0, 1)
				local edge = if x > 0 then p.edge.X else p.edge.Z
				local crest = if x > 0 then p.crown.X else p.crown.Z
				local delta = edge * sx + p.edge.Y * (1 - sx)
				lift += top * crest * 0.024 + (1 - top) * delta * 0.052
				local gain = math.max(0, 1 - math.abs(b.X) * 3.2)
				x += gain * (0.013 * p.lean + 0.018 * math.sin(11 * b.Y + seed) * p.curl)
				if p.category == "w" then
					lift += 0.052 * (1 - top)
					z *= 0.86
				end
			end
			if k == 2 and p.direct then
				-- Sink the bases swept back from the temples into the hairline.
				if j == 2 then
					z *= 0.84
					x *= 0.92
					lift += 0.016
				end
				x *= 1 + 0.048 * top
			elseif k == 3 then
				z *= 1 + 0.049 * top
				x -= mirror * 0.024 * top
				if p.sweep then
					local spread = sin((j - 2) * pi / (#guide - 2))
					local roll = spread * (0.024 * p.sweep.Z + 0.032 * p.sweep.X * x * 4)
					lift += roll * top
					x += spread * (0.024 * p.sweep.X - 0.032 * (1 - p.sweep.Y) * mirror)
					z -= (0.009 + 0.01 * p.sweep.Y) * spread * (1 - 0.31 * top)
				end
			end
			path[j - 1] = v(x, b.Y + lift, z)
		end
		if guide[1] < 20 then
			lock(path, math.min(0.00155, guide[1] * 0.00023), 0, 20, true)
		else
			group(path, guide[1] * (if far then 0.001 else 0.00093), true)
		end
	end
	-- The central part opens over the forehead. Start small bundles at
	-- the actual frontal hairline, then roll them out under the curtains.
	if not far and (k == 1 or k == 4) then
		for side = -1, 1, 2 do
			for i = 1, 7 do
				local phase = seed + i * 2.391 + side
				local distance = (i - 0.64 + 0.21 * sin(phase)) / 7
				local dir = side * mirror
				local az = -part * mirror * 3.8 + dir * (0.024 + distance * 0.46)
				local base, fade = roots(az)
				local y = base + fade * (0.93 + 0.15 * sin(phase))
				local rise = (0.059 + 0.037 * (1 - distance) + 0.013 * sin(phase)) * loft
				local roll = if k == 4 then 0.023 else 0
				local function arc(turn, height, radius)
					local angle = az + dir * turn
					local scalp = Geometry.skull(traits, math.min(0.384, y + height), angle)
					return scalp + v(sin(angle) * radius, 0, -cos(angle) * radius)
				end
				local path = {
					arc(0, -0.002, -0.011),
					arc(0.057, 0.031, 0.010),
					arc(0.24, rise + roll, 0.067 + 0.010 * cos(phase)),
					arc(0.51, rise * 0.74 + roll, 0.055 + 0.009 * sin(phase)),
					arc(0.77, rise * 0.17, 0.025),
				}
				lock(path, 0.0031 + 0.0014 * sin(phase), 0, 16.7 + 1.8 * cos(phase), false)
			end
		end
	end

	-- Baby hairs leave the brow in the same direction as the parting.
	-- Short strokes sit on the curve of the temple, away from the ears.
	if not far then
		local direction = if k == 3 then mirror else -mirror
		local hairs = if k >= 5 then 11 else 20
		for i = 1, hairs do
			local q = (i - 0.5) / hairs * 2 - 1
			local angle = q * 1.24
			local wave = sin(i * 4.85 + seed)
			local side = if k == 3 then direction else math.sign(q + part * 3 * mirror)
			local drift = side * (0.14 + 0.13 * wave) - 0.095 * mirror
			local path = {}
			for j = 0, 5 do
				local t = j / 5
				local az = angle + drift * t + 0.057 * sin(t * 6 + seed + i)
				local root, fade = roots(az)
				local y = root + 0.68 * fade + (0.374 - root) * t ^ 1.16
				local r = smooth(6 * t) * (0.031 + 0.013 * wave + 0.011 * sin(t * 7 + seed)) - 0.008 * (1 - t) ^ 6
				local h = Geometry.skull(traits, y, az)
				path[j + 1] = h + v(sin(az) * r, 0.013 * sin(t * pi), -cos(az) * r)
			end
			lock(path, 0.00155 + 0.0007 * wave, 0, 20 + wave, true)
		end
	end
	-- Fringe and upswept cuts follow separate paths across the scalp.
	-- The free tips cross the forehead rather than lowering the hairline.
	if k >= 5 then
		local forward = k == 5
		local count = if far then 10 else 23
		for i = 1, count do
			local f = 2 * (i - 0.5) / count - 1
			local a = f * 1.04 + 0.020 * sin(1.762 * i + seed)
			local wave = 0.57 * sin(seed + 6.2 * f) + 0.43 * sin(4.4 * i + seed)
			local parting = p.split * 0.46 + p.lean * 0.29 + 0.098 * wave
			if grain and not p.comb then
				parting += 0.18 * grain.Y * (1 - f * f)
			end
			local path = {}
			for j = 0, 6 do
				local t = j / 6
				local az = a
					+ (if forward then 1 - t else t) * parting
					+ 0.041 * sin(8 * t + i)
					+ 0.10 * sin(4 * f + seed) * sin(4.7 * t)
				if p.comb then
					az += p.comb * (t - 0.63) * (1.0 - 0.60 * f * f)
				end
				if forward then
					az += smooth((t - 0.51) / 0.49) * (0.117 * sin(seed + 3.8 * f) + 0.11 * p.lean)
				end
				local base = roots(az)
				local tip = if p.category == "f" then 0.059 elseif forward then 0.032 else 0
				if grain then
					tip *= 1 + 0.22 * grain.X * sin(i * 2.71 + seed)
				end
				if p.tip then
					tip = p.tip * (1 + 0.41 * sin(seed + 3.9 * f))
				end
				local y = if forward
					then 0.386 + (base - 0.386) * t ^ 1.46
					else base - 0.01 + (0.402 - base) * sin(1.7 * t)
				local h = Geometry.skull(traits, y, az)
				local contact = smooth((t - 0.53) / 0.47)
				local norm = v(sin(az), 0, -cos(az))
				local shape = math.max(0, 1 - f * f)
				local height = (if forward then 0.046 else 0.082) * loft * (0.74 + 0.26 * shape + 0.22 * wave)
				local sweep = if forward then 0.038 * loft * (0.88 + 0.18 * sin(seed + 2 * i)) else height * 0.64
				local distance = if forward
					then sweep * (smooth(4 * t) + 0.15 * contact - 0.28 * smooth((t - 0.73) * 3.7))
					else sweep * sin(pi * t)
				-- The hairline drops below eye level on the side. A negative
				-- allowed drop would turn a fringe into a spike above the skull.
				local drop = if forward
					then math.min(
						tip * shape * (0.81 + 0.30 * wave + 0.36 * sin(4.6 * f + seed)),
						math.max(0, base - 0.054)
					) * contact
					else 0
				local bend = if forward then sin(t * pi) * height else smooth(t * 2) * height * (1 - t ^ 4)
				bend += (0.012 * sin(4 * f + seed) + 0.009 * p.crown.Y) * (if forward then contact else sin(t * pi))
				if p.fringe then
					-- An off-centre fall, a split at the parting, and an
					-- uneven lifted ridge along the sweep of the hair.
					local cluster = sin(f * 9.2 + seed)
					local tuft = cluster + 0.24 * wave
					local crest = sin(pi * t)
					local split = bell((f - p.fringe.X) / 0.18)
					drop *= 1 + 0.34 * cluster - 0.62 * split
					drop = math.min(drop, math.max(0, base - 0.033))
					bend += p.fringe.Z * crest * (0.66 + 0.33 * tuft) * shape
					distance += 0.013 * crest + 0.007 * contact * tuft
					h += v(cos(az), 0, sin(az)) * (p.fringe.Y * 0.10 * tuft * (crest + 0.4 * contact) * shape)
					if p.drift then
						-- Fan the tips of the fringe into separated groups, retaining
						-- the same roots and a clear sight line over the eyes.
						local fan = p.drift * contact * shape
						local twirl = math.sin(6.7 * f + 0.4) + 0.18 * wave
						h += v(cos(az), 0, sin(az)) * fan * (0.023 * twirl - 0.027)
						drop = math.clamp(drop + fan * (0.017 + 0.022 * twirl), 0, math.max(0, base - 0.026))
						distance += fan * (0.015 - 0.006 * twirl)
					end
				end
				path[j + 1] = h + norm * distance + v(0, bend - drop, if forward then 0 else 0.16 * t ^ 3)
			end
			group(
				path,
				if far then 0.047 elseif p.drift then 0.023 + 0.006 * wave elseif p.fringe then 0.031 + 0.008 * wave else 0.026 + 0.004 * wave,
				false
			)
		end
	end
	-- Wisp bundles laid over the ridge of each wave. A second layer lies
	-- further back than the first, filling the volume at grazing angles.
	for sign = -1, 1, 2 do
		for i = 1, if k >= 5 or loose then 0 elseif far then 2 else 6 do
			local f = if far then i / 2 else i / 6
			local wave = sin(seed * 2 + i * 14 + sign * 3)
			local root = -part * mirror
			local sx = sign * mirror
			local crest = if k == 3
				then 0.408
				elseif k == 4 and sign < 0 then 0.461 - 0.048 * smooth((abs(part) - 0.02) / 0.07)
				elseif k == 4 then 0.445
				elseif k == 2 and p.direct then 0.412
				else 0.469
			local height = crest + (loft - 1) * 0.073 + wave * 0.011 - 0.108 * (f - 0.47) ^ 2
			local z = 0.230 * f - 0.088
			local cap = if k == 3 then 0.84 else 1
			local rise = if k == 2 then 0.011 * wave else 0
			local p0 = v(root, 0.338, -z)
			local p1 = v(root + sx * 0.066 * cap, height - (if k == 4 then abs(root) * 0.146 else 0), -z - 0.027)
			local p2 = v(sx * 0.161 + root * 0.37, height - 0.025 + rise, -z - 0.016)
			local p3 = v(sx * 0.266 * cap, 0.323 + rise, -z + 0.013)
			local p4 = v(sx * (0.282 * cap + 0.012 * wave), 0.222 + 0.044 * wave, -z + 0.075)
			local p5 = v(sx * 0.245 * cap, 0.145 + rise, -z + 0.122)
			local path = { p0, p1, p2, p3, p4, p5 }
			if k == 3 then
				if sign > 0 then
					continue
				end
				path = {
					v(-mirror * 0.131, 0.241, -z),
					v(-mirror * 0.081, height - 0.019, -z),
					v(0.054 * mirror, height + 0.016, -z - 0.026),
					v(0.209 * mirror, 0.33, -z),
					v(0.262 * mirror, 0.19, -z + 0.102),
				}
			end
			if far or i % 2 == 1 then
				lock(path, if far then 0.039 else 0.019 + wave * 0.005, 0, 17 + 1.6 * wave, false)
			else
				lock(path, 0.0014, 0.01 * wave, 20 + wave, true)
			end
		end
	end

	-- The dense underlayer and its flyaways follow the same wave. A separate
	-- straight support left a dark hem and strands hanging in mid-air at the ear.
	local curlStrength = if p.ringlets and loose then math.clamp(0.55 + 0.6 * p.curl, 0.18, 1.12) else 0
	local fullness = math.clamp(p.fullness or 0, 0, 1)
	-- The silhouette is measured including the loose ends. Leave room
	-- for them by pulling the lining in where the hair leaves the neck.
	local fallLength = if p.drape then smooth((p.drape.X - 0.125) / 0.177) else 0
	local mantle = p.mantle or 0.024
	local function curtain(az, t)
		local side = abs(sin(az))
		local phase = 12 * az + seed + 1.3 * sin(4 * az + seed)
		local bend = sin(3 * az + 1.38 * seed)
		local cycle = (12 + 4.1 * curlStrength + 1.72 * bend) * t + phase
		local roll = sin(cycle) + 0.42 * cos(1.7 * phase - 12 * t)
		local release = smooth(t * 3.2)
		local ends = smooth((t - 0.55 - 0.047 * bend) / 0.40)
		local extra = curlStrength * (0.018 + 0.032 * side + 0.009 * roll)
		local spread = fullness * (0.047 + 0.072 * side + 0.008 * roll) * (0.48 + 0.52 * sin(pi * t))
		local body = 0.006 + mantle * 0.77 + extra + 0.005 * roll + spread
		local radius = body * release * (1 - ends * (0.28 + 0.17 * fallLength)) - 0.007 * (1 - release)
		local crop = 0.024 * sin(phase) + 0.011 * cos(phase * 2.4) + (0.048 + 0.02 * bend) * side ^ 5
		return radius, crop
	end

	-- Long sides have an opaque inner curl under the translucent tips.
	-- A second surface returns towards the neck so that the light cannot
	-- shine through the roots when viewed from the front or from below.
	if p.drape then
		local drop = p.drape
		local chart = if far then nil else "fiber"
		local tracks, steps = if far then 14 else 22, if far then 3 else 5
		if curlStrength > 0 then
			tracks, steps = if far then 18 else 38, if far then 5 else 10
		end
		local outer, inner
		for row = 0, steps do
			local t = row / steps
			local nextOuter, nextInner = {}, {}
			for j = 0, tracks do
				local f = 2 * j / tracks - 1
				local side = abs(f)
				local az = pi + f * (2.05 - 0.37 * smooth(t * 2.4) + 0.06 * sin(7 * t + seed))
				if curlStrength > 0 then
					az = pi + f * (2.11 - 0.28 * smooth(t * 2.4) + 0.034 * sin(12 * t + seed))
				end
				local phase = az * 14 + seed
				local ripple = sin(phase + 10 * t) + 0.41 * cos(2.4 * phase - 8 * t)
				local support, crop = curtain(az, t)
				local endY = -drop.X + 0.048 + crop + 0.024 * side ^ 5
				local y = 0.292 + (endY - 0.292) * t
				local radial = v(sin(az), 0, -cos(az))
				local fall = smooth(t * 2.2)
				local h = Geometry.skull(traits, math.max(y, -0.024), az)
				local pos = v(h.X, y, h.Z + t * t * drop.Z)
				local radius = support - 0.022 * side ^ 10
				local inside = 0.006 + (0.021 + 0.43 * mantle) * fall * (1 - smooth((t - 0.65) / 0.35))
				local u = 0.5 + 0.41 * f
				local a = point(pos + radial * radius, 13 + 2.5 * ripple, u, t)
				local b = point(pos + radial * (radius - inside), 9 + ripple, u, t)
				g.points[a].normal = (radial - v(0, 0.22, 0)) * 12
				g.points[b].normal = (-radial - v(0, 0.35, 0)) * 12
				g.points[a].hairWeight = t * t
				g.points[b].hairWeight = t * t
				nextOuter[j], nextInner[j] = a, b
				if row > 0 and j > 0 then
					g:face(outer[j - 1], outer[j], a, chart)
					g:face(outer[j - 1], a, nextOuter[j - 1], chart)
					g:face(inner[j - 1], b, inner[j], chart)
					g:face(inner[j - 1], nextInner[j - 1], b, chart)
					if row == steps then
						g:face(nextOuter[j - 1], a, b, chart)
						g:face(nextOuter[j - 1], b, nextInner[j - 1], chart)
					end
				end
				if row > 0 and (j == 0 or j == tracks) then
					g:face(outer[j], a, b, chart)
					g:face(outer[j], b, inner[j], chart)
				end
			end
			outer, inner = nextOuter, nextInner
		end
	end

	-- Side and nape guides start in the crown, sweep behind the pinna
	-- and turn out only at the tips. Leave space for the exposed ear.
	local count = if far then 5 elseif k >= 5 then 9 elseif k == 3 then 11 else 14
	for sign = -1, 1, 2 do
		for i = 1, count do
			local f = (i - 0.64) / count
			local phase = seed + sign * 2.52 + i * 7.31
			local angle = 1.02 + 2.17 * f + 0.034 * sin(phase * 2.63)
			local back = smooth((angle - 1.6) / 0.53)
			local sway = if k == 2 then 0.16 elseif k == 1 then 0.106 else 0.029
			local fadeBottom, band = roots(sign * angle)
			local root = fadeBottom + band * ((if k == 3 or k >= 5 then 0.83 else 0.51) + 0.14 * sin(phase))
			if p.grade then
				root = math.max(root, 0.014 + 0.017 * cos(angle))
			end
			local start = 0.376 + 0.020 * cos(phase)
			local path = {}
			-- A long parting clears the ear and falls under gravity. Keep
			-- the same strand budget, roots, UVs and follicle weights as the
			-- other side locks. Vary the ends so there is no straight hem.
			local drape = p.drape
			-- A long curl turns around the guide, instead of waving along
			-- just one axis. Only the guide changes, not the triangle count.
			local spiral = curlStrength
			local lane = 1.43 + 1.71 * f
			local stream, pitch, twist, tip
			if drape then
				stream = seed + sign * lane * 6.7 + 0.41 * cos(phase)
				pitch = 8.3 + 5.2 * spiral + 1.92 * sin(phase * 2.3)
				twist = if sin(stream * 1.8) < 0 then -1 else 1
				local _, crop = curtain(sign * lane, 1)
				tip = -drape.X + crop + 0.014 + 0.025 * sin(phase)
			end
			local steps = if spiral > 0 then 14 else 7
			for j = 0, steps do
				local t = j / steps
				if drape then
					local angleAt = lane - 0.67 * (1 - smooth(t * 1.6))
					local ring = pitch * t + stream + 0.54 * sin(t * 7.8 + phase)
					local grown = smooth(t * 3.1)
					local turn = spiral * grown * (1 - 0.32 * back) * (0.73 + 0.28 * cos(phase))
					local az = sign * (angleAt + 0.056 * sin(stream + 7 * t) + twist * 0.102 * turn * cos(ring))
					local support = curtain(az, t)
					local y = start + (tip - start) * t ^ 1.14
					local head = Geometry.skull(traits, math.max(y, -0.024), az)
					local roll = drape.Y * 0.48 * sin(ring) + 0.006 * cos(t * 9 + phase)
					local flick = smooth((t - 0.65) / 0.35) * (0.018 + 0.016 * sin(phase + 0.71))
					local out = support + grown * (0.012 + roll) + flick + turn * 0.015 * sin(ring)
					y += 0.017 * turn * cos(ring)
					path[j + 1] = v(head.X + sin(az) * out, y, head.Z - cos(az) * out + drape.Z * t * t)
					continue
				end
				local az = sign
					* (angle - (1 - t) * (if k == 3 then 0.85 else 0.46) + sway * sin(phase + t * 9) * sin(t * pi))
				local y = start + (root - start) * t ^ 1.47
				local fall = length * back * (0.041 + 0.018 * sin(phase)) * t ^ 3
				local h = Geometry.skull(traits, math.max(y, -0.16), az)
				local body = if k >= 5 then 0.028 elseif k == 3 then 0.017 elseif k == 2 then 0.061 else 0.048
				local ripple = if waved then 0.014 * sin(phase + 12 * t) else 0.005 * sin(phase + 5 * t)
				local fly = length * (0.024 + 0.011 * sin(phase)) * smooth((t - 0.66) * 3) * back
				local thickness = (body + ripple) * loft * smooth(t * 3.1) * (1 - 0.89 * smooth((t - 0.64) * 3.2))
					+ fly
				local outward = v(sin(az), 0, -cos(az))
				path[j + 1] = h + outward * thickness + v(0, 0.038 * sin(pi * t * 1.6) * (1 - t) - fall, 0)
			end
			local width = if drape
				then math.clamp(mantle * 0.64, 0.013, 0.026) * (if far then 1.82 else 1)
				elseif far then 0.054
				elseif k == 3 then 0.017
				else 0.023
			group(path, width * (0.96 + 0.21 * sin(phase)), false)
		end
	end
	-- Shorter overlapping locks leave the scalp just above the ear.
	-- Let only the very tips turn out behind it, following the nape.
	if not far then
		local countPerSide = if k >= 5 or loose then 8 else 15
		for sign = -1, 1, 2 do
			for i = 1, countPerSide do
				local phase = 2.39 * i + seed + sign
				local angle = 1.08 + 2.03 * (i - 0.33 + 0.24 * sin(phase)) / countPerSide
				local root, band = roots(angle * sign)
				local back = smooth((angle - 1.65) / 0.55)
				local finish = root + band * (0.53 + 0.18 * sin(phase))
				if p.grade then
					finish = math.max(finish, -0.011 * back)
				end
				local path = {}
				for j = 0, 5 do
					local q = j / 5
					local hook = smooth((q - 0.65) / 0.35) * back * length
					local az = sign * (angle - 0.18 * (1 - q) + 0.031 * sin(4.5 * q + phase) - 0.08 * hook)
					local y = finish + (0.14 + 0.047 * cos(phase)) * (1 - q)
					local radius = (0.019 + 0.022 * back * length) * sin(q * 2.77)
						- 0.008 * (1 - q)
						+ hook * (0.033 + 0.013 * sin(phase))
					local fall = hook * (0.025 + 0.013 * cos(phase))
					path[j + 1] = Geometry.skull(traits, y, az) + v(sin(az) * radius, -fall, -cos(az) * radius)
				end
				lock(path, 0.008 + 0.004 * sin(phase) + 0.006 * length * back, 0, 16 + cos(phase), false)
			end
		end
	end
	-- Break the last row into individual tapered hairs. The undercoat
	-- returns into the head instead of ending in a saw-tooth silhouette.
	if not far and length > 0.27 and not p.grade then
		for i = 1, 62 do
			if #g.faces + 40 > 19220 then
				break
			end
			local a = math.pi + 1.94 * ((i - 0.5) / 62 - 0.5)
			local root, span = roots(a)
			local nape = root + span * 0.72
			local path = {}
			local phase = seed + 4.177 * i
			for j = 0, 5 do
				local q = j / 5
				local az = a - 0.067 * (1 - q) + 0.029 * sin(4 * q + phase)
				local y = math.max(-0.15, nape + 0.125 * (1 - q))
				local scalp = Geometry.skull(traits, y, az)
				local bend = (0.007 + length * 0.042) * sin(2.04 * q)
					+ 0.007 * sin(q * 5 + phase)
					- 0.011 * (1 - q)
				path[j + 1] = scalp
					+ v(sin(az) * bend, -q * q * length * (0.026 + 0.016 * cos(phase)), -cos(az) * bend)
			end
			lock(path, 0.0012 + 0.00045 * cos(phase), 0.0002, 20.1 + 2.71 * sin(phase), true)
		end
	end
	if p.band and not far then
		-- Behind the ears, let the swept hair emerge below the band.
		for i = 1, 21 do
			local phase = 2.4 * i
			local a = pi + 2.63 * ((i - 0.5) / 21 - 0.5)
			local path = {}
			for j = 0, 7 do
				local t = j / 7
				local q = a + 0.085 * sin(5.3 * t + phase) * t
				local h = 0.088 - 0.176 * t
				local side = sin(q)
				local wave = 0.012 + t * (0.057 + 0.02 * sin(7 * t + phase))
				path[j + 1] = Geometry.skull(traits, h, q)
					+ v(side * wave, -(0.104 + 0.023 * cos(phase)) * t ^ 2, -cos(q) * wave)
			end
			lock(path, 0.024 + 0.003 * sin(phase), 0, 18 + cos(phase), false)
		end
	end
	if not far then
		Blend.follicles(g, traits, scale, color, point, if p.grade then 1540 else 910)
	end
end

return table.freeze(Flow)
