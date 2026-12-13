local Shared = game.ReplicatedStorage.PleinAxe
local Controls = require(Shared.Controls)
local Preferences = require(Shared.Preferences)
local Diagram = require(script.Parent.ControlDiagram)
local Glyphs = require(script.Parent.ControlGlyphs)
local Nav = require(script.Parent.MenuNavigation)
local Interaction = require(script.Parent.MenuInteraction)
local Icons = require(script.Parent.MenuIcons)
local P = require(script.Parent.MenuPalette)
local Gui = game:GetService("GuiService")
local Tween = game:GetService("TweenService")
local Lab = {}
Lab.__index = Lab
Lab.devices = { "keyboard", "Xbox", "PlayStation", "touch" }
local deviceTitle =
	{ keyboard = "Clavier + souris", Xbox = "Xbox", PlayStation = "PlayStation", touch = "Tactile" }
local sourceTitle = { keyboard = "Clavier", gamepad = "Manette", mouse = "Souris", touch = "Tactile" }
local info = {
	shoot = { "Tir", "Maintiens pour doser la puissance. Relâche en visant le but." },
	pass = {
		"Passe au sol",
		"Vise un partenaire. Une pression brève joue court. Maintiens pour allonger la passe.",
	},
	through = { "Profondeur", "Vise l’espace devant un partenaire qui démarre. Dose la passe dans sa course." },
	cross = { "Centre", "Vise la zone de réception dans la surface. Maintiens pour lever et allonger le centre." },
	call = { "Appel de balle", "Déclenche un appel. En carrière, demande le ballon à ton partenaire." },
	switch = { "Changement", "Passe au coéquipier indiqué par le losange au-dessus de sa tête." },
	slide = { "Tacle glissé" },
	tackle = { "Tacle debout" },
	intercept = { "Interception" },
	press = { "Pressing" },
	keeper = { "Sortie gardien" },
	modifier = { "Tir placé", "Maintiens cette touche avant de frapper pour enrouler le ballon." },
	moveStick = { "Déplacement" },
	aimStick = { "Visée" },
	protect = { "Dribble serré" },
	feint = { "Feinte" },
	sole = { "Semelle" },
	skillModifier = { "Gestes au stick" },
	clear = { "Dégagement" },
}
local gestures = {
	shoot = "Glisse vers le haut pour piquer ou vers le bas pour placer le tir.",
	cross = "Glisse vers le bas pour dégager.",
	through = "Glisse vers le haut pour appeler le ballon.",
	sprint = "Glisse de côté pour feinter ou vers le bas pour protéger.",
	press = "Glisse vers le haut pour faire sortir le gardien.",
}
local options = {
	{ "assist", "Passes", { "Faible", "Standard", "Forte" } },
	{ "shotAssist", "Tirs", { "Faible", "Standard", "Forte" } },
	{ "sensitivity", "Sensibilité", { "Très douce", "Douce", "Normale", "Vive", "Très vive" } },
	{ "pcMode", "Visée", { "Hybride", "Souris", "Clavier" }, "keyboard" },
	{ "layout", "Clavier", { "Auto", "AZERTY", "QWERTY" }, "keyboard" },
	{ "moveDeadzone", "Zone • course", Controls.zones, "gamepad" },
	{ "aimDeadzone", "Zone • visée", Controls.zones, "gamepad" },
	{ "glyphFamily", "Symboles", { "Auto", "Xbox", "PlayStation" }, "gamepad" },
	{ "touchSize", "Taille", { "Petite", "Standard", "Grande" }, "touch" },
	{ "touchPosition", "Position", { "Basse", "Standard", "Haute", "Centrée", "Écartée" }, "touch" },
	{ "touchOpacity", "Opacité", { "36 %", "56 %", "78 %" }, "touch" },
}
local function place(o, x, y, w, h)
	o.Position = UDim2.fromOffset(x, y)
	o.Size = UDim2.fromOffset(w, h)
end
local function new(kind, parent, name, x, y, w, h)
	local o = Instance.new(kind)
	o.Name = name
	o.BackgroundTransparency = 1
	o.BorderSizePixel = 0
	place(o, x, y, w, h)
	o.Parent = parent
	return o
end
local function label(parent, name, value, x, y, w, h, sz, hue, font)
	local t = new("TextLabel", parent, name, x, y, w, h)
	t.Text, t.TextSize, t.TextColor3, t.FontFace = value, sz, hue, font or P.label
	t.TextXAlignment = Enum.TextXAlignment.Left
	return t
end
local function rule(parent, x, y, w, h, hue)
	local o = new("Frame", parent, "Filet", x, y, w, h)
	o.BackgroundColor3, o.BackgroundTransparency = hue or P.rule, if hue then 0 else 0.6
	return o
end
local function highlight(b, selected)
	b:SetAttribute("Actif", selected)
	b.TextColor3 = if selected then P.pine else P.paper
	b.BackgroundColor3 = if selected then P.signal else P.slate
	b.BackgroundTransparency = if selected then 0 else 0.25
end
local function control(parent, name, value, x, y, w, h, run, r, key)
	local b = new("TextButton", parent, name, x, y, w, h)
	b.AutoButtonColor = false
	if key then
		b:SetAttribute("PleinAxeFeedback", true)
	end
	b.Text, b.TextSize, b.FontFace = value, 17, P.label
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 7)
	c.Parent = b
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color, edge.Thickness, edge.Transparency = P.signal, 1, 1
	edge.Parent = b
	Nav.bind(b, run)
	if not key then
		highlight(b, false)
		local current
		Interaction.observe(b, function(hover, focus)
			if current then
				current:Cancel()
			end
			edge.Color = if b:GetAttribute("Actif") then P.paper else P.signal
			edge.Thickness = if focus then 2 else 1
			current = Tween:Create(
				edge,
				TweenInfo.new(if Gui.ReducedMotionEnabled then 0 else 0.11),
				{ Transparency = if hover or focus then 0 else 1 }
			)
			current:Play()
		end)
	end
	return b
end
local function group(name)
	return if name == "Xbox" or name == "PlayStation" then "gamepad" else name
end
local function row(device, id)
	for _, a in Controls.actions(device) do
		if a.id == id then
			return a
		end
	end
	return nil
end
function Lab:meaning(action)
	if not action then
		return "Libre", "Choisis une action avec les flèches puis attribue-lui cette touche."
	end
	local device = group(self.device)
	local id = action
	if self.defence then
		local pair = if device == "gamepad"
			then Controls.padDefence
			elseif device == "keyboard" then Controls.pcDefence
			else {}
		id = pair[action] or action
		if action == "modifier" and Controls.usesChord(self.settings, device, "press") then
			id = "press"
		end
		if id == "protect" then
			return "Contenir", "Reste face au porteur et accompagne sa course pour fermer l’angle."
		end
		if id == "aimStick" then
			return "Changement", "Donne une impulsion vers le partenaire à sélectionner, puis relâche le stick."
		end
	end
	local data = row(if device == "touch" then "gamepad" else device, id) or row("keyboard", id)
	local short = info[id]
	local title = short and short[1] or data.label
	local help = short and short[2] or data.description
	if device == "touch" then
		if id == "moveStick" then
			help = "Fais glisser le joystick. Plus tu éloignes le pouce du centre, plus ton joueur accélère."
		end
		if id == "sprint" then
			help = "Maintiens pour accélérer."
		end
		if self.defence and id == "sprint" then
			help ..= " Glisse vers le bas pour contenir."
		elseif gestures[id] then
			help ..= " " .. gestures[id]
		end
	elseif id == "aimStick" then
		help = "Oriente le stick pour viser une passe ou une frappe. Donne une impulsion pour un geste technique."
	elseif id == "switch" and device == "gamepad" and not self.defence then
		help =
			"Sans ballon, sélectionne le prochain joueur. En attaque, maintiens avant la frappe pour piquer le tir."
	end
	return title, help
end
function Lab:notice(message)
	self.message.Text = message
		or (
			if self.device == "touch"
				then "Touche une commande pour la déplacer."
				else "Appuie sur une touche pour la repérer, ou sélectionne-la pour la modifier."
		)
end
function Lab:transition()
	if self.motion then
		self.motion:Cancel()
	end
	if Gui.ReducedMotionEnabled then
		return
	end
	local target = self.resting or self.deck.Position
	self.deck.Position = target + UDim2.fromOffset(8, 0)
	self.motion = Tween:Create(
		self.deck,
		TweenInfo.new(0.145, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = target }
	)
	self.motion:Play()
end
function Lab:detail()
	local s, device = self.settings, self.source
	local touch = device == "touch"
	local title, help = self:meaning(self.action)
	local first, second, tag
	if touch then
		first = self.code
		tag = if first == "0" then "Joystick" else "Bouton " .. first
	else
		local family = table.clone(s)
		if device == "gamepad" then
			family.glyphFamily = self.device
		end
		first, second = Controls.glyphs(s, device, self.action)
		tag = Glyphs.label(family, device, self.action, true)
		if self.code and self.code ~= first then
			first, second = self.code, nil
			tag = Controls.codeLabel(device, first)
			if device == "gamepad" then
				tag = tag:split(" / ")[if self.device == "PlayStation" then 2 else 1] or tag
			end
		end
		if not first then
			tag = "Non assigné"
		end
		if device == "mouse" and s.pcMode == 3 then
			help =
				"Souris désactivée en match. Passe en visée hybride ou souris dans Réglages pour utiliser ce bouton."
		end
	end
	if self.free and self.action then
		first, second, tag = self.free, nil, Controls.codeLabel(device, self.free)
	end
	self.diagram:select(first, second)
	self.name.Text = title
	self.binding.Text = sourceTitle[device] .. "  /  " .. tag
	self.binding.TextSize = if #self.binding.Text > 20 then 15 else 17
	self.description.Text = help
	local alternate = if self.defence then "En attaque" else "En défense"
	local old = self.defence
	self.defence = not old
	local other = self:meaning(self.action)
	if touch and first ~= "0" then
		local opposite = require(script.Parent.TouchActions).resolve(
			{ phase = "Playing", ownerId = if old then "H08" else "A03", possession = if old then "H" else "A" },
			0
		)
		other = self:meaning(opposite[tonumber(first)])
	end
	self.defence = old
	self.context.Text = if self.swap
		then "Choisis le second bouton sur le terrain."
		elseif title ~= other then alternate .. "   ·   " .. other
		else ""
	self.edit.Text = if self.swap
		then "Annuler l’échange"
		elseif touch then (if first == "0" then "Régler le joystick" else "Échanger la position")
		elseif not self.action then "Choisir une action"
		elseif self.free then "Attribuer ici"
		else "Réattribuer"
	self.changeSource.Visible = group(self.device) == "keyboard"
	self.changeSource.Text = if device == "mouse" then "Clavier" else "Souris"
	self.edit.Size = UDim2.fromOffset(if self.changeSource.Visible then 197 else 304, 49)
end
function Lab:cycle(direction)
	if self.source == "touch" then
		self.swap = nil
		self:pick(tostring((tonumber(self.code) + direction) % 6))
		return
	end
	local list = Controls.actions(self.source)
	local i = table.find(list, row(self.source, self.action)) or (if direction < 0 then 1 else 0)
	repeat
		i = (i - 1 + direction) % #list + 1
	until list[i].editable
	self.action, self.code = list[i].id, nil
	self:notice(
		if self.free then "Utilise les flèches pour choisir l’action, puis confirme son attribution." else nil
	)
	self:detail()
end
function Lab:pick(code)
	local tile = self.diagram.keys[code]
	if self.swap and self.source == "touch" then
		if code == "0" then
			self:notice("Le joystick reste à gauche. Choisis un bouton à droite.")
			return
		end
		local order = self.settings.touchOrder:split("")
		local a, b = tonumber(self.swap), tonumber(code)
		order[a], order[b] = order[b], order[a]
		self.swap = nil
		self.settings.touchOrder = table.concat(order)
		self:save(if a == b then "Échange annulé." else "Positions échangées en attaque et en défense.")
		return
	end
	self.source, self.action, self.code = tile.device, tile.action, code
	self.free = if not self.action then code else nil
	self.options = false
	self:notice()
	self:panel()
	self:detail()
end
function Lab:save(message)
	local ui = self.ui
	ui.matchHud.coachMode = nil
	if ui.touch and (self.device == "touch" or message) then
		ui.resolution = nil
	end
	ui:refreshSettings()
	ui:refreshAcademyGuide()
	ui.savePreferences({ settings = self.settings })
	self:notice(message or "Préférences mises à jour.")
	self:refresh()
end
function Lab:panel()
	self.sheet.Visible = self.options
	self.card.Visible = not self.options
	highlight(self.optionsTab, self.options)
	self.optionsTab.Text = if self.options then "Commandes" else "Réglages"
	self.reset.Text = if self.confirm then "Confirmer ?" else "Par défaut"
	self.ui:queueMenuNavigation()
end
function Lab:refresh()
	if not self.device then
		return
	end
	local category = group(self.device)
	for k, b in self.tabs do
		highlight(b, k == self.device)
	end
	highlight(self.attack, not self.defence)
	highlight(self.defend, self.defence)
	self.diagram:show(self.device, self.defence)
	if category == "touch" then
		self.action = self.diagram.keys[self.code].action
	end
	self.subtitle.Text = if self.device == "keyboard"
		then Controls.layout(self.settings)
			.. "    /    "
			.. ({ "Hybride", "Souris", "Clavier seul" })[self.settings.pcMode]
		elseif self.device == "touch" then "Aperçu du terrain"
		else (if self.device == "Xbox" then "LB / RB" else "L1 / R1") .. "    ·    Périphériques"
	local n = 0
	for i, desc in options do
		local o = self.rows[i]
		o.Visible = not desc[4] or desc[4] == category
		if o.Visible then
			local current = self.settings[desc[1]]
			local index = if type(current) == "string" then table.find(desc[3], current) else current
			o.Value.Text = tostring(desc[3][index]) .. (if desc[3] == Controls.zones then " %" else "")
			o.Position = UDim2.fromOffset(0, 39 + n * 50)
			n += 1
		end
	end
	self:panel()
	self:detail()
end
function Lab:open(device)
	self.device, self.source = device, group(device)
	self.options, self.swap, self.confirm = false, nil, false
	self.free = nil
	self.code = if device == "touch" then "1" else nil
	self.action = "pass"
	self:notice()
	self:refresh()
end

function Lab:layout(vertical)
	local w, h = if vertical then 756 else 1116, if vertical then 1224 else 596
	if self.motion then
		self.motion:Cancel()
	end
	self.vertical = vertical
	self.box.Parent.Size = UDim2.fromOffset(w, h)
	self.box.Size = self.box.Parent.Size
	self.accent.Size = UDim2.fromOffset(w - 56, 1)
	self.accent.Position = UDim2.fromOffset(28, if vertical then 147 else 83)
	place(self.box.Tutoriel, w - 313, 19, 154, 47)
	place(self.box.Retour, w - 149, 19, 121, 47)
	local start = if vertical then 28 else 269
	for i, k in Lab.devices do
		local size = (if vertical then 149 else 102) + (if i == 1 then 53 elseif i == 3 then 26 else 0)
		place(self.tabs[k], start, if vertical then 83 else 19, size, 47)
		start += size + 8
	end
	local offset = if vertical then 64 else 0
	self.modes.Position = UDim2.fromOffset(28, 100 + offset)
	self.figure.Position = UDim2.fromOffset(28, 158 + offset)
	self.deck.Position = if vertical then UDim2.fromOffset(277, 611) else UDim2.fromOffset(774, 105)
	self.resting = self.deck.Position
	self.deckScale.Scale = if vertical then 1.48 else 1
	if vertical then
		place(self.optionsTab, 28, 611, 218, 68)
		place(self.reset, 28, 692, 218, 68)
		place(self.mobileHeading, 28, 802, 223, 45)
		place(self.mobileHelp, 28, 858, 219, 272)
	else
		place(self.optionsTab, 774, 465, 163, 49)
		place(self.reset, 946, 465, 132, 49)
	end
	for _, b in { self.optionsTab, self.reset, self.attack, self.defend, self.box.Tutoriel, self.box.Retour } do
		b.TextSize = if vertical then 21 else 18
	end
	for _, tab in self.tabs do
		tab.TextSize = if vertical then 21 else 18
	end
	self.message.TextSize = if vertical then 20 else 17
	self.verticalLine.Visible = not vertical
	place(self.bottom, 28, h - 68, w - 56, 1)
	place(self.message, 29, h - 61, w - 58, 51)
	self.message.TextWrapped = true
	self.mobileHeading.Visible = vertical
	self.mobileHelp.Visible = vertical
	self.ui.controlCapture.Dialogue.Position = UDim2.fromOffset((w - 570) / 2, (h - 168) / 2)
	return w, h
end

function Lab.new(ui, box)
	local self = setmetatable(
		{ ui = ui, box = box, tabs = {}, settings = ui.settings, rows = {}, defence = false, options = false },
		Lab
	)
	local function button(parent, name, value, x, y, w, h, fn)
		return control(parent, name, value, x, y, w, h, function()
			if ui.menuPage ~= "Controls" or ui.controlCapture.Visible then
				return
			end
			if name ~= "Reset" then
				self.confirm = false
				self.reset.Text = "Par défaut"
			end
			fn()
		end)
	end
	box.BackgroundColor3 = P.pine
	box.BackgroundTransparency = 0.018
	rule(box, 28, 25, 5, 34, P.signal)
	label(box, "T", "Commandes", 46, 15, 222, 53, 30, P.paper, P.headline)
	for i, k in Lab.devices do
		self.tabs[k] = button(box, k, deviceTitle[k], 268 + (i - 1) * 116, 18, 112, 46, function()
			ui:openControlDevice(k, true)
		end)
	end
	local tutorial = button(box, "Tutoriel", "Tutoriel", 0, 0, 158, 46, function()
		ui:start("Tutorial", require(Shared.AcademyCatalog).TutorialId)
	end)
	highlight(tutorial, true)
	Icons.edge(tutorial, "Play", 18, P.pine)
	local back = button(box, "Retour", "Retour", 0, 0, 119, 46, function()
		ui:selectPage("Settings", "content", "back")
	end)
	Icons.edge(back, "ArrowLeft", 17, P.muted, true)
	self.accent = rule(box, 28, 83, 1060, 1)
	self.verticalLine = rule(box, 749, 105, 1, 409)
	self.bottom = rule(box, 28, 528, 1060, 1)
	self.modes = new("Frame", box, "Contexte", 28, 100, 700, 48)
	local function changeMode(defence)
		if self.defence == defence then
			return
		end
		self.defence = defence
		self.swap = nil
		self:notice()
		self:refresh()
		self:transition()
	end
	self.attack = button(self.modes, "Attaque", "Attaque", 0, 0, 151, 47, function()
		changeMode(false)
	end)
	self.defend = button(self.modes, "Defense", "Défense", 161, 0, 151, 47, function()
		changeMode(true)
	end)
	self.subtitle = label(self.modes, "Mode", "", 320, 0, 377, 47, 17, P.muted, P.readout)
	self.subtitle.TextXAlignment = Enum.TextXAlignment.Right
	self.figure = new("Frame", box, "Schema", 28, 158, 700, 355)
	self.diagram = Diagram.new(self.figure, self.settings, control, function(code)
		if not ui.controlCapture.Visible and ui.menuPage == "Controls" then
			if ui.settings.uiCue then
				ui.settings.uiCue("confirm")
			end
			self.confirm = false
			self:pick(code)
		end
	end, function(action)
		return self:meaning(action)
	end, function()
		return ui.menu.Visible and ui.menuPage == "Controls"
	end)
	self.deck = new("Frame", box, "Fiche", 774, 105, 304, 352)
	self.deckScale = Instance.new("UIScale")
	self.deckScale.Parent = self.deck
	self.card = new("Frame", self.deck, "Action", 0, 0, 304, 352)
	local card = self.card
	self.binding = label(card, "Touche", "", 0, 0, 304, 45, 18, P.signal, P.readout)
	self.binding.TextWrapped = true
	self.name = label(card, "Titre", "", 0, 56, 304, 67, 25, P.paper, P.headline)
	self.name.TextWrapped = true
	self.name.TextYAlignment = Enum.TextYAlignment.Top
	self.description =
		label(card, "Utilite", "", 0, 125, 304, 108, 18, P.muted, Font.fromEnum(Enum.Font.BuilderSans))
	self.description.TextYAlignment = Enum.TextYAlignment.Top
	self.description.TextWrapped = true
	self.context = label(card, "Autre", "", 0, 233, 304, 58, 16, P.signal)
	self.context.TextWrapped = true
	for _, step in { -1, 1 } do
		local prev = step == -1
		local arrow = button(
			card,
			if prev then "Avant" else "Apres",
			"",
			if prev then 210 else 260,
			0,
			44,
			44,
			function()
				self:cycle(step)
			end
		)
		Icons.center(arrow, if prev then "ChevronLeft" else "ChevronRight", 20, P.paper)
	end
	self.binding.Size = UDim2.fromOffset(203, 47)
	self.edit = button(card, "Modifier", "Réattribuer", 0, 294, 304, 49, function()
		if self.source == "touch" then
			if self.code == "0" then
				self.options = true
				self:panel()
			else
				self.swap = if self.swap then nil else self.code
				self:detail()
			end
		elseif not self.action then
			self:cycle(1)
		elseif self.free then
			local ok, reason = Controls.assign(self.settings, self.source, self.action, self.free)
			if ok then
				self.free = nil
				self:save("Touche attribuée.")
			else
				self:notice(reason)
			end
		else
			ui:rebindControl(self.source, self.action, self.name.Text)
		end
	end)
	highlight(self.edit, true)
	self.changeSource = button(card, "Source", "Souris", 205, 294, 99, 49, function()
		self.free = nil
		self.source = if self.source == "keyboard" then "mouse" else "keyboard"
		self.code = nil
		if not self.action or not row(self.source, self.action) then
			self.action = "pass"
		end
		self:detail()
	end)
	self.optionsTab = button(box, "Reglages", "Réglages", 774, 465, 163, 49, function()
		self.options = not self.options
		self.swap = nil
		self:notice(
			if self.options
				then "Sensibilité de la course au curseur et des sticks. La visée à la souris reste directe."
				else nil
		)
		self:refresh()
		self:transition()
	end)
	self.reset = button(box, "Reset", "Par défaut", 946, 465, 132, 49, function()
		if self.confirm then
			Preferences.resetControls(self.settings)
			self:open(self.device)
			self:save("Commandes d’origine rétablies pour tous les périphériques.")
		else
			local confirmation = {}
			self.confirm = confirmation
			self:panel()
			self:notice(
				"Confirme pour réinitialiser toutes les commandes. Les équipes et la progression sont conservées."
			)
			task.delay(5, function()
				if self.confirm == confirmation then
					self.confirm = false
					self.reset.Text = "Par défaut"
					self:notice()
				end
			end)
		end
	end)
	self.sheet = new("Frame", self.deck, "Options", 0, 0, 304, 350)
	label(self.sheet, "Titre", "Réglages", 0, 0, 304, 32, 23, P.paper, P.headline)
	for index, spec in options do
		local key, title, values = spec[1], spec[2], spec[3]
		local line = new("Frame", self.sheet, key, 0, 0, 304, 46)
		self.rows[index] = line
		label(line, "Nom", title, 0, 0, 113, 46, 16, P.muted)
		local value = label(line, "Value", "", 151, 0, 113, 46, 17, P.signal)
		value.TextXAlignment = Enum.TextXAlignment.Center
		for _, step in { -1, 1 } do
			local prev = step == -1
			local arrow = button(
				line,
				if prev then "Moins" else "Plus",
				"",
				if prev then 111 else 264,
				2,
				40,
				42,
				function()
					local entry = self.settings[key]
					local str = type(entry) == "string"
					local nextIndex = ((if str then table.find(values, entry) else entry) - 1 + step) % #values + 1
					if key == "layout" then
						self.free = nil
						self.code = nil
					end
					self.settings[key] = if str then values[nextIndex] else nextIndex
					self:save(
						if key:find("Deadzone")
							then "Zone morte · Incline légèrement le stick pour vérifier son seuil de réaction."
							elseif
								key == "sensitivity"
							then "Sensibilité des sticks et du déplacement au curseur."
							else nil
					)
				end
			)
			Icons.center(arrow, if prev then "ChevronLeft" else "ChevronRight", 18, P.paper)
		end
	end
	self.mobileHeading = label(box, "AideTitre", "Sur le terrain", 28, 696, 331, 44, 24, P.signal, P.headline)
	self.mobileHelp = label(
		box,
		"Aide",
		"Sélectionne un bouton sur le schéma pour afficher son rôle.\n\nUtilise les flèches pour parcourir les commandes.",
		28,
		748,
		320,
		174,
		20,
		P.muted
	)
	self.mobileHelp.TextWrapped = true
	self.mobileHelp.TextYAlignment = Enum.TextYAlignment.Top
	self.message = label(box, "Message", "", 29, 535, 1058, 44, 17, P.muted)
	return self
end
return Lab
