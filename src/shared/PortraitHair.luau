-- Four close-up grooms. All coordinates are unscaled, before the common
-- facial warp. A strand is part of the same mesh as the scalp, not a Part.
local Geometry = require(script.Parent.FootballerFaceGeometry)
local Hair = {}
local v = Vector3.new
local atan, sin, cos, abs, pi = math.atan2, math.sin, math.cos, math.abs, math.pi
local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- Hairline from the centre of the forehead via temple and ear to the nape.
local marks = { 0, 0.28, 0.62, 0.86, 1.04, 1.20, 1.37, 1.60, 1.84, 2.13, 2.50, pi }
local lines = {
	[99] = { 0.174, 0.178, 0.174, 0.159, 0.124, 0.019, 0.016, 0.034, 0.014, -0.072, -0.145, -0.169 },
	[57] = { 0.170, 0.175, 0.174, 0.151, 0.117, 0.042, 0.034, 0.051, 0.041, -0.028, -0.095, -0.117 },
	[34] = { 0.185, 0.186, 0.203, 0.179, 0.119, 0.022, 0.009, 0.038, 0.020, -0.061, -0.133, -0.158 },
	[106] = { 0.185, 0.196, 0.223, 0.201, 0.151, 0.051, 0.012, 0.026, -0.008, -0.100, -0.156, -0.198 },
}
local function hairline(style, a)
	local aa = abs(atan(sin(a), cos(a)))
	local values = lines[style]
	for i = 2, #marks do
		if aa <= marks[i] then
			local u = (aa - marks[i - 1]) / (marks[i] - marks[i - 1])
			local y = values[i - 1] + (values[i] - values[i - 1]) * (u * 0.72 + 0.28 * smooth(u))
			local grain = sin(57 * a) * 0.002 + cos(23 * a + style) * 0.002
			local asym = if style == 34
				then 0.011 * sin(4 * a)
				elseif style == 106 then 0.007 * sin(6 * a)
				else 0.003 * sin(5 * a)
			return y + grain + asym
		end
	end
	return values[#values]
end

-- Palette quantization keeps the color table small even at the hairline.
local function palette(base, skin, fadeToSkin)
	local inks, roots = {}, {}
	for i = 0, 30 do
		local u = i / 30
		local c = if u <= 0.6
			then base:Lerp(Color3.new(), 0.84 * (1 - u / 0.6))
			else base:Lerp(Color3.fromRGB(248, 227, 190), (u - 0.6) * 0.47)
		inks[i] = c
		roots[i] = base:Lerp(skin, u * (if fadeToSkin then 1 else 0.92))
	end
	return function(value, root)
		if root and root > 0 then
			return roots[math.clamp(math.round(root * 30), 0, 30)]
		end
		return inks[math.clamp(math.round(value * 30), 0, 30)]
	end
end

local Fibres = require(game:GetService("ReplicatedStorage").PleinAxe.HairFibres)
local function strand(g, scale, ink, path, steps, flat, tone, gold)
	local track = if g.fibers then {} else nil
	local points, widths = {}, {}
	for k = 0, steps do
		points[k], widths[k] = path(k / steps)
	end
	local previous, side
	for k = 0, steps do
		local dir = (points[math.min(steps, k + 1)] - points[math.max(0, k - 1)])
		dir = if dir.Magnitude < 1e-6 then Vector3.yAxis else dir.Unit
		local radial = points[k] - v(0, 0.045, 0.044)
		local axis = side or dir:Cross(radial)
		local tangent = axis - dir * dir:Dot(axis)
		if tangent.Magnitude < 0.001 then
			tangent = dir:Cross(if abs(dir.Y) < 0.8 then Vector3.yAxis else Vector3.zAxis)
		end
		side = tangent.Unit
		local normal = side:Cross(dir)
		local u = k / steps
		local ring = g:ring(4, function(a)
			local p = points[k] + (side * cos(a) + normal * flat * sin(a)) * widths[k]
			local light = tone + 0.066 * cos(a + 13 * u) + 0.064 * sin(u * pi) - 0.095 * (1 - u) ^ 3
			local shade = ink(light)
			if gold and gold > 0 then
				local tip = smooth((u - 0.71 - 0.056 * cos(a + tone * 19)) / 0.19)
				shade = shade:Lerp(Color3.fromRGB(193, 148, 88), gold * tip)
			end
			return p * scale, shade
		end)
		if track then
			Fibres.trace(
				g,
				ring,
				u,
				0.12 + ((if g.guides then #g.guides else 0) * 0.618 % 1) * 0.76,
				0.004 + widths[k]
			)
			table.insert(track, { ring[1], ring[2], ring[3] })
			for _, index in ring do
				g.points[index].hairWeight = u * u
			end
		end
		if previous then
			g:sew(previous, ring, if g.fibers then "fiber" else nil)
		else
			g:cap(ring, false)
		end
		previous = ring
	end
	g:cap(previous, true)
	if track then
		Fibres.track(g, track)
	end
end

-- The centre part opens into two banks of locs. Follow the actual
-- forehead and crown up to the bend, then release the lengths under gravity.
local function locs(g, scale, ink, cap, far)
	local count = if far then 8 else 27
	for i = 1, count do
		for side = -1, 1, 2 do
			local n = 9.137 * i + side * 4.51
			local q = (i - 0.62 + 0.27 * sin(n * 1.4)) / count
			local bank = (i - 1) % 3
			-- Open the middle part from forehead to occiput. Return towards
			-- the centre line on the back of the head, not towards the ears.
			local front = q <= 0.49
			local depth = 1 - abs(2 * q - 1)
			local bankAngle = 0.034 + 0.094 * bank + 0.022 * sin(n)
			local rootAngle = side * (if front then bankAngle else pi - bankAngle)
			local high = 0.106 + 0.87 * depth ^ 0.79 - 0.035 * bank + 0.037 * sin(n * 7.3)
			local a = side * (0.657 + 2.48 * q + 0.053 * cos(n * 2.02))
			local radius = if far then 0.029 else 0.0158 + 0.0031 * cos(n * 2.96)
			local drop = -0.338 + 0.071 * sin(n * 1.7) + 0.037 * cos(n * 0.87) + 0.056 * smooth((0.115 - q) / 0.1)
			local ease = 0.023 + 0.011 * bank + 0.006 * cos(n * 1.88) + 0.018 * sin(a) ^ 2
			local guard = smooth((1.47 - abs(a)) / 0.67)
			local bend = cap(a, 0.11) + v(sin(a), 0, -cos(a)) * ease + v(side * 0.029, 0, -0.052) * guard
			local tail =
				v(bend.X + side * (0.008 + 0.021 * sin(n)), drop, bend.Z + 0.042 * cos(n * 1.8) * (1 - guard))
			local gold = if sin(2.2 * n) > 0.17 then 0.67 + 0.23 * sin(n) else 0
			strand(g, scale, ink, function(t)
				local u = math.min(t / 0.48, 1)
				local theta = rootAngle + (a - rootAngle) * (1 - (1 - u) ^ 1.63)
				local outward = v(sin(theta), 0, -cos(theta))
				local height = high + (0.11 - high) * u ^ 1.62 + 0.064 * sin(pi * u)
				local arch = cap(theta, height)
					+ v(side * 0.029, 0, -0.052) * guard * smooth(u)
					+ outward * (ease * smooth(u) - 0.011 * (1 - u) ^ 4)
					+ v(0, 0.016 + 0.005 * cos(n), 0) * sin(math.pi * u)
				local length = (t - 0.48) / 0.52
				local fall = bend:Lerp(tail, length)
				local p = arch:Lerp(fall, smooth((t - 0.34) / 0.18))
				local waviness = 0.012 * sin(t * 11 + n) + 0.0045 * cos(t * 31 + 1.3 * n)
				local kink =
					v(waviness, 0.003 * cos(t * 23 + n), 0.011 * cos(10 * t + n) + 0.003 * sin(29 * t + n))
				local width = radius
					* (1.01 + 0.16 * sin(n + 58 * t) + 0.058 * cos(91 * t - n))
					* (1 - 0.39 * t ^ 18)
				return p + kink * smooth(t * 9), width
			end, if far then 7 else 24, 0.91, 0.51 + 0.09 * cos(n), gold)
		end
	end
end

-- The root tracks fan out from the parting. A narrow, curved ribbon
-- sits just above the scalp, returning underneath at the far end.
local function sweep(g, scale, ink, cap, style)
	local brushed = style == 34
	local count = if brushed then 84 else 102
	for i = 1, count do
		local seed = i * 67.32
		local a = (i - 0.6 + 0.23 * cos(seed)) / count * 2 * pi
		local front = math.max(cos(a), 0)
		local width = 0.017 + 0.007 * cos(seed)
		local length = math.min(0.97, 0.51 + 0.42 * front + 0.10 * cos(seed * 4))
		local previous
		local track = {}
		for k = 0, 10 do
			local t = k / 10
			local arc = sin(pi * t)
			local curve = if brushed
				then (0.52 + 0.48 * front - 0.16 * sin(a)) * t * (0.48 + 0.52 * t)
				else (0.61 * sin(a) + 0.14 * math.sign(sin(a)) * front) * t
			local q = a + curve + 0.021 * sin(6 * t + seed) * arc
			local u = t * length
			local lift = (0.0028 + (if brushed then 0.006 else 0.002) * front + 0.002 * cos(seed)) * arc
			local row = {}
			for j = -1, 1 do
				local angle = q + width * j * (0.51 + 0.55 * arc)
				local p = cap(angle, u)
				local dir = v(sin(angle) * (1 - u), 0.15 + u, -cos(angle) * (1 - u)).Unit
				local offset = lift * (1 - 0.67 * abs(j)) - 0.002 * t ^ 5
				local pos = p + dir * offset
				local shade = 0.54 + 0.07 * cos(seed) - 0.04 * abs(j) + 0.041 * sin(seed + t * 9)
				local root = smooth(1 - t * 5) * (if brushed then 0.11 else 0.72)
				row[j + 2] = g:point(pos * scale, ink(shade, root))
			end
			if previous then
				for j = 1, 2 do
					g:face(previous[j], row[j], previous[j + 1], "fiber")
					g:face(previous[j + 1], row[j], row[j + 1], "fiber")
				end
			end
			Fibres.trace(g, row, t, 0.12 + (i * 0.618 % 1) * 0.76, 0.004 + width)
			previous = row
			table.insert(track, row)
		end
		Fibres.track(g, track)
	end
end

-- Fine transitional hairs start at different heights below the dense
-- growth, then run back into it. Keep the roots fixed during a sprint.
local function hairlineFibres(g, traits, scale, ink, startAt, brushed)
	local rng = Random.new(if brushed then 3447 else 1067)
	for i = 1, 1080 do
		local a = (i + rng:NextNumber(-0.4, 0.4)) * 2 * pi / 1080
		a -= 0.54 * sin(a)
		local s, c = sin(a), cos(a)
		local base = startAt(a) + rng:NextNumber(-0.009, 0.017)
		local height = rng:NextNumber(0.018, 0.035)
		local direction = if brushed then 0.026 + 0.036 * c else 0.096 * s
		local q = a + direction + rng:NextNumber(-0.023, 0.023)
		local normal = v(s, 0.28, -c).Unit
		local across = v(c, 0, s) * rng:NextNumber(0.00052, 0.00115)
		local foot = Geometry.skull(traits, base, a) - normal * 0.0008
		local endPoint = Geometry.skull(traits, base + height, q) + normal * 0.0044
		local pigment = ink(0.51, if brushed then 0.17 else rng:NextNumber(0.42, 0.79))
		local l = g:point((foot - across) * scale, pigment)
		local r = g:point((foot + across) * scale, pigment)
		local tip = g:point(endPoint * scale, ink(rng:NextNumber(0.45, 0.68)))
		g:face(l, tip, r, "fiber")
		for id = l, tip do
			g.points[id].hairWeight = 0
			g.points[id].normal = normal
		end
	end
end

local function tie(g, scale, ink, far)
	-- Gather the nape into a low wrapped knot. Close both ends so that
	-- looking down from a replay never reveals the inside of the braid.
	local previous
	for _, r in
		{
			{ 0.316, 0.124, 0.088, 0.36 },
			{ 0.370, 0.118, 0.074, 0.47 },
			{ 0.398, 0.112, 0.040, 0.29 },
			{ 0.411, 0.111, 0.044, 0.18 },
			{ 0.417, 0.109, 0.045, 0.18 },
			{ 0.427, 0.110, 0.081, 0.40 },
			{ 0.459, 0.114, 0.091, 0.53 },
			{ 0.488, 0.119, 0.071, 0.48 },
			{ 0.504, 0.123, 0.039, 0.41 },
			{ 0.508, 0.121, 0.009, 0.29 },
		}
	do
		local ring = g:ring(if far then 10 else 30, function(a)
			local q = a + r[1] * 18
			local h = r[3] * (1 + 0.061 * sin(q * 7))
			return v(h * cos(a), r[2] - h * sin(a) * 0.92, r[1] + math.min(0.054, (r[1] - 0.316) * 0.58)) * scale,
				ink(r[4] + 0.072 * cos(q * 9))
		end)
		if previous then
			g:sew(previous, ring, if far then nil else "fiber")
		else
			g:cap(ring, false)
		end
		previous = ring
	end
	g:cap(previous, true)
	-- A tapered core keeps the locks together in side view. Its axis
	-- stays behind the nape, then sweeps around the outside of the neck.
	local function path(t)
		return v(0.165 * smooth((t - 0.17) / 0.82), 0.113 - 0.374 * t, 0.472 + 0.060 * sin(pi * t) - 0.124 * t ^ 2)
	end
	local last
	local segments = if far then 6 else 13
	for i = 0, segments do
		local t = i / segments
		local r = (0.045 + 0.020 * sin(pi * t)) * (1 - 0.86 * t ^ 4)
		local ring = g:ring(if far then 7 else 17, function(a)
			local b = a + t * 1.54
			return (path(t) + v(r * cos(b), 0, r * sin(b))) * scale, ink(0.39 + 0.076 * sin(7 * a))
		end)
		if last then
			g:sew(last, ring)
		else
			g:cap(ring, false)
		end
		last = ring
	end
	g:cap(last, true)
	local count = if far then 5 else 18
	for i = 1, count do
		local phi = i * 2 * pi / count
		strand(g, scale, ink, function(t)
			local a = phi + 1.76 * t
			local r = (0.045 + 0.024 * sin(pi * t)) * (1 - 0.54 * t ^ 3) * (1 + 0.09 * sin(i * 3.38))
			local p = path(t) + v(r * cos(a) + 0.005 * sin(10 * t + phi), -0.035 * t * cos(i * 7.2), r * sin(a))
			return p, (if far then 0.031 else 0.012 + 0.003 * sin(phi * 3)) * (1 - 0.88 * t ^ 7)
		end, if far then 6 else 15, 0.67, 0.535 + 0.061 * cos(i * 13))
	end
end

-- Shallow, overlapping wave fronts are tangent to the skin. Stagger
-- each arc independently so the waves break up over the temples.
local function waves(g, scale, ink, traits)
	for i = 1, 142 do
		local phi = 2.399963 * i
		local level = 0.212 + 0.18 * ((i * 13) % 29) / 29
		local previous
		local track = {}
		for k = 0, 4 do
			local t = k / 4
			local a = phi + (0.32 + 0.087 * sin(i)) * t
			local y = level + 0.007 * sin(7 * a + level * 37) - 0.035 * smooth(-cos(a))
			local up = v(sin(a), 0.34 + 2.55 * smooth((y - 0.185) / 0.19), -cos(a)).Unit
			local across = v(cos(a), 0, sin(a)):Cross(up)
			local center = Geometry.skull(traits, y, a)
			local row = {}
			for j = -1, 1 do
				local lift = 0.0046 * sin(t * pi) * (1 - 0.62 * abs(j)) - 0.0022
				local p = center + up * lift - across * (j * 0.006)
				local id = g:point(p * scale, ink(0.54 + 0.074 * sin(phi) - 0.082 * abs(j)))
				g.points[id].hairWeight = 0
				row[j + 2] = id
			end
			if previous then
				for j = 1, 2 do
					g:face(previous[j], row[j], previous[j + 1], "fiber")
					g:face(previous[j + 1], row[j], row[j + 1], "fiber")
				end
			end
			previous = row
			table.insert(track, row)
		end
		Fibres.track(g, track)
	end
end

function Hair.coiledRoots(a)
	local aa = abs(atan(sin(a), cos(a)))
	local temple = smooth((aa - 0.88) / 0.37)
	local nape = smooth((-cos(a) - 0.13) / 0.83)
	local line = 0.187 - 0.158 * temple - 0.14 * nape + 0.005 * sin(a * 4.36) ^ 2 + 0.0016 * cos(37 * a)
	return line, 0.037 + 0.152 * temple + 0.034 * nape
end

function Hair.build(g, scale, style, far, traits, color)
	Geometry.custom(g, traits, scale)
	local contour = traits.contour
	if style ~= 57 and contour.crest and (contour.crest ~= 0 or contour.part ~= 0) then
		local original = g.warp
		g.warp = function(point)
			local top = smooth((point.Y / scale - 0.12) / 0.31)
			return original(point + v(contour.part, contour.crest, 0) * (top * scale))
		end
	end
	g.fibers = not far
	local ink = palette(color, traits.complexion)
	local coiled = style == 57
	local brushed = style == 34
	local tied = style == 106
	g.project = function(point)
		local p = point / scale - traits.offset
		if coiled then
			return Geometry.fadeUV(p)
		end
		local a = atan(p.X, 0.044 - p.Z)
		local h = p.Y
		if abs(a) > 2.49 then
			a = math.sign(a) * 2.49 * (pi - abs(a)) / (pi - 2.49)
		end
		local comb = if brushed then -0.21 * h elseif tied then -0.11 * h * sin(a) else 0
		return Vector2.new(
			0.5 + 0.13 * a + comb + 0.011 * sin(5 * a + 11 * h),
			math.clamp(0.27 + 1.53 * h, 0.01, 0.99)
		)
	end
	if coiled and far and traits.sculptId then
		-- The broad colour and taper live on the distant head itself.
		for i = 0, 17 do
			local a = i * 2 * pi / 18
			local p = Geometry.skull(traits, 0.256 + 0.09 * sin(7 * a), a)
			local d = v(cos(a), 0, sin(a)) * 0.005
			local n = v(sin(a), 0.87, -cos(a)) * 0.002
			g:face(
				g:point((p - d - n) * scale, ink(0.47)),
				g:point((p + n + v(0, 0.008, 0)) * scale, ink(0.61)),
				g:point((p + d - n) * scale, ink(0.46)),
				"fiber"
			)
		end
		return
	end
	if coiled and not far then
		-- Small curls over the textured crown only. Two buried ends per
		-- tuft, no solid perimeter anywhere along the fade.
		local rng = Random.new(5761)
		waves(g, scale, ink, traits)
		for i = 1, 1540 do
			local a = i * 2.39996 + rng:NextNumber(-0.019, 0.019)
			local y = 0.402 - (i / 1540) * (0.202 - 0.03 * abs(sin(a)) + 0.075 * smooth(-cos(a)))
			local p = Geometry.skull(traits, y, a)
			local normal = v(sin(a), 0.12 + smooth((y - 0.21) / 0.2) * 2.5, -cos(a)).Unit
			local tangent = v(cos(a), 0, sin(a))
			local tilt = normal:Cross(tangent)
			local cluster = 0.5 + 0.5 * sin(a * 21 + sin(48 * y)) * cos(83 * y)
			local h = rng:NextNumber(0.0016, 0.0065) + 0.0046 * cluster
			local shade = rng:NextNumber(0.38, 0.7) + 0.078 * cluster
			local r = rng:NextNumber(0.002, 0.0058)
			local base = p - normal * 0.004
			local tip = p
				+ normal * h
				+ tangent * (0.004 + 0.0025 * sin(a * 7 + y * 118))
				+ tilt * 0.0021 * sin(a * 12 - y * 72)
			local x = g:point((base - tangent * r) * scale, ink(0.31))
			local z = g:point((base + tangent * r) * scale, ink(0.29))
			local y1 = g:point((tip - tilt * r * 0.54) * scale, ink(shade))
			local y2 = g:point((tip + tilt * r * 0.47) * scale, ink(shade + 0.015))
			g:face(x, y1, y2, "fiber")
			g:face(y2, y1, z, "fiber")
			for _, id in { x, z, y1, y2 } do
				g.points[id].normal = normal
				g.points[id].hairWeight = 0
			end
		end
		return
	end
	local function startAt(a)
		local aa = abs(atan(sin(a), cos(a)))
		if coiled then
			return 0.154 - 0.088 * smooth((aa - 0.89) / 0.32) - 0.143 * smooth((-cos(a) - 0.15) / 0.82)
		end
		local start = hairline(style, a)
		if style == 99 then
			start += 0.004 * sin(12 * a + 0.9 * cos(5 * a)) + 0.002 * cos(29 * a)
		end
		if brushed or style == 99 then
			-- Leave the painted fade visible below the first dense roots.
			local side = smooth((aa - 0.85) / 0.50)
			start += (if brushed then 0.018 else 0.043) + (if brushed then 0.128 else 0.044) * side
		end
		return start
	end
	local function cap(a, u)
		local s, c = sin(a), cos(a)
		local front = math.max(0, c)
		local start = startAt(a)
		local y = start + (0.410 - start) * sin(u * pi / 2)
		local p = Geometry.skull(traits, y, a)
		local top = smooth((y - 0.096) / 0.25)
		local weight = smooth(u * 7)
		local density = weight
		local rise, rim, tint = 0, 0.002 + 0.004 * weight, 0.48
		local jitter = sin(21 * a - 9 * u) * cos(8 * a + 3 * u)
		local drift = 0
		if coiled then
			density = smooth(u * 6)
			local tuft = math.noise(p.X * 82, p.Y * 91, p.Z * 82)
			rim = -0.006 + density * (0.018 + 0.006 * tuft)
			rise = density * (0.019 * top + 0.005 * tuft)
			tint = 0.46 + 0.17 * tuft + 0.047 * jitter
		elseif brushed then
			density = smooth(u * 7.5)
			local wave = cos(28 * a - 22 * u + 0.47 * sin(3 * a + 7 * u))
			local part = math.exp(-((s + 0.70 - 0.43 * u) / 0.076) ^ 2) * front
			local crest = front * (1 - 0.27 * s) * sin(pi * u)
			rise = density * top * (0.016 + 0.038 * crest + (0.004 * wave - 0.014 * part) * sin(pi * u))
			rim = density * (0.007 + 0.0027 * wave - 0.005 * part)
			tint = 0.46 + 0.055 * wave - 0.11 * part + 0.025 * jitter
			drift = 0.021 * top * u
		elseif tied then
			density = smooth(u * 7.8)
			local groove = sin(48 * a - 9 * u * s + 0.42 * sin(4 * a + u * 6))
			local part = math.exp(-((s + 0.017 * sin(8 * u)) / 0.065) ^ 2) * front
			rim = density * (0.008 + 0.0016 * groove - 0.004 * part)
			rise = density * top * (0.011 + (0.009 * front - 0.009 * part + 0.001 * groove) * sin(pi * u))
			tint = 0.54 + 0.027 * groove + 0.021 * sin(15 * a - 4 * u) - 0.045 * part
		else
			density = smooth(u * 8)
			local tuft = math.noise(p.X * 43, p.Y * 35, p.Z * 43) + 0.61 * cos(a * 22 + u * 5)
			rise = density * top * (0.015 + 0.008 * tuft + 0.002 * jitter)
			rim = density * (0.012 + 0.007 * tuft + 0.003 * jitter)
			tint = 0.37 + 0.14 * tuft + 0.052 * jitter
		end
		local side = (1 - u * u)
		local embed = smooth(u / 0.082)
		local radius = (rim * embed - 0.006 * (1 - embed)) * side
		local outer = v(s * radius + drift, rise * embed, -c * radius)
		return p + outer,
			ink(
				tint,
				(1 - density)
					* (
						if tied
							then 0.80
							elseif coiled then (if far then 0.45 else 0.108)
							elseif style == 99 then 0.12
							else 0.09
					)
			)
	end
	local n = if far then 24 else 92
	local steps = if far then 7 else 20
	local last
	for k = 0, steps do
		local ring = g:ring(n, function(a)
			local p, tint = cap(a, k / steps)
			return p * scale, tint
		end)
		if not far then
			Fibres.undercoat(g, last, ring, k / steps, style)
		end
		if not last then
			-- Roll the perimeter into the scalp instead of spanning the hairline
			-- with a fan that can emerge through the forehead or the temples.
			local inside = g:ring(n, function(a)
				local p = cap(a, 0)
				return (p - v(sin(a), -0.3, -cos(a)) * 0.016) * scale, ink(0.33, 0.15)
			end)
			g:sew(inside, ring, if far then nil else "fiber")
		elseif far then
			g:sew(last, ring)
		end
		if style == 99 and not far and k <= 4 then
			Fibres.edge(g, ring)
		end
		last = ring
	end
	if far then
		g:cap(last, true)
	else
		Fibres.crown(g, last, scale)
	end
	if style == 99 then
		locs(g, scale, ink, cap, far)
	end
	if not far and (brushed or tied) then
		sweep(g, scale, ink, cap, style)
		hairlineFibres(g, traits, scale, ink, startAt, brushed)
	end
	if tied then
		tie(g, scale, ink, far)
	end
end
-- Catalogue cuts use the same anatomical stations and pigment ramps.
Hair.hairline = hairline
Hair.palette = palette
return table.freeze(Hair)
