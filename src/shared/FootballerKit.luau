local Pose = require(script.Parent.AthletePose)
local Tailor = require(script.Parent.GarmentMesh)
local Print = require(script.Parent.ShirtPrint)
local Kit = {}
-- Unprinted knits use vertex ribbing. The stock Fabric map stretches on uncharted cuffs.
local skin, cloth = Enum.Material.SmoothPlastic, Enum.Material.Plastic
local ink = Color3.fromRGB(19, 31, 42)
local chalk = Color3.fromRGB(240, 245, 236)
local v = Vector3.new
-- Match the material by construction. MeshPart.Color quantizes the source colour.
local function fitSkin(actor, ...)
	local part = Tailor.fit(...)
	if actor.finishSkin then
		actor.finishSkin(part)
	end
end
local function signed(x, e)
	return math.sign(x) * math.abs(x) ^ e
end

local function sleeveLength(index)
	return if index == 3 then 1.43 elseif index == 2 then 0.80 else 1.01
end

local function shortExtension(index)
	return if index == 2 then -0.088 elseif index == 3 then 0.092 else 0
end

-- Retire hidden limb volume behind a cuff, in the limb's own frame.
-- Outside the seam the original elbow, knee and muscle contours remain intact.
local function inset(distance, opening)
	local u = math.clamp((opening + 0.073 - distance) / 0.12, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Front/back widths, hem ease, waist folds and a dropped front neckline.
local body = {
	{ -0.626, 0.398, 0.262 },
	{ -0.612, 0.414, 0.274 },
	{ -0.588, 0.409, 0.265 },
	{ -0.533, 0.394, 0.247 },
	{ -0.492, 0.407, 0.255 },
	{ -0.455, 0.391, 0.235 },
	{ -0.388, 0.392, 0.244 },
	{ -0.318, 0.377, 0.226 },
	{ -0.19, 0.371, 0.221 },
	{ -0.053, 0.362, 0.219 },
	{ 0.046, 0.374, 0.221 },
	{ 0.157, 0.388, 0.233 },
	{ 0.252, 0.418, 0.248 },
	{ 0.341, 0.433, 0.245 },
	{ 0.436, 0.442, 0.228 },
	{ 0.516, 0.429, 0.2 },
	{ 0.558, 0.396, 0.177 },
	{ 0.589, 0.287, 0.161 },
	{ 0.612, 0.195, 0.151 },
	{ 0.615, 0.185, 0.150 },
	{ 0.631, 0.153, 0.137 },
	{ 0.634, 0.144, 0.128 },
}
local function cut(row, a, i, style, fit)
	local x, z = math.sin(a), -math.cos(a)
	-- Cloth gathers diagonally towards the hip, with tension from the opposite shoulder.
	local length = row[1]
	local waist = math.exp(-((length + 0.33) / 0.29) ^ 2)
	local fullness = if fit == 3 then 1.20 elseif fit == 2 then 0.69 else 1
	local fold = (0.62 * math.sin(7 * a + length * 10) + 0.37 * math.cos(11 * a - length * 8)) * fullness
	local slack = (if i < 8 then 0.008 elseif i < 12 then 0.006 elseif i < 18 then 0.004 else 0.001) * fold
		+ 0.007 * math.sin(5 * a + row[1] * 21) * math.abs(x) ^ 2 * math.exp(-((row[1] + 0.24) / 0.28) ^ 2)
	slack += waist * (fullness - 1) * 0.041 + fullness * math.abs(z) ^ 2 * waist * (0.010 * math.sin(
		31 * length + x * 4
	) + 0.006 * math.sin(48 * length - x * 7))
	-- Spread the front drop down the sternum. Compressing a V into
	-- rows 17..19 used to invert the last two bands across the print.
	local drop = math.clamp((i - 13) / 6, 0, 1) * math.max(0, -z) ^ 4
	local y = row[1]
		- (if style == 2 then 0.107 * (1 - 0.83 * math.abs(x)) elseif style == 3 then 0.046 else 0.067) * drop
	if i >= 19 and style == 3 then
		y += 0.011 * (i - 19)
	end
	if i < 8 then
		y += math.sin(4 * a + i * 0.55) * 0.017 + 0.012 * math.sin(2 * a - 0.7)
	end
	local front = math.max(-z, 0)
	local depth = (row[3] + slack) * signed(z, 0.82) - 0.009 * front
	-- Keep the trim proud of both the sternum and the front neck at the V.
	if i >= 16 then
		depth -= (if style == 2 then 0.042 else 0.026) * math.min(1, (i - 15) / 4) * front ^ 2
	end
	if i >= 13 and i <= 17 then
		depth -= 0.007 * front * math.sin(4 * a) ^ 2
	end
	-- The lower ribs turn in at the waist. Two separate chest planes meet
	-- over the sternum, and shoulder blades project behind the arm sockets.
	local ribs = math.exp(-((length - 0.252) / 0.236) ^ 2)
	local hollow = math.exp(-((length + 0.115) / 0.225) ^ 2)
	local back = math.max(z, 0)
	local pec = math.exp(-((math.abs(x) - 0.413) / 0.355) ^ 2 - ((length - 0.306) / 0.142) ^ 2)
	local scapula = math.exp(-((math.abs(x) - 0.596) / 0.25) ^ 2 - ((length - 0.347) / 0.193) ^ 2)
	depth += 0.019 * back * scapula - 0.034 * front * pec - 0.017 * ribs + 0.020 * hollow - 0.012 * hollow * back
	-- Take the excess fabric out along the side seams, with the original
	-- neck circumference and enough allowance over the waistband.
	local reduction = math.clamp((length + 0.69) / 0.42, 0, 1) * math.clamp((0.59 - length) / 0.16, 0, 1)
	local taper = 0.987
		+ 0.028 * ribs
		- 0.06 * hollow
		- reduction * (if fit == 3 then 0.058 elseif fit == 2 then 0.094 else 0.079)
	if i < 10 then
		local hem = math.clamp((-length - 0.2) / 0.39, 0, 1)
		-- Let the back clear the seat. Moving the old, nearly flat hem
		-- down over the widest part of the shorts made the two surfaces cross.
		y -= hem * ((if fit == 3 then 0.052 elseif fit == 2 then -0.015 else 0.021) + 0.010 * back)
		depth += hem * hem * (0.020 * back - 0.007 * front)
	end
	-- Shoulder slope and a shallow sternum channel.
	if i >= 13 and i <= 18 then
		y -= 0.040 * math.abs(x) ^ 4 - 0.009 * math.exp(-((length - 0.562) / 0.058) ^ 2) * math.abs(z)
		depth += 0.009 * front ^ 32
	end
	return v((row[2] * taper + slack) * signed(x, 0.87), y, depth * (0.936 - 0.027 * reduction))
end
function Kit.chestFrame(breadth, x, y)
	local i = 2
	while i < #body and body[i][1] < y do
		i += 1
	end
	local a = math.asin(math.clamp(signed(x / (breadth * body[i][2]), 1 / 0.87), -0.96, 0.96))
	local p = cut(body[i], a, i)
	return CFrame.new(x, y, p.Z) * CFrame.Angles(0, -a * 0.52, 0)
end

local function armhole(j)
	return (j >= 5 and j < 11) or (j >= 21 and j < 27)
end

local function jersey(g, waist, style, armEase, gear)
	g:axis("Ourlet", v(0, -0.23, 0))
	g.project = Print.uv
	local rings = {}
	for i, r in body do
		local ring = g:ring(32, function(a, j)
			local p = cut(r, a, i, style, gear.fit)
			if waist then
				-- Keep the hem on the shorts even with narrow shoulders and broad hips.
				local ease = math.clamp((0.2 - r[1]) / 0.61, 0, 1)
				local grade = waist * ease * ease * (3 - 2 * ease)
				p = v(p.X * (1 + grade), p.Y, p.Z * (1 + grade * 0.79))
			end
			local border = math.min(math.abs(j - 8), math.abs(j - 24))
			local arm = if j < 16 then "Droite" else "Gauche"
			local w = if border <= 3
					and i >= 11
					and i <= 17
				then 0.07 + 0.10 * math.clamp((i - 12) / 5, 0, 1)
				else 0
			local tension = math.sin(31 * r[1] + math.sin(a) * 4)
			local shadow = math.max(0, -tension) * math.exp(-((r[1] + 0.33) / 0.28) ^ 2)
			local shade = 1
				- shadow * (if gear.fit == 2 then 0.064 else 0.12)
				- (if i == 1 or i == 6 or i == 19 then 0.115 elseif i == 4 or i == 8 then 0.065 else 0)
				+ (p.Z - r[3] * math.sign(p.Z)) * math.sign(p.Z) * math.abs(math.cos(a)) ^ 4 * 1.35
				- (if i >= 3 and i <= 10 then 0.12 * math.max(0, math.sin(9 * a + r[1] * 14)) ^ 3 else 0)
				- math.max(0, math.abs(math.sin(a)) - 0.76) * 0.44
			if i <= 7 then
				return p, shade, "Ourlet", ((8 - i) / 7) ^ 1.55
			end
			return p, shade, arm, w
		end)
		rings[i] = ring
		if i > 1 then
			local chart = if i == 22
				then 3
				elseif i == 21 then 2
				elseif i == 20 or i == 2 then 3
				elseif i >= 18 then 1
				else "body"
			g:sew(rings[i - 1], ring, chart, if i > 11 and i <= 17 then armhole else nil)
		end
	end
	-- Fold the visible hem back into the cloth. Recess the underside so its
	-- fan of triangles does not drag the fabric normals across the seam.
	local lining = g:ring(32, function(_, j)
		local p = g.points[rings[1][j + 1]].p
		return v(p.X * 0.92, p.Y + 0.014, p.Z * 0.89), 0.60, "Ourlet", 1
	end)
	g:sew(lining, rings[1], 3)
	g:cap(lining, false, 3)
	-- Fold the visible rim back inside the shirt. The inside faces of the
	-- collar are visible behind the neck in a front three-quarter portrait.
	local previous = rings[#body]
	for _, step in { 0.18, 1 } do
		local inner = g:ring(32, function(a)
			local p = cut(body[#body], a, #body, style)
			return v(p.X * (1 - 0.36 * step), p.Y - 0.070 * step, p.Z * (1 - 0.33 * step)), 0.73 - 0.45 * step
		end)
		g:sew(previous, inner, 3)
		previous = inner
	end
	-- A high collar can expose the inside of the shirt on a slim neck.
	-- Close the lower inner ring, below the visible collar and the throat.
	g:cap(previous, true, 3)
	-- Each sleeve shares its 24 armhole vertices with the bodice.
	-- No overlapping shoulder pads when the arm swings across the chest.
	for _, side in { -1, 1 } do
		local name = if side > 0 then "Droite" else "Gauche"
		local pivot = v(side * Pose.ShoulderX, Pose.ShoulderY, -0.015)
		g:axis(name, pivot)
		g:axis(name .. "Flex", pivot)
		local lo = if side > 0 then 5 else 21
		local seam = {}
		for j = lo, lo + 5 do
			table.insert(seam, rings[11][j + 1])
		end
		for i = 11, 16 do
			table.insert(seam, rings[i][lo + 7])
		end
		for j = lo + 6, lo + 1, -1 do
			table.insert(seam, rings[17][j + 1])
		end
		for i = 17, 12, -1 do
			table.insert(seam, rings[i][lo + 1])
		end
		local first = seam
		local rows = {
			{ 0.33, 0.22, 0.152, 0.169, 0.115, 1 },
			{ 0.72, 0.59, 0.151, 0.161, 0.17, 1 },
			{ 0.95, 0.86, 0.145, 0.155, 0.235, 1 },
			{ 1, 0.97, 0.151, 0.159, 0.282, 1 },
			{ 1, 1, 0.146, 0.151, 0.326, 1 },
			{ 1, 1, 0.149, 0.154, 0.342, 1 },
			{ 1, 1, 0.152, 0.156, 0.373, 2 },
			{ 1, 1, 0.151, 0.155, 0.384, 3 },
			{ 1, 1, 0.140, 0.145, 0.38, 3 },
		}
		local length = sleeveLength(gear.sleeve)
		for _, r in rows do
			local nextRing = g:ring(24, function(a, j)
				local t = (if side == 1 then math.pi * 1.25 else math.pi * 0.25) - a
				local x, z = math.cos(t), math.sin(t)
				local cap = math.max(0, x * side)
				local ease = cap * (1 - r[1]) * 0.012
				local gathering = math.sin(5 * t + 19 * r[5]) * (if r[5] < 0.32 then 0.005 else 0.0015)
				local taper = 1
					- math.clamp((r[5] - 0.11) / 0.20, 0, 1)
						* (if gear.fit == 3 then 0.041 elseif gear.fit == 2 then 0.081 else 0.065)
				local size = armEase * taper * (0.964 + 0.038 * math.exp(-((r[5] - 0.151) / 0.103) ^ 2))
				local p = pivot
					+ v(
						(r[3] + gathering) * x * size,
						-r[5] * length + x * side * (if r[1] < 1 then 0.082 else 0.008),
						z * (r[4] + gathering) * size - 0.007 * r[1]
					)
				local q = g.points[first[j + 1]].p:Lerp(p, r[1]) + v(side * ease, -ease * 0.24, 0)
				return q, 0.83 + cap * 0.17 + gathering * 11, name, r[2]
			end)
			-- Separate sleeve and cuff swatches, without making extra meshes.
			g:sew(seam, nextRing, if r[6] == 1 then 6 elseif r[6] == 2 then 7 else 3)
			seam = nextRing
		end
		-- The sleeve path runs around the arm in reverse.
		g:cap(seam, true, 3)
	end
end

local function shorts(g, cutIndex)
	-- The belt and gusset follow the hip line. Hems follow the femurs.
	g:axis("Bassin", v(0, Pose.HipY, 0))
	local extension = shortExtension(cutIndex)
	g.project = function(p, chart)
		if chart == "leftLeg" or chart == "rightLeg" then
			local left = chart == "leftLeg"
			local x = p.X - (if left then -Pose.HipX else Pose.HipX)
			local y = p.Y - Pose.HipY + 0.390 + 0.59 * extension
			return Vector2.new(
				(256 - math.clamp(x * 102, -17, 17)) / 512,
				((if left then 165 else 68) - y * 102) / 256
			)
		end
		return Print.uv(p, chart)
	end
	local prev
	for k, row in
		{
			{ -0.524, 0.306, 0.161 },
			{ -0.59, 0.325, 0.181 },
			{ -0.684, 0.347, 0.204 },
			{ -0.755, 0.381, 0.239 },
			{
				-0.822,
				0.386,
				0.24,
			},
		}
	do
		local ring = g:ring(32, function(a)
			local x, z = math.sin(a), -math.cos(a)
			local side = if x < 0 then "Gauche" else "Droite"
			-- The belt stays on the pelvis. Blend to a thigh only below the belt.
			local w = math.min(1, math.abs(x) * 2) * math.max(0, (k - 3) * 0.27)
			local y = row[1] + (if k == 5 then 0.039 * (1 - math.abs(x)) ^ 4 else 0)
			return v(
				row[2] * signed(x, 0.84),
				y,
				row[3] * signed(z, 0.79)
					+ 0.017
					+ 0.026
						* math.max(z, 0)
						* math.exp(-((row[1] + 0.756) / 0.107) ^ 2 - ((math.abs(x) - 0.47) / 0.46) ^ 2)
			),
				if k == 2 then 0.78 else 0.97,
				if k <= 3 then "Bassin" else side,
				if k <= 3 then k * 0.26 else w
		end)
		if prev then
			g:sew(ring, prev, 5)
		else
			g:cap(ring, true, 5)
		end
		prev = ring
	end
	local bridge = {}
	for i = 1, 5 do
		local t = i / 6
		bridge[i] = g:point(v(0, -0.8 - 0.092 * math.sin(t * math.pi), 0.253 - 0.486 * t), 0.69, "Bassin", 0.87)
	end
	for _, s in { -1, 1 } do
		local name = if s > 0 then "Droite" else "Gauche"
		local pivot = v(Pose.HipX * s, Pose.HipY, 0)
		g:axis(name, pivot)
		g:axis(name .. "Flex", pivot)
		local seam = {}
		for j = 0, 16 do
			table.insert(seam, prev[(j + (if s > 0 then 0 else 16)) % 32 + 1])
		end
		for j = 1, 5 do
			table.insert(seam, bridge[if s > 0 then j else 6 - j])
		end
		local rim = seam
		for k, row in
			{
				{ 0.247, 0.184, 0.215, 0.62, 0.68 },
				{ 0.317, 0.189, 0.217, 0.85, 0.86 },
				{ 0.39, 0.182, 0.199, 1, 0.96 },
				{ 0.487, 0.181, 0.191, 1, 1 },
				{ 0.518, 0.179, 0.185, 1, 1 },
				{ 0.534, 0.182, 0.187, 1, 1 },
				{ 0.558, 0.182, 0.19, 1, 1 },
				{ 0.567, 0.179, 0.187, 1, 1 },
				{ 0.562, 0.173, 0.181, 1, 1 },
			}
		do
			local ring = g:ring(22, function(a, j)
				local theta = a + (if s < 0 then math.pi else 0) - 0.428
				local x, z = math.sin(theta), -math.cos(theta)
				local rumple = (math.sin(7 * theta + k * 0.46) + math.cos(5 * theta - k * 0.75))
					* (if k < 5 then 0.009 else 0.004)
				local air = math.max(0, s * x) * 0.021
				local drop = extension * math.clamp((row[1] - 0.22) / 0.33, 0, 1)
				local p = pivot
					+ v(
						(row[2] + rumple + air) * signed(x, 0.88),
						-row[1] - drop + 0.025 * s * x + 0.008 * math.sin(3 * theta + k * 0.16),
						(row[3] + rumple + 0.026) * signed(z, 0.92) + 0.006
					)
				local shade = if k == 9 then 0.45 elseif k == 5 then 0.76 else 0.95 + rumple * 7
				return g.points[rim[j + 1]].p:Lerp(p, row[4]), shade, name, row[5]
			end)
			local function stripe(j)
				return j == 6 or j == 7
			end
			-- The front quarter of each leg samples a reserved strip of the shirt atlas.
			-- Leave the inside and hem on a constant swatch, avoiding a mirrored number on the back.
			local function front(j)
				return k >= 2 and k <= 6 and (if s < 0 then j >= 10 and j <= 15 else j <= 4 or j == 21)
			end
			g:sew(ring, seam, if k == 7 then 2 else 5, function(j)
				return stripe(j) or front(j)
			end)
			g:sew(ring, seam, if s < 0 then "leftLeg" else "rightLeg", function(j)
				return not front(j)
			end)
			g:sew(ring, seam, if k == 9 then 5 elseif k == 7 then 2 else 1, function(j)
				return not stripe(j)
			end)
			seam = ring
		end
		g:cap(seam, false, 5)
	end
end

local function neck(g)
	g:axis("Nuque", v(0, 0.64, 0))
	g:loft(24, {
		{ 0.448, 0.168, 0.133, 0, -0.004 },
		{ 0.506, 0.154, 0.121, 0, 0 },
		{ 0.57, 0.149, 0.143, 0, -0.002 },
		{ 0.627, 0.129, 0.115, 0.10, -0.003 },
		{ 0.663, 0.116, 0.104, 0.27, -0.009 },
		{ 0.708, 0.109, 0.108, 0.55, -0.017 },
		{ 0.762, 0.113, 0.116, 0.81, -0.024 },
		{ 0.809, 0.117, 0.122, 1, -0.031 },
		{ 0.863, 0.121, 0.128, 1, -0.037 },
	}, function(r, a)
		local x, z = math.sin(a), -math.cos(a)
		local front = math.max(0, -z)
		local tendon = 0.011 * math.exp(-((math.abs(x) - (0.29 + 2.55 * (r[1] - 0.58))) / 0.141) ^ 2) * front
		local nape = 0.019 * math.exp(-((r[1] - 0.636) / 0.065) ^ 2) * math.max(z, 0)
		local throat = math.exp(-((r[1] - 0.707) / 0.032) ^ 2) * front ^ 18
		return v((r[2] + tendon + nape) * x, r[1], (r[3] + tendon + nape) * z + r[5] - 0.011 * throat),
			0.92
				- 0.27 * math.clamp((r[1] - 0.659) * 6, 0, 1)
				- 0.076 * math.abs(x) ^ 4
				+ 4.4 * tendon
				- 0.05 * throat,
			"Nuque",
			r[4]
	end)
end

function Kit.torso(model, driver, actor, shortColor, width, arms, legs, head)
	local neckWidth = actor.shape.neck
	if not head:GetAttribute("IntegratedNeck") then
		fitSkin(
			actor,
			model,
			driver,
			"neck",
			"Cou sculpté",
			neck,
			actor.skin,
			skin,
			neckWidth,
			nil,
			{ Nuque = head }
		)
	end
	local grade = math.round((width / actor.shape.trunk - 1) * 50) * 2
	local gear = actor.gear
	local style = if gear.collar > 1
		then gear.collar - 1
		elseif actor.keeper then 3
		elseif actor.official then 1
		else 1 + ((actor.clubIndex or 1) + (actor.kit or 1) - 1) % 3
	-- Broad arms and narrow shoulders can occur independently in the editor.
	local layer = if actor.keeper or gear.layer > 1 then 1.065 else 1
	local minimumEase = if actor.design or actor.keeper or actor.official then 0 else -2
	local ease = math.max(minimumEase, math.ceil((actor.shape.upper * layer / actor.shape.trunk - 1.005) * 20))
	local top = Tailor.fit(
		model,
		driver,
		"jersey/"
			.. style
			.. gear.fit
			.. gear.sleeve
			.. (if grade == 0 and ease == 0 then "" else "/@" .. grade .. "/" .. ease),
		"Maillot sculpté",
		function(g)
			jersey(g, if grade ~= 0 then grade / 100 else nil, style, 1 + ease * 0.05, gear)
		end,
		actor.color,
		Enum.Material.Fabric,
		actor.shape.trunk,
		"shirt",
		{ Gauche = arms[1], Droite = arms[2], Ourlet = driver }
	)
	top:SetAttribute(
		"PrintDesign",
		if actor.official then 0 else Print.design(actor.clubIndex, actor.keeper)
	)
	top:SetAttribute("PrintKit", actor.kit or 1)
	top:SetAttribute("PrintNumber", actor.shirtNumber or actor.number or 0)
	top:SetAttribute("PrintName", Print.surname(actor.name))
	top:SetAttribute("Cut", style)
	top:SetAttribute(
		"Tailoring",
		string.format("%d%d%d%d%d", gear.fit, gear.collar, gear.sleeve, gear.shorts, gear.socks)
	)
	top:SetAttribute("WovenDetail", true)
	Tailor.fit(model, driver, "short/" .. gear.shorts, "Short à empiècements", function(g)
		shorts(g, gear.shorts)
	end, shortColor, Enum.Material.Fabric, width, "shorts", { Gauche = legs[1], Droite = legs[2], Bassin = driver })
	if actor.matchKit then
		Print.match(model, top, actor.color, actor.accent)
	else
		Print.apply(top, actor.color, actor.accent)
	end
end
-- Y is measured from the elbow or patella. Section weights span the
-- joint itself, including on the inside of a deeply bent knee.
local function armShape(g, seam, reach, side, field, sleeve)
	local y = Pose.LowerArm / 2
	local opening = 0.384 * sleeveLength(sleeve)
	g:axis("Coude", v(0, y, 0))
	g:axis("CoudeFlex", v(0, y, 0))
	g:loft(16, {
		{ if seam then -0.448 else -0.57, 0.062, 0.068, 1 },
		{ if seam then -0.416 else -0.501, 0.064, 0.074, 1 },
		{ -0.388, 0.069, 0.077, 1 },
		{ -0.343, 0.071, 0.084, 1 },
		{ -0.239, 0.092, 0.103, 1 },
		{ -0.144, 0.099, 0.107, 1 },
		{ -0.07, 0.091, 0.097, 0.94 },
		{ -0.034, 0.088, 0.09, 0.77 },
		{ 0, 0.09, 0.094, 0.5 },
		{ 0.035, 0.093, 0.095, 0.23 },
		{ 0.085, 0.1, 0.106, 0.045 },
		{ 0.159, 0.111, 0.121, 0 },
		{ 0.231, 0.116, 0.122, 0 },
		{ 0.316, 0.11, 0.119, 0 },
		{ 0.37, 0.096, 0.105, 0 },
	}, function(r, a)
		local x, z = math.sin(a), -math.cos(a)
		local tip = math.exp(-(r[1] / 0.061) ^ 2)
		local muscle = math.exp(-((r[1] - 0.17) / 0.11) ^ 2)
		local tendon = math.exp(-((r[1] + 0.17) / 0.12) ^ 2)
		-- Taper the muscle bellies without pinching the wrist, elbow or shoulder seam.
		local taper = if field then 1 - 0.085 * tendon - 0.028 * muscle else 1
		local radial = math.exp(-((r[1] + 0.194) / 0.123) ^ 2) * math.max(0, side * x - z * 0.57) ^ 3
		local wrist = math.exp(-((r[1] + 0.383) / 0.038) ^ 2) * math.abs(x) ^ 5
		local biceps = muscle * math.max(-z, 0) ^ 3
		local triceps = math.exp(-((r[1] - 0.245) / 0.128) ^ 2) * math.max(z, 0) ^ 2
		local ulna = 0.005 * math.cos(3 * a + side * 0.93) * tendon
			+ 0.009 * radial
			+ 0.007 * wrist
			+ 0.014 * biceps
			+ 0.015 * triceps
		local elbow = tip * math.max(z, 0) ^ 5
		if not seam then
			ulna += 0.005 * math.sin(96 * r[1] + 1.5 * x) * math.exp(-(r[1] / 0.12) ^ 2)
		end
		local height = r[1] + reach * math.clamp((r[1] - 0.095) / 0.27, 0, 1)
		local tucked = inset(Pose.UpperArm + reach - height, opening)
		local p = v(
			(r[2] * 0.948 + ulna + 0.006 * muscle) * x * taper + side * (0.006 * tendon - 0.004 * tip),
			y + height,
			(r[3] * 0.976 + ulna) * z * taper + tip * 0.013 + 0.011 * elbow - 0.009 * muscle - 0.006 * tendon
		)
		return v(p.X * (1 - 0.13 * tucked), p.Y, p.Z * (1 - 0.20 * tucked) - 0.002 * tucked),
			(if seam then 0.947 else 0.91 + math.sin(r[1] * 94 + 2 * x) * 0.1 * math.exp(-(r[1] / 0.12) ^ 2))
				- 0.099 * tip
				+ 0.042 * radial
				+ 0.054 * biceps
				- 0.054 * triceps
				+ 0.04 * x * x
				+ 0.030 * tendon * math.sin(4 * a),
			"Coude",
			1 - r[4]
	end, false, seam)
end
local function legShape(g, delta, low, side, ratio, match, short)
	local y = -Pose.UpperLeg / 2 - delta
	local opening = 0.567 + shortExtension(short)
	g:axis("Genou", v(0, y, 0))
	g:axis("GenouFlex", v(0, y, 0))
	-- Preserve every longitudinal knee weight. In the pitch version only
	-- reduce circumferential sampling, keeping the kneecap profile.
	g:loft(if match then 12 else 18, {
		{ if low then -0.415 else -0.251, 0.103, 0.119, 1 },
		{ if low then -0.298 else -0.221, if low then 0.116 else 0.104, 0.123, 1 },
		{ -0.19, 0.108, 0.122, 1 },
		{ -0.12, 0.105, 0.118, 1 },
		{ -0.074, 0.105, 0.112, 0.96 },
		{ -0.039, 0.108, 0.117, 0.79 },
		{ 0.002, 0.115, 0.117, 0.49 },
		{ 0.046, 0.117, 0.115, 0.21 },
		{ 0.097, 0.12, 0.124, 0.05 },
		{ 0.154, 0.133, 0.142, 0 },
		{ 0.233, 0.141, 0.147, 0 },
		{ 0.305, 0.151, 0.162, 0 },
		{ 0.406, 0.145, 0.155, 0 },
		{ 0.473, 0.135, 0.141, 0 },
	}, function(r, a)
		local x, z = math.sin(a), -math.cos(a)
		-- The vastus medialis ends lower than the outside of the quad. Mirror
		-- the two legs and taper into the tendon rather than a spherical knee.
		local u, h = side * x, r[1]
		local front = math.max(-z, 0)
		local patella = math.exp(-((h - 0.004) / 0.052) ^ 2) * front ^ 6
		local tendon = math.exp(-((h + 0.063) / 0.054) ^ 2) * front ^ 9
		local outer = math.exp(-((h - 0.259) / 0.136) ^ 2 - ((u - 0.86) / 0.41) ^ 2)
		local inner = math.exp(-((h - 0.128) / 0.064) ^ 2 - ((u + 0.762) / 0.398) ^ 2)
		local rectus = math.exp(-((h - 0.267) / 0.159) ^ 2) * front ^ 8
		local ham = math.exp(-((h - 0.257) / 0.14) ^ 2) * math.max(z, 0) ^ 3
		local pit = math.exp(-((h - 0.026) / 0.063) ^ 2) * math.max(z, 0) ^ 3
		local relief = 0.013 * outer + 0.016 * inner + 0.015 * rectus + 0.016 * ham - 0.009 * pit
		local taper = 1 + (ratio - 1) * math.clamp((-h - 0.043) / 0.138, 0, 1)
		local shin = math.exp(-((h + 0.303) / 0.121) ^ 2)
		local ridge = math.exp(-((h + 0.169) / 0.115) ^ 2)
		local leg = v(
			((r[2] + relief) * x + side * (0.011 * outer - 0.007 * inner - 0.007 * shin + 0.005 * ridge)) * taper,
			y + h + delta * math.clamp((h - 0.179) / 0.23, 0, 1),
			((r[3] + relief) * z - 0.021 * patella - 0.011 * tendon + 0.006 + 0.020 * shin - 0.008 * rectus)
				* (1 + 0.79 * (taper - 1))
		)
		local tucked = inset(Pose.UpperLeg + delta - (leg.Y - y), opening)
		return v(leg.X * (1 - 0.185 * tucked), leg.Y, leg.Z * (1 - 0.15 * tucked)),
			0.93 + relief * 4.9 + 0.068 * patella - 0.067 * tendon - 0.16 * pit - 0.048 * math.abs(x) ^ 4,
			"Genou",
			r[4]
	end)
end

local function sock(g, delta, guard, rise, side, match)
	g:axis("Cheville", v(0, -Pose.LowerLeg / 2 + delta, 0))
	g:loft(if match then 12 else 16, {
		{ -0.55, 0.067, 0.075, 1 },
		{ -0.47, 0.073, 0.08, 0.61 },
		{ -0.394, 0.073, 0.077, 0.04 },
		{ -0.331, 0.072, 0.082, 0 },
		{ -0.292, 0.081, 0.089, 0 },
		{ -0.235, 0.086, 0.091, 0 },
		{ -0.11, 0.103, 0.116, 0 },
		{ 0.012, 0.119, 0.132, 0 },
		{ 0.079, 0.126, 0.141, 0 },
		{ 0.136, 0.129, 0.135, 0 },
		{ 0.206, 0.119, 0.13, 0 },
		{ 0.216, 0.123, 0.134, 0 },
		{ 0.236, 0.12, 0.129, 0 },
		{ 0.26, 0.116, 0.127, 0 },
		{ 0.282, 0.121, 0.132, 0 },
		{ 0.289, 0.11, 0.12, 0 },
	}, function(r, a, j, i)
		local stretch = math.max(0, math.cos(a))
		local plate = math.clamp((stretch - 0.67) * 5, 0, 1)
			* math.clamp((0.215 - r[1]) * 13, 0, 1)
			* math.clamp((r[1] + (if guard == 1 then 0.23 else 0.308)) * 22, 0, 1)
		local relief = plate * (if guard == 2 then 0.022 else 0.011)
		local u = side * math.sin(a)
		local back = math.max(0, -math.cos(a))
		local belly = math.exp(-((r[1] - 0.061 - 0.044 * u) / 0.104) ^ 2)
		local bulge = belly * (0.009 - 0.004 * u) * back
		local heel = math.exp(-((r[1] + 0.318) / 0.115) ^ 2)
		local ankle = math.exp(-((r[1] + 0.388 - 0.017 * u) / 0.042) ^ 2) * math.abs(u) ^ 4
		return v(
			(r[2] + bulge + 0.009 * ankle) * math.sin(a) - side * 0.005 * belly,
			r[1] + delta * math.clamp((0.205 - r[1]) / 0.60, 0, 1) + rise * math.clamp((r[1] + 0.23) / 0.436, 0, 1),
			-r[3] * math.cos(a)
				+ 0.012
				- 0.012 * stretch
				- relief
				+ bulge
				+ 0.012 * heel * back ^ 6
				+ 0.013 * belly * back
		),
			if i == 11
					or i == 13
					or i == 16
				then 0.62
				elseif guard == 3 and i == 7 then 0.49
				else 0.87 + 0.105 * (j % 2) - plate * 0.046 + bulge * 4 - heel * 0.079,
			"Cheville",
			r[4]
	end)
end
local function band(g, guard, delta, rise)
	if guard == 3 then
		g:loft(16, {
			{ -0.164, 0.102, 0.132 },
			{ -0.15, 0.107, 0.139 },
			{ -0.097, 0.113, 0.145 },
			{ -0.086, 0.112, 0.149 },
		}, function(r, a, _, i)
			return v(
				r[2] * math.sin(a),
				r[1] + delta * (0.205 - r[1]) / 0.60 + rise * (r[1] + 0.23) / 0.436 + 0.009 * math.sin(a),
				-r[3] * math.cos(a) + 0.003
			),
				if i == 1 or i == 4 then 0.58 else 1
		end, true)
	end
	g:loft(16, { { 0.226, 0.126 }, { 0.25, 0.124 }, { 0.258, 0.122 } }, function(r, a)
		return v(
			r[2] * math.sin(a),
			r[1] + rise,
			-(r[2] + 0.01) * math.cos(a) + 0.012 - 0.012 * math.max(0, math.cos(a))
		),
			0.96
	end, true)
end

local function handShape(g, s, keeper, wrap, match)
	local function loft(count, rows, point, open)
		return g:loft(count, rows, function(...)
			local p, shade = point(...)
			if keeper then
				return p, shade
			end
			local flex = math.clamp((0.126 - p.Y) / 0.105, 0, 1)
			return p - v(0, Pose.LowerArm * 0.5, 0) - Pose.Wrist, shade, "Poignet", flex
		end, open)
	end
	local palm = if keeper then Color3.fromRGB(57, 66, 79) else Color3.new(0.89, 0.84, 0.82)
	local seam = loft(16, {
		{ -0.048, 0.033, 0.053 },
		{ -0.025, 0.042, 0.087 },
		{ 0.018, 0.052, 0.084 },
		{ 0.053, 0.052, 0.072 },
		{
			0.081,
			0.053,
			0.062,
		},
		{
			0.111,
			0.058,
			0.061,
		},
	}, function(r, a)
		local x = math.sin(a)
		local arch = math.exp(-((r[1] + 0.015) / 0.056) ^ 2)
		return v(
			r[2] * signed(x, 0.88) - s * arch * (0.004 + 0.011 * math.cos(a) ^ 2),
			r[1] + 0.007 * arch * math.cos(2 * a),
			r[3] * signed(-math.cos(a), 0.83) + 0.011
		),
			if x * s < -0.25 then palm else 1
	end, if not keeper then "join" else nil)
	if match and not keeper then
		-- Lower segment counts for live play, still four separate fingertips and a thumb.
		for i, len in { 0.157, 0.168, 0.153, 0.127 } do
			local z = (i - 2.5) * 0.041 + 0.015
			loft(5, { { 1, 0.008 }, { 0.91, 0.016 }, { 0.62, 0.019 }, { 0.36, 0.021 }, { 0.07, 0.022 } }, function(r, a)
				local t = r[1]
				-- The ulnar fingers relax before the index. Keep the knuckles joined
				-- to the palm and avoid fusing the four tips into a fist at match LOD.
				local curl = (0.030 + 0.012 * i) * (0.34 * t + 0.66 * t * t)
				return v(
					r[2] * math.sin(a) - s * curl,
					-0.014 - len * t + 0.17 * curl,
					z - r[2] * math.cos(a) + (i - 2.5) * 0.005 * t
				),
					0.93
			end)
		end
		loft(6, { { -0.092, 0.011 }, { -0.077, 0.021 }, { -0.034, 0.027 }, { 0.035, 0.032 } }, function(r, a)
			local root = math.clamp((0.035 - r[1]) / 0.127, 0, 1)
			return v(s * (r[1] * 0.5 + r[2] * math.sin(a)), r[1], -0.057 - root * 0.039 - r[2] * math.cos(a)), 0.95
		end)
		return seam
	end
	for i, len in { 0.157, 0.168, 0.153, 0.127 } do
		local z = (i - 2.5) * (if keeper then 0.047 else 0.041) + 0.015
		loft(9, {
			{ 1, 0.009 },
			{ 0.93, 0.017 },
			{ 0.72, 0.019 },
			{ 0.54, 0.02 },
			{ 0.33, 0.021 },
			{ 0.10, 0.023 },
			{
				0,
				0.021,
			},
		}, function(r, a)
			local t, d = r[1], r[2] * (if keeper then 1.15 else 1)
			local curl = if keeper then 0.031 else 0.048 + 0.016 * i
			return v(
				-s
						* curl
						* (0.44 * math.max(0, t - 0.24) + 0.65 * math.max(0, t - 0.53) + 0.67 * math.max(
							0,
							t - 0.8
						))
					+ math.sin(a) * d,
				-0.015 - len * t + 0.012 * t ^ 3 + math.sin(a) * d * s * t * 0.65,
				z * (1 + 0.042 * t) - 0.011 * t ^ 2 - math.cos(a) * d
			),
				if keeper and t > 0.79
					then palm
					elseif t > 0.79 and math.sin(a) * s > 0.57 then Color3.new(1, 0.93, 0.91)
					elseif t == 0.54 then 0.82
					else 0.846 + 0.142 * math.abs(math.sin(a))
		end)
	end
	loft(9, {
		{ -0.096, 0.07, 0.012 },
		{ -0.081, 0.064, 0.021 },
		{ -0.047, 0.044, 0.026 },
		{ -0.004, 0.023, 0.032 },
		{
			0.055,
			0.005,
			0.028,
		},
	}, function(r, a)
		return v(s * (-r[2] * 0.88 + r[3] * math.sin(a)), r[1], -0.073 - r[3] * math.cos(a) + r[1] * 0.152), 0.92
	end)
	if keeper then
		-- Flexible padded plates on the back of the glove.
		for i = -1, 1 do
			loft(8, { { -0.029, 0.009 }, { -0.018, 0.018 }, { 0.023, 0.019 }, { 0.041, 0.013 } }, function(r, a)
				return v(
					s * (if wrap then 0.049 else 0.041) + 0.014 * math.sin(a),
					r[1],
					0.012 + 0.039 * i - r[2] * math.cos(a)
				),
					if i == 0 then (if wrap then ink else 0.63) else 0.88
			end)
		end
		loft(
			12,
			{ { 0.047, 0.063 }, { 0.056, 0.065 }, { 0.09, 0.067 }, { 0.116, 0.065 }, { 0.12, 0.059 } },
			function(r, a, _, i)
				return v(r[2] * math.sin(a), r[1], -(r[2] + 0.012) * math.cos(a) + 0.01),
					if (i == 3) == wrap then 1 else palm
			end
		)
	end
	return seam
end

-- A curved last, asymmetric toe and heel, midsole, moulded studs, tongue
-- and laces are one multicolour mesh rather than welded decorations.
local function bootShape(g, s, palette, match)
	local base = ({
		ink,
		Color3.fromRGB(204, 232, 95),
		chalk,
		Color3.fromRGB(232, 85, 51),
		Color3.fromRGB(32, 76, 151),
	})[palette]
	local trim = if palette == 5 then Color3.fromRGB(146, 235, 213) elseif palette == 1 then chalk else ink
	local rows = {
		{ -0.321, 0.029, -0.043, 0.029 },
		{ -0.299, 0.094, -0.032, 0.059 },
		{ -0.245, 0.125, -0.023, 0.074 },
		{ -0.176, 0.135, -0.016, 0.082 },
		{ -0.12, 0.131, -0.011, 0.089 },
		{ -0.046, 0.114, 0.008, 0.103 },
		{ 0.03, 0.102, 0.018, 0.112 },
		{ 0.105, 0.097, 0.019, 0.118 },
		{ 0.172, 0.092, 0.008, 0.112 },
		{ 0.221, 0.084, -0.006, 0.095 },
		{ 0.248, 0.053, -0.019, 0.067 },
		{ 0.256, 0.024, -0.024, 0.033 },
	}
	local function contour(r, a)
		local x = math.cos(a)
		local arch = math.exp(-((r[1] - 0.012) / 0.083) ^ 2) * math.max(0, -x * s)
		local toe = math.clamp((-r[1] - 0.19) / 0.131, 0, 1)
		return v(
			signed(x, 0.85) * r[2] * 0.91 + s * (0.011 * arch - 0.023 * toe),
			r[3] - signed(math.sin(a), 0.77) * r[4] + 0.012 * arch + 0.008 * toe ^ 2,
			r[1]
		)
	end
	g:loft(if match then 12 else 20, rows, function(r, a, _, j)
		local p = contour(r, a)
		local stripe = math.cos(a) * s > 0.53 and (j == 6 or j == 7 or j == 9) and p.Y > -0.05
		local lace = match and j >= 5 and j <= 8 and p.Y > 0.055 and math.abs(p.X) < 0.061
		local tone = if lace
			then base:Lerp(trim, if j % 2 == 0 then 0.59 else 0.19)
			elseif stripe then base:Lerp(trim, 0.62)
			elseif p.Y < -0.054 then base:Lerp(ink, 0.55)
			else base
		return p, tone
	end)
	g:loft(if match then 8 else 16, rows, function(r, a)
		local p = contour(r, a)
		return v(p.X * 1.026, -0.086 - 0.015 * signed(math.sin(a), 0.5) + math.max(0, -r[1] - 0.21) * 0.27, p.Z),
			trim
	end)
	if match then
		-- At broadcast scale each boot spans only a few pixels. Preserve outsole and instep,
		-- paint the lacing into the upper and skip the hidden studs and individual cords.
		return
	end
	for _, z in { -0.202, -0.116, 0.107, 0.177 } do
		for _, side in { -1, 1 } do
			local x = side * (if z > 0 then 0.054 else 0.079)
			g:loft(6, { { -0.132, 0.015 }, { -0.092, 0.023 } }, function(r, a)
				return v(x + r[2] * math.sin(a), r[1], z - r[2] * math.cos(a)), if z < 0 then trim else base
			end)
		end
	end
	-- Raised lateral seam, kept inside the boot silhouette.
	for _, side in { -1, 1 } do
		g:loft(6, {
			{ -0.196, 0.131, -0.036 },
			{ -0.11, 0.128, -0.023 },
			{ -0.046, 0.114, 0.004 },
			{ 0.032, 0.106, 0.043 },
			{
				0.091,
				0.089,
				0.073,
			},
		}, function(r, a)
			return v(
				side * r[2] * 0.926
					+ 0.006 * math.cos(a)
					+ s * 0.009 * math.exp(-((r[1] - 0.012) / 0.083) ^ 2) * math.max(0, -side * s),
				r[3] - 0.009 * math.sin(a),
				r[1]
			),
				trim
		end)
	end
	if palette == 5 or palette == 1 then
		g:loft(
			16,
			{ { 0.067, 0.103, 0.134 }, { 0.113, 0.099, 0.112 }, { 0.155, 0.092, 0.1 }, { 0.169, 0.086, 0.095 } },
			function(r, a, _, i)
				return v(r[2] * math.sin(a), r[1] + 0.018 * math.cos(a), 0.119 - r[3] * math.cos(a)),
					if i == 3 then trim else base
			end,
			true
		)
	end
	for i = 0, (if palette == 2 then 2 else 4) do
		local z = -0.128 + 0.039 * i
		local y = 0.077 + i * 0.014
		g:loft(6, { { -0.055 }, { -0.021 }, { 0.021 }, { 0.055 } }, function(r, a)
			return v(
				r[1],
				y + 0.006 * math.cos(a) - 0.19 * math.abs(r[1]),
				z - 0.009 * math.sin(a) + 0.19 * r[1] * (-1) ^ i
			),
				trim
		end)
	end
end

local function cuff(g, slim)
	local y = -Pose.LowerArm / 2 + 0.094
	local height = if slim then 0.034 else 0.097
	g:loft(16, {
		{ 0, 0.066 },
		{ 0.035, 0.078 },
		{ 0.2, 0.08 },
		{ 0.34, 0.08 },
		{ 0.88, 0.084 },
		{ 1, 0.082 },
		{
			1.02,
			0.075,
		},
	}, function(r, a, _, i)
		local d = r[2] + (if slim then -0.003 else 0)
		return v(d * math.sin(a), y + height * (r[1] - 0.45) + 0.004 * math.cos(a), -(d + 0.012) * math.cos(a)),
			if i == 3 or i == 6 then 0.68 else 0.98
	end, true)
end

function Kit.arm(model, arm, forearm, hand, actor, s, width)
	-- Drive the whole arm from its central segment. Both the elbow and
	-- wrist have fixed pivots in this space, even with a fully flexed hand.
	local gear = actor.gear
	local long = actor.keeper or gear.layer > 1
	local field = not actor.keeper and not actor.official and not actor.design
	local armKey = s
		.. "/s"
		.. gear.sleeve
		.. (if field then "/field" else "")
		.. (if actor.body and actor.body.arm ~= 0 then "/@" .. actor.morph.arm else "")
	if not actor.keeper and (gear.tape >= 4 or gear.tape == (if s < 0 then 2 else 3)) then
		local slim = gear.tape == 5
		Tailor.fit(
			model,
			forearm,
			if slim then "brace" else "wrap",
			if slim then "Bracelet" else "Bande de maintien",
			function(g)
				cuff(g, slim)
			end,
			if slim then actor.accent else chalk,
			cloth,
			width * (if long then 1.07 else 1)
		)
	end
	if long then
		local team = actor.keeper or gear.layer == 2
		Tailor.fit(
			model,
			forearm,
			"underSleeve" .. armKey,
			"Manche longue",
			function(g)
				armShape(g, nil, if actor.body then actor.body.arm else 0, s, field, gear.sleeve)
			end,
			if team then actor.color elseif gear.layer == 3 then ink else chalk,
			cloth,
			width * 1.065,
			if team then "shirt" else nil,
			{ Coude = arm }
		)
		if actor.keeper then
			local wrap = (actor.clubIndex or 1) % 2 == 0
			Tailor.fit(
				model,
				hand,
				"glove" .. s .. tostring(wrap),
				"Gant de gardien sculpté",
				function(g)
					handShape(g, s, true, wrap)
				end,
				if wrap then Color3.fromRGB(255, 168, 77) else actor.accent,
				Enum.Material.Leather,
				width * 1.21,
				if wrap then nil else "accent"
			)
		else
			fitSkin(
				actor,
				model,
				forearm,
				(if actor.matchKit then "pitchPalm/" else "palm/") .. s,
				"Main sous manche",
				function(g)
					g:axis("Poignet", v(0, -Pose.LowerArm * 0.5, 0))
					local wrist = handShape(g, s, false, nil, actor.matchKit)
					g:cap(wrist, true)
				end,
				actor.skin,
				skin,
				width,
				nil,
				{ Poignet = hand }
			)
		end
	else
		fitSkin(
			actor,
			model,
			forearm,
			(if actor.matchKit then "pitchArm/" else "arm/") .. armKey,
			"Bras continu",
			function(g)
				g:axis("Poignet", v(0, -Pose.LowerArm * 0.5, 0))
				local wrist = handShape(g, s, false, nil, actor.matchKit)
				armShape(g, wrist, if actor.body then actor.body.arm else 0, s, field, gear.sleeve)
			end,
			actor.skin,
			skin,
			width,
			nil,
			{ Coude = arm, Poignet = hand }
		)
	end
end
function Kit.leg(model, thigh, shin, boot, actor, s, width)
	local delta = if actor.body then actor.body.leg else 0
	local key = if delta ~= 0 then "/@" .. actor.morph.leg else ""
	local calf = actor.shape.calf
	local ratio = math.floor(calf / width * 20) / 20
	local height = actor.gear.socks
	local rise = if height == 2 then -0.120 elseif height == 3 then 0.092 else 0
	fitSkin(
		actor,
		model,
		thigh,
		(if actor.matchKit then "pitch/" else "")
			.. (if height == 2 then "kneeLow" else "knee")
			.. s
			.. "/s"
			.. actor.gear.shorts
			.. "/@"
			.. math.round(ratio * 20)
			.. key,
		"Jambe continue",
		function(g)
			legShape(g, delta, height == 2, s, ratio, actor.matchKit, actor.gear.shorts)
		end,
		actor.skin,
		skin,
		width,
		nil,
		{ Genou = shin }
	)
	Tailor.fit(
		model,
		shin,
		(if actor.matchKit then "pitch/sock" else "sock") .. s .. "/" .. height .. actor.gear.guard .. key,
		"Chaussette côtelée",
		function(g)
			sock(g, delta, actor.gear.guard, rise, s, actor.matchKit)
		end,
		actor.color,
		cloth,
		calf,
		"shirt",
		{ Cheville = boot }
	)
	Tailor.fit(
		model,
		shin,
		"band" .. height .. actor.gear.guard .. (if actor.gear.guard == 3 then key else ""),
		"Parement",
		function(g)
			band(g, actor.gear.guard, delta, rise)
		end,
		actor.accent,
		cloth,
		calf,
		"accent"
	)
	local palette = actor.gear.boots
	Tailor.fit(
		model,
		boot,
		(if actor.matchKit then "pitchBoot" else "boot") .. s .. "/" .. palette,
		"Chaussure à crampons",
		function(g)
			bootShape(g, s, palette, actor.matchKit)
		end,
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic,
		actor.shape.foot
	)
end
-- The geometry checks sample these same builders before template baking.
Kit.patterns = table.freeze({ leg = legShape, arm = armShape, jersey = jersey, shorts = shorts })
return table.freeze(Kit)
