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
local doubles = if ui.PleinEcran.Visible then workspace:FindFirstChild("Doublures du ralenti") else nil
local result = {
	kind = folder:GetAttribute("Kind"),
	models = #folder:GetChildren() + (if doubles then #doubles:GetChildren() else 0),
	samples = folder:GetAttribute("SampleCount"),
	entry = 0,
	peak = 0,
	exit = 0,
}
local frames, wide = {}, {}
result.over33 = 0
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
	if os.clock() - t < 1.5 then
		table.insert(wide, dt)
	end
	if dt > 1000 / 30 then
		result.over33 += 1
	end
until not active() or os.clock() > limit
result.seconds = os.clock() - t
if doubles then
	for _, model in doubles:GetChildren() do
		assert(model.PrimaryPart and model.PrimaryPart.Position.Y < -200, "Copie restée sur le terrain")
	end
end
-- Keep the historical ten-frame window. Also watch the next second
-- so a change cannot simply push disposal past the measured interval.
local post, elapsed = {}, 0
result.exitTrace, result.tail = {}, 0
repeat
	local dt = run.RenderStepped:Wait() * 1000
	elapsed += dt
	table.insert(post, dt)
	if #post <= 10 then
		result.exit = math.max(result.exit, dt)
		table.insert(result.exitTrace, math.round(dt * 10) / 10)
	else
		result.tail = math.max(result.tail, dt)
	end
until elapsed >= 1000 and #post >= 11
assert(not doubles or not doubles.Parent, "Doublures encore présentes après une seconde")
table.sort(post)
result.post95 = post[math.ceil(#post * 0.95)]
result.postFrames = #post
assert(not active() and not folder.Parent, "Replay encore actif")
table.sort(wide)
result.wide95 = wide[math.ceil(#wide * 0.95)]
result.wideFrames = #wide
table.sort(frames)
result.p95 = frames[math.ceil(#frames * 0.95)]
result.frames = #frames
return result
