local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Theme = require(script.Parent.Theme)

local Style = {}
Style.headingFont = Font.new(Font.fromEnum(Enum.Font.Oswald).Family, Enum.FontWeight.Bold)
local hoverTime = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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
	local hovered, focused, current = false, false, nil
	local function update()
		if current then
			current:Cancel()
		end
		local color = if control.Interactable and (hovered or focused) then crisp else idle
		if GuiService.ReducedMotionEnabled then
			control.BackgroundColor3 = color
		else
			current = TweenService:Create(control, hoverTime, { BackgroundColor3 = color })
			current:Play()
		end
	end
	control.AutoButtonColor = false
	control.BackgroundColor3 = idle
	control.MouseEnter:Connect(function()
		hovered = true
		update()
	end)
	control.MouseLeave:Connect(function()
		hovered = false
		update()
	end)
	control.SelectionGained:Connect(function()
		focused = true
		update()
	end)
	control.SelectionLost:Connect(function()
		focused = false
		update()
	end)
end

return Style
