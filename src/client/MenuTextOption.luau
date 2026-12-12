local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Interaction = require(script.Parent.MenuInteraction)
local Navigation = require(script.Parent.MenuNavigation)
local Palette = require(script.Parent.MenuPalette)

local MenuTextOption = {}
local hoverScale = 1.04
local pressDuration = 0.095
local move = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local pressMove = TweenInfo.new(0.075, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local states = {
	normal = { text = Palette.muted, icon = Palette.muted, fill = 1, outline = 1 },
	hover = { text = Palette.paper, icon = Palette.paper, fill = 0.92, outline = 1 },
	focus = { text = Palette.paper, icon = Palette.paper, fill = 0.79, outline = 0.28 },
	selected = { text = Palette.signal, icon = Palette.signal, fill = 0.84, outline = 1 },
	pressed = { text = Palette.paper, icon = Palette.paper, fill = 0.78, outline = 0.14 },
	disabled = { text = Palette.muted, icon = Palette.muted, fill = 1, outline = 1 },
}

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
	button.BackgroundColor3 = Palette.signal
	-- A wash that fades along the rail, independent of the label and hit area.
	local wash = Instance.new("UIGradient")
	wash.Name = "Élan"
	wash.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.65, 0.69),
		NumberSequenceKeypoint.new(1, 0.96),
	})
	wash.Parent = button
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.TextTransparency = 1
	button.TextStrokeTransparency = 1
	button.SelectionImageObject = selectionImage
	local edge = button:FindFirstChildOfClass("UIStroke")
	if not edge then
		edge = Instance.new("UIStroke")
		edge.Parent = button
	end
	edge.ApplyStrokeMode, edge.Thickness = Enum.ApplyStrokeMode.Border, 1
	edge.Color, edge.Transparency = Palette.signal, 1
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0, 5)
	end
	local icon = button:FindFirstChildWhichIsA("ImageLabel")

	local caption = Instance.new("TextLabel")
	caption.Name = "Libelle"
	caption.Active, caption.Selectable, caption.Interactable = false, false, false
	caption.AnchorPoint = Vector2.new(0, 0.5)
	caption.Position = UDim2.new(0, inset, 0.5, 0)
	caption.Size = UDim2.new(1 / hoverScale, -inset - 12, 1, 0)
	caption.BackgroundTransparency = 1
	caption.BorderSizePixel = 0
	caption.FontFace, caption.TextSize, caption.Text = button.FontFace, button.TextSize, button.Text
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.TextTruncate = Enum.TextTruncate.AtEnd
	caption.ZIndex = button.ZIndex + 1
	caption.Parent = button
	local focus = Instance.new("Frame")
	focus.Name = "Focus"
	focus.AnchorPoint, focus.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0)
	focus.Size = UDim2.fromOffset(0, 2)
	focus.BackgroundColor3, focus.BackgroundTransparency = Palette.signal, 0
	focus.BorderSizePixel, focus.Interactable = 0, false
	focus.ZIndex = button.ZIndex
	focus.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = caption
	local active, hovered, focused = false, false, false
	local pressTimer: thread?
	local tweens: { Tween } = {}
	local lastState: string?
	local function cancelMotion()
		for _, tween in tweens do
			tween:Cancel()
		end
		table.clear(tweens)
	end
	local function cancelPress()
		if pressTimer then
			task.cancel(pressTimer)
			pressTimer = nil
		end
	end
	local function paint(immediate: boolean?)
		local enabled = Navigation.canFocus(button)
		local highlighted = enabled and (hovered or focused)
		local state = if not enabled
			then "disabled"
			elseif pressTimer then "pressed"
			elseif focused then "focus"
			elseif hovered then "hover"
			elseif active then "selected"
			else "normal"
		focus.Visible = highlighted
		marker.Visible = active and enabled
		if not immediate and state == lastState then
			return
		end
		lastState = state
		button:SetAttribute("PleinAxeButtonState", state)
		cancelMotion()
		local style = states[state]
		local still = GuiService.ReducedMotionEnabled
		local timing = if state == "pressed" then pressMove else move
		local function apply(object: Instance, goals)
			if immediate or still then
				for property, value in goals do
					object[property] = value
				end
			else
				local tween = TweenService:Create(object, timing, goals)
				table.insert(tweens, tween)
				tween:Play()
			end
		end
		apply(button, { BackgroundTransparency = style.fill })
		apply(edge, { Transparency = style.outline })
		apply(caption, {
			TextColor3 = style.text,
			TextTransparency = if enabled then 0 else 0.48,
		})
		if icon then
			apply(icon, { ImageColor3 = style.icon, ImageTransparency = if enabled then 0 else 0.48 })
		end
		apply(scale, {
			Scale = if still then 1 elseif state == "pressed" then 0.985 elseif highlighted then hoverScale else 1,
		})
		apply(focus, {
			Size = UDim2.fromOffset(if focused then 12 elseif hovered then 8 else 0, 2),
			BackgroundColor3 = if focused then Palette.signal else Palette.paper,
		})
	end

	local function press()
		if not Navigation.canFocus(button) then
			return
		end
		cancelPress()
		pressTimer = task.delay(pressDuration, function()
			pressTimer = nil
			paint()
		end)
		paint()
	end

	options[button] = paint
	Navigation.onActivate(button, press)
	Interaction.observe(button, function(isHovered, isFocused, reason)
		local wasHighlighted = hovered or focused
		hovered, focused = isHovered, isFocused
		if not hovered and not focused then
			cancelPress()
		end
		if not wasHighlighted and (hovered or focused) and cue and (reason == "hover" or reason == "focus") then
			cue(reason, button)
		end
		paint(reason == "clear" or reason == "availability" or reason == nil)
	end)
	button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			if Interaction.useInput(input) then
				press()
			end
		end
	end)
	button:GetPropertyChangedSignal("Text"):Connect(function()
		caption.Text = button.Text
	end)
	button:GetPropertyChangedSignal("TextSize"):Connect(function()
		caption.TextSize = button.TextSize
	end)
	button.Destroying:Once(function()
		options[button] = nil
		cancelPress()
		cancelMotion()
	end)
	return function(selected: boolean)
		active = selected
		paint()
	end
end

return MenuTextOption
