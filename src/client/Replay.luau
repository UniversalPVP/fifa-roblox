local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Tune = require(Shared.Constants).Replay
local ReplayBuffer = require(script.Parent.ReplayBuffer)
local ReplayRig = require(script.Parent.ReplayRig)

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

local function collectMask(model: Instance, render)
	local function conceal(item)
		if item:IsA("BasePart") and item.Transparency < 1 then
			table.insert(render.maskParts, item)
		elseif item:IsA("BillboardGui") or item:IsA("SurfaceGui") then
			table.insert(render.maskGui, item)
		end
	end
	conceal(model)
	for _, item in model:GetDescendants() do
		conceal(item)
	end
end

function Replay:release()
	local render = self.render or self.pending
	self.pending = nil
	if not render then
		return
	end
	if render.hiddenParts then
		for part, modifier in render.hiddenParts do
			if part.Parent then
				part.LocalTransparencyModifier = modifier
			end
		end
		for gui, prior in render.hiddenGui do
			if gui.Parent and gui.Adornee == render.anchor then
				gui.Adornee = prior.adornee
			end
		end
	end
	-- Detach once, including the ball. No last pose or off-field jump
	-- can leak into the live camera. Dispose of the copies off-world.
	render.folder.Parent = nil
	local models = {}
	for _, rig in render.rigs do
		table.insert(models, rig.model)
	end
	table.insert(self.retired, { folder = render.folder, models = models, defer = true })
	self.scene, self.render, self.presentation = nil, nil, nil
end

function Replay:skip(): boolean
	if not self.render then
		return false
	end
	self:release()
	return true
end

function Replay:reset()
	self:release()
	self.buffer, self.nextSample, self.scanAt = nil, nil, nil
	self.eventId, self.eventAt, self.started = nil, nil, false
	table.clear(self.tracks)
	table.clear(self.sources)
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
	local sample = history:beginFrame(clock)
	history:writeTransform(sample, 0, 0, ball.CFrame)
	for slot, track in self.tracks do
		local parent = track.model.Parent
		if parent == players or (officials and parent == officials) then
			track.lastSeen = clock
			history:setRigState(sample, slot, ReplayRig.state(track))
			for pose, instance in track.poses do
				history:writeTransform(sample, slot, pose, instance.CFrame)
			end
		end
	end
	debug.profileend()
end

-- Avoid interpolating across a reset of the ball or a gap in the capture.
local function adjacent(history, first: number, second: number): boolean
	local dt = history.times[second] - history.times[first]
	local displacement = (history:readPosition(second, 0, 0) - history:readPosition(first, 0, 0)).Magnitude
	return dt <= 0.32 and displacement <= math.max(12, 185 * dt)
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
		if history.times[earlier] < first or not adjacent(history, earlier, current) then
			break
		end
		lo -= 1
	end
	while hi < history.count do
		local current, later = history:frameIndex(hi), history:frameIndex(hi + 1)
		if history.times[later] > last or not adjacent(history, current, later) then
			break
		end
		hi += 1
	end
	local from, to = history:frameIndex(lo), history:frameIndex(hi)
	if history.times[to] - history.times[from] < 0.40 then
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
		candidates = shortlist(history, self.tracks, event, first, action, last),
		nextRig = 1,
		maskParts = {},
		maskGui = {},
		left = {},
		right = {},
		transforms = {},
		drawParts = {},
		drawFrames = {},
	}
	render.folder.Name = "Préparation du ralenti"
	render.folder:SetAttribute("EventId", event.id)
	render.folder:SetAttribute("Kind", event.kind)
	render.folder:SetAttribute("FullScreen", event.fullScreen)
	render.folder.Parent = render.world
	self.pending = render
end

-- Called from Heartbeat, never inside the camera's render callback.
-- The staging folder is in the target world, but its anchored copies are
-- below the pitch. No live object changes until all the copies are posed.
function Replay:prepareNext()
	local old = self.retired[1]
	if old and old.defer then
		-- The renderer is already removing the detached scene this frame.
		old.defer = false
	elseif old then
		for _ = 1, math.min(2, #old.models) do
			table.remove(old.models):Destroy()
		end
		if #old.models == 0 then
			old.folder:Destroy()
			table.remove(self.retired, 1)
		end
	end
	local render = self.pending
	if not render or render.prepared then
		return
	end
	local event = render.event
	if not render.parts[1] then
		if not ReplayRig.cloneBall(render.ball, render) then
			self.started = true
			self:release()
			return
		end
		if event.fullScreen then
			collectMask(render.ball, render)
			collectMask(render.players, render)
			if render.officials then
				collectMask(render.officials, render)
			end
		end
		return
	end
	local limit = if event.fullScreen then Tune.MaxFullscreenRigs else Tune.MaxInsetRigs
	local candidate = render.candidates[render.nextRig]
	if candidate and render.nextRig <= limit then
		render.nextRig += 1
		local rig = ReplayRig.clone(candidate.track, render, Tune.MaxPoseParts)
		if rig then
			table.insert(render.rigs, rig)
			render.visible[rig.name] = rig.indices[1]
		end
	end
	render.prepared = render.nextRig > math.min(limit, #render.candidates)
end

function Replay:begin(event, duration, clock)
	local render, history = self.pending, self.buffer
	local first, action, last, count = clipRange(history, self.eventAt, event.ballPoint)
	if not first then
		self:release()
		return
	end
	render.from, render.to = history.times[first], history.times[last]
	render.start, render.duration = clock, duration
	render.folder.Name = "PleinAxeReplay"
	render.folder:SetAttribute("SampleCount", count)
	render.folder:SetAttribute("SampleBytes", history.bytes)
	if event.fullScreen then
		local anchor = Instance.new("Part")
		anchor.Name = "Masque local"
		anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = true, false, false, false
		anchor.Transparency, anchor.CFrame = 1, nowhere
		anchor.Parent = render.folder
		render.anchor, render.hiddenParts, render.hiddenGui = anchor, {}, {}
		for _, part in render.maskParts do
			if part.Parent then
				render.hiddenParts[part] = part.LocalTransparencyModifier
				part.LocalTransparencyModifier = 1
			end
		end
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
		aim = event.ballPoint or flight,
		actorId = event.actorId,
		otherId = event.otherId,
		progress = 0,
	}
end

local function decode(history, render, frame, poses)
	poses[1] = history:readTransform(frame, 0, 0)
	for _, rig in render.rigs do
		local state = history:rigState(frame, rig.slot)
		for pose, index in rig.indices do
			poses[index] = if state > 0 then history:readTransform(frame, rig.slot, pose) else nowhere
		end
	end
end

function Replay:play(clock: number, dt: number)
	local render, view, history = self.render, self.presentation, self.buffer
	local progress = (clock - render.start) / render.duration
	if progress >= 1 then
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
	local ease = progress + 0.71 * progress * progress * (1 - progress)
	local time = render.from + (render.to - render.from) * ease
	local left, right, alpha = history:bracket(time)
	if not left or not right then
		self:release()
		return nil
	end
	debug.profilebegin("PleinAxe Replay Playback")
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
		if
			history:rigState(left, rig.slot) ~= history:rigState(right, rig.slot)
			and (history:rigState(left, rig.slot) == 0 or history:rigState(right, rig.slot) == 0)
		then
			local nearest = if middle == left then render.left else render.right
			for _, index in rig.indices do
				render.transforms[index] = nearest[index]
			end
		else
			for _, index in rig.indices do
				render.transforms[index] = render.left[index]:Lerp(render.right[index], alpha)
			end
		end
		rig.state = state
	end
	render.drawTime, render.drawStep = time, dt
	debug.profileend()
	local function position(id)
		local index = id and render.visible[id]
		local transform = index and render.transforms[index]
		return if transform and transform.Y > -100 then transform.Position else nil
	end
	view.progress, view.ball = progress, ball.Position
	view.actor, view.target = position(view.actorId), position(view.otherId)
	view.focus = view.actor or view.action

	return ball.Position, self.goalSide, self.cameraSide, view
end

-- Render after the final camera blend. Keep every recorded pose available
-- for angle changes, but only submit assemblies which can be seen this frame.
function Replay:draw(camera, aspect)
	local render, view = self.render, self.presentation
	if not render or not render.drawTime then
		return
	end
	debug.profilebegin("PleinAxe Replay Visible")
	local frame = camera.CFrame
	local slope = math.tan(math.rad(camera.FieldOfView * 0.5))
	local parts, targets = render.drawParts, render.drawFrames
	table.clear(parts)
	table.clear(targets)
	local function append(first, last)
		local dest = #parts + 1
		table.move(render.parts, first, last, dest, parts)
		table.move(render.transforms, first, last, dest, targets)
	end
	ReplayRig.applyDetails(render, 1, render.ballDetails)
	append(1, render.ballEnd)
	for _, rig in render.rigs do
		local center = frame:PointToObjectSpace(render.transforms[rig.indices[1]].Position)
		local h = math.max(0, -center.Z) * slope
		-- Include a diving player's full reach, with hysteresis at the edge.
		local margin = if rig.onScreen then 5.5 else 4
		local visible = rig.state > 0
			and center.Z < margin
			and math.abs(center.Y) < h + margin
			and math.abs(center.X) < h * aspect + margin
		-- WorldModel still prepares geometry behind its camera. Hide only
		-- on crossings, and let the next visible draw place the whole rig.
		if not view.fullScreen and visible ~= rig.onScreen then
			for i = rig.first, rig.last do
				render.parts[i].LocalTransparencyModifier = if visible then 0 else 1
			end
		end
		if visible then
			ReplayRig.applyDetails(render, rig.firstLink, rig.lastLink)
			append(rig.first, rig.last)
		elseif view.fullScreen and rig.onScreen then
			rig.model:PivotTo(nowhere)
		end
		rig.onScreen = visible
	end
	render.world:BulkMoveTo(parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
	for _, rig in render.rigs do
		if rig.onScreen then
			local face = rig.name == view.actorId or rig.name == view.otherId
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
	if not enabled or not ball or not players or phase == "Menu" then
		if self.buffer or self.eventId then
			self:reset()
		end
		return nil
	end
	local clock = workspace:GetServerTimeNow()
	local event = state and state.replay
	if event and event.id ~= self.eventId then
		self:release()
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
	end
	if self.pending and self.pending.prepared and event.ready and clock >= self.eventAt + Tune.PostRoll then
		local maxDuration = event.duration or (if event.fullScreen then Tune.GoalWindow else Tune.LiveWindow)
		local remaining = event.availableFor - math.max(0, clock - (state.sentAt or clock))
		local duration = math.min(maxDuration - 0.12, remaining - 0.09)
		self.started = true
		if duration > 0.6 then
			self:begin(event, duration, clock)
		else
			self:release()
		end
	end
	if self.render then
		return self:play(clock, dt)
	end
	return nil
end

return Replay
