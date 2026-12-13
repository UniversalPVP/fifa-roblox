local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Field = require(ReplicatedStorage.PleinAxe.Constants).Field
local ControlGlyphs = require(script.Parent.ControlGlyphs)
local Interaction = require(script.Parent.MenuInteraction)
local MenuNavigation = require(script.Parent.MenuNavigation)
local Theme = require(script.Parent.Theme)
local Air = require(script.Parent.OnAir)
local MenuIcons = require(script.Parent.MenuIcons)
local UIIcons = require(script.Parent.UIIcons)

local MatchHud = {}
MatchHud.__index = MatchHud

local announcement = TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local center = Enum.TextXAlignment.Center

local coachHelp = {
	attack = { "AVEC BALLON", { "pass", "Passer" }, { "shoot", "Tirer" } },
	defend = { "SANS BALLON", { "switch", "Changer" }, { "protect", "Cadrer" } },
	careerDefend = { "SANS BALLON", { "tackle", "Tacler" }, { "protect", "Cadrer" } },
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
	local obj = frame(parent, name, 0, 0, width, height, Air.base, 0.23)
	corner(obj, 4)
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
	button.BackgroundColor3, button.BackgroundTransparency = Air.base, 0.2
	button.BorderSizePixel, button.AutoButtonColor, button.Selectable = 0, false, false
	arrange(button, 0, 0, 44, 44)
	button.AnchorPoint = Vector2.new(1, 0)
	button.ZIndex = 7
	corner(button, 5)
	local icon = MenuIcons.mount(button, "Pause", 13, 13, 18, Air.paper)
	icon.Interactable = false
	MenuNavigation.bind(button, callback)
	button.Selectable = false
	Interaction.tint(button, "BackgroundColor3", Air.base, Air.raised)
	Interaction.observe(button, function(_, _, reason)
		if cue and reason == "hover" then
			cue("hover", button)
		end
	end)
	button.Parent = parent
	return button
end

local function buildScore(self, hud)
	local ticker = frame(hud, "Scoreboard", 0, 0, 356, 42, Air.base, 0.015)
	self.ticker = ticker
	ticker.ZIndex = 7
	corner(ticker, 3)
	local brand = frame(ticker, "Signature", 0, 0, 37, 42, Air.time)
	Air.sign(brand, 12, 12, Air.key)
	-- The mode is also read by the pause sheet. Keep the live score on one line.
	self.mode = "MATCH RAPIDE"
	self.clock = text(ticker, "Chrono", "00:00", 37, 0, 78, 41, 20, Air.paper, center)
	self.clock.FontFace = Air.bold
	frame(ticker, "Séparation", 115, 10, 1, 22, Theme.line, 0.34)
	self.homeCode = text(ticker, "Local", "DOM", 113, 0, 63, 41, 18, Air.paper, center)
	self.awayCode = text(ticker, "Visiteur", "EXT", 266, 0, 63, 41, 18, Air.paper, center)
	self.homeCode.FontFace, self.awayCode.FontFace = Air.bold, Air.bold
	self.homeBand = frame(ticker, "CouleurLocale", 172, 0, 7, 42, Theme.gray)
	self.awayBand = frame(ticker, "CouleurVisiteur", 263, 0, 7, 42, Theme.gray)
	self.homePossession = frame(ticker, "PossessionLocale", 132, 37, 24, 2, Air.key)
	self.awayPossession = frame(ticker, "PossessionVisiteur", 286, 37, 24, 2, Air.key)
	local scoreBox = frame(ticker, "Score", 179, 0, 84, 42, Air.key)
	self.score = text(scoreBox, "Chiffres", "0 – 0", 0, 0, 84, 42, 23, Air.base, center)
	self.score.FontFace = Air.bold
	self.score.AnchorPoint = Vector2.new(0.5, 0.5)
	self.score.Position = UDim2.fromScale(0.5, 0.5)
	self.scoreScale = scale(self.score)
	local cap = frame(ticker, "Temps", 326, 0, 30, 42, Air.raised)
	self.period = text(cap, "Période", "1", 0, 0, 30, 41, 16, Air.soft, center, true)
	self.added = frame(ticker, "TempsAdditionnel", 356, 0, 44, 42, Air.key)
	self.addedText = text(self.added, "Minutes", "", 0, 0, 44, 42, 16, Air.base, center)
	self.addedText.FontFace = Air.bold
	self.added.Visible = false
	self.shootoutStrip = frame(ticker, "TirsAuBut", 0, 45, 356, 29, Air.base, 0.04)
	self.shootoutStrip.Visible = false
	self.shootoutMarks = text(self.shootoutStrip, "Tentatives", "", 6, 0, 344, 29, 13, Air.paper, center)
end

local function buildMessages(self, hud)
	local toast = Instance.new("CanvasGroup")
	toast.Name, toast.BackgroundColor3, toast.BackgroundTransparency = "Annonce", Air.base, 0.08
	toast.Size = UDim2.fromOffset(356, 33)
	toast.BorderSizePixel, toast.Interactable, toast.Visible = 0, false, false
	toast.ZIndex = 6
	toast.Parent = hud
	self.toast = toast
	frame(toast, "Signal", 0, 0, 4, 33, Air.key)
	self.toastText = text(toast, "Message", "", 14, 0, 332, 33, 14, Air.paper)
	self.toastText.TextTruncate = Enum.TextTruncate.AtEnd
end

local function buildPlayer(self, hud)
	local card = frame(hud, "Selection", 0, 0, 217, 40, Air.base, 0.04)
	card.AnchorPoint = Vector2.new(0, 1)
	self.selectedCard = card
	local chip = frame(card, "Dossard", 0, 0, 42, 40, Air.key)
	self.number = text(chip, "Numero", "—", 0, 0, 42, 40, 20, Air.base, center)
	self.number.FontFace = Air.bold
	self.name = text(card, "Nom", "", 54, 0, 153, 36, 16, Air.paper)
	self.name.FontFace = Air.bold
	self.name.TextTruncate = Enum.TextTruncate.AtEnd
	local _, energy = meter(card, "Endurance", 42, 37, 175, Air.key)
	self.energy = energy
	local power = frame(hud, "Puissance", 0, 0, 155, 25, Air.base, 0.12)
	power.AnchorPoint = Vector2.new(0.5, 1)
	UIIcons.mount(power, "Bolt", 9, 5, 15, Air.key)
	local _, fill = meter(power, "Barre", 31, 11, 113, Air.key)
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
	for index = 1, 2 do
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

local function buildAim(self, hud)
	local mark = frame(hud, "CiblePC", 0, 0, 24, 24, Air.base, 1)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Visible = false
	mark.ZIndex = 4
	corner(mark, 12)
	stroke(mark, Air.base, 0.12)
	local ring = frame(mark, "Viseur", 1, 1, 22, 22, Air.key, 1)
	corner(ring, 11)
	local rim = Instance.new("UIStroke")
	rim.Thickness, rim.Parent = 2, ring
	local chip = frame(mark, "Dosage", 27, -1, 54, 24, Air.base, 0.12)
	corner(chip, 4)
	local amount = text(chip, "Pourcentage", "", 0, 0, 54, 24, 13, Air.paper, center)
	amount.FontFace = Air.bold
	self.aimMark, self.aimRim, self.aimPercent = mark, rim, amount
end

function MatchHud:showAim(input, camera, power)
	local point = input and input.pointerPoint
	if not point or power <= 0 then
		self.aimMark.Visible = false
		return
	end
	local p, shown = camera:WorldToViewportPoint(point)
	self.aimMark.Visible = shown
	if not shown then
		return
	end
	local x, y = math.round(p.X), math.round(p.Y)
	self.aimMark.Position = UDim2.fromOffset(x, y)
	self.aimPercent.Parent.Position = UDim2.fromOffset(
		if x + 73 > camera.ViewportSize.X then -57 else 27,
		if y < 15 then 14 elseif y > camera.ViewportSize.Y - 14 then -13 else -1
	)
	local tint = if input.pointerKind == "mate"
		then Air.key
		elseif input.pointerKind == "goal" then Theme.gold
		else Air.paper
	self.aimRim.Color, self.aimPercent.TextColor3 = tint, tint
	self.aimPercent.Text = tostring(math.round(power * 100)) .. " %"
end

local function buildRadar(self, hud, squadSize)
	local radar = frame(hud, "Radar", 0, 0, 180, 103, Air.base, 1)
	radar.AnchorPoint = Vector2.new(0.5, 1)
	local surface = frame(radar, "Terrain", 8, 8, 164, 87, Air.base, 0.54)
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
	buildAim(self, hud)
	buildRadar(self, hud, squadSize)
	self.scales = {}
	for _, control in { self.ticker, self.pauseButton, self.toast, self.selectedCard, self.powerBox, self.coach } do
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
	self.mode = if state.isPlayerCareer
		then "CARRIÈRE JOUEUR"
		elseif state.careerMatch then "CARRIÈRE MANAGER"
		else "MATCH RAPIDE"
	local result = string.format("%d – %d", score[1], score[2])
	if self.score.Text ~= result then
		self.score.Text = result
		self.score.TextSize = if math.max(score[1], score[2]) >= 10 then 18 else 23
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
	self.added.Visible = false
	self.clock.TextSize = 20
	if state.mode == "Training" then
		self.period.Text, self.clock.Text = "E", "LIBRE"
	elseif shootoutScore then
		self.period.Text = "TÀB"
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
		self.period.Text = if half > 2 then "P" .. tostring(half - 2) else tostring(half)
		local added = math.ceil((state.addedTime or 0) / 60)
		self.added.Visible = added > 0
		if added > 0 then
			self.addedText.Text = "+" .. tostring(added)
		end
		self.clock.TextSize = if clock >= 6000 then 17 else 20
		self.clock.Text = string.format("%02d:%02d", clock // 60, clock % 60)
	end
	self.number.Text = if state.selectedNumber then tostring(state.selectedNumber) else "—"
	self.name.Text = state.selectedName or ""
	self.energy.Size = UDim2.fromScale(math.clamp(state.stamina or 0, 0, 1), 1)
end

function MatchHud:showBanner(caption, phase)
	self.toast.Visible = caption ~= nil
	Air.reveal(self.toast, if caption then phase else nil)
	if caption then
		self.toastText.Text = caption
	end
end

function MatchHud:showCoach(mode, device, settings)
	local key = mode .. "/" .. device .. "/" .. ControlGlyphs.family(settings)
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

function MatchHud:showLive(replaying, academy)
	self.ticker.Visible = not replaying and not academy
	self.radar.Visible, self.selectedCard.Visible = not replaying, not replaying
	if replaying then
		self.toast.Visible = false
	end
	local extra = if self.shootoutStrip.Visible then 32 else 0
	self.toast.Position = UDim2.fromOffset(self.margin, self.top + math.ceil((45 + extra) * self.hudScale))
	if self.noRadar then
		self.radar.Visible = false
	end
end

function MatchHud:resize(viewport)
	local amount, margin, top, bottom = Air.metrics(viewport)
	self.hudScale, self.margin, self.top, self.bottom = amount, margin, top, bottom
	self.viewport = viewport
	self.ticker.Position = UDim2.fromOffset(margin, top)
	self.pauseButton.Position = UDim2.new(1, -margin, 0, top)
	self.coach.Position = UDim2.new(1, -margin, 1, -bottom)
	self.touch = nil
	for _, control in self.scales do
		control.Scale = if control.Parent == self.pauseButton then math.clamp(amount, 1, 1.15) else amount
	end
end

function MatchHud:showPower(power, hidden, touch)
	if touch ~= self.touch and self.viewport then
		self.touch = touch
		local factor = Air.touchScale(self.viewport)
		local width = self.viewport.X
		local left = math.max(if touch then 24 + 112 * factor else 0, self.margin + 217 * self.hudScale)
		local right = if touch then width - 14 - 249 * factor else width - self.margin - 235 * self.hudScale
		local gap = right - left
		self.noRadar = gap < 111
		local x = math.round(
			if self.noRadar then width * 0.5 else math.clamp(width * 0.5, left + gap * 0.36, right - gap * 0.36)
		)
		local radarScale = math.max(0.55, math.min(0.85 * self.hudScale, math.min(x - left, right - x) / 88))
		if gap < 200 then
			x = math.round((right + left) * 0.5)
			radarScale = math.max(0.55, math.min(0.85 * self.hudScale, gap / 180))
		end
		if self.noRadar then
			x = math.round(width / 2)
		end
		self.radarScale.Scale = radarScale
		self.radar.Position = UDim2.new(0, x, 1, -self.bottom)
		local clearance = if self.noRadar then (if touch then 200 * factor + 17 else 52) else 102 * radarScale
		self.powerBox.Position = UDim2.new(0, x, 1, -self.bottom - math.ceil(clearance))
		self.selectedCard.Position = UDim2.new(0, self.margin, 1, if touch then -9 else -self.bottom)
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
			local poses = camera.liveFrames and camera.liveFrames[model]
			dot.Position = radarPosition(if poses then poses[1].Position else root.Position)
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
