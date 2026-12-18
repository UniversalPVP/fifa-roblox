local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.PleinAxe

local Studio = require(script.Parent.PlayerStudio)
local Identity = require(Shared.PlayerIdentity)
local Rules = require(Shared.PlayerCareerRules)
local CareerStyle = require(script.Parent.CareerStyle)
local Grid = require(script.Parent.MenuGrid)
local MenuIcons = require(script.Parent.MenuIcons)
local Navigation = require(script.Parent.MenuNavigation)
local Palette = require(script.Parent.MenuPalette)

local PlayerCareerUI = {}
PlayerCareerUI.__index = PlayerCareerUI
local fieldColor = Palette.pine:Lerp(Palette.rule, 0.21)
local inset, gap = Grid.inset, Grid.gap
local tabWidth, tabSpacing, tabBottom = 160, 168, 64
local panelHeight = 488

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

local function fitTitle(gui: TextLabel, minimum: number?)
	gui.TextScaled = true
	local fit = Instance.new("UITextSizeConstraint")
	fit.MinTextSize, fit.MaxTextSize, fit.Parent = minimum or 14, gui.TextSize, gui
end

local function button(parent, name, content, handler, primary, role)
	local gui = styleText(
		Instance.new("TextButton"),
		name,
		content,
		15,
		if primary then Palette.pine else Palette.paper,
		true
	)
	CareerStyle.action(gui, primary == true, role)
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
	gui.BackgroundColor3, gui.BackgroundTransparency = Palette.pine, 0.11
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
	local right = frame(parent, "Joueur", Palette.pine, 1)
	CareerStyle.surface(right, Palette.signal)
	right.ClipsDescendants = true
	self.previewPanel = right
	self.previewStage = frame(right, "Apercu", Palette.pine, 1)
	local info = frame(right, "Identite", Palette.pine, 0.03)
	self.previewInfo = info
	self.previewBadge = label(info, "Club", "", 14, Palette.muted, true)
	self.previewBadge.TextXAlignment = Enum.TextXAlignment.Center
	self.crest = MenuIcons.center(self.previewBadge, "ClubVES", 33, Palette.paper)
	self.previewStripe = frame(info, "CouleurClub", Palette.signal)
	self.previewNumber = display(info, "Dossard", "", 39, Palette.signal)
	self.previewNumber.TextXAlignment = Enum.TextXAlignment.Center
	self.previewName = display(info, "Nom", "", 27, Palette.paper)
	self.previewName.TextTruncate = Enum.TextTruncate.None
	fitTitle(self.previewName, 8)
	self.previewRole = label(info, "Profil", "", 14, Palette.muted)
end

function PlayerCareerUI:changeChoice(field, options, delta)
	if not self:canAct() or (field == "club" and self.career) then
		return
	end
	if field == "number" then
		self.draft.number = (self.draft.number - 1 + delta) % 99 + 1
	elseif field == "club" then
		self.draft.club = self.cycleClub(self.draft.club, delta, true)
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
	self.country = button(editor, "Pays", "Pays suivant  ›", function()
		if self:canAct() and not self.career then
			self.draft.club = self.browseLeague(self.draft.club, 1, false)
			self:render()
		end
	end)
	self.country.TextSize = 13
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
	self.studioButton = button(editor, "Apparence", "Personnaliser le joueur", function()
		self.studio:start()
	end)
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
	local matchup = frame(dashboard, "Affiche", Palette.slate, 0.03)
	CareerStyle.surface(matchup, Palette.signal)
	self.matchup = matchup
	self.season = label(matchup, "Saison", "", 14, Palette.muted, true)
	self.homeTeam = display(matchup, "Domicile", "", 27, Palette.paper)
	self.awayTeam = display(matchup, "Exterieur", "", 27, Palette.paper)
	fitTitle(self.homeTeam)
	fitTitle(self.awayTeam)
	self.awayTeam.TextXAlignment = Enum.TextXAlignment.Right
	self.fixtureMarker = display(matchup, "Rencontre", "VS", 19, Palette.signal)
	self.fixtureMarker.TextXAlignment = Enum.TextXAlignment.Center
	self.homeStripe = frame(matchup, "CouleurDomicile", Palette.signal)
	self.awayStripe = frame(matchup, "CouleurExterieur", Palette.rule)
	local goal = frame(dashboard, "Objectif", Palette.pine, 1)
	CareerStyle.surface(goal, Palette.rule)
	self.goalPanel = goal
	local goalIcon = MenuIcons.mount(goal, "Target", gap, 0, 24, Palette.signal)
	goalIcon.Position, goalIcon.AnchorPoint = UDim2.new(0, gap, 0.5, 0), Vector2.new(0, 0.5)
	self.objectiveTitle = label(goal, "Titre", "Objectif du prochain match", 13, Palette.muted, true)
	self.objective = display(goal, "Cible", "", 22, Palette.paper)
	local review = frame(dashboard, "DernierMatch", Palette.pine, 1)
	CareerStyle.surface(review, Palette.rule)
	self.review = review
	local reviewIcon = MenuIcons.mount(review, "Stats", gap, 0, 24, Palette.muted)
	reviewIcon.Position, reviewIcon.AnchorPoint = UDim2.new(0, gap, 0.5, 0), Vector2.new(0, 0.5)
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
	end, false, "tab")
	self.progressTab = button(hub, "OngletProgression", "Progression", function()
		self:selectTab("progress")
	end, false, "tab")
	self.tabRule = line(hub, "Separateur", 14, 52, 660)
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

function PlayerCareerUI.new(parent, config, send, getHomeClub, onNavigate, present)
	local self = setmetatable({
		clubs = config.Clubs,
		cycleClub = config.cycleTeam,
		browseLeague = config.browseLeague,
		send = send,
		getHomeClub = getHomeClub,
		onNavigate = onNavigate,
		present = present,
		status = "loading",
		draft = Identity.defaults(),
		active = false,
		tab = "match",
		choices = {},
	}, PlayerCareerUI)
	self.heading = display(parent, "Titre", "Carrière joueur", Grid.titleSize, Palette.paper)
	self.headingLine = line(parent, "Soulignement", 0, 61, 1116)
	buildPreview(self, parent)
	buildEditor(self, parent)
	self.studio =
		Studio.new(self, parent, { button = button, label = label, frame = frame, place = place, page = page })
	buildHub(self, parent)
	self:layout(false)
	self:render()
	return self
end

local function layoutPreview(self, compact, width, available)
	local w, h = if compact then width else width - 728, if compact then 160 else available
	place(self.previewPanel, if compact then 0 else 728, 72, w, h)
	if compact then
		place(self.previewStage, inset, 0, 172, h)
		place(self.previewInfo, 212, inset, w - 228, 112)
	else
		place(self.previewStage, 0, 0, w, h - 96)
		place(self.previewInfo, 0, h - 96, w, 96)
	end
	local infoWidth = self.previewInfo.Size.X.Offset
	local infoHeight = self.previewInfo.Size.Y.Offset
	place(self.previewStripe, 0, 0, infoWidth, 2)
	place(self.previewNumber, gap, (infoHeight - 64) / 2, 56, 44)
	place(self.previewBadge, gap, (infoHeight - 64) / 2 + 50, 56, 20)
	place(self.previewName, 88, (infoHeight - 56) / 2, infoWidth - 104, 32)
	place(self.previewRole, 88, (infoHeight - 56) / 2 + 32, infoWidth - 104, 24)
end

local function layoutEditor(self, width)
	local inner = width - 2 * inset
	place(self.editorTitle, inset, 8, inner - 238, 40)
	place(self.studioButton, width - inset - 220, 10, 220, 36)
	place(self.nameLabel, inset, 48, inner, 24)
	place(self.name, inset, 72, inner - 128 - gap, 40)
	place(self.nameFocus, width - inset - 128, 72, 128, 40)
	place(self.editorRule, inset, 120, inner, 1)
	place(self.profileTitle, inset, 128, inner, 24)
	local column = (inner - gap) / 2
	for index, field in editorFields do
		local entry = self.choices[field[1]]
		local x = inset + (index - 1) % 2 * (column + gap)
		local y = 152 + ((index - 1) // 2) * 60
		place(entry.title, x, y, column, 24)
		if index == 1 then
			place(self.country, x + column - 108, y - 3, 108, 25)
		end
		place(entry.back, x, y + 24, 40, 32)
		place(entry.value, x + 48, y + 24, column - 96, 32)
		place(entry.next, x + column - 40, y + 24, 40, 32)
	end
	place(self.editorNotice, inset, 400, inner, 24)
	place(self.confirm, inset, 432, 216, 40)
	place(self.cancel, inset + 216 + gap, 432, 176, 40)
end

local function layoutMatchTab(self, width)
	place(self.dashboard, inset, 80, width, 328)
	place(self.matchup, 0, 0, width, 104)
	place(self.season, gap, 8, width - 2 * gap, 24)
	local teamWidth = width / 2 - gap - 40
	place(self.homeTeam, gap, 40, teamWidth, 40)
	place(self.awayTeam, width - gap - teamWidth, 40, teamWidth, 40)
	place(self.fixtureMarker, width / 2 - 24, 40, 48, 40)
	place(self.homeStripe, gap, 88, 48, 3)
	place(self.awayStripe, width - gap - 48, 88, 48, 3)
	place(self.goalPanel, 0, 120, width, 64)
	place(self.objectiveTitle, 56, 8, width - 72, 20)
	place(self.objective, 56, 28, width - 72, 28)
	place(self.review, 0, 200, width, 72)
	place(self.reviewTitle, 56, 8, width - 72, 16)
	place(self.last, 56, 24, width - 72, 24)
	place(self.lastHint, 56, 48, width - 72, 16)
	place(self.tacticalHelp, 0, 280, width, 40)
end

local function layoutProgressTab(self, width)
	place(self.progression, inset, 80, width, 320)
	local half = width / 2
	place(self.level, 0, 0, half, 32)
	place(self.points, half, 0, half, 32)
	place(self.xpCaption, 0, 32, width, 24)
	place(self.xpTrack, 0, 56, width, 8)
	local trackStart = Grid.snap(width * 0.33)
	local valueStart = width - 128
	for index, ability in Rules.Abilities do
		local entry = self.upgrades[ability[1]]
		place(entry.row, 0, 80 + (index - 1) * 32, width, 32)
		place(entry.title, 8, 0, trackStart - 16, 32)
		place(entry.track, trackStart, 13, valueStart - trackStart - gap, 6)
		place(entry.value, valueStart, 0, 80, 32)
		place(entry.control, width - 32, 2, 32, 28)
	end
	place(self.statRule, 0, 248, width, 1)
	place(self.statHeading, 0, 256, width, 24)
	for index, stat in tracked do
		local entry = self.stats[stat[1]]
		local x = math.round((index - 1) * width / #tracked)
		local column = math.round(index * width / #tracked) - x
		entry.label.TextXAlignment, entry.value.TextXAlignment =
			Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
		place(entry.label, x, 280, column, 16)
		place(entry.value, x, 296, column, 24)
	end
end

function PlayerCareerUI:layout(compact: boolean, height: number?, wideTouch: boolean?)
	local width = if compact then Grid.compactWidth else Grid.pageWidth
	local viewportHeight = if wideTouch
		then height or Grid.pageHeight
		elseif compact then math.max(432, height or 520)
		else Grid.pageHeight
	if self.layoutWidth == width and self.layoutHeight == viewportHeight then
		return
	end
	self.layoutWidth, self.layoutHeight = width, viewportHeight
	local column = if compact then width else 704
	local y = if compact then 248 else 72
	local available = if compact or wideTouch then math.min(panelHeight, viewportHeight - y) else panelHeight
	place(self.heading, inset, 0, width - 2 * inset, Grid.titleHeight)
	place(self.headingLine, inset, Grid.headerRule, width - 2 * inset, 1)
	layoutPreview(self, compact, width, available)
	for _, scroller in { self.editor, self.hub } do
		place(scroller, 0, y, column, available)
		scroller.CanvasSize = UDim2.fromOffset(column, panelHeight)
		scroller.ScrollingEnabled = available < panelHeight
		scroller.ScrollBarThickness = if available < panelHeight then 4 else 0
	end
	layoutEditor(self, column)
	-- The workshop has an extra row of categories and two rows of tools on touch.
	-- Let it use the remaining portrait space instead of the shorter identity form.
	self.studio:layout(compact, column, y, if compact then math.min(629, viewportHeight - y) else available)
	place(self.matchTab, inset, 16, tabWidth, 40)
	place(self.progressTab, inset + tabSpacing, 16, tabWidth, 40)
	place(self.tabRule, inset, tabBottom, column - 2 * inset, 1)
	layoutMatchTab(self, column - 2 * inset)
	layoutProgressTab(self, column - 2 * inset)
	place(self.hubNotice, inset, 408, column - 2 * inset, 24)
	place(self.play, inset, 440, 216, 40)
	place(self.modify, inset + 216 + gap, 440, 176, 40)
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
	local data = if self.studio.open and self.studio.comparing
		then self.studio.backup
		elseif self.editor.Visible or self.studio.open then self.draft
		else self.career.identity
	local name = Identity.cleanName(data.name) or Identity.FallbackName
	local club = self.clubs[data.club]
	local number = string.format("%02d", data.number)
	self.previewName.Text = name
	self.previewNumber.Text = number
	MenuIcons.club(self.crest, club)
	self.previewBadge.Text, self.previewStripe.BackgroundColor3 =
		if self.crest.Visible then "" else club.code, club.color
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
	key ..= "/" .. (data.design or "classic") .. "/" .. (data.equipment or "11111") .. "/" .. (if self.studio.open
		then self.studio.outfit
		else 0)
	if self.studio.open and self.studio.bare then
		key ..= "/bare"
	end
	if self.active and key ~= self.previewKey then
		self.previewKey = key
		local appearance = table.clone(data)
		appearance.name = name
		local actor = Identity.actor(appearance)
		if self.studio.open then
			self.studio:decorate(actor)
		end
		self.present(actor, self.previewStage)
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
	self.choices.club.title.Text = "Club  ·  " .. self.clubs[data.club].country
	self.country.Visible = not self.career
	enabled(self.country, active and not self.career)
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
	enabled(self.studioButton, active)
	self.confirm.Text = if self.career then "Sauvegarder le joueur" else "Créer ma carrière"
	self.cancel.Visible = self.career ~= nil
	enabled(self.confirm, active)
	enabled(self.cancel, active)
end

function PlayerCareerUI:renderHub(active)
	local career, schedule = self.career, self.career.schedule
	local matchTab = self.tab == "match"
	self.dashboard.Visible, self.progression.Visible = matchTab, not matchTab
	self.matchTab.TextColor3, self.progressTab.TextColor3 =
		if matchTab then Palette.signal else Palette.paper, if matchTab then Palette.paper else Palette.signal
	self.matchTab:SetAttribute("MenuButtonSelected", matchTab)
	self.progressTab:SetAttribute("MenuButtonSelected", not matchTab)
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
	local compact = self.layoutWidth == Grid.compactWidth
	self.entry = if self.studio.open
		then self.studio.tabs[self.studio.group]
		elseif editing then (if compact then self.nameFocus else self.confirm)
		elseif compact then (if self.tab == "match" then self.matchTab else self.progressTab)
		else self.play
end

function PlayerCareerUI:render(refreshNavigation, focus)
	local editing = self.editing or not self.career
	self.editor.Visible, self.hub.Visible = editing and not self.studio.open, not editing
	self.studio:toggle(editing and self.studio.open == true)
	self.heading.Text = if self.studio.open then "Atelier du joueur" else "Carrière joueur"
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
	if not active then
		self.studio:releasePointer()
	end
	if active then
		self:renderPreview()
	end
end

return PlayerCareerUI
