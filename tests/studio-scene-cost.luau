local r = {}
local arena = workspace.PleinAxeArena
for _, container in { arena, arena.Footballers, arena.Enceinte, arena.Enceinte.Spectators } do
	local rec = {
		parts = 0,
		shadow = 0,
		touch = 0,
		query = 0,
		collide = 0,
		mesh = 0,
		anim = 0,
		bones = 0,
		groups = 0,
		light = 0,
	}
	for _, p in container:GetDescendants() do
		if p:IsA("BasePart") then
			rec.parts += 1
			if p.CastShadow then
				rec.shadow += 1
			end
			if p.CanCollide then
				rec.collide += 1
			end
			if p.CanQuery then
				rec.query += 1
			end
			if p.CanTouch then
				rec.touch += 1
			end
			if p:IsA("MeshPart") then
				rec.mesh += 1
			end
		elseif p:IsA("Bone") then
			rec.bones += 1
		elseif p:IsA("Light") then
			rec.light += 1
		elseif p:IsA("Animator") then
			rec.anim += 1
		elseif p:GetAttribute("Origin") then
			rec.groups += 1
		end
	end
	r[container.Name] = rec
end
local sas = game:GetService("SceneAnalysisService")
local t = sas:GetTriangleCompositionAsync()
r.tris = t.Sizes
for _, v in t.Children do
	r[v.Name] = v.Sizes
end
r.camera = tostring(workspace.CurrentCamera.CFrame)
return r
