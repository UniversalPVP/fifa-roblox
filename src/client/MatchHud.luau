local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Field = require(ReplicatedStorage.PleinAxe.Constants).Field
local ControlGlyphs = require(script.Parent.ControlGlyphs)
local MenuNavigation = require(script.Parent.MenuNavigation)
local Theme = require(script.Parent.Theme)
local UIIcons = require(script.Parent.UIIcons)

local MatchHud = {}
MatchHud.__index = MatchHud

local press = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local announcement = TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local center = Enum.TextXAlignment.Center

local coachHelp = {
	attack = { "AVEC BALLON", { "pass", "Passer" }, { "shoot", "Tirer" } },
	defend = { "SANS BALLON", { "switch", "Changer" }, { "protect", "Cadrer" } },
	careerDefend = { "SANS BALLON", { "tackle", "Tacler" }, { "protect", "Cadrer" } },
	career = {
		"DEMANDES AUX COÉQUIPIERS",
		{ "pass", "Passe courte" },
		{ "through", "Profondeur" },
		{ "cross", "Centre" },
		{ "shoot", "Tir" },
	},
}

local function arrange(obj, x, y, width, height)
	obj.Position = UDim2.fromOffset(x, y)
	obj.Size = UDim2.fromOffset(width, height)
end

local function corner(obj, radius)
	local curve = Instance.new("UICorner")
	curve.CornerRadius = UDim.new(0, radius)
	curve.Parent = obj
end

local function stroke(obj, color, transparency)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color, edge.Transparency, edge.Parent = color, transparency, obj
end

local function frame(parent, name, x, y, width, height, color, transparency)
	local obj = Instance.new("Frame")
	obj.Name = name
	obj.BackgroundColor3, obj.BackgroundTransparency = color or Theme.panel, transparency or 0
	obj.BorderSizePixel, obj.Interactable = 0, false
	arrange(obj, x, y, width, height)
	obj.Parent = parent
	return obj
end

local function panel(parent, name, width, height)
	local obj = frame(parent, name, 0, 0, width, height, Theme.panel, 0.10)
	corner(obj, 7)
	stroke(obj, Theme.line, 0.58)
	local light = Instance.new("UIGradient")
	light.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(178, 191, 186))
	light.Rotation = 28
	light.Parent = obj
	return obj
end

local function text(parent, name, value, x, y, width, height, size, color, align, display)
	local obj = Instance.new("TextLabel")
	obj.Name, obj.Text, obj.TextSize = name, value, size
	obj.BackgroundTransparency, obj.Interactable = 1, false
	obj.TextColor3, obj.TextXAlignment = color, align or Enum.TextXAlignment.Left
	obj.FontFace = if display then Theme.display else Font.fromEnum(Enum.Font.GothamMedium)
	arrange(obj, x, y, width, height)
	obj.Parent = parent
	return obj
end

local function scale(obj)
	local value = Instance.new("UIScale")
	value.Parent = obj
	return value
end

local function meter(parent, name, x, y, width, color)
	local track = frame(parent, name, x, y, width, 3, Theme.line, 0.33)
	corner(track, 2)
	local fill = frame(track, "Niveau", 0, 0, 0, 3, color)
	corner(fill, 2)
	return track, fill
end

local function fixedButton(parent, callback, cue)
	local button = Instance.new("TextButton")
	button.Name, button.Text = "Pause", ""
	button.BackgroundColor3, button.BackgroundTransparency = Theme.panel, 0.1
	button.BorderSizePixel, button.AutoButtonColor, button.Selectable = 0, false, false
	arrange(button, 0, 0, 87, 38)
	button.AnchorPoint = Vector2.new(1, 0)
	button.ZIndex = 7
	corner(button, 7)
	local icon = UIIcons.mount(button, "Pause", 10, 10, 18, Theme.mint)
	icon.Interactable = false
	text(button, "Libellé", "Pause", 35, 0, 45, 37, 13, Theme.ice)
	stroke(button, Theme.line, 0.58)
	MenuNavigation.bind(button, callback)
	button.Selectable = false
	local hover, tween
	local function paint(active)
		local color = if active then Theme.raised else Theme.panel
		if tween then
			tween:Cancel()
		end
		if GuiService.ReducedMotionEnabled then
			button.BackgroundColor3 = color
		else
			tween = TweenService:Create(button, press, { BackgroundColor3 = color })
			tween:Play()
		end
	end
	button.MouseEnter:Connect(function()
		hover = true
		paint(true)
		if cue then
			cue("hover", button)
		end
	end)
	button.MouseLeave:Connect(function()
		hover = false
		paint(false)
	end)
	button.MouseButton1Down:Connect(function()
		paint(false)
	end)
	button.MouseButton1Up:Connect(function()
		paint(hover)
	end)
	button.Parent = parent
	return button
end

local function buildScore(self, hud)
	local ticker = panel(hud, "Scoreboard", 316, 62)
	ticker.ZIndex = 7
	self.ticker = ticker
	local badge = frame(ticker, "Écusson", 8, 8, 29, 46, Theme.mint)
	corner(badge, 4)
	UIIcons.mount(badge, "Pitch", 6, 14, 17, Theme.ink)
	self.tickerKind = text(ticker, "Mode", "MATCH RAPIDE", 45, 6, 163, 13, 9, Theme.gray)
	self.homeCode = text(ticker, "Local", "DOM", 45, 20, 45, 31, 16, Theme.ice, nil, true)
	self.awayCode =
		text(ticker, "Visiteur", "EXT", 167, 20, 39, 31, 16, Theme.ice, Enum.TextXAlignment.Right, true)
	self.homeBand = frame(ticker, "CouleurLocale", 45, 52, 33, 2, Theme.gray)
	self.awayBand = frame(ticker, "CouleurVisiteur", 173, 52, 33, 2, Theme.gray)
	self.homePossession = frame(ticker, "PossessionLocale", 46, 22, 4, 4, Theme.mint)
	self.awayPossession = frame(ticker, "PossessionVisiteur", 201, 22, 4, 4, Theme.mint)
	corner(self.homePossession, 2)
	corner(self.awayPossession, 2)
	local scoreBox = frame(ticker, "Score", 89, 19, 73, 35, Theme.raised, 0.10)
	corner(scoreBox, 5)
	self.score = text(scoreBox, "Chiffres", "0–0", 0, 0, 73, 34, 24, Theme.ice, center, true)
	self.scoreScale = scale(self.score)
	frame(ticker, "Séparation", 217, 8, 1, 46, Theme.line, 0.50)
	self.period = text(ticker, "Période", "1RE MI-TEMPS", 223, 6, 87, 15, 9, Theme.gray, center)
	self.period.RichText = true
	self.clock = text(ticker, "Chrono", "00:00", 221, 20, 91, 34, 22, Theme.ice, center, true)
	self.shootoutStrip = panel(ticker, "TirsAuBut", 316, 29)
	self.shootoutStrip.Position = UDim2.fromOffset(0, 67)
	self.shootoutStrip.Visible = false
	self.shootoutMarks = text(self.shootoutStrip, "Tentatives", "", 6, 0, 304, 29, 12, Theme.ice, center)
end

local function buildMessages(self, hud)
	local toast = Instance.new("CanvasGroup")
	toast.Name, toast.BackgroundColor3, toast.BackgroundTransparency = "Annonce", Theme.panel, 0.1
	toast.AnchorPoint, toast.Size = Vector2.new(0.5, 0), UDim2.fromOffset(402, 44)
	toast.BorderSizePixel, toast.Interactable, toast.Visible = 0, false, false
	corner(toast, 7)
	stroke(toast, Theme.line, 0.57)
	toast.Parent = hud
	self.toast = toast
	local badge = frame(toast, "Signal", 8, 7, 30, 30, Theme.mint)
	corner(badge, 4)
	self.toastIcons = {}
	for phase, name in { Goal = "Target", Kickoff = "Play", Restart = "Flag", Shootout = "Target" } do
		local icon = UIIcons.mount(badge, name, 7, 7, 16, Theme.ink)
		self.toastIcons[phase] = icon
	end
	self.toastText = text(toast, "Message", "", 49, 0, 341, 44, 14, Theme.ice)
	self.toastText.TextTruncate = Enum.TextTruncate.AtEnd
	local replay = panel(hud, "Ralenti", 246, 30)
	replay.AnchorPoint = Vector2.new(0.5, 0)
	UIIcons.mount(replay, "Play", 10, 7, 16, Theme.mint)
	self.replayLabel = text(replay, "Message", "", 34, 0, 205, 30, 11, Theme.ice)
	self.replay = replay
	replay.Visible = false
end

local function buildPlayer(self, hud)
	local card = panel(hud, "Selection", 221, 68)
	card.AnchorPoint = Vector2.new(0, 1)
	self.selectedCard = card
	local numberChip = frame(card, "Dossard", 8, 8, 41, 52, Theme.raised, 0.16)
	corner(numberChip, 4)
	frame(numberChip, "Repère", 10, 43, 21, 2, Theme.mint)
	self.number = text(numberChip, "Numero", "—", 0, 0, 41, 46, 23, Theme.ice, center, true)
	text(card, "Statut", "JOUEUR CONTRÔLÉ", 60, 6, 150, 15, 9, Theme.gray)
	self.name = text(card, "Nom", "", 60, 21, 149, 24, 17, Theme.ice, nil, true)
	self.name.TextTruncate = Enum.TextTruncate.AtEnd
	UIIcons.mount(card, "Bolt", 61, 48, 12, Theme.mint)
	local _, energy = meter(card, "Endurance", 79, 53, 130, Theme.mint)
	self.energy = energy
	local power = panel(hud, "Puissance", 172, 31)
	power.AnchorPoint = Vector2.new(0.5, 1)
	UIIcons.mount(power, "Bolt", 9, 8, 15, Theme.mint)
	text(power, "Titre", "FRAPPE", 32, 0, 60, 31, 10, Theme.ice)
	local _, fill = meter(power, "Barre", 87, 14, 74, Theme.mint)
	self.powerBox, self.power = power, fill
end

local function buildCoach(self, hud)
	local coach = panel(hud, "Coach", 235, 82)
	coach.AnchorPoint = Vector2.new(1, 1)
	UIIcons.mount(coach, "Gamepad", 12, 8, 16, Theme.mint)
	self.coach = coach
	self.coachTitle = text(coach, "Titre", "", 36, 3, 188, 26, 10, Theme.gray)
	frame(coach, "Séparation", 10, 28, 215, 1, Theme.line, 0.55)
	self.coachRows = {}
	for index = 1, 4 do
		local row = frame(coach, "Action" .. index, 10, 30 + (index - 1) * 29, 215, 28, Theme.panel, 1)
		self.coachRows[index] = {
			row,
			frame(row, "Touches", 0, 0, 94, 28, Theme.panel, 1),
			text(row, "Titre", "", 104, 0, 108, 28, 12, Theme.ice),
		}
	end
	self.coachLine = frame(hud, "Direction", 0, 0, 38, 2, Theme.mint, 0.16)
	self.coachLine.AnchorPoint = Vector2.new(0.5, 0.5)
	self.coachArrow = text(hud, "DirectionPointe", "›", 0, 0, 22, 24, 23, Theme.mint, center, true)
	self.coachArrow.AnchorPoint = Vector2.new(0.5, 0.5)
	self.coachLine.Visible, self.coachArrow.Visible = false, false
end

local function buildRadar(self, hud, squadSize)
	local radar = panel(hud, "Radar", 180, 103)
	radar.AnchorPoint = Vector2.new(0.5, 1)
	local surface = frame(radar, "Terrain", 8, 8, 164, 87, Theme.raised, 0.20)
	corner(surface, 3)
	stroke(surface, Theme.gray, 0.58)
	frame(surface, "Moitie", 82, 0, 1, 87, Theme.gray, 0.57)
	local circle = frame(surface, "Centre", 71, 33, 22, 22, Theme.panel, 1)
	corner(circle, 11)
	stroke(circle, Theme.gray, 0.57)
	for _, spec in { { 0, "SurfaceGauche" }, { 139, "SurfaceDroite" } } do
		local area = frame(surface, spec[2], spec[1], 19, 25, 50, Theme.panel, 1)
		stroke(area, Theme.gray, 0.57)
	end
	for _, side in { "H", "A" } do
		for slot = 1, squadSize do
			local id = string.format("%s%02d", side, slot)
			local dot = frame(surface, id, 0, 0, 5, 5, Theme.ice)
			dot.AnchorPoint, dot.Visible = Vector2.new(0.5, 0.5), false
			corner(dot, 5)
			stroke(dot, Theme.ink, 0.14)
			self.dots[id] = dot
		end
	end
	self.ballDot = frame(surface, "Ballon", 0, 0, 5, 5, Theme.ice)
	self.ballDot.AnchorPoint, self.ballDot.ZIndex = Vector2.new(0.5, 0.5), 5
	corner(self.ballDot, 5)
	stroke(self.ballDot, Theme.ink, 0.06)
	self.radar, self.radarScale = radar, scale(radar)
end

function MatchHud.new(parent, squadSize, pause, cue)
	local hud = frame(parent, "Match", 0, 0, 0, 0, Theme.panel, 1)
	hud.Size, hud.Visible = UDim2.fromScale(1, 1), false
	-- Keep the layer interactive so the pause and mobile controls can receive input.
	hud.Interactable = true
	local self =
		setmetatable({ root = hud, dots = {}, top = 60, bottom = 17, margin = 24, hudScale = 1 }, MatchHud)
	buildScore(self, hud)
	self.pauseButton = fixedButton(hud, pause, cue)
	buildMessages(self, hud)
	buildPlayer(self, hud)
	buildCoach(self, hud)
	buildRadar(self, hud, squadSize)
	self.scales = {}
	for _, control in
		{ self.ticker, self.pauseButton, self.toast, self.replay, self.selectedCard, self.powerBox, self.coach }
	do
		table.insert(self.scales, scale(control))
	end
	return self
end

local function attemptMarks(attempts)
	local marks = {}
	for index = math.max(1, #attempts - 5), #attempts do
		table.insert(marks, attempts[index] and "●" or "×")
	end
	return if #marks > 0 then table.concat(marks, " ") else "—"
end

function MatchHud:updateScore(state, score, home, away, homeColor, awayColor)
	self.homeCode.Text, self.awayCode.Text = home.code, away.code
	self.homeBand.BackgroundColor3 = homeColor:Lerp(Theme.ice, 0.21)
	self.awayBand.BackgroundColor3 = awayColor:Lerp(Theme.ice, 0.21)
	self.homePossession.Visible, self.awayPossession.Visible = state.possession == "H", state.possession == "A"
	self.radarHome = homeColor:Lerp(Theme.ice, 0.18)
	self.radarAway = awayColor:Lerp(Theme.ice, 0.28)
	self.tickerKind.Text = if state.isPlayerCareer
		then "CARRIÈRE JOUEUR"
		elseif state.careerMatch then "CARRIÈRE MANAGER"
		else "MATCH RAPIDE"
	local result = string.format("%d–%d", score[1], score[2])
	if self.score.Text ~= result then
		self.score.Text = result
		if self.scoreTween then
			self.scoreTween:Cancel()
		end
		self.scoreScale.Scale = 1
		if not GuiService.ReducedMotionEnabled then
			self.scoreScale.Scale = 0.91
			self.scoreTween = TweenService:Create(self.scoreScale, announcement, { Scale = 1 })
			self.scoreTween:Play()
		end
	end
	local shootout = state.shootout
	local shootoutScore = shootout and shootout.score
	self.shootoutStrip.Visible = shootoutScore ~= nil
	if state.mode == "Training" then
		self.period.Text, self.clock.Text = "ENTRAÎNEMENT", "LIBRE"
	elseif shootoutScore then
		self.period.Text = "TIRS AU BUT"
		self.clock.Text = string.format("%d — %d", shootoutScore[1], shootoutScore[2])
		local attempts = shootout.attempts or { {}, {} }
		local seconds = if state.phase == "Shootout"
				and shootout.stage == "Aim"
				and shootout.seconds
			then string.format("  ·  %d s", shootout.seconds)
			else ""
		self.shootoutMarks.Text =
			string.format("%s   |   %s%s", attemptMarks(attempts[1]), attemptMarks(attempts[2]), seconds)
	else
		local clock = math.max(0, math.floor(state.clock or 0))
		local half = state.half or 1
		local period = if half > 2
			then "PROL. " .. tostring(half - 2)
			elseif half == 2 then "2E MI-TEMPS"
			else "1RE MI-TEMPS"
		local added = math.ceil((state.addedTime or 0) / 60)
		local suffix = if added > 0 then string.format(' <font color="#C9F574">+%d</font>', added) else ""
		self.period.Text = period .. suffix
		self.clock.Text = string.format("%02d:%02d", clock // 60, clock % 60)
	end
	self.number.Text = if state.selectedNumber then tostring(state.selectedNumber) else "—"
	self.name.Text = state.selectedName or ""
	self.energy.Size = UDim2.fromScale(math.clamp(state.stamina or 0, 0, 1), 1)
end

function MatchHud:showBanner(caption, phase)
	local wasVisible = self.toast.Visible
	self.toast.Visible = caption ~= nil
	if not caption then
		return
	end
	self.toastText.Text = caption
	local iconPhase = if self.toastIcons[phase] then phase else "Restart"
	for name, icon in self.toastIcons do
		icon.Visible = name == iconPhase
	end
	if not wasVisible or self.bannerPhase ~= phase then
		if self.toastTween then
			self.toastTween:Cancel()
		end
		self.toast.GroupTransparency = 0
		if not GuiService.ReducedMotionEnabled then
			self.toast.GroupTransparency = 0.5
			self.toastTween = TweenService:Create(self.toast, announcement, { GroupTransparency = 0 })
			self.toastTween:Play()
		end
	end
	self.bannerPhase = phase
end

function MatchHud:showCoach(mode, device, settings)
	local key = mode .. "/" .. device .. "/" .. (settings.glyphFamily or "Xbox")
	if key == self.coachMode then
		return
	end
	self.coachMode = key
	local advice = coachHelp[mode]
	self.coachTitle.Text = advice[1]
	self.coach.Size = UDim2.fromOffset(235, 34 + (#advice - 1) * 29)
	for index, row in self.coachRows do
		local entry = advice[index + 1]
		row[1].Visible = entry ~= nil
		if entry then
			ControlGlyphs.show(row[2], settings, device, entry[1])
			row[3].Text = entry[2]
		end
	end
end

function MatchHud:showLive(entrance, replaying, academy, skip)
	self.ticker.Visible = not entrance and not academy
	self.radar.Visible, self.selectedCard.Visible = not entrance and not replaying, not entrance and not replaying
	self.replay.Visible = replaying
	if replaying then
		self.replayLabel.Text = "RALENTI   ·   " .. skip .. " pour passer"
	end
	local extra = if self.shootoutStrip.Visible then 36 elseif replaying then 32 else 0
	self.toast.Position =
		UDim2.new(0.5, 0, 0, self.top + math.ceil(71 * self.hudScale) + math.ceil(extra * self.hudScale))
end

function MatchHud:resize(viewport)
	local amount = math.clamp(math.min(viewport.X / 1030, viewport.Y / 640), 0.56, 1.16)
	self.hudScale = amount
	self.margin = if viewport.X < 730 then 14 else 24
	self.top = if viewport.Y < 465 then 45 else 61
	self.bottom = if viewport.Y < 465 then 11 else 17
	self.radarClearance = if viewport.X < 438 then math.ceil(76 * amount) else 0
	self.ticker.Position = UDim2.fromOffset(self.margin, self.top)
	self.pauseButton.Position = UDim2.new(1, -self.margin, 0, self.top)
	self.coach.Position = UDim2.new(1, -self.margin, 1, -self.bottom)
	self.replay.Position = UDim2.new(0.5, 0, 0, self.top + math.ceil(70 * amount))
	self.radar.Position = UDim2.new(0.5, 0, 1, -self.bottom - self.radarClearance)
	self.powerBox.Position = UDim2.new(0.5, 0, 1, -self.bottom - self.radarClearance - math.ceil(95 * amount))
	self.touch = nil
	for _, control in self.scales do
		control.Scale = amount
	end
	self.radarScale.Scale = 0.87 * amount
end

function MatchHud:showPower(power, hidden, touch)
	if touch ~= self.touch then
		self.touch = touch
		self.radar.BackgroundTransparency = if touch then 0.34 else 0.1
		self.selectedCard.Position = UDim2.new(0, self.margin, 1, if touch then -8 else -self.bottom)
	end
	self.powerBox.Visible = not hidden and power > 0
	self.power.Size = UDim2.fromScale(math.clamp(power, 0, 1), 1)
end

local function radarPosition(position)
	return UDim2.fromScale(
		math.clamp(0.5 + position.X / (2 * Field.HalfLength), 0, 1),
		math.clamp(0.5 + position.Z / (2 * Field.HalfWidth), 0, 1)
	)
end

function MatchHud:updateRadar(camera, selected)
	if not self.radar.Visible then
		return
	end
	local time = os.clock()
	if self.radarUpdated and time - self.radarUpdated < 0.042 then
		return
	end
	self.radarUpdated = time
	for id, dot in self.dots do
		local model = camera:getModel(id)
		local root = model and model.PrimaryPart
		dot.Visible = root ~= nil
		if root then
			dot.Position = radarPosition(root.Position)
			local focused = selected == id
			dot.Size = UDim2.fromOffset(if focused then 8 else 5, if focused then 8 else 5)
			dot.ZIndex = if focused then 4 else 1
			dot.BackgroundColor3 = if focused
				then Theme.mint
				elseif string.sub(id, 1, 1) == "H" then self.radarHome
				else self.radarAway
		end
	end
	local ball = camera:getBall()
	self.ballDot.Visible = ball ~= nil
	if ball then
		self.ballDot.Position = radarPosition(ball.Position)
	end
end

return MatchHud
