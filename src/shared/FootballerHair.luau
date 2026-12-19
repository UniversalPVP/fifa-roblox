local Geometry = require(script.Parent.FootballerFaceGeometry)
local Garment = require(script.Parent.GarmentMesh)
local PortraitHair = require(script.Parent.PortraitHair)
local Hair = {}
local v = Vector3.new
local sin, cos, abs = math.sin, math.cos, math.abs
local function gauss(x)
	return math.exp(-x * x)
end
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function strand(g, scale, steps, path)
	local prev
	-- Transport the cross-section down the lock. A fixed world reference
	-- flips when a bend crosses the axis and creates shiny broken facets.
	local previousNormal
	local p, d, flat = path(0)
	local last = p
	for k = 0, steps do
		local t = k / steps
		local following, radius, aspect = path(math.min(1, (k + 1) / steps))
		local diff = following - last
		local axis = if diff.Magnitude > 1e-6 then diff.Unit else Vector3.yAxis
		local reference = if abs(axis.X) < 0.93 then Vector3.xAxis else Vector3.zAxis
		local tangent = if previousNormal then axis:Cross(previousNormal) else Vector3.zero
		local across = if tangent.Magnitude > 0.01 then tangent.Unit else axis:Cross(reference:Cross(axis)).Unit
		local normal = across:Cross(axis)
		previousNormal = normal
		local ring = g:ring(if g.fibers then 5 else 4, function(a)
			local width = d * (1 + 0.07 * sin(3 * a + 17 * t))
			return (p + (across * cos(a) + normal * sin(a) * flat) * width) * scale,
				(0.65 + 0.16 * sin(3 * a + 9 * t) + 0.14 * sin(t * math.pi)) * (g.crownTint or 1)
		end)
		if prev then
			g:sew(prev, ring, if g.fibers then "fiber" else nil)
		else
			g:cap(ring, false)
		end
		prev = ring
		last, p, d, flat = p, following, radius, aspect
	end
	g:cap(prev, true)
end

local height = {
	0.014,
	0.042,
	0.076,
	0.058,
	0.027,
	0.049,
	0.008,
	0.024,
	0.026,
	0.039,
	0.105,
	0.051,
	0.002,
	0.07,
	0.045,
	0.035,
}
local nape = {
	-0.087,
	-0.121,
	-0.074,
	-0.105,
	-0.039,
	-0.125,
	-0.101,
	-0.176,
	-0.129,
	-0.060,
	-0.131,
	-0.089,
	-0.031,
	-0.128,
	-0.15,
	-0.111,
}
local ridge = {
	0.006,
	0.015,
	0.023,
	0.021,
	0.008,
	0.013,
	0.004,
	0.013,
	0.021,
	0.014,
	0.063,
	0.014,
	0.001,
	0.024,
	0.019,
	0.025,
}
local skull = Geometry.traits(0)
-- Receding corners, narrow sideburns, irregular growth. Evaluate the same
-- hairline at both distances so a cut doesn't change as the lens pulls out.
local function hairline(a, cut)
	local s, c = sin(a), math.max(0, cos(a))
	local recession = 0.024 * gauss((abs(s) - 0.58 - 0.029 * sin(cut)) / 0.121)
	local part = 0.008 * gauss((s - 0.20 * sin(cut)) / 0.31)
	return c * (recession - part + 0.006 * sin(7 * a + cut)) + 0.003 * sin(a * 23 + cut)
end

-- Taper the boundary into short locks and break up the reflective crown.
-- These are strips on the existing mesh, no extra parts or moving objects.
local function feather(g, scale, cut, surface, sweep, length)
	local count = if length < 0.5 then 34 else 46
	for i = 1, count do
		local a = (i - 0.5) * 2.71 / count - 1.355 + 0.014 * sin(i * 83 + cut)
		local lean = sweep + 0.078 * sin(i * 7.9 + cut) - 0.087 * a
		local top = (0.18 + 0.073 * sin(i * 43.1) + 0.032 * cos(a * 14)) * length
		local width = (0.009 + 0.003 * sin(57 * i)) * math.min(1, length + 0.34)
		local fall = (0.003 + 0.0034 * sin(i * 17 + cut) + 0.006 * cos(a * 4) ^ 2) * length
		local prev
		for k = 0, 3 do
			local t = k / 3
			local q = a + lean * t * length
			local p = surface(q, t * top)
			local tangent = v(cos(q), 0, sin(q))
			local normal = v(sin(q), 0.29 + t * 0.58, -cos(q)).Unit
			local lift = (0.001 + 0.004 * sin(t * math.pi) - 0.003 * t) * length
			local radius = width * (0.10 + sin(t * math.pi) * 0.9)
			local row = {}
			for j = -1, 1 do
				local point = p + normal * (lift - abs(j) * radius * 0.34) + tangent * radius * j
				point -= v(fall * 0.35 * sin(i * 2.3 + cut), fall, 0) * (1 - t) ^ 3
				row[j + 2] = g:point(point * scale, (0.76 + 0.14 * cos(i + j)) * (g.crownTint or 1))
			end
			if prev then
				for n = 1, 2 do
					g:face(prev[n], row[n], prev[n + 1], "fiber")
					g:face(prev[n + 1], row[n], row[n + 1], "fiber")
				end
			end
			prev = row
		end
	end
end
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
	edge += 0.003 * sin(17 * a) + hairline(a, style)
	if style == 2 then
		edge += 0.038 * direction * sa * front
	elseif style == 1 then
		edge += front * (0.024 * sa - 0.012 * gauss((sa + 0.30) / 0.22) + 0.006 * cos(11 * a))
	end
	if style == 4 then
		edge -= 0.038 * front * (1 + 0.34 * sin(11 * a))
	end
	if style == 5 or style == 10 then
		edge += 0.039 * (1 - front)
	elseif style == 13 then
		edge += 0.063 * (0.75 + 0.24 * sin(3 * a) ^ 2)
	elseif style == 12 or style == 14 or style == 15 then
		edge -= 0.037 * front * (1 + 0.47 * cos(7 * a))
	end
	-- Follow the occipital curve down to the hairline behind the ears.
	local rear = math.max(-ca, 0)
	edge -= rear ^ 1.25 * math.clamp(0.223 + edge, 0, 0.168) + 0.026 * gauss((ca + 0.51) / 0.31)
	edge += 0.009 * front * gauss((abs(sa) - 0.58) / 0.13) + 0.001 * sin(31 * a)
	local y = edge + (0.41 - edge) * sin(t * math.pi / 2)
	local p = Geometry.skull(skull, y, a)
	local flow = if style == 2 or style == 3 then 3.2 * direction * t else 0.5 * t
	local striation = sin(21 * a + flow) * 0.48 + cos(39 * a + flow * 2) * 0.24 + sin(11 * a + flow) * 0.28
	local wave = if style == 4 then sin(14 * a + t * 7) * cos(8 * a - t * 15) else striation
	local volume = math.max(0, sin(t * math.pi)) ^ 0.91
	local root = math.min(1, t * 12)
	local drape = 0.010 - 0.006 * front + ridge[style] * (1 + 0.75 * wave) * volume + 0.006 * root
	if style == 13 then
		drape = 0.004
	elseif style == 11 then
		drape += 0.055 * (1 - t)
	end
	local part = if style == 2
		then 0.036 * gauss((sa - 0.50 * direction - 0.28 * t * direction) / 0.061) * front
		else 0
	local sweep = if style == 2 or style == 3 then 0.062 * t * direction elseif style == 1 then 0.022 * t else 0
	local lift = high * (t + front * volume * (0.8 + 0.28 * wave)) + 0.008 * root - part * volume
	if style == 5 then
		lift = 0.012 * t + 0.012 * volume * (1 + wave)
	elseif style == 10 or style == 11 then
		lift = high * (t + 0.37 * volume) + 0.007 * wave
	elseif style == 1 or style == 2 or style == 3 or style == 6 then
		local ridgeFlow = 0.007 * cos(16 * a + direction * t * 5) + 0.004 * sin(27 * a + 3 * t)
		lift += volume * front * (0.022 + 0.012 * direction * sa + ridgeFlow)
		drape += volume * (0.006 + ridgeFlow * 0.5)
		if style == 1 then
			lift += volume * front * (0.022 + 0.014 * sin(5 * a + 2 * t) - 0.017 * sa)
		end
	end
	if style == 13 then
		lift = 0.003 * root
	end
	-- Hold the back against the skull until it reaches its widest section.
	-- Lifting the nape as much as the fringe exposed skin on swept styles.
	local crown = math.clamp((y + 0.036) / 0.29, 0, 1)
	lift *= 1 - (1 - crown) * (1 - front) * 0.91
	sweep *= math.max(front, crown)
	drape += (0.009 + 0.012 * rear) * (1 - crown) * (1 - front)
	local x = p.X + sa * drape * (1 - t) - sweep
	local z = p.Z - ca * drape * (1 - t) + 0.014 * t
	local shade = if style == 13
		then 0.98
		else (0.64 + 0.26 * math.min(1, t * 3.4) + 0.28 * math.max(0, 1 - t * 6) + 0.097 * wave + 0.036 * sin(
			29 * a + flow
		))
	return v(x, p.Y + lift, z), shade
end
-- Locks are swept from the scalp, over the temple, then fall under their own weight.
-- Leave the central brow open. Keep the hanging ends above the collar.
local function locks(g, style, scale, distant)
	local count = if distant then 12 else 29
	for j = 0, count - 1 do
		local a = 0.56 + (2 * math.pi - 1.12) * j / (count - 1)
		local zig = sin(j * 3.73 + 0.9)
		local long = if style == 9 then 0.243 + 0.066 * zig else 0.108 + 0.062 * zig
		local root = 0.69 + 0.19 * cos(j * 7.12)
		local edge = scalp(a, 0.04, style, 1)
		local finish = math.max(-0.31, edge.Y - long)
		strand(g, scale, if distant then 6 else 13, function(t)
			local h = math.max(0, t * 1.75 - 0.75)
			local w = 0.045 * sin(j + t * 8) + 0.08 * zig * t
			local q = a + w
			local curve = scalp(q, 0.04 + root * math.max(0, 1 - t * 1.75), style, 1)
			local offset = 0.002 + 0.033 * sin(t * math.pi) + 0.015 * h * (1 + cos(t * 11 + j))
			local flow = v(sin(q), 0, -cos(q))
			local point = curve + flow * offset + v(0, 0.012 * sin(t * math.pi) + (finish - edge.Y) * h, 0)
			local r = (if distant then 0.041 else 0.024 + 0.005 * zig) * (1 + 0.08 * sin(t * 37 + j))
			return point, r * math.min(1, 0.3 + 9 * (1 - t)), 0.94
		end)
	end
end

local function curls(g, style, scale)
	local large = style == 11
	local count = if large then 115 else 82
	for j = 1, count do
		local a = j * 2.399963
		local u = 0.02 + 0.93 * (1 - math.sqrt(j / (count + 1)))
		if not large then
			u = 0.12 + 0.85 * u
		end
		local p = scalp(a, u, style, 1)
		local r = (if large then 0.048 else 0.033) * (1 + 0.19 * cos(15 * a))
		local normal = v(sin(a), 1.7 * u, -cos(a)).Unit
		local tangent = v(cos(a), 0, sin(a))
		local bitangent = tangent:Cross(normal)
		strand(g, scale, 6, function(t)
			local phase = t * 4.7 + a
			local bend = tangent * cos(phase) + bitangent * sin(phase)
			return p + (bend * 0.83 + normal * (0.68 * sin(t * math.pi) - 0.52)) * r,
				r * (0.14 + 0.39 * sin(t * math.pi)),
				0.71
		end)
	end
end

local function fringe(g, style, scale)
	for j = -11, 11 do
		local a = j * 0.113
		local dir = if style == 15 then math.sign(j + 0.5) else -0.3 + 0.48 * sin(j * 7)
		local length = 0.028 + 0.024 * cos(17 * a) + (if style == 15 then 0.041 * math.abs(a) else 0)
		strand(g, scale, 11, function(t)
			local q = a + dir * (t * 0.39 + 0.08 * sin(t * 7))
			local p = scalp(q, math.max(0, 0.76 - 0.93 * t), style, 1)
			local lift = 0.022 * sin(t * math.pi) + (if style == 14 then 0.024 * sin(10 * t + j) else 0)
			local depth = 0.002 + 0.023 * sin(t * 2.7)
			return p + v(sin(q) * depth, lift - length * t ^ 4, -cos(q) * depth),
				0.004 + 0.037 * sin(t * math.pi) ^ 0.72,
				0.56
		end)
	end
end

-- Each pattern has its own front, crown, sideburns and nape. The distant surface
-- follows the same envelope as the close mesh, including tied and free lengths.
local function catalogue(g, scale, style, distant)
	local family = math.floor((style - 17) / 8) + 1
	local k = (style - 17) % 8 + 1
	local center = ({ 0, 0.07, -0.04, 0, 0.27, -0.16, 0.11, 0 })[k]
	local back = ({ 0.006, 0.035, -0.009, -0.023, 0.022, -0.004, -0.027, -0.042 })[k]
	local radius = ({ 0.012, 0.025, 0.048, 0.052, 0.04, 0.063, 0.071, 0.133, 0.049, 0.015, 0.037, 0.016, 0.024 })[family]
	-- A gradual transition from visible skin at the ear to dense roots.
	-- The tint is a vertex gradient on the same cap, including the distant mesh.
	local taper = family <= 2 or style == 57 or style == 34 or style == 99
	local curly = family >= 6 and family <= 8
	local head = g.scalp or skull
	local part = math.clamp((head.profilePart or 0) * 7.5, -1, 1)
	local lift = math.clamp((head.profileLift or 0) * 12, -1, 1)
	local landmark = if family <= 2 then 57 elseif family >= 12 then 106 elseif curly or family >= 9 then 99 else 34
	local fadeHeight = if family == 2
		then 0.125
		elseif family == 1 then 0.105
		elseif family == 8 then 0.055
		elseif curly then 0.096
		elseif taper then 0.074
		else 0.043
	local function hairRoot(a)
		local side = smooth((0.93 - cos(a)) * 1.94)
		return fadeHeight * side * (1 + 0.22 * sin(2 * a + k) + 0.15 * lift)
	end
	local function envelope(a, t)
		local s, c = sin(a), cos(a)
		local front = math.max(c, 0)
		local peak = gauss((s - center) / 0.32)
		local temple = gauss((math.abs(s) - 0.63) / 0.19)
		local line
		if family <= 2 or curly then
			local rear = math.max(-c, 0)
			line = 0.041 + 0.124 * smooth((c - 0.22) / 0.59) + (back - 0.175) * rear ^ 1.49
			line -= 0.014 * gauss((c - 0.26) / 0.13)
			line += 0.007 * sin(7 * a + k + part)
		else
			line = PortraitHair.hairline(landmark, a) + back * math.max(-c, 0)
		end
		local edge = if k == 1
			then 0.012 * (1 - peak)
			elseif k == 2 then 0.068 * temple
			elseif k == 3 then 0.041 * peak
			elseif k == 4 then -0.042 * peak + 0.028 * temple
			elseif k == 5 then 0.056 * s - 0.023 * peak
			elseif k == 6 then 0.102 * temple - 0.018 * peak
			elseif k == 7 then -0.024 * peak - 0.052 * s
			else -0.059 * peak - 0.019 * temple
		line += front * (0.48 * edge + 0.014 * s * part - 0.013 * lift + 0.006 * sin(8 * a + k))
		if family == 4 then
			line -= (0.039 + 0.013 * sin(7 * a + k + part)) * front
		end
		local fade = hairRoot(a)
		if family <= 2 or curly then
			-- Bring the roots down and around the pinna. Carve out the
			-- temporal peaks separately from the edge of the fringe.
			line += front * (0.013 * temple - 0.007 * peak + 0.005 * sin(13 * a + k))
		end
		line += 0.003 * sin(21 * a + k + part) + 0.002 * sin(31 * a - 2 * part)
		local y = line + (0.410 - line) * sin(t * math.pi * 0.5)
		local p = Geometry.skull(head, y, a)
		local loft = math.max(0, sin(math.pi * t))
		local comb = sin((9 + k) * a + sin(7 * t) * 0.82 + k * t)
		local swept = if family == 3 or family == 5 then ((s - center) * (1 - t) - 0.51 * part) * 0.045 * t else 0
		local ridgeLine = if family == 5 then -0.034 * gauss((s - center - 0.3 * t) / 0.095) * front else 0
		local wave = if family == 3 then 0.012 * sin(17 * t + a * 2 + k) else 0
		local broad = if style == 57
			then 0.008
			elseif family == 8 then 0.112
			elseif family == 7 then 0.048
			elseif family == 6 then 0.032
			else 0.007
		local rim = (
			0.016
			- 0.010 * front
			+ broad * (0.64 + 0.65 * loft)
			+ radius * 0.20 * loft * (1 + 0.45 * comb)
		) * (1 - t * t)
		local rise = (if distant then 0.008 else 0.004) * t
			+ radius * (t + loft * (0.31 + 0.46 * front + 0.23 * peak))
			+ (wave + ridgeLine + 0.006 * comb) * loft
		if family == 8 then
			rise += 0.023 * sin(5 * a + 2 * k) * loft
		end
		if style == 99 then
			-- Lift the dense underlayer into the roots without hollowing
			-- out the temples between individual twists.
			rim += (0.011 + 0.012 * loft) * loft
			rise += 0.029 * loft
		elseif style == 57 then
			-- A close fade with a raised, tightly coiled crown.
			local band = math.clamp((y - 0.11 + 0.06 * front) * 10, 0, 1)
			local ripple = sin(27 * a + 32 * t) * cos(13 * a - 37 * t)
			rim = (0.007 + band * (0.012 + 0.005 * ripple)) * (1 - t * t)
			rise = (0.021 * t + 0.016 * loft + 0.010 * ripple * loft) * band
		elseif family >= 6 and family <= 8 then
			local ripple = sin(17 * a + 19 * t + k) * cos(8 * a - 25 * t)
			local texture = (0.014 * ripple + 0.008 * sin(33 * a + 5 * t)) * (1 - t)
			rim += texture
			rise += ripple * loft * 0.016
		end
		local shade = 0.74 + 0.22 * math.max(0, 1 - t * 7) + 0.16 * comb + 0.054 * sin(43 * a + 5 * t)
		if family <= 2 or style == 57 then
			shade += 0.17 * (1 - math.min(1, t * 3.1))
		end
		if style == 106 or style == 34 then
			-- Vary root density and flatten the temple edge on the swept styles.
			local edgeWeight = math.max(0, 1 - t * 6)
			rim *= 1 - 0.56 * edgeWeight
			shade *= 0.92 - 0.32 * edgeWeight + 0.073 * sin(33 * a - 8 * t)
			if style == 34 then
				rise *= 0.56
			else
				rise *= 0.66
				rim *= 0.80
				rise += 0.008 * loft * front * sin(19 * a + 3 * t)
			end
		end
		-- The root sits flush with the player's actual temple and occiput.
		-- Let the silhouette expand only once there is enough hair to hold it.
		local depth = math.clamp((y - line) / (0.035 + fade * 0.90), 0, 1)
		local density = smooth(depth)
		local crown = math.clamp((y + 0.036) / 0.29, 0, 1)
		local weight = smooth((y - line) / ((if curly then 0.13 else 0.075) + fade))
			* (0.24 + 0.76 * math.max(front, crown))
		if family <= 5 then
			local flow = a + t * (0.37 * part - 0.25) + 0.092 * sin(8 * t + a * 2 + k)
			local crest = cos(15 * flow + k) * 0.64 + 0.36 * sin(26 * flow + 5 * t)
			rise += loft * front * (0.021 + 0.013 * crest + 0.021 * part * s + 0.009 * lift)
			rim += loft * (0.006 * crest + 0.008 * front)
			shade *= 1 + 0.22 * crest
		end
		local root = if distant then 0.010 else 0.003
		rim = math.max(root * (1 - t), root * (1 - t) + (rim - root * (1 - t)) * weight)
		rise = math.max(0, rise * weight)
		-- Sink the thin root margin under the scalp. A raised first
		-- ring catches the key light like a second line across the brow.
		if g.ink and not distant then
			rim -= 0.007 * (1 - smooth((y - line) / 0.035))
		end
		local point = p + v(s * rim - swept * weight, rise, -c * rim + 0.003 * t)
		local grain = 0.09 * sin(25 * a + 37 * t + k) + 0.06 * sin(31 * a - 72 * t)
		local blend = math.clamp((1 - 0.47 * depth - 0.53 * density) * (1 + grain * density * 2), 0, 1)
		return point, shade, blend
	end
	local prev
	-- Short curls belong to one continuous surface. A field of tuft
	-- normals avoids isolated hooks and costs fewer triangles than tubes.
	local tight = not distant and family >= 6 and family <= 8
	local crop = not distant and family <= 2
	local rows = if distant then 6 elseif tight then 33 elseif crop then 25 else 16
	local columns = if distant then 22 elseif tight then 99 elseif crop then 80 else 56
	for i = 0, rows do
		local blendAt = {}
		local u = (i / rows) ^ (if distant then 1 else 1.16)
		local ring = g:ring(columns, function(a, j)
			local pos, shade, blend = envelope(a, u)
			blendAt[j + 1] = blend
			if crop then
				local bent = a + u * (0.24 + center) - 0.07 * sin(8 * u + a * 3)
				local grain = 0.57 * sin(29 * bent + k) + 0.43 * cos(19 * bent + 4 * u)
				local w = math.min(1, u * 7, (1 - u) * 6) * math.clamp((pos.Y - 0.085) * 8, 0, 1) * (1 - blend)
				local fibre = math.noise(pos.X * 40, pos.Y * 35, pos.Z * 42)
				pos += v(sin(a) * (1 - u), u, -cos(a) * (1 - u)) * ((0.011 * grain + 0.013 * fibre) * w)
				shade *= 1 + (0.23 * grain + 0.32 * fibre) * w
			end
			if tight then
				local scaleNoise = if family == 6 then 47 elseif family == 7 then 39 else 34
				local fibre = math.noise(pos.X * scaleNoise, pos.Y * scaleNoise, pos.Z * scaleNoise)
				local gain = math.clamp((pos.Y - 0.12 + 0.052 * cos(a)) * 14, 0, 1) * (1 - blend)
				local n = v(sin(a) * (1 - u), u, -cos(a) * (1 - u)).Unit
				pos += n * (0.005 + (if family == 6 then 0.026 else 0.035) * fibre) * gain
				shade *= 1 + 0.59 * fibre * gain
			end
			if i == 0 then
				-- Taper into the cranium, so the first row does not cast a hard shadow.
				pos -= v(sin(a), 0.03, -cos(a)) * (if distant then 0.0105 else 0.0045)
			end
			return pos * scale, if g.ink then g.ink(0.23 + shade * 0.41, blend) else shade
		end)
		if g.ink and not distant then
			for j, idx in ring do
				local blend = blendAt[j]
				if blend > 0.17 then
					g.roots[g.points[idx].p] = 0.053 + 0.19 * smooth((0.66 - blend) * 2.05)
				end
			end
		end
		if prev then
			g:sew(prev, ring, if distant then nil else "fiber")
		end
		prev = ring
	end
	g:cap(prev, true)
	if not distant and (family >= 3 and family <= 5 or family == 12 or style == 99) then
		feather(
			g,
			scale,
			style,
			envelope,
			if family == 5 then -0.26 elseif family == 12 then 0.19 else center - 0.06,
			if family <= 2 then 0.66 elseif style == 99 then 1.32 else 1
		)
	end
	if style == 99 then
		-- Short twists grow upwards and then drop, with staggered tips.
		-- Both levels share the perimeter. The distant level omits inner rows.
		for i = 1, (if distant then 15 else 115) do
			local a = i * 2.399963
			local outer = i <= (if distant then 15 else 44)
			local h = if outer then 0.21 + 0.081 * cos(i * 7) else 0.23 + 0.66 * (i - 45) / 70
			local fall = 0.054 + 0.025 * sin(i * 31.7) + 0.020 * cos(i * 3)
			local front = math.max(cos(a), 0)
			strand(g, scale, if distant then 5 else 7, function(t)
				local q = a
					+ 0.11 * t * sin(i * 6.1)
					+ 0.054 * sin(i + 7 * t)
					+ 0.021 * sin(13 * t + i)
					+ 0.045 * t * t
				local u = math.max(0.012, h - t * (if outer then h - 0.012 else 0.22))
				local p = envelope(q, u)
				local f = sin(t * math.pi)
				local out = -0.009 + 0.017 * f + (0.042 + 0.009 * cos(i * 23)) * t + 0.003 * sin(23 * t + i * 3)
				local r = (if distant then 0.024 else 0.011 + 0.0035 * cos(i * 73)) * (1 + 0.13 * sin(23 * t + i))
				return p + v(
					sin(q) * out,
					(0.030 + 0.018 * cos(i * 67)) * f
						- fall * t ^ 2 * (if outer then 0.17 + 0.83 * front else 0.14),
					-cos(q) * out
				),
					r * (1 - 0.69 * t ^ 6),
					0.92
			end)
		end
	elseif family <= 2 then
		return
	elseif family <= 5 then
		if distant and family ~= 4 then
			return
		end
		local n = if distant then 10 elseif style == 34 then 36 else 23 + k
		for j = 0, n do
			local a = (j / n - 0.5) * 2.40 + 0.036 * sin(17 * j + k)
			local wave = sin(7 * a + k + part)
			local lag = cos(15.7 * j + a * 16)
			local flow = if family == 5
				then -math.sign(a - center) * 0.38
				elseif family == 3 then 0.52 + 0.24 * sin(a + k) + 0.22 * part
				else 0.22 * sin(4 * a + k) + 0.11 * part
			strand(g, scale, if distant then 5 else 13, function(t)
				local q = a + flow * (1 - t) + 0.064 * sin(t * 7 + a * k) + 0.049 * lag * t
				local u = (0.74 + 0.12 * lag) * (1 - t)
				local p = envelope(q, u)
				local arc = sin(t * math.pi)
				local fall = if family == 4 then 0.023 else 0.003
				local front = math.max(0, cos(a))
				local tip = (fall + 0.016 * wave + 0.011 * lag) * front * t ^ 4
				local span = (0.019 + 0.006 * lag) * arc + 0.006 * t - 0.008 * (1 - t) ^ 4
				return p + v(sin(q) * span, (0.018 + 0.013 * wave) * arc - tip, -cos(q) * span),
					0.001 + ((if style == 34 then 0.012 else 0.017) + 0.005 * sin(j)) * arc ^ 0.76,
					0.43
			end)
		end
	elseif family <= 8 then
		return
	elseif family == 10 then
		-- Paired braids grow from parallel scalp paths to a tapered nape.
		for j = 0, 4 + k do
			local u = (j / (4 + k) - 0.5) * 1.71
			local r = math.sqrt(1 - u * u)
			for side = -1, 1, 2 do
				strand(g, scale, if distant then 9 else 33, function(t)
					local a = -1.12 + 2.96 * t
					local turn = side * 0.008 * sin(76 * t + j)
					local row = 0.030 * math.sin(math.pi * t) * math.sin(k * t * 3 + u)
					local x = u * 0.276 + row * (1 - u * u) + turn
					local rr = math.sqrt(math.max(0.1, 1 - (x / 0.295) ^ 2))
					return v(
						x,
						0.042 + 0.398 * rr * cos(a) + turn,
						0.037 + (if a < 0 then 0.351 else 0.408) * rr * sin(a)
					),
						0.018 * (0.66 + 0.34 * r) * math.min(1, 0.27 + 10 * t, 0.22 + 10 * (1 - t)),
						0.86
				end)
			end
		end
	elseif family == 9 or family == 11 then
		local n = if distant then 10 else 17 + 2 * k
		for j = 0, n - 1 do
			local a = 0.66 + j * (math.pi * 2 - 1.32) / (n - 1)
			local length = 0.094 + 0.024 * k + 0.058 * sin(3 * j + 1)
			strand(g, scale, if distant then 7 else 17, function(t)
				local q = a + (0.18 + center) * sin(math.pi * t) + 0.06 * sin(j + 9 * t)
				local p = envelope(q, math.max(0.042, 0.78 - 1.26 * t))
				local drop = math.max(0, (t - 0.585) / 0.415)
				local curl = if family == 9 then 0.009 * sin(53 * t + j) else 0.004 * sin(11 * t + j)
				local offset = 0.004 + 0.037 * sin(math.pi * t) + drop * 0.044 + curl
				return p + v(sin(q) * offset, math.max(-0.32 - p.Y, -drop * length), -cos(q) * offset),
					(if distant then 0.04 else 0.026 + 0.003 * sin(61 * t)) * math.min(1, 0.27 + 10 * (1 - t)),
					0.93
			end)
		end
	else
		-- A fixed knot used to float behind taller skulls, especially on the
		-- upper tie. Use the same occipital surface for the knot and tail.
		local bind = envelope(math.pi - center * 0.38, 0.301 + 0.034 * k) + v(0, 0.003, 0.006)
		local n = if distant then 6 elseif style == 106 then 27 else 17
		for j = 0, n - 1 do
			local a = 2 * math.pi * j / n
			local origin = envelope(a, 0.34)
			local b = v(0.156 * sin(a), 0.485 - 0.096 * math.abs(sin(a)), 0.221)
			if not distant then
				strand(g, scale, 11, function(t)
					return origin * (1 - t) ^ 2 + b * (2 * (1 - t) * t) + bind * t * t,
						0.004 + (if style == 106 then 0.010 else 0.017) * sin(math.pi * t),
						0.48
				end)
			end
			strand(g, scale, if distant then 7 else 14, function(t)
				local q = a + t * (2 + 0.55 * k)
				local radial = v(sin(q), cos(q), 0)
				if family == 12 then
					local spread = if style == 106 then 0.78 + 0.079 * sin(3 * a) else 1
					return bind + radial * ((0.016 + 0.069 * sin(t * math.pi)) * spread) + v(
						0,
						0.013,
						0.03 + 0.185 * t * spread
					),
						(0.025 + 0.042 * sin(t * math.pi)) * spread,
						0.89
				end
				local fall = 0.268 + 0.029 * k + 0.048 * sin(a * 3 + k) + 0.027 * cos(a * 7)
				local fan = 0.013 + 0.043 * sin(t * 2.45) + 0.015 * t
				return bind + v(
					0.022 * (sin(t * 7 + k) - sin(k)) + 0.018 * part * t,
					0.051 * sin(math.pi * t) - fall * t ^ 1.65,
					0.009 + 0.15 * t + 0.077 * sin(t * 2.84) + 0.009 * sin(7 * t + a) * t
				) + v(sin(q), 0.42 * cos(q), cos(q)) * fan,
					(if distant then 0.040 else 0.028 + 0.006 * cos(a * 5)) * (1 - 0.91 * t ^ 3),
					0.71
			end)
		end
	end
end

local function hair(g, style, dir, scale, distant)
	local prev
	g.fibers = not distant
	local rows = if distant then 6 else 14
	g.roots = {}
	g.project = function(p)
		local h = p.Y / scale
		local a = math.atan2(p.X, -p.Z + 0.04 * scale)
		-- Fold the chart over the nape so a triangle crossing ±pi never
		-- samples the whole width of the fibre pattern.
		if abs(a) > 2.38 then
			a = math.sign(a) * 2.38 * (math.pi - abs(a)) / (math.pi - 2.38)
		end
		local flow = if style == 2 or style == 3
			then 0.32 * dir
			elseif style >= 33 and style <= 56 then 0.21
			else 0.075
		local comb = 0.011 * sin(8 * h + a * 3 + style) + 0.018 * sin(a * 4 + h * 2)
		return Vector2.new(
			0.5 + a * 0.133 + flow * h * 0.36 + comb,
			g.roots[p] or math.clamp(0.32 + h * 1.25, 0.135, 1)
		)
	end
	if style == 13 and g.ink then
		-- Shaved stubble follows the skull, without a raised rim or a quiff.
		for i = 0, rows do
			local t = i / rows
			local ring = g:ring(if distant then 22 else 64, function(a)
				local root = PortraitHair.hairline(57, a) + 0.02 * cos(a)
				local y = root + (0.410 - root) * sin(t * math.pi * 0.5)
				local p = Geometry.skull(g.scalp, y, a)
				local density = smooth((y - root) / (0.105 - 0.055 * cos(a)))
				local n = v(sin(a) * (1 - t), t, -cos(a) * (1 - t)).Unit
				local r = if distant then 0.009 else 0.004
				local tone = 0.52 + 0.05 * math.noise(p.X * 77, p.Y * 63, p.Z * 55)
				return (p + n * (if i == 0 then -0.002 else r)) * scale, g.ink(tone, 1 - density)
			end)
			if prev then
				g:sew(prev, ring, if distant then nil else "fiber")
			end
			prev = ring
		end
		g:cap(prev, true)
		return
	end
	if style >= 17 then
		catalogue(g, scale, style, distant)
		return
	end
	for i = 0, rows do
		local ring = g:ring(if distant then 20 else 56, function(a)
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
	if not distant and style ~= 13 and style ~= 11 and style ~= 10 and style ~= 9 and style ~= 16 then
		feather(
			g,
			scale,
			style,
			function(a, t)
				return scalp(a, t, style, dir)
			end,
			if style == 2 or style == 3 then -0.255 * dir else -0.084,
			if style == 5 or style == 7 then 0.43 else 1
		)
	end
	if style == 9 or style == 16 then
		locks(g, style, scale, distant)
		return
	end
	if distant and style ~= 8 then
		return
	end
	if style == 5 then
		-- Taper the crop into the temples with short, overlapping forward sweeps.
		for i = 1, 73 do
			local a = i * 2.399963
			local u = 0.105 + 0.81 * (1 - math.sqrt(i / 74))
			local w = 0.015 + 0.007 * cos(a * 12)
			strand(g, scale, 6, function(t)
				local q = a + t * (0.18 - 0.31 * sin(a))
				local p = scalp(q, u + 0.10 - 0.20 * t, style, dir)
				local depth = 0.011 * sin(t * math.pi) - 0.006
				return p + v(sin(q), 1.7 * u, -cos(q)).Unit * depth, 0.002 + w * sin(t * math.pi) ^ 0.85, 0.62
			end)
		end
	elseif style == 10 or style == 11 then
		curls(g, style, scale)
	elseif style == 12 or style == 14 or style == 15 then
		fringe(g, style, scale)
	elseif style == 4 then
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
	elseif style == 1 then
		for i = -10, 10 do
			local angle = i * 0.112 + 0.025 * sin(4 * i)
			strand(g, scale, 7, function(t)
				local q = angle - (0.44 + 0.13 * sin(3 * angle)) * t
				local sweep = sin(t * math.pi)
				local p = scalp(q, 0.008 + t * (0.36 + 0.13 * cos(i * 11)), style, dir)
				local out = v(sin(q), 0.38 + t, -cos(q)).Unit
				return p + out * (0.011 * sweep - 0.008), 0.001 + (0.013 + 0.005 * sin(i)) * sweep, 0.46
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
				local d = 0.002 + 0.021 * sin(math.pi * t) ^ 0.74
				return p - v(0, 0.010, 0), d, 0.41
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
			local ease = 0.012 + row[2] + side * (0.012 + (ridge[style] or 0.021))
			return (p + v(sa * ease, 0, -ca * ease)) * scale,
				if i == 2 or i == 5 then 0.69 elseif j % 2 == 1 then 0.9 else 1
		end, true)
	end, color, Enum.Material.Plastic, 1, if choice == 4 then "accent" else nil)
end
function Hair.make(head, color, style, sweep, scale, distant, traits)
	local custom = traits and traits.contour and traits.contour.cut == style
	local sculpt = traits and traits.sections and (style >= 17 or style == 13) and traits.complexion
	local dir = if style == 2 or style == 3 then sweep else 1
	local part = Garment.fit(
		head,
		head,
		(if distant then "broadcast-hair/" else "studio-hair/")
			.. style
			.. "/"
			.. dir
			.. (if traits then traits.hairKey or "" else "")
			.. (if sculpt then "/" .. color:ToHex() .. sculpt:ToHex() else ""),
		if distant then "Coupe distante" else "Coiffure",
		function(g)
			if custom then
				PortraitHair.build(g, scale, style, distant, traits, color)
				return
			end
			Geometry.custom(g, traits, scale)
			if sculpt then
				g.scalp = traits
				g.ink = PortraitHair.palette(color, sculpt, true)
			end
			if traits and traits.profileLift and style ~= 13 then
				local warp = g.warp
				g.warp = function(point)
					-- A low crown compresses only the excess hair. A downward translation
					-- of the entire cap exposes the cranium on a short cut.
					local y = point.Y / scale
					local u = math.clamp((y - 0.095) / 0.32, 0, 1)
					local extra = math.max(0, y - 0.420)
					local rise = math.max(-0.77 * extra, traits.profileLift * u * u * (if sculpt then 0.64 else 1))
					local side = (traits.profilePart or 0) * math.min(0.24, 2 * extra)
					local padding = (if distant then 0.009 else 0.004) * u
					local p = point + v(side, rise + padding, 0) * scale
					return if warp then warp(p) else p
				end
			end
			hair(g, style, dir, scale, distant)
			if g.ink then
				for _, pt in g.points do
					if type(pt.shade) == "number" then
						pt.shade = g.ink(0.23 + pt.shade * 0.44)
					end
				end
			end
		end,
		if custom or sculpt then Color3.new(1, 1, 1) else color,
		Enum.Material.SmoothPlastic,
		1
	)
	if sculpt then
		-- Face.dress retains the vertex gradient only on this texture path.
		local material = part:FindFirstChildOfClass("SurfaceAppearance")
		if material then
			material:Destroy()
		end
		part.Material = Enum.Material.Plastic
		part:SetAttribute("VertexPigment", true)
	end
	return part
end
return table.freeze(Hair)
