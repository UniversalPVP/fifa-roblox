-- Shared by the early bootstrap and the ordinary client. Nothing in this
-- module waits on StarterPlayerScripts, ReplicatedStorage or the server.
local Players = game:GetService("Players")
local First = game:GetService("ReplicatedFirst")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Input = game:GetService("UserInputService")
local Opening = {}
local paper = Color3.fromRGB(244, 251, 246)
local leaf = Color3.fromRGB(77, 255, 124)
local dim = Color3.fromRGB(183, 210, 198)
local pitch = Color3.fromRGB(3, 19, 15)
local display = Font.fromName("BuilderExtended", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)
local heading = Font.fromName("BuilderExtended", Enum.FontWeight.Bold)
local body = Font.fromEnum(Enum.Font.BuilderSansMedium)
local mono = Font.fromName("BuilderMono", Enum.FontWeight.Medium)
local points = {
	game = "Terrain",
	poster = "Illustration",
	logo = "Identité visuelle",
	rig = "Modèle et tenue",
	ambient = "Ambiance",
	ui = "Sons du menu",
	music = "Musique",
	motion = "Animations",
	interface = "Interface",
	profile = "Profil",
	scene = "Centre d’entraînement",
	team = "Équipes",
}
local tips = {
	"Relâche le sprint avant un crochet pour garder le ballon près du pied.",
	"Pour lancer un appel, vise l’espace devant ton partenaire avec une passe en profondeur.",
	"En défense, ferme la ligne de passe avant de tenter le tacle.",
	"Change de caméra pendant la pause pour mieux lire le placement de tes partenaires.",
	"Prépare ta passe juste avant de recevoir le ballon pour jouer en une touche.",
}
local total = 0
for _ in points do
	total += 1
end
local completed, count, fallback = {}, 0, 0
local function make(class, parent, name, props)
	local item = Instance.new(class)
	item.Name = name
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end
local function layer(parent, name, color, opacity)
	return make("Frame", parent, name, {
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
		BackgroundColor3 = color,
		BackgroundTransparency = 1 - opacity,
	})
end
local function label(parent, name, value, x, y, w, h, size, font, color)
	return make("TextLabel", parent, name, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = value,
		TextSize = size,
		FontFace = font,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end
local function tween(obj, duration, goals)
	if GuiService.ReducedMotionEnabled then
		for k, v in goals do
			obj[k] = v
		end
		return
	end
	local move =
		TweenService:Create(obj, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals)
	move:Play()
	return move
end
local function gradient(item, angle, colors)
	local keys = {}
	for _, p in colors do
		table.insert(keys, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	make("UIGradient", item, "Dégradé", { Rotation = angle, Color = ColorSequence.new(keys) })
end

local function graphic(source)
	local image
	local ok = pcall(function()
		local art = require(source)
		local encoding = game:GetService("EncodingService")
		local compressed = encoding:Base64Decode(buffer.fromstring(art.data))
		local data = encoding:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
		local size = Vector2.new(art.width, art.height)
		image = assert(game:GetService("AssetService"):CreateEditableImage({ Size = size }))
		image:WritePixelsBuffer(Vector2.zero, size, data)
	end)
	if ok then
		return Content.fromObject(image)
	end
	if image then
		image:Destroy()
	end
	return nil
end

local function drawBall(parent)
	local content = graphic(script.Parent.BallData)
	if content then
		parent.ImageContent = content
	else
		-- The pitch markings remain usable without the editable image permission.
		local circle = layer(parent, "Rond central", leaf, 0.06)
		make("UICorner", circle, "Cercle", { CornerRadius = UDim.new(1, 0) })
		make("UIStroke", circle, "Marquage", { Color = leaf, Thickness = 3 })
		local line = layer(circle, "Médiane", leaf, 0.85)
		line.Size = UDim2.new(0, 3, 1.4, 0)
		line.Position = UDim2.fromScale(0.5, -0.2)
		line.Rotation = 22
	end
	Opening:mark("poster", content ~= nil)
end

function Opening:mark(id, ok)
	if not points[id] or completed[id] or self.stage ~= "Load" then
		return
	end
	completed[id] = true
	count += 1
	if ok == false then
		fallback += 1
	end
	self.gui:SetAttribute("Resolved", count)
	self.gui:SetAttribute("Deferred", fallback)
	-- Tween only up to the latest resolved milestone. No progress is credited by time.
	if self.progressTween then
		self.progressTween:Cancel()
	end
	self.progressTween = tween(self.fill, 0.22, { Size = UDim2.fromScale(count / total, 1) })
	self.amount.Text = string.format("%d %%", math.floor(100 * count / total))
	for _, item in
		{
			"game",
			"logo",
			"poster",
			"motion",
			"interface",
			"scene",
			"rig",
			"ui",
			"ambient",
			"music",
			"team",
			"profile",
		}
	do
		if not completed[item] then
			self.status.Text = string.upper(points[item])
			return
		end
	end
	self.completedAt = os.clock()
	self.status.Text = if fallback == 0 then "PRÊT" else "PRÊT  /  MODE ALLÉGÉ"
end

local function updateTip(self, serial)
	if serial ~= self.serial or not self.hints.Visible then
		return
	end
	self.index = (self.index or math.random(1, #tips)) % #tips + 1
	self.tip.Text = tips[self.index]
	self.tip.TextTransparency = 0.8
	tween(self.tip, 0.21, { TextTransparency = 0 })
	task.delay(2.35, updateTip, self, serial)
end

function Opening:setStage(stage)
	self.stage = stage
	self.gui:SetAttribute("Stage", stage)
	if stage == "Tip" then
		self.gui:SetAttribute("ArrivalTime", os.clock() - self.started)
		self.logo:ClearAllChildren()
	end
	self.gui.Enabled = true
	self.brand.Visible = stage ~= "Load"
	self.logo.Visible = stage == "Load"
	self.loading.Visible = stage == "Load"
	self.welcome.Visible = stage == "Tip"
	self.event.Visible = stage == "Transition"
	self.hints.Visible = stage == "Load" or stage == "Transition"
	self.serial = (self.serial or 0) + 1
	if self.hints.Visible then
		updateTip(self, self.serial)
	end
	self:layout()
end

function Opening:layout()
	local area = if Input.TouchEnabled then GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets) else nil
	local size = if area then area.Max - area.Min else self.back.AbsoluteSize
	if size.X < 2 or size.Y < 2 then
		return
	end
	local narrow = size.X / size.Y < 1.26
	local portrait = size.X < size.Y
	local compact = not portrait and size.Y < 550 and not narrow
	local width = if portrait then 800 elseif narrow then 1130 elseif compact then 1290 else 1440
	local scale = math.min(size.X / width, size.Y / (if portrait then 1200 else 810))
	local height = size.Y / scale
	self.panelScale.Scale = if compact then 1.18 else 1
	self.scale.Scale = scale
	self.canvas.Size = UDim2.fromOffset(width, height)
	local center = height * 0.47
	local top = if area then GuiService:GetGuiInset().Y / scale else 0
	self.brand.Position = UDim2.fromOffset(78, math.max(top + 6, 52, height * 0.079))
	self.brand.Visible = self.stage ~= "Load" and not (compact and area and self.stage == "Tip")
	if self.tipText then
		local touch = Input.PreferredInput == Enum.PreferredInput.Touch
		self.tipPad.Visible, self.tipKeys.Visible, self.tipPitch.Visible = true, not touch, touch
		self.tipPitch.Position = UDim2.fromOffset(91, 1)
		self.tipText.Text = if touch
			then "Joue avec une manette ou utilise l’écran tactile. Déplace-toi du pouce gauche et dose tes passes et tes tirs du pouce droit."
			else self.desktopTip
	end
	self.hints.Position = UDim2.fromOffset(78, height - 101)
	self.hints.Size = UDim2.fromOffset(width - 156, 68)
	self.tip.Size = UDim2.fromOffset(width - 186, 60)
	self.loading.Position = UDim2.fromOffset(78, height - 192)
	self.loading.Size = UDim2.fromOffset(width - 156, 53)
	self.logo.Position = UDim2.fromOffset(74, center - 137)
	self.welcome.Position = UDim2.fromOffset(78, center - 158 * self.panelScale.Scale)
	self.event.Position = UDim2.fromOffset(78, center - 127)
	local diameter = if portrait
		then 580
		elseif narrow then 480
		elseif compact then 492
		elseif self.stage == "Load" then 544
		else 586
	if self.stage == "Tip" and self.ball.Size.X.Offset > 0 and self.ball.Size.X.Offset ~= diameter then
		tween(self.ball, 0.26, { Size = UDim2.fromOffset(diameter, diameter) })
	else
		self.ball.Size = UDim2.fromOffset(diameter, diameter)
	end
	self.ball.Position = if portrait
		then UDim2.fromOffset(615, center - 295)
		else UDim2.fromOffset(width * (if narrow then 0.81 elseif compact then 0.815 else 0.765), center - 20)
	self.ball.ImageTransparency = if portrait then 0.72 elseif narrow then 0.14 else 0
	self.shade.BackgroundTransparency = if portrait then 0.26 elseif narrow or compact then 0.5 else 1
end

function Opening:boot()
	if self.gui then
		return
	end
	local gui = make("ScreenGui", nil, "PleinAxeLaunch", {
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = 120,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
	})
	gui.ScreenInsets = Enum.ScreenInsets.None
	self.gui = gui
	self.started = os.clock()
	gui:SetAttribute("StartedAt", self.started)
	gui:SetAttribute("Total", total)
	local back = layer(gui, "Pelouse", Color3.new(1, 1, 1), 1)
	back.Active = true
	self.back = back
	gradient(back, 18, {
		{ 0, Color3.fromRGB(2, 12, 12) },
		{ 0.36, pitch },
		{ 0.68, Color3.fromRGB(10, 93, 55) },
		{ 0.84, Color3.fromRGB(8, 62, 43) },
		{ 1, pitch },
	})
	local canvas = layer(back, "Affiche", pitch, 0)
	canvas.AnchorPoint, canvas.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	self.canvas = canvas
	self.scale = make("UIScale", canvas, "Échelle", {})
	local art = layer(canvas, "Graphisme", pitch, 0)
	for i, strip in
		{
			{ 0.52, 2, 0.22 },
			{ 0.555, 32, 0.08 },
			{ 0.62, 94, 0.12 },
			{ 0.665, 4, 0.65 },
			{ 0.69, 14, 0.63 },
			{ 0.83, 280, 0.19 },
			{ 0.955, 2, 0.34 },
			{ 0.965, 2, 0.24 },
			{ 0.975, 2, 0.17 },
		}
	do
		local band = layer(art, "Trajectoire" .. i, leaf, strip[3])
		band.Position = UDim2.fromScale(strip[1], 0.5)
		band.Size = UDim2.new(0, strip[2], 3, 0)
		band.AnchorPoint, band.Rotation = Vector2.new(0.5, 0.5), 24
		if i < 6 then
			band.Position -= UDim2.fromOffset(72 + i * 24, 0)
			tween(band, 1.9 + i * 0.23, { Position = UDim2.fromScale(strip[1], 0.5) })
		end
	end
	local vignette = layer(art, "Lumière", pitch, 0.94)
	vignette.Size, vignette.Position = UDim2.fromScale(4, 1), UDim2.fromScale(-1.5, 0)
	make("UIGradient", vignette, "Pénombre", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.38, 1),
			NumberSequenceKeypoint.new(0.54, 0.89),
			NumberSequenceKeypoint.new(0.84, 0.055),
			NumberSequenceKeypoint.new(1, 0),
		}),
	})
	self.ball =
		make("ImageLabel", canvas, "Ballon", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5) })
	local stamp = layer(art, "Reflet", leaf, 0.14)
	stamp.AnchorPoint = Vector2.new(0.5, 0.5)
	stamp.Size = UDim2.fromScale(0.28, 3)
	stamp.Position = UDim2.fromScale(0.58, 0.5)
	stamp.Rotation = 24
	make("UIGradient", stamp, "Dégradé", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.93, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	tween(stamp, 3.05, { Position = UDim2.fromScale(1.32, 0.5), BackgroundTransparency = 1 })
	self.shade = layer(canvas, "Voile", pitch, 0)
	make("UIGradient", self.shade, "Ombre", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.52, 0),
			NumberSequenceKeypoint.new(0.72, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	self.brand = layer(canvas, "Signature", pitch, 0)
	self.brand.Size = UDim2.fromOffset(350, 40)
	label(self.brand, "Nom", "PLEIN AXE", 48, 0, 290, 40, 25, heading, paper)
	self.logo = layer(canvas, "Logo", pitch, 0)
	self.logo.Size = UDim2.fromOffset(650, 300)
	local accent = layer(self.logo, "Bande", leaf, 1)
	accent.Position = UDim2.fromOffset(16, -43)
	accent.Size = UDim2.fromOffset(0, 4)
	accent.Rotation = 0
	tween(accent, 0.56, { Size = UDim2.fromOffset(60, 4) })
	local pre = label(self.logo, "Signature", "FOOTBALL    /    CENTRE DES RIVES", 92, -61, 561, 39, 19, mono, dim)
	pre.TextTransparency = 1
	tween(pre, 0.62, { TextTransparency = 0 })
	self.event = layer(canvas, "Départ", pitch, 0)
	self.event.Size = UDim2.fromOffset(700, 300)
	self.kicker = label(self.event, "Compétition", "", 0, 0, 680, 39, 23, mono, leaf)
	self.headline = label(self.event, "Titre", "", 0, 46, 646, 95, 71, display, paper)
	self.detail = label(self.event, "Détail", "", 0, 157, 610, 82, 27, heading, paper)
	self.detail.TextWrapped = true
	self.detail.TextYAlignment = Enum.TextYAlignment.Top
	self.welcome = layer(canvas, "Conseil", pitch, 0)
	self.welcome.Size = UDim2.fromOffset(636, 390)
	self.panelScale = make("UIScale", self.welcome, "Échelle", {})
	self.loading = layer(canvas, "Chargement", pitch, 0)
	self.status = label(self.loading, "Étape", "INITIALISATION", 0, 0, 540, 36, 19, mono, paper)
	self.amount = label(self.loading, "Progression", "0 %", 0, 0, 132, 36, 26, heading, leaf)
	self.amount.AnchorPoint, self.amount.Position, self.amount.TextXAlignment =
		Vector2.xAxis, UDim2.fromScale(1, 0), Enum.TextXAlignment.Right
	local track = layer(self.loading, "Barre", paper, 0.17)
	track.Size = UDim2.new(1, 0, 0, 5)
	track.Position = UDim2.fromOffset(0, 48)
	self.fill = layer(track, "Réalisé", leaf, 1)
	self.fill.Size = UDim2.fromScale(0, 1)
	gradient(self.fill, 0, { { 0, Color3.fromRGB(21, 179, 128) }, { 0.84, leaf }, { 1, paper } })
	self.hints = layer(canvas, "Astuces", pitch, 0)
	local bullet = layer(self.hints, "Repère", leaf, 1)
	bullet.Size, bullet.Position, bullet.Rotation = UDim2.fromOffset(7, 19), UDim2.fromOffset(4, 4), 17
	self.tip = label(self.hints, "Astuce", tips[1], 28, 0, 1000, 60, 21, body, dim)
	self.tip.TextWrapped = true
	self.tip.TextYAlignment = Enum.TextYAlignment.Top
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	self:setStage("Load")
	First:RemoveDefaultLoadingScreen()
	back:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if gui.Enabled then
			self:layout()
		end
	end)
	task.defer(drawBall, self.ball)
	if game:IsLoaded() then
		self:mark("game")
	else
		game.Loaded:Once(function()
			self:mark("game")
		end)
	end
	local logo = graphic(script.Parent.WordmarkData)
	for i, word in { "PLEIN", "AXE" } do
		local item
		if logo then
			item = make("ImageLabel", self.logo, word, {
				ImageContent = logo,
				ImageRectOffset = Vector2.new(0, (i - 1) * 226),
				ImageRectSize = Vector2.new(912, 226),
				BackgroundTransparency = 1,
				ImageTransparency = 1,
				Size = UDim2.fromOffset(538, 133),
				Position = UDim2.fromOffset(0, (i - 1) * 133),
			})
		else
			item = label(
				self.logo,
				word,
				word,
				0,
				85 * (i - 1),
				640,
				120,
				100,
				display,
				if i == 1 then paper else leaf
			)
			item.TextTransparency = 1
		end
		local position = item.Position
		item.Position -= UDim2.fromOffset(65 * i, 0)
		tween(
			item,
			0.30 + 0.11 * i,
			{ [if logo then "ImageTransparency" else "TextTransparency"] = 0, Position = position }
		)
	end
	self:mark("logo", logo ~= nil)
	self.ball.Rotation = -23
	tween(self.ball, 3.3, { Rotation = 4 })
end

function Opening:buildTip(icons, accept, play)
	local panel = self.welcome
	Input:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if self.stage == "Tip" then
			self:layout()
		end
	end)
	self.badge = icons.mount(self.event, "Pitch", 0, -3, 44, leaf)
	self.kicker.Position = UDim2.fromOffset(62, 0)
	local function icon(parent, name, x, y, size, color, alt)
		local item = icons.mount(parent, name, x, y, size, color)
		if item.ImageContent == Content.none then
			return label(parent, name .. "Texte", alt, x, y, size, size, 20, heading, color)
		end
		return item
	end
	icon(self.brand, "Pitch", 0, 2, 36, leaf, "//")
	self.tipPitch = icon(panel, "Pitch", 0, 0, 64, leaf, "//")
	self.tipPad = icon(panel, "Gamepad", 0, 0, 66, leaf, "A")
	self.tipKeys = icon(panel, "Keyboard", 91, 4, 58, paper, "K")
	label(panel, "Titre", "Avant le coup d’envoi", 0, 79, 655, 62, 43, heading, paper)
	label(panel, "Materiel", "COMMANDES", 182, 8, 303, 46, 19, mono, leaf)
	local quote = label(
		panel,
		"Message",
		"Pour profiter pleinement de PLEIN AXE, nous recommandons de jouer avec une manette. Le clavier et la souris restent entièrement compatibles.",
		0,
		154,
		590,
		115,
		25,
		body,
		dim
	)
	self.tipText, self.desktopTip = quote, quote.Text
	quote.TextWrapped, quote.TextYAlignment = true, Enum.TextYAlignment.Top
	local function button(name, x, w, color, opacity)
		local b = make("TextButton", panel, name, {
			Text = "",
			Size = UDim2.fromOffset(w, 64),
			Position = UDim2.fromOffset(x, 298),
			Selectable = false,
			BackgroundColor3 = color,
			BackgroundTransparency = opacity,
			BorderSizePixel = 0,
			AutoButtonColor = false,
		})
		make("UICorner", b, "Arrondi", { CornerRadius = UDim.new(0, 6) })
		return b
	end
	local yes = button("Continuer", 0, 234, leaf, 0)
	local hide = button("Masquer", 256, 360, paper, 1)
	label(yes, "Titre", "Continuer", 22, 0, 180, 64, 23, heading, pitch)
	icon(yes, "ArrowRight", 181, 18, 28, pitch, "›")
	local box = layer(hide, "Case", pitch, 0)
	box.Position, box.Size = UDim2.fromOffset(18, 20), UDim2.fromOffset(24, 24)
	make("UICorner", box, "Arrondi", { CornerRadius = UDim.new(0, 4) })
	local border = make("UIStroke", box, "Bord", { Color = dim, Thickness = 2 })
	local check = label(box, "Coche", "✓", 0, -1, 24, 24, 22, heading, leaf)
	check.TextXAlignment = Enum.TextXAlignment.Center
	check.Visible = false
	local option = label(hide, "Titre", "Ne plus afficher ce message", 56, 0, 299, 64, 21, body, dim)
	local function selectButton(choice)
		if self.stage ~= "Tip" or self.focus == choice then
			return
		end
		self.focus = choice
		local forward = choice == 1
		tween(yes, 0.12, { BackgroundColor3 = if forward then leaf else paper })
		tween(hide, 0.12, { BackgroundTransparency = if forward then 1 else 0.9 })
		option.TextColor3 = if forward then dim else paper
		border.Color = if forward and not check.Visible then dim else leaf

		if choice then
			play("focus")
		end
	end
	self.choose = selectButton
	self.press = function(choice)
		if self.stage ~= "Tip" or self.leaving then
			return
		end
		play("confirm")
		if choice == 2 then
			check.Visible = not check.Visible
			hide:SetAttribute("Checked", check.Visible)
			border.Color = if check.Visible then leaf else dim
		else
			self.leaving = true
			accept(check.Visible)
		end
	end
	for i, b in { yes, hide } do
		b.MouseEnter:Connect(function()
			selectButton(i)
		end)
		b.Activated:Connect(function()
			self.press(i)
		end)
	end
end

function Opening:ready()
	return count == total and (GuiService.ReducedMotionEnabled or os.clock() - self.completedAt >= 0.085)
end

function Opening:prompt()
	if self.progressTween then
		self.progressTween:Cancel()
	end
	self.fill.Size = UDim2.fromScale(count / total, 1)
	self:setStage("Tip")
	self.focus = 1
	tween(self.ball, 0.85, { Rotation = 11 })
	for _, v in self.welcome:GetDescendants() do
		if v:IsA("TextLabel") then
			v.TextTransparency = 1
			tween(v, 0.17, { TextTransparency = 0 })
		end
	end
	self.welcome.Continuer.BackgroundColor3 = leaf
	self.welcome.Position += UDim2.fromOffset(0, 14)
	tween(self.welcome, 0.22, { Position = self.welcome.Position - UDim2.fromOffset(0, 14) })
end

function Opening:transition(group, title, detail, angle)
	if self.stage ~= "Tip" and self.stage ~= "Load" then
		self.ball.Rotation = angle - 17
	end
	self.kicker.Text, self.headline.Text, self.detail.Text = group, title, detail
	self:setStage("Transition")
	if self.back.BackgroundTransparency > 0 then
		tween(self.back, 0.12, { BackgroundTransparency = 0 })
	end
	local destination = self.event.Position
	self.event.Position -= UDim2.fromOffset(44, 0)
	tween(self.event, 0.21, { Position = destination })
	tween(self.ball, 0.55, { Rotation = angle })
end

-- Fade the painted layers instead of rasterising a full-screen CanvasGroup.
function Opening:reveal(done)
	if self.stage == "Load" then
		self.gui:SetAttribute("ArrivalTime", os.clock() - self.started)
	end
	self.serial += 1
	self.stage = "Fade"
	self.gui:SetAttribute("Stage", "Fade")
	local reset = {}
	local function fade(item, key)
		local value = item[key]
		if value >= 1 then
			return
		end
		table.insert(reset, function()
			item[key] = value
		end)
		tween(item, 0.26, { [key] = 1 })
	end
	for _, item in self.back:GetDescendants() do
		if item:IsDescendantOf(self.welcome) and not self.welcome.Visible then
			continue
		end
		if item:IsA("GuiObject") then
			fade(item, "BackgroundTransparency")
		end
		if item:IsA("TextLabel") then
			fade(item, "TextTransparency")
		elseif item:IsA("ImageLabel") then
			fade(item, "ImageTransparency")
		elseif item:IsA("UIStroke") then
			fade(item, "Transparency")
		end
	end
	fade(self.back, "BackgroundTransparency")
	task.delay(if GuiService.ReducedMotionEnabled then 0 else 0.28, function()
		self.gui.Enabled = false
		self.logo:ClearAllChildren()
		self.stage = "Hidden"
		self.gui:SetAttribute("Stage", "Hidden")
		self.hints.Visible = false
		for _, restore in reset do
			restore()
		end
		done()
	end)
end

return Opening
