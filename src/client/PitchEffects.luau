local GuiService = game:GetService("GuiService")

local PitchEffects = {}
PitchEffects.__index = PitchEffects

local sampleInterval = 1 / 15
local minimumBetweenBursts = 0.115
local footNames = { [-1] = "Crampon gauche", [1] = "Crampon droit" }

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
	emitter.Speed = NumberRange.new(2.1, 4.0)
	emitter.Acceleration = Vector3.new(0, -11, 0)
	emitter.Lifetime = NumberRange.new(0.18, 0.30)
	emitter.Rotation = NumberRange.new(-85, 85)
	emitter.RotSpeed = NumberRange.new(-110, 110)
	emitter.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.095), NumberSequenceKeypoint.new(1, 0.025) })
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
		settings = settings,
		field = constants.Field,
		grass = grass,
		grassSlot = 0,
		elapsed = 0,
		nextBurst = 0,
		steps = setmetatable({}, { __mode = "k" }),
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

function PitchEffects:update(state, camera, dt: number)
	self.elapsed += dt
	if self.elapsed < sampleInterval then
		return
	end
	self.elapsed %= sampleInterval
	local ball = camera:getBall()
	local sequence = if ball then ball:GetAttribute("ContactSequence") else nil
	local contact = self.ball == ball
		and sequence ~= nil
		and self.ballContact ~= nil
		and sequence ~= self.ballContact
	self.ball, self.ballContact = ball, sequence
	local footballers = camera:getFootballers()
	if not footballers then
		return
	end
	local playing = state.phase == "Playing"
		and not camera.replaying
		and (not state.academy or (state.academy.phase == "Active" and not state.academy.resetIn))
	if playing and contact then
		local kind = ball:GetAttribute("ContactKind")
		if type(kind) == "string" then
			self.audio:contact(kind)
		end
	end
	local selected = camera:getModel(state.selected)
	local selectedRoot = selected and selected.PrimaryPart
	local best, distance, footSide = nil, math.huge, nil
	for _, model in footballers:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local step = model:GetAttribute("FootfallSequence")
		local previous = self.steps[model]
		self.steps[model] = step
		local root = model.PrimaryPart
		if not playing or not step or not previous or step == previous or not selectedRoot or not root then
			continue
		end
		local candidate = (root.Position - selectedRoot.Position).Magnitude
		local side = model:GetAttribute("FootfallSide")
		if candidate < math.min(distance, 17) and footNames[side] then
			best, distance, footSide = model, candidate, side
		end
	end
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
	self.audio:step(1 - distance / 24, footSide)
	self:emitGrass(position, best.PrimaryPart.CFrame.LookVector, best == selected)
end

return PitchEffects
