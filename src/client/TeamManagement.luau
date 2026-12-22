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
local stripe = Color3.fromRGB(34, 73, 52)
local paint = Color3.fromRGB(222, 229, 198)
local ice, gray, signal, line = Palette.paper, Palette.muted, Palette.signal, Palette.rule
local selection = Palette.pine:Lerp(Palette.signal, 0.26)
local STARTERS = 11
local PITCH_DEPTH = 140
local PITCH_HALF_WIDTH = 59
local BOARD_WIDTH = 736
local FIELD_WIDTH = 704
local PROFILE_WIDTH = Grid.pageWidth - BOARD_WIDTH - Grid.gap
TeamManagement.stackedSize = Vector2.new(BOARD_WIDTH, 432 * 2 + Grid.gap)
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

local function fit(labelGui)
	local c = Instance.new("UITextSizeConstraint")
	c.MinTextSize, c.MaxTextSize, c.Parent = 1, labelGui.TextSize, labelGui
	labelGui.TextTruncate = Enum.TextTruncate.None
	labelGui.TextScaled = true
end
-- Expand repeated surnames only, preserving accents and compound family names.
local function squadNames(roster)
	local names, groups = {}, {}
	for number, p in roster do
		local family = p.name:match("^%S+%s+(.+)$") or p.name
		names[number] = family
		groups[family] = groups[family] or {}
		table.insert(groups[family], number)
	end
	for family, list in groups do
		if #list < 2 then
			continue
		end
		for _, n in list do
			local first = roster[n].name:match("^%S+")
			local length = 1
			for _, other in list do
				if n == other then
					continue
				end
				local alt = roster[other].name:match("^%S+")
				while
					length < utf8.len(first)
					and string.sub(first, 1, utf8.offset(first, length + 1) - 1)
						== string.sub(alt, 1, (utf8.offset(alt, length + 1) or #alt + 1) - 1)
				do
					length += 1
				end
			end
			local prefix = string.sub(first, 1, utf8.offset(first, length + 1) - 1)
			names[n] = prefix .. (if prefix == first then " " else ". ") .. family
		end
	end
	return names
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
	result.BackgroundTransparency = 0.045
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

local function rating(actor)
	return actor.rating
end
local details = {
	{
		{ "shortPass", "Passe courte" },
		{ "longPass", "Passe longue" },
		{ "crossing", "Centres" },
		{ "control", "Contrôle" },
		{ "shooting", "Finition" },
		{ "power", "Frappe" },
	},
	{
		{ "speed", "Vitesse" },
		{ "acceleration", "Accélération" },
		{ "agility", "Agilité" },
		{ "balance", "Équilibre" },
		{ "stamina", "Endurance" },
		{ "strength", "Force" },
	},
	{
		{ "positioning", "Placement" },
		{ "anticipation", "Anticipation" },
		{ "interception", "Interceptions" },
		{ "tackle", "Tacles" },
		{ "jump", "Détente" },
		{ "reactions", "Réflexes" },
	},
}
local goalkeeping = {
	{ "diving", "Plongeons" },
	{ "handling", "Prises" },
	{ "distribution", "Relances" },
	{ "jump", "Détente" },
	{ "reactions", "Réflexes" },
	{ "anticipation", "Lecture" },
}

-- A retro score can be checked by adding the displayed rows, page by page.
-- Do not repeat overview marks in the detailed categories.
local retroPages = {
	{ "Synthèse", fieldTraits },
	{ "Technique", {
		{ "shortPass", "Passe courte" },
		{ "longPass", "Passe longue" },
		{ "crossing", "Centres" },
		{ "control", "Contrôle" },
		{ "power", "Puissance de tir" },
	} },
	{ "Physique", {
		{ "acceleration", "Accélération" },
		{ "agility", "Agilité" },
		{ "balance", "Équilibre" },
		{ "strength", "Force" },
		{ "jump", "Détente" },
	} },
	{ "Lecture et duels", {
		{ "positioning", "Placement" },
		{ "anticipation", "Anticipation" },
		{ "interception", "Interceptions" },
		{ "tackle", "Tacles" },
		{ "reactions", "Réflexes" },
	} },
}
local retroKeeperPages = table.clone(retroPages)
table.insert(retroKeeperPages, 1, { "Gardien", {
	{ "keeping", "Arrêts" },
	{ "diving", "Plongeons" },
	{ "handling", "Prises" },
	{ "distribution", "Relances" },
} })

function TeamManagement.new(parent, sharedConfig, matchOptions, changedCallback, present)
	local self = setmetatable({
		parent = parent,
		config = sharedConfig,
		options = matchOptions,
		onChanged = changedCallback,
		present = present,
		cards = {},
		plans = {},
		settings = {},
		stats = {},
		roster = {},
	}, TeamManagement)
	-- Cover the gutters around the real 3D portrait. These masks share
	-- the page scale, fade and exit animation and never own input.
	self.gutter = box(parent, "EntreColonnes", BOARD_WIDTH, 0, Grid.gap, 432, ink)
	self.gutter.Interactable = false
	box(parent, "SousTerrain", 0, 336, BOARD_WIDTH, Grid.gap, ink).Interactable = false
	self.ribbon = box(parent, "SousBanc", 0, 432, Grid.pageWidth, Grid.gap, ink)
	self.ribbon.Interactable = false
	self:buildPitch()
	self:buildProfile()
	self:buildTactics()
	self:layout(false)
	self:bindDrag()
	self:refresh()
	return self
end

function TeamManagement:buildPitch()
	local board = surface(self.parent, "Composition", 0, 0, BOARD_WIDTH, 336, true)
	self.clubHeading = label(board, "Club", "", 16, 0, 512, 48, ice, 35, true)
	self.clubHeading.FontFace = CareerStyle.headingFont
	fit(self.clubHeading)
	self.formationHeading = label(board, "Systeme", "", 552, 0, 168, 48, signal, 25, true)
	self.formationHeading.FontFace = CareerStyle.headingFont
	self.formationHeading.TextXAlignment = Enum.TextXAlignment.Right
	self.quickButton = action(board, "EquipePerso", "", 496, 6, 224, 36, function()
		self:openQuickSquad()
	end)
	self.quickButton.Visible = false
	self.quickButton.TextColor3 = signal
	self.quickButton.TextSize = 16
	self.quickIcon = MenuIcons.edge(self.quickButton, "Plus", 16, signal, true)
	local field = box(board, "Terrain", 16, 48, FIELD_WIDTH, 260, turf)
	field.ClipsDescendants = true
	self.field = field
	paintPitch(field)
	for slot = 1, STARTERS do
		self:makeCard(field, slot, 100, 32)
	end
	self.help = label(board, "Conseil", "", 16, 308, FIELD_WIDTH, 28, gray, 14, false)
	local bench = surface(self.parent, "Banc", 0, 352, BOARD_WIDTH, 80)
	self.benchPage = 1
	self.tabButtons = {}
	for i, title in { "Remplaçants", "Réserve", "Jeunes" } do
		self.tabButtons[i] = action(bench, "Groupe" .. i, title, 16 + (i - 1) * 142, 0, 134, 28, function()
			self.benchPage = i
			self.focusNumber = self.numbers[STARTERS + (i - 1) * 5 + 1]
			self:refresh()
			if self.navigate then
				self.navigate()
			end
		end, "row")
	end
	self.extra = label(bench, "Profil", "", 445, 0, 274, 28, signal, 14, true)
	self.extra.TextXAlignment = Enum.TextXAlignment.Right
	fit(self.extra)
	local count = self.config.SquadSize - STARTERS
	local gap = Grid.unit
	local step = (FIELD_WIDTH + gap) / 5
	for index = 1, count do
		local card = self:makeCard(bench, STARTERS + index, step - gap, 40)
		card.gui.Position = UDim2.fromOffset(16 + (index - 1) % 5 * step, 32)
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
	local textX = if bench then 38 else 32
	local name = label(gui, "Nom", "", textX, if bench then 3 else 1, width - textX - 3, 16, ice, 14, true)
	fit(name)
	local meta = label(gui, "Poste", "", textX, if bench then 21 else 17, width - textX - 3, 14, gray, 12, true)
	if not bench then
		gui.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	local border = edge(gui, line, if bench then 0.84 else 0.70)
	gui.InputBegan:Connect(function(input)
		if self.editor and self.editor.ids then
			return
		end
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
	hero.BackgroundTransparency = 1
	profile.BackgroundTransparency = 1
	box(profile, "BordGauche", 0, 0, profileInset, 160, ink)
	box(profile, "BordDroit", PROFILE_WIDTH - profileInset, 0, profileInset, 160, ink)
	box(profile, "BordHaut", profileInset, 0, profileContent, 16, ink)
	box(profile, "FondAttributs", 0, 160, PROFILE_WIDTH, 272, ink)
	box(hero, "Identité", 0, 0, 188, 144, Palette.slate)
	self.portrait = box(hero, "Portrait", 188, 0, profileContent - 188, 144, ink)
	self.portrait.BackgroundTransparency = 1
	self.profileRole = label(hero, "Poste", "", 16, 8, 168, 24, gray, 12, true)
	fit(self.profileRole)
	self.profileName = label(hero, "Nom", "", 16, 32, 168, 48, ice, 24, true)
	self.profileName.FontFace = CareerStyle.headingFont
	self.profileName.TextWrapped = true
	self.profileName.TextScaled = true
	local size = Instance.new("UITextSizeConstraint")
	size.MinTextSize, size.MaxTextSize, size.Parent = 1, 23, self.profileName
	self.profileName.TextTruncate = Enum.TextTruncate.None
	self.profileRating = label(hero, "Note", "", 16, 80, 68, 56, signal, 46, true)
	self.profileRating.FontFace = Palette.readout
	self.profileFoot = label(hero, "Pied", "", 88, 80, 96, 56, ice, 13, true)
	self.page = 1
	self.statsPage = action(profile, "Attributs", "", profileInset, 168, profileContent, 32, function()
		self.page = self.page % self.pageCount + 1
		self:refresh()
	end, "row")
	for index = 1, 6 do
		local x, y = profileInset + (index - 1) % 2 * 172, 208 + math.floor((index - 1) / 2) * 40
		local name = label(profile, "Stat" .. index, "", x, y, 120, 20, ice, 13, false)
		local value = label(profile, "Valeur" .. index, "", x + 128, y, 32, 20, ice, 14, true)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local rail = box(profile, "Jauge", x, y + 24, 160, 4, raised, 2)
		local fill = box(rail, "Valeur", 0, 0, 0, 4, signal, 2)
		self.stats[index] = { name = name, value = value, fill = fill, rail = rail }
	end
	box(profile, "Filet", profileInset, 328, profileContent, 1, line).BackgroundTransparency = 0.52
	label(profile, "Consigne", "Consigne individuelle", profileInset, 336, profileContent, 24, gray, 13, true)
	local function changeInstruction()
		local actor = self.roster[self.focusNumber]
		if not actor or actor.keeper then
			return
		end
		local id = tostring(actor.number)
		local current = self:plan().instructions[id] or instructions[1][1]
		local index = 1
		for i, option in instructions do
			if option[1] == current then
				index = i
				break
			end
		end
		self:plan().instructions[id] = instructions[cycle(index, 1, #instructions)][1]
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
		local title = label(controls, "Nom" .. i, option.title, 0, 0, 0, 0, gray, 12, true)
		title.TextXAlignment = Enum.TextXAlignment.Center
		if i > 1 then
			box(controls, "Separation" .. i, 0, 0, 0, 0, line).BackgroundTransparency = 0.52
		end
		for _, step in { -1, 1 } do
			local function changeSetting()
				local options = if option.key == "formation" then self:plan() else self.options
				local choices = if option.key == "formation"
					then (if options == self.legendPlan then self.config.LegendFormations else self.config.FormationOrder)
					else (option.keys or option.values)
				local setting = options[option.key]
				local current = if option.key == "formation" or option.keys
					then (table.find(choices, setting) or 1)
					else (setting or 2)
				local nextValue = cycle(current, step, #choices)
				options[option.key] = if option.key == "formation" or option.keys
					then choices[nextValue]
					else nextValue
				self:changed()
			end
			local arrow = action(controls, option.key .. tostring(step), "", 0, 0, 0, 0, changeSetting, "icon")
			MenuIcons.center(arrow, if step < 0 then "ChevronLeft" else "ChevronRight", 16, ice)
		end
		local value = label(controls, "Valeur" .. i, "", 0, 0, 0, 0, ice, 15, true)
		value.TextXAlignment = Enum.TextXAlignment.Center
		self.settings[option.key] = value
	end
end

function TeamManagement:layout(stacked)
	if self.stacked == stacked then
		return
	end
	self.stacked = stacked
	if self.editor then
		self.editor:layout(stacked, BOARD_WIDTH)
	end
	local controls = self.parent.TactiqueCollective
	local width = if stacked then BOARD_WIDTH - PROFILE_WIDTH - Grid.gap else Grid.pageWidth
	local size = if stacked then TeamManagement.stackedSize else Vector2.new(Grid.pageWidth, 504)
	self.parent.Size = UDim2.fromOffset(size.X, size.Y)
	place(self.gutter, if stacked then PROFILE_WIDTH else BOARD_WIDTH, if stacked then 448 else 0, Grid.gap, 432)
	place(self.ribbon, 0, 432, size.X, Grid.gap)
	self.parent.Profil.Position = if stacked
		then UDim2.fromOffset(0, 448)
		else UDim2.fromOffset(BOARD_WIDTH + Grid.gap, 0)
	place(controls, if stacked then PROFILE_WIDTH + Grid.gap else 0, 448, width, if stacked then 432 else 56)
	for i, option in tacticalOptions do
		local x = if stacked then 16 else 16 + (i - 1) * 220
		local y = if stacked then 12 + (i - 1) * 84 else 0
		local span = if stacked then width - 32 else 204
		local buttonSize = if stacked then 48 else 32
		local title = controls["Nom" .. i]
		place(title, x, y + 4, span, 16)
		title.TextSize = if stacked then 14 else 12
		place(controls[option.key .. "-1"], x, y + 20, buttonSize, buttonSize)
		place(controls[option.key .. "1"], x + span - buttonSize, y + 20, buttonSize, buttonSize)
		place(self.settings[option.key], x + buttonSize + 4, y + 20, span - 2 * buttonSize - 8, buttonSize)
		if i > 1 then
			local rule = controls["Separation" .. i]
			if stacked then
				place(rule, x, y - 6, span, 1)
			else
				place(rule, x - 8, 12, 1, 32)
			end
		end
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
		if
			card.gui.Visible
			and point.X >= p.X
			and point.X < p.X + s.X
			and point.Y >= p.Y
			and point.Y < p.Y + s.Y
		then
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
		self:plan().lineup[first] = b.number
	end
	if second <= STARTERS then
		self:plan().lineup[second] = a.number
	end
	self.focusNumber = if second <= STARTERS then a.number else b.number
	self:changed()
end

function TeamManagement:choose(slot)
	if self.editor and self.editor.ids then
		self.focusNumber = self.numbers[slot]
		self:refresh()
		self.editor:focusResults()
		return
	end
	if self.pending and self.pending ~= slot then
		self:swap(self.pending, slot)
		return
	end
	self.pending = if self.pending == slot then nil else slot
	self.focusNumber = self.numbers[slot]
	self:refresh()
end

function TeamManagement:bindQuickSquad(navigate, commit)
	self.navigate, self.commit = navigate, commit
	self:refreshHeader()
end

function TeamManagement:refreshHeader()
	local editing = self.editor and self.editor.ids ~= nil
	local available = self.commit ~= nil and not self.managerRoster and not editing
	self.quickButton.Visible = available
	self.quickButton.Text = if self.options.quickSquad then "Modifier mon équipe" else "Créer mon équipe"
	local icon = if self.options.quickSquad then "Swap" else "Plus"
	if self.quickIcon:GetAttribute("PleinAxeIcon") ~= icon then
		MenuIcons.set(self.quickIcon, icon, signal)
	end
	self.clubHeading.Size = UDim2.fromOffset(if available then 336 else 512, 48)
	place(self.formationHeading, if available then 356 else 552, 0, if available then 124 else 168, 48)
	self.parent.Profil.Visible = not editing
	self.parent.TactiqueCollective.Visible = not editing
end

function TeamManagement:openQuickSquad()
	if self.managerRoster or not self.commit then
		return
	end
	if not self.editor then
		local Editor = require(script.Parent.QuickSquadUI)
		self.editor = Editor.new(self.parent, self.config, self.navigate, function()
			self:refresh()
		end, function(save)
			self:closeQuickSquad(false, save)
		end)
		self.editor:layout(self.stacked, BOARD_WIDTH)
	end
	if self.editor.ids then
		return
	end
	self.editor:open(self.options.home, self.options.quickSquad)
	-- Keep the chosen place, even when the club and custom lineups differ.
	self.openingSlot = self.pending
	if not self.openingSlot then
		for slot, position in self.config.positions(self:plan().formation) do
			if position.role == "BU" then
				self.openingSlot = slot
				break
			end
		end
	end
	self.pending = nil
	self:refresh()
	self.navigate(self.editor.search)
end

function TeamManagement:closeQuickSquad(silent, save)
	if not self.editor or not self.editor.ids then
		return false
	end
	local ids = self.editor:close()
	if save then
		self.commit(ids)
	else
		self:refresh()
	end
	if not silent then
		self.navigate(self.quickButton)
	end
	return true
end

function TeamManagement:changed()
	self:refresh()
	if self.onChanged then
		self.onChanged()
	end
end

-- A club may already have starters on its bench. A temporary invitation
-- squad needs an independent order, formation and instructions.
function TeamManagement:plan()
	local custom = (self.editor and self.editor.ids) or (self.exhibition == "QS" and self.options.quickSquad)
	if not self.managerRoster and custom then
		if not self.quickPlan then
			self.quickPlan = {
				formation = self.options.formation,
				lineup = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 },
				instructions = {},
			}
		end
		return self.quickPlan
	end
	if self.exhibition ~= "LG" or self.managerRoster then
		return self.options
	end
	if not self.legendPlan or self.legendPlan.host ~= self.options.home then
		self.legendPlan = {
			host = self.options.home,
			formation = self.config.LegendFormation,
			lineup = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 },
			instructions = {},
		}
	end
	return self.legendPlan
end

function TeamManagement:refresh()
	local options = self.options
	local moves = self.managerRoster and self.managerRoster.moves
	local home = if self.managerRoster then self.managerRoster.club else options.home
	if self.home ~= home then
		if self.home then
			self.plans[self.home] = { lineup = options.lineup, instructions = options.instructions }
			local nextPlan = self.plans[home]
			options.lineup, options.instructions =
				if nextPlan then nextPlan.lineup else nil, if nextPlan then nextPlan.instructions else nil
		end
		self.home, self.pending, self.focusNumber = home, nil, nil
		self.benchPage = 1
	end
	if not options.lineup then
		options.lineup = table.create(STARTERS)
		for number = 1, STARTERS do
			options.lineup[number] = number
		end
	end
	options.instructions = options.instructions or {}
	local editing = self.editor and self.editor.ids ~= nil
	local edition = if self.managerRoster then nil elseif editing then "QS" else self.exhibition
	local ids = if edition == "QS" then (if editing then self.editor.ids else options.quickSquad) else nil
	local plan = self:plan()
	if self.rosterEdition ~= edition and not editing then
		self.pending, self.focusNumber, self.benchPage = nil, nil, 1
	end
	if self.kit ~= options.homeKit or self.rosterHome ~= home or self.moves ~= moves
		or self.rosterEdition ~= edition or self.rosterQuick ~= ids then
		self.rosterEdition = edition
		self.rosterQuick = ids
		self.moves = moves
		local starters = self.config.newTeam("H", home, options.homeKit, plan.formation, moves, edition, ids)
		local bench = self.config.newBench("H", home, options.homeKit, moves, edition, ids)
		for _, actor in starters do
			self.roster[actor.number] = actor
		end
		for _, actor in bench do
			self.roster[actor.number] = actor
		end
		self.names = squadNames(self.roster)
		self.kit, self.rosterHome = options.homeKit, home
	end
	self:refreshHeader()
	self.clubHeading.Text = if editing then "Mon équipe  ·  Match rapide"
		elseif edition == "QS" then "Mon équipe"
		else self.config.Clubs[home].name .. (if moves then "   /   Carrière" elseif edition then "  ·  " .. self.config.editionName(home, edition) else "")
	self.formationHeading.Text = plan.formation
	self.numbers = table.clone(plan.lineup)
	for number = 1, self.config.SquadSize do
		if not table.find(plan.lineup, number) then
			table.insert(self.numbers, number)
		end
	end
	if self.openingSlot then
		self.focusNumber = self.numbers[self.openingSlot]
		self.openingSlot = nil
	end
	self.focusNumber = self.focusNumber or plan.lineup[1]
	for i, tab in self.tabButtons do
		tab:SetAttribute("MenuButtonSelected", i == self.benchPage)
		tab.TextColor3 = if i == self.benchPage then signal else ice
	end
	local lineup = self.config.positions(plan.formation)
	for slot, card in self.cards do
		card.gui.Visible = slot <= STARTERS or math.ceil((slot - STARTERS) / 5) == self.benchPage
		local actor, position = self.roster[self.numbers[slot]], lineup[slot]
		if position then
			local depth = -63 + (position.x + 97) * 0.99 + (roleDepthAdjustment[position.role] or 0)
			local point = pitchPoint(depth, position.z)
			card.gui.Position = UDim2.fromOffset(point.X, point.Y)
		end
		card.name.Text = self.names[actor.number]
		card.meta.Text =
			string.format("%s  ·  %d", if position then position.role else actor.preferredRole, rating(actor))
		card.number.Text = tostring(actor.shirtNumber or actor.number)
		card.marker.BackgroundColor3 = actor.color
		card.number.TextColor3 = if actor.color.R + actor.color.G + actor.color.B > 1.65 then ink else ice
		local focused = actor.number == self.focusNumber
		local selected = self.pending == slot or (editing and focused)
		card.gui.BackgroundColor3 = if selected
			then selection
			elseif focused then raised:Lerp(turf, 0.40)
			else ink
		card.border.Color = if selected then signal elseif focused then ice else line
		card.border.Transparency = if selected then 0.04 elseif focused then 0.21 else 0.68
		card.gui:SetAttribute("MenuButtonSelected", self.pending == slot or focused)
	end
	local actor = self.roster[self.focusNumber]
	local activeSlot = table.find(plan.lineup, actor.number)
	local role = if activeSlot then lineup[activeSlot].role else actor.preferredRole
	if editing then
		local slot = table.find(self.numbers, actor.number)
		self.extra.Text = "N° " .. (actor.shirtNumber or actor.number) .. "   ·   " .. actor.name
		self.help.Text = "Sélectionne un titulaire ou un remplaçant, puis choisis un joueur dans la liste."
		self.editor:setTarget(actor, self.cards[slot].gui, role)
		return
	end
	self.profileName.Text = actor.name
	self.profileRole.Text =
		string.format("%s  ·  %d ans  ·  %s", self.config.RoleNames[role] or role, actor.age, actor.nationality)
	self.extra.Text = if actor.legendYear then actor.archetype .. "  ·  " .. actor.legendYear
		elseif actor.retro then actor.archetype .. "  ·  Moyenne sur 100"
		else string.format("%s  ·  Potentiel %d  ·  %.1f M€", actor.archetype, actor.potential, actor.value / 10)
	self.profileRating.TextSize = if actor.rating >= 100 then 35 else 46
	self.profileRating.Text = tostring(rating(actor))
	self.profileFoot.Text = string.format(
		"%s\nForme %d\nRéputation %d",
		if actor.foot == "G" then "Pied gauche" else "Pied droit",
		actor.form,
		actor.reputation
	)
	self.present(self.roster, self.numbers, actor.number, self.portrait)
	local pages = if actor.retro then (if actor.keeper then retroKeeperPages else retroPages) else nil
	if self.retroPages ~= pages then
		self.retroPages, self.page = pages, 1
	end
	self.pageCount = if pages then #pages else 4
	local page = self.page
	local traits, heading
	if pages then
		traits = pages[page][2]
		heading = string.format("%s   ·   %d ÷ %d", pages[page][1], actor.ratingTotal, actor.ratingCount)
	else
		local special = actor.keeper and page == 2
		heading = if special then "Gardien" else ({ "Synthèse", "Technique", "Physique", "Défense" })[page]
		traits = if special
			then goalkeeping
			elseif page == 1 then (if actor.keeper then keeperTraits else fieldTraits)
			else details[page - 1]
	end
	self.statsPage.Text = string.format("%s     %d / %d    ›", heading, page, self.pageCount)
	for i, row in self.stats do
		local trait = traits[i]
		local visible = trait ~= nil
		row.name.Visible, row.value.Visible, row.rail.Visible = visible, visible, visible
		if trait then
			local value = actor.stats[trait[1]]
			row.name.Text, row.value.Text = trait[2], tostring(math.round(value * 100))
			row.fill.Size = UDim2.fromScale(value, 1)
		end
	end
	local note = plan.instructions[tostring(actor.number)] or "Balanced"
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
		self.settings[key].Text = if key == "formation" then plan.formation else option.values[index]
	end
	self.help.Text = if self.pending
		then "Choisis le joueur à échanger."
		else "Glisse une carte ou sélectionne deux joueurs pour les échanger."
end

return TeamManagement
