local CareerStyle = require(script.Parent.CareerStyle)
local Grid = require(script.Parent.MenuGrid)
local MenuIcons = require(script.Parent.MenuIcons)
local Navigation = require(script.Parent.MenuNavigation)
local Palette = require(script.Parent.MenuPalette)

local ManagerCareerUI = {}
ManagerCareerUI.__index = ManagerCareerUI
local inset, gap = Grid.inset, Grid.gap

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

local Desk = require(script.Parent.ManagerDesk)
local paper, muted, signal = Palette.paper, Palette.muted, Palette.signal
local function badge(parent, x, y, size)
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency, image.Name, image.Interactable = 1, "Blason", false
	image.ScaleType = Enum.ScaleType.Fit
	return place(image, parent, x, y, size, size)
end

-- The minimum is in physical pixels, after both compact panel and page scales.
local function fit(text)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize, limit.MaxTextSize, limit.Parent = 1, text.TextSize, text
	text.TextTruncate = Enum.TextTruncate.None
	text.TextScaled = true
end
local function heading(parent, name, x, y, width, height, size)
	local text = label(parent, name, "", x, y, width, height, size, paper, true)
	text.FontFace = CareerStyle.headingFont
	return text
end

local function line(parent, y)
	surface(parent, "Filet", 24, y, 588, 1, Palette.rule, 0.6)
end

local function arrow(parent, name, x, y, step, callback)
	local b = button(parent, name, "", x, y, 44, 40, false, function()
		callback(step)
	end)
	MenuIcons.center(b, if step < 0 then "ChevronLeft" else "ChevronRight", 17, paper)
	return b
end

local function panel(self, name)
	local p = surface(self.root, name, 456, 104, 636, 416, Palette.slate, 0.05)
	local scale = Instance.new("UIScale")
	scale.Parent = p
	self.panels[p] = scale
	return p
end
local function makeChoice(self)
	local pick = panel(self, "Selection")
	self.pick = pick
	self.groupName = heading(pick, "Ligue", 24, 9, 588, 38, 23)
	label(pick, "Legende", "Choisissez un club", 24, 50, 365, 22, 15, muted, true)
	label(pick, "Niveau", "Niveau", 384, 50, 100, 22, 14, muted, true, true)
	label(pick, "Budget", "Budget initial", 486, 50, 126, 22, 14, muted, true, true)
	self.rows = {}
	for i = 1, self.config.LeagueSize do
		local y = 84 + (i - 1) * 76
		local row = button(pick, "Choix" .. i, "", 24, y, 588, 68, false, function()
			if self:canAct() and not self.career then
				self.selectedClub = self.config.Leagues[self.clubs[self.selectedClub].league].members[i]
				self:render()
			end
		end)
		row:SetAttribute("MenuButtonRole", "row")
		self.rows[i] = {
			button = row,
			crest = badge(row, 12, 8, 52),
			name = label(row, "Nom", "", 78, 5, 270, 32, 20, paper, true),
			style = label(row, "Style", "", 78, 35, 270, 24, 15, muted),
			level = label(row, "Niveau", "", 360, 0, 100, 68, 19, paper, true, true),
			funds = label(row, "Budget", "", 462, 0, 126, 68, 18, paper, true, true),
		}
		fit(self.rows[i].name)
	end
end

local function makeStandings(self)
	local board = panel(self, "Championnat")
	self.board = board
	self.tabs = {}
	for i, title in { "Classement", "Calendrier", "Préparer le match" } do
		self.tabs[i] = button(board, "Onglet" .. i, title, 24 + (i - 1) * 199, 18, 190, 42, false, function()
			self.tab = i
			self:render()
			if self.navigate then
				self.navigate(self.tabs[i])
			end
		end)
	end
	self.ranks = surface(board, "Classement", 0, 72, 636, 338, Palette.pine, 1)
	local columns = {
		{ "Place", 24, 48 },
		{ "Club", 126, 192 },
		{ "Gagnés", 318, 72 },
		{ "Nuls", 390, 60 },
		{ "Perdus", 450, 73 },
		{ "Points", 523, 89 },
	}
	for i, col in columns do
		label(self.ranks, "Titre" .. i, col[1], col[2], 4, col[3], 28, 14, muted, true, i ~= 2)
	end
	self.rankRows = {}
	for i = 1, self.config.LeagueSize do
		local row = surface(self.ranks, "Rang" .. i, 0, 38 + (i - 1) * 54, 636, 54, Palette.signal, 1)
		line(row, 0)
		local values = { bg = row, crest = badge(row, 78, 8, 38) }
		for j, col in columns do
			values[j] = label(
				row,
				"Donnee" .. j,
				"",
				col[2],
				0,
				col[3],
				54,
				if j == 2 then 17 else 18,
				paper,
				true,
				j ~= 2
			)
		end
		self.rankRows[i] = values
	end
	self.progress = label(self.ranks, "Progression", "", 24, 262, 588, 28, 17, signal, true)
	label(
		self.ranks,
		"Points",
		"Une victoire rapporte 3 points, un nul 1 point et une défaite 0.",
		24,
		291,
		588,
		24,
		15,
		muted
	)
	self.calendar = surface(board, "Calendrier", 0, 76, 636, 332, Palette.pine, 1)
	self.fixtures = {}
	for i = 1, (self.config.LeagueSize - 1) * 2 do
		local row = surface(self.calendar, "Journee" .. i, 0, (i - 1) * 54, 636, 54, Palette.signal, 1)
		line(row, 0)
		self.fixtures[i] = {
			bg = row,
			where = label(row, "Lieu", "", 24, 0, 152, 54, 15, muted, true),
			crest = badge(row, 181, 9, 36),
			team = label(row, "Adversaire", "", 230, 0, 222, 54, 17, paper, true),
			status = label(row, "Resultat", "", 454, 0, 156, 54, 16, signal, true, true),
		}
	end
	self.report = surface(board, "Rapport", 0, 76, 636, 332, Palette.pine, 1)
	local report = self.report
	self.opponent = badge(report, 24, 12, 72)
	self.enemy = heading(report, "Adversaire", 112, 14, 492, 36, 23)
	self.strategy = label(report, "Style", "", 112, 50, 490, 28, 16, muted)
	line(report, 99)
	label(report, "Joueur", "JOUEUR À SURVEILLER", 24, 117, 588, 24, 14, signal, true)
	self.star = label(report, "Menace", "", 24, 142, 588, 34, 19, paper, true)
	label(report, "Consigne", "CONSEIL DU STAFF", 24, 195, 588, 24, 14, signal, true)
	self.tip = label(report, "Conseil", "", 24, 220, 588, 34, 18, paper, true)
	button(report, "Preparer", "Adapter la composition", 24, 274, 268, 42, false, function()
		self:editSquad()
	end)
end

local function makeMarket(self)
	local market = panel(self, "Marche")
	self.market = market
	local function selector(field, x, y, w)
		for _, step in { -1, 1 } do
			arrow(market, field .. step, if step < 0 then x else x + w - 44, y, step, function(delta)
				if not self:canAct() then
					return
				end
				if field == "slot" then
					self.slot = (self.slot - 1 + delta) % self.config.SquadSize + 1
					self:scout(self.mode or 1)
				else
					repeat
						self.tradeClub = self.config.cycleTeam(self.tradeClub, delta, true)
					until self.tradeClub ~= self.career.club
					self.mode, self.notice, self.confirm = nil, nil, nil
					self:render()
				end
			end)
		end
		return label(market, field, "", x + 46, y, w - 92, 40, 16, paper, true, true)
	end
	self.candidate = selector("slot", 24, 15, 286)
	self.source = selector("tradeClub", 326, 15, 286)
	fit(self.source)
	fit(self.candidate)
	self.filters = {}
	for i, title in { "Meilleur niveau", "Jeune espoir", "Petit budget" } do
		self.filters[i] = button(
			market,
			"Recherche" .. i,
			title,
			24 + (i - 1) * 199,
			67,
			190,
			36,
			false,
			function()
				self:scout(i)
			end
		)
	end
	self.players = {}
	for i, title in { "QUITTE LE CLUB", "REJOINT LE CLUB" } do
		local x = if i == 1 then 24 else 326
		local color = if i == 1 then muted else signal
		self.players[i] = {
			crest = badge(market, x, 119, 38),
			club = label(market, "Club" .. i, title, x + 48, 115, 234, 22, 13, color, true),
			name = label(market, "Nom" .. i, "", x + 48, 134, 242, 30, 19, paper, true),
			bio = label(market, "Identite" .. i, "", x, 165, 286, 26, 15, muted),
			skills = label(market, "Profil" .. i, "", x, 192, 286, 26, 16, paper, true),
			value = label(market, "Valeur" .. i, "", x, 218, 286, 24, 15, muted),
		}
	end
	for _, box in self.players do
		fit(box.name)
		fit(box.bio)
	end
	line(market, 252)
	self.compare = label(market, "Bilan", "", 24, 258, 588, 30, 17, signal, true)
	self.quote = label(market, "Cout", "", 24, 290, 588, 26, 16, paper, true)
	self.note = label(market, "Precision", "", 24, 317, 588, 24, 15, muted)
	fit(self.compare)
	fit(self.note)
	self.buy = button(market, "Signer", "Examiner l’échange", 24, 354, 380, 46, true, function()
		if not self:canAct() or self.notice or not self.trading or os.clock() < (self.lock or 0) then
			return
		end
		if self.confirm then
			self.lock = os.clock() + 1
			self.confirm = nil
			self.send(
				"CareerTrade",
				{ target = self.tradeClub, slot = self.slot, revision = self.career.revision }
			)
		else
			self.confirm = true
		end
		self:render()
	end)
	self.cancel = button(market, "Annuler", "Retour", 414, 354, 198, 46, false, function()
		if self.confirm then
			self.confirm = false
			self:render()
		else
			self:marketView(false)
		end
	end)
end
function ManagerCareerUI.new(parent, config, send, getHomeClub, openSquad, navigate)
	local self = setmetatable({
		config = config,
		clubs = config.Clubs,
		send = send,
		getHomeClub = getHomeClub,
		openSquad = openSquad,
		navigate = navigate,
		waiting = true,
		panels = {},
		tab = 1,
		slot = 10,
		tradeClub = 1,
	}, ManagerCareerUI)
	local root = Instance.new("ScrollingFrame")
	root.Name = "CarriereManager"
	root.BackgroundColor3, root.BorderSizePixel, root.BackgroundTransparency = Palette.pine, 0, 0.05
	root.ScrollBarImageColor3, root.ScrollBarThickness = signal, 4
	root.ScrollingDirection, root.Selectable = Enum.ScrollingDirection.Y, false
	self.root = place(root, parent, 0, 0, Grid.pageWidth, 560)
	self.title = heading(root, "Titre", inset, 0, Grid.pageWidth, Grid.titleHeight, Grid.titleSize)
	self.subtitle = label(root, "Saison", "", inset, 56, Grid.pageWidth, 24, 16, muted)
	self.rule = surface(root, "Filet", inset, 88, Grid.pageWidth, 1, Palette.rule, 0.57)

	local control = surface(root, "Club", inset, 104, 400, 416, Palette.pine, 1)
	self.control = control
	self.crest = badge(control, 8, 4, 82)
	self.clubName = heading(control, "NomClub", 104, 8, 296, 42, 24)
	fit(self.clubName)
	self.clubInfo = label(control, "Championnat", "", 104, 48, 296, 26, 16, muted)
	surface(control, "Filet", gap, 98, 368, 1, Palette.rule, 0.62)
	self.actionTitle = label(control, "Action", "", gap, 113, 368, 24, 15, signal, true)
	self.fixture = heading(control, "Rencontre", gap, 139, 368, 44, 25)
	fit(self.fixture)
	self.info = label(control, "Information", "", gap, 186, 368, 28, 17, paper)
	self.lastResult = label(control, "DernierResultat", "", gap, 216, 368, 26, 15, muted)
	self.hint = label(control, "Precision", "", gap, 244, 368, 26, 15, muted)
	fit(self.hint)
	self.previous = arrow(control, "PaysPrecedent", 16, 286, -1, function(d)
		self:browse(d)
	end)
	self.country = label(control, "Pays", "", 64, 286, 136, 40, 17, paper, true, true)
	self.following = arrow(control, "PaysSuivant", 204, 286, 1, function(d)
		self:browse(d)
	end)
	self.group = button(control, "Division", "Division 1  ›", 256, 286, 128, 40, false, function()
		self:browse(0)
	end)
	self.entry = button(control, "CarriereAction", "Créer ma carrière", gap, 340, 216, 50, true, function()
		self:advance()
	end)
	self.simulate = button(control, "Simuler", "Simuler", 248, 340, 136, 50, false, function()
		if self:canAct() and self.career and self.career.next then
			self.send("CareerSim")
		end
	end)
	self.mercato = button(control, "Transferts", "Transferts", 16, 286, 176, 40, false, function()
		self:marketView(not self.trading)
	end)
	self.lineup = button(control, "Onze", "Composition", 208, 286, 176, 40, false, function()
		self:editSquad()
	end)
	makeChoice(self)
	makeStandings(self)
	makeMarket(self)
	self:layout(false)
	self:render()
	return self
end

function ManagerCareerUI:layout(compact, height)
	local viewport = if compact then math.max(432, height or 520) else 560
	if self.compact == compact and self.viewport == viewport then
		return
	end
	self.compact, self.viewport = compact, viewport
	local w = if compact then Grid.compactWidth else Grid.pageWidth
	local scale = if compact then (w - 2 * inset) / 636 else 1
	self.root.Size = UDim2.fromOffset(w, viewport)
	self.root.CanvasSize =
		UDim2.fromOffset(w, if compact then math.max(viewport, 464 + math.ceil(scale * 416) + inset) else viewport)
	self.root.ScrollingEnabled = compact
	self.root.ScrollBarThickness = if compact then 4 else 0
	self.root.CanvasPosition = Vector2.zero
	for _, h in { self.title, self.subtitle, self.rule } do
		h.Size = UDim2.fromOffset(w - inset * 2, h.Size.Y.Offset)
	end
	self.subtitle.Visible = not compact
	self.title.TextSize = if compact then 31 else Grid.titleSize
	self.rule.Position = UDim2.fromOffset(inset, if compact then 52 else 88)
	self.control.Position =
		UDim2.fromOffset(if compact then (w - 400) * 0.5 else inset, if compact then 56 else 104)
	for p, s in self.panels do
		p.Position = if compact then UDim2.fromOffset(inset, 464) else UDim2.fromOffset(456, 104)
		s.Scale = scale
	end
end

function ManagerCareerUI:canAct()
	return self.isHost == true and not self.waiting and not self.unavailable
end
function ManagerCareerUI:editSquad()
	if self.career and self:canAct() then
		self.confirm = nil
		self.openSquad(self.career)
	end
end
function ManagerCareerUI:browse(direction)
	if self.career or not self:canAct() then
		return
	end
	self.selectedClub = self.config.browseLeague(self.selectedClub, direction, direction == 0)
	self:render()
end
function ManagerCareerUI:advance()
	if not self:canAct() then
		return
	end
	if not self.career then
		self.send("CareerNew", { club = self.selectedClub })
	elseif self.career.complete then
		self.send("CareerSeason")
	elseif self.career.next then
		self.send("CareerPlay")
	end
end
function ManagerCareerUI:marketView(visible)
	if not self.career or not self:canAct() then
		return
	end
	self.trading, self.confirm = visible, nil
	if visible then
		self.tradeClub = self.config.cycleTeam(self.career.club, 1, true)
		self:scout(1)
	else
		self:render()
	end
	if self.compact then
		self.root.CanvasPosition =
			Vector2.new(0, if visible then self.root.AbsoluteCanvasSize.Y - self.root.AbsoluteWindowSize.Y else 0)
	end
	if self.navigate then
		self.navigate(if visible then self.filters[1] else self.mercato)
	end
end
function ManagerCareerUI:scout(mode)
	if not self.trading or not self:canAct() then
		return
	end
	local id = Desk.recruit(self.config, self.career, self.slot, mode)
	self.confirm, self.mode = nil, if id then mode else nil
	self.notice = if not id then "Aucune offre pour ce filtre. La recherche manuelle reste ouverte." else nil
	if id then
		self.tradeClub = id
	end
	self:render()
end

function ManagerCareerUI:showMarket(c)
	local own = self.config.player(c.club, self.slot, c.moves)
	local other = self.config.player(self.tradeClub, self.slot, c.moves)
	local fee = self.config.fee(own, other)
	local cash = Desk.cash
	self.source.Text = self.clubs[self.tradeClub].name
	self.candidate.Text = self.config.RoleNames[own.role] .. "  ·  " .. self.slot .. "/" .. self.config.SquadSize
	for i, b in self.filters do
		b:SetAttribute("MenuButtonSelected", self.mode == i)
		b.TextColor3 = if self.mode == i then signal else paper
	end
	for i, p in { own, other } do
		local box = self.players[i]
		MenuIcons.club(box.crest, self.clubs[if i == 1 then c.club else self.tradeClub])
		box.name.Text = p.name
		box.bio.Text =
			string.format("%s   ·   %d ans   ·   %s", self.config.Countries[p.nation], p.age, p.archetype)
		box.skills.Text = string.format("Niveau %d    ·    Potentiel %d", p.rating, p.potential)
		box.value.Text = "Valeur "
			.. cash(p.value)
			.. "   ·   "
			.. (if p.foot == "D" then "Pied droit" else "Pied gauche")
	end
	local allowed = fee <= c.budget and c.revision < 128
	self.compare.Text = Desk.compare(own, other)
	self.quote.Text = "Coût total  "
		.. cash(fee)
		.. "      ·      "
		.. (
			if fee <= c.budget
				then "Budget après échange  " .. cash(c.budget - fee)
				else "Il manque " .. cash(fee - c.budget)
		)
	self.note.Text = if self.confirm
		then "Vous cédez " .. own.name .. " et recrutez " .. other.name .. "."
		elseif self.notice then self.notice
		elseif self.mode == 2 then "Meilleur potentiel parmi les joueurs de 23 ans ou moins."
		elseif self.mode == 3 then "Meilleur niveau pour 15 % du budget au maximum."
		elseif self.mode == 1 then "Meilleur niveau accessible pour cet échange, frais inclus."
		else "Le coût inclut les frais du transfert et l’écart de valeur éventuel."
	self.buy.Text = if c.revision >= 128
		then "Limite d’échanges atteinte"
		elseif fee > c.budget then "Budget insuffisant"
		elseif self.confirm then "Confirmer pour " .. cash(fee)
		else "Échanger les deux joueurs"
	self.cancel.Text = if self.confirm then "Annuler" else "Retour au club"
	if self.notice then
		self.buy.Text = "Choisissez un autre filtre"
	end
	allow(self.buy, true, self:canAct() and allowed and not self.notice)
end

function ManagerCareerUI:showBoard(c)
	if c.complete and self.tab == 3 then
		self.tab = 1
	end
	for i, b in self.tabs do
		allow(b, true, i ~= 3 or not c.complete)
		b:SetAttribute("MenuButtonSelected", self.tab == i)
		b.TextColor3 = if self.tab == i then signal else paper
	end
	self.ranks.Visible, self.calendar.Visible, self.report.Visible = self.tab == 1, self.tab == 2, self.tab == 3
	if self.ranks.Visible then
		for i, r in c.standings do
			local row = self.rankRows[i]
			local own = r.club == c.club
			row.bg.BackgroundTransparency = if own then 0.87 else 1
			MenuIcons.club(row.crest, self.clubs[r.club])
			for j, v in { r.position, self.clubs[r.club].name, r.wins, r.draws, r.losses, r.points } do
				row[j].Text = tostring(v)
				row[j].TextColor3 = if own then signal else paper
			end
		end
		local r = c.standings[c.position]
		local diff = c.standings[1].points - r.points
		self.progress.Text = if r.played == 0
			then "La saison se joue en six matchs, aller et retour."
			elseif c.complete then "Champion   ·   " .. self.clubs[c.standings[1].club].name
			elseif diff == 0 then "Votre équipe est en tête ou à égalité de points."
			else string.format(
				"Il vous manque %d point%s pour égaler le leader.",
				diff,
				if diff == 1 then "" else "s"
			)
	elseif self.calendar.Visible then
		for _, f in c.fixtures do
			if not f.opponent then
				continue
			end
			local row = self.fixtures[f.round]
			local active = c.next and c.next.id == f.id
			row.bg.BackgroundTransparency = if active then 0.87 else 1
			row.where.Text =
				string.format("Journée %d  ·  %s", f.round, if f.clubAtHome then "Domicile" else "Extérieur")
			MenuIcons.club(row.crest, self.clubs[f.opponent])
			row.team.Text = self.clubs[f.opponent].name
			row.status.TextColor3 = if active then signal else muted
			if f.homeGoals then
				local a, b = f.homeGoals, f.awayGoals
				if not f.clubAtHome then
					a, b = b, a
				end
				row.status.Text = (if a > b then "Victoire" elseif a == b then "Nul" else "Défaite")
					.. "   "
					.. a
					.. " – "
					.. b
			else
				row.status.Text = if active then "Prochain match" else "À venir"
			end
		end
	elseif c.next then
		local team = self.clubs[c.next.opponent]
		MenuIcons.club(self.opponent, team)
		self.enemy.Text = team.name
		self.strategy.Text = team.style .. "   ·   " .. team.motto
		self.star.Text, self.tip.Text = Desk.report(self.config, team.id, c.moves)
	end
end
function ManagerCareerUI:render()
	local c = self.career
	local can = self:canAct()
	local club = self.clubs[if c then c.club else self.selectedClub or self.getHomeClub() or 1]
	if not club or club.national then
		club = self.clubs[1]
	end
	self.selectedClub = club.id
	local league = self.config.Leagues[club.league]
	self.pick.Visible = c == nil
	self.board.Visible = c ~= nil and not self.trading
	self.market.Visible = c ~= nil and self.trading == true
	self.mercato.Text = if self.market.Visible then "Retour au club" else "Transferts"
	self.title.Text = if self.market.Visible
		then "Marché des transferts"
		elseif c then "Bureau du manager"
		else "Choisir mon club"
	self.subtitle.Text = if self.market.Visible
		then "Choisissez un poste, puis comparez les offres des autres clubs."
		elseif c then club.groupName .. "   ·   " .. league.name .. "   ·   Saison " .. c.season
		else string.format(
			"%d clubs   ·   %d pays   ·   Sélectionnez une équipe pour découvrir son style et son budget.",
			self.config.ClubCount,
			#self.config.Countries
		)
	MenuIcons.club(self.crest, club)
	self.clubName.Text = club.name
	self.country.Visible = not c
	self.country.Text = club.country
	self.group.Text = "Division " .. league.division .. "  ›"
	self.clubInfo.Text = if c
		then "Budget disponible   " .. Desk.cash(c.budget)
		else club.groupName .. "   ·   Niveau " .. club.reputation
	for _, b in { self.previous, self.following, self.group } do
		allow(b, not c, not c and can)
	end
	for _, b in { self.mercato, self.lineup } do
		allow(b, c ~= nil, c ~= nil and can)
	end
	local play = c ~= nil and c.next ~= nil
	allow(self.entry, true, can)
	allow(self.simulate, play, play and can)
	self.entry.Size = UDim2.fromOffset(if play then 216 else 368, 50)
	if not c then
		self.groupName.Text = league.name .. "   ·   " .. league.country .. "   ·   Division " .. league.division
		for i, id in league.members do
			local side, row = self.clubs[id], self.rows[i]
			allow(row.button, true, can)
			row.button:SetAttribute("MenuButtonSelected", id == club.id)
			MenuIcons.club(row.crest, side)
			row.name.Text, row.style.Text = side.name, side.motto
			row.level.Text, row.funds.Text = tostring(side.reputation), side.budget .. " M€"
			row.name.TextColor3 = if id == club.id then signal else paper
		end
		self.actionTitle.Text = "STYLE DE JEU   /   " .. club.style
		self.fixture.Text = club.motto
		self.info.Text = "Stade   ·   " .. club.stadium
		self.lastResult.Text = "Budget de départ   ·   " .. club.budget .. " millions d’euros"
		self.hint.Text = if self.waiting
			then "Chargement de la sauvegarde…"
			elseif self.unavailable then "Sauvegarde temporairement indisponible"
			elseif not can then "Gestion réservée à l’hôte"
			else "Objectif   ·   Terminer dans les deux premiers"
		self.entry.Text = "Créer ma carrière"
		return
	end
	self.entry.Text = if c.complete then "Saison suivante" else "Jouer le match"
	self.actionTitle.Text = if c.complete
		then "SAISON TERMINÉE"
		else string.format(
			"JOURNÉE %d SUR %d    /    %s",
			c.round,
			c.totalRounds,
			if c.next.clubAtHome then "DOMICILE" else "EXTÉRIEUR"
		)
	self.fixture.Text = if c.complete
		then (if c.position == 1 then "Champion" else c.position .. "e place")
		else self.clubs[c.next.opponent].name
	self.info.Text = if c.complete
		then (if c.position <= c.objectiveRank then "Objectif atteint" else "Objectif manqué")
		else "Objectif   ·   Terminer dans les deux premiers"
	local f = c.lastResult
	local prev = c.history[#c.history]
	self.lastResult.Text = if f
		then string.format(
			"Dernier résultat   ·   %s   %d – %d   %s",
			self.clubs[f.home].code,
			f.homeGoals,
			f.awayGoals,
			self.clubs[f.away].code
		)
		elseif prev then "Tenant du titre   ·   " .. self.clubs[prev.champion].name
		else "Premier match de la saison"
	self.hint.Text = self.receipt
		or (
			if c.complete
				then "Vous gardez l’effectif pour la saison suivante."
				else "Simuler calcule le résultat sans jouer le match."
		)
	self.hint.TextColor3 = if self.receipt then signal else muted
	if self.market.Visible then
		self:showMarket(c)
	else
		self:showBoard(c)
	end
end

function ManagerCareerUI:update(c, isHost, status)
	local old = self.career
	local signed = c and old and c.club == old.club and c.revision > old.revision
	if signed then
		local p = self.config.player(c.club, self.slot, c.moves)
		self.receipt = p.name .. " rejoint votre effectif."
		self.trading, self.confirm, self.tab = false, nil, 1
		if self.compact then
			self.root.CanvasPosition = Vector2.zero
		end
	elseif not c or not old or c.round ~= old.round or c.season ~= old.season or c.complete ~= old.complete then
		self.receipt, self.confirm, self.trading = nil, nil, false
	end
	self.career, self.isHost = c, isHost
	self.waiting, self.unavailable = status == "loading", status == "unavailable"
	self:render()
	if signed and self.navigate then
		self.navigate(self.mercato)
	end
end
return ManagerCareerUI
