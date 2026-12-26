local Weave = require(script.Parent.GoalWeave)
local Fabric = require(script.Parent.PitchFabric)
local GuiService = game:GetService("GuiService")
local Pose = require(game:GetService("ReplicatedStorage").PleinAxe.AthletePose)

local PitchEffects = {}
PitchEffects.__index = PitchEffects

local minimumBetweenBursts = 0.115
local footNames = { [-1] = "Crampon gauche", [1] = "Crampon droit" }
-- The net and the posts are still live between crossing the line and
-- switching to replay. Grass, unlike ball contact, needs a playable pitch.
local quiet = { Menu = true, Preparing = true, Paused = true, Fulltime = true, Halftime = true }

local function grassEmitter(folder, index)
	local part = Instance.new("Part")
	part.Name = "Herbe" .. index
	part.Size = Vector3.new(0.06, 0.06, 0.06)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.CastShadow, part.Transparency = false, 1
	part.Parent = folder
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = "rbxasset://textures/particles/SquareParticle.png"
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.SpreadAngle = Vector2.new(29, 22)
	emitter.Speed = NumberRange.new(2.8, 4.9)
	emitter.Acceleration = Vector3.new(0, -17, 0)
	emitter.Lifetime = NumberRange.new(0.18, 0.30)
	emitter.Rotation = NumberRange.new(-85, 85)
	emitter.RotSpeed = NumberRange.new(-110, 110)
	emitter.Squash = NumberSequence.new(-0.36)
	emitter.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.078), NumberSequenceKeypoint.new(1, 0.025) })
	emitter.Transparency =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(Color3.fromRGB(110, 146, 81), Color3.fromRGB(63, 107, 62))
	emitter.LightInfluence = 0.55
	emitter.Parent = part
	return { part = part, emitter = emitter, busyUntil = 0 }
end

function PitchEffects.new(audio, settings, constants)
	local folder = Instance.new("Folder")
	folder.Name = "PleinAxePelouse"
	folder.Parent = workspace
	local grass = {}
	for index = 1, 4 do
		grass[index] = grassEmitter(folder, index)
	end
	return setmetatable({
		audio = audio,
		fabric = Fabric.new(),
		settings = settings,
		field = constants.Field,
		maxStepAge = constants.Network.PlayoutMax + 2 / constants.Network.PoseHz,
		grass = grass,
		grassSlot = 0,
		nextBurst = 0,
		steps = {},
		pendingSteps = {},
		pendingSlides = {},
		onPitch = false,
	}, PitchEffects)
end

function PitchEffects:emitGrass(position: Vector3, direction: Vector3, selected: boolean, slide: boolean, model: Model)
	local now = os.clock()
	if not self.onPitch or not self.steps[model] or self.settings.quality == 1 or GuiService.ReducedMotionEnabled
		or (not slide and now < self.nextBurst) then
		return
	end
	-- A tackle can coincide with another player's step. Never move an
	-- emitter that still owns a visible burst, even in a crowded box.
	local slot = self.grassSlot % #self.grass + 1
	local entry = self.grass[slot]
	if now < entry.busyUntil then
		return
	end
	self.grassSlot = slot
	entry.busyUntil = now + entry.emitter.Lifetime.Max
	self.nextBurst = now + minimumBetweenBursts
	local origin = Vector3.new(position.X, 0.045, position.Z)
	local spray = Vector3.new(-direction.X, if slide then 0.78 else 0.64, -direction.Z)
	entry.part.CFrame = CFrame.lookAt(origin, origin + spray)
	local count = if slide then 6 elseif selected then 3 else 2
	entry.emitter:Emit(count)
	return count
end

function PitchEffects:clearGrass()
	for _, entry in self.grass do
		if entry.busyUntil > 0 then
			entry.emitter:Clear()
			entry.busyUntil = 0
		end
	end
	self.grassSlot, self.nextBurst = 0, 0
end

function PitchEffects:resetSurface(active)
	if self.onPitch then
		self:clearGrass()
		for _, foot in self.audio.steps do
			foot:Stop()
		end
	end
	table.clear(self.pendingSteps)
	table.clear(self.pendingSlides)
	self.onPitch = active
	-- Mark attributes already present on entry as consumed. Signals can
	-- be deferred until after a cut, substitution or pause.
	for model, track in self.steps do
		track.step = model:GetAttribute("FootfallSequence")
		track.slide = model:GetAttribute("SlideSequence")
		track.slidingUntil = 0
	end
end

function PitchEffects:watchFootballers(footballers)
	if self.footballers == footballers then
		return
	end
	for _, track in self.steps do
		track.stepSignal:Disconnect()
		track.slideSignal:Disconnect()
	end
	table.clear(self.steps)
	self:resetSurface(false)
	if self.rosterAdded then
		self.rosterAdded:Disconnect()
		self.rosterRemoved:Disconnect()
		self.rosterAdded, self.rosterRemoved = nil, nil
	end
	self.footballers = footballers
	if not footballers then
		return
	end
	local function watch(model)
		if not model:IsA("Model") or self.steps[model] then
			return
		end
		local track = {
			step = model:GetAttribute("FootfallSequence"),
			slide = model:GetAttribute("SlideSequence"),
			slidingUntil = 0,
		}
		self.steps[model] = track
		track.stepSignal = model:GetAttributeChangedSignal("FootfallSequence"):Connect(function()
			local n = model:GetAttribute("FootfallSequence")
			if self.steps[model] ~= track or not n or n <= (track.step or 0) then
				return
			end
			track.step = n
			if self.onPitch and os.clock() >= track.slidingUntil then
				self.pendingSteps[model] = os.clock()
			end
		end)
		track.slideSignal = model:GetAttributeChangedSignal("SlideSequence"):Connect(function()
			local n = model:GetAttribute("SlideSequence")
			if self.steps[model] ~= track or not n or n <= (track.slide or 0) then
				return
			end
			track.slide = n
			if self.onPitch then
				local now = os.clock()
				track.slidingUntil = now + 0.36
				self.pendingSteps[model], self.pendingSlides[model] = nil, now
			end
		end)
	end
	self.rosterAdded = footballers.ChildAdded:Connect(watch)
	self.rosterRemoved = footballers.ChildRemoved:Connect(function(model)
		local track = self.steps[model]
		if track then
			track.stepSignal:Disconnect()
			track.slideSignal:Disconnect()
			self.steps[model], self.pendingSteps[model] = nil, nil
			self.fabric.shirts[model] = nil
			self.pendingSlides[model] = nil
		end
	end)
	for _, model in footballers:GetChildren() do
		watch(model)
	end
end

function PitchEffects:impacts(ball, phase, playing, playback, dt)
	local same = ball ~= nil and self.ball == ball
	local net = ball and ball:GetAttribute("NetSequence")
	local frame = ball and ball:GetAttribute("FrameSequence")
	local reset = ball and ball:GetAttribute("BallReset")
	if not same or phase == "Menu" or reset ~= self.reset then
		self.impact = nil
	end
	if same and playing and frame and frame > (self.frameSequence or 0) then
		self.audio:contact("post", 1, ball:GetAttribute("FrameSpeed") or 0)
	end
	local hit = self.impact
	if same and playing and net and net > (self.netSequence or 0) then
		local at = ball:GetAttribute("NetHit")
		local velocity = ball:GetAttribute("NetIncoming")
		local normal = ball:GetAttribute("NetNormal")
		if at and velocity and normal then
			local age = math.clamp(ball:GetAttribute("NetAge") or 0, 0, 0.08)
			hit = {
				at = at,
				velocity = velocity,
				normal = normal,
				stamp = workspace:GetServerTimeNow() - age,
				age = age,
			}
			self.impact = hit
			self.audio:contact("net", 1, math.abs(velocity:Dot(normal)))
		end
	elseif hit and phase ~= "Paused" then
		hit.age += dt
	end
	self.netSequence, self.frameSequence, self.reset = net, frame, reset
	local age = hit and hit.age or 0
	if playback and playback.fullScreen and hit and playback.sampleTime then
		age = playback.sampleTime - hit.stamp
	end
	Weave.update(hit, age)
end

-- A replicated step can precede its displayed pose by the interpolation
-- delay. Wait for the sole, not the centre of a tilted boot, to meet turf.
local function planted(model, side, field)
	local shoe = model:FindFirstChild(footNames[side])
	if not shoe or not shoe:IsA("BasePart") or not model.PrimaryPart then
		return nil
	end
	local cf = shoe.CFrame
	local p = cf.Position
	local offset = p - model.PrimaryPart.Position
	if math.abs(p.X) > field.HalfLength or math.abs(p.Z) > field.HalfWidth
		or offset.X ^ 2 + offset.Z ^ 2 > 3.2 ^ 2 then
		return nil
	end
	local bottom = p.Y - (model:GetAttribute("RigScale") or 1)
		* (Pose.BootHeight * math.abs(cf.UpVector.Y)
			+ 0.33 * math.abs(cf.LookVector.Y) + 0.11 * math.abs(cf.RightVector.Y))
	return if bottom >= -0.18 and bottom <= 0.085 then p else nil
end

function PitchEffects:slideGrass(now)
	for model, stamp in self.pendingSlides do
		local p = model:GetAttribute("SlideOrigin")
		local dir = model:GetAttribute("SlideDirection")
		if now - stamp > self.maxStepAge or typeof(p) ~= "Vector3" or typeof(dir) ~= "Vector3"
			or math.abs(p.X) > self.field.HalfLength or math.abs(p.Z) > self.field.HalfWidth then
			self.pendingSlides[model] = nil
			continue
		end
		local a, b = planted(model, -1, self.field), planted(model, 1, self.field)
		local near = if a and (not b or (p - a).Magnitude <= (p - b).Magnitude) then a else b
		if near and (near - p).Magnitude <= 2.45 then
			self.pendingSlides[model] = nil
			self:emitGrass(near, dir, false, true, model)
		end
	end
end

function PitchEffects:update(state, camera, dt)
	self:watchFootballers(camera:getFootballers())
	local ball = camera:getBall()
	local sequence = if ball then ball:GetAttribute("ContactSequence") else nil
	local contact = self.ball == ball
		and type(sequence) == "number"
		and type(self.ballContact) == "number"
		and sequence > self.ballContact
	local live = not quiet[state.phase] and not camera.replaying
	local audible = live and (not state.academy or (state.academy.phase == "Active" and not state.academy.resetIn))
	local active = audible and state.phase == "Playing" and not state.scene and ball ~= nil
	if self.onPitch ~= active or self.ball ~= ball or self.launch ~= state.launchId
		or self.epoch ~= state.motionEpoch or (ball and self.reset ~= ball:GetAttribute("BallReset")) then
		self:resetSurface(active)
		self.launch, self.epoch = state.launchId, state.motionEpoch
	end
	self:impacts(ball, state.phase, live, camera.playback, dt)
	if live and self.settings.quality ~= 1 and not GuiService.ReducedMotionEnabled then
		self.fabric:step(dt, self.steps, ball, self.settings.quality)
	elseif state.phase ~= "Paused" then
		self.fabric:reset()
		if self.grassSlot > 0 then
			self:clearGrass()
		end
	end
	if active and next(self.pendingSlides) then
		self:slideGrass(os.clock())
	end
	self.ball, self.ballContact = ball, sequence
	if not audible then
		table.clear(self.pendingSteps)
		return
	end
	if not contact and not next(self.pendingSteps) then
		return
	end
	local selected = camera:getModel(state.selected)
	local selectedRoot = selected and selected.PrimaryPart
	if contact then
		local kind = ball:GetAttribute("ContactKind")
		if type(kind) == "string" and kind ~= "post" and kind ~= "net" then
			local at = ball:GetAttribute("ContactPosition")
			local position = if typeof(at) == "Vector3" then at else ball.Position
			local distance = if selectedRoot then (position - selectedRoot.Position).Magnitude else 0
			local speed = ball:GetAttribute("ContactSpeed")
			self.audio:contact(
				kind,
				1 - math.clamp((distance - 6) / 95, 0, 0.69),
				if type(speed) == "number" then speed else 0
			)
		end
	end
	if not active or not selectedRoot then
		table.clear(self.pendingSteps)
		return
	end
	local best, distance, footSide, position = nil, math.huge, nil, nil
	local now = os.clock()
	for model, stamp in self.pendingSteps do
		local root = model.PrimaryPart
		local side = model:GetAttribute("FootfallSide")
		if not root or not footNames[side] or now - stamp > self.maxStepAge then
			self.pendingSteps[model] = nil
			continue
		end
		local candidate = (root.Position - selectedRoot.Position).Magnitude
		if candidate >= 17 then
			self.pendingSteps[model] = nil
			continue
		end
		local at = planted(model, side, self.field)
		if at then
			self.pendingSteps[model] = nil
			if candidate < distance then
				best, distance, footSide, position = model, candidate, side, at
			end
		end
	end
	if not best then
		return
	end
	local strength = best:GetAttribute("FootfallStrength")
	local impact = if type(strength) == "number" then math.clamp(strength, 0, 1) else 0.45
	self.audio:step(1 - distance / 24, footSide, impact)
	self:emitGrass(position, best.PrimaryPart.CFrame.LookVector, best == selected, false, best)
end

return PitchEffects
