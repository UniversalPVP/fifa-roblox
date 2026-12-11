local Interaction = require(script.Parent.MenuInteraction)
local Theme = require(script.Parent.Theme)

local Style = {}
Style.headingFont = Font.new(Font.fromEnum(Enum.Font.Oswald).Family, Enum.FontWeight.Bold)

function Style.round(instance: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

function Style.surface(frame: Frame, color: Color3)
	Style.round(frame, 8)
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Transparency = color, 0.79
	edge.Parent = frame
end

function Style.action(control: TextButton, primary: boolean)
	Style.round(control, 6)
	local idle = if primary then Theme.mint else Theme.raised
	local crisp = if primary then idle:Lerp(Theme.ice, 0.25) else idle:Lerp(Theme.mint, 0.22)
	control.AutoButtonColor = false
	Interaction.tint(control, "BackgroundColor3", idle, crisp, true)
end

return Style
