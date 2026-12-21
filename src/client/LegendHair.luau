-- Static hair surfaces. Every strand is drawn in the coordinate system of
-- the same skull as the ears and temples. No texture cards or simulation.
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
	local previous, side
	local q, nextPoint = path(0), path(1 / steps)
	for i = 0, steps do
		local u = i / steps
		local before = if i == 0 then q else path((i - 1) / steps)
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
				shade(tint, (0.82 + 0.18 * u) * (if j == 2 then 1.18 else 0.89))
		end)
		if previous then
			g:sew(previous, row)
		end
		previous = row
		q, nextPoint = nextPoint, path(math.min(1, (i + 2) / steps))
	end
end

local function roots(year, a)
	local c, s = cos(a), sin(a)
	local front = ease((c - 0.31) / 0.42)
	local rear = ease((-c - 0.03) / 0.84)
	local arch = (0.194 + 0.026 * s * s) * front + 0.045 - 0.206 * rear
	local drift = 0.0038 * sin(9 * a + 0.4) + 0.0026 * sin(19 * a)
	if year == 2000 then
		local edge = 0.013 + 0.28 * ease((c - 0.02) / 0.68) - 0.166 * rear
		return edge + front * (0.059 * math.sin(3.35 * a) ^ 2 - 0.017) + drift, 0.042
	elseif year == 1970 then
		return arch - 0.029 + 0.015 * s * s + drift, 0.033
	elseif year == 2005 then
		return 0.127 + 0.074 * c + drift, 0.025
	end
	return arch + drift - (if year == 1986 then 0.043 else 0.019), 0.028
end

local function carve(g, t, f, year, base)
	local random = Random.new(year * 21)
	local function rnd()
		return random:NextNumber()
	end
	local function radial(a)
		return vec(sin(a), 0, -cos(a))
	end
	local sculpt = Geometry.skull
	Geometry.custom(g, t, f)
	local warp = g.warp
	g.warp = function(p)
		return warp(p * f)
	end
	local short = year == 1970
	local ringlets = year == 1986
	local tied = year == 2005
	local waves = year == 1974 or year == 1994
	local function sample(a, u)
		local start = roots(year, a)
		local y = 0.4095 - (0.4095 - start) * (1 - u) ^ 2
		local p = sculpt(t, y, a)
		local n = (p - vec(0, 0.096, 0.045)).Unit
		local rough = math.noise(18 * p.X, 19 * p.Y, 18 * p.Z)
		local h
		if ringlets then
			h = 0.07 + 0.034 * rough + 0.02 * math.noise(p.X * 6, p.Y * 6, p.Z * 6)
		elseif short then
			rough = 0.42 * rough + math.noise(59 * p.X + 3, 70 * p.Y, 58 * p.Z)
			h = 0.018 + 0.017 * rough
		elseif tied then
			h = 0.017 + 0.004 * rough
		elseif waves then
			h = 0.049 + 0.009 * rough
		else
			h = 0.028 + 0.009 * rough
		end
		local growth = ease(u * (if ringlets then 4.5 else 7))
		return p + n * (0.004 + h * growth), n, rough
	end
	local lower
	local rows = if short then 45 else 18
	for i = 0, rows do
		local u = i / rows
		local row = g:ring(if short then 122 else 58, function(a)
			local p, _, rough = sample(a, u)
			return p, shade(base, 0.72 + 0.21 * u + 0.33 * rough + 0.04 * sin(23 * a + 3 * u))
		end)
		if lower then
			g:sew(lower, row)
		end
		lower = row
	end
	g:cap(lower, true)
	if tied then
		-- A cloth wrap with a stitched dark edge follows the orbital ridge.
		local band = Color3.fromHex("171925")
		g:loft(72, { -0.052, -0.047, -0.043, -0.027, 0, 0.021, 0.035, 0.039, 0.042 }, function(y, a, _, i)
			local h = 0.111 + 0.074 * cos(a) + y + 0.004 * sin(3 * a)
			local p = sculpt(t, h, a)
			return p + radial(a) * (if i == 1 or i == 9 then 0.001 else 0.028 + 0.002 * sin(6 * a + i)),
				shade(band, if i == 2 or i == 8 then 1.64 else 1 + 0.18 * sin(i))
		end, true)
		for i = 1, 82 do
			local a = i * 2 * pi / 82
			strand(g, 12, 0.009 + 0.006 * rnd(), shade(base, 0.92 + 0.48 * rnd()), function(u)
				local p, n = sample(a + 0.07 * sin(5 * u), 0.025 + 0.9 * u)
				return p + n * (0.002 * sin(10 * u + a))
			end)
		end
		for i = 1, 78 do
			local a = i * 2.4
			local d = 0.035 + 0.091 * rnd()
			local length = 0.26 + 0.19 * rnd()
			local offset = 0.012 + 0.014 * rnd()
			strand(g, 18, 0.021 + 0.016 * rnd(), shade(base, 0.86 + 0.7 * rnd()), function(u)
				local width = d * (0.51 + 0.54 * sin(pi * u))
				return vec(
					width * cos(a) + offset * sin(18 * u + a),
					0.155 + 0.107 * sin(pi * u) - length * u,
					0.325 + 0.16 * ease(u * 2.5) + width * sin(a) + offset * cos(18 * u + a)
				)
			end)
		end
	elseif ringlets or short then
		-- Non-periodic helical sections, with longer lengths along the nape.
		local count = if short then 228 else 255
		for i = 1, count do
			local a = i * 2.39996 + rnd() * 0.13
			local u = if short then rnd() ^ 1.16 * 0.79 else rnd() ^ 1.46 * 0.78
			local p, n = sample(a, 0.055 + u)
			local lateral = vec(cos(a), 0, sin(a))
			local slope = lateral:Cross(n).Unit
			local fringe = 1 - ease(u * 5)
			local back = ease((0.55 - cos(a)) / 0.78)
			local size = if short then 0.003 + 0.004 * rnd() else 0.013 + 0.02 * rnd()
			local drop = if short then 0.012 else 0.046 + fringe * (0.048 + 0.132 * back) + 0.04 * rnd()
			local pitch = if short then 4.9 else 6.5 + 5 * rnd()
			local radius = if short then 0.006 else 0.014 + rnd() * 0.013
			local direction = if rnd() < 0.5 then -1 else 1
			strand(g, if short then 6 else 11, radius, shade(base, 0.91 + rnd() * 0.61), function(v)
				local spin = a + v * pitch * direction
				return p
					+ n * (size * (sin(v * 3.5) + 0.62 * sin(spin)) - (if short then 0.003 else 0.012) + fringe * (if short
						then 0.004
						else 0.034) * v)
					+ lateral * (size * cos(spin) + v * 0.016)
					- slope * (v * drop)
			end)
		end
	else
		-- A lifted part, combed along skull meridians, with irregular wings.
		local split = if year == 1999
			then -0.13
			elseif year == 1974 then 0.52
			elseif year == 1994 then -0.34
			else -0.72
		for i = 1, 168 do
			local a = (i / 168) * 2 * pi
			local side = if sin(a - split) > 0 then 1 else -1
			local length = if waves then (if year == 1994 then 0.29 else 0.145) else 0.032
			local fringe = ease((cos(a) - 0.58) / 0.41)
			local drop = (1 - fringe) * (0.77 + 0.39 * rnd()) * length
			local arch = 0.015 + rnd() * 0.025
			local twist = if year == 1994 then 0.092 else 0.036
			local endU = 0.045 + rnd() * 0.17
			local tint = shade(base, 0.84 + 0.48 * rnd())
			local wide = if i % 3 == 0 then 0.008 else 0.014 + 0.011 * rnd()
			strand(g, 14, wide, tint, function(u)
				local turn = a + side * ((if year == 1992 then 0.09 else 0.29) * u + twist * sin(7 * u + 3 * a))
				local h = 0.91 * (1 - u) + endU * u
				local p, n = sample(turn, h)
				local ends = ease((u - 0.52) * 2.1)
				local sweep = if year == 1999 then 0.102 * fringe else 0
				return p
					+ n * (arch * sin(pi * u) + ends * (0.018 + 0.012 * cos(14 * u + a)))
					- vec(0, (drop + sweep) * ends, 0)
			end)
		end
		-- Build a second layer over the part, starting at the forehead and
		-- bending out at different depths to interrupt the flat highlight.
		for i = 1, 46 do
			local offset = (i - 23.5) / 23
			local side = if offset < 0 then -1 else 1
			local origin = split + offset * 0.82
			local high = 0.012 + rnd() * 0.018
			local bend = if year == 1999 then 0.10 else 0.038
			local pigment = shade(base, 0.85 + rnd() * 0.58)
			local length = 0.3 + 0.32 * rnd()
			strand(g, 12, 0.011 + rnd() * 0.011, pigment, function(u)
				local a = origin + side * length * math.abs(offset) * u * u
				local p, n = sample(a, 0.6 - 0.558 * u)
				local drape = ease((u - 0.48) * 1.95)
				return p
					+ n * (0.012 + high * sin(pi * u) + 0.026 * drape)
					- vec(0, bend * drape * (0.32 + 0.43 * math.abs(offset)), 0)
			end)
		end
	end
end

local function finish(head, t, f, year, base)
	local part = Mesh.fit(head, head, "exhibit/" .. year, "Coiffure", function(g)
		carve(g, t, f, year, base)
		assert(#g.faces < 20000, "Budget capillaire dépassé")
	end, Color3.new(1, 1, 1), Enum.Material.Fabric, 1)
	part:SetAttribute("PortraitLayer", true)
end

return table.freeze({ roots = roots, finish = finish })
