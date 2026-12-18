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
	{ 0.594, 0.296, 0.158 },
	{ 0.615, 0.211, 0.154 },
	{ 0.63, 0.204, 0.154 },
	{ 0.673, 0.167, 0.143 },
	{ 0.668, 0.145, 0.123 },
}
local function cut(row, a, i, style)
	local x, z = math.sin(a), -math.cos(a)
	local fold = math.sin(9 * a + row[1] * 13) + 0.6 * math.cos(15 * a - row[1] * 14)
	local slack = (if i < 8 then 0.012 elseif i < 12 then 0.008 elseif i < 18 then 0.004 else 0.001) * fold
		+ 0.007 * math.sin(5 * a + row[1] * 21) * math.abs(x) ^ 2 * math.exp(-((row[1] + 0.24) / 0.28) ^ 2)
	local drop = math.clamp((i - 16) / 3, 0, 1) * math.max(0, -z) ^ 3
	local y = row[1]
		- (if style == 2 then 0.154 * (1 - 0.44 * math.abs(x)) elseif style == 3 then 0.064 else 0.102) * drop
	if i >= 19 and style == 3 then
		y += 0.012 * (i - 19)
	end
	if i < 8 then
		y += math.sin(4 * a + i * 0.55) * 0.017 + 0.012 * math.sin(2 * a - 0.7)
	end
	local front = math.max(-z, 0)
	local depth = (row[3] + slack) * signed(z, 0.82) - 0.009 * front
	if i >= 13 and i <= 17 then
		depth -= 0.007 * front * math.sin(4 * a) ^ 2
	end
	local taper = 0.951 - 0.062 * math.clamp((row[1] - 0.12) / 0.35, 0, 1)
	-- Shoulder slope and a shallow sternum channel.
	if i >= 13 and i <= 18 then
		y -= 0.035 * math.abs(x) ^ 4
		depth += 0.009 * front ^ 32
	end
	return v((row[2] * taper + slack) * signed(x, 0.87), y, depth * 0.936)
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

local function opening(j)
	return (j >= 5 and j < 11) or (j >= 21 and j < 27)
end

local function jersey(g, waist, style, armEase)
	g:axis("Ourlet", v(0, -0.23, 0))
	g.project = Print.uv
	local rings = {}
	for i, r in body do
		local ring = g:ring(32, function(a, j)
			local p = cut(r, a, i, style)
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
			local shade = 1
				- (if i == 1 or i == 6 or i == 19 then 0.16 elseif i == 4 or i == 8 then 0.075 else 0)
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
				elseif i == 19 then 1
				else "body"
			g:sew(rings[i - 1], ring, chart, if i > 11 and i <= 17 then opening else nil)
		end
	end
	g:cap(rings[1], false, 3)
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
	-- Each sleeve shares its 24 armhole vertices with the bodice.
	-- No overlapping shoulder pads when the arm swings across the chest.
	for _, side in { -1, 1 } do
		local name = if side > 0 then "Droite" else "Gauche"
		local pivot = v(side * Pose.ShoulderX, Pose.ShoulderY, -0.015)
		g:axis(name, pivot)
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
			{ 1, 1, 0.151, 0.155, 0.342, 3 },
			{ 1, 1, 0.152, 0.156, 0.373, 2 },
			{ 1, 1, 0.151, 0.155, 0.384, if style == 3 then 4 else 3 },
			{ 1, 1, 0.132, 0.135, 0.38, 3 },
		}
		for _, r in rows do
			local nextRing = g:ring(24, function(a, j)
				local t = (if side == 1 then math.pi * 1.25 else math.pi * 0.25) - a
				local x, z = math.cos(t), math.sin(t)
				local cap = math.max(0, x * side)
				local ease = cap * (1 - r[1]) * 0.022
				local gathering = math.sin(5 * t + 19 * r[5]) * (if r[5] < 0.32 then 0.008 else 0.002)
				local length = if style == 3 then 1.15 elseif style == 2 then 0.91 else 1
				local p = pivot
					+ v(
						(r[3] + gathering) * x * armEase,
						-r[5] * length + x * side * (if r[1] < 1 then 0.104 else 0.013),
						z * (r[4] + gathering) * armEase
					)
				local q = g.points[first[j + 1]].p:Lerp(p, r[1]) + v(side * ease, -ease * 0.24, 0)
				return q, 0.83 + cap * 0.17 + gathering * 11, name, r[2]
			end)
			-- Sleeve stripe follows the shared seam through the shoulder rotation.
			local function seamLine(j)
				-- Both loops start in the underarm. Columns 14–15 cross the deltoid.
				return (j == 14 or j == 15) and r[5] <= 0.326
			end
			g:sew(seam, nextRing, r[6], seamLine)
			g:sew(seam, nextRing, if style == 1 then 3 else 2, function(j)
				return not seamLine(j)
			end)
			seam = nextRing
		end
		-- The sleeve path runs around the arm in reverse.
		g:cap(seam, true, 3)
	end
end

local function shorts(g)
	g.project = Print.uv
	local prev
	for k, row in
		{
			{ -0.524, 0.318, 0.17 },
			{ -0.59, 0.335, 0.193 },
			{ -0.656, 0.369, 0.231 },
			{ -0.735, 0.381, 0.241 },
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
			local w = math.min(1, math.abs(x) * 2) * math.max(0, (k - 2.5) * 0.184)
			local y = row[1] + (if k == 5 then 0.039 * (1 - math.abs(x)) ^ 4 else 0)
			return v(row[2] * signed(x, 0.84), y, row[3] * signed(z, 0.79) + 0.017),
				if k == 2 then 0.78 else 0.97,
				side,
				w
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
		bridge[i] = g:point(v(0, -0.8 - 0.092 * math.sin(t * math.pi), 0.253 - 0.486 * t), 0.69)
	end
	for _, s in { -1, 1 } do
		local name = if s > 0 then "Droite" else "Gauche"
		local pivot = v(Pose.HipX * s, Pose.HipY, 0)
		g:axis(name, pivot)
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
				{ 0.562, 0.164, 0.168, 1, 1 },
			}
		do
			local ring = g:ring(22, function(a, j)
				local theta = a + (if s < 0 then math.pi else 0) - 0.428
				local x, z = math.sin(theta), -math.cos(theta)
				local rumple = (math.sin(7 * theta + k * 0.46) + math.cos(5 * theta - k * 0.75))
					* (if k < 5 then 0.009 else 0.004)
				local air = math.max(0, s * x) * 0.043
				local p = pivot
					+ v(
						(row[2] + rumple + air) * signed(x, 0.88),
						-row[1] + 0.028 * s * x + 0.008 * math.sin(3 * theta + k * 0.16),
						(row[3] + rumple + 0.026) * signed(z, 0.92) + 0.006
					)
				local shade = if k == 9 then 0.45 elseif k == 5 then 0.76 else 0.95 + rumple * 7
				return g.points[rim[j + 1]].p:Lerp(p, row[4]), shade, name, row[5]
			end)
			local function stripe(j)
				return j == 6 or j == 7
			end
			g:sew(ring, seam, if k == 7 then 2 else 5, stripe)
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
		{ 0.49, 0.157, 0.128, 0, 0.002 },
		{ 0.57, 0.148, 0.132, 0, 0.003 },
		{ 0.631, 0.121, 0.113, 0.10, 0.003 },
		{ 0.675, 0.107, 0.101, 0.26, 0.004 },
		{ 0.74, 0.104, 0.101, 0.59, 0.010 },
		{ 0.802, 0.113, 0.112, 0.87, 0.012 },
		{ 0.862, 0.117, 0.127, 1, 0.013 },
		{ 0.909, 0.119, 0.133, 1, 0.012 },
	}, function(r, a)
		local x, z = math.sin(a), -math.cos(a)
		local tendon = 0.006
			* math.exp(-((math.abs(x) - (0.41 + 1.6 * (r[1] - 0.58))) / 0.155) ^ 2)
			* math.max(-z, 0)
		return v(
			(r[2] + tendon) * x,
			r[1],
			(r[3] + tendon) * z + r[5] - 0.010 * math.exp(-((r[1] - 0.728) / 0.028) ^ 2) * math.max(0, -z) ^ 20
		),
			0.96 - 0.19 * math.clamp((r[1] - 0.665) * 5, 0, 1) - 0.059 * math.abs(x) ^ 4,
			"Nuque",
			r[4]
	end)
end

function Kit.torso(model, driver, actor, shortColor, width, arms, legs, head)
	local neckWidth = if actor.morph and actor.morph.neck then 1 + (actor.morph.neck - 11) * 0.012 else 1
	fitSkin(actor, model, driver, "neck", "Cou sculpté", neck, actor.skin, skin, neckWidth, nil, { Nuque = head })
	local grade = if actor.body then math.round((width / actor.body.chest - 1) * 100) else 0
	local style = if actor.keeper
		then 3
		elseif actor.official then 1
		else 1 + ((actor.clubIndex or 1) + (actor.kit or 1) - 1) % 3
	-- Broad arms and narrow shoulders can occur independently in the editor.
	local ease = if actor.body
		then math.max(0, math.ceil((actor.body.width / actor.body.chest - 1.025) * 20))
		else 0
	local top = Tailor.fit(
		model,
		driver,
		"jersey/" .. style .. (if grade == 0 and ease == 0 then "" else "/@" .. grade .. "/" .. ease),
		"Maillot sculpté",
		function(g)
			jersey(g, if grade ~= 0 then grade / 100 else nil, style, 1 + ease * 0.05)
		end,
		actor.color,
		Enum.Material.Fabric,
		if actor.body then actor.body.chest else width,
		"shirt",
		{ Gauche = arms[1], Droite = arms[2], Ourlet = driver }
	)
	top:SetAttribute(
		"PrintDesign",
		if actor.official then 0 elseif actor.keeper then 5 else 100 + (actor.clubIndex or 1)
	)
	top:SetAttribute("PrintNumber", actor.number or 0)
	top:SetAttribute("PrintName", Print.surname(actor.name))
	top:SetAttribute("Cut", style)
	top:SetAttribute("WovenDetail", true)
	Tailor.fit(
		model,
		driver,
		"short",
		"Short à empiècements",
		shorts,
		shortColor,
		Enum.Material.Fabric,
		width,
		"shorts",
		{ Gauche = legs[1], Droite = legs[2] }
	)
	Print.apply(top, actor.color, actor.accent)
end
-- Y is measured from the elbow or patella. Section weights span the
-- joint itself, including on the inside of a deeply bent knee.
local function armShape(g, seam, reach)
	local y = Pose.LowerArm / 2
	g:axis("Coude", v(0, y, 0))
	g:axis("CoudeFlex", v(0, y, 0))
	g:loft(16, {
		{ -0.448, 0.065, 0.069, 1 },
		{ -0.388, 0.069, 0.077, 1 },
		{ -0.316, 0.08, 0.092, 1 },
		{ -0.213, 0.093, 0.106, 1 },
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
		local ulna = 0.006 * math.cos(3 * a + 0.7) * tendon
		if not seam then
			ulna += 0.005 * math.sin(96 * r[1] + 1.5 * x) * math.exp(-(r[1] / 0.12) ^ 2)
		end
		return v(
			(r[2] * 0.94 + ulna) * x,
			y + r[1] + (reach or 0) * math.clamp((r[1] - 0.095) / 0.27, 0, 1),
			(r[3] * 0.948 + ulna) * z + tip * 0.018 - muscle * 0.011 - 0.008 * tendon
		),
			(if seam then 0.947 else 0.91 + math.sin(r[1] * 94 + 2 * x) * 0.1 * math.exp(-(r[1] / 0.12) ^ 2))
				- 0.067 * tip
				+ 0.04 * x * x
				+ 0.030 * tendon * math.sin(4 * a),
			"Coude",
			1 - r[4]
	end, false, seam)
end
local function legShape(g, delta)
	local y = -Pose.UpperLeg / 2 - delta
	g:axis("Genou", v(0, y, 0))
	g:axis("GenouFlex", v(0, y, 0))
	g:loft(18, {
		{ -0.251, 0.103, 0.119, 1 },
		{ -0.19, 0.108, 0.122, 1 },
		{ -0.12, 0.105, 0.118, 1 },
		{ -0.074, 0.105, 0.112, 0.96 },
		{ -0.039, 0.108, 0.117, 0.79 },
		{ 0.002, 0.115, 0.117, 0.49 },
		{ 0.046, 0.117, 0.115, 0.21 },
		{ 0.097, 0.12, 0.124, 0.05 },
		{ 0.16, 0.139, 0.149, 0 },
		{ 0.233, 0.141, 0.147, 0 },
		{ 0.305, 0.146, 0.148, 0 },
		{ 0.399, 0.126, 0.118, 0 },
	}, function(r, a)
		local x, z = math.sin(a), -math.cos(a)
		local patella = math.exp(-(r[1] / 0.069) ^ 2) * math.max(0, -z) ^ 4
		local tendon = math.exp(-((r[1] - 0.08) / 0.05) ^ 2) * x * x
		local quad = math.exp(-((r[1] - 0.25) / 0.17) ^ 2)
		local relief = quad * 0.006 * math.cos(3 * a + 0.43) - tendon * 0.004
		local leg = v(
			(r[2] * 1.025 + relief) * x,
			y + r[1] + delta * math.clamp((r[1] - 0.18) / 0.21, 0, 1),
			z * (r[3] + relief) - 0.020 * patella + 0.008 - 0.006 * quad
		)
		return leg, 0.956 - 0.092 * tendon + relief * 5 - 0.05 * math.abs(z), "Genou", r[4]
	end)
end

local function sock(g, delta, guard)
	g:axis("Cheville", v(0, -Pose.LowerLeg / 2 + delta, 0))
	g:loft(16, {
		{ -0.55, 0.067, 0.075, 1 },
		{ -0.47, 0.073, 0.08, 0.61 },
		{ -0.394, 0.073, 0.077, 0.04 },
		{ -0.31, 0.078, 0.084, 0 },
		{ -0.292, 0.081, 0.089, 0 },
		{ -0.235, 0.086, 0.091, 0 },
		{ -0.11, 0.103, 0.116, 0 },
		{ 0.038, 0.125, 0.139, 0 },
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
		local relief = plate * (if guard == 2 then 0.025 else 0.013)
		return v(
			r[2] * math.sin(a),
			r[1] + delta * math.clamp((0.205 - r[1]) / 0.60, 0, 1),
			-r[3] * math.cos(a) + 0.012 - 0.012 * stretch - relief
		),
			if i == 10
					or i == 12
					or i == 15
				then 0.62
				elseif guard == 3 and i == 7 then 0.49
				else 0.86 + 0.13 * (j % 2) - plate * 0.06,
			"Cheville",
			r[4]
	end)
end
local function band(g, guard, delta)
	if guard == 3 then
		g:loft(16, {
			{ -0.164, 0.102, 0.132 },
			{ -0.15, 0.107, 0.139 },
			{ -0.097, 0.113, 0.145 },
			{ -0.086, 0.112, 0.149 },
		}, function(r, a, _, i)
			return v(
				r[2] * math.sin(a),
				r[1] + delta * (0.205 - r[1]) / 0.60 + 0.009 * math.sin(a),
				-r[3] * math.cos(a) + 0.003
			),
				if i == 1 or i == 4 then 0.58 else 1
		end, true)
	end
	g:loft(16, { { 0.226, 0.126 }, { 0.25, 0.124 }, { 0.258, 0.122 } }, function(r, a)
		return v(r[2] * math.sin(a), r[1], -(r[2] + 0.01) * math.cos(a) + 0.012 - 0.012 * math.max(0, math.cos(a))),
			0.96
	end, true)
end

local function handShape(g, s, keeper, wrap)
	local function loft(count, rows, point, open)
		return g:loft(count, rows, function(...)
			local p, shade = point(...)
			if keeper then
				return p, shade
			end
			local flex = math.clamp((0.126 - p.Y) / 0.105, 0, 1)
			return p - v(0, Pose.LowerArm * 0.5 + 0.08, 0.012), shade, "Poignet", flex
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
		return v(r[2] * signed(x, 0.82), r[1], r[3] * signed(-math.cos(a), 0.77) + 0.013),
			if x * s < -0.25 then palm else 1
	end, if not keeper then "join" else nil)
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
			local curl = if keeper then 0.031 else 0.032 + 0.013 * i
			return v(
				-s
						* curl
						* (0.44 * math.max(0, t - 0.24) + 0.65 * math.max(0, t - 0.53) + 0.67 * math.max(
							0,
							t - 0.8
						))
					+ math.sin(a) * d,
				-0.014 - len * t + math.sin(a) * d * s * t * 0.46,
				z * (1 + 0.09 * t) - math.cos(a) * d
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
		return v(s * (-r[2] + r[3] * math.sin(a)), r[1], -0.077 - r[3] * math.cos(a) + r[1] * 0.25), 0.92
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
local function bootShape(g, s, palette)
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
		return v(
			signed(x, 0.84) * r[2] * 0.937 - s * math.max(0, -r[1] - 0.19) * 0.14,
			r[3] - signed(math.sin(a), 0.72) * r[4],
			r[1]
		)
	end
	g:loft(20, rows, function(r, a, _, j)
		local p = contour(r, a)
		local stripe = math.cos(a) * s > 0.53 and (j == 6 or j == 7 or j == 9) and p.Y > -0.05
		local tone = if stripe then base:Lerp(trim, 0.62) elseif p.Y < -0.054 then base:Lerp(ink, 0.55) else base
		return p, tone
	end)
	g:loft(16, rows, function(r, a)
		local p = contour(r, a)
		return v(p.X * 1.026, -0.086 - 0.015 * signed(math.sin(a), 0.5) + math.max(0, -r[1] - 0.21) * 0.27, p.Z),
			trim
	end)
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
			return v(side * r[2] + 0.006 * math.cos(a), r[3] - 0.009 * math.sin(a), r[1]), trim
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
			"underSleeve" .. (if actor.body and actor.body.arm ~= 0 then "/@" .. actor.morph.arm else ""),
			"Manche longue",
			function(g)
				armShape(g, nil, if actor.body then actor.body.arm else 0)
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
			fitSkin(actor, model, forearm, "palm/" .. s, "Main sous manche", function(g)
				g:axis("Poignet", v(0, -Pose.LowerArm * 0.5, 0))
				local wrist = handShape(g, s, false)
				g:cap(wrist, true)
			end, actor.skin, skin, width, nil, { Poignet = hand })
		end
	else
		fitSkin(
			actor,
			model,
			forearm,
			"arm/" .. s .. (if actor.body and actor.body.arm ~= 0 then "/@" .. actor.morph.arm else ""),
			"Bras continu",
			function(g)
				g:axis("Poignet", v(0, -Pose.LowerArm * 0.5, 0))
				local wrist = handShape(g, s, false)
				armShape(g, wrist, if actor.body then actor.body.arm else 0)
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
	fitSkin(actor, model, thigh, "knee" .. key, "Jambe continue", function(g)
		legShape(g, delta)
	end, actor.skin, skin, width, nil, { Genou = shin })
	Tailor.fit(model, shin, "sock" .. actor.gear.guard .. key, "Chaussette côtelée", function(g)
		sock(g, delta, actor.gear.guard)
	end, actor.color, cloth, width, "shirt", { Cheville = boot })
	Tailor.fit(
		model,
		shin,
		"band" .. actor.gear.guard .. (if actor.gear.guard == 3 then key else ""),
		"Parement",
		function(g)
			band(g, actor.gear.guard, delta)
		end,
		actor.accent,
		cloth,
		width,
		"accent"
	)
	local palette = actor.gear.boots
	Tailor.fit(model, boot, "boot" .. s .. "/" .. palette, "Chaussure à crampons", function(g)
		bootShape(g, s, palette)
	end, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
end
return table.freeze(Kit)
