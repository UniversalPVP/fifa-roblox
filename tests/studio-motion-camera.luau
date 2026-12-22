-- Studio Client, solo session paused. The only ball is the paused match's
-- own local presentation, restored together with the camera after playback.
assert(not workspace:FindFirstChild("Plateau local"), "Attendre la fin de la lecture")
-- For the sprint and backwards control sequence run studio-stride-samples instead.
local stride = game.ReplicatedStorage:FindFirstChild("StrideQA287")
local full = stride and stride:GetAttribute("Full")
local gait = stride and stride:GetAttribute("Gait")
if gait then
	assert(stride:WaitForChild("gait510", 8), "Attendre la course")
end
if full then
	assert(stride:WaitForChild("full" .. full, 8), "Attendre les poses")
end
local source = stride or game.ReplicatedStorage:WaitForChild("PoseQA285", 5)
assert(source and (stride or source:FindFirstChild("p11_51")), "Lancer studio-motion-samples côté serveur")
local sharedCode = game.ReplicatedStorage.PleinAxe
local factory = require(sharedCode.FootballerModel)
local skeleton = require(sharedCode.FootballerSkeleton)
local faces = require(sharedCode.FootballerFace)
local team = require(sharedCode.Config).newTeam("H", 1, 1, "4-3-3")
local away = require(sharedCode.Config).newTeam("A", 2, -1, "4-3-3")
local stage = workspace.PleinAxeArena
local ball = stage.Ball
local cam = workspace.CurrentCamera
local run = game:GetService("RunService")
local saved, view, fov = ball.CFrame, cam.CFrame, cam.FieldOfView
local rigs, samples, hidden = {}, {}, {}
local layer = Instance.new("Folder")
layer.Name = "Plateau local"
local function decode(item)
	local str = item.Value:gsub("..", function(a)
		return string.char(tonumber(a, 16))
	end)
	local sample = { id = item:GetAttribute("Index"), mood = item:GetAttribute("Expression") }
	for i = 1, 16 do
		local x, y, z, a, b, c, d, e, f, g, h, j = string.unpack("<ffffffffffff", str, 1 + (i - 1) * 48)
		sample[i] = CFrame.new(x, y, z, a, b, c, d, e, f, g, h, j)
	end
	return sample
end
for _, entry in source:GetChildren() do
	local sample = decode(entry)
	if entry.Name:sub(1, 8) == "opponent" then
		sample.id += 11
	end
	samples[entry.Name] = sample
	if not rigs[sample.id] then
		local player = team[sample.id] or away[sample.id - 11]
		player.matchKit = true
		local rig = factory.new(player)
		factory.prepareDisplay(rig)
		for _, mesh in rig.head:GetChildren() do
			if mesh:IsA("BasePart") and mesh:GetAttribute("BroadcastLayer") then
				mesh.LocalTransparencyModifier = 1
			end
		end
		rigs[sample.id] = rig
	end
end
local started = os.clock()
for _, rig in rigs do
	while (rig.model:GetAttribute("SculptPending") or 0) > 0 and os.clock() - started < 8 do
		task.wait()
	end
	assert(not rig.model:FindFirstChild("Volume de secours", true), "Modèle de secours")
end
-- Choose a clear space for the close-ups without moving the live teams.
local actors = stage.Footballers:GetChildren()
if stage:FindFirstChild("Officiels") then
	for _, official in stage.Officiels:GetChildren() do
		table.insert(actors, official)
	end
end
local origin, best = CFrame.new(58, 0, 27), -1
for _, x in { 58, 24, -26, -57 } do
	for _, z in { 27, -8, 48, -22 } do
		local clearance = math.huge
		for _, player in actors do
			local part = player:FindFirstChildWhichIsA("BasePart", true)
			if part then
				local p = part.Position
				local dx = p.X - math.clamp(p.X, x - 5, x + 12)
				local dz = p.Z - math.clamp(p.Z, z - 40, z + 4)
				clearance = math.min(clearance, dx * dx + dz * dz)
			end
		end
		if clearance > best then
			best, origin = clearance, CFrame.new(x, 0, z)
		end
	end
end
local current
local sequence = {
	{ "run", 0, 189, 1, 63, 12.4, 2.1 },
	{ "run", 104, 157, 0.25, 91, 11.9, 2.08 },
	{ "throw", -62, 39, 1, 34, 12.3, 2.23 },
	{ "throw", -35, 24, 0.25, 86, 8.45, 2.97 },
	{ "throw", -15, 19, 0.25, -14, 7.6, 3.2 },
	{ "p8_", 1, 21, 0.25, 45, 11.6, 2.15 },
	{ "p10_", 1, 51, 0.5, 68, 12.8, 2.1 },
	{ "p11_", 1, 51, 0.5, -27, 12.8, 2.1 },
	-- Keep the same loaded rig through the facial close-up.
	{ "run", 0, 95, 1, 9, 2.4, 0, true },
	{ "run", 96, 188, 0.287, 9, 2.4, 0, true },
}
if full then
	sequence = { { "full", 0, full, 1, 44, 13.7, 2.1 } }
elseif gait then
	origin = CFrame.new(41,0,45)
	sequence = {
		{ "gait", 0, 510, 1, 79, 12.2, 2.16 },
		{ "gait", 78, 148, 0.62, 33, 11.6, 2.15 },
		{ "gait", 225, 275, 0.42, 110, 12, 2.1 },
		{ "gait", 339, 408, 0.36, 82, 12.25, 2.1 },
	}
elseif stride then
	sequence = {
		{ "back", 0, 218, 1, 80, 16, 2.1 },
		{ "back", 27, 124, 0.40, 64, 11.8, 2.05 },
		{ "run", 0, 200, 1, -70, 13.2, 2.12 },
		{ "run", 90, 172, 0.43, 89, 12.9, 2.1 },
	}
end
local rival
local function apply(rig, a, b, mix)
	for i, driver in rig.parts do
		rig.frames[i] = origin * a[i]:Lerp(b[i], mix)
		driver.CFrame = rig.frames[i]
	end
	for _, link in rig.displayDetails do
		link.part.CFrame = link.driver.CFrame * link.offset
	end
	skeleton.update(rig.model, rig.frames)
end
local function show(cut, frame, dt)
	local key, last, degrees, zoom, height = cut[1], cut[3], cut[5], cut[6], cut[7]
	local tick = math.floor(frame)
	local a = samples[key .. tick]
	local b = samples[key .. math.min(last, tick + 1)]
	local mix = frame - tick
	local rig = rigs[a.id]
	if current ~= rig then
		if current then
			current.model.Parent = nil
		end
		current = rig
		current.model.Parent = layer
	end
	apply(rig, a, b, mix)
	if key == "back" then
		local first, second = samples["opponent" .. tick], samples["opponent" .. math.min(last, tick + 1)]
		rival = rigs[first.id]
		rival.model.Parent = layer
		apply(rival, first, second, mix)
	elseif rival then
		rival.model.Parent = nil
		rival = nil
	end
	ball.CFrame = origin * a[16]:Lerp(b[16], mix)
	faces.expression(rig.head, a.mood)
	faces.step(rig.head, 2 + frame / 60, dt, if full then nil else ball.Position, false)
	local offset = if key ~= "throw"
		then Vector3.new(
			0,
			0,
			rig.frames[1].Z - origin.Z - (if key == "back" then (if zoom > 15 then 2.45 else 0.4) else 0.64)
		)
		else Vector3.new(0, 0, -0.18)
	local center = if cut[8]
		then rig.head.Position + Vector3.new(0, 0.008, 0)
		else origin.Position + Vector3.new(0, height, 0) + offset
	if full or gait then
		center = Vector3.new(rig.frames[1].X, origin.Y + height, rig.frames[1].Z)
	end
	local angle = math.rad(degrees)
	cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(angle), 0.065, -math.cos(angle)) * zoom, center)
	cam.FieldOfView = 23
end
local hiddenParts = {}
local function reset()
	run:UnbindFromRenderStep("LectureQA285")
	if stride then
		stride:Destroy()
	end
	for _, rig in rigs do
		rig.model:Destroy()
	end
	layer:Destroy()
	for part, alpha in hiddenParts do
		if part.Parent then
			part.LocalTransparencyModifier = alpha
		end
	end
	ball.CFrame, cam.CFrame, cam.FieldOfView = saved, view, fov
	for _, gui in hidden do
		gui.Enabled = true
	end
end
for _, g in game.Players.LocalPlayer.PlayerGui:GetChildren() do
	if g:IsA("ScreenGui") and g.Enabled then
		g.Enabled = false
		table.insert(hidden, g)
	end
end
layer.Parent = workspace
local index, frame = 1, 0
if gait then
	-- The paused team can otherwise obscure the boots in the tracking shot.
	for _, group in { stage.Footballers, stage:FindFirstChild("Officiels") } do
		for _, part in group:GetDescendants() do
			if part:IsA("BasePart") then
				hiddenParts[part] = part.LocalTransparencyModifier
				part.LocalTransparencyModifier = 1
			end
		end
	end
	show(sequence[1], 0, 1/60)
	task.wait(0.7)
end
run:BindToRenderStep("LectureQA285", 2999, function(dt)
	local cut = sequence[index]
	local ok, err = pcall(show, cut, frame, dt * cut[4])
	if not ok then
		reset()
		error(err)
	end
	frame += dt * 60 * cut[4]
	if frame > cut[3] then
		index += 1
		if index > #sequence then
			reset()
			return
		end
		frame = sequence[index][2]
	end
end)
return "Lecture"
