-- Client. Compare real samples of a moving player and ball against replay playback
-- before culling. Separate from timing tests as a second recorder is used here.
local root = workspace.PleinAxeArena
local replay = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.Replay).new()
local original, hems = {}, {}
local start = os.clock()
local track
repeat
	game:GetService("RunService").RenderStepped:Wait()
	local t = os.clock() - start
	replay:record(t, root.Ball, root.Footballers, nil)
	if not track then
		for _, candidate in replay.tracks do
			if candidate.model == root.Footballers.H11 then
				track = candidate
			end
		end
	end
	local h = replay.buffer
	if not original[h.head] then
		local row = { root.Ball.CFrame }
		for index, part in track.poses do
			row[index + 1] = part.CFrame
		end
		original[h.head] = row
		hems[h.head] = assert(track.hem, "Ourlet manquant").Transform
	end
until os.clock() - start > 2.15
local history = replay.buffer
local from, to = history:oldestTime(), history:latestTime()
local indices = {}
for pose in track.poses do
	indices[pose] = pose + 1
end
-- Replay:play decodes roots. Visible limbs are decoded only by :draw after
-- camera culling. Render into an isolated WorldModel without moving live actors.
local world = Instance.new("WorldModel")
local model = Instance.new("Model")
model.Parent = world
local parts = {}
for i = 1, #original[history.head] do
	local p = Instance.new("Part")
	p.Anchored, p.Parent = true, model
	parts[i] = p
end
local render = {
	world = world,
	drawParts = {},
	drawFrames = {},
	actors = {},
	parts = parts,
	ballEnd = 1,
	ballDetails = 0,
	start = 0,
	duration = 2.54,
	from = from,
	to = to,
	impact = to - 0.20,
	left = {},
	right = {},
	transforms = {},
	visible = {},
	rigs = {
		{
			slot = track.slot,
			indices = indices,
			model = model,
			first = 2,
			last = #parts,
			pose = {},
			firstLink = 1,
			lastLink = 0,
		},
	},
}
replay.render, replay.presentation = render, { fullScreen = true }
local prev, count, maxP, maxR = 0, 0, 0, 0
local hemPosition, hemAxis = 0, 0
for i = 0, 150 do
	local _, _, _, v = replay:play(i / 60, 1 / 60)
	assert(v.sampleTime > prev, "Non-monotonic sample")
	prev = v.sampleTime
	local at = render.transforms[2].Position
	replay:draw({ CFrame = CFrame.lookAt(at + Vector3.zAxis * 6, at), FieldOfView = 50 }, 16 / 9)
	assert(render.rigs[1].onScreen, "H11 invisible")
	local a, b, u = history:bracket(prev)
	local expected = hems[a]:Lerp(hems[b], u)
	local captured = history
		:readHem(render.hemLeft, track.slot)
		:Lerp(history:readHem(render.hemRight, track.slot), render.hemAlpha)
	hemPosition = math.max(hemPosition, (expected.Position - captured.Position).Magnitude)
	hemAxis = math.max(
		hemAxis,
		(expected.UpVector - captured.UpVector).Magnitude,
		(expected.LookVector - captured.LookVector).Magnitude
	)
	for index, frame in original[a] do
		local desired = frame:Lerp(original[b][index], u)
		local actual = render.transforms[index]
		maxP = math.max(maxP, (actual.Position - desired.Position).Magnitude)
		maxR = math.max(
			maxR,
			(actual.LookVector - desired.LookVector).Magnitude,
			(actual.UpVector - desired.UpVector).Magnitude
		)
		count += 1
	end
end
world:Destroy()
local distance = (original[history.head][1].Position - original[1][1].Position).Magnitude
assert(distance > 3, "Test needs a moving ball")
assert(hemPosition < 0.0005 and hemAxis < 0.001, "Dérive du tissu")
assert(maxP < 0.001 and maxR < 0.001, "Pose drift")
return {
	sampleCount = history.count,
	hemPosition = hemPosition,
	hemAxis = hemAxis,
	compared = count,
	distance = distance,
	maxPositionError = maxP,
	maxAxisError = maxR,
}
