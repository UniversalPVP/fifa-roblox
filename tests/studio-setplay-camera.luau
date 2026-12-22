-- Run on the client of the paused local match after studio-setplay-samples.
-- For an individual clip, set only to "Curl", "Drive", "Placed" or "Run".
-- With extended samples, "FreeKicks" plays the four free kicks and "Penalties" the three penalties.
local only = nil
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient(), "Play Solo, client")
assert(not workspace:FindFirstChild("Plateau local"), "Attendre la fin de la lecture")
local storage = game.ReplicatedStorage
local source = assert(storage:WaitForChild("SetPlayQA288", 8), "Lancer studio-setplay-samples côté serveur")
local codec = game:GetService("EncodingService")
local factory = require(storage.PleinAxe.FootballerModel)
local skeleton = require(storage.PleinAxe.FootballerSkeleton)
local faces = require(storage.PleinAxe.FootballerFace)
local config = require(storage.PleinAxe.Config)
local constants = require(storage.PleinAxe.Constants)
local dt = constants.Match.Step
local players = {}
for _, actor in config.newTeam("H", 1, 2, "4-3-3") do
	players[actor.id] = actor
end
for _, actor in config.newTeam("A", 2, 1, "4-3-3") do
	players[actor.id] = actor
end
local v = Vector3.new
local stadium = workspace.PleinAxeArena
local ball, cam = stadium.Ball, workspace.CurrentCamera
local savedBall, view, fov, focus = ball.CFrame, cam.CFrame, cam.FieldOfView, cam.Focus
local rigs, cuts, masked, guis = {}, {}, {}, {}
local layer = Instance.new("Folder")
layer.Name = "Plateau local"
local tag = "SetplayPreview288"
local total = 0

local function restore()
	run:UnbindFromRenderStep(tag)
	for _, rig in rigs do
		rig.model:Destroy()
	end
	layer:Destroy()
	for part, alpha in masked do
		if part.Parent then
			part.LocalTransparencyModifier = alpha
		end
	end
	for _, gui in guis do
		if gui.Parent then
			gui.Enabled = true
		end
	end
	ball.CFrame, cam.CFrame, cam.FieldOfView, cam.Focus = savedBall, view, fov, focus
end

local function hide(model)
	if not model then
		return
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			masked[item] = item.LocalTransparencyModifier
			item.LocalTransparencyModifier = 1
		elseif (item:IsA("SurfaceGui") or item:IsA("BillboardGui")) and item.Enabled then
			table.insert(guis, item)
			item.Enabled = false
		end
	end
end

local function create(id)
	local actor = assert(players[id], id)
	actor.matchKit = true
	local rig = factory.new(actor)
	rigs[id] = rig
	factory.prepareDisplay(rig)
	for _, mesh in rig.head:GetChildren() do
		if mesh:IsA("BasePart") and mesh:GetAttribute("BroadcastLayer") then
			mesh.LocalTransparencyModifier = 1
		end
	end
end

local function read(name)
	local entry = assert(source:WaitForChild(name, 10), name)
	local mark = os.clock()
	while #entry:GetChildren() < entry:GetAttribute("Tracks") do
		assert(os.clock() - mark < 15, "Lecture incomplète " .. name)
		task.wait()
	end
	local frames = entry:GetAttribute("Frames")
	local clip = {
		name = name,
		taker = entry:GetAttribute("Taker"),
		foot = entry:GetAttribute("Foot"),
		impact = entry:GetAttribute("Impact"),
		tracks = {},
		expressions = string.split(entry:GetAttribute("Expressions") or "focus", ","),
	}
	for _, track in entry:GetChildren() do
		local id = track.Name
		local stream = buffer.tostring(codec:Base64Decode(buffer.fromstring(track.Value)))
		local count = if id == "ball" then 1 else 15
		assert(#stream == frames * count * 48, "Flux tronqué " .. name .. " " .. id)
		local keys = {}
		local pos = 1
		for i = 1, frames do
			local f = table.create(count)
			for k = 1, count do
				local x, y, z, a, b, c, d, e, g, h, j, l = string.unpack("<ffffffffffff", stream, pos)
				f[k] = CFrame.new(x, y, z, a, b, c, d, e, g, h, j, l)
				pos += 48
			end
			keys[i] = f
		end
		if id == "ball" then
			clip.ball = keys
		else
			if not rigs[id] then
				create(id)
			end
			clip.tracks[id] = keys
		end
	end

	local function cut(first, last, speed)
		table.insert(cuts, { clip = clip, first = first, last = last, speed = speed })
		total += (last - first) * dt / speed
	end
	cut(if name == "Run" then 45 else 1, frames, 1)
	cut(clip.impact - 19, clip.impact + 18, 0.265)
end

local function setup()
	local order = if only == "FreeKicks"
		then { "Curl", "Straight", "Driven", "Chip" }
		elseif only == "Penalties" then { "Drive", "Placed", "Panenka" }
		elseif only then { only }
		else { "Curl", "Drive", "Placed", "Run" }
	for _, name in order do
		read(name)
	end
	assert(#cuts > 0, "Sélection vide")
	local now = os.clock()
	for id, rig in rigs do
		while (rig.model:GetAttribute("SculptPending") or 0) > 0 and os.clock() - now < 10 do
			task.wait()
		end
		assert(not rig.model:FindFirstChild("Volume de secours", true), "Modèle de secours " .. id)
	end

	hide(stadium.Footballers)
	hide(stadium:FindFirstChild("Officiels"))
	for _, gui in game.Players.LocalPlayer.PlayerGui:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled then
			table.insert(guis, gui)
			gui.Enabled = false
		end
	end
	layer.Parent = workspace
	layer:SetAttribute("Duration", total)
end

local previous
local function show(cut, tick, elapsed)
	local clip = cut.clip
	if previous ~= cut then
		for id, rig in rigs do
			-- Keep meshes resident through cuts. Park unused tracks well below the pitch.
			if not clip.tracks[id] then
				for _, part in rig.parts do
					part.CFrame = CFrame.new(0, -50, 0)
				end
				for _, link in rig.displayDetails do
					link.part.CFrame = CFrame.new(0, -50, 0)
				end
			end
			rig.model.Parent = layer
		end
		layer:SetAttribute("Shot", clip.name)
		layer:SetAttribute("Speed", cut.speed)
		previous = cut
	end
	local i = math.floor(tick)
	local j, f = math.min(i + 1, cut.last), tick - i
	ball.CFrame = clip.ball[i][1]:Lerp(clip.ball[j][1], f)
	for id, keys in clip.tracks do
		local rig = rigs[id]
		for k, part in rig.parts do
			local cf = keys[i][k]:Lerp(keys[j][k], f)
			rig.frames[k] = cf
			part.CFrame = cf
		end
		for _, link in rig.displayDetails do
			link.part.CFrame = link.driver.CFrame * link.offset
		end
		skeleton.update(rig.model, rig.frames)
		if id == clip.taker then
			faces.expression(rig.head, clip.expressions[i])
			faces.step(rig.head, 2 + tick * dt, elapsed, ball.Position, false)
		end
	end

	-- The first angle keeps the wall and the actual goal in frame. A second,
	-- low angle from the striking side isolates support, contact and recovery.
	local torso = rigs[clip.taker].frames[1].Position
	local center, eye
	if cut.speed < 1 then
		center = v(torso.X + 0.63, 2.12, torso.Z)
		eye = center + v(3.2, 0.78, clip.foot * 12.35)
		cam.FieldOfView = 24
	elseif clip.name == "Run" then
		center = v(torso.X + 1.15, 2.10, torso.Z)
		eye = center + v(-7, 1.5, 14)
		cam.FieldOfView = 24
	else
		local spot = clip.ball[1][1].Position
		local forward = (v(constants.Field.HalfLength, 0, 0) - v(spot.X, 0, spot.Z)).Unit
		local side = v(-forward.Z, 0, forward.X)
		local swing = if clip.name == "Placed" then 1 else -1
		center = v(spot.X, 2.25, spot.Z) + forward * 2.3
		eye = center - forward * 18.6 + side * (swing * 3.9) + v(0, 2.55, 0)
		cam.FieldOfView = 29.5
	end
	cam.CFrame = CFrame.lookAt(eye, center)
	cam.Focus = CFrame.new(center)
end

local ok, failure = xpcall(setup, debug.traceback)
if not ok then
	restore()
	error(failure)
end
local index, clock = 1, -0.34
-- Allow material uploads before recording the first frame.
show(cuts[1], cuts[1].first, 1 / 60)
task.wait(0.65)
run:BindToRenderStep(tag, 2999, function(delta)
	local cut = cuts[index]
	local tick = cut.first + math.max(0, clock) * cut.speed / dt
	local valid, problem = pcall(show, cut, math.min(tick, cut.last), delta * cut.speed)
	if not valid then
		restore()
		error(problem)
	end
	clock += delta
	if tick >= cut.last then
		index += 1
		clock = 0
		if index > #cuts then
			restore()
		end
	end
end)
return "Lecture"
