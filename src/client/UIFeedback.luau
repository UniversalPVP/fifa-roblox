local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Interaction = require(script.Parent.MenuInteraction)
local Navigation = require(script.Parent.MenuNavigation)
local Theme = require(script.Parent.Theme)

local UIFeedback = {}
local timing = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local selectionImage = Instance.new("Frame")
selectionImage.BackgroundTransparency, selectionImage.Interactable = 1, false
local backActions = { Retour = true, Reprendre = true, Fermer = true, Annuler = true }

local function attach(button: GuiButton, cue, focusColor: Color3?)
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
	rim.Color, rim.Transparency, rim.Thickness, rim.Parent = focusColor or Theme.mint, 1, 2, tint
	local hovered, focused = false, false
	local pressTimer: thread?
	local tintTween: Tween?
	local rimTween: Tween?
	local function paint(immediate: boolean?)
		if tintTween then
			tintTween:Cancel()
			tintTween = nil
		end
		if rimTween then
			rimTween:Cancel()
			rimTween = nil
		end
		local enabled = Navigation.isAvailable(button)
		local pressed = pressTimer ~= nil
		local fill = if enabled and pressed then 0.79 elseif enabled and (hovered or focused) then 0.92 else 1
		local edge = if enabled and focused then 0.03 elseif enabled and hovered then 0.58 else 1
		if immediate or GuiService.ReducedMotionEnabled or pressed then
			tint.BackgroundTransparency, rim.Transparency = fill, edge
		else
			tintTween = TweenService:Create(tint, timing, { BackgroundTransparency = fill })
			rimTween = TweenService:Create(rim, timing, { Transparency = edge })
			tintTween:Play()
			rimTween:Play()
		end
	end
	local function press()
		if not Navigation.isAvailable(button) then
			return
		end
		if pressTimer then
			task.cancel(pressTimer)
		end
		pressTimer = task.delay(0.10, function()
			pressTimer = nil
			paint()
		end)
		paint(true)
	end
	Interaction.observe(button, function(isHovered, isFocused, reason)
		hovered, focused = isHovered, isFocused
		if not hovered and not focused and pressTimer then
			task.cancel(pressTimer)
			pressTimer = nil
		end
		paint(reason == nil or reason == "clear")
		if cue and (reason == "hover" or reason == "focus") then
			cue(reason, button)
		end
	end)
	button.Destroying:Once(function()
		if pressTimer then
			task.cancel(pressTimer)
		end
		if tintTween then
			tintTween:Cancel()
		end
		if rimTween then
			rimTween:Cancel()
		end
	end)
	button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			Interaction.useInput(input)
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

function UIFeedback.watch(root: GuiObject, cue, focusColor: Color3?)
	for _, control in root:GetDescendants() do
		if control:IsA("GuiButton") then
			attach(control, cue, focusColor)
		end
	end
	root.DescendantAdded:Connect(function(control)
		if control:IsA("GuiButton") then
			task.defer(function()
				if control:IsDescendantOf(root) then
					attach(control, cue, focusColor)
				end
			end)
		end
	end)
end

return UIFeedback
