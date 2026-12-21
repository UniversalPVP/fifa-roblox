-- The combs are cut along the finished guides after fitting them to the head.
-- Share the skeleton and budgets of the parent haircut.
local Fibres = {}
local v, clamp, sin, cos = Vector3.new, math.clamp, math.sin, math.cos
local grades =
	{ "lowTaper", "midTaper", "highTaper", "lowFade", "midFade", "highFade", "skinFade", "burstFade", "classic" }
function Fibres.configure(style, traits, d)
	local tint = require(game:GetService("ReplicatedStorage").PleinAxe.PlayerIdentity).hairTint
	local function signed(value)
		return clamp(((value or 11) - 11) * 0.1, -1, 1)
	end
	local tune = {
		top = signed(d.hairTop),
		sides = signed(d.hairSides),
		fade = signed(d.hairFade),
		density = signed(d.hairDensity),
		curl = signed(d.hairCurl),
		line = d.hairLine or 1,
		root = tint(d.hairRoot),
		tip = tint(d.hairTip),
		streak = tint(d.hairStreak),
	}
	local key = "/salon/"
		.. table.concat({
			style,
			d.hairGrade or 1,
			tune.top,
			tune.sides,
			tune.fade,
			tune.density,
			tune.curl,
			tune.line,
			d.hairRoot or 1,
			d.hairTip or 1,
			d.hairStreak or 1,
		}, ",")
	traits.hairKey ..= key .. "/" .. traits.surfaceKey
	traits.surfaceKey ..= key
	traits.tune = tune
	local grade = grades[(d.hairGrade or 1) - 1]
	-- Keep the haircut's original hairline for neutral editor settings.
	traits.trim = {
		phase = style * 0.742 + (d.base or 0) * 0.017,
		grade = grade,
		tune = tune,
		side = 0,
		tail = 0,
		lean = 0,
		edge = Vector3.zero,
	}
	if not grade and (tune.fade ~= 0 or tune.line ~= 1 or tune.sides ~= 0) then
		traits.trim.grade = if style <= 32 and style >= 17 then "midFade" else "classic"
	end
end

-- Sculpt the excess, never translate a whole cap. A smooth ramp leaves the
-- hairline and ear contours in their original attachment plane.
function Fibres.shape(g, scale, tune)
	if not tune or (tune.top == 0 and tune.curl == 0 and tune.sides == 0 and tune.density == 0) then
		return
	end
	local warp = g.warp
	g.warp = function(x)
		local p = x / scale
		local y = p.Y
		local top = clamp((y - 0.238) * 5.25, 0, 1)
		local side = clamp((math.abs(p.X) - 0.165) * 6, 0, 1)
		local crest = top * top
		local sideBurn = side * clamp((0.21 - y) * 4, 0, 1)
		local height = math.max(-math.max(0, y - 0.418) * 0.63, tune.top * 0.078 * crest)
		local wave = tune.curl * top * (0.012 * sin(p.X * 52 + p.Z * 38) + 0.006 * cos(y * 63 + p.Z * 54))
		local growth = math.max(-0.006, 0.010 * tune.density * top + 0.022 * side * tune.sides + wave)
		local q = x
			+ v(
					growth * p.X * 2.7 + wave * 0.52,
					height + wave * 0.58 - 0.034 * sideBurn * tune.sides,
					growth * p.Z * 2.2
				)
				* scale
		return if warp then warp(q) else q
	end
end

-- Partition the atlas into the matte base, the raised combed strands
-- and the alpha cutouts. A separate seam at the nape unwraps the last
-- triangle on the same side as its neighbour instead of crossing the chart.
function Fibres.undercoat(g, prev, ring, u, phase)
	local count = #ring
	local seam = count / 2 + 1
	local uv = g.coat or {}
	g.coat = uv
	for i, id in ring do
		local fraction = (i - 1) / count
		local a = fraction * 2 * math.pi
		local turn = if i > seam then fraction - 1 else fraction
		local flow = 0.031 * cos(a + phase) + 0.015 * sin(a * 2 - phase + u * 2.4)
		uv[g.points[id].p] = Vector2.new(0.5 + 0.78 * turn + u * flow, 0.052 + 0.363 * u)
	end
	if prev then
		g:sew(prev, ring, "undercoat", function(i)
			return i == seam - 1
		end)
		g:face(prev[seam], ring[seam], prev[seam + 1], "underlap")
		g:face(prev[seam + 1], ring[seam], ring[seam + 1], "underlap")
	end
end

function Fibres.crown(g, ring, scale)
	local top = Vector3.zero
	for _, id in ring do
		top += g.points[id].p
	end
	top = top / #ring + Vector3.yAxis * (0.0014 * scale)
	local warp = g.warp
	g.warp = nil
	local center = g:point(top, g.points[ring[1]].shade)
	g.warp = warp
	g.pole = top
	for i, id in ring do
		g:face(center, ring[i % #ring + 1], id, "crown")
	end
end

-- Stretch the fibre normals along the guide, even on a spiral or plait.
function Fibres.trace(g, row, t, u, halfWidth)
	local strands = g.strands or {}
	g.strands = strands
	for i, id in row do
		local w = (i - 1) * 2 / (#row - 1) - 1
		strands[g.points[id].p] = Vector2.new(u + w * halfWidth, 0.48 + 0.465 * t)
	end
end

function Fibres.track(g, rows)
	if not g.guides then
		g.guides = {}
	end
	table.insert(g.guides, rows)
end

-- Retain the actual fitted meridians, including the artist's crop or side
-- part. Ribbon ends can then pass through the rim instead of describing
-- a second, unrelated forehead ellipse.
function Fibres.edge(g, row)
	if not g.fringe then
		g.fringe = {}
	end
	table.insert(g.fringe, row)
end

local function fringe(g, scale, random, uv, center, budget)
	local rows = g.fringe
	if not rows or #rows < 5 then
		return 0
	end
	local n = #rows[1]
	local count = math.min(math.floor(budget / 8), n * 2)
	for i = 1, count do
		local index = (i - 1 + random:NextNumber(0.08, 0.92)) * n / count
		local az = index * (math.pi * 2 / n)
		local curl = 0.56 * sin(az) + 0.25 * sin(5 * az) + random:NextNumber(-0.49, 0.49)
		local width = scale * random:NextNumber(0.008, 0.016)
		local u = random:NextInteger(2, 7) / 8
		local a, b
		local settle = random:NextNumber(0.001, 0.007)
		for k = 0, 4 do
			local q = k / 4
			local row = rows[5 - k]
			local c = index + q * curl + 0.12 * sin(az * 13 + q * 5)
			local f = math.floor(c)
			local pa, pb = g.points[row[f % n + 1]], g.points[row[(f + 1) % n + 1]]
			local p = pa.p:Lerp(pb.p, c - f)
			local normal = (p - center).Unit
			local right = v(cos(az), 0, sin(az))
			local bias = -0.006 * (1 - q) ^ 5 + 0.004 * sin(q * math.pi) + settle * q * q
			p += scale * (normal * bias - Vector3.yAxis * (q ^ 3 * (0.004 - settle)))
			local d = right * (width * (1 - 0.39 * q ^ 3))
			local l, h = g:point(p - d, pa.shade), g:point(p + d, pb.shade)
			uv[g.points[l].p], uv[g.points[h].p] =
				Vector2.new(u, 0.53 + q * 0.465), Vector2.new(u + 0.125, 0.53 + q * 0.465)
			g.points[l].hairWeight, g.points[h].hairWeight = 0, 0
			g.points[l].normal, g.points[h].normal = normal * 8, normal * 8
			if a then
				g:face(a, b, l, "comb")
				g:face(b, h, l, "comb")
			end
			a, b = l, h
		end
	end
	g.fringe = nil
	return count * 8
end

local function lay(g, scale, seed, fixed, pilot, compact, groom, roster)
	local guides = g.guides or {}
	-- Keep the direction of the guide under the highlights. A wide,
	-- randomly tilted translucent strip reads as grey speckle on dark
	-- hair and can float above the parting on short, laid-down styles.
	local laid = groom and (groom.growth == "comb" or groom.growth == "tie" or groom.category == "p")
	local standOff = if laid then 0.41 elseif groom then 0.72 else 1
	local old = g.project
	-- A single texture per material, shared by every colour and every head.
	-- Keep opaque scalp UVs safely inside the top half, even with mipmaps.
	local cache = {}
	local coat, pole, strands = g.coat, g.pole, g.strands
	g.project = function(pos, channel)
		if channel == "comb" then
			return cache[pos]
		end
		if coat and (channel == "undercoat" or channel == "underlap") then
			local a = coat[pos]
			local u = if channel == "underlap" and a.X < 0.5 then a.X + 0.78 else a.X
			return Vector2.new(u, a.Y * 0.5)
		elseif channel == "crown" and pole then
			local q = (pos - pole) / scale
			return Vector2.new(0.52 + q.X, 0.13 + q.Z * 0.5)
		end
		if strands and strands[pos] then
			return strands[pos] * 0.5
		end
		local uv = if old then old(pos, channel) else Vector2.zero
		if coat then
			return Vector2.new(clamp(uv.X, 0.025, 0.975), 0.232 + 0.245 * clamp(uv.Y, 0.015, 0.983))
		end
		return Vector2.new(uv.X, clamp(uv.Y, 0.022, 0.963) * 0.5)
	end
	if not g.fringe and #guides == 0 then
		return
	end
	g.combStart = { #g.points, #g.faces, g.lower, g.upper }
	local points = g.points
	local warp = g.warp
	g.warp = nil
	local rng = Random.new(math.floor(7919 * seed) + 271)
	local budget = math.min(4350, 19750 - #g.faces)
	local center = v(0, 0.10, 0.038) * scale
	budget -= fringe(g, scale, rng, cache, center, budget)
	local count = #guides
	if count == 0 then
		g.warp = warp
		return
	end
	local start = rng:NextInteger(1, count)
	local limit = if fixed then 1 elseif count > 90 then 3 else 6
	for layer = 1, limit do
		for i = 1, count do
			local path = guides[(start + i - 2) % count + 1]
			local steps = #path - 1
			if steps < 2 or budget < 2 * steps then
				continue
			end
			local phase = rng:NextNumber(0, 6.283)
			local tipWidth = if roster then 0.39 + 0.25 * sin(phase * 2.67) else 0
			local taperAt = 0.56 + 0.15 * cos(phase)
			local broad = layer == 1 and i % 5 ~= 0
			local col = if broad then rng:NextInteger(0, 3) else rng:NextInteger(4, 7)
			local u0 = col / 8
			local part = if broad then rng:NextNumber(-0.49, 0.49) else rng:NextNumber(-0.94, 0.94)
			local gloss = rng:NextNumber(-0.15, 0.31)
			local arcHeight = (if fixed then 0.003 elseif broad then 0.007 else 0.012) * rng:NextNumber(0.65, 1.35)
			local l0, r0, prev, tip
			for r, sample in path do
				local q = (r - 1) / steps
				local arc = sin(q * math.pi)
				local left, mid, right = points[sample[1]], points[sample[2]], points[sample[3]]
				local lateral = right.p - left.p
				local across = if lateral.Magnitude > 1e-6 then lateral.Unit else prev or Vector3.xAxis
				if prev and prev:Dot(across) < 0 then
					across = -across
				end
				prev = across
				local normal = mid.p - center
				normal = if normal.Magnitude > 1e-6 then normal.Unit else Vector3.yAxis
				if mid.normal.Magnitude > 1e-5 then
					-- The raised locks curve at the temples. Keep the specular
					-- lobe of the fibre sheet aligned with its supporting lock.
					local lockNormal = mid.normal.Unit
					if not pilot and normal:Dot(lockNormal) < 0 then
						lockNormal = -lockNormal
					end
					normal = normal:Lerp(lockNormal, if pilot then 0.79 elseif compact then 0.66 else 0.52).Unit
				end
				local s = clamp(part + 0.22 * sin(4 * q + phase) + q * 0.21 * cos(phase * 3), -1, 1)
				local loc = mid.p:Lerp(if s > 0 then right.p else left.p, math.abs(s))
				local spread = clamp(
					lateral.Magnitude / scale * (if broad then 0.45 else 0.25),
					0.006,
					if broad then 0.029 else 0.018
				)
				local wing = (tip or spread) * 0.45 + spread * 0.55
				tip = wing
				local drift = (if broad then 0.005 else 0.013) * sin(phase + q * 3.1) * q * q * standOff
				local height = arcHeight * (arc + 0.34 * q ^ 3) * (0.94 + 0.22 * sin(phase + q * 7)) * standOff
					- 0.003 * (1 - q) ^ 7
				local travel = Vector3.zero
				if r == #path and not fixed then
					local tangent = mid.p - points[path[r - 1][2]].p
					if tangent.Magnitude > 1e-6 then
						travel = tangent.Unit * scale * (if broad then 0.006 else 0.013)
					end
				end
				local pos = loc
					+ (normal * height + across * drift) * scale * (if pilot
						then 0.62
						elseif compact then 0.54
						else 0.88)
					+ travel * (if pilot then 0.56 elseif compact then 0.38 else 0.79) * standOff
				local dist = across * (scale * wing * (0.78 + arc * 0.22 - 0.18 * q ^ 4))
				if roster then
					-- The strands separate over the last bend, so a group
					-- of cards never ends in one flat, equally wide fringe.
					local tipRatio = math.max(0, (q - taperAt) / (1 - taperAt))
					dist *= 1 - tipWidth * tipRatio * tipRatio
				end
				local tone = mid.shade
				local k = gloss + 0.055 * cos(phase + q * 6) - 0.25 * (1 - q) ^ 3
				if typeof(tone) == "Color3" then
					tone = tone:Lerp(
						if k < 0 then Color3.new() else Color3.new(0.68, 0.55, 0.45),
						math.abs(k) * (if k < 0 then 1 elseif laid then 0.24 elseif groom then 0.30 else 0.39)
					)
				else
					tone = clamp(tone * (1 + k), 0.14, 1.33)
				end
				local l, h = g:point(pos - dist, tone), g:point(pos + dist, tone)
				local y = 0.525 + q * 0.45
				cache[points[l].p], cache[points[h].p] = Vector2.new(u0, y), Vector2.new(u0 + 0.125, y)
				local weight = if fixed then 0 else mid.hairWeight or q * q
				points[l].hairWeight, points[h].hairWeight = weight, weight
				-- Bias towards the underlying lock normal to prevent a flipped glint
				-- where a card turns edge-on on a curl.
				local bias = if pilot then 30 elseif compact then 24 else 17
				points[l].normal, points[h].normal = normal * bias, normal * bias
				if l0 then
					g:face(l0, l, r0, "comb")
					g:face(r0, l, h, "comb")
				end
				l0, r0 = l, h
			end
			budget -= 2 * steps
		end
		if budget < 4 then
			break
		end
	end
	g.warp = warp
	g.guides = nil
end

function Fibres.finish(g, traits, scale, style, distant)
	if not distant then
		local fit = traits and traits.fitHair
		lay(
			g,
			scale,
			(traits and traits.skinPhase) or style,
			style == 57 and traits and traits.contour and traits.contour.cut == 57,
			traits and traits.pilot267 and traits.flow and traits.flow.pilot,
			style == 13
				or (style >= 17 and style <= 32)
				or (style >= 57 and style <= 65)
				or (traits and traits.flow and traits.flow.crop),
			if fit and fit.grade and not fit.direct and not fit.pilot and not traits.pilot267 then fit else nil,
			traits and traits.sections and not traits.pilot267 and not traits.tune
		)
	end
	local t = traits and traits.tune
	if not t or not (t.root or t.tip or t.streak) then
		return
	end
	local off = traits.offset or Vector3.zero
	for _, pt in g.points do
		if typeof(pt.shade) ~= "Color3" then
			continue
		end
		local p = pt.p / scale - off
		local phi = math.atan2(p.X, 0.04 - p.Z)
		local side = clamp((p.Y - 0.1) * 3.1, 0, 1)
		local q = if pt.hairWeight then math.sqrt(pt.hairWeight) else side
		local root = clamp((0.58 - q) * 2.1, 0, 1)
		local tip = clamp((q - 0.51) * 2.1, 0, 1)
		local strand = clamp((sin(phi * 15 + p.Y * 9 + 1.4 * sin(7 * phi)) + 0.32 * cos(phi * 7) - 0.54) * 2, 0, 1)
		local pigment = pt.shade
		local light = 0.74 + 0.22 * q + 0.07 * cos(phi * 19 + p.Y * 6)
		if t.root then
			pigment = pigment:Lerp(t.root, root * 0.90)
		end
		if t.tip then
			pigment = pigment:Lerp(t.tip, tip * 0.87)
		end
		if t.streak then
			pigment = pigment:Lerp(t.streak, strand * (0.19 + q * 0.71))
		end
		pt.shade = pigment:Lerp(Color3.new(), clamp(1 - light, 0, 0.24))
	end
end
return table.freeze(Fibres)
