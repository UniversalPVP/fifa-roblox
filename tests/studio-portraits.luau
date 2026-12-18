-- Run in Studio Play, Client, in tests/portraits.project.json. Reuses one test stand.
local root = game:GetService("ReplicatedStorage").PleinAxe
local Config = require(root.Config)
local Portraits = require(root.ClubPortraits)
local Design = require(root.PlayerDesign)
local Model = require(root.FootballerModel)
local actors, report, cuts, faces = {}, { players = 0, extras = 0, clubs = {}, maxTriangles = 0 }, {}, {}
local s = Config.newTeam("H", 1, 1, "4-3-3", { ["103"] = 2 })
assert(s[3].portraitId == 203 and s[3].clubIndex == 1, "Identité après transfert")
local data = Design.encode(Design.defaults(6))
local custom = Config.customizeCareerPlayer(
	s,
	Config.newBench("H", 1, 1),
	{ name = "Test", position = "BU", design = data, hairStyle = 3 }
)
assert(custom and not custom.portraitId and custom.design == data and custom.hairStyle == 3, "Identité carrière")
assert(not Portraits.get(801) and not Portraits.get(nil), "Profil appliqué hors sélection")
for i = 1, 7 do
	local count = 0
	for _, team in { Config.newTeam("H", i, 1, "4-3-3"), Config.newBench("H", i, 1) } do
		for _, p in team do
			if Portraits.get(p.portraitId) then
				table.insert(actors, p)
				count += 1
			end
		end
	end
	table.insert(report.clubs, count)
end
for k, n in { 1, 3, 4 } do
	local p = Config.newTeam("H", 2, 1, "4-3-3")[n]
	p.portraitId = -k
	table.insert(actors, p)
end
assert(#actors == 128, "Collection incomplète")
local function material(part)
	local mat = part:FindFirstChildOfClass("SurfaceAppearance")
	return mat and mat.ColorMapContent ~= Content.none and mat.RoughnessMapContent ~= Content.none
end
for j, p in actors do
	local id = p.portraitId
	local portrait = Portraits.get(id)
	local rig = Model.new(p)
	local model = rig.model
	Model.prepareDisplay(rig)
	Model.stand(rig, CFrame.new(0, 200, 0), 0.28)
	model.Parent = workspace
	local head = rig.head
	local finish = time() + 6
	local function ready()
		return (model:GetAttribute("SculptPending") or 0) == 0
			and material(head["Visage sculpté"])
			and material(head.Coiffure)
			and material(model["Cou sculpté"])
	end
	repeat
		task.wait()
	until ready() or time() > finish
	assert(ready(), "Chargement " .. id)
	assert(
		model:GetAttribute("HairStyle") == portrait.cut
			and model:GetAttribute("BeardStyle") == portrait.morph.beard - 1,
		tostring(id)
	)
	local triangles = 0
	for _, part in model:GetDescendants() do
		assert(part.Name ~= "Volume de secours", "Secours " .. id)
		if part:IsA("MeshPart") then
			assert(part.MeshContent ~= Content.none, part.Name .. " " .. id)
			local n = part:GetAttribute("Triangles")
			assert(n and n > 0 and n <= 20000, part.Name .. " " .. id)
			triangles += n
		end
	end
	report.maxTriangles = math.max(report.maxTriangles, triangles)
	cuts[portrait.cut] = true
	faces[Design.encode(portrait.morph)] = true
	if id < 0 then
		report.extras += 1
	else
		report.players += 1
	end
	model:Destroy()
	workspace:SetAttribute("PortraitCheck", j)
end
local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
report.cuts, report.designs = count(cuts), count(faces)
assert(report.players == 125 and report.extras == 3 and report.designs == 128, "Doublon ou mauvais effectif")
return report
