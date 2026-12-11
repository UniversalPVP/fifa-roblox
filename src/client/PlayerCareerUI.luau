local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.PleinAxe

local Identity = require(Shared.PlayerIdentity)
local Rules = require(Shared.PlayerCareerRules)
local CareerStyle = require(script.Parent.CareerStyle)
local MenuIcons = require(script.Parent.MenuIcons)
local Navigation = require(script.Parent.MenuNavigation)
local PlayerPreview = require(script.Parent.PlayerPreview)
local Palette = require(script.Parent.MenuPalette)

local PlayerCareerUI = {}
PlayerCareerUI.__index = PlayerCareerUI
local fieldColor = Palette.pine:Lerp(Palette.rule, 0.21)

local editorFields = {
	{ "club", "Club" },
	{ "number", "Numéro" },
	{ "position", "Poste", Identity.Roles },
	{ "foot", "Pied préféré", Identity.Feet },
	{ "skin", "Teint", Identity.Skins },
	{ "hairStyle", "Coiffure", Identity.Hairstyles },
	{ "hair", "Couleur des cheveux", Identity.Hairs },
	{ "bodyBuild", "Gabarit", Identity.Builds },
}
local tracked = {
	{ "matches", "Matchs" },
	{ "goals", "Buts" },
	{ "assists", "P. décisives" },
	{ "passes", "Passes" },
	{ "tackles", "Tacles" },
	{ "minutes", "Minutes" },
}

local function place(gui, x, y, width, height)
	gui.Position = UDim2.fromOffset(x, y)
	gui.Size = UDim2.fromOffset(width, height)
end

local function frame(parent, name, color, transparency)
	local result = Instance.new("Frame")
	result.Name, result.BorderSizePixel = name, 0
	result.BackgroundColor3, result.BackgroundTransparency = color, transparency or 0
	result.Parent = parent
	return result
end

local function line(parent, name, x, y, width)
	local result = frame(parent, name, Palette.rule, 0.53)
	result.Interactable = false
	place(result, x, y, width, 1)
	return result
end

local function styleText(gui, name, content, size, color, heavy)
	gui.Name, gui.Text = name, content
	gui.TextColor3, gui.TextSize = color, size
	gui.BorderSizePixel = 0
	gui.Font = if heavy then Enum.Font.BuilderSansBold else Enum.Font.BuilderSans
	gui.TextTruncate = Enum.TextTruncate.AtEnd
	return gui
end

local function label(parent, name, content, size, color, heavy)
	local gui = styleText(Instance.new("TextLabel"), name, content, size, color, heavy)
	gui.Interactable = false
	gui.BackgroundTransparency, gui.TextXAlignment = 1, Enum.TextXAlignment.Left
	gui.Parent = parent
	return gui
end

local function display(parent, name, content, size, color)
	local gui = label(parent, name, content, size, color)
	gui.FontFace = CareerStyle.headingFont
	return gui
end

local function button(parent, name, content, handler, primary)
	local gui = styleText(
		Instance.new("TextButton"),
		name,
		content,
		15,
		if primary then Palette.pine else Palette.paper,
		true
	)
	CareerStyle.action(gui, primary == true)
	gui.Parent = parent
	Navigation.bind(gui, handler)
	return gui
end

local function enabled(gui, allow)
	gui.Interactable, gui.Selectable = allow, allow
	gui.TextTransparency = if allow then 0 else 0.44
	gui.BackgroundTransparency = if allow then gui:GetAttribute("PleinAxeIdleTransparency") or 0 else 0.65
	local icon = gui:FindFirstChildWhichIsA("ImageLabel")
	if icon then
		icon.ImageTransparency = gui.TextTransparency
	end
end

local function page(parent, name)
	local gui = Instance.new("ScrollingFrame")
	gui.Name, gui.BorderSizePixel = name, 0
	gui.BackgroundColor3, gui.BackgroundTransparency = Palette.pine, 0.48
	gui.ScrollBarImageColor3, gui.ScrollBarThickness = Palette.signal, 4
	gui.ScrollingDirection = Enum.ScrollingDirection.Y
	gui.Selectable = false
	gui.Parent = parent
	CareerStyle.surface(gui, Palette.signal)
	return gui
end

local function textbox(parent, name, size)
	local gui = styleText(Instance.new("TextBox"), name, "", size, Palette.paper, true)
	gui.ClearTextOnFocus, gui.BackgroundColor3 = false, fieldColor
	gui.Parent = parent
	gui.BackgroundTransparency = 0.21
	CareerStyle.round(gui, 2)
	return gui
end

local function buildPreview(self, parent)
	local right = frame(parent, "Joueur", Palette.paper, 0.03)
	CareerStyle.surface(right, Palette.signal)
	right.ClipsDescendants = true
	local tint = Instance.new("UIGradient")
	tint.Rotation = 75
	tint.Color = ColorSequence.new(Color3.new(1, 1, 1), Palette.rule:Lerp(Palette.paper, 0.3))
	tint.Parent = right
	self.previewPanel = right
	local midfield = frame(right, "LigneMediane", Palette.pine, 0.79)
	midfield.AnchorPoint = Vector2.new(0.5, 0)
	midfield.Position = UDim2.fromScale(0.51, 0)
	midfield.Size = UDim2.new(0, 1, 1, 0)
	midfield.Interactable = false
	local circle = frame(right, "RondCentral", Palette.pine, 1)
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.51, 0.48)
	circle.Size = UDim2.fromScale(0.64, 0.64)
	circle.Interactable = false
	local proportions = Instance.new("UIAspectRatioConstraint")
	proportions.Parent = circle
	local circleShape = Instance.new("UICorner")
	circleShape.CornerRadius, circleShape.Parent = UDim.new(0.5, 0), circle
	local ink = Instance.new("UIStroke")
	ink.Color, ink.Transparency, ink.Parent = Palette.pine, 0.79, circle
	self.shirtNumber = display(right, "MotifDossard", "", 160, Palette.pine)
	self.shirtNumber.TextTransparency = 0.86
	self.previewStage = frame(right, "Apercu", Palette.pine, 1)
	self.preview = PlayerPreview.new(self.previewStage)
	self.previewBadge = label(right, "Club", "", 14, Palette.pine, true)
	self.previewBadge.TextXAlignment = Enum.TextXAlignment.Center
	self.previewBadge.BackgroundColor3, self.previewBadge.BackgroundTransparency = Palette.signal, 0.03
	local info = frame(right, "Identite", Palette.pine, 0.03)
	self.previewInfo = info
	self.previewStripe = frame(info, "CouleurClub", Palette.signal)
	self.previewNumber = display(info, "Dossard", "", 39, Palette.signal)
	self.previewName = display(info, "Nom", "", 27, Palette.paper)
	self.previewRole = label(info, "Profil", "", 14, Palette.muted)
end

function PlayerCareerUI:changeChoice(field, options, delta)
	if not self:canAct() or (field == "club" and self.career) then
		return
	end
	if field == "number" then
		self.draft.number = (self.draft.number - 1 + delta) % 99 + 1
	elseif field == "club" then
		self.draft.club = (self.draft.club - 1 + delta) % #self.clubs + 1
	elseif field == "position" or field == "foot" then
		for index, entry in options do
			if entry[1] == self.draft[field] then
				self.draft[field] = options[(index - 1 + delta) % #options + 1][1]
				break
			end
		end
	else
		self.draft[field] = (self.draft[field] - 1 + delta) % #options + 1
	end
	self:render()
end

local function buildEditor(self, parent)
	local editor = page(parent, "Creation")
	self.editor = editor
	self.editorTitle = display(editor, "Titre", "Identité du joueur", 26, Palette.paper)
	self.nameLabel = label(editor, "NomLabel", "Nom sur le maillot", 13, Palette.muted, true)
	self.name = textbox(editor, "Nom", 18)
	self.name.TextXAlignment = Enum.TextXAlignment.Left
	self.name.PlaceholderText = Identity.FallbackName
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	padding.Parent = self.name
	self.name:GetPropertyChangedSignal("Text"):Connect(function()
		self.draft.name = self.name.Text
		self.previewName.Text = Identity.cleanName(self.draft.name) or Identity.FallbackName
	end)
	self.name.FocusLost:Connect(function()
		self:renderPreview()
	end)
	self.nameFocus = button(editor, "SaisirNom", "Saisir le nom", function()
		self.name:CaptureFocus()
	end)
	self.editorRule = line(editor, "Separateur", 14, 108, 660)
	self.profileTitle = label(editor, "ProfilTitre", "Poste et apparence", 14, Palette.signal, true)
	for _, field in editorFields do
		local key, title, options = field[1], field[2], field[3]
		local entry = {
			title = label(editor, key .. "Label", title, 13, Palette.muted, true),
			back = button(editor, key .. "Previous", "", function()
				self:changeChoice(key, options, -1)
			end),
			next = button(editor, key .. "Next", "", function()
				self:changeChoice(key, options, 1)
			end),
		}
		MenuIcons.center(entry.back, "ChevronLeft", 18, Palette.paper)
		MenuIcons.center(entry.next, "ChevronRight", 18, Palette.paper)
		if key == "number" then
			self.number = textbox(editor, "Numero", 16)
			self.number.FocusLost:Connect(function()
				self.draft.number = math.clamp(math.floor(tonumber(self.number.Text) or self.draft.number), 1, 99)
				self:render()
			end)
			entry.value = self.number
		else
			entry.value = label(editor, key .. "Value", "", 16, Palette.paper, true)
		end
		entry.value.TextXAlignment = Enum.TextXAlignment.Center
		self.choices[key] = entry
	end
	self.editorNotice = label(editor, "Message", "", 14, Palette.signal, true)
	self.confirm = button(editor, "Confirmer", "Créer ma carrière", function()
		self:submit()
	end, true)
	self.cancel = button(editor, "Annuler", "Retour au parcours", function()
		self.editing = false
		self.notice = nil
		self:render(true)
	end)
end

local function buildMatchTab(self, hub)
	local dashboard = frame(hub, "TableauDeBord", Palette.pine, 1)
	self.dashboard = dashboard
	local matchup = frame(dashboard, "Affiche", Palette.paper, 0.03)
	CareerStyle.surface(matchup, Palette.signal)
	self.matchup = matchup
	self.season = label(matchup, "Saison", "", 13, Palette.pine, true)
	self.homeTeam = display(matchup, "Domicile", "", 27, Palette.pine)
	self.awayTeam = display(matchup, "Exterieur", "", 27, Palette.pine)
	self.awayTeam.TextXAlignment = Enum.TextXAlignment.Right
	self.fixtureMarker = display(matchup, "Rencontre", "VS", 19, Palette.pine)
	self.fixtureMarker.TextXAlignment = Enum.TextXAlignment.Center
	self.homeStripe = frame(matchup, "CouleurDomicile", Palette.signal)
	self.awayStripe = frame(matchup, "CouleurExterieur", Palette.rule)
	local goal = frame(dashboard, "Objectif", Palette.pine, 1)
	CareerStyle.surface(goal, Palette.rule)
	self.goalPanel = goal
	MenuIcons.mount(goal, "Target", 12, 19, 26, Palette.signal)
	self.objectiveTitle = label(goal, "Titre", "Objectif du prochain match", 13, Palette.muted, true)
	self.objective = display(goal, "Cible", "", 22, Palette.paper)
	local review = frame(dashboard, "DernierMatch", Palette.pine, 1)
	CareerStyle.surface(review, Palette.rule)
	self.review = review
	MenuIcons.mount(review, "Stats", 12, 26.5, 24, Palette.muted)
	self.reviewTitle = label(review, "Titre", "Dernier match", 13, Palette.muted, true)
	self.last = label(review, "Resume", "", 15, Palette.paper, true)
	self.lastHint = label(review, "Detail", "", 13, Palette.muted)
	self.tacticalHelp = label(
		dashboard,
		"Conseil",
		"Quand un coéquipier a le ballon, demande une passe, une profondeur, un centre ou un tir.",
		14,
		Palette.muted
	)
	self.tacticalHelp.TextWrapped = true
end

local function buildProgressTab(self, hub)
	local progression = frame(hub, "Progression", Palette.pine, 1)
	self.progression = progression
	self.level = display(progression, "Niveau", "", 26, Palette.paper)
	self.points = label(progression, "Points", "", 14, Palette.signal, true)
	self.points.TextXAlignment = Enum.TextXAlignment.Right
	self.xpCaption = label(progression, "Experience", "", 13, Palette.muted, true)
	self.xpTrack = frame(progression, "Jauge", fieldColor)
	CareerStyle.round(self.xpTrack, 3)
	self.xpBar = frame(self.xpTrack, "Remplissage", Palette.signal)
	CareerStyle.round(self.xpBar, 3)
	self.upgrades = {}
	for _, ability in Rules.Abilities do
		local key, caption = ability[1], ability[2]
		local row = frame(progression, key, Palette.pine, 1)
		CareerStyle.surface(row, Palette.rule)
		local title = label(row, "Titre", caption, 15, Palette.paper, true)
		local value = label(row, "Rang", "", 14, Palette.muted, true)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local control = button(row, key .. "Upgrade", "", function()
			if
				self:canAct()
				and self.career.points > 0
				and (self.career.upgrades[key] or 0) < Rules.MaxUpgrade
			then
				self.send("PlayerTrain", { stat = key })
			end
		end)
		MenuIcons.center(control, "Plus", 16, Palette.paper)
		local track = frame(row, "Jauge", fieldColor)
		CareerStyle.round(track, 3)
		local bar = frame(track, "Remplissage", Palette.signal)
		CareerStyle.round(bar, 3)
		self.upgrades[key] =
			{ row = row, control = control, title = title, value = value, track = track, bar = bar }
	end
	self.statRule = line(progression, "Separateur", 0, 280, 660)
	self.statHeading = label(progression, "Statistiques", "Bilan de carrière", 13, Palette.muted, true)
	self.stats = {}
	for _, stat in tracked do
		self.stats[stat[1]] = {
			label = label(progression, stat[1] .. "Label", stat[2], 12, Palette.muted, true),
			value = display(progression, stat[1], "", 23, Palette.paper),
		}
	end
end

local function buildHub(self, parent)
	local hub = page(parent, "Parcours")
	self.hub = hub
	self.matchTab = button(hub, "OngletMatch", "Avant-match", function()
		self:selectTab("match")
	end)
	self.progressTab = button(hub, "OngletProgression", "Progression", function()
		self:selectTab("progress")
	end)
	self.tabRule = line(hub, "Separateur", 14, 52, 660)
	self.tabAccent = frame(hub, "OngletActif", Palette.signal)
	buildMatchTab(self, hub)
	buildProgressTab(self, hub)
	self.hubNotice = label(hub, "Message", "", 14, Palette.signal, true)
	self.play = button(hub, "Jouer", "Jouer la journée", function()
		if self:canAct() then
			self.send(if self.career.schedule.complete then "PlayerSeason" else "PlayerPlay")
		end
	end, true)
	self.modify = button(hub, "Modifier", "Modifier le joueur", function()
		if self:canAct() then
			self.editing = true
			self:setDraft(self.career.identity)
			self.notice = nil
			self.editor.CanvasPosition = Vector2.zero
			self:render(true)
		end
	end)
end

function PlayerCareerUI.new(parent, config, send, getHomeClub, onNavigate)
	local self = setmetatable({
		clubs = config.Clubs,
		send = send,
		getHomeClub = getHomeClub,
		onNavigate = onNavigate,
		status = "loading",
		draft = Identity.defaults(),
		active = false,
		tab = "match",
		choices = {},
	}, PlayerCareerUI)
	self.heading = display(parent, "Titre", "Carrière joueur", 46, Palette.paper)
	self.headingLine = line(parent, "Soulignement", 0, 61, 1116)
	buildPreview(self, parent)
	buildEditor(self, parent)
	buildHub(self, parent)
	self:layout(false)
	self:render()
	return self
end

local function layoutPreview(self, compact, width)
	local w, h = if compact then width else 397, if compact then 166 else 484
	place(self.previewPanel, if compact then 0 else 719, 69, w, h)
	if compact then
		place(self.shirtNumber, 10, 4, 140, 136)
		self.shirtNumber.TextSize = 124
		place(self.previewStage, 36, 0, 175, h)
		place(self.previewBadge, 12, 12, 51, 25)
		place(self.previewInfo, 223, 22, w - 235, 119)
	else
		place(self.shirtNumber, 21, 26, w - 43, 309)
		self.shirtNumber.TextSize = 199
		place(self.previewStage, 1, 1, w - 2, h - 94)
		place(self.previewBadge, 15, 13, 61, 31)
		place(self.previewInfo, 0, h - 92, w, 92)
	end
	local infoWidth = self.previewInfo.Size.X.Offset
	local infoHeight = self.previewInfo.Size.Y.Offset
	place(self.previewStripe, 0, 0, infoWidth, 2)
	place(self.previewNumber, 11, 12, 56, infoHeight - 24)
	place(self.previewName, 75, if compact then 27 else 15, infoWidth - 86, 35)
	place(self.previewRole, 75, if compact then 64 else 51, infoWidth - 85, 24)
end

local function layoutEditor(self, width)
	place(self.editorTitle, 14, 8, width - 28, 37)
	place(self.nameLabel, 14, 45, width - 28, 19)
	place(self.name, 14, 68, width - 164, 37)
	place(self.nameFocus, width - 140, 68, 122, 37)
	place(self.editorRule, 14, 116, width - 28, 1)
	place(self.profileTitle, 14, 125, width - 28, 21)
	local column = (width - 51) / 2
	for index, field in editorFields do
		local entry = self.choices[field[1]]
		local x = 14 + (index - 1) % 2 * (column + 18)
		local y = 151 + ((index - 1) // 2) * 62
		place(entry.title, x, y, column, 19)
		place(entry.back, x, y + 23, 43, 34)
		place(entry.value, x + 47, y + 22, column - 94, 36)
		place(entry.next, x + column - 43, y + 23, 43, 34)
	end
	place(self.editorNotice, 14, 399, width - 28, 25)
	place(self.confirm, 14, 428, 216, 41)
	place(self.cancel, 240, 428, 166, 41)
end

local function layoutMatchTab(self, width)
	place(self.dashboard, 14, 65, width, 334)
	place(self.matchup, 0, 0, width, 106)
	place(self.season, 14, 11, width - 28, 23)
	local half = (width - 66) / 2
	place(self.homeTeam, 14, 42, half - 12, 35)
	place(self.awayTeam, half + 52, 42, half - 2, 35)
	place(self.fixtureMarker, half + 15, 43, 36, 30)
	place(self.homeStripe, 15, 83, 46, 3)
	place(self.awayStripe, width - 61, 83, 46, 3)
	place(self.goalPanel, 0, 120, width, 64)
	place(self.objectiveTitle, 49, 9, width - 63, 18)
	place(self.objective, 49, 28, width - 63, 28)
	place(self.review, 0, 196, width, 77)
	place(self.reviewTitle, 48, 8, width - 62, 18)
	place(self.last, 48, 29, width - 61, 20)
	place(self.lastHint, 48, 51, width - 62, 18)
	place(self.tacticalHelp, 0, 287, width, 37)
end

local function layoutProgressTab(self, width)
	place(self.progression, 14, 62, width, 343)
	place(self.level, 0, 0, width * 0.45, 37)
	place(self.points, width * 0.46, 4, width * 0.54, 28)
	place(self.xpCaption, 0, 40, width, 20)
	place(self.xpTrack, 0, 65, width, 6)
	for index, ability in Rules.Abilities do
		local entry = self.upgrades[ability[1]]
		place(entry.row, 0, 84 + (index - 1) * 36, width, 32)
		place(entry.title, 11, 0, width * 0.29, 32)
		place(entry.track, width * 0.33, 13, width * 0.37, 5)
		place(entry.value, width * 0.72, 0, width * 0.14, 32)
		place(entry.control, width - 36, 2, 31, 28)
	end
	place(self.statRule, 0, 266, width, 1)
	place(self.statHeading, 0, 277, width, 20)
	local column = width / #tracked
	for index, stat in tracked do
		local entry = self.stats[stat[1]]
		place(entry.label, (index - 1) * column, 303, column - 3, 17)
		place(entry.value, (index - 1) * column, 321, column - 4, 28)
	end
end

function PlayerCareerUI:layout(compact: boolean, height: number?)
	local width = if compact then 580 else 1116
	local viewportHeight = if compact then math.max(430, height or 520) else 580
	if self.layoutWidth == width and self.layoutHeight == viewportHeight then
		return
	end
	self.layoutWidth, self.layoutHeight = width, viewportHeight
	local column = if compact then width else 704
	local y = if compact then 247 else 69
	local available = if compact then viewportHeight - y else 484
	place(self.heading, 0, 0, width, 56)
	place(self.headingLine, 0, 61, width, 1)
	layoutPreview(self, compact, width)
	for _, scroller in { self.editor, self.hub } do
		place(scroller, 0, y, column, available)
		scroller.CanvasSize = UDim2.fromOffset(column, 484)
		scroller.ScrollingEnabled = compact
		scroller.ScrollBarThickness = if compact then 4 else 0
	end
	layoutEditor(self, column)
	place(self.matchTab, 14, 11, 160, 35)
	place(self.progressTab, 180, 11, 160, 35)
	place(self.tabRule, 14, 52, column - 28, 1)
	layoutMatchTab(self, column - 28)
	layoutProgressTab(self, column - 28)
	place(self.hubNotice, 14, 403, column - 28, 24)
	place(self.play, 14, 428, 216, 41)
	place(self.modify, 240, 428, 176, 41)
	self:resolveEntry(self.editing or not self.career)
end

function PlayerCareerUI:canAct()
	return self.status == "ready" and self.isHost == true and not self.pending
end

function PlayerCareerUI:setDraft(identity)
	self.draft = table.clone(identity)
	self.draft.bodyBuild = self.draft.bodyBuild or 1
	self.name.Text = self.draft.name
end

function PlayerCareerUI:selectTab(tab)
	if self.tab == tab then
		return
	end
	self.tab = tab
	self.hub.CanvasPosition = Vector2.zero
	self:render(true, if tab == "match" then self.matchTab else self.progressTab)
end

function PlayerCareerUI:renderPreview()
	local data = if self.editor.Visible then self.draft else self.career.identity
	local name = Identity.cleanName(data.name) or Identity.FallbackName
	local club = self.clubs[data.club]
	local number = string.format("%02d", data.number)
	self.previewName.Text = name
	self.shirtNumber.Text, self.previewNumber.Text = number, number
	self.previewBadge.Text, self.previewStripe.BackgroundColor3 = club.code, club.color
	self.previewRole.Text = (Identity.roleLabel(data.position) or "") .. "  ·  " .. club.name
	local key = string.format(
		"%d/%d/%d/%d/%d/%d/%s/%s/%s",
		data.club,
		data.number,
		data.skin,
		data.hair,
		data.hairStyle,
		data.bodyBuild or 1,
		data.foot,
		data.position,
		name
	)
	if self.active and key ~= self.previewKey then
		self.previewKey = key
		local appearance = table.clone(data)
		appearance.name = name
		self.preview:show(Identity.actor(appearance))
	end
end

function PlayerCareerUI:renderEditor(active)
	if not self.number:IsFocused() then
		self.number.Text = tostring(self.draft.number)
	end
	local data = self.draft
	local titles = {
		club = self.clubs[data.club].name,
		position = Identity.roleLabel(data.position),
		foot = if data.foot == "G" then "Gauche" else "Droit",
		skin = Identity.Skins[data.skin][1],
		hair = Identity.Hairs[data.hair][1],
		hairStyle = Identity.Hairstyles[data.hairStyle],
		bodyBuild = Identity.Builds[data.bodyBuild],
	}
	for field, row in self.choices do
		local allow = active and (field ~= "club" or not self.career)
		enabled(row.back, allow)
		enabled(row.next, allow)
		if titles[field] then
			row.value.Text = titles[field]
		end
	end
	self.name.TextEditable, self.number.TextEditable = active, active
	enabled(self.nameFocus, active)
	self.confirm.Text = if self.career then "Sauvegarder le joueur" else "Créer ma carrière"
	self.cancel.Visible = self.career ~= nil
	enabled(self.confirm, active)
	enabled(self.cancel, active)
end

function PlayerCareerUI:renderHub(active)
	local career, schedule = self.career, self.career.schedule
	local matchTab = self.tab == "match"
	self.dashboard.Visible, self.progression.Visible = matchTab, not matchTab
	place(self.tabAccent, if matchTab then 14 else 180, 51, 160, 2)
	self.matchTab.TextColor3, self.progressTab.TextColor3 =
		if matchTab then Palette.signal else Palette.paper, if matchTab then Palette.paper else Palette.signal
	local club = self.clubs[career.identity.club]
	local fixture = schedule.next
	if fixture then
		local opponent = self.clubs[fixture.opponent]
		local home, away = club, opponent
		if not fixture.clubAtHome then
			home, away = away, home
		end
		self.homeTeam.Text, self.awayTeam.Text = home.name, away.name
		self.homeStripe.BackgroundColor3, self.awayStripe.BackgroundColor3 = home.color, away.color
		self.season.Text = string.format(
			"Saison %d  ·  Journée %d / %d  ·  %s",
			schedule.season,
			schedule.round,
			schedule.totalRounds,
			if fixture.clubAtHome then "Domicile" else "Extérieur"
		)
	else
		self.homeTeam.Text, self.awayTeam.Text = "Saison terminée", ""
		self.season.Text =
			string.format("Saison %d  ·  %d journées jouées", schedule.season, schedule.totalRounds)
	end
	self.fixtureMarker.Visible, self.homeStripe.Visible, self.awayStripe.Visible =
		fixture ~= nil, fixture ~= nil, fixture ~= nil
	self.objectiveTitle.Text = if fixture then "Objectif du prochain match" else "Objectifs atteints"
	self.objective.Text = if fixture
		then Rules.objective(career.identity.position).caption
		else string.format("%d sur %d matchs", career.objectives, career.matches)
	if career.last then
		local last, result = career.last, schedule.lastResult
		local score = if result then string.format("%d – %d   ·   ", result.homeGoals, result.awayGoals) else ""
		local note = if last.rating then string.format("   ·   Note %.1f/10", last.rating / 10) else ""
		self.last.Text = string.format("%s+%d XP%s", score, last.xp, note)
		self.lastHint.Text = if last.objective then "Objectif atteint" else "Objectif à poursuivre"
	else
		self.last.Text = "Première apparition à venir"
		self.lastHint.Text = ""
	end
	local xp = career.xp % Rules.XPPerLevel
	self.xpBar.Size = UDim2.fromScale(xp / Rules.XPPerLevel, 1)
	self.level.Text = string.format("Niveau %d", career.level)
	self.points.Text = string.format(
		"%d point%s disponible%s",
		career.points,
		if career.points == 1 then "" else "s",
		if career.points == 1 then "" else "s"
	)
	self.xpCaption.Text =
		string.format("%d / %d XP vers le niveau suivant   ·   %d XP cumulés", xp, Rules.XPPerLevel, career.xp)
	for stat, entry in self.stats do
		entry.value.Text = tostring(if stat == "matches" then career.matches else (career.totals[stat] or 0))
	end
	for stat, entry in self.upgrades do
		local amount = career.upgrades[stat] or 0
		entry.value.Text = string.format("%d / %d", amount, Rules.MaxUpgrade)
		entry.bar.Size = UDim2.fromScale(amount / Rules.MaxUpgrade, 1)
		enabled(entry.control, active and career.points > 0 and amount < Rules.MaxUpgrade)
	end
	self.play.Text = if schedule.complete then "Saison suivante" else "Jouer la journée"
	enabled(self.play, active)
	enabled(self.modify, active)
end

function PlayerCareerUI:resolveEntry(editing: boolean)
	local compact = self.layoutWidth == 580
	self.entry = if editing
		then (if compact then self.nameFocus else self.confirm)
		elseif compact then (if self.tab == "match" then self.matchTab else self.progressTab)
		else self.play
end

function PlayerCareerUI:render(refreshNavigation, focus)
	local editing = self.editing or not self.career
	self.editor.Visible, self.hub.Visible = editing, not editing
	self:resolveEntry(editing)
	local active = self:canAct()
	local notice = self.notice
		or (
			if self.status == "loading"
				then "Chargement de la carrière…"
				elseif self.status == "unavailable" then "Profil indisponible."
				elseif self.isHost == false then "La carrière est accessible au joueur de cette session."
				else ""
		)
	self.editorNotice.Text, self.hubNotice.Text = notice, notice
	if editing then
		self:renderEditor(active)
	else
		self:renderHub(active)
	end
	self:renderPreview()
	if refreshNavigation then
		self.onNavigate(self.entry, focus)
	end
end

function PlayerCareerUI:submit()
	if not self:canAct() then
		return
	end
	local draft = table.clone(self.draft)
	draft.name = if self.name.Text == "" then Identity.FallbackName else self.name.Text
	draft.number = tonumber(self.number.Text)
	local profile = Identity.validate(draft)
	if not profile then
		self:notify("Saisis un nom de 2 à 26 lettres. Les espaces, tirets et apostrophes sont acceptés.")
		return
	end
	self.notice = "Validation du joueur…"
	local request = os.clock()
	self.pending = request
	self:render()
	self.send(if self.career then "PlayerEdit" else "PlayerNew", profile)
	task.delay(9, function()
		if self.pending == request then
			self:notify("La validation prend du temps. Réessaie.")
		end
	end)
end

function PlayerCareerUI:notify(message)
	self.notice, self.pending = message, nil
	self:render(true)
end

function PlayerCareerUI:update(career, isHost, status)
	if self.career ~= career then
		if self.pending or not self.career then
			self.editing, self.pending, self.notice = false, nil, nil
			self.hub.CanvasPosition = Vector2.zero
		end
	elseif self.status == "loading" and status == "ready" and not career then
		self:setDraft(Identity.defaults(self.getHomeClub()))
	end
	self.career, self.isHost, self.status = career, isHost, status
	self:render()
end

function PlayerCareerUI:setActive(active)
	self.active = active
	self.preview:setActive(active)
	if active then
		self:renderPreview()
	end
end

return PlayerCareerUI
