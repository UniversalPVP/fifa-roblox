local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Controls = require(ReplicatedStorage.PleinAxe.Controls)
local MenuIcons = require(script.Parent.MenuIcons)
local MenuPalette = require(script.Parent.MenuPalette)
local Theme = require(script.Parent.Theme)

local ControlGlyphs = {}
local textureRoot = "rbxasset://textures/ui/Controls/"
local desktopDevice = "keyboard"
local xbox = {
	ButtonA = "A",
	ButtonB = "B",
	ButtonX = "X",
	ButtonY = "Y",
	ButtonL1 = "LB",
	ButtonL2 = "LT",
	ButtonL3 = "LS",
	ButtonR1 = "RB",
	ButtonR2 = "RT",
	ButtonR3 = "RS",
	ButtonStart = "Menu",
	ButtonSelect = "Affichage",
}
local playStation = {
	ButtonA = "Croix",
	ButtonB = "Rond",
	ButtonX = "Carré",
	ButtonY = "Triangle",
	ButtonL1 = "L1",
	ButtonL2 = "L2",
	ButtonL3 = "L3",
	ButtonR1 = "R1",
	ButtonR2 = "R2",
	ButtonR3 = "R3",
	ButtonStart = "Options",
	ButtonSelect = "Pavé tactile",
}
local xboxAssetNames = {
	ButtonL1 = "ButtonLB",
	ButtonL2 = "ButtonLT",
	ButtonL3 = "ButtonLS",
	ButtonR1 = "ButtonRB",
	ButtonR2 = "ButtonRT",
	ButtonR3 = "ButtonRS",
}
local playStationAssetNames = {
	ButtonA = "ButtonCross",
	ButtonB = "ButtonCircle",
	ButtonX = "ButtonSquare",
	ButtonY = "ButtonTriangle",
	ButtonStart = "PS5/ButtonOptions",
	ButtonSelect = "PS5/ButtonTouchpad",
}
local keyboardImages = {
	LeftShift = "shift",
	RightShift = "shift",
	Tab = "tab",
	Return = "return",
	KeypadEnter = "return",
	Backspace = "backspace",
	Space = "spacebar",
}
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
local mouseIcons = {
	MouseButton1 = "MouseLeft",
	MouseButton2 = "MouseRight",
	MouseButton3 = "MouseMiddle",
	MouseWheel = "MouseWheel",
}

function ControlGlyphs.family(settings): string
	if settings.glyphFamily == "PlayStation" or settings.glyphFamily == "Xbox" then
		return settings.glyphFamily
	end
	return if UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA) == "ButtonCross"
		then "PlayStation"
		else "Xbox"
end

function ControlGlyphs.activeDevice(): string
	local preferred = UserInputService.PreferredInput
	local recent = UserInputService:GetLastInputType().Name
	-- A connected but idle pad can be the last event after changing devices.
	-- Use the same input family as the on-screen joystick and set-piece controls.
	if preferred == Enum.PreferredInput.Gamepad then
		return "gamepad"
	elseif preferred == Enum.PreferredInput.Touch then
		return "touch"
	elseif recent:find("^MouseButton") or recent == "MouseWheel" then
		desktopDevice = "mouse"
	elseif recent == "Keyboard" then
		desktopDevice = "keyboard"
	end
	return desktopDevice
end

local function displayedBinding(settings, device, action, allowFallback)
	if allowFallback and (device == "keyboard" or device == "mouse") then
		local mouse = Controls.get(settings, "mouse", action)
		device = if mouse
				and settings.pcMode ~= 3
				and (action == "pass" or action == "shoot" or device == "mouse")
			then "mouse"
			else "keyboard"
	end
	local code, alternate, separator = Controls.glyphs(settings, device, action)
	if not code and device == "mouse" and allowFallback then
		device = "keyboard"
		code, alternate, separator = Controls.glyphs(settings, device, action)
	end
	return device, code, alternate, separator
end

function ControlGlyphs.label(settings, device: string, action: string, exactDevice: boolean?): string
	if device == "touch" then
		return Controls.label(settings, device, action)
	end
	local actual, code, alternate, separator = displayedBinding(settings, device, action, not exactDevice)
	if not code then
		return "—"
	end
	local names = if ControlGlyphs.family(settings) == "PlayStation" then playStation else xbox
	local function textFor(key)
		return (if actual == "gamepad" then names[key] else nil) or Controls.codeLabel(actual, key)
	end
	return if alternate
		then textFor(code) .. " " .. (separator or "/") .. " " .. textFor(alternate)
		else textFor(code)
end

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

local function texture(parent, path, width, height)
	local result = Instance.new("ImageLabel")
	result.Name = "Pictogramme"
	result.Size, result.BackgroundTransparency = UDim2.fromOffset(width, height), 1
	result.Active, result.Selectable, result.Interactable = false, false, false
	result.ScaleType, result.Image = Enum.ScaleType.Fit, path
	result.ZIndex = parent.ZIndex
	result.Parent = parent
	return result
end

local function icon(parent, code, device, settings, menu: boolean?)
	if device == "mouse" then
		if menu then
			return MenuIcons.mount(parent, mouseIcons[code] or "Mouse", 0, 0, 25, MenuPalette.paper)
		end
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
		local ps = ControlGlyphs.family(settings) == "PlayStation"
		local key = Enum.KeyCode[code]
		-- Studio's generic controller mixes A/B with L2/R2. Match the menu's reported family.
		local native = if not menu
				and settings.glyphFamily ~= "Xbox"
				and settings.glyphFamily ~= "PlayStation"
				and key
			then UserInputService:GetImageForKeyCode(key)
			else ""
		if native == "" then
			local filename = (if ps then playStationAssetNames[code] else xboxAssetNames[code]) or code
			native = textureRoot
				.. (if ps then "PlayStationController/" else "XboxController/")
				.. filename
				.. (if menu then "@2x.png" else ".png")
		end
		local result = texture(parent, native, 33, 25)
		result.Name = code
		return result
	end
	local keyImage = keyboardImages[code]
	if keyImage then
		local width = if code == "Space" then 55 elseif code == "Tab" then 31 else 37
		local result = texture(parent, textureRoot .. keyImage .. ".png", width, 23)
		result.Name = code
		return result
	end
	local key = shortKeys[code] or Controls.codeLabel(device, code)
	local cap = tile(parent, 0, 0, math.clamp(18 + #key * 5, 25, 91), 23, Theme.ink, 4)
	outline(cap, Theme.gray)
	glyphText(cap, key, Theme.ice, if #key > 9 then 10 else 11)
	return cap
end

function ControlGlyphs.show(
	parent: GuiObject,
	settings,
	device: string,
	action: string,
	exactDevice: boolean?,
	menu: boolean?
)
	parent:ClearAllChildren()
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment, layout.VerticalAlignment =
		Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	local actual, code, alternate, separator = displayedBinding(settings, device, action, not exactDevice)
	if not code then
		glyphText(tile(parent, 0, 0, 25, 23, Theme.raised, 4), "—", Theme.gray, 11)
		return
	end
	icon(parent, code, actual, settings, menu).LayoutOrder = 1
	if alternate then
		local join = tile(parent, 0, 0, 8, 23, Theme.ink)
		join.LayoutOrder, join.BackgroundTransparency = 2, 1
		glyphText(join, separator or "/", Theme.gray, 12)
		icon(parent, alternate, actual, settings, menu).LayoutOrder = 3
	end
end

return ControlGlyphs
