local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)

local MenuTextOption = {}
local hoverScale = 1.04
local clickScale = 1.015
local clickDuration = 0.09
local scaleTiming = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local idleColor = Theme.gray:Lerp(Theme.ice, 0.25)
local hoverColor = Color3.new(1, 1, 1)
local clickColor = Theme.mint:Lerp(Theme.ice, 0.2)

local selectionImage = Instance.new("Frame")
selectionImage.Name = "SelectionTexte"
selectionImage.BackgroundTransparency = 1
selectionImage.BorderSizePixel = 0
selectionImage.Interactable = false

local options = {}

UserInputService.InputBegan:Connect(function(input)
	local key = input.KeyCode
	if key ~= Enum.KeyCode.Return and key ~= Enum.KeyCode.KeypadEnter and key ~= Enum.KeyCode.ButtonA then
		return
	end
	local option = options[GuiService.SelectedObject]
	if option and not UserInputService:GetFocusedTextBox() then
		option.click()
	end
end)

GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	for _, option in options do
		option.paint(true)
	end
end)

function MenuTextOption.attach(button: TextButton, cue): (boolean) -> ()
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.TextTransparency = 1
	button.TextStrokeTransparency = 1
	button.SelectionImageObject = selectionImage
	local edge = button:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Enabled = false
	end

	local caption = Instance.new("TextLabel")
	caption.Name = "Libelle"
	caption.Active, caption.Selectable, caption.Interactable = false, false, false
	caption.AnchorPoint = Vector2.new(0, 0.5)
	caption.Position = UDim2.fromScale(0, 0.5)
	caption.Size = UDim2.fromScale(1 / hoverScale, 1)
	caption.BackgroundTransparency = 1
	caption.BorderSizePixel = 0
	caption.FontFace = button.FontFace
	caption.Text = button.Text
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.TextTruncate = Enum.TextTruncate.AtEnd
	caption.ZIndex = button.ZIndex
	caption.Parent = button
	local focus = Instance.new("Frame")
	focus.Name = "Focus"
	focus.Position = UDim2.new(0, 0, 0.5, 15)
	focus.Size = UDim2.fromOffset(23, 1)
	focus.BackgroundColor3, focus.BackgroundTransparency = Theme.mint, 0.13
	focus.BorderSizePixel, focus.Interactable = 0, false
	focus.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = caption
	local active, hovered, clicked, destroyed = false, false, false, false
	local focused = GuiService.SelectedObject == button
	local clickNumber = 0
	local targetScale = 1
	local transition: Tween?
	local function paint(immediate: boolean?)
		local still = GuiService.ReducedMotionEnabled
		local highlighted = hovered or focused
		focus.Visible = highlighted and not active
		caption.TextSize = button.TextSize + (if active and not still then 1 else 0)
		caption.TextColor3 = if clicked
			then clickColor
			elseif highlighted then hoverColor
			elseif active then Theme.ice
			else idleColor
		local target = if still or not highlighted then 1 elseif clicked then clickScale else hoverScale
		if target == targetScale and not immediate then
			return
		end
		targetScale = target
		if transition then
			transition:Cancel()
			transition = nil
		end
		if still or immediate then
			scale.Scale = targetScale
		else
			transition = TweenService:Create(scale, scaleTiming, { Scale = targetScale })
			transition:Play()
		end
	end

	local function click()
		if destroyed or not button.Visible or not button.Interactable then
			return
		end
		clickNumber += 1
		local number = clickNumber
		clicked = true
		paint(true)
		task.delay(clickDuration, function()
			if not destroyed and clickNumber == number then
				clicked = false
				paint()
			end
		end)
	end

	options[button] = { paint = paint, click = click }
	button.MouseEnter:Connect(function()
		hovered = UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch
		if hovered and cue then
			cue("hover", button)
		end
		paint()
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		paint()
	end)
	button.SelectionGained:Connect(function()
		focused = true
		if cue then
			cue("focus", button)
		end
		paint()
	end)
	button.SelectionLost:Connect(function()
		focused = false
		paint()
	end)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			hovered = false
			click()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			click()
		end
	end)
	button.Activated:Connect(click)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		caption.Text = button.Text
	end)
	button.Destroying:Once(function()
		destroyed = true
		options[button] = nil
		if transition then
			transition:Cancel()
		end
	end)
	paint(true)
	return function(selected: boolean)
		active = selected
		paint()
	end
end

return MenuTextOption
