local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local ControlGlyphs = require(script.Parent.ControlGlyphs)
local Interaction = require(script.Parent.MenuInteraction)
local ReplayCamera = require(script.Parent.ReplayCamera)
local Theme = require(script.Parent.Theme)
local Air = require(script.Parent.OnAir)
local TouchPad = require(script.Parent.TouchPad)

local ReplayView = {}
ReplayView.__index = ReplayView

local labels = {
	Goal = "But",
	Save = "Arrêt du gardien",
	Chance = "Occasion franche",
	Post = "Sur le montant",
	Foul = "Faute",
}
local slide = TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function frame(class: string, parent: Instance, name: string, color: Color3, transparency: number?)
	local gui = Instance.new(class)
	gui.Name, gui.BorderSizePixel = name, 0
	gui.BackgroundColor3, gui.BackgroundTransparency = color, transparency or 0
	gui.Parent = parent
	return gui
end

local function corner(gui, radius)
	local round = Instance.new("UICorner")
	round.CornerRadius, round.Parent = UDim.new(0, radius), gui
end

local function label(parent, name, size, color, display)
	local text = frame("TextLabel", parent, name, Theme.ink, 1)
	text.FontFace = if display then Theme.display else Font.fromEnum(Enum.Font.GothamMedium)
	text.TextColor3, text.TextSize = color, size
	text.TextXAlignment, text.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
	text.Interactable = false
	return text
end

local function decorate(parent, onSkip)
	local header = frame("Frame", parent, "Informations", Air.base, 0.06)
	header.Size = UDim2.new(1, 0, 0, 40)
	Air.sign(header, 12, 11, Air.key)
	local title = label(header, "Action", 17, Theme.ice, true)
	title.Position, title.Size = UDim2.fromOffset(35, 0), UDim2.new(1, -40, 1, 0)

	local footer = frame("Frame", parent, "Commandes", Air.base, 0.06)
	footer.Position, footer.Size = UDim2.new(0, 0, 1, -31), UDim2.new(1, 0, 0, 31)
	local angle = label(footer, "Angle", 12, Air.soft)
	angle.Position, angle.Size = UDim2.fromOffset(10, 0), UDim2.new(0.57, -10, 1, 0)
	local skip = frame("TextButton", footer, "Passer", Air.raised, 0.12)
	skip.AnchorPoint, skip.Position = Vector2.new(1, 0.5), UDim2.new(1, -6, 0.5, 0)
	skip.Size = UDim2.new(0.44, -2, 0, 28)
	skip.Font, skip.TextColor3, skip.TextSize = Enum.Font.GothamMedium, Theme.ice, 10
	skip.AutoButtonColor, skip.Selectable = false, false
	corner(skip, 4)
	Interaction.tint(skip, "BackgroundColor3", Theme.raised, Theme.raised:Lerp(Theme.ice, 0.1))
	skip.Activated:Connect(onSkip)
	local track = frame("Frame", parent, "Lecture", Theme.line)
	track.Position, track.Size = UDim2.new(0, 0, 1, -2), UDim2.new(1, 0, 0, 2)
	local progress = frame("Frame", track, "Position", Theme.mint)
	return { title = title, angle = angle, skip = skip, progress = progress }
end

function ReplayView.new(parent, onSkip)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder = "PleinAxeReplayUI", 27
	gui.IgnoreGuiInset, gui.ResetOnSpawn = true, false
	gui.Parent = parent

	local tint = frame("Frame", gui, "Transition", Theme.ink, 1)
	tint.Size, tint.Active, tint.Interactable = UDim2.fromScale(1, 1), false, false
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 12
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.45, 0.24),
		NumberSequenceKeypoint.new(1, 0.72),
	})
	gradient.Parent = tint

	local full = frame("Frame", gui, "PleinEcran", Theme.ink, 1)
	full.AnchorPoint, full.Visible = Vector2.new(0, 0), false
	local fullLabels = decorate(full, onSkip)

	local inset = frame("Frame", gui, "Fenetre", Theme.ink)
	inset.AnchorPoint, inset.ClipsDescendants, inset.Visible = Vector2.new(1, 0), true, false
	corner(inset, 7)
	local border = Instance.new("UIStroke")
	border.Color, border.Transparency, border.Parent = Theme.mint, 0.54, inset
	local viewport = frame("ViewportFrame", inset, "Ralenti", Color3.fromRGB(28, 57, 48))
	viewport.Position, viewport.Size = UDim2.fromOffset(0, 39), UDim2.new(1, 0, 1, -69)
	viewport.Ambient, viewport.LightColor = Color3.fromRGB(156, 169, 171), Color3.fromRGB(235, 248, 231)
	viewport.LightDirection = Vector3.new(-0.45, -1, -0.5)
	viewport.Interactable = false
	local camera = Instance.new("Camera")
	camera.Parent, viewport.CurrentCamera = viewport, camera
	local world = Instance.new("WorldModel")
	world.Name, world.Parent = "Terrain du ralenti", viewport
	local insetLabels = decorate(inset, onSkip)

	return setmetatable({
		inset = inset,
		insetLabels = insetLabels,
		viewport = viewport,
		camera = camera,
		world = world,
		full = full,
		fullLabels = fullLabels,
		tint = tint,
	}, ReplayView)
end

function ReplayView:prepareField(arena, event)
	if self.fieldId ~= event.id then
		self:setField(arena, event.point or event.ballPoint)
		self.fieldId = event.id
	end
end

function ReplayView:setField(arena, point: Vector3)
	if self.field then
		self.field:Destroy()
	end
	self.field = Instance.new("Folder")
	self.field.Name, self.field.Parent = "Pelouse et buts", self.world
	if not arena then
		return
	end
	require(script.Parent.StadiumInset).attach(self.field, arena)
	local pitch = arena:FindFirstChild("Pelouse")
	local goals = arena:FindFirstChild("Cages")
	local nearGoal = goals and goals:FindFirstChild(if point.X < 0 then "Ouest" else "Est")
	local strands = 0
	for _, section in { pitch, nearGoal } do
		if section then
			for _, part in section:GetDescendants() do
				if not part:IsA("BasePart") then
					continue
				end
				local offset = part.Position - point
				local radius = part.Size.Magnitude * 0.5 + 53
				if offset:Dot(offset) > radius * radius then
					continue
				end
				if part.Name:find("Filet", 1, true) then
					strands += 1
					if strands % 3 ~= 0 then
						continue
					end
				end
				local copy = part:Clone()
				copy.CanCollide, copy.CanTouch, copy.CanQuery = false, false, false
				copy.CastShadow, copy.Parent = false, self.field
			end
		end
	end
end

function ReplayView:fade(strength: number)
	if self.fadeTween then
		self.fadeTween:Cancel()
	end
	self.tint.BackgroundTransparency = 1
	if not GuiService.ReducedMotionEnabled then
		self.tint.BackgroundTransparency = 1 - strength
		self.fadeTween = TweenService:Create(self.tint, slide, { BackgroundTransparency = 1 })
		self.fadeTween:Play()
	end
end

function ReplayView.handle(control, playback, replay)
	if playback and not playback.fullScreen and control.KeyCode == Enum.KeyCode.ButtonL1 then
		local device = control.UserInputType
		if device.Name:sub(1, 7) == "Gamepad" and UIS:IsGamepadButtonDown(device, Enum.KeyCode.ButtonR1) then
			return replay:skip()
		end
	end
	return false
end

function ReplayView:update(viewport: Vector2, arena, playback, fullAngle: string?, settings, dt: number, pending)
	if not playback then
		if self.full.Visible then
			self:fade(0.62)
		end
		self.full.Visible, self.inset.Visible = false, false
		if self.field and (not pending or pending.event.id ~= self.fieldId) then
			self.field:Destroy()
			self.field, self.fieldId = nil, nil
		end
		self.id = nil
		return
	end
	local new = self.id ~= playback.id or self.full.Visible ~= playback.fullScreen
	self.id = playback.id
	local full = playback.fullScreen
	local compact = viewport.Y < 525
	local _, margin, safeTop = Air.metrics(viewport)
	local angle = fullAngle or "Vue latérale"
	if full then
		self.full.Position = UDim2.fromOffset(margin, safeTop)
		self.full.Size = UDim2.fromOffset(math.clamp(viewport.X * 0.32, 215, 287), 70)
		if new or self.angle ~= angle then
			self:fade(if new then 0.97 else 0.46)
		end
	else
		local width = math.clamp(viewport.X * 0.33, if compact then 198 else 224, 375)
		local height = math.clamp(width * 0.56, 111, if compact then 169 else 209)
		local top = if viewport.X < 550
			then safeTop + math.ceil(80 * math.clamp((viewport.X - 82) / 400, 0.6, 1)) + 92
			else safeTop + 52
		-- Small touch screens have live controls on the right, even during an inset replay.
		local header = true
		if compact and viewport.X >= 550 then
			margin += 54
			top = safeTop
			width = math.clamp(viewport.X * 0.27, 176, 223)
			local pad = TouchPad.metrics
			local reserved = if pad and UIS.PreferredInput == Enum.PreferredInput.Touch
				then pad.height + pad.bottom + 5
				else 27 + 156 * Air.touchScale(viewport)
			local available = viewport.Y - top - reserved
			header = available >= 125 or UIS.PreferredInput ~= Enum.PreferredInput.Touch
			height = math.clamp(available - (if header then 69 else 31), 44, math.floor(width * 0.56))
		end
		local chrome = if header then 69 else 31
		if self.insetLabels.title.Parent.Visible ~= header then
			self.insetLabels.title.Parent.Visible = header
			self.viewport.Position = UDim2.fromOffset(0, if header then 39 else 0)
			self.viewport.Size = UDim2.new(1, 0, 1, -chrome)
		end
		self.inset.Size = UDim2.fromOffset(width, height + chrome)
		local destination = UDim2.new(1, -margin, 0, top)
		if new then
			self:prepareField(arena, { id = playback.id, point = playback.action or playback.ball })
			if self.slideTween then
				self.slideTween:Cancel()
			end
			self.inset.Position = destination
			if not GuiService.ReducedMotionEnabled then
				self.inset.Position += UDim2.fromOffset(width + margin, 0)
				self.slideTween = TweenService:Create(self.inset, slide, { Position = destination })
				self.slideTween:Play()
			end
		elseif not self.slideTween or self.slideTween.PlaybackState ~= Enum.PlaybackState.Playing then
			self.inset.Position = destination
		end
		if new or self.drawTime ~= playback.drawTime then
			self.drawTime = playback.drawTime
			local eye, aim, fov
			eye, aim, fov, angle = ReplayCamera.frame(playback, width / height)
			local pose = CFrame.lookAt(eye, aim)
			local weight = if new or self.angle ~= angle then 1 else 1 - math.exp(-(playback.drawStep or dt) * 14)
			self.camera.CFrame = self.camera.CFrame:Lerp(pose, weight)
			self.camera.FieldOfView = fov
			self.aspect = width / height
		else
			angle = self.angle
		end
	end
	self.angle = angle
	self.full.Visible, self.inset.Visible = full, not full
	local display = if full then self.fullLabels else self.insetLabels
	display.title.Text = "Ralenti  /  " .. (labels[playback.kind] or "Action")
	display.angle.Text = angle
	display.progress.Size = UDim2.fromScale(math.clamp(playback.progress, 0, 1), 1)
	local device = ControlGlyphs.activeDevice()
	local pad = if ControlGlyphs.family(settings) == "PlayStation"
		then (if full then "Rond" else "R1 puis L1")
		else (if full then "B" else "RB puis LB")
	display.skip.Text = if device == "touch"
		then "Passer"
		else (if device == "gamepad" then pad else "Entrée") .. "  Passer"
end

return ReplayView
