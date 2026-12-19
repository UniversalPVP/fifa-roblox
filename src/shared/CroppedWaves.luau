-- Fitted short waves. One opaque surface with overlapping curved strips.
-- The same envelope drives close ribbons and the broadcast silhouette.
local Geometry = require(script.Parent.FootballerFaceGeometry)
local Blend = require(script.Parent.ScalpBlend)
local Fibres = require(game:GetService("ReplicatedStorage").PleinAxe.HairFibres)
local Crop = {}
local v = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- A short forward crop. The crown is offset towards the right occipital
-- ridge. The field below is continuous in head space, even at the crown,
-- so the underlying volume has neither a radial seam nor a star of ridges.
local function sweptCrop(g, scale, far, traits, color, roots, point, ink, unit)
	local seed = traits.flow.phase
	local function surface(a, t)
		local c, s = cos(a), sin(a)
		local line, width = roots(a)
		local brow = smooth((c - 0.37) / 0.45)
		local border = math.noise(10 * s, 10 * c, seed)
		-- Let the painted taper descend onto the moving neck. The solid
		-- undercoat stays on the skull, starting just below the skin.
		-- A low wave folds over the left brow. The shorter return on
		-- the other side leaves a small recess before the temple.
		local roll = brow * math.exp(-((s - 0.30) / 0.306) ^ 2)
		local recess = brow * math.exp(-((s + 0.225) / 0.241) ^ 2)
		local raw = line
			+ width * (0.57 + 0.075 * border)
			- brow * (0.023 + 0.006 * s - 0.004 * sin(10 * a))
			- 0.024 * roll
			+ 0.004 * recess
		local rim = 0.009 + 0.5 * (raw - 0.009 + math.sqrt((raw - 0.009) ^ 2 + 0.00064)) + 0.008 * border
		local angle = t * pi * 0.5
		local y = rim + (0.410 - rim) * sin(angle)
		local h = Geometry.skull(traits, y, a)
		local r = cos(angle)
		local x, z = r * s, -r * c
		local parcel = math.noise(4.2 * x + seed, 4.5 * z, 2.8 * t)
		local grain = math.noise(10 * x, 12 * z + seed, 7 * t)
		local ridge = 0.019 * parcel + 0.008 * grain
		local whorl = smooth((t - 0.56) / 0.44)
		local crest = smooth((t - 0.26) / 0.69)
		local emergence = smooth(t / (0.32 - 0.138 * brow + 0.038 * border))
		local fringe = brow * r * (1 - smooth((t - 0.21) / 0.58))
		local fall = fringe * math.exp(-((t - 0.16) / 0.176) ^ 2)
		local widthAtTemple = 0.005 + (0.025 + 0.007 * x * x) * smooth((y - 0.128) / 0.193)
		local spread = emergence * r * (widthAtTemple + ridge + fringe * (0.006 + 0.006 * roll))
			- 0.0075 * (1 - smooth(t / 0.106))
		local height = crest * (0.018 + 0.022 * x - 0.017 * z + 0.029 * r)
			+ emergence * (ridge * sin(angle) + 0.020 * fringe * t - fall * (0.009 + 0.007 * roll))
		local pos = h + v(s * spread + 0.039 * whorl, height, -c * spread + 0.041 * whorl)
		return pos, parcel + 0.44 * grain
	end

	local m, n = if far then 9 else 19, if far then 32 else 80
	local scalp = table.create(m + 1)
	local prev
	local chart = if far then nil else "undercoat"
	for j = 0, m do
		local t = (j / m) ^ 1.18
		local row = table.create(n)
		for i = 0, n - 1 do
			local a = 2 * pi * i / n
			local pos, tufts = surface(a, t)
			local shade = ink(9.2 + 1.65 * t + 4.85 * tufts)
			local front = smooth((cos(a) - 0.22) / 0.58)
			-- The skin carries the shadow under the fade. Match the first
			-- exposed rows to that colour before the locks turn opaque.
			local blend = 1 - smooth((t - 0.028) / (0.231 - 0.093 * front))
			if blend > 0 then
				local edge = 0.089 + 0.184 * front + 0.022 * tufts
				shade = shade:Lerp(traits.complexion or color, edge * blend)
			end
			-- Keep the undercoat chart ordered even as the grain turns at
			-- the temple. The separate locks carry the high frequency bend.
			local slant = 0.041 * cos(a) - 0.039 * sin(a) + 0.012 * cos(2 * a - 0.73)
			local turn = if i > n / 2 then i / n - 1 else i / n
			local u = 0.476 + 0.78 * turn + t * (slant + 0.077 * t) + 0.0016 * tufts
			row[i + 1] = point(pos, shade, u, t)
		end
		if prev then
			if far then
				g:sew(prev, row, chart)
			else
				-- The two triangles spanning the nape use a continuation
				-- of the chart instead of crossing all the fibres at once.
				local k = n / 2 + 1
				g:sew(prev, row, chart, function(i)
					return i == k - 1
				end)
				g:face(prev[k], row[k], prev[k + 1], "underlap")
				g:face(prev[k + 1], row[k], row[k + 1], "underlap")
			end
		end
		scalp[j + 1] = row
		prev = row
	end
	-- Give the whorl a real pole. A fan from the first boundary point
	-- flattened the UVs and left very thin triangles with no normals.
	local pole = Vector3.zero
	for _, id in prev do
		pole += g.points[id].p
	end
	pole = pole / n + Vector3.yAxis * (0.0014 * scale)
	local oldWarp = g.warp
	g.warp = nil
	local center = point(pole / scale, ink(12), 0.50, 0.93)
	g.warp = oldWarp
	for i, id in prev do
		g:face(center, prev[i % n + 1], id, if far then nil else "crown")
	end
	if far then
		return
	end
	local projectStrand = g.project
	g.project = function(p, zone)
		if zone == "crown" then
			local q = (p - pole) / scale
			return Vector2.new(0.52 + q.X, 0.26 + q.Z)
		end
		-- Keep high contrast shine on raised locks, never on the broad
		-- surface beneath. Both regions retain a gutter for mipmaps.
		local a = projectStrand(p, zone)
		if zone == "underlap" or zone == "undercoat" then
			local u = if zone == "underlap" and a.X < 0.5 then a.X + 0.78 else a.X
			return Vector2.new(u, 0.038 + a.Y * 0.386)
		end
		return Vector2.new(a.X, 0.432 + a.Y * 0.536)
	end

	-- Interpolate the actual warped triangles once the base normals are
	-- available. Both surfaces now share lighting along the temple and
	-- under the whorl. This also avoids resampling the skull per guide.
	local warp = g.warp
	g.warp = nil
	local function fitted(a, t)
		local i = (a / (2 * pi) % 1) * n
		local j = t ^ (1 / 1.18) * m
		local col, level = math.floor(i), math.floor(j)
		local u, w = i - col, j - level
		local lo, hi = scalp[level + 1], scalp[level + 2]
		local left, right = col + 1, (col + 1) % n + 1
		local points = g.points
		local b, c = points[lo[right]], points[hi[left]]
		local d
		if u + w > 1 then
			d = points[hi[right]]
			u, w = 1 - w, 1 - u
		else
			d = points[lo[left]]
		end
		local r = 1 - u - w
		local pos = d.p * r + b.p * u + c.p * w
		local norm = d.normal * r + b.normal * u + c.normal * w
		return pos / scale, if norm.Magnitude > 1e-6 then norm.Unit else Vector3.yAxis
	end

	-- Scatter clumps in area order, not rings. Each primary lock owns
	-- its bend and a second lock sharing the root. The fine third tip is
	-- free to leave the silhouette without lifting the whole undercoat.
	local function lock(a, start, finish, front, sweep, curl, size, lift, steps, phase, split, fine)
		local roll = 2 * unit() - 1
		local tone = (if fine then 12 else 10) + 4.7 * unit()
		local u0 = 0.09 + 0.82 * unit()
		local rim = 1 - smooth(finish / 0.119)
		local release = (if fine then 0.002 + 0.004 * unit() else -0.003 + unit() * 0.005)
			+ (0.002 - 0.001 * front) * rim
		local function guide(q)
			local wave = sin(q * pi)
			local az = a
				+ sweep * (q + 0.043 * sin(q * 2 * pi))
				+ wave * (curl + 0.039 * sin(5.2 * q + phase))
				+ split * smooth(q)
			local t = start + (finish - start) * q
			local h, normal = fitted(az, t)
			local arch = wave * (1 + 0.26 * sin(phase + q * 5.2))
			local loft = lift * arch - 0.008 * (1 - q) ^ 4 + release * q ^ 3
			local drop = front * smooth((0.16 - finish) / 0.16) * q ^ 3
			return h + normal * loft - Vector3.yAxis * ((0.005 + 0.002 * roll) * drop), normal
		end
		local rows = table.create(steps + 1)
		local last, span
		local pos, normal = guide(0)
		local cols = if fine then 1 else 2
		for j = 0, steps do
			local q = j / steps
			local ahead, up
			if j < steps then
				ahead, up = guide((j + 1) / steps)
			end
			local tangent = (ahead or pos) - (last or pos)
			local across = normal:Cross(tangent)
			if across.Magnitude < 1e-6 then
				across = span or Vector3.xAxis
			else
				across = across.Unit
			end
			if span and span:Dot(across) < 0 then
				across = -across
			end
			if span then
				across = across:Lerp(span, 0.28).Unit
			end
			span = across
			local breadth = size
				* (1 - 0.52 * rim * front * smooth((q - 0.60) / 0.38))
				* (0.49 + 0.51 * smooth(q * 3.9))
				* (1 - 0.94 * smooth((q - 0.38 - 0.10 * roll) / (0.62 - 0.10 * roll)))
			local light = tone + 4.4 * sin(q * pi) + 1.85 * cos(phase + 8 * q) - 4.2 * (1 - q) ^ 3
			local row = table.create(cols + 1)
			for k = 0, cols do
				local u = if k == 1 and not fine then 0.27 * roll + 0.14 * sin(5 * q + phase) else 2 * k / cols - 1
				local rib = 0.27 * (1 - u * u) + u * (0.098 * roll + 0.11 * sin(phase + 4.3 * q))
				local p = pos + (across * u + normal * rib) * breadth
				local pigment = ink(light - 3.1 * u * u + 1.7 * u * roll)
				if rim > 0 and q > 0.5 then
					pigment =
						pigment:Lerp(traits.complexion or color, rim * (0.128 - 0.061 * front) * smooth(2 * q - 1))
				end
				local id = point(p, pigment, u0 + u * (0.004 + 1.09 * breadth), q, (0.68 - 0.55 * rim) * q * q)
				row[k + 1] = id
				g.points[id].normal = normal * (if fine then 16 else 8) + across * (1.62 * u + 0.99 * roll)
				if j > 0 and k > 0 then
					local prior = rows[j]
					g:face(prior[k], row[k], prior[k + 1], "fiber")
					g:face(prior[k + 1], row[k], id, "fiber")
				end
			end
			rows[j + 1] = row
			last, pos, normal = pos, ahead, up
		end
		if not fine then
			Fibres.track(g, rows)
		end
	end
	-- The high side of the crop rolls forward over the temple. The two
	-- sides meet the off-centre whorl with different angles of approach.
	for i = 1, 113 do
		local forelock = i > 101
		local a = if forelock
			then -1.05 + (i - 102 + unit()) * 1.53 / 12
			else i * 2.39996323 + 0.16 * (unit() - 0.5)
		local front = smooth((cos(a) - 0.27) / 0.54)
		local h = (i - unit()) / 101
		local finish = if forelock then 0.017 + 0.061 * unit() else 0.014 + 0.817 * h ^ 1.37
		local start = math.min(0.998 - 0.027 * unit(), finish + 0.179 + 0.122 * unit() + 0.033 * front)
		local spiral = smooth((start - 0.55) / 0.45)
		local field = math.noise(3 * sin(a) + seed, 3 * cos(a), finish * 4)
		local sweep = (0.72 + 0.19 * cos(a)) * spiral
			+ (1 - spiral) * ((0.318 - 0.069 * smooth((0.086 - finish) / 0.065)) * front - 0.29 * sin(a) * (1 - front))
			+ 0.22 * field
		local curl = (0.072 + 0.065 * spiral) * sin(4 * a + seed + 5 * finish) + 0.077 * (unit() - 0.5)
		local density = 0.54 + 0.46 * smooth((finish + 0.14 * front) / 0.31)
		local width = (0.010 + 0.009 * unit()) * density * (1 - 0.23 * spiral)
		local rise = (0.007 + 0.0075 * unit()) * density * (1 + 0.13 * front)
		local phase = 2 * pi * unit()
		local split = (if i % 2 == 0 then -1 else 1) * (0.034 + 0.043 * unit() + 0.067 * spiral)
		lock(a, start, finish, front, sweep, curl, width, rise, 8, phase, 0, false)
		local endB = math.clamp(finish + 0.106 * (unit() - 0.38), 0.009, start - 0.10)
		lock(
			a + 0.21 * split,
			start,
			endB,
			front,
			sweep,
			curl,
			width * 0.54,
			rise * 1.18,
			6,
			phase + 0.45,
			split,
			false
		)
		if i % 3 ~= 0 and not forelock then
			lock(
				a - 0.14 * split,
				start,
				finish,
				front,
				sweep,
				curl,
				0.0014 + unit() * 0.0016,
				rise + 0.0014 + 0.0025 * unit(),
				6,
				phase - 0.22,
				-0.66 * split,
				true
			)
		end
	end
	Blend.cropBorder(g, traits, color, point, Fibres.track)
	g.warp = warp
	Blend.follicles(g, traits, scale, color, point, 1810)
end

function Crop.build(g, scale, far, traits, color)
	local p = traits.flow
	local seed = p.phase
	local roots = traits.hairRoots or Blend.roots(p)
	local rng = Random.new(math.floor(3237 * seed) + 123)
	local function unit()
		return rng:NextNumber()
	end
	local uv = {}
	local function point(x, ink, u, t, weight)
		local id = g:point(x * scale, ink)
		if not far then
			local pt = g.points[id]
			pt.hairWeight = weight or 0
			uv[pt.p] = Vector2.new(u, 0.12 + 0.86 * t)
		end
		return id
	end
	g.project = function(x)
		return uv[x]
	end
	local map = if far then nil else "fiber"
	local palette = {}
	for j = 0, 32 do
		palette[j] = if j < 14
			then color:Lerp(Color3.new(), (14 - j) * 0.043)
			else color:Lerp(Color3.new(0.55, 0.505, 0.46), (j - 14) * 0.018)
	end
	local function ink(k)
		return palette[math.clamp(math.floor(k + 0.5), 0, 32)]
	end
	if p.pilot then
		return sweptCrop(g, scale, far, traits, color, roots, point, ink, unit)
	end
	local loft = p.volume
	local handed = if p.comb then math.sign(p.comb) elseif p.mirror then -1 else 1
	local waveScale = 1.04 + 0.35 * p.curl
	local function surface(a, t)
		local c, s = cos(a), sin(a)
		local line, width = roots(a)
		local front = smooth((c - 0.31) / 0.67)
		-- Scallop the overlap between the stubble and the dense undercoat.
		-- Keep the direction identical at both resolutions.
		local gap = sin(17 * a + seed + 1.4 * cos(5 * a)) * 0.63 + 0.37 * cos(31 * a - seed)
		local edge = line + width * (0.56 + 0.065 * sin(9 * a + seed) + 0.081 * gap)
		-- Below the ear the jaw blends into the throat. Finish the volume
		-- on the skull itself and let the soft occipital shadow run lower.
		edge = math.max(edge, 0.016 + 0.013 * c + 0.003 * sin(a * 5 + seed))
		local pitch = math.min(1, t) * pi * 0.5
		local y = edge + (0.410 - edge) * sin(pitch)
		local h = Geometry.skull(traits, y, a)
		local height = smooth((y - 0.095) / 0.282)
		local sink = 0.010 * (1 - smooth(t * 6.4))
		local fade = smooth((5.05 + 0.61 * gap) * t)
		-- The ridges shear towards the same temple as the overlying
		-- locks. Reduce their amplitude as they turn around the whorl.
		local comb = p.comb or (0.72 * handed + p.split * 0.24)
		local field = a + t * (0.59 * handed + 0.74 * comb * front)
		local wave = sin(12 * field + 1.26 * sin(8 * t + 4 * a + seed))
		local texture = waveScale * (0.0052 * wave + 0.0026 * sin(27 * field + seed + 1.2 * wave))
		local top = smooth((y - 0.27) / 0.133)
		local flow = cos(pitch)
		local ridge = loft * (0.034 + front * (0.035 - 0.013 * s * handed) + 0.009 * cos(2 * a + seed))
		local spread = flow * fade * (0.0035 + (ridge + texture) * height * (0.68 + 0.32 * top))
		local lift = loft
				* (0.069 + 0.013 * p.crown.Y + 0.016 * flow * (if s > 0 then p.crown.X else p.crown.Z))
				* top
			+ flow * fade * height * ((0.043 - 0.017 * s * handed) * front + texture + (0.012 * handed + 0.014 * p.lean) * s)
			- 0.015 * front * math.exp(-((t - 0.14) / 0.135) ^ 2) * fade
		local cheek = if s > 0 then p.edge.X else p.edge.Z
		local base = math.clamp(0.051 - 0.032 * p.edge.Y - 0.016 * cheek, 0.029, 0.077)
		local fringe = smooth((c - 0.29) / 0.55) * math.exp(-((t - 0.125) / 0.20) ^ 2)
		local crown = math.clamp(0.031 - 0.018 * p.crown.Y, 0.012, 0.049)
		local fall = (base + 0.007 * sin(8 * a + seed) + 0.009 * gap) * fringe * fade
		lift -= crown * top + fall + 0.021 * height * front * flow
		spread += 0.010 * fringe * fade
		local whorl = smooth((t - 0.59) / 0.41)
		local pos = h
			+ v(
				s * (spread - sink) - 0.011 * handed * top + 0.030 * handed * whorl,
				lift * smooth(7 * t),
				-c * (spread - sink) - 0.020 * top + 0.039 * whorl
			)
		local normal = v(s * flow, sin(pitch), -c * flow)
		return pos, normal, texture * flow
	end
	local prev
	local m, n = if far then 9 else 20, if far then 32 else 72
	for j = 0, m do
		local t = (j / m) ^ 1.18
		local row = {}
		for i = 0, n - 1 do
			local a = 2 * pi * i / n
			local pt, _, grain = surface(a, t)
			row[i + 1] = point(
				pt,
				ink(7.5 + grain * 345 + 3 * t + unit() * 3):Lerp(
					traits.complexion or color,
					0.27 * (1 - smooth(t * 7.8))
				),
				0.073 + 0.85 * i / n + 0.042 * sin(5 * t + a),
				t
			)
		end
		if prev then
			g:sew(prev, row, map)
		end
		if not far and j <= 4 then
			Fibres.edge(g, row)
		end
		prev = row
	end
	g:cap(prev, true, map)
	if far then
		return
	end

	-- Broken overlapping arcs. The lowest row sweeps across the brow.
	-- The upper rows twist around an off-centre whorl instead of fanning
	-- from a single pole. Thin secondary strands separate at the tips.
	local function ribbon(start, finish, theta, turn, w, high, phase, light, offset, steps, fly)
		local last
		local first = #g.points + 1
		local u0 = 0.08 + unit() * 0.84
		local fine = w < 0.007
		local cols = if fine then 1 else 2
		local track = if not fine then table.create(steps + 1) else nil
		local hook = waveScale * (0.016 + 0.030 * unit()) * sin(1.7 * phase)
		local release = if fly then 0.004 + 0.007 * unit() else 0
		local prior, axis
		local function guide(q)
			local t = start + (finish - start) * q
			local a = theta
				+ turn * q
				+ 0.024 * waveScale * sin(phase + 5.2 * q)
				+ 0.033 * sin(phase * 0.7 + 4.4 * q)
				+ hook * q * q * sin(q * 7.8 + phase)
			local pt, norm = surface(a, t)
			local lift = high * (0.07 + 0.89 * sin(q * pi) + 0.11 * sin(phase + 9 * q))
				+ (release - (if fine then 0.0007 else 0.004)) * smooth((q - 0.72) * 3.42)
				- (if fine then 0.0035 else 0.007) * (1 - smooth(q * 5))
			return pt + norm * lift, norm
		end
		-- Reuse each sample for the next tangent. The full guide is only
		-- evaluated once per row even for the wisps along the forehead.
		local pos, norm = guide(0)
		for j = 0, steps do
			local q = j / steps
			local following, nextNormal
			if j < steps then
				following, nextNormal = guide((j + 1) / steps)
			end
			local delta = (following or pos) - (prior or pos)
			prior = pos
			local across = norm:Cross(delta)
			if across.Magnitude < 1e-6 then
				across = axis or Vector3.xAxis
			else
				across = across.Unit
			end
			if axis and axis:Dot(across) < 0 then
				across = -across
			end
			axis = across
			local taper = 0.36 + 0.13 * cos(phase)
			local width = w * (0.16 + 0.84 * smooth(q * 3.8)) * (1 - 0.98 * smooth((q - taper) / (1 - taper)))
			local centre = pos + axis * (offset * (0.38 + 0.74 * q) + w * 0.14 * sin(phase + 7.5 * q))
			local row = {}
			for k = 0, cols do
				local u = 2 * k / cols - 1
				local rib = (1 - u * u) * 0.08 + 0.12 * sin(phase + q * 7) * u
				local pt = centre + (axis * u + norm * rib) * width
				local val = light
					- 4.3 * (1 - q) ^ 3
					+ 2.1 * sin(q * pi)
					+ 1.22 * sin(k * 3.2 + phase + q * 3)
					- u * u
				row[k + 1] =
					point(pt, ink(val), u0 + u * (0.008 + width * 0.9) + 0.003 * sin(phase + 7 * q), q, q * q)
				if k > 0 and last then
					g:face(last[k], row[k], last[k + 1], map)
					g:face(last[k + 1], row[k], row[k + 1], map)
				end
			end
			if track then
				track[j + 1] = row
			end
			last = row
			pos, norm = following, nextNormal
		end
		if track then
			Fibres.track(g, track)
		end
		for idx = first, #g.points do
			local pt = g.points[idx]
			if pt.normal.Magnitude > 1e-6 then
				local head = (pt.p - v(0, 0.073, 0.029) * scale).Unit
				pt.normal = pt.normal.Unit + head * (if fine then 1.35 else 2.12)
			end
		end
	end
	local start = { 0.36, 0.57, 0.80, 0.984 }
	for band, count in { 54, 46, 32, 21 } do
		for i = 1, count do
			local a = (i + 0.54 * unit() + 0.26 * band) * pi * 2 / count
			local front = smooth((cos(a) - 0.20) * 1.32)
			local phase = unit() * pi * 2
			local t = start[band] - unit() * 0.094
			local finish = math.max(0.026 + 0.051 * unit(), t - 0.176 - 0.122 * unit() - 0.057 * front)
			local curl = 0.061 * sin(phase)
				+ 0.025 * band ^ 2 * handed
				+ (p.comb or (0.72 * handed + p.split * 0.24)) * front * (0.37 + 0.05 * sin(seed + 3 * a))
				+ 0.094 * sin(a)
			local w = 0.0041 + 0.0038 * unit()
			local lift = (0.0043 + 0.0042 * unit()) * (1 + 0.24 * front) * (if band == 1 then 0.69 else 1)
			ribbon(t, finish, a, curl, w, lift, phase, 10 + 4 * unit(), 0, 8)
			for k = 1, 2 do
				local fly = unit() < 0.105
				ribbon(
					t,
					math.max(0.024, finish + 0.015 - 0.066 * unit()),
					a,
					curl + (0.062 * unit() - 0.031),
					0.00066 + unit() * 0.0011,
					lift + (if fly then 0.008 else 0.006 * unit()),
					phase + 0.36 * (unit() - 0.5),
					11 + 8 * unit(),
					w * (k - 1.73 + 0.46 * unit()) * 1.33,
					6,
					fly
				)
			end
		end
	end
	-- Shorter, broken strokes between the lowest curls and the painted
	-- scalp. Stagger the tips rather than trimming the fringe on one arc.
	for i = 1, 88 do
		local a = ((i - unit()) / 44 - 1) * 1.29
		local turn = 0.13 * handed + 0.16 * sin(4 * a + seed) + 0.09 * (unit() - 0.5)
		ribbon(
			0.12 + 0.12 * unit(),
			0.015 + 0.075 * unit(),
			a,
			turn,
			0.0008 + 0.00092 * unit(),
			0.006 + 0.01 * unit(),
			unit() * 2 * pi,
			10 + 7 * unit(),
			0,
			5,
			unit() < 0.25
		)
	end
	Blend.follicles(g, traits, scale, color, point, 1220)
end
return table.freeze(Crop)
