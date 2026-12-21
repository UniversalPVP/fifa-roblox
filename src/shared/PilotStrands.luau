-- Hair is built once on the selected player's own skull, in unscaled head space.
-- Azimuth 0 faces the viewer, positive values run towards image left.
local Geometry = require(script.Parent.FootballerFaceGeometry)
local Strands = {}
local v = Vector3.new
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local tau = 2 * pi
local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function bell(x)
	return math.exp(-x * x)
end
function Strands.roots(_style, _traits, p)
	local plait = p.style == "p" or p.style == "r"
	local origin = if plait then 0.206 elseif p.long then 0.229 elseif p.style == "t" then 0.197 else 0.213
	return function(a)
		local c, s = cos(a), sin(a)
		local face = ease((c - 0.21) / 0.54)
		local back = ease((-c - 0.12) / 0.74)
		local notch = bell((c - 0.31) / 0.145)
		local arch = bell(c / 0.28)
		local wobble = 0.004 * sin(a * 12 + 0.7) + 0.003 * cos(a * 19) + 0.0022 * sin(a * 37)
		local temples = if plait
			then 0.076 + 0.009 * arch - 0.022 * notch - 0.104 * back
			else -0.012 + 0.042 * arch - 0.043 * notch - (if p.long then 0.068 else 0.149) * back
		if p.roster then
			local raise = if p.fade == "skinFade" or p.fade == "highFade"
				then 0.051
				elseif p.fade == "midFade" then 0.025
				elseif p.fade == "classic" then -0.024
				else 0
			temples += raise * (1 - 0.55 * back)
			wobble += 0.003 * sin(8 * a + p.phase)
		end
		local front = origin + 0.018 * s * s + 0.006 * sin(4 * a)
		local band = if plait then 0.136 else 0.063
		return temples + (front - temples) * face + wobble, band + (0.031 - band) * face
	end
end

-- Keep the arc length on every sample. The cutting plane never changes
-- sample spacing, twist phase or attached stations. The last ring is the
-- only interpolated one. A zero free length closes the last fixed ring.
local function add(path, x)
	local prev = path[#path]
	if prev and (prev.pos - x).Magnitude < 1e-5 then
		return
	end
	table.insert(path, { pos = x, d = if prev then prev.d + (prev.pos - x).Magnitude else 0 })
end
local function trim(path, anchor, ratio)
	local start = path[anchor].d
	local endAt = start + (path[#path].d - start) * math.clamp(ratio, 0, 1)
	local selected = {}
	for i, node in path do
		if node.d > endAt + 1e-6 then
			local prior = path[i - 1]
			if endAt - prior.d > 0.00001 then
				add(selected, prior.pos:Lerp(node.pos, (endAt - prior.d) / (node.d - prior.d)))
			end
			break
		end
		selected[i] = node
	end
	return selected
end

-- A common set of art-directed guides, shared by both meshes.
-- Each entry is (exit azimuth, drop, thickness, outward flick).
local temples = {
	{ 0.425, 0.224, 1.10, -0.021 },
	{ 0.818, 0.190, 0.87, -0.016 },
	{ 1.17, 0.145, 0.84, 0.025 },
	{ -1.04, 0.132, 0.87, 0.018 },
	{ -1.28, 0.154, 0.99, 0.012 },
}
local fringe = {
	{ -0.113, 0.212, 1.23, 0.004 },
	{ -0.329, 0.191, 1.09, -0.004 },
	{ 0.455, 0.198, 1.07, 0.028 },
	{ 0.68, 0.178, 1.14, 0.033 },
	{ 0.862, 0.151, 0.95, -0.012 },
	{ 1.03, 0.168, 1.03, 0.019 },
	{ -0.77, 0.175, 0.99, -0.005 },
	{ -0.93, 0.20, 1.08, -0.012 },
	{ -1.08, 0.14, 0.96, 0.022 },
	{ 1.17, 0.135, 0.8, 0.046 },
}
local curtains = {
	{ 0.79, 0.52, 0.84, -0.004 },
	{ 1.08, 0.51, 0.89, 0.018 },
	{ 1.24, 0.46, 1.09, 0.016 },
	{ -0.86, 0.42, 0.96, 0.041 },
	{ -1.06, 0.48, 1, 0.030 },
	{ -1.22, 0.497, 0.83, 0.009 },
}
local function layout(p)
	local twist = p.style == "d" or p.style == "q"
	local primary = if twist and not (p.roster and p.long) then temples elseif p.long then curtains else fringe
	local result = {}
	local count = math.round((if twist then 15 elseif p.long then 24 else 19) * p.density / 100)
	if p.style == "q" and p.roster and p.long then
		-- An inner row fills the spaces behind the first line of box braids.
		count = math.clamp(math.round(27 * p.density / 100), 20, 30)
	end
	for i, desc in primary do
		local az, drop, thick, flick = table.unpack(desc)
		local side = if az < 0 then -1 else 1
		local shift = (p.opening - (if twist and not p.long then 66 elseif p.long then 78 else 12)) * 0.004
		if p.roster then
			shift += 0.052 * sin(p.phase + 3.217 * i)
			thick *= 1 + 0.092 * cos(p.phase + i * 2.35)
			drop *= 1 + 0.095 * sin(1.6 * p.phase + i * 8.15)
		end
		table.insert(result, { az + side * shift, drop * p.front / 100, thick, flick, i })
	end
	for i = 1, count do
		local a = 1.38 + (tau - 2.76) * (i - 0.47 + 0.19 * sin(i * 17)) / count
		local occ = ease((-cos(a) - 0.12) / 0.75)
		local drop = if twist and not (p.roster and p.long)
			then 0.114 + 0.051 * occ
			elseif p.long then 0.339 + 0.018 * occ
			else 0.139 + 0.021 * occ
		if p.roster and p.long and p.style == "q" then
			drop = 0.443 + 0.052 * occ
		end
		drop *= 0.96 + 0.145 * sin(i * 8.67) + 0.123 * sin(i * 2.27)
		table.insert(result, { a, drop, 0.92 + 0.15 * cos(i * 13.4), 0.026 * sin(3.75 * i), 0 })
	end
	return result
end

function Strands.build(g, scale, far, traits, _color, _style, p)
	Geometry.custom(g, traits, scale)
	local roots = traits.hairRoots or Strands.roots(nil, traits, p)
	local bound = p.style == "r"
	local rows = p.style == "p" or bound
	local twist = p.style == "d"
	local braid = p.style == "q" or rows
	local base = Color3.fromHex(p.color)
	local honey = if p.tips ~= "" then Color3.fromHex(p.tips) else nil
	local black = Color3.new()
	local uv = {}
	local function point(x, tone, u, t, weight)
		local id = g:point(x * scale, tone)
		local pt = g.points[id]
		pt.hairWeight = weight
		if not far then
			uv[pt.p] = Vector2.new(u, t)
		end
		return id
	end
	if not far then
		g.project = function(pos)
			return uv[pos] or Vector2.zero
		end
		g.guides = {}
	end
	local function bottom(a)
		local y, span = roots(a)
		return y + span * (if rows then 0.93 else 0.69)
	end
	local function surface(a, t, extra)
		local y0 = bottom(a)
		local y = y0 + (0.410 - y0) * sin(1.570796 * t)
		local pos = Geometry.skull(traits, y, a)
		local tilt = ease((y - 0.156) / 0.267) * pi * 0.49
		local n = v(sin(a) * cos(tilt), sin(tilt), -cos(a) * cos(tilt))
		local ripple = 0.0032 * sin(17 * a + 2 * t) + 0.0023 * cos(31 * a - 6 * t)
		local height = (if rows then 0.001 else 0.014 + 0.014 * sin(t * pi)) * p.volume * 0.01
		local relief = (height + ripple * (1 - ease((t - 0.75) * 4))) * ease(t * 7) + 0.002
		return pos + n * (extra + relief), n
	end
	-- Thin undergrowth, with a bright edge and a darker root beneath locks.
	local rings, around = if far then 5 else 13, if far then 22 else 56
	local prev
	for j = 0, rings - 1 do
		local t = j / rings
		local band = {}
		for k = 0, around - 1 do
			local a = k * tau / around
			local pos = surface(a, t, if j == 0 then -0.004 else 0)
			local grain = 0.32 + 0.13 * sin(21 * a + 6 * t) + 0.05 * cos(t * 61 - a * 7)
			local tint = base:Lerp(black, grain)
			if rows then
				tint = tint:Lerp(traits.complexion, 0.09 + 0.032 * sin(a * 33))
			end
			band[k + 1] = point(pos, tint, 0.04 + k * 0.9 / around, 0.07 + t * 0.34, 0)
		end
		if prev then
			g:sew(prev, band, if far then nil else "fiber")
		end
		prev = band
	end
	local pole = point(surface(0, 1, 0), base, 0.46, 0.39, 0)
	for i, id in prev do
		g:face(id, pole, prev[i % around + 1], if far then nil else "fiber")
	end

	local function sweep(path, anchor, radius, phase, lengthRatio, strandID)
		local pathCut = trim(path, anchor, lengthRatio)
		local length = pathCut[#pathCut].d
		local fixed = path[anchor].d
		local tips = if honey and strandID % 5 ~= 0 and strandID ~= 1 then 0.69 + 0.105 * cos(phase * 1.89) else 2
		local loops = if twist and not far then 2 else 1
		local sides = if far
			then 3
			elseif rows then 9
			elseif twist then 5
			elseif p.roster and p.long and braid then 7
			elseif braid then 8
			else 7
		local ringsByCore = {}
		local axis
		local guide = {}
		for i, node in pathCut do
			local center = node.pos
			local d = node.d
			-- Tangents on the common path are independent of the trim plane.
			local tangent = (path[math.min(#path, i + 1)].pos - path[math.max(1, i - 1)].pos).Unit
			if i == #pathCut and center ~= path[i].pos then
				tangent = (center - path[i - 1].pos).Unit
			end
			if not axis or abs(tangent:Dot(axis)) > 0.985 then
				axis = if abs(tangent.X) < 0.77 then Vector3.xAxis else Vector3.zAxis
			end
			axis = (axis - tangent * axis:Dot(tangent)).Unit
			local other = axis:Cross(tangent)
			local free = math.max(0, d - fixed)
			local taper = ease(1 - (length - d) / (radius * 2.75)) * ease(free / (radius * 0.75))
			local weight = if i <= anchor then 0 else 0.78 * ease(free / math.max(0.11, length - fixed))
			local step = phase + d * (if rows then 126 elseif twist then 86 else 69)
			local grain = math.noise(d * 27, phase, 1.32)
			local width = radius * (0.91 + 0.087 * sin(phase + d * 18) + 0.141 * grain)
			width *= (if far then 1.17 else 1) * (1 - 0.61 * taper) * (0.54 + 0.46 * ease(d / 0.047))
			local glaze = if honey then ease((d / length - tips) / 0.19) else 0
			local tint = if glaze > 0 then base:Lerp(honey, glaze * (0.835 + 0.14 * sin(phase + d * 53))) else base
			local closest = -1
			local sample
			local outward = center - v(0, 0.075, 0.04)
			if outward.Magnitude > 0.0001 then
				outward = outward.Unit
			end
			for core = 1, loops do
				local ring = {}
				local spin = step + core * pi
				local offset = if loops == 2
					then (axis * cos(spin) + other * sin(spin)) * width * 0.42
					else Vector3.zero
				local r = if loops == 2 then width * 0.616 else width
				local best = -2
				local pick = 1
				for j = 0, sides - 1 do
					local a = j * tau / sides
					local wave = if braid
						then sin(3 * a + step * 1.2)
						elseif twist then sin(a + spin)
						else sin(3 * a + phase + d * 13)
					local ridges = if far
						then 1
						elseif braid then 0.96 + 0.162 * wave
						elseif twist then 0.97 + 0.07 * wave
						else 1 + 0.08 * wave + 0.105 * math.noise(j * 2.3, d * 61, phase)
					local normal = axis * cos(a) + other * sin(a)
					local light = 0.12 * sin(a * 2 + phase)
						+ 0.17 * wave
						+ 0.18 * grain
						+ 0.34 * normal:Dot(outward)
					if braid then
						light += 0.20 * wave
					end
					local tone = if light < 0
						then tint:Lerp(black, -light * 0.61)
						else tint:Lerp(Color3.fromRGB(113, 95, 90), light * 0.39)
					if glaze > 0 then
						tone = tint:Lerp(black, math.clamp(0.12 - light * 0.35, 0, 0.47))
					end
					local loc = center + offset + normal * r * ridges
					ring[j + 1] = point(
						loc,
						tone,
						0.14 + 0.042 * j + 0.007 * cos(step + a),
						0.49 + 0.43 * d / math.max(path[#path].d, 0.48),
						weight
					)
					local score = (loc - center):Dot(outward)
					if score > best then
						best = score
						pick = j + 1
					end
				end
				if best > closest then
					closest = best
					sample = { ring[(pick - 2) % sides + 1], ring[pick], ring[pick % sides + 1] }
				end
				if i == 1 then
					g:cap(ring, false, if far then nil else "fiber")
				else
					g:sew(ringsByCore[core], ring, if far then nil else "fiber")
				end
				if i == #pathCut then
					g:cap(ring, true, if far then nil else "fiber")
				end
				ringsByCore[core] = ring
			end
			if not far and (i % 2 == 1 or i == #pathCut) then
				table.insert(guide, sample)
			end
		end
		if not far then
			table.insert(g.guides, guide)
		end
	end

	if rows then
		-- Follow the full sagittal arc with eight separate, nearly parallel feeds.
		-- No tail on the portrait unless supported by a view of the nape.
		local count = p.rows
		local stations = if far then 11 elseif p.roster then math.min(66, math.floor(870 / count) - 22) else 66
		for i = 1, count do
			local f = 2 * (i - 0.5) / count - 1
			local path = {}
			for j = 0, stations do
				local u = j / stations
				local x = f * (1.21 - 0.59 * sin(pi * u) - 0.58 * ease((u - 0.49) / 0.5) * (1 - sin(pi * u)))
					+ 0.021 * sin(8 * u + i)
				if p.roster then
					x += 0.26 * (p.sweep / 100) * sin(pi * u) * (1 - 0.62 * f * f)
					x += 0.016 * sin(7 * u + p.phase) * sin(pi * u)
				end
				local z = cos(u * pi)
				local a = math.atan2(x, z)
				local front = bottom(math.atan2(f * 1.21, 1))
				local rear = bottom(math.atan2(f * 0.632, -1))
				local edge = front + (rear - front) * ease((u - 0.35) / 0.50)
				local y = edge + (0.4097 - edge) * sin(pi * u) - 0.116 * f * f * sin(pi * u) ^ 2
				local low = bottom(a)
				local t = math.asin(math.clamp((y - low) / (0.41 - low), 0, 1)) * 2 / pi
				if bound then
					-- The rows converge on the tie above the occiput. Use the same
					-- crown meridians until they bend towards this common point.
					local meet = ease((u - 0.44) / 0.56)
					a += ((if a < 0 then -pi else pi) - a + f * 0.095 + 0.16 * p.sweep / 100) * meet
					t += (0.32 + 0.053 * f * f - t) * meet
				end
				local pos = surface(a, t, -0.003 + 0.005 * ease(u * 11) + 0.001 * sin(7 * u + i * 0.9))
				add(path, pos)
			end
			local anchor = #path
			local root = path[anchor].pos
			for j = 1, if far then 4 else 19 do
				local s = j / (if far then 4 else 19)
				if bound then
					local arc = math.min(s * (4.4 + 0.47 * sin(i * 1.35)), pi)
					local spread = ease(s * 5)
					add(
						path,
						root
							+ v(
								(0.115 * f + 0.023 * sin(s * 12 + i)) * spread,
								0.068 * sin(arc) - (0.76 + 0.09 * cos(i * 2.68)) * s * s,
								0.16 * (1 - cos(arc)) * 0.5 + 0.049 * cos(i * 2.35) * spread - 0.065 * s
							)
					)
				else
					add(
						path,
						root
							+ v(
								0.021 * sin(s * 4 + i) * s,
								-s * (if p.roster then 0.318 + 0.043 * sin(i * 4.83) else 0.34),
								0.023 * sin(s * 2.9) + 0.013 * s
							)
					)
				end
			end
			sweep(path, anchor, 0.015 * p.width / 100, i * 2.37, p.length / 180, i)
		end
		return
	end
	-- Separate feeds leave a small parting instead of a bare central cap.
	-- Shorter temple hairs finish before the free lengths.
	if not far then
		for i = 1, 16 do
			local side = if i % 2 == 0 then -1 else 1
			local path = {}
			local part = if twist then 0.03 elseif p.long then 0.0 else 0.19
			local exit = side * (0.14 + 0.151 * math.ceil(i / 2))
			for j = 0, 12 do
				local u = j / 12
				local az = part + (exit - part) * (0.17 + 0.83 * u) + 0.054 * sin(u * 6 + i)
				local level = 0.115 + 0.055 * sin(i * 3.4)
				local t = level + (0.876 - level) * (1 - u)
				local pos = surface(az, t, -0.007 + 0.017 * sin(pi * u) + 0.006 * u)
				add(path, pos)
			end
			sweep(path, #path, 0.011 + 0.003 * cos(i * 2.17), i * 3.42, 0, 1)
		end
	end
	-- Bound the outer envelope of the forehead/cheek at the actual guide
	-- height. Leave room for the braid radius, fine fibres and motion.
	-- This uses the same pre-warp coordinates as the head and runs at bake only.
	local function clearFace(pos, side, radius)
		local y = math.clamp(pos.Y, -0.31, 0.25)
		local support = math.max(0, abs(pos.X) - 1.4 * radius - 0.009)
		local half = math.abs(Geometry.skull(traits, y, pi * 0.5).X)
		if support >= half then
			return pos
		end
		local az = math.asin(support / half)
		local depth = Geometry.skull(traits, y, side * az).Z - 1.18 * radius - 0.014
		return v(pos.X, pos.Y, math.min(pos.Z, depth))
	end
	local guides = layout(p)
	for i, desc in guides do
		local a, drop, size, k, front = table.unpack(desc)
		local phase = 2.39996 * i + (p.phase or 0) * 0.24
		local raised = if i % 3 == 0 then 0.010 else 0.002
		local side = if sin(a) > 0 then 1 else -1
		local radius = (
			if twist
				then 0.0265
				elseif p.roster and p.long and braid then 0.0185
				elseif p.long then 0.0145
				else 0.0195
		)
			* size
			* p.width
			/ 100
		local start = math.min(0.986, 0.68 + 0.092 * (i % 4) + 0.065 * cos(phase))
		local plated = if far then (if front == 0 then 2 else 3) elseif p.roster then 9 else 11
		local path = {}
		local lead = if front > 0 then (if p.long then 0.12 else 0.092) else 0.103
		if abs(cos(a)) < 0.41 then
			lead += 0.076 * bell(cos(a) / 0.38)
		end
		lead += 0.012 * sin(i * 1.77)
		local endAngle = a + 0.08 * side * sin(phase)
		for j = 0, plated do
			local u = j / plated
			local t = start + (lead - start) * u
			local az = endAngle
				+ (0.10 * sin(phase) + 0.0023 * p.sweep) * (1 - u)
				+ 0.063 * sin(pi * u) * sin(phase + u * 3)
			local easeEar = bell(cos(a) / 0.4) * ease(u * 2.7)
			local pos = surface(
				az,
				t,
				(-0.58 + 1.13 * ease(2.5 * u)) * radius
					+ raised * u * u
					+ 0.003 * sin(u * pi)
					+ 0.032 * easeEar * ease((u - 0.42) / 0.55)
			)
			if not p.roster and twist and front == 1 then
				pos += v(0.01, 0, -0.014) * u * u
			end
			if front > 0 and (twist or p.long) then
				pos += v(0, 0, -0.016 * ease(u * 1.25))
			end
			add(path, pos)
		end
		local anchor = #path
		local root = path[anchor].pos
		local extent = drop * 1.80
		local cnt = if far
			then (if front == 0 and not p.long then 4 else 6)
			elseif p.roster and p.long and braid then 13
			elseif p.roster and (twist or braid) then 17
			elseif twist or braid then 23
			else 19
		local c = cos(a)
		local openFront = front > 0 and (p.long or twist)
		local ear = bell(c / 0.35)
		local approach = surface(a, 0.005, raised + radius + 0.006)
		local eyeGap = if p.long and front > 0 then 0.221 elseif twist then 0.118 else 0.034
		local x = side * math.max(abs(approach.X) + 0.018 * ear, eyeGap)
		local z = approach.Z
		if p.roster and p.long and front == 0 then
			local offset = 0.021 * sin(i * 2.314)
			x += offset * side
			z += 0.016 * cos(i * 1.87)
		end
		if front > 0 then
			z = math.min(z, -0.309 + 0.222 * ease((abs(a) - 0.46) / 0.86))
			if p.long and abs(a) > 0.98 then
				x = side * math.max(abs(x), 0.302)
			end
		end
		if c < 0.22 and c > -0.54 then
			x = side * math.max(abs(x), 0.312 + radius + 0.010 * (i % 2))
		end
		for j = 1, cnt do
			local u = j / cnt
			local s = extent * u
			local bend = ease(s / (0.18 + 0.052 * ear))
			local wander = sin(s * 24 + phase) * 0.008 + sin(s * 11 + phase) * 0.009
			local spread = if openFront then 0.022 else 0.012
			local flare = math.min(1, s / 0.17) * spread * (if p.long then 0.26 else 0.64)
			local delta = if p.long then -0.008 * side * ease(s / 0.35) else 0
			local tail = v(
				x + side * flare + delta + k * math.min(1, s / 0.27) + wander,
				root.Y - s,
				z - 0.012 * c + 0.014 * cos(phase + s * 13)
			)
			if c < -0.18 then
				tail += v(0, 0, 0.026 * ease(s / 0.1) - 0.075 * ease((s - 0.14) / 0.34))
			end
			if braid and front > 0 then
				-- At extra length curve away from the brow and towards the temple.
				local clearance = ease((s - 0.159) / 0.195)
				tail += v(side * 0.079 * clearance, 0, -0.021 * clearance)
			end
			if not p.roster and twist and front == 1 then
				tail = v(0.118 - 0.021 * cos(s * 13) + 0.082 * ease((s - 0.224) / 0.184), tail.Y, -0.323)
			end
			if not p.roster and twist and front == 2 then
				tail = v(0.202 + 0.012 * sin(s * 21), tail.Y, -0.254)
			end
			if p.long and front > 0 then
				-- A hanging lock has no reason to follow the receding jaw inward.
				if front == 1 or front == 4 then
					tail = v(side * math.max(0.215, abs(tail.X)), tail.Y, math.min(tail.Z, -0.285))
				else
					tail = v(side * math.max(0.304, abs(tail.X)), tail.Y, tail.Z)
				end
			end
			local out = root:Lerp(tail, bend)
			out = v(out.X, tail.Y, out.Z)
			out += v(sin(a), 0, -c) * (0.009 * math.sin(math.min(s / 0.19, 1) * pi))
			if front > 0 and out.Y < 0.285 then
				local clear = clearFace(out, side, radius)
				out = out:Lerp(clear, ease((0.285 - out.Y) / 0.068))
			elseif math.abs(c) < 0.36 and out.Y < 0.147 then
				local weight = ease((0.147 - out.Y) / 0.084)
				out = out:Lerp(v(side * math.max(abs(out.X), 0.336 + radius), out.Y, out.Z), weight)
			end
			add(path, out)
		end
		sweep(path, anchor, radius, phase, p.length / 180, i)
	end
end
return table.freeze(Strands)
