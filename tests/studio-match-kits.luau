-- Play Solo client after starting a quick match, or after dismissing a replay.
-- Run on a machine with Mesh / Image APIs enabled, once the lineup has settled.
local arena = workspace.PleinAxeArena
local inset = game.Players.LocalPlayer.PlayerGui.PleinAxeReplayUI.Fenetre.Ralenti["Terrain du ralenti"]
assert(
	not workspace:FindFirstChild("Doublures du ralenti")
		and not workspace:FindFirstChild("PleinAxeReplay")
		and not workspace:FindFirstChild("Préparation du ralenti"),
	"Replay toujours présent"
)
assert(#inset:GetChildren() == 0, "Incrustation non libérée")
local result = { actors = 0, meshes = 0, woven = 0, links = 0 }
for _, group in { arena.Footballers, arena.Officiels } do
	for _, actor in group:GetChildren() do
		assert(actor:GetAttribute("KitReady") and actor["Tête"]:GetAttribute("FaceSeed"), actor.Name)
		local render = assert(actor:FindFirstChild("Rendu"), actor.Name)
		assert(render:IsA("Humanoid") and not render.EvaluateStateMachine and not render.RequiresNeck, actor.Name)
		assert(
			not render.BreakJointsOnDeath and render.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None,
			actor.Name
		)
		local shirt, motors = 0, 0
		for _, item in actor:GetDescendants() do
			if item:IsA("BasePart") then
				assert(item.LocalTransparencyModifier == 0, item:GetFullName())
			end
			if item:IsA("MeshPart") then
				assert(item.MeshContent ~= Content.none, item:GetFullName())
				result.meshes += 1
				if item:GetAttribute("WovenDetail") then
					assert(item.TextureContent ~= Content.none, item:GetFullName())
					result.woven += 1
				end
				if item.Name == "Maillot sculpté" then
					shirt += 1
				end
			elseif item:IsA("WeldConstraint") then
				assert(item.Part0 and item.Part1 and item.Active, item:GetFullName())
				assert(item.Part0:IsDescendantOf(actor) and item.Part1:IsDescendantOf(actor), item:GetFullName())
				result.links += 1
			elseif item:IsA("Motor6D") then
				motors += 1
			end
		end
		assert(shirt == 1 and motors == 13, actor.Name)
		result.actors += 1
	end
end
assert(#arena.Footballers:GetChildren() == 22 and result.actors == 25, "Effectif incomplet")
return result
