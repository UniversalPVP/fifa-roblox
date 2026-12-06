local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Interface = {}
Interface.__index = Interface

local ink = Color3.fromRGB(13, 23, 33)
local panel = Color3.fromRGB(20, 33, 45)
local raised = Color3.fromRGB(34, 50, 63)
local ice = Color3.fromRGB(239, 248, 246)
local gray = Color3.fromRGB(171, 194, 198)
local gold = Color3.fromRGB(250, 219, 108)
local line = Color3.fromRGB(76, 100, 110)
local white = Color3.new(1, 1, 1)

local menuSize = Vector2.new(1160, 644)
local pageOrder = { "Match", "Tactics", "Settings", "Controls" }
local formationNames = { "4-3-3", "4-4-2", "4-2-3-1", "3-5-2", "5-3-2" }
local tacticNames = { "Équilibrée", "Offensive", "Défensive" }
local tacticKeys = { "Balanced", "Attack", "Defend" }
local cameraNames = { "Télévision", "Tactique", "Tribune" }
local difficultyNames = { "Initiation", "Club", "Élite" }
local durations = { 1, 2, 4, 6 }
local statKeys = { "shots", "passes", "possession", "fouls", "saves" }
local statNames = { "Tirs", "Passes", "Possession", "Fautes", "Arrêts" }
local clubSymbols = {
	VES = { { 9, 15, 24, 4, -26 }, { 16, 20, 26, 4, -26 }, { 23, 24, 22, 4, -26 } },
	ONY = { { 16, 11, 22, 22, 45 }, { 10, 19, 13, 3, -45 }, { 31, 23, 13, 3, -45 } },
	BOR = { { 10, 15, 18, 4, -18 }, { 26, 14, 17, 4, 15 }, { 13, 22, 15, 4, -18 }, { 26, 21, 14, 4, 15 } },
	SOL = { { 16, 12, 22, 22, 0, true }, { 24, 6, 6, 10, 0 }, { 35, 13, 9, 4, -45 }, { 11, 13, 9, 4, 45 } },
}

local function place(obj, x, y, w, h)
	obj.Position = UDim2.fromOffset(x, y)
	obj.Size = UDim2.fromOffset(w, h)
	return obj
end

local function round(obj, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = obj
end

local function border(obj, color, transparency)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = color or line
	edge.Transparency = transparency or 0
	edge.Parent = obj
	return edge
end

local function frame(parent, name, x, y, w, h, color, transparency)
	local obj = Instance.new("Frame")
	obj.Name = name
	obj.BackgroundColor3 = color or ink
	obj.BackgroundTransparency = transparency or 0
	obj.BorderSizePixel = 0
	place(obj, x, y, w, h)
	obj.Parent = parent
	return obj
end

local function label(parent, name, value, x, y, w, h, size, color, bold, align)
	local obj = Instance.new("TextLabel")
	obj.Name = name
	obj.BackgroundTransparency = 1
	obj.Text = value
	obj.TextColor3 = color or ice
	obj.TextSize = size
	obj.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	obj.TextXAlignment = align or Enum.TextXAlignment.Left
	obj.TextYAlignment = Enum.TextYAlignment.Center
	place(obj, x, y, w, h)
	obj.Parent = parent
	return obj
end

local function button(parent, name, value, x, y, w, h, primary, handler)
	local obj = Instance.new("TextButton")
	obj.Name = name
	obj.Text = value
	obj.TextColor3 = primary and ink or ice
	obj.TextSize = 15
	obj.Font = Enum.Font.GothamBold
	obj.BackgroundColor3 = primary and gold or raised
	obj.AutoButtonColor = true
	obj.BorderSizePixel = 0
	place(obj, x, y, w, h)
	round(obj, 7)
	if not primary then
		border(obj, line, 0.6)
	end
	obj.Activated:Connect(handler)
	obj.Parent = parent
	return obj
end

local function centered(parent, name, value, x, y, w, h, size, color, bold)
	return label(parent, name, value, x, y, w, h, size, color, bold, Enum.TextXAlignment.Center)
end

local function fullFrame(parent, name, color, transparency)
	local obj = frame(parent, name, 0, 0, 0, 0, color, transparency)
	obj.Size = UDim2.fromScale(1, 1)
	return obj
end

local function cycle(index, step, count)
	return (index + step - 1) % count + 1
end

local function kit(club, choice)
	return (choice == 2 and club.awayColor) or club.color, (choice == 2 and club.awayAccent) or club.accent
end

local function emblem(parent, x, y, size)
	local crest = frame(parent, "Embleme", x, y, size, size, gold)
	round(crest, 8)
	local track = frame(crest, "Terrain", size * 0.17, size * 0.22, size * 0.66, size * 0.56, ink, 1)
	round(track, 2)
	border(track, ink)
	frame(track, "Axe", size * 0.325, 0, 1, size * 0.56, ink)
	local circle = frame(track, "Rond", size * 0.245, size * 0.2, size * 0.17, size * 0.17, ink, 1)
	round(circle, 20)
	border(circle, ink)
	return crest
end

local function bar(parent, name, x, y, w, h, hue)
	local track = frame(parent, name, x, y, w, h, raised)
	round(track, 4)
	local fill = frame(track, "Fill", 0, 0, 0, 0, hue)
	fill.Size = UDim2.fromScale(0, 1)
	round(fill, 4)
	return fill
end

local function choose(parent, name, title, x, y, w, callback)
	label(parent, name .. "Label", title, x, y, w, 18, 12, gray, true)
	local arrowWidth = w < 150 and 25 or 38
	button(parent, name .. "Previous", "‹", x, y + 22, arrowWidth, 40, false, function()
		callback(-1)
	end)
	button(parent, name .. "Next", "›", x + w - arrowWidth, y + 22, arrowWidth, 40, false, function()
		callback(1)
	end)
	local value = centered(
		parent,
		name .. "Value",
		"",
		x + arrowWidth + 3,
		y + 22,
		w - 2 * arrowWidth - 6,
		40,
		w < 150 and 13 or 16,
		ice,
		true
	)
	value.TextTruncate = Enum.TextTruncate.AtEnd
	return value
end

local function setupPlane(parent, name, width, height)
	local plane = frame(parent, name, 0, 0, width, height, Color3.fromRGB(16, 49, 48), 0.07)
	round(plane, 8)
	border(plane, line, 0.35)
	local turf = frame(plane, "Turf", 9, 8, width - 18, height - 16, ice, 1)
	border(turf, Color3.fromRGB(104, 151, 141), 0.32)
	return plane, turf
end

local function percent(value)
	return math.clamp(value or 0, 0, 1)
end

local function inputIsGamepad()
	return string.find(UIS:GetLastInputType().Name, "Gamepad", 1, true) ~= nil
end

function Interface.new(parent, config, send, camera, settings)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PleinAxe"
	gui.DisplayOrder = 20
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent

	local self = setmetatable({
		gui = gui,
		clubs = config.Clubs,
		formations = config.Formations,
		send = send,
		camera = camera,
		settings = settings,
		config = {
			home = 1,
			away = 2,
			difficulty = 2,
			duration = 4,
			formation = "4-3-3",
			tactic = "Balanced",
			homeKit = 1,
			awayKit = 1,
			width = 2,
			depth = 2,
			press = 2,
		},
		menuPage = "Match",
		touchPage = 1,
		phase = "Menu",
		dots = {},
		statRows = {},
		phaseSince = os.clock(),
		nextStart = 0,
	}, Interface)

	self:buildHud()
	self:buildMenu()
	self:buildOverlay()
	self:selectPage("Match")
	self:refreshConfig()
	UIS.LastInputTypeChanged:Connect(function()
		if inputIsGamepad() and not GuiService.SelectedObject then
			if self.menu.Visible then
				self:selectPage(self.menuPage)
			elseif self.overlay.Visible then
				GuiService.SelectedObject = self.overlayPrimary
			end
		end
	end)
	UIS.InputBegan:Connect(function(control, processed)
		if UIS:GetFocusedTextBox() then
			return
		end
		local key = control.KeyCode
		if not processed and key == Enum.KeyCode.Return and self.overlay.Visible then
			if self.phase == "Fulltime" then
				self:start()
			elseif self.phase == "Paused" then
				self.send("Resume")
			end
			return
		end
		if not self.menu.Visible then
			return
		end
		if key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonR1 then
			local current = table.find(pageOrder, self.menuPage) or 1
			local direction = key == Enum.KeyCode.ButtonL1 and -1 or 1
			self:selectPage(pageOrder[cycle(current, direction, #pageOrder)])
		elseif key == Enum.KeyCode.Return and not processed and self.menuPage == "Match" then
			self:start()
		end
	end)
	return self
end

function Interface:changeClub(field, other, step)
	local config = self.config
	local index = cycle(config[field], step, #self.clubs)
	if index == config[other] then
		index = cycle(index, step, #self.clubs)
	end
	config[field] = index
	self:refreshConfig()
end

function Interface:makeClubCard(parent, side, caption, y)
	local slot = frame(parent, side .. "Club", 24, y, 396, 85, raised)
	round(slot, 9)
	local swatch = frame(slot, "Maillot", 51, 15, 54, 54, gold)
	round(swatch, 9)
	local mark = frame(swatch, "Blason", 0, 0, 54, 38, ink, 1)
	local code = centered(swatch, "Code", "", 0, 35, 54, 17, 11, ice, true)
	local detail = label(slot, "Role", caption, 118, 11, 177, 19, 11, gray, true)
	local name = label(slot, "Nom", "", 118, 30, 235, 27, 21, ice, true)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local indexField = side == "Home" and "home" or "away"
	local otherField = side == "Home" and "away" or "home"
	local kitField = indexField .. "Kit"
	local kitButton
	kitButton = button(slot, "Tenue", "Tenue 01", 118, 58, 84, 23, false, function()
		self.config[kitField] = cycle(self.config[kitField], 1, 2)
		self:refreshConfig()
	end)
	kitButton.TextSize = 11
	button(slot, "Precedent", "‹", 9, 20, 34, 45, false, function()
		self:changeClub(indexField, otherField, -1)
	end)
	button(slot, "Suivant", "›", 352, 20, 34, 45, false, function()
		self:changeClub(indexField, otherField, 1)
	end)
	return {
		swatch = swatch,
		mark = mark,
		code = code,
		detail = detail,
		name = name,
		kitButton = kitButton,
		caption = caption,
	}
end

function Interface:buildMenu()
	local shade = fullFrame(self.gui, "Menu", ink, 0.05)
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.02),
		NumberSequenceKeypoint.new(0.39, 0.13),
		NumberSequenceKeypoint.new(0.69, 0.78),
		NumberSequenceKeypoint.new(1, 0.61),
	})
	gradient.Parent = shade
	self.menu = shade
	local base = frame(shade, "Ecran", 0, 0, menuSize.X, menuSize.Y, ink, 1)
	base.Position = UDim2.fromScale(0.5, 0.5)
	base.AnchorPoint = Vector2.new(0.5, 0.5)
	self.menuScale = Instance.new("UIScale")
	self.menuScale.Parent = base

	emblem(base, 22, 26, 42)
	label(base, "Plein", "PLEIN", 78, 20, 86, 51, 24, ice, true)
	label(base, "Axe", "AXE", 162, 20, 80, 51, 24, gold, true)
	frame(base, "Filet", 22, 88, 1116, 1, line, 0.2)
	self.tabs = {}
	local pages = {
		{ "Match", "Match rapide" },
		{ "Tactics", "Tactique" },
		{ "Settings", "Réglages" },
		{ "Controls", "Commandes" },
	}
	for index, descriptor in ipairs(pages) do
		local tab = button(
			base,
			descriptor[1],
			descriptor[2],
			528 + (index - 1) * 156,
			30,
			142,
			35,
			false,
			function()
				self:selectPage(descriptor[1])
			end
		)
		self.tabs[descriptor[1]] = tab
	end

	local content = frame(base, "Contenu", 22, 106, 1116, 503, ink, 1)
	local match = frame(content, "Match", 0, 0, 1116, 503, ink, 1)
	label(match, "Section", "COUP D’ENVOI", 0, 54, 367, 24, 14, gold, true)
	label(match, "Titre", "Match rapide", 0, 82, 631, 85, 65, ice, true)
	local subtitle = label(
		match,
		"Description",
		"Menez votre onze sur le terrain face à l’ordinateur.",
		3,
		173,
		434,
		64,
		21,
		gray
	)
	subtitle.TextWrapped = true
	local details = frame(match, "Informations", 3, 265, 348, 49, ink, 0.12)
	round(details, 7)
	border(details, line, 0.3)
	label(details, "Format", "11 CONTRE 11", 15, 0, 125, 49, 13, ice, true)
	frame(details, "Separation", 142, 13, 1, 23, line, 0.3)
	label(details, "Camera", "CAMÉRA TÉLÉVISÉE", 157, 0, 180, 49, 13, ice, true)
	button(match, "Training", "ENTRAÎNEMENT", 3, 346, 205, 43, false, function()
		self:start("Training")
	end)
	label(match, "TrainingInfo", "Jouez face à l’IA sans limite de temps.", 4, 394, 410, 23, 14, gray)

	local options = frame(match, "Configuration", 671, 21, 445, 436, panel, 0.02)
	round(options, 15)
	border(options, line, 0.35)
	frame(options, "Accent", 25, 30, 28, 3, gold)
	label(options, "Intitule", "Votre affiche", 65, 16, 345, 39, 23, ice, true)
	self.homeCard = self:makeClubCard(options, "Home", "VOTRE CLUB", 65)
	self.awayCard = self:makeClubCard(options, "Away", "ADVERSAIRE", 158)
	self.difficulty = choose(options, "Difficulte", "DIFFICULTÉ", 24, 260, 190, function(step)
		self.config.difficulty = cycle(self.config.difficulty, step, #difficultyNames)
		self:refreshConfig()
	end)
	self.duration = choose(options, "Duree", "DURÉE TOTALE", 230, 260, 190, function(step)
		local index = table.find(durations, self.config.duration) or 2
		self.config.duration = durations[cycle(index, step, #durations)]
		self:refreshConfig()
	end)
	self.play = button(options, "Jouer", "JOUER  ›", 24, 355, 396, 57, true, function()
		self:start()
	end)
	self.play.TextSize = 19
	self.startStatus = label(match, "Etat", "", 674, 461, 439, 32, 13, ice, true)

	local tactics = frame(content, "Tactics", 0, 0, 1116, 503, ink, 1)
	self:buildTactics(tactics)
	local settingsPanel = frame(content, "Settings", 0, 0, 1116, 503, ink, 1)
	self:buildSettings(settingsPanel)
	local controls = frame(content, "Controls", 0, 0, 1116, 503, ink, 1)
	self:buildControls(controls)
	self.pages = { Match = match, Tactics = tactics, Settings = settingsPanel, Controls = controls }
end

function Interface:buildTactics(parent)
	local box = frame(parent, "Plan", 0, 22, 1116, 432, panel, 0.05)
	round(box, 14)
	border(box, line, 0.4)
	label(box, "Title", "Plan de jeu", 32, 25, 457, 54, 38, ice, true)
	local formatLabel = choose(box, "Formation", "FORMATION", 35, 88, 306, function(step)
		local index = table.find(formationNames, self.config.formation) or 1
		self.config.formation = formationNames[cycle(index, step, #formationNames)]
		self:refreshConfig()
	end)
	self.formationLabel = formatLabel
	self.tacticLabel = choose(box, "Mentalite", "MENTALITÉ", 35, 156, 306, function(step)
		local index = table.find(tacticKeys, self.config.tactic) or 1
		self.config.tactic = tacticKeys[cycle(index, step, #tacticKeys)]
		self:refreshConfig()
	end)
	self.tacticDetail = label(box, "Instructions", "", 35, 225, 399, 58, 16, gray)
	self.tacticDetail.TextWrapped = true
	self.tacticModifiers = {}
	for index, spec in ipairs({ { "width", "LARGEUR" }, { "depth", "HAUTEUR" }, { "press", "PRESSING" } }) do
		local field = spec[1]
		local value = choose(box, field, spec[2], 35 + (index - 1) * 145, 309, 132, function(step)
			self.config[field] = cycle(self.config[field], step, 3)
			self:refreshConfig()
		end)
		self.tacticModifiers[field] = value
	end
	local field, turf = setupPlane(box, "TerrainTactique", 580, 346)
	field.Position = UDim2.fromOffset(502, 43)
	local midX = (580 - 18) / 2
	frame(turf, "Moitie", midX, 0, 1, 330, line, 0.2)
	local center = frame(turf, "Centre", midX - 36, 129, 72, 72, ink, 1)
	round(center, 40)
	border(center, line, 0.2)
	for _, spec in ipairs({ { 0, "SurfaceGauche" }, { 508, "SurfaceDroite" } }) do
		local area = frame(turf, spec[2], spec[1], 97, 54, 137, ink, 1)
		border(area, line, 0.2)
	end
	self.formationDots = {}
	for index = 1, 11 do
		local dot = button(turf, "Joueur" .. index, tostring(index), 0, 0, 26, 26, true, function()
			self.focusedSlot = index
			self:refreshRoster()
		end)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.TextSize = 12
		self.formationDots[index] = dot
	end
	self.rosterFocus = label(box, "Titulaire", "", 511, 389, 570, 28, 14, gray, true)
end

function Interface:buildSettings(parent)
	local box = frame(parent, "Panneau", 0, 22, 1116, 432, panel, 0.04)
	round(box, 14)
	border(box, line, 0.4)
	label(box, "T", "Réglages", 32, 23, 420, 53, 38, ice, true)
	self.settingValues = {}
	local descriptions = {
		{ "view", "ANGLE DE CAMÉRA", cameraNames },
		{ "zoom", "RECUL DE CAMÉRA", { "Proche", "Standard", "Éloigné" } },
		{ "assist", "ASSISTANCE", { "Faible", "Standard", "Forte" } },
		{ "layout", "CLAVIER", { "Auto", "AZERTY", "QWERTY" } },
		{ "audio", "VOLUME DES SIGNAUX", { "Muet", "Réduit", "Standard" } },
		{ "quality", "DÉTAILS DU STADE", { "Réduits", "Complets" } },
		{ "mouseAim", "VISÉE À LA SOURIS", { "Désactivée", "Activée" } },
	}
	for index, entry in ipairs(descriptions) do
		local y = 104 + math.floor((index - 1) / 3) * 96
		local x = 35 + (index - 1) % 3 * 356
		local field, caption, values = entry[1], entry[2], entry[3]
		local function selectedIndex()
			local current = self.settings[field]
			if type(current) == "boolean" then
				return current and 2 or 1
			elseif type(current) == "string" then
				return table.find(values, current) or 1
			end
			return current or 1
		end
		local display = choose(box, field, caption, x, y, 326, function(delta)
			local nextIndex = cycle(selectedIndex(), delta, #values)
			local currentType = type(self.settings[field])
			if currentType == "boolean" then
				self.settings[field] = nextIndex == 2
			elseif currentType == "string" then
				self.settings[field] = values[nextIndex]
			else
				self.settings[field] = nextIndex
			end
			self:refreshSettings()
		end)
		self.settingValues[index] = { display, values, selectedIndex }
	end
end

function Interface:buildControls(parent)
	local box = frame(parent, "Panneau", 0, 22, 1116, 477, panel, 0.04)
	round(box, 14)
	border(box, line, 0.4)
	label(box, "T", "Commandes", 32, 20, 413, 53, 38, ice, true)
	local rows = {
		{ "Se déplacer", "ZQSD / WASD / flèches", "Stick gauche" },
		{ "Viser / changer de joueur", "Direction / Tab ou L", "Stick droit / RB" },
		{ "Courir / protéger", "Maj / Ctrl", "RT / LT" },
		{ "Passe / profondeur / centre", "E / R / F", "X / Y / A" },
		{ "Tir / placé / piqué", "Espace / X / C", "B / LB + B / LB + A" },
		{ "Tacle debout / glissé", "V / B", "A / B sans ballon ou L3 / R3" },
		{ "Appel / pressing", "G / H", "Croix bas / droite" },
		{ "Sortie gardien / feinte", "T / Y", "Croix haut / gauche" },
		{ "Pause", "P", "Affichage / Menu" },
	}
	label(box, "Clavier", "CLAVIER", 403, 78, 310, 25, 12, gold, true)
	label(box, "Manette", "MANETTE  ·  XBOX / PLAYSTATION", 746, 78, 330, 25, 12, gold, true)
	for index, row in ipairs(rows) do
		local y = 107 + (index - 1) * 34
		frame(box, "Line" .. index, 34, y, 1047, 1, line, 0.57)
		label(box, "Action" .. index, row[1], 39, y + 2, 355, 29, 16, ice, true)
		label(box, "PC" .. index, row[2], 403, y + 2, 330, 29, 16, gray)
		label(box, "Pad" .. index, row[3], 746, y + 2, 330, 29, 16, gray)
	end
	label(
		box,
		"Aide",
		"Maintenez le bouton pour doser. Souris : gauche tirer, droite passer. PlayStation : X/Y/A/B Xbox correspondent à Carré/Triangle/Croix/Rond.",
		39,
		426,
		1042,
		32,
		14,
		gray
	)
end

function Interface:refreshSettings()
	for _, descriptor in self.settingValues do
		descriptor[1].Text = descriptor[2][descriptor[3]()]
	end
	self.camera.view = self.settings.view
	self.camera.zoom = ({ 0.88, 1, 1.17 })[self.settings.zoom]
	local arena = self.camera.arena
	local detail = arena and arena:FindFirstChild("Spectators")
	if detail then
		for _, part in ipairs(detail:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = self.settings.quality == 1 and 1 or 0
			end
		end
		self.settingArena = detail
	end
end

function Interface:refreshRoster()
	local index = self.focusedSlot or 1
	local club = self.clubs[self.config.home]
	local slot = self.formations[self.config.formation][index]
	self.rosterFocus.Text = string.format("N°%02d  ·  %s  ·  %s", index, club.roster[index], slot.role)
	for id, dot in ipairs(self.formationDots) do
		dot.BackgroundColor3 = id == index and ice or gold
	end
end

function Interface:refreshConfig()
	for _, spec in ipairs({
		{ self.homeCard, self.config.home, self.config.homeKit },
		{ self.awayCard, self.config.away, self.config.awayKit },
	}) do
		local card = spec[1]
		local club = self.clubs[spec[2]]
		card.name.Text = club.name
		card.detail.Text = card.caption
		card.code.Text = club.code
		local primary, accent = kit(club, spec[3])
		card.swatch.BackgroundColor3 = primary
		local signature = club.code .. tostring(spec[3])
		if card.signature ~= signature then
			card.signature = signature
			card.mark:ClearAllChildren()
			local symbols = clubSymbols[club.code] or { { 12, 13, 30, 17, 0 } }
			for index, symbol in ipairs(symbols) do
				local tile = frame(card.mark, "Trait" .. index, symbol[1], symbol[2], symbol[3], symbol[4], accent)
				tile.Rotation = symbol[5]
				round(tile, symbol[6] and 14 or 1)
			end
			card.code.TextColor3 = primary.R + primary.G + primary.B > 1.65 and ink or ice
		end
		card.kitButton.Text = string.format("Tenue %02d", spec[3])
	end
	self.difficulty.Text = difficultyNames[self.config.difficulty]
	self.duration.Text = tostring(self.config.duration) .. " min"
	self.formationLabel.Text = self.config.formation
	local tacticIndex = table.find(tacticKeys, self.config.tactic) or 1
	self.tacticLabel.Text = tacticNames[tacticIndex]
	self.tacticDetail.Text = ({
		"Le bloc conserve des distances régulières entre les lignes et soutient le porteur.",
		"Le bloc monte et multiplie les appels vers la surface adverse.",
		"Le bloc se replie pour fermer l’axe devant sa surface.",
	})[tacticIndex]
	local modifiers = {
		width = { "Serrée", "Standard", "Large" },
		depth = { "Bas", "Moyen", "Haut" },
		press = { "Doux", "Moyen", "Fort" },
	}
	for field, values in modifiers do
		self.tacticModifiers[field].Text = values[self.config[field]]
	end
	for index, slot in ipairs(self.formations[self.config.formation]) do
		local shift = index == 1 and 0 or (tacticIndex == 2 and 0.045 or tacticIndex == 3 and -0.045 or 0)
		shift += index == 1 and 0 or (self.config.depth - 2) * 0.028
		local x = 0.59 + slot.x / 195 + shift
		local z = 0.5 + slot.z * (1 + (self.config.width - 2) * 0.13) / 136
		self.formationDots[index].Position = UDim2.fromScale(x, z)
	end
	self:refreshRoster()
	self:refreshSettings()
end

function Interface:selectPage(page)
	self.menuPage = page
	for key, layer in self.pages do
		layer.Visible = key == page
		local tab = self.tabs[key]
		tab.TextColor3 = key == page and ink or ice
		tab.BackgroundColor3 = key == page and gold or raised
	end
	if inputIsGamepad() and self.menu.Visible then
		GuiService.SelectedObject = page == "Match" and self.play or self.tabs[page]
	end
end

function Interface:start(mode)
	if os.clock() < self.nextStart then
		return
	end
	self.nextStart = os.clock() + 1.5
	self.startStatus.Text = "Préparation du match…"
	local config = table.clone(self.config)
	config.mode = mode or "Match"
	self.send("Start", config)
end

function Interface:buildHud()
	local hud = fullFrame(self.gui, "Match", ink, 1)
	self.hud = hud
	local ticker = frame(hud, "Scoreboard", 0, 0, 360, 65, ink, 0.07)
	ticker.AnchorPoint = Vector2.new(0.5, 0)
	ticker.Position = UDim2.new(0.5, 0, 0, 19)
	round(ticker, 10)
	border(ticker, line, 0.35)
	self.homeBand = frame(ticker, "CouleurLocale", 13, 12, 4, 29, gold)
	self.awayBand = frame(ticker, "CouleurVisiteur", 343, 12, 4, 29, gold)
	round(self.homeBand, 2)
	round(self.awayBand, 2)
	self.homeCode = centered(ticker, "Local", "DOM", 24, 6, 76, 43, 19, ice, true)
	self.awayCode = centered(ticker, "Visiteur", "EXT", 260, 6, 76, 43, 19, ice, true)
	self.homePossession = frame(ticker, "PossessionLocale", 50, 47, 24, 3, gold)
	self.awayPossession = frame(ticker, "PossessionVisiteur", 286, 47, 24, 3, gold)
	round(self.homePossession, 2)
	round(self.awayPossession, 2)
	local scoreBox = frame(ticker, "Score", 105, 7, 150, 34, gold)
	round(scoreBox, 6)
	self.score = centered(scoreBox, "Chiffres", "0  —  0", 0, 0, 150, 34, 22, ink, true)
	self.clock = centered(ticker, "Chrono", "00:00", 105, 42, 150, 21, 14, ice, true)
	local pause = button(hud, "Pause", "PAUSE", 0, 0, 85, 35, false, function()
		self:togglePause()
	end)
	pause.Position = UDim2.new(1, -24, 0, 22)
	pause.AnchorPoint = Vector2.new(1, 0)
	self.pauseButton = pause

	local toast = frame(hud, "Annonce", 0, 0, 458, 52, ink, 0.13)
	toast.Position = UDim2.new(0.5, 0, 0, 99)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	round(toast, 8)
	border(toast, gold, 0.25)
	self.toast = toast
	self.toastScale = Instance.new("UIScale")
	self.toastScale.Parent = toast
	self.toastText = centered(toast, "Message", "", 12, 0, 434, 52, 18, ice, true)
	self.toastText.TextTruncate = Enum.TextTruncate.AtEnd

	local selected = frame(hud, "Selection", 0, 0, 238, 70, ink, 0.12)
	selected.Position = UDim2.new(0, 24, 1, -25)
	selected.AnchorPoint = Vector2.new(0, 1)
	round(selected, 10)
	border(selected, line, 0.41)
	self.selectedCard = selected
	local chip = frame(selected, "Dossard", 11, 12, 45, 45, gold)
	round(chip, 6)
	self.number = centered(chip, "Numero", "—", 0, 0, 45, 45, 20, ink, true)
	self.name = label(selected, "Nom", "", 68, 10, 159, 25, 16, ice, true)
	self.name.TextTruncate = Enum.TextTruncate.AtEnd
	self.energy = bar(selected, "Endurance", 68, 42, 159, 5, Color3.fromRGB(105, 219, 180))
	self.shot = bar(selected, "Puissance", 68, 52, 159, 5, gold)
	local power = frame(hud, "Puissance", 0, 0, 172, 34, ink, 0.15)
	power.Position = UDim2.new(0.5, 0, 1, -121)
	power.AnchorPoint = Vector2.new(0.5, 1)
	round(power, 5)
	border(power, line, 0.48)
	label(power, "Titre", "PUISSANCE", 9, 0, 87, 34, 11, ice, true)
	self.centerPower = bar(power, "Barre", 88, 14, 74, 6, gold)
	self.powerBox = power

	local radar, turf = setupPlane(hud, "Radar", 181, 102)
	radar.BackgroundTransparency = 0.14
	radar.Position = UDim2.new(0.5, 0, 1, -14)
	radar.AnchorPoint = Vector2.new(0.5, 1)
	self.radar = radar
	frame(turf, "Moitie", 81, 0, 1, 86, line, 0.11)
	local circle = frame(turf, "Centre", 71, 33, 22, 22, ink, 1)
	round(circle, 11)
	border(circle, line, 0.1)
	for _, spec in ipairs({ { 0, "SurfaceGauche" }, { 144, "SurfaceDroite" } }) do
		local area = frame(turf, spec[2], spec[1], 23, 19, 40, ink, 1)
		border(area, line, 0.1)
	end
	for _, side in ipairs({ "H", "A" }) do
		for slot = 1, 11 do
			local id = string.format("%s%02d", side, slot)
			local dot = frame(turf, id, 0, 0, 5, 5, ice)
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Visible = false
			round(dot, 6)
			border(dot, ink, 0.2)
			self.dots[id] = dot
		end
	end
	self.ballDot = frame(turf, "Ballon", 0, 0, 5, 5, white)
	self.ballDot.AnchorPoint = Vector2.new(0.5, 0.5)
	self.ballDot.ZIndex = 5
	round(self.ballDot, 5)
	border(self.ballDot, ink, 0.06)
end

function Interface:buildOverlay()
	local overlay = fullFrame(self.gui, "Interruption", ink, 0.38)
	self.overlay = overlay
	overlay.Visible = false
	local box = frame(overlay, "Carte", 0, 0, 540, 514, panel, 0.015)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	round(box, 16)
	border(box, line, 0.25)
	self.overlayScale = Instance.new("UIScale")
	self.overlayScale.Parent = box
	self.overlayTitle = centered(box, "Intitule", "", 21, 21, 498, 48, 34, ice, true)
	self.overlayScore = centered(box, "Resultat", "", 18, 83, 504, 64, 34, gold, true)
	frame(box, "Filet", 29, 158, 482, 1, line, 0.3)
	for index, key in ipairs(statKeys) do
		local y = 172 + (index - 1) * 30
		local a = centered(box, key .. "Domicile", "—", 34, y, 85, 26, 15, ice, true)
		local b = centered(box, key .. "Exterieur", "—", 421, y, 85, 26, 15, ice, true)
		centered(box, key .. "Label", statNames[index], 120, y, 300, 26, 15, gray)
		self.statRows[key] = { a, b }
	end
	self.overlayTactics = button(box, "Mentalite", "", 29, 337, 231, 43, false, function()
		local index = table.find(tacticKeys, self.config.tactic) or 1
		self.config.tactic = tacticKeys[cycle(index, 1, #tacticKeys)]
		self:refreshConfig()
		self:applyTactics()
		self:refreshOverlayControls()
	end)
	self.overlayCamera = button(box, "Camera", "", 278, 337, 232, 43, false, function()
		self.settings.view = cycle(self.settings.view, 1, #cameraNames)
		self:refreshSettings()
		self:refreshOverlayControls()
	end)
	self.overlayPrimary = button(box, "Continuer", "REPRENDRE", 29, 409, 481, 49, true, function()
		if self.phase == "Fulltime" then
			self:start()
		else
			self.send("Resume")
		end
	end)
	self.overlayBack = button(box, "Retour", "Retour au menu", 154, 467, 232, 32, false, function()
		self.send("Menu")
	end)
	self:refreshOverlayControls()
end

function Interface:applyTactics()
	self.send("Tactics", {
		formation = self.config.formation,
		tactic = self.config.tactic,
		width = self.config.width,
		depth = self.config.depth,
		press = self.config.press,
	})
end

function Interface:refreshOverlayControls()
	local index = table.find(tacticKeys, self.config.tactic) or 1
	self.overlayTactics.Text = "Mentalité  ·  " .. tacticNames[index]
	self.overlayCamera.Text = "Caméra  ·  " .. cameraNames[self.settings.view]
end

function Interface:togglePause()
	if self.phase == "Paused" then
		self.send("Resume")
	elseif not table.find({ "Menu", "Fulltime" }, self.phase) then
		self.send("Pause")
	end
end

function Interface:bindTouch(input)
	if not UIS.TouchEnabled then
		return
	end
	local touch = fullFrame(self.hud, "Tactile", ink, 1)
	touch.ZIndex = 6
	self.touch = touch
	local pad = frame(touch, "Actions", 0, 0, 249, 156, ink, 1)
	pad.Position = UDim2.new(1, -18, 1, -24)
	pad.AnchorPoint = Vector2.new(1, 1)
	local entries = {
		{
			{ "Passe", "pass" },
			{ "Tir", "shoot" },
			{ "Changer", "switch" },
			{ "Profond.", "through" },
			{ "Centre", "cross" },
			{ "Tacle", "tackle" },
		},
		{
			{ "Placé", "finesse" },
			{ "Piqué", "lob" },
			{ "Glissé", "slide" },
			{ "Pressing", "press" },
			{ "Gardien", "keeper" },
			{ "Feinte", "feint" },
		},
		{ { "Appel", "call" }, { "Protéger", "protect" } },
	}
	local buttons = {}
	local switchPage
	local touches = {}
	local function update()
		for index, obj in ipairs(buttons) do
			local spec = entries[self.touchPage][index]
			obj.Visible = spec ~= nil
			obj.Text = spec and spec[1] or ""
		end
		switchPage.Text = string.format("Actions %d/%d", self.touchPage, #entries)
	end
	for index = 1, 6 do
		local obj = button(
			pad,
			"Action" .. index,
			"",
			(index - 1) % 3 * 82,
			math.floor((index - 1) / 3) * 51,
			76,
			46,
			index == 2,
			function() end
		)
		obj.BackgroundTransparency = 0.14
		obj.Selectable = false
		obj.TextSize = 12
		obj.InputBegan:Connect(function(gesture)
			if gesture.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local spec = entries[self.touchPage][index]
			if not spec then
				return
			end
			local name = spec[2]
			touches[gesture] = name
			if name == "sprint" then
				input.touchSprint = true
			elseif name == "protect" then
				input.touchProtect = true
			else
				input:begin(name, gesture)
			end
		end)
		buttons[index] = obj
	end
	switchPage = button(pad, "Page", "", 0, 106, 158, 35, false, function()
		self.touchPage = cycle(self.touchPage, 1, #entries)
		update()
	end)
	switchPage.Selectable = false
	switchPage.TextSize = 12
	local sprint = button(pad, "Sprint", "Sprint", 164, 106, 76, 35, false, function() end)
	sprint.Selectable = false
	sprint.TextSize = 12
	sprint.InputBegan:Connect(function(gesture)
		if gesture.UserInputType == Enum.UserInputType.Touch then
			touches[gesture] = "sprint"
			input.touchSprint = true
		end
	end)

	local thumb = frame(touch, "Joystick", 0, 0, 112, 112, ink, 0.46)
	thumb.Position = UDim2.new(0, 33, 1, -87)
	thumb.AnchorPoint = Vector2.new(0, 1)
	thumb.Active = true
	round(thumb, 56)
	border(thumb, ice, 0.49)
	local knob = frame(thumb, "Poignee", 0, 0, 48, 48, ice, 0.52)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	round(knob, 24)
	local thumbInput = nil
	local function drag(gesture)
		local center = thumb.AbsolutePosition + thumb.AbsoluteSize / 2
		local delta = Vector2.new(gesture.Position.X, gesture.Position.Y) - center
		local movement = delta / (thumb.AbsoluteSize.X * 0.39)
		if movement.Magnitude > 1 then
			movement = movement.Unit
		end
		input.touchStick = Vector2.new(movement.X, -movement.Y)
		knob.Position = UDim2.new(0.5, movement.X * 39, 0.5, movement.Y * 39)
	end
	thumb.InputBegan:Connect(function(gesture)
		if gesture.UserInputType == Enum.UserInputType.Touch and not thumbInput then
			thumbInput = gesture
			drag(gesture)
		end
	end)
	UIS.TouchMoved:Connect(function(gesture)
		if gesture == thumbInput then
			drag(gesture)
		end
	end)
	UIS.TouchEnded:Connect(function(gesture)
		if gesture == thumbInput then
			thumbInput = nil
			input.touchStick = Vector2.zero
			knob.Position = UDim2.fromScale(0.5, 0.5)
		end
		local name = touches[gesture]
		touches[gesture] = nil
		if name == "sprint" then
			input.touchSprint = false
		elseif name == "protect" then
			input.touchProtect = false
		elseif name then
			input:finish(gesture)
		end
	end)
	update()
end

function Interface:updateState(state)
	local phase = state.phase
	local changed = self.phase ~= phase
	if changed then
		self.phaseSince = os.clock()
	end
	self.phase = phase
	self.menu.Visible = phase == "Menu"
	self.hud.Visible = phase ~= "Menu"
	local paused = phase == "Paused"
	local fulltime = phase == "Fulltime"
	self.overlay.Visible = paused or fulltime
	self.pauseButton.Visible = not self.overlay.Visible
	if self.menu.Visible then
		if changed then
			self.startStatus.Text = ""
			self:selectPage("Match")
		elseif state.message and state.message ~= "" then
			self.startStatus.Text = state.message
		end
		return
	end

	local home = self.clubs[state.home or self.config.home]
	local away = self.clubs[state.away or self.config.away]
	local homeColor = kit(home, state.homeKit or self.config.homeKit)
	local awayColor = kit(away, state.awayKit or self.config.awayKit)
	self.homeBand.BackgroundColor3 = homeColor
	self.awayBand.BackgroundColor3 = awayColor
	self.homeCode.Text = home.code
	self.awayCode.Text = away.code
	self.homePossession.Visible = state.possession == "H"
	self.awayPossession.Visible = state.possession == "A"
	local score = state.score or { 0, 0 }
	self.score.Text = string.format("%d  —  %d", score[1], score[2])
	local clock = math.max(0, math.floor(state.clock or 0))
	self.clock.Text = state.mode == "Training" and "ENTRAÎNEMENT"
		or string.format("%02d:%02d  ·  %dP", clock // 60, clock % 60, state.half or 1)
	self.number.Text = state.selectedNumber and tostring(state.selectedNumber) or "—"
	self.name.Text = state.selectedName or ""
	self.energy.Size = UDim2.fromScale(percent(state.stamina), 1)
	local messages = {
		Kickoff = "Coup d’envoi",
		Goal = "But !",
		Halftime = "Mi-temps",
		Restart = "Remise en jeu",
	}
	local banner = state.message and state.message ~= "" and state.message or messages[phase]
	self.toast.Visible = banner ~= nil and not self.overlay.Visible
	if self.toast.Visible and banner ~= self.toastText.Text then
		if self.toastTween then
			self.toastTween:Cancel()
		end
		self.toastScale.Scale = 0.93
		self.toastTween =
			TweenService:Create(self.toastScale, TweenInfo.new(0.19, Enum.EasingStyle.Quad), { Scale = 1 })
		self.toastTween:Play()
	end
	self.toastText.Text = banner or ""
	self.activeState = state
	self.radarHome = homeColor:Lerp(ice, 0.18)
	self.radarAway = awayColor:Lerp(ice, 0.28)
	if self.overlay.Visible then
		self.overlayTitle.Text = fulltime and "Fin du match" or "Pause"
		self.overlayScore.Text = string.format("%s   %d  —  %d   %s", home.code, score[1], score[2], away.code)
		self.overlayPrimary.Text = fulltime and "REJOUER" or "REPRENDRE"
		self.overlayTactics.Visible = paused
		self.overlayCamera.Visible = paused
		self:refreshOverlayControls()
		for _, stat in ipairs(statKeys) do
			local numbers = state.stats and state.stats[stat]
			for index, value in ipairs(self.statRows[stat]) do
				local suffix = stat == "possession" and " %" or ""
				value.Text = numbers and tostring(numbers[index]) .. suffix or "—"
			end
		end
	end
	if changed and inputIsGamepad() then
		GuiService.SelectedObject = self.overlay.Visible and self.overlayPrimary or nil
	end
end

function Interface:updateFrame(power)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local resolution = camera.ViewportSize
	if resolution ~= self.resolution then
		self.resolution = resolution
		self.menuScale.Scale =
			math.max(0.18, math.min((resolution.X - 30) / menuSize.X, (resolution.Y - 38) / menuSize.Y, 1.24))
		self.overlayScale.Scale =
			math.max(0.25, math.min((resolution.X - 20) / 540, (resolution.Y - 31) / 514, 1.1))
	end
	local arena = self.camera.arena
	local detail = arena and arena:FindFirstChild("Spectators")
	if detail and detail ~= self.settingArena then
		self:refreshSettings()
	end
	if not self.hud.Visible then
		if self.startStatus.Text == "Préparation du match…" and os.clock() > self.nextStart + 1 then
			self.startStatus.Text = "Le serveur attend une nouvelle demande."
		end
		return
	end
	local touch = self.touch and not inputIsGamepad() and not self.overlay.Visible
	if self.touch then
		self.touch.Visible = touch
		self.radar.BackgroundTransparency = touch and 0.38 or 0.14
		self.selectedCard.Position = UDim2.new(0, 20, 1, touch and -11 or -25)
	end
	self.powerBox.Visible = power > 0 and not self.overlay.Visible
	self.shot.Size = UDim2.fromScale(percent(power), 1)
	self.centerPower.Size = UDim2.fromScale(percent(power), 1)
	if not self.activeState then
		return
	end
	local time = os.clock()
	if self.radarUpdated and time - self.radarUpdated < 0.042 then
		return
	end
	self.radarUpdated = time
	for id, dot in self.dots do
		local model = self.camera:getModel(id)
		local root = model and model.PrimaryPart
		dot.Visible = root ~= nil
		if root then
			local position = root.Position
			dot.Position =
				UDim2.fromScale(math.clamp(0.5 + position.X / 210, 0, 1), math.clamp(0.5 + position.Z / 136, 0, 1))
			local isSelected = self.activeState.selected == id
			dot.Size = UDim2.fromOffset(isSelected and 8 or 5, isSelected and 8 or 5)
			dot.ZIndex = isSelected and 4 or 1
			dot.BackgroundColor3 = isSelected and gold
				or (string.sub(id, 1, 1) == "H" and self.radarHome or self.radarAway)
		end
	end
	local ball = self.camera:getBall()
	self.ballDot.Visible = ball ~= nil
	if ball then
		local position = ball.Position
		self.ballDot.Position =
			UDim2.fromScale(math.clamp(0.5 + position.X / 210, 0, 1), math.clamp(0.5 + position.Z / 136, 0, 1))
	end
end

return Interface
