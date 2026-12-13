local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Interaction = require(script.Parent.MenuInteraction)
local Navigation = require(script.Parent.MenuNavigation)
local Palette = require(script.Parent.MenuPalette)

local UIFeedback = {}
local settle = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local selectionImage = Instance.new("Frame")
selectionImage.BackgroundTransparency, selectionImage.Interactable = 1, false
local backActions = {
	Retour = true,
	Reprendre = true,
	Fermer = true,
	Annuler = true,
	RetourPause = true,
	RetourAcademie = true,
}
local pressedButton: GuiButton?
local pressedInput: InputObject?
local active = {}

local function release(input: InputObject?)
	if pressedInput and (input == nil or pressedInput == input) then
		local state = active[pressedButton]
		pressedButton, pressedInput = nil, nil
		if state then
			state.paint(false)
		end
	end
end

local function hold(button: GuiButton, input: InputObject)
	local state = active[button]
	if not state or not Navigation.isAvailable(button) then
		return
	end
	if pressedButton ~= button then
		release()
	end
	pressedButton, pressedInput = button, input
	state.paint(true)
end

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonA and Navigation.isGamepad(input.UserInputType) then
		local selected = GuiService.SelectedObject
		if selected and selected:IsA("GuiButton") then
			hold(selected, input)
		end
	end
end)
UserInputService.InputEnded:Connect(release)
UserInputService.WindowFocusReleased:Connect(function()
	release()
end)

local function attach(button: GuiButton, cue)
	if button:GetAttribute("PleinAxeFeedback") then
		return
	end
	button:SetAttribute("PleinAxeFeedback", true)
	button.AutoButtonColor = false
	button.SelectionImageObject = selectionImage

	local role = button:GetAttribute("MenuButtonRole") or "secondary"
	local onPaper = button:GetAttribute("MenuButtonPaper") == true
	local shape = button:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	shape.CornerRadius = UDim.new(
		0,
		button:GetAttribute("MenuButtonRadius") or (if role == "icon" then 8 elseif role == "row" then 4 else 6)
	)
	shape.Parent = button
	local tint = Instance.new("Frame")
	tint.Name = "Interaction"
	tint.BackgroundColor3, tint.BackgroundTransparency = if onPaper then Palette.pine else Palette.paper, 1
	tint.BorderSizePixel, tint.Interactable = 0, false
	local padding = button:FindFirstChildOfClass("UIPadding")
	local left, right, top, bottom = 0, 0, 0, 0
	if padding then
		left, right = padding.PaddingLeft.Offset, padding.PaddingRight.Offset
		top, bottom = padding.PaddingTop.Offset, padding.PaddingBottom.Offset
	end
	tint.Position = UDim2.fromOffset(-left, -top)
	tint.Size = UDim2.new(1, left + right, 1, top + bottom)
	tint.ZIndex, tint.Parent = button.ZIndex + 1, button
	local tintCorner = Instance.new("UICorner")
	tintCorner.CornerRadius, tintCorner.Parent = shape.CornerRadius, tint
	local rim = Instance.new("UIStroke")
	rim.Color, rim.Transparency, rim.Thickness, rim.Parent = Palette.signal, 1, 2, tint
	local selection
	if role == "tab" then
		selection = Instance.new("Frame")
		selection.Name = "RepereActif"
		selection.AnchorPoint = Vector2.new(0.5, 1)
		selection.Position = UDim2.new(0.5, 0, 1, -3)
		selection.Size = UDim2.new(0.44, 0, 0, 2)
		selection.BackgroundColor3, selection.BorderSizePixel = Palette.signal, 0
		selection.Interactable, selection.ZIndex, selection.Parent = false, tint.ZIndex + 1, tint
	end

	local hovered, focused = false, false
	local pulse: thread?
	local fillTween: Tween?
	local rimTween: Tween?
	local function paint(immediate: boolean?)
		if fillTween then
			fillTween:Cancel()
			fillTween = nil
		end
		if rimTween then
			rimTween:Cancel()
			rimTween = nil
		end
		local enabled = button.Interactable
		local selected = button:GetAttribute("MenuButtonSelected") == true
		local pressed = pressedButton == button or pulse ~= nil
		local state = if not enabled
			then "disabled"
			elseif pressed then "pressed"
			elseif focused then "focus"
			elseif hovered then "hover"
			elseif selected then "selected"
			else "normal"
		button:SetAttribute("PleinAxeButtonState", state)
		if selection then
			selection.Visible = selected and enabled
		end
		local fill = if state == "pressed"
			then 0.74
			elseif state == "hover" then (if role == "icon" or role == "primary" then 0.84 else 0.90)
			elseif state == "focus" then 0.91
			elseif state == "selected" and role == "tab" then 0.93
			elseif state == "disabled" then 0.52
			else 1
		local stroke = if state == "focus" then 0 elseif state == "pressed" then 0.18 else 1
		tint.BackgroundColor3 = if state == "disabled"
			then (if onPaper then Palette.paper else Palette.pine)
			elseif state == "pressed" or (onPaper and role == "primary") then Palette.signal
			elseif onPaper then Palette.pine
			else Palette.paper
		if immediate or GuiService.ReducedMotionEnabled or state == "disabled" then
			tint.BackgroundTransparency, rim.Transparency = fill, stroke
		else
			fillTween = TweenService:Create(tint, settle, { BackgroundTransparency = fill })
			rimTween = TweenService:Create(rim, settle, { Transparency = stroke })
			fillTween:Play()
			rimTween:Play()
		end
	end

	active[button] = { paint = paint }
	Interaction.observe(button, function(isHovered, isFocused, reason)
		hovered, focused = isHovered, isFocused
		if not hovered and not focused then
			if pressedButton == button then
				pressedButton, pressedInput = nil, nil
			end
			if pulse then
				task.cancel(pulse)
				pulse = nil
			end
		end
		paint(reason ~= "hover" and reason ~= "focus" and reason ~= "leave")
		if cue and (reason == "hover" or reason == "focus") then
			cue(reason, button)
		end
	end)
	button:GetAttributeChangedSignal("MenuButtonSelected"):Connect(function()
		paint(true)
	end)
	button.InputBegan:Connect(function(input)
		if
			(
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			) and Interaction.useInput(input)
		then
			hold(button, input)
		end
	end)
	Navigation.onActivate(button, function()
		if pulse then
			task.cancel(pulse)
		end
		pulse = task.delay(0.085, function()
			pulse = nil
			paint(false)
		end)
		paint(true)
		if cue then
			local kind = button:GetAttribute("PleinAxeCue")
				or (if backActions[button.Name] then "back" else "confirm")
			cue(kind, button)
		end
	end)
	button.Destroying:Once(function()
		if pressedButton == button then
			pressedButton, pressedInput = nil, nil
		end
		active[button] = nil
		if pulse then
			task.cancel(pulse)
		end
		if fillTween then
			fillTween:Cancel()
		end
		if rimTween then
			rimTween:Cancel()
		end
	end)
end

function UIFeedback.watch(root: GuiObject, cue)
	for _, control in root:GetDescendants() do
		if control:IsA("GuiButton") then
			attach(control, cue)
		end
	end
	root.DescendantAdded:Connect(function(control)
		if control:IsA("GuiButton") and not control:GetAttribute("PleinAxeFeedback") then
			task.defer(function()
				if control:IsDescendantOf(root) then
					attach(control, cue)
				end
			end)
		end
	end)
end

return UIFeedback
