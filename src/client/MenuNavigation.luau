local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Theme = require(script.Parent.Theme)

local Navigation = {}
local actions = setmetatable({}, { __mode = "k" })
local suppressedActivations = setmetatable({}, { __mode = "k" })
local scrollTweens = setmetatable({}, { __mode = "k" })
local scrollTime = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local focusImage = Instance.new("Frame")
focusImage.Name = "RepereSelection"
focusImage.Size = UDim2.fromScale(1, 1)
focusImage.BackgroundTransparency = 1
focusImage.Interactable = false
local focusLine = Instance.new("Frame")
focusLine.AnchorPoint = Vector2.new(0, 0.5)
focusLine.Position = UDim2.new(0, 2, 0.5, 0)
focusLine.Size = UDim2.new(0, 2, 0.60, 0)
focusLine.BackgroundColor3 = Theme.mint
focusLine.BorderSizePixel = 0
focusLine.Interactable = false
focusLine.Parent = focusImage

function Navigation.isAvailable(button: GuiButton): boolean
	local ancestor: Instance? = button
	while ancestor do
		if ancestor:IsA("GuiObject") and (not ancestor.Visible or not ancestor.Interactable) then
			return false
		elseif ancestor:IsA("LayerCollector") then
			return ancestor.Enabled and ancestor.Parent ~= nil
		end
		ancestor = ancestor.Parent
	end
	return false
end

function Navigation.bind(button: GuiButton, handler: () -> ())
	actions[button] = { run = handler }
	button.SelectionImageObject = focusImage
	button.Activated:Connect(function(input)
		-- The menu routes keyboard confirmation explicitly. Roblox owns controller confirmation.
		if suppressedActivations[input] or input.UserInputType == Enum.UserInputType.Keyboard then
			return
		end
		if Navigation.isGamepad(input.UserInputType) and GuiService.SelectedObject ~= button then
			return
		end
		Navigation.activate(button, true)
	end)
	button.Destroying:Once(function()
		actions[button] = nil
	end)
end

function Navigation.suppressActivationFor(input: InputObject)
	suppressedActivations[input] = true
end

function Navigation.onActivate(button: GuiButton, feedback: () -> ())
	local action = actions[button]
	if action then
		action.feedback = feedback
	end
end

function Navigation.activate(button: GuiButton, native: boolean?)
	local action = actions[button]
	if action and (native or button.Selectable) and Navigation.isAvailable(button) then
		if action.feedback then
			action.feedback()
		end
		action.run()
	end
end

type FocusItem = {
	button: GuiButton,
	center: Vector2,
	halfSize: Vector2,
	order: number,
}

function Navigation.isGamepad(inputType: Enum.UserInputType?): boolean
	return string.sub((inputType or UserInputService:GetLastInputType()).Name, 1, 7) == "Gamepad"
end

function Navigation.canFocus(button: Instance?): boolean
	return button ~= nil and button:IsA("GuiButton") and button.Selectable and Navigation.isAvailable(button)
end

function Navigation.inScope(button: Instance?, scope: Instance): boolean
	return Navigation.canFocus(button) and button:IsDescendantOf(scope)
end

function Navigation.confine(scope: GuiObject)
	scope.SelectionGroup = true
	scope.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	scope.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	scope.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	scope.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
end

function Navigation.focus(button: GuiButton?, scope: Instance): boolean
	if not Navigation.inScope(button, scope) then
		return false
	end
	Navigation.reveal(button, true)
	GuiService.SelectedObject = button
	return true
end

function Navigation.linkRail(
	buttons: { GuiButton },
	focusForPage: (GuiButton, number) -> GuiButton?,
	railOnRight: boolean?,
	dock: boolean?
)
	local available = {}
	for index, button in buttons do
		if Navigation.canFocus(button) then
			table.insert(available, { button = button, index = index })
		else
			button.NextSelectionUp, button.NextSelectionDown, button.NextSelectionLeft, button.NextSelectionRight =
				nil, nil, nil, nil
		end
	end
	local count = #available
	for index, entry in available do
		local button = entry.button
		button.NextSelectionUp = available[(index - 2) % count + 1].button
		button.NextSelectionDown = available[index % count + 1].button
		local primary = focusForPage(button, entry.index)
		button.NextSelectionRight = if Navigation.canFocus(primary) then primary else button
		button.NextSelectionLeft = if railOnRight then button.NextSelectionRight else button
		if dock then
			button.NextSelectionLeft, button.NextSelectionRight, button.NextSelectionUp, button.NextSelectionDown =
				button.NextSelectionUp, button.NextSelectionDown, button.NextSelectionRight, button
		end
	end
end

local function canvasCenter(button: GuiButton, container: GuiObject): Vector2
	local center = button.AbsolutePosition + button.AbsoluteSize / 2
	local ancestor = button.Parent
	while ancestor and ancestor ~= container.Parent do
		if ancestor:IsA("ScrollingFrame") then
			-- Give scrolled rows stable geometry relative to controls outside the canvas.
			center += ancestor.CanvasPosition
		end
		ancestor = ancestor.Parent
	end
	return center
end

local function nearest(
	items: { FocusItem },
	from: FocusItem,
	horizontal: boolean,
	sign: number,
	fallback: GuiButton?
): GuiButton?
	local chosen, best = nil, math.huge
	local diagonal, diagonalScore = nil, math.huge
	for _, candidate in items do
		-- All four directions are axis-aligned. Avoid allocating vectors and
		-- dispatching three dot products per candidate in this quadratic loop.
		local dx = candidate.center.X - from.center.X
		local dy = candidate.center.Y - from.center.Y
		local forward = (if horizontal then dx else dy) * sign
		if forward <= 1 then
			continue
		end
		local lateral = math.abs(if horizontal then dy else dx)
		local shoulders = if horizontal
			then from.halfSize.Y + candidate.halfSize.Y
			else from.halfSize.X + candidate.halfSize.X
		local gap = math.max(0, lateral - shoulders)
		-- Prefer neighbors in the same row or column before reaching diagonally.
		local score = forward + lateral * 0.4 + gap * 2.4
		if gap > forward * 0.65 then
			if score < diagonalScore then
				diagonal, diagonalScore = candidate.button, score
			end
			continue
		end
		if score < best then
			chosen, best = candidate.button, score
		end
	end
	return chosen or fallback or diagonal
end

-- Call after layout and when a page rebuilds its controls. This owns the page's directional links.
-- Apply special-case links after this call if a control needs to override the spatial order.
function Navigation.linkContent(container: GuiObject, railTab: GuiButton?, railOnRight: boolean?): GuiButton?
	local items: { FocusItem } = {}
	for order, instance in container:GetDescendants() do
		if instance:IsA("GuiButton") and Navigation.canFocus(instance) then
			local size = instance.AbsoluteSize
			if size.X > 0 and size.Y > 0 then
				table.insert(items, {
					button = instance,
					center = canvasCenter(instance, container),
					halfSize = size / 2,
					order = order,
				})
			end
		end
	end
	table.sort(items, function(a, b)
		if a.center.Y ~= b.center.Y then
			return a.center.Y < b.center.Y
		elseif a.center.X ~= b.center.X then
			return a.center.X < b.center.X
		end
		return a.order < b.order
	end)
	local back = if Navigation.canFocus(railTab) then railTab else nil
	for _, item in items do
		local button = item.button
		button.NextSelectionUp = nearest(items, item, false, -1) or button
		button.NextSelectionDown = nearest(items, item, false, 1) or button
		button.NextSelectionLeft = nearest(items, item, true, -1, if railOnRight then nil else back) or button
		button.NextSelectionRight = nearest(items, item, true, 1, if railOnRight then back else nil) or button
	end
	return if items[1] then items[1].button else nil
end

local function revealAxis(leading: number, size: number, window: number): number
	if leading < 0 or size >= window then
		return leading
	end
	return math.max(0, leading + size - window)
end

function Navigation.reveal(button: GuiObject, beforeFocus: boolean?)
	local ancestor = button.Parent
	while ancestor do
		if ancestor:IsA("ScrollingFrame") and ancestor.ScrollingEnabled then
			local leading = button.AbsolutePosition - ancestor.AbsolutePosition
			local size, window = button.AbsoluteSize, ancestor.AbsoluteWindowSize
			local offset =
				Vector2.new(revealAxis(leading.X, size.X, window.X), revealAxis(leading.Y, size.Y, window.Y))
			local target = ancestor.CanvasPosition + offset
			local limit = ancestor.AbsoluteCanvasSize - window
			local position = Vector2.new(
				math.clamp(target.X, 0, math.max(0, limit.X)),
				math.clamp(target.Y, 0, math.max(0, limit.Y))
			)
			local pending = scrollTweens[ancestor]
			if pending then
				pending:Cancel()
				scrollTweens[ancestor] = nil
			end
			local outside = leading.X + size.X <= 0
				or leading.Y + size.Y <= 0
				or leading.X >= window.X
				or leading.Y >= window.Y
			if GuiService.ReducedMotionEnabled or (beforeFocus and outside) then
				ancestor.CanvasPosition = position
			elseif (position - ancestor.CanvasPosition).Magnitude > 1 then
				local tween = TweenService:Create(ancestor, scrollTime, { CanvasPosition = position })
				scrollTweens[ancestor] = tween
				tween:Play()
			end
		end
		ancestor = ancestor.Parent
	end
end

return Navigation
