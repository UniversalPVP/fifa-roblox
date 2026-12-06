local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local TeamManagement = {}
TeamManagement.__index = TeamManagement

local ink = Color3.fromRGB(15, 24, 33)
local panel = Color3.fromRGB(23, 38, 48)
local raised = Color3.fromRGB(35, 54, 65)
local turf = Color3.fromRGB(26, 60, 53)
local stripe = Color3.fromRGB(28, 67, 58)
local paint = Color3.fromRGB(142, 194, 176)
local ice = Color3.fromRGB(233, 243, 244)
local gray = Color3.fromRGB(153, 176, 185)
local gold = Color3.fromRGB(250, 219, 108)
local mint = Color3.fromRGB(108, 225, 175)
local accent = Color3.fromRGB(85, 72, 39)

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
local keyboardDirections = {
	[Enum.KeyCode.Up] = Vector2.new(0, -1),
	[Enum.KeyCode.Down] = Vector2.new(0, 1),
	[Enum.KeyCode.Left] = Vector2.new(-1, 0),
	[Enum.KeyCode.Right] = Vector2.new(1, 0),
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
	gui.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	place(gui, x, y, w, h)
	gui.Parent = parent
	return gui
end

local function action(parent, name, text, x, y, w, h, callback)
	local gui = Instance.new("TextButton")
	gui.Name, gui.Text, gui.TextColor3 = name, text, ice
	gui.Font, gui.TextSize = Enum.Font.GothamBold, 14
	gui.BackgroundColor3, gui.BorderSizePixel, gui.AutoButtonColor = raised, 0, false
	place(gui, x, y, w, h)
	gui.Parent = parent
	rounded(gui, 8)
	gui.Activated:Connect(callback)
	gui.MouseEnter:Connect(function()
		TweenService:Create(gui, TweenInfo.new(0.13), { TextColor3 = gold }):Play()
	end)
	gui.MouseLeave:Connect(function()
		TweenService:Create(gui, TweenInfo.new(0.13), { TextColor3 = ice }):Play()
	end)
	return gui
end

local function fieldLine(parent, x, y, w, h)
	local gui = box(parent, "Ligne", x, y, w, h, paint)
	gui.BackgroundTransparency = 0.62
	return gui
end

local function outline(parent, x, y, w, h, radius)
	local gui = box(parent, "Tracé", x, y, w, h, turf, radius)
	gui.BackgroundTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Transparency = paint, 0.66
	stroke.Parent = gui
end

local function kitPreview(parent)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "ApercuMaillot"
	viewport.BackgroundColor3, viewport.BackgroundTransparency = ink, 0.35
	viewport.Ambient, viewport.LightColor = gray, ice
	viewport.LightDirection = Vector3.new(-2, -3, -4)
	place(viewport, 239, 13, 88, 98)
	viewport.Parent = parent
	rounded(viewport, 8)
	local camera = Instance.new("Camera")
	camera.CFrame, camera.FieldOfView = CFrame.lookAt(Vector3.new(2.5, 2.6, -6.1), Vector3.new(0, 1.65, 0)), 31
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local function piece(name, size, position, color)
		local part = Instance.new("Part")
		part.Name, part.Size, part.Position, part.Color = name, size, position, color
		part.Anchored, part.CanCollide, part.CastShadow = true, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Parent = world
		return part
	end
	local shirt = piece("Maillot", Vector3.new(1.13, 0.96, 0.55), Vector3.new(0, 1.59, 0), mint)
	local logo = piece("Écusson", Vector3.new(0.15, 0.17, 0.024), Vector3.new(0.21, 1.78, -0.28), gold)
	local head = piece("Visage", Vector3.new(0.65, 0.65, 0.60), Vector3.new(0, 2.42, 0), gray)
	local hair = piece("Cheveux", Vector3.new(0.69, 0.21, 0.65), Vector3.new(0, 2.73, 0), ink)
	local limbs = {}
	for _, direction in { -1, 1 } do
		local x = direction * 0.74
		table.insert(limbs, {
			piece("Manche", Vector3.new(0.32, 0.39, 0.48), Vector3.new(x, 1.83, 0), mint),
			piece("Bras", Vector3.new(0.27, 0.51, 0.37), Vector3.new(x, 1.39, 0), gray),
			piece("Short", Vector3.new(0.49, 0.56, 0.47), Vector3.new(direction * 0.26, 0.84, 0), gold),
		})
	end
	return function(actor)
		shirt.Color, logo.Color, head.Color, hair.Color = actor.color, actor.accent, actor.skin, actor.hair
		for _, row in limbs do
			row[1].Color, row[2].Color, row[3].Color = actor.color, actor.skin, actor.accent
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
		activate = {},
		plans = {},
		settings = {},
		stats = {},
		roster = {},
	}, TeamManagement)
	self:buildPitch()
	self:buildProfile()
	self:buildTactics()
	self:bindDrag()
	self:bindKeyboard()
	self:refresh()
	return self
end

function TeamManagement:buildPitch()
	local board = box(self.parent, "Composition", 0, 7, 573, 375, panel, 12)
	self.clubHeading = label(board, "Club", "", 15, 8, 539, 35, ice, 24, true)
	local field = box(board, "Terrain", 13, 48, 547, 267, turf, 8)
	self.field = field
	for i = 0, 7 do
		box(field, "Bande", 10 + i * 66, 10, 33, 247, stripe)
	end
	outline(field, 10, 10, 527, 247)
	outline(field, 230, 91, 86, 86, 48)
	fieldLine(field, 273, 10, 1, 247)
	outline(field, 10, 65, 90, 137)
	outline(field, 447, 65, 90, 137)
	outline(field, 10, 97, 37, 73)
	outline(field, 500, 97, 37, 73)
	for slot = 1, 11 do
		self:makeCard(field, slot, 79, 41)
	end
	self.help = label(board, "Conseil", "", 15, 328, 539, 29, gray, 14, false)
	local bench = box(self.parent, "Banc", 585, 7, 190, 375, panel, 12)
	label(bench, "Titre", "Remplaçants", 13, 9, 164, 34, ice, 19, true)
	for index = 1, self.config.SquadSize - 11 do
		local card = self:makeCard(bench, 11 + index, 166, 54)
		card.gui.Position = UDim2.fromOffset(12, 54 + (index - 1) * 62)
	end
end

function TeamManagement:makeCard(parent, slot, width, height)
	local function choose()
		if not self.suppressUntil or os.clock() >= self.suppressUntil then
			self:choose(slot)
		end
	end
	local gui = action(parent, "Joueur" .. slot, "", 0, 0, width, height, choose)
	self.activate[gui] = choose
	local bench = slot > 11
	local name = label(gui, "Nom", "", 6, 4, width - 12, 17, ice, if bench then 13 else 11, true)
	local meta = label(gui, "Poste", "", 6, if bench then 25 else 20, width - 12, 16, gray, 10, true)
	if not bench then
		gui.AnchorPoint = Vector2.new(0.5, 0.5)
		name.TextXAlignment, meta.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
	end
	gui.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			local p = input.Position
			self.drag = { slot = slot, input = input, start = Vector2.new(p.X, p.Y), active = false }
		end
	end)
	local card = { gui = gui, name = name, meta = meta }
	self.cards[slot] = card
	return card
end

function TeamManagement:buildProfile()
	local profile = box(self.parent, "Profil", 787, 7, 329, 375, panel, 12)
	self.profileName = label(profile, "Nom", "", 15, 14, 213, 37, ice, 23, true)
	self.profileRole = label(profile, "Poste", "", 15, 53, 211, 24, mint, 13, true)
	self.profileRating = label(profile, "Note", "", 15, 82, 212, 24, gold, 14, true)
	self.updateKit = kitPreview(profile)
	for index = 1, 6 do
		local x, y = 15 + (index - 1) % 2 * 157, 125 + math.floor((index - 1) / 2) * 43
		local name = label(profile, "Stat" .. index, "", x, y, 115, 18, ice, 12, false)
		local value = label(profile, "Valeur" .. index, "", x + 117, y, 27, 18, gold, 12, true)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local rail = box(profile, "Jauge", x, y + 22, 142, 4, raised, 2)
		local fill = box(rail, "Valeur", 0, 0, 0, 4, mint, 2)
		self.stats[index] = { name = name, value = value, fill = fill }
	end
	label(profile, "Consigne", "CONSIGNE INDIVIDUELLE", 15, 270, 293, 26, gray, 12, true)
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
	self.instruction = action(profile, "ChangerConsigne", "", 15, 301, 299, 49, changeInstruction)
	self.activate[self.instruction] = changeInstruction
end

function TeamManagement:buildTactics()
	local controls = box(self.parent, "TactiqueCollective", 0, 395, 1116, 90, panel, 12)
	for i, option in tacticalOptions do
		local x = 14 + (i - 1) * 222
		label(controls, "Nom" .. i, option.title, x, 7, 202, 25, gray, 12, true)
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
			local button = action(
				controls,
				option.key .. tostring(step),
				if step < 0 then "‹" else "›",
				x + (if step < 0 then 0 else 178),
				37,
				27,
				36,
				changeSetting
			)
			self.activate[button] = changeSetting
		end
		local value = label(controls, "Valeur" .. i, "", x + 30, 37, 145, 36, ice, 15, true)
		value.TextXAlignment = Enum.TextXAlignment.Center
		self.settings[option.key] = value
	end
end

function TeamManagement:bindDrag()
	local host = self.parent:FindFirstAncestorWhichIsA("ScreenGui")
	local ghost = label(host or self.parent, "JoueurDeplace", "", 0, 0, 136, 34, ink, 13, true)
	ghost.ZIndex, ghost.BackgroundColor3, ghost.BackgroundTransparency = 50, gold, 0.08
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

function TeamManagement:bindKeyboard()
	UserInputService.InputBegan:Connect(function(input, processed)
		if
			processed
			or input.UserInputType ~= Enum.UserInputType.Keyboard
			or UserInputService:GetFocusedTextBox()
		then
			return
		end
		local ancestor = self.parent
		while ancestor and ancestor:IsA("GuiObject") do
			if not ancestor.Visible then
				return
			end
			ancestor = ancestor.Parent
		end
		if not ancestor or (ancestor:IsA("LayerCollector") and not ancestor.Enabled) then
			return
		end
		local current = GuiService.SelectedObject
		local activate = current and self.activate[current]
		if input.KeyCode == Enum.KeyCode.Return and activate and current.Selectable then
			activate()
			return
		end
		local direction = keyboardDirections[input.KeyCode]
		if not direction then
			return
		end
		if not activate then
			if input.KeyCode == Enum.KeyCode.Down then
				GuiService.SelectedObject = self.cards[1].gui
			end
			return
		end
		local position = current.AbsolutePosition + current.AbsoluteSize / 2
		local closest, distance = nil, math.huge
		for button in self.activate do
			if button == current or not button.Selectable then
				continue
			end
			local delta = button.AbsolutePosition + button.AbsoluteSize / 2 - position
			local forward = delta:Dot(direction)
			if forward <= 0 then
				continue
			end
			local lateral = (delta - direction * forward).Magnitude
			local score = forward + lateral * 2.15
			if score < distance then
				closest, distance = button, score
			end
		end
		if closest then
			GuiService.SelectedObject = closest
		end
	end)
end

function TeamManagement:swap(first, second)
	self.pending = nil
	if first > 11 and second > 11 then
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
	if first <= 11 then
		self.options.lineup[first] = b.number
	end
	if second <= 11 then
		self.options.lineup[second] = a.number
	end
	self.focusNumber = if second <= 11 then a.number else b.number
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
		options.lineup = table.create(11)
		for number = 1, 11 do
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
			card.gui.Position = UDim2.fromOffset(56 + (position.x + 98) * 3.48, 134 + position.z * 2.16)
		end
		card.name.Text = if position then string.match(actor.name, "(%S+)$") or actor.name else actor.name
		card.meta.Text = string.format(
			"%02d  ·  %s  ·  %d",
			actor.number,
			if position then position.role else actor.preferredRole,
			rating(actor)
		)
		card.gui.BackgroundColor3 = if self.pending == slot
			then accent
			elseif actor.number == self.focusNumber then turf
			else raised
	end
	local actor = self.roster[self.focusNumber]
	local activeSlot = table.find(options.lineup, actor.number)
	local role = if activeSlot then lineup[activeSlot].role else actor.preferredRole
	self.profileName.Text = actor.name
	self.profileRole.Text =
		string.format("%02d  ·  %s  ·  %s", actor.number, role, if activeSlot then "Titulaire" else "Banc")
	self.profileRating.Text =
		string.format("NOTE %d  ·  PIED %s", rating(actor), if actor.foot == "G" then "GAUCHE" else "DROIT")
	self.updateKit(actor)
	for i, trait in if actor.keeper then keeperTraits else fieldTraits do
		local row, value = self.stats[i], actor.stats[trait[1]]
		row.name.Text, row.value.Text = trait[2], tostring(math.round(value * 100))
		row.fill.Size = UDim2.fromScale(value, 1)
	end
	local note = options.instructions[tostring(actor.number)] or "Balanced"
	self.instruction.Active, self.instruction.Selectable = not actor.keeper, not actor.keeper
	self.instruction.Text = if actor.keeper then "Gardien" else "Équilibré  ›"
	for _, choice in instructions do
		if not actor.keeper and choice[1] == note then
			self.instruction.Text = choice[2] .. "  ›"
			break
		end
	end
	for _, option in tacticalOptions do
		local key = option.key
		local index = if option.keys then table.find(option.keys, options[key]) or 2 else options[key] or 2
		self.settings[key].Text = if key == "formation" then options.formation else option.values[index]
	end
	self.help.Text = if self.pending
		then "Sélectionne le deuxième joueur pour effectuer l’échange."
		else "Glisse ou sélectionne deux postes. Clavier · flèches et Entrée."
end

return TeamManagement
