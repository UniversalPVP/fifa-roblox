local Interaction = require(script.Parent.MenuInteraction)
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

function Style.action(control: TextButton, primary: boolean)
	local heading = control.Text ~= "‹" and control.Text ~= "›" and control.Text ~= "+"
	control.FontFace = Palette.label
	control.TextSize = if heading then 16 else control.TextSize
	control.TextColor3 = if primary then Palette.pine else Palette.paper
	Style.round(control, 2)
	local idle = if primary then Palette.signal else Palette.pine
	local crisp = if primary then idle:Lerp(Palette.paper, 0.16) else idle:Lerp(Palette.rule, 0.29)
	control.AutoButtonColor = false
	control.BackgroundTransparency = if primary then 0 else 0.43
	control:SetAttribute("PleinAxeIdleTransparency", control.BackgroundTransparency)
	if not primary then
		local keyline = Instance.new("UIStroke")
		keyline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		keyline.Color, keyline.Transparency = Palette.rule, 0.7
		keyline.Parent = control
	end
	Interaction.tint(control, "BackgroundColor3", idle, crisp, true)
end

return Style
