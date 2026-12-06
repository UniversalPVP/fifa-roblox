local CareerStyle = require(script.Parent.CareerStyle)
local Navigation = require(script.Parent.MenuNavigation)
local Theme = require(script.Parent.Theme)

local ManagerCareerUI = {}
ManagerCareerUI.__index = ManagerCareerUI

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
	gui.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	gui.BackgroundTransparency = 1
	gui.TextXAlignment = if centered then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	gui.TextTruncate = Enum.TextTruncate.AtEnd
	return place(gui, parent, x, y, width, height)
end

local function button(parent, name, text, x, y, width, height, primary, activate)
	local gui = Instance.new("TextButton")
	gui.Name, gui.Text, gui.TextSize = name, text, 16
	gui.Font = Enum.Font.GothamBold
	gui.TextColor3 = if primary then Theme.ink else Theme.ice
	gui.BorderSizePixel = 0
	CareerStyle.action(gui, primary)
	Navigation.bind(gui, activate)
	return place(gui, parent, x, y, width, height)
end

local function allow(gui, visible: boolean, enabled: boolean)
	gui.Visible, gui.Interactable, gui.Selectable = visible, enabled, enabled
	gui.TextTransparency = if enabled then 0 else 0.45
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
	self.root = surface(parent, "CarriereManager", 24, 8, 1070, 558, Theme.ink, 0.09)
	self.title = label(self.root, "Titre", "CARRIÈRE MANAGER", 24, 11, 698, 55, 39, Theme.ice, true)
	self.title.FontFace = CareerStyle.headingFont
	CareerStyle.surface(self.root, Theme.line)
	self.subtitle = label(self.root, "Saison", "", 25, 68, 1020, 24, 15, Theme.gray)
	surface(self.root, "Filet", 24, 105, 1022, 1, Theme.line, 0.24)

	local control = surface(self.root, "Club", 24, 125, 403, 405, Theme.panel, 0.07)
	CareerStyle.surface(control, Theme.line)
	self.clubColor = surface(control, "CouleurClub", 14, 14, 3, 83, Theme.mint, 0)
	self.clubCode = label(control, "CodeClub", "", 22, 18, 351, 28, 15, Theme.gold, true)
	self.clubName = label(control, "NomClub", "", 22, 48, 351, 49, 30, Theme.ice, true)
	self.clubName.FontFace = CareerStyle.headingFont
	self.actionTitle = label(control, "Action", "", 22, 120, 351, 28, 15, Theme.gray, true)
	self.fixture = label(control, "Rencontre", "", 22, 152, 351, 45, 28, Theme.ice, true)
	self.fixture.FontFace = CareerStyle.headingFont
	self.info = label(control, "Information", "", 22, 202, 351, 34, 16, Theme.gray)
	self.lastResult = label(control, "DernierResultat", "", 22, 250, 351, 32, 15, Theme.gray)
	self.previous = button(control, "ClubPrecedent", "‹", 22, 289, 46, 37, false, function()
		self:choose(-1)
	end)
	self.following = button(control, "ClubSuivant", "›", 77, 289, 46, 37, false, function()
		self:choose(1)
	end)
	self.entry = button(control, "CarriereAction", "Créer la carrière", 22, 345, 214, 42, true, function()
		self:advance()
	end)
	self.simulate = button(control, "Simuler", "Simuler", 246, 345, 130, 42, false, function()
		if self:canAct() and self.career and self.career.next then
			self.send("CareerSim")
		end
	end)

	local league = surface(self.root, "Championnat", 447, 125, 599, 405, Theme.panel, 0.07)
	CareerStyle.surface(league, Theme.line)
	self.league = league
	label(league, "TitreClassement", "CLASSEMENT", 17, 7, 563, 27, 16, Theme.mint, true)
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
		label(
			league,
			"Colonne" .. index,
			column[1],
			column[2],
			39,
			column[3],
			24,
			13,
			Theme.gray,
			true,
			index ~= 2
		)
	end
	self.rankRows = {}
	for index = 1, #self.clubs do
		local rowY = 65 + (index - 1) * 31
		local bg = surface(league, "Club" .. index, 9, rowY, 581, 30, Theme.raised, 0.48)
		CareerStyle.round(bg, 4)
		local values = { bg = bg }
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
				Theme.ice,
				i == 2 or i == #columns,
				i ~= 2
			)
		end
		self.rankRows[index] = values
	end
	label(league, "TitreCalendrier", "CALENDRIER DU CLUB", 17, 195, 563, 28, 15, Theme.mint, true)
	self.calendarRows = {}
	for index = 1, (#self.clubs - 1) * 2 do
		self.calendarRows[index] =
			label(league, "Journee" .. index, "", 17, 226 + (index - 1) * 26, 563, 25, 15, Theme.gray)
	end
	self:render()
	return self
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
	self.league.Visible = career ~= nil
	allow(self.previous, not career, canAct and not career)
	allow(self.following, not career, canAct and not career)
	allow(self.entry, true, canAct)
	allow(self.simulate, career ~= nil and career.next ~= nil, canAct and career ~= nil and career.next ~= nil)
	if not career then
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
		row.bg.BackgroundTransparency = if ownClub then 0.02 else if index % 2 == 0 then 0.48 else 0.76
		for i, value in values do
			row[i].Text = tostring(value)
			row[i].TextColor3 = if ownClub then Theme.gold else Theme.ice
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
			row.TextColor3 = if career.next and career.next.id == fixture.id then Theme.gold else Theme.gray
		end
	end
end

function ManagerCareerUI:update(careerSnapshot, isHost: boolean, status: string?)
	self.career, self.isHost = careerSnapshot, isHost
	self.waiting, self.unavailable = status == "loading", status == "unavailable"
	self:render()
end

return ManagerCareerUI
