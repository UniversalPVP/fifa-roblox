local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Fibres = require(Shared.HairFibres)
local Motion = require(Shared.HairMotion)
local Geometry = require(script.Parent.FootballerFaceGeometry)
local Garment = require(script.Parent.GarmentMesh)
local PortraitHair = require(script.Parent.PortraitHair)
local Flow = require(script.Parent.HairFlow)
local Blend = require(script.Parent.ScalpBlend)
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
local function strand(g, scale, steps, path, pinned)
	local prev
	-- Transport the cross-section down the lock. A fixed world reference
	-- flips when a bend crosses the axis and creates shiny broken facets.
	local track = if g.fibers then {} else nil
	local previousNormal
	local p, d, flat, dye = path(0)
	local last = p
	for k = 0, steps do
		local t = k / steps
		local following, radius, aspect, nextDye = path(math.min(1, (k + 1) / steps))
		local diff = following - last
		local axis = if diff.Magnitude > 1e-6 then diff.Unit else Vector3.yAxis
		local reference = if abs(axis.X) < 0.93 then Vector3.xAxis else Vector3.zAxis
		local tangent = if previousNormal then axis:Cross(previousNormal) else Vector3.zero
		local across = if tangent.Magnitude > 0.01 then tangent.Unit else axis:Cross(reference:Cross(axis)).Unit
		local normal = across:Cross(axis)
		previousNormal = normal
		local ring = g:ring(if g.fibers then 5 else 4, function(a)
			local width = d * (0.945 + 0.073 * sin(3 * a + 17 * t) + 0.032 * cos(5 * a + 39 * t))
			local shade = (0.65 + 0.16 * sin(3 * a + 9 * t) + 0.14 * sin(t * math.pi)) * (g.crownTint or 1)
			return (p + (across * cos(a) + normal * sin(a) * flat) * width) * scale,
				if dye then dye:Lerp(Color3.new(), 0.43 - 0.41 * shade) else shade
		end)
		if track then
			Fibres.trace(
				g,
				ring,
				t,
				0.12 + ((if g.guides then #g.guides else 0) * 0.618 % 1) * 0.76,
				0.003 + d * 1.32
			)
			for _, idx in ring do
				g.points[idx].hairWeight = if pinned then 0 else t * t
			end
			table.insert(track, { ring[1], ring[2], ring[3] })
		end
		if prev then
			g:sew(prev, ring, if g.fibers then "fiber" else nil)
		else
			g:cap(ring, false)
		end
		prev = ring
		last, p, d, flat, dye = p, following, radius, aspect, nextDye
	end
	if track then
		Fibres.track(g, track)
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

-- Fine, tapered blades share a comb direction and a raised central fibre.
-- Their sides follow the local head tangent. A closed tube has the wrong
-- highlight here and darkens the neighbouring locks even at grazing angles.
local function sweepLayer(g, scale, surface, style, family, k, center, part)
	local sculpt = g.scalp and g.scalp.contour
	local curtain = sculpt and sculpt.curtains
	local fit = g.scalp and g.scalp.fitHair
	local longFringe = (sculpt and sculpt.fringe) or (fit and fit.category == "f")
	local short = family < 3 or family > 5
	local periphery = if short then 68 else 109
	local n = if short then 96 else 156
	local steps = if short then 4 else 8
	for i = 1, n do
		local seed = i * 19.713 + k + (if fit then fit.phase else 0)
		local a = if i <= periphery
			then (i - 0.5) * 2 * math.pi / periphery - math.pi
			else ((i - periphery - 0.5) / (n - periphery) - 0.5) * 2.12
		a += 0.023 * sin(43.6 * i)
		local front = math.max(0, cos(a))
		local wave, lag = sin(6 * a + k + part), cos(15.7 * i + a * 16)
		local length = if short then 0.19 + 0.20 * front else 0.46 + 0.30 * front
		local fall = if family == 4
			then 0.046
			elseif style == 15 then 0.053 * (1 - gauss((a - center) / 0.28))
			else 0.004
		local tip = front * (fall + (if short then 0.003 else 0.009) * wave + 0.009 * lag)
		local flow = if family == 5
			then -math.clamp((a - center) * 6, -1, 1) * 0.43
			elseif family == 3 then 0.46 + 0.22 * sin(a + k) + 0.20 * part
			elseif family == 4 then 0.21 * sin(4 * a + k) + 0.11 * part
			elseif family >= 12 then 0.32 * sin(a)
			else 0.13 * cos(a + k) + 0.11 * part
		local offset = if i > periphery then 0.049 * (1 + sin(seed * 3.04)) else 0.007 + 0.012 * abs(lag)
		local width = (if short then 0.0047 else 0.0083) * (1 + 0.32 * lag)
		if fit and (family == 3 or family == 4) then
			flow += (0.32 * fit.split + 0.17 * fit.lean) * front
			width *= 1 + 0.16 * fit.curl
		end
		-- Extend only the free ends. Lowering the entire scalp to form a
		-- fringe painted a second hairline halfway down the forehead.
		if longFringe or curtain then
			local split = 1 - gauss((a + 0.035) / 0.23)
			if longFringe then
				tip = front * (0.081 + 0.019 * wave + 0.015 * lag - (if fit then fit.edge.Y * 0.024 else 0))
				flow = -0.23 * sin(2 * a) + 0.04 * wave + (if fit then fit.split * 0.21 else 0)
			else
				tip = split * (0.034 + 0.041 * abs(sin(a)) + 0.016 * wave + 0.012 * lag)
				flow -= 0.19 * sin(a)
			end
			offset = 0.018 + 0.026 * (1 + lag)
			width *= 1.23
		end
		local previous
		local track = {}
		for j = 0, steps do
			local t = j / steps
			local arc = sin(t * math.pi)
			local u = offset + t * (length + 0.098 * lag)
			local q = a + flow * t + (0.054 * sin(t * 7 + a * k) + 0.025 * sin(t * 11 + seed)) * arc
			local p = surface(q, u)
			local side = v(cos(q), 0, sin(q))
			local up = v(sin(q) * (1 - u), 0.17 + u, -cos(q) * (1 - u)).Unit
			local taper = 0.07 + 0.93 * arc ^ 0.67
			local strandWidth = width * taper
			local depth = width * (0.5 + 0.75 * arc + 0.28 * sin(t * 11 + seed)) - 0.006 * t ^ 4
			local distance = tip * (1 - t) ^ 4
			if longFringe or curtain then
				local release = (1 - t) ^ 3
				local waveOut = (0.018 + 0.006 * lag) * sin(t * 11 + 0.26 + 0.18 * wave)
				-- Lay the tips over the convex forehead, rather than passing
				-- through it. Leave the eyebrows and ear rims visible.
				depth += release * (0.003 + front * (0.012 + 0.15 * tip) + waveOut)
				distance = math.min(p.Y - 0.056, tip * release)
				distance = math.max(0, distance)
				p += side * (0.016 * sin(11 * t + 3 * a) * arc)
			end
			p += up * depth - v(0, distance, 0)
			local row = {}
			for edge = -1, 1 do
				local pos = p + side * (edge * strandWidth) - up * (0.52 * strandWidth * abs(edge))
				local tone = (0.81 - 0.22 * abs(edge) + 0.12 * sin(seed) + 0.08 * sin(9 * t + seed))
					* (g.crownTint or 1)
				row[edge + 2] = g:point(pos * scale, tone)
				g.points[row[edge + 2]].hairWeight = t * t
			end
			Fibres.trace(g, row, t, 0.08 + 0.84 * (i * 0.618 % 1), 0.007 + strandWidth)
			table.insert(track, row)
			if previous then
				for e = 1, 2 do
					g:face(previous[e], row[e], previous[e + 1], "fiber")
					g:face(previous[e + 1], row[e], row[e + 1], "fiber")
				end
			end
			previous = row
		end
		Fibres.track(g, track)
	end
end

-- A rounded crown grows outwards along the vault. At the top the normal,
-- sampling position and length converge, regardless of the meridian.
local function curlSurface(family, k, fit, distant)
	local tight, full = family == 6, family == 8
	local seed = k * 0.871 + (if fit then fit.phase else 0)
	local width = if fit then fit.width else 0
	local sides = if fit then fit.side else 0
	local fullness = if fit then fit.crown.Y else 0
	local density = if fit then fit.curl else 0
	local angle = if fit then fit.lean else 0
	local amount = if tight then 0.027 elseif full then 0.105 else 0.058
	local top = amount + fullness * (if tight then 0.024 else 0.047)
	local flank = (if tight then 0.012 elseif full then 0.068 else 0.035)
		+ (0.024 * width + 0.014 * sides) * (if tight then 0.54 else 1)
	local spread = if tight then 0.009 elseif full then 0.023 else 0.017
	if fit and fit.fibre then
		spread *= 1 + 0.23 * fit.fibre.X
		top = math.max(0.005, top + fit.loft * amount * 0.20)
		angle += fit.fibre.Y * 0.35
	end
	local frequency = (if tight then 26 elseif full then 14 else 19) * (1 + density * 0.19)
	-- A high fade with a narrow crown can be taller in the middle than on
	-- either side. Use the measured valley on each side, even on a coil
	-- profile whose centre height was supplied separately.
	local crest = if fit and fit.grade == "highFade" and not tight
		then smooth(-width * 1.15) * smooth(fullness - (fit.crown.X + fit.crown.Z) * 0.5)
		else 0
	local loose = if full then 1 elseif tight then 0 else 0.53
	local spreadSide = loose * smooth(sides * 1.5) * smooth(width * 1.8)
	return function(p, a, y, line, fade)
		local front = math.max(0, cos(a))
		local delta = y - line
		local emergence = smooth(delta / (0.024 + 0.32 * fade))
		local exposed = smooth(delta / (0.105 - front * 0.024))
		local densityAtEar = smooth((y - 0.026 + 0.064 * front) / 0.181)
		local weight = exposed * (0.13 + 0.87 * densityAtEar)
		local normal = v(p.X, math.max(0, y - 0.153), (p.Z - 0.047) * 0.77).Unit
		local lift = normal.Y * normal.Y
		local x = math.clamp(p.X * 4.1, -1, 1)
		local bias = 0
		if fit then
			local outer = if x > 0 then fit.crown.X else fit.crown.Z
			bias = (outer - fullness) * math.abs(x) * 0.031 + angle * x * 0.009
		end
		-- World-independent 3D noise keeps the size of a coil consistent
		-- along the hairline, on the crown and across the nape UV seam.
		local q = p * frequency
		local wave = math.noise(q.X + seed, q.Y, q.Z)
		local tuft = math.noise(q.X * 0.48, q.Y * 0.48, q.Z * 0.48 + seed)
		-- Break the spherical edge into clusters at both distances. The
		-- same field lies under the short filaments and their shadow.
		local crown = smooth((y - 0.14) * 4.1)
		local cluster = tuft * (1 + loose * 0.45) + 0.27 * (math.abs(wave) - 0.22)
		local relief = spread * (0.96 * cluster + (if distant then 0.23 else 0.76) * wave)
		local length = flank + (top - flank) * lift + bias + relief
		if fit and fit.coil then
			-- Soften the transition from cropped temple to crown. Direction
			-- follows the skull even at the last ring where meridians meet.
			local volume = fit.coil
			length = flank
				+ (volume.X - flank) * lift
				+ bias * 0.75
				+ relief * volume.Y * (if tight then 1.31 else 1.11)
				+ volume.Z * front * (1 - lift) * weight
		end
		length += spreadSide * (1 - lift) * 0.021
			+ crest * crown * (0.071 * gauss((x - angle * 0.11) / 0.37) - 0.018)
		local support = (if distant then 0.009 else 0.004) * emergence - 0.005 * (1 - emergence)
		local shape = p + normal * (support + weight * math.max(0, length))
		shape += v(0, spreadSide * weight * (0.025 * crown - 0.018 * (1 - crown)), 0)
		local shade = 0.65 + weight * (0.07 + 0.28 * tuft + 0.29 * wave)
		if fit and fit.coil then
			-- A raised cluster catches the light on its upper surface.
			-- Keep the shadows under the neighbouring coils dark.
			shade += weight * (0.08 + 0.14 * tuft + 0.13 * wave)
		end
		return shape, shade, 1 - emergence, normal, weight
	end
end

-- Short paired hooks emerge from the underlayer. Both ends are planted
-- in the same patch. Their length and profile follow the local fade.
local function curlTips(g, scale, surface, family, k, fit)
	local count = if fit and fit.growth == "locks" then 171 elseif family == 6 then 305 else 282
	local phase0 = k + (if fit then fit.phase else 0)
	local base = if family == 6 then 0.008 elseif family == 8 then 0.017 else 0.012
	local texture = if fit then math.clamp(fit.curl, -1, 1) else 0
	local loft = if fit and fit.fibre then fit.loft else 0
	for i = 1, count do
		local seed = i * 12.945 + phase0
		local a = i * 2.399963 + phase0
		local u = 0.15 + 0.83 * (1 - math.sqrt(i / (count + 1))) + 0.027 * sin(seed * 1.31)
		local p, shade, _, up, weight = surface(a, u)
		if weight < 0.27 then
			continue
		end
		local across = up:Cross(v(sin(a), -1, -cos(a))).Unit
		local side = across * cos(seed) + across:Cross(up) * sin(seed)
		local orthogonal = side:Cross(up)
		-- Nearby pairs follow the same lay. Ellipse, pitch and which end
		-- emerges higher vary from tuft to tuft, not from vertex to vertex.
		local tuft = math.noise(10 * p.X, 10 * p.Y + phase0, 10 * p.Z)
		local radius = base * (1 + 0.25 * sin(seed * 4.93) + 0.32 * tuft + 0.08 * loft) * weight
		local turn = 3.84 + 0.79 * cos(seed * 2.7) + 0.62 * texture + 0.49 * tuft
		local extension = 0.75 + 0.20 * sin(seed * 1.74)
		local lift = 1.96 + 0.21 * sin(seed * 3.61) + 0.25 * tuft + 0.14 * loft
		-- Dyed curls share their dark roots. Select a lock once so its
		-- companion strand follows the same colour, even in motion.
		local highlight = fit and fit.lights and u > 0.19 and (i * 0.618 + phase0) % 1 < (fit.scatter or 0)
		if highlight and fit.glaze then
			radius *= 1.27
			turn += 0.74
		end
		local forelock = fit and fit.coil and math.max(0, cos(a)) ^ 3 * smooth((0.59 - u) / 0.27) or 0
		if fit and fit.coil then
			radius *= 1.21 + forelock * (0.55 + 0.28 * sin(i)) + 0.14 * cos(seed)
			turn += 1.04 * forelock
		end
		local bend = side * (0.63 * tuft + 0.19 * cos(seed * 7.5)) + orthogonal * (0.39 * sin(seed))
		for thread = 0, 1 do
			local track = if thread == 0 then {} else nil
			local prev
			for j = 0, 5 do
				local t = j / 5
				local arch = sin(t * math.pi)
				local phase = t * turn + thread * 0.34 + 0.22 * arch * cos(seed)
				local axis = side * cos(phase) + orthogonal * (extension * sin(phase))
				local point = p
					+ axis * (radius * (0.77 + thread * 0.32 + t * 0.18))
					+ bend * (radius * arch)
					+ up * (radius * ((lift - thread * 0.21 + (t - 0.5) * sin(seed)) * arch - 0.77))
				if forelock > 0 then
					point += v(0.39 * sin(seed), -2.13, -0.32) * (radius * arch * forelock)
				end
				local width = (axis - up * (0.52 * cos(phase)))
					* (radius * (0.28 - thread * 0.18) * (1 - 0.82 * t ^ 3) * (0.38 + 0.62 * arch))
				local value = shade + 0.08 * sin(seed) + 0.10 * arch
				local first = g:point((point - width) * scale, value)
				local last = g:point((point + width) * scale, value * 0.75)
				if highlight then
					local mix = (0.82 + 0.16 * sin(seed)) * math.sqrt(math.max(0, arch)) * weight
					g.points[first].shade = g.ink(value):Lerp(fit.lights, mix)
					g.points[last].shade = g.ink(value * 0.75):Lerp(fit.lights, mix * 0.73)
				end
				g.points[first].hairWeight, g.points[last].hairWeight = arch * 0.32, arch * 0.32
				local shading = up * 11 + axis * 2.4
				g.points[first].normal, g.points[last].normal = shading, shading
				Fibres.trace(
					g,
					{ first, last },
					t,
					0.08 + 0.84 * ((i * 0.618 + thread * 0.05) % 1),
					0.004 + radius * 0.54
				)
				if track then
					table.insert(track, { first, first, last })
				end
				if prev then
					g:face(prev, first, prev + 1, "fiber")
					g:face(prev + 1, first, last, "fiber")
				end
				prev = first
			end
			if track then
				Fibres.track(g, track)
			end
		end
	end
end

-- Keep recognisable older cuts on the same anatomical support as newer ones.
-- These indices only choose a construction method. Player data stays unchanged.
local patterns = { 33, 37, 39, 67, 25, 34, 91, 106, 83, 60, 75, 43, 17, 47, 49, 97 }

-- The reference is in screen coordinates. Sample its left/centre/right
-- measurements on a continuous arc with the same sign at both LODs.
local function arc(measures, s)
	local outer = if s > 0 then measures.X else measures.Z
	return measures.Y + (outer - measures.Y) * smooth(abs(s) * 1.47)
end
local function stations(pattern, style, head)
	local family = math.floor((pattern - 17) / 8) + 1
	local k = (pattern - 17) % 8 + 1
	local center = ({ 0, 0.07, -0.04, 0, 0.27, -0.16, 0.11, 0 })[k]
	local back = ({ 0.006, 0.035, -0.009, -0.023, 0.022, -0.004, -0.027, -0.042 })[k]
	local curly = family >= 6 and family <= 8
	local part = math.clamp((head.profilePart or 0) * 7.5, -1, 1)
	local lift = math.clamp((head.profileLift or 0) * 12, -1, 1)
	local landmark = if family <= 2 then 57 elseif family >= 12 then 106 elseif curly or family >= 9 then 99 else 34
	local taper = family <= 2 or curly or style == 34 or style == 99
	local band = if style == 13
		then 0.147
		elseif family <= 2 or style == 57 then 0.131
		elseif family == 8 then 0.083
		elseif curly then 0.108
		elseif taper then 0.098
		else 0.066

	-- Identical meridians recur down every ring of the face and the cap.
	-- Keep only those headings, not thousands of unique blade positions.
	local lower, widths, stored = {}, {}, 0
	return function(a)
		if lower[a] then
			return lower[a], widths[a]
		end
		local s, c = sin(a), cos(a)
		local front, rear = math.max(c, 0), math.max(-c, 0)
		local side = smooth((0.91 - c) * 1.94)
		local peak = gauss((s - center) / 0.32)
		local temple = gauss((abs(s) - 0.63) / 0.19)
		local line
		if family <= 2 or curly then
			line = 0.016 + 0.132 * smooth((c - 0.23) / 0.56) + (back - 0.195) * rear ^ 1.46
			line += 0.014 * gauss((c + 0.11) / 0.26) - 0.026 * gauss((c - 0.26) / 0.13)
			line += front * (0.014 * temple - 0.008 * peak) + 0.006 * sin(7 * a + k + part)
		else
			line = PortraitHair.hairline(landmark, a) + back * rear - 0.023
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
		line += front * (0.49 * edge + 0.014 * s * part - 0.013 * lift + 0.004 * sin(8 * a + k))
		if family == 4 then
			line -= (0.020 + 0.011 * sin(7 * a + k + part)) * front
		end
		if head.contour and head.contour.fringe then
			line -= 0.049 * front
		elseif head.contour and head.contour.curtains then
			line += 0.028 * peak * front - 0.022 * rear
		end
		-- Extend the low-density region down toward the ear and up the
		-- occiput. A thin rim there reads as a hard, level cap in profile.
		local fade = 0.039 + (band - 0.034) * side * (1.19 + 0.15 * sin(2 * a + k) + 0.12 * lift)
		line -= side * (if taper then 0.029 else 0.014)
		line += 0.0015 * sin(19 * a + part)
		local fit = head.fitHair
		if fit then
			local measured = arc(fit.edge, s)
			local isFringe = fit.category == "f"
			local light = family <= 2 or family == 6
			local amount = if light then 0.044 elseif isFringe then 0.027 else 0.054
			line += front * amount * measured - rear * 0.055 * fit.tail
			line -= (1 - front) * (1 - rear) * 0.032 * fit.side
			line += 0.004 * sin(11 * a + fit.phase) + 0.011 * fit.lean * s * front
			fade *= math.clamp(1 - 0.58 * fit.side * side, 0.43, 1.35)
			if family == 8 or fit.category == "f" then
				fade *= 0.68
			end
		end
		if stored < 198 then
			lower[a], widths[a] = line, fade
			stored += 1
		end
		return line, fade
	end
end

-- The head paints the sparse region on its own surface. The denser part
-- of the groom only protrudes where the follicles already have coverage.
Hair.configure = Fibres.configure
-- Optional local palette, keyed by the portrait rather than its club or slot.
local choices
function Hair.pilot(traits, uid, style, sculpture)
	if choices == nil then
		local m = Shared:FindFirstChild("PilotCuts")
		if not m then return end
		local ok, recipes = pcall(require, m)
		choices = if ok then recipes else {}
	end
	local recipe = choices[uid]
	if not recipe then
		local module = Shared:FindFirstChild("RosterHair")
		if not module then return end
		-- Prepare on a copy. Invalid data must not replace the original
		-- hairline or remove hand-fitted contours on the source portrait.
		local copy = table.clone(traits)
		local ok, item, builder, line = pcall(function()
			return require(module).prepare(copy, uid, style, Hair.roots, sculpture)
		end)
		if not ok then
			warn("Coiffure d'origine conservée", uid, item)
			return
		end
		if not item then return end
		traits.oldHairFit, traits.oldFlow = traits.fitHair, traits.flow
		traits.fitHair, traits.flow = copy.fitHair, copy.flow
		traits.pilotHair, traits.pilotBuilder, traits.pilotLine = item, builder, line
		local suffix = "/278/" .. uid .. "/" .. item.style
		traits.hairKey = (traits.hairKey or "") .. suffix
		traits.surfaceKey = (traits.surfaceKey or tostring(traits.variant)) .. suffix
		return
	end
	if style ~= recipe.previous then
		return
	end
	local m = Shared:FindFirstChild(if recipe.short then "PilotShort" else "PilotStrands")
	if not m then
		return
	end
	local original = traits.fitHair
	local ok, builder, line = pcall(function()
		local lib = require(m)
		return lib, lib.roots(style, traits, recipe)
	end)
	if not ok then
		traits.fitHair = original
		warn("Coiffure d'origine conservée", uid, builder)
		return
	end
	traits.pilotHair, traits.pilotBuilder, traits.pilotLine = recipe, builder, line
	traits.oldHairFit = original
	local suffix = "/277/" .. uid .. "/" .. recipe.style .. "/" .. recipe.length
	traits.hairKey = (traits.hairKey or "") .. suffix
	traits.surfaceKey = (traits.surfaceKey or tostring(traits.variant)) .. suffix
end

function Hair.roots(style, traits)
	if traits.pilotLine then
		return traits.pilotLine
	end
	if not traits.fittedCut and traits.studied and traits.contour and traits.contour.cut == style and (style == 34 or style == 106) then
		return function(a)
			local side = smooth((math.abs(math.atan2(sin(a), cos(a))) - 0.85) / 0.50)
			return PortraitHair.hairline(style, a) - 0.008, if style == 34 then 0.034 + 0.148 * side else 0.036
		end
	end
	-- The bespoke sculpt has no sampled latitude table. It still needs
	-- pigment under its individual waves, including at broadcast distance.
	if traits.sculptId and style == 57 then
		return PortraitHair.coiledRoots
	end
	if traits.tune and traits.trim.grade then
		return Blend.roots(traits.trim)
	end
	if traits.flow then
		return Flow.roots(traits.flow)
	end
	if traits.sections or traits.tune or traits.fittedCut then
		local fit = traits.fitHair
		if fit and fit.grade then
			return Blend.roots(fit)
		elseif not fit and traits.skinPhase then
			-- No photographic estimate. Retain the artist's choice and
			-- existing meridian instead of assigning a fictional fade.
			traits.trim = { phase = traits.skinPhase }
		end
		return stations(patterns[style] or style, style, traits)
	end
	return nil
end

-- A loose braid follows the crown until the bend above the ear. After
-- that point, let gravity set the direction instead of tracing the skull.
-- The two wound strands collapse into one at broadcast distance.
local function hangingBraids(g, scale, distant, fit, envelope)
	local seed = fit.phase
	local length, start, radius = fit.braids.X, fit.braids.Y, fit.braids.Z
	local count = if fit.twinPlaits then 2
		elseif fit.growth == "plaits"
		then (if distant then 4 else 6)
		elseif distant then 7
		elseif radius > 0.016 then 10
		else 14
	for i = 0, count - 1 do
		local a = start + (2 * math.pi - 2 * start) * i / (count - 1) + 0.065 * sin(seed + 11 * i)
		if fit.twinPlaits then
			a = math.pi + (if i == 0 then -0.83 else 0.83) + 0.027 * sin(seed + 11 * i)
		elseif fit.growth == "plaits" then
			a += 0.21 * sin(a)
		end
		local depth = 0.21 + 0.065 * sin(7 * i + seed)
		local anchor = envelope(a, depth)
		local stagger = 0.045 * cos(i * 5 + seed) + 0.028 * sin(i * 2.71)
		local fall = length * (1 - 0.47 * math.max(0, cos(a))) + stagger
		local spread = 0.031 + 0.023 * sin(a) ^ 2 + 0.017 * cos(a * 11 + seed)
		if fit.facePlaits then
			-- The two shorter front plaits end just above the cheeks.
			-- Leave the longer pair behind the ears clear of the collar.
			local front = i == 0 or i == count - 1
			fall = if front then anchor.Y + .042 + .014 * sin(seed + i) else .62
			spread = if front then .043 else .068
		end
		-- 31.4 radians was almost exactly five full turns. Use a
		-- distinct phase per braid and stagger the pitch of each weave.
		local thickness = radius * (1 + 0.14 * sin(i * 2.397 + seed))
		local pitch = 38 + 4 * sin(5.3 * i + seed)
		local narrow = 0.63 + 0.11 * cos(2.69 * i + seed)
		for side = if distant then 0 else -1, 1, 2 do
			strand(g, scale, if distant then 6 else 25, function(t)
				local release = smooth(t * 3.3)
				local phase = pitch * t + 5.32 * i + seed + 0.38 * sin(11 * t + i)
				local sweep = a + 0.09 * t * sin(i * 3.71) + 0.058 * t * sin(9 * t + i)
				if fit.facePlaits then
					sweep = a + sin(a) * (.145 * release + .047 * sin(6.7 * t + i))
				end
				local radial = v(sin(sweep), 0, -cos(sweep))
				local cross = v(radial.Z, 0, -radial.X)
				local root = if t < 0.31 then envelope(a, depth + 0.28 * (1 - release)) else anchor
				local bend = spread * release + 0.018 * sin(8 * t + i) * t
				local drop = math.max(0, t - 0.18) / 0.82
				local position = root
					+ radial * (bend - 0.012 * (1 - release))
					- v(0, math.min(0.33 + anchor.Y, drop * fall), 0)
				local twist = thickness * (1 - 0.32 * smooth((t - narrow) / (1 - narrow)) - 0.46 * t ^ 12)
				return position + (radial * cos(phase) + cross * sin(phase)) * (side * twist * 0.49),
					twist * (if distant then 1.21 else 0.76),
					0.94
			end)
		end
	end
end

-- Close, individually rooted rows and their partings share this coordinate
-- system. The first span opens into a fan from one point near the brow.
local function cornrowLayout(mode, t)
	if mode == "fan" then
		local open = smooth(t / 0.36)
		return 0.235 * sin(2 * math.pi * t) - 0.045, 0.51 + 0.74 * open
	elseif mode == "plaits" then
		return 0.098 * sin(2 * math.pi * t), 1.32
	end
	return 0.052 * sin(math.pi * t), 1.17
end

local function cornrows(g, scale, distant, fit, envelope, intervals)
	local mode = fit.growth
	local small = mode == "rows"
	local blond = Color3.fromRGB(161, 130, 99)
	for j = 0, intervals do
		local strandX = 2 * j / intervals - 1
		local width = (if small then 0.0058 elseif mode == "fan" then 0.009 else 0.008)
			* (1.01 + 0.09 * cos(j * 7.3 + fit.phase))
		for side = if distant then 0 else -1, 1, 2 do
			strand(g, scale, if distant then 9 else 34, function(t)
				local offset, span = cornrowLayout(mode, t)
				local phase = t * 76 + j * 2.3 + 0.47 * cos(t * 17 + j)
				local angle = offset + span * strandX + side * width * 2.7 * sin(phase)
				local swing = t * math.pi
				local az = math.atan2(sin(angle), cos(swing) * cos(angle))
				local lat = math.asin(math.min(1, sin(swing) * cos(angle))) * 2 / math.pi
				local p = envelope(az, lat)
				local axis = v(sin(az) * (1 - lat), lat, -cos(az) * (1 - lat)).Unit
				local grown = smooth(t * 11) * smooth((1 - t) * 10)
				local rise = (width * (0.73 + side * 0.44 * cos(phase)) + 0.002) * grown - 0.006 * (1 - grown)
				local size = width * (if distant then 1.42 else 1) * (0.26 + 0.74 * grown)
				local dye
				if mode == "fan" and side >= 0 and g.ink then
					local touch = if strandX > 0.2 then 0.78 * gauss((t - 0.226) / 0.134) else 0
					local tip = smooth((t - 0.57 - 0.081 * cos(j)) / 0.19)
					dye = g.ink(0.54):Lerp(blond, (touch + tip) * (0.70 + 0.21 * sin(phase)) * grown)
				end
				return p + axis * rise, size, 0.94, dye
			end, true)
		end
	end
end

-- A close curly crown, with longer lengths held together at the back.
-- Use the fitted occiput to place the band and clear the nape as they fall.
local function gatheredLocks(g, scale, distant, fit, envelope)
	local count = if distant then 7 else 18
	for i = 1, count do
		local phase = i * 2.39996 + fit.phase
		local lane = 2 * (i - 0.5) / count - 1
		local drop = 0.416 + 0.131 * sin(phase + 2.83) + 0.086 * cos(i * 3.64)
		local root = math.pi - lane * 0.88
		local width = (if distant then 0.028 else 0.016) * (1 + 0.13 * sin(phase))
		strand(g, scale, if distant then 8 else 17, function(t)
			local pull = smooth(t / 0.34)
			local fall = math.max(0, (t - 0.28) / 0.72)
			local base = envelope(root + (math.pi - root) * pull, 0.38 - 0.20 * pull)
			local sway = 0.012 * sin(t * 12 + phase) + 0.003 * sin(t * 23 + phase)
			local spread = 0.045 + 0.195 * fall
			local back = 0.043 + fall * (-0.028 - 0.089 * lane * lane + 0.035 * sin(phase))
			local offset = v(spread * lane + sway, 0.029 * cos(phase) - fall * drop, back + sway)
			local p = base + offset * pull + v(0, 0, 0.015 * sin(math.pi * pull) - 0.007 * (1 - pull))
			local endWeight = 1 - 0.27 * smooth((t - 0.68 - 0.085 * sin(phase)) / 0.26) - 0.45 * t ^ 15
			local pigment
			if fit.lights and g.ink then
				local falloff = smooth((fall - 0.48 - 0.19 * cos(phase)) / 0.35)
				pigment = g.ink(0.52):Lerp(fit.lights, falloff * (0.72 + 0.21 * sin(phase)))
			end
			return v(p.X, math.max(-0.49, p.Y), p.Z), width * endWeight * (1 + 0.087 * sin(47 * t + phase)), 0.97, pigment
		end)
	end
end

-- Each pattern has its own front, crown, sideburns and nape. The distant surface
-- follows the same envelope as the close mesh, including tied and free lengths.
-- The part, the root and the falling section stay in the same local
-- frame. Both levels keep the same outline, including the front tips.
local function looseLocks(g, scale, distant, fit, envelope)
	local dyed = fit.growth == "tips"
	local length, start, radius = fit.braids.X, fit.braids.Y, fit.braids.Z
	local perimeter = fit.perimeter or (if dyed then 19 else 23)
	local count = if distant then perimeter else perimeter + (fit.inner or (if dyed then 18 else 14))
	for i = 0, count - 1 do
		local inner = i >= perimeter
		local phase = i * 2.396 + fit.phase
		local f = if inner then (i - perimeter + 0.5) / (count - perimeter) else (i + 0.5) / perimeter
		local a = start + (2 * math.pi - 2 * start) * f + 0.061 * sin(phase)
		local front = math.max(0, cos(a))
		local endAngle = a + 0.069 * sin(phase * 2)
		local root = if inner then 0.73 + 0.17 * cos(phase) else 0.42 + 0.11 * sin(phase)
		local base = envelope(endAngle, 0.12)
		local drop = math.min(
			base.Y + 0.375 + 0.055 * sin(3.12 * phase),
			length * (1 + 0.25 * sin(phase) + 0.084 * cos(5 * phase)) * (if inner then 0.69 else 1)
		)
		local texture = math.clamp((fit.curl + 0.3) / 1.3, 0, 1)
		local spring = (if dyed then 0.45 else 0.84) * texture
		local width = radius * (1 + 0.18 * cos(phase) + 0.13 * spring) * (if distant then 1.16 else 1)
		local travel = 8.6 + 2.5 * sin(phase * 2.3) + texture * 3.6
		local unwind = 0.69 + 0.10 * cos(phase * 1.5)
		-- Preserve face framing. A strand above an eye catches on
		-- the brow, those outside the temples continue down freely.
		drop *= 1 - spring * 0.24 * smooth((front - 0.58) / 0.42)
		local bleach = 0.38 + 0.14 * sin(phase * 3)
		strand(g, scale, if distant then 7 else 17, function(t)
			local release = smooth((t - 0.29) / 0.38)
			local q = endAngle + (0.25 * sin(phase + 2.5 * t) + a - endAngle) * (1 - release)
			local h = envelope(q, root + (0.12 - root) * smooth(t / 0.64))
			local fall = math.max(0, (t - 0.52) / 0.48)
			local swing = (if dyed then 0.009 else 0.017) * sin(travel * t + phase) * fall
				+ (if dyed then 0.004 else 0.048) * sin(phase) * fall
			local ripple = 0.0033 * sin(23 * t + phase) + spring * 0.014 * cos(travel * t + phase) * release
			if fit.kink then
				-- Arc apart below the temples. The new displacement starts at
				-- zero on the hairline and is shared by the two mesh levels.
				local loosen = fit.kink * smooth(fall * 2.5)
				swing += loosen * (0.014 * sin(13 * fall + phase) + 0.018 * sin(phase * 2.6))
				ripple += loosen * (0.009 * cos(10 * fall + phase) + 0.014 * fall)
			end
			local out = -0.014 + smooth(5 * t) * (0.024 + 0.021 * sin(math.pi * t) + ripple)
				+ release * (0.031 + 0.019 * cos(phase) + 0.018 * front)
			local bow = spring * sin(t * math.pi) * smooth(t * 3.5)
			out += 0.027 * bow
			local p = h + v(
				sin(q) * out + cos(q) * swing,
				0.021 * sin(t * math.pi) + 0.024 * bow - drop * fall,
				-cos(q) * out + sin(q) * swing
			)
			local tone
			if dyed and g.ink then
				local mix = smooth((t - bleach) / 0.30) * (0.84 + 0.11 * cos(phase))
				tone = g.ink(0.52):Lerp(fit.lights, mix)
			elseif fit.dipEnds and g.ink then
				-- Pale ends on a few long twists, with no bleach at the scalp.
				local tip = smooth((t - fit.dipEnds - .06 * cos(phase)) / .22)
				tone = g.ink(.67):Lerp(fit.lights, tip * (.56 + .28 * sin(phase * 2.3)))
			end
			local endWeight = 1 - 0.21 * smooth((t - unwind) / (1 - unwind)) - 0.45 * t ^ 14
			return p, width * (1 + 0.092 * sin(37 * t + phase)) * endWeight, 0.91, tone
		end)
	end
end

-- Centre-parted long hair drapes across the scalp before hanging free.
-- Interpolate the whole lock, not the height and azimuth independently:
-- a changing angle sampled along the hairline also changes the height
-- of the temple, which used to put a sharp kink in front of the ear.
local function partedWaves(g, scale, distant, fit, envelope)
	local spread = math.clamp((fit.width + fit.side + 1) / 3, 0, 1)
	local curl = math.clamp((fit.curl + 0.35) / 1.35, 0, 1)
	local frame = fit.waveFrame
	local part = if frame then frame.Z else fit.split * 0.067
	local length = 0.104 + 0.262 * fit.tail
	local count = if distant then 6 else 16
	local steps = if distant then 10 else 23
	for sign = -1, 1, 2 do
		for i = 1, count do
			local lane = (i - 0.5) / count
			local phase = fit.phase + i * 2.396 + sign * 1.48
			local root = lane * 1.49 - 0.57
			local e = envelope(if root < 0 then 0 else math.pi, 1 - abs(root))
			local seam = v(part * (1 - 0.66 * lane), e.Y - 0.018, e.Z)
			local front = (1 - lane) ^ 2
			local free = if fit.band then 0.25 else 1
			local start = if fit.band then 1.38 else 1.02 - 0.11 * fit.lean * sign
			local a = start + (math.pi - start) * lane
			local side = sin(a)
			local radial = v(sign * side, 0, -cos(a))
			local tangent = v(sign * cos(a), 0, side)
			local peak = envelope(sign * a, 0.63)
			local temple = envelope(sign * a, 0.39)
			local ear = envelope(sign * a, 0.14)
			local asym = 0.016 * sign * fit.lean + 0.012 * sin(phase)
			-- Only the front section lifts away from the part. Keep the
			-- shoulder of the arc low enough for a continuous side profile.
			local crown = free * (.002 + .012 * spread + asym * .68 - .023 * front)
			local crest = seam:Lerp(peak, .60)
				+ v(.028 * sign * side, crown, -.027 * front + .009 * cos(phase))
			local bend = .032 + (.015 + .022 * spread) * side * free
			local wave = 7.5 * lane + 0.53 * fit.phase + 0.34 * sign + 0.37 * sin(phase)
			local low = ear + radial * (bend + asym)
			local endY = -length + front * .20 + .048 * sin(phase) + .043 * cos(2 * wave)
			local function fall(t)
				local cycle = wave + t * (4.6 + 3.6 * curl + .68 * cos(phase))
				local swing = sin(cycle) * (.019 + .014 * spread)
				local turn = (cos(cycle) * (.023 + .025 * curl) + (.063 + .035 * front) * t) * side
				return low + radial * swing + tangent * turn + v(0, (endY - low.Y) * t, 0)
			end
			local controls = {
				seam,
				crest,
				peak + radial * (bend * .56) + v(0, .009 + asym, -.022 * front),
				temple + radial * (bend + .016 * cos(wave)) + tangent * (.028 * sin(wave) + .022 * sign * fit.lean),
				fall(0), fall(0.25), fall(0.5), fall(0.75), fall(1),
			}
			local forelock = frame and lane < .15
			if forelock then
				-- Trace the parting over the forehead and roll onto the
				-- outside of the temple. Keep both sides asymmetric. The
				-- hairline and the lengths now share the same landmarks.
				local q = lane / .15
				local tilt = sign * part * 3.8
				local span = .69 + .25 * q + tilt * .28
				local lift = frame.Y * (1 - .68 * tilt + .19 * sin(phase))
				local endAt = frame.X * (.68 + .27 * cos(phase) - tilt) + .052 * q
				local rootAt = envelope(part * 3.5, .17 + q * .30)
				local leading = envelope(sign * (.29 + .20 * q) + part * 3, .24 + q * .25)
				local sweep = envelope(sign * span, .19 + q * .2)
				local turn = envelope(sign * (span + .22), .091 + q * .10)
				local returnAt = envelope(sign * (span + .28), .035)
				local flick = .017 * sin(phase * 2.4)
				local tip = returnAt + v(sign * (.057 + flick), -endAt, -.011 + q * .039)
				controls = {
					rootAt + v(0, -.015, .009),
					leading + v(sign * .022, lift * .52 - .009, -.028),
					sweep + v(sign * (.032 + flick), .27 * lift, -.035),
					turn + v(sign * (.031 + lift), -.004, -.031),
					returnAt + v(sign * (.026 + lift), -.12 * endAt, -.041),
					tip + v(-sign * .022, .61 * endAt, -.024),
					tip + v(-sign * (.023 + flick), .33 * endAt, -.026),
					tip + v(sign * flick, .12 * endAt, -.017),
					tip,
				}
			end
			local width = (.031 + .008 * spread + .009 * cos(phase)) * (if distant then 1.86 else 1)
			strand(g, scale, steps, function(t)
				local k = math.min(7, math.floor(t * 8))
				local u = t * 8 - k
				local a0, a1 = controls[k + 1], controls[k + 2]
				local d0 = (a1 - (controls[k] or a0)) * 0.5
				local d1 = ((controls[k + 3] or a1) - a0) * 0.5
				local pos = a0:Lerp(a1, smooth(u)) + (d0 * (1 - u) - d1 * u) * (u * (1 - u))
				if frame then
					local sway = sin(17 * t + wave + .35 * sin(phase))
					pos += radial * (.013 * curl * sway * sin(t * math.pi))
						+ tangent * (.015 * sin(13 * t + phase) * smooth(t * 3))
				end
				local release = if forelock then .31 + .076 * cos(phase) else .65 + .105 * cos(phase)
				local tip = 1 - 0.965 * smooth((t - release) / (1 - release))
				local lift = .19 + .81 * smooth(t * 4.6)
				if forelock then
					lift *= .57 - .14 * smooth(t * 2)
				end
				return pos, width * lift * tip * (1 + 0.087 * sin(17 * t + phase)), 0.48
			end)
			-- A finer return layer wraps behind the ear. Offset the wave
			-- phase and split the tips instead of enlarging the primary locks.
			if not distant and i % 2 == 1 and not fit.band then
				local rootAt = envelope(sign * a, .31)
				strand(g, scale, 10, function(t)
					local flow = math.max(0, (t - .27) / .73)
					local p = rootAt:Lerp(fall(flow), smooth(t / .33))
					local roll = 12 * t + phase
					local reach = smooth(t * 3)
					p += radial * (reach * (.023 + .026 * sin(roll)) - .014)
						+ tangent * ((.043 * cos(roll) + .035) * reach)
						+ v(0, .051 * sin(wave) * flow, 0)
					return p, .014 * (.87 + .18 * sin(roll)) * (1 - .985 * smooth((t - .6) / .4)), .54
				end)
			end
		end
	end
end

-- Free twists follow the contour over the ear. Trace
-- their roots on the scalp, carry the crest around the temple, then
-- release each tip at its own length rather than clipping a flat hem.
local function lengths(g, scale, distant, fit, envelope, count)
	local loose = fit.category == "l"
	local curl = math.clamp((fit.curl + 0.35) / 1.35, 0, 1)
	local spread = math.clamp((fit.width + fit.side + 1) / 3, 0, 1)
	local reach = math.clamp((fit.tail + 0.5) / 1.5, 0, 1)
	local open = if fit.band then 1.31 elseif loose then 0.75 else 0.52 + 0.19 * fit.split
	for i = 0, count - 1 do
		local lane = (i + 0.5) / count
		local phase = fit.phase + 2.396 * i
		local a = open + lane * (2 * math.pi - 2 * open) + 0.031 * cos(phase)
		local side = if a < math.pi then 1 else -1
		local front = math.max(0, cos(a))
		local shoulder = math.abs(sin(a))
		local group = 7.4 * a + fit.phase + 0.26 * cos(phase)
		local pitch = 8.4 + 5.2 * curl + 1.35 * sin(group)
		local seed = 0.62 + 0.21 * sin(phase)
		local root = envelope(a, 0.061)
		local drop = if loose then 0.17 + 0.296 * reach else 0.077 + 0.285 * reach
		drop += 0.044 * sin(group) + 0.037 * cos(phase)
		drop *= 1 - front * (if loose then 0.36 else 0.58)
		drop = math.clamp(drop, 0.055, root.Y + 0.365 + 0.025 * sin(phase))
		local width = if loose then 0.023 + 0.006 * spread else 0.013 + 0.006 * spread
		width *= (1 + 0.23 * sin(phase)) * (if distant then 1.94 else 1)
		local release = 0.49 + 0.05 * sin(phase * 2.2)
		strand(g, scale, if distant then 7 else 13, function(t)
			local lay = smooth(t / (release + 0.13))
			local fall = math.max(0, (t - release) / (1 - release))
			local crest = sin(math.pi * t)
			local wave = pitch * t + group + 0.41 * sin(7 * t + phase)
			local travel = if loose then 0.34 else 0.16
			local q = a - side * travel * (1 - lay) * shoulder + 0.043 * fit.lean * crest
			q += (0.052 + 0.079 * curl) * sin(wave) * lay
			if loose then
				q += 0.11 * sin(phase + 8.7 * t) * lay
			end
			local h = envelope(q, seed * (1 - lay) + 0.061 * lay)
			local raised = smooth(t * 4.5)
			local bend = cos(wave) * (0.008 + 0.016 * curl)
			local radius = (0.029 + 0.042 * shoulder * spread + bend) * raised - 0.014 * (1 - raised)
			if loose then
				radius += (0.028 * sin(wave + 0.7 * sin(t * 11)) + 0.052 * fall + 0.018) * shoulder * lay
			end
			radius += 0.026 * crest * raised + 0.027 * fall * sin(phase + fall * 3)
			local rise = (0.027 + 0.013 * sin(group)) * crest - drop * fall
			local point = h + v(sin(q) * radius, rise, -cos(q) * radius)
			local tip = if loose then 1 - 0.95 * smooth((t - seed) / (1 - seed)) else 1 - 0.72 * t ^ 7
			return point, width * (1 + 0.084 * sin(27 * t + phase)) * tip, if loose then 0.41 else 0.83
		end)
	end
end

local function catalogue(g, scale, style, distant)
	local pattern = patterns[style] or style
	local family = math.floor((pattern - 17) / 8) + 1
	local k = (pattern - 17) % 8 + 1
	local center = ({ 0, 0.07, -0.04, 0, 0.27, -0.16, 0.11, 0 })[k]
	local radius = ({ 0.010, 0.021, 0.041, 0.046, 0.044, 0.050, 0.059, 0.097, 0.043, 0.013, 0.032, 0.016, 0.024 })[family]
	local curly = family >= 6 and family <= 8
	local head = g.scalp or skull
	local part = math.clamp((head.profilePart or 0) * 7.5, -1, 1)
	local lift = math.clamp((head.profileLift or 0) * 12, -1, 1)
	local hairRoot = head.hairRoots or stations(pattern, style, head)
	local fit = head.fitHair
	local mode = fit and fit.growth
	local rowsAcross = if family == 10 and mode == "rows"
		then 10
		elseif family == 10 and mode == "fan" then 8
		elseif family == 10 and mode == "plaits" then 7
		else nil
	local curlsAt = if curly then curlSurface(family, k, fit, distant) else nil
	local function envelope(a, t)
		local s, c = sin(a), cos(a)
		local front = math.max(c, 0)
		local peak = gauss((s - center) / 0.32)
		local base, fade = hairRoot(a)
		local fuzz = (0.0026 * sin(23 * a + k) + 0.0019 * sin(49 * a - 2 * part))
		local line = base + (if head.hairRoots then (0.73 + 0.14 * (1 - front)) * fade else 0.42 * fade) + fuzz
		if fit and fit.grade then
			line = math.max(line, 0.006 + 0.017 * c)
		end
		local y = line + (0.410 - line) * sin(t * math.pi * 0.5)
		local p = Geometry.skull(head, y, a)
		if curlsAt then
			return curlsAt(p, a, y, line, fade)
		end
		if rowsAcross then
			local lat = t * math.pi * 0.5
			local travel = math.atan2(sin(lat), cos(lat) * c) / math.pi
			local offset, span = cornrowLayout(mode, travel)
			local lane = (math.asin(s * cos(lat)) - offset) / span
			local index = (lane + 1) * rowsAcross * 0.5
			local d = index - math.floor(index) - 0.5
			local parting = gauss(d / 0.176) * smooth((1 - abs(lane)) * 11)
			local rise = smooth(t * 11)
			local normal = v(s * cos(lat), sin(lat), -c * cos(lat))
			local relief = rise * (0.0078 - 0.005 * parting) - 0.005 * (1 - rise)
			local grain = 0.062 * sin(a * 31 + 18 * t) * (1 - t)
			return p + normal * relief,
				0.51 + grain,
				(if mode == "rows" then 0.36 else 0.49) * parting + 0.23 * (1 - rise)
		end
		local loft = math.max(0, sin(math.pi * t))
		local comb = sin((9 + k) * a + sin(7 * t) * 0.82 + k * t)
		local swept = if family == 3 or family == 5 then ((s - center) * (1 - t) - 0.51 * part) * 0.045 * t else 0
		local ridgeLine = if family == 5 then -0.034 * gauss((s - center - 0.3 * t) / 0.095) * front else 0
		local wave = if family == 3 then 0.012 * sin(17 * t + a * 2 + k) else 0
		local broad = 0.007
		local rim = (
			0.010
			- 0.005 * front
			+ broad * (0.64 + 0.65 * loft)
			+ radius * 0.20 * loft * (1 + 0.45 * comb)
		) * (1 - t * t)
		local rise = (if distant then 0.008 else 0.004) * t
			+ radius * (t + loft * (0.31 + 0.46 * front + 0.23 * peak))
			+ (wave + ridgeLine + 0.006 * comb) * loft
		if style == 99 then
			-- Lift the dense underlayer into the roots without hollowing
			-- out the temples between individual twists.
			rim += (0.011 + 0.012 * loft) * loft
			rise += 0.029 * loft
		end
		local shade = 0.74 + 0.22 * math.max(0, 1 - t * 7) + 0.16 * comb + 0.054 * sin(43 * a + 5 * t)
		if family <= 2 then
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
		-- Before the painted scalp is dense enough the cap is buried.
		-- Only dark fibres emerge. Skin-coloured geometry above the scalp
		-- produced a second outline at the ear and along the nape.
		local delta = y - line
		local depth = math.clamp(delta / (0.020 + 0.34 * fade), 0, 1)
		local crown = math.clamp((y + 0.036) / 0.29, 0, 1)
		local weight = smooth(delta / 0.105) * (0.19 + 0.81 * math.max(front, crown))
		if family <= 5 then
			local flow = a + t * (0.37 * part - 0.25) + 0.092 * sin(8 * t + a * 2 + k)
			local crest = cos(15 * flow + k) * 0.64 + 0.36 * sin(26 * flow + 5 * t)
			local combVolume = if family <= 2 then 0.25 else 1
			rise += loft * front * (0.021 + 0.013 * crest + 0.021 * part * s + 0.009 * lift) * combVolume
			rim += loft * (0.004 * crest + 0.006 * front) * combVolume
			shade *= 1 + 0.22 * crest
			if family == 5 then
				local direction = s - center - 0.28 * t
				local parting = gauss(direction / 0.11) * front
				shade *= 1 - 0.36 * parting
				rise += loft * front * (0.021 * gauss((abs(direction) - 0.25) / 0.31) - 0.011 * parting)
			end
		end
		if fit then
			local peakY = arc(fit.crown, s)
			local factor = if family <= 2 then 0.38 else 1
			local baseLift = if family == 3 then 0.018 else 0
			local bump = sin(23 * a + fit.phase + 4 * t) * fit.curl * 0.007
			local top = fit.crown.Y * t + (peakY + 0.46 * fit.lean * s) * loft * 0.78
			rise += factor * (0.035 * top + bump * loft + baseLift * t)
			local bulk = 0.024 * fit.width + 0.016 * fit.side
			rim += factor * (bulk + bump) * (1 - 0.62 * front) * loft
			swept += 0.018 * fit.split * loft * front * factor
		end
		local root = if distant then 0.009 else 0.003
		local sheath = root * (1 - t)
		local radial = math.max(sheath, sheath + (rim - sheath) * weight)
		local crest = math.max(0, rise * weight)
		local emergence = smooth(depth * (if distant then 1.55 else 1.1))
		radial -= (root + 0.004) * (1 - emergence)
		if family == 10 then
			-- Expose the scalp in the partings between braided rows.
			local lane = sin(a) * math.cos(t * math.pi * 0.5)
			local x = (lane / 1.71 + 0.5) * (4 + k)
			local space = gauss((x - math.floor(x) - 0.5) / 0.146)
			shade *= 0.8 + 0.28 * math.cos(2 * math.pi * x)
			radial *= 1 - 0.64 * space
			crest *= 1 - 0.55 * space
			shade += 0.52 * space
		end
		local grain = 0.07 * sin(25 * a + 37 * t + k) + 0.04 * sin(31 * a - 72 * t)
		local blend = math.clamp((1 - emergence) * (1 + grain), 0, 1)
		local point = p + v(s * radial - swept * weight, crest, -c * radial + 0.003 * t)
		if family == 11 and fit and fit.category == "l" and not fit.band then
			local lineX = (if fit.waveFrame then fit.waveFrame.Z else fit.split * .067) * (.66 + .34 * c)
			local valley = gauss((point.X - lineX) / 0.041)
			local liftAt = smooth((point.Y - 0.256) / 0.15)
			local roll = gauss((abs(point.X - lineX) - 0.101) / 0.073)
			point += v(0, (.011 * roll - .005 * valley) * liftAt, 0)
			if fit.waveFrame then
				-- Ease the flat line across the top towards the crown.
				local dome = gauss((point.Z - .04) / .16) * gauss(point.X / .204)
				point += v(0, (dome * .027 - .009 * valley) * liftAt, 0)
			end
			shade *= 1 - 0.28 * valley * liftAt
		end
		if head.contour and head.contour.curtains then
			local split = gauss((s - 0.13 * t) / 0.19)
			local ripple = sin(13 * a + t * 9) * 0.011
			point += v(0.013 * s, 0.026 + ripple - 0.046 * split, -0.015 * c) * (loft * front)
			shade *= 1 - 0.17 * split * front
		end
		return point, shade, blend
	end
	local prev
	-- Short curls belong to one continuous surface. A field of tuft
	-- normals avoids isolated hooks and costs fewer triangles than tubes.
	local tight = not distant and curly
	local crop = not distant and family <= 2
	local rows = if distant then 6 elseif tight then 31 elseif crop then 25 elseif rowsAcross then 20 else 16
	local columns = if distant
		then 22
		elseif tight then 88
		elseif rowsAcross then 96
		elseif crop or family == 10 then 80
		else 56
	for i = 0, rows do
		local blendAt = {}
		local u = (i / rows) ^ (if distant then 1 else 1.16)
		local ring = g:ring(columns, function(a, j)
			local pos, shade, blend, normal, weight = envelope(a, u)
			blendAt[j + 1] = blend
			if family == 10 and g.ink and not distant and not rowsAcross then
				local lane = sin(a) * cos(u * math.pi * 0.5)
				local x = (lane / 1.71 + 0.5) * (4 + k)
				local region = smooth(u * 7) * smooth((1 - u) * 7)
				local trace = gauss((x - math.floor(x) - 0.5) / 0.101) * region
				blend = math.max(blend, trace * 1.41)
				shade *= 0.79 + 0.11 * cos(9 * a + 31 * u)
			end
			if crop then
				local bent = a + u * (0.24 + center) - 0.07 * sin(8 * u + a * 3)
				local grain = 0.57 * sin(29 * bent + k) + 0.43 * cos(19 * bent + 4 * u)
				local w = math.min(1, u * 7, (1 - u) * 6) * math.clamp((pos.Y - 0.085) * 8, 0, 1) * (1 - blend)
				local fibre = math.noise(pos.X * 40, pos.Y * 35, pos.Z * 42)
				pos += v(sin(a) * (1 - u), u, -cos(a) * (1 - u)) * ((0.006 * grain + 0.008 * fibre) * w)
				shade *= 1 + (0.23 * grain + 0.32 * fibre) * w
			end
			if tight then
				local scaleNoise = if family == 6 then 47 elseif family == 7 then 39 else 34
				local fibre = math.noise(pos.X * scaleNoise, pos.Y * scaleNoise, pos.Z * scaleNoise)
				pos += normal * ((if family == 6 then 0.009 else 0.014) * fibre * weight)
				shade *= 1 + 0.40 * fibre * weight
			end
			if i == 0 then
				-- Taper into the cranium, so the first row does not cast a hard shadow.
				pos -= v(sin(a), 0.03, -cos(a)) * (if distant then 0.0105 else 0.0045)
			end
			local tint = if g.ink
				then g.ink(
					0.23 + shade * 0.41,
					if rowsAcross
						then math.min(0.59, blend * 0.67)
						elseif fit and fit.coil then blend * 0.10
						elseif head.hairRoots then blend * 0.28
						else blend
				)
				else shade
			if g.ink and fit and fit.glaze and weight then
				-- Carry the dye through the upper curl instead of isolated
				-- pixels on the tips. Keep dark roots on both model sizes.
				local cloud = math.noise(pos.X * 15 + k, pos.Y * 19, pos.Z * 15)
				local bright = smooth((cloud + 0.25) * 1.64) * smooth((u - 0.08) / 0.29)
				tint = tint:Lerp(fit.lights, fit.glaze * bright * weight)
			end
			return pos * scale, tint
		end)
		if g.ink and not distant then
			for j, idx in ring do
				local blend = blendAt[j]
				if blend > 0.17 then
					g.roots[g.points[idx].p] = 0.053 + 0.19 * smooth((0.66 - blend) * 2.05)
				end
			end
		end
		if not distant then
			Fibres.undercoat(g, prev, ring, u, if fit then fit.phase else k)
		elseif prev then
			g:sew(prev, ring)
		end
		if not distant and i <= 4 then
			Fibres.edge(g, ring)
		end
		prev = ring
	end
	if distant then
		g:cap(prev, true)
	else
		Fibres.crown(g, prev, scale)
	end
	if not distant and (family <= 5 or family == 12 or family == 13) then
		sweepLayer(g, scale, envelope, style, family, k, center, part)
	elseif tight then
		curlTips(g, scale, envelope, family, k, fit)
	elseif style == 99 and not distant and mode ~= "free" and mode ~= "tips" then
		feather(g, scale, style, envelope, center - 0.06, 1.05)
	end
	if style == 56 then
		-- Layered nape, rooted behind the ears. The outer lengths clear the collar.
		local count = if distant then 10 else 44
		for i = 1, count do
			local a = math.pi + 2.35 * ((i - 0.5) / count - 0.5)
			local root = envelope(a, 0.31 + 0.094 * sin(i * 3.68))
			local drop = 0.094 + 0.104 * math.max(0, -cos(a)) + 0.018 * sin(i * 1.93)
			strand(g, scale, if distant then 4 else 10, function(t)
				local phase = i * 2.39
				local turn = a + 0.078 * t * sin(phase + 6 * t)
				local side, back = sin(turn), -cos(turn)
				local y = root.Y - (root.Y + drop) * t
				-- Trace the occiput first, then turn in toward the nape.
				local over = smooth((0.106 - y) * 3.9)
				local deflect = 0.006 * sin(phase + t * 8) + 0.007 * sin(i * 1.07)
				local base = Geometry.skull(head, math.max(y, -0.076), turn)
				local support = base:Lerp(v(side * 0.226, y, 0.048 + back * 0.264), over)
				local f = 0.017 + deflect + 0.012 * sin(t * 4.15) + 0.005 * t ^ 6
				local p = v(support.X + f * side, y, support.Z + f * back)
				local width = if distant then 0.042 else 0.016 + 0.0045 * cos(phase)
				return p, width * (1 - 0.98 * smooth((t - 0.43) / 0.57)), 0.34
			end)
		end
	end
	if style == 99 then
		if (mode == "free" or mode == "tips") and fit.braids then
			looseLocks(g, scale, distant, fit, envelope)
			return
		end
		-- Short twists grow upwards and then drop, with staggered tips.
		-- Both levels share the perimeter. The distant level omits inner rows.
		for i = 1, (if distant then 15 else 115) do
			local a = i * 2.399963 + (if fit then fit.phase * 0.15 else 0)
			local outer = i <= (if distant then 15 else 44)
			local h = if outer then 0.21 + 0.081 * cos(i * 7) else 0.23 + 0.66 * (i - 45) / 70
			local fall = 0.054 + 0.025 * sin(i * 31.7) + 0.020 * cos(i * 3)
			if fit then
				fall *= math.clamp(1.0 - 0.54 * fit.edge.Y + 0.38 * fit.tail, 0.6, 2.1)
			end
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
				local r = (if distant then 0.024 else 0.0075 + 0.0026 * cos(i * 73)) * (1 + 0.13 * sin(23 * t + i))
				return p + v(
					sin(q) * out,
					(0.030 + 0.018 * cos(i * 67)) * f
						- fall * t ^ 2 * (if outer then 0.17 + 0.83 * front else 0.14),
					-cos(q) * out
				),
					r * (1 - 0.85 * t ^ 4),
					0.92
			end)
		end
	elseif family <= 8 then
		if mode == "locks" then
			gatheredLocks(g, scale, distant, fit, envelope)
		end
		return
	elseif family == 10 then
		if fit and fit.braids then
			hangingBraids(g, scale, distant, fit, envelope)
		end
		if rowsAcross then
			cornrows(g, scale, distant, fit, envelope, rowsAcross)
			return
		end
		-- Paired braids grow from parallel scalp paths to a tapered nape.
		for j = 0, 4 + k do
			local u = (j / (4 + k) - 0.5) * 1.71
			for side = -1, 1, 2 do
				strand(g, scale, if distant then 9 else 29, function(t)
					local a = math.pi * t
					local phase = t * 64 + j + 0.62 * sin(19 * t + j)
					local turn = side * 0.020 * sin(phase)
					local lane = u + (1 - u * u) * (turn + 0.019 * sin(a) * sin(k * t * 3 + u))
					local r = math.sqrt(1 - lane * lane)
					local angle = math.atan2(lane, cos(a) * r)
					local at = math.asin(math.min(0.999, r * sin(a))) * 2 / math.pi
					local p = envelope(angle, at)
					local axis = v(sin(angle) * (1 - at), at, -cos(angle) * (1 - at)).Unit
					local gain = math.min(1, 10 * t, 10 * (1 - t))
					local relief = gain * (0.012 + side * 0.006 * cos(phase)) - 0.007 * (1 - gain)
					return p + axis * relief, 0.014 * (0.68 + 0.32 * r) * (0.24 + 0.76 * gain), 0.77
				end)
			end
		end
	elseif family == 9 or family == 11 then
		local n = if distant then 10 else 29 + 2 * k
		if family == 11 and fit and fit.category == "l" then
			partedWaves(g, scale, distant, fit, envelope)
			return
		end
		if fit and (fit.category == "l" or fit.category == "d") then
			lengths(g, scale, distant, fit, envelope, n)
			return
		end
		for j = 0, n - 1 do
			local a = 0.66 + j * (math.pi * 2 - 1.32) / (n - 1)
			local length = 0.094 + 0.024 * k + 0.058 * sin(3 * j + 1)
			if fit then
				length *= 1.12 + 0.47 * fit.tail
			end
			strand(g, scale, if distant then 7 else 13, function(t)
				local q = a + (0.18 + center) * sin(math.pi * t) + 0.06 * sin(j + 9 * t)
				local p = envelope(q, math.max(0.042, 0.78 - 1.26 * t))
				local drop = math.max(0, (t - 0.585) / 0.415)
				local curl = if family == 9 then 0.009 * sin(53 * t + j) else 0.004 * sin(11 * t + j)
				local offset = 0.002 + 0.028 * sin(math.pi * t) + drop * 0.043 + curl - 0.019 * (1 - t) ^ 6
				return p + v(sin(q) * offset, math.max(-0.32 - p.Y, -drop * length), -cos(q) * offset),
					(if distant then 0.04 else 0.014 + 0.003 * sin(61 * t)) * math.min(1, 0.27 + 10 * (1 - t)),
					0.71
			end)
		end
	else
		-- A fixed knot used to float behind taller skulls, especially on the
		-- upper tie. Use the same occipital surface for the knot and tail.
		local bind = envelope(math.pi - center * 0.38, 0.286 + 0.028 * k) + v(0, 0.003, 0.006)
		local n = if distant then 6 elseif style == 106 then 27 else 17
		for j = 0, n - 1 do
			local a = 2 * math.pi * j / n
			local origin = envelope(a, 0.34)
			local b = v(0.156 * sin(a), 0.485 - 0.096 * math.abs(sin(a)), 0.221)
			if not distant then
				strand(g, scale, 11, function(t)
					return origin * (1 - t) ^ 2 + b * (2 * (1 - t) * t) + bind * t * t,
						0.002 + (if style == 106 then 0.007 else 0.009) * sin(math.pi * t),
						0.48
				end)
			end
			strand(g, scale, if distant then 7 else 14, function(t)
				local q = a + t * (2 + 0.55 * k)
				local radial = v(sin(q), cos(q), 0)
				if family == 12 then
					local spread = if fit and fit.knotSize
						then fit.knotSize * (1 + 0.074 * sin(3 * a + fit.phase) + 0.062 * cos(5 * a))
						elseif style == 106 then 0.78 + 0.079 * sin(3 * a)
						else 1
					return bind + radial * ((0.016 + 0.069 * sin(t * math.pi)) * spread) + v(
						0,
						0.013,
						-0.032 + 0.187 * t * spread
					),
						(0.023 + 0.025 * sin(t * math.pi)) * spread,
						0.89
				end
				local fall = 0.268 + 0.029 * k + 0.048 * sin(a * 3 + k) + 0.027 * cos(a * 7)
				local fan = 0.013 + 0.043 * sin(t * 2.45) + 0.015 * t
				return bind + v(
					0.022 * (sin(t * 7 + k) - sin(k)) + 0.018 * part * t,
					0.051 * sin(math.pi * t) - fall * t ^ 1.65,
					-0.021 + 0.15 * t + 0.077 * sin(t * 2.84) + 0.009 * sin(7 * t + a) * t
				) + v(sin(q), 0.42 * cos(q), cos(q)) * fan,
					(if distant then 0.040 else 0.018 + 0.005 * cos(a * 5)) * (1 - 0.91 * t ^ 3),
					0.71
			end)
		end
	end
end

local function hair(g, style, dir, scale, distant)
	local prev
	g.fibers = not distant
	local waves = style == 24 or (g.scalp and g.scalp.fitHair and g.scalp.fitHair.waves)
	local rows = if distant then 6 elseif waves then 60 else 19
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
	local fit = g.scalp and g.scalp.fitHair
	if style == 13 and fit and (fit.category == "0" or fit.category == "b") and g.scalp.hairRoots then
		Blend.stubble(g, g.scalp, scale, g.ink(0.6), distant)
		return
	end
	if (style == 13 or waves) and g.ink then
		local hairRoot = g.scalp.hairRoots or stations(17, 13, g.scalp)
		-- Shaved stubble follows the skull, without a raised rim or a quiff.
		for i = 0, rows do
			local t = i / rows
			local ring = g:ring(if distant then 22 elseif waves then 88 else 64, function(a)
				local base, fade = hairRoot(a)
				local root = math.max(
					base + 0.67 * fade,
					if g.scalp.fitHair and g.scalp.fitHair.grade then 0.022 else -0.24
				)
				local y = root + (0.410 - root) * sin(t * math.pi * 0.5)
				local p = Geometry.skull(g.scalp, y, a)
				local density = 0.51 + 0.28 * smooth((y - root) / (0.082 - 0.037 * cos(a)))
				local n = v(sin(a) * (1 - t), t, -cos(a) * (1 - t)).Unit
				local r = if distant then 0.0065 else 0.0037
				local tone = 0.52 + 0.05 * math.noise(p.X * 77, p.Y * 63, p.Z * 55)
				if waves and not distant then
					-- The whorl is slightly behind and to one side of the crown.
					local s = (p - v(-0.035, 0.413, 0.113)).Magnitude
					local phase = 130 * s
						+ 1.1 * sin(a * 4 + 7 * t) * (1 - t)
						+ 0.41 * math.noise(p.X * 17, p.Z * 22, 1.93)
					local crest = (0.5 + 0.5 * cos(phase)) ^ 1.7
					local strength = smooth(t * 7) * smooth((1 - t) * 7)
					tone += (0.21 * crest - 0.055 + 0.068 * math.noise(p.X * 85, p.Y * 91, p.Z * 78)) * strength
					r += strength * (0.001 + 0.0023 * crest)
					r -= 0.007 * (1 - smooth(t * 10))
					density = math.max(density, 0.92 * strength)
				end
				return (p + n * (if i == 0 then -0.008 else r)) * scale, g.ink(tone, 1 - density)
			end)
			if waves then
				for idx, vertex in ring do
					local a = (idx - 1) * math.pi * 2 / #ring
					g.points[vertex].normal = v(sin(a) * (1 - t), t, -cos(a) * (1 - t)).Unit * 5
					g.points[vertex].hairWeight = 0
				end
			end
			if not distant then
				Fibres.undercoat(g, prev, ring, t, g.scalp.skinPhase or style)
			elseif prev then
				g:sew(prev, ring)
			end
			prev = ring
		end
		if distant then
			g:cap(prev, true)
		else
			Fibres.crown(g, prev, scale)
		end
		return
	end
	if style >= 17 or g.ink then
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
	local narrow = traits.fitHair and traits.fitHair.band
	local darkWrap = (narrow == 3 or narrow == 5) and choice == 2
	local wideWrap = (narrow == 3 or narrow == 4) and choice == 2
	local lift = if narrow then traits.fitHair.bandLift or 0 else 0
	local span = if narrow then traits.fitHair.bandWidth or (if wideWrap then 1.26 else 0.59) else 1
	local color = if darkWrap
		then Color3.fromRGB(28, 27, 35)
		elseif choice == 2 then Color3.fromRGB(247, 245, 232)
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
			local y = if narrow
				then 0.117 + 0.074 * ca + lift * (0.48 + 0.52 * ca) + span * row[1]
				else 0.075 + 0.052 * ca + row[1]
			local p = Geometry.skull(if narrow then traits else skull, y, a)
			local side = 1 - math.max(0, ca) ^ 5
			local ease = 0.012 + row[2] + side * (0.012 + (ridge[style] or 0.021))
			if narrow then
				ease = 0.008 + 0.92 * row[2] + 0.017 * side
				if traits.fitHair.buriedBand then
					-- Slip the band under the first waves. Keep it under all the
					-- other locks instead of letting white fragments peek through.
					ease += 0.005 - 0.049 * smooth((0.63 - ca) / 0.32)
				end
			end
			return (p + v(sa * ease, 0, -ca * ease)) * scale,
				if i == 2 or i == 5 then 0.69 elseif j % 2 == 1 then 0.9 else 1
		end, true)
	end, color, Enum.Material.Plastic, 1, if choice == 4 then "accent" else nil)
end
function Hair.build(g, scale, distant, traits, color, style, dir, matchKit)
	local custom = traits and traits.contour and traits.contour.cut == style
	local sculpt = traits and (traits.sections or traits.tune or traits.fittedCut) and traits.complexion
	g.bindRoot = matchKit == true
	local function finish()
		Fibres.finish(g, traits, scale, style, distant)
		if not distant then
			Motion.bind(g, scale, style, traits)
		end
	end
	if traits and traits.pilotHair then
		local recipe = traits.pilotHair
		local ok, trial = pcall(function()
			local draft = Garment.new()
			draft.bindRoot = matchKit == true
			local pigment = if recipe.roster then Color3.fromHex(recipe.color) else color
			local target = recipe.target or style
			if traits.pilotBuilder then
				traits.pilotBuilder.build(draft, scale, distant, traits, pigment, target, recipe)
				Fibres.finish(draft, traits, scale, target, distant)
				if not distant and recipe.style ~= "p" then
					Motion.bind(draft, scale, if recipe.short then target else 99, traits)
				end
			else
				-- Let the established family build the fibres and motion exactly once.
				local fitted = table.clone(traits)
				fitted.pilotHair, fitted.fittedCut = nil, target
				Hair.build(draft, scale, distant, fitted, pigment, target, dir, matchKit)
			end
			assert(#draft.faces > 0 and #draft.faces <= 20000, "triangles " .. #draft.faces)
			return draft
		end)
		if ok then
			for key, val in trial do
				g[key] = val
			end
			return
		end
		if recipe.roster then
			traits.flow = traits.oldFlow
		end
		traits.pilotHair, traits.pilotLine, traits.fitHair = nil, nil, traits.oldHairFit
		traits.hairRoots = Hair.roots(style, traits)
		warn("Coiffure de secours", recipe.uid, trial)
	end
	if traits and traits.flow then
		Flow.build(g, scale, distant, traits, color)
		finish()
		return
	end
	if custom and not traits.fittedCut then
		PortraitHair.build(g, scale, style, distant, traits, color)
		finish()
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
			local u = if sculpt then smooth((y - 0.209) / 0.23) else math.clamp((y - 0.095) / 0.32, 0, 1)
			local extra = math.max(0, y - 0.420)
			local fittedCurl = traits.fitHair and style >= 57 and style <= 80
			local rise = math.max(
				-0.77 * extra,
				traits.profileLift * u * u * (if fittedCurl then 0.15 elseif sculpt then 0.64 else 1)
			)
			local side = (traits.profilePart or 0) * math.min(0.24, 2 * extra)
			local padding = (if distant then 0.009 else 0.004) * u
			local p = point + v(side, rise + padding, 0) * scale
			return if warp then warp(p) else p
		end
	end
	Fibres.shape(g, scale, traits and traits.tune)
	hair(g, style, dir, scale, distant)
	if g.ink then
		local clipped = style == 13 and traits.fitHair and traits.fitHair.category == "b"
		if not distant and not clipped then
			Blend.follicles(
				g,
				traits,
				scale,
				(traits.tune and traits.tune.root) or color,
				nil,
				if style == 13 then 1380 else 1560
			)
		end
		for _, pt in g.points do
			if type(pt.shade) == "number" then
				pt.shade = g.ink(0.23 + pt.shade * 0.44)
			end
		end
	end
	finish()
end
function Hair.make(head, color, style, sweep, scale, distant, traits, matchKit)
	local custom = traits and traits.contour and traits.contour.cut == style
	local sculpt = traits and (traits.sections or traits.tune or traits.pilotHair) and traits.complexion
	local dir = if style == 2 or style == 3 then sweep else 1
	local part, combs = Garment.fit(
		head,
		head,
		(if distant then "broadcast-hair/" else "studio-hair/")
			.. (if matchKit then "rig/" else "")
			.. style
			.. "/"
			.. dir
			.. (if traits then traits.hairKey or "" else "")
			.. (if sculpt then "/" .. color:ToHex() .. sculpt:ToHex() else ""),
		if distant then "Coupe distante" else "Coiffure",
		function(g)
			Hair.build(g, scale, distant, traits, color, style, dir, matchKit)
		end,
		if custom or sculpt then Color3.new(1, 1, 1) else color,
		Enum.Material.SmoothPlastic,
		1,
		nil,
		if not distant then Motion.targets(head) else nil
	)
	if traits and traits.flow then
		part:SetAttribute("HairFlow", traits.flow.kind)
	end
	if sculpt then
		-- Face.dress retains the vertex gradient only on this texture path.
		local material = part:FindFirstChildOfClass("SurfaceAppearance")
		if material then
			material:Destroy()
		end
		part.Material = Enum.Material.Fabric
		part:SetAttribute("VertexPigment", true)
	end
	if combs then
		combs:SetAttribute("PortraitLayer", true)
		local tint = if traits and traits.tune and traits.tune.tip then traits.tune.tip else color
		combs.Color = tint:Lerp(Color3.fromRGB(112, 91, 77), 0.14)
	end
	return part, combs
end
return table.freeze(Hair)
