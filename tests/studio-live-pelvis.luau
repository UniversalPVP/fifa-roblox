-- Studio client in a live quick match. Test the final bones after pose transport
-- and skinning rather than testing only the model generated on the server.
local group = workspace.PleinAxeArena.Footballers
local bones, initial, turns, count = {}, {}, {}, 0
for _, model in group:GetChildren() do
	local bone = model:FindFirstChild("Bassin", true)
	assert(bone and bone:IsA("Bone"), model.Name)
	bones[model.Name] = bone
	initial[model.Name] = bone.Transform
	turns[model.Name] = 0
	count += 1
end
assert(count == 22, "Vérifier après le chargement de l’effectif")
local start = os.clock()
local frames = 0
repeat
	game:GetService("RunService").RenderStepped:Wait()
	frames += 1
	for id, bone in bones do
		local _, angle = initial[id]:ToObjectSpace(bone.Transform):ToAxisAngle()
		turns[id] = math.max(turns[id], math.deg(math.abs(angle)))
	end
until os.clock() - start > 3
local active = 0
for _, degrees in turns do
	if degrees > 1 then
		active += 1
	end
end
assert(active > 0, "Aucun mouvement du bassin. Vérifier la phase de jeu.")
return { actors = count, active = active, frames = frames, degrees = turns }
