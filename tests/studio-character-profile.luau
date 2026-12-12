-- Run on the Studio client during a live match, after loading and without capture.
local players = workspace.PleinAxeArena.Footballers
local result = { actors = #players:GetChildren(), parts = 0, meshes = 0, bones = 0, triangles = 0 }
for _, p in players:GetDescendants() do
	if p:IsA("BasePart") then
		result.parts += 1
	end
	if p:IsA("MeshPart") then
		result.meshes += 1
		result.triangles += p:GetAttribute("Triangles") or 0
	end
	if p:IsA("Bone") then
		result.bones += 1
	end
end
assert(result.actors == 22, "Deux équipes complètes nécessaires")
local v = workspace.CurrentCamera.ViewportSize
result.size = tostring(v)
local frames = {}
local spikes = 0
for i = 1, 300 do
	local dt = game:GetService("RunService").RenderStepped:Wait() * 1000
	frames[i] = dt
	if dt > 33.333 then
		spikes += 1
	end
end
table.sort(frames)
result.p50 = frames[150]
result.p95 = frames[285]
result.peak = frames[300]
result.over33 = spikes
return result
