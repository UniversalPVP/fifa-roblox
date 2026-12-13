local Weave = require(script.Parent.GoalWeave)
local Fabric = require(script.Parent.PitchFabric)
local GuiService = game:GetService("GuiService")

local PitchEffects = {}
PitchEffects.__index = PitchEffects

local minimumBetweenBursts = 0.115
local footNames = { [-1] = "Crampon gauche", [1] = "Crampon droit" }
local quiet = { Menu = true, Paused = true, Fulltime = true, Halftime = true }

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
	return { part = part, emitter = emitter }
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
		slides = {},
		settings = settings,
		field = constants.Field,
		grass = grass,
		grassSlot = 0,
		nextBurst = 0,
		steps = {},
		pendingSteps = {},
	}, PitchEffects)
end

function PitchEffects:emitGrass(position: Vector3, direction: Vector3, selected: boolean)
	local now = os.clock()
	if self.settings.quality == 1 or GuiService.ReducedMotionEnabled or now < self.nextBurst then
		return
	end
	self.nextBurst = now + minimumBetweenBursts
	self.grassSlot = self.grassSlot % #self.grass + 1
	local entry = self.grass[self.grassSlot]
	local origin = Vector3.new(position.X, 0.045, position.Z)
	local spray = Vector3.new(-direction.X, 0.64, -direction.Z)
	entry.part.CFrame = CFrame.lookAt(origin, origin + spray)
	entry.emitter:Emit(if selected then 3 else 2)
end

function PitchEffects:watchFootballers(footballers)
	if self.footballers == footballers then
		return
	end
	for _, connection in self.steps do
		connection:Disconnect()
	end
	table.clear(self.steps)
	table.clear(self.pendingSteps)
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
		self.steps[model] = model:GetAttributeChangedSignal("FootfallSequence"):Connect(function()
			self.pendingSteps[model] = true
		end)
	end
	self.rosterAdded = footballers.ChildAdded:Connect(watch)
	self.rosterRemoved = footballers.ChildRemoved:Connect(function(model)
		local connection = self.steps[model]
		if connection then
			connection:Disconnect()
			self.steps[model], self.pendingSteps[model] = nil, nil
			self.fabric.shirts[model] = nil
			self.slides[model] = nil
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
	if same and playing and frame and frame ~= self.frameSequence then
		self.audio:contact("post", 1, ball:GetAttribute("FrameSpeed") or 0)
	end
	local hit = self.impact
	if same and playing and net and net ~= self.netSequence then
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
function PitchEffects:slideGrass()
	for model in self.steps do
		local n = model:GetAttribute("SlideSequence")
		if n and self.slides[model] ~= n then
			self.slides[model] = n
			local p = model:GetAttribute("SlideOrigin")
			local dir = model:GetAttribute("SlideDirection")
			if
				not p
				or not dir
				or math.abs(p.X) > self.field.HalfLength
				or math.abs(p.Z) > self.field.HalfWidth
			then
				continue
			end
			if self.settings.quality == 1 or GuiService.ReducedMotionEnabled then
				continue
			end
			self.grassSlot = self.grassSlot % #self.grass + 1
			local item = self.grass[self.grassSlot]
			local origin = Vector3.new(p.X, 0.07, p.Z)
			item.part.CFrame = CFrame.lookAt(origin, origin + Vector3.new(-dir.X, 0.83, -dir.Z))
			item.emitter:Emit(11)
			self.nextBurst = os.clock() + minimumBetweenBursts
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
	self:impacts(ball, state.phase, live, camera.playback, dt)
	if live and self.settings.quality ~= 1 and not GuiService.ReducedMotionEnabled then
		self.fabric:step(dt, self.steps, ball, self.settings.quality)
	elseif state.phase ~= "Paused" then
		self.fabric:reset()
	end
	if live and state.phase == "Playing" then
		self:slideGrass()
	end
	self.ball, self.ballContact = ball, sequence
	local audible = not quiet[state.phase]
		and not camera.replaying
		and (not state.academy or (state.academy.phase == "Active" and not state.academy.resetIn))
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
	if state.phase ~= "Playing" or not selectedRoot then
		table.clear(self.pendingSteps)
		return
	end
	local best, distance, footSide = nil, math.huge, nil
	for model in self.pendingSteps do
		local root = model.PrimaryPart
		if not root then
			continue
		end
		local candidate = (root.Position - selectedRoot.Position).Magnitude
		local side = model:GetAttribute("FootfallSide")
		if candidate < math.min(distance, 17) and footNames[side] then
			best, distance, footSide = model, candidate, side
		end
	end
	table.clear(self.pendingSteps)
	if not best then
		return
	end
	local foot = best:FindFirstChild(footNames[footSide])
	if not foot or not foot:IsA("BasePart") then
		return
	end
	local position = foot.Position
	if math.abs(position.X) > self.field.HalfLength or math.abs(position.Z) > self.field.HalfWidth then
		return
	end
	local strength = best:GetAttribute("FootfallStrength")
	local impact = if type(strength) == "number" then math.clamp(strength, 0, 1) else 0.45
	self.audio:step(1 - distance / 24, footSide, impact)
	self:emitGrass(position, best.PrimaryPart.CFrame.LookVector, best == selected)
end

return PitchEffects
