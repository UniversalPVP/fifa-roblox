-- Photo-directed grooms, in head space. A section is sampled in the
-- same coordinates for the backing, the roots and both levels of detail.
-- Positive azimuth points to the viewer's left.
local Sections = {}
local v = Vector3.new
local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi
local function ease(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function Sections.surface(d, traits, roots, skull)
	return function(a, t)
		local cs = cos(a)
		local line, width = roots(a)
		local start = math.max(-0.049, line + width * (0.62 + 0.057 * sin(17 * a)))
		local r = math.clamp(t, 0, 1) * 1.57
		local y = start + (0.410 - start) * sin(r)
		local h = skull(traits, y, a)
		local front = ease((cs + 0.12) / 0.88)
		local side = 1 - front
		local ridge = ease((y - 0.108) / 0.182)
		local root = ease(t * 5.2)
		local x = -h.X
		local along = ease((0.16 - h.Z) / 0.225)
		local seam = 0
		if d.part and d.fringe ~= "shag" then
			local cut = x - d.part * (0.28 + 0.72 * along) + 0.004 * sin(39 * h.Z)
			seam = math.exp(-(cut * cut) / 0.00042) * along
		end
		local rough = 0.49 * sin(11 * a + 12 * t)
			+ 0.31 * cos(19 * a - 6 * t + sin(25 * t))
			+ 0.2 * sin(29 * a + 5 * t)
		local curl = d.form == "ringlets" or d.fringe == "wings" or d.fringe == "shag"
		local grain = sin(17 * a + 2.7 * sin(12 * t)) * cos(21 * t + 1.6 * sin(8 * a))
		local lobe = (rough * (if curl then 0.022 else 0.006) + (if curl then 0.021 else 0.002) * grain) * cos(r)
		local shape = (1 - 0.7 * seam) * (0.72 + 0.28 * along) * (1 + 1.6 * d.bias * x)
		local fill = d.swell * (0.10 + 0.90 * ridge) * (1 + side * 0.19) + (if curl then 0.018 * ridge else 0)
		local normal = v(h.X * 1.28, y - 0.104, h.Z - 0.035).Unit
		local body = (0.005 + fill + lobe) * root * (1 - 0.45 * seam) - 0.008 * (1 - root)
		local loft = root * ridge * shape * d.height
		local pos = h
			+ normal * body
			+ v(-d.drift * 0.21, loft * (0.52 + 0.48 * sin(r)), -front * 0.014) * ridge * root * cos(r)
		pos += v(0, (loft - d.swell * 0.46) * sin(r) * root, -0.01 * front * root * cos(r))
		if d.flare then
			-- Broaden the temple and its root support together. This arc
			-- returns into the head at the ear and at the crown.
			local ripple = sin(8 * a + 2.7 * sin(7 * t)) * cos(12 * t + a)
			local fan = d.flare * sin(a) * sin(pi * t) * (1 + .21 * ripple)
			pos += v(fan, -.4 * math.abs(fan) + .014 * ripple * root * cos(r), 0)
		end
		local shade = 11
			+ 5.2 * root
			+ (2.8 * rough + (if curl then 3.9 else 1.45) * grain) * cos(r)
			+ 1.8 * t
			- seam * 4
		return pos, shade, normal
	end
end

-- Loose coils: their loops turn across the local tangent plane. Each
-- starts inside the fitted surface, curls out, then drops under gravity.
local function ringlets(d, surface, emit, far, seed)
	local count = if far then 49 else 138
	for i = 1, count do
		local phase = i * 5.437 + seed
		-- Distribute roots over the crown. Each small patch shares a
		-- growth direction, but not a common radius or winding period.
		local a = i * 2.39996 + 0.15 * cos(phase)
		local t = 0.08 + 0.84 * ((i * 0.39149 + 0.065 * cos(phase)) % 1)
		local h, _, normal = surface(a, t)
		local across = v(cos(a), 0, sin(a))
		local along = across:Cross(normal).Unit
		local support = ease((h.Y - 0.112) / 0.172)
		local radius = d.radius * (0.61 + 0.28 * support + 0.21 * sin(phase)) * (0.48 + 0.52 * support)
		local bedding = sin(3 * a + seed + t * 5) * 0.72 + 0.32 * cos(phase)
		local turn = if bedding > 0 then -1 else 1
		local rotation = 3.8 + 3.75 * abs(sin(phase * 2.73))
		local fall = (d.cascade or 0) * ease((0.55 - cos(a)) * 2) * (1 - ease(t * 2.1))
		local skew = sin(phase * 1.65)
		local path = {}
		for j = 0, 15 do
			local f = j / 15
			local angle = phase + turn * (rotation * f + 0.56 * sin(5 * f + phase) * f)
			local arc = sin(f * (2.61 + 0.31 * sin(phase)))
			local width = radius * ease(f * 6) * (0.92 + 0.19 * cos(f * 8 + phase))
			local offset = across * (width * (cos(angle) + 1.04 * bedding * f))
				+ along * (width * (sin(angle) * (0.56 + 0.28 * skew) + (0.62 + 0.42 * skew) * f))
			path[j + 1] = h
				+ normal * (-0.017 + arc * (0.017 + radius * 1.13))
				+ offset
				- v(d.drift * radius * f, (0.013 + 0.024 * sin(phase)) * f * f * support + fall * f, 0)
		end
		emit(path, if far then 0.035 else 0.0092 + 0.0032 * sin(phase), i % 4 == 0)
	end
	-- A second row rolls forward over the hairline, with a different
	-- length on each side. Gaps here reveal roots, not an empty shell.
	local n = if far then 10 else 21
	for i = 1, n do
		local q = (2 * i - 1) / n - 1
		local phase = seed * 5.6 + 3.99 * i
		local a = 1.02 * q + 0.074 * sin(phase * 2.24)
		local h = surface(a, 0.149 + 0.077 * cos(phase))
		local front = v(sin(a), 0, -cos(a))
		local right = v(cos(a), 0, sin(a))
		local r = d.radius * (0.86 + 0.25 * sin(phase))
		local notch = if d.opening then math.exp(-((q + d.opening * 4) ^ 2) * 9) else 0
		local drop = d.fall * (0.95 + 0.35 * cos(phase * 2.6) - 0.58 * notch)
		local path = {}
		for j = 0, 15 do
			local f = j / 15
			local angle = (if sin(phase) > 0 then 1 else -1)
				* ((4.28 + 1.64 * cos(phase * 2.7)) * f + 1.98 * cos(phase) + 0.43 * f * sin(6 * f + phase))
			local out = ease(f * 3.1)
			path[j + 1] = h
				+ front * (-0.021 + out * (0.049 + 0.008 * cos(phase) + 0.023 * sin(pi * f)))
				+ right * (r * (sin(angle) + f * (q * .62 + .65 * cos(phase))) * out)
				+ v(0, (r * cos(angle) * (.63 + .20 * sin(phase)) - drop) * out - 0.026 * f, 0)
		end
		emit(path, if far then 0.026 else 0.0072 + 0.0019 * sin(phase), i % 2 == 0)
	end
end

-- Broken crop, short brush, or an asymmetric fringe. Upper layers
-- overlap the shorter ones instead of ending in a straight clipper line.
local function crop(d, surface, emit, far, seed)
	local n = if far then 15 else 27
	local rows = if far then 3 else 4
	local sharp = d.fringe == "spikes" or d.fringe == "brush"
	for row = 1, rows do
		for i = 1, n do
			local phase = seed + 4.315 * i + 6.84 * row
			local q = ((2 * i - 1 + 0.54 * sin(phase)) / n - 1)
			local a = q * 1.14
			local path = {}
			local at = (row - 1) / rows
			local drop = d.fall * (0.87 + 0.27 * sin(phase) + 0.19 * cos(q * 6.9 + seed)) * (1 - 0.39 * abs(q))
			local drift = d.drift * (0.86 + 0.37 * cos(phase))
				+ (if sharp then 0.053 else 0.026) * sin(phase * 2.83)
			local crown = 0.27 + 0.70 * at
			for j = 0, 10 do
				local t = j * 0.1
				local x = a - drift * 3.2 * t + 0.071 * sin(t * 7 + phase) * t
				local u = crown - t * (if row == 1 then 0.233 else 0.26) + 0.022 * sin(14 * q) * t
				local h, _, normal = surface(x, u)
				local lift = d.radius * (0.81 + 0.32 * sin(phase)) * sin(t * (if sharp then 1.75 else 2.77))
				local tip = ease((t - 0.44) / 0.56)
				path[j + 1] = h
					+ normal * (lift - 0.019 + 0.031 * ease(t * 3) - 0.018 * abs(q) ^ 3)
					+ v(
						(if sharp then 0.023 else 0.039) * t * sin(phase + t * 4) - drift * 0.29 * t,
						(if row == 1 then -drop else (if sharp then 0.038 else 0.009) * cos(phase)) * tip,
						0
					)
			end
			emit(path, if far then 0.035 elseif sharp then 0.012 else 0.019, i % 4 == 0)
		end
	end
end

-- A meridian in the lateral plane, from the front to the nape. Bending
-- a guide in this coordinate system keeps it on the crown as it turns.
local function traverse(surface, lateral, arc, lift)
	local a = math.atan2(sin(lateral), cos(arc) * cos(lateral))
	local t = math.asin(math.clamp(sin(arc) * cos(lateral), 0, 1)) * 2 / pi
	local h, _, normal = surface(a, t)
	return h + normal * lift
end

local function sweep(d, surface, emit, far, seed)
	local n = if far then 23 else 44
	for row = 0, 1 do
		for i = 1, n do
			local q = (2 * i - 1) / n - 1
			local phase = i * 4.09 + row * 2.7 + seed
			local sign = if q * 0.246 > d.part then 1 else -1
			local main = sign * d.drift > 0
			local root = -q * 1.14
			local fan = (if main then 1 else 0.27) * (1 - 0.84 * q * q)
			local path = {}
			for j = 0, 15 do
				local t = j / 15
				local crest = sin(t * pi)
				local arc = 0.043 + 0.63 * row + t * (2.15 + 0.34 * sin(phase))
				local angle = root
					- sign * fan * ease(t * 2.05) * (0.17 + abs(d.drift) * 2.6)
					+ 0.037 * crest * cos(phase + 9 * t)
				local lift = -0.014 + ease(t * 6) * (0.026 + crest * fan * (0.034 + 0.015 * sin(phase)))
				local pos = traverse(surface, angle, arc, lift)
				local fore = sin(pi * ease(t * 1.79)) * fan * (1 - 0.79 * row)
				path[j + 1] = pos + v(-d.drift * fore * 0.34, 0.023 * fore, -0.037 * fore)
			end
			emit(path, if far then 0.036 else 0.018 + 0.004 * cos(phase), row == 0 and i % 2 == 1)
		end
	end
end

local function waves(d, surface, emit, far, seed)
	local n = if far then 20 else 38
	local shag, curly = d.fringe == "shag", d.fringe == "wings"
	local spread = if shag then 0.032 elseif curly then 0.031 else 0.014
	for sign = -1, 1, 2 do
		for i = 1, n do
			local phase = seed + 3.717 * i + 0.73 * sign
			local q = (i - 0.5) / n
			local start = -d.part * 3.94 * (1 - ease(q * 1.35)) + sign * (0.01 + 0.024 * sin(phase))
			local width = (if shag or curly then 1.11 elseif d.fringe == "split" then 1.04 else 1.28) + 0.115 * q
			local path = {}
			for j = 0, 15 do
				local t = j / 15
				local arc = sin(t * pi)
				local swing = t + 0.063 * arc * sin(t * 5 + phase * 0.14)
				local x = start + (sign * width - start) * swing
				local twist = sin(9 * t + phase) * arc
				local depth = 0.025 + q * 2.26 + arc * (0.34 + 0.076 * sin(phase)) + t * 0.182
				if curly or shag then
					depth += twist * 0.131
				end
				local rise = 0.019 + spread * (0.43 + 0.4 * sin(phase))
				local bend = -0.011 + ease(6 * t) * (0.019 + rise * arc)
				local tip = ease((t - 0.52) / 0.48)
				local fan = if shag
					then 0.078 + 0.027 * sin(phase)
					elseif curly then 0.066 + 0.018 * cos(phase)
					else 0.009
				path[j + 1] = traverse(surface, x, depth, bend)
					+ v(
						sign * fan * tip - d.drift * arc * 0.55,
						0.008 * arc
							+ twist * fan * 0.35
							+ (if shag then 0.085 + 0.035 * cos(phase) elseif curly then 0.04 else -0.012)
								* tip,
						-0.015 * arc + 0.054 * t * t * q
					)
			end
			emit(path, if far then 0.037 else (if shag or curly then 0.018 else 0.023) + 0.006 * sin(phase), i % 3 == 0)
		end
	end
	-- Detached ends crossing the part on the fringe only.
	if d.fringe == "curtain" then
		return
	end
	local nLocks = if far then 12 else 33
	for i = 1, nLocks do
		local phase = seed + i * 4.73
		local q = (2 * i - 1) / nLocks - 1
		local a0 = q * 0.95
		local origin = if shag then a0 * 0.47 - 0.23 else a0 * 0.41 - d.part * 2.7
		local path = {}
		for j = 0, 13 do
			local t = j / 13
			local out = ease(t * 3.8)
			local arc = sin(pi * t)
			local x = origin
				+ (a0 - origin) * ease(t)
				+ arc * (0.26 * sin(5 * t + q * 3) + 0.076 * sin(phase))
				+ (if shag then 0.23 * sin(8 * t + phase) * t else 0)
			local h, _, normal = surface(x, if shag then 0.84 - 0.78 * t else 0.52 - 0.46 * t)
			local endCurl = (if curly then 0.026 else 0.013) * sin(7 * t + phase)
			local reach = (if shag then 0.91 elseif curly then 0.33 else 0.73) + 0.18 * cos(phase)
			path[j + 1] = h
				+ normal * (-0.018 + out * (0.058 + endCurl + arc * 0.011))
				+ v(
					-d.drift * arc,
					0.017 * arc
						- d.fall * reach * (if shag then ease((t - 0.25) / 0.66) else t * t)
						+ (if curly then 0.083 else 0.016) * abs(q) * t,
					0
				)
		end
		if shag or abs(q) > 0.21 or d.fringe == "side" then
			emit(path, if far then 0.032 elseif shag then 0.021 + 0.006 * sin(phase) else 0.012, i % 3 == 0)
		end
	end
end

-- Extra landmarks on the forehead. Coordinates in millimetres of local
-- head space, from the viewer's left (-) towards the right (+).
local accents = {
	shag = {
		{
			14,
			360,
			154,
			40,
			343,
			294,
			-18,
			261,
			356,
			-105,
			206,
			348,
			-125,
			138,
			313,
			-68,
			112,
			331,
			-37,
			141,
			342,
		},
		{ -80, 348, 153, -137, 290, 295, -209, 206, 294, -302, 170, 208, -384, 190, 154, -406, 208, 108 },
		{ 104, 340, 143, 166, 290, 286, 221, 214, 287, 282, 172, 221, 352, 202, 166, 391, 225, 129 },
		{ 72, 370, 156, 38, 327, 289, 125, 249, 302, 179, 161, 311, 154, 96, 289, 122, 82, 292 },
	},
	spikes = {
		{ -13, 374, 130, -27, 401, 232, -38, 351, 289, -94, 224, 324, -102, 166, 309 },
		{ 73, 384, 104, 101, 439, 174, 107, 466, 237, 157, 493, 235 },
		{ -16, 363, 122, -81, 407, 226, -151, 434, 179, -183, 475, 186 },
	},
	loops = {
		{
			-170,
			313,
			152,
			-196,
			286,
			274,
			-209,
			218,
			292,
			-171,
			165,
			291,
			-127,
			191,
			305,
			-139,
			231,
			324,
			-167,
			220,
			329,
		},
		{ -50, 360, 144, -100, 323, 278, -104, 274, 318, -65, 246, 341, -38, 286, 335, -66, 312, 319 },
		{ 12, 337, 173, -9, 295, 314, 16, 215, 331, 60, 189, 321, 77, 217, 311, 40, 248, 323 },
		{ 66, 345, 163, 91, 281, 307, 142, 235, 311, 157, 191, 289, 113, 196, 289, 103, 236, 314 },
	},
	split = {
		{ 37, 356, 138, 63, 388, 266, -40, 318, 337, -112, 274, 319, -141, 311, 269 },
		{ 22, 335, 158, -7, 287, 282, -47, 221, 337, -105, 206, 326, -148, 255, 286 },
		{ 45, 347, 171, 11, 245, 325, -29, 205, 344, -26, 161, 339 },
		{ 60, 341, 175, 108, 360, 282, 181, 292, 271, 184, 185, 253, 217, 148, 190 },
	},
	wings = {
		{ -30, 352, 147, -104, 341, 283, -156, 270, 321, -233, 248, 251, -279, 278, 194 },
		{ 63, 371, 168, 122, 336, 299, 139, 220, 323, 204, 173, 273, 249, 206, 209, 211, 237, 258 },
		{ -92, 342, 153, -174, 310, 267, -197, 225, 279, -98, 252, 336, -89, 278, 334 },
	},
}
local function fringe(d, emit, far)
	local paths = accents[d.fringe]
	if not paths then
		return
	end
	for _, curve in paths do
		local n = if far then 1 else 5
		for k = 1, n do
			local path = {}
			for j = 1, #curve, 3 do
				local delta = if k == 1 then 0 else 0.004 * (k - 2.5)
				path[#path + 1] = v(-curve[j], curve[j + 1], -curve[j + 2]) * 0.001
					+ v(delta * sin(4 * j + k), delta * cos(j + k), delta)
			end
			emit(path, if k == 1 then 0.011 elseif k < 4 then 0.0045 else 0.002, false)
		end
	end
end

local function sides(d, surface, emit, far, seed)
	local n = if far then 21 elseif d.form == "ringlets" then 12 else 41
	local shag = d.fringe == "shag"
	local curled = d.form == "ringlets"
	for i = 1, n do
		local phase = i * 3.59 + seed
		local a = 1.04 + (i - 0.5) / n * (2 * pi - 2.08)
		local sign = if a < pi then 1 else -1
		local height = 0.67 + 0.24 * cos(phase)
		local drop = if shag then (0.132 + 0.031 * sin(phase)) * ease((0.4 - cos(a)) / 0.67)
			else (d.cascade or 0) * ease((0.49 - cos(a)) / 0.67)
		local path = {}
		for j = 0, 10 do
			local t = j * 0.1
			local u = a - sign * (0.32 + 0.2 * d.bias) * (1 - t) + 0.058 * sin(6 * t + phase)
			local at = if shag then 0.006 + height * (1 - ease(t * 1.34)) else 0.031 + height * (1 - t)
			-- A straight guide from crown to ear draws a bright pinstripe
			-- across the curls. Keep the return local to the temple or nape.
			local roll = phase + (6.2 + 1.8 * cos(phase)) * t
			if curled then
				u = a + .15 * sin(roll) * sign
				at = (.28 + .076 * cos(phase)) * (1 - t) + .038 + .041 * cos(roll)
				drop = (d.cascade or 0) * ease((.31 - cos(a)) / .74) * (.71 + .23 * cos(phase))
			end
			local h, _, normal = surface(u, at)
			local wave = sin(10 * t + phase) * (if shag then 0.035 else 0.006)
			local spread = 0.009 + 0.007 * sin(phase) + d.swell * 0.26 + wave
			if curled then
				spread = .019 + .014 * sin(roll + .7)
			end
			local tip = ease((t - 0.49) / 0.51)
			path[j + 1] = h
				+ normal * (-0.014 + 0.018 * ease(6 * t) + spread * sin(pi * t))
				+ v(
					if shag then sin(a) * (0.056 + 0.026 * tip) * ease(4 * t) else 0,
					-drop * ease((t - 0.27) / 0.6) + (if shag then 0.022 * tip else 0),
					if shag then -cos(a) * 0.059 * tip else 0
				)
		end
		-- A ribbon seen edge-on at the ear can look like disconnected
		-- triangles. Close the exposed returns only, keeping the back light.
		local wrap = shag and not far and cos(a) > -0.37
		emit(path, if far then 0.037 elseif shag then 0.022 else 0.015, i % 4 == 0, wrap)
	end
end

-- Return the back of a long cut into the nape, so that gaps between the
-- tapered lengths show the underlying hair rather than the background.
local function nape(surface, far, g, point)
	local previous
	local rows, cols = if far then 5 else 10, if far then 18 else 38
	for i = 0, rows do
		local t = i / rows
		local row = {}
		for j = 0, cols do
			local a = 1.16 + j / cols * (2 * pi - 2.32)
			local root = surface(a, 0.064 + 0.36 * t * t)
			local side = ease((0.41 - cos(a)) / 0.76)
			local envelope = ease(j / 4) * ease((cols - j) / 4)
			local thickness = (0.066 + 0.012 * cos(15 * a + 4 * t)) * envelope
			local push = -0.023 + thickness * sin(t * pi) ^ 0.52 + 0.038 * (1 - t) * envelope
			local length = side * (0.14 + 0.021 * sin(13 * a)) * (1 - ease(t)) * envelope
			local pos = root + v(sin(a) * push, -length, -cos(a) * push)
			row[j + 1] = point(pos, 14 + 2.6 * cos(a * 14 + 4 * t), 0.13 + 0.71 * j / cols, 1 - t)
		end
		if previous then
			g:sew(previous, row, if far then nil else "fiber", function(k)
				return k == cols
			end)
		end
		previous = row
	end
end

function Sections.build(d, surface, lock, far, seed, g, point)
	local serial = 0
	local function emit(path, width, detail, wrap)
		serial += 1
		local value = 17.0 + 2.6 * cos(serial * 2.57 + seed)
		lock(path, width, 0, value, false, wrap)
		if detail and not far then
			lock(path, 0.0031, width * 0.74, value + 2.2, true)
		end
	end
	if d.form == "ringlets" then
		ringlets(d, surface, emit, far, seed)
	elseif d.form == "crop" then
		crop(d, surface, emit, far, seed)
	elseif d.form == "sweep" then
		sweep(d, surface, emit, far, seed)
	else
		waves(d, surface, emit, far, seed)
	end
	if d.fringe == "shag" then
		nape(surface, far, g, point)
	end
	sides(d, surface, emit, far, seed)
	fringe(d, emit, far)
end

-- A high fastening and an expanding fan of curls, with the largest
-- loops on the outside and a smaller group hanging from the centre.
function Sections.tail(base, lock, far, seed, g, point)
	local map = if far then nil else "fiber"
	-- The attachment is angled down and out. Build the shaded interior
	-- on that same curve before distributing the individual ringlets.
	local previous
	local rows, cols = if far then 6 else 12, if far then 12 else 30
	for i = 0, rows do
		local lat = (i / rows - 0.5) * 3.02
		local ring = {}
		for j = 0, cols - 1 do
			local a = j * 2 * pi / cols
			local twist = sin(11 * a + 5 * lat) * cos(8 * lat - 3 * a)
			local r = cos(lat) * (0.208 + 0.017 * twist + 0.012 * sin(6 * a))
			local center = base + v(-0.092, -0.046 + 0.194 * sin(lat), 0.137 - 0.035 * sin(lat))
			local pos = center + v(r * sin(a), 0.009 * twist * cos(lat), -r * cos(a) * 0.74)
			ring[j + 1] = point(pos, 14 + 2.3 * twist, 0.14 + 0.72 * j / cols, i / rows)
		end
		if previous then
			g:sew(previous, ring, map)
		else
			g:cap(ring, false, map)
		end
		previous = ring
	end
	g:cap(previous, true, map)
	local n = if far then 13 else 63
	for i = 1, n do
		local a = i * 2.39996 + seed
		local r = 0.096 + 0.137 * ((i * 0.42814) % 1) ^ 0.61
		local path = {}
		for j = 0, 15 do
			local t = j / 15
			local spread = r * ease(t * 1.72)
			local turn = t * (11.4 + 3.1 * cos(2.7 * a)) + a + 0.57 * sin(6 * t + a)
			local w = (0.029 + 0.009 * cos(a)) * sin(t * 2.55)
			path[j + 1] = base
				+ v(
					spread * cos(a) + w * sin(turn) - 0.101 * ease(t * 2.35),
					-0.012 + spread * sin(a) - 0.123 * t * t + w * cos(turn),
					0.002 + t * (0.215 + 0.053 * cos(a)) + 0.019 * sin(turn)
				)
		end
		lock(path, if far then 0.038 else 0.014 + 0.004 * sin(a), 0, 17 + 1.9 * sin(a), false)
	end
end
return table.freeze(Sections)
