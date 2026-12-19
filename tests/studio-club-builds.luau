-- Client. Inspect the built mesh widths, not just tailoring inputs.
-- Compare the visible rig with the driver's scale used by replays.
local S = game.ReplicatedStorage.PleinAxe
local C, F = require(S.Config), require(S.FootballerModel)
local G, W, P = require(S.FootballerFaceGeometry), require(S.GarmentMesh), require(S.ClubPortraits)
local out = {}
local function verifySculpt(id)
	local p = P.get(id)
	local d = table.clone(p.morph)
	d.jaw, d.cheek, d.neck, d.iris, d.mouth, d.eyeSize, d.hairLift = 1, 21, 21, 1, 1, 1, 21
	local a, b = G.clubHead(1, nil, p), G.clubHead(373, d, p)
	assert(a.sculptId == id and a.key == b.key and not G.clubHead(1, d, nil).sculptId, "Sculpt binding")
	local g, h = W.new(), W.new()
	G.build(g, a, 0.638, false)
	G.build(h, b, 0.638, false)
	assert(#g.points == #h.points and #g.points > 1000, "Topology")
	for i, pt in g.points do
		assert(pt.p == h.points[i].p, "Editor altered roster sculpt at " .. i)
	end
	return #g.points
end
for i, id in { "J1390649", "J342229", "S137-07", "J418560" } do
	local club = ({ "ENC", "ENC", "POR", "WES" })[i]
	local tid
	for idx, cl in C.Clubs do
		if cl.code == club then
			tid = idx
		end
	end
	assert(tid, "Équipe manquante")
	local actor = C.newTeam("H", tid, 1, "4-3-3")[({ 11, 10, 9, 10 })[i]]
	actor.matchKit = true
	local r = F.new(actor)
	local model = r.model
	local start = os.clock()
	repeat
		task.wait()
	until (model:GetAttribute("SculptPending") or 0) == 0 or os.clock() - start > 4
	local uid = model:GetAttribute("PortraitKey")
	table.insert(out, {
		player = actor.name,
		slot = actor.index,
		number = actor.number,
		club = club,
		key = uid or "no",
		cut = model:GetAttribute("HairStyle"),
		match = uid == id,
		loaded = not model:FindFirstChild("Volume de secours", true),
	})
	local x = out[i]
	x.cm, x.kg = model:GetAttribute("ReferenceCm"), model:GetAttribute("ReferenceKg")
	assert(x.cm == ({ 178, 178, 185, 195 })[i] and x.kg == ({ 68, 75, 80, 94 })[i], id)
	local driver = F.new(actor, true)
	x.scale, x.driver = model:GetScale(), driver.model:GetScale()
	assert(math.abs(x.scale - x.cm / 182) < 0.0001 and x.driver == x.scale, id .. " mismatch")
	driver.model:Destroy()
	x.chest, x.width = r.body.chest, r.body.width
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			assert(not part.CanCollide, id)
			if part.Name == "Bras continu" or part.Name == "Manche longue" then
				x.arm = math.max(x.arm or 0, part.Size.X)
			elseif part.Name == "Maillot sculpté" then
				x.shirt = part.Size.X
			end
		end
	end
	assert(x.arm and x.shirt and x.arm / x.scale < 0.219, id .. " arm")
	if i == 2 then
		assert(r.head:GetAttribute("SculptId") == id, id)
		x.directPoints = verifySculpt(id)
	end
	model:Destroy()
	assert(out[i].match and out[i].loaded and out[i].cut == ({ 99, 57, 34, 106 })[i], id)
end
assert(out[1].scale == out[2].scale and out[1].chest < out[2].chest, "Different builds at the same height")
return out
