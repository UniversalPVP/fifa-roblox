-- Keep the same buttons, bindings and selection when the device rotates.
local Palette = require(script.Parent.MenuPalette)
local Rail = {}
local compact = {
	Match = "Match",
	Career = "Manager",
	PlayerCareer = "Joueur",
	Tactics = "Équipe",
	Academy = "Exercices",
	Settings = "Réglages",
}

function Rail.layout(ui, dock, scale, width, left, height, first, row, railWidth, font)
	local bar = ui.menuRail
	local h = math.ceil(math.clamp(0.134 * height * scale, 54, 72) / scale)
	local bottom = height - h - math.ceil(6 / scale)
	bar.Position = UDim2.fromOffset(left, if dock then bottom else first)
	bar.Size = UDim2.fromOffset(if dock then width else railWidth, if dock then h else #ui.railRows * row - 8)
	bar.BackgroundColor3 = Palette.pine
	bar.BackgroundTransparency = if dock then 0.10 else 1
	bar.Separation.Visible = not dock
	local slot = width / #ui.railButtons
	local px = math.clamp(math.floor(slot * scale / 5.25), 10, 14)
	local index = 0
	for i, button in ui.railRows do
		if button.Name == "SecondeRubrique" then
			button.Visible = not dock
			button.TextSize = 14
			button.Position = UDim2.fromOffset(0, (i - 1) * row)
			button.Size = UDim2.fromOffset(railWidth, row - 8)
			continue
		end
		local icon = button:FindFirstChildWhichIsA("ImageLabel")
		local label, mark = button.Libelle, button.OngletActif
		button.TextSize = font
		button["Élan"].Rotation = if dock then 90 else 0
		if dock then
			button.Position = UDim2.fromOffset(index * slot, 0)
			button.Size = UDim2.fromOffset(slot, h)
			label.AnchorPoint, label.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.72)
			label.Size = UDim2.fromScale(0.95, 0.42)
			label.Text, label.TextSize = compact[button.Name], math.ceil(px / scale)
			label.TextXAlignment = Enum.TextXAlignment.Center
			local size = math.round(h * 0.35)
			icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.31)
			icon.Size = UDim2.fromOffset(size, size)
			mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0)
			mark.Size = UDim2.new(0.48, 0, 0, math.ceil(2 / scale))
		else
			button.Position = UDim2.fromOffset(0, (i - 1) * row)
			button.Size = UDim2.fromOffset(railWidth, row - 8)
			label.AnchorPoint, label.Position = Vector2.new(0, 0.5), UDim2.new(0, 42, 0.5, 0)
			label.Size = UDim2.new(1 / 1.04, -54, 1, 0)
			label.Text, label.TextSize = button.Text, font
			label.TextXAlignment = Enum.TextXAlignment.Left
			icon.AnchorPoint, icon.Position = Vector2.new(0, 0.5), UDim2.new(0, 8, 0.5, 0)
			icon.Size = UDim2.fromOffset(20, 20)
			mark.AnchorPoint, mark.Position = Vector2.new(0, 0.5), UDim2.new(0, -13, 0.5, 0)
			mark.Size = UDim2.fromOffset(3, 19)
		end
		index += 1
	end
	return if dock then bottom - math.ceil(6 / scale) else height * 0.92
end
return Rail
