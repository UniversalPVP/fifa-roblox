local Theme = require(script.Parent.Theme)

local PlayerIndicators = {}
PlayerIndicators.__index = PlayerIndicators

local function marker(parent, name, size: Vector2)
	local result = Instance.new("Frame")
	result.Name, result.Size = name, UDim2.fromOffset(size.X, size.Y)
	result.AnchorPoint = Vector2.new(0.5, 1)
	result.BackgroundTransparency, result.Interactable = 1, false
	result.Visible, result.Parent = false, parent
	return result
end

local function triangle(parent)
	local glyph = Instance.new("TextLabel")
	glyph.Name, glyph.Text = "Pointe", "▼"
	glyph.Size, glyph.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	glyph.Font, glyph.TextSize = Enum.Font.GothamBold, 19
	glyph.TextColor3 = Theme.mint
	glyph.Parent = parent
	local outline = Instance.new("UIStroke")
	outline.Color, outline.Thickness, outline.Parent = Theme.ink, 1.3, glyph
	return glyph
end

local function diamond(parent, name: string, width: number, color: Color3, hollow: boolean)
	local shape = Instance.new("Frame")
	shape.Name = name
	shape.AnchorPoint = Vector2.new(0.5, 0.5)
	shape.Position = UDim2.fromScale(0.5, 0.5)
	shape.Size = UDim2.fromOffset(width, width)
	shape.BackgroundColor3, shape.BorderSizePixel, shape.Rotation = color, 0, 45
	shape.BackgroundTransparency = if hollow then 1 else 0.30
	shape.Parent = parent
	if hollow then
		local outline = Instance.new("UIStroke")
		outline.Color, outline.Thickness, outline.Parent = color, 1.3, shape
	end
end

function PlayerIndicators.new(parent)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder = "RepèresJoueurs", 16
	gui.IgnoreGuiInset, gui.ScreenInsets = true, Enum.ScreenInsets.DeviceSafeInsets
	gui.ResetOnSpawn, gui.Parent = false, parent
	local current = marker(gui, "JoueurContrôlé", Vector2.new(26, 20))
	local glyph = triangle(current)

	local upcoming = marker(gui, "ProchainJoueur", Vector2.new(18, 18))
	diamond(upcoming, "Fond", 7, Theme.ink, false)
	diamond(upcoming, "Repère", 5, Theme.ice, true)
	return setmetatable({ current = current, glyph = glyph, upcoming = upcoming }, PlayerIndicators)
end

local function mark(frame: Frame, model, view: Camera)
	local head = model and model:FindFirstChild("Tête")
	local target = if head and head:IsA("BasePart") then head else model and model.PrimaryPart
	if not target then
		frame.Visible = false
		return
	end
	local height = if target == head then 0.44 else 1.64
	local point, onScreen = view:WorldToViewportPoint(target.Position + Vector3.yAxis * height)
	frame.Visible = onScreen and point.Z > 0
	if frame.Visible then
		frame.Position = UDim2.fromOffset(math.round(point.X), math.round(point.Y))
		return point
	end
end

function PlayerIndicators:update(state, camera)
	local view = workspace.CurrentCamera
	local visible = view ~= nil
		and not camera.replaying
		and state.isHost ~= false
		and (not state.scene or state.phase == "Playing")
	local live = visible and state.phase == "Playing" and not (state.academy and state.academy.phase ~= "Active")
	local restart = state.restart
	local takingRestart = visible
		and restart
		and restart.ready
		and (restart.canTake or (restart.aim and restart.aim.defending))
	local shootout = visible and state.phase == "Shootout"
	local current = if live or takingRestart or shootout then camera:getModel(state.selected) else nil
	local upcoming = if live
			and state.nextSelected ~= state.selected
			and not state.isPlayerCareer
		then camera:getModel(state.nextSelected)
		else nil
	if view then
		local first = mark(self.current, current, view)
		local second = mark(self.upcoming, upcoming, view)
		local size = math.clamp(math.round(view.ViewportSize.Y / 45), 18, 24)
		if self.glyph.TextSize ~= size then
			self.glyph.TextSize = size
		end
		if first and second and math.abs(first.X - second.X) < size and math.abs(first.Y - second.Y) < size then
			self.upcoming.Visible = false
		end
	else
		self.current.Visible, self.upcoming.Visible = false, false
	end
end

return PlayerIndicators
