local Assets = game:GetService("AssetService")
local sheets = {}

-- Eight contiguous combs share one sheet with the opaque undercoat. The
-- second row is never sampled by skin, stubble, or the long-range mesh.
-- A lock carries many fibres. Each has its own drift, taper and extinction.
local function paintCombs(pixels, w, h, style)
	local random = Random.new(83051 + style)
	local tile = w / 8
	local crop = style == -13
	local bent = if crop then 1.24 elseif style == -3 then 2.45 elseif style == -4 then 1.5 else 1
	local pad = 7
	for col = 0, 7 do
		local base = col * tile
		local spread = if col < 4 then 0.41 else 0.33
		local count = math.floor(tile * (if col < 4 then 0.49 elseif col < 7 then 0.24 else 0.119))
		local yaw = random:NextNumber(-0.06, 0.06)
		local phase = col * 1.72
		for strand = 1, count do
			local span = random:NextNumber(-spread, spread)
			local length = if strand <= 2 then 0.985 else random:NextNumber(0.53, 0.98)
			local angle = random:NextNumber(-0.11, 0.11)
			local wave = random:NextNumber(0.7, 1.3) * bent
			local offset = random:NextNumber(0, 6.28)
			local width = random:NextNumber(0.76, 1.32)
			local luminance = if crop then random:NextNumber(150, 269) else random:NextNumber(116, 262)
			for y = 0, math.floor((h - 2 * pad) * length) do
				local t = y / (h - 2 * pad)
				local q = t / length
				local arc = math.sin(t * math.pi)
				local s = span * (0.78 + 0.25 * arc - 0.42 * q ^ 3)
					+ yaw * arc
					+ angle * t
					+ 0.052 * math.sin(5.5 * wave * t + phase + span * 2)
					+ 0.027 * math.sin(10 * wave * t + offset)
				local x = base + tile * (0.5 + math.clamp(s, -0.465, 0.465))
				local radius = width * (0.83 + 0.22 * arc - 0.60 * q ^ 4)
				local grey = math.clamp(
					math.floor(
						luminance
							+ 25 * math.cos(10 * t + phase + span * 4)
							+ 13 * math.sin(33 * wave * t + offset)
					),
					78,
					255
				)
				local ink = grey * 65793
				local origin = 4 * ((h + pad + y) * w + math.floor(x))
				for j = -1, 2 do
					local coverage = math.clamp(radius + 0.43 - math.abs(math.floor(x) + j - x), 0, 1)
					local pos = origin + j * 4
					local alpha = math.floor(255 * coverage * (if crop then 0.96 - 0.39 * q ^ 4 else 1))
					if alpha > 0 and alpha >= buffer.readu8(pixels, pos + 3) then
						buffer.writeu32(pixels, pos, ink + 16777216 * alpha)
					end
				end
			end
		end
		if crop then
			task.wait()
		end
	end
	-- Clamp UV bleeding across the wrap seam at v=0 (unmapped faces).
	for j = 2 * h - 5, 2 * h - 1 do
		buffer.fill(pixels, j * w * 4, 255, 4 * w)
	end
end

-- Shared by every opaque groom (overlay) and its fine tapered
-- edges (cutout). The two charts never need a second transparent shell.
local function cropMaterial(paint)
	local w, h = 1024, 224
	local size = Vector2.new(w, h * 2)
	local pixels = buffer.create(w * h * 8)
	local gloss = buffer.create(w * h * 8)
	local normal = buffer.create(w * h * 8)
	local function unit(x)
		return math.clamp(x, 0, 1)
	end
	local stamp = os.clock()
	for j = 0, h - 1 do
		local t = j / h
		local low = t < 0.45
		local fade = if low
			then unit((t - 0.058) * 18) * unit((0.448 - t) * 30)
			else unit((t - 0.457) * 21) * unit((1 - t) * 28)
		for i = 0, w - 1 do
			local k = (w * j + i) * 4
			-- Bend the tangent along each wave, keeping fine changes
			-- transverse to the fibre and broad ones along it.
			local drift = math.noise(i * 0.021, j * 0.012, 8.35)
			local lock = math.noise(i * 0.008, j * 0.013, 5.75)
			local u = i + drift * 5.49 + lock * 7.32 + 0.96 * math.sin(0.073 * j + 0.042 * i)
			local group = math.noise(u * 0.12, j * 0.024, 4.223)
			local fine = math.noise(u * 0.478, j * 0.017, 0.35)
			local split = math.noise((u + 0.23 * j) * 0.319, j * 0.019, 1.98)
			local lobe = math.max(0, math.cos(j * 0.081 + lock * 5 + drift * 3.2))
			local ridge = math.sin(1.63 * u + 3.2 * group + 2.92 * split)
			local braid = math.noise(u * 0.054 + 0.33 * split, j * 0.049, 7.88)
			local glint =
				unit((fine * 0.86 + group * 0.23 + ridge * 0.06 + split * 0.31 + braid * 0.53 - 0.041) * 1.39)
			local tone = if low
				then math.floor(32 + glint * 30 + 6 * lobe + 9 * braid)
				else math.floor(51 + glint * 49 + 11 * lobe + 12 * braid)
			local a = math.floor(fade * (17 + glint * (69 + 57 * lobe)))
			buffer.writeu32(
				pixels,
				k,
				tone + math.floor(tone * 0.86) * 256 + math.floor(tone * 0.78) * 65536 + a * 16777216
			)
			local base = math.floor(math.clamp(217 + group * 16 + lock * 9 - glint * 42 - 12 * lobe, 159, 240))
			buffer.writeu32(gloss, k, 0xff000000 + 65793 * (if low then math.min(base + 21, 245) else base))
			local dx = fade
				* (if low then 0.68 else 1)
				* (0.048 * ridge + group * 0.23 + 0.34 * fine + 0.23 * split + 0.23 * braid)
			local dy = fade
				* (if low then 0.7 else 1)
				* (0.021 * ridge + lock * 0.18 + 0.16 * braid + 0.063 * math.sin(j * 0.121 + drift * 10.1))
			local z = 127 / math.sqrt(1 + dx * dx + dy * dy)
			buffer.writeu32(
				normal,
				k,
				0xff000000
					+ math.round(128 + dx * z)
					+ math.round(128 + dy * z) * 256
					+ math.round(128 + z) * 65536
			)
			local card = k + 4 * w * h
			buffer.writeu32(normal, card, 0xffff8080)
			buffer.writeu32(gloss, card, 0xff000000 + 65793 * math.min(244, base + 17))
		end
		if os.clock() - stamp > 0.002 then
			task.wait()
			stamp = os.clock()
		end
	end
	paint(pixels, w, h, -13)
	local function alloc(data)
		local img = Assets:CreateEditableImage({ Size = size })
		if img then
			img:WritePixelsBuffer(Vector2.zero, size, data)
			task.wait()
		end
		return img
	end
	local sheet = alloc(pixels)
	if not sheet then
		return nil
	end
	local rough = alloc(gloss)
	local bump = if rough then alloc(normal) else nil
	local template = Assets:CreateSurfaceAppearanceAsync({
		ColorMap = Content.fromObject(sheet),
		RoughnessMap = if rough then Content.fromObject(rough) else nil,
		NormalMap = if bump then Content.fromObject(bump) else nil,
	})
	return template, sheet
end

local function limbMaterial()
	local size = Vector2.new(8, 8)
	local image = Assets:CreateEditableImage({ Size = size })
	if not image then
		return nil
	end
	image:DrawRectangle(Vector2.zero, size, Color3.new(1, 1, 1), 0, Enum.ImageCombineType.Overwrite)
	local rough = Assets:CreateEditableImage({ Size = size })
	if rough then
		rough:DrawRectangle(Vector2.zero, size, Color3.fromRGB(244, 244, 244), 0, Enum.ImageCombineType.Overwrite)
	end
	return Assets:CreateSurfaceAppearanceAsync({
		ColorMap = Content.fromObject(image),
		RoughnessMap = if rough then Content.fromObject(rough) else nil,
	})
end

-- Keep the mesh's individual colour and hair flow. The material contains
-- the shared undercoat, anisotropic grooves and alpha strips for the tips.
local function dress(part, groom)
	local record = sheets[groom]
	if not record then
		record = { waiting = { part } }
		sheets[groom] = record
		task.defer(function()
			local ok, template = pcall(if groom then cropMaterial else limbMaterial, paintCombs)
			local queue = record.waiting
			record.waiting = nil
			if not ok or not template then
				-- Keep opaque vertex colours, never expose unmasked ribbons.
				sheets[groom] = nil
				return
			end
			record.material = template
			for _, mesh in queue do
				if mesh.Parent then
					dress(mesh, groom)
				end
			end
		end)
	elseif record.waiting then
		table.insert(record.waiting, part)
	elseif record.material then
		local material = record.material:Clone()
		local fibres = part.Name == "Fibres"
		if groom then
			material.AlphaMode = if fibres then Enum.AlphaMode.Transparency else Enum.AlphaMode.Overlay
		end
		material.Color = part.Color
		local previous = part:FindFirstChildOfClass("SurfaceAppearance")
		if previous then
			previous:Destroy()
		end
		material.Parent = part
		if groom then
			if fibres then
				part.LocalTransparencyModifier = 0
			end
			part:SetAttribute("HairFibers", -1)
		end
	end
end

return dress
