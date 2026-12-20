-- Client. Bake both resolutions and inspect the texture binding, not only the index.
local S = game.ReplicatedStorage.PleinAxe
local D, F, I = require(S.PlayerDesign), require(S.FootballerModel), require(S.PlayerIdentity)
local results = { loaded = 0, combs = 0, atlas = 0, max = 0, wideMax = 0 }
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
	assert(
		material
			and material.AlphaMode == Enum.AlphaMode.Overlay
			and material.ColorMapContent ~= Content.none
			and material.NormalMapContent ~= Content.none
			and material.RoughnessMapContent ~= Content.none
			and hair.TextureContent == Content.none
			and hair:GetAttribute("HairFibers")
			and hair.Material == Enum.Material.Fabric,
		"Base " .. cut
	)
	local c = head:FindFirstChild("Fibres")
	if c then
		local effect = c:FindFirstChildOfClass("SurfaceAppearance")
		assert(
			effect
				and effect.ColorMapContent == material.ColorMapContent
				and effect.AlphaMode == Enum.AlphaMode.Transparency
				and effect.RoughnessMapContent ~= Content.none
				and effect.Color == c.Color
				and c.MeshContent ~= Content.none,
			"Mèches " .. cut
		)
		results.combs += 1
	end
	local sheet = material.ColorMapContent.Object
	assert(sheet and sheet:IsA("EditableImage") and sheet.Size.X >= 512, "Découpe " .. cut)
	local half = sheet.Size.Y / 2
	local x = sheet.Size.X
	local sample = sheet:ReadPixelsBuffer(Vector2.new(0, math.floor(half * 1.5)), Vector2.new(x, 1))
	local opaque = sheet:ReadPixelsBuffer(Vector2.new(0, math.floor(half * 0.5)), Vector2.new(x, 1))
	for block = 0, 7 do
		local dark, clear = false, false
		for u = x * block / 8, x * (block + 1) / 8 - 1 do
			assert(buffer.readu8(opaque, u * 4 + 3) < 255, "Pigment du cuir chevelu masqué")
			local alpha = buffer.readu8(sample, u * 4 + 3)
			dark = dark or alpha >= 170
			clear = clear or alpha <= 30
		end
		assert(dark and clear, "Découpe de fibre absente")
	end
	if sheet.Size == Vector2.new(1024, 448) then
		results.atlas += 1
	end
	results.max =
		math.max(results.max, hair:GetAttribute("Triangles") + (if c then c:GetAttribute("Triangles") else 0))
	assert(results.max <= 19750, "Budget combiné")
	results.wideMax = math.max(results.wideMax, remote:GetAttribute("Triangles"))
	results.loaded += 1
	model:Destroy()
	workspace:SetAttribute("HairProgress", cut)
end
return results
