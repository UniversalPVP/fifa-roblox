local UserInputService = game:GetService("UserInputService")
local CareerStyle = require(script.Parent.CareerStyle)
local Grid = require(script.Parent.MenuGrid)
local MenuIcons = require(script.Parent.MenuIcons)
local Palette = require(script.Parent.MenuPalette)
local Navigation = require(script.Parent.MenuNavigation)

local TeamManagement = {}
TeamManagement.__index = TeamManagement

local ink, raised = Palette.pine, Palette.pine:Lerp(Palette.rule, 0.22)
local turf = Color3.fromRGB(25, 56, 41)
local stripe = Color3.fromRGB(45, 80, 52)
local paint = Color3.fromRGB(222, 229, 198)
local ice, gray, signal, line = Palette.paper, Palette.muted, Palette.signal, Palette.rule
local selection = Palette.pine:Lerp(Palette.signal, 0.26)
local STARTERS = 11
local PITCH_DEPTH = 140
local PITCH_HALF_WIDTH = 59
local BOARD_WIDTH = 736
local FIELD_WIDTH = 704
local PROFILE_WIDTH = Grid.pageWidth - BOARD_WIDTH - Grid.gap
local roleDepthAdjustment = { MDC = -6 }

local fieldTraits = {
	{ "speed", "Vitesse" },
	{ "passing", "Passes" },
	{ "shooting", "Tir" },
	{ "dribble", "Dribble" },
	{ "defense", "Défense" },
	{ "stamina", "Endurance" },
}
local keeperTraits = {
	{ "keeping", "Arrêts" },
	{ "reactions", "Réflexes" },
	{ "positioning", "Placement" },
	{ "passing", "Relance" },
	{ "agility", "Agilité" },
	{ "strength", "Puissance" },
}
local instructions = {
	{ "Balanced", "Équilibré" },
	{ "Stay", "Rester en place" },
	{ "Run", "Prendre la profondeur" },
	{ "Mark", "Marquage serré" },
}
local tacticalOptions = {
	{ key = "formation", title = "FORMATION" },
	{ key = "width", title = "LARGEUR", values = { "Resserrée", "Équilibrée", "Large" } },
	{ key = "depth", title = "PROFONDEUR", values = { "Bloc bas", "Médiane", "Bloc haut" } },
	{ key = "press", title = "PRESSING", values = { "Contenu", "Équilibré", "Intense" } },
	{
		key = "tactic",
		title = "MENTALITÉ",
		values = { "Prudente", "Équilibrée", "Offensive" },
		keys = { "Defend", "Balanced", "Attack" },
	},
}
local function cycle(index, step, count)
	return (index + step - 1) % count + 1
end

local function rounded(gui, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = gui
end

local function place(gui, x, y, w, h)
	gui.Position, gui.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
end

local function box(parent, name, x, y, w, h, color, radius)
	local gui = Instance.new("Frame")
	gui.Name, gui.BackgroundColor3, gui.BorderSizePixel = name, color, 0
	place(gui, x, y, w, h)
	gui.Parent = parent
	if radius then
		rounded(gui, radius)
	end
	return gui
end

local function label(parent, name, text, x, y, w, h, color, size, bold)
	local gui = Instance.new("TextLabel")
	gui.Name, gui.Text, gui.BackgroundTransparency = name, text, 1
	gui.TextSize, gui.TextColor3 = size, color
	gui.TextXAlignment = Enum.TextXAlignment.Left
	gui.TextTruncate = Enum.TextTruncate.AtEnd
	gui.Font = if bold then Enum.Font.BuilderSansBold else Enum.Font.BuilderSans
	place(gui, x, y, w, h)
	gui.Parent = parent
	return gui
end

local function action(parent, name, text, x, y, w, h, callback, role)
	local gui = Instance.new("TextButton")
	gui.Name, gui.Text, gui.TextColor3 = name, text, ice
	gui.FontFace, gui.TextSize = Palette.label, 14
	gui.TextTruncate = Enum.TextTruncate.AtEnd
	gui.BackgroundColor3, gui.BorderSizePixel, gui.AutoButtonColor = raised, 0, false
	gui.BackgroundTransparency = 0.16
	gui:SetAttribute("MenuButtonRole", role or "secondary")
	place(gui, x, y, w, h)
	gui.Parent = parent
	rounded(gui, if role == "row" then 3 else 5)
	Navigation.bind(gui, callback)
	return gui
end

local function edge(gui, color, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Transparency = color, transparency
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = gui
	return stroke
end

local function surface(parent, name, x, y, w, h, accent)
	local result = box(parent, name, x, y, w, h, ink)
	result.BackgroundTransparency = 0.43
	CareerStyle.surface(result, if accent then signal else line)
	return result
end

local function pitchPoint(depth, flank)
	local fraction = (depth + PITCH_DEPTH / 2) / PITCH_DEPTH
	local halfWidth = 339 - fraction * 66
	return Vector2.new(FIELD_WIDTH / 2 + flank / PITCH_HALF_WIDTH * halfWidth, 245 - fraction * 230)
end

local function pitchLine(parent, a, b)
	local center = (a + b) / 2
	local delta = b - a
	local rule = box(parent, "Ligne", center.X, center.Y, delta.Magnitude + 0.76, 1.5, paint)
	rule.AnchorPoint = Vector2.new(0.5, 0.5)
	rule.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	rule.BackgroundTransparency = 0.39
end

local function pitchBox(parent, near, far, halfWidth)
	local a, b = pitchPoint(near, -halfWidth), pitchPoint(near, halfWidth)
	local c, d = pitchPoint(far, halfWidth), pitchPoint(far, -halfWidth)
	pitchLine(parent, a, b)
	pitchLine(parent, b, c)
	pitchLine(parent, c, d)
	pitchLine(parent, d, a)
end

local function paintPitch(parent)
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Color = ColorSequence.new(stripe, turf)
	wash.Parent = parent
	for index = 0, 7 do
		local depth = -PITCH_DEPTH / 2 + (index + 0.5) * PITCH_DEPTH / 8
		local a, b = pitchPoint(depth, -PITCH_HALF_WIDTH), pitchPoint(depth, PITCH_HALF_WIDTH)
		local ribbon = box(parent, "Bande", a.X, a.Y - 14, b.X - a.X, 28, stripe)
		ribbon.BackgroundTransparency = if index % 2 == 0 then 0.39 else 0.77
	end
	pitchBox(parent, -70, 70, PITCH_HALF_WIDTH)
	pitchBox(parent, -70, -47, 28)
	pitchBox(parent, 48, 70, 28)
	pitchBox(parent, -70, -62, 12)
	pitchBox(parent, 62, 70, 12)
	pitchLine(parent, pitchPoint(0, -PITCH_HALF_WIDTH), pitchPoint(0, PITCH_HALF_WIDTH))
	local previous = pitchPoint(14, 0)
	for step = 1, 24 do
		local angle = step * (2 * math.pi) / 24
		local nextPoint = pitchPoint(math.cos(angle) * 14, math.sin(angle) * 15)
		pitchLine(parent, previous, nextPoint)
		previous = nextPoint
	end
end

local function kitPreview(parent, x, y, width, height)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "ApercuMaillot"
	viewport.BackgroundTransparency = 1
	viewport.Ambient, viewport.LightColor = Color3.fromRGB(160, 176, 173), Color3.fromRGB(252, 228, 185)
	viewport.LightDirection = Vector3.new(-2, -2, -4)
	viewport.Interactable = false
	place(viewport, x, y, width, height)
	viewport.Parent = parent
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(1.43, 2.55, -4.7), Vector3.new(0, 1.84, 0))
	camera.FieldOfView = 31
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local function piece(name, size, transform, color)
		local part = Instance.new("Part")
		part.Name, part.Size, part.CFrame, part.Color = name, size, transform, color
		part.Anchored, part.CanCollide, part.CastShadow = true, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Parent = world
		return part
	end
	local shirt = piece("Maillot", Vector3.new(1.28, 0.95, 0.58), CFrame.new(0, 1.57, 0), signal)
	local logo = piece(
		"Écusson",
		Vector3.new(0.16, 0.16, 0.024),
		CFrame.new(0.29, 1.81, -0.3) * CFrame.Angles(0, 0, math.pi / 4),
		ice
	)
	local numberBand = piece(
		"Bande",
		Vector3.new(0.11, 0.76, 0.025),
		CFrame.new(-0.31, 1.59, -0.3) * CFrame.Angles(0, 0, -0.46),
		ice
	)
	local neck = piece("Cou", Vector3.new(0.35, 0.34, 0.34), CFrame.new(0, 2.04, 0), gray)
	local head = piece("Visage", Vector3.new(0.83, 0.83, 0.78), CFrame.new(0, 2.54, 0), gray)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Parent = head
	local hair = piece("Cheveux", Vector3.new(0.86, 0.28, 0.81), CFrame.new(0, 2.86, 0.015), ink)
	hair.Shape = Enum.PartType.Ball
	piece("Bouche", Vector3.new(0.17, 0.035, 0.024), CFrame.new(0, 2.39, -0.393), ink)
	local limbs = {}
	for _, direction in { -1, 1 } do
		local shoulderX = direction * 0.78
		piece("Œil", Vector3.new(0.05, 0.085, 0.025), CFrame.new(direction * 0.16, 2.60, -0.39), ink)
		local shoulder = CFrame.new(shoulderX, 1.81, 0) * CFrame.Angles(0.075, 0, direction * 0.12)
		table.insert(limbs, {
			piece("Manche", Vector3.new(0.38, 0.43, 0.44), shoulder, signal),
			piece("Bras", Vector3.new(0.30, 0.59, 0.35), shoulder * CFrame.new(0, -0.45, -0.04), gray),
			piece("Short", Vector3.new(0.56, 0.57, 0.50), CFrame.new(direction * 0.34, 0.89, 0), ice),
		})
	end
	return function(actor)
		shirt.Color, logo.Color, numberBand.Color = actor.color, actor.accent, actor.accent
		head.Color, neck.Color, hair.Color = actor.skin, actor.skin, actor.hair
		for _, row in limbs do
			row[1].Color, row[2].Color, row[3].Color = actor.color, actor.skin, actor.color:Lerp(ink, 0.70)
		end
	end
end

local function rating(actor)
	local sum = 0
	for _, trait in if actor.keeper then keeperTraits else fieldTraits do
		sum += actor.stats[trait[1]]
	end
	return math.round(sum / 6 * 100)
end

function TeamManagement.new(parent, sharedConfig, matchOptions, changedCallback)
	local self = setmetatable({
		parent = parent,
		config = sharedConfig,
		options = matchOptions,
		onChanged = changedCallback,
		cards = {},
		plans = {},
		settings = {},
		stats = {},
		roster = {},
	}, TeamManagement)
	self:buildPitch()
	self:buildProfile()
	self:buildTactics()
	self:bindDrag()
	self:refresh()
	return self
end

function TeamManagement:buildPitch()
	local board = surface(self.parent, "Composition", 0, 0, BOARD_WIDTH, 336, true)
	self.clubHeading = label(board, "Club", "", 16, 0, 512, 48, ice, 35, true)
	self.clubHeading.FontFace = CareerStyle.headingFont
	self.formationHeading = label(board, "Systeme", "", 552, 0, 168, 48, signal, 25, true)
	self.formationHeading.FontFace = CareerStyle.headingFont
	self.formationHeading.TextXAlignment = Enum.TextXAlignment.Right
	local field = box(board, "Terrain", 16, 48, FIELD_WIDTH, 260, turf)
	field.ClipsDescendants = true
	self.field = field
	paintPitch(field)
	for slot = 1, STARTERS do
		self:makeCard(field, slot, 100, 32)
	end
	self.help = label(board, "Conseil", "", 16, 308, FIELD_WIDTH, 28, gray, 14, false)
	local bench = surface(self.parent, "Banc", 0, 352, BOARD_WIDTH, 80)
	label(bench, "Titre", "Remplaçants", 16, 0, FIELD_WIDTH, 28, ice, 20, true).FontFace = CareerStyle.headingFont
	local count = self.config.SquadSize - STARTERS
	local gap = Grid.unit
	local step = (FIELD_WIDTH + gap) / count
	for index = 1, count do
		local card = self:makeCard(bench, STARTERS + index, step - gap, 40)
		card.gui.Position = UDim2.fromOffset(16 + (index - 1) * step, 32)
	end
end

function TeamManagement:makeCard(parent, slot, width, height)
	local function choose()
		if not self.suppressUntil or os.clock() >= self.suppressUntil then
			self:choose(slot)
		end
	end
	local gui = action(parent, "Joueur" .. slot, "", 0, 0, width, height, choose, "row")
	gui.ZIndex = 2
	local bench = slot > STARTERS
	local marker = box(gui, "Tenue", 4, 4, if bench then 28 else 24, height - 8, ink, 2)
	local number = label(marker, "Numero", "", 0, 0, marker.Size.X.Offset, height - 8, ice, 14, true)
	number.TextXAlignment = Enum.TextXAlignment.Center
	local textX = if bench then 40 else 34
	local name = label(gui, "Nom", "", textX, if bench then 4 else 2, width - textX - 4, 15, ice, 13, true)
	local meta = label(gui, "Poste", "", textX, if bench then 22 else 17, width - textX - 4, 13, gray, 11, true)
	if not bench then
		gui.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local border = edge(gui, line, if bench then 0.84 else 0.70)
	gui.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			local p = input.Position
			self.drag = { slot = slot, input = input, start = Vector2.new(p.X, p.Y), active = false }
		end
	end)
	local card = { gui = gui, name = name, meta = meta, number = number, marker = marker, border = border }
	self.cards[slot] = card
	return card
end

function TeamManagement:buildProfile()
	local profile = surface(self.parent, "Profil", BOARD_WIDTH + Grid.gap, 0, PROFILE_WIDTH, 432, true)
	local profileInset = Grid.gap
	local profileContent = PROFILE_WIDTH - 2 * profileInset
	local hero = box(profile, "CarteJoueur", profileInset, 16, profileContent, 144, ice)
	hero.ClipsDescendants = true
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), line:Lerp(ice, 0.39))
	shade.Parent = hero
	self.updateKit = kitPreview(hero, 188, 4, 136, 136)
	self.profileRole = label(hero, "Poste", "", 16, 8, 168, 24, ink, 13, true)
	self.profileName = label(hero, "Nom", "", 16, 32, 168, 48, ink, 24, true)
	self.profileName.FontFace = CareerStyle.headingFont
	self.profileName.TextWrapped = true
	self.profileName.TextTruncate = Enum.TextTruncate.None
	self.profileRating = label(hero, "Note", "", 16, 80, 68, 56, ink, 48, true)
	self.profileRating.FontFace = Palette.readout
	self.profileFoot = label(hero, "Pied", "", 92, 80, 92, 56, ink, 12, true)
	label(profile, "Attributs", "Attributs", profileInset, 176, profileContent, 24, ice, 21, true).FontFace =
		CareerStyle.headingFont
	for index = 1, 6 do
		local x, y = profileInset + (index - 1) % 2 * 172, 208 + math.floor((index - 1) / 2) * 40
		local name = label(profile, "Stat" .. index, "", x, y, 120, 20, ice, 13, false)
		local value = label(profile, "Valeur" .. index, "", x + 128, y, 32, 20, ice, 14, true)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local rail = box(profile, "Jauge", x, y + 24, 160, 4, raised, 2)
		local fill = box(rail, "Valeur", 0, 0, 0, 4, signal, 2)
		self.stats[index] = { name = name, value = value, fill = fill }
	end
	box(profile, "Filet", profileInset, 328, profileContent, 1, line).BackgroundTransparency = 0.52
	label(profile, "Consigne", "Consigne individuelle", profileInset, 336, profileContent, 24, gray, 13, true)
	local function changeInstruction()
		local actor = self.roster[self.focusNumber]
		if not actor or actor.keeper then
			return
		end
		local id = tostring(actor.number)
		local current = self.options.instructions[id] or instructions[1][1]
		local index = 1
		for i, option in instructions do
			if option[1] == current then
				index = i
				break
			end
		end
		self.options.instructions[id] = instructions[cycle(index, 1, #instructions)][1]
		self:changed()
	end
	self.instruction =
		action(profile, "ChangerConsigne", "", profileInset, 368, profileContent, 48, changeInstruction)
	self.instruction.TextSize = 15
	self.instructionIcon = MenuIcons.edge(self.instruction, "ChevronRight", 18, ice)
end

function TeamManagement:buildTactics()
	local controls = surface(self.parent, "TactiqueCollective", 0, 448, Grid.pageWidth, 56)
	for i, option in tacticalOptions do
		local x = 16 + (i - 1) * 220
		local title = label(controls, "Nom" .. i, option.title, x, 4, 204, 16, gray, 11, true)
		title.TextXAlignment = Enum.TextXAlignment.Center
		if i > 1 then
			box(controls, "Separation", x - 8, 12, 1, 32, line).BackgroundTransparency = 0.52
		end
		for _, step in { -1, 1 } do
			local function changeSetting()
				local choices = if option.key == "formation"
					then self.config.FormationOrder
					else (option.keys or option.values)
				local setting = self.options[option.key]
				local current = if option.key == "formation" or option.keys
					then (table.find(choices, setting) or 1)
					else (setting or 2)
				local nextValue = cycle(current, step, #choices)
				self.options[option.key] = if option.key == "formation" or option.keys
					then choices[nextValue]
					else nextValue
				self:changed()
			end
			local arrow = action(
				controls,
				option.key .. tostring(step),
				"",
				x + (if step < 0 then 0 else 172),
				20,
				32,
				32,
				changeSetting,
				"icon"
			)
			MenuIcons.center(arrow, if step < 0 then "ChevronLeft" else "ChevronRight", 16, ice)
		end
		local value = label(controls, "Valeur" .. i, "", x + 36, 20, 132, 32, ice, 15, true)
		value.TextXAlignment = Enum.TextXAlignment.Center
		self.settings[option.key] = value
	end
end

function TeamManagement:bindDrag()
	local host = self.parent:FindFirstAncestorWhichIsA("ScreenGui")
	local ghost = label(host or self.parent, "JoueurDeplace", "", 0, 0, 136, 34, ink, 13, true)
	ghost.ZIndex, ghost.BackgroundColor3, ghost.BackgroundTransparency = 50, signal, 0.08
	ghost.AnchorPoint, ghost.TextXAlignment, ghost.Visible =
		Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center, false
	rounded(ghost, 6)
	local function clear()
		ghost.Visible = false
		self.drag = nil
	end
	UserInputService.InputChanged:Connect(function(input)
		local drag = self.drag
		if not drag then
			return
		end
		if
			input ~= drag.input
			and not (
				drag.input.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement
			)
		then
			return
		end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		if not drag.active and (point - drag.start).Magnitude >= 9 then
			drag.active = true
			ghost.Text = self.roster[self.numbers[drag.slot]].name
			ghost.Visible = true
		end
		if drag.active then
			local origin = ghost.Parent.AbsolutePosition
			ghost.Position = UDim2.fromOffset(point.X - origin.X, point.Y - origin.Y + 19)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local drag = self.drag
		if not drag or input ~= drag.input then
			return
		end
		if drag.active then
			self.suppressUntil = os.clock() + 0.20
			local p = input.Position
			local target = self:cardAt(Vector2.new(p.X, p.Y))
			if target and target ~= drag.slot then
				self:swap(drag.slot, target)
			end
		end
		clear()
	end)
	self.parent:GetPropertyChangedSignal("Visible"):Connect(clear)
	UserInputService.WindowFocusReleased:Connect(clear)
end

function TeamManagement:cardAt(point)
	-- InputObject.Position and AbsolutePosition share the same GUI coordinates.
	for slot, card in self.cards do
		local p, s = card.gui.AbsolutePosition, card.gui.AbsoluteSize
		if point.X >= p.X and point.X < p.X + s.X and point.Y >= p.Y and point.Y < p.Y + s.Y then
			return slot
		end
	end
	return nil
end

function TeamManagement:swap(first, second)
	self.pending = nil
	if first > STARTERS and second > STARTERS then
		self.focusNumber = self.numbers[second]
		self:refresh()
		return
	end
	local a, b = self.roster[self.numbers[first]], self.roster[self.numbers[second]]
	if a.keeper ~= b.keeper then
		self:refresh()
		self.help.Text = "Le poste de gardien est réservé aux gardiens."
		return
	end
	if first <= STARTERS then
		self.options.lineup[first] = b.number
	end
	if second <= STARTERS then
		self.options.lineup[second] = a.number
	end
	self.focusNumber = if second <= STARTERS then a.number else b.number
	self:changed()
end

function TeamManagement:choose(slot)
	if self.pending and self.pending ~= slot then
		self:swap(self.pending, slot)
		return
	end
	self.pending = if self.pending == slot then nil else slot
	self.focusNumber = self.numbers[slot]
	self:refresh()
end

function TeamManagement:changed()
	self:refresh()
	if self.onChanged then
		self.onChanged()
	end
end

function TeamManagement:refresh()
	local options = self.options
	if self.home ~= options.home then
		if self.home then
			self.plans[self.home] = { lineup = options.lineup, instructions = options.instructions }
			local nextPlan = self.plans[options.home]
			options.lineup, options.instructions =
				if nextPlan then nextPlan.lineup else nil, if nextPlan then nextPlan.instructions else nil
		end
		self.home, self.pending, self.focusNumber = options.home, nil, nil
	end
	if not options.lineup then
		options.lineup = table.create(STARTERS)
		for number = 1, STARTERS do
			options.lineup[number] = number
		end
	end
	options.instructions = options.instructions or {}
	if self.kit ~= options.homeKit or self.rosterHome ~= options.home then
		local starters = self.config.newTeam("H", options.home, options.homeKit, options.formation)
		local bench = self.config.newBench("H", options.home, options.homeKit)
		for _, actor in starters do
			self.roster[actor.number] = actor
		end
		for _, actor in bench do
			self.roster[actor.number] = actor
		end
		self.kit, self.rosterHome = options.homeKit, options.home
	end
	self.clubHeading.Text = self.config.Clubs[options.home].name
	self.formationHeading.Text = options.formation
	self.numbers = table.clone(options.lineup)
	for number = 1, self.config.SquadSize do
		if not table.find(options.lineup, number) then
			table.insert(self.numbers, number)
		end
	end
	self.focusNumber = self.focusNumber or options.lineup[1]
	local lineup = self.config.Formations[options.formation]
	for slot, card in self.cards do
		local actor, position = self.roster[self.numbers[slot]], lineup[slot]
		if position then
			local depth = -63 + (position.x + 97) * 0.99 + (roleDepthAdjustment[position.role] or 0)
			local point = pitchPoint(depth, position.z)
			card.gui.Position = UDim2.fromOffset(point.X, point.Y)
		end
		card.name.Text = string.match(actor.name, "(%S+)$") or actor.name
		card.meta.Text =
			string.format("%s  ·  %d", if position then position.role else actor.preferredRole, rating(actor))
		card.number.Text = tostring(actor.number)
		card.marker.BackgroundColor3 = actor.color
		card.number.TextColor3 = if actor.color.R + actor.color.G + actor.color.B > 1.65 then ink else ice
		local focused = actor.number == self.focusNumber
		card.gui.BackgroundColor3 = if self.pending == slot
			then selection
			elseif focused then raised:Lerp(turf, 0.40)
			else ink
		card.border.Color = if self.pending == slot then signal elseif focused then ice else line
		card.border.Transparency = if self.pending == slot then 0.04 elseif focused then 0.21 else 0.68
		card.gui:SetAttribute("MenuButtonSelected", self.pending == slot or focused)
	end
	local actor = self.roster[self.focusNumber]
	local activeSlot = table.find(options.lineup, actor.number)
	local role = if activeSlot then lineup[activeSlot].role else actor.preferredRole
	self.profileName.Text = actor.name
	self.profileRole.Text =
		string.format("N° %d  ·  %s  ·  %s", actor.number, role, if activeSlot then "Titulaire" else "Banc")
	self.profileRating.Text = tostring(rating(actor))
	self.profileFoot.Text = if actor.foot == "G" then "Pied gauche" else "Pied droit"
	self.updateKit(actor)
	for i, trait in if actor.keeper then keeperTraits else fieldTraits do
		local row, value = self.stats[i], actor.stats[trait[1]]
		row.name.Text, row.value.Text = trait[2], tostring(math.round(value * 100))
		row.fill.Size = UDim2.fromScale(value, 1)
	end
	local note = options.instructions[tostring(actor.number)] or "Balanced"
	local canChangeInstruction = not actor.keeper
	self.instruction.Active = canChangeInstruction
	self.instruction.Selectable = canChangeInstruction
	self.instruction.Interactable = canChangeInstruction
	self.instruction.Text = if actor.keeper then "Gardien" else "Équilibré"
	self.instructionIcon.Visible = not actor.keeper
	for _, choice in instructions do
		if not actor.keeper and choice[1] == note then
			self.instruction.Text = choice[2]
			break
		end
	end
	for _, option in tacticalOptions do
		local key = option.key
		local index = if option.keys then table.find(option.keys, options[key]) or 2 else options[key] or 2
		self.settings[key].Text = if key == "formation" then options.formation else option.values[index]
	end
	self.help.Text = if self.pending
		then "Choisis le joueur à échanger."
		else "Glisse une carte ou sélectionne deux joueurs pour les échanger."
end

return TeamManagement
