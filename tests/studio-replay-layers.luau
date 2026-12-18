-- Client. Start before the Studio shot fixture. Sample every live layer after camera and LOD.
local arena = workspace.PleinAxeArena
local ui = game.Players.LocalPlayer.PlayerGui.PleinAxeReplayUI.PleinEcran
local actors = {}
for _, group in { arena.Footballers, arena.Officiels } do
	for _, model in group:GetChildren() do
		local head = assert(model:FindFirstChild("Tête"))
		local layers = {}
		for _, part in head:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(layers, part)
			end
		end
		table.insert(
			actors,
			{ shirt = assert(model:FindFirstChild("Maillot sculpté")), head = head, layers = layers }
		)
	end
end
local result = { frames = 0, hidden = 0, visible = 0, leaks = 0, exposed = 0, stuck = 0 }
local limit = os.clock() + 14
local run = game:GetService("RunService")
repeat
	run.RenderStepped:Wait()
until ui.Visible or os.clock() > limit
assert(ui.Visible, "Pas de replay")
repeat
	result.frames += 1
	for _, a in actors do
		if a.shirt.LocalTransparencyModifier == 1 then
			result.hidden += 1
			local _, inView = workspace.CurrentCamera:WorldToViewportPoint(a.head.Position)
			if inView then
				result.visible += 1
			end
			for _, part in a.layers do
				if part.Transparency < 1 and part.LocalTransparencyModifier < 1 then
					result.leaks += 1
					if inView then
						result.exposed += 1
					end
					break
				end
			end
		end
	end
	run.RenderStepped:Wait()
until not ui.Visible or os.clock() > limit
for _, a in actors do
	for _, part in a.layers do
		if part.LocalTransparencyModifier ~= 0 then
			result.stuck += 1
		end
	end
end
assert(result.frames > 0 and result.visible > 0 and not ui.Visible, "Ralenti incomplet")
assert(result.stuck == 0 and result.leaks == 0, game.HttpService:JSONEncode(result))
return result
