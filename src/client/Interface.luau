local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Shared = ReplicatedStorage.PleinAxe
local Cups = require(Shared.Cups)
local BroadcastTune = require(Shared.Constants).Broadcast
local Catalog = require(Shared.AcademyCatalog)
local ControlStudio = require(script.Parent.ControlStudio)
local AcademyUI = require(script.Parent.AcademyUI)
local LegendArchive = require(script.Parent.LegendArchive)
local TouchPad = require(script.Parent.TouchPad)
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
local MenuRail = require(script.Parent.MenuRail)
local MenuTextOption = require(script.Parent.MenuTextOption)
local TeamManagement = require(script.Parent.TeamManagement)
local Theme = require(script.Parent.Theme)
local Air = require(script.Parent.OnAir)
local UIFeedback = require(script.Parent.UIFeedback)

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
	{ "PRÉPARATION", false },
	{ "Mon équipe", "Tactics", "Shield" },
	{ "Entraînement", "Academy", "Target" },
	{ "Paramètres", "Settings", "Settings" },
}
local destinations = {
	Match = "Joue un match à 11 contre l’IA.",
	Career = "Dirige ton club sur une saison.",
	PlayerCareer = "Crée et fais progresser ton joueur.",
	Tactics = "Compose ton équipe de match rapide avec les joueurs actuels et les légendes.",
	Academy = "Rejoue l’intro ou travaille un geste.",
	Settings = "Règle les commandes, la caméra et le son.",
	MatchSetup = "Choisis les clubs, le stade et la difficulté.",
	Legends = "Choisis qui donne le coup d’envoi avec les dix légendes.",
	FreeArena = "Essaie tes frappes face au gardien.",
	Stats = "Consulte tes résultats et tes médailles.",
}
local pageOrder = {}
for _, item in railItems do
	if item[2] then
		table.insert(pageOrder, item[2])
	end
end
local subpageParent = { MatchSetup = "Match", Legends = "Match", Controls = "Settings", FreeArena = "Academy", Stats = "Academy" }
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
local controlDevices = ControlStudio.devices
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

-- Keep full club and roster names readable, including the exhibition suffix.
local function fitName(text)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize, limit.MaxTextSize, limit.Parent = 1, text.TextSize, text
	text.TextTruncate = Enum.TextTruncate.None
	text.TextScaled = true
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
	return require(Shared.Config).kitColors(club, choice, false)
end

local function emblem(parent, x, y, size)
	local crest = frame(parent, "Embleme", x, y, size, size, menuInk)
	MenuIcons.center(crest, "Pitch", 35, menuSignal)
	return crest
end

local function menuAction(control: TextButton, primary: boolean, onPaper: boolean?)
	control:SetAttribute("MenuButtonPaper", onPaper == true)
	control.BackgroundColor3 = if primary and not onPaper then menuSignal else menuInk
	control.BackgroundTransparency = if primary then 0 elseif onPaper then 0.95 else 0.48
	control.TextColor3 = if primary == not onPaper then menuInk else menuPaper
	control.FontFace = menuLabel
	local corner = control:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0, 6)
	end
	local edge = control:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Color, edge.Transparency =
			if onPaper then menuInk else menuRule, if primary then 1 elseif onPaper then 0.66 else 0.82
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
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
	-- Only the decorative backdrop extends under the cutout. Input stays within DeviceSafeInsets.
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
	self.firstCoach = require(script.Parent.FirstCoach).new(self.hud, self.settings)
	camera.academyGuide = self.academyView.guide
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
			if self.menuPage == "Controls" and not self.controlCapture.Visible then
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
		return self.menu,
			if self.menuPage == "Controls" then self.pageEntry.Controls else self.tabs[self.activeTab]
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

function Interface:cupPreview()
	local kind = self.cupKind
	if not kind then
		return nil
	end
	local active = self.currentCup
	if active and active.home == self.config.home and active.kind == kind then
		return active
	end
	local draw = Cups.new(self.config.home, kind)
	if draw then
		return Cups.view(draw)
	end
	return nil
end
function Interface:changeClub(field, other, step, destination)
	local config = self.config
	local function neighbour(id)
		local team = self.clubs[id]
		if team.national then
			local nations = self.sharedConfig.NationalIds
			return nations[(team.nation - 1 + step) % #nations + 1]
		end
		return self.sharedConfig.cycleTeam(id, step, true, true)
	end
	local index = destination or neighbour(config[field])
	if index == config[other] and not self.cupKind then
		index = neighbour(index)
	end
	if index ~= config[field] then
		self[field .. "Edition"] = nil
	end
	config[field] = index
	if field == "home" and self.cupKind then
		self.cupKind = if self.clubs[index].national then 3 elseif self.clubs[index].exhibitionOnly then 2 elseif self.cupKind == 3 then 1 else self.cupKind
	end
	config.awayKit = self.sharedConfig.awayKit(config.home, config.homeKit, config.away, config.awayKit)
	self:refreshConfig()
	self:saveTeam()
end

function Interface:makeClubCard(parent, side, caption, x, y)
	local slot = frame(parent, side .. "Club", x, y, 480, 112, menuInk, 1)
	local rule = frame(slot, "Repere", 64, 0, 344, 1, menuRule, 0.58)
	rule.Size = UDim2.new(1, -128, 0, 1)
	local swatch = frame(slot, "Maillot", 66, 67, 52, 4, gold)
	round(swatch, 2)
	local mark = MenuIcons.mount(slot, "ClubVES", 64, 7, 56, gold)
	mark.Name = "Blason"
	local code = centered(slot, "Code", "", 55, 15, 74, 40, 18, ice, true)
	local detail = label(slot, "Role", caption, 136, 16, 256, 24, 12, gray, true)
	local name = label(slot, "Nom", "", 136, 40, 256, 32, 23, ice, true)
	name.Size = UDim2.new(1, -200, 0, 32)
	fitName(name)
	local indexField = side == "Home" and "home" or "away"
	local otherField = side == "Home" and "away" or "home"
	local kitField = indexField .. "Kit"
	local edition = button(slot, "Effectif", "", 0, 7, 120, 30, false, function()
		if self.cupKind then return end
		local key = indexField .. "Edition"
		self[key] = self.sharedConfig.nextExhibition(self.config[indexField], self[key], self[otherField .. "Edition"],
			indexField == "home" and self.config.quickSquad ~= nil)
		self:refreshConfig()
		if indexField == "home" then
			self:saveTeam()
		end
	end)
	-- Keep the entire hit area to the left of the 40 px club selector.
	edition.Position = UDim2.new(1, -168, 0, 7)
	edition.TextSize = 13
	fitName(detail)
	-- Reserve the whole lower row for controls, including long league names.
	local kitButton
	kitButton = button(slot, "Tenue", "Tenue 01", 0, 76, 88, 32, false, function()
		self.config[kitField] = cycle(self.config[kitField], 1, 3)
		if indexField == "away" and self.cupKind then
			local preview = self:cupPreview()
			if preview and preview.opponent then
				local old = self.sharedConfig.awayKit(
					self.config.home,
					self.config.homeKit,
					preview.opponent,
					cycle(self.config[kitField], -1, 3)
				)
				for _ = 1, 2 do
					if
						self.sharedConfig.awayKit(
							self.config.home,
							self.config.homeKit,
							preview.opponent,
							self.config[kitField]
						) ~= old
					then
						break
					end
					self.config[kitField] = cycle(self.config[kitField], 1, 3)
				end
			end
		end
		self:refreshConfig()
		self:saveTeam()
	end)
	kitButton.TextSize = 13
	local group = button(slot, "Ligue", "", 94, 76, 60, 32, false, function()
		local src = self.config[indexField]
		local nextGroup = if self.clubs[src].national
			then self.sharedConfig.NationalIds[self.clubs[src].nation % #self.sharedConfig.NationalIds + 1]
			else self.sharedConfig.browseLeague(src, 1, false, true)
		self:changeClub(indexField, otherField, 1, nextGroup)
	end)
	group.TextSize = 13
	local division = button(slot, "Division", "", 160, 76, 186, 32, false, function()
		self:changeClub(
			indexField,
			otherField,
			1,
			self.sharedConfig.browseLeague(self.config[indexField], 0, true)
		)
	end)
	division.TextSize = 13
	division.Size = UDim2.new(1, -238, 0, 32)
	fitName(division)
	-- One-off sides have no second tier to switch to.
	local leagueCaption = centered(slot, "Championnat", "", 160, 76, 186, 32, 13, gray, true)
	leagueCaption.Size = division.Size
	fitName(leagueCaption)
	local nations = button(slot, "Nations", "Nations", 352, 76, 72, 32, false, function()
		local club = self.clubs[self.config[indexField]]
		local destination = self.sharedConfig.NationalIds[club.nation] or self.sharedConfig.NationalIds[1]
		if club.national then
			destination = self.sharedConfig.browseLeague(club.id, 0, false)
		end
		self:changeClub(indexField, otherField, 1, destination)
	end)
	nations.TextSize = 13
	local previous = button(slot, "Precedent", "‹", 0, 20, 40, 48, false, function()
		self:changeClub(indexField, otherField, -1)
	end)
	local following = button(slot, "Suivant", "›", 0, 20, 40, 48, false, function()
		self:changeClub(indexField, otherField, 1)
	end)
	following.AnchorPoint, following.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 20)
	MenuIcons.center(previous, "ChevronLeft", 18, menuPaper)
	MenuIcons.center(following, "ChevronRight", 18, menuPaper)
	return {
		swatch = swatch,
		mark = mark,
		code = code,
		detail = detail,
		name = name,
		kitButton = kitButton,
		edition = edition,
		group = group,
		nations = nations,
		division = division,
		leagueCaption = leagueCaption,
		arrows = { previous, following },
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

function Interface:explainSection()
	local page = self.menuPage or "Match"
	for key, tab in self.tabs do
		local state = tab:GetAttribute("PleinAxeButtonState")
		if state == "focus" or state == "hover" then
			if key ~= self.activeTab then
				page = key
			end
			break
		end
	end
	local copy = destinations[page] or destinations[self.activeTab]
	if not copy or self.sectionHint.Text == copy then
		return
	end
	if self.sectionFade then
		self.sectionFade:Cancel()
	end
	self.sectionHint.Text = copy
	self.sectionHint.TextTransparency = 0
	if not GuiService.ReducedMotionEnabled then
		self.sectionHint.TextTransparency = 0.56
		self.sectionFade = TweenService:Create(self.sectionHint, TweenInfo.new(0.15), { TextTransparency = 0 })
		self.sectionFade:Play()
	end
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
	self.sectionHint = label(masthead, "Destination", destinations.Match, 292, 0, 640, 48, 20, menuPaper, true)
	self.sectionHint.FontFace = menuLabel
	self.sectionHint.TextScaled = true
	local maxSize = Instance.new("UITextSizeConstraint")
	maxSize.MaxTextSize = 21
	self.hintSize = maxSize
	maxSize.Parent = self.sectionHint

	local rail = frame(base, "Navigation", 0, 0, railWidth, 392, ink, 1)
	self.menuRail = rail
	self.tabs = {}
	self.tabStyles = {}
	self.railButtons = {}
	self.railRows = {}
	for index, item in railItems do
		local caption, key, icon = item[1], item[2], item[3]
		if not key then
			local heading = label(rail, "SecondeRubrique", caption, 0, 0, railWidth, 50, 14, menuSignal, true)
			heading.FontFace = menuReadout
			heading.Interactable, heading.Selectable = false, false
			local inset = Instance.new("UIPadding")
			inset.PaddingLeft, inset.Parent = UDim.new(0, railIconInset), heading
			local divider = frame(heading, "Filet", 135, 0, 100, 1, menuRule, 0.48)
			divider.Position = UDim2.new(0, 148, 0.5, 0)
			self.railRows[index] = heading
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
		tab:GetAttributeChangedSignal("PleinAxeButtonState"):Connect(function()
			self:explainSection()
		end)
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
	railHeader.FontFace, railHeader.TextColor3 = menuReadout, menuSignal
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
		local badge = frame(feature, "Blason" .. index, 0, y - 25, 50, 50, menuInk, 1)
		local mark = MenuIcons.center(badge, "ClubVES", 60, menuPaper)
		mark.Name = "Signe"
		local caption =
			label(feature, spec[1] .. "Role", spec[2], 66, y - 26, 350, 16, 13, MenuPalette.muted, true)
		caption.FontFace = menuReadout
		local name = label(feature, spec[1], "", 66, y - 9, 350, 36, 31, menuPaper, true)
		name.FontFace = menuHeadline
		fitName(name)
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
	local legends = readingSurface(content, "Legends", 1116, 580)
	self.browseLegends = button(options, "Legendes", "Légendes", 592, 8, 160, 40, false, function()
		self:selectPage("Legends", "content")
	end)
	menuAction(self.browseLegends, false)
	self.browseLegends.TextColor3 = menuSignal
	self.archive = LegendArchive.new(legends, frame, label, button, function()
		self:selectPage("MatchSetup", self.browseLegends, "back")
	end, function(number)
		if self.profileLoading or os.clock() < self.nextStart then return end
		-- Always start a friendly with all ten available. Club orders, cups
		-- and individual instructions stay independent of this one-off XI.
		self.cupKind, self.homeEdition = nil, "LG"
		if self.awayEdition == "LG" then
			self.awayEdition = nil
		end
		if self.config.home == self.config.away then
			self.config.away = self.sharedConfig.cycleTeam(self.config.home, 1)
			self.awayEdition = nil
		end
		self.teamManagement.legendPlan = nil
		self:refreshConfig()
		self:selectPage("Match", self.play)
		self:start("Match", nil, number)
	end)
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
		if self.cupKind then
			self.cupKind = if self.cupKind == 1 then 2 else nil
			if not self.cupKind and self.config.home == self.config.away then
				self.config.away = self.sharedConfig.cycleTeam(self.config.home, 1)
				self.awayEdition = nil
				self.config.awayKit = self.sharedConfig.awayKit(
					self.config.home,
					self.config.homeKit,
					self.config.away,
					self.config.awayKit
				)
			end
		elseif self.config.overtime then
			local club = self.clubs[self.config.home]
			self.cupKind = if club.national then 3 elseif club.exhibitionOnly then 2 else 1
			self.config.overtime = false
		else
			self.config.overtime = true
		end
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
	self.teamManagement:bindQuickSquad(function(focus)
		self:queueMenuNavigation(focus)
	end, function(ids)
		self.config.quickSquad = ids
		self.homeEdition = if ids then "QS" else nil
		self.cupKind = nil
		self:refreshConfig()
		self:saveTeam()
	end)
	local career = frame(content, "Career", 0, 0, 1116, 580, ink, 1)
	self.manager = ManagerCareerUI.new(career, self.sharedConfig, self.send, function()
		return self.config.home
	end, function(snapshot)
		self.teamManagement.managerRoster = snapshot
		self.teamManagement.rosterHome = nil
		self.teamManagement:refresh()
		self:selectPage("Tactics", "content")
	end, function(focus)
		if self.menuPage == "Career" then
			self:queueMenuNavigation(if usesMenuFocus() then focus else nil)
		end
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
		Legends = legends,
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
		Legends = self.archive.choices[1],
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
		control.BackgroundColor3 = menuSignal
	else
		menuAction(control, false)
		control.BackgroundTransparency = 0.67
		control:SetAttribute("PleinAxeIdleTransparency", 0.67)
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
			"Commandes tactiles",
			"Tactile",
			{
				{ "touchSize", "Taille", { "Petite", "Standard", "Grande" } },
				{ "touchPosition", "Position", { "Basse", "Standard", "Haute", "Rapprochée", "Écartée" } },
				{ "touchOpacity", "Opacité", { "Discrète", "Standard", "Renforcée" } },
			},
		},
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
				{ "assist", "Aide aux passes", { "Faible", "Standard", "Forte" } },
				{ "layout", "Disposition du clavier", { "Auto", "AZERTY", "QWERTY" } },
				{ "pcMode", "Commandes PC", { "Hybride", "Souris", "Clavier" } },
				{ "coach", "Entraîneur visuel", { "Désactivé", "Activé" } },
			},
		},
	}
	self.settingValues, self.settingColumns = {}, {}
	for index, group in ipairs(groups) do
		local column = frame(scroll, group[2], (index - 1) * 362, 0, 334, 396, menuInk, 1)
		MenuIcons.mount(column, if group[2] == "Tactile" then "Target" else group[2], 16, 10, 20, menuSignal)
		if group[2] == "Tactile" then
			self.mobileColumn = column
			local hint = label(
				column,
				"Gestes",
				"Tir ↑  Piqué     ↓  Placé\nSprint ↓  Protéger     ↔  Feinte\nProf. ↑  Appel     Pressing ↑  Gardien\nCentre ↓  Dégagement",
				16,
				271,
				304,
				96,
				14,
				gray
			)
			hint.TextYAlignment = Enum.TextYAlignment.Top
			hint.Size = UDim2.new(1, -32, 0, 96)
			hint.LineHeight = 1.18
		end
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
						if field:sub(1, 5) == "touch" and self.touch then
							self.resolution = nil
						end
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
			table.insert(self.settingValues, { display, values, selectedIndex, segments, heading, y })
		end
	end
end

function Interface:openControlDevice(device, focus)
	if self.input then
		self.input:cancelRebind()
	end
	self.controlDevice = device
	self.pageEntry.Controls = self.lab.tabs[device]
	self.lab:open(device)
	if focus then
		self:queueMenuNavigation(self.pageEntry.Controls)
	end
end

function Interface:buildControls(parent)
	local box = frame(parent, "Panneau", 0, 0, 1116, 596, menuInk, 0)
	round(box, 12)
	self.lab = ControlStudio.new(self, box)
	self.controlStatus = self.lab.message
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
end

function Interface:layoutSettingsPages(compact, compactHeight)
	local mobile = UIS.TouchEnabled
	if
		self.compactSettings == compact
		and self.compactSettingsHeight == compactHeight
		and self.settingsMobile == mobile
	then
		return
	end
	self.compactSettings, self.compactSettingsHeight = compact, compactHeight
	self.settingsMobile = mobile
	self.mobileColumn.Visible = mobile
	local width = if compact then MenuGrid.compactWidth else MenuGrid.pageWidth
	local height = if compact then compactHeight else 536
	local inset, gap = MenuGrid.inset, MenuGrid.gap
	local innerWidth = width - 2 * inset
	local right = width - inset
	local ruleY = MenuGrid.headerRule + (if compact then 56 else 0)

	local settings = self.settingsPanel
	settings.Size = UDim2.fromOffset(width, height)
	local phone = mobile and compact
	place(settings.T, inset, 0, if phone then 246 elseif compact then innerWidth else 552, MenuGrid.titleHeight)
	settings.T.TextSize = if compact then 38 else MenuGrid.titleSize
	place(
		self.settingsButton,
		if compact then inset else right - 288,
		if compact then 64 else 8,
		if compact then innerWidth else 288,
		40
	)
	self.settingsButtonCaption.TextSize = if compact then 19 else 16
	if phone then
		place(self.settingsButton, right - 280, 2, 280, 52)
		self.settingsButtonCaption.TextSize = 17
	end
	local settingsRuleY = if phone then 60 else ruleY
	place(self.settingsRule, inset, settingsRuleY, innerWidth, 1)
	local scroll = self.settingsScroll
	local settingsY = settingsRuleY + (if phone then 6 else gap)
	place(scroll, inset, settingsY, innerWidth, height - settingsY - gap)
	scroll.ScrollBarThickness = if compact or mobile then 5 else 0
	local columnWidth = if compact then innerWidth - 8 else (innerWidth - 2 * gap - (if mobile then 8 else 0)) / 3
	local y = 0
	for index, descriptor in self.settingColumns do
		if descriptor[1] == self.mobileColumn and not mobile then
			continue
		end
		local col = if mobile then index - 1 else index - 2
		local groupHeight = 48 + descriptor[3] * (if descriptor[3] > 5 then 65 else 72)
		if descriptor[1] == self.mobileColumn then
			groupHeight += 108
			descriptor[1].Gestes.TextSize = if compact then 17 else 14
		end
		if descriptor[1] == self.desktopHelp.Parent then
			self.desktopHelp.TextSize = if compact then 17 else 14
			groupHeight += 64
		end
		place(
			descriptor[1],
			if compact then 0 else (col % 3) * (columnWidth + gap),
			if compact then y else math.floor(col / 3) * (448 + gap),
			columnWidth,
			groupHeight
		)
		descriptor[2].TextSize = if compact then 22 else 18
		y += groupHeight + gap
	end
	scroll.CanvasSize =
		UDim2.fromOffset(0, if compact then y - gap elseif mobile then 848 + gap else height - settingsY - gap)
	scroll.CanvasPosition = Vector2.zero
	for _, descriptor in self.settingValues do
		descriptor[1].TextSize = if compact then 21 else 16
		descriptor[5].TextSize = if compact then 18 else 15
		local value, heading, row = descriptor[1], descriptor[5], descriptor[6]
		local choice = value.Parent
		if phone then
			place(heading, 12, row, 211, 60)
			place(choice, 228, row, columnWidth - 236, 60)
		else
			place(heading, 16, row, columnWidth - 32, 24)
			place(choice, 16, row + 24, columnWidth - 32, 40)
		end
		local hit = if phone then 60 else 40
		value.Position = UDim2.fromOffset(hit + 5, if phone then 10 else 0)
		value.Size = UDim2.new(1, -2 * (hit + 5), 0, 32)
		for _, child in choice:GetChildren() do
			if child:IsA("TextButton") then
				child.Size = UDim2.fromOffset(hit, hit)
			end
		end
		for _, segment in descriptor[4] do
			segment.Position = UDim2.new(0.5, segment.Position.X.Offset, 0, if phone then 46 else 34)
		end
	end
end

function Interface:rebindControl(device, id, title)
	if not self.input or self.input.capture then
		return
	end
	self.lab.code = nil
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
		self.lab.code = nil
		if ok then
			self.controlStatus.Text = "Attribution mise à jour   ·   " .. title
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
	if self.matchHud then
		self.matchHud.coachMode = nil
	end
	self:refreshOverlayHints()
	if self.menuPage == "Controls" then
		self.lab:refresh()
		if usesMenuFocus() then
			self:queueMenuNavigation(self.lab.edit)
		end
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
	manager.home, manager.quickPlan = nil, profile.team.quickPlan
	self.config.quickSquad = profile.team.quickSquad
	self.homeEdition = if profile.team.quickActive and self.config.quickSquad then "QS" else nil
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
	team.quickActive = self.homeEdition == "QS"
	team.quickPlan = self.teamManagement.quickPlan
	team.plans = {}
	for club, plan in self.teamManagement.plans do
		team.plans[tostring(club)] = plan
	end
	local editor = self.teamManagement
	if editor.managerRoster and editor.home ~= team.home then
		team.plans[tostring(editor.home)] = { lineup = team.lineup, instructions = team.instructions }
		local quick = editor.plans[team.home]
		team.lineup, team.instructions = quick.lineup, quick.instructions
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
	local cup = self:cupPreview()
	local draw = cup and (if cup.finished then Cups.view(Cups.new(cup.home, cup.kind)) else cup)
	local away = if draw then draw.opponent else self.config.away
	local awayKit = if draw
		then self.sharedConfig.awayKit(self.config.home, self.config.homeKit, away, self.config.awayKit)
		else self.config.awayKit
	for index, spec in ipairs({
		{ self.homeCard, self.config.home, self.config.homeKit },
		{ self.awayCard, away, awayKit },
	}) do
		local card = spec[1]
		local club = self.clubs[spec[2]]
		card.name.Text = club.name
		local fixed = index == 2 and draw ~= nil
		local edition = if index == 1 then self.homeEdition else self.awayEdition
		if self.cupKind then
			edition = nil
		end
		card.edition.Visible = not self.cupKind
		card.edition.Text = self.sharedConfig.editionName(club.id, edition) .. "  ›"
		card.detail.Size = UDim2.new(1, if self.cupKind then -184 else -308, 0, 24)
		card.detail.Text = if fixed then club.groupName .. "   ·   Niveau " .. club.reputation
			else (if club.national then "Sélection" else club.country) .. "  ·  " .. club.reputation
		card.group.Text = "Pays  ›"
		local league = self.sharedConfig.Leagues[club.league]
		card.division.Visible = not fixed and not club.national and not club.exhibitionOnly and league ~= nil
		card.division.Text = if league then league.name .. "  ›" else ""
		card.leagueCaption.Visible = not fixed and club.exhibitionOnly == true
		card.leagueCaption.Text = club.leagueName or ""
		card.nations.Position = if club.national then UDim2.fromOffset(160, 76) else UDim2.new(1, -72, 0, 76)
		card.nations.Text = if club.national then "Clubs" else "Nations"
		card.nations.Visible = not fixed
		card.group.Visible = not fixed
		for _, arrow in card.arrows do
			arrow.Visible = not fixed
		end
		card.code.Text = club.code
		local primary = kit(club, spec[3])
		card.swatch.BackgroundColor3 = primary
		local signature = club.code .. tostring(spec[3])
		if card.signature ~= signature then
			card.signature = signature
			MenuIcons.club(card.mark, club)
			card.code.Visible = not card.mark.Visible
		end
		local fixture = self.fixtureBadges[index]
		if fixture.signature ~= signature then
			fixture.signature = signature
			fixture.badge.BackgroundColor3 = primary
			MenuIcons.club(fixture.mark, club)
		end
		fixture.name.Text = if edition == "QS" then "Mon équipe" else club.name .. (if edition == "B" then " B" elseif edition == "LG" then " · Légendes" elseif edition then " · " .. edition else "")
		card.kitButton.Text = ({ "Domicile", "Extérieur", "Alternative" })[spec[3]]
	end
	self.difficulty.Text = difficultyNames[self.config.difficulty]
	self.duration.Text = tostring(self.config.duration) .. " min"
	self.format.Text = if cup
		then cup.name .. "   ·   " .. cup.stage .. "   ›"
		elseif self.config.overtime then "Match à élimination directe   ›"
		else "Match simple   ·   Choisir une coupe   ›"
	local shirt, trim = kit(self.clubs[self.config.home], self.config.homeKit)
	self.menuScene.player:setKit(shirt, trim, self.config.home, self.config.homeKit)
	self.matchFacts[1].Text = difficultyNames[self.config.difficulty]
	self.matchFacts[2].Text = string.format("%d min", self.config.duration)
	self.matchFacts[3].Text = if cup then cup.stage elseif self.config.overtime then "Coupe" else "Match simple"
	local selected = self.venues[self.venueChoice]
	self.venueButton.Text = (
		if selected
			then selected.name
			elseif draw and draw.stage == "Finale" then self.venues[4].name
			else self.clubs[self.config.home].stadium
	) .. "   ›"
	self.setupPlay.Libelle.Text = if cup and cup.finished
		then "Rejouer la coupe"
		elseif cup then "Jouer le tour"
		else "Lancer le match"
	self.play.Libelle.Text = self.setupPlay.Libelle.Text
	self.teamManagement.exhibition = if not self.cupKind then self.homeEdition else nil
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
		end, railOnRight, self.menuDock)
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
		if self.menuPage == "Tactics" and self.teamManagement:closeQuickSquad() then return true end
		if self.menuPage == "PlayerCareer" and self.playerCareer.studio.open then
			self.playerCareer.studio:stop(false)
			return true
		end
		if self.menuPage == "Legends" then
			self:selectPage("MatchSetup", self.browseLegends, "back")
			return true
		end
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
	elseif
		(self.menuDock and key == Enum.KeyCode.DPadUp)
		or (
			not self.menuDock
			and (key == Enum.KeyCode.DPadRight or (not self.menuPortrait and key == Enum.KeyCode.DPadLeft))
		)
	then
		self:openRailContent(current, true)
	elseif input.UserInputType == Enum.UserInputType.Keyboard then
		if keyboardDirections[key] and not processed then
			current = current
				or (if self.menuPage == "Controls" then self.pageEntry.Controls else self.tabs[self.activeTab])
			local towardContent = if self.menuDock
				then key == Enum.KeyCode.Up
				else key == Enum.KeyCode.Right or (not self.menuPortrait and key == Enum.KeyCode.Left)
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
	local archiveChange = self.menuPage == "Legends" or page == "Legends"
	if changed and self.menuPage == "Legends" then
		self.archive:clear()
	elseif changed and page == "Legends" then
		self.archive:select(self.archive.current)
		self.pageEntry.Legends = self.archive.choices[self.archive.current]
	end
	local current = GuiService.SelectedObject
	local hadMenuFocus = current and current:IsDescendantOf(self.menu)
	if changed and hadMenuFocus and current:IsDescendantOf(self.pages[self.menuPage]) then
		GuiService.SelectedObject = nil
	end
	if changed then
		self.deferredMenuFocus = nil
		self.lab.diagram:release()
	end
	if page ~= "Career" and self.manager and self.manager.confirm then
		self.manager.confirm = nil
		self.manager:render()
	end
	if page ~= "Tactics" then
		self.teamManagement:closeQuickSquad(true)
	end
	if page ~= "Tactics" and self.teamManagement.managerRoster then
		self.teamManagement.managerRoster = nil
		self.teamManagement.rosterHome = nil
		self.teamManagement:refresh()
	end
	self.menuPage = page
	if changed and page == "Controls" then
		local device = ControlGlyphs.activeDevice()
		self:openControlDevice(
			if device == "gamepad"
				then ControlGlyphs.family(self.settings)
				elseif device == "touch" then "touch"
				else "keyboard"
		)
	end
	local tabKey = subpageParent[page] or page
	self.activeTab = tabKey
	self:explainSection()
	for key, style in self.tabStyles do
		style(key == tabKey)
	end
	local reducedMotion = GuiService.ReducedMotionEnabled
	local title = self.menuScene:show(page, reducedMotion)
	if changed then
		self.revealContent = false
	end
	self.revealContent = self.revealContent or usesMenuFocus() or focus == "content" or typeof(focus) == "Instance"
	self.pageMotion:present(self.pages[page], title, archiveChange or reducedMotion or not self.resolution, cue == "back")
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

function Interface:start(mode, drill, openingLegend)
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
	config.quickPlan, config.quickSquad, config.plans = nil, nil, nil
	if not mode or mode == "Match" then
		config.cupKind = self.cupKind
		if not self.cupKind then
			config.homeEdition = self.homeEdition
			config.awayEdition = self.awayEdition
			if config.homeEdition == "QS" then
				config.quickSquad = self.config.quickSquad
			end
			if config.homeEdition == "LG" or config.homeEdition == "QS" then
				local plan = self.teamManagement:plan()
				config.formation, config.lineup, config.instructions = plan.formation, plan.lineup, plan.instructions
				config.openingLegend = openingLegend
			end
		end
	end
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
	local practice = frame(box, "ProgressionIntro", 393, 24, 507, 489, Air.time, 0.08)
	round(practice, 8)
	practice.Visible = false
	self.introReport = practice
	self.introScale = Instance.new("UIScale")
	self.introScale.Parent = practice
	MenuIcons.mount(practice, "Target", 27, 29, 25, mint)
	self.introStep = label(practice, "Etape", "", 67, 21, 400, 40, 17, mint, true)
	self.introTitle = label(practice, "Consigne", "", 27, 103, 450, 54, 33, ice, true)
	self.introTitle.FontFace = sportsFont
	self.introTip = label(practice, "Conseil", "", 27, 162, 450, 87, 22, ice, false)
	self.introTip.TextWrapped = true
	self.introKey = label(practice, "Commande", "", 27, 260, 450, 50, 24, mint, true)
	self.introKey.TextScaled = true
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize, cap.Parent = 25, self.introKey
	self.introNote = label(practice, "Reprise", "", 27, 341, 450, 112, 18, gray, false)
	self.introNote.TextWrapped = true
	self.reportScale = Instance.new("UIScale")
	self.reportScale.Parent = report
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
	fitName(self.overlayHome)
	fitName(self.overlayAway)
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
		fitName(nameLabel)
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
		formation = self.teamManagement:plan().formation,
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
	local portrait = viewport.X < viewport.Y * 1.03
	local short = UIS.TouchEnabled and not portrait and viewport.Y < 525
	local compact = portrait or short
	self.reportScale.Scale = if short then 0.75 else 1
	local actions, report = self.overlayActions, self.overlayReport
	local width, height = overlayWidth, overlayHeight
	if short then
		width, height = 944, 396
		actions.Position = UDim2.fromOffset(23, 18)
		report.Position = UDim2.fromOffset(547, 14)
	elseif compact then
		width, height = 539, 796
		actions.Position = UDim2.fromOffset(23, 18)
		report.Position = UDim2.fromOffset(16, 291)
	else
		actions.Position = UDim2.fromOffset(30, 24)
		report.Position = UDim2.fromOffset(393, 24)
	end
	self.introReport.Position = report.Position
	self.introScale.Scale = self.reportScale.Scale
	self.overlaySummary.Size = UDim2.fromOffset(width, height)
	local safe = if UIS.TouchEnabled then GuiService:GetGuiInset().Y else 0
	if self.overlayMotion then
		self.overlayMotion:Cancel()
	end
	self.overlayCenter = UDim2.new(0.5, 0, 0.5, safe * 0.5)
	self.overlaySummary.Position = self.overlayCenter
	self.subPanel.Position = self.overlayCenter
	local available = viewport.Y - (if safe > 0 then safe + 12 else 38)
	self.overlayScale.Scale = math.max(0.23, math.min((viewport.X - 24) / width, available / height, 1.14))
	self.subScale.Scale =
		math.max(0.23, math.min((viewport.X - 24) / substitutionWidth, available / substitutionHeight, 1.13))
	local actionWidth = if compact then 239 else 326
	local y = if short then 183 else 157
	local column = 0
	place(self.overlayPrimary, 0, 94, actionWidth, if short then 78 else 49)
	self.playerCareerSummary.Position = UDim2.fromOffset(0, if short then 190 else 166)
	for _, control in { self.overlayTactics, self.overlayCamera, self.overlayChanges } do
		if control.Visible then
			place(control, column * 253, y, actionWidth, if short then 76 else 54)
			control.Libelle.Position = UDim2.fromOffset(43, if short then 10 else 0)
			control.Valeur.Position = UDim2.fromOffset(43, if short then 41 else 29)
			if compact then
				column = 1 - column
			end
			if column == 0 then
				y += if short then 87 else 61
			end
		end
	end
	if compact then
		place(self.overlayBack, 253, 94, actionWidth, if short then 78 else 49)
	else
		local backY = if self.playerCareerSummary.Visible then 221 else y + 7
		place(self.overlayBack, 0, backY, actionWidth, 49)
	end
	self.overlayHint.Position = UDim2.fromOffset(1, if short then 349 elseif compact then 252 else 449)
	self.overlayHint.Size = UDim2.fromOffset(if compact then 492 else 326, 22)
end

function Interface:animateInterruption(box)
	if self.overlayMotion then
		self.overlayMotion:Cancel()
	end
	local at = self.overlayCenter or UDim2.fromScale(0.5, 0.5)
	self.overlaySummary.Position = at
	self.subPanel.Position = at
	if not GuiService.ReducedMotionEnabled then
		box.Position = at + UDim2.fromOffset(0, 10)
		self.overlayMotion =
			TweenService:Create(box, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = at,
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
	self.touch = TouchPad:bind(self.hud, input, self.settings)
	self.camera.lessonButtons = TouchPad.buttons
end

function Interface:refreshAcademyGuide()
	local state = self.activeState
	if state then
		local showingResult = self.academyView.result.Visible
		self.academyView:updateMatch(state.academy, state.phase, academyDevice(), state.restart)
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
		and state.phase ~= "Preparing"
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
	self.menu.Visible = phase == "Menu"
	if menuHandoff then
		if self.menu.Visible then
			self.currentCup = state.cup
			if self.cupKind then
				self:refreshConfig()
			end
		end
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
	self:refreshAcademyGuide()
	if not (state.academy and state.academy.intro and phase == "Playing") then
		self.firstCoach:hide()
	end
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
					then (if prior.academy.mandatory
						then "Match"
						elseif prior.academy.free then "FreeArena"
						else "Academy")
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
		local introActive = state.academy and state.academy.intro
		self.introReport.Visible = introActive == true
		self.overlayReport.Visible = not introActive
		if introActive then
			local d = state.academy
			self.introStep.Text = string.format("ÉTAPE %02d / %02d", d.lessonIndex, d.target)
			self.introTitle.Text, self.introTip.Text, self.introKey.Text = self.firstCoach.instruction(
				d,
				self.settings,
				ControlGlyphs.activeDevice(),
				(state.possession or state.lastSide) == "A"
			)
			self.introNote.Text = if d.mandatory
				then "Termine cette première partie pour accéder au menu. Si tu rates un geste, tu peux le réessayer ici."
				else "Tu peux retourner à l’entraînement ou reprendre cette action."
		end
		self.overlayMode.Text = if introActive
			then "PREMIÈRE PARTIE"
			elseif state.academy or state.mode == "Training" then "ENTRAÎNEMENT"
			else self.matchHud.mode
		self.overlayTitle.Text = if halftime
			then state.message or "Mi-temps"
			elseif fulltime then "Fin du match"
			else "Pause"
		self.overlayBreak.Visible = halftime
		self.overlayBreak.Text = if halftime
			then string.format("Reprise dans %d s", state.breakSeconds or 0)
			else ""
		self.overlayPrimary.Visible, self.overlayBack.Visible =
			not halftime, not halftime and not (state.academy and state.academy.mandatory)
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
			elseif state.cupOutcome then (if state.cupOutcome.finished
				then "Rejouer la coupe"
				else "Jouer le tour suivant")
			elseif state.careerMatch or state.isPlayerCareer then "Reprendre la carrière"
			else "Rejouer"
		local progress = state.playerCareerResult
		self.playerCareerSummary.Visible = fulltime and (progress ~= nil or state.cupOutcome ~= nil)
		if state.cupOutcome then
			self.playerCareerSummary.Text = state.cupOutcome.stage
				.. (
					if state.cupOutcome.finished
						then ""
						else "    ·    " .. self.clubs[state.cupOutcome.opponent].code
				)
		elseif progress then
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
	place(box.Intitule, inset, 0, inner - (if compact then 264 else 360), MenuGrid.titleHeight)
	box.Intitule.Text = if compact then "Match rapide" else "Configuration du match"
	place(self.browseLegends, right - (if compact then 256 else 344), 8, if compact then 124 else 160, 40)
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
	local full = GuiService:GetInsetArea(Enum.ScreenInsets.None)
	local bleed = full.Min - self.gui.AbsolutePosition
	self.menuScene.canvas.Position = UDim2.fromOffset(bleed.X, bleed.Y)
	self.menuScene.canvas.Size = UDim2.fromOffset(full.Width, full.Height)
	local portrait = viewport.X < viewport.Y
	local home = self.menuPage == "Match"
	self.menuPortrait = portrait
	local dock = UIS.TouchEnabled and (portrait or viewport.Y < 650 or viewport.X < 1020)
	self.menuDock = dock
	local referenceWidth = if portrait then 680 else menuSize.X
	local scale = math.max(0.18, math.min(viewport.X / referenceWidth, viewport.Y / menuSize.Y))
	self.menuScale.Scale = scale
	local width, height = viewport.X / scale, viewport.Y / scale
	local left = MenuGrid.snap(math.max(20, 0.043 * viewport.X) / scale)
	local top = MenuGrid.snap(
		math.max(if UIS.TouchEnabled then GuiService:GetGuiInset().Y + 3 else 54, 0.065 * viewport.Y) / scale
	)
	local usableWidth = width - 2 * left
	self.menuBase.Size = UDim2.fromOffset(width, height)
	self.menuMasthead.Position = UDim2.fromOffset(left, top)
	self.menuMasthead.Size = UDim2.fromOffset(usableWidth, 64)
	self.menuHeaderRule.Size = UDim2.fromOffset(usableWidth, 1)
	self.menuLocation.Visible = not portrait and not dock
	self.sectionHint.Visible = not dock
	self.sectionHint.Position = UDim2.fromOffset(if portrait then 241 else 284, 0)
	self.sectionHint.Size = UDim2.fromOffset(usableWidth - (if portrait then 242 else 552), 48)
	self.menuLocation.TextSize = if portrait then 13 else 16
	self.hintSize.MaxTextSize = if portrait then 21 elseif viewport.Y < 525 then 25 else 21
	local shallow = not portrait and viewport.Y < 525
	local firstRow =
		MenuGrid.snap(math.max(top + (if shallow then 88 else 112), height * (if portrait then 0.14 else 0.232)))
	local rowHeight = MenuGrid.snap(
		if portrait or shallow
			then math.clamp(32 / scale, 48, if portrait then 56 else 64)
			else math.clamp(height * 0.065, 48, 64)
	)
	local railLeft = if portrait then left else width - left - railWidth
	self.menuRailHeader.Visible = not dock and not shallow
	local floorY = MenuRail.layout(
		self,
		dock,
		scale,
		usableWidth,
		if dock then left else railLeft,
		height,
		firstRow,
		rowHeight,
		railWidth,
		math.clamp(math.ceil((if portrait or shallow then 13 else 12) / scale), 21, 26)
	)
	local x = left
	local y = if dock
		then top + (if home and not shallow then 74 else 0)
		elseif portrait then firstRow + #railItems * rowHeight + MenuGrid.inset
		else MenuGrid.snap(math.max(top + 96, height * 0.195))
	local contentSpace = if portrait or dock then usableWidth else railLeft - x - 3 * MenuGrid.gap
	local settingsPage = self.menuPage == "Settings" or self.menuPage == "Controls"
	local compactSettings = portrait or viewport.Y < 525 or viewport.X < 980
	local wideTouch = dock and not portrait and self.menuPage == "PlayerCareer"
	local compactCareer = compactSettings and not wideTouch and self.menuPage == "PlayerCareer"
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
	local stackedLegends = portrait and self.menuPage == "Legends"
	local phoneLegends = dock and not portrait and self.menuPage == "Legends"
	local contentWidth = if stackedTeam
		then TeamManagement.stackedSize.X
		elseif phoneLegends then 910
		elseif stackedLegends then MenuGrid.compactWidth
		elseif compactPage then MenuGrid.compactWidth
		elseif setup then setupSize.X
		else MenuGrid.pageWidth
	local compactTarget = math.clamp(contentSpace / MenuGrid.compactWidth, 0.16, 1.27)
	local phoneSettings = UIS.TouchEnabled and self.menuPage == "Settings" and compactSettings
	local compactHeight = if compactSettings
		then math.clamp(
			math.floor(((if dock then floorY else height * 0.9) - y) / compactTarget),
			if phoneSettings then 339 else 459,
			if compactCareer and dock then 962 else 730
		)
		else nil
	local contentHeight = if stackedTeam
		then TeamManagement.stackedSize.Y + 8
		elseif phoneLegends then 356
		elseif stackedLegends then 740
		elseif wideTouch then math.clamp(math.floor((floorY - y) * contentWidth / contentSpace), 328, 580)
		elseif compactSetup then 656
		elseif compactPage then compactHeight + 8
		elseif setup then setupSize.Y
		else MenuGrid.pageHeight
	local contentScale = math.clamp(
		math.min(contentSpace / contentWidth, (floorY - y) / contentHeight),
		0.16,
		if phoneSettings or phoneLegends then 1.68 elseif compactPage then 1.27 elseif setup then 0.90 else 1.03
	)
	local shift = if setup
			and not portrait
			and not dock
		then math.max(0, MenuGrid.snap((height * 0.94 - y - contentHeight * contentScale) * 0.4))
		else 0
	local studio = self.menuPage == "Controls"
	self.menuRail.Visible = not studio
	self.menuMasthead.Visible = not studio and (not dock or (home and not shallow))
	self.menuHint.Visible = not dock
	self.menuFooterRule.Visible = not dock
	self.menuFooter.Visible = not studio
	if studio then
		local cw, ch = self.lab:layout(portrait)
		local room = height - top - 12
		local factor = math.min((width - 36) / cw, room / ch, 1.30)
		self.menuContent.Position = UDim2.fromOffset((width - cw * factor) / 2, top + (room - ch * factor) / 2)
		self.menuContent.Size = UDim2.fromOffset(cw, ch)
		self.menuContentScale.Scale = factor
	elseif not home then
		self.menuContent.Position = UDim2.fromOffset(if phoneLegends then (width - contentWidth*contentScale)/2 else x, y + shift)
		self.menuContent.Size = UDim2.fromOffset(contentWidth, contentHeight)
		self.menuContentScale.Scale = contentScale
	else
		local featureScale = math.max(
			0.24,
			math.min(
				(if portrait then usableWidth elseif dock then usableWidth * 0.51 else width * 0.31)
					/ fixtureSize.X,
				((if dock then floorY else height * 0.87) - y) / (if dock then 384 else fixtureSize.Y),
				if dock then 1.55 elseif portrait then 1.48 elseif shallow then 1.26 else 1.14
			)
		)
		local offset = if dock
			then math.max(0, (floorY - y - 384 * featureScale) * (if portrait then 0.96 else 0.4))
			elseif portrait then math.max(
				0,
				MenuGrid.snap((height * 0.87 - y - fixtureSize.Y * featureScale) * 0.91)
			)
			else math.max(0, MenuGrid.snap((height * 0.94 - y - fixtureSize.Y * featureScale) * 0.4))
		-- Bound the offscreen CanvasGroup to the fixture, including the focus rings.
		self.menuContent.Size = UDim2.fromOffset(fixtureSize.X + 12, (if dock then 384 else fixtureSize.Y) + 12)
		self.menuContent.Position = UDim2.fromOffset(x - 6 * featureScale, y + offset - 6 * featureScale)
		self.menuContentScale.Scale = featureScale
		self.menuFeature.Position = UDim2.fromOffset(6, 6)
	end
	local actionH = if dock then 76 elseif shallow then 60 else 44
	place(self.play, 0, 300, if dock then 218 else 202, actionH)
	place(self.configure, if dock then 232 else 214, 300, if dock then 184 else 158, actionH)
	for _, b in { self.play, self.configure } do
		b.Libelle.TextSize = if dock then 20 else 17
	end
	self.menuFooter.Position = UDim2.fromOffset(left, if dock then top - 8 else height - 64)
	self.menuFooter.Size = UDim2.fromOffset(usableWidth, 40)
	self.menuFooterRule.Size = UDim2.fromOffset(usableWidth, 1)
	self.menuHint.Size = UDim2.fromOffset(usableWidth * (if portrait then 1 else 0.58), 36)
	self.profileStatus.TextSize = if portrait then 16 else 14
	self.startStatus.TextSize = 15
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
		status.Size = UDim2.fromOffset(statusWidth, if portrait or status == self.profileStatus then 22 else 36)
	end
	if dock then
		-- Status lives in the safe strip above the page, never over the dock or actions.
		for i, status in { self.profileStatus, self.startStatus } do
			status.Position = UDim2.fromOffset(0, -i * math.ceil(15 / scale))
			status.Size = UDim2.fromOffset(usableWidth, math.ceil(15 / scale))
			status.TextSize = math.ceil(10 / scale)
		end
	end
	local bottom = if dock and not portrait then (floorY * scale - bleed.Y) / math.max(1, full.Height) else nil
	-- Frame the player between the masthead and the fixture on upright screens.
	local opening
	if home and portrait then
		local edge = ((top + 64) * scale - bleed.Y) / full.Height
		local title = (self.menuContent.Position.Y.Offset * scale - bleed.Y) / full.Height
		opening = Vector2.new(edge, title)
	end
	self.menuScene:layout(portrait, home, compactCareer, y / height, bottom, opening)
	if settingsPage and not studio then
		self:layoutSettingsPages(compactSettings, compactHeight)
	elseif setup then
		self:layoutMatchSetup(compactSetup)
	elseif self.menuPage == "Legends" then
		self.archive:layout(stackedLegends, phoneLegends)
		self.pageEntry.Legends = if phoneLegends then self.archive.next else self.archive.choices[self.archive.current]
	end
	if self.menuPage == "Tactics" then
		self.teamManagement:layout(stackedTeam)
	end
	if self.menuPage == "Career" then
		self.manager:layout(compactManager, compactHeight)
	elseif self.activeTab == "Academy" then
		self.academyView:layout(compactAcademy, compactHeight)
	elseif self.menuPage == "PlayerCareer" then
		self.playerCareer:layout(compactCareer, if wideTouch then contentHeight else compactHeight, wideTouch)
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
	local resolution = self.gui.AbsoluteSize
	if resolution.X < 64 or resolution.Y < 64 then
		return
	end
	local safeTop = GuiService:GetGuiInset().Y
	if resolution ~= self.resolution or self.safeTop ~= safeTop or self.touchCapable ~= UIS.TouchEnabled then
		self.safeTop, self.touchCapable = safeTop, UIS.TouchEnabled
		self.resolution = resolution
		self:layoutMenu(resolution)
		self.decisions:resize(resolution)
		self:layoutOverlay(resolution)
		self.matchHud:resize(resolution)
		self.careerMatchHUD:resize(resolution)
		if self.touch then
			TouchPad:layout(resolution)
			self.careerMatchHUD.padHeight = math.ceil(TouchPad.metrics.height + TouchPad.metrics.bottom + 9)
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
		if self.startPending and not self.launchLocked and os.clock() > self.nextStart + 1 then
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
		self.firstCoach:hide()
		TouchPad:update(state, false)
		return
	end
	self:updateCoach(camera)
	self.firstCoach:update(state, camera, ControlGlyphs.activeDevice(), power, self.camera)
	if state.academy and state.academy.intro then
		self.matchHud.radar.Visible, self.matchHud.selectedCard.Visible = false, false
	end
	local touch = self.touch ~= nil
		and UIS.PreferredInput == Enum.PreferredInput.Touch
		and not self.overlay.Visible
		and not self.academyView.result.Visible
		and not (state.scene and state.scene.kind ~= "Miss")
	if self.touch then
		TouchPad:update(
			state,
			touch and state.isHost ~= false and (state.phase == "Playing" or not self.decisions.panel.Visible)
		)
	end
	local restart, shootout = state.restart, state.shootout
	local setPieceAiming = (restart and restart.ready and restart.canTake and restart.aim ~= nil)
		or (shootout and shootout.side == "H" and shootout.stage == "Aim" and shootout.age ~= nil)
	self.matchHud:showAim(
		if state.academy and state.academy.intro and state.academy.lesson ~= "freedom" then nil else self.input,
		camera,
		power
	)
	self.matchHud:showPower(
		power,
		self.overlay.Visible or setPieceAiming or self.matchHud.aimMark.Visible,
		touch,
		TouchPad.metrics
	)
	self.matchHud:updateRadar(self.camera, state.selected)
end

return Interface
