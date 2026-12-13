local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Shared = ReplicatedStorage.PleinAxe
local BroadcastTune = require(Shared.Constants).Broadcast
local Catalog = require(Shared.AcademyCatalog)
local Inputs = require(Shared.Controls)
local AcademyUI = require(script.Parent.AcademyUI)
local CareerControls = require(script.Parent.CareerControls)
local CareerMatchHUD = require(script.Parent.CareerMatchHUD)
local ControlGlyphs = require(script.Parent.ControlGlyphs)
local DecisionPresentation = require(script.Parent.DecisionPresentation)
local MatchHud = require(script.Parent.MatchHud)
local ManagerCareerUI = require(script.Parent.ManagerCareerUI)
local MenuGrid = require(script.Parent.MenuGrid)
local MenuIcons = require(script.Parent.MenuIcons)
local PlayerCareerUI = require(script.Parent.PlayerCareerUI)
local MenuInteraction = require(script.Parent.MenuInteraction)
local MenuNavigation = require(script.Parent.MenuNavigation)
local MenuPageMotion = require(script.Parent.MenuPageMotion)
local MenuPalette = require(script.Parent.MenuPalette)
local MenuScene = require(script.Parent.MenuScene)
local MenuTextOption = require(script.Parent.MenuTextOption)
local TeamManagement = require(script.Parent.TeamManagement)
local Theme = require(script.Parent.Theme)
local Air = require(script.Parent.OnAir)
local UIFeedback = require(script.Parent.UIFeedback)
local UIIcons = require(script.Parent.UIIcons)

local Interface = {}
Interface.__index = Interface

local ink, panel, raised = Theme.ink, Theme.panel, Theme.raised
local ice, gray, gold, mint, line = Theme.ice, Theme.gray, Theme.gold, Theme.mint, Theme.line
local sportsFont = Theme.display

local menuSize = Vector2.new(1440, 810)
local menuInk, menuPaper, menuRule = MenuPalette.pine, MenuPalette.paper, MenuPalette.rule
local menuSignal = MenuPalette.signal
local menuHeadline, menuLabel, menuReadout = MenuPalette.headline, MenuPalette.label, MenuPalette.readout
local fixtureSize = Vector2.new(416, 364)
local setupSize = Vector2.new(976, 424)
local railWidth, railIconInset, railCaptionInset = 256, 8, 42
local railItems = {
	{ "Match rapide", "Match", "Pitch" },
	{ "Carrière manager", "Career", "Briefcase" },
	{ "Carrière joueur", "PlayerCareer", "Player" },
	{ "Multijoueur", false, "Gamepad" },
	{ "Mon équipe", "Tactics", "Shield" },
	{ "Entraînement", "Academy", "Target" },
	{ "Paramètres", "Settings", "Settings" },
}
local pageOrder = {}
for _, item in railItems do
	if item[2] then
		table.insert(pageOrder, item[2])
	end
end
local subpageParent = { MatchSetup = "Match", Controls = "Settings", FreeArena = "Academy", Stats = "Academy" }
local keyboardDirections = {
	[Enum.KeyCode.Up] = "NextSelectionUp",
	[Enum.KeyCode.Down] = "NextSelectionDown",
	[Enum.KeyCode.Left] = "NextSelectionLeft",
	[Enum.KeyCode.Right] = "NextSelectionRight",
}

local function isBackKey(code)
	return code == Enum.KeyCode.ButtonB or code == Enum.KeyCode.Backspace
end
local tacticNames = { "Équilibrée", "Offensive", "Défensive" }
local tacticKeys = { "Balanced", "Attack", "Defend" }
local cameraNames = { "Télévision", "Tactique", "Tribune" }
local difficultyNames = { "Initiation", "Club", "Élite" }
local durations = { 1, 2, 4, 6 }
local controlDevices = { "keyboard", "mouse", "gamepad" }
local deviceNames = { keyboard = "Clavier", mouse = "Souris", gamepad = "Manette" }
local statKeys = { "shots", "passes", "possession", "interceptions", "fouls", "saves" }
local statNames = { "Tirs", "Passes", "Possession", "Interceptions", "Fautes", "Arrêts" }
local overlayWidth, overlayHeight = 928, 537
local substitutionWidth, substitutionHeight = 652, 606
local playerRowStep = 45

local function place(obj, x, y, w, h)
	obj.Position = UDim2.fromOffset(x, y)
	obj.Size = UDim2.fromOffset(w, h)
	return obj
end

local function round(obj, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = obj
end

local function border(obj, color, transparency)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = color or line
	edge.Transparency = transparency or 0
	edge.Parent = obj
	return edge
end

local function frame(parent, name, x, y, w, h, color, transparency)
	local obj = Instance.new("Frame")
	obj.Name = name
	obj.BackgroundColor3 = color or ink
	obj.BackgroundTransparency = transparency or 0
	obj.BorderSizePixel = 0
	place(obj, x, y, w, h)
	obj.Parent = parent
	return obj
end

local function label(parent, name, value, x, y, w, h, size, color, bold, align)
	local obj = Instance.new("TextLabel")
	obj.Name = name
	obj.BackgroundTransparency = 1
	obj.Text = value
	obj.TextColor3 = color or ice
	obj.TextSize = size
	obj.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	obj.TextXAlignment = align or Enum.TextXAlignment.Left
	obj.TextYAlignment = Enum.TextYAlignment.Center
	place(obj, x, y, w, h)
	obj.Parent = parent
	return obj
end

local function button(parent, name, value, x, y, w, h, primary, handler)
	local obj = Instance.new("TextButton")
	obj.Name = name
	obj.Text = value
	obj.TextColor3 = primary and ink or ice
	obj.TextSize = 15
	obj.FontFace = menuLabel
	obj.BackgroundColor3 = primary and menuPaper or menuInk
	obj.BackgroundTransparency = if primary then 0 else 0.26
	obj.AutoButtonColor = false
	obj:SetAttribute("MenuButtonRole", if primary then "primary" elseif w <= 48 then "icon" else "secondary")
	obj.BorderSizePixel = 0
	place(obj, x, y, w, h)
	round(obj, 6)
	if not primary then
		border(obj, menuRule, 0.70)
	end
	MenuNavigation.bind(obj, handler)
	obj.Parent = parent
	return obj
end

local function centered(parent, name, value, x, y, w, h, size, color, bold)
	return label(parent, name, value, x, y, w, h, size, color, bold, Enum.TextXAlignment.Center)
end

local function fullFrame(parent, name, color, transparency)
	local obj = frame(parent, name, 0, 0, 0, 0, color, transparency)
	obj.Size = UDim2.fromScale(1, 1)
	return obj
end

local function fade(shade, transparency, seconds, walkout)
	shade.BackgroundTransparency = transparency
	shade.Visible = true
	-- Keep the tunnel dimmer while the first rows assemble, within the
	-- original transition time. Input and the scene clock never wait for it.
	local direction = if walkout then Enum.EasingDirection.In else Enum.EasingDirection.Out
	local tween = TweenService:Create(shade, TweenInfo.new(seconds, Enum.EasingStyle.Quad, direction), {
		BackgroundTransparency = 1,
	})
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			shade.Visible = false
		end
	end)
	tween:Play()
	return tween
end

local function cycle(index, step, count)
	return (index + step - 1) % count + 1
end

local function kit(club, choice)
	return (choice == 2 and club.awayColor) or club.color, (choice == 2 and club.awayAccent) or club.accent
end

local function emblem(parent, x, y, size)
	local crest = frame(parent, "Embleme", x, y, size, size, menuInk)
	MenuIcons.center(crest, "Pitch", 35, menuSignal)
	return crest
end

local function menuAction(control: TextButton, primary: boolean, onPaper: boolean?)
	control:SetAttribute("MenuButtonPaper", onPaper == true)
	control.BackgroundColor3 = if primary and not onPaper then menuSignal else menuInk
	control.BackgroundTransparency = if primary then 0 elseif onPaper then 0.95 else 0.32
	control.TextColor3 = if primary == not onPaper then menuInk else menuPaper
	control.FontFace = menuLabel
	local corner = control:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0, 6)
	end
	local edge = control:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color, edge.Transparency = if onPaper then menuInk else menuRule, if onPaper then 0.66 else 0.70
	end
end

local function menuActionIcon(control: TextButton, name: string, x: number, size: number, color: Color3)
	local icon = MenuIcons.mount(control, name, x, 0, size, color)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	control.TextTransparency = 1
	local caption = label(control, "Libelle", control.Text, 0, 0, 0, 0, control.TextSize, color, true)
	caption.FontFace, caption.Interactable = control.FontFace, false
	caption.Position, caption.Size = UDim2.fromOffset(x + size + 12, 0), UDim2.new(1, -x - size - 24, 1, 0)
	caption.TextTruncate = Enum.TextTruncate.AtEnd
	local move: Tween?
	local timing = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	MenuInteraction.observe(control, function(hovered, focused, reason)
		if move then
			move:Cancel()
			move = nil
		end
		local position = UDim2.new(0, x + (if hovered or focused then 5 else 0), 0.5, 0)
		if GuiService.ReducedMotionEnabled or reason == "clear" or reason == nil then
			icon.Position = position
		else
			move = TweenService:Create(icon, timing, { Position = position })
			move:Play()
		end
	end)
	control.Destroying:Once(function()
		if move then
			move:Cancel()
		end
	end)
end

local function bar(parent, name, x, y, w, h, hue)
	local track = frame(parent, name, x, y, w, h, raised)
	round(track, 4)
	local fill = frame(track, "Fill", 0, 0, 0, 0, hue)
	fill.Size = UDim2.fromScale(0, 1)
	round(fill, 4)
	return fill
end

local function choose(parent, name, title, x, y, w, callback)
	label(parent, name .. "Label", title, x, y, w, 18, 12, gray, true)
	local arrowWidth = w < 150 and 25 or 38
	local previous = button(parent, name .. "Previous", "‹", x, y + 22, arrowWidth, 40, false, function()
		callback(-1)
	end)
	local following = button(
		parent,
		name .. "Next",
		"›",
		x + w - arrowWidth,
		y + 22,
		arrowWidth,
		40,
		false,
		function()
			callback(1)
		end
	)
	MenuIcons.center(previous, "ChevronLeft", 18, menuPaper)
	MenuIcons.center(following, "ChevronRight", 18, menuPaper)
	local value = centered(
		parent,
		name .. "Value",
		"",
		x + arrowWidth + 3,
		y + 22,
		w - 2 * arrowWidth - 6,
		40,
		w < 150 and 13 or 16,
		ice,
		true
	)
	value.TextTruncate = Enum.TextTruncate.AtEnd
	return value
end

local function percent(value)
	return math.clamp(value or 0, 0, 1)
end

local function inputIsGamepad()
	return MenuInteraction.getDevice() == "gamepad"
end

local function usesMenuFocus()
	local device = MenuInteraction.getDevice()
	return device == "gamepad" or device == "keyboard"
end

local academyDevice = ControlGlyphs.activeDevice
local touchDefence = { pass = "Pressing", shoot = "Tacle", through = "Gardien", cross = "Glissé" }

local function setPieceViewActive(state): boolean
	if state.isHost == false or state.phase == "Paused" then
		return false
	end
	local restart, shootout = state.restart, state.shootout
	return (
		restart ~= nil
		and restart.ready
		and restart.aim ~= nil
		and (restart.canTake or restart.aim.defending == true)
	)
		or (shootout ~= nil and (shootout.stage == "Aim" or shootout.stage == "Flight"))
		or state.penaltyFlight ~= nil
end

function Interface.new(parent, config, send, camera, settings, matchOptions, savePreferences)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PleinAxe"
	gui.DisplayOrder = 20
	gui.IgnoreGuiInset = true
	gui.ClipToDeviceSafeArea = false
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local self = setmetatable({
		gui = gui,
		sharedConfig = config,
		clubs = config.Clubs,
		formations = config.Formations,
		squadSize = config.SquadSize or 11,
		send = send,
		camera = camera,
		settings = settings,
		config = matchOptions,
		savePreferences = savePreferences,
		profileLoading = true,
		menuPage = "Match",
		touchPage = 1,
		phase = "Menu",
		statRows = {},
		phaseSince = os.clock(),
		nextStart = 0,
		nextSubRequest = 0,
	}, Interface)

	self.matchHud = MatchHud.new(self.gui, self.squadSize, function()
		self:togglePause()
	end, settings.uiCue)
	self.hud = self.matchHud.root
	self.careerMatchHUD = CareerMatchHUD.new(self.hud)
	self.decisions = DecisionPresentation.new(self.hud, send)
	-- Submit the pitch, lighting and initial camera before the two UI batches.
	-- The renderer can prepare the first shot while we build the detached GUI.
	self.menu = fullFrame(self.gui, "Menu", menuInk, 1)
	self.menu.Visible = false
	self.menuScene = MenuScene.new(self.menu)
	self.menuScene:setVisible(true)
	self.menuScene:show("Match", GuiService.ReducedMotionEnabled)
	self.menuScene:update(0)
	task.wait()
	self:buildMenu()
	-- Let Studio resolve the GUI's actual pixel size while the menu is hidden.
	-- The first camera viewport can still be the engine's provisional 1 x 1.
	UIFeedback.watch(self.menu, settings.uiCue)
	MenuNavigation.confine(self.menu)
	self:refreshConfig()
	gui.Parent = parent
	task.wait()
	self:buildOverlay()
	UIFeedback.watch(self.overlay, settings.uiCue)
	self.academyView:buildMatch(self.hud, self.gui, send)
	UIFeedback.watch(self.academyView.result, settings.uiCue)
	for _, scope in { self.overlay, self.academyView.result } do
		MenuNavigation.confine(scope)
	end
	self.curtain = fullFrame(self.gui, "Fondu", ink, 1)
	self.curtain.ZIndex = 30
	self.curtain.Interactable = false
	self.curtain.Visible = false
	-- Commit the hit targets at the correct scale before the first click.
	-- Otherwise a press can start at the design coordinates and end elsewhere.
	local view = workspace.CurrentCamera
	if not view or view.ViewportSize.X < 64 or view.ViewportSize.Y < 64 then
		-- The first render resolves ScreenGui.AbsoluteSize before the camera.
		-- Wait at most one frame, including when the window is minimised.
		RunService.PreRender:Wait()
	end
	self:layoutMenu(gui.AbsoluteSize)
	self.menuScene:update(0)
	self.menu.Visible = true
	self:selectPage("Match")
	self:setProfileStatus("loading")
	GuiService.AutoSelectGuiEnabled = false
	MenuInteraction.deviceChanged:Connect(function(device)
		if self.menu.Visible and (device == "gamepad" or device == "keyboard") then
			self.revealContent = true
			if not self.menuContent.Interactable and not self.menuScene:waitingForTactics() then
				self.menuContent.Interactable = true
				self:queueMenuNavigation()
			end
		end
		self:refreshMenuHint()
		if self.refreshOverlayHints then
			self:refreshOverlayHints()
		end
		self:refreshAcademyGuide()
		self.decisions:setDevice(academyDevice())
		if device == "gamepad" then
			self:syncNavigationFocus()
		elseif device == "mouse" or device == "touch" then
			self.menuFocus = nil
			local selected = GuiService.SelectedObject
			if selected and selected:IsDescendantOf(self.gui) then
				GuiService.SelectedObject = nil
			end
		end
	end)
	local function refreshController()
		if self.settings.glyphFamily == "Auto" then
			self:refreshMenuHint()
			self:refreshOverlayHints()
			if self.controlDevice == "gamepad" and not self.controlCapture.Visible then
				self:refreshControls()
			end
		end
	end
	UIS.GamepadConnected:Connect(refreshController)
	UIS.GamepadDisconnected:Connect(refreshController)
	GuiService.MenuClosed:Connect(function()
		if usesMenuFocus() then
			self:syncNavigationFocus()
		end
	end)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		self:refreshMenuHint()
		self:refreshOverlayHints()
		self:refreshAcademyGuide()
		self.decisions:setDevice(academyDevice())
	end)
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
		self.menuScene:show(self.menuPage, GuiService.ReducedMotionEnabled)
		if GuiService.ReducedMotionEnabled then
			self.pageMotion:finish()
		end
	end)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		local selected = GuiService.SelectedObject
		if selected and self.menuContent and selected:IsDescendantOf(self.menuContent) then
			self.revealContent = true
		end
		if selected and selected:IsDescendantOf(self.gui) then
			if usesMenuFocus() and MenuNavigation.canFocus(selected) then
				MenuNavigation.reveal(selected)
			else
				GuiService.SelectedObject = nil
			end
		end
		if self.menu.Visible then
			self:refreshMenuHint()
		end
	end)
	UIS.InputChanged:Connect(function(control)
		if self.launchLocked or control.KeyCode ~= Enum.KeyCode.Thumbstick1 then
			return
		end
		local x, y = control.Position.X, control.Position.Y
		if x < 0.4 then
			self.stickRight = false
		elseif x >= 0.72 and x > math.abs(y) and not self.stickRight then
			self.stickRight = true
			MenuInteraction.useInput(control)
			if self.menu.Visible and not GuiService.MenuIsOpen and not UIS:GetFocusedTextBox() then
				if not self.input or not self.input.capture then
					self:openRailContent(GuiService.SelectedObject, true)
				end
			end
		end
	end)
	return self
end

function Interface:navigationContext()
	if self.menu.Visible then
		return self.menu, self.tabs[self.activeTab]
	elseif self.subPanel.Visible then
		local first = self.subActive.rows[1].control
		return self.subPanel, if MenuNavigation.canFocus(first) then first else self.subReturn
	elseif self.overlay.Visible then
		return self.overlaySummary, self.overlayPrimary
	elseif self.academyView.result.Visible then
		return self.academyView.result, self.academyView.retry
	end
	return nil, nil
end

function Interface:syncNavigationFocus()
	if self.launchLocked then
		return
	end
	if GuiService.MenuIsOpen or UIS:GetFocusedTextBox() or (self.input and self.input.capture) then
		return
	end
	local scope, fallback = self:navigationContext()
	local selected = GuiService.SelectedObject
	if scope and (MenuNavigation.inScope(selected, scope) or MenuNavigation.focus(fallback, scope)) then
		return
	end
	if selected and selected:IsDescendantOf(self.gui) then
		GuiService.SelectedObject = nil
	end
end

function Interface:queueMatchNavigation()
	if self.matchNavigationQueued then
		return
	end
	self.matchNavigationQueued = true
	task.defer(function()
		self.matchNavigationQueued = false
		local scope = self:navigationContext()
		if scope and scope ~= self.menu then
			MenuNavigation.linkContent(scope, nil)
		end
		if not scope or usesMenuFocus() then
			self:syncNavigationFocus()
		end
	end)
end

function Interface:navigationInput(control, processed)
	local scope, fallback = self:navigationContext()
	if not scope then
		return false
	end
	MenuInteraction.useInput(control)
	if MenuNavigation.isGamepad(control.UserInputType) then
		self:syncNavigationFocus()
	end
	if scope == self.menu then
		self:menuInput(control, processed)
		return true
	end
	local key = control.KeyCode
	if isBackKey(key) then
		if scope == self.subPanel then
			self:showSubstitutions(false)
		elseif scope == self.academyView.result then
			MenuNavigation.activate(self.academyView.returnButton)
		elseif self.phase == "Fulltime" then
			MenuNavigation.activate(self.overlayBack)
		elseif self.phase == "Paused" then
			if self.settings.uiCue then
				self.settings.uiCue("back", self.overlayPrimary)
			end
			self:togglePause()
		end
		return true
	end
	if
		control.UserInputType == Enum.UserInputType.Keyboard
		and (not processed or key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter)
		and self:keyboardOverlay(key, scope, fallback)
	then
		return true
	end
	-- Pause is configurable and also remains a way to resume the match.
	return scope ~= self.overlaySummary and scope ~= self.subPanel
end

function Interface:keyboardOverlay(key, page, fallback)
	local active = GuiService.SelectedObject
	if not MenuNavigation.inScope(active, page) then
		active = fallback
	end
	if not MenuNavigation.canFocus(active) then
		return false
	end
	local direction = keyboardDirections[key]
	if direction then
		if not MenuNavigation.focus(active[direction], page) then
			MenuNavigation.focus(active, page)
		end
	elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
		MenuNavigation.activate(active)
	else
		return false
	end
	return true
end

function Interface:changeClub(field, other, step)
	local config = self.config
	local index = cycle(config[field], step, #self.clubs)
	if index == config[other] then
		index = cycle(index, step, #self.clubs)
	end
	config[field] = index
	self:refreshConfig()
	self:saveTeam()
end

function Interface:makeClubCard(parent, side, caption, x, y)
	local slot = frame(parent, side .. "Club", x, y, 480, 112, menuInk, 1)
	local rule = frame(slot, "Repere", 64, 0, 344, 1, menuRule, 0.58)
	rule.Size = UDim2.new(1, -128, 0, 1)
	local swatch = frame(slot, "Maillot", 64, 32, 56, 56, gold)
	round(swatch, 9)
	local mark = MenuIcons.mount(swatch, "ClubVES", 0, -8, 56, gold)
	mark.Name = "Blason"
	local code = centered(swatch, "Code", "", 0, 36, 56, 16, 11, ice, true)
	local detail = label(slot, "Role", caption, 136, 16, 256, 24, 12, gray, true)
	local name = label(slot, "Nom", "", 136, 40, 256, 32, 23, ice, true)
	name.Size = UDim2.new(1, -200, 0, 32)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local indexField = side == "Home" and "home" or "away"
	local otherField = side == "Home" and "away" or "home"
	local kitField = indexField .. "Kit"
	local kitButton
	kitButton = button(slot, "Tenue", "Tenue 01", 136, 76, 104, 32, false, function()
		self.config[kitField] = cycle(self.config[kitField], 1, 2)
		self:refreshConfig()
		self:saveTeam()
	end)
	kitButton.TextSize = 13
	local previous = button(slot, "Precedent", "‹", 0, 36, 40, 48, false, function()
		self:changeClub(indexField, otherField, -1)
	end)
	local following = button(slot, "Suivant", "›", 0, 36, 40, 48, false, function()
		self:changeClub(indexField, otherField, 1)
	end)
	following.AnchorPoint, following.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 36)
	MenuIcons.center(previous, "ChevronLeft", 18, menuPaper)
	MenuIcons.center(following, "ChevronRight", 18, menuPaper)
	return {
		swatch = swatch,
		mark = mark,
		code = code,
		detail = detail,
		name = name,
		kitButton = kitButton,
		caption = caption,
	}
end

-- A single low-contrast surface keeps bright 3D signs out of the reading area.
local function readingSurface(parent, name, width, height)
	local box = frame(parent, name, 0, 0, width, height, menuInk)
	local veil = Instance.new("UIGradient")
	veil.Transparency = NumberSequence.new(0.035, 0.075)
	veil.Parent = box
	return box
end

function Interface:buildMenu()
	local shade = self.menu

	local base = frame(shade, "Ecran", 0, 0, menuSize.X, menuSize.Y, ink, 1)
	base.ZIndex = 2
	self.menuBase = base
	self.menuScale = Instance.new("UIScale")
	self.menuScale.Parent = base

	local masthead = frame(base, "Entete", 64, 56, 1312, 64, menuInk, 1)
	self.menuMasthead = masthead
	emblem(masthead, 0, 4, 40)
	self.menuWordmark = label(masthead, "Marque", "PLEIN AXE", 56, 0, 264, 48, 34, menuPaper, true)
	self.menuWordmark.FontFace = menuHeadline
	frame(masthead, "LigneDeJeu", 0, 63, 40, 3, menuSignal)
	local headerRule = frame(masthead, "Filet", 0, 64, 0, 1, menuRule, 0.48)
	self.menuHeaderRule = headerRule
	local location = label(
		masthead,
		"Lieu",
		"CENTRE DU MÉRIDIEN",
		0,
		0,
		256,
		48,
		15,
		menuPaper,
		true,
		Enum.TextXAlignment.Right
	)
	location.Position = UDim2.new(1, -256, 0, 0)
	location.FontFace = menuReadout
	self.menuLocation = location

	local rail = frame(base, "Navigation", 0, 0, railWidth, 392, ink, 1)
	self.menuRail = rail
	self.tabs = {}
	self.tabStyles = {}
	self.railButtons = {}
	self.railRows = {}
	for index, item in railItems do
		local caption, key, icon = item[1], item[2], item[3]
		if not key then
			local unavailable =
				label(rail, "Indisponible" .. index, caption, 0, 0, railWidth, 50, 21, MenuPalette.muted, true)
			unavailable.FontFace = menuLabel
			unavailable.TextTransparency = 0.23
			unavailable.Interactable = false
			unavailable:SetAttribute("PleinAxeButtonState", "disabled")
			local padding = Instance.new("UIPadding")
			padding.PaddingLeft, padding.Parent = UDim.new(0, railCaptionInset), unavailable
			local glyph = MenuIcons.mount(unavailable, icon, 0, 0, 20, MenuPalette.muted)
			glyph.AnchorPoint, glyph.Position =
				Vector2.new(0, 0.5), UDim2.new(0, railIconInset - railCaptionInset, 0.5, 0)
			local status = label(
				unavailable,
				"État",
				"À VENIR",
				0,
				0,
				64,
				20,
				11,
				MenuPalette.muted,
				true,
				Enum.TextXAlignment.Right
			)
			status.FontFace = menuReadout
			status.AnchorPoint = Vector2.new(1, 0.5)
			status.Position = UDim2.new(1, -8, 0.5, 0)
			self.railRows[index] = unavailable
			continue
		end
		local tab = button(rail, key, caption, 0, (index - 1) * 54, railWidth, 50, false, function()
			if self.menuPage == key then
				self.revealContent = true
				self.menuContent.Interactable = not self.menuScene:waitingForTactics()
				if self.settings.uiCue then
					self.settings.uiCue("confirm", self.tabs[key])
				end
				self:queueMenuNavigation(if usesMenuFocus() then "content" else nil)
			else
				self:selectPage(key)
			end
		end)
		tab.TextSize = 23
		tab.FontFace = menuLabel
		tab.TextXAlignment = Enum.TextXAlignment.Left
		self.tabs[key] = tab
		table.insert(self.railButtons, tab)
		self.railRows[index] = tab
		local glyph = MenuIcons.mount(tab, icon, railIconInset, 0, 20, menuPaper)
		glyph.AnchorPoint, glyph.Position = Vector2.new(0, 0.5), UDim2.new(0, railIconInset, 0.5, 0)
		local marker = frame(tab, "OngletActif", -13, 0, 3, 19, menuSignal)
		marker.AnchorPoint = Vector2.new(0, 0.5)
		marker.Position = UDim2.new(0, -13, 0.5, 0)
		marker.Interactable = false
		self.tabStyles[key] = MenuTextOption.attach(tab, self.settings.uiCue, railCaptionInset, marker)
	end
	local railHeader = label(
		rail,
		"Rubrique",
		"MODES DE JEU",
		railIconInset,
		-40,
		railWidth - 16,
		24,
		13,
		MenuPalette.muted,
		true
	)
	railHeader.FontFace = menuReadout
	self.menuRailHeader = railHeader
	frame(rail, "Separation", 0, -8, railWidth, 1, menuRule, 0.40)
	local footer = frame(base, "Pied", 0, 0, 0, 40, menuInk, 1)
	self.menuFooter = footer
	local footerRule = frame(footer, "Filet", 0, 0, 0, 1, menuRule, 0.60)
	self.menuFooterRule = footerRule
	self.menuHint = label(footer, "NavigationClavier", "", 0, 5, 710, 36, 15, ice, true)
	self.menuHint.FontFace = menuLabel
	self.menuHint.TextTruncate = Enum.TextTruncate.AtEnd
	self.startStatus = label(footer, "Etat", "", 656, 5, 550, 36, 15, ice, true, Enum.TextXAlignment.Right)
	self.profileStatus = label(footer, "Profil", "", 656, -23, 550, 22, 13, gray, false, Enum.TextXAlignment.Right)
	for _, status in { self.startStatus, self.profileStatus } do
		status.TextColor3 = menuPaper
		status.TextTruncate = Enum.TextTruncate.AtEnd
	end

	local content = Instance.new("CanvasGroup")
	content.Name, content.BackgroundTransparency, content.BorderSizePixel = "Contenu", 1, 0
	place(content, 394, 119, 1116, 580)
	content.Parent = base
	self.menuContent = content
	local contentScale = Instance.new("UIScale")
	contentScale.Scale = 0.90
	contentScale.Parent = content
	self.menuContentScale = contentScale
	local match = frame(content, "Match", 0, 0, 1116, 580, ink, 1)
	local feature = frame(match, "AvantMatch", 0, 68, fixtureSize.X, fixtureSize.Y, menuInk, 1)
	self.menuFeature = feature
	local fixtureTitle = label(feature, "Affiche", "Match rapide", 0, 0, 288, 48, 36, menuPaper, true)
	fixtureTitle.FontFace = menuHeadline
	local formatLabel = label(
		feature,
		"FormatEquipe",
		"11 CONTRE 11",
		296,
		2,
		120,
		44,
		14,
		menuSignal,
		true,
		Enum.TextXAlignment.Right
	)
	formatLabel.FontFace = menuReadout
	frame(feature, "FiletAffiche", 0, 56, fixtureSize.X, 1, menuRule, 0.3)
	frame(feature, "Accent", 0, 55, 32, 3, menuSignal)
	self.fixtureBadges = {}
	for index, spec in { { "ClubDomicile", "DOMICILE", 104 }, { "ClubVisiteur", "ADVERSAIRE", 180 } } do
		local y = spec[3]
		local badge = frame(feature, "Blason" .. index, 0, y - 25, 50, 50, menuInk)
		round(badge, 4)
		local mark = MenuIcons.center(badge, "ClubVES", 44, menuPaper)
		mark.Name = "Signe"
		local caption =
			label(feature, spec[1] .. "Role", spec[2], 66, y - 26, 350, 16, 13, MenuPalette.muted, true)
		caption.FontFace = menuReadout
		local name = label(feature, spec[1], "", 66, y - 9, 350, 36, 31, menuPaper, true)
		name.FontFace = menuHeadline
		self.fixtureBadges[index] = { badge = badge, mark = mark, name = name }
	end
	frame(feature, "FiletOppose", 66, 142, 350, 1, menuRule, 0.68)
	frame(feature, "Filet", 0, 224, fixtureSize.X, 1, menuRule, 0.35)
	self.matchFacts = {}
	for index, fact in { "NIVEAU", "DURÉE", "FORMAT" } do
		local x = (index - 1) * 144
		local title = label(feature, "Titre" .. index, fact, x, 236, 128, 18, 13, MenuPalette.muted, true)
		title.FontFace = menuReadout
		self.matchFacts[index] = label(feature, "Valeur" .. index, "", x, 254, 128, 28, 19, menuPaper, true)
		self.matchFacts[index].FontFace = menuLabel
	end
	self.play = button(feature, "Jouer", "Lancer le match", 0, 300, 218, 52, true, function()
		self:start()
	end)
	menuAction(self.play, true)
	self.play.TextSize = 17
	local sweep = Instance.new("UIGradient")
	sweep.Color = ColorSequence.new(Color3.fromRGB(217, 255, 234), Color3.fromRGB(255, 240, 150))
	sweep.Rotation, sweep.Parent = 15, self.play
	menuActionIcon(self.play, "Play", 16, 19, menuInk)
	self.configure = button(feature, "Configurer", "Configurer", 232, 300, 184, 52, false, function()
		self:selectPage("MatchSetup", "content")
	end)
	menuAction(self.configure, false)
	self.configure.TextSize = 17
	menuActionIcon(self.configure, "Settings", 16, 19, menuPaper)

	local setup = frame(content, "MatchSetup", 0, 0, 1116, 580, ink, 1)
	local options = readingSurface(setup, "Configuration", 1116, 548)
	self.matchSetupPanel = options
	frame(options, "Accent", 31, 30, 26, 2, menuSignal)
	local setupTitle = label(options, "Intitule", "Configuration du match", 31, 43, 745, 63, 44, ice, true)
	setupTitle.FontFace = menuHeadline
	frame(options, "Filet", 31, 112, 1054, 1, ice, 0.78)
	local back = button(options, "Retour", "Retour", 923, 46, 162, 46, false, function()
		self:selectPage("Match", self.configure, "back")
	end)
	menuAction(back, false)
	MenuIcons.edge(back, "ArrowLeft", 18, MenuPalette.muted, true)
	self.homeCard = self:makeClubCard(options, "Home", "VOTRE CLUB", 31, 137)
	self.awayCard = self:makeClubCard(options, "Away", "ADVERSAIRE IA", 603, 137)
	MenuIcons.mount(options, "Swap", 544, 180, 28, MenuPalette.muted)
	self.difficulty = choose(options, "Difficulte", "DIFFICULTÉ", 31, 299, 227, function(step)
		self.config.difficulty = cycle(self.config.difficulty, step, #difficultyNames)
		self:refreshConfig()
		self:saveTeam()
	end)
	self.duration = choose(options, "Duree", "DURÉE TOTALE", 286, 299, 227, function(step)
		local index = table.find(durations, self.config.duration) or 2
		self.config.duration = durations[cycle(index, step, #durations)]
		self:refreshConfig()
		self:saveTeam()
	end)
	label(options, "FormatLabel", "FORMAT", 603, 299, 482, 18, 12, gray, true)
	self.format = button(options, "Format", "", 603, 321, 482, 40, false, function()
		self.config.overtime = not self.config.overtime
		self:refreshConfig()
		self:saveTeam()
	end)
	menuAction(self.format, false)
	self.format.TextSize = 16
	frame(options, "Pied", 31, 441, 1054, 1, ice, 0.78)
	MenuIcons.mount(options, "Pitch", 31, 480, 26, menuSignal)
	self.venues = require(Shared.Venues).list
	self.venueChoice = 0
	self.venueButton = button(options, "Stade", "", 68, 468, 280, 51, false, function()
		self.venueChoice = (self.venueChoice + 1) % 5
		self:refreshConfig()
	end)
	menuAction(self.venueButton, false)
	self.venueButton.TextSize = 16
	self.setupPlay = button(options, "Jouer", "Lancer le match", 751, 461, 334, 57, true, function()
		self:start()
	end)
	menuAction(self.setupPlay, true)
	self.setupPlay.TextSize = 19
	menuActionIcon(self.setupPlay, "Play", 20, 23, menuInk)

	local tactics = frame(content, "Tactics", 0, 0, 1116, 504, ink, 1)
	self.teamManagement = TeamManagement.new(tactics, self.sharedConfig, self.config, function()
		self:queueMenuNavigation()
		self:saveTeam()
	end, function(roster, order, number, aperture)
		self.menuScene:setSquad(roster, order, number, aperture)
	end)
	local career = frame(content, "Career", 0, 0, 1116, 580, ink, 1)
	self.manager = ManagerCareerUI.new(career, self.sharedConfig, self.send, function()
		return self.config.home
	end)
	local playerCareer = frame(content, "PlayerCareer", 0, 0, 1116, 580, ink, 1)
	self.playerCareer = PlayerCareerUI.new(playerCareer, self.sharedConfig, self.send, function()
		return self.config.home
	end, function(entry, focus)
		self.pageEntry.PlayerCareer = entry
		if self.menuPage == "PlayerCareer" then
			self:queueMenuNavigation(if usesMenuFocus() then (focus or "content") else nil)
		end
	end, function(actor, aperture)
		self.menuScene:setCareer(actor, aperture)
	end)
	local academy = frame(content, "Academy", 0, 0, 1116, 503, ink, 1)
	local freeArena = frame(content, "FreeArena", 0, 0, 1116, 503, ink, 1)
	local stats = frame(content, "Stats", 0, 0, 1116, 503, ink, 1)
	self.academyView = AcademyUI.new(
		academy,
		freeArena,
		stats,
		Catalog,
		function(mode, drill)
			self:start(mode, drill)
		end,
		self.settings,
		function()
			if self.pages and self.menuPage == "Academy" then
				self:queueMenuNavigation()
			end
		end
	)
	for _, spec in { { "FreeArena", "Arène libre", 756 }, { "Stats", "Statistiques", 936 } } do
		local control = button(academy, spec[1], spec[2], spec[3], 13, 173, 36, false, function()
			self:selectPage(spec[1], "content")
		end)
		MenuIcons.edge(control, "ArrowRight", 17, MenuPalette.muted)
	end
	for _, subpage in { freeArena, stats } do
		local control = button(subpage, "RetourAcademie", "Entraînement", 926, 11, 183, 39, false, function()
			self:selectPage("Academy", "content", "back")
		end)
		MenuIcons.edge(control, "ArrowLeft", 17, MenuPalette.muted, true)
	end
	task.wait()
	local settingsPanel = frame(content, "Settings", 0, 0, 1116, 503, ink, 1)
	self:buildSettings(settingsPanel)
	local controls = frame(content, "Controls", 0, 0, 1116, 503, ink, 1)
	self:buildControls(controls)
	self.pages = {
		Match = match,
		MatchSetup = setup,
		Career = career,
		PlayerCareer = playerCareer,
		Tactics = tactics,
		Academy = academy,
		FreeArena = freeArena,
		Stats = stats,
		Settings = settingsPanel,
		Controls = controls,
	}
	self.pageEntry = {
		Match = self.play,
		MatchSetup = self.setupPlay,
		Career = self.manager.entry,
		PlayerCareer = self.playerCareer.entry,
		Academy = self.academyView.categories[1],
		FreeArena = freeArena.Espace.Entrer,
		Tactics = self.teamManagement.cards[1].gui,
		Settings = settingsPanel.Panneau.Modifier,
		Controls = controls.Panneau.keyboard,
	}
	for _, layer in self.pages do
		layer.Visible = false
	end
	self.pageMotion = MenuPageMotion.new(content, contentScale, location)
end

local function actionRow(parent, name, title, x, y, width, height, icon, primary, handler)
	local control = button(parent, name, title, x, y, width, height, primary, handler)
	control.TextTransparency = 1
	if primary then
		control.BackgroundColor3 = mint
	end
	local hue = if primary then ink else ice
	local glyph = MenuIcons.mount(control, icon, 13, 0, 20, hue)
	glyph.Position, glyph.AnchorPoint = UDim2.new(0, 13, 0.5, 0), Vector2.new(0, 0.5)
	local caption = label(control, "Libelle", title, 43, 0, width - 56, height, 15, hue, true)
	caption.Size = UDim2.new(1, -56, 1, 0)
	caption.Interactable = false
	caption.TextTruncate = Enum.TextTruncate.AtEnd
	return control, caption
end

local desktopHelp = {
	"Déplace-toi au clavier. Vise à la souris, même à l’opposé de ta course.",
	"Suis le curseur. Rapproche-le du joueur pour ralentir. Le clavier prend la priorité.",
	"Déplace-toi et vise avec les touches de direction. Les clics restent actifs dans les menus.",
}
function Interface:buildSettings(parent)
	local box = readingSurface(parent, "Panneau", 1116, 526)
	self.settingsPanel = box
	local title = label(box, "T", "Paramètres", 29, 15, 560, 57, 48, ice, true)
	title.FontFace = menuHeadline
	self.settingsButton, self.settingsButtonCaption = actionRow(
		box,
		"Modifier",
		"Configurer les commandes",
		793,
		24,
		294,
		43,
		"Gamepad",
		true,
		function()
			self:selectPage("Controls", "content")
		end
	)
	menuAction(self.settingsButton, true)
	self.settingsRule = frame(box, "Separateur", 29, 87, 1058, 1, menuRule, 0.57)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Categories"
	scroll.BackgroundTransparency, scroll.BorderSizePixel = 1, 0
	scroll.ScrollBarImageColor3, scroll.ScrollingDirection = menuSignal, Enum.ScrollingDirection.Y
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	scroll.ScrollBarThickness, scroll.Selectable = 0, false
	scroll.CanvasSize = UDim2.fromOffset(1058, 396)
	place(scroll, 29, 107, 1058, 396)
	scroll.Parent = box
	self.settingsScroll = scroll

	local levels = { "Muet", "Réduit", "Standard" }
	local groups = {
		{
			"Audio",
			"Sound",
			{
				{ "music", "Musique", levels },
				{ "sound", "Effets sonores", levels },
				{ "ambience", "Ambiance du stade", levels },
			},
		},
		{
			"Caméra et stade",
			"Camera",
			{
				{ "view", "Angle de caméra", cameraNames },
				{ "zoom", "Recul de caméra", { "Proche", "Standard", "Éloigné" } },
				{ "height", "Hauteur de caméra", { "Basse", "Standard", "Haute" } },
				{ "lens", "Zoom optique", { "Très large", "Large", "Standard", "Serré", "Très serré" } },
				{ "quality", "Qualité graphique", { "Performance", "Équilibrée", "Élevée" } },
				{ "replay", "Replays de match", { "Désactivé", "Activé" } },
			},
		},
		{
			"Confort de jeu",
			"Gamepad",
			{
				{ "assist", "Assistance", { "Faible", "Standard", "Forte" } },
				{ "layout", "Disposition du clavier", { "Auto", "AZERTY", "QWERTY" } },
				{ "pcMode", "Commandes PC", { "Hybride", "Souris", "Clavier" } },
				{ "coach", "Entraîneur visuel", { "Désactivé", "Activé" } },
			},
		},
	}
	self.settingValues, self.settingColumns = {}, {}
	for index, group in ipairs(groups) do
		local column = frame(scroll, group[2], (index - 1) * 362, 0, 334, 396, menuInk, 1)
		MenuIcons.mount(column, group[2], 16, 10, 20, menuSignal)
		local category = label(column, "Categorie", group[1], 48, 0, 272, 40, 18, ice, true)
		category.FontFace = menuLabel
		local divider = frame(column, "Separateur", 16, 40, 304, 1, menuRule, 0.68)
		divider.Size = UDim2.new(1, -32, 0, 1)
		table.insert(self.settingColumns, { column, category, #group[3] })
		if group[2] == "Gamepad" then
			local hint = label(column, "AidePC", "", 16, 338, 304, 62, 14, gray)
			hint.Size = UDim2.new(1, -32, 0, 62)
			hint.TextWrapped = true
			hint.TextYAlignment = Enum.TextYAlignment.Top
			self.desktopHelp = hint
		end
		for order, entry in ipairs(group[3]) do
			local field, caption, values = entry[1], entry[2], entry[3]
			local y = 48 + (order - 1) * (if #group[3] > 5 then 65 else 72)
			local heading = label(column, field .. "Label", caption, 16, y, 304, 24, 13, gray, true)
			heading.Size = UDim2.new(1, -32, 0, 24)
			local choice = frame(column, field .. "Choix", 16, y + 24, 304, 40, menuInk, 0.72)
			choice.Size = UDim2.new(1, -32, 0, 40)
			local display = centered(choice, field .. "Value", "", 48, 0, 208, 32, 15, ice, true)
			display.Size = UDim2.new(1, -96, 0, 32)
			local function selectedIndex()
				local current = self.settings[field]
				if type(current) == "boolean" then
					return current and 2 or 1
				elseif type(current) == "string" then
					return table.find(values, current) or 1
				end
				return current or 1
			end
			for _, direction in { -1, 1 } do
				local previous = direction < 0
				local control = button(
					choice,
					field .. (if previous then "Previous" else "Next"),
					if previous then "‹" else "›",
					0,
					0,
					40,
					40,
					false,
					function()
						local nextIndex = cycle(selectedIndex(), direction, #values)
						local currentType = type(self.settings[field])
						if currentType == "boolean" then
							self.settings[field] = nextIndex == 2
						elseif currentType == "string" then
							self.settings[field] = values[nextIndex]
						else
							self.settings[field] = nextIndex
						end
						self.matchHud.coachMode = nil
						self:refreshSettings()
						self.savePreferences({ settings = self.settings })
					end
				)
				menuAction(control, false)
				control.TextSize = 23
				control.TextColor3 = menuSignal
				MenuIcons.center(control, if previous then "ChevronLeft" else "ChevronRight", 18, menuSignal)
				if not previous then
					control.AnchorPoint = Vector2.new(1, 0)
					control.Position = UDim2.fromScale(1, 0)
				end
			end
			local segments = {}
			for segment = 1, #values do
				local notch = frame(choice, "Niveau" .. segment, 0, 34, 8, 2, line, 0.18)
				notch.AnchorPoint = Vector2.new(0.5, 0)
				notch.Position = UDim2.new(0.5, (segment - (#values + 1) / 2) * 12, 0, 34)
				segments[segment] = notch
			end
			table.insert(self.settingValues, { display, values, selectedIndex, segments, heading })
		end
	end
end

function Interface:openControlDevice(device, focus)
	if self.input then
		self.input:cancelRebind()
	end
	if self.controlDevice ~= device then
		self.controlDevice = device
		self.controlRows.CanvasPosition = Vector2.zero
		self.controlFeedbackAction = nil
		self.controlStatus.Text = "Sélectionne un raccourci pour l’affecter."
		self:refreshControls()
	end
	local tab = self.controlTabs[device]
	if self.pageEntry then
		self.pageEntry.Controls = tab
	end
	if focus then
		self:queueMenuNavigation(tab)
	end
end

function Interface:buildControls(parent)
	local box = readingSurface(parent, "Panneau", 1116, 536)
	self.controlsPanel = box
	local title = label(box, "T", "Commandes", 29, 15, 540, 57, 48, ice, true)
	title.FontFace = menuHeadline
	local tutoriel = actionRow(box, "Tutoriel", "Tutoriel guidé", 706, 24, 185, 43, "Play", true, function()
		self:start("Tutorial", Catalog.TutorialId)
	end)
	local retour = actionRow(box, "Retour", "Paramètres", 902, 24, 185, 43, "ArrowLeft", false, function()
		self:selectPage("Settings", "content", "back")
	end)
	menuAction(tutoriel, true)
	menuAction(retour, false)
	frame(box, "Entete", 29, 87, 1058, 1, line, 0.27)
	self.controlDevice = "keyboard"
	self.controlTabs = {}
	for i, device in controlDevices do
		local tab = button(box, device, deviceNames[device], 29 + (i - 1) * 122, 102, 110, 39, false, function()
			self:openControlDevice(device, usesMenuFocus())
		end)
		menuAction(tab, false)
		tab:SetAttribute("MenuButtonRole", "tab")
		self.controlTabs[device] = tab
	end
	self.controlFamily = button(box, "Symboles", "", 692, 102, 196, 39, false, function()
		self.settings.glyphFamily = if self.settings.glyphFamily == "Auto"
			then "Xbox"
			elseif self.settings.glyphFamily == "Xbox" then "PlayStation"
			else "Auto"
		self:refreshControls()
		self:refreshMenuHint()
		self.savePreferences({ settings = self.settings })
	end)
	local reset = button(box, "Reset", "Rétablir par défaut", 902, 102, 185, 39, false, function()
		if self.input then
			self.input:cancelRebind()
		end
		Inputs.reset(self.settings, self.controlDevice)
		self.controlStatus.Text = "Les commandes par défaut ont été rétablies."
		self:refreshControls()
		self.savePreferences({ settings = self.settings })
	end)
	menuAction(self.controlFamily, false)
	menuAction(reset, false)
	reset.TextSize = 14
	MenuIcons.edge(reset, "Refresh", 16, MenuPalette.muted, true)
	frame(box, "Filet", 29, 154, 1058, 1, line, 0.27)

	local rows = Instance.new("ScrollingFrame")
	rows.Name = "Actions"
	rows.Position, rows.Size = UDim2.fromOffset(29, 166), UDim2.fromOffset(1058, 279)
	rows.BackgroundTransparency, rows.BorderSizePixel, rows.ScrollBarThickness = 1, 0, 5
	rows.ScrollBarImageColor3, rows.ScrollingDirection = menuSignal, Enum.ScrollingDirection.Y
	rows.Parent = box
	self.controlRows = rows
	frame(box, "FiletInfo", 29, 459, 1058, 1, line, 0.27)
	self.controlStatus = label(
		box,
		"Message",
		"Sélectionne un raccourci pour l’affecter.",
		29,
		465,
		1058,
		28,
		14,
		MenuPalette.muted
	)
	self.controlStatus.TextWrapped = true
	self.controlsHint = label(box, "Indication", "", 29, 498, 1058, 20, 12, MenuPalette.muted, true)

	local capture = fullFrame(box, "Saisie", menuInk, 0.20)
	capture.ZIndex, capture.Visible, capture.Active = 14, false, true
	self.controlCapture = capture
	local prompt = frame(capture, "Dialogue", 274, 174, 570, 168, panel)
	prompt.ZIndex = 15
	round(prompt, 8)
	border(prompt, menuSignal, 0.65)
	self.controlPrompt = label(prompt, "Consigne", "", 31, 19, 510, 74, 16, ice, true)
	self.controlPrompt.Size = UDim2.new(1, -60, 0, 74)
	self.controlPrompt.ZIndex, self.controlPrompt.TextWrapped = 15, true
	local cancel = button(prompt, "Annuler", "Annuler", 31, 112, 137, 34, false, function()
		self.input:cancelRebind()
	end)
	cancel.ZIndex, cancel.Selectable = 15, false
	MenuIcons.edge(cancel, "X", 16, MenuPalette.muted, true)
	self.controlCancel = cancel
	self.controlsDirty = true
end

function Interface:layoutSettingsPages(compact, compactHeight)
	if self.compactSettings == compact and self.compactSettingsHeight == compactHeight then
		return
	end
	self.compactSettings, self.compactSettingsHeight = compact, compactHeight
	local width = if compact then MenuGrid.compactWidth else MenuGrid.pageWidth
	local height = if compact then compactHeight else 536
	local inset, gap = MenuGrid.inset, MenuGrid.gap
	local innerWidth = width - 2 * inset
	local right = width - inset
	local ruleY = MenuGrid.headerRule + (if compact then 56 else 0)

	local settings = self.settingsPanel
	settings.Size = UDim2.fromOffset(width, height)
	place(settings.T, inset, 0, if compact then innerWidth else 552, MenuGrid.titleHeight)
	settings.T.TextSize = if compact then 38 else MenuGrid.titleSize
	place(
		self.settingsButton,
		if compact then inset else right - 288,
		if compact then 64 else 8,
		if compact then innerWidth else 288,
		40
	)
	self.settingsButtonCaption.TextSize = if compact then 19 else 16
	place(self.settingsRule, inset, ruleY, innerWidth, 1)
	local scroll = self.settingsScroll
	local settingsY = ruleY + gap
	place(scroll, inset, settingsY, innerWidth, height - settingsY - gap)
	scroll.ScrollBarThickness = if compact then 5 else 0
	local columnWidth = if compact then innerWidth - 8 else (innerWidth - 2 * gap) / 3
	local y = 0
	for index, descriptor in self.settingColumns do
		local groupHeight = 48 + descriptor[3] * (if descriptor[3] > 5 then 65 else 72)
		if descriptor[1] == self.desktopHelp.Parent then
			self.desktopHelp.TextSize = if compact then 17 else 14
			groupHeight += 64
		end
		place(
			descriptor[1],
			if compact then 0 else (index - 1) * (columnWidth + gap),
			if compact then y else 0,
			columnWidth,
			groupHeight
		)
		descriptor[2].TextSize = if compact then 22 else 18
		y += groupHeight + gap
	end
	scroll.CanvasSize = UDim2.fromOffset(0, if compact then y - gap else height - settingsY - gap)
	scroll.CanvasPosition = Vector2.zero
	for _, descriptor in self.settingValues do
		descriptor[1].TextSize = if compact then 21 else 16
		descriptor[5].TextSize = if compact then 18 else 15
	end

	local controls = self.controlsPanel
	controls.Size = UDim2.fromOffset(width, height)
	place(controls.T, inset, 0, if compact then innerWidth else 520, MenuGrid.titleHeight)
	controls.T.TextSize = settings.T.TextSize
	local actionWidth = if compact then (innerWidth - gap) / 2 else 184
	local headerY = if compact then 64 else 8
	place(controls.Tutoriel, if compact then inset else right - 2 * actionWidth - gap, headerY, actionWidth, 40)
	place(controls.Retour, right - actionWidth, headerY, actionWidth, 40)
	controls.Tutoriel.Libelle.TextSize = if compact then 18 else 16
	controls.Retour.Libelle.TextSize = if compact then 18 else 16
	place(controls.Entete, inset, ruleY, innerWidth, 1)

	local tabY = ruleY + gap
	local tabWidth = if compact then (innerWidth - 2 * gap) / 3 else 112
	for i, device in controlDevices do
		local tab = self.controlTabs[device]
		place(tab, inset + (i - 1) * (tabWidth + gap), tabY, tabWidth, 40)
		tab.TextSize = if compact then 18 else 15
	end
	local secondaryY = tabY + (if compact then 48 else 0)
	place(
		self.controlFamily,
		if compact then inset else right - 2 * actionWidth - gap,
		secondaryY,
		actionWidth,
		40
	)
	place(controls.Reset, right - actionWidth, secondaryY, actionWidth, 40)
	local actionsRuleY = secondaryY + 56
	local actionsY = actionsRuleY + 8
	local footerY = height - 80
	place(controls.Filet, inset, actionsRuleY, innerWidth, 1)
	place(self.controlRows, inset, actionsY, innerWidth, footerY - actionsY - 8)
	place(controls.FiletInfo, inset, footerY, innerWidth, 1)
	place(self.controlStatus, inset, footerY + 8, innerWidth, 32)
	place(self.controlsHint, inset, footerY + 48, innerWidth, 24)
	self.controlStatus.TextSize = if compact then 16 else 14
	self.controlsHint.TextSize = if compact then 15 else 12
	local dialogue = self.controlCapture.Dialogue
	dialogue.AnchorPoint, dialogue.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	dialogue.Size = UDim2.fromOffset(if compact then innerWidth else 568, 168)
	self:refreshControls()
end

function Interface:rebindControl(device, id, title)
	if not self.input or self.input.capture then
		return
	end
	self.controlCursor = id
	self.controlCapture.Visible = true
	self.controlCancel.Visible = device ~= "mouse"
	GuiService.SelectedObject = nil
	local prompt = if device == "keyboard"
		then "Appuie sur une touche. Suppr efface la commande. Échap annule."
		elseif device == "mouse" then "Clique pour choisir un bouton. Suppr efface la commande. Échap annule."
		else "Appuie sur un bouton ou incline le stick. Maintiens B / Rond pour annuler."
	self.controlPrompt.Text = title .. "\n" .. prompt
	local started = self.input:beginRebind(device, id, function(ok, reason)
		if not ok and self.input.capture then
			self.controlPrompt.Text = reason or "Commande indisponible."
			return
		end
		self.controlCapture.Visible = false
		self.controlFeedbackAction = id
		if ok then
			self.controlStatus.Text = title .. "   ·   " .. ControlGlyphs.label(self.settings, device, id, true)
			self.savePreferences({ settings = self.settings })
		else
			self.controlStatus.Text = reason or "Modification annulée."
		end
		self:refreshControls()
		self:refreshAcademyGuide()
	end)
	if not started then
		self.controlCapture.Visible = false
		self:refreshControls()
	end
end

function Interface:refreshControls()
	-- Only the newest profile, input device and column width may populate the list.
	-- Split the hidden binding sheet into small batches while Settings is open.
	self.controlBatch = nil
	self.controlsDirty = true
	if self.menuPage == "Controls" then
		self:buildControlRows()
	elseif self.menuPage == "Settings" then
		local token = {}
		self.controlBatch = token
		task.defer(function()
			if self.controlBatch == token then
				self:buildControlRows(token)
			end
		end)
	end
end

function Interface:buildControlRows(token)
	local rows, device = self.controlRows, self.controlDevice
	local selected = GuiService.SelectedObject
	local actionId = selected and selected:IsDescendantOf(rows) and selected.Parent.Name or self.controlCursor
	local scroll = rows.CanvasPosition
	rows:ClearAllChildren()
	self.controlCursor, self.matchHud.coachMode = nil, nil
	for name, control in self.controlTabs do
		local active = name == device
		control.TextColor3 = if active then menuSignal else ice
		control:SetAttribute("MenuButtonSelected", active)
	end
	self:refreshOverlayHints()
	self.controlFamily.Visible = device == "gamepad"
	local family = ControlGlyphs.family(self.settings)
	self.controlFamily.Text = if self.settings.glyphFamily == "Auto" then "Auto · " .. family else family

	local compact = self.compactSettings
	local columns = if compact then 1 else 2
	local innerWidth = (if compact then MenuGrid.compactWidth else MenuGrid.pageWidth) - 2 * MenuGrid.inset - 8
	local cellWidth = (innerWidth - (columns - 1) * MenuGrid.gap) / columns
	local cellHeight = if compact then 88 else 80
	local groups, categoryOrder = {}, {}
	for _, action in Inputs.actions(device) do
		local group = action.category or "Commandes"
		if not groups[group] then
			groups[group] = {}
			table.insert(categoryOrder, group)
		end
		table.insert(groups[group], action)
	end
	local y, count = 0, 0
	for _, category in categoryOrder do
		local actions = groups[category]
		label(
			rows,
			"Categorie",
			string.upper(category),
			0,
			y,
			cellWidth,
			24,
			if compact then 17 else 13,
			menuSignal,
			true
		)
		y += 32
		for i, action in actions do
			local index = i - 1
			local x = (index % columns) * (cellWidth + MenuGrid.gap)
			local cell = frame(
				rows,
				action.id,
				x,
				y + math.floor(index / columns) * cellHeight,
				cellWidth,
				cellHeight - 8,
				MenuPalette.slate,
				0.14
			)
			round(cell, 5)
			local title = label(
				cell,
				"Action",
				action.label,
				16,
				0,
				cellWidth - 168,
				40,
				if compact then 20 else 17,
				ice,
				true
			)
			title.TextTruncate = Enum.TextTruncate.AtEnd
			local description = label(
				cell,
				"Utilite",
				action.description or "",
				16,
				40,
				cellWidth - 32,
				cellHeight - 48,
				if compact then 16 else 15,
				MenuPalette.muted
			)
			description.TextWrapped = true
			description.TextYAlignment = Enum.TextYAlignment.Top
			description.Interactable = false
			local slot
			if action.editable == false then
				slot = frame(cell, "Raccourci", cellWidth - 144, 4, 128, 32, ink, 1)
			else
				slot = button(cell, "Raccourci", "", cellWidth - 144, 4, 128, 32, false, function()
					self:rebindControl(device, action.id, action.label)
				end)
				slot:SetAttribute("Description", action.description)
				slot.SelectionGained:Connect(function()
					if self.controlFeedbackAction ~= action.id then
						self.controlFeedbackAction = nil
						self.controlStatus.Text = "Modifier   ·   " .. action.label
					end
				end)
			end
			local icons = fullFrame(slot, "Touches", menuInk, 1)
			icons.Interactable = false
			ControlGlyphs.show(icons, self.settings, device, action.id, true, true)
			count += 1
			if token and count % 5 == 0 then
				task.wait()
				if self.controlBatch ~= token or not self.gui.Parent then
					return
				end
			end
		end
		y += math.ceil(#actions / columns) * cellHeight + 8
	end
	self.controlsDirty, self.controlBatch = false, nil
	rows.CanvasSize = UDim2.fromOffset(0, y)
	rows.CanvasPosition = scroll
	if self.pages and self.menuPage == "Controls" then
		local restored = actionId and rows:FindFirstChild(actionId)
		self:queueMenuNavigation(if restored then restored:FindFirstChild("Raccourci") else nil)
	end
end
function Interface:setProfileStatus(status, loaded)
	self.profileStatus.Text = if status == "loading"
		then "Chargement de ton profil…"
		elseif status == "dirty" then "Sauvegarde du profil en cours…"
		elseif status == "unavailable" then "Sauvegarde du profil indisponible"
		elseif status == "local" then "Profil Studio · session locale"
		else ""
	local loading = status == "loading"
	for _, page in { "MatchSetup", "Tactics", "Settings", "Controls" } do
		self.pages[page].Interactable = loaded == true
	end
	self.overlayCamera.Interactable = loaded == true
	self.overlayTactics.Interactable = loaded == true
	if self.profileLoading ~= loading then
		self.profileLoading = loading
		self:queueMenuNavigation()
	end
end

function Interface:restorePreferences(profile)
	self.settings.bindings = profile.settings.bindings
	for field, value in profile.settings do
		self.settings[field] = value
	end
	local manager = self.teamManagement
	manager.home = nil
	table.clear(manager.plans)
	for club, plan in profile.team.plans do
		manager.plans[tonumber(club)] = plan
	end
	for field, value in profile.team do
		if field ~= "plans" then
			self.config[field] = value
		end
	end
	self:refreshConfig()
	self:refreshControls()
	self:refreshAcademyGuide()
end

function Interface:saveTeam()
	local team = table.clone(self.config)
	team.plans = {}
	for club, plan in self.teamManagement.plans do
		team.plans[tostring(club)] = plan
	end
	self.savePreferences({ team = team })
end

function Interface:refreshSettings()
	self.desktopHelp.Text = desktopHelp[self.settings.pcMode] or desktopHelp[1]
	for _, descriptor in self.settingValues do
		local current = descriptor[3]()
		descriptor[1].Text = descriptor[2][current]
		for i, segment in descriptor[4] do
			segment.BackgroundColor3 = if i == current then menuSignal else menuRule
		end
	end
	self:refreshOverlayHints()
	self.camera.view = self.settings.view
	self.camera.setback = BroadcastTune.Setback[self.settings.zoom] or 0
	self.camera.height = BroadcastTune.Height[self.settings.height] or 0
	self.camera.lens = BroadcastTune.Lens[self.settings.lens] or 0
	self.camera.replayEnabled = self.settings.replay
end

function Interface:refreshConfig()
	for index, spec in ipairs({
		{ self.homeCard, self.config.home, self.config.homeKit },
		{ self.awayCard, self.config.away, self.config.awayKit },
	}) do
		local card = spec[1]
		local club = self.clubs[spec[2]]
		card.name.Text = club.name
		card.detail.Text = card.caption
		card.code.Text = club.code
		local primary, accent = kit(club, spec[3])
		card.swatch.BackgroundColor3 = primary
		local signature = club.code .. tostring(spec[3])
		if card.signature ~= signature then
			card.signature = signature
			MenuIcons.set(card.mark, "Club" .. club.code, accent)
			card.code.TextColor3 = primary.R + primary.G + primary.B > 1.65 and ink or ice
		end
		local fixture = self.fixtureBadges[index]
		if fixture.signature ~= signature then
			fixture.signature = signature
			fixture.badge.BackgroundColor3 = primary
			fixture.name.Text = club.name
			MenuIcons.set(fixture.mark, "Club" .. club.code, accent)
		end
		card.kitButton.Text = string.format("Tenue %02d", spec[3])
	end
	self.difficulty.Text = difficultyNames[self.config.difficulty]
	self.duration.Text = tostring(self.config.duration) .. " min"
	self.format.Text = if self.config.overtime
		then "Coupe  ·  Prolongation et tirs au but"
		else "Match simple  ·  Match nul possible"
	local shirt, trim = kit(self.clubs[self.config.home], self.config.homeKit)
	self.menuScene.player:setKit(shirt, trim)
	self.matchFacts[1].Text = difficultyNames[self.config.difficulty]
	self.matchFacts[2].Text = string.format("%d min", self.config.duration)
	self.matchFacts[3].Text = if self.config.overtime then "Coupe" else "Match simple"
	local selected = self.venues[self.venueChoice]
	self.venueButton.Text = (if selected then selected.name else "Stade automatique") .. "   ›"
	self.teamManagement:refresh()
	self:refreshSettings()
end

function Interface:refreshMenuHint()
	local selected = GuiService.SelectedObject
	local back = subpageParent[self.menuPage] ~= nil or MenuNavigation.inScope(selected, self.pages[self.menuPage])
	local playStation = ControlGlyphs.family(self.settings) == "PlayStation"
	local section = if self.menuPage == "Controls" then "Périphériques" else "Sections"
	local padHint = (if playStation then "L1 / R1" else "LB / RB")
		.. "   "
		.. section
		.. (if playStation then "   ·   Croix   Valider" else "   ·   A   Valider")
	self.menuHint.Text = if inputIsGamepad()
		then padHint .. (if back
			then (if playStation then "   ·   Rond   Retour" else "   ·   B   Retour")
			else "")
		elseif MenuInteraction.getDevice() == "touch" then ""
		else "↑ ↓ ← →   Naviguer   ·   Entrée   Valider" .. (if back
			then "   ·   Retour arrière"
			else "")
end

function Interface:queueMenuNavigation(preferred)
	if preferred then
		-- Never send focus to an invisible manager panel. Rail changes remain immediate.
		if self.menuScene:waitingForTactics() and preferred == "content" then
			self.deferredMenuFocus = self.activeTab
			preferred = "rail"
		end
		self.menuFocus = preferred
	end
	if self.navigationQueued then
		return
	end
	self.navigationQueued = true
	task.defer(function()
		self.navigationQueued = false
		local focus = self.menuFocus
		self.menuFocus = nil
		if self.launchLocked then
			return
		end
		if not self.menu.Visible then
			return
		end
		local tab = self.tabs[self.activeTab]
		local railOnRight = not self.menuPortrait
		-- A masked panel has no focusable children. It will be linked on
		-- reveal, or immediately if keyboard/gamepad takes over during travel.
		local first = if self.menuContent.Interactable
			then MenuNavigation.linkContent(self.pages[self.menuPage], tab, railOnRight)
			else nil
		local primary = self.pageEntry[self.menuPage]
		if not MenuNavigation.canFocus(primary) then
			primary = first
		end
		MenuNavigation.linkRail(self.railButtons, function(entry)
			return if entry == tab then primary else nil
		end, railOnRight)
		if GuiService.MenuIsOpen or UIS:GetFocusedTextBox() or (self.input and self.input.capture) then
			return
		elseif focus and usesMenuFocus() then
			local destination = if focus == "rail" then tab elseif focus == "content" then primary else focus
			if not MenuNavigation.focus(destination, self.menu) then
				MenuNavigation.focus(tab, self.menu)
			end
		elseif usesMenuFocus() then
			self:syncNavigationFocus()
		end
	end)
end

function Interface:openRailContent(current, inactiveOnly)
	if not current or self.tabs[current.Name] ~= current or not MenuNavigation.canFocus(current) then
		return false
	end
	if inactiveOnly and current.Name == self.activeTab then
		return false
	end
	self:selectPage(if current.Name == self.activeTab then self.menuPage else current.Name, "content")
	return true
end

function Interface:menuInput(input, processed)
	local key = input.KeyCode
	local current = GuiService.SelectedObject
	if not MenuNavigation.inScope(current, self.menu) then
		current = nil
	end
	local rail = current and self.tabs[current.Name] == current
	if key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonR1 then
		local direction = if key == Enum.KeyCode.ButtonL1 then -1 else 1
		if self.menuPage == "Controls" then
			local index = table.find(controlDevices, self.controlDevice) or 1
			self:openControlDevice(controlDevices[cycle(index, direction, #controlDevices)], true)
		else
			local index = table.find(pageOrder, self.activeTab) or 1
			self:selectPage(pageOrder[cycle(index, direction, #pageOrder)], "rail")
		end
	elseif isBackKey(key) or key == Enum.KeyCode.Escape then
		local parent = subpageParent[self.menuPage]
		if parent then
			local returnFocus = if parent == "Match"
				then self.configure
				elseif parent == "Academy" then self.pages.Academy:FindFirstChild(self.menuPage)
				else self.pageEntry[parent]
			self:selectPage(parent, returnFocus or "content", "back")
		elseif current and not rail then
			if self.settings.uiCue then
				self.settings.uiCue("back")
			end
			self:queueMenuNavigation("rail")
		end
	elseif key == Enum.KeyCode.DPadRight or (not self.menuPortrait and key == Enum.KeyCode.DPadLeft) then
		self:openRailContent(current, true)
	elseif input.UserInputType == Enum.UserInputType.Keyboard then
		if keyboardDirections[key] and not processed then
			current = current or self.tabs[self.activeTab]
			local towardContent = key == Enum.KeyCode.Right or (not self.menuPortrait and key == Enum.KeyCode.Left)
			if not towardContent or not self:openRailContent(current, false) then
				if not MenuNavigation.focus(current[keyboardDirections[key]], self.menu) then
					MenuNavigation.focus(current, self.menu)
				end
			end
		elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
			if current then
				MenuNavigation.activate(current)
			elseif not processed and (self.menuPage == "Match" or self.menuPage == "MatchSetup") then
				self:start()
			end
		end
	end
end

function Interface:selectPage(page, focus, cue)
	if self.menuPage == "Controls" and page ~= "Controls" and self.input then
		self.input:cancelRebind()
	end
	local changed = page ~= self.menuPage
	local current = GuiService.SelectedObject
	local hadMenuFocus = current and current:IsDescendantOf(self.menu)
	if changed and hadMenuFocus and current:IsDescendantOf(self.pages[self.menuPage]) then
		GuiService.SelectedObject = nil
	end
	if changed then
		self.deferredMenuFocus = nil
		self.controlBatch = nil
	end
	self.menuPage = page
	if changed and page == "Controls" then
		local device = ControlGlyphs.activeDevice()
		self:openControlDevice(if device == "touch" then "keyboard" else device)
	end
	local tabKey = subpageParent[page] or page
	self.activeTab = tabKey
	for key, style in self.tabStyles do
		style(key == tabKey)
	end
	local reducedMotion = GuiService.ReducedMotionEnabled
	local title = self.menuScene:show(page, reducedMotion)
	if changed then
		self.revealContent = false
	end
	self.revealContent = self.revealContent or usesMenuFocus() or focus == "content" or typeof(focus) == "Instance"
	self.pageMotion:present(self.pages[page], title, reducedMotion or not self.resolution, cue == "back")
	local portraitShot = self.menuScene.shot == "Gallery" or self.menuScene.shot == "Locker"
	self.menuContent.Interactable = not self.menuScene:waitingForTactics()
		and (self.revealContent == true or not portraitShot or self.menuContent.GroupTransparency < 0.96)
	self.playerCareer:setActive(page == "PlayerCareer" and self.menu.Visible)
	self:refreshMenuHint()
	if changed and self.resolution then
		self:layoutMenu(self.resolution)
	end
	if changed and self.settings.uiCue then
		self.settings.uiCue(cue or "confirm", self.tabs[self.activeTab])
	end
	local target = focus or (if usesMenuFocus() and changed then "rail" else nil)
	self:queueMenuNavigation(target)
end

function Interface:start(mode, drill)
	if self.profileLoading or os.clock() < self.nextStart then
		return
	end
	self.nextStart = os.clock() + 1.5
	if self.menu.Visible and self.settings.uiCue then
		self.settings.uiCue("confirm", self.play)
	end
	self.startStatus.Text = if mode == "Tutorial"
		then "Chargement du tutoriel…"
		elseif mode == "Academy" then "Chargement de l’exercice…"
		elseif mode == "FreeArena" then "Chargement de l’arène…"
		else "Préparation du match…"
	self.startPending = self.menu.Visible
	local config = table.clone(self.config)
	config.venue = self.venueChoice
	config.mode = mode or "Match"
	config.drill = drill
	self.send("Start", config)
end

function Interface:buildOverlay()
	local overlay = fullFrame(self.gui, "Interruption", ink, 0.30)
	self.overlay = overlay
	overlay.Visible = false
	local wash = Instance.new("UIGradient")
	wash.Transparency = NumberSequence.new(0, 0.62)
	wash.Rotation = 18
	wash.Parent = overlay
	local box = frame(overlay, "Carte", 0, 0, overlayWidth, overlayHeight, Air.base, 0.07)
	self.overlaySummary = box
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	round(box, 5)
	Air.sign(box, 35, 26, Air.key)
	self.overlayScale = Instance.new("UIScale")
	self.overlayScale.Parent = box
	local commands = frame(box, "Actions", 30, 24, 326, 489, ink, 1)
	self.overlayActions = commands
	self.overlayMode = label(commands, "Mode", "", 32, 0, 290, 21, 13, mint, true)
	self.overlayTitle = label(commands, "Intitule", "", 0, 21, 326, 62, 47, ice, true)
	self.overlayTitle.FontFace = sportsFont
	self.overlayTitle.TextTruncate = Enum.TextTruncate.AtEnd
	local report = frame(box, "Rapport", 393, 24, 507, 489, Air.time, 0.08)
	self.overlayReport = report
	round(report, 8)
	MenuIcons.mount(report, "Stats", 22, 18, 19, mint)
	label(report, "Feuille", "Feuille de match", 50, 10, 371, 35, 18, ice, true)
	local result = frame(report, "FeuilleDeMatch", 22, 58, 463, 100, Air.base, 0.1)
	round(result, 3)
	Air.block(result, "Score", 163, 9, 137, 64, Air.key)
	self.overlayColorHome = frame(result, "CouleurLocale", 25, 16, 44, 3, mint)
	self.overlayColorAway = frame(result, "CouleurVisiteur", 394, 16, 44, 3, gold)
	self.overlayHome = label(result, "ClubDomicile", "", 25, 25, 123, 47, 14, ice, true)
	self.overlayAway =
		label(result, "ClubExterieur", "", 312, 25, 126, 47, 14, ice, true, Enum.TextXAlignment.Right)
	self.overlayHome.TextWrapped, self.overlayAway.TextWrapped = true, true
	self.overlayHome.TextTruncate, self.overlayAway.TextTruncate = Enum.TextTruncate.AtEnd, Enum.TextTruncate.AtEnd
	self.overlayScore = centered(result, "Resultat", "", 163, 9, 137, 64, 40, Air.base, true)
	self.overlayScore.FontFace = sportsFont
	self.overlayShootout = centered(result, "TirsAuBut", "", 10, 74, 443, 17, 12, mint, true)
	label(report, "Statistiques", "STATISTIQUES", 22, 172, 463, 24, 11, gray, true)
	for index, key in ipairs(statKeys) do
		local y = 205 + (index - 1) * 42
		local stripe = frame(report, key .. "Ligne", 22, y, 463, 39, ink, 1)
		frame(stripe, "Filet", 0, 38, 463, 1, line, 0.62)
		local a = centered(stripe, key .. "Domicile", "—", 0, 0, 53, 36, 15, ice, true)
		local b = centered(stripe, key .. "Exterieur", "—", 410, 0, 53, 36, 15, ice, true)
		centered(stripe, key .. "Label", statNames[index], 155, 0, 153, 36, 13, gray, true)
		local left = bar(stripe, "AvantageDomicile", 57, 17, 99, 3, mint)
		local right = bar(stripe, "AvantageExterieur", 307, 17, 99, 3, gold)
		left.AnchorPoint, left.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
		self.statRows[key] = { a, b, left, right }
	end
	self.overlayTactics = actionRow(
		commands,
		"Mentalite",
		"Mentalité",
		0,
		162,
		326,
		54,
		"Stats",
		false,
		function()
			local index = table.find(tacticKeys, self.config.tactic) or 1
			self.config.tactic = tacticKeys[cycle(index, 1, #tacticKeys)]
			self:refreshConfig()
			self:applyTactics()
			self:refreshOverlayControls()
			self:saveTeam()
		end
	)
	self.overlayCamera = actionRow(commands, "Camera", "Caméra", 0, 224, 326, 54, "Camera", false, function()
		self.settings.view = cycle(self.settings.view, 1, #cameraNames)
		self:refreshSettings()
		self:refreshOverlayControls()
		self.savePreferences({ settings = self.settings })
	end)
	self.overlayChanges = actionRow(
		commands,
		"Remplacements",
		"Remplacements",
		0,
		286,
		326,
		54,
		"Swap",
		false,
		function()
			self:showSubstitutions(true)
		end
	)
	local function actionDetails(control)
		control.Libelle.Size = UDim2.new(1, -56, 0, 30)
		local detail = label(control, "Valeur", "", 43, 29, 270, 17, 13, gray)
		detail.Size = UDim2.new(1, -58, 0, 17)
		detail.Interactable = false
		detail.TextTruncate = Enum.TextTruncate.AtEnd
		return detail
	end
	self.overlayTacticValue = actionDetails(self.overlayTactics)
	self.overlayCameraValue = actionDetails(self.overlayCamera)
	self.overlaySubValue = actionDetails(self.overlayChanges)
	self.overlayPrimary, self.overlayPrimaryCaption = actionRow(
		commands,
		"Continuer",
		"Reprendre",
		0,
		95,
		326,
		49,
		"Play",
		true,
		function()
			if self.phase == "Fulltime" then
				if self.activeState.careerMatch or self.activeState.isPlayerCareer then
					self.send("Menu")
				else
					self:start()
				end
			else
				self.send("Resume")
			end
		end
	)
	self.playerCareerSummary = label(commands, "ProgressionJoueur", "", 0, 166, 326, 35, 18, mint, true)
	self.playerCareerSummary.Visible = false
	self.overlayBack = actionRow(
		commands,
		"Retour",
		"Retour au menu",
		0,
		359,
		326,
		49,
		"ArrowLeft",
		false,
		function()
			self.send("Menu")
		end
	)
	self.overlayBreak = label(commands, "Reprise", "", 1, 91, 325, 49, 18, mint, true)
	self.overlayHint = label(commands, "Indication", "", 1, 438, 325, 22, 12, gray, true)
	self:buildSubstitutions(overlay)
	self:refreshOverlayControls()
end

local function playerList(parent, name, title, x, maximum, pick)
	label(parent, name .. "Label", title, x, 112, 279, 22, 12, mint, true)
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = gray
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Selectable = false
	list.ClipsDescendants = true
	place(list, x, 141, 287, 6 * playerRowStep)
	list.Parent = parent

	local rows = {}
	for index = 1, maximum do
		local control = button(
			list,
			"Joueur" .. index,
			"",
			0,
			(index - 1) * playerRowStep,
			274,
			40,
			false,
			function()
				local row = rows[index]
				if row.control.Interactable then
					pick(row.player.id)
				end
			end
		)
		control:SetAttribute("MenuButtonRole", "row")
		local number = centered(control, "Numero", "", 4, 0, 30, 40, 13, gold, true)
		local nameLabel = label(control, "Nom", "", 37, 2, 222, 21, 14, ice, true)
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		local detail = label(control, "Poste", "", 37, 21, 222, 17, 11, gray)
		rows[index] = { control = control, number = number, name = nameLabel, detail = detail }
	end
	return { list = list, rows = rows }
end

local function findEntry(entries, field, id)
	for _, entry in ipairs(entries) do
		if entry[field] == id then
			return entry
		end
	end
	return nil
end

local function updatePlayerRow(row, player, selected, available, queued)
	local control = row.control
	row.player = player
	control.Visible = player ~= nil
	control.Selectable = available
	control.Interactable = available
	if not player then
		return
	end
	control.BackgroundColor3 = selected and gold or raised
	control.BackgroundTransparency = (available or selected) and 0 or 0.44
	row.name.Text = player.name
	row.name.TextColor3 = selected and ink or ice
	row.name.TextTransparency = (available or selected) and 0 or 0.4
	row.number.Text = string.format("%02d", player.number)
	row.number.TextColor3 = selected and ink or gold
	row.detail.Text = queued and (player.role .. "  ·  Prévu")
		or string.format("%s  ·  %d %% d’endurance", player.role, math.round(percent(player.stamina) * 100))
	row.detail.TextColor3 = selected and ink or gray
end

function Interface:buildSubstitutions(overlay)
	local box = frame(overlay, "Remplacements", 0, 0, substitutionWidth, substitutionHeight, ink, 0.07)
	box.Visible = false
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	round(box, 10)
	border(box, line, 0.66)
	self.subPanel = box
	self.subScale = Instance.new("UIScale")
	self.subScale.Parent = box
	MenuIcons.mount(box, "Swap", 29, 15, 19, mint)
	local title = label(box, "Intitule", "Remplacements", 29, 34, 592, 44, 39, ice, true)
	title.FontFace = sportsFont
	self.subCount = label(box, "Disponibles", "", 30, 79, 592, 25, 14, ice, true)
	self.subActive = playerList(box, "Sortants", "SUR LE TERRAIN", 29, 11, function(id)
		self.subOutId = id
		self.subInId = nil
		self:refreshSubstitutions()
	end)
	self.subBench = playerList(box, "Entrants", "SUR LE BANC", 334, self.squadSize - 11, function(id)
		self.subInId = id
		self:refreshSubstitutions()
	end)
	self.subStatus = label(box, "Statut", "", 29, 424, 592, 31, 14, gray)
	self.subConfirm = actionRow(box, "Confirmer", "Programmer", 29, 468, 282, 49, "Swap", true, function()
		self:submitSubstitution(false)
	end)
	self.subCancel = actionRow(
		box,
		"Annuler",
		"Annuler le changement",
		334,
		468,
		287,
		49,
		"ArrowLeft",
		false,
		function()
			self:submitSubstitution(true)
		end
	)
	self.subReturn = actionRow(
		box,
		"RetourPause",
		"Retour à la pause",
		29,
		539,
		208,
		42,
		"ArrowLeft",
		false,
		function()
			self:showSubstitutions(false)
		end
	)
	self.subReturn:SetAttribute("PleinAxeCue", "back")
	self.subHint = label(box, "Indication", "", 251, 540, 371, 42, 12, gray, true, Enum.TextXAlignment.Right)
end

function Interface:showSubstitutions(open)
	if open and (self.phase ~= "Paused" or not self.activeState or not self.activeState.substitutions) then
		return
	end
	local selected = GuiService.SelectedObject
	local usingFocus = usesMenuFocus() or (selected and selected:IsDescendantOf(self.overlay))
	if selected and selected:IsDescendantOf(if open then self.overlaySummary else self.subPanel) then
		GuiService.SelectedObject = nil
	end
	self.subPanel.Visible = open
	self.overlaySummary.Visible = not open
	if self.overlay.Visible then
		self:animateInterruption(if open then self.subPanel else self.overlaySummary)
	end
	if open then
		self.subOutId, self.subInId = nil, nil
		self.subNavKey = nil
		self.subActive.list.CanvasPosition = Vector2.zero
		self.subBench.list.CanvasPosition = Vector2.zero
		self:refreshSubstitutions()
	end
	self:queueMatchNavigation()
	if self.overlay.Visible and usingFocus then
		local scope, fallback = self:navigationContext()
		if open or not MenuNavigation.focus(self.overlayChanges, scope) then
			MenuNavigation.focus(fallback, scope)
		end
	end
end

function Interface:refreshSubstitutions()
	local data = self.activeState and self.activeState.substitutions
	if not data or not self.subPanel.Visible then
		return
	end
	local active, bench, pending = data.active, data.bench, data.pending
	local outgoing = findEntry(active, "id", self.subOutId)
	local scheduled = findEntry(pending, "outId", self.subOutId)
	if scheduled then
		self.subInId = scheduled.inId
	end
	local incoming = findEntry(bench, "id", self.subInId)
	local suffix = if data.remaining > 1 then "s" else ""
	self.subCount.Text = string.format("%d changement%s disponible%s", data.remaining, suffix, suffix)
	self.subActive.list.CanvasSize = UDim2.fromOffset(0, #active * playerRowStep)
	self.subBench.list.CanvasSize = UDim2.fromOffset(0, #bench * playerRowStep)
	for index, row in ipairs(self.subActive.rows) do
		local actor = active[index]
		local queued = actor and findEntry(pending, "outId", actor.id)
		updatePlayerRow(row, actor, actor ~= nil and actor == outgoing, actor ~= nil, queued ~= nil)
	end
	local canConfirm = false
	for index, row in ipairs(self.subBench.rows) do
		local actor = bench[index]
		local queued = actor and findEntry(pending, "inId", actor.id)
		local available = actor ~= nil
			and outgoing ~= nil
			and not scheduled
			and not queued
			and data.remaining > 0
			and actor.keeper == outgoing.keeper
		updatePlayerRow(row, actor, actor ~= nil and actor == incoming, available, queued ~= nil)
		canConfirm = canConfirm or (available and actor == incoming)
	end
	if scheduled then
		self.subStatus.Text = "Changement prévu à la prochaine interruption."
	elseif #pending > 0 then
		self.subStatus.Text = string.format("Demandes en attente de la prochaine interruption  ·  %d", #pending)
	elseif data.remaining == 0 then
		self.subStatus.Text = "Tous les changements ont été utilisés."
	else
		self.subStatus.Text = "Choisis le joueur qui sort, puis celui qui entre."
	end
	self.subConfirm.Interactable = canConfirm
	self.subConfirm.Selectable = canConfirm
	self.subConfirm.BackgroundTransparency = canConfirm and 0 or 0.65
	self.subConfirm.Libelle.TextTransparency = canConfirm and 0 or 0.55
	self.subCancel.Interactable = scheduled ~= nil
	self.subCancel.Selectable = scheduled ~= nil
	self.subCancel.BackgroundTransparency = scheduled and 0 or 0.65
	self.subCancel.Libelle.TextTransparency = scheduled and 0 or 0.55
	local key = string.format(
		"%s/%s/%d/%d/%d/%s/%s",
		self.subOutId or "",
		self.subInId or "",
		#active,
		#bench,
		#pending,
		tostring(canConfirm),
		tostring(scheduled ~= nil)
	)
	if key ~= self.subNavKey then
		self.subNavKey = key
		task.defer(function()
			if self.subPanel.Visible then
				MenuNavigation.linkContent(self.subPanel, nil)
			end
		end)
	end
	if usesMenuFocus() then
		local current = GuiService.SelectedObject
		if not canConfirm and current == self.subConfirm then
			if not MenuNavigation.focus(if scheduled then self.subCancel else self.subReturn, self.subPanel) then
				GuiService.SelectedObject = nil
			end
		elseif not scheduled and current == self.subCancel then
			if not MenuNavigation.focus(if canConfirm then self.subConfirm else self.subReturn, self.subPanel) then
				GuiService.SelectedObject = nil
			end
		end
	end
end

function Interface:submitSubstitution(cancel)
	local allowed = if cancel then self.subCancel.Interactable else self.subConfirm.Interactable
	if not allowed or os.clock() < self.nextSubRequest then
		return
	end
	self.nextSubRequest = os.clock() + 0.35
	if cancel then
		self.send("CancelSub", { outId = self.subOutId })
	else
		self.send("Substitute", { outId = self.subOutId, inId = self.subInId })
	end
end

function Interface:applyTactics()
	self.send("Tactics", {
		formation = self.config.formation,
		tactic = self.config.tactic,
		width = self.config.width,
		depth = self.config.depth,
		press = self.config.press,
	})
end

function Interface:refreshOverlayControls()
	local index = table.find(tacticKeys, self.config.tactic) or 1
	self.overlayTacticValue.Text = tacticNames[index]
	self.overlayCameraValue.Text = cameraNames[self.settings.view]
	self:refreshOverlayHints()
end

function Interface:refreshOverlayHints()
	local confirmed, back
	if inputIsGamepad() or UIS.PreferredInput == Enum.PreferredInput.Gamepad then
		local ps = ControlGlyphs.family(self.settings) == "PlayStation"
		confirmed, back = if ps then "Croix" else "A", if ps then "Rond" else "B"
	elseif UIS.PreferredInput ~= Enum.PreferredInput.Touch then
		confirmed, back = "Entrée", "Retour arrière"
	end
	if self.controlsHint then
		self.controlsHint.Text = if back then back .. "   Paramètres" else ""
	end
	if self.subHint then
		self.subHint.Text = if back then back .. "   Retour à la pause" else ""
	end
	if self.overlayHint then
		local destination = if self.phase == "Fulltime" then "Menu" else "Reprendre"
		self.overlayHint.Text = if back and self.phase ~= "Halftime"
			then confirmed .. "   Valider     ·     " .. back .. "   " .. destination
			else ""
	end
end

function Interface:layoutOverlay(viewport)
	local compact = viewport.X < viewport.Y * 1.03
	local actions, report = self.overlayActions, self.overlayReport
	local width, height = overlayWidth, overlayHeight
	if compact then
		width, height = 539, 796
		actions.Position = UDim2.fromOffset(23, 18)
		report.Position = UDim2.fromOffset(16, 291)
	else
		actions.Position = UDim2.fromOffset(30, 24)
		report.Position = UDim2.fromOffset(393, 24)
	end
	self.overlaySummary.Size = UDim2.fromOffset(width, height)
	self.overlayScale.Scale = math.max(0.23, math.min((viewport.X - 24) / width, (viewport.Y - 38) / height, 1.14))
	self.subScale.Scale = math.max(
		0.23,
		math.min((viewport.X - 24) / substitutionWidth, (viewport.Y - 38) / substitutionHeight, 1.13)
	)
	local actionWidth = if compact then 239 else 326
	local y = 157
	local column = 0
	place(self.overlayPrimary, 0, 94, actionWidth, 49)
	for _, control in { self.overlayTactics, self.overlayCamera, self.overlayChanges } do
		if control.Visible then
			place(control, column * 253, y, actionWidth, 54)
			if compact then
				column = 1 - column
			end
			if column == 0 then
				y += 61
			end
		end
	end
	if compact then
		place(self.overlayBack, 253, 94, actionWidth, 49)
	else
		local backY = if self.playerCareerSummary.Visible then 221 else y + 7
		place(self.overlayBack, 0, backY, actionWidth, 49)
	end
	self.overlayHint.Position = UDim2.fromOffset(1, if compact then 252 else 449)
	self.overlayHint.Size = UDim2.fromOffset(if compact then 492 else 326, 22)
end

function Interface:animateInterruption(box)
	if self.overlayMotion then
		self.overlayMotion:Cancel()
	end
	self.overlaySummary.Position = UDim2.fromScale(0.5, 0.5)
	self.subPanel.Position = UDim2.fromScale(0.5, 0.5)
	if not GuiService.ReducedMotionEnabled then
		box.Position = UDim2.new(0.5, 0, 0.5, 10)
		self.overlayMotion =
			TweenService:Create(box, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromScale(0.5, 0.5),
			})
		self.overlayMotion:Play()
	end
end

function Interface:togglePause()
	if self.academyView.result.Visible then
		return
	end
	if self.subPanel.Visible then
		self:showSubstitutions(false)
	elseif self.phase == "Paused" then
		self.send("Resume")
	elseif not table.find({ "Menu", "Fulltime" }, self.phase) then
		if self.settings.uiCue then
			self.settings.uiCue("confirm", self.matchHud.pauseButton)
		end
		self.send("Pause")
	end
end

function Interface:bindTouch(input)
	self.input = input
	-- Build the pad once so hot switching between touch and desktop also works.
	local touch = fullFrame(self.hud, "Tactile", ink, 1)
	touch.ZIndex, touch.Visible = 6, false
	self.touch = touch
	local pad = frame(touch, "Actions", 0, 0, 249, 156, ink, 1)
	pad.Position = UDim2.new(1, -14, 1, -18)
	pad.AnchorPoint = Vector2.new(1, 1)
	local actionScale = Instance.new("UIScale")
	actionScale.Parent = pad
	local entries = Inputs.TouchPages
	local buttons = {}
	local switchPage, sprint
	-- Keep the timing ring clear, including touch devices in portrait.
	local shots = { { "Tir", "shoot" }, { "Placé", "finesse" }, { "Piqué", "lob" } }
	local saves = { { "Plonger", "keeper" } }
	local function binding(index)
		if self.touchPenalty then
			return (if self.touchKeeper then saves else shots)[index]
		end
		return entries[self.touchPage][index]
	end
	local touches = {}
	local function styleTouch(control)
		control.BackgroundTransparency = 0.21
		control.Selectable = false
		control.TextSize = 13
		control:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 5)
	end
	local function update()
		for index, obj in ipairs(buttons) do
			local spec = binding(index)
			obj.Visible = spec ~= nil
			obj.Position = if self.touchPenalty
				then UDim2.fromOffset(164, (index - 1) * 51)
				else UDim2.fromOffset((index - 1) % 3 * 82, math.floor((index - 1) / 3) * 51)
			local request = spec
				and not self.touchPenalty
				and self.touchCareer
				and CareerControls.byBinding[spec[2]]
			obj.Text = if request
				then request.touch
				elseif spec then (self.touchDefence and touchDefence[spec[2]]) or spec[1]
				else ""
			local primary = spec and (spec[2] == "shoot" or spec[2] == "keeper" and self.touchKeeper)
			obj.BackgroundColor3, obj.TextColor3 = if primary then mint else Air.base, if primary then ink else ice
		end
		switchPage.Visible, sprint.Visible = not self.touchPenalty, not self.touchPenalty
		switchPage.Text = string.format("Actions   %d/%d", self.touchPage, #entries)
	end
	for index = 1, 6 do
		local obj = button(
			pad,
			"Action" .. index,
			"",
			(index - 1) % 3 * 82,
			math.floor((index - 1) / 3) * 51,
			76,
			46,
			false,
			function() end
		)
		styleTouch(obj)
		obj.InputBegan:Connect(function(gesture)
			if gesture.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local spec = binding(index)
			if not spec then
				return
			end
			local name = spec[2]
			touches[gesture] = name
			if name == "sprint" then
				input.touchSprint = true
			elseif name == "protect" then
				input.touchProtect = true
			else
				input:begin(name, gesture)
			end
		end)
		buttons[index] = obj
	end
	switchPage = button(pad, "Page", "", 0, 106, 158, 35, false, function()
		self.touchPage = cycle(self.touchPage, 1, #entries)
		update()
		self:refreshAcademyGuide()
	end)
	styleTouch(switchPage)
	UIIcons.mount(switchPage, "Swap", 10, 10, 15, mint)
	sprint = button(pad, "Sprint", "Sprint", 164, 106, 76, 35, false, function() end)
	styleTouch(sprint)
	sprint.InputBegan:Connect(function(gesture)
		if gesture.UserInputType == Enum.UserInputType.Touch then
			touches[gesture] = "sprint"
			input.touchSprint = true
		end
	end)

	local thumb = frame(touch, "Joystick", 0, 0, 112, 112, panel, 0.38)
	thumb.Position = UDim2.new(0, 24, 1, -60)
	thumb.AnchorPoint = Vector2.new(0, 1)
	thumb.Active = true
	round(thumb, 56)
	border(thumb, gray, 0.57)
	local target = UIIcons.mount(thumb, "Target", 35, 35, 42, gray)
	target.Interactable = false
	local knob = frame(thumb, "Poignee", 0, 0, 48, 48, mint, 0.57)
	knob.Interactable = false
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	round(knob, 24)
	border(knob, mint, 0.3)
	local joystickScale = Instance.new("UIScale")
	joystickScale.Parent = thumb
	self.resizeTouch = function(viewport)
		local factor = Air.touchScale(viewport)
		actionScale.Scale, joystickScale.Scale = factor, factor
		local hudScale, margin = Air.metrics(viewport)
		local clear = viewport.X - 14 - 249 * factor > margin + 217 * hudScale + 4
		local bottom = if clear then 18 else math.ceil(40 * hudScale) + 14
		pad.Position = UDim2.new(1, -14, 1, -bottom)
		thumb.Position = UDim2.new(0, 24, 1, -math.max(60, math.ceil(40 * hudScale) + 14))
	end
	local thumbInput = nil
	input.resetTouch = function()
		thumbInput = nil
		table.clear(touches)
		knob.Position = UDim2.fromScale(0.5, 0.5)
	end
	local function drag(gesture)
		local center = thumb.AbsolutePosition + thumb.AbsoluteSize / 2
		local delta = Vector2.new(gesture.Position.X, gesture.Position.Y) - center
		local movement = delta / (thumb.AbsoluteSize.X * 0.39)
		if movement.Magnitude > 1 then
			movement = movement.Unit
		end
		input.touchStick = Vector2.new(movement.X, -movement.Y)
		knob.Position = UDim2.new(0.5, movement.X * 39, 0.5, movement.Y * 39)
	end
	thumb.InputBegan:Connect(function(gesture)
		if gesture.UserInputType == Enum.UserInputType.Touch and not thumbInput then
			thumbInput = gesture
			drag(gesture)
		end
	end)
	UIS.TouchMoved:Connect(function(gesture)
		if gesture == thumbInput then
			drag(gesture)
		end
	end)
	UIS.TouchEnded:Connect(function(gesture)
		if gesture == thumbInput then
			thumbInput = nil
			input.touchStick = Vector2.zero
			knob.Position = UDim2.fromScale(0.5, 0.5)
		end
		local name = touches[gesture]
		touches[gesture] = nil
		if name == "sprint" then
			input.touchSprint = false
		elseif name == "protect" then
			input.touchProtect = false
		elseif name then
			input:finish(gesture)
		end
	end)
	self.updateTouchActions = update
	update()
end

function Interface:refreshAcademyGuide()
	local state = self.activeState
	if state then
		local showingResult = self.academyView.result.Visible
		self.academyView:updateMatch(state.academy, state.phase, academyDevice(), self.touchPage, state.restart)
		if showingResult ~= self.academyView.result.Visible then
			self:queueMatchNavigation()
		end
	end
end

local function showMatchHud(state, overlay, replaying)
	return not overlay
		and not replaying
		and state.phase ~= "Menu"
		and state.phase ~= "Goal"
		and (not state.scene or state.phase == "Playing")
end

function Interface:updateState(state)
	local prior = self.activeState
	local phase = state.phase
	local changed = self.phase ~= phase
	local menuHandoff = changed and (phase == "Menu" or self.phase == "Menu")
	if changed then
		self.phaseSince = os.clock()
	end
	self.phase = phase
	self.activeState = state
	local careerTouch = CareerControls.available(state)
	if self.touchCareer ~= careerTouch then
		self.touchCareer = careerTouch
		if self.updateTouchActions then
			self.updateTouchActions()
		end
	end
	self.menu.Visible = phase == "Menu"
	if menuHandoff then
		self.menuScene:setVisible(self.menu.Visible)
		self.pageMotion:finish()

		self.playerCareer:setActive(self.menu.Visible and self.menuPage == "PlayerCareer")
		self.startPending = false
		if self.curtainFade then
			self.curtainFade:Cancel()
		end
		self.curtain.Visible = false
		self.pendingGround = nil
		if not GuiService.ReducedMotionEnabled and not self.launchLocked then
			if not self.menu.Visible and state.venue then
				self.pendingGround = state.venue
				-- Reveal on the actual venue swap. This is only a safety limit
				-- for a stalled build on the first visit to a large stadium.
				self.revealDeadline = os.clock() + 2.4
				self.curtain.BackgroundTransparency = 0
				self.curtain.Visible = true
			else
				self.curtainFade = fade(self.curtain, 0, 0.34, false)
			end
		end
		local selection = GuiService.SelectedObject
		if not self.menu.Visible and selection and selection:IsDescendantOf(self.menu) then
			GuiService.SelectedObject = nil
		end
	end
	local paused = phase == "Paused"
	local fulltime = phase == "Fulltime"
	local halftime = phase == "Halftime"
	local scene = state.scene
	local sceneOwnsScreen = scene ~= nil and scene.kind ~= "Miss" and not paused
	local overlayWasVisible = self.overlay.Visible
	local previousDrill = prior and prior.academy
	local drill = state.academy
	if self.updateTouchActions and (previousDrill and previousDrill.id) ~= (drill and drill.id) then
		local item = drill and (Catalog.ById[drill.id] or Catalog.Free)
		self.touchPage = 1
		if item then
			for _, action in item.controls do
				local page = Inputs.touchPage(action)
				if page then
					self.touchPage = page
					break
				end
			end
		end
		self.updateTouchActions()
	end
	self:refreshAcademyGuide()
	self.overlay.Visible = paused or ((fulltime or halftime) and not sceneOwnsScreen)
	self.hud.Visible = showMatchHud(state, self.overlay.Visible, self.camera.replaying)
	if self.subPanel.Visible and (not paused or not state.substitutions) then
		self:showSubstitutions(false)
	end
	self.matchHud.pauseButton.Visible = not self.overlay.Visible
		and not self.academyView.result.Visible
		and not sceneOwnsScreen
	local home = self.clubs[state.home or self.config.home]
	local away = self.clubs[state.away or self.config.away]
	self.decisions:update(state, home, away, academyDevice())
	if self.menu.Visible then
		self.academyView:updateMenu(state.records, state.matchRecords)
		if self.careerRevision ~= state.careerRevision or state.career then
			self.careerRevision, self.career = state.careerRevision, state.career
		end
		local status, isHost = state.careerStatus or "loading", state.isHost ~= false
		if status ~= self.careerStatus or isHost ~= self.careerHost or self.presentedCareer ~= self.career then
			self.careerStatus, self.careerHost, self.presentedCareer = status, isHost, self.career
			self.manager:update(self.career, isHost, status)
			if self.menuPage == "Career" then
				self:queueMenuNavigation()
			end
		end
		if self.playerCareerRevision ~= state.playerCareerRevision or state.playerCareer then
			self.playerCareerRevision, self.playerCareerSnapshot = state.playerCareerRevision, state.playerCareer
		end
		if
			status ~= self.playerCareerStatus
			or isHost ~= self.playerCareerHost
			or self.presentedPlayerCareer ~= self.playerCareerSnapshot
		then
			self.playerCareerStatus, self.playerCareerHost = status, isHost
			self.presentedPlayerCareer = self.playerCareerSnapshot
			self.playerCareer:update(self.playerCareerSnapshot, isHost, status)
			self.pageEntry.PlayerCareer = self.playerCareer.entry
			if self.menuPage == "PlayerCareer" then
				self:queueMenuNavigation()
			end
		end
		if changed then
			self.startStatus.Text = ""
			self:selectPage(
				if prior and prior.academy
					then (if prior.academy.free then "FreeArena" else "Academy")
					elseif prior and prior.isPlayerCareer then "PlayerCareer"
					elseif prior and prior.careerMatch then "Career"
					else "Match"
			)
		elseif state.message and state.message ~= "" then
			self.startPending = false
			self.startStatus.Text = state.message
		end
		return
	end

	local homeColor = kit(home, state.homeKit or self.config.homeKit)
	local awayColor = kit(away, state.awayKit or self.config.awayKit)
	local score = state.score or { 0, 0 }
	local shootout = state.shootout
	local restart = state.restart
	local shootoutScore = shootout and shootout.score
	self.matchHud:updateScore(state, score, home, away, homeColor, awayColor)
	if self.updateTouchActions then
		local penalty = if shootout
			then "Shootout" .. shootout.side
			elseif (restart and restart.kind == "Penalty") or state.penaltyFlight then "Penalty"
			else nil
		local keeper = (shootout and shootout.side == "A")
			or (restart and restart.kind == "Penalty" and restart.aim and restart.aim.defending == true)
			or (state.penaltyFlight and state.penaltyFlight.defending == true)
			or false
		local defending = phase == "Playing" and state.possession == "A" and not penalty
		if penalty ~= self.touchPenalty or keeper ~= self.touchKeeper or defending ~= self.touchDefence then
			if penalty and penalty ~= self.touchPenalty then
				self.touchPage = Inputs.touchPage("shoot") or 1
				self:refreshAcademyGuide()
			end
			self.touchPenalty, self.touchKeeper, self.touchDefence = penalty, keeper, defending
			self.updateTouchActions()
		end
	end
	local messages = {
		Kickoff = "Coup d’envoi",
		Goal = "But !",
		Halftime = "Mi-temps",
		Restart = "Remise en jeu",
		Shootout = "Tirs au but",
	}
	local banner = state.message and state.message ~= "" and state.message or messages[phase]
	if phase == "Goal" and state.canCelebrate and not state.goalCelebration and banner then
		banner ..= "  ·  " .. ControlGlyphs.label(self.settings, academyDevice(), "celebrate") .. "  Célébrer"
	elseif restart and not state.academy then
		local awarded = if restart.side == "H" then home else away
		local caption = (banner or "Remise en jeu") .. (if state.decision then "  ·  " .. awarded.code else "")
		local device = ControlGlyphs.activeDevice()
		if restart.opening and not restart.ready then
			banner = home.name .. "   /   " .. away.name
		elseif restart.canTake and restart.ready then
			local action = if restart.kind == "Penalty"
				then "shoot"
				elseif restart.kind == "Corner" then "cross"
				else "pass"
			banner = string.format(
				"%s  ·  %s  ·  %d s",
				caption,
				ControlGlyphs.label(self.settings, device, action),
				restart.seconds
			)
		elseif restart.canTake then
			banner = caption .. "  ·  Préparation"
		elseif restart.ready then
			banner = if state.decision then caption else caption .. "  ·  " .. awarded.code
		else
			banner = caption .. "  ·  Ballon hors jeu"
		end
	elseif state.academy then
		banner = nil
	end
	local hasAimPanel = setPieceViewActive(state)
		and (if state.shootout then state.shootout.stage == "Aim" else restart ~= nil)
	local showBanner = not self.overlay.Visible
		and not self.decisions.panel.Visible
		and not hasAimPanel
		and not sceneOwnsScreen
	self.matchHud:showBanner(if showBanner then banner else nil, phase)
	if self.overlay.Visible then
		self.overlayMode.Text = if state.mode == "Training" then "ENTRAÎNEMENT" else self.matchHud.mode
		self.overlayTitle.Text = if halftime
			then state.message or "Mi-temps"
			elseif fulltime then "Fin du match"
			else "Pause"
		self.overlayBreak.Visible = halftime
		self.overlayBreak.Text = if halftime
			then string.format("Reprise dans %d s", state.breakSeconds or 0)
			else ""
		self.overlayPrimary.Visible, self.overlayBack.Visible = not halftime, not halftime
		self.overlayColorHome.BackgroundColor3 = homeColor
		self.overlayColorAway.BackgroundColor3 = awayColor
		self.overlayHome.Text, self.overlayAway.Text = home.name, away.name
		self.overlayScore.Text = string.format("%d – %d", score[1], score[2])
		self.overlayScore.TextSize = if math.max(score[1], score[2]) >= 10 then 32 else 40
		local shootoutCaption = "TIRS AU BUT"
		if fulltime and shootout and shootout.winner then
			local winner = if shootout.winner == "H" then home else away
			shootoutCaption = winner.name .. " remporte la séance"
		end
		self.overlayShootout.Text = if shootoutScore
			then string.format("%s  ·  %d — %d", shootoutCaption, shootoutScore[1], shootoutScore[2])
			else ""
		self.overlayPrimaryCaption.Text = if not fulltime
			then "Reprendre"
			elseif state.careerMatch or state.isPlayerCareer then "Reprendre la carrière"
			else "Rejouer"
		local progress = state.playerCareerResult
		self.playerCareerSummary.Visible = fulltime and progress ~= nil
		if progress then
			local rating = if progress.rating
				then string.format("   ·   Note %.1f/10", progress.rating / 10)
				else ""
			self.playerCareerSummary.Text = string.format("+%d XP%s", progress.xp, rating)
		end
		self.overlayTactics.Visible = paused and not shootout and not state.academy and not state.isPlayerCareer
		self.overlayCamera.Visible = paused
		local substitutions = state.substitutions
		self.overlayChanges.Visible = paused and substitutions ~= nil and state.isHost ~= false
		if self.overlayChanges.Visible then
			local suffix = if substitutions.remaining > 1 then "s" else ""
			self.overlaySubValue.Text = string.format("%d disponible%s", substitutions.remaining, suffix)
		end
		local arrangement = phase
			.. tostring(self.overlayTactics.Visible)
			.. tostring(self.overlayChanges.Visible)
			.. tostring(self.playerCareerSummary.Visible)
		if self.overlayArrangement ~= arrangement then
			self.overlayArrangement = arrangement
			local camera = workspace.CurrentCamera
			if camera then
				self:layoutOverlay(camera.ViewportSize)
			end
			self:queueMatchNavigation()
		end
		if changed or not overlayWasVisible then
			self:animateInterruption(self.overlaySummary)
		end
		self:refreshOverlayControls()
		self:refreshSubstitutions()
		for _, stat in ipairs(statKeys) do
			local numbers = state.stats and state.stats[stat]
			local row = self.statRows[stat]
			for index = 1, 2 do
				local suffix = stat == "possession" and " %" or ""
				row[index].Text = numbers and tostring(numbers[index]) .. suffix or "—"
			end
			local first, second = if numbers then numbers[1] else 0, if numbers then numbers[2] else 0
			local total = math.max(1, first + second)
			row[3].BackgroundColor3, row[4].BackgroundColor3 = homeColor:Lerp(ice, 0.27), awayColor:Lerp(ice, 0.27)
			row[3].Size, row[4].Size = UDim2.fromScale(first / total, 1), UDim2.fromScale(second / total, 1)
		end
	end
	if changed or overlayWasVisible ~= self.overlay.Visible then
		self:queueMatchNavigation()
	end
end

function Interface:updateCoach(camera)
	local state = self.activeState
	local replaying = self.camera.replaying == true
	local matchHud = self.matchHud
	local device = ControlGlyphs.activeDevice()
	local careerHints =
		self.careerMatchHUD:update(state, self.settings, device, replaying or state.penaltyFlight ~= nil)
	matchHud:showLive(replaying, state.academy)
	local scene = state.scene
	if
		setPieceViewActive(state)
		or (scene and scene.kind ~= "Miss")
		or (self.decisions.panel.Visible and state.phase ~= "Playing")
	then
		matchHud.radar.Visible = false
		matchHud.selectedCard.Visible = false
	end
	if scene and scene.kind ~= "Miss" then
		matchHud.ticker.Visible = false
	end
	matchHud.coach.Visible = self.settings.coach
		and state.phase == "Playing"
		and not state.academy
		and not state.penaltyFlight
		and not replaying
		and not careerHints
		and (not state.isPlayerCareer or state.ownerId == state.selected or state.possession == "A")
		and UIS.PreferredInput ~= Enum.PreferredInput.Touch
	matchHud.coachLine.Visible, matchHud.coachArrow.Visible = false, false
	if not matchHud.coach.Visible then
		return
	end
	if state.ownerId ~= state.selected then
		local mode = if state.isPlayerCareer then "careerDefend" else "defend"
		matchHud:showCoach(mode, device, self.settings)
		return
	end
	matchHud:showCoach("attack", device, self.settings)
	local selected = self.camera:getModel(state.selected)
	local foot = selected and selected.PrimaryPart
	if not foot or not self.input then
		return
	end
	local aim = self.input:visualAim()
	if aim.Magnitude < 0.1 then
		aim = foot.CFrame.LookVector
	end
	local start, visible = camera:WorldToViewportPoint(foot.Position - Vector3.yAxis * 0.9)
	local target, targetVisible = camera:WorldToViewportPoint(foot.Position + aim * 4.3 - Vector3.yAxis * 0.8)
	if not visible or not targetVisible then
		return
	end
	local delta = Vector2.new(target.X - start.X, target.Y - start.Y)
	if delta.Magnitude < 7 then
		return
	end
	local rotation = math.deg(math.atan2(delta.Y, delta.X))
	matchHud.coachLine.Size = UDim2.fromOffset(delta.Magnitude, 2)
	matchHud.coachLine.Position = UDim2.fromOffset(start.X + delta.X / 2, start.Y + delta.Y / 2)
	matchHud.coachLine.Rotation, matchHud.coachArrow.Rotation = rotation, rotation
	matchHud.coachArrow.Position = UDim2.fromOffset(target.X, target.Y)
	matchHud.coachLine.Visible, matchHud.coachArrow.Visible = true, true
end

function Interface:layoutMatchSetup(compact)
	if self.matchSetupCompact == compact then
		return
	end
	self.matchSetupCompact = compact
	local box = self.matchSetupPanel
	local width = if compact then MenuGrid.compactWidth else setupSize.X
	local inset, gap = MenuGrid.inset, MenuGrid.gap
	local right, inner = width - inset, width - 2 * inset
	local clubWidth = if compact then inner else 424
	local awayX = if compact then inset else right - clubWidth
	local ruleY = MenuGrid.headerRule
	box.Size = UDim2.fromOffset(width, if compact then 656 else setupSize.Y)
	place(box.Intitule, inset, 0, inner - (if compact then 136 else 184), MenuGrid.titleHeight)
	box.Intitule.TextSize = if compact then 29 else MenuGrid.titleSize
	place(box.Retour, right - (if compact then 120 else 168), 8, if compact then 120 else 168, 40)
	place(box.Accent, inset, ruleY, 24, 2)
	place(box.Filet, inset, ruleY, inner, 1)
	place(box.HomeClub, inset, 88, clubWidth, 112)
	place(box.AwayClub, awayX, if compact then 216 else 88, clubWidth, 112)
	place(box.IconeSwap, width / 2 - 12, 136, 24, 24)
	box.IconeSwap.Visible = not compact
	local settingsY = if compact then 352 else 224
	local selectorWidth = if compact then (inner - gap) / 2 else (clubWidth - gap) / 2
	for _, control in { "Difficulte", "Duree" } do
		local x = if control == "Difficulte" then inset else inset + selectorWidth + gap
		place(box[control .. "Label"], x, settingsY, selectorWidth, 24)
		place(box[control .. "Previous"], x, settingsY + 24, 40, 40)
		place(box[control .. "Next"], x + selectorWidth - 40, settingsY + 24, 40, 40)
		place(box[control .. "Value"], x + 48, settingsY + 24, selectorWidth - 96, 40)
	end
	local formatX, formatY = if compact then inset else awayX, if compact then 436 else settingsY
	place(box.FormatLabel, formatX, formatY, clubWidth, 24)
	place(box.Format, formatX, formatY + 24, clubWidth, 40)
	local footerY = if compact then 528 else 328
	place(box.Pied, inset, footerY, inner, 1)
	place(box.IconePitch, inset, footerY + 32, 24, 24)
	place(
		box.Stade,
		inset + 36,
		footerY + 16,
		math.min(if compact then 200 else 292, inner - (if compact then 318 else 390)),
		56
	)
	local actionWidth = if compact then 264 else 336
	place(self.setupPlay, right - actionWidth, footerY + 16, actionWidth, 56)
end

function Interface:layoutMenu(viewport)
	if viewport.X < 64 or viewport.Y < 64 then
		return
	end
	local portrait = viewport.X < viewport.Y
	local home = self.menuPage == "Match"
	self.menuPortrait = portrait
	local referenceWidth = if portrait then 680 else menuSize.X
	local scale = math.max(0.18, math.min(viewport.X / referenceWidth, viewport.Y / menuSize.Y))
	self.menuScale.Scale = scale
	local width, height = viewport.X / scale, viewport.Y / scale
	local left = MenuGrid.snap(math.max(20, 0.043 * viewport.X) / scale)
	local top = MenuGrid.snap(math.max(54, 0.065 * viewport.Y) / scale)
	local usableWidth = width - 2 * left
	self.menuBase.Size = UDim2.fromOffset(width, height)
	self.menuMasthead.Position = UDim2.fromOffset(left, top)
	self.menuMasthead.Size = UDim2.fromOffset(usableWidth, 64)
	self.menuHeaderRule.Size = UDim2.fromOffset(usableWidth, 1)
	self.menuLocation.Visible = not (portrait and home)
	self.menuLocation.TextSize = if portrait then 13 else 16
	local shallow = not portrait and viewport.Y < 525
	local firstRow =
		MenuGrid.snap(math.max(top + (if shallow then 88 else 112), height * (if portrait then 0.14 else 0.232)))
	local rowHeight = MenuGrid.snap(
		if portrait or shallow
			then math.clamp(32 / scale, 48, if portrait then 56 else 64)
			else math.clamp(height * 0.065, 48, 64)
	)
	local railLeft = if portrait then left else width - left - railWidth
	self.menuRail.Position = UDim2.fromOffset(railLeft, firstRow)
	self.menuRail.Size = UDim2.fromOffset(railWidth, #railItems * rowHeight - MenuGrid.unit)
	self.menuRailHeader.Visible = not shallow
	for index, option in self.railRows do
		option.TextSize = math.clamp(math.ceil((if portrait or shallow then 13 else 12) / scale), 21, 26)
		option.Position = UDim2.fromOffset(0, (index - 1) * rowHeight)
		option.Size = UDim2.fromOffset(railWidth, rowHeight - MenuGrid.unit)
	end
	local x = left
	local y = if portrait
		then firstRow + #railItems * rowHeight + MenuGrid.inset
		else MenuGrid.snap(math.max(top + 96, height * 0.195))
	local contentSpace = if portrait then usableWidth else railLeft - x - 3 * MenuGrid.gap
	local settingsPage = self.menuPage == "Settings" or self.menuPage == "Controls"
	local compactSettings = portrait or viewport.Y < 525 or viewport.X < 980
	local compactCareer = compactSettings and self.menuPage == "PlayerCareer"
	local compactManager = compactSettings and self.menuPage == "Career"
	local setup = self.menuPage == "MatchSetup"
	local compactSetup = portrait and setup
	local compactAcademy = (portrait or shallow)
		and (self.menuPage == "Academy" or self.menuPage == "Stats" or self.menuPage == "FreeArena")
	local compactPage = (compactSettings and settingsPage)
		or compactCareer
		or compactManager
		or compactSetup
		or compactAcademy
	local stackedTeam = portrait and self.menuPage == "Tactics"
	local contentWidth = if stackedTeam
		then TeamManagement.stackedSize.X
		elseif compactPage then MenuGrid.compactWidth
		elseif setup then setupSize.X
		else MenuGrid.pageWidth
	local compactTarget = math.clamp(contentSpace / MenuGrid.compactWidth, 0.16, 1.27)
	local compactHeight = if compactSettings
		then math.clamp(math.floor((height * 0.9 - y) / compactTarget), 459, 730)
		else nil
	local contentHeight = if stackedTeam
		then TeamManagement.stackedSize.Y + 8
		elseif compactSetup then 656
		elseif compactPage then compactHeight + 8
		elseif setup then setupSize.Y
		else MenuGrid.pageHeight
	local contentScale = math.clamp(
		math.min(contentSpace / contentWidth, (height * 0.92 - y) / contentHeight),
		0.16,
		if compactPage then 1.27 elseif setup then 0.90 else 1.03
	)
	local shift = if setup and not portrait
		then math.max(0, MenuGrid.snap((height * 0.94 - y - contentHeight * contentScale) * 0.4))
		else 0
	if not home then
		self.menuContent.Position = UDim2.fromOffset(x, y + shift)
		self.menuContent.Size = UDim2.fromOffset(contentWidth, contentHeight)
		self.menuContentScale.Scale = contentScale
	else
		local featureScale = math.max(
			0.24,
			math.min(
				(if portrait then usableWidth else width * 0.31) / fixtureSize.X,
				(height * 0.87 - y) / fixtureSize.Y,
				if portrait then 1.48 elseif shallow then 1.26 else 1.14
			)
		)
		local offset = if portrait
			then math.max(0, MenuGrid.snap((height * 0.87 - y - fixtureSize.Y * featureScale) * 0.91))
			else math.max(0, MenuGrid.snap((height * 0.94 - y - fixtureSize.Y * featureScale) * 0.4))
		-- Bound the offscreen CanvasGroup to the fixture, including the focus rings.
		self.menuContent.Size = UDim2.fromOffset(fixtureSize.X + 12, fixtureSize.Y + 12)
		self.menuContent.Position = UDim2.fromOffset(x - 6 * featureScale, y + offset - 6 * featureScale)
		self.menuContentScale.Scale = featureScale
		self.menuFeature.Position = UDim2.fromOffset(6, 6)
	end
	self.play.Size = UDim2.fromOffset(218, if shallow then 64 else 52)
	self.configure.Size = UDim2.fromOffset(184, if shallow then 64 else 52)
	self.menuFooter.Position = UDim2.fromOffset(left, height - 64)
	self.menuFooter.Size = UDim2.fromOffset(usableWidth, 40)
	self.menuFooterRule.Size = UDim2.fromOffset(usableWidth, 1)
	self.menuHint.Size = UDim2.fromOffset(usableWidth * (if portrait then 1 else 0.58), 36)
	self.profileStatus.TextSize = if portrait then 16 else 14
	self.menuHint.TextSize = math.clamp(math.ceil(12 / scale), 15, 24)
	for _, status in { self.startStatus, self.profileStatus } do
		local statusWidth = usableWidth * (if portrait then 1 else 0.39)
		status.Position = UDim2.fromOffset(
			usableWidth - statusWidth,
			if status == self.startStatus and not portrait
				then 5
				elseif status == self.startStatus then -43
				else -23
		)
		status.Size = UDim2.fromOffset(statusWidth, if portrait then 22 else status.Size.Y.Offset)
	end
	self.menuScene:layout(portrait, home, compactCareer, y / height)
	if settingsPage then
		self:layoutSettingsPages(compactSettings, compactHeight)
		if self.controlsDirty and (self.menuPage == "Controls" or not self.controlBatch) then
			self:refreshControls()
		end
	elseif setup then
		self:layoutMatchSetup(compactSetup)
	end
	if self.menuPage == "Tactics" then
		self.teamManagement:layout(stackedTeam)
	end
	if self.menuPage == "Career" then
		self.manager:layout(compactManager, compactHeight)
	elseif self.activeTab == "Academy" then
		self.academyView:layout(compactAcademy, compactHeight)
	elseif self.menuPage == "PlayerCareer" then
		self.playerCareer:layout(compactCareer, compactHeight)
		self.pageEntry.PlayerCareer = self.playerCareer.entry
	end
	if self.menu.Visible then
		self:queueMenuNavigation()
	end
end

function Interface:updateFrame(power, dt)
	if self.pendingGround then
		local arena = workspace:FindFirstChild("PleinAxeArena")
		local ground = arena and arena:FindFirstChild("Enceinte")
		if (ground and ground:GetAttribute("Id") == self.pendingGround) or os.clock() > self.revealDeadline then
			self.pendingGround = nil
			self.curtainFade = fade(self.curtain, 0, 0.26, true)
		end
	end
	self.decisions:updateFrame(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local resolution = camera.ViewportSize
	if resolution ~= self.resolution then
		self.resolution = resolution
		self:layoutMenu(resolution)
		self.decisions:resize(resolution)
		self:layoutOverlay(resolution)
		self.matchHud:resize(resolution)
		self.careerMatchHUD:resize(resolution)
		if self.resizeTouch then
			self.resizeTouch(resolution)
		end
		self.academyView:resize(resolution)
	end
	if self.menu.Visible then
		self.menuScene:update(dt)
		if self.menu.Visible then
			self.revealContent = self.revealContent or usesMenuFocus()
			self.pageMotion:update(dt, self.menuScene, self.revealContent)
			if not self.menuContent.Interactable and self.menuContent.GroupTransparency < 0.96 then
				self.menuContent.Interactable = true
				local requested = self.deferredMenuFocus
					and GuiService.SelectedObject == self.tabs[self.deferredMenuFocus]
				self.deferredMenuFocus = nil
				self:queueMenuNavigation(if requested then "content" else nil)
			end
		end
		if self.startPending and os.clock() > self.nextStart + 1 then
			self.startStatus.Text = "Le lancement prend du temps. Réessaie."
			self.startPending = false
		end
		return
	end
	local state = self.activeState
	if not state then
		return
	end
	self.hud.Visible = showMatchHud(state, self.overlay.Visible, self.camera.replaying)
	if not self.hud.Visible then
		return
	end
	self:updateCoach(camera)
	local touch = self.touch ~= nil
		and UIS.PreferredInput == Enum.PreferredInput.Touch
		and not self.overlay.Visible
		and not self.academyView.result.Visible
		and not (state.scene and state.scene.kind ~= "Miss")
	if self.touch then
		self.touch.Visible = touch and (state.phase == "Playing" or not self.decisions.panel.Visible)
	end
	local restart, shootout = state.restart, state.shootout
	local setPieceAiming = (restart and restart.ready and restart.canTake and restart.aim ~= nil)
		or (shootout and shootout.side == "H" and shootout.stage == "Aim" and shootout.age ~= nil)
	self.matchHud:showAim(self.input, camera, power)
	self.matchHud:showPower(power, self.overlay.Visible or setPieceAiming or self.matchHud.aimMark.Visible, touch)
	self.matchHud:updateRadar(self.camera, state.selected)
end

return Interface
