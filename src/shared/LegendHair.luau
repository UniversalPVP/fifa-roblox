-- Baked on the skull meridians, one reusable opaque mesh per player.
-- All directions and curls are deterministic. Nothing runs per frame.
local shared = game:GetService("ReplicatedStorage").PleinAxe
local Geometry = require(shared.FootballerFaceGeometry)
local Mesh = require(shared.GarmentMesh)
local sin, cos, pi = math.sin, math.cos, math.pi
local vec = Vector3.new
local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function shade(base, value)
	return Color3.new(math.min(1, base.R * value), math.min(1, base.G * value), math.min(1, base.B * value))
end

-- Sweep tapered asymmetric ridges. Transport the lateral axis from the
-- previous section so the highlights stay on the same side of each bend.
local function strand(g, steps, width, tint, path)
	local previous, side, prior
	local q, nextPoint = path(0), path(1 / steps)
	for i = 0, steps do
		local u = i / steps
		local before = prior or q
		local delta = nextPoint - before
		if delta.Magnitude < 0.00001 then
			break
		end
		local tangent = delta.Unit
		local normal = if side then tangent:Cross(side) else q - vec(0, 0.12, 0.04)
		local axis = normal:Cross(tangent)
		if axis.Magnitude < 0.00001 then
			break
		end
		side = axis.Unit
		local across = side:Cross(tangent)
		local w = width * (0.03 + (1 - u ^ 2) ^ 0.68) * (0.76 + 0.24 * sin(pi * u))
		local row = g:ring(3, function(a, j)
			return q + side * (w * cos(a)) + across * (w * 0.68 * sin(a)),
				shade(tint, (0.69 + 0.36 * ease(u * 2.4)) * (if j == 2 then 1.06 else 0.9))
		end)
		if previous then
			g:sew(previous, row)
		end
		previous = row
		prior, q = q, nextPoint
		if i + 2 <= steps then
			nextPoint = path((i + 2) / steps)
		end
	end
end

local function roots(year, a)
	local c, s = cos(a), sin(a)
	local front = ease((c - 0.31) / 0.42)
	local rear = ease((-c - 0.03) / 0.84)
	local drift = 0.0038 * sin(9 * a + 0.4) + 0.0026 * sin(19 * a)
	local arch = (0.193 + 0.026 * s * s) * front + 0.045 - 0.206 * rear + drift
	if year == 2000 then
		-- An M with a broad, low forelock, a pair of receding corners and
		-- denser cropped sides. The crown uses the face's tonsure gradient.
		local edge = 0.006 + 0.233 * ease((c - 0.04) / 0.66) - 0.173 * rear
		return edge + front * 0.061 * sin(2.62 * a) ^ 2 + drift, 0.032
	elseif year == 1997 then
		return arch - 0.033 + 0.019 * s * s, 0.064
	elseif year == 2004 then
		return arch - 0.017 + front * 0.024 * sin(3.1 * a) ^ 2, 0.057
	elseif year == 1970 then
		local sideburn = ease((c - 0.04) / 0.16) * (1 - ease((c - 0.27) / 0.15))
		return arch - 0.009 - 0.102 * sideburn, 0.023
	elseif year == 2005 then
		return 0.045 + 0.201 * ease((c - 0.04) / 0.89) - 0.097 * rear + drift, 0.022
	elseif year == 1992 then
		return arch + front * (0.022 + 0.021 * s * s), 0.026
	end
	return arch - (if year == 1986 then 0.037 elseif year == 1999 then 0.002 else 0.014), 0.024
end

-- Shape the continuous undercoat before arranging the outer locks. This
-- preserves the mass at the nape, even when individual tips are very fine.
local function loft(year, p, a, u)
	local rough = math.noise(18 * p.X, 19 * p.Y, 18 * p.Z)
	local top = ease((p.Y - 0.085) / 0.28)
	local rear = ease((0.2 - cos(a)) / 0.93)
	local h
	if year == 1986 then
		h = 0.058 + 0.028 * top + 0.02 * rough + 0.03 * math.noise(p.X * 6, p.Y * 6, p.Z * 6)
	elseif year == 1970 then
		rough = 0.4 * rough + math.noise(51 * p.X + 3, 60 * p.Y, 47 * p.Z)
		h = 0.009 + 0.042 * top + 0.011 * rough
	elseif year == 2005 then
		h = 0.012 + 0.008 * top + 0.004 * rough
	elseif year == 1974 or year == 1994 then
		local wave = sin(12 * a + 6 * u) * (1 - u)
		h = 0.036 + (if year == 1994 then 0.016 else 0.007) * wave + 0.01 * rough + 0.023 * rear * (1 - u)
	elseif year == 1999 then
		local part = ease(math.abs(p.X + 0.046 + 0.04 * p.Z) / 0.095)
		h = 0.019 + 0.036 * part * top + 0.009 * rough + 0.004 * sin(a * 31 + u * 7)
	else
		h = 0.01 + 0.018 * top + 0.006 * rough
	end
	return 0.002 + h * ease(u * (if year == 1986 then 4.5 else 8)), rough
end

local function tiedCurls(g, sample, rnd, base)
	-- The hair is pulled up off the temples towards a low knot. Vary
	-- the spacing at the hairline, and let neighbouring fibres converge.
	for i = 1, 62 do
		local a = (i - 0.57 + 0.53 * rnd()) * 2 * pi / 62
		local side = if sin(a) > 0 then 1 else -1
		local angle = math.acos(cos(a))
		local lift = 0.77 - 0.57 * ease(angle / pi)
		local tint = shade(base, 0.89 + 0.57 * rnd())
		strand(g, 14, 0.006 + 0.009 * rnd(), tint, function(u)
			local turn = a + side * ((pi - angle) * ease(u) + 0.047 * sin(10 * u + 2 * a))
			local p, n = sample(turn, 0.014 + 0.17 * u + lift * sin(pi * u))
			return p + n * (0.003 * sin(10 * u + a) - 0.002)
		end)
	end
	for i = 1, 70 do
		local a = i * 2.4
		local d = 0.055 + 0.102 * rnd()
		local length = 0.42 + 0.163 * rnd()
		local radius = 0.012 + 0.017 * rnd()
		local pitch = 16 + 9 * rnd()
		strand(g, 17, 0.018 + 0.02 * rnd(), shade(base, 0.9 + 0.6 * rnd()), function(u)
			local width = d * (0.47 + 0.66 * sin(pi * u))
			return vec(
				width * cos(a) + radius * sin(pitch * u + a) + 0.083 * u,
				0.115 + 0.082 * sin(pi * u) - length * u,
				0.344 + 0.164 * ease(u * 3) + width * sin(a) + radius * cos(pitch * u + a)
			)
		end)
	end
end

local function coils(g, sample, rnd, base, short)
	-- Related fibres turn together around a common axis. Keep the
	-- rolled forelock broad, with tighter coils at the temples.
	for i = 1, if short then 128 else 62 do
		local a = i * 2.39996 + rnd() * 0.11
		local u = if short then rnd() * 0.84 else (if i < 21 then 0.065 * rnd() else 0.075 + rnd() * 0.68)
		local p, n = sample(a, 0.063 + u)
		local lateral = vec(cos(a), 0, sin(a))
		local slope = lateral:Cross(n).Unit
		local fringe = 1 - ease(u * 4.3)
		local back = ease((0.61 - cos(a)) / 0.86)
		local size = if short then 0.005 + 0.004 * rnd() else 0.018 + 0.015 * rnd()
		local drop = if short then 0.012 else 0.046 + fringe * (0.064 + 0.108 * back) + 0.039 * rnd()
		local pitch = (if short then 5.3 else 5.4 + 3 * rnd()) * (if rnd() < 0.5 then -1 else 1)
		for j = 1, if short then 1 else 3 do
			local width = if short then 0.007 elseif j == 1 then 0.028 elseif j == 2 then 0.018 else 0.009
			local offset = (j - 2) * 0.014
			local phase = a + offset * 29
			strand(g, if short then 5 else 10, width, shade(base, 0.89 + rnd() * 0.49), function(v)
				local spin = phase + v * pitch
				local extent = if short then -0.003 else -0.017 + 0.048 * fringe * v + offset
				return p
					+ n * (size * (sin(v * 3.2) + 0.67 * sin(spin)) + extent)
					+ lateral * (size * cos(spin) + offset + v * 0.02)
					- slope * (v * drop)
			end)
		end
	end
end

-- Root angle, direction at the brow, fall, loft and turn of the tip.
-- A handful of guide curves sets the cut. Fibres branch along the curve
-- with different thickness, highlight, sweep and overhang.
local locks = {
	[1999] = {
		{ -0.21, -0.93, 0.079, 0.048, 0.084 },
		{ -0.11, -0.58, 0.036, 0.035, 0.028 },
		{ -0.07, 0.51, 0.148, 0.049, -0.09 },
		{ 0.04, 0.82, 0.088, 0.068, -0.06 },
		{ 0.19, 1.07, 0.099, 0.05, 0.024 },
		{ 0.38, 1.22, 0.067, 0.044, 0.036 },
	},
	[1974] = {
		{ 0.02, -0.88, 0.072, 0.028, -0.067 },
		{ 0.20, -0.63, 0.113, 0.029, -0.106 },
		{ 0.28, -0.23, 0.088, 0.026, -0.12 },
		{ 0.41, 0.02, 0.105, 0.023, -0.117 },
		{ 0.61, 0.92, 0.071, 0.024, -0.089 },
		{ 0.73, 1.29, 0.088, 0.031, 0.035 },
	},
	[1994] = {
		{ -0.36, -1.05, 0.059, 0.026, 0.11 },
		{ -0.4, -0.64, 0.084, 0.033, 0.147 },
		{ -0.24, -0.35, 0.06, 0.031, 0.069 },
		{ -0.19, 0.12, 0.119, 0.043, -0.182 },
		{ -0.05, 0.38, 0.067, 0.047, -0.14 },
		{ 0.18, 0.57, 0.112, 0.044, -0.156 },
		{ 0.31, 0.86, 0.071, 0.033, 0.063 },
		{ 0.52, 1.19, 0.09, 0.036, 0.078 },
	},
	[1992] = {
		{ -0.48, -0.74, 0.039, 0.024, 0.051 },
		{ -0.33, -0.28, 0.081, 0.034, 0.11 },
		{ -0.29, 0.03, 0.028, 0.022, 0.052 },
		{ -0.13, 0.28, 0.078, 0.038, 0.083 },
		{ 0.07, 0.54, 0.096, 0.029, 0.075 },
		{ 0.31, 0.8, 0.056, 0.021, 0.032 },
	},
}

local function sidePart(g, sample, rnd, base, year)
	local long = year == 1974 or year == 1994
	local brush = year == 1992
	local curtain = year == 1999
	local split = if curtain then -0.15 elseif year == 1974 then 0.52 else -0.34
	local tips = if curtain then Color3.fromHex("D7BD8B") elseif brush then Color3.fromHex("EAC787") else base
	local pigment = if curtain then base:Lerp(tips, 0.31) else base
	for i = 1, 92 do
		local a = (i + rnd() * 0.8) * (2 * pi / 92)
		local sign = if sin(a - split) > 0 then 1 else -1
		local side = ease((0.79 - cos(a)) / 0.65)
		local length = if long then 0.14 + 0.059 * sin(7 * a) elseif brush then 0.021 else 0.079
		local drop = side * length * (0.65 + 0.49 * rnd())
		local lift = (if curtain then 0.018 else 0.011) + rnd() * 0.021
		local tint = shade(pigment, 0.79 + 0.42 * rnd())
		local endU = 0.18 - side * 0.145 + rnd() * 0.084
		local turn = (if brush then 0.13 else 0.39) * sign
		local wave = if year == 1994 then 0.094 elseif long then 0.048 else 0.032
		strand(g, 10, 0.012 + 0.013 * rnd(), tint, function(u)
			local angle = a + turn * ease(u) + wave * sin(10 * u + 3 * a)
			local p, n = sample(angle, 0.94 * (1 - u) + endU * u)
			local ends = ease((u - 0.48) * 1.98)
			local tail = (0.019 + wave * 0.24 * sin(11 * u + 6 * a)) * ends
			return p + n * (lift * sin(pi * u) + tail) - vec(0, drop * ends, 0)
		end)
	end
	-- Fill the part with a finer, darker layer below the loose locks.
	-- The two banks start close at the roots and diverge over the brow.
	if curtain or long or brush then
		for i = 1, 40 do
			local v = (i - 0.5) / 40
			local root = if curtain then -0.08 else split * 0.44
			local side = if i % 2 == 0 then -1 else 1
			local drift = 0.032 * rnd()
			local tint = shade(pigment, 0.79 + 0.45 * rnd())
			local slope = if curtain then 1.18 else 0.66
			local reach = if brush then 0.018 else 0.054 * rnd()
			strand(g, 8, 0.009 + rnd() * 0.006, tint, function(u)
				local a = root + side * (0.024 + v * 0.54 + drift + slope * (0.16 + v * 0.63) * ease(u))
				local p, n = sample(a, 0.83 - u * 0.8)
				return p + n * (0.021 * sin(pi * u) + 0.016 * u) - vec(0, reach * u ^ 4, 0)
			end)
		end
	end
	for _, guide in locks[year] do
		for j = 1, 7 do
			local lane = (j - 4) / 3
			local origin = guide[1] + lane * 0.16
			local finish = guide[2] + lane * 0.096 + rnd() * 0.04
			local fall = guide[3] * (1.21 - 0.39 * math.abs(lane)) + 0.018 * rnd()
			local lift = guide[4] + 0.012 * rnd()
			local hue = base:Lerp(tips, rnd() * 0.85)
			local tint = shade(hue, 0.89 + 0.32 * rnd())
			local width = if j % 3 == 0 then 0.007 else 0.014 + 0.007 * rnd()
			local wave = if year == 1994 then 0.091 else 0.035
			strand(g, 13, width, tint, function(u)
				local ends = ease((u - 0.58) * 2.4)
				local angle = origin
					+ (finish - origin) * ease(u * 1.27)
					+ guide[5] * ends
					+ wave * sin(10 * u + origin)
				local p, n = sample(angle, 0.72 - 0.68 * u)
				local bow = lift * sin(pi * u) + 0.044 * ends
				return p + n * bow - vec(0, fall * ends, 0)
			end)
		end
	end
end

local function sampler(g, t, f, year)
	Geometry.custom(g, t, f)
	local warp = g.warp
	g.warp = function(p)
		return if warp then warp(p * f) else p * f
	end
	return function(a, u)
		local start = roots(year, a)
		local y = 0.4095 - (0.4095 - start) * (1 - u) ^ 2
		local p = Geometry.skull(t, y, a)
		local n = (p - vec(0, 0.096, 0.045)).Unit
		local height, rough = loft(year, p, a, u)
		return p + n * height, n, rough
	end
end

local function carve(g, t, f, year, base)
	local random = Random.new(year * 21)
	local function rnd()
		return random:NextNumber()
	end
	local short = year == 1970
	local sample = sampler(g, t, f, year)
	local lower
	local rows = if short then 31 else 18
	for i = 0, rows do
		local u = i / rows
		local row = g:ring(if short then 96 else 60, function(a)
			local p, _, rough = sample(a, u)
			return p, shade(base, 0.72 + 0.21 * u + 0.33 * rough + 0.04 * sin(23 * a + 3 * u))
		end)
		if lower then
			g:sew(lower, row)
		end
		lower = row
	end
	g:cap(lower, true)
	if year == 2005 then
		tiedCurls(g, sample, rnd, base)
	elseif year == 1986 or short then
		coils(g, sample, rnd, base, short)
	else
		sidePart(g, sample, rnd, base, year)
	end
end

local function finish(head, t, f, year, base)
	local part = Mesh.fit(head, head, "legends/" .. year, "Coiffure", function(g)
		carve(g, t, f, year, base)
		assert(#g.faces < 15000, "Budget capillaire dépassé")
	end, Color3.new(1, 1, 1), Enum.Material.Fabric, 1)
	part:SetAttribute("PortraitLayer", true)
end

-- The broadcast silhouette shares the scalp coordinates and growth with
-- the portrait. Bake the fringe into the first two rings instead of
-- carrying separate locks over to the long shot.
local function distant(head, t, f, year, base)
	local part = Mesh.fit(head, head, "legends/broadcast/" .. year, "Coiffure distante", function(g)
		local sample = sampler(g, t, f, year)
		local long = year == 1974 or year == 1994
		local depth = if year == 1986 then 0.031 elseif year == 1970 or year == 2005 then 0.008 else 0.023
		local tint = if year == 1999 then base:Lerp(Color3.fromHex("DBC48B"), 0.38) else base
		local crown = g:loft(18, { 0, 0.046, 0.145, 0.29, 0.48, 0.68, 0.88 }, function(u, a, _, i)
			local p, n, rough = sample(a, u)
			local side = ease((0.79 - cos(a)) / 0.65)
			local fringe = 0
			if long then
				fringe = 0.107 * side + 0.018 + 0.025 * sin(7 * a)
			elseif year == 1986 then
				fringe = 0.055 + 0.071 * side + 0.024 * sin(8 * a)
			elseif year == 1999 then
				fringe = 0.068 * ease(math.abs(sin(a + 0.15)) / 0.58)
			elseif year == 1992 then
				fringe = 0.031 * (1 - side) * (1 + sin(7 * a))
			end
			-- Turn the underside of the fringe back into the forehead.
			local edge = 1 - ease(u / 0.23)
			local inset = if i == 1 then -0.014 else depth * (1 + 0.7 * edge)
			return p + n * inset - vec(0, fringe * edge, 0), shade(tint, 0.78 + 0.18 * u + 0.22 * rough)
		end, true)
		-- The upper ring is deliberately small but nonzero so its normals
		-- point up. Close only the crown; the lower ring lies in the skull.
		g:cap(crown, true)
		if year == 2005 then
			-- Bottom to top. Rotate the last two sections to enter the nape.
			g:loft(7, {
				{ 0.065, -0.34, 0.52, 0.028, 0 },
				{ 0.044, -0.255, 0.53, 0.091, 0 },
				{ 0.022, -0.08, 0.506, 0.123, 0.15 },
				{ 0, 0.068, 0.466, 0.113, 0.69 },
				{ 0, 0.113, 0.362, 0.057, 1.37 },
			}, function(row, a, _, i)
				local x, y, z, radius, bend = table.unpack(row)
				local r = radius * (1 + 0.12 * sin(4 * a + i))
				return vec(x + r * sin(a), y - r * cos(a) * sin(bend), z - r * cos(a) * cos(bend)),
					shade(base, 0.88 + 0.12 * cos(4 * a - i))
			end)
		end
		assert(#g.faces <= 300, "Budget capillaire distant dépassé")
	end, Color3.new(1, 1, 1), Enum.Material.Fabric, 1)
	return part
end

return table.freeze({ roots = roots, finish = finish, distant = distant })
