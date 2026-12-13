local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game.ReplicatedStorage.PleinAxe
local Controls = require(Shared.Controls)
local Glyphs = require(script.Parent.ControlGlyphs)
local Guide = {}
Guide.__index = Guide
local dark = Color3.fromRGB(6, 30, 26)
local mint = Color3.fromRGB(100, 255, 158)
local paper = Color3.fromRGB(249, 255, 250)
local gold = Color3.fromRGB(255, 215, 118)

-- Derive hints from the same mappings used by Input:context. Keep PC mode
-- independent of the last mouse click so the caption doesn't flicker.
local function binding(settings, device, action)
	if action == "move" then
		if device == "touch" then
			return "Joystick"
		end
		if device == "gamepad" then
			return Glyphs.label(settings, device, "moveStick")
		end
		if settings.pcMode == 2 then
			return "Souris"
		end
		local names = {}
		for _, name in { "moveUp", "moveLeft", "moveDown", "moveRight" } do
			table.insert(names, Glyphs.label(settings, "keyboard", name))
		end
		return table.concat(names, " ")
	end
	if device ~= "touch" and (action == "press" or action == "tackle") then
		for source, result in (if device == "gamepad" then Controls.padDefence else Controls.pcDefence) do
			if result == action then
				local label = Glyphs.label(settings, device, source)
				if label ~= "—" then
					return label
				end
			end
		end
	end
	return Glyphs.label(settings, device, action)
end
function Guide.instruction(d, settings, device, defending)
	local mouse = (device == "keyboard" or device == "mouse") and settings.pcMode ~= 3
	local aim = if mouse
		then "Pointe la souris"
		elseif device == "touch" then "Oriente le joystick"
		else "Oriente ta course"
	local id = d.lesson
	local help = d.assist
	if d.resetIn and (d.turnover or d.progress == d.target or d.lesson == "shoot") then
		return if d.turnover
			then (if id == "freedom" then "Remise en jeu" else "Nouvel essai")
			elseif id == "shoot" then "But !"
			else "Bien joué",
			if id == "shoot" and not d.turnover
				then "À toi de défendre."
				elseif d.progress == d.target then "Fin de la première partie."
				else d.feedback,
			""
	end
	if id == "freedom" then
		if d.contribution then
			return "Jeu libre", "Joue jusqu’au coup de sifflet.", tostring(d.seconds) .. " s"
		end
		if defending then
			return "Jeu libre", "Récupère le ballon au tacle.", binding(settings, device, "tackle")
		end
		return "Jeu libre",
			"Réussis une passe ou cadre un tir.",
			binding(settings, device, "pass") .. " / " .. binding(settings, device, "shoot")
	end
	local title, tip, action
	if id == "movement" then
		title, action = "Passe la porte", "move"
		tip = if device == "touch"
			then "Glisse le pouce à droite sur le joystick."
			elseif device == "gamepad" then "Pousse le stick de déplacement vers la droite."
			elseif settings.pcMode == 2 then "Place la souris au-delà de la porte."
			else "Avance vers la droite avec " .. Glyphs.label(settings, "keyboard", "moveRight") .. "."
	elseif id == "sprint" then
		title, action = "Accélère", "sprint"
		tip = if help
			then "Prends de l’élan et franchis la porte au sprint."
			else "Maintiens le sprint pendant ta course."
	elseif id == "receive" then
		title, action = if d.received then "Conduis le ballon" else "Contrôle la passe", "move"
		tip = if not d.received
			then "Attends le ballon avant de partir."
			elseif help then "Avance sans sprinter, ballon au pied."
			else "Traverse la porte avec le ballon."
	elseif id == "short_pass" then
		title, action = "Fais une passe", "pass"
		tip = if help then aim .. " vers la flèche. Appuie brièvement." else aim .. " vers le joueur marqué."
	elseif id == "through" then
		title, action = "Joue dans la course", "through"
		tip = if help then "Vise les chevrons devant lui et relâche." else "Joue en profondeur devant sa course."
	elseif id == "shoot" then
		title, action = "Vise et tire", "shoot"
		tip = if help
			then "Vise le côté libre. Relâche à mi-puissance."
			elseif mouse then "Souris sur le but. Maintiens puis relâche."
			else "Vise le but. Maintiens puis relâche."
	elseif id == "switch" then
		title, action = "Passe en défense", "switch"
		tip = if help
			then "Une pression suffit pour prendre le défenseur."
			else "Sélectionne le joueur près du porteur."
	elseif id == "press" then
		title, action = "Demande le pressing", "press"
		tip = if help
			then "Appuie une fois. Ton partenaire va presser."
			elseif device == "gamepad" then "Sans le ballon, la passe devient pressing."
			else "La passe en profondeur devient pressing."
	else
		title, action = "Récupère le ballon", "tackle"
		tip = if help
			then "Approche de face et tacle près du ballon."
			else "Sans ballon, le tir devient tacle debout."
	end
	return title, tip, binding(settings, device, action)
end

local function block(parent, name, color, w, h, r)
	local f = Instance.new("Frame")
	f.Name, f.BackgroundColor3, f.BorderSizePixel = name, color, 0
	f.Size = UDim2.fromOffset(w, h)
	f.Active, f.Interactable = false, false
	if r then
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, r)
		round.Parent = f
	end
	f.Parent = parent
	return f
end
local function text(parent, name, x, y, w, h, size, color)
	local t = Instance.new("TextLabel")
	t.Name, t.BackgroundTransparency, t.Interactable = name, 1, false
	t.Font, t.TextColor3, t.TextXAlignment = Enum.Font.GothamBold, color, Enum.TextXAlignment.Left
	t.TextSize, t.Text = size, ""
	t.Size, t.Position = UDim2.fromOffset(w, h), UDim2.fromOffset(x, y)
	t.Parent = parent
	return t
end

local tagByLesson =
	{ short_pass = "PASSE", through = "APPEL", press = "PORTEUR", standing = "DUEL", switch = "DÉFENSEUR" }
local function fit(label)
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = label.TextSize
	constraint.Parent = label
	label.TextScaled = true
end
local function part(parent, name, size, pose, tint, fade)
	local v = Instance.new("Part")
	v.Name = name
	v.Anchored, v.CanCollide, v.CanQuery, v.CanTouch, v.CastShadow = true, false, false, false, false
	v.Material = Enum.Material.SmoothPlastic
	v.Color, v.Transparency = tint, fade or 0
	v.Size, v.CFrame = size, pose
	v.Parent = parent
	return v
end
local function localGate(mode, r)
	local object = Instance.new("Model")
	object.Name = "ReperesApprentissage"
	object.WorldPivot = CFrame.identity
	local fins = {}
	local function chevrons(offset)
		for index = 1, 2 do
			local tip = offset + (index - 1) * 1.27
			for _, side in { -1, 1 } do
				local arm = part(
					object,
					"Sens",
					Vector3.new(1.62, 0.054, 0.36),
					CFrame.new(tip, 0.102, side * 0.56) * CFrame.Angles(0, side * 0.79, 0),
					mint,
					0.14
				)
				table.insert(fins, arm)
			end
		end
	end
	if mode == "gate" then
		local x = -r * 0.51
		for _, side in { -1, 1 } do
			local z = side * r
			local base = CFrame.new(x, 0, z)
			part(object, "Socle", Vector3.new(0.83, 0.12, 0.8), base * CFrame.new(0, 0.08, 0), dark)
			part(object, "Jalon", Vector3.new(0.22, 1.56, 0.22), base * CFrame.new(0, 0.89, 0), mint)
			part(object, "Bande", Vector3.new(0.24, 0.23, 0.24), base * CFrame.new(0, 1.34, 0), dark)
			part(object, "Pointe", Vector3.new(0.25, 0.14, 0.25), base * CFrame.new(0, 1.71, 0), paper)
			part(
				object,
				"Ligne",
				Vector3.new(0.22, 0.045, r * 0.61),
				base * CFrame.new(0, 0.065, -side * r * 0.305),
				mint,
				0.07
			)
		end
		chevrons(x + 0.18)
	elseif mode == "run" then
		chevrons(-0.58)
	elseif mode == "goal" then
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				local corner = CFrame.new(-0.18, 2.38 + 1.79 * y, 2 * z)
				part(object, "Angle", Vector3.new(0.16, 0.18, 1.13), corner * CFrame.new(0, 0, -0.52 * z), mint)
				part(object, "Montant", Vector3.new(0.16, 1.02, 0.18), corner * CFrame.new(0, -0.5 * y, 0), mint)
			end
		end
	end
	return object, fins
end

function Guide.new(parent, settings)
	local self = setmetatable({ settings = settings }, Guide)
	local root = block(parent, "PremierePartie", dark, 0, 0)
	root.Size, root.Visible, root.BackgroundTransparency = UDim2.fromScale(1, 1), false, 1
	self.root = root
	local board = block(root, "Consigne", dark, 504, 85, 5)
	board.BackgroundTransparency = 0.065
	board.AnchorPoint = Vector2.new(0.5, 0)
	self.board = board
	self.scale = Instance.new("UIScale")
	self.scale.Parent = board
	local counter = block(board, "Repere", mint, 57, 56, 4)
	counter.Position = UDim2.fromOffset(11, 12)
	self.badge = counter
	self.counter = text(counter, "Etape", 0, 2, 57, 32, 26, dark)
	self.counter.FontFace = Font.fromName("BuilderExtended", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)
	self.counter.TextXAlignment = Enum.TextXAlignment.Center
	self.total = text(counter, "Total", 0, 33, 57, 17, 11, dark)
	self.total.TextXAlignment = Enum.TextXAlignment.Center
	self.title = text(board, "Action", 83, 9, 260, 32, 21, paper)
	self.title.FontFace = Font.fromName("BuilderExtended", Enum.FontWeight.Bold)
	self.tip = text(board, "Conseil", 83, 41, 410, 28, 17, Color3.fromRGB(215, 232, 224))
	self.tip.Font = Enum.Font.BuilderSansMedium
	self.keyBox = block(board, "Commande", paper, 128, 26, 4)
	self.keyBox.Position = UDim2.fromOffset(364, 12)
	self.key = text(self.keyBox, "Touche", 6, 1, 116, 24, 16, dark)
	self.key.TextXAlignment = Enum.TextXAlignment.Center
	for _, label in { self.tip, self.key, self.title } do
		fit(label)
	end
	local track = block(board, "Progression", Color3.fromRGB(50, 87, 74), 480, 3, 2)
	track.Position = UDim2.fromOffset(12, 76)
	self.fill = block(track, "Acquis", mint, 0, 3, 2)
	self.slider = block(self.keyBox, "Dosage", Color3.fromRGB(0, 143, 84), 0, 3, 1)
	self.slider.Position = UDim2.fromOffset(3, 22)
	local tag = block(root, "Appel", mint, 88, 22, 3)
	self.tag = tag
	tag.AnchorPoint = Vector2.new(0.5, 1)
	self.tagScale = Instance.new("UIScale")
	self.tagScale.Parent = tag
	self.tagText = text(tag, "Role", 0, 0, 88, 22, 13, dark)
	self.tagText.TextXAlignment = Enum.TextXAlignment.Center
	self.arrow = block(tag, "Pointe", mint, 9, 9, 1)
	self.arrow.Position = UDim2.fromOffset(40, 17)
	self.arrow.Rotation = 45
	self.blend = block(root, "ChangementDePlan", dark, 0, 0)
	self.blend.Size = UDim2.fromScale(1, 1)
	self.blend.BackgroundTransparency = 1
	self.blend.ZIndex = 7
	return self
end

function Guide:clearField()
	if self.field then
		self.field:Destroy()
	end
	self.field, self.style, self.fins = nil, nil, nil
	self.tag.Visible = false
end
function Guide:hide()
	if not self.root.Visible then
		return
	end
	self:clearField()
	self.root.Visible = false
	self.last, self.lastCut, self.lastTitle = nil, nil, nil
	self.blend.BackgroundTransparency = 1
end

function Guide:show(d, device, defence)
	local title, tip, key = Guide.instruction(d, self.settings, device, defence)
	local color = if d.turnover and d.resetIn then gold else mint
	self.counter.Text = string.format("%02d", d.lessonIndex)
	self.total.Text = "SUR " .. d.target
	self.title.Text, self.tip.Text, self.key.Text = title, tip, key
	self.keyBox.Visible = key ~= ""
	self.title.Size = UDim2.fromOffset(if key == "" then 405 else 268, 32)
	self.keyBox.BackgroundColor3 = if d.inFlight then mint else paper
	self.badge.BackgroundColor3 = color
	if self.lastTitle ~= title then
		self.lastTitle = title
		if self.tween then
			self.tween:Cancel()
		end
		self.title.TextTransparency = 0
		if not GuiService.ReducedMotionEnabled then
			self.title.TextTransparency = 0.47
			self.tween = TweenService:Create(self.title, TweenInfo.new(0.145), { TextTransparency = 0 })
			self.tween:Play()
		end
	end
	if self.value ~= d.progress then
		if self.advance then
			self.advance:Cancel()
		end
		local size = UDim2.fromScale(d.progress / d.target, 1)
		if self.value and d.progress > self.value and not GuiService.ReducedMotionEnabled then
			self.advance = TweenService:Create(self.fill, TweenInfo.new(0.22), { Size = size })
			self.advance:Play()
		else
			self.fill.Size = size
		end
		self.value = d.progress
	end
end

function Guide:update(state, view, device, power, models)
	local d = state.academy
	if not (d and d.intro and state.phase == "Playing" and state.isHost ~= false) then
		self:hide()
		return
	end
	self.root.Visible = true
	local bounds, origin = self.root.AbsoluteSize, self.root.AbsolutePosition
	local defence = (state.possession or state.lastSide) == "A"
	local compact = bounds.Y < 500
	local reduced = GuiService.ReducedMotionEnabled
	local now = os.clock()
	if self.last ~= d or device ~= self.device or self.defence ~= defence then
		self:show(d, device, defence)
		self.last, self.device, self.defence = d, device, defence
		if self.lastCut and self.lastCut ~= d.cut then
			self.reveal = now
		end
		self.lastCut = d.cut
	end
	local alpha = if d.reframe
		then math.clamp(1 - d.resetIn / 0.21, 0, 1)
		elseif self.reveal then math.clamp(1 - (now - self.reveal) / 0.28, 0, 1)
		else 0
	self.blend.BackgroundTransparency = if reduced then 1 else 1 - alpha
	self.scale.Scale =
		math.clamp(math.min((bounds.X - (if compact then 170 else 22)) / 504, bounds.Y / 500), 0.52, 1.39)
	local top = if bounds.X < 630 then math.max(12, 5 - origin.Y) + 52 elseif compact then 11 else 22
	self.board.Position = UDim2.new(0.5, 0, 0, top)
	self.slider.Visible = d.lesson == "shoot" and power > 0
	if self.slider.Visible then
		self.slider.Size = UDim2.fromOffset(122 * power, 3)
	end
	local id = d.lesson
	local visible = d.zone and not d.resetIn and not d.inFlight
	local geometry = if not visible
		then nil
		elseif id == "movement" or id == "sprint" or (id == "receive" and d.received) then "gate"
		elseif id == "through" then "run"
		elseif id == "shoot" then "goal"
		else nil
	if geometry ~= self.style or (geometry == "gate" and self.radius ~= d.radius) then
		self:clearField()
		if geometry then
			self.field, self.fins = localGate(geometry, d.radius)
			self.style, self.radius, self.target = geometry, d.radius, nil
			self.field.Parent = view
		end
	end
	if self.field then
		if self.field.Parent ~= view then
			self.field.Parent = view
		end
		if self.target ~= d.zone then
			self.field:PivotTo(CFrame.new(d.zone))
			self.target = d.zone
		end
		for i, arm in self.fins do
			arm.Transparency = if d.assist and not reduced
				then 0.23 + 0.19 * math.sin(now * 5 - math.ceil(i / 2) * 1.3)
				else 0.08
		end
	end
	-- Use the rendered head in the current frame. The network snapshot can be
	-- a few poses behind the athlete, especially during the forward run.
	local tag = tagByLesson[id]
	local model = visible and tag and models:getModel(d.focusId)
	local head = model and (model:FindFirstChild("Tête") or model.PrimaryPart)
	self.tag.Visible = false
	if head then
		local world = head.Position + view.CFrame.UpVector * (head.Size.Y * 0.5 + 0.64)
		local q, on = view:WorldToScreenPoint(world)
		local factor = math.clamp(bounds.Y / 685, 0.76, 1.15)
		local x, y = q.X - origin.X, q.Y - origin.Y
		if
			on
			and y > top + self.board.AbsoluteSize.Y + 28 * factor
			and x > 45 * factor
			and x < bounds.X - 45 * factor
		then
			self.tagText.Text = tag
			self.tagScale.Scale = factor
			self.tag.Position = UDim2.fromOffset(x, y)
			self.tag.Visible = true
			local tint = if id == "press" or id == "standing" then gold else mint
			self.tag.BackgroundColor3, self.arrow.BackgroundColor3 = tint, tint
		end
	end
end

return Guide
