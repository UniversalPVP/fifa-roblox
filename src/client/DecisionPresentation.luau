local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local DecisionPresentation = {}
DecisionPresentation.__index = DecisionPresentation

local headings = { FreeKick = "FAUTE", Penalty = "PENALTY", Offside = "HORS-JEU", Advantage = "AVANTAGE" }
local restartNames = { FreeKick = "Coup franc", Penalty = "Penalty", Offside = "Coup franc" }
local danger = Color3.fromRGB(255, 114, 110)
local width = 436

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

function DecisionPresentation.new(parent)
	local panel = Instance.new("CanvasGroup")
	panel.Name = "DecisionArbitrale"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 76)
	panel.Size = UDim2.fromOffset(width, 70)
	panel.BackgroundColor3 = Theme.ink
	panel.BackgroundTransparency = 0.1
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.ZIndex = 8
	panel.Parent = parent
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local cut = Instance.new("Frame")
	cut.Name = "Marque"
	cut.Size = UDim2.new(0, 4, 1, 0)
	cut.BackgroundColor3 = Theme.gold
	cut.BorderSizePixel = 0
	cut.Parent = panel

	local heading = text(panel, "Decision", 16, 8, 177, 24, 19, Theme.ice, true)
	local result = text(panel, "Reprise", 16, 35, 405, 20, 15, Theme.ice, true)
	local detail = text(panel, "Joueurs", 16, 57, 405, 20, 13, Theme.gray, false)
	local sanction = text(panel, "Sanction", 189, 10, 106, 19, 12, Theme.gold, true)
	local skip = Instance.new("TextButton")
	skip.Name = "Passer"
	skip.Size = UDim2.fromOffset(128, 27)
	skip.Position = UDim2.fromOffset(298, 6)
	skip.BackgroundColor3 = Theme.raised
	skip.BackgroundTransparency = 0.22
	skip.BorderSizePixel = 0
	skip.Font = Enum.Font.GothamBold
	skip.TextColor3 = Theme.ice
	skip.TextSize = 12
	skip.Selectable = false
	skip.Parent = panel
	local self = setmetatable({
		panel = panel,
		scale = scale,
		accent = cut,
		heading = heading,
		result = result,
		detail = detail,
		sanction = sanction,
		skipButton = skip,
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
	self.scale.Scale = math.clamp((viewport.X - 30) / width, 0.2, 1)
	self.panel.Position = UDim2.new(0.5, 0, 0, if viewport.Y < 465 then 66 else 76)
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
	self.panel.GroupTransparency = 0
	if visible and not GuiService.ReducedMotionEnabled then
		self.panel.GroupTransparency = 0.44
		self.tween = TweenService:Create(self.panel, TweenInfo.new(0.13), { GroupTransparency = 0 })
		self.tween:Play()
	end
end

function DecisionPresentation:skip(): boolean
	local decision = self.current
	if not decision or decision.kind == "Advantage" then
		return false
	end
	self.skipped = decision.id
	self.current = nil
	self:show(false)
	return true
end

function DecisionPresentation:update(state, home, away, device)
	local decision = state.decision
	if state.phase == "Menu" then
		self.skipped = nil
	end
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
		self:show(false)
		return
	end
	self.current = decision
	local advantage = decision.kind == "Advantage"
	local awarded = if decision.side == "H" then home else away
	local card = decision.card
	local accent = if card == "Red" then danger elseif advantage then Theme.mint else Theme.gold
	self.accent.BackgroundColor3 = accent
	self.heading.Text = headings[decision.kind]
	self.heading.TextColor3 = accent
	self.sanction.TextColor3 = accent
	self.sanction.Text = if card == "Yellow"
		then "CARTON JAUNE"
		elseif card == "Red" then "CARTON ROUGE"
		elseif decision.warning then "« ATTENTION. »"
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
	self.detail.Text = if namedOffender and namedVictim
		then offender .. " sur " .. victim
		elseif namedOffender then offender
		else ""
	self.detail.Visible = self.detail.Text ~= ""
	self.panel.Size = UDim2.fromOffset(width, if self.detail.Visible then 84 else 64)
	self.skipButton.Visible = not advantage
	self:setDevice(device)
	self:show(true)
end

return DecisionPresentation
