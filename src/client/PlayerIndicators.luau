local Theme = require(script.Parent.Theme)

local PlayerIndicators = {}
PlayerIndicators.__index = PlayerIndicators

local function marker(parent, name, size)
	local f = Instance.new("Frame")
	f.Name, f.Size = name, UDim2.fromOffset(size.X, size.Y)
	f.AnchorPoint = Vector2.new(0.5, 1)
	f.BackgroundTransparency, f.Interactable = 1, false
	f.Visible, f.Parent = false, parent
	return f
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
	-- The overlay has no UIScale or automatic safe-area expansion. Its actual
	-- bounds and WorldToScreenPoint share the same origin even with a cutout.
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder = "RepèresJoueurs", 16
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
	gui.ClipToDeviceSafeArea = true
	gui.ResetOnSpawn, gui.Parent = false, parent
	local current = marker(gui, "JoueurContrôlé", Vector2.new(26, 20))
	local glyph = triangle(current)

	local upcoming = marker(gui, "ProchainJoueur", Vector2.new(18, 18))
	diamond(upcoming, "Fond", 7, Theme.ink, false)
	diamond(upcoming, "Repère", 5, Theme.ice, true)
	return setmetatable({ gui = gui, current = current, glyph = glyph, upcoming = upcoming }, PlayerIndicators)
end

local function mark(frame, model, view, origin, bounds)
	local head = model and model:FindFirstChild("Tête")
	local target = if head and head:IsA("BasePart") then head else model and model.PrimaryPart
	if not target then
		frame.Visible = false
		return
	end
	local point, onScreen = view:WorldToScreenPoint(target.Position)
	if not onScreen or point.Z <= 0 or bounds.X < 1 or bounds.Y < 1 then
		frame.Visible = false
		return
	end
	-- Project the radius along camera up. Projecting a world-Y offset also
	-- moves X toward the vanishing point near the wings and at close range.
	local radius = if target == head then target.Size.Y * 0.5 + 0.18 else 1.64
	local crown = view:WorldToScreenPoint(target.Position + view.CFrame.UpVector * radius)
	local x, y = point.X - origin.X, crown.Y - origin.Y
	frame.Position = UDim2.fromScale(x / bounds.X, y / bounds.Y)
	frame.Visible = true
	return point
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
			and not (state.academy and state.academy.intro and state.academy.lesson == "switch")
			and state.nextSelected ~= state.selected
			and not state.isPlayerCareer
		then camera:getModel(state.nextSelected)
		else nil
	local origin, bounds = self.gui.AbsolutePosition, self.gui.AbsoluteSize
	local first = mark(self.current, current, view, origin, bounds)
	local second = mark(self.upcoming, upcoming, view, origin, bounds)
	local size = if view then math.clamp(math.round(view.ViewportSize.Y / 45), 18, 23) else 18
	if self.glyph.TextSize ~= size then
		self.glyph.TextSize = size
	end
	if first and second and math.abs(first.X - second.X) < size and math.abs(first.Y - second.Y) < size then
		self.upcoming.Visible = false
	end
end

return PlayerIndicators
