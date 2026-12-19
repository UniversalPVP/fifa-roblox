-- Extra strands are drawn inside the same skinned MeshPart as the parent
-- locks. Sample the finished rows, after the head fit, to retain the roots
-- and the exact tangent of every parting, braid and fringe.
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

function Fibres.track(g, rows)
	if not g.guides then
		g.guides = {}
	end
	table.insert(g.guides, rows)
end

local function lay(g, scale, seed)
	local guides = g.guides
	if not guides or #guides == 0 then
		return
	end
	local points = g.points
	local cache, old = {}, g.project
	g.project = function(pos, channel)
		return cache[pos] or (old and old(pos, channel)) or Vector2.zero
	end
	local warp = g.warp
	g.warp = nil
	local rng = Random.new(math.floor(7919 * seed) + 271)
	-- Distribute the budget around the whole head before filling a second
	-- layer. Short hair gets fewer segments, long locks keep their curvature.
	local budget = math.min(4350, 19750 - #g.faces)
	local center = v(0, 0.10, 0.038) * scale
	local limit = if #guides > 90 then 3 else 7
	for layer = 1, limit do
		for i, path in guides do
			local steps = #path - 1
			if steps < 2 or budget < 2 * steps then
				continue
			end
			budget -= 2 * steps
			local phase = rng:NextNumber(0, 6.283)
			local part = rng:NextNumber(-0.87, 0.87)
			local base = 0.10 + 0.77 * ((0.618 * i + layer * 0.13) % 1)
			local width = scale * rng:NextNumber(0.00072, 0.00176)
			local gloss = rng:NextNumber(-0.32, 0.39)
			local loose = (i + layer * 3) % 7 == 0
			local a, b
			for r, sample in path do
				local q = (r - 1) / steps
				local arc = sin(q * math.pi)
				local weight = q * q
				local left, mid, right = points[sample[1]], points[sample[2]], points[sample[3]]
				local lateral = right.p - left.p
				local across = if lateral.Magnitude > 1e-6 then lateral.Unit else Vector3.xAxis
				local normal = mid.p - center
				normal = if normal.Magnitude > 1e-6 then normal.Unit else Vector3.yAxis
				local s = clamp(part + 0.18 * sin(5 * q + phase) + q * 0.21 * cos(phase * 3), -1, 1)
				local loc = mid.p:Lerp(if s > 0 then right.p else left.p, math.abs(s))
				local opening = (if loose then 0.013 else 0.0045)
				local extension = (0.004 + opening) * sin(phase + q * 4.3) * weight
				local lift = arc * (opening * (0.83 + 0.23 * sin(phase + q * 9))) - 0.003 * (1 - q) ^ 7
				local pos = loc + (normal * lift + across * extension) * scale
				local dist = across * (width * (1 - 0.96 * q ^ 3) * (0.55 + arc * 0.54))
				local tone = mid.shade
				local k = gloss + 0.074 * cos(phase + q * 6) - 0.19 * (1 - q) ^ 3
				if typeof(tone) == "Color3" then
					tone = tone:Lerp(
						if k < 0 then Color3.new() else Color3.new(0.69, 0.55, 0.43),
						math.abs(k) * (if k < 0 then 1 else 0.35)
					)
				else
					tone = clamp(tone * (1 + k), 0.14, 1.33)
				end
				local l = g:point(pos - dist, tone)
				local h = g:point(pos + dist, tone)
				cache[points[l].p] = Vector2.new(base, 0.14 + 0.82 * q)
				cache[points[h].p] = Vector2.new(base + 0.002, 0.14 + 0.82 * q)
				points[l].hairWeight, points[h].hairWeight = weight, weight
				points[l].normal, points[h].normal = normal, normal
				if a then
					g:face(a, l, b, "fiber")
					g:face(b, l, h, "fiber")
				end
				a, b = l, h
			end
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
		lay(g, scale, (traits and traits.skinPhase) or style)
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
