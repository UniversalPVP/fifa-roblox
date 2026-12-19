-- Studio Play. Evaluate the production recipe for every UID, including the
-- no-photo and hand-authored exceptions. Discard each numerical mesh after
-- inspection. Actual engine asset binding is checked by studio-hair-coverage.
local S = game.ReplicatedStorage.PleinAxe
local P = require(S.ClubPortraits)
local Geo = require(S.FootballerFaceGeometry)
local Hair = require(S.FootballerHair)
local Mesh = require(S.GarmentMesh)
local result =
	{ actors = 0, meshes = 0, maxDetail = 0, maxWide = 0, detail = 0, wide = 0, failures = {}, moving = 0 }
local start = os.clock()
for uid in P.catalogue() do
	local ok, why = pcall(function()
		local p = P.get(uid)
		local t = Geo.clubHead(0, p.morph, p)
		t.complexion = p.skin
		t.hairRoots = Hair.roots(p.cut, t)
		if t.hairRoots and t.sections then
			t.rootStrength, t.rootTone = 0.98, p.hair
			Geo.build(Mesh.new(), t, 0.638, false)
		end
		for _, far in { false, true } do
			local mesh = Mesh.new()
			Hair.build(mesh, 0.638, far, t, p.hair, p.cut, 1, true)
			local count = #mesh.faces
			assert(count > 0 and count <= 20000 and #mesh.points < 60000, "triangles " .. count)
			assert(mesh.upper.Magnitude < 1 and mesh.lower.Magnitude < 1, "bounds")
			for _, pt in mesh.points do
				assert(pt.p.Magnitude < 1 and pt.normal.Magnitude < math.huge, "position")
				assert(
					not pt.axis or (not far and mesh.axes[pt.axis] and pt.weight > 0 and pt.weight <= 1),
					"weight"
				)
			end
			if far then
				result.maxWide = math.max(count, result.maxWide)
				result.wide += count
			else
				if next(mesh.axes) then
					result.moving += 1
				end
				result.maxDetail = math.max(count, result.maxDetail)
				result.detail += count
			end
			result.meshes += 1
		end
	end)
	if not ok then
		table.insert(result.failures, uid .. " " .. tostring(why))
		if #result.failures > 20 then
			break
		end
	end
	result.actors += 1
	if result.actors % 5 == 0 then
		workspace:SetAttribute("HairRosterProgress", result.actors)
		task.wait()
	end
end
result.seconds = os.clock() - start
return result
