-- Cosmetic playback only. Nothing here participates in possession, collisions,
-- action validation or the match clock. One playhead for all bodies and the ball.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Codec = require(Shared.MotionCodec)
local joints = require(Shared.FootballerSkeleton).joints
local Tune = require(Shared.Constants).Network
local Playback = {}
Playback.__index = Playback
local capacity = 5
local interval = 1 / Tune.PoseHz

local function track()
	return { count = 0, head = 0, samples = table.create(capacity) }
end

local function push(t, stamp)
	if t.last and stamp - t.last > Tune.Stale then
		t.count = 0
	end
	t.last = stamp
	t.head = t.head % capacity + 1
	t.count = math.min(t.count + 1, capacity)
	local frames = t.samples[t.head]
	if not frames then
		frames = table.create(15)
		t.samples[t.head] = frames
	end
	frames.at = stamp
	return frames
end

local function bracket(t, time)
	local right = t.samples[t.head]
	for j = 1, t.count - 1 do
		local left = t.samples[(t.head - 1 - j) % capacity + 1]
		if left.at <= time then
			return left, right, math.min(1, (time - left.at) / (right.at - left.at))
		end
		right = left
	end
	return right, right, 1
end

local function bind(model)
	local parts, motors, offsets = {}, {}, {}
	local count = 0
	for _, part in model:GetChildren() do
		local j = part:GetAttribute("PoseIndex")
		if j then
			if not part:IsA("BasePart") or j < 1 or j > 15 or parts[j] then
				return nil
			end
			local joint = if j == 1 or j == 6 then part else part:FindFirstChildWhichIsA("Motor6D")
			if not joint then
				return nil
			end
			parts[j] = part
			if j ~= 1 and j ~= 6 then
				motors[j] = joint
				offsets[j] = joint.C1:Inverse()
			end
			count += 1
		end
	end
	if count ~= 15 then
		return nil
	end
	for _, link in joints do
		local joint = motors[link[2]]
		if joint.Part0 ~= parts[link[1]] or joint.Part1 ~= parts[link[2]] then
			return nil
		end
	end
	local t = track()
	t.parts, t.model = parts, model
	t.motors, t.offsets, t.world = motors, offsets, table.create(15)
	return t
end

function Playback.new(remote)
	local self = setmetatable({ tracks = {}, groups = {}, sequence = 0, lead = Vector3.zero }, Playback)
	self.parts, self.targets, self.previewFrames = {}, {}, {}
	self.deferred, self.cutUploads = {}, 0
	self.worlds = {}
	remote.OnClientEvent:Connect(function(data)
		if self.epoch and buffer.readu32(data, 1) == self.epoch then
			self:receive(data)
		end
	end)
	return self
end

local function release(t)
	if not t.driven or not t.model.Parent then
		return
	end
	for j = 2, 15 do
		if j ~= 6 then
			t.parts[j].Anchored = false
			t.motors[j].Enabled = true
		end
	end
	t.driven, t.upload, t.sentRoot = false, nil, nil
end

function Playback:state(state)
	if self.epoch == state.motionEpoch and self.launchId == state.launchId then
		return
	end
	self.epoch, self.launchId = state.motionEpoch, state.launchId
	self.focus, self.pending, self.ack = nil, nil, 0
	self.lastIntent = Vector3.zero
	self.lead = Vector3.zero
	self.latest, self.arrival, self.cursor = nil, nil, nil
	self.stalled, self.generation = false, nil
	self.jitter = 0
	for _, t in self.tracks do
		release(t)
	end
	table.clear(self.parts)
	table.clear(self.targets)
	table.clear(self.deferred)
	table.clear(self.tracks)
	table.clear(self.worlds)
	table.clear(self.groups)
	self.ball = track()
	self.arena = workspace:FindFirstChild("PleinAxeArena")
end

function Playback:command(name, data, state)
	if name ~= "Move" and name ~= "Action" then
		return
	end
	data.epoch = state.motionEpoch
	if name == "Move" and self.epoch then
		self.sequence += 1
		data.seq = self.sequence
		local intent = Vector3.new(data.x, 0, data.z)
		-- Input also sends a heartbeat while held. It should refresh the server
		-- timeout without restarting the preview at every confirmation.
		if (intent - self.lastIntent).Magnitude < 0.04 and intent.Magnitude > 0 then
			return
		end
		self.lastIntent = intent
		self.pending = {
			seq = self.sequence,
			selected = state.selected,
			direction = intent,
			start = os.clock(),
		}
	end
end

function Playback:receive(data)
	local group = buffer.readu8(data, 0)
	local seq = buffer.readu32(data, 5)
	if seq <= (self.groups[group] or 0) then
		return
	end
	local arena = self.arena
	if not arena or not arena.Parent then
		arena = workspace:FindFirstChild("PleinAxeArena")
		if not arena then
			return
		end
		self.arena = arena
	end
	local folder = arena:FindFirstChild("Footballers")
	if not folder then
		return
	end
	self.groups[group] = seq
	local stamp = buffer.readf64(data, 9)
	local now = os.clock()
	if not self.latest or stamp > self.latest then
		if not self.latest or now - self.arrival > Tune.Stale then
			self.cursor = stamp - interval
		else
			local variation = math.abs((now - self.arrival) - (stamp - self.latest))
			self.jitter += (math.min(variation, 0.09) - self.jitter) * 0.15
		end
		self.latest, self.arrival = stamp, now
		self.stalled = false
		self.ack = buffer.readu32(data, 29)
		local selected = buffer.readu16(data, 33)
		if self.focus ~= selected then
			self.lead = Vector3.zero
			self.focus = selected
		end
		local generation = buffer.readu16(data, 35)
		if self.generation ~= generation then
			self.ball.count = 0
			self.generation = generation
		end
		local frames = push(self.ball, stamp)
		frames[1] = Codec.read(data, 17, Codec.World)
	end
	-- A group can arrive before the character model on an initial replication.
	local scanned = false
	for i = Codec.Header, buffer.len(data) - Codec.Stride, Codec.Stride do
		local id = buffer.readu16(data, i)
		if not self.tracks[id] and not scanned then
			scanned = true
			for _, model in folder:GetChildren() do
				local key = model:GetAttribute("MotionId")
				if
					key
					and not self.tracks[key]
					and (not self.launchId or model:GetAttribute("LaunchId") == self.launchId)
				then
					self.tracks[key] = bind(model)
				end
			end
		end
		local t = self.tracks[id]
		if t and (not t.last or stamp > t.last) then
			t.arrival = now
			Codec.unpackRig(data, i, push(t, stamp))
		end
	end
end

local function blend(a, b, weight)
	return if weight == 1 then b else a:Lerp(b, weight)
end

-- Limit dead reckoning to a fraction of a packet interval. Never extend a
-- stationary ball, a reset, a long gap or a teleport.
local function extrapolate(a, b, cursor, limit)
	local span = b.at - a.at
	if cursor <= b.at or span <= 0 or span > interval * 2.5 then
		return Vector3.zero
	end
	local delta = b[1].Position - a[1].Position
	if delta.Magnitude > limit * span then
		return Vector3.zero
	end
	return delta * (math.min(Tune.Extrapolate, cursor - b.at) / span)
end

local function outside(frame, slope, aspect, point)
	local p = frame:PointToObjectSpace(point)
	local half = math.max(0, -p.Z) * slope
	return p.Z > 7 or math.abs(p.Y) > half + 7 or math.abs(p.X) > half * aspect + 7
end

local function append(batch, targets, t, now)
	t.upload, t.sentRoot = now, t.world[1]
	local start = #batch + 1
	table.move(t.parts, 1, 15, start, batch)
	table.move(t.world, 1, 15, start, targets)
end

function Playback:draw(dt)
	self.cutUploads = 0
	table.clear(self.deferred)
	if not self.latest then
		return
	end
	local now = os.clock()
	if now - self.arrival > Tune.Stale then
		if self.stalled then
			return
		end
		self.stalled = true
		table.clear(self.worlds)
		for _, t in self.tracks do
			release(t)
		end
		return
	end
	local delay = math.clamp(Tune.PlayoutMin + 1.6 * self.jitter, Tune.PlayoutMin, Tune.PlayoutMax)
	local goal = self.latest + math.min(now - self.arrival, interval) - delay
	local cursor = math.min(
		self.latest + Tune.Extrapolate,
		self.cursor + dt * math.clamp(1 + (goal - self.cursor - dt) * 8, 0.62, 1.35)
	)
	self.cursor = math.max(cursor, self.latest - Tune.Stale)
	cursor = self.cursor
	local ball = self.arena:FindFirstChild("Ball")
	if ball then
		local a, b, k = bracket(self.ball, cursor)
		local cf = blend(a[1], b[1], k)
		local advance = extrapolate(a, b, cursor, 75)
		ball.CFrame = cf + Vector3.new(advance.X, math.max(advance.Y, math.min(0, b[1].Y - cf.Y)), advance.Z)
	end
	local batch, targets = self.parts, self.targets
	table.clear(batch)
	table.clear(targets)
	local view = workspace.CurrentCamera
	local frame = view and view.CFrame
	local slope = if view then math.tan(math.rad(view.FieldOfView * 0.5)) else 0
	local aspect = if view then view.ViewportSize.X / math.max(1, view.ViewportSize.Y) else 1
	for id, t in self.tracks do
		if not t.arrival or now - t.arrival > Tune.Stale or not t.model.Parent then
			release(t)
			self.worlds[t.model] = nil
			if not t.model.Parent then
				self.tracks[id] = nil
			end
			continue
		end
		local a, b, k = bracket(t, cursor)
		local advance = extrapolate(a, b, cursor, 30)
		-- The visible kit is local. Pose the non-colliding anchors together like replay
		-- drivers rather than invalidating the entire assembly at every joint write.
		if not t.driven then
			for j, motor in t.motors do
				motor.Enabled = false
				t.parts[j].Anchored = true
			end
			t.driven = true
		end
		local world = t.world
		world[1] = blend(a[1], b[1], k) + advance
		world[6] = blend(a[6], b[6], k) + Vector3.new(advance.X, 0, advance.Z)
		for _, link in joints do
			local j = link[2]
			world[j] = world[link[1]] * blend(a[j], b[j], k) * t.offsets[j]
		end
		-- The radar and the recorder read every decoded pose, even off camera.
		-- Only skip the expensive physical upload of a whole off-screen assembly.
		self.worlds[t.model] = world
		-- The full track stays at native rate for recording and selection.
		-- Off-camera parts can wait 3 samples, except when replicated.
		if frame and id ~= self.focus and t.upload and now - t.upload < 3 * interval then
			-- A periodic server refresh can replace the root even when the
			-- client has anchored the limbs. Never skip that repair, or a
			-- camera cut can pick up the old head at the new torso position.
			if
				outside(frame, slope, aspect, world[1].Position) and t.sentRoot:FuzzyEq(t.parts[1].CFrame, 0.0001)
			then
				table.insert(self.deferred, t)
				continue
			end
		end
		append(batch, targets, t, now)
	end
	if #batch > 0 then
		workspace:BulkMoveTo(batch, targets, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Draw precedes Camera:update so that framing/recording can read the fresh
-- ball and selected player. Recheck ONLY deferred assemblies against the
-- final frustum before the kit, face and indicators see a new angle.
local function reveal(self, view)
	local frame, size = view.CFrame, view.ViewportSize
	local slope = math.tan(math.rad(view.FieldOfView) * 0.5)
	local aspect = size.X / math.max(1, size.Y)
	local batch, targets = self.parts, self.targets
	for _, t in self.deferred do
		if not outside(frame, slope, aspect, t.world[1].Position) then
			if self.cutUploads == 0 then
				table.clear(batch)
				table.clear(targets)
			end
			append(batch, targets, t, os.clock())
			self.cutUploads += 1
		end
	end
	if self.cutUploads > 0 then
		workspace:BulkMoveTo(batch, targets, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Give immediate, bounded feedback to a new off-ball run. The camera and
-- replay have already sampled the authoritative track. Do not predict a touch.
function Playback:preview(state, dt, replaying)
	if not replaying and self.deferred[1] and workspace.CurrentCamera then
		reveal(self, workspace.CurrentCamera)
	end
	local t = self.focus and self.tracks[self.focus]
	if not t or not t.driven or not t.arrival or not t.model.Parent or os.clock() - t.arrival > Tune.Stale then
		return
	end
	local request = self.pending
	local ball = self.arena:FindFirstChild("Ball")
	local root = t.parts[1]
	if
		replaying
		or not state.isHost
		or t.model.Name ~= state.selected
		or state.ownerId == state.selected
		or not ball
		or (ball.Position - root.Position).Magnitude < 5
		or state.decision
		or state.scene
		or state.penaltyFlight
		or t.model:GetAttribute("Keeper")
	then
		self.lead = Vector3.zero
		return
	end
	local target = Vector3.zero
	if
		request
		and request.seq > self.ack
		and request.selected == state.selected
		and os.clock() - request.start < Tune.Stale
	then
		target = request.direction * Tune.LeadLimit
	end
	self.lead = self.lead:Lerp(target, 1 - math.exp(-dt * 20))
	if self.lead.Magnitude > 0.002 then
		for j = 1, 15 do
			self.previewFrames[j] = t.world[j] + self.lead
		end
		workspace:BulkMoveTo(t.parts, self.previewFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Playback
