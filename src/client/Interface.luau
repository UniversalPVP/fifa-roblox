local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Shared = ReplicatedStorage.PleinAxe
local Catalog = require(Shared.AcademyCatalog)
local Inputs = require(Shared.Controls)
local AcademyUI = require(script.Parent.AcademyUI)
local ControlGlyphs = require(script.Parent.ControlGlyphs)
local ControlHelp = require(script.Parent.ControlHelp)
local DecisionPresentation = require(script.Parent.DecisionPresentation)
local ManagerCareerUI = require(script.Parent.ManagerCareerUI)
local PlayerCareerUI = require(script.Parent.PlayerCareerUI)
local MenuNavigation = require(script.Parent.MenuNavigation)
local MenuScene = require(script.Parent.MenuScene)
local MenuTextOption = require(script.Parent.MenuTextOption)
local TeamManagement = require(script.Parent.TeamManagement)
local Theme = require(script.Parent.Theme)

local Interface = {}
Interface.__index = Interface

local ink, panel, raised = Theme.ink, Theme.panel, Theme.raised
local ice, gray, gold, mint, line = Theme.ice, Theme.gray, Theme.gold, Theme.mint, Theme.line
local white = Color3.new(1, 1, 1)
local sportsFont = Font.new(Font.fromEnum(Enum.Font.Oswald).Family, Enum.FontWeight.Bold)

local menuSize = Vector2.new(1440, 810)
local menuInk = Color3.fromRGB(9, 15, 17)
local menuPanel = Color3.fromRGB(17, 24, 25)
local menuRaised = Color3.fromRGB(30, 37, 37)
local menuDivider = Color3.fromRGB(82, 91, 87)
local railItems = {
	{ "MATCH RAPIDE", "Match" },
	{ "CARRIÈRE MANAGER", "Career" },
	{ "CARRIÈRE JOUEUR", "PlayerCareer" },
	{ "MULTIJOUEUR" },
	{ "MON ÉQUIPE", "Tactics" },
	{ "ENTRAÎNEMENT", "Academy" },
	{ "PARAMÈTRES", "Settings" },
}
local pageOrder = {}
for _, item in railItems do
	if item[2] then
		table.insert(pageOrder, item[2])
	end
end
local railX, railWidth = 92, 250
local subpageParent = { MatchSetup = "Match", Controls = "Settings", FreeArena = "Academy", Stats = "Academy" }
local keyboardDirections = {
	[Enum.KeyCode.Up] = "NextSelectionUp",
	[Enum.KeyCode.Down] = "NextSelectionDown",
	[Enum.KeyCode.Left] = "NextSelectionLeft",
	[Enum.KeyCode.Right] = "NextSelectionRight",
}
local tacticNames = { "Équilibrée", "Offensive", "Défensive" }
local tacticKeys = { "Balanced", "Attack", "Defend" }
local cameraNames = { "Télévision", "Tactique", "Tribune" }
local difficultyNames = { "Initiation", "Club", "Élite" }
local durations = { 1, 2, 4, 6 }
local controlDevices = { "keyboard", "mouse", "gamepad" }
local deviceNames = { keyboard = "Clavier", mouse = "Souris", gamepad = "Manette" }
local statKeys = { "shots", "passes", "possession", "interceptions", "fouls", "saves" }
local statNames = { "Tirs", "Passes", "Possession", "Interceptions", "Fautes", "Arrêts" }
local overlayWidth, overlayHeight = 652, 606
local playerRowStep = 45
local clubSymbols = {
	VES = { { 9, 15, 24, 4, -26 }, { 16, 20, 26, 4, -26 }, { 23, 24, 22, 4, -26 } },
	ONY = { { 16, 11, 22, 22, 45 }, { 10, 19, 13, 3, -45 }, { 31, 23, 13, 3, -45 } },
	BOR = { { 10, 15, 18, 4, -18 }, { 26, 14, 17, 4, 15 }, { 13, 22, 15, 4, -18 }, { 26, 21, 14, 4, 15 } },
	SOL = { { 16, 12, 22, 22, 0, true }, { 24, 6, 6, 10, 0 }, { 35, 13, 9, 4, -45 }, { 11, 13, 9, 4, 45 } },
}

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
	obj.Font = Enum.Font.GothamBold
	obj.BackgroundColor3 = primary and gold or raised
	obj.AutoButtonColor = true
	obj.BorderSizePixel = 0
	place(obj, x, y, w, h)
	round(obj, 7)
	if not primary then
		border(obj, line, 0.6)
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

local function fade(shade, transparency, seconds)
	shade.BackgroundTransparency = transparency
	shade.Visible = true
	local tween = TweenService:Create(shade, TweenInfo.new(seconds, Enum.EasingStyle.Quad), {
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

local function polishButton(control, resting, highlight, radius)
	control.AutoButtonColor = false
	local edge = control:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Enabled = false
	end
	control:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, radius or 0)
	local hovered, focused, pressed, selected = false, false, false, false
	local transition
	local function paint()
		local color = if pressed
			then highlight:Lerp(ink, 0.14)
			elseif hovered or focused or selected then highlight
			else resting
		if transition then
			transition:Cancel()
		end
		if GuiService.ReducedMotionEnabled then
			control.BackgroundColor3 = color
		else
			transition = TweenService:Create(control, TweenInfo.new(0.13), { BackgroundColor3 = color })
			transition:Play()
		end
	end
	control.MouseEnter:Connect(function()
		hovered = true
		paint()
	end)
	control.MouseLeave:Connect(function()
		hovered, pressed = false, false
		paint()
	end)
	control.SelectionGained:Connect(function()
		focused = true
		paint()
	end)
	control.SelectionLost:Connect(function()
		focused, pressed = false, false
		paint()
	end)
	control.MouseButton1Down:Connect(function()
		pressed = true
		paint()
	end)
	control.MouseButton1Up:Connect(function()
		pressed = false
		paint()
	end)
	return function(active)
		selected = active
		paint()
	end
end

local function cycle(index, step, count)
	return (index + step - 1) % count + 1
end

local function kit(club, choice)
	return (choice == 2 and club.awayColor) or club.color, (choice == 2 and club.awayAccent) or club.accent
end

local function emblem(parent, x, y, size)
	local crest = frame(parent, "Embleme", x, y, size, size, menuInk, 1)
	local track = frame(crest, "Terrain", 0, size * 0.2, size, size * 0.61, menuInk, 1)
	border(track, mint).Thickness = 1.5
	frame(track, "Axe", size * 0.49, 0, 1, size * 0.61, mint)
	local circle = frame(track, "Rond", size * 0.245, size * 0.2, size * 0.17, size * 0.17, ink, 1)
	circle.Position = UDim2.fromScale(0.42, 0.36)
	round(circle, 20)
	border(circle, mint)
	return crest
end

local function refineMenuSurfaces(page)
	for _, item in page:GetDescendants() do
		if item:IsA("GuiObject") then
			local color = item.BackgroundColor3
			if color == panel or color == raised or color == ink then
				item.BackgroundColor3 = if color == raised
					then menuRaised
					elseif color == panel then menuPanel
					else menuInk
				if item:IsA("Frame") and item.Size.X.Offset > 675 and item.Size.Y.Offset > 300 then
					item.BackgroundTransparency = math.max(0.27, item.BackgroundTransparency)
				elseif item:IsA("GuiButton") and item.BackgroundTransparency < 0.35 then
					item.BackgroundTransparency = 0.23
				end
				local corner = item:FindFirstChildOfClass("UICorner")
				if corner and item.BackgroundTransparency < 0.9 then
					corner.CornerRadius = UDim.new(0, 6)
				end
			end
			if item:IsA("TextLabel") and item.TextSize >= 31 then
				item.FontFace = sportsFont
			end
		elseif item:IsA("UIStroke") and item.Color == line then
			item.Color, item.Transparency = menuDivider, math.max(item.Transparency, 0.74)
		end
	end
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
	button(parent, name .. "Previous", "‹", x, y + 22, arrowWidth, 40, false, function()
		callback(-1)
	end)
	button(parent, name .. "Next", "›", x + w - arrowWidth, y + 22, arrowWidth, 40, false, function()
		callback(1)
	end)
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

local function setupPlane(parent, name, width, height)
	local plane = frame(parent, name, 0, 0, width, height, Color3.fromRGB(16, 49, 48), 0.07)
	round(plane, 8)
	border(plane, line, 0.35)
	local turf = frame(plane, "Turf", 9, 8, width - 18, height - 16, ice, 1)
	border(turf, Color3.fromRGB(104, 151, 141), 0.32)
	return plane, turf
end

local function percent(value)
	return math.clamp(value or 0, 0, 1)
end

local function inputIsGamepad()
	return MenuNavigation.isGamepad()
end

local function academyDevice()
	local preferred = UIS.PreferredInput
	return if preferred == Enum.PreferredInput.Gamepad or inputIsGamepad()
		then "gamepad"
		elseif preferred == Enum.PreferredInput.Touch then "touch"
		else "keyboard"
end

function Interface.new(parent, config, send, camera, settings, matchOptions, savePreferences)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PleinAxe"
	gui.DisplayOrder = 20
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent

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
		dots = {},
		statRows = {},
		phaseSince = os.clock(),
		nextStart = 0,
		nextSubRequest = 0,
	}, Interface)

	self:buildHud()
	self.decisions = DecisionPresentation.new(self.hud, send)
	self:buildMenu()
	self:buildOverlay()
	self.academyView:buildMatch(self.hud, self.gui, send)
	self.curtain = fullFrame(self.gui, "Fondu", ink, 1)
	self.curtain.ZIndex = 30
	self.curtain.Interactable = false
	self.curtain.Visible = false
	self:selectPage("Match")
	self:refreshConfig()
	self:setProfileStatus("loading")
	UIS.LastInputTypeChanged:Connect(function(inputType)
		self:refreshMenuHint()
		self:refreshAcademyGuide()
		self.decisions:setDevice(academyDevice())
		if self.menu.Visible then
			local selected = GuiService.SelectedObject
			if MenuNavigation.isGamepad(inputType) and not MenuNavigation.canFocus(selected) then
				self:queueMenuNavigation("rail")
			elseif
				selected
				and selected:IsDescendantOf(self.menu)
				and (inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch)
			then
				GuiService.SelectedObject = nil
			end
		elseif inputIsGamepad() and not GuiService.SelectedObject then
			if self.subPanel.Visible then
				GuiService.SelectedObject = self.subReturn
			elseif self.overlay.Visible then
				GuiService.SelectedObject = self.overlayPrimary
			end
		end
	end)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		self:refreshAcademyGuide()
		self.decisions:setDevice(academyDevice())
	end)
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
		self.menuScene:show(self.menuPage, GuiService.ReducedMotionEnabled)
		if GuiService.ReducedMotionEnabled then
			self:stopMenuTransition()
		end
	end)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		local selected = GuiService.SelectedObject
		if selected and (selected:IsDescendantOf(self.menu) or selected:IsDescendantOf(self.overlay)) then
			MenuNavigation.reveal(selected)
		end
	end)
	UIS.InputBegan:Connect(function(control, processed)
		if UIS:GetFocusedTextBox() then
			return
		end
		local key = control.KeyCode
		if self.subPanel.Visible then
			if key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.Backspace then
				self:showSubstitutions(false)
			elseif not processed and control.UserInputType == Enum.UserInputType.Keyboard then
				self:keyboardOverlay(key, self.subPanel, self.subReturn)
			end
			return
		end
		if self.overlay.Visible and not processed and control.UserInputType == Enum.UserInputType.Keyboard then
			self:keyboardOverlay(key, self.overlaySummary, self.overlayPrimary)
			return
		end
		local rebinding = self.input and (self.input.capture or self.input.captureInput == control)
		if self.menu.Visible and not rebinding then
			self:menuInput(control, processed)
		end
	end)
	return self
end

function Interface:keyboardOverlay(key, page, fallback)
	local active = GuiService.SelectedObject
	if not MenuNavigation.canFocus(active) or not active:IsDescendantOf(page) then
		active = fallback
	end
	if not MenuNavigation.canFocus(active) then
		return
	end
	local direction = keyboardDirections[key]
	if direction then
		GuiService.SelectedObject = active[direction] or active
	elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
		MenuNavigation.activate(active)
	end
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
	local slot = frame(parent, side .. "Club", x, y, 482, 112, raised)
	round(slot, 11)
	border(slot, line, 0.6)
	local swatch = frame(slot, "Maillot", 68, 28, 54, 54, gold)
	round(swatch, 9)
	local mark = frame(swatch, "Blason", 0, 0, 54, 38, ink, 1)
	local code = centered(swatch, "Code", "", 0, 35, 54, 17, 11, ice, true)
	local detail = label(slot, "Role", caption, 139, 14, 228, 22, 12, gray, true)
	local name = label(slot, "Nom", "", 139, 36, 272, 31, 23, ice, true)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local indexField = side == "Home" and "home" or "away"
	local otherField = side == "Home" and "away" or "home"
	local kitField = indexField .. "Kit"
	local kitButton
	kitButton = button(slot, "Tenue", "Tenue 01", 139, 73, 104, 29, false, function()
		self.config[kitField] = cycle(self.config[kitField], 1, 2)
		self:refreshConfig()
		self:saveTeam()
	end)
	kitButton.TextSize = 13
	button(slot, "Precedent", "‹", 14, 34, 41, 46, false, function()
		self:changeClub(indexField, otherField, -1)
	end)
	button(slot, "Suivant", "›", 427, 34, 41, 46, false, function()
		self:changeClub(indexField, otherField, 1)
	end)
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

function Interface:buildMenu()
	local shade = fullFrame(self.gui, "Menu", menuInk, 1)
	self.menuScene = MenuScene.new(shade)
	self.menu = shade
	local base = frame(shade, "Ecran", 0, 0, menuSize.X, menuSize.Y, ink, 1)
	base.ZIndex = 2
	self.menuBase = base
	self.menuScale = Instance.new("UIScale")
	self.menuScale.Parent = base

	self.menuEmblem = emblem(base, railX, 72, 32)
	self.menuWordmark = label(base, "Marque", "PLEIN AXE", railX + 50, 59, 244, 61, 43, ice, true)
	self.menuWordmark.FontFace = sportsFont
	self.tabs = {}
	self.tabStyles = {}
	self.railButtons = {}
	self.railRows = {}
	for index, item in railItems do
		local caption, key = item[1], item[2]
		if not key then
			local unavailable =
				label(base, "Indisponible" .. index, caption, railX, 0, railWidth, 51, 28, gray, true)
			unavailable.FontFace = sportsFont
			unavailable.TextTransparency = 0.36
			unavailable.Interactable = false
			local status = label(unavailable, "État", "À venir", 180, 0, 65, 18, 13, gray, false)
			status.AnchorPoint = Vector2.new(0, 0.5)
			status.Position = UDim2.new(0, 178, 0.5, 1)
			status.TextTransparency = 0.2
			self.railRows[index] = unavailable
			continue
		end
		local tab = button(base, key, caption, railX, 101 + (index - 1) * 55, railWidth, 51, false, function()
			if self.menuPage == key and self.settings.uiCue then
				self.settings.uiCue("confirm", self.tabs[key])
			end
			self:selectPage(key)
		end)
		tab.TextSize = 31
		tab.FontFace = sportsFont
		tab.TextXAlignment = Enum.TextXAlignment.Left
		self.tabs[key] = tab
		table.insert(self.railButtons, tab)
		self.railRows[index] = tab
		local style = MenuTextOption.attach(tab, self.settings.uiCue)
		tab.Libelle.ZIndex = 3
		local marker = frame(tab, "OngletActif", -17, 0, 3, 28, mint)
		marker.AnchorPoint = Vector2.new(0, 0.5)
		marker.Position = UDim2.new(0, -17, 0.5, 0)
		marker.Interactable, marker.ZIndex = false, 3
		local activeShade = frame(tab, "FondActif", -17, 0, 260, 41, Color3.fromRGB(105, 179, 147), 0.80)
		activeShade.AnchorPoint = Vector2.new(0, 0.5)
		activeShade.Position = UDim2.new(0, -17, 0.5, 0)
		activeShade.ZIndex = 1
		activeShade.Interactable = false
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0.78),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = activeShade
		self.tabStyles[key] = function(active)
			marker.Visible = active
			activeShade.Visible = active
			style(active)
		end
	end
	local footer = frame(base, "Pied", railX, 748, 1206, 41, menuInk, 1)
	self.menuFooter = footer
	self.menuHint = label(footer, "NavigationClavier", "", 0, 0, 710, 41, 15, ice, true)
	self.startStatus = label(footer, "Etat", "", 656, 0, 550, 41, 19, ice, true, Enum.TextXAlignment.Right)
	self.startStatus.TextTruncate = Enum.TextTruncate.AtEnd
	self.profileStatus = label(footer, "Profil", "", 656, -23, 550, 31, 16, gray, true, Enum.TextXAlignment.Right)
	self.profileStatus.TextTruncate = Enum.TextTruncate.AtEnd

	local content = frame(base, "Contenu", 394, 119, 1116, 580, menuInk, 1)
	self.menuContent = content
	local contentScale = Instance.new("UIScale")
	contentScale.Scale = 0.90
	contentScale.Parent = content
	self.menuContentScale = contentScale
	local match = frame(content, "Match", 0, 0, 1116, 580, ink, 1)
	local feature = frame(match, "AvantMatch", 42, 114, 480, 252, menuInk, 1)
	self.menuFeature = feature
	self.menuFeatureScale = Instance.new("UIScale")
	self.menuFeatureScale.Parent = feature
	frame(feature, "Accent", 0, 11, 21, 2, mint)
	label(feature, "Lieu", "STADE DU MÉRIDIEN", 30, 0, 348, 25, 13, mint, true)
	self.fixtureHomeColor = frame(feature, "CouleurLocale", 0, 50, 4, 33, gold)
	self.fixtureAwayColor = frame(feature, "CouleurVisiteur", 0, 99, 4, 29, gold)
	self.fixtureHome = label(feature, "ClubDomicile", "", 15, 38, 424, 53, 47, ice, true)
	self.fixtureHome.FontFace = sportsFont
	self.fixtureHome.TextTruncate = Enum.TextTruncate.AtEnd
	self.fixtureAway = label(feature, "ClubVisiteur", "", 15, 93, 424, 44, 37, gray, true)
	self.fixtureAway.FontFace = sportsFont
	self.fixtureAway.TextTruncate = Enum.TextTruncate.AtEnd
	frame(feature, "Filet", 0, 143, 326, 1, menuDivider, 0.57)
	self.matchFacts = label(feature, "ReglagesActifs", "", 0, 151, 420, 26, 17, ice)
	self.play = button(feature, "Jouer", "LANCER LE MATCH   ›", 0, 198, 187, 43, true, function()
		self:start()
	end)
	self.play.TextSize = 15
	self.play.BackgroundColor3 = ice
	polishButton(self.play, ice, mint, 7)
	self.configure = button(feature, "Configurer", "Configurer   ›", 208, 198, 140, 43, false, function()
		self:selectPage("MatchSetup", "content")
	end)
	self.configure.TextSize = 16
	MenuTextOption.attach(self.configure, self.settings.uiCue)

	local setup = frame(content, "MatchSetup", 0, 0, 1116, 580, ink, 1)
	local options = frame(setup, "Configuration", 14, 9, 1087, 548, panel, 0.02)
	round(options, 15)
	border(options, line, 0.42)
	label(options, "Intitule", "Configurer le match", 31, 25, 745, 63, 39, ice, true)
	frame(options, "Filet", 31, 108, 1025, 1, line, 0.42)
	button(options, "Retour", "‹  Retour", 894, 36, 162, 46, false, function()
		self:selectPage("Match", self.configure, "back")
	end)
	self.homeCard = self:makeClubCard(options, "Home", "VOTRE CLUB", 31, 137)
	self.awayCard = self:makeClubCard(options, "Away", "ADVERSAIRE IA", 574, 137)
	centered(options, "Versus", "–", 514, 137, 59, 112, 31, gold, true)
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
	label(options, "FormatLabel", "FORMAT", 574, 299, 482, 18, 12, gray, true)
	self.format = button(options, "Format", "", 574, 321, 482, 40, false, function()
		self.config.overtime = not self.config.overtime
		self:refreshConfig()
		self:saveTeam()
	end)
	self.format.TextSize = 16
	frame(options, "Pied", 31, 441, 1025, 1, line, 0.42)
	label(options, "Stade", "Stade du Méridien", 31, 468, 536, 51, 19, gray, true)
	self.setupPlay = button(options, "Jouer", "Lancer le match", 722, 461, 334, 57, true, function()
		self:start()
	end)
	self.setupPlay.TextSize = 21
	polishButton(self.setupPlay, gold, Color3.fromRGB(255, 237, 165))

	local tactics = frame(content, "Tactics", 0, 0, 1116, 503, ink, 1)
	self.teamManagement = TeamManagement.new(tactics, self.sharedConfig, self.config, function()
		self:queueMenuNavigation()
		self:saveTeam()
	end)
	local career = frame(content, "Career", 0, 0, 1116, 580, ink, 1)
	self.manager = ManagerCareerUI.new(career, self.sharedConfig, self.send, function()
		return self.config.home
	end)
	local playerCareer = frame(content, "PlayerCareer", 0, 0, 1116, 580, ink, 1)
	self.playerCareer = PlayerCareerUI.new(playerCareer, self.sharedConfig, self.send, function()
		return self.config.home
	end, function(entry)
		self.pageEntry.PlayerCareer = entry
		if self.menuPage == "PlayerCareer" then
			self:queueMenuNavigation(if inputIsGamepad() then "content" else nil)
		end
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
		button(academy, spec[1], spec[2] .. "  ›", spec[3], 13, 173, 36, false, function()
			self:selectPage(spec[1], "content")
		end)
	end
	for _, subpage in { freeArena, stats } do
		button(subpage, "RetourAcademie", "‹  Entraînement", 926, 11, 183, 39, false, function()
			self:selectPage("Academy", "content", "back")
		end)
	end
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
	for page, layer in self.pages do
		if page ~= "Match" then
			refineMenuSurfaces(layer)
		end
	end
	options.BackgroundTransparency = 0.48
	for _, box in { options, settingsPanel.Panneau, controls.Panneau } do
		local outline = box:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Enabled = false
		end
	end
	self.pageEntry = {
		Match = self.play,
		MatchSetup = self.setupPlay,
		Career = self.manager.entry,
		PlayerCareer = self.playerCareer.entry,
		Academy = academy.Disciplines.Categorie1,
		FreeArena = freeArena.Espace.Entrer,
		Tactics = self.teamManagement.cards[1].gui,
		Settings = settingsPanel.Panneau.Modifier,
		Controls = controls.Panneau.keyboard,
	}
	self.pageShade = fullFrame(content, "FonduOnglet", menuInk, 1)
	self.pageShade.Interactable = false
	self.pageShade.ZIndex = 5
	self.pageShade.Visible = false
end

function Interface:buildSettings(parent)
	local box = frame(parent, "Panneau", 0, 5, 1116, 518, panel, 0.04)
	round(box, 12)
	border(box, line, 0.4)
	local title = label(box, "T", "PARAMÈTRES", 32, 13, 499, 52, 39, ice, true)
	title.FontFace = sportsFont
	label(box, "Son", "MIXAGE AUDIO", 34, 72, 370, 23, 14, mint, true)
	label(box, "Jeu", "CAMÉRA ET JEU", 34, 185, 370, 23, 14, mint, true)
	frame(box, "FiletAudio", 34, 176, 1047, 1, line, 0.35)
	self.settingValues = {}
	local levels = { "Muet", "Réduit", "Standard" }
	local descriptions = {
		{ "music", "MUSIQUE", levels },
		{ "sound", "EFFETS SONORES", levels },
		{ "ambience", "AMBIANCE DU STADE", levels },
		{ "commentary", "COMMENTAIRES", levels },
		{ "view", "ANGLE DE CAMÉRA", cameraNames },
		{ "zoom", "RECUL DE CAMÉRA", { "Proche", "Standard", "Éloigné" } },
		{ "height", "HAUTEUR DE CAMÉRA", { "Basse", "Standard", "Haute" } },
		{ "assist", "ASSISTANCE", { "Faible", "Standard", "Forte" } },
		{ "layout", "CLAVIER", { "Auto", "AZERTY", "QWERTY" } },
		{ "quality", "DÉTAILS DU STADE", { "Réduits", "Complets" } },
		{ "mouseAim", "VISÉE À LA SOURIS", { "Désactivée", "Activée" } },
		{ "coach", "ENTRAÎNEUR VISUEL", { "Désactivé", "Activé" } },
		{ "replay", "RALENTI DES BUTS", { "Désactivé", "Activé" } },
	}
	for index, entry in ipairs(descriptions) do
		local audio = index <= 4
		local y = if audio then 99 else 209 + math.floor((index - 5) / 3) * 78
		local x = if audio then 35 + (index - 1) * 264 else 35 + (index - 5) % 3 * 354
		local width = if audio then 250 else 339
		local field, caption, values = entry[1], entry[2], entry[3]
		local function selectedIndex()
			local current = self.settings[field]
			if type(current) == "boolean" then
				return current and 2 or 1
			elseif type(current) == "string" then
				return table.find(values, current) or 1
			end
			return current or 1
		end
		frame(box, field .. "Fond", x, y + 22, width, 40, menuRaised, 0.58)
		local display = choose(box, field, caption, x, y, width, function(delta)
			local nextIndex = cycle(selectedIndex(), delta, #values)
			local currentType = type(self.settings[field])
			if currentType == "boolean" then
				self.settings[field] = nextIndex == 2
			elseif currentType == "string" then
				self.settings[field] = values[nextIndex]
			else
				self.settings[field] = nextIndex
			end
			self:refreshSettings()
			if self.settings.uiCue then
				self.settings.uiCue("confirm")
			end
			self.savePreferences({ settings = self.settings })
		end)
		self.settingValues[index] = { display, values, selectedIndex }
	end
	local controls = button(box, "Modifier", "Configurer les commandes  ›", 35, 451, 338, 43, false, function()
		self:selectPage("Controls", "content")
	end)
	polishButton(controls, menuRaised, menuRaised:Lerp(mint, 0.24), 6)
end

function Interface:openControlDevice(device, focus)
	if self.input then
		self.input:cancelRebind()
	end
	if self.controlDevice ~= device then
		self.controlDevice = device
		self.controlRows.CanvasPosition = Vector2.zero
		self.controlStatus.Text = "Sélectionne un geste pour afficher son aide et modifier la touche."
		self:refreshControls()
	end
	if focus then
		self:queueMenuNavigation(self.controlTabs[device][1])
	end
end

function Interface:buildControls(parent)
	local box = frame(parent, "Panneau", 0, 5, 1116, 525, panel, 0.05)
	round(box, 12)
	local title = label(box, "T", "COMMANDES", 32, 13, 420, 53, 38, ice, true)
	title.FontFace = sportsFont
	button(box, "Tutoriel", "S’entraîner  ›", 753, 25, 181, 35, false, function()
		self:selectPage("Academy", "content")
	end)
	button(box, "Retour", "Retour", 970, 25, 114, 35, false, function()
		self:selectPage("Settings", "content", "back")
	end)
	self.controlDevice = "keyboard"
	self.controlTabs = {}
	for i, device in controlDevices do
		local tab = button(box, device, deviceNames[device], 32 + (i - 1) * 109, 72, 101, 34, false, function()
			self:openControlDevice(device, inputIsGamepad())
		end)
		local activeMark = frame(tab, "OngletActif", 11, 30, 79, 2, mint)
		activeMark.Interactable = false
		self.controlTabs[device] =
			{ tab, polishButton(tab, menuRaised, menuRaised:Lerp(mint, 0.24), 6), activeMark }
	end
	self.controlFamily = button(box, "Symboles", "", 615, 72, 190, 34, false, function()
		self.settings.glyphFamily = if self.settings.glyphFamily == "PlayStation" then "Xbox" else "PlayStation"
		self:refreshControls()
		self:refreshMenuHint()
		self.savePreferences({ settings = self.settings })
	end)
	button(box, "Reset", "Rétablir", 891, 72, 193, 34, false, function()
		if self.input then
			self.input:cancelRebind()
		end
		Inputs.reset(self.settings, self.controlDevice)
		self.controlStatus.Text = "Les commandes par défaut ont été rétablies."
		self:refreshControls()
		self.savePreferences({ settings = self.settings })
	end)
	frame(box, "Filet", 32, 119, 1052, 1, menuDivider, 0.48)

	local rows = Instance.new("ScrollingFrame")
	rows.Name = "Actions"
	rows.Position, rows.Size = UDim2.fromOffset(32, 132), UDim2.fromOffset(1052, 305)
	rows.BackgroundTransparency, rows.BorderSizePixel, rows.ScrollBarThickness = 1, 0, 5
	rows.ScrollBarImageColor3, rows.ScrollingDirection = mint, Enum.ScrollingDirection.Y
	rows.Parent = box
	self.controlRows = rows
	self.controlStatus = label(
		box,
		"Message",
		"Sélectionne un geste pour afficher son aide et modifier la touche.",
		32,
		450,
		1047,
		57,
		14,
		gray
	)
	self.controlStatus.TextWrapped = true

	local capture = fullFrame(box, "Saisie", menuInk, 0.20)
	capture.ZIndex, capture.Visible, capture.Active = 14, false, true
	self.controlCapture = capture
	local prompt = frame(capture, "Dialogue", 274, 174, 570, 168, menuPanel)
	prompt.ZIndex = 15
	round(prompt, 8)
	border(prompt, mint, 0.65)
	self.controlPrompt = label(prompt, "Consigne", "", 31, 19, 510, 74, 16, ice, true)
	self.controlPrompt.ZIndex, self.controlPrompt.TextWrapped = 15, true
	local cancel = button(prompt, "Annuler", "Annuler", 31, 112, 137, 34, false, function()
		self.input:cancelRebind()
	end)
	cancel.ZIndex, cancel.Selectable = 15, false
	self.controlCancel = cancel
	self:refreshControls()
end

function Interface:refreshControls()
	local rows = self.controlRows
	local selected = GuiService.SelectedObject
	local actionId = selected and selected:IsDescendantOf(rows) and selected.Parent.Name or self.controlCursor
	local scroll = rows.CanvasPosition
	rows:ClearAllChildren()
	self.controlCursor = nil
	self.coachMode = nil
	local device = self.controlDevice
	local available = {}
	for _, row in Inputs.actions(device) do
		available[row.id] = true
	end
	for name, control in self.controlTabs do
		local active = name == device
		control[1].TextColor3 = if active then ice else gray
		control[2](active)
		control[3].Visible = active
	end
	self.controlFamily.Visible = device == "gamepad"
	self.controlFamily.Text = self.settings.glyphFamily == "PlayStation" and "Symboles PlayStation"
		or "Symboles Xbox"

	local y = 0
	for _, group in ControlHelp do
		local index = 0
		for _, action in group[2] do
			local id, title, help, alias = table.unpack(action)
			if not available[id] then
				continue
			end
			if index == 0 then
				label(rows, "Categorie", string.upper(group[1]), 1, y, 1000, 28, 13, mint, true)
				y += 31
			end
			local x = (index % 2) * 525
			local cell = frame(rows, alias or id, x, y + math.floor(index / 2) * 45, 505, 41, menuPanel, 0.07)
			round(cell, 5)
			local caption = label(cell, "Action", title, 13, 0, 313, 41, 15, ice, true)
			caption.TextTruncate = Enum.TextTruncate.AtEnd
			local binding = button(
				cell,
				"Raccourci",
				Inputs.label(self.settings, device, id),
				335,
				4,
				159,
				33,
				false,
				function()
					if not self.input or self.input.capture then
						return
					end
					self.controlCursor = alias or id
					self.controlCapture.Visible = true
					self.controlCancel.Visible = device ~= "mouse"
					GuiService.SelectedObject = nil
					self.controlPrompt.Text = title
						.. "\n"
						.. (
							if device == "keyboard"
								then "Appuie sur une touche. Suppr efface la commande. Échap annule."
								elseif
									device == "mouse"
								then "Clique pour choisir un bouton. Suppr efface la commande. Échap annule."
								else "Appuie sur un bouton ou incline le stick. Maintiens B / Rond pour annuler."
						)
					self.input:beginRebind(device, id, function(ok, reason)
						if not ok and self.input.capture then
							self.controlPrompt.Text = reason or "Commande indisponible."
							return
						end
						self.controlCapture.Visible = false
						if ok then
							self.controlStatus.Text = title
								.. "   ·   "
								.. Inputs.label(self.settings, device, id)
							self.savePreferences({ settings = self.settings })
						else
							self.controlStatus.Text = reason or "Modification annulée."
						end
						self:refreshControls()
						self:refreshAcademyGuide()
					end)
				end
			)
			binding.TextTransparency = 1
			local icons = fullFrame(binding, "Touches", menuInk, 1)
			icons.Interactable = false
			ControlGlyphs.show(icons, self.settings, device, id)
			polishButton(binding, menuRaised, menuRaised:Lerp(mint, 0.28), 5)
			binding.SelectionGained:Connect(function()
				self.controlStatus.Text = help
			end)
			cell.MouseEnter:Connect(function()
				self.controlStatus.Text = help
			end)
			index += 1
		end
		if index > 0 then
			y += math.ceil(index / 2) * 45 + 7
		end
	end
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
	for _, descriptor in self.settingValues do
		descriptor[1].Text = descriptor[2][descriptor[3]()]
	end
	self.camera.view = self.settings.view
	self.camera.zoom = ({ 0.88, 1, 1.17 })[self.settings.zoom]
	self.camera.height = ({ -12, 0, 15 })[self.settings.height] or 0
	self.camera.replayEnabled = self.settings.replay
	local arena = self.camera.arena
	local detail = arena and arena:FindFirstChild("Spectators")
	if detail then
		for _, part in ipairs(detail:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = self.settings.quality == 1 and 1 or 0
			end
		end
		self.settingArena = detail
	end
end

function Interface:refreshConfig()
	for _, spec in ipairs({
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
			card.mark:ClearAllChildren()
			local symbols = clubSymbols[club.code] or { { 12, 13, 30, 17, 0 } }
			for index, symbol in ipairs(symbols) do
				local tile = frame(card.mark, "Trait" .. index, symbol[1], symbol[2], symbol[3], symbol[4], accent)
				tile.Rotation = symbol[5]
				round(tile, symbol[6] and 14 or 1)
			end
			card.code.TextColor3 = primary.R + primary.G + primary.B > 1.65 and ink or ice
		end
		card.kitButton.Text = string.format("Tenue %02d", spec[3])
	end
	self.difficulty.Text = difficultyNames[self.config.difficulty]
	self.duration.Text = tostring(self.config.duration) .. " min"
	self.format.Text = if self.config.overtime
		then "Coupe  ·  Prolongation et tirs au but"
		else "Match simple  ·  Match nul possible"
	self.fixtureHome.Text = self.clubs[self.config.home].name
	self.fixtureAway.Text = "–  " .. self.clubs[self.config.away].name
	local shirt, trim = kit(self.clubs[self.config.home], self.config.homeKit)
	local awayShirt = kit(self.clubs[self.config.away], self.config.awayKit)
	self.fixtureHomeColor.BackgroundColor3, self.fixtureAwayColor.BackgroundColor3 = shirt, awayShirt
	self.menuScene.player:setKit(shirt, trim)
	self.matchFacts.Text = string.format(
		"%s  ·  %d min  ·  %s",
		difficultyNames[self.config.difficulty],
		self.config.duration,
		if self.config.overtime then "Coupe" else "Match simple"
	)
	self.teamManagement:refresh()
	self:refreshSettings()
end

function Interface:refreshMenuHint()
	local back = subpageParent[self.menuPage] ~= nil
	local playStation = self.settings.glyphFamily == "PlayStation"
	local section = if self.menuPage == "Controls" then "Périphériques" else "Sections"
	local padHint = (if playStation then "L1 / R1" else "LB / RB")
		.. "   "
		.. section
		.. (if playStation then "   ·   Croix   Valider" else "   ·   A   Valider")
	self.menuHint.Text = if inputIsGamepad()
		then padHint .. (if back
			then (if playStation then "   ·   Rond   Retour" else "   ·   B   Retour")
			else "")
		elseif UIS.PreferredInput == Enum.PreferredInput.Touch then ""
		else "↑ ↓ ← →   Naviguer   ·   Entrée   Valider" .. (if back
			then "   ·   Retour arrière"
			else "")
end

function Interface:queueMenuNavigation(preferred)
	if preferred then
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
		if not self.menu.Visible then
			return
		end
		local tab = self.tabs[self.activeTab]
		local first = MenuNavigation.linkContent(self.pages[self.menuPage], tab)
		local primary = self.pageEntry[self.menuPage]
		if not MenuNavigation.canFocus(primary) then
			primary = first
		end
		MenuNavigation.linkRail(self.railButtons, function(entry)
			return if entry == tab then primary else nil
		end)
		if focus then
			local destination = if focus == "rail" then tab elseif focus == "content" then primary else focus
			GuiService.SelectedObject = if MenuNavigation.canFocus(destination) then destination else tab
		end
	end)
end

function Interface:menuInput(input, processed)
	local key = input.KeyCode
	local current = GuiService.SelectedObject
	if not MenuNavigation.canFocus(current) or not current:IsDescendantOf(self.menu) then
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
	elseif key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Escape or key == Enum.KeyCode.ButtonB then
		local parent = subpageParent[self.menuPage]
		if parent then
			self:selectPage(parent, if parent == "Match" then self.configure else "content", "back")
		elseif current and not rail then
			if self.settings.uiCue then
				self.settings.uiCue("back")
			end
			self:queueMenuNavigation("rail")
		end
	elseif
		(key == Enum.KeyCode.Right or key == Enum.KeyCode.DPadRight)
		and rail
		and current.Name ~= self.activeTab
	then
		self:selectPage(current.Name, "content")
	elseif input.UserInputType == Enum.UserInputType.Keyboard and not processed then
		if keyboardDirections[key] then
			current = current or self.tabs[self.activeTab]
			if key == Enum.KeyCode.Right and self.tabs[current.Name] == current then
				self:selectPage(if current.Name == self.activeTab then self.menuPage else current.Name, "content")
			else
				GuiService.SelectedObject = current[keyboardDirections[key]] or current
			end
		elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
			if current then
				MenuNavigation.activate(current)
			elseif self.menuPage == "Match" or self.menuPage == "MatchSetup" then
				self:start()
			end
		end
	end
end

function Interface:stopMenuTransition()
	if self.menuTransition then
		self.menuTransition:Cancel()
	end
	if self.pageFade then
		self.pageFade:Cancel()
	end
	self.pageShade.Visible = false
	self.pages[self.menuPage].Position = UDim2.fromOffset(0, 0)
end

function Interface:selectPage(page, focus, cue)
	if self.menuPage == "Controls" and page ~= "Controls" and self.input then
		self.input:cancelRebind()
	end
	local changed = page ~= self.menuPage
	local current = GuiService.SelectedObject
	local hadMenuFocus = current and current:IsDescendantOf(self.menu)
	if changed then
		self:stopMenuTransition()
	end
	self.menuPage = page
	if changed and page == "Controls" then
		self:openControlDevice(if inputIsGamepad() then "gamepad" else "keyboard")
	end
	local tabKey = subpageParent[page] or page
	self.activeTab = tabKey
	for key, layer in self.pages do
		layer.Visible = key == page
	end
	for key, style in self.tabStyles do
		style(key == tabKey)
	end
	local layer = self.pages[page]
	local reducedMotion = GuiService.ReducedMotionEnabled
	self.menuScene:show(page, reducedMotion)
	self.playerCareer:setActive(page == "PlayerCareer" and self.menu.Visible)
	self:refreshMenuHint()
	if changed then
		layer.Position = UDim2.fromOffset(0, 0)
		if not reducedMotion then
			layer.Position = UDim2.fromOffset(0, 7)
			self.pageFade = fade(self.pageShade, 0.76, 0.16)
			self.menuTransition = TweenService:Create(
				layer,
				TweenInfo.new(0.17, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(0, 0) }
			)
			self.menuTransition:Play()
		end
		if self.settings.uiCue then
			self.settings.uiCue(cue or "confirm", self.tabs[self.activeTab])
		end
	end
	local target = focus or (if inputIsGamepad() or (changed and hadMenuFocus) then "rail" else nil)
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
	self.startStatus.Text = if mode == "Academy"
		then "Chargement de l’exercice…"
		elseif mode == "FreeArena" then "Chargement de l’arène…"
		else "Préparation du match…"
	self.startPending = self.menu.Visible
	local config = table.clone(self.config)
	config.mode = mode or "Match"
	config.drill = drill
	self.send("Start", config)
end

function Interface:buildHud()
	local hud = fullFrame(self.gui, "Match", ink, 1)
	self.hud = hud
	local ticker = frame(hud, "Scoreboard", 0, 0, 326, 64, menuInk, 0.04)
	self.ticker = ticker
	ticker.ZIndex = 7
	ticker.Position = UDim2.fromOffset(23, 59)
	round(ticker, 8)
	border(ticker, menuDivider, 0.51)
	frame(ticker, "Filet", 9, 20, 308, 1, menuDivider, 0.39)
	self.tickerKind = label(ticker, "Section", "MATCH RAPIDE", 14, 1, 299, 18, 10, mint, true)
	self.homeBand = frame(ticker, "CouleurLocale", 10, 31, 4, 18, gold)
	self.awayBand = frame(ticker, "CouleurVisiteur", 200, 31, 4, 18, gold)
	self.homeCode = centered(ticker, "Local", "DOM", 18, 23, 53, 34, 15, ice, true)
	self.awayCode = centered(ticker, "Visiteur", "EXT", 143, 23, 53, 34, 15, ice, true)
	self.homePossession = frame(ticker, "PossessionLocale", 23, 59, 43, 2, mint)
	self.awayPossession = frame(ticker, "PossessionVisiteur", 148, 59, 43, 2, mint)
	local scoreBox = frame(ticker, "Score", 74, 26, 66, 29, ice)
	round(scoreBox, 4)
	self.score = centered(scoreBox, "Chiffres", "0–0", 0, 0, 66, 29, 21, ink, true)
	self.score.FontFace = sportsFont
	self.clock = centered(ticker, "Chrono", "00:00", 212, 22, 107, 36, 14, ice, true)
	self.clock.RichText = true
	local shootoutStrip = frame(ticker, "TirsAuBut", 0, 69, 326, 25, ink, 0.13)
	shootoutStrip.Visible = false
	round(shootoutStrip, 5)
	self.shootoutStrip = shootoutStrip
	self.shootoutMarks = centered(shootoutStrip, "Tentatives", "", 6, 0, 314, 25, 12, ice, true)
	local pause = button(hud, "Pause", "II   Pause", 0, 0, 105, 37, false, function()
		self:togglePause()
	end)
	pause.Position = UDim2.new(1, -24, 0, 64)
	pause.AnchorPoint = Vector2.new(1, 0)
	self.pauseButton = pause

	local toast = frame(hud, "Annonce", 0, 0, 458, 52, ink, 0.13)
	toast.Position = UDim2.new(0.5, 0, 0, 99)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	round(toast, 8)
	border(toast, gold, 0.25)
	self.toast = toast
	self.toastScale = Instance.new("UIScale")
	self.toastScale.Parent = toast
	self.toastText = centered(toast, "Message", "", 12, 0, 434, 52, 18, ice, true)
	self.toastText.TextTruncate = Enum.TextTruncate.AtEnd
	self.replayLabel = centered(hud, "Ralenti", "RALENTI", 0, 19, 246, 30, 13, gold, true)
	self.replayLabel.Position = UDim2.new(0.5, -123, 0, 89)
	self.replayLabel.Visible = false
	local coach = frame(hud, "Coach", 0, 0, 252, 82, menuInk, 0.12)
	coach.AnchorPoint = Vector2.new(1, 1)
	coach.Position = UDim2.new(1, -24, 1, -25)
	round(coach, 9)
	border(coach, menuDivider, 0.58)
	self.coach = coach
	self.coachTitle = label(coach, "Titre", "", 13, 3, 224, 25, 11, mint, true)
	self.coachRows = {}
	for index = 1, 4 do
		local row = frame(coach, "Action" .. index, 10, 25 + (index - 1) * 29, 231, 28, menuInk, 1)
		self.coachRows[index] = {
			row,
			frame(row, "Touches", 0, 0, 105, 28, menuInk, 1),
			label(row, "Titre", "", 113, 0, 121, 28, 12, ice, true),
		}
	end
	self.coachLine = frame(hud, "Direction", 0, 0, 38, 2, gold, 0.1)
	self.coachLine.AnchorPoint = Vector2.new(0.5, 0.5)
	self.coachArrow = centered(hud, "DirectionPointe", "›", 0, 0, 24, 24, 23, gold, true)
	self.coachArrow.AnchorPoint = Vector2.new(0.5, 0.5)
	self.coachLine.Visible, self.coachArrow.Visible = false, false

	local selected = frame(hud, "Selection", 0, 0, 238, 70, ink, 0.12)
	selected.Position = UDim2.new(0, 24, 1, -25)
	selected.AnchorPoint = Vector2.new(0, 1)
	round(selected, 10)
	border(selected, line, 0.41)
	self.selectedCard = selected
	local chip = frame(selected, "Dossard", 11, 12, 45, 45, gold)
	round(chip, 6)
	self.number = centered(chip, "Numero", "—", 0, 0, 45, 45, 20, ink, true)
	self.number.FontFace = sportsFont
	label(selected, "Statut", "JOUEUR CONTRÔLÉ", 68, 3, 159, 16, 9, gray, true)
	self.name = label(selected, "Nom", "", 68, 18, 159, 23, 16, ice, true)
	self.name.TextTruncate = Enum.TextTruncate.AtEnd
	self.energy = bar(selected, "Endurance", 68, 42, 159, 5, Color3.fromRGB(105, 219, 180))
	self.shot = bar(selected, "Puissance", 68, 52, 159, 5, gold)
	local power = frame(hud, "Puissance", 0, 0, 172, 34, ink, 0.15)
	power.Position = UDim2.new(0.5, 0, 1, -121)
	power.AnchorPoint = Vector2.new(0.5, 1)
	round(power, 5)
	border(power, line, 0.48)
	label(power, "Titre", "PUISSANCE", 9, 0, 87, 34, 11, ice, true)
	self.centerPower = bar(power, "Barre", 88, 14, 74, 6, gold)
	self.powerBox = power

	local radar, turf = setupPlane(hud, "Radar", 181, 102)
	radar.BackgroundTransparency = 0.14
	radar.Position = UDim2.new(0.5, 0, 1, -14)
	radar.AnchorPoint = Vector2.new(0.5, 1)
	self.radar = radar
	self.radarScale = Instance.new("UIScale")
	self.radarScale.Scale = 0.85
	self.radarScale.Parent = radar
	frame(turf, "Moitie", 81, 0, 1, 86, line, 0.11)
	local circle = frame(turf, "Centre", 71, 33, 22, 22, ink, 1)
	round(circle, 11)
	border(circle, line, 0.1)
	for _, spec in ipairs({ { 0, "SurfaceGauche" }, { 144, "SurfaceDroite" } }) do
		local area = frame(turf, spec[2], spec[1], 23, 19, 40, ink, 1)
		border(area, line, 0.1)
	end
	for _, side in ipairs({ "H", "A" }) do
		for slot = 1, self.squadSize do
			local id = string.format("%s%02d", side, slot)
			local dot = frame(turf, id, 0, 0, 5, 5, ice)
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Visible = false
			round(dot, 6)
			border(dot, ink, 0.2)
			self.dots[id] = dot
		end
	end
	self.ballDot = frame(turf, "Ballon", 0, 0, 5, 5, white)
	self.ballDot.AnchorPoint = Vector2.new(0.5, 0.5)
	self.ballDot.ZIndex = 5
	round(self.ballDot, 5)
	border(self.ballDot, ink, 0.06)
	self.hudScales = {}
	for _, control in { ticker, pause, coach, selected, power } do
		local scale = Instance.new("UIScale")
		scale.Parent = control
		table.insert(self.hudScales, scale)
	end
end

function Interface:buildOverlay()
	local overlay = fullFrame(self.gui, "Interruption", menuInk, 0.38)
	self.overlay = overlay
	overlay.Visible = false
	local box = frame(overlay, "Carte", 0, 0, overlayWidth, overlayHeight, menuPanel, 0.025)
	self.overlaySummary = box
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	round(box, 11)
	border(box, menuDivider, 0.47)
	self.overlayScale = Instance.new("UIScale")
	self.overlayScale.Parent = box
	label(box, "Section", "MATCH", 32, 13, 589, 19, 11, mint, true)
	self.overlayTitle = label(box, "Intitule", "", 31, 29, 589, 47, 36, ice, true)
	self.overlayTitle.FontFace = sportsFont
	local result = frame(box, "FeuilleDeMatch", 30, 82, 592, 78, menuRaised, 0.25)
	round(result, 8)
	self.overlayColorHome = frame(result, "CouleurLocale", 0, 0, 4, 78, mint)
	self.overlayColorAway = frame(result, "CouleurVisiteur", 588, 0, 4, 78, gold)
	self.overlayHome = centered(result, "ClubDomicile", "", 14, 16, 177, 42, 16, ice, true)
	self.overlayAway = centered(result, "ClubExterieur", "", 402, 16, 177, 42, 16, ice, true)
	self.overlayHome.TextTruncate, self.overlayAway.TextTruncate = Enum.TextTruncate.AtEnd, Enum.TextTruncate.AtEnd
	self.overlayScore = centered(box, "Resultat", "", 212, 84, 226, 57, 37, ice, true)
	self.overlayScore.FontFace = sportsFont
	self.overlayShootout = centered(box, "TirsAuBut", "", 178, 136, 295, 17, 12, mint, true)
	label(box, "Statistiques", "STATISTIQUES", 32, 172, 588, 28, 12, mint, true)
	for index, key in ipairs(statKeys) do
		local y = 203 + (index - 1) * 39
		local stripe =
			frame(box, key .. "Ligne", 30, y, 592, 36, menuRaised, if index % 2 == 0 then 0.54 else 0.74)
		round(stripe, 4)
		local a = centered(stripe, key .. "Domicile", "—", 5, 0, 53, 36, 15, ice, true)
		local b = centered(stripe, key .. "Exterieur", "—", 534, 0, 53, 36, 15, ice, true)
		centered(stripe, key .. "Label", statNames[index], 215, 0, 162, 36, 13, gray, true)
		local left = bar(stripe, "AvantageDomicile", 68, 16, 143, 4, mint)
		local right = bar(stripe, "AvantageExterieur", 382, 16, 143, 4, gold)
		left.AnchorPoint, left.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
		self.statRows[key] = { a, b, left, right }
	end
	self.overlayTactics = button(box, "Mentalite", "", 30, 455, 190, 48, false, function()
		local index = table.find(tacticKeys, self.config.tactic) or 1
		self.config.tactic = tacticKeys[cycle(index, 1, #tacticKeys)]
		self:refreshConfig()
		self:applyTactics()
		self:refreshOverlayControls()
		self:saveTeam()
	end)
	self.overlayCamera = button(box, "Camera", "", 231, 455, 190, 48, false, function()
		self.settings.view = cycle(self.settings.view, 1, #cameraNames)
		self:refreshSettings()
		self:refreshOverlayControls()
		self.savePreferences({ settings = self.settings })
	end)
	self.overlayChanges = button(box, "Remplacements", "Remplacements", 432, 455, 190, 48, false, function()
		self:showSubstitutions(true)
	end)
	for _, control in { self.overlayTactics, self.overlayCamera, self.overlayChanges } do
		control.TextSize = 13
		polishButton(control, menuRaised, menuRaised:Lerp(mint, 0.24), 6)
	end
	self.overlayPrimary = button(box, "Continuer", "REPRENDRE", 30, 530, 385, 49, true, function()
		if self.phase == "Fulltime" then
			if self.activeState.careerMatch or self.activeState.isPlayerCareer then
				self.send("Menu")
			else
				self:start()
			end
		else
			self.send("Resume")
		end
	end)
	polishButton(self.overlayPrimary, mint, mint:Lerp(ice, 0.30), 6)
	self.playerCareerSummary = centered(box, "ProgressionJoueur", "", 30, 454, 592, 48, 18, mint, true)
	self.playerCareerSummary.Visible = false
	self.overlayBack = button(box, "Retour", "Retour au menu", 432, 530, 190, 49, false, function()
		if self.settings.uiCue then
			self.settings.uiCue("back", self.overlayBack)
		end
		self.send("Menu")
	end)
	polishButton(self.overlayBack, menuRaised, menuRaised:Lerp(mint, 0.24), 6)
	self.overlayBreak = centered(box, "Reprise", "", 30, 530, 592, 49, 18, ice, true)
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
	local box = frame(overlay, "Remplacements", 0, 0, overlayWidth, overlayHeight, menuPanel, 0.025)
	box.Visible = false
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	round(box, 11)
	border(box, menuDivider, 0.47)
	self.subPanel = box
	self.subScale = Instance.new("UIScale")
	self.subScale.Parent = box
	label(box, "Section", "GESTION DU MATCH", 30, 15, 592, 20, 11, mint, true)
	local title = label(box, "Intitule", "Remplacements", 29, 34, 592, 44, 35, ice, true)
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
	self.subConfirm = button(box, "Confirmer", "Programmer", 29, 468, 282, 49, true, function()
		self:submitSubstitution(false)
	end)
	self.subCancel = button(box, "Annuler", "Annuler le changement", 334, 468, 287, 49, false, function()
		self:submitSubstitution(true)
	end)
	self.subReturn = button(box, "RetourPause", "Retour à la pause", 190, 539, 272, 42, false, function()
		self:showSubstitutions(false)
	end)
end

function Interface:showSubstitutions(open)
	if open and (self.phase ~= "Paused" or not self.activeState or not self.activeState.substitutions) then
		return
	end
	self.subPanel.Visible = open
	self.overlaySummary.Visible = not open
	if open then
		self.subOutId, self.subInId = nil, nil
		self.subNavKey = nil
		self.subActive.list.CanvasPosition = Vector2.zero
		self.subBench.list.CanvasPosition = Vector2.zero
		self:refreshSubstitutions()
	end
	if self.overlay.Visible and inputIsGamepad() then
		local first = self.subActive.rows[1].control
		GuiService.SelectedObject = if open
			then (if first.Selectable then first else self.subReturn)
			else self.overlayChanges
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
	self.subCancel.Interactable = scheduled ~= nil
	self.subCancel.Selectable = scheduled ~= nil
	self.subCancel.BackgroundTransparency = scheduled and 0 or 0.65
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
	if inputIsGamepad() then
		local current = GuiService.SelectedObject
		if not canConfirm and current == self.subConfirm then
			GuiService.SelectedObject = if scheduled then self.subCancel else self.subReturn
		elseif not scheduled and current == self.subCancel then
			GuiService.SelectedObject = if canConfirm then self.subConfirm else self.subReturn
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
	self.overlayTactics.Text = "Mentalité\n" .. tacticNames[index]
	self.overlayCamera.Text = "Caméra\n" .. cameraNames[self.settings.view]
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
		self.send("Pause")
	end
end

function Interface:bindTouch(input)
	self.input = input
	if not UIS.TouchEnabled then
		return
	end
	local touch = fullFrame(self.hud, "Tactile", ink, 1)
	touch.ZIndex = 6
	self.touch = touch
	local pad = frame(touch, "Actions", 0, 0, 249, 156, ink, 1)
	pad.Position = UDim2.new(1, -18, 1, -24)
	pad.AnchorPoint = Vector2.new(1, 1)
	local entries = Inputs.TouchPages
	local buttons = {}
	local switchPage
	local touches = {}
	local function update()
		for index, obj in ipairs(buttons) do
			local spec = entries[self.touchPage][index]
			obj.Visible = spec ~= nil
			obj.Text = spec and (if self.touchKeeper and spec[2] == "shoot" then "Plonger" else spec[1]) or ""
		end
		switchPage.Text = string.format("Actions %d/%d", self.touchPage, #entries)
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
			index == 2,
			function() end
		)
		obj.BackgroundTransparency = 0.14
		obj.Selectable = false
		obj.TextSize = 12
		obj.InputBegan:Connect(function(gesture)
			if gesture.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local spec = entries[self.touchPage][index]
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
	switchPage.Selectable = false
	switchPage.TextSize = 12
	local sprint = button(pad, "Sprint", "Sprint", 164, 106, 76, 35, false, function() end)
	sprint.Selectable = false
	sprint.TextSize = 12
	sprint.InputBegan:Connect(function(gesture)
		if gesture.UserInputType == Enum.UserInputType.Touch then
			touches[gesture] = "sprint"
			input.touchSprint = true
		end
	end)

	local thumb = frame(touch, "Joystick", 0, 0, 112, 112, ink, 0.46)
	thumb.Position = UDim2.new(0, 33, 1, -87)
	thumb.AnchorPoint = Vector2.new(0, 1)
	thumb.Active = true
	round(thumb, 56)
	border(thumb, ice, 0.49)
	local knob = frame(thumb, "Poignee", 0, 0, 48, 48, ice, 0.52)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	round(knob, 24)
	local thumbInput = nil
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
		self.academyView:updateMatch(state.academy, state.phase, academyDevice(), self.touchPage, state.restart)
	end
end

local function attemptMarks(attempts)
	local marks = {}
	for index = math.max(1, #attempts - 5), #attempts do
		table.insert(marks, attempts[index] and "●" or "×")
	end
	return if #marks > 0 then table.concat(marks, " ") else "—"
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
	self.hud.Visible = phase ~= "Menu"
	if menuHandoff then
		self.menuScene:setVisible(self.menu.Visible)
		self.playerCareer:setActive(self.menu.Visible and self.menuPage == "PlayerCareer")
		self.startPending = false
		if self.curtainFade then
			self.curtainFade:Cancel()
		end
		self.curtain.Visible = false
		if not GuiService.ReducedMotionEnabled then
			self.curtainFade = fade(self.curtain, 0, 0.34)
		end
		local selection = GuiService.SelectedObject
		if not self.menu.Visible and selection and selection:IsDescendantOf(self.menu) then
			GuiService.SelectedObject = nil
		end
	end
	local paused = phase == "Paused"
	local fulltime = phase == "Fulltime"
	local halftime = phase == "Halftime"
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
	self.overlay.Visible = paused or fulltime or halftime
	if self.subPanel.Visible and (not paused or not state.substitutions) then
		self:showSubstitutions(false)
	end
	self.pauseButton.Visible = not self.overlay.Visible and not self.academyView.result.Visible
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
	self.homeBand.BackgroundColor3 = homeColor
	self.awayBand.BackgroundColor3 = awayColor
	self.tickerKind.Text = if state.isPlayerCareer
		then "CARRIÈRE JOUEUR"
		elseif state.careerMatch then "CARRIÈRE MANAGER"
		else "MATCH RAPIDE"
	self.homeCode.Text = home.code
	self.awayCode.Text = away.code
	self.homePossession.Visible = state.possession == "H"
	self.awayPossession.Visible = state.possession == "A"
	local score = state.score or { 0, 0 }
	self.score.Text = string.format("%d–%d", score[1], score[2])
	local clock = math.max(0, math.floor(state.clock or 0))
	local shootout = state.shootout
	local shootoutScore = shootout and shootout.score
	local touchKeeper = phase == "Shootout" and shootout ~= nil and shootout.side == "A"
	if self.updateTouchActions and self.touchKeeper ~= touchKeeper then
		self.touchKeeper = touchKeeper
		self.updateTouchActions()
	end
	self.shootoutStrip.Visible = shootoutScore ~= nil
	self.toast.Position = UDim2.new(0.5, 0, 0, if shootoutScore then 150 else 126)
	if state.mode == "Training" then
		self.clock.Text = "ENTRAÎNEMENT"
	elseif shootoutScore then
		self.clock.Text = string.format("TAB  %d — %d", shootoutScore[1], shootoutScore[2])
		local attempts = shootout.attempts or { {}, {} }
		local time = if phase == "Shootout"
				and shootout.stage == "Aim"
				and shootout.seconds
			then string.format("  ·  %d s", shootout.seconds)
			else ""
		self.shootoutMarks.Text =
			string.format("%s   |   %s%s", attemptMarks(attempts[1]), attemptMarks(attempts[2]), time)
	else
		local half = state.half or 1
		local period = if half > 2 then "PROL. " .. tostring(half - 2) else tostring(half) .. "P"
		local added = math.ceil((state.addedTime or 0) / 60)
		local suffix = if added > 0 then string.format(' <font color="#FADB6C">+%d</font>', added) else ""
		self.clock.Text = string.format("%02d:%02d%s  %s", clock // 60, clock % 60, suffix, period)
	end
	self.number.Text = state.selectedNumber and tostring(state.selectedNumber) or "—"
	self.name.Text = state.selectedName or ""
	self.energy.Size = UDim2.fromScale(percent(state.stamina), 1)
	local messages = {
		Kickoff = "Coup d’envoi",
		Goal = "But !",
		Halftime = "Mi-temps",
		Restart = "Remise en jeu",
		Shootout = "Tirs au but",
	}
	local banner = state.message and state.message ~= "" and state.message or messages[phase]
	local restart = state.restart
	if phase == "Goal" and state.canCelebrate and banner then
		banner ..= "  ·  " .. Inputs.label(self.settings, academyDevice(), "feint") .. "  Célébrer"
	elseif restart and not state.academy then
		local awarded = if restart.side == "H" then home else away
		local caption = (banner or "Remise en jeu") .. (if state.decision then "  ·  " .. awarded.code else "")
		local device = if inputIsGamepad() then "gamepad" else "keyboard"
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
				Inputs.label(self.settings, device, action),
				restart.seconds
			)
		elseif restart.canTake then
			banner = caption .. "  ·  Préparation"
		elseif restart.ready then
			banner = caption .. "  ·  Remise en jeu disponible"
		else
			banner = caption .. "  ·  Ballon hors jeu"
		end
	elseif state.academy then
		banner = nil
	end
	self.toast.Visible = banner ~= nil and not self.overlay.Visible and not self.decisions.panel.Visible
	if self.toast.Visible and banner ~= self.toastText.Text then
		if self.toastTween then
			self.toastTween:Cancel()
		end
		self.toastScale.Scale = 0.93
		self.toastTween =
			TweenService:Create(self.toastScale, TweenInfo.new(0.19, Enum.EasingStyle.Quad), { Scale = 1 })
		self.toastTween:Play()
	end
	self.toastText.Text = banner or ""
	self.radarHome = homeColor:Lerp(ice, 0.18)
	self.radarAway = awayColor:Lerp(ice, 0.28)
	if self.overlay.Visible then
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
		self.overlayScore.Text = string.format("%d  —  %d", score[1], score[2])
		local shootoutCaption = "TIRS AU BUT"
		if fulltime and shootout and shootout.winner then
			local winner = if shootout.winner == "H" then home else away
			shootoutCaption = winner.name .. " remporte la séance"
		end
		self.overlayShootout.Text = if shootoutScore
			then string.format("%s  ·  %d — %d", shootoutCaption, shootoutScore[1], shootoutScore[2])
			else ""
		self.overlayPrimary.Text = if not fulltime
			then "REPRENDRE"
			elseif state.careerMatch or state.isPlayerCareer then "CARRIÈRE"
			else "REJOUER"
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
			self.overlayChanges.Text =
				string.format("Remplacements\n%d disponible%s", substitutions.remaining, suffix)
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
	if changed and self.overlay.Visible then
		task.defer(function()
			if self.overlay.Visible and not self.subPanel.Visible then
				MenuNavigation.linkContent(self.overlaySummary, nil)
				if inputIsGamepad() and MenuNavigation.canFocus(self.overlayPrimary) then
					GuiService.SelectedObject = self.overlayPrimary
				end
			end
		end)
	elseif changed and inputIsGamepad() then
		GuiService.SelectedObject = nil
	end
end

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

function Interface:showCoachHelp(mode, device)
	local key = mode .. "/" .. device .. "/" .. (self.settings.glyphFamily or "Xbox")
	if key == self.coachMode then
		return
	end
	self.coachMode = key
	local advice = coachHelp[mode]
	self.coachTitle.Text = advice[1]
	self.coach.Size = UDim2.fromOffset(252, 29 + (#advice - 1) * 29)
	for index, row in self.coachRows do
		local entry = advice[index + 1]
		row[1].Visible = entry ~= nil
		if entry then
			ControlGlyphs.show(row[2], self.settings, device, entry[1])
			row[3].Text = entry[2]
		end
	end
end

function Interface:updateCoach(camera)
	local state = self.activeState
	local replaying = self.camera.replaying == true
	local entrance = state.presentation ~= nil and state.restart and not state.restart.ready
	self.ticker.Visible = not entrance and state.academy == nil
	self.radar.Visible = not entrance and not replaying
	self.selectedCard.Visible = not entrance and not replaying
	if state.phase == "Goal" then
		self.toast.Position = UDim2.new(0.5, 0, 0, if replaying then 155 else 126)
	end
	self.replayLabel.Visible = replaying
	if replaying then
		local skip = if inputIsGamepad()
			then (if self.settings.glyphFamily == "PlayStation" then "Rond" else "B")
			else "Entrée"
		self.replayLabel.Text = "RALENTI   ·   " .. skip .. " pour passer"
	end
	self.coach.Visible = self.settings.coach
		and state.phase == "Playing"
		and not state.academy
		and not replaying
		and UIS.PreferredInput ~= Enum.PreferredInput.Touch
	self.coachLine.Visible, self.coachArrow.Visible = false, false
	if not self.coach.Visible then
		return
	end
	local device = if inputIsGamepad() then "gamepad" else "keyboard"
	if state.ownerId ~= state.selected then
		local mode = if state.isPlayerCareer
			then (if state.possession == "H" then "career" else "careerDefend")
			else "defend"
		self:showCoachHelp(mode, device)
		return
	end
	self:showCoachHelp("attack", device)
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
	self.coachLine.Size = UDim2.fromOffset(delta.Magnitude, 2)
	self.coachLine.Position = UDim2.fromOffset(start.X + delta.X / 2, start.Y + delta.Y / 2)
	self.coachLine.Rotation, self.coachArrow.Rotation = rotation, rotation
	self.coachArrow.Position = UDim2.fromOffset(target.X, target.Y)
	self.coachLine.Visible, self.coachArrow.Visible = true, true
end

function Interface:layoutMenu(viewport)
	if viewport.X < 64 or viewport.Y < 64 then
		return
	end
	local portrait = viewport.X < viewport.Y
	local referenceWidth = if portrait then 740 else menuSize.X
	local scale = math.max(0.18, math.min(viewport.X / referenceWidth, viewport.Y / menuSize.Y, 1.43))
	self.menuScale.Scale = scale
	local width, height = viewport.X / scale, viewport.Y / scale
	local left = math.max(18, viewport.X * 0.068) / scale
	local top = math.max(48, viewport.Y * 0.085) / scale
	self.menuBase.Size = UDim2.fromOffset(width, height)
	self.menuEmblem.Position = UDim2.fromOffset(left, top + 8)
	self.menuWordmark.Position = UDim2.fromOffset(left + 45, top - 7)
	self.menuWordmark.TextSize = math.max(43, math.ceil(22 / scale))
	local firstRow = math.max(top + 81, height * (if portrait then 0.144 else 0.21))
	local rowHeight = math.clamp(height * (if portrait then 0.050 else 0.083), 53, 90)
	for index, option in self.railRows do
		option.TextSize = math.max(if option:IsA("TextButton") then 31 else 28, math.ceil(15 / scale))
		option.Position = UDim2.fromOffset(left, firstRow + (index - 1) * rowHeight)
		option.Size = UDim2.fromOffset(railWidth, rowHeight - 4)
	end
	local x = if portrait then left else math.max(left + railWidth + 34, width * 0.279)
	local y = if portrait then firstRow + 7 * rowHeight + 20 else math.max(86, height * 0.151)
	local contentScale = math.min(0.93, (width - x - left * 0.36) / 1116, (height * 0.91 - y) / 580)
	contentScale = math.max(0.12, contentScale)
	self.menuContent.Position = UDim2.fromOffset(x, y)
	self.menuContentScale.Scale = contentScale
	local featureY = height * (if portrait then 0.648 else 0.298)
	self.menuFeature.Position = UDim2.fromOffset(if portrait then 0 else 21, (featureY - y) / contentScale)
	local featureScale = if portrait
		then scale
		else math.max(scale * contentScale, math.clamp(viewport.X * 0.00072, 0.32, 0.66))
	self.menuFeatureScale.Scale = featureScale / (scale * contentScale)
	local actionHeight = math.max(43, math.ceil(30 / featureScale))
	self.play.Size = UDim2.fromOffset(187, actionHeight)
	self.configure.Size = UDim2.fromOffset(140, actionHeight)
	local footerWidth = width - left * 2
	self.menuFooter.Position = UDim2.fromOffset(left, height * 0.927 - 15)
	self.menuFooter.Size = UDim2.fromOffset(footerWidth, 38)
	self.menuHint.TextSize = math.clamp(math.ceil(10 / scale), 15, 23)
	for _, status in { self.startStatus, self.profileStatus } do
		status.Position = UDim2.fromOffset(footerWidth - 482, status.Position.Y.Offset)
		status.Size = UDim2.fromOffset(482, status.Size.Y.Offset)
	end
	if self.menu.Visible then
		self:queueMenuNavigation()
	end
end

function Interface:updateFrame(power, dt)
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
		local scale =
			math.max(0.25, math.min((resolution.X - 20) / overlayWidth, (resolution.Y - 31) / overlayHeight, 1.1))
		self.overlayScale.Scale = scale
		self.subScale.Scale = scale
		local hudScale = math.clamp(math.min(resolution.X / 1040, resolution.Y / 640), 0.58, 1.26)
		for _, control in self.hudScales do
			control.Scale = hudScale
		end
		self.radarScale.Scale = 0.85 * hudScale
		self.academyView:resize(resolution)
	end
	self:updateCoach(camera)
	local arena = self.camera.arena
	local detail = arena and arena:FindFirstChild("Spectators")
	if detail and detail ~= self.settingArena then
		self:refreshSettings()
	end
	if not self.hud.Visible then
		self.menuScene:update(dt)
		if self.startPending and os.clock() > self.nextStart + 1 then
			self.startStatus.Text = "Le lancement prend du temps. Réessaie."
			self.startPending = false
		end
		return
	end
	local touch = self.touch
		and UIS.PreferredInput == Enum.PreferredInput.Touch
		and not self.overlay.Visible
		and not self.academyView.result.Visible
	if self.touch then
		self.touch.Visible = touch
		self.radar.BackgroundTransparency = touch and 0.38 or 0.14
		self.selectedCard.Position = UDim2.new(0, 20, 1, touch and -11 or -25)
	end
	self.powerBox.Visible = power > 0 and not self.overlay.Visible
	self.shot.Size = UDim2.fromScale(percent(power), 1)
	self.centerPower.Size = UDim2.fromScale(percent(power), 1)
	if not self.activeState then
		return
	end
	local time = os.clock()
	if self.radarUpdated and time - self.radarUpdated < 0.042 then
		return
	end
	self.radarUpdated = time
	for id, dot in self.dots do
		local model = self.camera:getModel(id)
		local root = model and model.PrimaryPart
		dot.Visible = root ~= nil
		if root then
			local position = root.Position
			dot.Position =
				UDim2.fromScale(math.clamp(0.5 + position.X / 210, 0, 1), math.clamp(0.5 + position.Z / 136, 0, 1))
			local isSelected = self.activeState.selected == id
			dot.Size = UDim2.fromOffset(isSelected and 8 or 5, isSelected and 8 or 5)
			dot.ZIndex = isSelected and 4 or 1
			dot.BackgroundColor3 = isSelected and gold
				or (string.sub(id, 1, 1) == "H" and self.radarHome or self.radarAway)
		end
	end
	local ball = self.camera:getBall()
	self.ballDot.Visible = ball ~= nil
	if ball then
		local position = ball.Position
		self.ballDot.Position =
			UDim2.fromScale(math.clamp(0.5 + position.X / 210, 0, 1), math.clamp(0.5 + position.Z / 136, 0, 1))
	end
end

return Interface
