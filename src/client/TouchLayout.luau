-- All distances are in the ScreenGui's device safe area, not hardware pixels.
local Air = require(script.Parent.OnAir)
local Layout = {}
local sizes = { 0.88, 1, 1.14 }
local opacity = { 0.36, 0.56, 0.78 }
local presets = {
	{ 0, 0 }, -- low
	{ 0.26, 0.25 },
	{ 0.31, 1 }, -- high
	{ 1, 0.42 }, -- toward the centre
	{ 0, 0.50 }, -- toward the outside
}
Layout.slots = {
	{ 101, 124, 68 }, -- pass
	{ 175, 43, 66 }, -- shot
	{ 30, 81, 60 }, -- cross
	{ 92, 33, 60 }, -- through
	{ 188, 123, 72 }, -- sprint
}
function Layout.slot(settings, index)
	local order = settings.touchOrder or "12345"
	return Layout.slots[tonumber(order:sub(index, index))] or Layout.slots[index]
end

function Layout.compute(view, settings)
	local preset = presets[settings.touchPosition or 2]
	local hud, margin, top = Air.metrics(view)
	local w, h = view.X, view.Y
	-- Keep 83 px of free-kick instructions, a gutter and the lower margin clear.
	local available = h - top - 83 - 8 - 12
	local maxSize = math.min((w - 32) / 342, available / 164, 1.42)
	local size = math.clamp(
		math.min(math.max(w / 520, 0.90), h / 386, 1.20) * sizes[settings.touchSize or 2],
		0.74,
		math.max(0.74, maxSize)
	)
	local width, height, stick = 226 * size, 164 * size, 116 * size
	local slack = math.max(0, w - width - stick - 30)
	local maxInset = math.min(slack * 0.48, math.clamp(w * 0.074, 20, 85))
	local x = math.floor(9 + maxInset * preset[1])
	local left = x + math.min(10, slack * 0.04)
	local slot = math.ceil(40 * hud) + 16
	local up = math.floor(math.min(68, math.max(0, available - height), h * 0.13) * preset[2])
	local bottom = if w - x - width < margin + 217 * hud + 6 then slot + up else 12 + up
	local stickBottom = math.max(slot, math.floor(height * 0.29)) + up
	return {
		scale = size,
		width = width,
		height = height,
		right = x,
		bottom = bottom,
		stick = stick,
		left = left,
		stickBottom = stickBottom,
		opacity = opacity[settings.touchOpacity or 2],
	}
end

return Layout
