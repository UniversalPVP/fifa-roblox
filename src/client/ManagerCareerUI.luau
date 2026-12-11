local CareerStyle = require(script.Parent.CareerStyle)
local MenuIcons = require(script.Parent.MenuIcons)
local Navigation = require(script.Parent.MenuNavigation)
local Palette = require(script.Parent.MenuPalette)

local ManagerCareerUI = {}
ManagerCareerUI.__index = ManagerCareerUI
local marginInk = Palette.pine:Lerp(Palette.rule, 0.32)

local function place(gui, parent, x, y, width, height)
	gui.Position, gui.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
	gui.Parent = parent
	return gui
end

local function surface(parent, name, x, y, width, height, color, transparency)
	local frame = Instance.new("Frame")
	frame.Name, frame.BackgroundColor3, frame.BackgroundTransparency = name, color, transparency
	frame.BorderSizePixel = 0
	return place(frame, parent, x, y, width, height)
end

local function label(parent, name, text, x, y, width, height, size, color, bold, centered)
	local gui = Instance.new("TextLabel")
	gui.Name, gui.Text, gui.TextSize, gui.TextColor3 = name, text, size, color
	gui.Font = if bold then Enum.Font.BuilderSansBold else Enum.Font.BuilderSans
	gui.BackgroundTransparency = 1
	gui.TextXAlignment = if centered then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	gui.TextTruncate = Enum.TextTruncate.AtEnd
	return place(gui, parent, x, y, width, height)
end

local function button(parent, name, text, x, y, width, height, primary, activate)
	local gui = Instance.new("TextButton")
	gui.Name, gui.Text, gui.TextSize = name, text, 16
	gui.BorderSizePixel = 0
	CareerStyle.action(gui, primary)
	Navigation.bind(gui, activate)
	return place(gui, parent, x, y, width, height)
end

local function allow(gui, visible: boolean, enabled: boolean)
	gui.Visible, gui.Interactable, gui.Selectable = visible, enabled, enabled
	gui.TextTransparency = if enabled then 0 else 0.45
	local icon = gui:FindFirstChildWhichIsA("ImageLabel")
	if icon then
		icon.ImageTransparency = gui.TextTransparency
	end
end

local function scoreLine(fixture): string
	return if fixture.homeGoals ~= nil
		then string.format("%d  –  %d", fixture.homeGoals, fixture.awayGoals)
		else "–"
end

function ManagerCareerUI.new(parent, config, send, getHomeClub)
	local self = setmetatable(
		{ clubs = config.Clubs, send = send, getHomeClub = getHomeClub, waiting = true },
		ManagerCareerUI
	)
	local root = Instance.new("ScrollingFrame")
	root.Name = "CarriereManager"
	root.BorderSizePixel, root.BackgroundColor3, root.BackgroundTransparency = 0, Palette.pine, 0.53
	root.ScrollBarImageColor3, root.ScrollBarThickness = Palette.signal, 4
	root.ScrollingDirection, root.Selectable = Enum.ScrollingDirection.Y, false
	self.root = place(root, parent, 24, 8, 1070, 558)
	self.title = label(self.root, "Titre", "Carrière manager", 24, 11, 698, 62, 46, Palette.paper, true)
	self.title.FontFace = CareerStyle.headingFont
	CareerStyle.surface(self.root, Palette.signal)
	self.subtitle = label(self.root, "Saison", "", 25, 68, 1020, 24, 15, Palette.muted)
	self.headingRule = surface(self.root, "Filet", 24, 105, 1022, 1, Palette.rule, 0.57)

	local control = surface(self.root, "Club", 24, 125, 403, 405, Palette.pine, 1)
	self.control = control
	self.clubColor = surface(control, "CouleurClub", 0, 14, 4, 83, Palette.signal, 0)
	self.clubCode = label(control, "CodeClub", "", 19, 16, 360, 28, 15, Palette.muted, true)
	self.clubName = label(control, "NomClub", "", 19, 45, 360, 54, 37, Palette.paper, true)
	self.clubName.FontFace = CareerStyle.headingFont
	self.actionTitle = label(control, "Action", "", 22, 120, 351, 28, 15, Palette.signal, true)
	self.fixture = label(control, "Rencontre", "", 22, 152, 351, 45, 28, Palette.paper, true)
	self.fixture.FontFace = CareerStyle.headingFont
	self.info = label(control, "Information", "", 22, 202, 351, 34, 16, Palette.muted)
	self.lastResult = label(control, "DernierResultat", "", 22, 250, 351, 32, 15, Palette.muted)
	self.previous = button(control, "ClubPrecedent", "", 22, 289, 46, 37, false, function()
		self:choose(-1)
	end)
	MenuIcons.center(self.previous, "ChevronLeft", 18, Palette.paper)
	self.following = button(control, "ClubSuivant", "", 77, 289, 46, 37, false, function()
		self:choose(1)
	end)
	MenuIcons.center(self.following, "ChevronRight", 18, Palette.paper)
	self.entry = button(control, "CarriereAction", "Créer la carrière", 22, 345, 214, 42, true, function()
		self:advance()
	end)
	self.simulate = button(control, "Simuler", "Simuler", 246, 345, 130, 42, false, function()
		if self:canAct() and self.career and self.career.next then
			self.send("CareerSim")
		end
	end)

	local league = surface(self.root, "Championnat", 447, 125, 599, 405, Palette.paper, 0.03)
	self.league = league
	self.columnRule = surface(self.root, "ColonneClub", 427, 140, 1, 374, Palette.rule, 0.68)
	local tableTitle = label(league, "TitreClassement", "Classement", 17, 1, 563, 33, 25, Palette.pine, true)
	tableTitle.FontFace = CareerStyle.headingFont
	surface(league, "FiletClassement", 17, 37, 564, 1, Palette.pine, 0.57)
	local columns = {
		{ "#", 17, 26 },
		{ "Club", 57, 259 },
		{ "J", 321, 40 },
		{ "G", 365, 40 },
		{ "N", 409, 40 },
		{ "P", 453, 40 },
		{ "Diff.", 497, 40 },
		{ "Pts", 541, 40 },
	}
	for index, column in columns do
		label(league, "Colonne" .. index, column[1], column[2], 39, column[3], 24, 13, marginInk, true, index ~= 2)
	end
	self.rankRows = {}
	for index = 1, #self.clubs do
		local rowY = 65 + (index - 1) * 31
		local bg = surface(league, "Club" .. index, 12, rowY, 579, 30, Palette.signal, 1)
		local mark = surface(bg, "ClubActif", 0, 0, 2, 29, Palette.signal, 0)
		surface(bg, "Filet", 5, 29, 564, 1, Palette.pine, 0.8)
		local values = { bg = bg, mark = mark }
		for i, column in columns do
			values[i] = label(
				league,
				"Valeur" .. index .. "_" .. i,
				"–",
				column[2],
				rowY,
				column[3],
				30,
				15,
				Palette.pine,
				i == 2 or i == #columns,
				i ~= 2
			)
			if i ~= 2 then
				values[i].FontFace = Palette.readout
			end
		end
		self.rankRows[index] = values
	end
	local calendarTitle =
		label(league, "TitreCalendrier", "Calendrier du club", 17, 195, 563, 31, 24, Palette.pine, true)
	calendarTitle.FontFace = CareerStyle.headingFont
	self.calendarRows = {}
	for index = 1, (#self.clubs - 1) * 2 do
		self.calendarRows[index] =
			label(league, "Journee" .. index, "", 17, 226 + (index - 1) * 26, 563, 25, 15, marginInk)
	end
	self.clubList = surface(self.root, "ClubsDuChampionnat", 447, 125, 599, 317, Palette.paper, 0.03)
	local clubsTitle =
		label(self.clubList, "Titre", "Clubs du championnat", 17, 1, 563, 37, 25, Palette.pine, true)
	clubsTitle.FontFace = CareerStyle.headingFont
	surface(self.clubList, "Filet", 17, 46, 564, 1, Palette.pine, 0.57)
	self.clubListRows = {}
	for index, club in self.clubs do
		local y = 55 + (index - 1) * 57
		local row = surface(self.clubList, club.code, 17, y, 564, 56, Palette.signal, 1)
		surface(row, "Couleur", 0, 12, 4, 32, club.color, 0)
		surface(row, "Filet", 0, 55, 564, 1, Palette.pine, 0.8)
		label(row, "Code", club.code, 18, 0, 49, 56, 14, marginInk, true)
		local name = label(row, "Nom", club.name, 73, 0, 461, 56, 24, Palette.pine, true)
		name.FontFace = CareerStyle.headingFont
		self.clubListRows[index] = row
	end
	self.leagueScale = Instance.new("UIScale")
	self.leagueScale.Parent = self.league
	self.clubListScale = Instance.new("UIScale")
	self.clubListScale.Parent = self.clubList
	self:layout(false)
	self:render()
	return self
end

function ManagerCareerUI:layout(compact: boolean, height: number?)
	local viewportHeight = if compact then math.max(430, height or 520) else 558
	if self.compact == compact and self.layoutHeight == viewportHeight then
		return
	end
	self.compact, self.layoutHeight = compact, viewportHeight
	local width = if compact then 580 else 1070
	local inset = if compact then 21 else 24
	self.root.Size = UDim2.fromOffset(width, viewportHeight)
	self.root.Position = if compact then UDim2.fromOffset(0, 0) else UDim2.fromOffset(24, 8)
	self.root.CanvasSize = UDim2.fromOffset(width, if compact then 850 else viewportHeight)
	self.root.ScrollingEnabled = compact
	self.root.ScrollBarThickness = if compact then 4 else 0
	if not compact then
		self.root.CanvasPosition = Vector2.zero
	end

	self.title.Position, self.subtitle.Position = UDim2.fromOffset(inset, 11), UDim2.fromOffset(inset + 1, 68)
	self.title.Size = UDim2.fromOffset(if compact then 537 else 698, 62)
	self.subtitle.Size = UDim2.fromOffset(width - 2 * inset - 2, 24)
	self.headingRule.Position, self.headingRule.Size =
		UDim2.fromOffset(inset, 105), UDim2.fromOffset(width - 2 * inset, 1)
	self.columnRule.Visible = not compact
	self.control.Position = UDim2.fromOffset(inset, if compact then 112 else 125)
	self.actionTitle.Position = UDim2.fromOffset(22, if compact then 106 else 120)
	self.fixture.Position = UDim2.fromOffset(22, if compact then 136 else 152)
	self.info.Position = UDim2.fromOffset(22, if compact then 182 else 202)
	self.lastResult.Position = UDim2.fromOffset(22, if compact then 216 else 250)
	self.previous.Position = UDim2.fromOffset(22, if compact then 250 else 289)
	self.following.Position = UDim2.fromOffset(77, if compact then 250 else 289)
	self.entry.Position = UDim2.fromOffset(22, if compact then 294 else 345)
	self.simulate.Position = UDim2.fromOffset(246, if compact then 294 else 345)
	local sidePosition = if compact then UDim2.fromOffset(14, 463) else UDim2.fromOffset(447, 125)
	local scale = if compact then 0.92 else 1
	self.league.Position, self.clubList.Position = sidePosition, sidePosition
	self.leagueScale.Scale, self.clubListScale.Scale = scale, scale
end

function ManagerCareerUI:choose(direction: number)
	if self.career or not self:canAct() then
		return
	end
	local index = self.selectedClub or self.getHomeClub() or 1
	self.selectedClub = (index - 1 + direction) % #self.clubs + 1
	self:render()
end

function ManagerCareerUI:advance()
	if not self:canAct() then
		return
	end
	local career = self.career
	if not career then
		self.send("CareerNew", { club = self.selectedClub or self.getHomeClub() or 1 })
	elseif career.complete then
		self.send("CareerSeason")
	elseif career.next then
		self.send("CareerPlay")
	end
end

function ManagerCareerUI:canAct(): boolean
	return self.isHost == true and not self.waiting and not self.unavailable
end

function ManagerCareerUI:render()
	local career = self.career
	local canAct = self:canAct()
	local club = self.clubs[if career then career.club else self.selectedClub or self.getHomeClub() or 1]
	club = club or self.clubs[1]
	self.clubColor.BackgroundColor3 = club.color
	self.clubCode.Text, self.clubName.Text = club.city, club.name
	self.league.Visible, self.clubList.Visible = career ~= nil, career == nil
	allow(self.previous, not career, canAct and not career)
	allow(self.following, not career, canAct and not career)
	allow(self.entry, true, canAct)
	allow(self.simulate, career ~= nil and career.next ~= nil, canAct and career ~= nil and career.next ~= nil)
	if not career then
		for index, row in self.clubListRows do
			row.BackgroundTransparency = if self.clubs[index] == club then 0.83 else 1
		end
		self.subtitle.Text = "Championnat du Méridien   ·   Matchs aller et retour"
		self.actionTitle.Text, self.fixture.Text = "PRENDRE UN CLUB", "Choisir l’équipe"
		self.info.Text = if self.waiting
			then "Chargement de la sauvegarde…"
			elseif self.unavailable then "Sauvegarde temporairement indisponible"
			elseif canAct then "Objectif   ·   Terminer dans les deux premiers"
			else "Gestion réservée à l’hôte"
		self.lastResult.Text = ""
		self.entry.Text = "Créer la carrière"
		return
	end
	self.subtitle.Text = string.format("Championnat du Méridien   ·   Saison %d", career.season)
	local goal = string.format("Objectif   ·   Top %d", career.objectiveRank)
	if career.complete then
		self.entry.Text = "Saison suivante"
		self.actionTitle.Text = "SAISON TERMINÉE"
		self.fixture.Text = if career.position == 1
			then "Champion"
			else string.format("%dᵉ place", career.position)
		self.info.Text = goal .. (if career.position <= career.objectiveRank then " atteint" else " manqué")
	else
		local nextFixture = career.next
		self.entry.Text = "Jouer le match"
		self.actionTitle.Text = string.format("JOURNÉE %d / %d", career.round, career.totalRounds)
		self.fixture.Text = self.clubs[nextFixture.opponent].name
		self.info.Text = (if nextFixture.clubAtHome then "Domicile" else "Extérieur") .. "   ·   " .. goal
	end
	local latest, previousSeason = career.lastResult, career.history[#career.history]
	self.lastResult.Text = if latest
		then string.format(
			"Dernier match   ·   %s %s %s",
			self.clubs[latest.home].code,
			scoreLine(latest),
			self.clubs[latest.away].code
		)
		elseif previousSeason then string.format(
			"Saison %d   ·   Champion : %s",
			previousSeason.season,
			self.clubs[previousSeason.champion].code
		)
		else ""
	for index, row in self.rankRows do
		local rank = career.standings[index]
		local ownClub = rank.club == career.club
		local values = {
			rank.position,
			self.clubs[rank.club].name,
			rank.played,
			rank.wins,
			rank.draws,
			rank.losses,
			string.format("%+d", rank.difference),
			rank.points,
		}
		row.bg.BackgroundTransparency = if ownClub then 0.82 else 1
		row.mark.Visible = ownClub
		for i, value in values do
			row[i].Text = tostring(value)
			row[i].TextColor3 = if ownClub then Palette.pine else marginInk
		end
	end
	for _, fixture in career.fixtures do
		if fixture.opponent then
			local row = self.calendarRows[fixture.round]
			row.Text = string.format(
				"J%d     %s     %s     %s",
				fixture.round,
				self.clubs[fixture.home].code,
				scoreLine(fixture),
				self.clubs[fixture.away].code
			)
			row.TextColor3 = if career.next and career.next.id == fixture.id then Palette.pine else marginInk
		end
	end
end

function ManagerCareerUI:update(careerSnapshot, isHost: boolean, status: string?)
	self.career, self.isHost = careerSnapshot, isHost
	self.waiting, self.unavailable = status == "loading", status == "unavailable"
	self:render()
end

return ManagerCareerUI
