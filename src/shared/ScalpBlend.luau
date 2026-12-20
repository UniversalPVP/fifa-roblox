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

-- A swept crop has two distinct contours. The lowest clipped hair follows
-- the ear and dips well below the occiput. The top of the fade rises at the
-- parietal ridge. Interpolating *both* avoids a flat dark ledge at the back.
local function cropRoots(a, seed)
	local c, s = cos(a), sin(a)
	local fore = ramp((c - 0.34 - 0.018 * s) / 0.396)
	local temple = bell((c - 0.58) / 0.211)
	local sideburn = bell((c - 0.275) / 0.135)
	local ear = bell((c + 0.032) / 0.245)
	local back = ramp((-c + 0.021) / 0.92)
	local fine = 0.003 * sin(18 * a + seed + sin(9 * a)) + 0.0019 * cos(37 * a + seed) + 0.0011 * sin(73 * a)
	local part = s + 0.063
	-- The forehead pigment is interpolated between the .110, .150 and
	-- .197 skull rings. Fine variations here would bleed into triangles
	-- below the hairline, so the short forelocks carry them instead.
	local brow = 0.142 - 0.004 * s + 0.006 * bell((abs(part) - 0.622) / 0.22)
	local nape = -0.164 + 0.023 * bell((abs(part) - 0.46) / 0.17) - 0.015 * bell(part / 0.27)
	local floor = -0.073 + 0.032 * ear + 0.098 * temple - 0.011 * sideburn
	floor += back * (nape - floor) + 0.006 * sin(6 * a + seed)
	local ridge = 0.147
		+ 0.010 * ear
		- 0.008 * sideburn
		- 0.071 * back
		+ 0.013 * sin(5 * a + 0.77)
		+ 0.007 * sin(8 * a + seed)
	local line = floor + fore * (brow - floor) + fine * (1 - fore)
	local width = (ridge - floor) * (1 - fore) + fore * 0.052
	return line, width
end

-- Density at the skin and the start of the longer fibres share these
-- landmarks. A taper leaves a darker bridge behind the sideburn.
function Blend.roots(p)
	local seed = p.phase
	local grade = p.grade
	local tune = p.tune
	local lineType = if tune then tune.line or 1 else 1
	local fadeHeight = if tune then tune.fade or 0 else 0
	local sides = if tune then tune.sides or 0 else 0
	local weight = if tune then tune.density or 0 else 0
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
	elseif grade == "highFade" then
		low, span = 0.035, 0.172
	elseif grade == "skinFade" then
		low, span = 0.068, 0.137
	elseif grade == "burstFade" then
		low, span = 0.004, 0.155
	else
		low, span = -0.023, 0.084
	end
	local nape = math.clamp(p.tail, -1, 1) * 0.041
	local fibre = p.fibre
	local forehead = p.forehead
	local flank = math.clamp(p.side + 0.72 * sides, -1, 1)
	local cache, count = {}, 0
	return function(a)
		local cached = cache[a]
		if cached then
			return cached[1], cached[2]
		end
		if p.pilot then
			local line, width = cropRoots(a, seed)
			if count < 144 then
				cache[a] = { line, width }
				count += 1
			end
			return line, width
		end
		local c, s = cos(a), sin(a)
		local brow = ramp((c - (if lineType == 4 then 0.28 else 0.34)) / (if lineType == 2 then 0.29 else 0.395))
		local side = bell((c - 0.29) / 0.169)
		local ear = bell((c - 0.012) / 0.252)
		local occ = ramp((-c - 0.14) / 0.725)
		local back = ramp((-c - 0.54) / 0.45)
		local temple = ramp((c - 0.12) / 0.23) * (1 - brow)
		local width = span * (1 + 0.071 * sin(3 * a + seed) - 0.098 * flank)
		local floor = low
			- 0.012 * flank
			+ 0.023 * ear
			- 0.038 * side
			- (0.116 + nape) * occ
			- 0.036 * back
			+ 0.017 * temple
		if p.temples then
			local depth = if s > 0 then p.temples.X else p.temples.Y
			local dark = if s > 0 then p.bridge.X else p.bridge.Y
			floor -= (depth * 0.029 * temple + 0.011 * dark * ear) * (1 - 0.5 * occ)
			width *= 1 - 0.15 * dark * (1 - occ)
		end
		if localCut then
			-- A local taper preserves the bridge over the ear. The high
			-- setting reaches further round the temple and up the nape.
			local zone = math.max(side, back, temple * 0.75)
			width = 0.052 + (width - 0.052) * zone
			floor -= (0.018 + low) * (1 - zone)
		elseif grade == "burstFade" then
			local arc = bell((c + 0.075) / 0.432)
			floor += 0.056 * arc - 0.032 * occ
			width *= 0.35 + 0.72 * arc
		elseif grade == "classic" then
			floor -= 0.029 * occ
		end
		-- Ears and nape have different growth patterns. Keep the centre
		-- slightly lower, flanked by two soft recesses under the occiput.
		local centre = s + 0.046 * sin(seed)
		local hollow = bell((abs(centre) - 0.41) / 0.18)
		local swirl = 0.009 * sin(7 * a + seed) + 0.005 * sin(13 * a - seed)
		floor += back * (0.018 * hollow - 0.011 * bell(centre / 0.24) + swirl) + fadeHeight * (0.037 + 0.018 * occ) - sides * 0.023
		width *= 1 - 0.12 * sides - 0.065 * weight
		-- The occipital ridge is fuller than the nape, but stays
		-- connected to the shaded skin immediately behind the ears.
		width += 0.027 * occ
		local rim = if s > 0 then p.edge.X else p.edge.Z
		local part = s + 0.043 * sin(seed)
		local fore = 0.197
			+ 0.035 * (p.edge.Y + (rim - p.edge.Y) * ramp(abs(s) * 1.46))
			+ 0.013 * p.lean * s
			- 0.019 * abs(s)
			+ 0.017 * bell((abs(part) - 0.61) / 0.17)
			- 0.007 * bell(part / 0.21)
		if p.growth == "coil" or p.growth == "shave" then
			-- A natural short growth follows the round of the forehead.
			-- A guard length alone used to force a level clipper line here.
			local shave = p.growth == "shave"
			local bias = p.edge.Y + (rim - p.edge.Y) * ramp(abs(s) / 0.88)
			fore = (if shave then 0.234 else 0.247)
				+ 0.042 * bias
				- (if shave then 0.091 else 0.111) * s * s
				+ 0.004 * sin(7 * a + seed)
			width += if shave then 0.074 + 0.067 * occ else 0.019 * (1 - 0.4 * occ)
		elseif p.growth == "tie" or p.growth == "comb" then
			local tied = p.growth == "tie"
			local seam = s + p.part * 3.8
			local arc = p.edge.Y + (rim - p.edge.Y) * abs(s)
			fore = (if tied then 0.207 else 0.185)
				+ 0.035 * arc
				- (if tied then 0.087 else 0.025) * s * s
				+ 0.009 * bell(seam / 0.11)
				- 0.004 * cos(7 * a + seed)
			if tied then
				-- Keep the dark bridge all the way behind the ear.
				floor -= 0.018 * side
				width *= 0.69
			elseif p.rollLift then
				fore += p.rollLift * (0.93 - 1.65 * s * s)
			end
		elseif p.clip then
			-- A close line-up follows the hairline, with a much straighter
			-- front than the swept cuts and recession confined to each corner.
			fore = 0.187
				+ 0.042 * p.edge.Y
				+ 0.006 * s * p.lean
				+ 0.043 * (rim - p.edge.Y) * ramp((abs(s) - 0.37) / 0.39)
		end
		if p.crop then
			-- A forward fringe continues below the root. Keep the scalp
			-- origin high enough to leave the forehead visible between locks.
			fore -= math.clamp(0.021 - 0.015 * p.edge.Y, 0.013, 0.031)
			width *= 1 + 0.18 * ear
			floor -= 0.019 * ear
		end
		if lineType == 2 then
			fore = 0.198 + 0.006 * p.edge.Y + 0.004 * s - 0.006 * s * s
		elseif lineType == 3 then
			fore += 0.012 - 0.048 * bell(part / 0.205)
		elseif lineType == 4 then
			fore += 0.045 * bell((abs(part) - 0.62) / 0.225) + 0.006
		elseif lineType == 5 then
			fore = 0.214 + 0.011 * p.edge.Y - 0.072 * part * part
		end
		-- When the pinna cuts into the fade, shorten the exposed stubble
		-- instead of pushing the whole mass of hair up by the same amount.
		-- The fine sideburn can reach lower than the longer hair behind it.
		local clearance = math.max(0, -0.084 + 0.119 * ear - 0.144 * occ - floor)
		floor += clearance
		local bridge = if grade == "burstFade" then 0 else ramp((width - 0.056) / 0.073)
		width += bridge * (0.029 * side - 0.023 * ear - 0.80 * clearance)
		local jitter = 0.0034 * sin(11 * a + seed)
			+ 0.0029 * cos(19 * a - 0.4 * seed)
			+ 0.0022 * sin(39 * a + seed)
			+ 0.0015 * sin(71 * a - 1.6 * seed)
		local edgeNoise = if lineType == 2 then 1 - 0.74 * brow else 1
		if fibre then
			-- The face mesh, sideburns and longer strands sample this same
			-- boundary. Broaden a graded temple around its midpoint rather
			-- than pushing the bottom into the ear or raising the hairline.
			local delta = width * fibre.Z * (0.13 * ear + 0.19 * temple)
			width += delta
			floor -= delta * 0.45
			local outer = if s > 0 then forehead.X else forehead.Z
			local arc = forehead.Y + (outer - forehead.Y) * ramp(abs(s) / 0.74)
			fore += 0.016 * arc * (if lineType == 2 then 0.4 else 1)
			edgeNoise *= 1 + 0.39 * fibre.X
		end
		local line = math.clamp(floor + (fore - floor) * brow + jitter * edgeNoise, -0.191, 0.291)
		local frontWidth = if lineType == 2 then 0.032 else 0.043 + 0.005 * sin(8 * a + seed)
		if p.growth == "shave" then
			frontWidth += 0.039
		end
		local fade = math.clamp(width + (frontWidth - width) * brow, 0.024, 0.358 - line)
		if count < 144 then
			cache[a] = { line, fade }
			count += 1
		end
		return line, fade
	end
end

-- Invert the nonuniform sampling of the face meridians. Interpolate on
-- the same diagonal used by Garment:sew, including across the seam.
local meridians = {}
local function anchor(shell, y, a)
	local lo, hi = 1, #shell
	while hi - lo > 1 do
		local mid = math.floor((lo + hi) / 2)
		if shell[mid][0] <= y then
			lo = mid
		else
			hi = mid
		end
	end
	local lower, upper = shell[lo], shell[hi]
	local cols = #lower
	local angles = meridians[cols]
	if not angles then
		angles = table.create(cols + 1)
		for i = 1, cols + 1 do
			local theta = (i - 1) * 2 * pi / cols
			angles[i] = theta - 0.61 * sin(theta)
		end
		meridians[cols] = angles
	end
	lo, hi = 1, cols + 1
	while hi - lo > 1 do
		local mid = math.floor((lo + hi) / 2)
		if angles[mid] <= a then
			lo = mid
		else
			hi = mid
		end
	end
	local u = (a - angles[lo]) / (angles[hi] - angles[lo])
	local t = (y - lower[0]) / (upper[0] - lower[0])
	local nextCol = lo % cols + 1
	local pos, right, up
	if u + t <= 1 then
		right, up = lower[nextCol] - lower[lo], upper[lo] - lower[lo]
		pos = lower[lo] + right * u + up * t
	else
		right, up = upper[nextCol] - upper[lo], upper[nextCol] - lower[nextCol]
		pos = upper[nextCol] + right * (u - 1) + up * (t - 1)
	end
	return pos, up:Cross(right).Unit, right.Unit
end

-- Short overlapping brush strokes grow out of the triangulated skin.
-- Their bases follow its exact deformation around the ear and neck. A
-- tapered opaque core supports the fine clipped hairs of the alpha card.
function Blend.cropBorder(g, traits, color, point, track, count)
	local shell = traits.scalpShell
	if not shell or not traits.hairRoots then
		return
	end
	local fit = traits.fitHair or traits.trim
	if not fit then
		return
	end
	local rng = Random.new(math.floor(3571 * fit.phase) + 197)
	local skin = traits.complexion or color
	count = count or 142
	local comb = fit.comb or (if fit.mirror then -0.5 else 0.5)
	local buzz = fit.category == "b"
	local curl = fit.category == "2" or fit.category == "3" or fit.category == "4"
	local recede = fit.category == "7" or fit.category == "9" or fit.category == "m"
	for i = 1, count do
		local az = (i - rng:NextNumber(0.08, 0.92)) * 2 * pi / count
		local line, band = traits.hairRoots(az)
		local s, c = sin(az), cos(az)
		local front = ramp((c - 0.33) / 0.42)
		local patch = math.noise(6 * s, 6 * c, 2.43)
		local root = rng:NextNumber(0.709, 0.949) + 0.055 * patch
		local reach = rng:NextNumber(0.092, 0.179) + 0.29 * front
		if not fit.pilot then
			if buzz then
				reach *= 0.41
			elseif curl then
				reach *= 0.72
			end
			if recede then
				-- Swept-back temple hairs grow up into the part, not down
				-- over the forehead as on the forward crop.
				root -= 0.33 * front
				reach *= 1 - 1.81 * front
			end
			if line + band * root < shell[1][0] or line + band * root > shell[#shell][0] then
				continue
			end
		end
		local extent = band * reach
		local slope = -0.61 * s * (1 - front) + 0.77 * front + 0.43 * patch
		if not fit.pilot then
			slope = -0.60 * s * (1 - front) + comb * front + 0.43 * patch
		end
		local sweep = extent * (slope + rng:NextNumber(-0.31, 0.31)) / 0.32
		local width = rng:NextNumber(0.0017, 0.0031) * (1 - 0.15 * front)
		local u0 = rng:NextNumber(0.075, 0.925)
		local rows = table.create(5)
		for j = 0, 4 do
			local q = j * 0.25
			local arc = sin(q * pi)
			local a = (az + sweep * (q + 0.19 * arc)) % (2 * pi)
			local d = root - q * reach
			local y = line + band * d
			if not fit.pilot then
				y = math.clamp(y, shell[1][0], shell[#shell][0])
			end
			local p, normal, side = anchor(shell, y, a)
			local across = (side * -1 - side:Cross(normal) * slope).Unit
			local h = p + normal * (0.00125 * arc + 0.00063 * q - 0.00049 * (1 - q) ^ 4)
			local size = width * (0.72 + 0.28 * arc - 0.63 * q ^ 3)
			local cover = 0.18 + 0.73 * ramp((d - 0.027) / 0.83) + 0.048 * patch - 0.06 * q
			local row = table.create(3)
			for k = -1, 1 do
				local ink = skin:Lerp(color, math.clamp(cover - 0.058 * k * k, 0.04, 0.99))
				local id = point(h + across * (k * size), ink, u0 + 0.008 * k, 0.22 * q, 0)
				g.points[id].normal = normal * 24
				row[k + 2] = id
				if j > 0 and k > -1 then
					local prior = rows[j]
					g:face(prior[k + 1], row[k + 1], prior[k + 2], "fiber")
					g:face(prior[k + 2], row[k + 1], id, "fiber")
				end
			end
			rows[j + 1] = row
		end
		track(g, rows)
	end
end

-- Border strokes are drawn before the individual stubble. The fixed
-- reservation leaves room for a set of fine cards on the heaviest braids.
local function edgeStrokes(g, traits, scale, color, point, fit)
	if not traits.scalpShell or (fit.pilot and traits.flow) then
		return
	end
	local count = math.min(142, math.floor((16900 - #g.faces) / 16))
	if count < 10 then
		return
	end
	local function place(x, ink)
		local id = g:point(x * scale, ink)
		g.points[id].hairWeight = 0
		return id
	end
	local function track(_, rows)
		for _, row in rows do
			for _, id in row do
				g.points[id].hairWeight = 0
			end
		end
		if fit.category ~= "b" then
			if not g.guides then
				g.guides = {}
			end
			table.insert(g.guides, rows)
		end
	end
	Blend.cropBorder(g, traits, color, point or place, track, count)
end

-- A small curved clump with both ends returning to the head. Its base and
-- normal come from the same triangles that receive the clipped pigment.
local function coil(g, scale, h, normal, direction, size, pigment, phase)
	local lateral = normal:Cross(direction)
	local side = if sin(phase) < 0 then -1 else 1
	local arc = 2.4 + 0.9 * cos(phase)
	local l, r
	for j = 0, 4 do
		local t = j / 4
		local lift = sin(pi * t)
		local sweep = side * arc * t
		local span = (lateral * cos(sweep) - direction * sin(sweep)) * size * (0.046 + 0.13 * lift)
		local pos = h
			+ (
					direction * (0.49 * sin(sweep) * side)
					+ lateral * (0.49 * (1 - cos(sweep)) * side)
					+ normal * (lift * 0.35 - 0.066)
				)
				* size
		local ink = pigment:Lerp(Color3.fromRGB(66, 59, 52), lift * (0.07 + 0.045 * cos(phase + 2 * t)))
		local a = g:point((pos - span) * scale, ink)
		local b = g:point((pos + span) * scale, ink)
		if l then
			g:face(l, a, r, "fiber")
			g:face(r, a, b, "fiber")
		end
		g.points[a].normal, g.points[b].normal = normal * 12, normal * 12
		g.points[a].hairWeight, g.points[b].hairWeight = 0, 0
		l, r = a, b
	end
end

-- One triangle per tapered hair. The base penetrates the skin slightly,
-- and the free end is a single vertex. No separate parts or alpha sheets.
-- A shaved or clippered head uses the pigment already painted on the skin.
-- Sparse tips, rooted on the triangles of that same head, take the place
-- of the solid cap. A bare dome must never receive a combed fibre atlas.
function Blend.stubble(g, traits, scale, color, distant)
	local p = traits.fitHair
	local shaved = p.category == "0"
	local cropped = p.growth == "coil"
	local sparse = p.growth == "shave"
	local shell = if distant then nil else traits.scalpShell
	local seed = p.phase
	local rng = Random.new(1087 + math.floor(seed * 649))
	local warp = g.warp
	if shell then
		if (cropped or sparse) and shell[#shell][0] == 0.39 then
			-- The shared skin cache stops below the apex, which is hidden
			-- under ordinary locks. Reproduce the final two skull rings just
			-- for stubble, without mutating that cache or cloning the head.
			local cols = #shell[#shell]
			shell = table.clone(shell)
			for _, y in { 0.402, 0.410 } do
				local row = table.create(cols)
				row[0] = y
				for j = 1, cols do
					local a = (j - 1) * 2 * pi / cols
					local h = Geometry.skull(traits, y, a - 0.61 * sin(a))
					row[j] = if warp then warp(h * scale) / scale else h
				end
				table.insert(shell, row)
			end
		end
		g.warp = nil
	end
	local skin = traits.complexion
	local total = if distant
		then 144
		elseif shaved then 860
		elseif cropped then 5400
		elseif sparse then 7100
		else 6810
	local lo = if shell then shell[1][0] else 0.058
	local hi = if shell then shell[#shell][0] else 0.385
	for i = 1, total do
		local a = (i * 2.39996323 + rng:NextNumber(-0.12, 0.12)) % (2 * pi)
		local line, band = traits.hairRoots(a)
		local top = if shaved then 0.164 - 0.044 * cos(a) else hi
		local base = math.max(lo, line)
		if top <= base or (shaved and cos(a) > 0.36) then
			continue
		end
		local q = rng:NextNumber()
		if sparse then
			-- A shaved head should not have a dark band behind the ears.
			-- Move the extra fibres used for the fade onto the crown.
			if i % 3 == 0 then
				q = 0.57 + 0.43 * q
			end
		elseif not shaved and i % 4 == 0 then
			q *= math.min(1, 1.22 * band / math.max(0.01, top - base))
		end
		local y = base + (top - base) * q
		local fade = ramp((y - line) / band)
		if shaved then
			fade *= ramp((top - y) / 0.072) * ramp((0.36 - cos(a)) / 0.42)
		end
		if fade < 0.055 then
			continue
		end
		local h, normal, side
		if shell then
			h, normal, side = anchor(shell, y, a)
		else
			h = Geometry.skull(traits, y, a)
			normal = v(sin(a), (y - 0.045) * 2.1, -cos(a)).Unit
			side = v(cos(a), 0, sin(a))
		end
		local sweep = 0.48 * sin(a + seed) - 0.28 * cos(4 * a) + rng:NextNumber(-0.42, 0.42)
		local tangent = (normal:Cross(side) + side * sweep).Unit
		local width = if shaved then 0.00094 else rng:NextNumber(0.0011, 0.00225)
		local span = normal:Cross(tangent) * width
		local size = if shaved then 0.0026 else (0.0044 + 0.0058 * fade) * rng:NextNumber(0.69, 1.3)
		local pigment = (p.density or 0.94) * math.clamp(fade * 1.06, 0, 1)
		if p.clip then
			-- The guard length affects only the dense crown. The taper
			-- remains flush to the skin, on the very same skull vertices.
			local patch = sin(88 * h.X + 4 * sin(18 * h.Z)) * cos(95 * h.Z + seed)
			local cap = fade * ramp((y - 0.087) / 0.139)
			size *= 1 + cap * (p.clip * (1 + 0.23 * patch) - 1)
			span *= 1 + 0.36 * cap * (p.clip - 1)
			pigment *= 1 + 0.083 * cap * patch
		end
		if sparse then
			-- Let a low density control scalp coverage, not the darkness of
			-- every individual hair. Short dark tips remain on exposed skin.
			local cap = ramp((y - 0.009) / 0.26)
			size *= 0.54 + 0.85 * cap
			span *= 0.69 + 1.48 * cap
			pigment = fade * (0.54 + 0.46 * cap) * rng:NextNumber(0.82, 1)
		elseif cropped then
			if not distant and i % 3 == 1 and fade > 0.21 then
				local radius = (0.42 + 0.40 * ramp((y - 0.058) / 0.27)) * size
				local tone = skin:Lerp(color, math.min(1, fade * 1.22))
				if p.lights then
					tone = tone:Lerp(p.lights, ramp((y - 0.157) / 0.21) * (0.74 + 0.25 * sin(i * 3.79)))
				end
				coil(g, scale, h, normal, tangent, radius, tone, seed + i * 4.13)
				continue
			end
			size *= 0.63
			span *= 1.31
		end
		if p.waves then
			-- Vary root length and value along arcs on the same skin, without
			-- adding a dark rim at the boundary of a second scalp surface.
			local crest = (
				0.5 + 0.5 * cos(122 * (h - v(-0.028, 0.417, 0.093)).Magnitude + 0.63 * sin(5 * a + seed))
			) ^ 2
			size *= 0.91 + 0.47 * crest * fade
			pigment *= 1 - 0.17 * crest
		end
		local shade = skin:Lerp(
			color,
			if shaved then 0.27 * fade else math.clamp(pigment + rng:NextNumber(-0.06, 0.1), 0, 1)
		)
		if cropped and p.lights then
			shade = shade:Lerp(p.lights, ramp((y - 0.141) / 0.215) * fade * (0.55 + 0.40 * sin(i * 2.84)))
		end
		local foot = h - normal * (if shell then 0.00018 else 0.0024)
		local tip = h + tangent * size + normal * (0.00058 + 0.34 * size)
		local l, r = g:point((foot - span) * scale, shade), g:point((foot + span) * scale, shade)
		local n = g:point(tip * scale, shade)
		g:face(l, n, r, "fiber")
		for _, j in { l, n, r } do
			g.points[j].normal = normal
			g.points[j].hairWeight = 0
		end
	end
	g.warp = warp
end

function Blend.follicles(g, traits, scale, color, point, quota)
	local p = traits.fitHair or traits.trim
	if not p or p.category == "0" or not traits.hairRoots then
		return
	end
	local seed = p.phase
	local at = traits.hairRoots
	local skin = traits.complexion or color
	local shell = traits.scalpShell
	local warp = g.warp
	if shell then
		-- These positions have already passed through the facial warp.
		g.warp = nil
		if not p.crop then
			edgeStrokes(g, traits, scale, color, point, p)
		end
	end
	local weight = if p.tune then p.tune.density or 0 else 0
	local trim = if p.tune then p.tune.sides or 0 else 0
	local buzz = p.category == "b"
	local comb = p.comb or (if p.mirror then -0.45 else 0.45)
	local grain = p.fibre
	if grain and not p.comb then
		comb += 0.47 * grain.Y
	end
	local fringe = p.crop or p.category == "f" or p.kind == 2 or p.kind == 5
	local rng = Random.new(math.floor(7721 * seed) + 91)
	local function unit()
		return rng:NextNumber()
	end
	local function vertex(pos, tone, u, t)
		if point then
			return point(pos, tone, u, t)
		end
		return g:point(pos * scale, tone)
	end
	-- Three vertices instead of four leave room for more separate hairs.
	local limit = if p.pilot then 19700 elseif buzz then 18300 else 17950
	local count = math.min(limit - #g.faces, math.floor(quota * (1.14 + 0.19 * weight)))
	for i = 1, count do
		local az = ((i - 1 + unit()) * 2 * pi / count + 0.0022 * sin(i * 1.31 + seed)) % (2 * pi)
		local line, band = at(az)
		local s, c = sin(az), cos(az)
		local front = ramp((c - 0.32) / 0.39)
		local patch = math.noise(6 * s + seed, 6 * c, seed * 0.74)
		-- Concentrate longer points along the strip where the cap breaks
		-- through the skin. Neighbouring tips fan out from a common sweep.
		-- Shorter, finer stubble remains between that strip and the ear.
		local tuft = sin(37 * az + seed + 1.4 * sin(11 * az)) + 0.46 * cos(61 * az - seed)
		local overlap = unit()
			< (
				if p.pilot
					then 0.30 + 0.16 * front
					elseif buzz then 0.28
					elseif shell then 0.33 + 0.19 * front
					else 0.54 + 0.22 * front
			)
		local density = if overlap
			then 0.64 + 0.26 * unit() + 0.057 * tuft - 0.08 * patch
			else 0.10 + 0.67 * math.sqrt(unit()) - 0.087 * patch
		local y = line + band * density
		if overlap and p.crop and not p.pilot then
			-- The cropped undercoat starts inside the skull. Follow its
			-- rise to the exposed surface, leaving some shorter roots below.
			y += (0.014 + 0.016 * front) * unit()
		end
		if shell and (y < shell[1][0] or y > shell[#shell][0]) then
			continue
		end
		-- An edit may reuse a cached head. The analytic surface still
		-- matches above the jaw seam, lower down retain its painted fade.
		if not shell and y < 0.055 then
			continue
		end
		local h, normal, side
		if shell then
			h, normal, side = anchor(shell, y, az)
		else
			h = Geometry.skull(traits, y, az)
			normal = v(s, (y - 0.045) * 1.36, -c).Unit
			side = v(c, 0, s)
		end
		local sweep = if p.pilot then -0.61 * s + 0.33 * patch else 0.47 * s - 0.29 * sin(4 * az + seed)
		local slope = sweep + (comb - sweep) * front + 0.18 * tuft + 0.49 * (unit() - 0.5)
		local upward = not fringe and not buzz and unit() < 0.84 * front
		local rise = (side:Cross(normal) * (if upward then 1 else -1) + side * slope).Unit
		local across = normal:Cross(rise)
		local growth = if buzz then 0.42 else 1 + 0.23 * trim * (1 - front)
		local length = if overlap then 0.009 + 0.007 * unit() + 0.002 * tuft else 0.002 + 0.014 * density ^ 2
		if grain then
			length *= 1 + 0.24 * grain.X * tuft + 0.11 * grain.Z * (1 - front)
		end
		length = math.min(length * growth, 0.006 + 0.85 * band * density)
		local half = (if overlap then 0.00094 else 0.00029 + 0.00059 * density) * (0.61 + 0.65 * unit())
		if shell or p.pilot then
			-- Keep the low stubble close enough that its tips disappear
			-- into the skin tone as the fade approaches the ear and neck.
			length *= 0.54 + 0.52 * density + 0.26 * front
			half *= 0.89 + 0.18 * density
		end
		local foot = h - normal * (if shell then 0.00023 else 0.0023)
		local tip = h + rise * length + normal * (0.00073 + length * (0.11 + 0.12 * unit()))
		local cover = ramp(density * 1.19) + 0.061 * (unit() + patch + weight)
		local shade = skin:Lerp(color, math.clamp(cover, 0.06, 1))
		local u = 0.09 + 0.82 * unit()
		local a = vertex(foot - across * half, shade, u - 0.0009, 0)
		local b = vertex(foot + across * half, shade, u + 0.0009, 0)
		local tipColor = if overlap
			then shade:Lerp(skin, 0.094 + 0.18 * unit())
			else shade:Lerp(color, 0.076 + 0.13 * density)
		local x = vertex(tip, tipColor, u, 0.016 + 0.025 * density)
		g:face(a, x, b, "fiber")
		-- A hair follows the illumination of its skin even when pointing down.
		for _, idx in { a, x, b } do
			g.points[idx].normal = normal
			g.points[idx].hairWeight = 0
		end
	end
	g.warp = warp
	traits.scalpShell = nil
end
return table.freeze(Blend)
