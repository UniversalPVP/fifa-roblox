local Geometry = require(script.Parent.FootballerFaceGeometry)
local Garment = require(script.Parent.GarmentMesh)
local Hair = {}
local v = Vector3.new
local sin, cos, abs = math.sin, math.cos, math.abs
local function gauss(x)
	return math.exp(-x * x)
end
local function strand(g, scale, steps, path)
	local prev
	for k = 0, steps do
		local t = k / steps
		local p, d, flat = path(t)
		local axis = (path(math.min(1, t + 0.015)) - path(math.max(0, t - 0.015))).Unit
		local reference = if abs(axis.X) < 0.93 then Vector3.xAxis else Vector3.zAxis
		local normal = reference:Cross(axis).Unit
		local across = axis:Cross(normal)
		local ring = g:ring(6, function(a)
			local width = d * (1 + 0.07 * sin(3 * a + 17 * t))
			return (p + (across * cos(a) + normal * sin(a) * flat) * width) * scale,
				0.68 + 0.13 * sin(3 * a + 9 * t) + 0.12 * sin(t * math.pi)
		end)
		if prev then
			g:sew(prev, ring)
		else
			g:cap(ring, false)
		end
		prev = ring
	end
	g:cap(prev, true)
end

local height = { 0.014, 0.042, 0.076, 0.058, 0.027, 0.049, 0.008, 0.024 }
local nape = { -0.087, -0.121, -0.074, -0.105, -0.039, -0.125, -0.101, -0.176 }
local ridge = { 0.006, 0.015, 0.023, 0.021, 0.008, 0.013, 0.004, 0.013 }
local skull = Geometry.traits(0)
local function scalp(a, t, style, direction)
	local ca, sa = cos(a), sin(a)
	local front = math.max(ca, 0)
	local high = height[style]
	local edge = nape[style]
		+ (
			if ca < 0
				then (0.035 - nape[style]) * (1 + ca) ^ 1.7
				else -nape[style] + 0.035 + 0.139 * ca ^ 1.4 - 0.017 * gauss(sa / 0.21)
		)
	edge -= 0.091 * gauss((ca - 0.31) / 0.107) + -0.012 * gauss((ca - 0.79) / 0.14)
	edge += 0.004 * sin(17 * a) + 0.002 * cos(27 * a)
	if style == 2 then
		edge += 0.038 * direction * sa * front
	end
	if style == 4 then
		edge -= 0.038 * front * (1 + 0.34 * sin(11 * a))
	end
	if style == 5 then
		edge += 0.039 * (1 - front)
	end
	local y = edge + (0.41 - edge) * sin(t * math.pi / 2)
	local p = Geometry.skull(skull, y, a)
	local flow = if style == 2 or style == 3 then 3.2 * direction * t else 0.5 * t
	local striation = sin(21 * a + flow) * 0.48 + cos(39 * a + flow * 2) * 0.24 + sin(11 * a + flow) * 0.28
	local wave = if style == 4 then sin(14 * a + t * 7) * cos(8 * a - t * 15) else striation
	local volume = sin(t * math.pi) ^ 0.91
	local root = math.min(1, t * 12)
	local drape = 0.009 + ridge[style] * (1 + 0.75 * wave) * volume + 0.005 * root
	local part = if style == 2
		then 0.036 * gauss((sa - 0.50 * direction - 0.28 * t * direction) / 0.061) * front
		else 0
	local sweep = if style == 2 or style == 3 then 0.062 * t * direction else 0
	local lift = high * (t + front * volume * (0.8 + 0.28 * wave)) + 0.008 * root - part * volume
	local x = p.X + sa * drape * (1 - t) - sweep
	local z = p.Z - ca * drape * (1 - t) + 0.014 * t
	local shade = (0.53 + 0.33 * math.min(1, t * 3.4) + 0.097 * wave + 0.036 * sin(29 * a + flow))
	return v(x, y + lift, z), shade
end
local function hair(g, style, dir, scale, distant)
	local prev
	local rows = if distant then 6 else 14
	g.project = function(p)
		local h = p.Y / scale
		local a = math.atan2(p.X, -p.Z + 0.04 * scale)
		local flow = if style == 2 or style == 3 then 0.28 * dir else 0
		return Vector2.new(0.5 + a * 0.132 + flow * h * 0.38, math.clamp(0.26 + h * 1.35, 0, 1))
	end
	for i = 0, rows do
		local ring = g:ring(if distant then 22 else 60, function(a)
			local p, c = scalp(a, i / rows, style, dir)
			return p * scale, c
		end)
		if prev then
			g:sew(prev, ring, if distant then nil else "fiber")
		else
			g:cap(ring, false)
		end
		prev = ring
	end
	g:cap(prev, true)
	if distant and style ~= 8 then
		return
	end
	if style == 4 then
		for i = 0, 37 do
			local a = i * 2.39996
			local p = scalp(a, 0.06 + 0.83 * (1 - math.sqrt(i / 39)), style, dir)
			strand(g, scale, 6, function(t)
				return p + v(0.035 * sin(a + t * 4), 0.024 * sin(t * math.pi), 0.044 * cos(a + t * 4)),
					0.019 + 0.027 * sin(t * math.pi),
					0.86
			end)
		end
	elseif style == 7 then
		-- Paired locks follow each curved row from the hairline to the nape.
		for j = -4, 4 do
			local x = j * 0.049
			local shrink = math.sqrt(1 - (x / 0.285) ^ 2)
			for side = -1, 1, 2 do
				strand(g, scale, 28, function(t)
					local a = -1.24 + t * 3.00
					local phase = t * 67 + j * 0.57
					local r = math.min(1, 0.22 + 11 * t, 0.16 + 9 * (1 - t))
					local z = 0.043 + (if a < 0 then 0.358 else 0.390) * shrink * sin(a)
					local y = 0.037 + 0.395 * shrink * cos(a)
					local plait = r * 0.009 * side
					return v(
						x * (1 - 0.18 * t * t) + plait * cos(phase),
						y + plait * sin(phase) * cos(a),
						z + plait * sin(phase) * sin(a)
					),
						0.014 * r,
						0.91
				end)
			end
		end
	elseif style == 8 then
		for j = (if distant then 5 else -4), 4 do
			local x = j * 0.052
			local shrink = math.sqrt(1 - (x / 0.289) ^ 2)
			strand(g, scale, 18, function(t)
				local a = -1.05 + 3.12 * t
				local w = 0.029 + 0.003 * sin(t * math.pi * 19 + j)
				local r = math.max(0.15, math.min(1, t * 10, (1 - t) * 9))
				return v(x * (1 - 0.95 * t ^ 2), 0.058 + 0.366 * shrink * cos(a), 0.045 + 0.350 * shrink * sin(a)),
					w * r,
					0.76
			end)
		end
		if style == 8 then
			strand(g, scale, 12, function(t)
				return v(0.016 * sin(t * 6), 0.155 + t * 0.102, 0.277 + t * 0.225),
					0.031 + 0.105 * sin(t * math.pi) ^ 0.55,
					1.05
			end)
		end
	elseif style == 2 or style == 3 or style == 6 then
		for i = -6, 6 do
			local begin = i * 0.151
			local flow = if style == 6
				then -0.10
				elseif style == 2 and begin * dir > 0.58 then dir * 0.64
				else -dir * 0.89
			strand(g, scale, 10, function(t)
				local p = scalp(begin + flow * (t + 0.12 * sin(4 * t)), 0.016 + 0.81 * t, style, dir)
				local d = 0.004 + 0.029 * sin(math.pi * t) ^ 0.74
				return p - v(0, 0.009, 0), d, 0.55
			end)
		end
	end
end

function Hair.band(head, style, scale, traits, choice, accent)
	local color = if choice == 2
		then Color3.fromRGB(247, 245, 232)
		elseif choice == 3 then Color3.fromRGB(26, 33, 44)
		else accent
	Garment.fit(head, head, "band/" .. style .. (traits.hairKey or ""), "Bandeau", function(g)
		Geometry.custom(g, traits, scale)
		g:loft(32, {
			{ -0.032, -0.009 },
			{ -0.029, 0.004 },
			{ -0.021, 0.006 },
			{ 0.020, 0.006 },
			{ 0.027, 0.003 },
			{
				0.029,
				-0.012,
			},
		}, function(row, a, j, i)
			local ca, sa = cos(a), sin(a)
			local y = 0.075 + 0.052 * ca + row[1]
			local p = Geometry.skull(skull, y, a)
			local side = 1 - math.max(0, ca) ^ 5
			local ease = 0.012 + row[2] + side * (0.012 + ridge[style])
			return (p + v(sa * ease, 0, -ca * ease)) * scale,
				if i == 2 or i == 5 then 0.69 elseif j % 2 == 1 then 0.9 else 1
		end, true)
	end, color, Enum.Material.Plastic, 1, if choice == 4 then "accent" else nil)
end
function Hair.make(head, color, style, sweep, scale, distant, traits)
	local dir = if style == 2 or style == 3 then sweep else 1
	return Garment.fit(
		head,
		head,
		(if distant then "broadcast-hair/" else "studio-hair/")
			.. style
			.. "/"
			.. dir
			.. (if traits then traits.hairKey or "" else ""),
		if distant then "Coupe distante" else "Coiffure",
		function(g)
			Geometry.custom(g, traits, scale)
			hair(g, style, dir, scale, distant)
		end,
		color,
		Enum.Material.SmoothPlastic,
		1
	)
end
return table.freeze(Hair)
