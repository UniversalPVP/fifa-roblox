local TweenService = game:GetService("TweenService")

local AcademyUI = {}
AcademyUI.__index = AcademyUI

local ink = Color3.fromRGB(15, 24, 33)
local panel = Color3.fromRGB(23, 38, 48)
local raised = Color3.fromRGB(35, 54, 65)
local ice = Color3.fromRGB(233, 243, 244)
local gray = Color3.fromRGB(153, 176, 185)
local gold = Color3.fromRGB(250, 219, 108)
local mint = Color3.fromRGB(108, 225, 175)
local medals = { bronze = "Bronze", silver = "Argent", gold = "Or" }
local categoryOrder = { "Fondamentaux", "Construction", "Finition", "Défense", "Reprises" }

local function rounded(gui, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = gui
end

local function box(parent, name, x, y, w, h, color)
	local item = Instance.new("Frame")
	item.Name = name
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(w, h)
	item.BackgroundColor3, item.BorderSizePixel = color, 0
	item.Parent = parent
	rounded(item, 10)
	return item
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

local function action(parent, name, text, x, y, w, h, callback)
	local item = Instance.new("TextButton")
	item.Name, item.Text = name, text
	item.Position, item.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	item.TextSize, item.Font = 16, Enum.Font.GothamBold
	item.BackgroundColor3, item.TextColor3, item.AutoButtonColor = raised, ice, false
	item.Parent = parent
	rounded(item, 8)
	item.Activated:Connect(callback)
	item.MouseEnter:Connect(function()
		TweenService:Create(item, TweenInfo.new(0.13), { TextColor3 = gold }):Play()
	end)
	item.MouseLeave:Connect(function()
		TweenService:Create(item, TweenInfo.new(0.13), { TextColor3 = ice }):Play()
	end)
	return item
end

local function stamp(seconds)
	return if type(seconds) == "number" then string.format("%.1f s", seconds) else "—"
end

local function medalLine(record)
	return if record
		then (medals[record.medal] or record.medal) .. "   ·   " .. stamp(record.time)
		else "Aucun record"
end

function AcademyUI.new(parent, freePage, statsPage, catalog, launch)
	local self = setmetatable(
		{ catalog = catalog, records = {}, category = categoryOrder[1], rows = {}, categories = {} },
		AcademyUI
	)
	write(parent, "Titre", "Centre d’entraînement", 0, 3, 780, 54, 36, ice, true)
	local overview = box(parent, "Disciplines", 0, 76, 222, 399, panel)
	self.progress = write(overview, "Progression", "", 17, 18, 188, 39, 15, mint, true)
	for i, category in categoryOrder do
		self.categories[i] = action(
			overview,
			"Categorie" .. i,
			category,
			14,
			74 + (i - 1) * 55,
			194,
			44,
			function()
				self.category = category
				self.selected = nil
				self:refresh()
			end
		)
	end
	local list = box(parent, "Exercices", 237, 76, 410, 399, panel)
	self.listTitle = write(list, "Discipline", "", 18, 12, 376, 37, 17, gray, true)
	for i = 1, 6 do
		local row = action(list, "Exercice" .. i, "", 14, 55 + (i - 1) * 53, 382, 46, function()
			self.selected = self.rows[i].entry
			self:refresh()
		end)
		row.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.Parent = row
		self.rows[i] = { button = row }
	end
	local details = box(parent, "Fiche", 662, 76, 454, 399, panel)
	self.drillTitle = write(details, "Titre", "", 23, 18, 406, 60, 28, ice, true)
	self.drillGoal = write(details, "Objectif", "", 23, 84, 406, 46, 17, mint, true)
	self.drillInstructions = write(details, "Consigne", "", 23, 139, 406, 82, 16, gray, false)
	self.drillRecord = write(details, "Record", "", 23, 228, 406, 54, 17, ice, true)
	action(details, "Demarrer", "Lancer l’exercice  ›", 23, 327, 408, 48, function()
		if self.selected then
			launch("Academy", self.selected.id)
		end
	end).BackgroundColor3 =
		Color3.fromRGB(89, 73, 32)

	local free = box(freePage, "Espace", 0, 64, 565, 350, panel)
	write(free, "Titre", "Arène libre", 29, 22, 501, 75, 43, ice, true)
	write(free, "Consigne", catalog.Free.instructions, 29, 110, 498, 78, 20, gray, false)
	write(free, "Mode", "AVEC GARDIEN   ·   TEMPS ILLIMITÉ", 29, 204, 500, 33, 15, mint, true)
	action(free, "Entrer", "Entrer sur le terrain  ›", 29, 262, 505, 56, function()
		launch("FreeArena", catalog.FreeId)
	end).BackgroundColor3 =
		Color3.fromRGB(89, 73, 32)

	write(statsPage, "Titre", "Statistiques", 0, 0, 786, 62, 37, ice, true)
	self.stats = {}
	for index, description in
		{
			{ "played", "MATCHS" },
			{ "wins", "VICTOIRES" },
			{ "draws", "NULS" },
			{ "losses", "DÉFAITES" },
			{ "goals", "BUTS" },
		}
	do
		local tile = box(statsPage, description[1], (index - 1) * 224, 82, 208, 112, panel)
		write(tile, "Nom", description[2], 17, 10, 174, 27, 13, gray, true)
		self.stats[description[1]] = write(tile, "Valeur", "0", 17, 43, 174, 52, 33, gold, true)
	end
	local progress = box(statsPage, "Medailles", 0, 214, 1116, 236, panel)
	write(progress, "Titre", "Palmarès de l’académie", 22, 17, 1050, 53, 26, ice, true)
	self.medalStats = write(progress, "Total", "", 22, 92, 1072, 68, 23, mint, true)
	self:refresh()
	return self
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
		row.button.Visible = i <= index
		row.button.BackgroundColor3 = if row.entry == self.selected then Color3.fromRGB(84, 68, 32) else raised
	end
	for i, button in self.categories do
		button.BackgroundColor3 = if categoryOrder[i] == self.category then Color3.fromRGB(84, 68, 32) else raised
	end
	self.listTitle.Text = self.category
	self.progress.Text = string.format("%d / %d exercices", count, #self.catalog.Drills)
	self.medalStats.Text = string.format(
		"%d or     %d argent     %d bronze     ·     %d exercices réussis",
		total.gold,
		total.silver,
		total.bronze,
		count
	)
	local drill = self.selected
	if drill then
		self.drillTitle.Text, self.drillGoal.Text = drill.title, drill.goal
		self.drillInstructions.Text = drill.instructions
		self.drillRecord.Text = medalLine(self.records[drill.id])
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
		if changed or next(self.records) == nil then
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
	local guide = box(hud, "ConsignesAcademie", 0, 24, 485, 131, panel)
	guide.Position, guide.AnchorPoint = UDim2.new(0.5, 0, 0, 20), Vector2.new(0.5, 0)
	guide.BackgroundTransparency = 0.06
	self.guide = guide
	self.guideTitle = write(guide, "Titre", "", 15, 5, 452, 33, 20, ice, true)
	self.guideScore = write(guide, "Objectif", "", 15, 40, 452, 30, 15, mint, true)
	self.guideHelp = write(guide, "Consigne", "", 15, 73, 452, 48, 14, gray, false)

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
	action(result, "Recommencer", "Recommencer", 29, 228, 219, 45, function()
		send("RetryDrill")
	end)
	action(result, "Retour", "Retour au centre", 266, 228, 222, 45, function()
		send("Menu")
	end)
	self.resultScale, self.guideScale = Instance.new("UIScale"), Instance.new("UIScale")
	self.resultScale.Parent, self.guideScale.Parent = result, guide
	self.result.Visible, self.guide.Visible = false, false
end

function AcademyUI:updateMatch(drill, phase)
	local completed = drill and (drill.phase == "Completed" or drill.phase == "Failed")
	self.guide.Visible = drill ~= nil and not completed and phase ~= "Paused"
	self.result.Visible = completed == true and phase ~= "Paused"
	if not drill then
		return
	end
	if self.guide.Visible then
		self.guideTitle.Text = drill.title
		self.guideScore.Text = if drill.free
			then drill.goal
			else string.format(
				"%s  ·  %d/%d  ·  %.0f s",
				drill.goal,
				drill.progress,
				drill.target,
				drill.remaining
			)
		self.guideHelp.Text = if drill.feedback and drill.feedback ~= ""
			then drill.feedback
			else drill.instructions
	end
	if self.result.Visible then
		self.resultTitle.Text = drill.title
		self.resultMedal.Text = if completed and drill.medal
			then "Médaille " .. (medals[drill.medal] or drill.medal)
			else "Objectif à reprendre"
		self.resultRecord.Text = "Meilleur résultat   ·   " .. medalLine(drill.record)
	end
end

function AcademyUI:resize(viewport)
	local maxWidth = math.max(0.54, math.min((viewport.X - 30) / 516, 1))
	self.resultScale.Scale, self.guideScale.Scale = maxWidth, maxWidth
end

return AcademyUI
