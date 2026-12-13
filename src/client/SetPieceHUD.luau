local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local ControlGlyphs = require(script.Parent.ControlGlyphs)
local Theme = require(script.Parent.Theme)
local Air = require(script.Parent.OnAir)
local UIIcons = require(script.Parent.UIIcons)

local SetPieceHUD = {}
SetPieceHUD.__index = SetPieceHUD

local Piece, Field, Ball = Constants.SetPiece, Constants.Field, Constants.Ball
local optimal = Color3.fromRGB(143, 239, 133)
local warning = Color3.fromRGB(253, 139, 120)
local grades = {
	Perfect = { "TIMING OPTIMAL", optimal },
	Good = { "BON TIMING", Theme.gold },
	Off = { "HORS TIMING", warning },
}
local techniques = {
	Straight = "Frappe droite",
	Curl = "Frappe enroulée",
	Drive = "Frappe rasante",
	Chip = "Frappe levée",
}

local function frame(parent, name, size, color, transparency)
	local result = Instance.new("Frame")
	result.Name, result.Size = name, size
	result.BackgroundColor3, result.BackgroundTransparency = color, transparency or 0
	result.BorderSizePixel, result.Interactable = 0, false
	result.Parent = parent
	return result
end

local function corner(obj, radius)
	local curve = Instance.new("UICorner")
	curve.CornerRadius, curve.Parent = UDim.new(0, radius), obj
end

local function outline(parent, hue, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness, stroke.Transparency = hue, thickness, transparency or 0
	stroke.Parent = parent
	return stroke
end

local function label(parent, name, height, size, color)
	local obj = Instance.new("TextLabel")
	obj.Name, obj.TextSize, obj.Font = name, size, Enum.Font.GothamMedium
	obj.Size = UDim2.new(1, 0, 0, height)
	obj.BackgroundTransparency, obj.Interactable = 1, false
	obj.TextColor3, obj.TextXAlignment = color, Enum.TextXAlignment.Left
	obj.Parent = parent
	return obj
end

local function ring(parent, name, color, thickness, transparency)
	local circle = frame(parent, name, UDim2.fromOffset(1, 1), Theme.ink, 1)
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	local rounded = Instance.new("UICorner")
	rounded.CornerRadius, rounded.Parent = UDim.new(0.5, 0), circle
	return circle, outline(circle, color, thickness, transparency)
end

local function meter(panel, name)
	local container = frame(panel, name, UDim2.fromOffset(1, 30), Theme.ink, 1)
	local value = label(container, "Valeur", 18, 12, Theme.ice)
	local track = frame(container, "Rail", UDim2.new(1, 0, 0, 4), Theme.line, 0.31)
	track.Position = UDim2.fromOffset(0, 21)
	corner(track, 2)
	local fill = frame(track, "Niveau", UDim2.fromScale(0, 1), Theme.mint)
	corner(fill, 2)
	return container, value, fill, track
end

local function touchButton(parent, name, title, size)
	local button = Instance.new("TextButton")
	button.Name, button.Text, button.Size = name, title, size
	button.TextColor3, button.BackgroundColor3 = Theme.ice, Theme.raised
	button.Font, button.TextSize = Enum.Font.GothamBold, 14
	button.AutoButtonColor, button.Selectable, button.BorderSizePixel = true, false, 0
	corner(button, 6)
	button.Parent = parent
	return button
end

function SetPieceHUD.new(parent, settings)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder, gui.IgnoreGuiInset = "PleinAxeCoupsDePiedArretes", 22, true
	gui.ResetOnSpawn, gui.Enabled, gui.Parent = false, false, parent

	local guides = frame(gui, "Visée", UDim2.fromScale(1, 1), Theme.ink, 1)
	local marks = {}
	for index = 1, 11 do
		local dot = frame(guides, "Point", UDim2.fromOffset(5, 5), Theme.ice, 0.15)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		corner(dot, 6)
		outline(dot, Theme.ink, 1, 0.45)
		marks[index] = dot
	end
	local reticle = ring(guides, "Cible", Theme.mint, 2, 0)
	UIIcons.mount(reticle, "Target", 1, 1, 16, Theme.ice)
	local timing = frame(gui, "Timing", UDim2.fromScale(1, 1), Theme.ink, 1)
	local zone, zoneStroke = ring(timing, "ZoneOptimale", optimal, 3, 0.10)
	local pulse, pulseStroke = ring(timing, "Pulsation", Theme.ice, 2, 0.06)
	local marker = frame(timing, "Centre", UDim2.fromOffset(5, 5), Theme.ice, 0.14)
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	corner(marker, 3)
	outline(marker, Theme.ink, 1, 0.35)

	local panel = frame(gui, "Aide", UDim2.fromOffset(468, 109), Air.base, 0.08)
	panel.Interactable = true
	panel.AnchorPoint = Vector2.new(0.5, 1)
	corner(panel, 4)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local badge = frame(panel, "Signal", UDim2.fromOffset(31, 31), Theme.mint)
	badge.Position = UDim2.fromOffset(10, 9)
	corner(badge, 5)
	UIIcons.mount(badge, "Target", 6, 6, 19, Theme.ink)

	local title = label(panel, "Action", 26, 19, Theme.ice)
	title.Position, title.FontFace = UDim2.fromOffset(51, 10), Theme.display
	local status = label(panel, "État", 26, 13, Theme.mint)
	status.Position, status.Size = UDim2.new(0.5, 0, 0, 11), UDim2.new(0.5, -12, 0, 26)
	status.TextXAlignment, status.Font = Enum.TextXAlignment.Right, Enum.Font.GothamBold
	local rule = frame(panel, "Séparateur", UDim2.new(1, -22, 0, 1), Theme.line, 0.48)
	rule.Position = UDim2.fromOffset(11, 45)
	local caption = label(panel, "Commandes", 33, 12, Theme.gray)
	caption.Position, caption.Size = UDim2.fromOffset(11, 74), UDim2.new(1, -22, 0, 29)
	caption.TextWrapped = true
	local powerCard, powerValue, power = meter(panel, "Puissance")
	local spinCard, spinValue, spin, spinTrack = meter(panel, "Effet")
	local zero = frame(spinTrack, "Centre", UDim2.fromOffset(2, 7), Theme.ice, 0.15)
	zero.AnchorPoint, zero.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

	local touchControls = frame(panel, "RéglagesTactiles", UDim2.new(1, -22, 0, 44), Theme.ink, 1)
	touchControls.Position = UDim2.fromOffset(11, 101)
	touchControls.Interactable = true
	touchControls.Visible = false
	local minus = touchButton(touchControls, "EffetGauche", "−", UDim2.fromOffset(44, 44))
	local plus = touchButton(touchControls, "EffetDroite", "+", UDim2.fromOffset(44, 44))
	plus.AnchorPoint, plus.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
	local cycle = touchButton(touchControls, "Technique", "Technique", UDim2.new(1, -100, 0, 44))
	cycle.Position = UDim2.fromOffset(50, 0)

	local self = setmetatable({
		gui = gui,
		panel = panel,
		panelScale = scale,
		badge = badge,
		rule = rule,
		title = title,
		status = status,
		caption = caption,
		timing = timing,
		zone = zone,
		zoneStroke = zoneStroke,
		pulse = pulse,
		pulseStroke = pulseStroke,
		marker = marker,
		guides = guides,
		marks = marks,
		reticle = reticle,
		settings = settings,
		powerCard = powerCard,
		powerValue = powerValue,
		power = power,
		spinCard = spinCard,
		spinValue = spinValue,
		spin = spin,
		touchControls = touchControls,
		cycle = cycle,
		shownPower = 0,
	}, SetPieceHUD)
	minus.Activated:Connect(function()
		if self.input and self.input.adjustSetPieceSpin then
			self.input:adjustSetPieceSpin(-0.2)
		end
	end)
	plus.Activated:Connect(function()
		if self.input and self.input.adjustSetPieceSpin then
			self.input:adjustSetPieceSpin(0.2)
		end
	end)
	cycle.Activated:Connect(function()
		if self.input and self.input.cycleSetPieceTechnique then
			self.input:cycleSetPieceTechnique(1)
		end
	end)
	return self
end

local function readContext(state)
	local restart, shootout = state.restart, state.shootout
	if restart and restart.ready and restart.aim then
		local penalty = restart.kind == "Penalty"
		if restart.canTake or (penalty and restart.aim.defending) then
			return {
				id = restart.id,
				penalty = penalty,
				defending = not restart.canTake,
				detail = restart.aim,
				seconds = restart.seconds,
			}
		end
	elseif shootout and (shootout.stage == "Aim" or shootout.stage == "Flight") then
		return {
			id = "Shootout" .. shootout.side,
			penalty = true,
			defending = shootout.side == "A",
			detail = shootout,
			seconds = shootout.seconds,
			flying = shootout.stage == "Flight",
		}
	elseif state.penaltyFlight and state.penaltyFlight.defending then
		return {
			id = "Défense",
			penalty = true,
			defending = true,
			detail = state.penaltyFlight,
			flying = true,
		}
	end
	return nil
end

function SetPieceHUD:onState(state)
	if state.isHost == false or state.phase == "Paused" or state.phase == "Menu" or state.phase == "Fulltime" then
		self.piece, self.feedbackUntil = nil, nil
		self.shownPower = 0
		return
	end
	local piece = readContext(state)
	local previous = self.piece
	local now = os.clock()
	if not piece then
		if
			previous
			and self.feedbackUntil
			and now < self.feedbackUntil
			and (state.phase == "Playing" or state.phase == "Goal")
			and not state.restart
		then
			previous.flying = true
		else
			self.piece = nil
		end
		return
	end
	if not previous or previous.id ~= piece.id then
		self.shownPower, self.feedbackUntil = 0, nil
	end
	self.piece = piece
	if not piece.defending and piece.detail.grade and not self.feedbackUntil then
		self.feedbackUntil = now + 1.15
	end
	self.receivedAt = now
	self.sentAt = state.sentAt
end

local function viewLabel(settings, device, defending)
	if device == "touch" then
		return "Joystick"
	elseif device == "gamepad" then
		return ControlGlyphs.label(settings, device, if defending then "moveStick" else "aimStick")
	elseif (device == "mouse" or device == "keyboard") and settings.pcMode ~= 3 and not defending then
		return "Souris"
	end
	return ControlGlyphs.label(settings, "keyboard", "moveLeft")
		.. " ←   "
		.. ControlGlyphs.label(settings, "keyboard", "moveRight")
		.. " →"
end

function SetPieceHUD:layout(viewport, touch, hasTouchControls, penalty)
	local upright = touch and viewport.X < viewport.Y and viewport.X < 605
	local compact = touch and (viewport.Y < 525 or upright)
	local width = if touch
		then math.min(if compact then 294 else 345, viewport.X - 32)
		else math.clamp(viewport.X * 0.72, 254, 470)
	local height = if compact then (if hasTouchControls then 83 else 66) elseif hasTouchControls then 153 else 109
	self.panel.Size = UDim2.fromOffset(width, height)
	self.panel.AnchorPoint = Vector2.new(0.5, 1)
	if upright then
		local hudScale, _, top = Air.metrics(viewport)
		self.panelScale.Scale = 1
		self.panel.AnchorPoint = Vector2.new(0.5, 0)
		self.panel.Position = UDim2.fromOffset(math.round(viewport.X * 0.5), top + math.ceil(54 * hudScale) + 9)
	elseif compact then
		local hudScale, margin, top = Air.metrics(viewport)
		local clear = viewport.X - margin * 2 - 54 - 405 * hudScale
		local above = clear >= width * 0.72
		self.panelScale.Scale = if above
			then math.min(1, clear / width)
			else math.min(0.86, (viewport.X * 0.5 - margin) / width)
		self.panel.AnchorPoint = if above then Vector2.new(1, 0) else Vector2.zero
		self.panel.Position = if above
			then UDim2.fromOffset(viewport.X - margin - 54, top)
			else UDim2.fromOffset(margin, top + math.ceil((if penalty then 78 else 45) * hudScale))
	else
		self.panelScale.Scale = 1
		self.panel.Position = UDim2.new(0.5, 0, 1, -15)
		if touch then
			local hudScale, margin, top = Air.metrics(viewport)
			self.panel.AnchorPoint = Vector2.zero
			self.panel.Position = UDim2.fromOffset(margin, top + math.ceil(78 * hudScale))
		end
	end
	local half = math.floor(width / 2)
	self.badge.Visible, self.rule.Visible = not compact, not compact
	self.title.Visible = not hasTouchControls or not compact
	self.status.Visible = self.title.Visible
	self.title.Position = if compact then UDim2.fromOffset(10, 2) else UDim2.fromOffset(51, 10)
	self.title.Size = UDim2.fromOffset(115, 26)
	self.status.Position = if compact then UDim2.new(0.5, 0, 0, 2) else UDim2.new(0.5, 0, 0, 11)
	self.touchControls.Position = UDim2.fromOffset(11, if compact then 34 else 101)
	local rail = if compact then (if penalty then 24 else 4) else 49
	self.powerCard.Position, self.powerCard.Size =
		UDim2.fromOffset(11, rail), UDim2.fromOffset(if compact and penalty then width - 22 else half - 19, 26)
	self.spinCard.Position, self.spinCard.Size = UDim2.fromOffset(half + 6, rail), UDim2.fromOffset(half - 17, 26)
	self.title.TextSize = if compact then 16 else 19
	self.status.TextSize = if compact then 12 else 13
	self.caption.TextSize = if compact then 11 else 12
	return compact
end

local function project(view, widget, at)
	local point, visible = view:WorldToViewportPoint(at)
	widget.Visible = visible and point.Z > 0
	widget.Position = UDim2.fromOffset(point.X, point.Y)
end

function SetPieceHUD:showTiming(view, ball, grade, pulse, scale)
	local function diameter(value)
		return (26 + 76 * value) * scale
	end
	-- The fixed green ring is the actual optimal radius, also visible before reaching it.
	local optimalSize, pulseSize = diameter(Piece.PenaltyPerfectRadius), diameter(pulse)
	self.zone.Size, self.pulse.Size =
		UDim2.fromOffset(optimalSize, optimalSize), UDim2.fromOffset(pulseSize, pulseSize)
	self.pulseStroke.Color = (grades[grade] or grades.Off)[2]
	self.pulseStroke.Thickness = if grade == "Perfect" then 3 else 2
	self.zoneStroke.Transparency = if grade == "Perfect" then 0.05 else 0.18
	project(view, self.zone, ball)
	project(view, self.pulse, ball)
	project(view, self.marker, ball)
end

local function shortFreeKickGuide(origin, direction, spin, technique, power, fraction)
	local layout = Piece.FreeKick and Piece.FreeKick.Profiles
	local shot = layout and (layout[technique] or layout.Straight)
	local speed, lift, bend = 56, 9, spin * 25
	if shot then
		local charge = math.max(0.16, power)
		speed = (shot.forward + (shot.charged - shot.forward) * charge) / Ball.Mass * 0.96
		lift = (shot.lift + (shot.loft - shot.lift) * charge) / Ball.Mass
		bend = (shot.curve or 0) * (0.63 + 0.62 * charge) * spin
	end
	local time = math.min(0.38, (Piece.AimDistance or 32) / speed) * fraction
	local right = Vector3.new(-direction.Z, 0, direction.X)
	local travel = speed * (1 - math.exp(-Ball.Drag * time)) / Ball.Drag
	local damping = Ball.AirSpinDamping
	local spinTravel = time / damping - (1 - math.exp(-damping * time)) / damping ^ 2
	local curve = bend * spinTravel * math.min(1, speed / 44)
	local height = math.max(0.06, lift * time - 0.5 * Ball.Gravity * time ^ 2)
	return origin + direction * travel + right * curve + Vector3.yAxis * height
end

function SetPieceHUD:showGuide(view, origin, piece, direction, spin, technique, power, kind)
	local target, arc
	if piece.penalty then
		local facing = piece.detail.facing or Vector3.xAxis
		local attack = if facing.X >= 0 then 1 else -1
		local aim = Math.penaltyAim(direction, attack)
		direction = Math.penaltyDirection(origin, attack, aim)
		local distance = (attack * Field.HalfLength - origin.X) / direction.X
		local profile = Piece.PenaltyProfiles[kind] or Piece.PenaltyProfiles.shoot
		local charge = math.max(0.16, power)
		local height = profile.height + profile.rise * charge
		local speed = profile.speed + profile.gain * charge
		local duration = -math.log(math.max(0.04, 1 - Ball.Drag * distance / speed)) / Ball.Drag
		arc = 0.5 * Ball.Gravity * duration ^ 2
		target = Math.planar(origin) + direction * distance + Vector3.yAxis * height
	end
	for index, dot in self.marks do
		local fraction = (index + 1.35) / (#self.marks + 2.3)
		local point = if target
			then origin:Lerp(target, fraction) + Vector3.yAxis * (arc * fraction * (1 - fraction))
			else shortFreeKickGuide(origin, direction, spin, technique, power, fraction)
		local size = if index % 3 == 0 then 5 else 3
		dot.Size = UDim2.fromOffset(size, size)
		dot.BackgroundColor3 = if index % 3 == 0 then Theme.mint else Theme.ice
		project(view, dot, point)
	end
	self.reticle.Size = UDim2.fromOffset(18, 18)
	project(view, self.reticle, target or shortFreeKickGuide(origin, direction, spin, technique, power, 1))
end

function SetPieceHUD:update(ball, input, hidden)
	local camera, piece = workspace.CurrentCamera, self.piece
	local feedback = piece and piece.detail.grade
	local releaseVisible = feedback and (not self.feedbackUntil or os.clock() <= self.feedbackUntil)
	local active = piece ~= nil
		and ball ~= nil
		and camera ~= nil
		and not hidden
		and (not piece.flying or piece.defending or releaseVisible)
	self.gui.Enabled = active == true
	if not active then
		self.input = nil
		return
	end
	self.input = input
	local device, detail = ControlGlyphs.activeDevice(), piece.detail
	local runup = detail.runup or detail.windup
	local touch = device == "touch"
	local preview = input.setPiecePreview and input:setPiecePreview()
	local power = if preview and preview.power then preview.power else input:power()
	local spin = math.clamp(preview and preview.spin or detail.spin or 0, -1, 1)
	local technique = (if runup then detail.technique else nil)
		or (preview and preview.technique)
		or detail.technique
		or "Straight"
	if not runup and not piece.flying then
		self.shownPower = math.clamp(power, 0, 1)
	elseif preview and preview.power then
		self.shownPower = math.clamp(preview.power, 0, 1)
	end
	power = self.shownPower
	local aimLabel = viewLabel(self.settings, device, piece.defending)
	local shoot = ControlGlyphs.label(self.settings, device, "shoot")
	local hasTouchControls = touch and not piece.penalty and not runup

	local compact = self:layout(camera.ViewportSize, touch, hasTouchControls, piece.penalty)
	self.touchControls.Visible = hasTouchControls
	self.guides.Visible = not piece.defending and not runup and not piece.flying
	self.timing.Visible = piece.penalty and not piece.defending and not piece.flying
	self.powerCard.Visible = not piece.defending
	self.spinCard.Visible = not piece.penalty and not piece.defending
	self.caption.Visible = not compact or not hasTouchControls
	self.title.Text = if piece.penalty then "PENALTY" else "COUP FRANC"
	self.status.TextColor3 = Theme.mint
	self.power.Size = UDim2.fromScale(power, 1)
	self.powerValue.Text = string.format("PUISSANCE  %d %%", math.round(power * 100))
	if piece.defending then
		self.status.Text = "GARDIEN"
		local dive = ControlGlyphs.label(self.settings, device, "keeper")
		self.caption.Text = if piece.flying
			then aimLabel .. "   Déplace-toi   ·   " .. (if touch
				then "Appuie sur Plonger"
				else dive .. "   Plonge")
			else aimLabel .. "   Place-toi sur la ligne"
		self.caption.Position = UDim2.fromOffset(11, if compact then 28 else 55)
		return
	end

	self.caption.Position = UDim2.fromOffset(11, if compact then 40 else 75)
	local aim = if preview and preview.direction then preview.direction else input:rawAim()
	local facing = detail.facing or Vector3.xAxis
	if piece.penalty then
		local elapsed = if Math.finite(self.sentAt)
			then workspace:GetServerTimeNow() - self.sentAt
			else os.clock() - (self.receivedAt or os.clock())
		local age = (detail.age or 0) + math.clamp(elapsed, 0, 0.28)
		local pulse = detail.pulse or Math.penaltyPulse(age, Piece.PenaltyPeriod)
		local grade = feedback or Math.penaltyGrade(pulse)
		local timing = grades[grade] or grades.Off
		self.status.Text = if feedback
			then timing[1]
			elseif piece.seconds then string.format("%d s", math.max(0, piece.seconds))
			else ""
		self.status.TextColor3 = if feedback then timing[2] else Theme.mint
		self.caption.Text = if feedback
			then (if grade == "Perfect"
				then "Précision maximale"
				elseif grade == "Good" then "Légère dispersion"
				else "Dispersion plus forte")
			elseif touch then "Vise et relâche dans le vert"
			else aimLabel .. "   Vise   ·   Relâche " .. shoot .. " dans le vert"
		self:showTiming(camera, ball.Position, grade, pulse, math.clamp(camera.ViewportSize.Y / 650, 0.71, 1.23))
	elseif runup then
		self.status.Text = techniques[technique] or techniques.Straight
		self.caption.Text = "Course d’élan"
	else
		self.status.Text = techniques[technique] or techniques.Straight
		self.caption.Text = if touch
			then "Joystick pour viser   ·   Maintiens Tir"
			else aimLabel
				.. "   Visée   ·   "
				.. ControlGlyphs.label(self.settings, device, "call")
				.. "   Technique\n"
				.. ControlGlyphs.label(self.settings, device, "protect")
				.. " + direction   Effet   ·   Maintiens "
				.. shoot
		self.cycle.Text = self.status.Text
	end
	if not piece.penalty then
		self.spinValue.Text = if math.abs(spin) < 0.025
			then "EFFET  Neutre"
			else string.format(
				"EFFET  %s %d %%",
				if spin < 0 then "←" else "→",
				math.round(math.abs(spin) * 100)
			)
		self.spin.Position = UDim2.fromScale(math.min(0.5, 0.5 + spin * 0.5), 0)
		self.spin.Size = UDim2.fromScale(math.abs(spin) * 0.5, 1)
	end
	if self.guides.Visible then
		local direction = if piece.penalty then aim else Math.unit(Math.planar(aim), facing)
		self:showGuide(camera, ball.Position, piece, direction, spin, technique, power, preview and preview.kind)
	end
end

return SetPieceHUD
