-- Play Solo client. Run separately from the timing probe, before a goal.
-- Check after the game's camera update. Include both camera angles.
local run = game:GetService("RunService")
local ui = game.Players.LocalPlayer.PlayerGui.PleinAxeReplayUI.PleinEcran
local arena = workspace.PleinAxeArena
local actors = {}
for _, group in { arena.Footballers, arena.Officiels } do
	for _, model in group:GetChildren() do
		table.insert(actors, { model.PrimaryPart, assert(model:FindFirstChild("Maillot sculpté"), model.Name) })
	end
end
local limit = os.clock() + 16
repeat
	run.RenderStepped:Wait()
until ui.Visible or os.clock() > limit
assert(ui.Visible, "Pas de replay plein écran")
local folder = workspace.PleinAxeReplay
local copies = workspace["Doublures du ralenti"]
assert(folder:GetAttribute("EventId") == copies:GetAttribute("EventId"), "Copies d'un autre événement")
local result = { frames = 0, onScreen = 0, peakCopies = 0, mostUnmasked = 0 }
local ball = assert(folder:FindFirstChildWhichIsA("BasePart"), "Balle de replay absente")
local camera = workspace.CurrentCamera
repeat
	local live = 0
	for _, actor in actors do
		local _, inside = camera:WorldToViewportPoint(actor[1].Position)
		local mask = actor[2].LocalTransparencyModifier
		if inside then
			assert(mask == 1, "Doublon visible en replay " .. actor[2]:GetFullName())
			result.onScreen += 1
		elseif mask == 0 then
			live += 1
		end
	end
	local showing = 0
	for _, copy in copies:GetChildren() do
		if copy.PrimaryPart.Position.Y > -200 then
			showing += 1
		end
	end
	result.frames += 1
	result.peakCopies = math.max(result.peakCopies, showing)
	result.mostUnmasked = math.max(result.mostUnmasked, live)
	assert(ball:IsDescendantOf(workspace), "Balle du replay disparue")
	run.RenderStepped:Wait()
until not ui.Visible or os.clock() > limit
assert(not ui.Visible and not folder.Parent, "Sortie incomplète")
assert(result.peakCopies > 0 and result.onScreen > 0, "Cadrage sans personnages")
for _, actor in actors do
	assert(actor[2].LocalTransparencyModifier == 0, "Maillot encore masqué")
end
local t = os.clock()
local previous = #copies:GetChildren()
while copies.Parent and os.clock() < limit do
	for _, actor in copies:GetChildren() do
		assert(actor.PrimaryPart.Position.Y < -200, "Copie visible après replay")
	end
	run.RenderStepped:Wait()
	local nextCount = #copies:GetChildren()
	assert(nextCount <= previous and previous - nextCount <= 1, "Retrait groupé de copies")
	previous = nextCount
end
assert(not copies.Parent and previous == 0, "Copies non libérées")
result.retiredMs = math.round((os.clock() - t) * 1000)
return result
