-- Studio Play, client or server. Run in a task (two meshes per directional cut).
local S = game.ReplicatedStorage.PleinAxe
local Portraits = require(S.ClubPortraits)
local Geo = require(S.FootballerFaceGeometry)
local Shapes = require(S.HairMeasures)
local Hair = require(S.FootballerHair)
local Flow = require(S.HairFlow)
local Mesh = require(S.GarmentMesh)
local dedicated = { J342229 = true, J418560 = true, J1390649 = true, ["S137-07"] = true }
local examples = { J1002283 = 1, J1002127 = 2, J100148 = 3, J1000777 = 4 }
local result = {
	total = 0,
	preserved = 0,
	noPhoto = 0,
	classed = 0,
	measured = 0,
	recipes = 0,
	directional = 0,
	near = 0,
	far = 0,
	examples = 0,
	types = {},
	grades = {},
	crops = 0,
}
local seen = {}
for uid in Portraits.catalogue() do
	local p = Portraits.get(uid)
	result.total += 1
	if result.total % 8 == 0 then
		task.wait()
	end
	local raw = Shapes[uid]
	if not raw then
		assert(not p.fitHair, uid)
		if dedicated[uid] then
			result.preserved += 1
		else
			result.noPhoto += 1
		end
		continue
	end
	local t = Geo.clubHead(0, p.morph, p)
	t.complexion = p.skin
	local f = t.fitHair
	assert(#raw == 17 and f and f.cut == p.cut and f.category == string.sub(raw, 1, 1), uid)
	result.classed += 1
	if raw:sub(2) ~= string.rep("M", 16) then
		result.measured += 1
	end
	if not seen[raw] then
		seen[raw] = true
		result.recipes += 1
	end
	if examples[uid] then
		assert(f.direct and f.kind == examples[uid] and not f.mirror, uid)
		result.examples += 1
	end
	local grade = f.grade or "kept"
	result.grades[grade] = (result.grades[grade] or 0) + 1
	if f.crop then
		result.crops += 1
	end
	t.hairRoots = Hair.roots(p.cut, t)
	for step = 1, 16 do
		local y = t.hairRoots(step * math.pi / 8)
		assert(math.abs(y) < 1, uid)
	end
	if not t.flow then
		continue
	end
	result.directional += 1
	local k = tostring(t.flow.kind)
	result.types[k] = (result.types[k] or 0) + 1
	for _, far in { false, true } do
		local mesh = Mesh.new()
		Flow.build(mesh, 0.638, far, t, p.hair)
		local tris = #mesh.faces
		assert(tris > 0 and tris < 20000 and mesh.lower.Magnitude < 1 and mesh.upper.Magnitude < 1, uid)
		for _, pt in mesh.points do
			assert(pt.p.Magnitude < 1 and pt.normal.Magnitude < math.huge, uid)
		end
		local key = if far then "far" else "near"
		result[key] = math.max(result[key], tris)
	end
end
assert(
	result.total == 3967 and result.classed == 3562 and result.examples == 4 and result.preserved == 4,
	"coverage"
)
return result
