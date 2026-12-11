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
	focus.AnchorPoint, focus.Position = Vector2.new(1, 0.5), UDim2.new(1, -5, 0.5, 0)
	focus.Size = UDim2.fromOffset(0, 2)
	focus.Rotation = -16
	focus.BackgroundColor3, focus.BackgroundTransparency = Theme.mint, 0
	focus.BorderSizePixel, focus.Interactable = 0, false
	focus.ZIndex = button.ZIndex
	focus.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = caption
	local active, hovered, focused, destroyed = false, false, false, false
	local pressTimer: thread?
	local highlighted = false
	local targetScale, targetColor, targetWidth
	local scaleTween: Tween?, colorTween: Tween?, signalTween: Tween?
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
		local width = if clicked then 8 elseif highlighted then 15 else 0
		if width ~= targetWidth or immediate then
			targetWidth = width
			if signalTween then
				signalTween:Cancel()
				signalTween = nil
			end
			local target = UDim2.fromOffset(width, 2)
			if immediate or still then
				focus.Size = target
			else
				signalTween = TweenService:Create(focus, focusTiming, { Size = target })
				signalTween:Play()
			end
		end
		local color = if clicked
			then clickColor
			elseif highlighted then focusColor
			elseif active then Theme.mint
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
		if signalTween then
			signalTween:Cancel()
		end
	end)
	paint(true)
	return function(selected: boolean)
		active = selected
		paint()
	end
end

return MenuTextOption
