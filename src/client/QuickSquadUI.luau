-- The pitch remains live while editing. Only the player details and the tactics
-- strip give way to the catalogue. Never write into a club or the saved array.
local QuickSquad = require(game:GetService("ReplicatedStorage").PleinAxe.QuickSquad)
local Style = require(script.Parent.CareerStyle)
local Grid = require(script.Parent.MenuGrid)
local Icons = require(script.Parent.MenuIcons)
local Navigation = require(script.Parent.MenuNavigation)
local Palette = require(script.Parent.MenuPalette)

local Editor = {}
Editor.__index = Editor

local PAGE = 6
local roleGroups = { "Postes", "Défense", "Milieu", "Attaque" }
local groupByRole = { DC = 2, DG = 2, DD = 2, MDC = 3, MC = 3, MD = 3, MG = 3, MOC = 3, AG = 4, AD = 4, BU = 4 }
local paper, signal, muted = Palette.paper, Palette.signal, Palette.muted

local function place(gui, x, y, w, h)
	gui.Position, gui.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	return gui
end

local function surface(parent, name)
	local gui = Instance.new("Frame")
	gui.Name, gui.BackgroundColor3, gui.BorderSizePixel = name, Palette.pine, 0
	gui.Visible, gui.Parent = false, parent
	Style.surface(gui, signal)
	return gui
end

local function label(parent, name, size, color, x, y, w, h)
	local gui = Instance.new("TextLabel")
	gui.Name, gui.Text, gui.BackgroundTransparency = name, "", 1
	gui.FontFace, gui.TextSize, gui.TextColor3 = Palette.label, size, color
	gui.TextXAlignment, gui.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
	gui.Interactable, gui.Parent = false, parent
	return place(gui, x, y, w, h)
end

local function button(parent, name, title, action, role)
	local gui = Instance.new("TextButton")
	gui.Name, gui.Text, gui.BorderSizePixel = name, title, 0
	Style.action(gui, role == "primary", role)
	if role ~= "primary" then
		gui.BackgroundColor3, gui.BackgroundTransparency = Palette.slate, if role == "row" then 0.3 else 0.1
	end
	gui.Parent = parent
	Navigation.bind(gui, action)
	return gui
end

-- Ignore accent marks, punctuation and spaces on both sides. The query stays
-- in the local TextBox. Only catalogue ids can reach the save callback.
local function fold(s)
	return (utf8.nfdnormalize(s):lower():gsub("[\204\205][\128-\191]", ""):gsub("[%s%p]", ""))
end

function Editor.new(parent, config, navigate, refresh, finish)
	local self = setmetatable({
		config = config,
		navigate = navigate,
		refresh = refresh,
		finish = finish,
		rows = {},
		tabs = {},
		matches = {},
		searchKeys = {},
		catalog = table.clone(QuickSquad.catalog(config)),
	}, Editor)
	-- Prefer the featured legends as supplied by the catalogue; use ratings
	-- to make the much longer list of active players manageable on a gamepad.
	local curatedOrder = {}
	for index, entry in self.catalog do
		if entry.legend then
			curatedOrder[entry] = index
		end
	end
	table.sort(self.catalog, function(a, b)
		if a.legend and b.legend then
			return curatedOrder[a] < curatedOrder[b]
		end
		if (a.legend == true) ~= (b.legend == true) then
			return a.legend == true
		end
		if a.rating ~= b.rating then
			return a.rating > b.rating
		end
		if a.name ~= b.name then
			return a.name < b.name
		end
		return a.id < b.id
	end)
	self.panel = surface(parent, "Recrutement")
	self.footer = surface(parent, "ValidationEquipe")
	self:buildSearch()
	self:buildResults()
	self:buildFooter()
	return self
end

function Editor:buildSearch()
	local panel = self.panel
	local query = Instance.new("TextBox")
	query.Name, query.Text = "Recherche", ""
	query.PlaceholderText, query.PlaceholderColor3 = "Joueur ou club…", muted
	query.FontFace, query.TextSize, query.TextColor3 = Palette.label, 17, paper
	query.BackgroundColor3, query.BorderSizePixel = Palette.slate, 0
	query.TextXAlignment, query.ClearTextOnFocus, query.Selectable = Enum.TextXAlignment.Left, false, false
	Style.round(query, 5)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight, padding.Parent = UDim.new(0, 10), UDim.new(0, 8), query
	place(query, 12, 12, 206, 38).Parent = panel
	self.query = query
	self.search = button(panel, "Chercher", "Chercher", function()
		query:CaptureFocus()
	end)
	place(self.search, 224, 12, 82, 38)
	local clear = button(panel, "Effacer", "", function()
		query.Text = ""
		self.navigate(self.search)
	end, "icon")
	Icons.center(place(clear, 312, 12, 40, 38), "X", 17, muted)
	query:GetPropertyChangedSignal("Text"):Connect(function()
		if self.ids then
			self:filter()
		end
	end)
	query.FocusLost:Connect(function(entered)
		if self.ids and entered then
			self:focusResults()
		end
	end)
	for i, title in { "Tous", "Actuels", "Légendes" } do
		local tab = button(panel, "Periode" .. i, title, function()
			self.period = i
			self:filter()
		end, "tab")
		tab.TextSize = 15
		self.tabs[i] = place(tab, ({ 12, 73, 146 })[i], 57, ({ 55, 67, 88 })[i], 34)
	end
	self.role = button(panel, "Poste", "", function()
		self.group = self.group % #roleGroups + 1
		self:filter()
	end, "secondary")
	place(self.role, 240, 57, 112, 34)
	self.role.TextSize = 15
end

function Editor:buildResults()
	for i = 1, PAGE do
		local control = button(self.panel, "Candidat" .. i, "", function()
			local entry = self.matches[(self.page - 1) * PAGE + i]
			if entry then
				self:assign(entry)
			end
		end, "row")
		place(control, 12, 100 + (i - 1) * 46, 340, 42)
		local row = {
			gui = control,
			role = label(control, "Poste", 14, muted, 8, 0, 38, 42),
			name = label(control, "Nom", 17, paper, 48, 1, 237, 22),
			club = label(control, "Club", 13, muted, 48, 22, 237, 18),
			rating = label(control, "Note", 21, paper, 286, 0, 44, 42),
		}
		row.rating.FontFace, row.rating.TextXAlignment = Palette.readout, Enum.TextXAlignment.Right
		self.rows[i] = row
	end
	self.empty = label(self.panel, "Vide", 17, muted, 24, 132, 316, 180)
	self.empty.TextXAlignment, self.empty.TextWrapped = Enum.TextXAlignment.Center, true
	self.count = label(self.panel, "Total", 15, muted, 62, 382, 240, 38)
	self.count.TextXAlignment = Enum.TextXAlignment.Center
	self.arrows = {}
	for _, step in { -1, 1 } do
		local arrow = button(self.panel, if step == 1 then "Suivants" else "Precedents", "", function()
			self.page = (self.page - 1 + step) % self.pages + 1
			self:paintResults()
		end, "icon")
		place(arrow, if step < 0 then 12 else 308, 382, 44, 38)
		Icons.center(arrow, if step < 0 then "ChevronLeft" else "ChevronRight", 18, paper)
		table.insert(self.arrows, arrow)
	end
end

function Editor:buildFooter()
	local footer = self.footer
	self.target = label(footer, "Emplacement", 18, paper, 0, 0, 0, 0)
	self.status = label(footer, "Aide", 15, muted, 0, 0, 0, 0)
	self.cancel = button(footer, "Annuler", "Annuler", function()
		self.finish(false)
	end)
	self.cancel:SetAttribute("PleinAxeCue", "back")
	self.reset = button(footer, "RepartirDuClub", "Reprendre l’effectif du club", function()
		self.ids = QuickSquad.default(self.config, self.home)
		self.refresh()
		self.status.Text = "Effectif d’origine rétabli. Annule pour conserver ton équipe."
	end)
	self.save = button(footer, "Valider", "Utiliser en match rapide", function()
		local valid, reason = QuickSquad.validate(self.config, self.ids)
		if valid then
			self.finish(true)
		else
			self.status.Text = reason
		end
	end, "primary")
end

function Editor:layout(stacked, boardWidth)
	local x = boardWidth + Grid.gap
	place(self.panel, if stacked then 0 else x, if stacked then 448 else 0, Grid.pageWidth - x, 432)
	self.status.TextWrapped = stacked
	if stacked then
		local left = Grid.pageWidth - boardWidth
		local width = boardWidth - left
		place(self.footer, left, 448, width, 432)
		place(self.target, 16, 20, width - 32, 32)
		place(self.status, 16, 56, width - 32, 76)
		place(self.reset, 16, 192, width - 32, 56)
		place(self.cancel, 16, 256, width - 32, 56)
		place(self.save, 16, 336, width - 32, 72)
	else
		place(self.footer, 0, 448, Grid.pageWidth, 56)
		place(self.target, 16, 6, 468, 23)
		place(self.status, 16, 28, 468, 22)
		place(self.cancel, 496, 8, 110, 40)
		place(self.reset, 614, 8, 230, 40)
		place(self.save, 852, 8, 248, 40)
	end
end

function Editor:open(home, saved)
	self.query.Text = ""
	self.home, self.period, self.group = home, 1, 1
	self.ids = if saved then table.clone(saved) else QuickSquad.default(self.config, home)
	self.panel.Visible, self.footer.Visible = true, true
end

function Editor:close()
	local ids = self.ids
	self.ids, self.number, self.card = nil, nil, nil
	self.query:ReleaseFocus()
	self.panel.Visible, self.footer.Visible = false, false
	return ids
end

function Editor:setTarget(actor, card, role)
	self.card = card
	self.target.Text = string.format("N° %d   ·   %s   ·   %s", actor.number, role, actor.name)
	self.status.Text = "Choisis une place puis son remplaçant dans la liste."
	if not self.number or self.keeper ~= actor.keeper then
		if self.keeper ~= actor.keeper then
			self.period, self.group = 1, 1
		end
		self.number, self.keeper = actor.number, actor.keeper
		self:filter()
	else
		self.number = actor.number
		self:paintResults()
	end
end

function Editor:filter()
	local query = fold(self.query.Text)
	for i, tab in self.tabs do
		tab:SetAttribute("MenuButtonSelected", i == self.period)
		tab.TextColor3 = if i == self.period then signal else paper
	end
	self.role.Text = if self.keeper then "Gardiens" else roleGroups[self.group] .. "   ›"
	self.role.Selectable, self.role.Interactable = not self.keeper, not self.keeper
	table.clear(self.matches)
	for i, candidate in self.catalog do
		if (candidate.role == "GB") ~= self.keeper then
			continue
		end
		if self.period ~= 1 and (self.period == 3) ~= (candidate.legend == true) then
			continue
		end
		if self.group ~= 1 and self.group ~= groupByRole[candidate.role] then
			continue
		end
		if query ~= "" then
			local key = self.searchKeys[i]
			if not key then
				local club = self.config.Clubs[candidate.club]
				key = fold(
					table.concat(
						{ candidate.name, candidate.clubName, candidate.alias or "", club and club.code or "" },
						"\0"
					)
				)
				self.searchKeys[i] = key
			end
			if not string.find(key, query, 1, true) then
				continue
			end
		end
		table.insert(self.matches, candidate)
	end
	self.page, self.pages = 1, math.max(1, math.ceil(#self.matches / PAGE))
	self:paintResults()
end

function Editor:paintResults()
	local total = #self.matches
	self.empty.Visible = total == 0
	self.empty.Text = if self.keeper
		then "Aucun gardien trouvé.\nChoisis un autre emplacement pour voir les joueurs de champ."
		else "Aucun joueur de champ trouvé.\nEssaie un autre nom ou change les filtres."
	self.count.Text =
		string.format("%d joueur%s   ·   %d / %d", total, if total == 1 then "" else "s", self.page, self.pages)
	for _, arrow in self.arrows do
		arrow.Visible = self.pages > 1
	end
	for i, row in self.rows do
		local entry = self.matches[(self.page - 1) * PAGE + i]
		row.gui.Visible = entry ~= nil
		if not entry then
			continue
		end
		local slot = table.find(self.ids, entry.id)
		local tag = if slot == self.number then "En place" elseif slot then "Échanger n° " .. slot else ""
		row.role.Text, row.name.Text, row.rating.Text = entry.role, entry.name, tostring(entry.rating)
		row.club.Text = (if slot then tag .. "   ·   " else "") .. entry.clubName
		row.club.TextColor3 = if slot then signal else muted
		row.rating.TextColor3 = if entry.legend then Color3.fromRGB(255, 215, 132) else signal
		row.gui:SetAttribute("MenuButtonSelected", slot == self.number)
	end
	self.navigate()
end

function Editor:focusResults()
	self.navigate(if #self.matches > 0 then self.rows[1].gui else self.search)
end

function Editor:assign(entry)
	local nextIds = table.clone(self.ids)
	local other = table.find(nextIds, entry.id)
	if other then
		nextIds[other] = nextIds[self.number]
	end
	nextIds[self.number] = entry.id
	local valid, reason = QuickSquad.validate(self.config, nextIds)
	if not valid then
		self.status.Text = reason
		return
	end
	self.ids = nextIds
	self.refresh()
	self.status.Text = if other == self.number
		then "Ce joueur occupe déjà cette place."
		elseif other then "Places échangées. Valide pour conserver ta composition."
		else "Joueur ajouté. Valide pour conserver ta composition."
	self.navigate(self.card)
end

return Editor
