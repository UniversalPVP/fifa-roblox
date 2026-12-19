-- Studio client. Follow H11 closely in a running quick match.
-- Compare both thighs, both upper arms and the free jersey hem with
-- the live driver frame after the presentation has been sampled.
local run = game:GetService("RunService")
local actor = workspace.PleinAxeArena.Footballers.H11
local root = actor.PrimaryPart
local samples, fitted = {}, {}
local frames, moving = 0, 0
local head = actor["Tête"]
local bound, maxDrift, maxAngle = 0, 0, 0
local layers = {}
for _, layer in head:GetChildren() do
	if layer:GetAttribute("PortraitLayer") then
		assert(layer.Anchored, layer.Name)
		layers[layer] = assert(layer:GetAttribute("PortraitBind"))
	end
end
local last = root.Position
run:BindToRenderStep("Test raccords", Enum.RenderPriority.Last.Value + 55, function()
	frames += 1
	if (root.Position - last).Magnitude > 0.004 then
		moving += 1
	end
	last = root.Position
	if head.Expression.Transparency == 0 then
		for layer, offset in layers do
			local delta = (head.CFrame * offset):ToObjectSpace(layer.CFrame)
			local _, angle = delta:ToAxisAngle()
			maxDrift = math.max(maxDrift, delta.Position.Magnitude)
			maxAngle = math.max(maxAngle, math.abs(angle))
			bound += 1
		end
	end
	for _, garment in { "Short à empiècements", "Maillot sculpté" } do
		for _, bone in actor[garment].Base:GetChildren() do
			if not bone:GetAttribute("FitPivot") then
				continue
			end
			local limb = actor[bone:GetAttribute("RelativeLimb")]
			local delta = root.CFrame:ToObjectSpace(limb.CFrame)
			local _, angle = delta.Rotation:ToObjectSpace(bone.Transform.Rotation):ToAxisAngle()
			local errorAngle = math.deg(math.abs(angle))
			table.insert(samples, errorAngle)
			if limb ~= root then
				table.insert(fitted, errorAngle)
			end
		end
	end
end)
task.wait(3.2)
run:UnbindFromRenderStep("Test raccords")
table.sort(samples)
table.sort(fitted)
assert(actor["Tête"]["Visage sculpté"].Transparency == 0, "Cadrer H11 en gros plan")
assert(moving > 20 and #samples == 5 * frames, "Course ou articulation absente")
assert(bound > 80 and maxDrift < 0.0001 and maxAngle < 0.001, "Décalage des surfaces du visage")
assert(#fitted == 4 * frames and fitted[math.ceil(#fitted * 0.95)] < 1, "Retard du short ou des manches")
return {
	bound = bound,
	maxDrift = maxDrift,
	maxAngle = maxAngle,
	pivotP95 = fitted[math.ceil(#fitted * 0.95)],
	pivotMax = fitted[#fitted],
	frames = frames,
	moving = moving,
	measures = #samples,
	p95 = samples[math.ceil(#samples * 0.95)],
	max = samples[#samples],
}
