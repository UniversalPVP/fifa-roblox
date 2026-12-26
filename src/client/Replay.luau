local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Tune = require(Shared.Constants).Replay
local ReplayBuffer = require(script.Parent.ReplayBuffer)
local ReplayRig = require(script.Parent.ReplayRig)
local ReplayCamera = require(script.Parent.ReplayCamera)

local Replay = {}
Replay.__index = Replay

local sampleInterval = 1 / Tune.Rate
local nowhere = CFrame.new(0, -500, 0)
local playable = { Playing = true, Penalty = true, Shootout = true }
local continuousScenes = { Goal = true, Miss = true }

function Replay.new()
	return setmetatable({
		tracks = table.create(Tune.MaxRigs),
		sources = {},
		presentation = nil,
		retired = {},
	}, Replay)
end

-- Only cover live actors which could appear in the final replay camera.
-- Keep the ball and screen-space annotations masked for the whole clip.
local function collectMask(model, render, root)
	local mask = { root = root, parts = {}, prior = {} }
	if root then
		table.insert(render.actors, mask)
	else
		render.ballMask = mask
	end
	local function collect(item)
		-- The close/wide face can change after prepareNext, during the
		-- celebration. Mask both sets, including the inactive one. Never
		-- overwrite Transparency, which belongs to the live LOD selector.
		if
			item:IsA("BasePart")
			and (
				item.Transparency < 1
				or (root and item.Parent and item.Parent.Name == "Tête")
				or item.Name == "Carton disciplinaire"
				or item.Name == "Sifflet"
			)
		then
			table.insert(mask.parts, item)
		elseif item:IsA("BillboardGui") or item:IsA("SurfaceGui") then
			table.insert(render.maskGui, item)
		end
	end
	collect(model)
	for _, item in model:GetDescendants() do
		collect(item)
	end
end

local function setMask(mask, hidden)
	if hidden then
		for i, part in mask.parts do
			if part.Parent then
				mask.prior[i] = part.LocalTransparencyModifier
				part.LocalTransparencyModifier = 1
			end
		end
	elseif mask.hidden then
		for i, value in mask.prior do
			local part = mask.parts[i]
			if part.Parent then
				part.LocalTransparencyModifier = value
			end
		end
		table.clear(mask.prior)
	end
	mask.hidden = hidden
end

local function inFrame(frame, slope, aspect, point, margin)
	local center = frame:PointToObjectSpace(point)
	local height = math.max(0, -center.Z) * slope
	return center.Z < margin
		and math.abs(center.Y) < height + margin
		and math.abs(center.X) < height * aspect + margin
end

local function maskActors(render, frame, slope, aspect)
	local restored = 0
	for _, mask in render.actors do
		local root = mask.root
		-- Include shadows, outstretched limbs and a safety margin for the
		-- edge of the shot. Restore out-of-view groups over successive frames.
		local hidden = root.Parent ~= nil
			and inFrame(frame, slope, aspect, root.Position, if mask.hidden then 9 else 7)
		if hidden and not mask.hidden then
			setMask(mask, true)
		elseif not hidden and mask.hidden and restored < 2 then
			setMask(mask, false)
			restored += 1
		end
	end
end

function Replay:release()
	local render = self.render or self.pending
	self.pending = nil
	if not render then
		return
	end
	debug.profilebegin("PleinAxe Replay Restore")
	if render.hiddenGui then
		setMask(render.ballMask, false)
		for _, mask in render.actors do
			if mask.hidden then
				setMask(mask, false)
			end
		end
		for gui, prior in render.hiddenGui do
			if gui.Parent and gui.Adornee == render.anchor then
				gui.Adornee = prior.adornee
			end
		end
	end
	debug.profileend()
	debug.profilebegin("PleinAxe Replay Withdraw")
	-- The ball and GUI anchor disappear immediately. Full-screen doubles
	-- outside the frame already sit below the pitch. Only move those still
	-- on camera, then free the whole set incrementally on Heartbeat.
	render.folder.Parent = nil
	local models = {}
	local parts, targets = render.drawParts, render.drawFrames
	table.clear(parts)
	table.clear(targets)
	for _, rig in render.rigs do
		if render.doubles and rig.onScreen then
			local first = #parts + 1
			table.move(render.parts, rig.first, rig.last, first, parts)
			table.move(render.parked, rig.first, rig.last, first, targets)
		end
		table.insert(models, rig.model)
	end
	if #parts > 0 then
		render.world:BulkMoveTo(parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
	end
	self.disposeReady = false
	table.insert(self.retired, { folder = render.folder, doubles = render.doubles, models = models })
	debug.profileend()
	self.scene, self.render, self.presentation = nil, nil, nil
end

function Replay:skip(): boolean
	if not self.render then
		return false
	end
	local event = self.render.event
	self:release()
	if event.fullScreen and self.onSkip then
		self.onSkip(event.id)
	end
	return true
end

function Replay:reset()
	self:release()
	self.buffer, self.nextSample, self.scanAt = nil, nil, nil
	self.eventId, self.eventAt, self.started = nil, nil, false
	self.launchId, self.period, self.rejectReason = nil, nil, nil
	table.clear(self.tracks)
	table.clear(self.sources)
end

function Replay:reject(reason)
	self.rejectReason, self.started = reason, true
	self:release()
end

function Replay:refreshTracks(clock: number, players: Instance, officials: Instance?)
	local oldest = self.buffer:oldestTime() or clock
	for slot, track in self.tracks do
		local parent = track.model.Parent
		if parent ~= players and (not officials or parent ~= officials) and (track.lastSeen or 0) <= oldest then
			self.sources[track.model], self.tracks[slot] = nil, nil
		end
	end
	local slot = 1
	local function add(folder)
		if not folder then
			return
		end
		for _, model in folder:GetChildren() do
			local launch = model:GetAttribute("LaunchId")
			if launch and self.launchId and launch ~= self.launchId then
				continue
			end
			if model:IsA("Model") and model.PrimaryPart and not self.sources[model] then
				while self.tracks[slot] do
					slot += 1
				end
				if slot > Tune.MaxRigs then
					return
				end
				local track = ReplayRig.track(model, slot, Tune.MaxPoseParts)
				if track then
					self.tracks[slot], self.sources[model] = track, true
				end
			end
		end
	end
	add(players)
	add(officials)
end

function Replay:record(clock: number, ball: BasePart, players: Instance, officials: Instance?)
	if not self.buffer then
		self.buffer = ReplayBuffer.new(Tune.Rate, Tune.HistorySeconds, Tune.MaxRigs, Tune.MaxPoseParts)
	end
	if self.nextSample and clock < self.nextSample then
		return
	end
	self.nextSample = math.max(clock - sampleInterval * 0.9, self.nextSample or clock) + sampleInterval
	debug.profilebegin("PleinAxe Replay Capture")
	if not self.scanAt or clock >= self.scanAt then
		self.scanAt = clock + 0.25
		self:refreshTracks(clock, players, officials)
	end
	local history = self.buffer
	local sample = history:beginFrame(clock, ball:GetAttribute("BallReset"))
	history:writeTransform(sample, 0, 0, ball.CFrame)
	for slot, track in self.tracks do
		local parent = track.model.Parent
		if parent == players or (officials and parent == officials) then
			track.lastSeen = clock
			history:setRigState(sample, slot, ReplayRig.state(track))
			if not track.hem then
				track.hem = ReplayRig.hem(track.model)
			end
			if track.hem then
				history:writeHem(sample, slot, track.hem.Transform)
			end
			local live = self.liveFrames and self.liveFrames[track.model]
			for pose, instance in track.poses do
				history:writeTransform(sample, slot, pose, if live then live[pose] else instance.CFrame)
			end
		end
	end
	debug.profileend()
end

local function clipRange(history, at: number, point: Vector3?)
	local first, last = at - Tune.LeadIn, at + Tune.PostRoll
	local best, closest = nil, math.huge
	local pivot
	for i = history.count, 1, -1 do
		local frame = history:frameIndex(i)
		local timestamp = history.times[frame]
		if timestamp < at - 0.23 then
			break
		elseif timestamp <= last then
			local position = history:readPosition(frame, 0, 0)
			local score = (if point then (position - point).Magnitude else 0) + math.abs(timestamp - at) * 20
			if score <= closest then
				best, closest, pivot = frame, score, i
			end
		end
	end
	if not best then
		return nil
	end
	local lo, hi = pivot, pivot
	while lo > 1 do
		local current, earlier = history:frameIndex(lo), history:frameIndex(lo - 1)
		if history.times[earlier] < first or not history:adjacent(earlier, current) then
			break
		end
		lo -= 1
	end
	while hi < history.count do
		local current, later = history:frameIndex(hi), history:frameIndex(hi + 1)
		if history.times[later] > last or not history:adjacent(current, later) then
			break
		end
		hi += 1
	end
	local from, to = history:frameIndex(lo), history:frameIndex(hi)
	if history.times[to] - history.times[from] < 0.40 or history.times[best] - history.times[from] < 0.30 then
		return nil
	end
	return from, best, to, hi - lo + 1
end

local function shortlist(history, tracks, event, first, action, last)
	local candidates = {}
	local start = history:readPosition(first, 0, 0)
	local finish = history:readPosition(last, 0, 0)
	local focus = event.point or history:readPosition(action, 0, 0)
	for slot, track in tracks do
		if not track.model.Parent then
			continue
		end
		local closest = math.huge
		if history:rigState(action, slot) ~= 0 then
			closest = (history:readPosition(action, slot, 1) - focus).Magnitude
		end
		if history:rigState(first, slot) ~= 0 then
			closest = math.min(closest, (history:readPosition(first, slot, 1) - start).Magnitude)
		end
		if history:rigState(last, slot) ~= 0 then
			closest = math.min(closest, (history:readPosition(last, slot, 1) - finish).Magnitude)
		end
		if closest < math.huge then
			local lead = track.name == event.actorId or track.name == event.otherId
			table.insert(candidates, { track = track, score = if lead then -1 else closest })
		end
	end
	table.sort(candidates, function(a, b)
		if a.score == b.score then
			return a.track.slot < b.track.slot
		end
		return a.score < b.score
	end)
	return candidates
end

-- Only the event id is committed at this point. The buffer keeps recording
-- during the post-roll. Sample boundaries are resolved again at playback.
function Replay:plan(event, ball, players, officials, replayWorld)
	local history = self.buffer
	if not history or history.count < 4 then
		return
	end
	local first, action, last = clipRange(history, self.eventAt, event.ballPoint)
	if not first then
		return
	end
	local candidates = shortlist(history, self.tracks, event, first, action, last)
	if #candidates == 0 then
		return
	end
	local render = {
		folder = Instance.new("Folder"),
		parts = {},
		details = {},
		rigs = {},
		visible = {},
		world = if event.fullScreen then workspace else replayWorld,
		ball = ball,
		players = players,
		officials = officials,
		event = event,
		candidates = candidates,
		side = if event.fullScreen and event.point
			then ReplayCamera.chooseSide(history, event, self.tracks, self.eventAt)
			else nil,
		nextRig = 1,
		actors = {},
		maskGui = {},
		left = {},
		right = {},
		transforms = {},
		parked = {},
		drawParts = {},
		drawFrames = {},
	}
	render.folder.Name = "Préparation du ralenti"
	render.folder:SetAttribute("EventId", event.id)
	render.folder:SetAttribute("Kind", event.kind)
	render.folder:SetAttribute("FullScreen", event.fullScreen)
	render.folder.Parent = render.world
	if event.fullScreen then
		render.doubles = Instance.new("Folder")
		render.doubles.Name = "Doublures du ralenti"
		render.doubles:SetAttribute("EventId", event.id)
		render.doubles.Parent = render.world
	end
	self.pending = render
end

-- Called from Heartbeat, never inside the camera's render callback.
-- The staging folder is in the target world, but its anchored copies are
-- below the pitch. No live object changes until all the copies are posed.
function Replay:prepareNext()
	local old = self.retired[1]
	if old and self.disposeReady then
		self.disposeReady = false
		debug.profilebegin("PleinAxe Replay Dispose")
		for _ = 1, math.min(if old.doubles then 1 else 2, #old.models) do
			table.remove(old.models):Destroy()
		end
		if #old.models == 0 then
			if old.doubles then
				old.doubles:Destroy()
			end
			old.folder:Destroy()
			table.remove(self.retired, 1)
		end
		debug.profileend()
	end
	local render = self.pending
	if not render or render.prepared then
		return
	end
	local event = render.event
	if not render.parts[1] then
		if not ReplayRig.cloneBall(render.ball, render) then
			self:reject("ball")
			return
		end
		if event.fullScreen then
			collectMask(render.ball, render)
			-- Spread the snapshot across preparation frames, keeping the
			-- live bodies visible until the camera actually cuts.
			render.toMask = render.players:GetChildren()
			if render.officials then
				local refs = render.officials:GetChildren()
				table.move(refs, 1, #refs, #render.toMask + 1, render.toMask)
			end
		end
		return
	end
	local limit = if event.fullScreen then Tune.MaxFullscreenRigs else Tune.MaxInsetRigs
	local candidate = render.candidates[render.nextRig]
	local cloning = candidate and render.nextRig <= limit
	if render.toMask then
		for _ = 1, (if cloning and render.nextRig < math.min(limit, #render.candidates) then 2 else #render.toMask) do
			local actor = table.remove(render.toMask)
			if not actor then
				break
			end
			if actor.Parent and actor:IsA("Model") and actor.PrimaryPart then
				if not actor:GetAttribute("KitReady") then
					self:reject("kit")
					return
				end
				collectMask(actor, render, actor.PrimaryPart)
			end
		end
	end
	if cloning then
		render.nextRig += 1
		local rig = ReplayRig.clone(candidate.track, render, Tune.MaxPoseParts)
		if rig then
			table.insert(render.rigs, rig)
			render.visible[rig.name] = rig.indices[1]
		elseif
			event.fullScreen
			or candidate.track.name == event.actorId
			or candidate.track.name == event.otherId
		then
			self:reject("copy")
			return
		end
	end
	render.prepared = render.nextRig > math.min(limit, #render.candidates)
end

function Replay:begin(event, duration, clock)
	local render, history = self.pending, self.buffer
	local first, action, last, count = clipRange(history, self.eventAt, event.ballPoint)
	if not first then
		self:reject("history")
		return
	end
	if
		#render.rigs == 0
		or (event.actorId and not render.visible[event.actorId])
		or (event.otherId and not render.visible[event.otherId])
	then
		self:reject("missing-actor")
		return
	end
	for _, rig in render.rigs do
		if
			(rig.name == event.actorId or rig.name == event.otherId)
			and history:rigState(action, rig.slot) == 0
		then
			self:reject("missing-pose")
			return
		end
	end
	local impact = history.times[action]
	if event.kind == "Goal" then
		impact = event.point and history:crossing(first, last, event.point, self.eventAt, Tune.PostRoll)
		if not impact then
			self:reject("missing-crossing")
			return
		end
	end
	render.from, render.to = history.times[first], history.times[last]
	render.start, render.duration = clock, duration
	render.impact = impact
	render.folder.Name = "PleinAxeReplay"
	render.folder:SetAttribute("SampleCount", count)
	render.folder:SetAttribute("SampleBytes", history.bytes)
	if event.fullScreen then
		local anchor = Instance.new("Part")
		anchor.Name = "Masque local"
		anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = true, false, false, false
		anchor.Transparency, anchor.CFrame = 1, nowhere
		anchor.Parent = render.folder
		render.anchor, render.hiddenGui = anchor, {}
		setMask(render.ballMask, true)
		for _, gui in render.maskGui do
			if gui.Parent then
				render.hiddenGui[gui] = { adornee = gui.Adornee }
				gui.Adornee = anchor
			end
		end
	end
	self.pending = nil
	self.scene, self.render = render.folder, render
	local flight = history:readPosition(action, 0, 0)
	local origin = history:readPosition(first, 0, 0)
	self.goalSide = if flight.X >= 0 then 1 else -1
	self.cameraSide = if origin.Z >= 34 then -1 else 1
	self.angle = if event.kind == "Goal" then "goal" else "touchline"
	self.presentation = {
		id = event.id,
		kind = event.kind,
		fullScreen = event.fullScreen,
		action = event.point or flight,
		side = render.side,
		aim = event.ballPoint or flight,
		actorId = event.actorId,
		otherId = event.otherId,
		progress = 0,
	}
end

-- The camera needs the ball and every root. Only decode the rest of a
-- recorded pose when that actor reaches the final camera frustum.
local function decode(history, render, frame, poses)
	poses[1] = history:readTransform(frame, 0, 0)
	for _, rig in render.rigs do
		poses[rig.indices[1]] = if history:rigState(frame, rig.slot) > 0
			then history:readTransform(frame, rig.slot, 1)
			else nowhere
		poses[rig] = nil
	end
end

local function limbs(history, rig, poses, frame)
	if poses[rig] then
		return
	end
	for joint, index in rig.indices do
		if joint ~= 1 then
			poses[index] = history:readTransform(frame, rig.slot, joint)
		end
	end
	poses[rig] = true
end

local function drawPose(history, render, rig)
	local a, b = render.left, render.right
	local k = rig.blend
	if k < 1 then
		limbs(history, rig, a, render.lastLeft)
	end
	if k > 0 then
		limbs(history, rig, b, render.lastRight)
	end
	local pose = rig.pose
	for joint, index in rig.indices do
		if joint ~= 1 then
			render.transforms[index] = if k == 0
				then a[index]
				elseif k == 1 then b[index]
				else a[index]:Lerp(b[index], k)
		end
		pose[joint] = render.transforms[index]
	end
end

function Replay:play(clock: number, dt: number)
	local render, view, history = self.render, self.presentation, self.buffer
	local progress = (clock - render.start) / render.duration
	if progress >= 1 and view.fullScreen and progress < 1.10 then
		-- Hold the final recorded pose through the last snapshot interval.
		-- The server changes directly from Goal to Kickoff, with no live cutaway.
		progress = 1
	elseif progress >= 1 then
		self:release()
		return nil
	end
	-- Reuse the last inset between samples, including its camera. Redrawing
	-- a second 3D world every render frame competes with the live match.
	if not view.fullScreen then
		local tickIndex = math.floor((clock - render.start) * Tune.Rate)
		if render.tickIndex == tickIndex then
			view.progress = progress
			return view.ball, self.goalSide, self.cameraSide, view
		end
		dt = if render.lastDraw then clock - render.lastDraw else dt
		render.lastDraw, render.tickIndex = clock, tickIndex
		view.drawTime, view.drawStep = clock, dt
	end
	-- Monotonic time warp: near real time on the run-up, slow through impact.
	-- Only read recorded time, never advance live physics during interpolation.
	local ease = progress + 0.59 * progress * (1 - progress) * (0.50 + progress)
	local time = render.from + (render.to - render.from) * ease
	local left, right, alpha = history:bracket(time)
	if not left or not right then
		self:release()
		return nil
	end
	debug.profilebegin("PleinAxe Replay Playback")
	-- Most frame advances reuse the already decoded right-hand key.
	if left == render.lastRight and left ~= render.lastLeft then
		render.left, render.right = render.right, render.left
		render.lastLeft, render.lastRight = render.lastRight, render.lastLeft
	end
	if left ~= render.lastLeft then
		decode(history, render, left, render.left)
		render.lastLeft = left
	end
	if right ~= render.lastRight then
		decode(history, render, right, render.right)
		render.lastRight = right
	end
	local ball = render.left[1]:Lerp(render.right[1], alpha)
	render.transforms[1] = ball
	local middle = if alpha < 0.5 then left else right
	for _, rig in render.rigs do
		local state = history:rigState(middle, rig.slot)
		local other = history:rigState(if middle == left then right else left, rig.slot)
		-- Never interpolate to a parked rig on a substitution.
		local k = if state ~= other and (state == 0 or other == 0)
			then (if middle == left then 0 else 1)
			else alpha
		local root = rig.indices[1]
		render.transforms[root] = render.left[root]:Lerp(render.right[root], k)
		rig.state, rig.blend = state, k
	end
	render.hemLeft, render.hemRight, render.hemAlpha = left, right, alpha
	render.drawTime, render.drawStep = time, dt
	debug.profileend()
	local function position(id)
		local index = id and render.visible[id]
		local transform = index and render.transforms[index]
		return if transform and transform.Y > -100 then transform.Position else nil
	end
	view.progress, view.ball, view.sampleTime = progress, ball.Position, time
	view.toImpact = render.impact - time
	view.actor, view.target = position(view.actorId), position(view.otherId)
	view.focus = view.actor or view.action

	return ball.Position, self.goalSide, self.cameraSide, view
end

-- Render after the final camera blend. Read both recorded frames for new
-- entrants, even if the previous angle could not see them.
function Replay:draw(camera, aspect)
	local render, view = self.render, self.presentation
	if not render or not render.drawTime then
		return
	end
	debug.profilebegin("PleinAxe Replay Visible")
	local frame = camera.CFrame
	local slope = math.tan(math.rad(camera.FieldOfView * 0.5))
	if view.fullScreen then
		maskActors(render, frame, slope, aspect)
	end
	local parts, targets = render.drawParts, render.drawFrames
	table.clear(parts)
	table.clear(targets)
	local function append(first, last, source)
		local dest = #parts + 1
		table.move(render.parts, first, last, dest, parts)
		table.move(source or render.transforms, first, last, dest, targets)
	end
	ReplayRig.applyDetails(render, 1, render.ballDetails)
	append(1, render.ballEnd)
	for _, rig in render.rigs do
		-- Include a diving player's full reach, with hysteresis at the edge.
		local visible = rig.state > 0
			and inFrame(
				frame,
				slope,
				aspect,
				render.transforms[rig.indices[1]].Position,
				if rig.onScreen then 5.5 else 4
			)
		-- WorldModel still prepares geometry behind its camera. Hide only
		-- on crossings, and let the next visible draw place the whole rig.
		if not view.fullScreen and visible ~= rig.onScreen then
			for i = rig.first, rig.last do
				render.parts[i].LocalTransparencyModifier = if visible then 0 else 1
			end
		end
		if visible then
			drawPose(self.buffer, render, rig)
			ReplayRig.applyDetails(render, rig.firstLink, rig.lastLink)
			append(rig.first, rig.last)
		elseif view.fullScreen and rig.onScreen then
			append(rig.first, rig.last, render.parked)
		end
		rig.onScreen = visible
	end
	render.world:BulkMoveTo(parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
	for _, rig in render.rigs do
		if rig.onScreen then
			local face = rig.name == view.actorId or rig.name == view.otherId
			if rig.hem then
				local h = self.buffer
				rig.hem.Transform = h:readHem(render.hemLeft, rig.slot)
					:Lerp(h:readHem(render.hemRight, rig.slot), render.hemAlpha)
			end
			ReplayRig.animate(rig, rig.state, render.drawTime, render.drawStep, view.ball, face)
		end
	end
	render.drawTime = nil
	debug.profileend()
end

function Replay:status()
	local history = self.buffer
	return {
		capacity = if history then history.capacity else 0,
		frames = if history then history.count else 0,
		bytes = if history then history.bytes else 0,
		active = self.presentation and self.presentation.kind,
	}
end

function Replay:update(
	dt: number,
	phase: string,
	ball: BasePart?,
	players: Instance?,
	enabled: boolean,
	state,
	officials: Instance?,
	replayWorld: WorldModel?
)
	-- Multiple heartbeats can precede one render. Allow only one batch
	-- per drawn frame, including after a skip or a return to the menu.
	self.disposeReady = true
	if not enabled or not ball or not players or phase == "Menu" then
		if self.buffer or self.eventId then
			self:reset()
		end
		return nil
	end
	local clock = workspace:GetServerTimeNow()
	local launch, period = state and state.launchId, state and state.half
	if launch ~= self.launchId or period ~= self.period then
		self:reset()
		self.launchId, self.period = launch, period
	end
	local event = state and state.replay
	if event and event.id ~= self.eventId then
		self:release()
		self.rejectReason = nil
		self.eventId, self.eventAt, self.started = event.id, (state.sentAt or clock) - event.age, false
	end
	local scene = state and state.scene
	local incident = event and clock - self.eventAt < Tune.PostRoll + 0.12
	local normal = playable[phase] or (phase ~= "Paused" and state and state.restart and state.restart.ready)
	if incident or (normal and (not scene or continuousScenes[scene.kind])) then
		self:record(clock, ball, players, officials)
	end
	if not event or phase == "Paused" then
		self:release()
		return nil
	end
	if not self.started and not self.pending and (event.fullScreen or replayWorld) then
		self:plan(event, ball, players, officials, replayWorld)
		if not self.pending and clock > self.eventAt + Tune.PostRoll + 0.12 then
			self:reject("history")
		end
	end
	if self.pending and self.pending.prepared and event.ready and clock >= self.eventAt + Tune.PostRoll then
		local maxDuration = event.duration or (if event.fullScreen then Tune.GoalWindow else Tune.LiveWindow)
		local remaining = event.availableFor - math.max(0, clock - (state.sentAt or clock))
		local duration = if event.fullScreen
			then math.min(maxDuration, remaining)
			else math.min(maxDuration - 0.12, remaining - 0.09)
		self.started = true
		if duration > 0.6 then
			self:begin(event, duration, clock)
		else
			self:reject("window")
		end
	end
	if self.render then
		return self:play(clock, dt)
	end
	return nil
end

return Replay
