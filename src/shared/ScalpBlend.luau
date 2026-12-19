-- Clipper profiles in the unwarped chart of the head. Angles start
-- at the forehead. Lengths are measured before the head's own scale.
local Geometry = require(script.Parent.FootballerFaceGeometry)
local Blend = {}
local abs, sin, cos, pi = math.abs, math.sin, math.cos, math.pi
local v = Vector3.new
local function ramp(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function bell(x)
	return math.exp(-x * x)
end

-- Density at the skin and the start of the longer fibres share these
-- landmarks. A taper leaves a darker bridge behind the sideburn.
function Blend.roots(p)
	local seed = p.phase
	local grade = p.grade
	local low, span, localCut = 0.001, 0.118, false
	if grade == "lowTaper" then
		low, span, localCut = -0.017, 0.094, true
	elseif grade == "midTaper" then
		low, span, localCut = 0.003, 0.126, true
	elseif grade == "highTaper" then
		low, span, localCut = 0.028, 0.152, true
	elseif grade == "lowFade" then
		low, span = -0.028, 0.146
	elseif grade == "midFade" then
		low, span = 0.003, 0.168
	elseif grade == "skinFade" then
		low, span = 0.044, 0.159
	elseif grade == "burstFade" then
		low, span = 0.004, 0.155
	else
		low, span = -0.023, 0.084
	end
	local nape = math.clamp(p.tail, -1, 1) * 0.041
	local flank = math.clamp(p.side, -1, 1)
	local cache, count = {}, 0
	return function(a)
		local cached = cache[a]
		if cached then
			return cached[1], cached[2]
		end
		local c, s = cos(a), sin(a)
		local brow = ramp((c - 0.39) / 0.38)
		local side = bell((c - 0.355) / 0.129)
		local ear = bell((c + 0.026) / 0.302)
		local occ = ramp((-c - 0.14) / 0.725)
		local back = ramp((-c - 0.54) / 0.45)
		local temple = ramp((c - 0.12) / 0.23) * (1 - brow)
		local width = span * (1 + 0.086 * sin(3 * a + seed) - 0.098 * flank)
		local floor = low
			- 0.012 * flank
			+ 0.023 * ear
			- 0.042 * side
			- (0.116 + nape) * occ
			- 0.036 * back
			+ 0.017 * temple
		if p.temples and not p.pilot then
			local depth = if s > 0 then p.temples.X else p.temples.Y
			local dark = if s > 0 then p.bridge.X else p.bridge.Y
			floor -= (depth * 0.029 * temple + 0.011 * dark * ear) * (1 - 0.5 * occ)
			width *= 1 - 0.15 * dark * (1 - occ)
		end
		if localCut then
			local zone = math.max(side, back, temple * 0.68)
			width = 0.052 + (width - 0.052) * zone
			floor -= (0.018 + low) * (1 - zone)
		elseif grade == "burstFade" then
			local arc = bell((c + 0.026) / 0.457)
			floor += 0.041 * arc - 0.028 * occ
			width *= 0.38 + 0.66 * arc
		elseif grade == "classic" then
			floor -= 0.029 * occ
		end
		-- The occipital ridge is fuller than the nape, but stays
		-- connected to the shaded skin immediately behind the ears.
		width += 0.027 * occ
		local rim = if s > 0 then p.edge.X else p.edge.Z
		local fore = 0.197
			+ 0.035 * (p.edge.Y + (rim - p.edge.Y) * ramp(abs(s) * 1.46))
			+ 0.013 * p.lean * s
			- 0.019 * abs(s)
			+ 0.012 * bell((abs(s) - 0.54) / 0.14)
		if p.crop and not p.pilot then
			-- A forward fringe continues below the root. Keep the scalp
			-- origin high enough to leave the forehead visible between locks.
			fore -= math.clamp(0.021 - 0.015 * p.edge.Y, 0.013, 0.031)
			width *= 1 + 0.18 * ear
			floor -= 0.019 * ear
		end
		if p.pilot then
			fore = 0.207 - 0.029 * abs(s) + 0.023 * s + 0.006 * sin(7 * a - 0.8)
			floor -= 0.028 * ear + 0.016 * back + 0.013
			width += 0.019 * (1 - brow)
		end
		local jitter = 0.0034 * sin(11 * a + seed)
			+ 0.0029 * cos(19 * a - 0.4 * seed)
			+ 0.0022 * sin(39 * a + seed)
			+ 0.0015 * sin(71 * a - 1.6 * seed)
		local line =
			math.max(if grade == "classic" then -0.143 else -0.175, floor + (fore - floor) * brow + jitter)
		local fade = width + (0.045 + 0.006 * sin(8 * a + seed) - width) * brow
		if count < 144 then
			cache[a] = { line, fade }
			count += 1
		end
		return line, fade
	end
end

-- Flat, tapered tufts at the transition. No transparent material or
-- second skin. The lower hairs are shorter, sparser and less opaque
-- in appearance through colour mixing with the underlying skin.
function Blend.follicles(g, traits, scale, color, point, quota)
	local p = traits.fitHair or traits.trim
	if not p or p.category == "0" or not traits.hairRoots then
		return
	end
	local seed = p.phase
	local at = traits.hairRoots
	local skin = traits.complexion or color
	local rng = Random.new(math.floor(7721 * seed) + 91)
	local function unit()
		return rng:NextNumber()
	end
	local function vertex(pos, tone)
		if point then
			return point(pos, tone, 0.17, 0)
		end
		return g:point(pos * scale, tone)
	end
	local count = math.min(quota, math.floor((19700 - #g.faces) / 2))
	for i = 1, count do
		local az = (i + 0.82 * unit()) * 2 * pi / count
		local line, band = at(az)
		if p.category == "b" and cos(az) > 0.19 then
			-- At buzz length, a row of dark free ends reads as a dotted line.
			continue
		end
		local density = 0.16 + 0.84 * math.sqrt(unit())
		local y = line + band * density
		if p.crop and not p.pilot and cos(az) < -0.42 and y < 0.003 then
			continue
		end
		if y < -0.095 or (y < 0 and cos(az) > 0) then
			continue
		end
		local h = Geometry.skull(traits, y, az)
		local s, c = sin(az), cos(az)
		local normal = v(s, (y - 0.045) * 1.36, -c).Unit
		local side = v(c, 0, s)
		local slope = 0.44 * s - 0.19 * sin(4 * az + seed) + 0.34 * (unit() - 0.5)
		local rise = (side:Cross(normal) + side * slope).Unit
		local across = normal:Cross(rise)
		local length = math.min(0.022, band * 0.29) * (0.23 + 0.71 * density * density) * (0.58 + 0.67 * unit())
		local half = (0.00049 + 0.00078 * density) * (0.68 + 0.73 * unit())
		local foot = h + normal * (0.0017 + 0.0019 * density)
		local tip = foot + rise * length + normal * (0.0005 + 0.004 * density ^ 3)
		local shade = skin:Lerp(color, math.clamp(ramp(density * 1.18) + unit() * 0.18, 0.15, 1))
		local a = vertex(foot - across * half * 0.25, shade)
		local b = vertex(foot + across * half * 0.25, shade)
		local x = vertex(tip - across * half, shade:Lerp(color, 0.17))
		local z = vertex(tip + across * half, shade:Lerp(color, 0.14))
		g:face(a, x, b, "fiber")
		g:face(b, x, z, "fiber")
	end
end
return table.freeze(Blend)
