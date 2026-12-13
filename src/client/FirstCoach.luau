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
	if d.resetIn then
		return if d.turnover then (if id == "freedom" then "En jeu" else "Réessaie") else "Bravo", d.feedback, ""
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
		title, action = "Rejoins le cercle", "move"
		tip = if device == "touch"
			then "Glisse le pouce à droite sur le joystick."
			elseif device == "gamepad" then "Pousse le stick de déplacement vers la droite."
			elseif settings.pcMode == 2 then "Place la souris dans le cercle."
			else "Avance vers la droite avec " .. Glyphs.label(settings, "keyboard", "moveRight") .. "."
	elseif id == "sprint" then
		title, action = "Accélère", "sprint"
		tip = if help
			then "Prends de l’élan et traverse le cercle au sprint."
			else "Maintiens le sprint pendant ta course."
	elseif id == "receive" then
		title, action = if d.received then "Conduis le ballon" else "Contrôle la passe", "move"
		tip = if not d.received
			then "Attends le ballon avant de partir."
			elseif help then "Avance sans sprinter, ballon au pied."
			else "Entre dans le cercle avec le ballon."
	elseif id == "short_pass" then
		title, action = "Fais une passe", "pass"
		tip = if help then aim .. " vers le cercle. Une pression suffit." else aim .. " vers le joueur entouré."
	elseif id == "through" then
		title, action = "Joue dans la course", "through"
		tip = if help
			then "Vise le cercle devant lui et relâche vite."
			else "Joue en profondeur devant sa course."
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
function Guide.new(parent, settings)
	local self = setmetatable({ settings = settings, pips = {}, dots = {}, ring = {} }, Guide)
	local root = block(parent, "PremierePartie", dark, 0, 0)
	root.Size, root.Visible, root.BackgroundTransparency = UDim2.fromScale(1, 1), false, 1
	self.root = root
	local board = block(root, "Consigne", dark, 448, 80, 8)
	board.BackgroundTransparency = 0.085
	board.AnchorPoint = Vector2.new(0.5, 0)
	self.board = board
	self.scale = Instance.new("UIScale")
	self.scale.Parent = board
	self.counter = text(board, "Etape", 15, 7, 67, 30, 14, mint)
	self.title = text(board, "Action", 77, 6, 224, 31, 19, paper)
	self.tip = text(board, "Conseil", 15, 37, 418, 28, 16, paper)
	self.tip.Font = Enum.Font.GothamMedium
	self.keyBox = block(board, "Commande", mint, 120, 26, 5)
	self.keyBox.Position = UDim2.fromOffset(314, 8)
	self.key = text(self.keyBox, "Touche", 4, 1, 112, 24, 16, dark)
	self.key.TextXAlignment = Enum.TextXAlignment.Center
	for _, label in { self.tip, self.key, self.title } do
		local ceiling = Instance.new("UITextSizeConstraint")
		ceiling.MaxTextSize = label.TextSize
		ceiling.Parent = label
		label.TextScaled = true
	end
	for i = 1, 10 do
		local p = block(board, "Progression", mint, 38, 3, 2)
		p.Position = UDim2.fromOffset(15 + (i - 1) * 42, 69)
		self.pips[i] = p
	end
	local function dot(name, width, color)
		local f = block(root, name, color, width, width, 12)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local border = Instance.new("UIStroke")
		border.Color, border.Transparency, border.Thickness = dark, 0.49, 1
		border.Parent = f
		return f
	end
	for i = 1, 32 do
		self.ring[i] = dot("Zone", 5, mint)
	end
	for i = 1, 7 do
		self.dots[i] = dot("Trajet", 4, paper)
	end
	for _, group in { self.ring, self.dots } do
		for _, mark in group do
			mark.Visible = false
		end
	end
	self.demo = dot("Exemple", 10, paper)
	self.demo.Visible = false
	self.slider = block(self.keyBox, "Dosage", dark, 4, 3, 1)
	self.slider.Position = UDim2.fromOffset(3, 22)
	return self
end

function Guide:show(d, device, defence)
	local title, tip, key = Guide.instruction(d, self.settings, device, defence)
	local color = if d.turnover and d.resetIn then gold else mint
	self.counter.Text = string.format("%02d / %02d", d.lessonIndex, d.target)
	self.title.Text, self.tip.Text, self.key.Text = title, tip, key
	self.keyBox.Visible = key ~= ""
	self.title.Size = UDim2.fromOffset(if key == "" then 352 else 223, 31)
	self.keyBox.BackgroundColor3 = color
	if self.stamp ~= d.lessonIndex or self.text ~= title then
		self.stamp, self.text = d.lessonIndex, title
		if self.tween then
			self.tween:Cancel()
		end
		self.title.TextTransparency = 0
		if not GuiService.ReducedMotionEnabled then
			self.title.TextTransparency = 0.64
			self.tween = TweenService:Create(self.title, TweenInfo.new(0.13), { TextTransparency = 0 })
			self.tween:Play()
		end
	end
	for i, p in self.pips do
		p.BackgroundTransparency = if i <= d.progress then 0 elseif i == d.lessonIndex then 0.1 else 0.79
		p.BackgroundColor3 = if i <= d.progress then mint else paper
	end
end

local function project(view, origin, dot, world, diameter)
	local q, on = view:WorldToScreenPoint(world)
	dot.Visible = on
	if on then
		dot.Position = UDim2.fromOffset(math.round(q.X - origin.X), math.round(q.Y - origin.Y))
		dot.Size = UDim2.fromOffset(diameter, diameter)
	end
end
function Guide:update(state, view, device, power)
	local d = state.academy
	local live = d ~= nil and d.intro == true and state.phase == "Playing" and state.isHost ~= false
	if self.root.Visible ~= live then
		self.root.Visible = live
		self.last = nil
	end
	if not live then -- Guided play never captures pointer or gamepad focus.
		return
	end
	local defence = (state.possession or state.lastSide) == "A"
	local bounds = self.root.AbsoluteSize
	local origin = self.root.AbsolutePosition
	if self.last ~= d or device ~= self.device or self.defence ~= defence then
		self:show(d, device, defence)
		self.last, self.device, self.defence = d, device, defence
	end
	local compact = bounds.Y < 500
	self.scale.Scale =
		math.clamp(math.min((bounds.X - (if compact then 140 else 22)) / 448, bounds.Y / 505), 0.56, 1.34)
	local top = if bounds.X < 630 then math.max(12, 5 - origin.Y) + 52 elseif compact then 11 else 22
	self.board.Position = UDim2.new(0.5, 0, 0, top)
	local reduced = GuiService.ReducedMotionEnabled
	local now = os.clock()
	local phase = if reduced then 0.55 else (now * 0.73) % 1
	self.slider.Visible = d.lesson == "shoot" and (power > 0 or d.assist)
	if self.slider.Visible then
		self.slider.Size =
			UDim2.fromOffset(114 * (if power > 0 then power else if phase < 0.47 then phase * 1.1 else 0), 3)
	end
	local visible = d.zone ~= nil and not d.resetIn
	-- Show when to hold and release, and link the timing to the example
	-- moving along the line. No simulated input or scripted successful kick.
	local preview = d.assist and not reduced and not d.resetIn and d.lesson ~= "freedom"
	local hold = if d.lesson == "shoot" then 0.44 elseif d.lesson == "sprint" then 0.81 else 0.18
	self.keyBox.BackgroundTransparency = if preview and phase < hold then 0.16 else 0
	self.key.Position = UDim2.fromOffset(4, if preview and phase < hold then 2 else 1)
	local place = d.zone
	local arc = d.lesson == "shoot"
	local wide = d.lesson == "movement"
		or d.lesson == "sprint"
		or (d.lesson == "receive" and d.received)
		or d.lesson == "through"
	local radius = if wide then d.radius else 1.63
	local amount = math.clamp(math.floor(bounds.Y / 195 + 0.5), 2, 5)
	if not visible then
		if self.tracking then
			for _, ring in { self.ring, self.dots } do
				for _, dot in ring do
					dot.Visible = false
				end
			end
			self.demo.Visible = false
			self.tracking = false
		end
		return
	end
	self.tracking = true
	local y = if arc then 2.45 else 0.14
	local center = Vector3.new(place.X, y, place.Z)
	local axis = if arc then Vector3.yAxis else Vector3.xAxis
	for i, dot in self.ring do
		local angle = i * math.pi / 16
		local world = center + (axis * math.cos(angle) + Vector3.zAxis * math.sin(angle)) * radius
		project(view, origin, dot, world, amount + 1)
	end
	local src = if d.lesson == "receive" and not d.received then d.ball else d.origin
	local dest = if d.lesson == "receive" and not d.received then d.origin else center
	local travel = dest - src
	local show = travel.Magnitude > radius + 1
	for i, dot in self.dots do
		if show then
			local t = (i + phase) * 0.108
			project(view, origin, dot, src + travel * t, amount)
		else
			dot.Visible = false
		end
	end
	if show and d.assist and not reduced then
		local t = math.clamp((phase - 0.08) * 1.25, 0, 1)
		project(
			view,
			origin,
			self.demo,
			src + travel * t + Vector3.yAxis * (if arc then 3 * t * (1 - t) else 0.3),
			amount * 2 + 2
		)
	else
		self.demo.Visible = false
	end
end
return Guide
