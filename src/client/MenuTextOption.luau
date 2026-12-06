local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Navigation = require(script.Parent.MenuNavigation)
local Theme = require(script.Parent.Theme)

local MenuTextOption = {}
local hoverScale = 1.04
local clickScale = 1.015
local touchScale = 0.985
local clickDuration = 0.085
local focusTiming = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local idleColor = Theme.gray:Lerp(Theme.ice, 0.28)
local focusColor = Color3.new(1, 1, 1)
local clickColor = Theme.mint:Lerp(Theme.ice, 0.48)

local selectionImage = Instance.new("Frame")
selectionImage.Name = "SelectionTexte"
selectionImage.BackgroundTransparency = 1
selectionImage.BorderSizePixel = 0
selectionImage.Interactable = false

local options = {}

local function pointerMode(): boolean
	local inputType = UserInputService:GetLastInputType()
	return inputType ~= Enum.UserInputType.Touch
		and inputType ~= Enum.UserInputType.Keyboard
		and not Navigation.isGamepad(inputType)
end

UserInputService.InputBegan:Connect(function(input)
	local key = input.KeyCode
	if key ~= Enum.KeyCode.Return and key ~= Enum.KeyCode.KeypadEnter and key ~= Enum.KeyCode.ButtonA then
		return
	end
	local option = options[GuiService.SelectedObject]
	if option and not UserInputService:GetFocusedTextBox() then
		option.press()
	end
end)

UserInputService.LastInputTypeChanged:Connect(function()
	local cue = if pointerMode() then "hover" else nil
	for _, option in options do
		option.paint(false, cue)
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
	caption.FontFace, caption.TextSize, caption.Text = button.FontFace, button.TextSize, button.Text
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.TextTruncate = Enum.TextTruncate.AtEnd
	caption.ZIndex = button.ZIndex
	caption.Parent = button
	local focus = Instance.new("Frame")
	focus.Name = "Focus"
	focus.Position = UDim2.new(0, 0, 1, -3)
	focus.Size = UDim2.fromOffset(23, 1)
	focus.BackgroundColor3, focus.BackgroundTransparency = Theme.mint, 0.12
	focus.BorderSizePixel, focus.Interactable = 0, false
	focus.ZIndex = button.ZIndex
	focus.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = caption
	local active, hovered, clicked, destroyed = false, false, false, false
	local highlighted = false
	local targetScale, targetColor
	local scaleTween: Tween?, colorTween: Tween?
	local function paint(immediate: boolean?, sound: string?)
		local still = GuiService.ReducedMotionEnabled
		local hasFocus = if pointerMode()
			then hovered
			else GuiService.SelectedObject == button
				and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch
		hasFocus = hasFocus and Navigation.canFocus(button)
		if hasFocus and not highlighted and sound and cue then
			cue(sound, button)
		end
		highlighted = hasFocus
		focus.Visible = highlighted and not active
		local color = if clicked
			then clickColor
			elseif highlighted then focusColor
			elseif active then Theme.ice
			else idleColor
		if color ~= targetColor or immediate then
			targetColor = color
			if colorTween then
				colorTween:Cancel()
			end
			if immediate or still then
				caption.TextColor3 = color
				colorTween = nil
			else
				colorTween = TweenService:Create(caption, focusTiming, { TextColor3 = color })
				colorTween:Play()
			end
		end
		local size = if still
			then 1
			elseif clicked then (if highlighted then clickScale else touchScale)
			elseif highlighted then hoverScale
			else 1
		if size ~= targetScale or immediate then
			targetScale = size
			if scaleTween then
				scaleTween:Cancel()
			end
			if immediate or still then
				scale.Scale = size
				scaleTween = nil
			else
				scaleTween = TweenService:Create(scale, focusTiming, { Scale = size })
				scaleTween:Play()
			end
		end
	end

	local function press()
		if destroyed or clicked or not Navigation.canFocus(button) then
			return
		end
		clicked = true
		paint(true)
		task.delay(clickDuration, function()
			if not destroyed then
				clicked = false
				paint()
			end
		end)
	end

	options[button] = { paint = paint, press = press }
	button.MouseEnter:Connect(function()
		if not hovered and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
			hovered = true
			paint(false, if pointerMode() then "hover" else nil)
		end
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		paint()
	end)
	button.SelectionGained:Connect(function()
		paint(false, "focus")
	end)
	button.SelectionLost:Connect(function()
		paint()
	end)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			hovered = false
			press()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			press()
		end
	end)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		caption.Text = button.Text
	end)
	button:GetPropertyChangedSignal("TextSize"):Connect(function()
		caption.TextSize = button.TextSize
	end)
	button.Destroying:Once(function()
		destroyed = true
		options[button] = nil
		if scaleTween then
			scaleTween:Cancel()
		end
		if colorTween then
			colorTween:Cancel()
		end
	end)
	paint(true)
	return function(selected: boolean)
		active = selected
		paint()
	end
end

return MenuTextOption
