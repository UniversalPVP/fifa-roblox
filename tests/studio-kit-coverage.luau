-- Studio, server Play. Evaluate the generated rings in the moving limb's
-- frame. Check each knit cuff against real skin and underlayer vertices.
local S = game:GetService("ReplicatedStorage").PleinAxe
local Pose, Mesh, Kit = require(S.AthletePose), require(S.GarmentMesh), require(S.FootballerKit)
local pattern = Kit.patterns
local report = {
	waistN = 0,
	cross = 0,
	waistGap = 2,
	sleeves = 0,
	shorts = 0,
	failures = 0,
	sleeveGap = 2,
	shortsGap = 2,
	torso = 0,
}
-- Signed clearance in studs from a limb sample to the actual edge of the polygon.
local function radial(p, ring)
	local prev = ring[#ring]
	for _, q in ring do
		local dx, dz = q.X - prev.X, q.Z - prev.Z
		local cross = dx * p.Z - dz * p.X
		if math.abs(cross) > 1e-8 then
			local t = (prev.Z * p.X - prev.X * p.Z) / cross
			local r = (dx * prev.Z - dz * prev.X) / cross
			if t >= -1e-5 and t <= 1.00001 and r > 0 then
				return (r - 1) * math.sqrt(p.X * p.X + p.Z * p.Z), prev.Y + t * (q.Y - prev.Y)
			end
		end
		prev = q
	end
	error("open cross-section")
end
local v = Vector3.new
local function stretched(p, width)
	return v(p.X * width, p.Y, p.Z * (1 + (width - 1) * 0.79))
end
-- Check the three lowest visible shirt rings against the upper short panels.
local function waistline(jersey, shorts, torso, waist, sway)
	local bands = {}
	for i = 1, 5 do
		local ring = {}
		for j = 1, 32 do
			table.insert(ring, stretched(shorts.points[(i - 1) * 32 + j].p, waist))
		end
		bands[i] = ring
	end
	local pivot = jersey.axes.Ourlet
	for i = 1, 96 do
		local pt = jersey.points[i]
		local q = stretched(pt.p, torso)
		local p = q:Lerp((sway * (q - pivot)) + pivot, pt.weight)
		for j = 2, 5 do
			local a, b = bands[j - 1], bands[j]
			if p.Y <= a[1].Y and p.Y > b[1].Y then
				local t = (p.Y - a[1].Y) / (b[1].Y - a[1].Y)
				local gap = -(radial(p, a) * (1 - t) + radial(p, b) * t)
				report.waistGap = math.min(report.waistGap, gap)
				if gap < 0.002 then
					report.cross = report.cross + 1
				end
				report.waistN = report.waistN + 1
			end
		end
	end
end
local function check(g, limb, arm, outer, inner, length, flex)
	local bits, m = if arm then 24 else 22, if arm then 16 else 12
	local pivot = g.axes.Droite
	local rows = {}
	-- The last five rows follow the upper driver with unit weight.
	for _, pt in g.points do
		if pt.axis == "Droite" and pt.weight == 1 then
			if #rows == 0 or #rows[#rows] >= bits then
				table.insert(rows, {})
			end
			table.insert(rows[#rows], stretched(pt.p - pivot, outer))
		end
	end
	assert(#rows >= 5, "Bordure incomplète")
	local bent, half = CFrame.Angles(flex, 0, 0), CFrame.Angles(flex / 2, 0, 0)
	local gap = 2
	local n = 0
	local moving = {}
	for key, pt in limb.points do
		local p = stretched(pt.p - limb.axes[if arm then "Coude" else "Genou"], inner)

		local w = if arm then 1 - pt.weight else pt.weight
		local h = math.min(w, 1 - w) * 1.62
		local q = p * (1 - w - h / 2) + (bent * p) * (w - h / 2) + (half * p) * h - v(0, length, 0)
		moving[key] = q
		if p.Y < 0 then
			continue
		end
		-- Intersect each edge of the limb with the five individual fabric
		-- contours. Both the turn-under and the opening have a sloping hem.
		for i = #rows - 4, #rows do
			local row = rows[i]
			local prior = moving[key - m]
			if prior and q.Y > prior.Y then
				local _, y = radial(q, row)
				if prior.Y <= y and q.Y > y then
					local sample = prior:Lerp(q, (y - prior.Y) / (q.Y - prior.Y))
					local depth = radial(sample, row)
					gap = math.min(gap, depth)
					n += 1
				end
			end
		end
	end
	assert(n >= m, "Échantillon insuffisant sur la bordure")
	if arm then
		report.sleeves += n
		report.sleeveGap = math.min(gap, report.sleeveGap)
	else
		report.shorts += n
		report.shortsGap = math.min(gap, report.shortsGap)
	end
	-- Leave a small margin around the tacked edge for interpolation and folds.
	if gap < 0.008 then
		report.failures += 1
	end
end
for _, build in
	{
		{ 0.958, 0.874, 0.954, 0.961, 0.4, true },
		{ 1, 1, 1, 1, 0 },
		{ 0.865, 1.20, 0.89, 1.0146, -1 },
		{
			1.205,
			0.85,
			1.12,
			1.20,
			1,
		},
	}
do
	local trunk, upper, waist, thigh, u, field = table.unpack(build)
	for size = 1, 3 do
		for fit = 1, 3 do
			for _, long in { false, true } do
				local cloth, skin = Mesh.new(), Mesh.new()
				local width = upper * (if long then 1.065 else 1)
				local ease = 1 + math.ceil((width / trunk - 1.005) * 20) * 0.05
				ease = math.max(if field then 0.9 else 1, ease)
				pattern.jersey(
					cloth,
					math.round((waist / trunk - 1) * 50) / 50,
					fit,
					ease,
					{ fit = fit, sleeve = size }
				)
				local lower = Mesh.new()
				pattern.shorts(lower, size)
				waistline(
					cloth,
					lower,
					trunk,
					waist,
					if not long
						then CFrame.identity
						else CFrame.new(0.021, 0.012, 0.022) * CFrame.Angles(-0.032, -0.066, -0.035)
				)
				pattern.arm(skin, nil, u * 0.048, 1, field, size)
				for _, flex in { 0, 1.65 } do
					check(cloth, skin, true, trunk, width, Pose.UpperArm + u * 0.048, flex)
				end
				report.torso += 1
			end
		end
		local shorts, leg = Mesh.new(), Mesh.new()
		pattern.shorts(shorts, size)
		pattern.leg(leg, u * 0.043, false, 1, 1, true, size)
		for _, flex in { 0, -1.65 } do
			check(shorts, leg, false, waist, thigh, Pose.UpperLeg + u * 0.043, flex)
		end
	end
	task.wait()
end
assert(report.failures == 0 and report.cross == 0, game.HttpService:JSONEncode(report))
return report
