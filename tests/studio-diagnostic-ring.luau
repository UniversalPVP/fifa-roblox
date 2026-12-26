-- Play Solo CLIENT via MCP, run this file once, outside video and timing passes.
-- local q = game.Players.LocalPlayer.PlayerGui.PleinAxeQA
-- q:Invoke("focus","H11") or "auto", q:Invoke("show",true), q:Invoke("mark","frappe")
-- q:Invoke("mute","grass"|"net"|"none") temporarily isolates one family of effects.
-- q:Invoke("status"), q:Invoke("incident",id,offset), q:Invoke("frame",-1), q:Invoke("stop")
-- All times are client observations on the server clock. A pose sample is NOT the
-- uncompressed server pose. Only the server and codec harnesses can observe that.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient(), "Client Studio requis")
local player = game.Players.LocalPlayer
local ui = player.PlayerGui
assert(not ui:FindFirstChild("PleinAxeQA"), "Sonde déjà active")
local scripts = player.PlayerScripts.PleinAxeClient
local shared = game.ReplicatedStorage.PleinAxe
local joints = require(shared.FootballerSkeleton).joints
local pose = require(shared.AthletePose)
local Motion = require(scripts.MotionPlayback)
local Pitch = require(scripts.PitchEffects)
local Weave = require(scripts.GoalWeave)
local Rig = require(scripts.ReplayRig)
local api = Instance.new("BindableFunction")
api.Name = "PleinAxeQA"
local overlay = Instance.new("ScreenGui")
overlay.Name, overlay.Enabled, overlay.IgnoreGuiInset = "PleinAxeRepères", false, true
overlay.ResetOnSpawn, overlay.DisplayOrder, overlay.Parent = false, 500, ui
local caption = Instance.new("TextLabel")
caption.Position, caption.Size = UDim2.fromOffset(14, 78), UDim2.fromOffset(490, 44)
caption.BackgroundColor3, caption.BackgroundTransparency = Color3.new(), 0.28
caption.Font, caption.TextSize, caption.TextColor3 = Enum.Font.Code, 14, Color3.new(1, 1, 1)
caption.Interactable, caption.Parent = false, overlay

local history, incidents, bursts = table.create(150), {}, {}
local cache = setmetatable({}, { __mode = "k" })
local motion, camera, state, effects, net
local count, issue, previous, focus, mute = 0, 0, nil, "auto", "none"
local totals = { frames = 0, live = 0, replay = 0, cuts = 0, grass = 0, anomalous = 0 }
local stageCounts, problems, worst = {}, {}, {}
local before, after = 24, 24
local function number(n)
	if math.abs(n) < 1e10 then
		return math.round(n * 10000) / 10000
	end
	return "invalid"
end
local function xyz(p)
	return { number(p.X), number(p.Y), number(p.Z) }
end
local function entry(i)
	local f = history[(i - 1) % 150 + 1]
	return f and f.i == i and f or nil
end
local function mark(label)
	issue += 1
	local window = { id = issue, i = count, label = label, rows = {} }
	for i = math.max(1, count - before), count do
		window.rows[i - count] = entry(i)
	end
	if #incidents >= 5 then
		table.remove(incidents, 1)
	end
	table.insert(incidents, window)
	return issue
end

local function alert(row, name, actor)
	if not row.fault then
		row.fault = name .. " / " .. (actor or "-")
	end
	problems[name] = (problems[name] or 0) + 1
end

local function measure(row, name, value, limit, actor)
	if value ~= value or value >= 1e10 then
		alert(row, "non-fini " .. name, actor)
		return
	end
	if value > (worst[name] or 0) then
		worst[name] = value
	end
	if value > (row.errors[name] or 0) then
		row.errors[name] = value
		row.actors[name] = actor
	end
	if value > limit then
		alert(row, name, actor)
	end
end

local function bind(model)
	local parts = Rig.poses(model, 15)
	local motors, layers = {}, {}
	for index = 1, 15 do
		local part = parts[index]
		if not part then
			return nil
		end
		motors[index] = part:FindFirstChildOfClass("Motor6D")
	end
	-- A PortraitBind is immutable, including on hidden layers parked far
	-- away. Shoe and shirt weld offsets are measured on the first observation.
	for _, v in model:GetDescendants() do
		local bindPose = v:GetAttribute("PortraitBind")
		if bindPose and v:IsA("BasePart") then
			table.insert(layers, { parts[15], v, bindPose, "portrait" })
		elseif v:IsA("WeldConstraint") and v.Part0 and v.Part1 then
			local a, b = v.Part0, v.Part1
			local index = a:GetAttribute("PoseIndex")
			if index == 9 or index == 10 or index == 1 or index == 15 then
				table.insert(layers, { a, b, a.CFrame:ToObjectSpace(b.CFrame), b.Name })
			end
		end
	end
	local bound = {
		parts = parts,
		motors = motors,
		layers = layers,
		scale = model:GetAttribute("RigScale") or 1,
		shirt = model:FindFirstChild("Maillot sculpté"),
		motionId = model:GetAttribute("MotionId"),
	}
	cache[model] = bound
	return bound
end

local function support(foot, scale)
	local bottom = pose.BootHeight * math.abs(foot.UpVector.Y)
		+ 0.33 * math.abs(foot.LookVector.Y)
		+ 0.11 * math.abs(foot.RightVector.Y)
	return foot.Position - Vector3.yAxis * (bottom * scale)
end

local function inspect(row, model, rig)
	local id = model.Name
	local ready = model:GetAttribute("KitReady")
	local root = model.PrimaryPart
	if not root then
		return
	end
	local _, inside = workspace.CurrentCamera:WorldToViewportPoint(root.Position)
	if ready and not rig then
		row.dressed += 1
	end
	if not ready then
		if inside and not row.cover and state.phase ~= "Preparing" then
			alert(row, "tenue", id)
		end
		return
	end
	if not inside and id ~= row.focus then
		return
	end
	local actor = cache[model] or bind(model)
	if not actor or not actor.shirt then
		alert(row, "pilotes", id)
		return
	end
	local hidden = actor.shirt.LocalTransparencyModifier >= 1
	if not rig and camera.replaying then
		if inside and not hidden then
			alert(row, "double", id)
		end
		return
	end
	if hidden then
		alert(row, "maillot masqué", id)
	end
	if not inside then
		return
	end
	row.visible += 1
	local parts = actor.parts
	local track = motion.tracks[actor.motionId]
	local frames = if rig then rig.pose else motion.worlds[model]
	local offset = if not rig
			and actor.motionId == motion.focus
			and motion.lead.Magnitude > 0.002
		then motion.lead
		else Vector3.zero
	local target = {}
	target[1] = if frames then frames[1] + offset else root.CFrame
	for _, link in joints do
		local a, b = link[1], link[2]
		local motor = actor.motors[b]
		local socket = if motor then motor.C1 else CFrame.new(link[4] * actor.scale)
		if frames then
			target[b] = frames[b] + offset
		elseif motor and motor.Enabled then
			target[b] = target[a] * motor.C0 * motor.Transform * socket:Inverse()
		else
			alert(row, "pose absente", id)
			return
		end
		local expected, actual = target[b] * socket, parts[b].CFrame * socket
		measure(row, "socket", (actual.Position - expected.Position).Magnitude, 0.02, id)
		measure(row, "axis", (expected.LookVector - actual.LookVector).Magnitude, 0.02, id)
	end
	for _, layer in actor.layers do
		local view = layer[2]
		if view.Transparency < 1 and view.LocalTransparencyModifier < 1 then
			local goal = layer[1].CFrame * layer[3]
			measure(row, "layer", (goal.Position - view.Position).Magnitude, 0.01, id .. " " .. layer[4])
		end
	end
	if id ~= row.focus then
		return
	end
	row.rig = if rig then "Replay" elseif frames then "Motion" else "Motor6D"
	row.sample = if rig then row.replayTime else track and track.last
	row.ageMs = row.sample and number(1000 * (row.t - row.sample))
	row.wanted, row.shown = {}, {}
	for _, index in { 1, 15, 4, 5, 7, 8, 9, 10 } do
		local label = parts[index].Name
		row.wanted[label], row.shown[label] = xyz(target[index].Position), xyz(parts[index].Position)
	end
	local scale = actor.scale
	local points = {
		xyz(
			(parts[4].Position + parts[5].Position) / 2
				+ (parts[4].CFrame.UpVector + parts[5].CFrame.UpVector) * (pose.UpperLeg * scale / 4)
		),
	}
	for leg = 0, 1 do
		local knee, foot = parts[7 + leg].CFrame, parts[9 + leg].CFrame
		table.insert(points, xyz(knee * Vector3.new(0, pose.LowerLeg * scale / 2, 0)))
		table.insert(points, xyz(foot * (Vector3.new(0, 0.13, 0.14) * scale)))
		table.insert(points, xyz(support(foot, scale)))
	end
	row.points = points
end

local dots = {}
local function display(row)
	caption.Text = string.format(
		"Match %s • %s / %s • %s • %s\n%d visibles · âge %s ms · %s",
		tostring(row.match),
		row.phase,
		tostring(row.shot),
		tostring(row.focus),
		row.rig or "–",
		row.visible,
		tostring(row.ageMs or "–"),
		row.fault or "raccords suivis"
	)
	local used = 0
	for age = 0, 15, 3 do
		local f = entry(count - age)
		if not f or f.focus ~= row.focus or f.rig ~= row.rig or not f.points then
			break
		end
		for i, point in f.points do
			if type(point[1]) ~= "number" or type(point[2]) ~= "number" or type(point[3]) ~= "number" then
				continue
			end
			local screen, visible = workspace.CurrentCamera:WorldToViewportPoint(Vector3.new(table.unpack(point)))
			if visible then
				used += 1
				local dot = dots[used]
				if not dot then
					dot = Instance.new("Frame")
					dot.AnchorPoint, dot.BorderSizePixel, dot.Parent = Vector2.new(0.5, 0.5), 0, overlay
					dots[used] = dot
				end
				dot.BackgroundColor3 = if i == 1
					then Color3.new(1, 1, 1)
					elseif i < 5 then Color3.new(0, 1, 0.7)
					else Color3.new(1, 0.7, 0.14)
				local size = if age > 0 then 3 elseif i == 4 or i == 7 then 8 else 5
				dot.Size, dot.Position = UDim2.fromOffset(size, size), UDim2.fromOffset(screen.X, screen.Y)
				dot.Visible, dot.BackgroundTransparency = true, age / 20
			end
		end
	end
	for i = used + 1, #dots do
		dots[i].Visible = false
	end
end

local function sample(dt)
	if not state or not motion or not workspace.CurrentCamera then
		return
	end
	count += 1
	local scene, playback, replay = state.scene, camera.playback, camera.replay
	local launch = ui:FindFirstChild("PleinAxeLaunch")
	local row = {
		i = count,
		t = workspace:GetServerTimeNow(),
		dtMs = number(dt * 1000),
		match = state.launchId,
		phase = state.phase,
		stage = scene and scene.stage,
		scene = scene and scene.id,
		action = scene and scene.kind,
		event = state.event,
		replay = state.replay and state.replay.id,
		replayTime = playback and playback.sampleTime,
		replaying = camera.replaying,
		rejected = replay.rejectReason,
		shot = camera.replayAngle or camera.sceneKey or state.phase,
		epoch = motion.epoch,
		latest = motion.latest,
		cursor = motion.cursor,
		cut = motion.cutUploads,
		focus = if focus ~= "auto"
			then focus
			else (playback and playback.actorId) or (scene and scene.actorId) or state.selected,
		cover = launch and launch.Enabled,
		dressed = 0,
		visible = 0,
		errors = {},
		actors = {},
		grass = bursts,
		net = net,
		muted = mute,
	}
	bursts = {}
	local stage = if row.replaying then "Replay" else row.stage or row.phase
	stageCounts[stage] = (stageCounts[stage] or 0) + 1
	totals.frames += 1
	totals.cuts += row.cut or 0
	if camera.replaying then
		totals.replay += 1
	elseif state.phase == "Playing" then
		totals.live += 1
	end
	local group = camera:getFootballers()
	if group and state.phase ~= "Menu" then
		for _, model in group:GetChildren() do
			if model:IsA("Model") then
				inspect(row, model, nil)
			end
		end
	end
	if camera.replaying and replay.render then
		for _, rig in replay.render.rigs do
			if rig.onScreen then
				inspect(row, rig.model, rig)
			end
		end
	end
	local ball = effects.ball
	if ball then
		row.ball = xyz(if camera.replaying and playback then playback.ball else ball.Position)
		row.contact, row.owner = ball:GetAttribute("ContactSequence"), ball:GetAttribute("ContactActor")
		local shell = ball:FindFirstChild("Cuir ivoire", true)
		if shell and (shell.LocalTransparencyModifier == 1) ~= camera.replaying then
			alert(row, "masque ballon", nil)
		end
		if camera.replaying and replay.render then
			local copy = replay.render.parts[1]
			local replayShell = copy:FindFirstChild("Cuir ivoire", true)
			if not replayShell or replayShell.LocalTransparencyModifier >= 1 then
				alert(row, "balle replay absente", nil)
			else
				measure(row, "ball", (replayShell.Position - playback.ball).Magnitude, 0.01, "Ball")
			end
		end
	end
	if #row.grass > 0 and not effects.onPitch then
		alert(row, "herbe hors jeu", row.grass[1].owner)
	end
	history[(count - 1) % 150 + 1] = row
	for _, window in incidents do
		if count - window.i <= after then
			window.rows[count - window.i] = row
		end
	end
	if row.fault then
		totals.anomalous += 1
		if not previous then
			mark(row.fault)
		end
	end
	previous = row.fault
	if overlay.Enabled then
		display(row)
	end
end

local originalPreview, originalPitch, originalEmit, originalNet =
	Motion.preview, Pitch.update, Pitch.emitGrass, Weave.update
local function preview(self, ...)
	motion = self
	return originalPreview(self, ...)
end
local function update(self, snapshot, director, dt)
	effects, state, camera = self, snapshot, director
	return originalPitch(self, snapshot, director, dt)
end
local function grass(self, p, direction, selected, slide, owner)
	if mute == "grass" then
		return nil
	end
	local amount = originalEmit(self, p, direction, selected, slide, owner)
	if amount then
		totals.grass += amount
		local item = self.grass[self.grassSlot]
		table.insert(bursts, {
			owner = owner and owner.Name,
			action = if slide then "tacle" else "pas",
			sequence = owner and owner:GetAttribute(if slide then "SlideSequence" else "FootfallSequence"),
			phase = state and state.phase,
			slot = self.grassSlot,
			count = amount,
			at = xyz(item.part.Position),
			foot = xyz(p),
			direction = xyz(item.part.CFrame.LookVector),
			lifetime = item.emitter.Lifetime.Max,
		})
	end
	return amount
end
local function weave(hit, age)
	net = hit and { stamp = hit.stamp, at = xyz(hit.at), age = number(age) }
	return originalNet(if mute == "net" then nil else hit, age)
end
local function status()
	local logs = {}
	for _, w in incidents do
		table.insert(logs, { id = w.id, label = w.label, i = w.i, post = math.min(count - w.i, after) })
	end
	return {
		totals = totals,
		phases = stageCounts,
		problems = problems,
		maxStudOrAxis = worst,
		incidents = logs,
		show = overlay.Enabled,
		focus = focus,
		mute = mute,
		error = api:GetAttribute("Error"),
	}
end
local function stop()
	run:UnbindFromRenderStep("PleinAxeQARing")
	if Motion.preview == preview then
		Motion.preview = originalPreview
	end
	if Pitch.update == update then
		Pitch.update = originalPitch
	end
	if Pitch.emitGrass == grass then
		Pitch.emitGrass = originalEmit
	end
	if Weave.update == weave then
		Weave.update = originalNet
	end
	overlay:Destroy()
end
api.OnInvoke = function(command, value, offset)
	if command == "stop" then
		local report = status()
		stop()
		task.defer(function()
			api:Destroy()
		end)
		return report
	elseif command == "mark" then
		return mark(value or "manuel")
	elseif command == "frame" then
		return entry(count + (value or 0))
	elseif command == "incident" then
		for _, w in incidents do
			if w.id == value then
				return w.rows[offset or 0]
			end
		end
		return nil
	elseif command == "focus" then
		focus = value or "auto"
	elseif command == "show" then
		overlay.Enabled = value == true
	elseif command == "mute" then
		assert(value == "none" or value == "grass" or value == "net", "none, grass ou net")
		mute = value
		if mute == "grass" and effects then
			effects:clearGrass()
		end
	elseif command ~= "status" then
		error("status, frame, mark, incident, focus, mute, show, stop")
	end
	return status()
end
Motion.preview, Pitch.update, Pitch.emitGrass, Weave.update = preview, update, grass, weave
api.Parent = ui
run:BindToRenderStep("PleinAxeQARing", Enum.RenderPriority.Last.Value + 120, function(dt)
	local ok, err = pcall(sample, dt)
	if not ok then
		api:SetAttribute("Error", tostring(err))
		stop()
	end
end)
return "Sonde prête · game.Players.LocalPlayer.PlayerGui.PleinAxeQA:Invoke('status')"
