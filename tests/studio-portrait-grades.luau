-- Studio Play. Return one character per sorted catalogue UID for the
-- private and shareable comparison reports. Uppercase denotes the
-- close-cropped wave mesh. 'x' keeps the long cut, 'o' has no estimate.
local S = game.ReplicatedStorage.PleinAxe
local P = require(S.ClubPortraits)
local G = require(S.FootballerFaceGeometry)
local Blend = require(S.ScalpBlend)
local Mesh = require(S.GarmentMesh)
local keys = {}
for k in P.catalogue() do
	table.insert(keys, k)
end
table.sort(keys)
local codes = {
	lowTaper = "a",
	midTaper = "b",
	highTaper = "c",
	lowFade = "d",
	midFade = "e",
	skinFade = "f",
	burstFade = "g",
	classic = "h",
	highFade = "i",
}
local chars = {}
local seen = {}
for _, uid in keys do
	local p = P.get(uid)
	local t = G.clubHead(0, p.morph, p)
	assert(t.nasolabial, uid)
	local f = t.fitHair
	if f and f.grade then
		assert(codes[f.grade], uid)
		seen[f.grade] = true
		local roots = Blend.roots(f)
		for i = 0, 15 do
			local y, width = roots(i * math.pi / 8)
			assert(y >= -0.20 and width > 0 and y + width < 0.410, uid)
		end
	end
	if f and f.waves then
		assert(f.category == "b" and not f.crop, uid)
		seen.waves = true
		-- The full-size skin includes the shaped jaw. Building the distant
		-- face before the locks must not displace or detach their roots.
		t.hairRoots = Blend.roots(f)
		t.rootStrength, t.rootTone, t.complexion = 0.68, p.hair, p.skin
		local scale = 0.638
		G.build(Mesh.new(), t, scale, false)
		G.build(Mesh.new(), t, scale, true)
		local mesh = Mesh.new()
		G.custom(mesh, t, scale)
		local warp = mesh.warp
		Blend.follicles(mesh, t, scale, p.hair, nil, 320)
		assert(mesh.warp == warp and #mesh.faces > 0, uid)
		local nape, forehead = false, false
		-- A skin fade starts above head-local zero. Measure the nape in its own band.
		local floor, span = t.hairRoots(math.pi)
		local napeLimit = scale * (floor + span + 0.006)
		for _, tri in mesh.faces do
			local a, b = mesh.points[tri[1]].p, mesh.points[tri[3]].p
			local root = (a + b) * 0.5
			local length = (mesh.points[tri[2]].p - root).Magnitude / scale
			assert(length > 0 and length < 0.04, uid)
			nape = nape or (root.Y < napeLimit and root.Z > 0.045)
			forehead = forehead or (root.Y > 0.060 and root.Z < -0.035)
		end
		assert(nape and forehead, uid)
	end
	local letter = if f then codes[f.grade] or "x" else "o"
	if f and f.crop then
		letter = string.upper(letter)
	end
	table.insert(chars, letter)
end
for grade in codes do
	assert(seen[grade], grade)
end
assert(seen.waves, "No short wave profiles")
return table.concat(chars)
