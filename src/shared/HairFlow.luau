-- Directional grooms in head space. A continuous underlayer carries the
-- hairline and colour, broad curved strips carry the comb direction. Each
-- strip has its own UVs along the guide so the fibre grain bends with it.
local Geometry = require(script.Parent.FootballerFaceGeometry)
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
	local k, sign, length = p.kind, orientation(p), p.nape
	return function(a)
		local x, z = -sin(a) * sign, cos(a)
		local back = smooth((0.05 - z) / 0.70)
		local front = smooth((z - 0.31) / 0.52)
		local sideburn = bell((z - 0.33) / 0.115)
		local line = 0.016 + 0.027 * bell((z + 0.07) / 0.24) - 0.046 * sideburn
		local notch = 0.019 * bell((x - p.part * 3.4) / 0.22)
		local hairline = if k == 1
			then 0.209 + notch - 0.041 * abs(x)
			elseif k == 2 then 0.217 - 0.028 * x
			elseif k == 5 then 0.166
			elseif k == 6 then 0.201
			elseif k == 3 then 0.228 + 0.019 * x + 0.028 * abs(x)
			else 0.211 + notch + 0.010 * x
		line += front * hairline - back * (0.127 + length * 0.069)
		if not p.direct then
			local outer = if x * sign < 0 then p.edge.X else p.edge.Z
			local fringe = p.edge.Y + (outer - p.edge.Y) * smooth(abs(x) * 1.5)
			line += front * 0.058 * fringe - (1 - front) * (1 - back) * p.side * 0.025
		end
		local fade = 0.024 + 0.006 * back
		if p.temple then
			local flank = (1 - front) * (1 - back * 0.58)
			line += (0.25 * front + 0.64 * flank) * p.temple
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

local function sample(path, t)
	local u = t * (#path - 1)
	local i = math.min(math.floor(u) + 1, #path - 1)
	local a, b, c, d = path[math.max(1, i - 1)], path[i], path[i + 1], path[math.min(#path, i + 2)]
	local f = u + 1 - i
	return b + (c - a + ((2 * a - 5 * b + 4 * c - d) + (3 * (b - c) + d - a) * f) * f) * (0.5 * f)
end

function Flow.build(g, scale, far, traits, color)
	Geometry.custom(g, traits, scale)
	local p = traits.flow
	local k, mirror = p.kind, orientation(p)
	local loft, length = p.volume, p.nape
	local part = p.part
	local seed = p.phase or k
	local uv = {}
	local tones = {}
	local warm = Color3.new(math.min(1, color.R + 0.38), math.min(1, color.G + 0.31), math.min(1, color.B + 0.25))
	for i = 0, 36 do
		tones[i] = if i <= 19 then color:Lerp(Color3.new(), (19 - i) * 0.041) else color:Lerp(warm, (i - 19) / 27)
	end
	local function point(x, light, u, t)
		local id = g:point(x * scale, tones[math.clamp(math.round(light), 0, 36)])
		if not far then
			uv[g.points[id].p] = Vector2.new(u, 0.12 + 0.86 * t)
		end
		return id
	end
	g.project = function(x)
		return uv[x]
	end

	local roots = traits.hairRoots or Flow.roots(p)
	local rows, cols = if far then 6 else 15, if far then 24 else 60
	local prev
	local waved = k == 1 or k == 2
	for i = 0, rows do
		local t = i / rows
		local ring = table.create(cols)
		for j = 0, cols - 1 do
			local a = 2 * pi * j / cols
			local c, s = cos(a), sin(a)
			local bottom, band = roots(a)
			local front = math.max(c, 0)
			local back = smooth((-c - 0.18) / 0.42)
			local edge = bottom + 0.55 * band
			local y = edge + (0.410 - edge) * sin(t * pi * 0.5)
			local h = Geometry.skull(traits, y, a)
			local taper = smooth(t * 6 + 0.16)
			local comb = sin(16 * a + 2.2 * sin(6 * t + seed) + 4 * t + seed)
			local tuft = comb * 0.005 + 0.004 * sin(10 * a + 9 * t + seed)
			local bulk = if k >= 5 then 0.029 elseif k == 3 then 0.015 else (if k == 4 then 0.052 else 0.061)
			local thick = loft * (bulk + (if waved then tuft * 1.6 else tuft * 0.6))
			local temple = 1 - front * front
			if not p.direct then
				thick *= 1 + 0.26 * temple * p.width + 0.12 * p.lean * s
			end
			local split = bell((h.X * mirror + part) / 0.041) * smooth((0.18 - h.Z) / 0.15)
			local lift = (thick * (1 - 0.68 * split) + 0.006) * t
			local folds = (0.004 + thick * (1 - 0.64 * front * front)) * taper * math.sqrt(1 - t * t)
			local drop = back * length * (0.038 + 0.028 * sin(14 * a + seed)) * ((1 - t) ^ 3)
			local fan = back * length * 0.026 * (1 - t) ^ 4
			-- Bridge the part towards the crown. Without this supporting
			-- volume the ridges of the high sweep end abruptly in profile.
			local roll = if k == 4 then 0.092 elseif k == 2 then 0.055 elseif k == 1 then 0.035 else 0.012
			local arch = roll * loft * smooth((y - 0.18) / 0.23) * smooth((0.07 - h.Z) / 0.20) * (1 - 0.75 * split)
			local pos = h + v(s * (folds + fan), lift - drop + arch, -c * (folds + fan + 0.31 * arch))
			local val = 14 + 2 * comb + 3 * t - 6 * split
			ring[j + 1] = point(pos, val, 0.5 + 0.132 * math.atan2(s, c) + 0.021 * sin(a * 4 + t * 6), t)
		end
		if prev then
			g:sew(prev, ring, if far then nil else "fiber")
		end
		prev = ring
	end
	g:cap(prev, true)

	local serial = 0
	local function lock(path, width, offset, accent, fine)
		serial += 1
		local steps = if far then 5 elseif fine then 9 else 12
		local n = if far or fine then 2 else 4
		local phase = seed + serial * 3.721
		local u0 = 0.15 + 0.69 * ((serial * 0.61803) % 1)
		local prior, axis
		local first = #g.points + 1
		local x0 = path[1]
		for step = 0, steps do
			local t = step / steps
			local pc = sample(path, t)
			local x1 = if step == steps then pc else sample(path, (step + 1) / steps)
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
			local baseWidth = width
				* (0.74 + 0.36 * sin(t * pi))
				* (1 - 0.986 * smooth((t - (if k == 5 then 0.76 else 0.59)) / (if k == 5 then 0.24 else 0.41)))
				* smooth(t * 7 + 0.12)
			local d = sin(pi * t)
			local pos = pc
				+ axis * (offset * (1 - 0.6 * t) + 0.003 * d * sin(t * 9 + phase))
				+ up * ((if fine then 0.013 else 0) * d + 0.0025 * sin(t * 14 + phase) * d)
			local row = {}
			for j = 0, n do
				local u = j / n * 2 - 1
				local rib = (1 - u * u) * (0.174 + 0.083 * sin(6 * t + phase)) - 0.08 * abs(u)
				local light = accent + 6 * d - 5 * u * u + 1.6 * sin(j * 4 + phase) + 1.4 * sin(11 * t + phase)
				local pt = pos + (axis * u + up * rib) * baseWidth
				row[j + 1] = point(pt, light, u0 + u * width * 1.08, t)
				if prior and j > 0 then
					local map = if far then nil else "fiber"
					g:face(prior[j], row[j], prior[j + 1], map)
					g:face(prior[j + 1], row[j], row[j + 1], map)
				end
			end
			-- Close the large waves on the inside, including the underside of
			-- the fringe seen from the opposite touchline. Share edge vertices.
			if not fine and (width > 0.019 or k >= 5) then
				local inner = point(pos - up * (baseWidth * 0.77), 12, u0, t)
				row[n + 2] = inner
				if prior then
					for j = n + 1, n + 2 do
						local rightIndex = if j == n + 2 then 1 else n + 2
						g:face(prior[j], row[j], prior[rightIndex])
						g:face(prior[rightIndex], row[j], row[rightIndex])
					end
				end
			end
			prior, x0 = row, pc
		end
		-- A broad specular band follows the head, not each individual strip.
		for idx = first, #g.points do
			local pt = g.points[idx]
			local normal = pt.normal
			if normal.Magnitude > 1e-5 then
				local radial = (pt.p - v(0, 0.091, 0.036) * scale).Unit
				pt.normal = normal.Unit + radial * (if fine then 0.84 else 1.65)
			end
		end
	end

	local function group(path, width, primary)
		local val = 17 + 1.6 * cos(serial * 1.36 + seed)
		lock(path, width, 0, val, false)
		if far then
			return
		end
		local count = if primary then 3 else 1
		for i = 1, count do
			local s = if i == 1 then -0.77 elseif i == 2 then 0.83 else 0.13
			lock(path, (if i == 3 then 0.077 else 0.164) * width, s * width, val + 4 + i * 0.72, true)
		end
	end

	for _, guide in guides[k] or {} do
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
				lift -= 0.012 * top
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
			path[j - 1] = v(x, b.Y + lift, z)
		end
		if guide[1] < 20 then
			lock(path, guide[1] * 0.001, 0, 20, true)
		else
			group(path, guide[1] * 0.001, true)
		end
	end

	-- Fringe and upswept cuts follow separate paths across the scalp.
	-- The free tips cross the forehead rather than lowering the hairline.
	if k >= 5 then
		local forward = k == 5
		local count = if far then 10 else 23
		for i = 1, count do
			local f = 2 * (i - 0.5) / count - 1
			local a = f * 1.04
			local wave = sin(seed + 4.4 * i)
			local parting = p.split * 0.36 + 0.12 * wave
			local path = {}
			for j = 0, 6 do
				local t = j / 6
				local az = a + (if forward then 1 - t else t) * parting + 0.046 * sin(8 * t + i)
				if p.comb then
					az += p.comb * (t - 0.63) * (1.0 - 0.60 * f * f)
				end
				local base = roots(az)
				local tip = if p.category == "f" then 0.080 elseif forward then 0.041 else 0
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
				local height = (if forward then 0.052 else 0.082) * loft * (0.74 + 0.26 * shape + 0.22 * wave)
				local sweep = if forward then 0.048 * loft * (0.82 + 0.30 * sin(seed + 2 * i)) else height * 0.64
				local distance = if forward then sweep * (smooth(4 * t) + 0.4 * contact) else sweep * sin(pi * t)
				local drop = if forward
					then math.min(tip * shape * (1 + 0.34 * wave), base - 0.054) * contact
					else 0
				local bend = if forward then sin(t * pi) * height else smooth(t * 2) * height * (1 - t ^ 4)
				path[j + 1] = h + norm * distance + v(0, bend - drop, if forward then 0 else 0.16 * t ^ 3)
			end
			group(path, if far then 0.047 else 0.026 + 0.004 * wave, false)
		end
	end
	-- Wisp bundles laid over the ridge of each wave. A second layer lies
	-- further back than the first, filling the volume at grazing angles.
	for sign = -1, 1, 2 do
		for i = 1, if k >= 5 then 0 elseif far then 2 else 6 do
			local f = if far then i / 2 else i / 6
			local wave = sin(seed * 2 + i * 14 + sign * 3)
			local root = -part * mirror
			local sx = sign * mirror
			local crest = if k == 3 then 0.408 elseif k == 4 and sign > 0 then 0.477 else 0.455
			local height = crest + (loft - 1) * 0.073 + wave * 0.009 - 0.108 * (f - 0.47) ^ 2
			local z = 0.230 * f - 0.088
			local cap = if k == 3 then 0.84 else 1
			local rise = if k == 2 then 0.024 * wave else 0
			local p0 = v(root, 0.338, -z)
			local p1 = v(root + sx * 0.066 * cap, height, -z - 0.027)
			local p2 = v(sx * 0.161 + root * 0.37, height - 0.025 + rise, -z - 0.016)
			local p3 = v(sx * 0.266 * cap, 0.323 + rise, -z + 0.013)
			local p4 = v(sx * (0.300 * cap + 0.027 * wave), 0.202 + 0.044 * wave, -z + 0.075)
			local p5 = v(sx * 0.286 * cap, 0.119 + rise, -z + 0.157)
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
				lock(path, if far then 0.048 else 0.033, 0, 17 + 1.6 * wave, false)
			else
				lock(path, 0.005, 0.01 * wave, 25 + wave, true)
			end
		end
		if k ~= 3 and length > 0.37 then
			for i = 1, if far then 2 else 6 do
				local wave = sin(seed + 4.18 * i + sign)
				local a = sign * (1.79 + i * 0.104)
				local s, c = sin(a), -cos(a)
				local f = length
				local h = 0.061 + f * 0.146 + 0.033 * wave
				local path = {
					v(s * 0.24, 0.135, 0.34 * c),
					v(s * 0.306, 0.08, 0.045 + 0.388 * c),
					v(s * 0.289, -0.032, 0.081 + 0.382 * c),
					v(s * (0.267 + 0.025 * wave), -0.71 * h, 0.098 + 0.324 * c),
					v(s * (0.329 + 0.035 * wave), -h, 0.10 + 0.383 * c),
					v(s * (0.343 + 0.026 * wave), -h + 0.033 + 0.021 * wave, 0.125 + 0.395 * c),
				}
				lock(path, if far then 0.036 else 0.024 + 0.007 * wave, 0, 18 + wave, false)
			end
		end
	end

	-- Side and nape guides start in the crown, sweep behind the pinna
	-- and turn out only at the tips. Leave space for the exposed ear.
	local count = if far then 5 elseif k >= 5 then 9 elseif k == 3 then 11 else 14
	for sign = -1, 1, 2 do
		for i = 1, count do
			local f = (i - 0.64) / count
			local angle = 1.02 + 2.17 * f
			local phase = seed + sign * 2.52 + i * 7.31
			local back = smooth((angle - 1.6) / 0.53)
			local sway = if k == 2 then 0.214 elseif k == 1 then 0.149 else 0.029
			local path = {}
			for j = 0, 7 do
				local t = j / 7
				local az = sign
					* (angle - (1 - t) * (if k == 3 then 0.85 else 0.46) + sway * sin(phase + t * 9) * sin(t * pi))
				local root = roots(sign * angle)
				local y = 0.382 + (root - 0.382) * t ^ 1.47
				local fall = length * back * (0.075 + 0.026 * sin(phase)) * t ^ 3
				local h = Geometry.skull(traits, math.max(y, -0.16), az)
				local body = if k >= 5 then 0.032 elseif k == 3 then 0.021 elseif k == 2 then 0.080 else 0.061
				local ripple = if waved then 0.021 * sin(phase + 12 * t) else 0.005 * sin(phase + 5 * t)
				local fly = length * (0.06 + 0.032 * sin(phase)) * smooth((t - 0.66) * 3) * back
				local thickness = (body + ripple) * loft * smooth(t * 3.1) * (1 - 0.63 * smooth((t - 0.64) * 3.2))
					+ fly
				local outward = v(sin(az), 0, -cos(az))
				path[j + 1] = h + outward * thickness + v(0, 0.038 * sin(pi * t * 1.6) * (1 - t) - fall, 0)
			end
			local width = if far then 0.065 elseif k == 3 then 0.023 else 0.032
			group(path, width * (0.96 + 0.21 * sin(phase)), false)
		end
	end
end

return table.freeze(Flow)
