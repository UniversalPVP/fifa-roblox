-- Studio client. Use a loaded quick match. Clones remain outside Workspace.
local ReplayRig = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.ReplayRig)
local Face = require(game.ReplicatedStorage.PleinAxe.FootballerFace)
local result = { inset = 0, full = 0, blink = 0, expressions = 0, bound = 0 }
for _, source in workspace.PleinAxeArena.Footballers:GetChildren() do
	local original = source["Tête"].Expression.Transparency
	for _, full in { false, true } do
		local folder = Instance.new("Folder")
		local scene = { event = { fullScreen = full }, folder = folder, parts = {}, details = {}, rigs = {} }
		local rig = ReplayRig.clone({ model = source, name = source.Name, slot = 1 }, scene, 15)
		local head = rig.model["Tête"]
		if full then
			assert(
				not head:FindFirstChild("Visage distant")
					and head.Expression.Transparency == 0
					and head.Coiffure.Transparency == 0,
				"Couches du portrait plein écran"
			)
			result.full += 1
			local fibers = source["Tête"]:FindFirstChild("Fibres")
			assert(
				#scene.details == (if fibers then 5 else 4) and (not fibers or head.Fibres.Transparency == 0),
				"Attaches du portrait"
			)
			local pose = CFrame.new(7.5, 2.4, -11) * CFrame.Angles(0.13, 1.2, -0.08)
			scene.transforms = { [rig.indices[15]] = pose }
			ReplayRig.applyDetails(scene, rig.firstLink, rig.lastLink)
			for _, link in scene.details do
				local layer = scene.parts[link[1]]
				local offset = source["Tête"][layer.Name]:GetAttribute("PortraitBind")
				local expected = pose * offset
				local difference = expected:ToObjectSpace(scene.transforms[link[1]])
				local _, angle = difference:ToAxisAngle()
				assert(
					layer.Anchored and difference.Position.Magnitude < 0.00005 and math.abs(angle) < 0.001,
					"Raccord du replay " .. source.Name .. " / " .. layer.Name
				)
				result.bound += 1
			end
			local peak = 0
			for i = 0, 300 do
				Face.step(head, i / 60, 1 / 60, nil, false)
				peak = math.max(peak, -head.Expression.Base.Haut.Transform.Y)
			end
			assert(peak > 0.006, "Clignement absent")
			result.blink += 1
			local last = nil
			for _, mood in { "focus", "effort", "disappointed", "satisfied", "protest" } do
				Face.expression(head, mood)
				Face.step(head, 0, 1 / 60, nil, true)
				local brow = head.Expression.Base.Interne.Transform.Y
				assert(brow ~= last, "Expression figée")
				last = brow
				result.expressions += 1
			end
		else
			assert(
				not head:FindFirstChild("Expression")
					and not head:FindFirstChild("Fibres")
					and head["Visage distant"].Transparency == 0
					and head["Coupe distante"].Transparency == 0,
				"Couches de la vignette"
			)
			result.inset += 1
		end
		folder:Destroy()
	end
	assert(original == source["Tête"].Expression.Transparency, "Modification de la tête originale")
end
assert(result.inset == 22 and result.full == 22, "Deux équipes complètes")
return result
