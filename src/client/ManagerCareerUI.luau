local CareerStyle = require(script.Parent.CareerStyle)
local Grid = require(script.Parent.MenuGrid)
local MenuIcons = require(script.Parent.MenuIcons)
local Navigation = require(script.Parent.MenuNavigation)
local Palette = require(script.Parent.MenuPalette)

local ManagerCareerUI = {}
ManagerCareerUI.__index = ManagerCareerUI
local marginInk = Palette.muted
local inset, gap = Grid.inset, Grid.gap
local leagueWidth, leagueHeight, rosterHeight = 636, 416, 304
local compactSideY = 432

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

function ManagerCareerUI.new(parent, config, send, getHomeClub, openSquad)
	local self = setmetatable(
		{ config = config, clubs = config.Clubs, send = send, getHomeClub = getHomeClub, waiting = true },
		ManagerCareerUI
	)
	local root = Instance.new("ScrollingFrame")
	root.Name = "CarriereManager"
	root.BorderSizePixel, root.BackgroundColor3, root.BackgroundTransparency = 0, Palette.pine, 0.08
	root.ScrollBarImageColor3, root.ScrollBarThickness = Palette.signal, 4
	root.ScrollingDirection, root.Selectable = Enum.ScrollingDirection.Y, false
	self.root = place(root, parent, 0, 0, Grid.pageWidth, 560)
	self.title = label(
		root,
		"Titre",
		"Carrière manager",
		inset,
		0,
		Grid.pageWidth,
		Grid.titleHeight,
		Grid.titleSize,
		Palette.paper,
		true
	)
	self.title.FontFace = CareerStyle.headingFont
	self.subtitle = label(root, "Saison", "", inset, 56, Grid.pageWidth, 24, 15, Palette.muted)
	self.headingRule = surface(root, "Filet", inset, 88, Grid.pageWidth, 1, Palette.rule, 0.57)

	local control = surface(root, "Club", inset, 104, 400, leagueHeight, Palette.pine, 1)
	self.control = control
	self.clubColor = surface(control, "CouleurClub", 0, 8, 4, 80, Palette.signal, 0)
	self.clubCode = label(control, "CodeClub", "", gap, 8, 368, 24, 15, Palette.muted, true)
	self.clubName = label(control, "NomClub", "", gap, 32, 368, 56, 37, Palette.paper, true)
	self.clubName.FontFace = CareerStyle.headingFont
	self.actionTitle = label(control, "Action", "", gap, 112, 368, 24, 15, Palette.signal, true)
	self.fixture = label(control, "Rencontre", "", gap, 136, 368, 48, 28, Palette.paper, true)
	self.fixture.FontFace = CareerStyle.headingFont
	self.info = label(control, "Information", "", gap, 192, 368, 32, 16, Palette.muted)
	self.lastResult = label(control, "DernierResultat", "", gap, 240, 368, 32, 15, Palette.muted)
	self.previous = button(control, "ClubPrecedent", "", gap, 288, 48, 40, false, function()
		self:choose(-1)
	end)
	MenuIcons.center(self.previous, "ChevronLeft", 18, Palette.paper)
	self.following = button(control, "ClubSuivant", "", gap + 56, 288, 48, 40, false, function()
		self:choose(1)
	end)
	MenuIcons.center(self.following, "ChevronRight", 18, Palette.paper)
	self.entry = button(control, "CarriereAction", "Créer la carrière", gap, 344, 216, 40, true, function()
		self:advance()
	end)
	self.simulate = button(control, "Simuler", "Simuler", gap + 216 + gap, 344, 136, 40, false, function()
		if self:canAct() and self.career and self.career.next then
			self.send("CareerSim")
		end
	end)

	local league = surface(root, "Championnat", 456, 104, leagueWidth, leagueHeight, Palette.slate, 0.06)
	self.league = league
	self.columnRule = surface(root, "ColonneClub", 440, 120, 1, 384, Palette.rule, 0.68)
	local tableTitle = label(league, "TitreClassement", "Classement", inset, 8, 588, 40, 25, Palette.paper, true)
	tableTitle.FontFace = CareerStyle.headingFont
	surface(league, "FiletClassement", inset, 48, 588, 1, Palette.rule, 0.42)
	local columns = {
		{ "#", 24, 32 },
		{ "Club", 72, 244 },
		{ "J", 324, 48 },
		{ "G", 372, 48 },
		{ "N", 420, 48 },
		{ "P", 468, 48 },
		{ "Diff.", 516, 48 },
		{ "Pts", 564, 48 },
	}
	for index, column in columns do
		label(league, "Colonne" .. index, column[1], column[2], 52, column[3], 24, 13, marginInk, true, index ~= 2)
	end
	self.rankRows = {}
	for index = 1, config.LeagueSize do
		local rowY = 80 + (index - 1) * 32
		local bg = surface(league, "Club" .. index, inset, rowY, 588, 32, Palette.signal, 1)
		local mark = surface(bg, "ClubActif", 0, 0, 2, 31, Palette.signal, 0)
		surface(bg, "Filet", 0, 31, 588, 1, Palette.rule, 0.7)
		local values = { bg = bg, mark = mark }
		for i, column in columns do
			values[i] = label(
				league,
				"Valeur" .. index .. "_" .. i,
				"–",
				column[2],
				rowY,
				column[3],
				32,
				15,
				Palette.paper,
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
		label(league, "TitreCalendrier", "Calendrier du club", inset, 216, 588, 32, 24, Palette.paper, true)
	calendarTitle.FontFace = CareerStyle.headingFont
	self.calendarRows = {}
	for index = 1, (config.LeagueSize - 1) * 2 do
		self.calendarRows[index] =
			label(league, "Journee" .. index, "", inset, 248 + (index - 1) * 24, 588, 24, 15, marginInk)
		self.calendarRows[index].FontFace = Palette.readout
	end
	self.clubList = surface(root, "ClubsDuChampionnat", 456, 104, leagueWidth, rosterHeight, Palette.slate, 0.06)
	local clubsTitle =
		label(self.clubList, "Titre", "Clubs du championnat", inset, 8, 588, 40, 25, Palette.paper, true)
	clubsTitle.FontFace = CareerStyle.headingFont
	surface(self.clubList, "Filet", inset, 48, 588, 1, Palette.rule, 0.42)
	self.clubListRows = {}
	for index = 1, config.LeagueSize do
		local club = self.clubs[index]
		local y = 56 + (index - 1) * 56
		local row = surface(self.clubList, club.code, inset, y, 588, 56, Palette.signal, 1)
		surface(row, "Couleur", 0, 12, 4, 32, club.color, 0)
		surface(row, "Filet", 0, 55, 588, 1, Palette.rule, 0.7)
		label(row, "Code", club.code, gap, 0, 48, 56, 14, marginInk, true)
		label(row, "Niveau", "", 366, 0, 214, 56, 15, marginInk, true).TextXAlignment = Enum.TextXAlignment.Right
		local name = label(row, "Nom", club.name, 72, 0, 292, 56, 23, Palette.paper, true)
		name.FontFace = CareerStyle.headingFont
		self.clubListRows[index] = row
	end
	self.group = button(control, "Division", "Championnat suivant  ›", gap + 112, 288, 256, 40, false, function()
		local index = self.selectedClub or self.getHomeClub() or 1
		local current = self.clubs[index].league or 1
		self.selectedClub = config.Leagues[current % #config.Leagues + 1].members[1]
		self:render()
	end)
	self.mercato = button(control, "Transferts", "Transferts", gap, 288, 176, 40, false, function()
		self.trading = not self.trading
		self:render()
		if self.compact then
			self.root.CanvasPosition = Vector2.new(0, if self.trading then compactSideY - 8 else 0)
		end
	end)
	self.lineup = button(control, "Onze", "Composition", gap + 192, 288, 176, 40, false, function()
		if self.career and self:canAct() then
			openSquad(self.career)
		end
	end)
	local market = surface(root, "Marche", 456, 104, leagueWidth, leagueHeight, Palette.slate, 0.04)
	self.market = market
	self.marketScale = Instance.new("UIScale")
	self.marketScale.Parent = market
	label(market, "Titre", "Échange de joueurs", inset, 6, 340, 46, 26, Palette.paper, true).FontFace =
		CareerStyle.headingFont
	self.funds = label(market, "Budget", "", 348, 6, 262, 46, 16, Palette.signal, true)
	self.funds.TextXAlignment = Enum.TextXAlignment.Right
	surface(market, "Filet", inset, 54, 588, 1, Palette.rule, 0.5)
	self.tradeClub, self.slot = 1, 10
	local function selector(key, y, limit)
		for _, step in { -1, 1 } do
			local side = button(
				market,
				key .. step,
				"",
				if step < 0 then inset else 564,
				y,
				48,
				44,
				false,
				function()
					repeat
						self[key] = (self[key] - 1 + step) % limit + 1
					until key ~= "tradeClub" or self[key] ~= self.career.club
					self:render()
				end
			)
			MenuIcons.center(side, if step < 0 then "ChevronLeft" else "ChevronRight", 18, Palette.paper)
		end
		return label(market, key, "", 84, y, 468, 44, 18, Palette.paper, true, true)
	end
	self.source = selector("tradeClub", 72, config.ClubCount)
	self.candidate = selector("slot", 128, config.SquadSize)
	self.acquisition = label(market, "Arrivee", "", inset, 190, 590, 32, 17, Palette.signal, true)
	self.departure = label(market, "Depart", "", inset, 230, 590, 32, 17, Palette.paper, true)
	self.quote = label(market, "Cout", "", inset, 274, 588, 40, 15, Palette.muted)
	self.buy = button(market, "Signer", "", inset, 336, 588, 52, true, function()
		if self.trading and self:canAct() and self.career and os.clock() > (self.lockTradeUntil or 0) then
			self.lockTradeUntil = os.clock() + 0.85
			self.send(
				"CareerTrade",
				{ target = self.tradeClub, slot = self.slot, revision = self.career.revision }
			)
		end
	end)
	self.leagueScale = Instance.new("UIScale")
	self.leagueScale.Parent = self.league
	self.clubListScale = Instance.new("UIScale")
	self.clubListScale.Parent = self.clubList
	self:layout(false)
	self:render()
	return self
end

function ManagerCareerUI:resizeCanvas()
	local compact = self.compact
	local width = if compact then Grid.compactWidth else Grid.pageWidth
	local sideHeight = if self.career then leagueHeight else rosterHeight
	local canvasHeight = if compact
		then compactSideY + math.ceil(sideHeight * self.leagueScale.Scale) + inset
		else self.layoutHeight
	self.root.CanvasSize = UDim2.fromOffset(width, math.max(self.layoutHeight, canvasHeight))
end

function ManagerCareerUI:layout(compact: boolean, height: number?)
	local viewportHeight = if compact then math.max(432, height or 520) else 560
	if self.compact == compact and self.layoutHeight == viewportHeight then
		return
	end
	self.compact, self.layoutHeight = compact, viewportHeight
	local width = if compact then Grid.compactWidth else Grid.pageWidth
	self.root.Size = UDim2.fromOffset(width, viewportHeight)
	self.root.ScrollingEnabled = compact
	self.root.ScrollBarThickness = if compact then 4 else 0
	if not compact then
		self.root.CanvasPosition = Vector2.zero
	end

	self.title.Size = UDim2.fromOffset(width - inset * 2, Grid.titleHeight)
	self.subtitle.Size = UDim2.fromOffset(width - inset * 2, 24)
	self.headingRule.Size = UDim2.fromOffset(width - inset * 2, 1)
	self.columnRule.Visible = not compact
	self.control.Size =
		UDim2.fromOffset(if compact then width - 2 * inset else 400, if compact then 312 else leagueHeight)
	self.actionTitle.Position = UDim2.fromOffset(gap, if compact then 96 else 112)
	self.fixture.Position = UDim2.fromOffset(gap, if compact then 120 else 136)
	self.fixture.Size = UDim2.fromOffset(368, if compact then 40 else 48)
	self.info.Position = UDim2.fromOffset(gap, if compact then 160 else 192)
	self.lastResult.Position = UDim2.fromOffset(gap, if compact then 192 else 240)
	self.previous.Position = UDim2.fromOffset(gap, if compact then 224 else 288)
	self.following.Position = UDim2.fromOffset(gap + 56, if compact then 224 else 288)
	self.group.Position = UDim2.fromOffset(gap + 112, if compact then 224 else 288)
	self.mercato.Position = self.previous.Position
	self.lineup.Position = UDim2.fromOffset(gap + 192, if compact then 224 else 288)
	self.entry.Position = UDim2.fromOffset(gap, if compact then 272 else 344)
	self.simulate.Position = UDim2.fromOffset(gap + 216 + gap, if compact then 272 else 344)
	local sidePosition = if compact then UDim2.fromOffset(inset, compactSideY) else UDim2.fromOffset(456, 104)
	local scale = if compact then (width - 2 * inset) / leagueWidth else 1
	self.market.Position, self.marketScale.Scale = sidePosition, scale
	self.league.Position, self.clubList.Position = sidePosition, sidePosition
	self.leagueScale.Scale, self.clubListScale.Scale = scale, scale
	self:resizeCanvas()
end

function ManagerCareerUI:choose(direction: number)
	if self.career or not self:canAct() then
		return
	end
	local index = self.selectedClub or self.getHomeClub() or 1
	self.selectedClub = (index - 1 + direction) % self.config.ClubCount + 1
	self:render()
end

function ManagerCareerUI:advance()
	if not self:canAct() then
		return
	end
	local career = self.career
	if not career then
		self.send("CareerNew", { club = self.selectedClub })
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
	if not club or club.national then
		club = self.clubs[1]
	end
	if not career then
		self.selectedClub = club.id
	end
	local league = self.config.Leagues[club.league]
	allow(self.group, not career, canAct and not career)
	allow(self.mercato, career ~= nil, canAct and career ~= nil)
	allow(self.lineup, career ~= nil, career ~= nil and canAct)
	self.market.Visible = career ~= nil and self.trading == true
	self.mercato.Text = if self.market.Visible then "Classement" else "Transferts"
	if self.market.Visible then
		if self.tradeClub == career.club then
			self.tradeClub = career.club % self.config.ClubCount + 1
		end
		local other = self.clubs[self.tradeClub]
		local a = self.config.player(career.club, self.slot, career.moves)
		local b = self.config.player(self.tradeClub, self.slot, career.moves)
		local fee = self.config.fee(a, b)
		self.funds.Text = string.format("Budget    %.1f M€", career.budget / 10)
		self.source.Text = other.country .. "   ·   " .. other.name
		self.candidate.Text = string.format("N° %d    ·    %s    ·    %s", self.slot, b.role, b.archetype)
		local function description(player)
			return string.format(
				"%s   ·   %s   ·   %d ans   ·   %d → %d   ·   %.1f M€",
				player.name,
				player.nationality,
				player.age,
				player.rating,
				player.potential,
				player.value / 10
			)
		end
		self.acquisition.Text = "Arrivée     " .. description(b)
		self.departure.Text = "Départ     " .. description(a)
		self.quote.Text = string.format(
			"Différence de valeur et indemnité   ·   %.1f M€    /    Note → potentiel",
			fee / 10
		)
		local affordable = fee <= career.budget and career.revision < 128
		self.buy.Text = if affordable
			then string.format("Confirmer l’échange   ·   %.1f M€", fee / 10)
			elseif career.revision >= 128 then "Limite des échanges atteinte"
			else "Budget insuffisant"
		allow(self.buy, true, canAct and affordable)
	end
	self.clubColor.BackgroundColor3 = club.color
	self.clubCode.Text, self.clubName.Text = club.city, club.name
	self.league.Visible, self.clubList.Visible = career ~= nil and not self.trading, career == nil
	self:resizeCanvas()
	allow(self.previous, not career, canAct and not career)
	allow(self.following, not career, canAct and not career)
	allow(self.entry, true, canAct)
	allow(self.simulate, career ~= nil and career.next ~= nil, canAct and career ~= nil and career.next ~= nil)
	if not career then
		for index, row in self.clubListRows do
			local entry = self.clubs[league.members[index]]
			row.Couleur.BackgroundColor3 = entry.color
			row.Code.Text, row.Nom.Text = entry.code, entry.name
			row.Niveau.Text = entry.style .. "   ·   " .. entry.reputation
			local chosen = entry == club
			row.BackgroundTransparency = if chosen then 0.86 else 1
			row.Nom.TextColor3 = if chosen then Palette.signal else Palette.paper
		end
		self.subtitle.Text = club.groupName .. "   ·   Matchs aller et retour"
		self.actionTitle.Text, self.fixture.Text = "PRENDRE UN CLUB", "Choisir l’équipe"
		self.info.Text = if self.waiting
			then "Chargement de la sauvegarde…"
			elseif self.unavailable then "Sauvegarde temporairement indisponible"
			elseif canAct then "Objectif   ·   Terminer dans les deux premiers"
			else "Gestion réservée à l’hôte"
		self.lastResult.Text = string.format("%s   ·   Budget %d M€", club.stadium, club.budget)
		self.entry.Text = "Créer la carrière"
		return
	end
	self.subtitle.Text = string.format("%s   ·   Saison %d", club.groupName, career.season)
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
			row[i].TextColor3 = if ownClub then Palette.paper else marginInk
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
			row.TextColor3 = if career.next and career.next.id == fixture.id then Palette.signal else marginInk
		end
	end
end

function ManagerCareerUI:update(careerSnapshot, isHost: boolean, status: string?)
	self.career, self.isHost = careerSnapshot, isHost
	self.waiting, self.unavailable = status == "loading", status == "unavailable"
	self:render()
end

return ManagerCareerUI
