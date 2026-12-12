-- Client. Run before the test shot or before scoring in a regular match.
local ui = game.Players.LocalPlayer.PlayerGui.PleinAxeReplayUI
local run = game.RunService
local limit = os.clock() + 17
local function active()
	return ui.PleinEcran.Visible or ui.Fenetre.Visible
end
repeat
	run.RenderStepped:Wait()
until active() or os.clock() > limit
assert(active(), "Pas de replay")
local t = os.clock()
local folder = if ui.PleinEcran.Visible
	then workspace.PleinAxeReplay
	else ui.Fenetre.Ralenti["Terrain du ralenti"].PleinAxeReplay
local result = {
	kind = folder:GetAttribute("Kind"),
	models = #folder:GetChildren(),
	samples = folder:GetAttribute("SampleCount"),
	entry = 0,
	peak = 0,
	exit = 0,
}
local frames = {}
local ball = assert(folder:FindFirstChildWhichIsA("BasePart"), "Balle absente")
local start = ball.Position
result.distance = 0
repeat
	local dt = run.RenderStepped:Wait() * 1000
	if os.clock() - t < 0.45 or #frames == 0 then
		result.entry = math.max(dt, result.entry)
	end
	result.peak = math.max(dt, result.peak)
	if ball:IsDescendantOf(folder) and folder.Parent then
		result.distance = math.max(result.distance, (ball.Position - start).Magnitude)
	end
	table.insert(frames, dt)
until not active() or os.clock() > limit
result.seconds = os.clock() - t
for _ = 1, 10 do
	result.exit = math.max(result.exit, run.RenderStepped:Wait() * 1000)
end
assert(not active() and not folder.Parent, "Replay encore actif")
table.sort(frames)
result.p95 = frames[math.ceil(#frames * 0.95)]
result.frames = #frames
return result
