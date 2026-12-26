local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Face = require(ReplicatedStorage:WaitForChild("PleinAxe"):WaitForChild("FootballerFace"))

local MatchFaces = {}
MatchFaces.__index = MatchFaces

local SAMPLE_INTERVAL = 1 / 30

function MatchFaces.new()
	return setmetatable({
		clock = 0,
		nextSample = 0,
		sampled = 0,
		tracks = setmetatable({}, { __mode = "k" }),
	}, MatchFaces)
end

-- Work from the *rendered* chest and ball. The server rigs are anchored and
-- AssemblyLinearVelocity would stay zero, even during a sprint.
local function perform(track, state, target, elapsed, clock)
	local position = track.root.Position
	local movement = position - (track.position or position)
	local reset = not track.position or elapsed > 0.15 or movement.Magnitude > 4 + 22 * elapsed
	local dt = math.min(elapsed, 0.1)
	local horizontal = Vector3.new(movement.X, 0, movement.Z).Magnitude
	local mood = track.head:GetAttribute("FaceExpression")
	track.moodAge = if reset or mood ~= track.mood then 0 else track.moodAge + dt
	track.mood = mood
	local speed = if reset then 0 else horizontal / elapsed
	track.position = position
	track.reset = reset
	if reset then
		track.load, track.exhale, track.follow, track.watch = 0, 0, 0, 0
		track.distance, track.holding, track.armed = nil, nil, nil
	end

	-- A single tackle or contact shouldn't leave the player out of breath.
	-- On stopping, the mouth opens on the fall of the actual animated chest.
	local running = mood == "effort" and speed > 9
	local work = if running then math.min(1, (speed - 9) / 6) else 0
	track.load += (work - track.load) * (1 - math.exp(-dt * (if running then 2.4 else 1.15)))
	local falling = -movement.Y / elapsed
	local breathing = speed < 2 and math.abs(falling) < 0.15 and not reset
	local air = if breathing then math.clamp(0.5 + falling * 13, 0, 1) else 0
	track.exhale += (air - track.exhale) * (1 - math.exp(-10 * dt))
	track.running = running
	track.follow = if track.armed and mood ~= "windup" then 0.42 else math.max(0, track.follow - dt)
	track.armed = mood == "windup"

	local distance = if target then (target - position).Magnitude else math.huge
	local owner = state.ownerId == track.id
	local approaching = track.distance and distance < track.distance - 2 * elapsed
	local receiver = not state.ownerId and distance < 7 and approaching
	local taking = state.restart and state.restart.takerId == track.id
	local holding = owner or taking
	if holding and not track.holding then
		track.check = clock
	elseif holding and clock - track.check > 0.62 then
		-- Let a dribbler see the ball close on the instep. If it stays at
		-- rest, alternate brief looks down with much longer looks upfield.
		local interval = if taking then 2.4 elseif speed < 2 then 1.8 else 1.12
		if (owner and approaching and distance < 3.8) or clock - track.check > interval + track.offset * 0.35 then
			track.check = clock
		end
	end
	track.distance, track.holding = distance, holding
	local watch = 0.24
	if track.armed or track.follow > 0 or receiver then
		watch = 1
	elseif holding then
		watch = if clock - track.check < 0.19 then 0.98 else 0.06
	elseif distance < 10 then
		watch = 0.68
	end
	if not target or mood == "satisfied" or mood == "disappointed" or mood == "protest" then
		watch = 0
	end
	track.watch += (watch - track.watch) * (1 - math.exp(-24 * dt))
end

function MatchFaces:update(state, camera, dt: number, reveal: boolean?)
	if dt <= 0 then
		return
	end
	self.clock += dt
	if not reveal and self.clock + 1e-6 < self.nextSample then
		return
	end
	local elapsed = self.clock - self.sampled
	self.sampled = self.clock
	-- A newly revealed portrait can get an early sample. It must not
	-- advance the normal 30 Hz clock for the following visible frames.
	if self.clock + 1e-6 >= self.nextSample then
		self.nextSample += (1 + math.floor((self.clock + 1e-6 - self.nextSample) / SAMPLE_INTERVAL)) * SAMPLE_INTERVAL
	end
	if state.phase == "Menu" or state.phase == "Preparing" or state.coverLate then
		if next(self.tracks) then
			table.clear(self.tracks)
		end
		return
	end
	local replay = if camera.replaying then camera.replay.scene else nil
	local footballers = replay or camera:getFootballers()
	local view = workspace.CurrentCamera
	if not (footballers and view) then
		return
	end
	local ball = if replay then replay:FindFirstChild("Ball") else camera:getBall()
	local active = replay ~= nil or state.phase == "Playing" or state.phase == "Shootout" or state.restart ~= nil
	local target = if active and ball then ball.Position else nil
	local paused = state.phase == "Paused" or GuiService.ReducedMotionEnabled
	for _, model in footballers:GetChildren() do
		local track = self.tracks[model]
		if not track or not track.expression.Parent or not track.head.Parent or not track.root.Parent then
			local head = model:FindFirstChild("Tête")
			local expression = head and head:FindFirstChild("Expression")
			if not expression or not model.PrimaryPart then
				continue
			end
			track = {
				head = head,
				id = model.Name,
				root = model.PrimaryPart,
				expression = expression,
				offset = ((head:GetAttribute("FaceSeed") or 0) % 97) * 0.009,
			}
			self.tracks[model] = track
		end
		-- MatchKits selects the portrait by projected size, not distance.
		-- The wide proxy has no moving eyelids or jaw.
		local expression = track.expression
		if expression and expression.Transparency < 1 and expression.LocalTransparencyModifier < 1 then
			perform(track, state, target, elapsed, self.clock)
			Face.step(track.head, self.clock, elapsed, target, paused, track)
			if paused then
				track.position = nil
			end
		else
			track.position = nil
		end
	end
end

return MatchFaces
