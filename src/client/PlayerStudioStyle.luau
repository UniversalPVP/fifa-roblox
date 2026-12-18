-- Workshop only. Keep the existing action targets, focus graph and controller feedback.
local P = require(script.Parent.MenuPalette)
local Icons = require(script.Parent.MenuIcons)
local Style = require(script.Parent.CareerStyle)
local Look = {}
local glass = Color3.fromRGB(6, 28, 21)

local function rim(gui, color, transparency)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color, edge.Transparency, edge.Thickness = color, transparency, 1
	edge.Parent = gui
end

local function control(button, radius, color, alpha)
	local edge = button:FindFirstChildOfClass("UIStroke")
	if edge then
		edge:Destroy()
	end
	button:SetAttribute("MenuButtonRadius", radius)
	button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, radius)
	button.BackgroundColor3, button.BackgroundTransparency = color or P.pine, alpha or 1
	button:SetAttribute("PleinAxeIdleTransparency", button.BackgroundTransparency)
end

local function iconAt(button, name, size, offset, color)
	local icon = Icons.mount(button, name, 0, 0, size, color)
	icon.AnchorPoint = Vector2.new(if offset >= 0 then 0 else 1, 0.5)
	icon.Position = UDim2.new(if offset >= 0 then 0 else 1, offset, 0.5, 0)
	return icon
end

local function surface(gui)
	Style.round(gui, 9)
	rim(gui, P.muted, 0.78)
end

function Look.build(s, frame)
	local bg = s.backdrop
	bg.BackgroundColor3 = glass
	bg.Interactable = false
	Style.round(bg, 10)
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(137, 175, 161))
	shade.Rotation = 96
	shade.Parent = bg

	s.panel.BackgroundTransparency = 1
	s.panel.FiletSuperieur.Visible = false
	s.panel.Repere.Visible = false
	for _, tab in s.tabs do
		control(tab, 5)
	end
	for i, r in s.rows do
		control(r.plus, 17)
		control(r.minus, 17)
		r.label.TextSize = 16
		r.value.TextSize = 15
		r.line.BackgroundTransparency = 0.88
		r.lineBar.BackgroundTransparency = 0.45
		Style.round(r.lineBar, 3)
		Style.round(r.fill, 3)
		r.dot.Size = UDim2.fromOffset(14, 14)
		r.dot:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
		rim(r.dot, P.pine, 0.35)
		rim(r.swatch, P.paper, 0.58)
		if i == 5 then
			r.line.Visible = false
		end
	end
	for _, b in s.actions do
		control(b, 4, P.slate, 0.5)
	end
	local rule = frame(s.panel, "Separation", P.rule, 0.72)
	rule.Interactable = false
	s.tabRule = rule
	rule.Position = UDim2.fromOffset(24, 90)
	rule.Size = UDim2.new(1, -48, 0, 1)
	for _, entry in { { s.preset, "Player" }, { s.dice, "Shuffle" }, { s.default, "Refresh" } } do
		local b = entry[1]
		control(b, 6, P.slate, 0.28)
		iconAt(b, entry[2], 17, 14, P.muted)
		b.TextSize = 15
	end
	control(s.done, 6, P.signal, 0)
	iconAt(s.done, "Check", 20, -17, P.pine)
	control(s.cancel, 6, P.slate, 0.6)
	s.cancel.TextColor3 = P.muted
	s.tools.BackgroundTransparency = 1
	s.bar.BackgroundColor3 = glass
	s.bar.Interactable = false
	surface(s.bar)
	s.lines = {}
	for i = 1, 2 do
		local f = Instance.new("Frame")
		f.Name = "Division" .. i
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 0.73
		f.BackgroundColor3 = P.muted
		f.Parent = s.bar
		f.Interactable = false
		s.lines[i] = f
	end
	for _, entry in
		{ { s.left, "Refresh" }, { s.right, "RotateRight" }, { s.out, "ZoomOut" }, { s.into, "ZoomIn" } }
	do
		local b = entry[1]
		control(b, 17)
		Icons.center(b, entry[2], 20, P.paper)
	end
	control(s.zoom, 16)
	s.zoom.TextColor3 = P.signal
	s.zoom.TextSize = 15
	for _, pair in { { s.kit, "Shirt" }, { s.action, "Play" } } do
		local b = pair[1]
		control(b, 8, glass, 0.08)
		rim(b, P.muted, 0.78)
		iconAt(b, pair[2], 19, 14, P.signal)
		iconAt(b, "ChevronRight", 15, -10, P.muted)
		b.TextSize = 15
	end
end

function Look.layout(s, compact, w)
	local place = s.place
	local space = if compact then w - 230 else w - 18
	local barWidth = math.min(294, space)
	local x = math.round((space - barWidth) / 2)
	place(s.tools, 9, if compact then 37 else s.ui.previewPanel.Size.Y.Offset - 91, space, 86)
	place(s.bar, x, 0, barWidth, 39)
	for i, b in { s.left, s.out, s.zoom, s.into, s.right } do
		local margin = ({ 4, 55, 96, barWidth - 94, barWidth - 46 })[i]
		place(b, x + margin, 2, if i == 3 then barWidth - 192 elseif i == 1 or i == 5 then 42 else 39, 35)
	end
	place(s.lines[1], 50, 11, 1, 17)
	place(s.lines[2], barWidth - 51, 11, 1, 17)
	local half = (space - 10) / 2
	place(s.kit, 0, 47, half, 38)
	place(s.action, half + 10, 47, half, 38)
end
return Look
