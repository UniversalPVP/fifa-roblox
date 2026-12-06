local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Controls = require(ReplicatedStorage.PleinAxe.Controls)
local Theme = require(script.Parent.Theme)

local ControlGlyphs = {}
local faceXbox = { ButtonA = "A", ButtonB = "B", ButtonX = "X", ButtonY = "Y" }
local facePlayStation = { ButtonA = "×", ButtonB = "○", ButtonX = "□", ButtonY = "△" }
local faceColors = {
	ButtonA = Color3.fromRGB(130, 226, 151),
	ButtonB = Color3.fromRGB(255, 155, 151),
	ButtonX = Color3.fromRGB(148, 193, 252),
	ButtonY = Color3.fromRGB(249, 218, 112),
}
local xbox = {
	ButtonL1 = "LB",
	ButtonL2 = "LT",
	ButtonL3 = "LS",
	ButtonR1 = "RB",
	ButtonR2 = "RT",
	ButtonR3 = "RS",
	ButtonStart = "☰",
	ButtonSelect = "▣",
}
local playStation = {
	ButtonL1 = "L1",
	ButtonL2 = "L2",
	ButtonL3 = "L3",
	ButtonR1 = "R1",
	ButtonR2 = "R2",
	ButtonR3 = "R3",
	ButtonStart = "☰",
	ButtonSelect = "▣",
}
local dpad = { DPadUp = { 11, 3 }, DPadDown = { 11, 17 }, DPadLeft = { 4, 10 }, DPadRight = { 18, 10 } }
local shortKeys = {
	LeftShift = "MAJ G.",
	RightShift = "MAJ D.",
	LeftControl = "CTRL G.",
	RightControl = "CTRL D.",
	LeftAlt = "ALT G.",
	RightAlt = "ALT D.",
	Up = "↑",
	Down = "↓",
	Left = "←",
	Right = "→",
	Tab = "TAB",
	Return = "ENTRÉE",
	Backspace = "RETOUR",
	Space = "ESPACE",
}

local function tile(parent, x, y, width, height, color, radius)
	local result = Instance.new("Frame")
	result.Position, result.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
	result.BackgroundColor3, result.BorderSizePixel = color, 0
	result.Active, result.Interactable = false, false
	if radius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = result
	end
	result.Parent = parent
	return result
end

local function outline(parent, hue)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Transparency = hue, 0.28
	stroke.Parent = parent
end

local function glyphText(parent, text, color, size)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Active, label.Interactable = 1, false, false
	label.Size, label.Text = UDim2.fromScale(1, 1), text
	label.Font, label.TextColor3, label.TextSize = Enum.Font.GothamBold, color, size
	label.Parent = parent
end

local function icon(parent, code, device, family)
	if device == "mouse" then
		local body = tile(parent, 0, 0, 19, 24, Theme.ink, 7)
		outline(body, Theme.gray)
		if code == "MouseButton3" then
			tile(body, 8, 3, 3, 8, Theme.mint, 2)
		else
			tile(body, if code == "MouseButton1" then 3 else 11, 3, 5, 8, Theme.mint, 2)
			tile(body, 9, 0, 1, 12, Theme.line)
		end
		tile(body, 2, 12, 15, 1, Theme.line)
		return body
	end
	if device == "gamepad" then
		local ps = family == "PlayStation"
		local face = (if ps then facePlayStation else faceXbox)[code]
		if face then
			local cap = tile(parent, 0, 0, 25, 25, Theme.ink, 13)
			outline(cap, faceColors[code])
			glyphText(cap, face, faceColors[code], if ps then 17 else 13)
			return cap
		end
		if dpad[code] then
			local cross = tile(parent, 0, 0, 29, 25, Theme.ink, 4)
			tile(cross, 11, 3, 7, 21, Theme.gray, 2)
			tile(cross, 4, 10, 21, 7, Theme.gray, 2)
			tile(cross, dpad[code][1], dpad[code][2], 7, 7, Theme.mint, 2)
			return cross
		end
		if code == "Thumbstick1" or code == "Thumbstick2" then
			local cap = tile(parent, 0, 0, 25, 25, Theme.ink, 13)
			outline(cap, Theme.gray)
			local stick = tile(cap, 5, 5, 15, 15, Theme.raised, 8)
			outline(stick, Theme.mint)
			glyphText(stick, if code == "Thumbstick1" then "G" else "D", Theme.ice, 9)
			return cap
		end
		local cap = tile(parent, 0, 0, 34, 22, Theme.ink, 5)
		outline(cap, Theme.gray)
		glyphText(cap, (if ps then playStation else xbox)[code] or "–", Theme.ice, 12)
		return cap
	end
	local key = shortKeys[code] or Controls.codeLabel(device, code)
	local cap = tile(parent, 0, 0, math.clamp(18 + #key * 5, 25, 91), 23, Theme.ink, 4)
	outline(cap, Theme.gray)
	glyphText(cap, key, Theme.ice, if #key > 9 then 10 else 11)
	return cap
end

function ControlGlyphs.show(parent: GuiObject, settings, device: string, action: string)
	parent:ClearAllChildren()
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment, layout.VerticalAlignment =
		Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	local code, alternate, separator = Controls.glyphs(settings, device, action)
	if not code then
		glyphText(tile(parent, 0, 0, 25, 23, Theme.raised, 4), "—", Theme.gray, 11)
		return
	end
	icon(parent, code, device, settings.glyphFamily).LayoutOrder = 1
	if alternate then
		local join = tile(parent, 0, 0, 8, 23, Theme.ink)
		join.LayoutOrder, join.BackgroundTransparency = 2, 1
		glyphText(join, separator or "/", Theme.gray, 12)
		icon(parent, alternate, device, settings.glyphFamily).LayoutOrder = 3
	end
end

return ControlGlyphs
