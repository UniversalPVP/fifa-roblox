local Interaction = require(script.Parent.MenuInteraction)
local Theme = require(script.Parent.Theme)

local Style = {}
Style.headingFont = Font.new(Font.fromEnum(Enum.Font.Oswald).Family, Enum.FontWeight.Bold)

function Style.round(instance: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

function Style.surface(frame: GuiObject, color: Color3)
	local rule = Instance.new("Frame")
	rule.Name = "FiletSuperieur"
	rule.BorderSizePixel = 0
	rule.BackgroundColor3, rule.BackgroundTransparency = color, 0.43
	rule.Size = UDim2.new(1, 0, 0, 1)
	rule.Interactable = false
	rule.Parent = frame
end

function Style.action(control: TextButton, primary: boolean)
	local heading = control.Text ~= "‹" and control.Text ~= "›" and control.Text ~= "+"
	control.FontFace = if heading then Style.headingFont else Font.fromEnum(Enum.Font.GothamBold)
	control.TextSize = if heading then 19 else control.TextSize
	Style.round(control, if primary then 3 else 2)
	local idle = if primary then Theme.mint else Theme.panel
	local crisp = if primary then idle:Lerp(Theme.ice, 0.20) else idle:Lerp(Theme.mint, 0.15)
	control.AutoButtonColor = false
	control.BackgroundTransparency = if primary then 0 else 0.28
	Interaction.tint(control, "BackgroundColor3", idle, crisp, true)
end

return Style
