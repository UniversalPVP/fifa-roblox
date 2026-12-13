-- Shared TV graphics. Pixel coordinates are in the ScreenGui's device safe area.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)

local OnAir = {
	base = Color3.fromRGB(6, 23, 26),
	raised = Color3.fromRGB(18, 45, 46),
	time = Color3.fromRGB(11, 36, 39),
	paper = Color3.fromRGB(250, 253, 248),
	soft = Color3.fromRGB(188, 210, 207),
	key = Theme.mint,
	bold = Font.fromEnum(Enum.Font.GothamBold),
	medium = Font.fromEnum(Enum.Font.GothamMedium),
	condensed = Theme.display,
}
local fast = TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

function OnAir.metrics(view)
	local compact = view.Y < 525 or view.X < 720
	local width = if compact then view.X - 82 else view.X - 110
	local fit = math.min(width / 400, view.Y / 510)
	local scale = math.clamp(if compact then fit else math.min(view.X / 1210, view.Y / 734), 0.60, 1.30)
	local margin = if compact then 10 else math.floor(math.clamp(view.X * 0.026, 18, 62))
	local inset = GuiService:GetGuiInset()
	local top = math.max(inset.Y + (if compact then 1 else 7), math.floor(view.Y * 0.065))
	return scale, margin, top, if compact then 11 else math.floor(math.clamp(view.Y * 0.039, 18, 58))
end

function OnAir.touchScale(view)
	return math.clamp(math.min((view.X - 46) / 361, view.Y / 397), 0.73, 1)
end

function OnAir.block(parent, name, x, y, w, h, tint, alpha)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3, f.BackgroundTransparency = tint or OnAir.base, alpha or 0
	f.BorderSizePixel, f.Interactable = 0, false
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.Parent = parent
	return f
end

function OnAir.sign(parent, x, y, tint)
	for i = 0, 1 do
		local stroke = OnAir.block(parent, "Axe" .. i, x + i * 8, y, 5, 18, tint)
		stroke.Rotation = 20
	end
end

-- Sweep an opaque leading edge over a compact group on a change of event.
-- The score clock and counters can change every packet without restarting this.
function OnAir.reveal(group, key)
	local previous = group:GetAttribute("EventKey")
	if previous == key then
		return
	end
	group:SetAttribute("EventKey", key)
	local gradient = group:FindFirstChild("Volet")
	if not gradient then
		gradient = Instance.new("UIGradient")
		gradient.Name = "Volet"
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.78, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = group
	end
	-- A tween on the same property supersedes the earlier one.
	local target = { Offset = Vector2.new(1, 0) }
	if GuiService.ReducedMotionEnabled or not key then
		TweenService:Create(gradient, TweenInfo.new(0), target):Play()
		return
	end
	gradient.Offset = Vector2.new(-0.88, 0)
	TweenService:Create(gradient, fast, target):Play()
end

function OnAir.minute(seconds, half)
	local time = math.max(0, seconds or 0)
	local limit = ({ 45, 90, 105, 120 })[half or 1] or 120
	local minute = math.floor(time / 60) + 1
	if minute > limit then
		return string.format("%d+%d′", limit, minute - limit)
	end
	return tostring(minute) .. "′"
end

return table.freeze(OnAir)
