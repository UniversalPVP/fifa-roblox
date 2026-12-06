local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.PleinAxe

local Identity = require(Shared.PlayerIdentity)
local Rules = require(Shared.PlayerCareerRules)
local CareerStyle = require(script.Parent.CareerStyle)
local Navigation = require(script.Parent.MenuNavigation)
local PlayerPreview = require(script.Parent.PlayerPreview)
local Theme = require(script.Parent.Theme)

local PlayerCareerUI = {}
PlayerCareerUI.__index = PlayerCareerUI

local function place(gui, parent, x, y, width, height)
	gui.Position, gui.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
	gui.Parent = parent
	return gui
end

local function surface(parent, name, x, y, width, height, color, transparency)
	local frame = Instance.new("Frame")
	frame.Name, frame.BackgroundColor3, frame.BackgroundTransparency = name, color, transparency or 0
	frame.BorderSizePixel = 0
	return place(frame, parent, x, y, width, height)
end

local function textStyle(gui, name, caption, size, color, bold)
	gui.Name, gui.Text, gui.TextSize, gui.TextColor3 = name, caption, size, color
	gui.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	gui.TextTruncate = Enum.TextTruncate.AtEnd
	gui.BorderSizePixel = 0
	return gui
end

local function label(parent, name, caption, x, y, w, h, size, color, bold)
	local gui = textStyle(Instance.new("TextLabel"), name, caption, size, color, bold)
	gui.BackgroundTransparency, gui.TextXAlignment = 1, Enum.TextXAlignment.Left
	return place(gui, parent, x, y, w, h)
end

local function button(parent, name, caption, x, y, w, h, handle, primary)
	local gui =
		textStyle(Instance.new("TextButton"), name, caption, 16, if primary then Theme.ink else Theme.ice, true)
	CareerStyle.action(gui, primary == true)
	Navigation.bind(gui, handle)
	return place(gui, parent, x, y, w, h)
end

local function enabled(gui, allow)
	gui.Interactable, gui.Selectable = allow, allow
	gui.TextTransparency = if allow then 0 else 0.39
	gui.BackgroundTransparency = if allow then 0 else 0.24
end

local function choice(self, parent, field, title, x, y, values)
	label(parent, field .. "Label", title, x, y, 317, 19, 13, Theme.gray, true)
	local function step(delta)
		if not self:canAct() then
			return
		end
		if values then
			local index = self.draft[field]
			if type(values[1]) == "table" and field ~= "skin" and field ~= "hair" then
				index = 1
				for i, entry in values do
					if entry[1] == self.draft[field] then
						index = i
						break
					end
				end
				self.draft[field] = values[(index - 1 + delta) % #values + 1][1]
			else
				self.draft[field] = (index - 1 + delta) % #values + 1
			end
		else
			self.draft[field] = (self.draft[field] - 1 + delta) % #self.clubs + 1
		end
		self:render()
	end
	local previous = button(parent, field .. "Previous", "‹", x, y + 23, 40, 35, function()
		step(-1)
	end)
	local nextChoice = button(parent, field .. "Next", "›", x + 281, y + 23, 40, 35, function()
		step(1)
	end)
	local display = label(parent, field .. "Value", "", x + 48, y + 22, 225, 36, 16, Theme.ice, true)
	display.TextXAlignment = Enum.TextXAlignment.Center
	self.choices[field] = { previous, nextChoice, display }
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
		choices = {},
	}, PlayerCareerUI)
	self.heading = label(parent, "Titre", "CARRIÈRE JOUEUR", 2, 0, 1000, 55, 39, Theme.ice, true)
	self.heading.FontFace = CareerStyle.headingFont
	local right = surface(parent, "Joueur", 722, 62, 394, 495, Theme.panel, 0.06)
	CareerStyle.surface(right, Theme.line)
	local avatar = surface(right, "Apercu", 11, 12, 372, 362, Color3.fromRGB(34, 63, 54), 0.05)
	CareerStyle.round(avatar, 7)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 81
	gradient.Color = ColorSequence.new(Color3.fromRGB(205, 244, 224), Color3.fromRGB(53, 78, 70))
	gradient.Parent = avatar
	self.preview = PlayerPreview.new(avatar)
	surface(right, "Filet", 24, 382, 346, 1, Theme.line, 0.39)
	self.previewNumber = label(right, "Dossard", "", 25, 392, 67, 69, 37, Theme.mint, true)
	self.previewNumber.FontFace = CareerStyle.headingFont
	self.previewName = label(right, "Nom", "", 90, 393, 280, 38, 22, Theme.ice, true)
	self.previewRole = label(right, "Profil", "", 90, 430, 280, 27, 15, Theme.gray)

	local editor = surface(parent, "Creation", 0, 62, 705, 495, Theme.ink, 0.06)
	CareerStyle.surface(editor, Theme.line)
	self.editor = editor
	label(editor, "NomLabel", "NOM DU JOUEUR", 18, 12, 340, 23, 13, Theme.gray, true)
	local name = textStyle(Instance.new("TextBox"), "Nom", "", 19, Theme.ice, true)
	name.BackgroundColor3, name.TextXAlignment = Theme.panel, Enum.TextXAlignment.Left
	name.PlaceholderText, name.ClearTextOnFocus = Identity.FallbackName, false
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	padding.Parent = name
	self.name = place(name, editor, 18, 41, 535, 42)
	self.name:GetPropertyChangedSignal("Text"):Connect(function()
		self.draft.name = self.name.Text
		self.previewName.Text = Identity.cleanName(self.draft.name) or Identity.FallbackName
	end)
	self.name.FocusLost:Connect(function()
		self:renderPreview()
	end)
	self.nameFocus = button(editor, "SaisirNom", "Saisir", 566, 41, 121, 42, function()
		self.name:CaptureFocus()
	end)
	choice(self, editor, "club", "CLUB", 18, 101)
	label(editor, "NumeroLabel", "NUMÉRO", 365, 101, 321, 19, 13, Theme.gray, true)
	local number = textStyle(Instance.new("TextBox"), "Numero", "", 16, Theme.ice, true)
	number.BackgroundColor3, number.ClearTextOnFocus = Theme.panel, false
	self.number = place(number, editor, 413, 124, 225, 35)
	self.number.FocusLost:Connect(function()
		self.draft.number = math.clamp(math.floor(tonumber(self.number.Text) or self.draft.number), 1, 99)
		self:render()
	end)
	self.numberArrows = {}
	for index, delta in { -1, 1 } do
		self.numberArrows[index] = button(
			editor,
			if delta == 1 then "numberNext" else "numberPrevious",
			if delta == 1 then "›" else "‹",
			if delta == 1 then 646 else 365,
			124,
			40,
			35,
			function()
				self.draft.number = (self.draft.number - 1 + delta) % 99 + 1
				self:render()
			end
		)
	end
	choice(self, editor, "position", "POSTE", 18, 172, Identity.Roles)
	choice(self, editor, "foot", "PIED PRÉFÉRÉ", 365, 172, Identity.Feet)
	choice(self, editor, "skin", "TEINT", 18, 243, Identity.Skins)
	choice(self, editor, "hairStyle", "COIFFURE", 365, 243, Identity.Hairstyles)
	choice(self, editor, "hair", "COULEUR DES CHEVEUX", 18, 314, Identity.Hairs)
	choice(self, editor, "bodyBuild", "GABARIT", 365, 314, Identity.Builds)
	self.editorNotice = label(editor, "Message", "", 18, 389, 666, 35, 15, Theme.mint, true)
	self.confirm = button(editor, "Confirmer", "Créer la carrière", 18, 436, 237, 42, function()
		self:submit()
	end, true)
	self.cancel = button(editor, "Annuler", "Retour au parcours", 272, 436, 218, 42, function()
		self.editing = false
		self.notice = nil
		self:render(true)
	end)

	local hub = surface(parent, "Parcours", 0, 62, 705, 495, Theme.ink, 0.06)
	CareerStyle.surface(hub, Theme.line)
	self.hub = hub
	self.season = label(hub, "Saison", "", 19, 13, 667, 23, 15, Theme.mint, true)
	self.fixture = label(hub, "Rencontre", "", 19, 40, 667, 35, 27, Theme.ice, true)
	self.fixture.FontFace = CareerStyle.headingFont
	self.level = label(hub, "Niveau", "", 19, 84, 667, 29, 16, Theme.ice, true)
	local track = surface(hub, "Jauge", 19, 119, 667, 5, Theme.raised)
	self.xpBar = surface(track, "Expérience", 0, 0, 1, 5, Theme.mint)
	CareerStyle.round(track, 3)
	CareerStyle.round(self.xpBar, 3)
	self.stats = {}
	for index, stat in
		{
			{ "matches", "MATCHS" },
			{ "goals", "BUTS" },
			{ "assists", "P. DÉCISIVES" },
			{ "passes", "PASSES" },
			{ "tackles", "TACLES" },
			{ "minutes", "MINUTES" },
		}
	do
		local x = 19 + (index - 1) * 112
		label(hub, stat[1] .. "Label", stat[2], x, 146, 109, 21, 12, Theme.gray, true)
		self.stats[stat[1]] = label(hub, stat[1], "", x, 171, 109, 35, 25, Theme.ice, true)
	end
	self.objective = label(hub, "Objectif", "", 19, 220, 667, 29, 16, Theme.ice, true)
	self.last = label(hub, "DernierMatch", "", 19, 254, 667, 25, 15, Theme.gray)
	surface(hub, "Filet", 19, 288, 667, 1, Theme.line, 0.45)
	self.points = label(hub, "Capacites", "", 19, 302, 667, 23, 14, Theme.mint, true)
	self.upgrades = {}
	for index, ability in Rules.Abilities do
		local stat, caption = ability[1], ability[2]
		local x = 19 + (index - 1) * 135
		label(hub, stat .. "Label", caption, x, 339, 125, 22, 15, Theme.ice, true)
		local control = button(hub, stat .. "Upgrade", "+", x, 367, 40, 31, function()
			self.send("PlayerTrain", { stat = stat })
		end)
		local amount = label(hub, stat .. "Value", "", x + 47, 367, 71, 31, 15, Theme.gray, true)
		self.upgrades[stat] = { control, amount }
	end
	self.hubNotice = label(hub, "Message", "", 19, 402, 667, 28, 14, Theme.mint, true)
	self.play = button(hub, "Jouer", "Jouer la journée", 19, 436, 237, 42, function()
		if self:canAct() then
			self.send(if self.career.schedule.complete then "PlayerSeason" else "PlayerPlay")
		end
	end, true)
	self.modify = button(hub, "Modifier", "Modifier le joueur", 273, 436, 205, 42, function()
		self.editing = true
		self:setDraft(self.career.identity)
		self.notice = nil
		self:render(true)
	end)
	self:render()
	return self
end

function PlayerCareerUI:canAct()
	return self.status == "ready" and self.isHost == true and not self.pending
end

function PlayerCareerUI:setDraft(identity)
	self.draft = table.clone(identity)
	self.draft.bodyBuild = self.draft.bodyBuild or 1
	self.name.Text = self.draft.name
end

function PlayerCareerUI:renderPreview()
	local data = if self.editor.Visible then self.draft else self.career.identity
	local name = Identity.cleanName(data.name) or Identity.FallbackName
	self.previewName.Text = name
	self.previewNumber.Text = string.format("%02d", data.number)
	self.previewRole.Text = (Identity.roleLabel(data.position) or "") .. "  ·  " .. self.clubs[data.club].code
	local key = string.format(
		"%d/%d/%d/%d/%d/%d/%s/%s",
		data.club,
		data.number,
		data.skin,
		data.hair,
		data.hairStyle,
		data.bodyBuild or 1,
		data.foot,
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
		enabled(row[1], allow)
		enabled(row[2], allow)
		row[3].Text = titles[field]
	end
	for _, control in self.numberArrows do
		enabled(control, active)
	end
	self.name.TextEditable, self.number.TextEditable = active, active
	enabled(self.nameFocus, active)
	self.confirm.Text = if self.career then "Sauvegarder le joueur" else "Créer la carrière"
	self.cancel.Visible = self.career ~= nil
	enabled(self.confirm, active)
	enabled(self.cancel, active)
end

function PlayerCareerUI:renderHub(active)
	local career, schedule = self.career, self.career.schedule
	self.season.Text =
		string.format("SAISON %d  ·  JOURNÉE %d SUR %d", schedule.season, schedule.round, schedule.totalRounds)
	self.fixture.Text = if schedule.next
		then string.format("Prochain match face à %s", self.clubs[schedule.next.opponent].name)
		else "Saison terminée"
	self.xpBar.Size = UDim2.fromScale((career.xp % Rules.XPPerLevel) / Rules.XPPerLevel, 1)
	self.level.Text = string.format("Niveau %d  ·  %d XP cumulés", career.level, career.xp)
	for stat, display in self.stats do
		display.Text = tostring(if stat == "matches" then career.matches else (career.totals[stat] or 0))
	end
	self.objective.Text = "Objectif du match  ·  " .. Rules.objective(career.identity.position).caption
	if career.last then
		local last = career.last
		local note = if last.rating then string.format("  ·  Note %.1f/10", last.rating / 10) else ""
		local objective = if last.objective then "  ·  Objectif atteint" else ""
		local result = schedule.lastResult
		local score = if result then string.format("  ·  %d–%d", result.homeGoals, result.awayGoals) else ""
		self.last.Text = string.format("Dernier match%s  ·  +%d XP%s%s", score, last.xp, note, objective)
	else
		self.last.Text = ""
	end
	self.points.Text = string.format("CAPACITÉS  ·  %d POINT(S) À RÉPARTIR", career.points)
	for stat, entry in self.upgrades do
		local value = career.upgrades[stat] or 0
		entry[2].Text = string.format("%d / %d", value, Rules.MaxUpgrade)
		enabled(entry[1], active and career.points > 0 and value < Rules.MaxUpgrade)
	end
	self.play.Text = if schedule.complete then "Saison suivante" else "Jouer la journée"
	enabled(self.play, active)
	enabled(self.modify, active)
end

function PlayerCareerUI:render(refreshNavigation)
	local editing = self.editing or not self.career
	self.editor.Visible, self.hub.Visible = editing, not editing
	self.entry = if editing then self.confirm else self.play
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
		self.onNavigate(self.entry)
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
