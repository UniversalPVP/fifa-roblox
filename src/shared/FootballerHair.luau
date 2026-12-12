local Geometry = require(script.Parent.FootballerFaceGeometry)
local Garment = require(script.Parent.GarmentMesh)
local Hair = {}
local v = Vector3.new

-- Sweep narrow locks along a curve on the scalp. The tangent also
-- carries the lock's cross-section around the forehead and the nape.
local function lock(g, scale, steps, path, twist)
	local points = {}
	for i = 0, steps do
		local t = i / steps
		local p, w, h = path(t)
		points[i + 1] = { center = p, width = w, height = h, t = t }
	end
	local previous
	for i, pt in points do
		local along = (points[math.min(#points, i + 1)].center - points[math.max(1, i - 1)].center).Unit
		local axis = if math.abs(along.X) < 0.93 then Vector3.xAxis else Vector3.zAxis
		local normal = axis:Cross(along).Unit
		local across = along:Cross(normal)
		local ring = g:ring(7, function(a)
			local wave = math.sin(a * 3 + pt.t * twist)
			local q = pt.center
				+ (across * math.cos(a) * pt.width + normal * math.sin(a) * pt.height) * (1 + 0.115 * wave)
			return q * scale, 0.64 + 0.13 * wave + 0.19 * math.sin(math.pi * pt.t)
		end)
		if previous then
			g:sew(previous, ring)
		else
			g:cap(ring, false)
		end
		previous = ring
	end
	g:cap(previous, true)
end

local function braid(g, scale, x, style)
	local radius = math.sqrt(1 - (x / 0.356) ^ 2)
	lock(g, scale, if style == 7 then 18 else 11, function(t)
		local a = -1.005 + 3.09 * t
		local z = 0.024 + 0.364 * math.sin(a) * radius
		local swell = if style == 7 then 0.029 + 0.007 * math.cos(t * 53 + x * 12) else 0.047
		local taper = math.max(0.14, math.sin(t * math.pi) ^ 0.38)
		local p = v(x * (1 - 0.29 * t), 0.04 + 0.428 * radius * math.cos(a) + 0.045 * math.sin(t * math.pi), z)
		return p, swell * taper, swell * taper
	end, if style == 7 then 48 else 4)
end

local function fringe(g, scale, style, direction, x)
	local wave = if style == 3 then 0.138 elseif style == 2 then 0.088 else 0.04
	local fade = math.sqrt(1 - (x / 0.345) ^ 2)
	local part = if style == 2 and x * direction > 0.148 then -direction else direction
	local comb = if style == 6 then 0.017 else -0.125
	lock(g, scale, 10, function(t)
		local a = -1.10 + 2.35 * t + 0.052 * math.sin(x * 53)
		local lift = (wave + 0.021 * math.cos(x * 46)) * (math.sin(t * math.pi) ^ 0.75) * (1.2 - t) * fade
		local size = math.max(0.125, math.sin(t * math.pi) ^ 0.58)
		local q = v(
			x * (1 - 0.38 * t) + comb * part * math.sin(4 * t),
			0.037 + 0.431 * fade * math.cos(a) + lift,
			0.028 + 0.371 * fade * math.sin(a) - lift * 0.44
		)
		return q, 0.074 * size, (0.046 + wave * 0.21) * size
	end, 9)
end

function Hair.make(head, color, style, sweep, scale)
	local direction = if style == 2 or style == 3 or style == 6 then sweep else 1
	return Garment.fit(head, head, "hair/" .. style .. "/" .. direction, "Coiffure", function(g)
		local prev
		for i = 1, Geometry.HairRings do
			local t = (i - 1) / (Geometry.HairRings - 1)
			local ring = g:ring(Geometry.HairSegments, function(a)
				local p = Geometry.hair(style, direction, i, a)
				local wave = math.sin(23 * a + 6 * t) * 0.045 + math.cos(9 * a - 5 * t) * 0.066
				local tone = 0.43 + 0.47 * math.min(1, t * 3.4) + wave
				if style == 5 then
					tone += 0.15 * math.max(0, 1 - t * 6)
				end
				return p * scale, tone
			end)
			if prev then
				g:sew(prev, ring)
			else
				g:cap(ring, false)
			end
			prev = ring
		end
		g:cap(prev, true)
		if style == 7 or style == 8 then
			for i = -3, 3 do
				braid(g, scale, 0.078 * i, style)
			end
			if style == 8 then
				lock(g, scale, 12, function(t)
					local r = math.max(0.025, math.sin(t * math.pi) ^ 0.64 * 0.136)
					return v(0.016 * math.sin(t * 5), 0.223 + t * 0.093, 0.245 + t * 0.324), r, r * 0.86
				end, 17)
			end
		elseif style == 4 then
			for i = 0, 24 do
				local a = i * 2.4
				local r = math.sqrt(i / 25) * 0.309
				local p = v(math.sin(a) * r, 0.47 - r * r * 1.94, 0.014 + math.cos(a) * r)
				lock(g, scale, 6, function(t)
					local turn = a + t * 4
					local size = 0.018 + 0.044 * math.sin(math.pi * t)
					return p + v(0.045 * math.cos(turn), 0.069 * math.sin(math.pi * t), 0.048 * math.sin(turn)),
						size,
						size
				end, 8)
			end
		elseif style == 3 or style == 2 or style == 6 then
			for i = -5, 5 do
				fringe(g, scale, style, direction, 0.05 * i)
			end
		end
	end, color, Enum.Material.SmoothPlastic, 1)
end
return table.freeze(Hair)
