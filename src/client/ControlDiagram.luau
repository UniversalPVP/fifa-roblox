-- The shell and all hit targets share a 700 x 355 design space. The same
-- EditableImage is rewritten on a device change, never for a key or a frame.
local UIS = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local Tween = game:GetService("TweenService")
local P = require(script.Parent.MenuPalette)
local Controls = require(game.ReplicatedStorage.PleinAxe.Controls)
local Actions = require(script.Parent.TouchActions)
local Layout = require(script.Parent.TouchLayout)
local Interaction = require(script.Parent.MenuInteraction)
local Diagram = {}
Diagram.__index = Diagram
local off = Color3.fromRGB(17, 34, 29)
local cap = Color3.fromRGB(44, 72, 61)
local highlight = Color3.fromRGB(108, 255, 164)
local function fill(self)
	local encoder = game:GetService("EncodingService")
	local data = require(script.Parent.ControlArt)[self.device]
	local size = Vector2.new(980, 497)
	local pixels =
		encoder:DecompressBuffer(encoder:Base64Decode(buffer.fromstring(data)), Enum.CompressionAlgorithm.Zstd)
	if not self.image then
		self.image = assert(game:GetService("AssetService"):CreateEditableImage({ Size = size }))
		self.shell.ImageContent = Content.fromObject(self.image)
	end
	self.image:WritePixelsBuffer(Vector2.zero, size, pixels)
end

local function paint(tile, instant)
	local b = tile.button
	local active = tile.held or tile.selected
	local base = if tile.held then highlight elseif tile.selected then P.turf elseif tile.bound then cap else off
	local hue = if tile.held
		then P.pine
		elseif tile.selected then P.signal
		elseif tile.bound then P.paper
		else P.rule
	tile.rim.Color = if tile.hot then P.paper elseif active then P.signal else P.rule
	tile.rim.Transparency = if tile.hot or active then 0 else 0.63
	tile.rim.Thickness = if tile.hot or active then 2 else 1
	local goal = {
		BackgroundColor3 = if tile.hot and not active then P.turf else base,
		TextColor3 = hue,
		BackgroundTransparency = if active or tile.hot then 0 else tile.fade or 0,
	}
	if tile.tween then
		tile.tween:Cancel()
		tile.tween = nil
	end
	if instant or Gui.ReducedMotionEnabled then
		for property, value in goal do
			b[property] = value
		end
	else
		tile.tween = Tween:Create(b, TweenInfo.new(0.103, Enum.EasingStyle.Quad), goal)
		tile.tween:Play()
	end
end

function Diagram:key(code, legend, x, y, w, h, r, sz)
	local b = self.make(self.layer, code, legend, x, y, w, h, function()
		self.pick(code)
	end, r, true)
	local tile = { button = b, rim = b.UIStroke }
	self.keys[code] = tile
	b.TextSize = sz or 18
	Interaction.observe(b, function(hover, focus)
		tile.hot = hover or focus
		paint(tile, false)
	end)
	b.InputBegan:Connect(function(t)
		if t.UserInputType == Enum.UserInputType.Touch then
			self.contacts[t] = code
			self:light(code, true)
		end
	end)
	return b
end

local function makeCaption(parent, name, x, y, width)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.TextColor3 = P.muted
	t.FontFace = P.label
	t.TextSize = 16
	t.RichText = true
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(width, 33)
	t.Parent = parent
	return t
end

local function keyboard(self)
	for i, code in { "MouseButton1", "MouseButton2", "MouseButton3" } do
		makeCaption(self.layer, code .. "Hint", (i - 1) * 232, 320, 230)
	end
	local extra = makeCaption(self.layer, "Autre", 0, 3, 700)
	extra.Text = ""
	extra.TextColor3 = P.signal
	local function row(y, items)
		local x = 18
		for _, k in items do
			local code, legend, w = if type(k) == "table" then k[1] else k, nil, 38
			if type(k) == "table" then
				legend, w = k[2], k[3] or w
			end
			self:key(code, legend or code, x, y, w, 42, 6, if legend and #legend > 3 then 13 else 17)
			x += w + 5
		end
	end
	local f = Controls.layout(self.settings) == "AZERTY"
	row(58, {
		{ "One", "1" },
		{ "Two", "2" },
		{ "Three", "3" },
		{ "Four", "4" },
		{ "Five", "5" },
		{ "Six", "6" },
		{ "Seven", "7" },
		{ "Eight", "8" },
		{ "Nine", "9" },
		{ "Zero", "0" },
		{ "Backspace", "Retour", 81 },
	})
	row(106, {
		{ "Tab", "Tab", 79 },
		if f then "A" else "Q",
		if f then "Z" else "W",
		"E",
		"R",
		"T",
		"Y",
		"U",
		"I",
		"O",
		"P",
	})
	row(154, {
		{ "CapsLock", "Verr.", 42 },
		if f then "Q" else "A",
		"S",
		"D",
		"F",
		"G",
		"H",
		"J",
		"K",
		"L",
		if f then "M" else { "Semicolon", ";" },
		{ "Return", "Ent.", 32 },
	})
	row(202, {
		{ "LeftShift", "Maj", 70 },
		if f then "W" else "Z",
		"X",
		"C",
		"V",
		"B",
		"N",
		if f then { "Comma", "," } else "M",
		{ "RightShift", "Maj", 42 },
		{ "Up", "↑" },
		{ "Slash", "/", 43 },
	})
	row(250, {
		{ "LeftControl", "Ctrl", 53 },
		{ "LeftAlt", "Alt", 49 },
		{ "Space", "Espace", 155 },
		{ "RightAlt", "Alt", 45 },
		{ "RightControl", "Ctrl", 48 },
		{ "Left", "←", 43 },
		{ "Down", "↓" },
		{ "Right", "→", 43 },
	})
	self:key("MouseButton1", "G", 570, 82, 42, 78, 19, 17)
	self:key("MouseButton2", "D", 638, 82, 42, 78, 19, 17)
	self:key("MouseButton3", "", 615, 98, 20, 45, 10)
end

local padLegend = {
	{ "ButtonY", "Triangle", "Y", 0, -36 },
	{ "ButtonB", "Circle", "B", 36, 0 },
	{ "ButtonA", "Cross", "A", 0, 36 },
	{ "ButtonX", "Square", "X", -36, 0 },
}
local function pad(self, ps)
	for _, side in { "L", "R" } do
		local left = side == "L"
		local x = if left then 210 else 490
		self:key("Button" .. side .. "2", if ps then side .. "2" else side .. "T", x - 34, 2, 68, 31, 9, 16)
		self:key("Button" .. side .. "1", if ps then side .. "1" else side .. "B", x - 46, 38, 92, 31, 9, 16)
		local sx, sy = if left then (if ps then 287 else 210) else 413, if left and not ps then 145 else 220
		self:key(
			if left then "Thumbstick1" else "Thumbstick2",
			if left then "G" else "D",
			sx - 34,
			sy - 34,
			68,
			68,
			34,
			22
		)
		self:key(
			"Button" .. side .. "3",
			if ps then side .. "3" else side .. "S",
			sx - 23,
			sy + 40,
			46,
			29,
			12,
			15
		)
	end
	self:key("ButtonSelect", if ps then "Pavé" else "Affichage", 302, 83, 96, 42, 9, 16)
	local dx, dy = if ps then 210 else 287, if ps then 145 else 220
	for _, a in
		{ { "Left", "←", -29, 0 }, { "Right", "→", 29, 0 }, { "Up", "↑", 0, -29 }, { "Down", "↓", 0, 29 } }
	do
		self:key("DPad" .. a[1], a[2], dx + a[3] - 14, dy + a[4] - 14, 28, 28, 6, 18)
	end
	for _, a in padLegend do
		local b = self:key(a[1], if ps then "" else a[3], 490 + a[4] - 17, 145 + a[5] - 17, 34, 34, 17, 20)
		if ps then
			local img = Instance.new("ImageLabel")
			img.Name = "Symbole"
			img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(0.88, 0.88)
			img.Position = UDim2.fromScale(0.06, 0.06)
			img.ScaleType = Enum.ScaleType.Fit
			img.Image = "rbxasset://textures/ui/Controls/PlayStationController/Button" .. a[2] .. "@2x.png"
			img.Parent = b
		end
	end
	for i, code in
		{ "ButtonL2", "ButtonL1", "Thumbstick1", "Thumbstick2", "ButtonY", "ButtonX", "ButtonB", "ButtonA" }
	do
		local x = if i <= 4 then 0 else 578
		local y = 45 + ((i - 1) % 4) * 67
		local t = Instance.new("TextLabel")
		t.Name = "Legende" .. code
		t.Position = UDim2.fromOffset(x, y)
		t.Size = UDim2.fromOffset(122, 50)
		t.FontFace = P.label
		t.TextSize = 15
		t.RichText = true
		t.BackgroundTransparency = 1
		t.TextColor3 = P.paper
		t.TextWrapped = true
		t.Parent = self.layer
		self.keys[code].legend = t
	end
end

function Diagram:refresh()
	local mobile = self.device == "touch"
	if mobile then
		local view = Vector2.new(660, 322)
		local m = Layout.compute(view, self.settings)
		self.set = Actions.resolve({
			phase = "Playing",
			selected = "H08",
			ownerId = if self.defence then "A03" else "H08",
			possession = if self.defence then "A" else "H",
		}, 0)
		for i = 0, 5 do
			local tile = self.keys[tostring(i)]
			local spec = Layout.slot(self.settings, math.max(i, 1))
			local size = if i == 0 then m.stick else spec[3] * m.scale
			local x = if i == 0 then m.left else view.X - m.right - m.width + spec[1] * m.scale - size * 0.5
			local y = if i == 0
				then view.Y - m.stickBottom - size
				else view.Y - m.bottom - m.height + spec[2] * m.scale - size * 0.5
			tile.button.Position = UDim2.fromOffset(20 + x, 17 + y)
			tile.button.Size = UDim2.fromOffset(size, size)
			local action = self.set[i]
			tile.button.Text = if i == 0 then "Joystick" else Actions.title(self.set, action)
			tile.button.TextSize = if size < 55 then 11 elseif size < 80 then 13 else 17
			tile.fade = 1 - m.opacity
			tile.action = action or "moveStick"
		end
	end
	for code, tile in self.keys do
		local device = if mobile
			then "touch"
			elseif code:find("^Mouse") then "mouse"
			elseif self.device == "keyboard" then "keyboard"
			else "gamepad"
		tile.device = device
		if not mobile then
			tile.action = Controls.resolve(self.settings, device, code)
		end
		tile.bound = tile.action ~= nil and not (device == "mouse" and self.settings.pcMode == 3)
		if device == "mouse" then
			self.layer[code .. "Hint"].Text = '<font color="#63fa95">'
				.. Controls.codeLabel(device, code)
				.. "</font>   "
				.. (
					if tile.bound
						then self.caption(tile.action)
						elseif self.settings.pcMode == 3 then "Inactif"
						else "Libre"
				)
		end
		if tile.legend then
			local title = self.caption(tile.action)
			local head = tile.button.Text
			if head == "" then
				for _, a in padLegend do
					if a[1] == code then
						head = ({ Circle = "Rond", Square = "Carré", Cross = "Croix", Triangle = "Triangle" })[a[2]]
					end
				end
			end
			tile.legend.Text = '<font color="#63fa95">' .. head .. "</font>\n" .. title
		end
		paint(tile, true)
	end
end

function Diagram:select(first, second)
	if self.device == "keyboard" then
		local other = self.layer.Autre
		other:SetAttribute(
			"Choix",
			if first and not self.keys[first] then Controls.codeLabel("keyboard", first) else ""
		)
		other.Text = other:GetAttribute("Choix")
	end
	for code, tile in self.keys do
		local on = code == first or code == second
		if tile.selected ~= on then
			tile.selected = on
			paint(tile, false)
		end
	end
end
function Diagram:light(code, on)
	local tile = self.keys[code]
	if
		not tile
		and self.device == "keyboard"
		and not code:find("^Button")
		and not code:find("^Thumb")
		and not code:find("^DPad")
	then
		local other = self.layer.Autre
		if on then
			other:SetAttribute("Physique", code)
			other.Text = Controls.codeLabel("keyboard", code)
		elseif other:GetAttribute("Physique") == code then
			other.Text = other:GetAttribute("Choix") or ""
		end
	end
	if not tile or tile.held == on then
		return
	end
	tile.held = on
	if on then
		tile.time = os.clock()
		paint(tile, true)
	else
		local time = tile.time
		if not time then
			return
		end
		task.delay(math.max(0, 0.15 - (os.clock() - time)), function()
			if tile.time == time and not tile.held and tile.button.Parent then
				paint(tile, false)
			end
		end)
	end
end
function Diagram:release()
	table.clear(self.contacts)
	if self.device == "keyboard" then
		self.layer.Autre.Text = self.layer.Autre:GetAttribute("Choix") or ""
	end
	for _, tile in self.keys do
		if tile.held then
			tile.time = nil
			tile.held = false
			paint(tile, true)
		end
	end
end

function Diagram:show(device, defence)
	local french = Controls.layout(self.settings)
	self.defence = defence
	if self.device ~= device or (device == "keyboard" and french ~= self.layout) then
		self:release()
		self.layer:ClearAllChildren()
		self.keys = {}
		self.device, self.layout = device, french
		local ok = pcall(fill, self)
		self.shell.Visible = ok
		if device == "keyboard" then
			keyboard(self)
		elseif device == "touch" then
			for i = 0, 5 do
				self:key(tostring(i), "", 0, 0, 50, 50, 90)
			end
		else
			pad(self, device == "PlayStation")
		end
	end
	self:refresh()
end

function Diagram.new(root, settings, make, pick, caption, visible)
	local shell = Instance.new("ImageLabel")
	shell.Name = "Silhouette"
	shell.Size = UDim2.fromScale(1, 1)
	shell.BackgroundTransparency = 1
	shell.Parent = root
	local layer = Instance.new("Frame")
	layer.Name = "Touches"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.Parent = root
	local self = setmetatable({
		settings = settings,
		shell = shell,
		layer = layer,
		make = make,
		pick = pick,
		caption = caption,
		contacts = {},
		keys = {},
	}, Diagram)
	local function input(t, on)
		local code = self.contacts[t]
		if code and not on then
			self.contacts[t] = nil
		end
		if t.UserInputType == Enum.UserInputType.Keyboard then
			code = Controls.letter(t.KeyCode.Name)
		elseif t.UserInputType.Name:find("^Gamepad") then
			code = t.KeyCode.Name
		elseif t.UserInputType.Name:find("^MouseButton") then
			code = t.UserInputType.Name
		end
		if code and (not on or visible()) then
			self:light(code, on)
		end
	end
	local connections = {
		UIS.InputBegan:Connect(function(t)
			input(t, true)
		end),
		UIS.InputEnded:Connect(function(t)
			input(t, false)
		end),
		UIS.InputChanged:Connect(function(t)
			if (t.KeyCode == Enum.KeyCode.Thumbstick1 or t.KeyCode == Enum.KeyCode.Thumbstick2) and visible() then
				local moving = Controls.get(settings, "gamepad", "moveStick") == t.KeyCode.Name
				self:light(t.KeyCode.Name, Controls.stick(settings, t.Position, moving).Magnitude > 0)
			end
		end),
		UIS.WindowFocusReleased:Connect(function()
			self:release()
		end),
		UIS.GamepadDisconnected:Connect(function()
			self:release()
		end),
	}
	root.Destroying:Once(function()
		for _, c in connections do
			c:Disconnect()
		end
		if self.image then
			self.image:Destroy()
		end
	end)
	return self
end
return Diagram
