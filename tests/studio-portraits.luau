-- Client Play: run on a local place. Read PortraitProgress and PortraitFailures on Workspace.
local root = game:GetService("ReplicatedStorage").PleinAxe
local Config = require(root.Config)
local Portraits = require(root.ClubPortraits)
local Design = require(root.PlayerDesign)
local Model = require(root.FootballerModel)
local owners, bindings = Portraits.catalogue()
local Http = game:GetService("HttpService")
local s = Config.newTeam("H", 1, 1, "4-3-3", { ["103"] = 2 })
assert(s[3].portraitId == 203 and s[3].clubIndex == 1, "Identité après transfert")
local data = Design.encode(Design.defaults(6))
local custom = Config.customizeCareerPlayer(
	s,
	Config.newBench("H", 1, 1),
	{ name = "Test", position = "BU", design = data, hairStyle = 3 }
)
assert(custom and not custom.portraitId and custom.design == data and custom.hairStyle == 3, "Identité carrière")
assert(
	Portraits.get(105).uid == "J370846" and Portraits.get(105) == Portraits.get(14410),
	"Sélection incohérente"
)
assert(Portraits.get(3006).uid == "J707447" and Portraits.get(4701).uid == "S047-23", "Homonymes")
assert(Portraits.get(1407).uid == "J1281422", "Nouvelle fiche absente")
local ids, used, failures, cuts, faces, maxTriangles = {}, {}, {}, {}, {}, 0
for id in owners do
	table.insert(ids, id)
end
table.sort(ids)
for slot, key in bindings do
	assert(owners[key], "Sans fiche " .. key)
	used[key] = slot
end
local function material(part, beard)
	local pilot = part.Parent:GetAttribute("SculptId") == "J1004725"
	if part.Name == "Visage sculpté" and part:GetAttribute("VertexPigment") then
		local mat = part:FindFirstChildOfClass("SurfaceAppearance")
		return mat
			and mat.Color == part.Color
			and (if pilot
				then mat.ColorMapContent ~= Content.none
					and mat.AlphaMode == Enum.AlphaMode.Overlay
					and part:GetAttribute("MicroNormal")
				else mat.ColorMapContent == Content.none)
			and part.TextureContent == Content.none
			and part:GetAttribute("Complexion") == -9 - beard
	end
	local mat = part:FindFirstChildOfClass("SurfaceAppearance")
	if part.Name == "Coiffure" then
		local c = part.Parent:FindFirstChild("Fibres")
		local a = c and c:FindFirstChildOfClass("SurfaceAppearance")
		if pilot then
			return a
				and mat
				and part.TextureContent == Content.none
				and mat.ColorMapContent ~= Content.none
				and mat.AlphaMode == Enum.AlphaMode.Overlay
				and mat.NormalMapContent ~= Content.none
				and mat.RoughnessMapContent ~= Content.none
				and mat.ColorMapContent == a.ColorMapContent
				and a.AlphaMode == Enum.AlphaMode.Transparency
				and a.Color == c.Color
		end
		return not mat
			and part.TextureContent ~= Content.none
			and (
				not c
				or (
					a
					and a.AlphaMode == Enum.AlphaMode.Transparency
					and a.ColorMapContent == part.TextureContent
					and a.Color == c.Color
				)
			)
	end
	return mat and mat.ColorMapContent ~= Content.none and mat.RoughnessMapContent ~= Content.none
end
local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local function check(id)
	local portrait = assert(Portraits.get(id), id)
	local slot = used[id] or owners[id] * 100 + 9
	local team, n = math.floor(slot / 100), slot % 100
	local p = if n <= 11 then Config.newTeam("H", team, 1, "4-3-3")[n] else Config.newBench("H", team, 1)[n - 11]
	if not used[id] then
		p.portraitId = id
	end
	p.matchKit = true
	local rig = Model.new(p)
	local model = rig.model
	Model.prepareDisplay(rig)
	Model.stand(rig, CFrame.new(0, 200, 0), 0.28)
	model.Parent = workspace
	local ok, err = pcall(function()
		assert(model:GetAttribute("PortraitKey") == id, id)
		local head = rig.head
		local finish = time() + 6
		local function ready()
			return (model:GetAttribute("SculptPending") or 0) == 0
				and material(head["Visage sculpté"], portrait.morph.beard - 1)
				and material(head.Coiffure)
				and head["Visage sculpté"]:FindFirstChild("BaseCou", true)
				and head["Visage distant"]:FindFirstChild("BaseCou", true)
				and not model:FindFirstChild("Cou sculpté")
		end
		repeat
			task.wait()
		until ready() or time() > finish
		assert(ready(), "Chargement " .. id)
		assert(head:GetAttribute("IntegratedNeck") and model:GetAttribute("SurfaceSource"), "Surface " .. id)
		assert(model:GetAttribute("ReferenceCm") or model:GetAttribute("DesignCm"), "Gabarit " .. id)
		assert(
			model:GetAttribute("HairStyle") == portrait.cut
				and model:GetAttribute("BeardStyle") == portrait.morph.beard - 1,
			id
		)
		local triangles = 0
		for _, part in model:GetDescendants() do
			assert(part.Name ~= "Volume de secours", "Secours " .. id)
			if part:IsA("MeshPart") then
				assert(part.MeshContent ~= Content.none and not part.CanCollide, part.Name .. " " .. id)
				local tris = part:GetAttribute("Triangles")
				assert(tris and tris > 0 and tris <= 20000, part.Name .. " " .. id)
				triangles += tris
			end
		end
		maxTriangles = math.max(maxTriangles, triangles)
		cuts[portrait.cut] = true
		faces[model:GetAttribute("FaceShape")] = true
	end)
	model:Destroy()
	assert(ok, tostring(err))
end
local t0 = time()
local first = workspace:GetAttribute("PortraitStart") or 1
local last = math.min(workspace:GetAttribute("PortraitEnd") or #ids, #ids)
local completed = first - 1
local laneCount = math.clamp(workspace:GetAttribute("PortraitLanes") or 1, 1, 6)
local lanes = laneCount
for lane = 1, laneCount do
	task.spawn(function()
		for j = first + lane - 1, last, laneCount do
			local ok, err = pcall(check, ids[j])
			if not ok then
				table.insert(failures, { ids[j], tostring(err):sub(1, 120) })
				workspace:SetAttribute("LastPortraitError", tostring(err):sub(1, 300))
				workspace:SetAttribute("PortraitFailures", Http:JSONEncode(failures))
			end
			completed += 1
			workspace:SetAttribute("PortraitProgress", completed)
			if #failures > 12 then
				break
			end
		end
		lanes -= 1
	end)
end
repeat
	task.wait()
until lanes == 0
return {
	first = first,
	last = workspace:GetAttribute("PortraitProgress"),
	total = #ids,
	assigned = count(bindings),
	uniqueInSquads = count(used),
	cuts = count(cuts),
	shapes = count(faces),
	maxTriangles = maxTriangles,
	failed = #failures,
	errors = failures,
	seconds = time() - t0,
}
