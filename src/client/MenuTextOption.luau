local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Interaction = require(script.Parent.MenuInteraction)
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

GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	for _, paint in options do
		paint(true)
	end
end)

function MenuTextOption.attach(button: TextButton, cue, inset: number, marker: Frame): (boolean) -> ()
	button:SetAttribute("PleinAxeFeedback", true)
	button.AutoButtonColor = false
	button.BackgroundColor3 = Theme.raised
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
	caption.Position = UDim2.new(0, inset, 0.5, 0)
	caption.Size = UDim2.new(1 / hoverScale, -inset, 1, 0)
	caption.BackgroundTransparency = 1
	caption.BorderSizePixel = 0
	caption.FontFace, caption.TextSize, caption.Text = button.FontFace, button.TextSize, button.Text
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.TextTruncate = Enum.TextTruncate.AtEnd
	caption.ZIndex = button.ZIndex + 1
	caption.Parent = button
	local focus = Instance.new("Frame")
	focus.Name = "Focus"
	focus.Position = UDim2.new(1, -25, 0.5, 0)
	focus.Size = UDim2.fromOffset(12, 2)
	focus.BackgroundColor3, focus.BackgroundTransparency = Theme.mint, 0.12
	focus.BorderSizePixel, focus.Interactable = 0, false
	focus.ZIndex = button.ZIndex
	focus.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = caption
	local active, hovered, focused, destroyed = false, false, false, false
	local pressTimer: thread?
	local highlighted = false
	local targetScale, targetColor, targetShade
	local scaleTween: Tween?, colorTween: Tween?, shadeTween: Tween?
	local function paint(immediate: boolean?, sound: string?)
		local still = GuiService.ReducedMotionEnabled
		local hasFocus = hovered or focused
		local clicked = pressTimer ~= nil and Navigation.isAvailable(button)
		if hasFocus and not highlighted and sound and cue then
			cue(sound, button)
		end
		highlighted = hasFocus
		focus.Visible = highlighted
		marker.Visible = active
		local shade = if clicked then 0.19 elseif highlighted then 0.29 elseif active then 0.44 else 1
		if shade ~= targetShade or immediate then
			targetShade = shade
			if shadeTween then
				shadeTween:Cancel()
				shadeTween = nil
			end
			if immediate or still then
				button.BackgroundTransparency = shade
			else
				shadeTween = TweenService:Create(button, focusTiming, { BackgroundTransparency = shade })
				shadeTween:Play()
			end
		end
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
		if destroyed or not Navigation.canFocus(button) then
			return
		end
		if pressTimer then
			task.cancel(pressTimer)
		end
		pressTimer = task.delay(clickDuration, function()
			pressTimer = nil
			paint()
		end)
		paint(true)
	end

	options[button] = paint
	Navigation.onActivate(button, press)
	Interaction.observe(button, function(isHovered, isFocused, reason)
		hovered, focused = isHovered, isFocused
		if not hovered and not focused and pressTimer then
			task.cancel(pressTimer)
			pressTimer = nil
		end
		paint(reason == "clear", if reason == "hover" or reason == "focus" then reason else nil)
	end)
	button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			Interaction.useInput(input)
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
		if pressTimer then
			task.cancel(pressTimer)
		end
		if scaleTween then
			scaleTween:Cancel()
		end
		if colorTween then
			colorTween:Cancel()
		end
		if shadeTween then
			shadeTween:Cancel()
		end
	end)
	paint(true)
	return function(selected: boolean)
		active = selected
		paint()
	end
end

return MenuTextOption
