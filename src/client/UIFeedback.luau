local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Navigation = require(script.Parent.MenuNavigation)
local Theme = require(script.Parent.Theme)

local UIFeedback = {}
local timing = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local selectionImage = Instance.new("Frame")
selectionImage.BackgroundTransparency, selectionImage.Interactable = 1, false
local backActions = { Retour = true, Reprendre = true, Fermer = true, Annuler = true }

local function attach(button: GuiButton, cue)
	if button:GetAttribute("PleinAxeFeedback") then
		return
	end
	button:SetAttribute("PleinAxeFeedback", true)
	button.AutoButtonColor = false
	button.SelectionImageObject = selectionImage
	local tint = Instance.new("Frame")
	tint.Name = "Interaction"
	tint.Size = UDim2.fromScale(1, 1)
	tint.BackgroundColor3, tint.BackgroundTransparency = Theme.ice, 1
	tint.BorderSizePixel, tint.Interactable = 0, false
	tint.ZIndex, tint.Parent = button.ZIndex + 1, button
	local corner = Instance.new("UICorner")
	local shape = button:FindFirstChildOfClass("UICorner")
	corner.CornerRadius, corner.Parent = if shape then shape.CornerRadius else UDim.new(0, 5), tint
	local rim = Instance.new("UIStroke")
	rim.Color, rim.Transparency, rim.Thickness, rim.Parent = Theme.mint, 1, 2, tint
	local hovered, focused, pressed = false, false, false
	local tintTween, rimTween
	local function paint()
		if tintTween then
			tintTween:Cancel()
			rimTween:Cancel()
			tintTween, rimTween = nil, nil
		end
		local enabled = Navigation.canFocus(button)
		local fill = if enabled and pressed then 0.79 elseif enabled and (hovered or focused) then 0.92 else 1
		local edge = if enabled and focused then 0.03 elseif enabled and hovered then 0.58 else 1
		if GuiService.ReducedMotionEnabled or pressed then
			tint.BackgroundTransparency, rim.Transparency = fill, edge
		else
			tintTween = TweenService:Create(tint, timing, { BackgroundTransparency = fill })
			rimTween = TweenService:Create(rim, timing, { Transparency = edge })
			tintTween:Play()
			rimTween:Play()
		end
	end
	local function press()
		if not Navigation.canFocus(button) then
			return
		end
		pressed = true
		paint()
		task.delay(0.10, function()
			if button.Parent then
				pressed = false
				paint()
			end
		end)
	end
	button.MouseEnter:Connect(function()
		if hovered or UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
			return
		end
		hovered = true
		paint()
		if cue and Navigation.canFocus(button) then
			cue("hover", button)
		end
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		paint()
	end)
	button.SelectionGained:Connect(function()
		focused = true
		paint()
		if cue then
			cue("focus", button)
		end
	end)
	button.SelectionLost:Connect(function()
		focused = false
		paint()
	end)
	button:GetPropertyChangedSignal("Interactable"):Connect(paint)
	button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			press()
		end
	end)
	Navigation.onActivate(button, function()
		press()
		if cue then
			local kind = button:GetAttribute("PleinAxeCue")
				or (if backActions[button.Name] then "back" else "confirm")
			cue(kind, button)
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
		if control:IsA("GuiButton") then
			task.defer(function()
				if control:IsDescendantOf(root) then
					attach(control, cue)
				end
			end)
		end
	end)
end

return UIFeedback
