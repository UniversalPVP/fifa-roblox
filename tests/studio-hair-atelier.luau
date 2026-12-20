-- Play, Client. The career actor goes through the production face and
-- GarmentMesh caches. No changes to the current player or saved identity.
local S = game.ReplicatedStorage.PleinAxe
local D, I = require(S.PlayerDesign), require(S.PlayerIdentity)
local Geo, Hair = require(S.FootballerFaceGeometry), require(S.FootballerHair)
local Model = require(S.FootballerModel)
local assets = game:GetService("AssetService")
local results = {
	styles = {},
	actors = 0,
	meshes = 0,
	vertices = 0,
	rootSamples = 0,
	maxNear = 0,
	maxFar = 0,
	restored = 0,
}

-- Try reading the finished local mesh. Some clients disallow converting
-- DataModel content back to editable data. Always check the generated
-- envelope and triangle count independently of this optional readback.
local function inspect(part, head, near)
	assert(part:IsA("MeshPart") and part.MeshContent ~= Content.none, part.Name)
	assert(not part:FindFirstChild("Volume de secours") and not part.CanCollide, part.Name)
	local center = head.CFrame:PointToObjectSpace(part.Position)
	local count = part:GetAttribute("Triangles")
	assert(count > 0 and count <= 20000 and center.Magnitude < 1 and part.Size.Magnitude < 2, part.Name)
	if near then
		results.maxNear = math.max(results.maxNear, count)
	else
		results.maxFar = math.max(results.maxFar, count)
	end
	results.meshes += 1
	local shape = { center = center, size = part.Size, triangles = count }
	if near and not results.readbackError then
		local ok, mesh = pcall(assets.CreateEditableMeshAsync, assets, part.MeshContent)
		if not ok or not mesh then
			results.readbackError = tostring(mesh or "Budget EditableMesh épuisé")
		else
			local ids = mesh:GetVertices()
			local points = table.create(#ids)
			for i, id in ids do
				points[i] = mesh:GetPosition(id) + center
			end
			mesh:Destroy()
			assert(#points > 0, "Aucun sommet")
			for _, point in points do
				assert(point.Magnitude < 1.5, "Sommet non fini ou hors de la tête")
			end
			shape.points = points
			results.vertices += #points
		end
	end
	return shape
end

local function build(style, design)
	local draft = I.defaults()
	draft.name, draft.hairStyle, draft.design = "Malo Arven", style, assert(D.encode(design))
	local actor = I.actor(assert(I.validate(draft)))
	local d = assert(D.decode(actor.design))
	local traits = Geo.clubHead(0, d)
	traits.sculpt, traits.complexion = true, actor.skin
	Hair.configure(style, traits, d)
	local roots = Hair.roots(style, traits)
	if roots then
		for i = 0, 31 do
			local y, width = roots(i * math.pi / 16)
			assert(math.abs(y) < 1 and (not width or math.abs(width) < 1), "Implantation " .. style)
			results.rootSamples += 1
		end
	end
	actor.matchKit = true
	local rig = Model.new(actor)
	local model, head = rig.model, rig.head
	local ok, result = pcall(function()
		local start = os.clock()
		while (model:GetAttribute("SculptPending") or 0) > 0 do
			assert(os.clock() - start < 10, "Attente du modèle " .. style)
			task.wait()
		end
		assert(model:GetAttribute("HairStyle") == style and not model:GetAttribute("PortraitKey"), "Carrière")
		local skin = head["Visage sculpté"]
		while not skin:GetAttribute("MicroNormal") and os.clock() - start < 10 do
			task.wait()
		end
		assert(
			skin:GetAttribute("CareerScalp")
				and skin.TextureContent == Content.none
				and skin:GetAttribute("MicroNormal")
				and skin:GetAttribute("PigmentOverlay")
				and skin:GetAttribute("SkinRelief")
				and skin:FindFirstChildOfClass("SurfaceAppearance").AlphaMode == Enum.AlphaMode.Overlay,
			"Dégradé caché par la texture du visage"
		)
		return {
			key = assert(traits.hairKey, "Clé de coiffure absente"),
			code = actor.design,
			near = inspect(head.Coiffure, head, true),
			far = inspect(head["Coupe distante"], head, false),
		}
	end)
	model:Destroy()
	assert(ok, tostring(result))
	results.actors += 1
	return result
end

local function differs(a, b)
	if
		a.triangles ~= b.triangles
		or (a.center - b.center).Magnitude > 1e-5
		or (a.size - b.size).Magnitude > 1e-5
	then
		return true
	end
	if a.points and b.points then
		if #a.points ~= #b.points then
			return true
		end
		for i, point in a.points do
			if (point - b.points[i]).Magnitude > 1e-5 then
				return true
			end
		end
	end
	return false
end

for i, style in { 24, 56, 61, 99, 117 } do
	local d = D.defaults(i)
	d.skull, d.heightHead = if i % 2 == 0 then 1 else 21, if i % 2 == 0 then 21 else 1
	local initial = build(style, d)
	local function extreme(n, grade, line)
		local edit = table.clone(d)
		edit.hairTop, edit.hairSides, edit.hairFade = n, n, n
		edit.hairCurl, edit.hairDensity = n, n
		edit.hairGrade, edit.hairLine = grade, line
		-- Keep the old lift slider and all colours neutral. Neither may
		-- conceal a regression where the new shape controls have no effect.
		return build(style, edit)
	end
	local low, high = extreme(1, 8, 2), extreme(21, 9, 5)
	assert(initial.key ~= low.key and low.key ~= high.key and high.key ~= initial.key, "Clé cache " .. style)
	assert(differs(low.near, high.near), "Géométrie inchangée " .. style)
	local reset = D.decode(high.code)
	for _, field in D.hair do
		reset[field[1]] = d[field[1]]
	end
	local restored = build(style, reset)
	assert(restored.code == initial.code and restored.key == initial.key, "Retour aux défauts " .. style)
	assert(not differs(initial.near, restored.near) and not differs(initial.far, restored.far), "Cache " .. style)
	results.restored += 1
	results.styles[tostring(style)] = {
		low = low.near.triangles,
		high = high.near.triangles,
		sizeDelta = (high.near.size - low.near.size).Magnitude,
		farChanged = differs(low.far, high.far),
	}
end
return results
