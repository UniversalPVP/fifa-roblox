-- Run in a Studio playtest client. Leaves a temporary comparison sheet in PlayerGui for capture.
local player = game:GetService("Players").LocalPlayer
local client = player.PlayerScripts.PleinAxeClient
local MenuIcons = require(client.MenuIcons)
local Data = require(client.MenuIconData)
local Palette = require(client.MenuPalette)

local gui = player.PlayerGui.PleinAxe
local emblem = gui.Menu.Ecran.Entete.Embleme.IconePitch
local atlas = assert(emblem.ImageContent.Object, "L’emblème ne lit pas l’atlas")
local tileSize = Vector2.new(Data.tile, Data.tile)
assert(atlas.Size == Vector2.new(Data.width, Data.height), "Dimensions de l’atlas")
assert(emblem.IsLoaded and emblem.ImageRectSize == tileSize, "Cellule de l’emblème")

local names = {}
for name in Data.offsets do
	table.insert(names, name)
end
table.sort(names)

local closestEdge = Data.tile
for _, name in names do
	local pixels = atlas:ReadPixelsBuffer(Data.offsets[name], tileSize)
	local left, top, right, bottom = Data.tile, Data.tile, -1, -1
	for y = 0, Data.tile - 1 do
		for x = 0, Data.tile - 1 do
			local opacity = buffer.readu8(pixels, (y * Data.tile + x) * 4 + 3)
			if opacity >= 128 then
				left, top = math.min(left, x), math.min(top, y)
				right, bottom = math.max(right, x), math.max(bottom, y)
			end
		end
	end
	assert(left <= right and top <= bottom, "Pictogramme vide " .. name)
	local margin = math.min(left, top, Data.tile - 1 - right, Data.tile - 1 - bottom)
	assert(margin >= 2, "Pictogramme collé à sa cellule " .. name)
	closestEdge = math.min(closestEdge, margin)
	if name == "Pitch" or name == "Player" then
		assert(left + right == Data.tile - 1 and top + bottom == Data.tile - 1, "Centrage " .. name)
	end
end

local old = player.PlayerGui:FindFirstChild("MenuIconsQA")
if old then
	old:Destroy()
end
local screen = Instance.new("ScreenGui")
screen.Name, screen.DisplayOrder = "MenuIconsQA", 60
screen.IgnoreGuiInset = true
screen.Parent = player.PlayerGui
local sheetHeight = 62 + math.ceil(#names / 6) * 101
local root = Instance.new("Frame")
root.AnchorPoint, root.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
root.Size, root.BackgroundColor3, root.BorderSizePixel = UDim2.fromOffset(1116, sheetHeight), Palette.pine, 0
root.Parent = screen
local sizes = Instance.new("UIScale")
local viewport = workspace.CurrentCamera.ViewportSize
sizes.Scale = math.min(1, (viewport.X - 30) / 1116, (viewport.Y - 36) / sheetHeight)
sizes.Parent = root

local function label(parent, text, y, height, size, color, alignedLeft)
	local item = Instance.new("TextLabel")
	item.Text, item.TextSize, item.TextColor3, item.FontFace = text, size, color, Palette.label
	item.BackgroundTransparency = 1
	item.TextXAlignment = if alignedLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	item.Position, item.Size = UDim2.fromOffset(14, y), UDim2.new(1, -28, 0, height)
	item.Parent = parent
end

label(root, "PLEIN AXE · CONTRÔLE DES PICTOGRAMMES À 16, 21, 31 ET 42 PX", 4, 37, 19, Palette.paper, true)
for index, name in names do
	local card = Instance.new("Frame")
	card.Size, card.BorderSizePixel = UDim2.fromOffset(173, 91), 0
	card.Position = UDim2.fromOffset(14 + (index - 1) % 6 * 183, 53 + math.floor((index - 1) / 6) * 101)
	card.BackgroundColor3 = Palette.paper
	card.Parent = root
	local dark = Instance.new("Frame")
	dark.Position, dark.Size = UDim2.fromOffset(6, 6), UDim2.fromOffset(107, 54)
	dark.BorderSizePixel, dark.BackgroundColor3, dark.Parent = 0, Palette.pine, card
	MenuIcons.mount(dark, name, 5, 19, 16, Palette.paper)
	MenuIcons.mount(dark, name, 32, 16, 21, Palette.paper)
	MenuIcons.mount(dark, name, 65, 12, 31, Palette.paper)
	MenuIcons.mount(card, name, 121, 12, 42, Palette.pine)
	label(card, name, 64, 21, 13, Palette.pine, false)
end

task.wait(0.4)
local count = 0
for _, descendant in root:GetDescendants() do
	if descendant:IsA("ImageLabel") then
		assert(descendant.IsLoaded and descendant.ImageContent.Object, descendant.Name .. " non chargé")
		count += 1
	end
end
return { glyphs = #names, samples = count, minimumInset = closestEdge, scale = sizes.Scale }
