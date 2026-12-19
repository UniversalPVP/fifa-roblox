local Assets = game:GetService("AssetService")
local matte = require(script.Parent.CharacterMesh).matte
-- A mirrored half-face UV folds along the nose. A tangent-space map
-- produced a sharp, inverted seam there when streaming successive
-- meshes in Studio. Store pore detail in isotropic roughness instead.
local dermis
local function makeDermis()
	local r = 224
	local gloss = buffer.create(r * r * 4)
	-- G.fadeUV is a half-cylinder, starting at the bridge and ending at
	-- the nape. Its final rows compress the throat below the jaw.
	local central, bridge, lateral = table.create(r), table.create(r), table.create(r)
	for i = 1, r do
		local a = (i - 0.5) * math.pi / r
		central[i] = math.exp(-(a / 0.58) ^ 2)
		bridge[i] = math.exp(-(a / 0.169) ^ 2)
		lateral[i] = math.exp(-((a - 0.61) / 0.35) ^ 2)
	end
	for j = 0, r - 1 do
		local y = (0.5 - (j + 0.5) / r) * 0.86
		local tip = math.exp(-((y + 0.113) / 0.088) ^ 2)
		local forehead = math.exp(-((y - 0.122) / 0.073) ^ 2)
		local cheek = math.exp(-((y + 0.11) / 0.092) ^ 2)
		local chin = math.exp(-((y + 0.308) / 0.071) ^ 2)
		local midline = forehead * 23 + chin * 12
		for i = 0, r - 1 do
			local value = 226
				- tip * 39 * bridge[i + 1]
				- midline * central[i + 1]
				+ cheek * 9 * lateral[i + 1]
				+ 10 * math.noise(0.23 * i, 0.22 * j, 4.77)
				+ 17 * math.noise(0.58 * i, 0.53 * j, 1.16)
			value = math.clamp(value, 165, 249)
			buffer.writeu32(gloss, 4 * (j * r + i), 0xff000000 + math.round(value) * 65793)
		end
		if j % 56 == 55 then
			task.wait()
		end
	end
	local function map(side, data)
		local size = Vector2.new(side, side)
		local image = Assets:CreateEditableImage({ Size = size })
		if image then
			table.insert(dermis.images, image)
			image:WritePixelsBuffer(Vector2.zero, size, data)
			return Content.fromObject(image)
		end
		return nil
	end
	local rough = map(r, gloss)
	if not rough then
		return nil
	end
	task.wait()
	return Assets:CreateSurfaceAppearanceAsync({ RoughnessMap = rough })
end

local function applyDermis(part)
	local previous = part:FindFirstChildOfClass("SurfaceAppearance")
	if not part.Parent or not previous then
		return
	end
	local material = dermis.template:Clone()
	material.Color = part.Color
	previous:Destroy()
	material.Parent = part
	part:SetAttribute("SkinRelief", material.RoughnessMapContent ~= Content.none)
end

local function portraitSkin(part)
	-- The existing matte surface remains usable on devices with no
	-- editable image budget and while the shared maps are being drawn.
	matte(part)
	if dermis then
		if dermis.template then
			applyDermis(part)
		elseif dermis.waiting then
			table.insert(dermis.waiting, part)
		end
		return
	end
	dermis = { images = {}, waiting = { part } }
	task.defer(function()
		local ok, template = pcall(makeDermis)
		local pending = dermis.waiting
		dermis.waiting = nil
		if not ok or not template then
			for _, image in dermis.images do
				image:Destroy()
			end
			table.clear(dermis.images)
			return
		end
		dermis.template = template
		for _, mesh in pending do
			applyDermis(mesh)
		end
	end)
end

return portraitSkin
