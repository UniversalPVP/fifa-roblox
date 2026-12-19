-- Fitted short waves. One opaque surface with overlapping curved strips.
-- The same envelope drives close ribbons and the broadcast silhouette.
local Geometry = require(script.Parent.FootballerFaceGeometry)
local Blend = require(script.Parent.ScalpBlend)
local Crop = {}
local v = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

function Crop.build(g, scale, far, traits, color)
	local p = traits.flow
	local seed = p.phase
	local roots = traits.hairRoots or Blend.roots(p)
	local loft = p.volume
	local handed = if p.pilot then 1 elseif p.comb then math.sign(p.comb) elseif p.mirror then -1 else 1
	local waveScale = if p.pilot then 1 else 1.04 + 0.35 * p.curl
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
	local function surface(a, t)
		local c, s = cos(a), sin(a)
		local line, width = roots(a)
		local front = smooth((c - 0.31) / 0.67)
		-- Scallop the overlap between the stubble and the dense undercoat.
		-- Keep the direction identical at both resolutions.
		local gap = sin(17 * a + seed + 1.4 * cos(5 * a)) * 0.63 + 0.37 * cos(31 * a - seed)
		local edge = line + width * (0.66 + 0.038 * sin(9 * a + seed) + 0.047 * gap)
		-- Below the ear the jaw blends into the throat. Finish the volume
		-- on the skull itself and let the soft occipital shadow run lower.
		edge = math.max(edge, 0.016 + 0.013 * c + 0.003 * sin(a * 5 + seed))
		local pitch = math.min(1, t) * pi * 0.5
		local y = edge + (0.410 - edge) * sin(pitch)
		local h = Geometry.skull(traits, y, a)
		local height = smooth((y - 0.095) / 0.282)
		local sink = 0.010 * (1 - smooth(t * 6.4))
		local fade = smooth((5.05 + 0.61 * gap) * t)
		local wave = sin(13 * a + 5 * t + 1.97 * sin(10 * t + 4 * a + seed))
		local texture = waveScale * (0.0065 * wave + 0.0037 * sin(29 * a - 9 * t + seed + 1.2 * wave))
		local top = smooth((y - 0.27) / 0.133)
		local flow = cos(pitch)
		local ridge = loft * (0.042 + front * (0.047 - 0.015 * s * handed) + 0.011 * cos(2 * a + seed))
		local spread = flow * fade * (0.0035 + (ridge + texture) * height * (0.68 + 0.32 * top))
		local lift = loft
				* (0.080 + 0.013 * p.crown.Y + 0.016 * flow * (if s > 0 then p.crown.X else p.crown.Z))
				* top
			+ flow * fade * height * ((0.054 - 0.017 * s * handed) * front + texture + (0.018 * handed + 0.018 * p.lean) * s)
			- 0.015 * front * math.exp(-((t - 0.14) / 0.135) ^ 2) * fade
		if not p.pilot then
			local cheek = if s > 0 then p.edge.X else p.edge.Z
			local base = math.clamp(0.051 - 0.032 * p.edge.Y - 0.016 * cheek, 0.029, 0.077)
			local fringe = smooth((c - 0.29) / 0.55) * math.exp(-((t - 0.125) / 0.20) ^ 2)
			local crown = math.clamp(0.031 - 0.018 * p.crown.Y, 0.012, 0.049)
			local fall = (base + 0.007 * sin(8 * a + seed) + 0.009 * gap) * fringe * fade
			lift -= crown * top + fall + 0.021 * height * front * flow
			spread += 0.010 * fringe * fade
		end
		local pos = h
			+ v(
				s * (spread - sink) - 0.011 * handed * top,
				lift * smooth(7 * t),
				-c * (spread - sink) - 0.026 * top
			)
		local normal = v(s * flow, sin(pitch), -c * flow)
		return pos, normal, texture
	end
	local prev
	local m, n = if far then 9 else 22, if far then 32 else 72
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
					0.32 * (1 - smooth(t * 6.4))
				),
				0.073 + 0.85 * i / n + 0.042 * sin(5 * t + a),
				t
			)
		end
		if prev then
			g:sew(prev, row, map)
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
		local hook = waveScale * (0.019 + 0.043 * unit()) * sin(1.7 * phase)
		local release = if fly then 0.004 + 0.007 * unit() else 0
		local prior, axis
		local function guide(q)
			local t = start + (finish - start) * q
			local a = theta
				+ turn * q
				+ 0.034 * waveScale * sin(phase + 5.2 * q)
				+ 0.048 * sin(phase * 0.7 + 4.4 * q)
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
			local width = w * (0.18 + 0.82 * smooth(q * 3.4)) * (1 - 0.97 * smooth((q - 0.46) / 0.54))
			local centre = pos + axis * (offset * (0.38 + 0.74 * q) + w * 0.14 * sin(phase + 7.5 * q))
			local row = {}
			for k = 0, cols do
				local u = 2 * k / cols - 1
				local rib = (1 - u * u) * 0.10 + 0.19 * sin(phase + q * 7) * u
				local pt = centre + (axis * u + norm * rib) * width
				local val = light
					- 4.3 * (1 - q) ^ 3
					+ 2.7 * sin(q * pi)
					+ 1.55 * sin(k * 3.2 + phase + q * 3)
					- u * u
				row[k + 1] =
					point(pt, ink(val), u0 + u * (0.008 + width * 0.9) + 0.003 * sin(phase + 7 * q), q, q * q)
				if k > 0 and last then
					g:face(last[k], row[k], last[k + 1], map)
					g:face(last[k + 1], row[k], row[k + 1], map)
				end
			end
			last = row
			pos, norm = following, nextNormal
		end
		for idx = first, #g.points do
			local pt = g.points[idx]
			if pt.normal.Magnitude > 1e-6 then
				local head = (pt.p - v(0, 0.073, 0.029) * scale).Unit
				pt.normal = pt.normal.Unit + head * (if fine then 0.78 else 1.42)
			end
		end
	end
	for band, count in { 54, 46, 32, 21 } do
		for i = 1, count do
			local a = (i + 0.54 * unit() + 0.26 * band) * pi * 2 / count
			local front = smooth((cos(a) - 0.20) * 1.32)
			local phase = unit() * pi * 2
			local t = ({ 0.36, 0.57, 0.80, 0.964 })[band] - unit() * 0.068
			local finish = math.max(0.053 + 0.052 * unit(), t - 0.178 - 0.11 * unit() - 0.066 * front)
			local curl = 0.082 * sin(phase)
				+ 0.056 * band * handed
				+ (p.comb or (0.72 * handed + p.split * 0.24)) * front * 0.52
				+ 0.15 * sin(a)
			local w = 0.007 + 0.008 * unit()
			local lift = (0.006 + 0.010 * unit()) * (1 + 0.24 * front) * (if band == 1 then 0.76 else 1)
			ribbon(t, finish, a, curl, w, lift, phase, 10 + 5 * unit(), 0, 9)
			for k = 1, 4 do
				local fly = unit() < 0.105
				ribbon(
					t,
					math.max(0.024, finish + 0.015 - 0.066 * unit()),
					a,
					curl + (0.062 * unit() - 0.031),
					0.00066 + unit() * 0.0011,
					lift + (if fly then 0.007 else 0.004 * unit()),
					phase + 0.36 * (unit() - 0.5),
					11 + 8 * unit(),
					w * (k - 2.8 + 0.6 * unit()) * 0.61,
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
