-- Neutral pose. Cast one ray through each pupil, across all three face layers.
local S = game.ReplicatedStorage.PleinAxe
local G, W, P = require(S.FootballerFaceGeometry), require(S.GarmentMesh), require(S.ClubPortraits)
local function ray(g, x, y)
	local zmin = math.huge
	local seen = false
	for _, tri in g.faces do
		local p, q, r = g.points[tri[1]], g.points[tri[2]], g.points[tri[3]]
		local a, b, c = p.p, q.p, r.p
		if
			(a.Y < y and b.Y < y and c.Y < y)
			or (a.Y > y and b.Y > y and c.Y > y)
			or (a.X > x and b.X > x and c.X > x)
			or (a.X < x and b.X < x and c.X < x)
		then
			continue
		end
		local u, v = b - a, c - a
		local det = u.X * v.Y - u.Y * v.X
		if det >= -1e-10 then
			continue
		end
		local s = ((x - a.X) * v.Y - (y - a.Y) * v.X) / det
		local t = (u.X * (y - a.Y) - u.Y * (x - a.X)) / det
		if s >= 0 and t >= 0 and s + t <= 1 then
			local z = a.Z + s * u.Z + t * v.Z
			if z < zmin then
				zmin = z
				seen = p.axis == "Regard"
			end
		end
	end
	return zmin, seen
end
local keys = {}
for uid in P.catalogue() do
	table.insert(keys, uid)
end
table.sort(keys)
local report = { checked = 0, hidden = 0, examples = {} }
for i, uid in keys do
	local p = P.get(uid)
	local t = G.clubHead(1, p.morph, p)
	t.complexion = p.skin
	local g = W.new()
	G.features(g, t, 0.638)
	local a, b = W.new(), W.new()
	G.build(a, t, 0.638, false)
	G.relief(b, t, 0.638)
	for _, sign in { -1, 1 } do
		local center = Vector3.zero
		local count = 0
		for _, pt in g.points do
			if pt.axis == "Regard" and pt.p.X * sign > 0 then
				center += pt.p
				count += 1
				if count == 16 then
					break
				end
			end
		end
		assert(count == 16, uid)
		center /= 16
		local x, y = center.X + 0.0011, center.Y - 0.0007
		local z, seen = ray(g, x, y)
		local head = ray(a, x, y)
		local skin = ray(b, x, y)
		if not seen or z > math.min(head, skin) then
			report.hidden += 1
			if #report.examples < 8 then
				table.insert(report.examples, { uid, sign, tostring(z), seen, tostring(head), tostring(skin) })
			end
		end
		report.checked += 1
	end
	if i % 3 == 0 then
		workspace:SetAttribute("EyeCount260", i)
		task.wait()
	end
end
return report
