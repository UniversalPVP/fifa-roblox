-- Client. Bake both resolutions and inspect the texture binding, not only the index.
local S = game.ReplicatedStorage.PleinAxe
local D, F, I = require(S.PlayerDesign), require(S.FootballerModel), require(S.PlayerIdentity)
local results = { loaded = 0, atlas = 0, max = 0, wideMax = 0 }
local d = D.defaults()
local draft = I.defaults(1)
draft.name = "Malo Arven"
for cut = 1, 120 do
	draft.hairStyle = cut
	if cut % 12 == 1 then
		d.skull, d.heightHead, d.slope = 3 + cut % 17, 4 + cut % 14, 1 + cut % 21
		d.temple, d.hairLift = 1 + cut % 20, 1 + cut % 21
	end
	draft.design = D.encode(d)
	local a = I.actor(draft)
	a.matchKit = true
	local player = F.new(a)
	local model, head = player.model, player.head
	local t = os.clock()
	repeat
		task.wait()
	until ((model:GetAttribute("SculptPending") or 0) == 0 and head.Coiffure:GetAttribute("HairFibers"))
		or os.clock() - t > 6
	assert(
		not model:FindFirstChild("Volume de secours", true) and (model:GetAttribute("SculptPending") or 0) == 0,
		"Coupe "
			.. cut
			.. " pending="
			.. tostring(model:GetAttribute("SculptPending"))
			.. " backup="
			.. tostring(model:FindFirstChild("Volume de secours", true))
			.. " elapsed="
			.. (os.clock() - t)
	)
	local hair, remote = head.Coiffure, head["Coupe distante"]
	assert(
		hair.MeshContent ~= Content.none
			and remote.MeshContent ~= Content.none
			and model:GetAttribute("HairStyle") == cut,
		"Forme " .. cut
	)
	local material = hair:FindFirstChildOfClass("SurfaceAppearance")
	if hair:GetAttribute("VertexPigment") then
		local sheet = hair.TextureContent.Object
		assert(
			not material
				and sheet
				and sheet:IsA("EditableImage")
				and sheet.Size.X >= 512
				and hair:GetAttribute("HairFibers")
				and hair.Material == Enum.Material.Fabric,
			"Fibres " .. cut
		)
	else
		assert(
			material and material.ColorMapContent ~= Content.none and material.RoughnessMapContent ~= Content.none,
			"Atlas " .. cut
		)
	end
	if hair:GetAttribute("HairFibers") == -3 then
		results.atlas += 1
	end
	results.max = math.max(results.max, hair:GetAttribute("Triangles"))
	results.wideMax = math.max(results.wideMax, remote:GetAttribute("Triangles"))
	results.loaded += 1
	model:Destroy()
	workspace:SetAttribute("HairProgress", cut)
end
return results
