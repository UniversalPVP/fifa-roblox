local AssetService = game:GetService("AssetService")

local Data = require(script.Parent.MenuIconData)

local MenuIcons = {}
local iconSize = Vector2.new(Data.tile, Data.tile)
local atlasContent: Content?
local initialized = false
local textFallback = {
	ChevronLeft = "‹",
	ChevronRight = "›",
	Plus = "+",
	X = "×",
}

local function loadAtlas(): Content?
	if initialized then
		return atlasContent
	end
	initialized = true
	local image: EditableImage?
	local ok, result = pcall(function()
		local size = Vector2.new(Data.width, Data.height)
		image = AssetService:CreateEditableImage({ Size = size })
		assert(image, "image indisponible")
		local bytes = buffer.create(Data.width * Data.height * 4)
		local offset = 0
		-- Each pair stores a run length and the opacity of white pixels in the raster atlas.
		for i = 1, #Data.alpha, 2 do
			local count, alpha = string.byte(Data.alpha, i, i + 1)
			local rgba = 0xFFFFFF + alpha * 0x1000000
			for pixel = offset, offset + (count - 1) * 4, 4 do
				buffer.writeu32(bytes, pixel, rgba)
			end
			offset += count * 4
		end
		assert(offset == buffer.len(bytes), "taille de l’atlas incorrecte")
		image:WritePixelsBuffer(Vector2.zero, size, bytes)
		return Content.fromObject(image)
	end)
	if ok then
		atlasContent = result
	else
		if image then
			image:Destroy()
		end
		warn("PLEIN AXE · l’atlas du menu nécessite les API Mesh / Image. " .. tostring(result))
	end
	return atlasContent
end

function MenuIcons.set(icon: ImageLabel, name: string, color: Color3)
	local offset = assert(Data.offsets[name], "Pictogramme inconnu " .. name)
	icon:SetAttribute("PleinAxeIcon", name)
	icon.ImageColor3 = color
	icon.ImageRectSize = iconSize
	icon.ImageRectOffset = offset
	local content = loadAtlas()
	if content then
		icon.ImageContent = content
	end
end

local Crest = require(game:GetService("ReplicatedStorage").PleinAxe.ClubCrest)
local emblems, retained = {}, {}
function MenuIcons.club(icon, club)
	local content = emblems[club.id]
	if content == nil then
		local ok, value = pcall(function()
			local size = Vector2.new(Crest.size, Crest.size)
			local pixels = Crest.pixels(club.id)
			local image = assert(AssetService:CreateEditableImage({ Size = size }))
			image:WritePixelsBuffer(Vector2.zero, size, pixels)
			return Content.fromObject(image)
		end)
		content = ok and value or false
		if ok then
			-- Other live ImageLabels keep their own references to evicted content.
			if #retained >= 16 then
				emblems[table.remove(retained, 1)] = nil
			end
			table.insert(retained, club.id)
			emblems[club.id] = content
		end
	end
	icon:SetAttribute("PleinAxeIcon", nil)
	icon.Visible = content ~= false
	if content then
		icon.ImageRectSize, icon.ImageRectOffset = Vector2.zero, Vector2.zero
		icon.ImageColor3 = Color3.new(1, 1, 1)
		icon.ImageContent = content
	end
end

function MenuIcons.mount(
	parent: GuiObject,
	name: string,
	x: number,
	y: number,
	size: number,
	color: Color3
): ImageLabel
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icone" .. name
	icon.BackgroundTransparency, icon.Interactable = 1, false
	icon.Active, icon.Selectable = false, false
	icon.Position, icon.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(size, size)
	icon.ScaleType, icon.ZIndex = Enum.ScaleType.Fit, parent.ZIndex
	MenuIcons.set(icon, name, color)
	icon.Parent = parent
	return icon
end

function MenuIcons.center(parent: GuiObject, name: string, size: number, color: Color3): ImageLabel
	local icon = MenuIcons.mount(parent, name, 0, 0, size, color)
	icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	if parent:IsA("TextButton") then
		local fallback = textFallback[name]
		parent.TextTransparency = if atlasContent then 1 else parent.TextTransparency
		if not atlasContent and fallback and parent.Text == "" then
			parent.Text = fallback
		end
	end
	return icon
end

function MenuIcons.edge(
	button: TextButton,
	name: string,
	size: number,
	color: Color3,
	leading: boolean?
): ImageLabel
	local margin, gap = 13, 10
	local padding = button:FindFirstChildOfClass("UIPadding") or Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, margin + (if leading then size + gap else 0))
	padding.PaddingRight = UDim.new(0, margin + (if leading then 0 else size + gap))
	padding.Parent = button
	button.TextXAlignment = Enum.TextXAlignment.Left
	local icon = MenuIcons.mount(button, name, 0, 0, size, color)
	icon.AnchorPoint = Vector2.new(if leading then 0 else 1, 0.5)
	icon.Position = UDim2.new(if leading then 0 else 1, if leading then -size - gap else size + gap, 0.5, 0)
	return icon
end

return MenuIcons
