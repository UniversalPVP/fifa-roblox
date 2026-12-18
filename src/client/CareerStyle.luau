local Palette = require(script.Parent.MenuPalette)

local Style = {}
Style.headingFont = Palette.headline

function Style.round(instance: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

function Style.surface(frame: GuiObject, color: Color3)
	local rule = Instance.new("Frame")
	rule.Name = "FiletSuperieur"
	rule.BorderSizePixel = 0
	rule.BackgroundColor3, rule.BackgroundTransparency = Palette.rule, 0.63
	rule.Size = UDim2.new(1, 0, 0, 1)
	rule.Interactable = false
	rule.Parent = frame
	if color ~= Palette.rule then
		local marker = Instance.new("Frame")
		marker.Name = "Repere"
		marker.BorderSizePixel = 0
		marker.BackgroundColor3 = color
		marker.Size = UDim2.fromOffset(29, 2)
		marker.Interactable = false
		marker.Parent = frame
	end
end

function Style.action(control: TextButton, primary: boolean, role: string?)
	local buttonRole = role or (if primary then "primary" elseif control.Text == "" then "icon" else "secondary")
	control:SetAttribute("MenuButtonRole", buttonRole)
	control.FontFace = Palette.label
	control.TextSize = 16
	control.TextTruncate = Enum.TextTruncate.AtEnd
	control.TextColor3 = if primary then Palette.pine else Palette.paper
	Style.round(control, if buttonRole == "row" or buttonRole == "tab" then 4 else 5)
	control.AutoButtonColor = false
	control.BackgroundColor3 = if primary then Palette.signal else Palette.pine
	control.BackgroundTransparency = if primary
		then 0
		elseif buttonRole == "row" or buttonRole == "tab" then 0.9
		else 0.52
	control:SetAttribute("PleinAxeIdleTransparency", control.BackgroundTransparency)
	if not primary and buttonRole == "secondary" then
		local keyline = Instance.new("UIStroke")
		keyline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		keyline.Color, keyline.Transparency = Palette.rule, 0.83
		keyline.Parent = control
	end
end

return Style
