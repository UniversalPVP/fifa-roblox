local CareerStyle = require(script.Parent.CareerStyle)
local ControlGlyphs = require(script.Parent.ControlGlyphs)
local Grid = require(script.Parent.MenuGrid)
local MenuIcons = require(script.Parent.MenuIcons)
local Palette = require(script.Parent.MenuPalette)
local Theme = require(script.Parent.Theme)
local Navigation = require(script.Parent.MenuNavigation)

local AcademyUI = {}
AcademyUI.__index = AcademyUI

local ink, panel, raised = Theme.ink, Theme.panel, Theme.raised
local ice, gray, gold, mint = Theme.ice, Theme.gray, Theme.gold, Theme.mint
local medals = { bronze = "Bronze", silver = "Argent", gold = "Or" }
local categoryOrder = { "Fondamentaux", "Construction", "Finition", "Défense", "Reprises" }
local panelHeight = 400
local menuWidth, compactWidth = Grid.pageWidth, Grid.compactWidth - 4
local actionNames = {
	move = "Déplacement",
	sprint = "Sprint",
	protect = "Protection",
	pass = "Passe",
	through = "Profondeur",
	cross = "Centre",
	shoot = "Tir",
	finesse = "Tir placé",
	lob = "Tir piqué",
	tackle = "Tacle",
	slide = "Tacle glissé",
	switch = "Changer de joueur",
	directionSwitch = "Choix directionnel",
	feint = "Geste technique",
}

local function controlHint(settings, device, drill, action)
	local name = if drill.id == "jockey" and action == "protect" then "Cadrage" else actionNames[action]
	if action == "move" and (device == "keyboard" or device == "mouse") then
		local dirs = {}
		for i, direction in { "moveUp", "moveLeft", "moveDown", "moveRight" } do
			dirs[i] = ControlGlyphs.label(settings, "keyboard", direction)
		end
		return table.concat(dirs, "  ") .. "  ·  " .. name
	end
	local pairedTackle = drill.lesson == "standing" and action == "tackle" and device ~= "touch"
	if pairedTackle then
		local paired = ControlGlyphs.label(settings, device, "shoot")
		if paired ~= "—" then
			return paired .. "  ·  " .. name
		end
	end
	local label = ControlGlyphs.label(
		settings,
		device,
		if action == "move" and device == "gamepad" then "moveStick" else action
	)
	if device == "touch" then
		return label
	end
	return if label == "—" then name .. "  ·  Non assigné" else label .. "  ·  " .. name
end

local function rounded(gui, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = gui
end

local function box(parent, name, x, y, w, h, color, radius)
	local item = Instance.new("Frame")
	item.Name = name
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(w, h)
	item.BackgroundColor3, item.BorderSizePixel = color, 0
	item.Parent = parent
	if radius ~= 0 then
		rounded(item, radius or 10)
	end
	return item
end

local function menuSheet(parent, name, x, y, width, height, transparency, highlighted)
	local sheet = box(parent, name, x, y, width, height, if highlighted then Palette.slate else Palette.pine, 0)
	sheet.BackgroundTransparency = transparency
	CareerStyle.surface(sheet, if highlighted then Palette.signal else Palette.rule)
	return sheet
end

local function write(parent, name, value, x, y, w, h, size, color, bold)
	local item = Instance.new("TextLabel")
	item.Name, item.Text = name, value
	item.Position, item.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	item.BackgroundTransparency = 1
	item.TextSize, item.TextColor3 = size, color
	item.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextWrapped = true
	item.Parent = parent
	return item
end

local function action(parent, name, text, x, y, w, h, callback, menuStyle)
	local item = Instance.new("TextButton")
	item.Name, item.Text = name, text
	item.Position, item.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	CareerStyle.action(item, menuStyle == "primary", menuStyle)
	item.Parent = parent
	Navigation.bind(item, callback)
	return item
end

local function menuTitle(parent, name, value, x, y, width, height, size, color)
	local title = write(parent, name, value, x, y, width, height, size, color or Palette.paper, true)
	title.FontFace = CareerStyle.headingFont
	return title
end

local function place(gui, x, y, width, height)
	gui.Position, gui.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
end

local function stamp(seconds)
	return if type(seconds) == "number" then string.format("%.1f s", seconds) else "—"
end

local function medalLine(record)
	return if record
		then (medals[record.medal] or record.medal) .. "   ·   " .. stamp(record.time)
		else "Aucun record"
end

function AcademyUI.new(parent, freePage, statsPage, catalog, launch, settings, onRefresh)
	local self = setmetatable({
		catalog = catalog,
		records = {},
		category = categoryOrder[1],
		rows = {},
		categories = {},
		settings = settings,
		onRefresh = onRefresh,
	}, AcademyUI)
	self.menuPage, self.freePage, self.statsPage = parent, freePage, statsPage
	self.menuHeading = menuTitle(parent, "Titre", "Entraînement", 0, 0, 508, Grid.titleHeight, 42)
	self.firstEntry = action(parent, "PremierePartie", "Rejouer l’intro", 324, 8, 194, 40, function()
		launch("FirstMatch", catalog.IntroId)
	end, "primary")
	self.guideEntry = action(parent, "TutorielGuide", "Tutoriel guidé", 548, 8, 208, 40, function()
		launch("Tutorial", catalog.TutorialId)
	end, "secondary")
	MenuIcons.edge(self.guideEntry, "ChevronRight", 16, Palette.paper)
	local overview = menuSheet(parent, "Disciplines", 0, 80, 216, panelHeight, 0.16, false)
	self.overview = overview
	self.progress = write(overview, "Progression", "", 16, 8, 184, 40, 15, Palette.signal, true)
	for i, category in categoryOrder do
		local entry = action(overview, "Categorie" .. i, category, 16, 56 + (i - 1) * 52, 184, 44, function()
			self.category = category
			self.selected = nil
			self:refresh()
		end, "tab")
		entry.TextXAlignment = Enum.TextXAlignment.Left
		local inset = Instance.new("UIPadding")
		inset.PaddingLeft, inset.Parent = UDim.new(0, 12), entry
		local rule = box(entry, "Filet", 0, 42, 160, 1, Palette.rule, 0)
		rule.BackgroundTransparency, rule.Interactable = 0.52, false
		self.categories[i] = entry
	end
	local list = menuSheet(parent, "Exercices", 232, 80, 408, panelHeight, 0.13, false)
	self.list = list
	self.listTitle = menuTitle(list, "Discipline", "", 16, 8, 376, 40, 26)
	for i = 1, 6 do
		local row = action(list, "Exercice" .. i, "", 16, 56 + (i - 1) * 52, 376, 44, function()
			self.selected = self.rows[i].entry
			self:refresh()
		end, "row")
		row.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
		pad.Parent = row
		local rule = box(row, "Filet", 0, 42, 352, 1, Palette.rule, 0)
		rule.BackgroundTransparency, rule.Interactable = 0.54, false
		self.rows[i] = { button = row }
	end
	local details = menuSheet(parent, "Fiche", 656, 80, 460, panelHeight, 0.03, true)
	self.details = details
	self.drillTitle = menuTitle(details, "Titre", "", 24, 24, 412, 64, 30, Palette.paper)
	self.drillGoal = write(details, "Objectif", "", 24, 96, 412, 48, 18, Palette.paper, true)
	self.drillInstructions = write(details, "Consigne", "", 24, 152, 412, 96, 17, Palette.muted, false)
	self.drillRecord = write(details, "Record", "", 24, 256, 412, 40, 16, Palette.signal, true)
	for _, text in { self.drillTitle, self.drillGoal, self.drillInstructions, self.drillRecord } do
		text.TextYAlignment = Enum.TextYAlignment.Top
	end
	self.drillEntry = action(details, "Demarrer", "Lancer l’exercice", 24, 328, 412, 48, function()
		if self.selected then
			launch("Academy", self.selected.id)
		end
	end, "primary")
	MenuIcons.edge(self.drillEntry, "ChevronRight", 18, Palette.pine)

	local free = menuSheet(freePage, "Espace", 0, 80, compactWidth, 264, 0.06, true)
	self.freeHeading =
		menuTitle(freePage, "Titre", "Arène libre", Grid.inset, 0, 360, Grid.titleHeight, Grid.titleSize)
	write(free, "Consigne", catalog.Free.instructions, 24, 24, 528, 80, 20, Palette.paper, false)
	write(free, "Mode", "AVEC GARDIEN   ·   TEMPS ILLIMITÉ", 24, 112, 528, 32, 15, Palette.signal, true)
	local enter = action(free, "Entrer", "Entrer sur le terrain", 24, 184, 528, 56, function()
		launch("FreeArena", catalog.FreeId)
	end, "primary")
	MenuIcons.edge(enter, "ChevronRight", 18, Palette.pine)

	self.statsHeading = menuTitle(statsPage, "Titre", "Statistiques", 0, 0, 784, Grid.titleHeight, 42)
	local tally = menuSheet(statsPage, "Matchs", 0, 80, menuWidth, 112, 0.03, true)
	self.statsTally, self.stats, self.tallyColumns = tally, {}, {}
	for index, description in
		{
			{ "played", "MATCHS" },
			{ "wins", "VICTOIRES" },
			{ "draws", "NULS" },
			{ "losses", "DÉFAITES" },
			{ "goals", "BUTS" },
		}
	do
		local step = menuWidth / 5
		local x = (index - 1) * step
		local column
		if index > 1 then
			column = box(tally, "Colonne", x, 16, 1, 80, Palette.rule, 0)
			column.BackgroundTransparency = 0.64
		end
		local name = write(tally, "Nom", description[2], x + 8, 16, step - 16, 24, 14, Palette.muted, true)
		local value = menuTitle(tally, description[1], "0", x + 8, 40, step - 16, 56, 42, Palette.paper)
		name.TextXAlignment, value.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
		self.stats[description[1]] = value
		self.tallyColumns[index] = { column = column, name = name, value = value }
	end
	local progress = menuSheet(statsPage, "Medailles", 0, 208, menuWidth, 224, 0.26, false)
	self.statsProgress = progress
	self.statsProgressHeading =
		menuTitle(progress, "Titre", "Palmarès de l’académie", 24, 24, menuWidth - 48, 56, 32)
	self.medalStats = write(progress, "Total", "", 24, 88, menuWidth - 48, 72, 23, Palette.paper, true)
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = "DisciplinesEtExercices"
	scroller.BackgroundTransparency, scroller.BorderSizePixel = 1, 0
	scroller.ScrollBarThickness, scroller.ScrollBarImageColor3 = 4, Palette.signal
	scroller.ScrollingDirection, scroller.Selectable = Enum.ScrollingDirection.Y, false
	scroller.Visible, scroller.Parent = false, parent
	self.menuScroller = scroller
	self:refresh()
	return self
end

function AcademyUI:layout(compact: boolean, height: number?)
	local viewportHeight = if compact then math.max(430, height or 520) else 503
	if self.compact == compact and self.layoutHeight == viewportHeight then
		return
	end
	self.compact, self.layoutHeight = compact, viewportHeight
	local scroller = self.menuScroller
	scroller.Visible = compact
	place(scroller, 0, 120, Grid.compactWidth, viewportHeight - 120)
	scroller.CanvasSize = UDim2.fromOffset(Grid.compactWidth, 96 + panelHeight)
	local content = if compact then scroller else self.menuPage
	for _, column in { self.overview, self.list, self.details } do
		if column.Parent ~= content then
			column.Parent = content
		end
	end
	if not compact then
		scroller.CanvasPosition = Vector2.zero
	end

	place(
		self.menuHeading,
		Grid.inset,
		0,
		if compact then compactWidth - 2 * Grid.inset else 508,
		Grid.titleHeight
	)
	place(self.firstEntry, if compact then 379 else 328, 8, if compact then 197 else 204, 40)
	self.menuHeading.Size = UDim2.fromOffset(if compact then 337 else 288, Grid.titleHeight)
	self.menuHeading.TextSize = if compact then 38 else Grid.titleSize
	place(self.guideEntry, if compact then 0 else 548, if compact then 64 else 8, if compact then 184 else 208, 40)
	local arena = self.menuPage:FindFirstChild("FreeArena")
	local stats = self.menuPage:FindFirstChild("Stats")
	if arena and stats then
		place(arena, if compact then 196 else 772, if compact then 64 else 8, if compact then 184 else 164, 40)
		place(stats, if compact then 392 else 952, if compact then 64 else 8, if compact then 184 else 164, 40)
	end

	place(
		self.overview,
		0,
		if compact then 0 else 80,
		if compact then compactWidth else 216,
		if compact then 80 else panelHeight
	)
	place(self.progress, 16, 8, 184, if compact then 24 else 40)
	for index, button in self.categories do
		local x = if compact then 12 + (index - 1) * 112 else 16
		place(button, x, if compact then 36 else 56 + (index - 1) * 52, if compact then 104 else 184, 44)
		button.TextSize = if compact then 14 else 17
		button.TextXAlignment = if compact then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		local padding = button:FindFirstChildOfClass("UIPadding")
		local inset = UDim.new(0, if compact then 0 else 12)
		padding.PaddingLeft, padding.PaddingRight = inset, inset
		button.Filet.Size = UDim2.fromOffset(if compact then 104 else 160, 1)
	end

	place(
		self.list,
		if compact then 0 else 232,
		if compact then 96 else 80,
		if compact then 248 else 408,
		panelHeight
	)
	place(self.listTitle, 16, 8, if compact then 216 else 376, 40)
	for index, row in self.rows do
		local button = row.button
		place(button, 16, 56 + (index - 1) * 52, if compact then 216 else 376, 44)
		button.TextSize = if compact then 16 else 17
		button.TextTruncate = Enum.TextTruncate.AtEnd
		button.Filet.Size = UDim2.fromOffset(if compact then 192 else 352, 1)
	end

	place(
		self.details,
		if compact then 264 else 656,
		if compact then 96 else 80,
		if compact then 312 else 460,
		panelHeight
	)
	local inset, width = if compact then 16 else Grid.inset, if compact then 280 else 412
	place(self.drillTitle, inset, 24, width, 64)
	place(self.drillGoal, inset, 96, width, 48)
	place(self.drillInstructions, inset, 152, width, if compact then 112 else 96)
	place(self.drillRecord, inset, if compact then 272 else 256, width, 40)
	place(self.drillEntry, inset, 328, width, 48)
	self.drillTitle.TextSize = if compact then 24 else 30

	for _, page in { self.freePage, self.statsPage } do
		local back = page:FindFirstChild("RetourAcademie")
		if back then
			place(back, if compact then 384 else 924, 8, 192, 40)
		end
	end
	place(self.statsHeading, Grid.inset, 0, if compact then 336 else 760, Grid.titleHeight)
	self.statsHeading.TextSize = if compact then 38 else Grid.titleSize
	self.freeHeading.TextSize = self.statsHeading.TextSize
	local statsWidth = if compact then compactWidth else menuWidth
	place(self.statsTally, 0, 80, statsWidth, 112)
	local step = statsWidth / 5
	for index, entry in self.tallyColumns do
		local x = (index - 1) * step
		if entry.column then
			entry.column.Position = UDim2.fromOffset(x, 16)
		end
		place(entry.name, x + 8, 16, step - 16, 24)
		place(entry.value, x + 8, 40, step - 16, 56)
	end
	place(self.statsProgress, 0, 208, statsWidth, if compact then 208 else 224)
	place(self.statsProgressHeading, Grid.inset, 24, statsWidth - 2 * Grid.inset, 56)
	place(self.medalStats, Grid.inset, 88, statsWidth - 2 * Grid.inset, 72)
	self.medalStats.TextSize = if compact then 20 else 23
end

function AcademyUI:refresh()
	local count, index = 0, 0
	local total = { bronze = 0, silver = 0, gold = 0 }
	for _, entry in self.catalog.Drills do
		local record = self.records[entry.id]
		if record and total[record.medal] then
			count += 1
			total[record.medal] += 1
		end
		if entry.category == self.category then
			index += 1
			local row = self.rows[index]
			row.entry = entry
			row.button.Text = entry.title .. (if record then "   ·   " .. (medals[record.medal] or "") else "")
			self.selected = self.selected or entry
		end
	end
	for i, row in self.rows do
		local visible = i <= index
		row.button.Visible = visible
		local current = visible and row.entry == self.selected
		row.button.TextColor3 = if current then Palette.signal else Palette.paper
		row.button.BackgroundTransparency = if current then 0.23 else 0.78
		row.button.Filet.BackgroundColor3 = if current then Palette.signal else Palette.rule
		row.button:SetAttribute("MenuButtonSelected", current)
	end
	for i, button in self.categories do
		local current = categoryOrder[i] == self.category
		button.TextColor3 = if current then Palette.signal else Palette.paper
		button.BackgroundTransparency = if current then 0.23 else 0.78
		button:SetAttribute("MenuButtonSelected", current)
	end
	self.listTitle.Text = self.category
	self.progress.Text = string.format("%d / %d exercices", count, #self.catalog.Drills)
	self.medalStats.Text = string.format(
		"Or  %d     ·     Argent  %d     ·     Bronze  %d     ·     %d / %d réussis",
		total.gold,
		total.silver,
		total.bronze,
		count,
		#self.catalog.Drills
	)
	local drill = self.selected
	if drill then
		self.drillTitle.Text, self.drillGoal.Text = drill.title, drill.goal
		self.drillInstructions.Text = drill.instructions
		self.drillRecord.Text = medalLine(self.records[drill.id])
	end
	if self.onRefresh then
		self.onRefresh()
	end
end

function AcademyUI:updateMenu(records, stats)
	if records then
		local changed = false
		for id, record in records do
			local old = self.records[id]
			if not old or old.medal ~= record.medal or old.time ~= record.time then
				changed = true
				break
			end
		end
		-- An empty profile is a valid, stable result. Rebuilding the list
		-- here also invalidates gamepad links on every menu snapshot.
		if not changed then
			for id in self.records do
				if not records[id] then
					changed = true
					break
				end
			end
		end
		if changed then
			self.records = records
			self:refresh()
		end
	end
	if stats then
		for key, label in self.stats do
			label.Text = tostring(stats[key] or 0)
		end
	end
end

function AcademyUI:buildMatch(hud, gui, send)
	local guide = box(hud, "ConsignesAcademie", 0, 20, 516, 151, panel)
	guide.Position, guide.AnchorPoint = UDim2.new(0.5, 0, 0, 20), Vector2.new(0.5, 0)
	guide.BackgroundTransparency = 0.06
	self.guide = guide
	self.guideTitle = write(guide, "Titre", "", 16, 5, 484, 29, 19, ice, true)
	self.guideScore = write(guide, "Objectif", "", 16, 35, 484, 25, 14, mint, true)
	self.guideHelp = write(guide, "Consigne", "", 16, 65, 484, 39, 14, gray, false)
	self.guideFeedback = write(guide, "Retour", "", 16, 148, 484, 30, 13, ice, true)
	self.guideControls = {}
	for i = 1, 2 do
		local chip = box(guide, "Commande" .. i, 16 + (i - 1) * 247, 110, 237, 34, raised)
		self.guideControls[i] = write(chip, "Touche", "", 7, 0, 223, 34, 13, gold, true)
	end

	local shade = Instance.new("Frame")
	shade.Name, shade.Size = "ResultatAcademie", UDim2.fromScale(1, 1)
	shade.BackgroundColor3, shade.BackgroundTransparency = ink, 0.20
	shade.Parent = gui
	self.result = shade
	local result = box(shade, "Carte", 0, 0, 516, 299, panel)
	result.Position, result.AnchorPoint = UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
	self.resultTitle = write(result, "Titre", "", 29, 24, 459, 67, 33, ice, true)
	self.resultMedal = write(result, "Medaille", "", 29, 105, 459, 55, 26, gold, true)
	self.resultRecord = write(result, "Record", "", 29, 174, 459, 33, 16, gray, false)
	self.retry = action(result, "Recommencer", "Recommencer", 29, 228, 219, 45, function()
		send("RetryDrill")
	end, "primary")
	self.returnButton = action(result, "Retour", "Retour au centre", 266, 228, 222, 45, function()
		send("Menu")
	end, "secondary")
	self.resultScale, self.guideScale = Instance.new("UIScale"), Instance.new("UIScale")
	self.resultScale.Parent, self.guideScale.Parent = result, guide
	self.result.Visible, self.guide.Visible = false, false
end

function AcademyUI:updateMatch(drill, phase, device, restart)
	if drill and drill.intro then
		self.guide.Visible, self.result.Visible = false, false
		return
	end
	local completed = drill and (drill.phase == "Completed" or drill.phase == "Failed")
	self.guide.Visible = drill ~= nil and not completed and phase ~= "Paused"
	self.result.Visible = completed == true and phase ~= "Paused"
	if not drill then
		return
	end
	if self.guide.Visible then
		local item = if drill.tutorial
			then self.catalog.Tutorial.steps[drill.lessonIndex]
			else self.catalog.ById[drill.id] or self.catalog.Free
		self.guideTitle.Text = item.title
		local progress = if drill.held ~= nil
			then string.format("%.1f / %d s", drill.held, drill.target)
			else string.format("%d / %d", drill.progress or 0, drill.target or 0)
		self.guideScore.Text = if drill.tutorial
			then string.format("Tutoriel guidé  ·  Étape %d / %d", drill.lessonIndex, drill.target)
			elseif drill.free then item.goal
			else string.format(
				"%s  ·  %s  ·  %d s restantes",
				item.goal,
				progress,
				math.ceil(drill.remaining)
			)
		local directionalSwitch = drill.id == "switch" and device == "gamepad"
		local setPieceGuide = drill.id == "penalty" or drill.id == "free_kick"
		if device == "touch" and setPieceGuide and restart and restart.ready and restart.aim then
			-- The live aiming panel has its own instructions and controls.
			self.guide.Visible = false
		end
		local keyboardHelp = (device == "keyboard" or device == "mouse") and item.keyboardInstructions
		local gamepadHelp = device == "gamepad" and item.gamepadInstructions
		local touchHelp = device == "touch" and item.touchInstructions
		local mouseAim = (device == "keyboard" or device == "mouse") and self.settings.pcMode ~= 3
		self.guideHelp.Text = if mouseAim and drill.lesson == "precision"
			then "Place le curseur dans le but, du côté du cercle. Garde la souris sur ta cible et relâche avant la mi-jauge."
			elseif
				directionalSwitch
			then "Donne une impulsion du stick de visée vers le coéquipier dans le cercle, puis relâche le stick."
			elseif
				drill.id == "switch" and device == "touch"
			then "Incline le joystick vers le coéquipier dans le cercle et appuie sur Changer."
			elseif keyboardHelp then item.keyboardInstructions
			elseif gamepadHelp then item.gamepadInstructions
			elseif touchHelp then item.touchInstructions
			else item.instructions
		self.guideHelp.Visible = not setPieceGuide
		for i, chip in self.guideControls do
			local command = if directionalSwitch
				then (if i == 1 then "directionSwitch" else nil)
				else item.controls[i]
			chip.Parent.Visible = not setPieceGuide and command ~= nil
			if command and not setPieceGuide then
				chip.Text = controlHint(self.settings, device, drill, command)
			end
		end
		local feedback = if setPieceGuide
				and restart
				and restart.ready
			then ""
			elseif restart and restart.canTake then (if restart.ready
				then "À toi de jouer."
				else "Attends le signal pour jouer.")
			else drill.feedback
		self.guideFeedback.Text = feedback or ""
		self.guideFeedback.Visible = self.guideFeedback.Text ~= ""
		self.guideFeedback.Position = UDim2.fromOffset(16, if setPieceGuide then 59 else 148)
		local height = if setPieceGuide
			then (if self.guideFeedback.Visible then 91 else 66)
			elseif self.guideFeedback.Visible then 184
			else 152
		self.guide.Size = UDim2.fromOffset(516, height)
	end
	if self.result.Visible then
		self.resultTitle.Text = drill.title
		self.resultMedal.Text = if drill.tutorial
			then "Parcours terminé"
			elseif completed and drill.medal then "Médaille " .. (medals[drill.medal] or drill.medal)
			else "Objectif à reprendre"
		self.resultRecord.Text = if drill.tutorial
			then string.format("%d étapes réussies", drill.progress)
			elseif drill.phase == "Failed" then drill.feedback
			else "Meilleur résultat   ·   " .. medalLine(drill.record)
	end
end

function AcademyUI:resize(viewport)
	local maxWidth = math.max(0.54, math.min((viewport.X - 30) / 516, 1))
	local maxHeight = math.max(0.54, math.min((viewport.Y - 16) / 299, 1))
	self.resultScale.Scale = math.min(maxWidth, maxHeight)
	self.guideScale.Scale = math.min(maxWidth, math.max(0.54, viewport.Y * 0.31 / 184))
	local top = if game:GetService("UserInputService").TouchEnabled
		then game:GetService("GuiService"):GetGuiInset().Y + 3
		else 0
	local belowPause = top > 0 and viewport.X < 516 * self.guideScale.Scale + 132
	self.guide.Position =
		UDim2.new(0.5, 0, 0, if belowPause then top + 50 else math.max(top, math.clamp(viewport.Y * 0.04, 8, 20)))
end

return AcademyUI
