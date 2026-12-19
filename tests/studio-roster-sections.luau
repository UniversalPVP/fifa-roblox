-- Studio / server. Evaluate both surfaces of each identity, before
-- conversion to MeshPart. No replication of model data or raw images.
local S = game.ReplicatedStorage.PleinAxe
local G, W, P = require(S.FootballerFaceGeometry), require(S.GarmentMesh), require(S.ClubPortraits)
local owners, slots = P.catalogue()
local ids, used, prints = {}, {}, {}
local result =
	{ slots = 0, unique = 0, checked = 0, errors = 0, examples = {}, vertices = 0, maxDrift = 0, originals = 0 }
for slot, uid in slots do
	assert(P.key(slot) == uid and owners[uid], "Missing roster assignment")
	if not used[uid] then
		result.unique += 1
	end
	used[uid] = true
	result.slots += 1
end
for uid in owners do
	table.insert(ids, uid)
end
table.sort(ids)
local function shape(t, n)
	local mesh = W.new()
	G.build(mesh, t, 0.638, n == 18)
	local points = mesh.points
	-- The last cranial ring can sit below 0.25 on a short head. Ears
	-- follow it in the same mesh and have a separate topology.
	local bands = (mesh.earStart - 1) / n
	assert(bands % 1 == 0 and mesh.earStart + 2 * mesh.earStride == #points + 1, "ear boundary")
	local stop = (bands - 1) * n
	assert(bands > 10 and #mesh.faces < 20000, "rings")
	local key = {}
	for i = 1, stop do
		local a, b = points[i], points[i + n]
		assert(a.normal.Magnitude > 0.01, "normal " .. i)
		assert(a.p.Y < b.p.Y + 0.001, "fold " .. i)
		if i % 13 == 1 and n == 52 then
			table.insert(key, string.pack("<fff", a.p.X, a.p.Y, a.p.Z))
		end
	end
	result.vertices += stop
	if n == 52 then
		local signature = table.concat(key)
		assert(not prints[signature], "same vertices as " .. tostring(prints[signature]))
		prints[signature] = true
	end
	local widths = {}
	for _, height in { -0.245, -0.174, -0.132, -0.088, -0.043 } do
		local lo, hi = math.huge, -math.huge
		for j = 1, n do
			for i = j, stop, n do
				local a, b = points[i].p, points[i + n].p
				if a.Y <= height and b.Y > height then
					local p = a:Lerp(b, (height - a.Y) / (b.Y - a.Y))
					lo, hi = math.min(p.X, lo), math.max(p.X, hi)
					break
				end
			end
		end
		assert(hi - lo > 0.1 and hi - lo < 0.44, "width " .. height)
		table.insert(widths, hi - lo)
	end
	return widths
end
local function check(uid)
	local p = assert(P.get(uid), uid)
	local t = G.clubHead(1, p.morph, p)
	t.complexion = p.skin
	assert(t.contour and (t.sections or t.contour.cut > 0), "missing neck")
	if p.source == "O" then
		result.originals += 1
	end
	local near = shape(t, 52)
	local far = shape(t, 18)
	for i, w in near do
		local drift = math.abs(1 - far[i] / w)
		result.maxDrift = math.max(result.maxDrift, drift)
		assert(drift < 0.05, "LOD " .. i .. " " .. drift)
	end
	-- Mark the mesh only after all checks passed.
	result.checked += 1
end
for i, uid in ids do
	local ok, err = pcall(check, uid)
	if not ok then
		result.errors += 1
		if #result.examples < 16 then
			table.insert(result.examples, { uid, tostring(err):sub(-96) })
		end
	end
	if i % 3 == 0 then
		workspace:SetAttribute("SectionProgress", i)
		workspace:SetAttribute("SectionErrors", result.errors)
		task.wait()
	end
end
assert(result.slots == 3744 and result.unique == 3534 and #ids == 3967, "Coverage")
return result
