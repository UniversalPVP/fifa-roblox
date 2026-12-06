local Theme = require(script.Parent.Theme)

local PlayerIndicators = {}
PlayerIndicators.__index = PlayerIndicators

local function billboard(parent, name)
	local result = Instance.new("BillboardGui")
	result.Name, result.Size = name, UDim2.fromOffset(23, 16)
	result.StudsOffsetWorldSpace = Vector3.yAxis * 2.45
	result.AlwaysOnTop, result.MaxDistance = true, 225
	result.Enabled, result.Parent = false, parent
	return result
end

function PlayerIndicators.new(parent)
	local current = billboard(parent, "JoueurContrôlé")
	for row = 1, 7 do
		local edge = Instance.new("Frame")
		edge.AnchorPoint = Vector2.new(0.5, 0)
		edge.Position = UDim2.new(0.5, 0, 0, row + 2)
		edge.Size = UDim2.fromOffset(17 - row * 2, 1)
		edge.BackgroundColor3, edge.BorderSizePixel = Theme.mint, 0
		edge.Parent = current
	end
	local upcoming = billboard(parent, "ProchainJoueur")
	local diamond = Instance.new("Frame")
	diamond.AnchorPoint = Vector2.new(0.5, 0.5)
	diamond.Position = UDim2.fromScale(0.5, 0.5)
	diamond.Size = UDim2.fromOffset(8, 8)
	diamond.Rotation, diamond.BackgroundTransparency = 45, 1
	diamond.Parent = upcoming
	local outline = Instance.new("UIStroke")
	outline.Color, outline.Transparency, outline.Thickness = Theme.ice, 0.42, 1.4
	outline.Parent = diamond
	return setmetatable({ current = current, upcoming = upcoming }, PlayerIndicators)
end

function PlayerIndicators:update(state, camera)
	local live = state.phase == "Playing" and not camera.replaying and state.isHost ~= false
	local current = if live then camera:getModel(state.selected) else nil
	local upcoming = if live and not state.isPlayerCareer then camera:getModel(state.nextSelected) else nil
	self.current.Adornee = current and current.PrimaryPart
	self.upcoming.Adornee = upcoming and upcoming.PrimaryPart
	self.current.Enabled = self.current.Adornee ~= nil
	self.upcoming.Enabled = self.upcoming.Adornee ~= nil
end

return PlayerIndicators
