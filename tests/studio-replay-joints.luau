-- Studio Play Solo client. Run separately from the frame timing probe.
-- Test immediately after RenderStep, including the first frame back in play.
local run = game:GetService("RunService")
local ui = game.Players.LocalPlayer.PlayerGui.PleinAxeReplayUI.PleinEcran
local limit = os.clock() + 16
repeat
	run.RenderStepped:Wait()
until ui.Visible or os.clock() > limit
assert(ui.Visible, "Pas de replay plein écran")
local clips, copies = workspace.PleinAxeReplay, workspace["Doublures du ralenti"]
local ball = assert(clips:FindFirstChildWhichIsA("BasePart"))
local result = { frames = 0, anchored = 0, joints = 0, panels = 0, radius = 0, drift = 0, ballVisible = 0 }
for _, copy in copies:GetChildren() do
	local head = assert(copy:FindFirstChild("Tête"))
	assert(
		not head:FindFirstChild("Visage distant")
			and head.Expression.Transparency == 0
			and head["Visage sculpté"].Transparency == 0,
		"Portrait absent du ralenti"
	)
	local render = assert(copy:FindFirstChild("Rendu"), copy.Name)
	assert(render:IsA("Humanoid") and not render.EvaluateStateMachine, "État actif sur une copie")
end
-- Inspect the deforming kit itself. Welds alone also pass on a frozen mesh.
local poses, changed = {}, {}
result.printed, result.animated, result.hems = 0, 0, 0
for _, copy in copies:GetChildren() do
	local shirt = assert(copy:FindFirstChild("Maillot sculpté"), copy.Name)
	assert(shirt.TextureContent ~= Content.none and shirt:GetAttribute("PrintKey"), "Flocage absent")
	assert(copy["Short à empiècements"].TextureContent == shirt.TextureContent, "Texture du short absente")
	if shirt:GetAttribute("PrintDesign") ~= 0 then
		assert(shirt:GetAttribute("PrintNumber") == copy:GetAttribute("Number"), "Numéro du ralenti")
		result.printed += 1
	end
	for _, part in copy:GetDescendants() do
		if part:IsA("Bone") and part:GetAttribute("RelativeLimb") then
			poses[part] = part.Transform
		end
	end
end
local links, parts = {}, {}
for _, group in { copies, clips } do
	for _, item in group:GetDescendants() do
		if item:IsA("WeldConstraint") then
			local a, b = item.Part0, item.Part1
			assert(a and b and item.Active, "Liaison inactive")
			result.joints += 1
			table.insert(links, { a, b, a.CFrame:ToObjectSpace(b.CFrame) })
			if a == ball then
				result.panels += 1
				result.radius = math.max(result.radius, (a.Position - b.Position).Magnitude)
			end
		elseif item:IsA("BasePart") then
			assert(not item.CanCollide and not item.CanTouch and not item.CanQuery, "Copie physique")
			assert(item.AssemblyRootPart and item.AssemblyRootPart.Anchored, "Pièce libre " .. item.Name)
			if group == copies then
				table.insert(parts, item)
			end
			if item.Anchored then
				result.anchored += 1
			end
		end
	end
end
assert(result.panels > 0 and result.radius > 0.2 and result.radius < 0.3, "Ballon incomplet ou déformé")
assert(result.joints > result.panels, "Équipements non liés")
repeat
	local _, visible = workspace.CurrentCamera:WorldToViewportPoint(ball.Position)
	if visible then
		result.ballVisible += 1
	end
	for _, item in links do
		local expected = item[1].CFrame * item[3]
		result.drift = math.max(result.drift, (expected.Position - item[2].Position).Magnitude)
	end
	for bone, initial in poses do
		if
			not changed[bone]
			and not bone.Transform:FuzzyEq(initial, if bone.Name == "Ourlet" then 0.0002 else 0.02)
		then
			changed[bone] = true
			result.animated += 1
			if bone.Name == "Ourlet" then
				result.hems += 1
			end
		end
	end
	result.frames += 1
	run.RenderStepped:Wait()
until not ui.Visible or os.clock() > limit
assert(result.printed > 0 and result.animated > 0, "Tenue absente ou figée")
assert(result.drift < 0.005, "Dérive des raccords " .. result.drift)
assert(result.ballVisible > 0 and not ui.Visible and not clips.Parent, "Sortie ou cadrage invalide")
for _, item in parts do
	assert(not item.Parent or item.Position.Y < -200, "Équipement encore sur le terrain " .. item.Name)
end
return result
