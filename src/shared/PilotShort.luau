-- Short hair. Units in head space before the existing portrait warp.
-- All four cuts share the skin's actual contour, including the ear recess.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Geometry = require(Shared.FootballerFaceGeometry)
local Blend = require(Shared.ScalpBlend)
local Crop = require(Shared.CroppedWaves)
local Fibres = require(Shared.HairFibres)
local Short = {}
local v = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function bell(x)
	return math.exp(-x * x)
end
local function partAt(t, s)
	-- Right on the image, left on the player (local -X). The part runs
	-- back along the parietal ridge, rather than straight to the pole.
	local side = if (s.sweep or -65) > 0 then 1 else -1
	return side * (0.573 + 0.53 * t + 0.17 * t * t + 0.0014 * ((s.opening or 42) - 42))
end

function Short.roots(_style, traits, s)
	local p = table.clone(traits.fitHair or traits.flow)
	p.grade = s.fade or p.grade
	local buzz, crop = s.style == "b", s.style == "5"
	local close = buzz and (s.uid == "J182893" or s.close)
	if buzz then
		-- Let skin show BETWEEN the dark curls. Density on the head is
		-- deliberately lower than on the individual cut ends.
		p.density = if close then (s.density or 32) * 0.01 else (s.density or 96) * 0.00855
		p.clip = if close then (s.length or 44) * 0.0105 else (s.length or 93) * 0.029
		p.growth = if close then "shave" else "coil"
		if not close then
			p.lights = if s.roster then p.lights or Color3.fromHex(s.color):Lerp(Color3.fromRGB(162, 137, 108), 0.145)
				else Color3.fromRGB(57, 49, 44)
		end
	else
		local reference = if crop then 98 else 96
		local delta = ((s.density or reference) - reference) / 60
		if delta ~= 0 then
			p.tune = table.clone(p.tune or {})
			p.tune.density = math.clamp((p.tune.density or 0) + delta, -1, 1)
		end
		if not crop then
			p.comb = -(s.sweep or -65) / 100
		end
	end
	traits.fitHair = p
	local base = Blend.roots(p)
	local frontBias = ((s.front or 100) - 100) * 0.00055
	return function(a)
		local line, band = base(a)
		local c, x = cos(a), sin(a)
		local front = ease((c - 0.31) / 0.46)
		local back = ease((-c - 0.10) / 0.82)
		local side = 1 - front
		if buzz then
			-- A convex, finer frontal edge for the tight crop. Widen
			-- the falloff at the temples and occiput, not on the brow.
			local brow = if close then 0.245 - 0.074 * x * x else 0.258 - 0.106 * x * x
			local strength = ease((c - 0.32) / 0.39)
			line += strength * (0.62 * (brow - line) + 0.0024 * sin(14 * a + p.phase) - frontBias)
			line += side * (if close then 0.004 + 0.021 * back else 0.003 + 0.023 * back)
			band += if close then 0.017 * side else 0.058 * side + 0.017 * front + 0.024 * back
		elseif crop then
			-- A high return over one temple, then a short low wave
			-- across the opposite eyebrow. Do not straighten the fringe.
			line += front * (0.012 * bell((x + 0.53) / 0.23) - 0.011 * bell((x - 0.35) / 0.30) - frontBias)
			line += side * (0.011 - 0.009 * back)
			band += 0.038 * side + 0.018 * back
		else
			local seam = sin(a - partAt(0, s))
			local arc = 0.182 + 0.009 * bell(seam / 0.145) - 0.026 * x * x - 0.014 * bell((x - 0.08) / 0.22)
			line += 0.79 * ease((c - 0.42) / 0.37) * (arc - line - frontBias)
			line -= 0.025 * side + 0.016 * back
			band += 0.063 * side + 0.016 * back
		end
		line = math.clamp(line, -0.189, 0.292)
		return line, math.clamp(band, 0.025, 0.372 - line)
	end
end

local function stubble(g, scale, far, traits, color, s)
	local close = (s.uid == "J182893" or s.close)
	Blend.stubble(g, traits, scale, color, far)
	if far then
		-- No strand atlas on a TV mesh. Its colour comes from the same
		-- falloff already painted on the face.
		for _, face in g.faces do
			face[4] = nil
		end
		return
	end
	if close then
		-- The existing single-triangle tapered fibres are anchored to
		-- the skin. Shorten their tips, retaining the roots exactly.
		local breadth = (s.width or 65) / 83
		for i = 1, #g.points, 3 do
			local l, r, tip = g.points[i], g.points[i + 1], g.points[i + 2]
			local mid = (l.p + r.p) * 0.5
			local delta = tip.p - mid
			local normal = tip.normal
			local tangent = delta - normal * delta:Dot(normal)
			local head = ease((mid.Y / scale - 0.064) / 0.18)
			local grain = sin(i * 4.782)
			local weight = (0.56 + 0.44 * head) * (0.69 + 0.17 * grain)
			tip.p = mid + normal * (scale * (0.00105 + 0.00047 * weight)) + tangent * weight
			l.p = mid:Lerp(l.p, breadth)
			r.p = mid:Lerp(r.p, breadth)
			local pigment = tip.shade:Lerp(traits.complexion, 0.12 + 0.20 * (1 - head) + 0.075 * grain)
			l.shade, r.shade, tip.shade = pigment, pigment, pigment
		end
	end
end

local function styledCrop(g, scale, far, traits, color, s)
	-- Keep the approved crop's art-directed guides, including their
	-- bifurcated tips. Shape the upper volume *before* fitting the
	-- locks, so the layers, fine fibres and TV cut cannot detach.
	local warp = g.warp
	local crown = (s.volume or 79) / 79
	local spread = (s.width or 109) / 109
	local length = (s.length or 85) / 85
	local sweep = (s.sweep or 100) / 100
	g.warp = function(point)
		local h = point / scale
		local x, y, z = h.X, h.Y, h.Z
		local fore = ease((-z - 0.055) / 0.16)
		local arc = ease((y - 0.15) / 0.246)
		local fringe = fore * ease((y - 0.11) / 0.089) * (1 - ease((y - 0.215) / 0.105))
		local side = ease((math.abs(x) - 0.164) / 0.116)
		local taper = side * (1 - ease((y - 0.103) / 0.116))
		local lift = arc
			* ((crown - 1) * 0.045 + 0.012 * bell((x - 0.042) / 0.101) - 0.008 * bell((x + 0.125) / 0.08))
		local bend = fringe * bell((x - 0.066) / 0.13)
		local delta = v(
			0.011 * bend * sweep + x * (0.025 * arc * spread - 0.035 * taper),
			lift - 0.008 * bend * length,
			-0.009 * fringe * length
		)
		local adjusted = point + delta * scale
		return if warp then warp(adjusted) else adjusted
	end
	Crop.build(g, scale, far, traits, color)
	g.warp = warp
	if far then
		return
	end
	-- Group the specular response into interrupted waves across the
	-- crown. The taper and the scalp beneath it keep their own tone.
	local light = Color3.fromRGB(117, 101, 88)
	for index, rows in g.guides do
		local shine = 0.053 + 0.063 * sin(index * 3.46) + 0.023 * cos(index * 0.49)
		for j, row in rows do
			local t = (j - 1) / (#rows - 1)
			local h = g.points[row[2]].p / scale
			local value = ease((h.Y - 0.178) / 0.15)
				* (0.075 + shine + 0.058 * cos(51 * h.Z + 27 * h.X))
				* sin(pi * t)
			for k, id in row do
				local pt = g.points[id]
				pt.shade = pt.shade:Lerp(light, math.max(0, value) * (if k == 2 then 1 else 0.46))
			end
		end
	end
end
-- Straight short hair combed from a lateral part. A thin fitted base
-- carries the scalp shadow. The separate locks cross the forehead, then
-- turn and shorten towards the temple. No radial fan at the crown.
local function sidePart(g, scale, far, traits, color, s)
	local rings, cols = if far then 7 else 17, if far then 26 else 68
	local grid = table.create(rings + 1)
	local width, volume = (s.width or 85) / 85, (s.volume or 74) / 74
	local side = if (s.sweep or -65) > 0 then -1 else 1
	local strength = math.abs(s.sweep or -65) / 65
	local strandLength = (s.length or 85) / 85
	local highlight = Color3.fromRGB(177, 159, 137)
	color = color:Lerp(Color3.fromRGB(57, 44, 31), if s.roster then 0.085 else 0.50)
	local shade = color:Lerp(Color3.new(), 0.32)
	local prev
	for j = 0, rings do
		local t = (j / rings) ^ 1.18
		local seam = partAt(t, s)
		local row = table.create(cols)
		for i = 0, cols - 1 do
			local a = 2 * pi * i / cols
			local c = cos(a)
			local front = ease((c - 0.18) / 0.67)
			local line, band = traits.hairRoots(a)
			local y0 = math.max(0.054, line + band * (0.88 - 0.40 * front))
			local rear = ease((-c - 0.27) / 0.57)
			local nape = if s.roster then math.clamp(line + 0.73 * band, -0.084, 0.095) else 0.068
			y0 += rear * (nape - y0 + 0.006 * sin(13 * a) + 0.003 * cos(21 * a))
			local y = y0 + (0.410 - y0) * sin(0.5 * pi * t)
			local h = Geometry.skull(traits, y, a)
			local n = v(h.X * 1.14, y - 0.08, h.Z - 0.043).Unit
			local root = ease(t / (0.214 - 0.071 * front))
			local crown = ease((y - 0.174) / 0.207)
			local r = cos(0.5 * pi * t)
			local groove = bell((1 - cos(a - seam)) / 0.0044) * ease((0.82 - t) / 0.26)
			local field = sin(29 * t + 4.4 * cos(a) + 2.4 * sin(2 * a)) * (0.54 + 0.46 * front) * r
			local rise = (0.007 * width + 0.020 * volume * crown + 0.003 * field + 0.005 * front * r)
				* (1 - 0.74 * groove)
			local lift = rise * root - (0.006 - 0.004 * rear) * (1 - ease(t / 0.115))
			local q = h + n * lift + v(0.006 * side, 0, 0.008) * crown
			local base = shade:Lerp(color, 0.35 + 0.25 * crown + 0.18 * field)
			local border = 0.055 * (1 - ease(t / 0.24)) * (1 - 0.5 * front)
			local tint = base:Lerp(traits.complexion, border + 0.124 * groove)
			if s.roster then
				local falloff = (1 - ease(t / 0.24)) * (1 - front)
				tint = tint:Lerp(traits.complexion, falloff * 0.32)
			else
				tint = tint:Lerp(Color3.fromRGB(25, 20, 19), 0.5 * rear * (1 - ease(t / 0.32)))
			end
			local id = g:point(q * scale, tint)
			g.points[id].hairWeight = 0
			row[i + 1] = id
		end
		if far then
			if prev then
				g:sew(prev, row)
			end
		else
			Fibres.undercoat(g, prev, row, t, 0.74)
		end
		prev = row
		grid[j + 1] = row
	end
	if far then
		g:cap(prev, true)
		return
	end
	Fibres.crown(g, prev, scale)
	-- The pole belongs to the fixed base, not to the swinging tips.
	g.points[#g.points].hairWeight = 0
	-- Sample the final warped triangles. Broad hairs and fine ends
	-- share the same fitted surface, even on an asymmetric face.
	local warp = g.warp
	g.warp = nil
	local function fitted(a, t)
		local x = (a / (2 * pi) % 1) * cols
		local y = math.clamp(t, 0.006, 0.996) ^ (1 / 1.18) * rings
		local col, level = math.floor(x), math.floor(y)
		local u, w = x - col, y - level
		local lo, hi = grid[level + 1], grid[level + 2]
		local l, r = col + 1, (col + 1) % cols + 1
		local b, c = g.points[lo[r]], g.points[hi[l]]
		local d
		if u + w > 1 then
			d = g.points[hi[r]]
			u, w = 1 - w, 1 - u
		else
			d = g.points[lo[l]]
		end
		local center = d.p * (1 - u - w) + b.p * u + c.p * w
		local normal = d.normal * (1 - u - w) + b.normal * u + c.normal * w
		return center / scale, if normal.Magnitude > 1e-5 then normal.Unit else Vector3.yAxis
	end
	local random = Random.new(315253)
	local function noise()
		return random:NextNumber()
	end
	local function lock(a, start, sweep, finish, bend, span, loft, steps, fine)
		local phase = 2 * pi * noise()
		local seed = 0.08 + 0.84 * noise()
		local flick = 0.0087 * (noise() - 0.52)
		local light = ((if fine then 0.23 else 0.05) + 0.174 * noise()) * (if steps == 6 then 0.31 else 1)
		local function guide(q)
			local wave = sin(pi * q)
			local az = a + sweep * q + wave * 0.016 * sin(phase + q * 7)
			local t = start + (finish - start) * q + wave * (bend + 0.009 * sin(phase + q * 5))
			local center, normal = fitted(az, t)
			local rise = loft * wave - 0.0042 * (1 - q) ^ 4 + flick * q ^ 4
			return center + normal * rise, normal
		end
		local rows = table.create(steps + 1)
		local pos, n = guide(0)
		local previous, widthAxis
		local divisions = if fine then 1 else 2
		for j = 0, steps do
			local q = j / steps
			local ahead, n1
			if j < steps then
				ahead, n1 = guide((j + 1) / steps)
			end
			local along = (ahead or pos) - (previous or pos)
			local across = n:Cross(along)
			across = if across.Magnitude > 1e-6 then across.Unit else widthAxis or Vector3.xAxis
			if widthAxis then
				if widthAxis:Dot(across) < 0 then
					across = -across
				end
				across = across:Lerp(widthAxis, 0.24).Unit
			end
			widthAxis = across
			local row = table.create(divisions + 1)
			local radius = span * (0.42 + 0.58 * ease(q * 3.1)) * (1 - 0.965 * ease((q - 0.50) * 2))
			local stripe = (0.45 + 0.55 * sin(q * pi)) * (light + 0.056 * cos(8 * q + phase))
			for k = 0, divisions do
				local d = k * 2 / divisions - 1
				local pt = pos + (across * d + n * (0.11 * (1 - d * d) + 0.09 * d * cos(phase + q * 3))) * radius
				local tint = if d == 0 then color else shade
				local id = g:point(pt * scale, tint:Lerp(highlight, math.max(0, stripe) * (1 - 0.35 * d * d)))
				g.points[id].normal = n * 17 + across * d * 2
				g.points[id].hairWeight = q * q * 0.08
				row[k + 1] = id
				if j > 0 and k > 0 then
					local prior = rows[j]
					g:face(prior[k], row[k], prior[k + 1], "fiber")
					g:face(prior[k + 1], row[k], id, "fiber")
				end
			end
			Fibres.trace(g, row, q, seed, 0.002 + radius * 0.84)
			rows[j + 1] = row
			previous, pos, n = pos, ahead, n1
		end
		if not fine then
			Fibres.track(g, rows)
		end
	end
	-- A bank of longer waves from the part towards the opposite ear.
	-- The first locks lift off the brow. The last cross the crown.
	for i = 1, 52 do
		local t = 0.024 + 0.857 * ((i - 1 + noise()) / 52) ^ 1.14
		local start = partAt(t, s) + side * (0.036 + 0.051 * noise())
		local travel = side * (1.72 + 0.75 * t + 0.29 * noise()) * (0.68 + 0.32 * strength) * strandLength
		local finish = 0.039 + t * (0.31 + 0.36 * noise())
		local bend = 0.074 + 0.064 * t + 0.021 * noise()
		local widthHere = (0.0077 + 0.0056 * noise()) * width
		local lift = (0.0065 + 0.0038 * noise()) * volume
		lock(start, t, travel, finish, bend, widthHere, lift, 14, false)
		lock(start, t + 0.002, travel * 0.93, finish + 0.018, bend - 0.014, 0.00155, lift + 0.0023, 12, true)
	end
	-- The smaller bank follows the temple. Behind the ears the direction
	-- changes gradually into a much shorter descending grain at the nape.
	for i = 1, 25 do
		local t = 0.052 + 0.703 * (i - 1 + noise()) / 25
		local a = partAt(t, s) - side * (0.025 + 0.05 * noise())
		local finish = 0.056 + 0.18 * t + 0.048 * noise()
		lock(a, t, -side * (0.67 + 0.42 * noise() + 0.52 * t), finish, 0.038, 0.0075 * width, 0.0057, 8, false)
	end
	for i = 1, 86 do
		local a = side * (1.23 + (i * 0.61803399 % 1) * 3.76)
		local t = 0.21 + 0.764 * ((i - 1 + noise()) / 86)
		local lean = 0.42 * side + 0.22 * sin(a) - side * 0.19 * cos(2 * a)
		lock(
			a,
			t,
			lean,
			math.max(0.019, t - 0.24 - 0.22 * noise()),
			-0.017,
			0.003 + 0.003 * noise(),
			0.002 + 0.002 * noise(),
			6,
			true
		)
	end
	g.warp = warp
	Blend.follicles(g, traits, scale, color, nil, 1320)
end

function Short.build(g, scale, distant, traits, color, _style, settings)
	Geometry.custom(g, traits, scale)
	if settings.style == "b" then
		stubble(g, scale, distant, traits, color, settings)
	elseif settings.style == "5" then
		styledCrop(g, scale, distant, traits, color, settings)
	else
		sidePart(g, scale, distant, traits, color, settings)
	end
end

return table.freeze(Short)
