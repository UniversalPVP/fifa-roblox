local Celebration = require(game:GetService("ReplicatedStorage").PleinAxe.Constants).Celebration
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local ControlGlyphs = require(script.Parent.ControlGlyphs)
local Interaction = require(script.Parent.MenuInteraction)
local Theme = require(script.Parent.Theme)
local Air = require(script.Parent.OnAir)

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
	gui.BackgroundColor3, gui.BackgroundTransparency = Air.raised, 0.09
	gui.AutoButtonColor, gui.Selectable, gui.BorderSizePixel = false, false, 0
	gui.Parent = parent
	round(gui, 3)
	Interaction.tint(gui, "BackgroundColor3", Air.raised, Air.raised:Lerp(Theme.ice, 0.1))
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
	panel.AnchorPoint, panel.Position = Vector2.new(0, 1), UDim2.new(0, 24, 1, -24)
	panel.BackgroundColor3, panel.BackgroundTransparency = Air.base, 0.04
	panel.BorderSizePixel, panel.Parent = 0, gui
	round(panel, 4)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local badge = strip(panel, "Signature", Air.key)
	place(badge, 0, 0, 78, 100)
	local sig = Air.block(badge, "Axes", 20, 30, 38, 38, Air.key, 1)
	Air.sign(sig, 12, 10, Air.base)
	local stamp = text(badge, "Minute", 28, Air.base, true)
	stamp.TextXAlignment = Enum.TextXAlignment.Center
	place(stamp, 0, 4, 78, 90)
	local kicker = text(panel, "Contexte", 13, Air.key)
	kicker.FontFace = Air.bold
	place(kicker, 95, 6, 412, 21)
	local title = text(panel, "Titre", 29, Air.paper, true)
	place(title, 94, 25, 413, 40)
	local detail = text(panel, "Equipes", 16, Air.paper)
	place(detail, 95, 66, 413, 26)
	local secondary = text(panel, "Entrants", 16, Air.paper)
	place(secondary, 95, 92, 413, 26)
	local leftColor = strip(panel, "Domicile", Air.key)
	local rightColor = strip(panel, "Extérieur", Air.paper)
	place(leftColor, 72, 0, 6, 50)
	place(rightColor, 72, 50, 6, 50)
	local self = setmetatable({
		gui = gui,
		stamp = stamp,
		sig = sig,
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
	local pass = button(gui, "Passer", function()
		self:skip()
	end)
	pass.AnchorPoint = Vector2.new(1, 0)
	self.pass = pass
	self.passLabel = text(pass, "Commande", 13, Theme.ice)
	self.passLabel.Size = UDim2.fromScale(1, 1)
	self.passLabel.TextXAlignment = Enum.TextXAlignment.Center
	for index, emote in emotes do
		local entry = button(panel, emote.id, function()
			self:choose(emote.id)
		end)
		place(entry, 0, 0, 124, 48)
		local glyph = text(entry, "Touche", 15, Theme.mint)
		place(glyph, 9, 0, 19, 48)
		local label = text(entry, "Emote", 13, Theme.ice)
		label.Text = emote.title
		place(label, 26, 0, 97, 48)
		self.choices[index] = { card = entry, glyph = glyph, label = label }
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
	return if kit == 3 then club.thirdColor elseif kit == 2 then club.awayColor else club.color
end

function MatchSceneView:present(state)
	local scene = state.scene
	if not scene or state.phase == "Menu" or state.phase == "Paused" or state.academy then
		self.scene, self.choice, self.sceneId = nil, nil, nil
		Air.reveal(self.panel, nil)
		self.gui.Enabled = false
		return
	end
	if self.sceneId ~= scene.id then
		self.sceneId = scene.id
		if scene.kind == "Goal" then
			-- Take 12 is a knee slide except for the standing big-goal reaction.
			local standing = scene.variant == "Equalizer" or scene.variant == "Winner"
			self.choices[2].label.Text = if standing then emotes[2].title else "Glissade"
		end
		self.stamp.Text = Air.minute(state.clock, state.half)
		Air.reveal(self.panel, scene.id)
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
	self.stamp.Visible = scene.kind == "Goal" or scene.kind == "Substitution" or scene.kind == "Miss"
	self.sig.Visible = not self.stamp.Visible
	self.kicker.Text = state.venueName or "PLEIN AXE"
	self.detail.Text, self.secondary.Text = fixture, ""
	for _, band in self.colors do
		band.Visible = scene.kind == "Intro"
	end
	self.colors[1].BackgroundColor3, self.colors[2].BackgroundColor3 =
		clubColor(home, state.homeKit), clubColor(away, state.awayKit)
	-- Keep the shirt details and the players' feet clear during tracking
	-- shots. The independent skip control remains available throughout.
	self.panel.Visible = scene.kind ~= "Intro" or scene.stage == "Stadium" or scene.stage == "Kickoff"
	if scene.kind == "Intro" then
		self.title.Text = if scene.stage == "Stadium" then "Avant-match" else "Coup d’envoi"
		self.detail.Text = home.name .. "   /   " .. away.name
	elseif scene.kind == "Halftime" then
		self.kicker.Text = "FIN DE PÉRIODE"
		self.title.Text = state.message or "Mi-temps"
	elseif scene.kind == "Fulltime" then
		self.kicker.Text = "FIN DU MATCH"
		self.title.Text = if scene.side == "H"
			then "Victoire de " .. home.name
			elseif scene.side == "A" then "Victoire de " .. away.name
			else "Match nul"
	elseif scene.kind == "Substitution" then
		self.kicker.Text = if scene.side == "A" then away.name else home.name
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
		self.kicker.Text = if scene.side == "H" then "BUT    /    " .. home.name else "BUT    /    " .. away.name
		self.title.Text = scene.displayName or state.message or "But"
		if self.choice and self.choice.canChoose and not self.requestedEmote then
			local seconds =
				math.max(1, math.ceil(self.choice.duration - self.choice.age - Celebration.MinimumRemaining))
			self.kicker.Text ..= "     ·     Célébration   " .. seconds .. " s"
		end
	elseif scene.kind == "Miss" then
		self.kicker.Text = scene.displayName or "PLEIN AXE"
		self.title.Text = if scene.variant == "Post"
			then "Sur le montant"
			elseif scene.variant == "Saved" then "Arrêt du gardien"
			else "Occasion manquée"
		self.detail.Text = fixture
	else
		self.gui.Enabled = false
	end
end

function MatchSceneView:update(viewport: Vector2, settings)
	if not self.gui.Enabled then
		return
	end
	local device = ControlGlyphs.activeDevice()
	local selection = self.choice
	local showChoices = selection and (selection.canChoose or self.requestedEmote ~= nil)
	local held = self.scene.kind
	local narrow = viewport.X < 520
	local amount, margin, top, bottom = Air.metrics(viewport)
	local height = if showChoices
		then (if narrow then 213 else 161)
		elseif self.secondary.Text ~= "" then 126
		else 100
	local w = if narrow then 410 else 520
	local factor = math.min(
		(viewport.X - 2 * margin) / w,
		math.max(0.68, viewport.Y / 505),
		if held == "Miss" then 0.84 else 1.18
	)
	if self.live then
		-- An inset miss can play over ongoing play. Leave the input zones free.
		self.panel.AnchorPoint = Vector2.zero
		self.panel.Position = UDim2.fromOffset(margin, top + math.ceil(82 * amount))
		factor = math.min(factor, 0.79)
	else
		self.panel.AnchorPoint = Vector2.new(0, 1)
		self.panel.Position = UDim2.new(0, margin, 1, -bottom)
	end
	self.panel.Size = UDim2.fromOffset(w, height)
	for _, label in { self.kicker, self.title, self.detail, self.secondary } do
		label.Size = UDim2.new(1, -105, 0, label.Size.Y.Offset)
	end
	self.detail.TextSize = if narrow then 13 else 16
	self.scale.Scale = factor
	local touch = device == "touch"
	place(self.pass, viewport.X - margin, top, if touch then 94 else 150, if touch then 44 else 37)
	self.pass.Visible = self.canSkip and (not self.live or device ~= "gamepad")
	if self.live then
		self.pass.Position = UDim2.fromOffset(viewport.X - margin, top + 54)
	end
	self.passLabel.Text = if self.requestedSkip
		then "…"
		elseif device == "gamepad" then (if ControlGlyphs.family(settings) == "PlayStation"
			then "Rond"
			else "B") .. "   Passer"
		elseif device == "touch" then "Passer"
		else "Entrée   Passer"
	for index, entry in self.choices do
		local emote = emotes[index]
		entry.card.Visible = showChoices == true
		if showChoices then
			if narrow then
				place(entry.card, 7 + (index - 1) % 2 * 201, 106 + math.floor((index - 1) / 2) * 52, 195, 48)
			else
				place(entry.card, 6 + (index - 1) * 128, 106, 124, 48)
			end
		end
		entry.glyph.Text = if device == "gamepad"
			then emote.arrow
			elseif device == "touch" then "›"
			else tostring(index)
		entry.card.BackgroundColor3 = if self.requestedEmote == emote.id
			then Theme.mint:Lerp(Theme.raised, 0.74)
			else Air.raised
	end
end

return MatchSceneView
