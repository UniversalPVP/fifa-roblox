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
local function strand(g, scale, ink, path, steps, flat, tone)
	local track = if g.fibers then {} else nil
	local points, widths = {}, {}
	for k = 0, steps do
		points[k], widths[k] = path(k / steps)
	end
	local previous, side
	for k = 0, steps do
		local dir = (points[math.min(steps, k + 1)] - points[math.max(0, k - 1)])
		dir = if dir.Magnitude < 1e-6 then Vector3.yAxis else dir.Unit
		local axis = side or Vector3.xAxis
		local tangent = axis - dir * dir:Dot(axis)
		if tangent.Magnitude < 0.001 then
			tangent = dir:Cross(if abs(dir.Y) < 0.8 then Vector3.yAxis else Vector3.zAxis)
		end
		side = tangent.Unit
		local normal = side:Cross(dir)
		local u = k / steps
		local ring = g:ring(4, function(a)
			local p = points[k] + (side * cos(a) + normal * flat * sin(a)) * widths[k]
			local light = tone + 0.10 * cos(a + 5 * u) + 0.08 * sin(u * pi) - 0.12 * (1 - u) ^ 3
			return p * scale, ink(light)
		end)
		if track then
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

-- Short, layered twists. The longest fringe originates above the hairline,
-- the crown stands more upright, and the exposed temples keep their taper.
local function twists(g, scale, ink, cap, far)
	local layers = if far
		then { { 16, 0.27, 0.11 }, { 10, 0.61, 0.09 } }
		else {
			{ 45, 0.146, 0.105 },
			{ 43, 0.220, 0.119 },
			{ 51, 0.306, 0.126 },
			{ 46, 0.435, 0.123 },
			{ 33, 0.516, 0.117 },
			{ 36, 0.635, 0.101 },
			{
				20,
				0.783,
				0.079,
			},
		}
	for row, layer in layers do
		for i = 1, layer[1] do
			local n = i * 23.46 + row * 8.224
			local a = 2 * pi * (i + 0.315 * row + 0.17 * cos(n)) / layer[1]
			local front = math.max(cos(a), 0)
			local h = layer[2] + 0.051 * sin(3.2 * n) + 0.046 * (1 - front) * (1 - layer[2])
			local root = cap(a, math.min(0.95, h))
			local radial = v(sin(a), 0, -cos(a))
			local tangent = v(cos(a), 0, sin(a))
			local fall = (0.115 - 0.016 * front + 0.041 * sin(n * 6.05)) * (1 - smooth((h - 0.19) / 0.58))
			local direction = (0.041 + 0.052 * sin(n * 9.24))
			local length = layer[3] * (0.81 + 0.34 * cos(n * 4.9))
			local radius = if far then 0.018 else 0.0105 + 0.0029 * cos(n * 1.56)
			strand(g, scale, ink, function(t)
				local curl = 0.0025 * sin(10 * t + n) + 0.001 * sin(18 * t + 3 * n)
				local drop = if row == 1 then 0.020 * front else 0
				local distance = length * t * (0.21 + 0.47 * h) + 0.011 * sin(t * pi) + curl - 0.011
				local lift = (0.004 + 0.020 * h) * sin(pi * t) + t * (0.027 * h - 0.010) - t * t * (drop + fall)
				local p = root
					+ radial * distance
					+ tangent * (direction * t + curl + 0.005 * sin(8 * t + n))
					+ v(0, lift + 0.005 * sin(9 * t + n), 0)
				return p, radius * (0.94 + 0.10 * cos(19 * t + n)) * (1 - 0.91 * t ^ 4)
			end, if far then 4 else 6, 0.72, 0.57 + 0.062 * sin(n))
		end
	end
end
-- Tapered ridges use the same flow as the underlying cap. This avoids
-- round tubes lying on the forehead and broken ends at the parting.
local function sweep(g, scale, ink, cap, style)
	local count = if style == 34 then 66 else 82
	for i = 1, count do
		local a = (i - 0.5) / count * 2 * pi
		local seed = i * 67.32
		local front = math.max(cos(a), 0)
		local width = (0.024 + 0.011 * cos(seed)) * (1 + 0.28 * front)
		local length = math.min(0.96, 0.42 + 0.45 * front + 0.13 * cos(seed * 4))
		local previous
		local track = {}
		for k = 0, 9 do
			local t = k / 9
			local curve = if style == 34 then (0.57 - 0.16 * sin(a)) * t else 0.30 * sin(a) * t + 0.12 * t
			local q = a + curve + 0.028 * sin(6 * t + seed)
			local u = (if style == 34 then 0.031 + 0.13 * (1 - front) else 0) + t * length * 0.95
			local lift = (0.0016 + 0.005 * front + 0.002 * cos(seed)) * sin(pi * t) ^ 0.74
			local row = {}
			for j = -1, 1 do
				local angle = q + width * j * (0.3 + 0.72 * sin(pi * t))
				local p = cap(angle, u)
				local dir = v(sin(angle) * (1 - u), 0.15 + u, -cos(angle) * (1 - u)).Unit
				local offset = lift * (1 - 0.89 * abs(j)) - 0.003 * t ^ 5
				local tip = (0.003 + 0.007 * front * abs(sin(seed))) * (1 - t) ^ 6
				local pos = p + dir * offset - v(0, tip, 0)
				row[j + 2] =
					g:point(pos * scale, ink(0.49 + 0.12 * cos(seed) - 0.09 * abs(j) + 0.05 * sin(seed + t * 9)))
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
	if far then
		return
	end
	for i = 1, 17 do
		local phi = i * 2 * pi / 17
		strand(g, scale, ink, function(t)
			local a = phi + 2.17 * t
			local r = 0.051 + 0.047 * sin(pi * t) - 0.031 * t ^ 4
			return v(cos(a) * r, 0.115 + 0.84 * sin(a) * r, 0.475 + 0.081 * t), 0.002 + 0.008 * sin(pi * t)
		end, 8, 0.50, 0.53 + 0.11 * cos(i * 13))
	end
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
	if coiled and not far then
		-- Small curls over the textured crown only. Two buried ends per
		-- tuft, no solid perimeter anywhere along the fade.
		local rng = Random.new(5761)
		for i = 1, 2680 do
			local a = i * 2.39996 + rng:NextNumber(-0.019, 0.019)
			local y = 0.402 - (i / 2680) * (0.202 - 0.03 * abs(sin(a)) + 0.075 * smooth(-cos(a)))
			local p = Geometry.skull(traits, y, a)
			local normal = v(sin(a), 0.12 + smooth((y - 0.21) / 0.2) * 2.5, -cos(a)).Unit
			local tangent = v(cos(a), 0, sin(a))
			local tilt = normal:Cross(tangent)
			local h = rng:NextNumber(0.00065, 0.0038)
			local shade = rng:NextNumber(0.36, 0.66)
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
	local function cap(a, u)
		local s, c = sin(a), cos(a)
		local front = math.max(0, c)
		local start = hairline(style, a)
		if (brushed or style == 99) and not far then
			start += smooth((abs(atan(s, c)) - 0.89) / 0.46) * (if brushed then 0.147 else 0.065)
		end
		if coiled then
			start = if far
				then 0.154 - 0.088 * smooth((abs(atan(s, c)) - 0.89) / 0.32) - 0.143 * smooth((-c - 0.15) / 0.82)
				else 0.195 + 0.036 * abs(s) - 0.078 * smooth(-c)
		end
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
			density = smooth((y - 0.088 + 0.095 * front) / 0.13) * smooth(0.21 + u * 12)
			local lock = cos(17 * a - 10 * u + 0.52 * sin(a * 3 + 7 * u))
			local part = math.exp(-((s + 0.67 - 0.32 * u) / 0.082) ^ 2) * front
			rise = top * (0.032 + (0.064 * front + 0.012 * lock - 0.029 * part) * sin(pi * u))
			rim = -0.013 + density * (0.020 + 0.005 * lock - 0.005 * part)
			tint = 0.43 + 0.081 * lock - 0.14 * part + 0.04 * jitter
			drift = 0.028 * top * u
		elseif tied then
			density = smooth(0.23 + u * 16)
			local groove = sin(34 * a - 4 * u + 2 * sin(4 * a + u * 6))
			rim += weight * (0.013 + 0.003 * groove)
			rise = top * (0.021 + 0.019 * front * sin(pi * u) + 0.003 * groove)
			tint = 0.51 + 0.09 * groove + 0.068 * sin(15 * a - 4 * u) - 0.12 * (1 - weight)
		else
			density = smooth((y - 0.017 + 0.073 * front) / 0.16) * smooth(0.11 + u * 11)
			rise = top * (0.033 + 0.007 * jitter)
			rim += density * (0.022 + 0.004 * jitter)
			tint = 0.37 + 0.067 * jitter
		end
		local side = (1 - u * u)
		local embed = smooth(u / 0.092)
		local radius = (rim * embed - 0.006 * (1 - embed)) * side
		local outer = v(s * radius + drift, rise * embed, -c * radius)
		return p + outer,
			ink(
				tint,
				(1 - density)
					* (
						if tied
							then 0.31
							elseif coiled then (if far then 0.45 else 0.108)
							elseif style == 99 then 0.11
							else 0.09
					)
			)
	end
	local n = if far then 24 elseif coiled then 108 else 76
	local steps = if far then 7 elseif coiled then 35 else 17
	local last
	for k = 0, steps do
		local ring = g:ring(n, function(a)
			local p, tint = cap(a, k / steps)
			return p * scale, tint
		end)
		if last then
			g:sew(last, ring, if far then nil else "fiber")
		else
			-- Roll the perimeter into the scalp instead of spanning the hairline
			-- with a fan that can emerge through the forehead or the temples.
			local inside = g:ring(n, function(a)
				local p = cap(a, 0)
				return (p - v(sin(a), -0.3, -cos(a)) * 0.016) * scale, ink(0.33, 0.15)
			end)
			g:sew(inside, ring, if far then nil else "fiber")
		end
		last = ring
	end
	g:cap(last, true)
	if style == 99 then
		twists(g, scale, ink, cap, far)
	end
	if not far and (brushed or tied) then
		sweep(g, scale, ink, cap, style)
	end
	if tied then
		tie(g, scale, ink, far)
	end
end
-- Catalogue cuts use the same anatomical stations and pigment ramps.
Hair.hairline = hairline
Hair.palette = palette
return table.freeze(Hair)
