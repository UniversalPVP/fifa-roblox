-- Studio Play, server. Sample the finished mesh, not the generating curve.
-- Cast laterally through the temple on each side at both mesh densities.
local S = game.ReplicatedStorage.PleinAxe
local G, W, P = require(S.FootballerFaceGeometry), require(S.GarmentMesh), require(S.ClubPortraits)
local report =
	{ checked = 0, ears = 0, samples = 0, minAnchor = 1, minRim = 1, maxRim = 0, maxShift = 0, errors = {} }
local function triangle(a, b, c, q)
	local by, bz, cy, cz = b.Y - a.Y, b.Z - a.Z, c.Y - a.Y, c.Z - a.Z
	local y, z = q.Y - a.Y, q.Z - a.Z
	local d = by * cz - bz * cy
	if math.abs(d) < 1e-10 then
		return
	end
	local u, w = (y * cz - z * cy) / d, (z * by - y * bz) / d
	if u >= -1e-5 and w >= -1e-5 and u + w <= 1.00001 then
		return a.X + u * (b.X - a.X) + w * (c.X - a.X)
	end
end

local function depth(g, n, s, q)
	local p = g.points
	local col = if n == 52 then 17 else 6
	local first = if s > 0 then col - 2 else n - col - 2
	for j = first, first + 5 do
		for i = j, g.earStart - n - 2, n do
			local a, b = p[i].p, p[i + n].p
			if math.abs(a.Y - q.Y) < 0.10 then
				local c, d = p[i + 1].p, p[i + n + 1].p
				local x = triangle(a, b, c, q) or triangle(c, b, d, q)
				if x then
					report.samples += 1
					return s * (q.X - x)
				end
			end
		end
	end
	error("No triangle beneath ear " .. tostring(q))
end

local function inspect(t, far)
	local g = W.new()
	G.build(g, t, 0.638, far)
	local n, ring = if far then 18 else 52, if far then 8 else 24
	local offset = if far then ring else 8 * ring
	local widest = 0
	assert(g.earStart + 2 * g.earStride == #g.points + 1 and #g.faces < 20000, "shell topology")
	for slot, s in { -1, 1 } do
		local start = g.earStart + (slot - 1) * g.earStride
		-- Posterior insertion must intersect the jaw even on a narrow head.
		local back = start + g.earStride - (if far then 1 else 2) * ring
		for j = 0, ring - 1, ring / 4 do
			local inset = -depth(g, n, s, g.points[back + j].p)
			report.minAnchor = math.min(report.minAnchor, inset)
			assert(inset > 0.002, "floating root " .. inset)
		end
		local rim = depth(g, n, s, g.points[start + offset + (if s > 0 then 1 else 3) * ring / 4].p)
		report.maxRim = math.max(report.maxRim, rim)
		report.minRim = math.min(report.minRim, rim)
		assert(rim > 0.006 and rim < 0.055, "pinna " .. rim)
		for j = start, start + g.earStride - 1 do
			local point = g.points[j]
			assert(point.normal.Magnitude > 0.01 and point.axis == nil, "ear normal or bone")
			widest = math.max(widest, math.abs(point.p.X))
		end
		report.ears += 1
	end
	return widest
end

local ids = {}
for key in P.catalogue() do
	table.insert(ids, key)
end
table.sort(ids)
local function check(id)
	local p = P.get(id)
	local t = G.clubHead(1, p.morph, p)
	t.complexion = p.skin
	local shift = math.abs(inspect(t, false) - inspect(t, true))
	report.maxShift = math.max(report.maxShift, shift)
	assert(shift < 0.015, "LOD jump " .. shift)
	report.checked += 1
end
local first = workspace:GetAttribute("EarStart") or 1
local last = math.min(workspace:GetAttribute("EarEnd") or #ids, #ids)
for i = first, last do
	local ok, err = pcall(check, ids[i])
	if not ok then
		table.insert(report.errors, { ids[i], tostring(err) })
		if #report.errors >= 8 then
			break
		end
	end
	if i % 3 == 0 then
		workspace:SetAttribute("EarProgress", i)
		task.wait()
	end
end
return report
