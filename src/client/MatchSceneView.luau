local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ControlGlyphs = require(script.Parent.ControlGlyphs)
local Interaction = require(script.Parent.MenuInteraction)
local Theme = require(script.Parent.Theme)
local Celebration = require(ReplicatedStorage.PleinAxe.Constants).Celebration

local MatchSceneView = {}
MatchSceneView.__index = MatchSceneView

local emotes = {
	{ id = "Arms", title = "Bras ouverts", key = Enum.KeyCode.One, pad = Enum.KeyCode.DPadLeft, arrow = "←" },
	{ id = "Fist", title = "Poing levé", key = Enum.KeyCode.Two, pad = Enum.KeyCode.DPadUp, arrow = "↑" },
	{ id = "Jump", title = "Saut", key = Enum.KeyCode.Three, pad = Enum.KeyCode.DPadRight, arrow = "→" },
	{ id = "Salute", title = "Salut", key = Enum.KeyCode.Four, pad = Enum.KeyCode.DPadDown, arrow = "↓" },
}

local function place(gui, x, y, width, height)
	gui.Position, gui.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
end

local function round(gui, radius)
	local edge = Instance.new("UICorner")
	edge.CornerRadius, edge.Parent = UDim.new(0, radius), gui
end

local function text(parent, name, size, color, display)
	local label = Instance.new("TextLabel")
	label.Name, label.TextXAlignment = name, Enum.TextXAlignment.Left
	label.BackgroundTransparency, label.Interactable = 1, false
	label.FontFace = if display then Theme.display else Font.fromEnum(Enum.Font.GothamMedium)
	label.TextSize, label.TextColor3 = size, color
	label.TextTruncate, label.Parent = Enum.TextTruncate.AtEnd, parent
	return label
end

local function button(parent, name, pressed)
	local gui = Instance.new("TextButton")
	gui.Name, gui.Text = name, ""
	gui.BackgroundColor3, gui.BackgroundTransparency = Theme.raised, 0.13
	gui.AutoButtonColor, gui.Selectable, gui.BorderSizePixel = false, false, 0
	gui.Parent = parent
	round(gui, 5)
	Interaction.tint(gui, "BackgroundColor3", Theme.raised, Theme.raised:Lerp(Theme.ice, 0.1))
	gui.Activated:Connect(pressed)
	return gui
end

local function strip(parent, name, color)
	local gui = Instance.new("Frame")
	gui.Name, gui.BorderSizePixel = name, 0
	gui.BackgroundColor3, gui.Interactable = color, false
	gui.Parent = parent
	return gui
end

function MatchSceneView.new(parent, config, send)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder = "SceneMatch", 25
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.Enabled = true, false, false
	gui.Parent = parent

	local panel = Instance.new("CanvasGroup")
	panel.Name = "Présentation"
	panel.AnchorPoint, panel.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -24)
	panel.BackgroundColor3, panel.BackgroundTransparency = Theme.ink, 0.10
	panel.BorderSizePixel, panel.Parent = 0, gui
	round(panel, 8)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local accent = strip(panel, "Accent", Theme.mint)
	place(accent, 0, 0, 640, 2)
	local kicker = text(panel, "Contexte", 13, Theme.mint)
	place(kicker, 18, 12, 405, 20)
	local title = text(panel, "Titre", 32, Theme.ice, true)
	place(title, 18, 36, 603, 42)
	local detail = text(panel, "Equipes", 17, Theme.gray)
	place(detail, 18, 84, 603, 30)
	local secondary = text(panel, "Entrants", 15, Theme.ice)
	place(secondary, 18, 115, 603, 25)
	local leftColor = strip(panel, "Domicile", Theme.mint)
	local rightColor = strip(panel, "Extérieur", Theme.ice)
	place(leftColor, 18, 126, 35, 3)
	place(rightColor, 57, 126, 35, 3)
	local self = setmetatable({
		gui = gui,
		panel = panel,
		scale = scale,
		config = config,
		send = send,
		kicker = kicker,
		title = title,
		detail = detail,
		secondary = secondary,
		colors = { leftColor, rightColor },
		choices = {},
	}, MatchSceneView)
	local pass = button(panel, "Passer", function()
		self:skip()
	end)
	place(pass, 462, 13, 160, 30)
	self.pass = pass
	self.passLabel = text(pass, "Commande", 13, Theme.ice)
	place(self.passLabel, 10, 0, 142, 30)
	self.passLabel.TextXAlignment = Enum.TextXAlignment.Center
	for index, emote in emotes do
		local entry = button(panel, emote.id, function()
			self:choose(emote.id)
		end)
		place(entry, 18 + (index - 1) * 153, 120, 144, 44)
		local glyph = text(entry, "Touche", 15, Theme.mint)
		place(glyph, 9, 0, 23, 44)
		local label = text(entry, "Emote", 14, Theme.ice)
		label.Text = emote.title
		place(label, 33, 0, 110, 44)
		self.choices[index] = { card = entry, glyph = glyph }
	end
	return self
end

function MatchSceneView:choose(id: string): boolean
	local choice = self.choice
	if not self.gui.Enabled or not choice or not choice.canChoose or self.requestedEmote then
		return false
	end
	self.requestedEmote = id
	self.send("Celebration", { id = choice.id, emote = id })
	return true
end

function MatchSceneView:skip(enterOnly: boolean?): boolean
	local scene = self.scene
	if not self.gui.Enabled or not scene or not self.canSkip or (enterOnly and scene.kind == "Miss") then
		return false
	end
	if not self.requestedSkip then
		self.requestedSkip = true
		self.send("SkipScene", { id = scene.id })
	end
	return true
end

function MatchSceneView:handle(input): boolean
	if not self.gui.Enabled then
		return false
	end
	for _, emote in emotes do
		if input.KeyCode == emote.key or input.KeyCode == emote.pad then
			return self:choose(emote.id)
		end
	end
	return false
end

local function clubColor(club, kit)
	return if kit == 2 then club.awayColor else club.color
end

function MatchSceneView:present(state)
	local scene = state.scene
	if not scene or state.phase == "Menu" or state.phase == "Paused" or state.academy then
		self.scene, self.choice = nil, nil
		self.gui.Enabled = false
		return
	end
	if self.sceneId ~= scene.id then
		self.sceneId = scene.id
		self.requestedEmote, self.requestedSkip = nil, false
		if self.fade then
			self.fade:Cancel()
		end
		self.panel.GroupTransparency = 0
		if not GuiService.ReducedMotionEnabled then
			self.panel.GroupTransparency = 0.65
			self.fade = TweenService:Create(
				self.panel,
				TweenInfo.new(0.16, Enum.EasingStyle.Quad),
				{ GroupTransparency = 0 }
			)
			self.fade:Play()
		end
	end
	self.scene = scene
	self.live = state.phase == "Playing"
	self.canSkip = scene.skippable == true and state.isHost ~= false
	self.choice = if state.isHost ~= false then state.goalCelebration else nil
	self.gui.Enabled = true

	local clubs = self.config.Clubs
	local home, away = clubs[state.home or 1], clubs[state.away or 2]
	local score = state.score or { 0, 0 }
	local fixture = string.format("%s    %d – %d    %s", home.name, score[1], score[2], away.name)
	self.kicker.Text = "PLEIN AXE   /   " .. (state.venueName or "STADE DU MÉRIDIEN")
	self.detail.Text, self.secondary.Text = fixture, ""
	for _, band in self.colors do
		band.Visible = scene.kind == "Intro"
	end
	self.colors[1].BackgroundColor3, self.colors[2].BackgroundColor3 =
		clubColor(home, state.homeKit), clubColor(away, state.awayKit)
	if scene.kind == "Intro" then
		self.title.Text = if scene.stage == "Walkout"
			then "Entrée sur le terrain"
			elseif scene.stage == "Lineup" then "Présentation des équipes"
			else "Coup d’envoi"
		self.detail.Text = home.name .. "   /   " .. away.name
	elseif scene.kind == "Halftime" then
		self.title.Text = state.message or "Mi-temps"
	elseif scene.kind == "Fulltime" then
		self.title.Text = if scene.side == "H"
			then "Victoire de " .. home.name
			elseif scene.side == "A" then "Victoire de " .. away.name
			else "Match nul"
	elseif scene.kind == "Substitution" then
		local changes = scene.changes or {}
		local first = changes[1]
		self.title.Text = if #changes > 1 then "Remplacements" else "Remplacement"
		if first then
			self.detail.Text = string.format("↓  %s      ↑  %s", first.outName, first.inName)
			if changes[2] then
				self.secondary.Text = string.format("↓  %s      ↑  %s", changes[2].outName, changes[2].inName)
			end
		end
	elseif scene.kind == "Goal" then
		self.kicker.Text = fixture
		self.title.Text = state.message or "But"
		self.detail.Text = if self.choice and self.choice.canChoose
			then string.format(
				"Choisis ta célébration   ·   %d s",
				math.max(1, math.ceil(self.choice.duration - self.choice.age - Celebration.MinimumRemaining))
			)
			else ""
		if self.choice and self.requestedEmote and self.requestedEmote == self.choice.emote then
			for _, emote in emotes do
				if emote.id == self.choice.emote then
					self.detail.Text = emote.title
					break
				end
			end
		end
	elseif scene.kind == "Miss" then
		self.title.Text = if scene.variant == "Post"
			then "Sur le montant"
			elseif scene.variant == "Saved" then "Arrêt du gardien"
			else "Occasion manquée"
		self.detail.Text = ""
	else
		self.gui.Enabled = false
	end
end

function MatchSceneView:update(viewport: Vector2, settings)
	if not self.gui.Enabled then
		return
	end
	local device = ControlGlyphs.activeDevice()
	local small = viewport.Y < 525
	local selection = self.choice
	local showChoices = selection and (selection.canChoose or self.requestedEmote ~= nil)
	local held = self.scene.kind
	local height = if showChoices
		then 179
		elseif self.secondary.Text ~= "" or held == "Intro" then 143
		elseif self.detail.Text == "" then 84
		else 120
	self.panel.Size = UDim2.fromOffset(640, height)
	self.panel.Position = UDim2.new(0.5, 0, 1, if small then -11 else -24)
	self.scale.Scale = math.clamp(
		math.min((viewport.X - 28) / 640, viewport.Y / 510),
		0.38,
		if held == "Miss" then 0.77 else 1.12
	)
	self.pass.Visible = self.canSkip and not (self.live and device == "gamepad")
	self.passLabel.Text = if self.requestedSkip
		then "Passage en cours…"
		elseif device == "gamepad" then (if ControlGlyphs.family(settings) == "PlayStation"
			then "Rond"
			else "B") .. "   Passer"
		elseif device == "touch" then "Passer"
		else "Entrée   Passer"
	for index, entry in self.choices do
		local emote = emotes[index]
		entry.card.Visible = showChoices == true
		entry.glyph.Text = if device == "gamepad"
			then emote.arrow
			elseif device == "touch" then "·"
			else tostring(index)
		entry.card.BackgroundColor3 = if self.requestedEmote == emote.id
			then Theme.mint:Lerp(Theme.raised, 0.74)
			else Theme.raised
	end
end

return MatchSceneView
