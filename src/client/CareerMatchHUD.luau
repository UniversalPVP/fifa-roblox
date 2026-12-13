local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local CareerControls = require(script.Parent.CareerControls)
local ControlGlyphs = require(script.Parent.ControlGlyphs)
local Theme = require(script.Parent.Theme)
local Air = require(script.Parent.OnAir)

local CareerMatchHUD = {}
CareerMatchHUD.__index = CareerMatchHUD

local responses = {
	NoTeammate = "Attends qu’un coéquipier contrôle le ballon.",
	Marked = "Démarque-toi pour te rendre disponible.",
	TooFar = "Rapproche-toi pour offrir une solution.",
	LaneBlocked = "Le défenseur coupe la ligne de passe.",
	Offside = "Hors-jeu. Replace-toi derrière la ligne.",
	NoRun = "Lance ton appel dans l’espace libre.",
	NoCross = "Il faut un porteur sur l’aile et un appel dans la surface.",
	BadShot = "Tir fermé. Le porteur cherche une meilleure position.",
	BetterOption = "Le porteur choisit une autre solution.",
	PossessionChanged = "La possession a changé.",
	Interrupted = "Le jeu est arrêté.",
	Expired = "L’occasion de jouer cet appel est passée.",
}
local accepted = {
	pass = "Passe jouée pour toi",
	through = "Passe dans ta course",
	cross = "Centre envoyé dans la surface",
	shoot = "Ton coéquipier a frappé",
}
local highlight = TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function position(gui, x, y, width, height)
	gui.Position, gui.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
end

local function frame(parent, name, color, transparency)
	local item = Instance.new("Frame")
	item.Name, item.BackgroundColor3, item.BackgroundTransparency = name, color, transparency
	item.BorderSizePixel, item.Interactable, item.Parent = 0, false, parent
	return item
end

local function round(gui, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, radius), gui
end

local function text(parent, name, size, display)
	local label = Instance.new("TextLabel")
	label.Name, label.TextXAlignment = name, Enum.TextXAlignment.Left
	label.BackgroundTransparency, label.Interactable = 1, false
	label.FontFace = if display then Theme.display else Font.fromEnum(Enum.Font.GothamMedium)
	label.TextSize, label.TextColor3 = size, Theme.ice
	label.TextTruncate, label.Parent = Enum.TextTruncate.AtEnd, parent
	return label
end

function CareerMatchHUD.new(parent)
	local panel = frame(parent, "AppelsCarriere", Air.base, 0.17)
	panel.AnchorPoint, panel.Visible = Vector2.new(1, 1), false
	panel.ZIndex = 5
	round(panel, 4)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local title = text(panel, "Titre", 19, true)
	title.Text = "Appels aux coéquipiers"
	position(title, 13, 5, 287, 29)
	local rule = frame(panel, "Separateur", Theme.line, 0.25)
	position(rule, 13, 37, 288, 1)
	local rows = {}
	for index, action in CareerControls.actions do
		local row = frame(panel, action.kind, Theme.raised, 0.38)
		position(row, 13 + (index - 1) % 2 * 146, 44 + math.floor((index - 1) / 2) * 32, 142, 28)
		round(row, 4)
		local glyph = frame(row, "Commande", Theme.ink, 1)
		position(glyph, 2, 0, 51, 28)
		local caption = text(row, "Action", 12, false)
		caption.Text = action.label
		position(caption, 54, 0, 86, 28)
		rows[index] = { root = row, glyph = glyph, spec = action }
	end
	local feedback = frame(panel, "Reponse", Theme.raised, 0.13)
	round(feedback, 4)
	local signal = frame(feedback, "Indicateur", Theme.mint, 0)
	position(signal, 0, 6, 3, 43)
	local headline = text(feedback, "Statut", 14, false)
	local details = text(feedback, "Detail", 11, false)
	position(headline, 10, 4, 266, 17)
	position(details, 10, 22, 267, 29)
	details.TextYAlignment, details.TextWrapped = Enum.TextYAlignment.Top, true
	details.TextColor3 = Theme.gray
	return setmetatable({
		panel = panel,
		scale = scale,
		title = title,
		rule = rule,
		rows = rows,
		feedback = feedback,
		headline = headline,
		details = details,
		signal = signal,
	}, CareerMatchHUD)
end

function CareerMatchHUD:resize(viewport)
	local amount, margin, _, bottom = Air.metrics(viewport)
	self.margin, self.bottom = margin, bottom
	self.scale.Scale = math.clamp(amount, 0.72, 1.10)
	self.padHeight = math.ceil(156 * Air.touchScale(viewport)) + 25
	self.state = nil
end

function CareerMatchHUD:refreshBindings(settings, device)
	local keys = table.create(#self.rows)
	for index, row in self.rows do
		keys[index] = ControlGlyphs.label(settings, device, row.spec.binding)
	end
	local signature = device .. "/" .. ControlGlyphs.family(settings) .. "/" .. table.concat(keys, "/")
	if signature == self.signature then
		return
	end
	self.signature = signature
	for _, row in self.rows do
		ControlGlyphs.show(row.glyph, settings, device, row.spec.binding)
	end
end

function CareerMatchHUD:update(state, settings, device, blocked: boolean)
	local visible = state.isPlayerCareer and state.isHost ~= false and state.phase == "Playing" and not blocked
	local request = if visible then state.playerCareerRequest else nil
	local touch = device == "touch"
	local controls = visible and CareerControls.available(state) and not touch
	self.panel.Visible = controls or request ~= nil
	if not self.panel.Visible then
		self.signature = nil
		return false
	end
	local changed = self.state ~= state or self.device ~= device or self.controls ~= controls
	if not changed then
		return true
	end
	self.state, self.device, self.controls = state, device, controls
	self.panel.Position = UDim2.new(1, -self.margin, 1, if touch then -self.padHeight else -self.bottom)
	self.panel.Size = UDim2.fromOffset(314, if controls then (if request then 175 else 116) else 65)
	self.title.Visible, self.rule.Visible = controls, controls
	self.feedback.Visible = request ~= nil
	position(self.feedback, 13, if controls then 111 else 5, 288, 55)
	if controls then
		self:refreshBindings(settings, device)
	end
	for _, row in self.rows do
		row.root.Visible = controls
		row.root.BackgroundColor3 = if request and request.kind == row.spec.kind
			then Theme.mint:Lerp(Theme.raised, if request.status == "Declined" then 0.88 else 0.70)
			else Theme.raised
	end
	if request then
		local outcome = request.status
		self.headline.Text = if outcome == "Accepted"
			then accepted[request.kind] or "Demande suivie"
			elseif outcome == "Declined" then "Appel refusé"
			else "Appel en cours"
		local teammate = request.playerName or "Coéquipier"
		self.details.Text = if outcome == "Declined"
			then responses[request.reason] or "Le porteur conserve une autre option."
			else teammate
		self.signal.BackgroundColor3 = if outcome == "Declined" then Theme.gold else Theme.mint
		local stamp = tostring(request.id) .. "/" .. outcome
		if self.stamp ~= stamp and not GuiService.ReducedMotionEnabled then
			if self.flash then
				self.flash:Cancel()
			end
			self.feedback.BackgroundTransparency = 0.44
			self.flash = TweenService:Create(self.feedback, highlight, { BackgroundTransparency = 0.13 })
			self.flash:Play()
		end
		self.stamp = stamp
	end
	return true
end

return CareerMatchHUD
