-- For the QA match only, outside replays and pauses. H05 is the fourth pilot.
local cam = workspace.CurrentCamera
local f = workspace.PleinAxeArena.Footballers
local m = f.H05
local h = m["Tête"]
local result = {}
local name = "LOD277"
local last = cam.FieldOfView
local d = 5
game.RunService:BindToRenderStep(name, Enum.RenderPriority.Last.Value + 14, function()
	cam.CFrame = CFrame.lookAt(h.Position + Vector3.new(0, d * 0.66, d * 0.75), h.Position)
	cam.FieldOfView = 36
end)
for _, dist in { 5, 22, 47, 85, 130, 45, 19, 4 } do
	d = dist
	task.wait(0.36)
	local t = {}
	for _, k in { "Coiffure", "Fibres", "Coupe distante" } do
		local p = h[k]
		table.insert(t, (1 - p.Transparency) * (1 - p.LocalTransparencyModifier))
	end
	table.insert(result, { dist, table.unpack(t) })
end
game.RunService:UnbindFromRenderStep(name)
cam.FieldOfView = last
return game.HttpService:JSONEncode(result)
