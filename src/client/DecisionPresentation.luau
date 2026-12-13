local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Interaction = require(script.Parent.MenuInteraction)
local Theme = require(script.Parent.Theme)
local Air = require(script.Parent.OnAir)
local UIIcons = require(script.Parent.UIIcons)
local Prep = require(ReplicatedStorage:WaitForChild("PleinAxe"):WaitForChild("Constants")).RestartPreparation

local DecisionPresentation = {}
DecisionPresentation.__index = DecisionPresentation

local headings = { FreeKick = "FAUTE", Penalty = "PENALTY", Offside = "HORS-JEU", Advantage = "AVANTAGE" }
local decisionStages = {
	Appeal = "Contestation",
	Settle = "L’arbitre calme les joueurs",
}
local restartNames = { FreeKick = "Coup franc", Penalty = "Penalty", Offside = "Coup franc" }
local preparationNames = {
	Corner = "CORNER",
	Touch = "TOUCHE",
	GoalKick = "SIX MÈTRES",
	FreeKick = "COUP FRANC",
	Offside = "HORS-JEU",
}
local stages = {
	Recover = "Le tireur récupère le ballon",
	Approach = "Le tireur rejoint le point de reprise",
	Place = "Le tireur prépare le ballon",
	Settle = "Derniers placements",
}
local skipTimeout = 0.65
local danger = Color3.fromRGB(255, 114, 110)
local width = 438
local function corner(obj, radius)
	local curve = Instance.new("UICorner")
	curve.CornerRadius, curve.Parent = UDim.new(0, radius), obj
end

local function text(parent, name, x, y, w, h, size, color, bold)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.fromOffset(w, h)
	label.Position = UDim2.fromOffset(x, y)
	label.BackgroundTransparency = 1
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	label.Text = ""
	label.TextColor3 = color
	label.TextSize = size
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

function DecisionPresentation.new(parent, send)
	local panel = Instance.new("CanvasGroup")
	panel.Name = "DecisionArbitrale"
	panel.AnchorPoint = Vector2.new(0, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 76)
	panel.Size = UDim2.fromOffset(width, 70)
	panel.BackgroundColor3 = Air.base
	panel.BackgroundTransparency = 0.1
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.ZIndex = 8
	panel.Parent = parent
	corner(panel, 3)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local cut = Instance.new("Frame")
	cut.Name = "Signal"
	cut.Size, cut.Position = UDim2.fromOffset(35, 44), UDim2.fromOffset(9, 10)
	cut.BackgroundColor3 = Theme.gold
	cut.BorderSizePixel, cut.Interactable = 0, false
	cut.Parent = panel
	corner(cut, 2)
	local icons = {
		restart = UIIcons.mount(cut, "Flag", 8, 12, 19, Theme.ink),
		decision = UIIcons.mount(cut, "Whistle", 8, 12, 19, Theme.ink),
	}

	local heading = text(panel, "Decision", 55, 7, 126, 26, 19, Theme.ice, true)
	heading.FontFace = Theme.display
	local result = text(panel, "Reprise", 55, 34, 272, 21, 13, Theme.ice, true)
	local detail = text(panel, "Joueurs", 55, 56, 371, 21, 14, Air.soft, false)
	local sanction = text(panel, "Sanction", 180, 11, 136, 19, 13, Theme.gold, true)
	local skip = Instance.new("TextButton")
	skip.Name = "Passer"
	skip.Size = UDim2.fromOffset(107, 44)
	skip.Position = UDim2.fromOffset(322, 10)
	skip.BackgroundColor3 = Air.raised
	skip.BackgroundTransparency = 0.22
	skip.BorderSizePixel = 0
	skip.Font = Enum.Font.GothamBold
	skip.TextColor3 = Theme.ice
	skip.TextSize = 11
	skip.AutoButtonColor, skip.Selectable = false, false
	skip.Parent = panel
	Interaction.tint(skip, "BackgroundColor3", Air.raised, Air.raised:Lerp(Theme.ice, 0.1))
	corner(skip, 4)
	local veil = Instance.new("Frame")
	veil.Name = "TransitionReprise"
	veil.Size = UDim2.fromScale(1, 1)
	veil.BackgroundColor3 = Theme.ink
	veil.BackgroundTransparency = 1
	veil.BorderSizePixel = 0
	veil.Interactable = false
	veil.Visible = false
	veil.ZIndex = 6
	veil.Parent = parent
	local self = setmetatable({
		panel = panel,
		scale = scale,
		accent = cut,
		icons = icons,
		heading = heading,
		result = result,
		detail = detail,
		sanction = sanction,
		skipButton = skip,
		veil = veil,
		send = send,
	}, DecisionPresentation)
	skip.Activated:Connect(function()
		self:skip()
	end)
	return self
end

function DecisionPresentation:setDevice(device)
	self.skipButton.Text = if device == "gamepad"
		then "B / Rond · Passer"
		elseif device == "touch" then "Passer"
		else "Entrée · Passer"
end

function DecisionPresentation:resize(viewport)
	local amount, margin, top = Air.metrics(viewport)
	self.scale.Scale = math.min((viewport.X - margin * 2) / width, math.max(0.78, amount), 1.2)
	self.panel.Position = UDim2.fromOffset(margin, top + math.ceil(45 * amount))
end

function DecisionPresentation:show(visible: boolean)
	if self.panel.Visible == visible then
		return
	end
	if self.tween then
		self.tween:Cancel()
		self.tween = nil
	end
	self.panel.Visible = visible
	if not visible then
		Air.reveal(self.panel, nil)
	end
	self.panel.GroupTransparency = 0
	if visible and not GuiService.ReducedMotionEnabled then
		self.panel.GroupTransparency = 0.44
		self.tween = TweenService:Create(self.panel, TweenInfo.new(0.13), { GroupTransparency = 0 })
		self.tween:Play()
	end
end

function DecisionPresentation:skip(): boolean
	local decision = self.current
	if decision and decision.kind ~= "Advantage" then
		if not self.canSkipDecision then
			return true
		end
		self.decisionSkipAt = os.clock()
		self.skipped = decision.id
		self.current = nil
		self:show(false)
		self.send("SkipDecision", { id = decision.id })
		return true
	end
	if not self.canSkipPreparation or self.skipRequested then
		return false
	end
	self.skipRequested = os.clock()
	self.currentPreparation = nil
	self.skipButton.Visible = false
	self.send("SkipPrep", { id = self.preparationId })
	return true
end

function DecisionPresentation:readPreparation(state, restart)
	local preparation = restart and restart.preparation
	local present = preparation and not restart.ready and state.phase ~= "Paused" and not state.academy
	local id = if present then restart.id else nil
	if id ~= self.preparationId then
		self.skipRequested = nil
	end
	if not present then
		self.preparation, self.currentPreparation, self.preparationId = nil, nil, nil
		self.canSkipPreparation = false
		return
	end
	if self.preparationId ~= id or self.preparationElapsed ~= preparation.elapsed then
		self.preparationReceived = os.clock()
	end
	self.preparation = preparation
	self.preparationId = id
	self.preparationElapsed = preparation.elapsed
	self.canSkipPreparation = state.isHost ~= false
		and not state.decision
		and type(id) == "number"
		and not preparation.skipped
		and preparation.canSkip ~= false
		and preparation.elapsed >= Prep.SkipAfter
end

function DecisionPresentation:showPreparation(restart, awarded, device)
	local prep = self.preparation
	local name = preparationNames[restart.kind]
	if not name then
		self.currentPreparation = nil
		self:show(false)
		return
	end
	self.currentPreparation = if self.skipRequested or prep.skipped then nil else prep
	Air.reveal(self.panel, "prep" .. tostring(self.preparationId))
	self.accent.BackgroundColor3 = Air.key
	self.icons.restart.Visible, self.icons.decision.Visible = true, false
	self.heading.Text, self.heading.TextColor3 = name, Air.key
	self.sanction.Text = awarded.code
	self.sanction.TextColor3 = Theme.gray
	self.result.Text = if self.skipRequested
		then "La reprise se prépare…"
		elseif prep.stage == "Recover" and restart.kind == "Touch" then "Le lanceur récupère le ballon"
		elseif prep.stage == "Place" and restart.kind == "Touch" then "Le lanceur ajuste son appui"
		else stages[prep.stage] or "Préparation de la reprise"
	self.detail.Text = if prep.stage == "Approach" and restart.kind == "Corner"
		then "Les joueurs se placent dans la surface"
		elseif prep.stage == "Approach" and restart.kind == "Touch" then "Les partenaires se démarquent"
		else ""
	self.detail.Visible = self.detail.Text ~= ""
	self.panel.Size = UDim2.fromOffset(width, if self.detail.Visible then 84 else 64)
	self.skipButton.Visible = self.canSkipPreparation and not self.skipRequested
	self:setDevice(device)
	self:show(true)
end

function DecisionPresentation:updateFrame(dt)
	local now = os.clock()
	local pending = self.skipRequested
	if pending and now - pending >= skipTimeout then
		self.skipRequested = nil
		pending = nil
	end
	local preparation = self.preparation
	local opacity = 0
	if preparation and not GuiService.ReducedMotionEnabled then
		if pending then
			opacity = math.clamp((now - pending) / 0.08, 0, 1) * 0.97
		elseif type(preparation.cutAt) == "number" and type(preparation.cutDuration) == "number" then
			local elapsed = preparation.elapsed + math.min(0.10, now - self.preparationReceived)
			local distance = elapsed - preparation.cutAt
			local half = math.max(0.09, preparation.cutDuration * 0.5)
			local weight = math.clamp((half - math.abs(distance)) / math.max(0.02, half - 0.047), 0, 1)
			opacity = weight * weight * (3 - 2 * weight) * 0.97
		end
	end
	local previous = self.veilOpacity or 0
	if not preparation and previous > 0.002 then
		opacity = previous * math.exp(-24 * dt)
	end
	self.veilOpacity = opacity
	self.veil.Visible = opacity > 0.002
	if self.veil.Visible then
		self.veil.BackgroundTransparency = 1 - opacity
	end
end

function DecisionPresentation:update(state, home, away, device)
	local decision = state.decision
	if
		not decision
		or state.phase == "Menu"
		or (self.decisionSkipAt and os.clock() - self.decisionSkipAt >= skipTimeout)
	then
		self.skipped, self.decisionSkipAt = nil, nil
	end
	local restart = state.restart
	self:readPreparation(state, restart)
	local active = decision ~= nil
		and headings[decision.kind] ~= nil
		and decision.id ~= self.skipped
		and decision.age < decision.duration
		and not state.academy
		and (
			if decision.kind == "Advantage"
				then state.phase == "Playing"
				else state.restart and not state.restart.ready and state.phase ~= "Paused"
		)
	if not active then
		self.current = nil
		self.canSkipDecision = false
		if self.preparation then
			self:showPreparation(restart, if restart.side == "H" then home else away, device)
		else
			self:show(false)
		end
		return
	end
	Air.reveal(self.panel, "decision" .. tostring(decision.id))
	self.current = decision
	self.currentPreparation = nil
	local advantage = decision.kind == "Advantage"
	self.canSkipDecision = not advantage and state.isHost ~= false and decision.canSkip ~= false
	local awarded = if decision.side == "H" then home else away
	local card = decision.card
	local accent = if card == "Red" then danger elseif advantage then Theme.mint else Theme.gold
	self.accent.BackgroundColor3 = accent
	self.icons.restart.Visible, self.icons.decision.Visible = false, not card
	self.heading.Text = headings[decision.kind]
	self.heading.TextColor3 = accent
	self.sanction.TextColor3 = accent
	self.sanction.Text = if card == "Yellow"
		then "CARTON JAUNE"
		elseif card == "Red" then "CARTON ROUGE"
		elseif decision.warning and decision.stage == "Warning" then "« ATTENTION. »"
		else ""
	self.result.Text = if advantage
		then "Le jeu continue pour " .. awarded.name
		else string.format(
			"%s pour %s   %s",
			restartNames[decision.kind],
			awarded.name,
			if decision.direction == -1 then "←" else "→"
		)
	local offender = decision.offender
	local victim = decision.victim
	local namedOffender = type(offender) == "string" and offender ~= ""
	local namedVictim = type(victim) == "string" and victim ~= ""
	self.detail.Text = if card and namedOffender
		then offender
		elseif decisionStages[decision.stage] and namedOffender then decisionStages[decision.stage]
			.. " · "
			.. offender
		elseif namedOffender and namedVictim then offender .. " sur " .. victim
		elseif namedOffender then offender
		else ""
	self.detail.Visible = self.detail.Text ~= ""
	self.panel.Size = UDim2.fromOffset(width, if self.detail.Visible then 84 else 64)
	self.skipButton.Visible = self.canSkipDecision
	self:setDevice(device)
	self:show(true)
end

return DecisionPresentation
