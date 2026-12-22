-- Studio Client, solo session paused. The only ball is the paused match's
-- own local presentation, restored together with the camera after playback.
assert(not workspace:FindFirstChild("Plateau local"), "Attendre la fin de la lecture")
local source = game.ReplicatedStorage:WaitForChild("PoseQA285", 5)
assert(source and source:FindFirstChild("p11_51"), "Lancer studio-motion-samples côté serveur")
local sharedCode = game.ReplicatedStorage.PleinAxe
local factory = require(sharedCode.FootballerModel)
local skeleton = require(sharedCode.FootballerSkeleton)
local faces = require(sharedCode.FootballerFace)
local team = require(sharedCode.Config).newTeam("H", 1, 1, "4-3-3")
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
	samples[entry.Name] = sample
	if not rigs[sample.id] then
		local player = team[sample.id]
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
local origin, best = CFrame.new(58, 0, 27), -1
for _, x in { 58, 24, -26, -57 } do
	for _, z in { 27, -8, 48, -22 } do
		local clearance = math.huge
		for _, player in stage.Footballers:GetChildren() do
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
	for i, driver in rig.parts do
		rig.frames[i] = origin * a[i]:Lerp(b[i], mix)
		driver.CFrame = rig.frames[i]
	end
	for _, link in rig.displayDetails do
		link.part.CFrame = link.driver.CFrame * link.offset
	end
	skeleton.update(rig.model, rig.frames)
	ball.CFrame = origin * a[16]:Lerp(b[16], mix)
	faces.expression(rig.head, a.mood)
	faces.step(rig.head, 2 + frame / 60, dt, ball.Position, false)
	local offset = if key ~= "throw"
		then Vector3.new(0, 0, rig.frames[1].Z - origin.Z - 0.64)
		else Vector3.new(0, 0, -0.18)
	local center = if cut[8]
		then rig.head.Position + Vector3.new(0, 0.008, 0)
		else origin.Position + Vector3.new(0, height, 0) + offset
	local angle = math.rad(degrees)
	cam.CFrame = CFrame.lookAt(center + Vector3.new(math.sin(angle), 0.065, -math.cos(angle)) * zoom, center)
	cam.FieldOfView = 23
end
local function reset()
	run:UnbindFromRenderStep("LectureQA285")
	for _, rig in rigs do
		rig.model:Destroy()
	end
	layer:Destroy()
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
