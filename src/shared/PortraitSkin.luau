local Assets = game:GetService("AssetService")
local matte = require(script.Parent.CharacterMesh).matte
-- A mirrored half-face UV folds along the nose. A tangent-space map
-- produced a sharp, inverted seam there when streaming successive
-- meshes in Studio. Store pore detail in isotropic roughness instead.
local atlases = {}
local function makeDermis(dermis)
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

-- A single atlas for the reference head. Keep vertex pigment for the beard,
-- fade and capillary tint. Nothing here changes the colour of the eyelids.
local function makeReference(cache)
	local w, h = 512, 448
	local field = buffer.create(w * h * 4)
	local gloss = buffer.create(w * h * 4)
	local relief = buffer.create(w * h * 4)
	local function gauss(x)
		return math.exp(-x * x)
	end
	for j = 0, h - 1 do
		local y = (0.45 - (j + 0.5) / h) / 0.88
		local brow = gauss((y - 0.112) / 0.087)
		local alar = gauss((y + 0.125) / 0.066)
		local chin = gauss((y + 0.33) / 0.063)
		local eye = gauss((y + 0.012) / 0.051)
		for i = 0, w - 1 do
			local x = math.abs((i + 0.5) / w - 0.5) / 1.44
			local k = (j * w + i) * 4
			local bridge = gauss(x / 0.078) * alar
			local mid = gauss(x / 0.184)
			local lid = eye * gauss((x - 0.123) / 0.068)
			local malar = alar * gauss((x - 0.168) / 0.065)
			local grain = math.noise(i * 0.47, j * 0.41, 7.88)
			local fleck = math.noise(i * 0.201, j * 0.183, 1.63)
			local pores = math.max(0, grain + fleck * 0.36 - 0.135)
			local mix = math.clamp((0.335 - x) * 24, 0, 1) * math.clamp((0.47 - math.abs(y)) * 21, 0, 1)
			local power = mix
				* (0.32 + 0.028 * malar + 0.05 * bridge - 0.16 * lid)
				* math.clamp((0.318 - x) * 18, 0.12, 1)
			buffer.writef32(field, k, power * (grain * 0.031 + fleck * 0.042 - pores * 0.255))
			local r = 222
				+ mix
					* (11 * fleck + 12 * grain + pores * 19 - bridge * 43 - mid * (brow * 26 + chin * 19) - lid * 14 + malar * 6)
			buffer.writeu32(gloss, k, 0xff000000 + math.floor(math.clamp(r, 150, 246)) * 65793)
		end
		if j % 12 == 11 then
			task.wait()
		end
	end
	for j = 0, h - 1 do
		for i = 0, w - 1 do
			local k = (j * w + i) * 4
			local dx, dy = 0, 0
			if i > 0 and i < w - 1 and j > 0 and j < h - 1 then
				dx = buffer.readf32(field, k - 4) - buffer.readf32(field, k + 4)
				dy = buffer.readf32(field, k + 4 * w) - buffer.readf32(field, k - 4 * w)
			end
			local z = 127 / math.sqrt(1 + dx * dx + dy * dy)

			buffer.writeu32(
				relief,
				k,
				0xff000000
					+ math.round(128 + dx * z)
					+ math.round(128 + dy * z) * 256
					+ math.round(128 + z) * 65536
			)
		end
		if j % 48 == 47 then
			task.wait()
		end
	end
	local function map(data)
		local size = Vector2.new(w, h)
		local img = Assets:CreateEditableImage({ Size = size })
		if not img then
			return nil
		end
		table.insert(cache.images, img)
		img:WritePixelsBuffer(Vector2.zero, size, data)
		return Content.fromObject(img)
	end
	local rough = map(gloss)
	if not rough then
		return nil
	end
	local normal = map(relief)
	return Assets:CreateSurfaceAppearanceAsync({ RoughnessMap = rough, NormalMap = normal })
end

-- Preserve tangents through the centre of the face. The ear, collar and
-- scalp use their own planar projections at the perimeter of the chart.
local function unwrap(g, t, f)
	local origin = t.offset or Vector3.zero
	g.project = function(p, chart)
		local q = p / f - origin
		if chart == "cheek" then
			local y = math.max(q.Y, -0.36) + math.min(0, q.Y + 0.36) * 0.46
			return Vector2.new(0.5 + q.X * 1.44, 0.45 - y * 0.88)
		elseif chart == "occiput" then
			return Vector2.new(0.5 - q.X * 1.07, 0.23 - q.Y * 0.30)
		elseif chart == "temple" then
			return Vector2.new(0.836 + q.Z * 0.302, 0.45 - q.Y * 0.63)
		end
		return Vector2.new(0.166 + q.X * 0.30, 0.23 + q.Z * 0.44)
	end
	for _, face in g.faces do
		local a, b, c = g.points[face[1]].p, g.points[face[2]].p, g.points[face[3]].p
		local norm = (b - a):Cross(c - a):Abs()
		if norm.Z > math.max(norm.X, norm.Y) * 0.53 and (a.Z + b.Z + c.Z) < 0 then
			face[4] = "cheek"
		elseif norm.X > norm.Z and norm.X > norm.Y then
			face[4] = "temple"
		elseif norm.Y > norm.Z then
			face[4] = "crown"
		else
			face[4] = "occiput"
		end
	end
end

local function applyDermis(dermis, part)
	local previous = part:FindFirstChildOfClass("SurfaceAppearance")
	if not part.Parent or not previous then
		return
	end
	local material = dermis.template:Clone()
	material.Color = part.Color
	previous:Destroy()
	material.Parent = part
	part:SetAttribute("MicroNormal", material.NormalMapContent ~= Content.none)
	part:SetAttribute("SkinRelief", material.RoughnessMapContent ~= Content.none)
end

local function portraitSkin(part, reference)
	local key = if reference then "reference" else "roster"
	local dermis = atlases[key]
	-- The existing matte surface remains usable on devices with no
	-- editable image budget and while the shared maps are being drawn.
	matte(part)
	if dermis then
		if dermis.template then
			applyDermis(dermis, part)
		elseif dermis.waiting then
			table.insert(dermis.waiting, part)
		end
		return
	end
	dermis = { images = {}, waiting = { part } }
	atlases[key] = dermis
	task.defer(function()
		local ok, template = pcall(if reference then makeReference else makeDermis, dermis)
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
			applyDermis(dermis, mesh)
		end
	end)
end

return { apply = portraitSkin, unwrap = unwrap }
