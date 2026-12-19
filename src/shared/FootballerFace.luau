local Assets = game:GetService("AssetService")
local Geometry = require(script.Parent.FootballerFaceGeometry)
local Tailor = require(script.Parent.GarmentMesh)
local Hair = require(script.Parent.FootballerHair)
local Motion = require(game:GetService("ReplicatedStorage").PleinAxe.HairMotion)
local Face = {}
local factor = 0.638
local v = Vector3.new
local poses = {
	-- lid, arch, brow head, jaw, smile
	focus = { 0, 0, -0.002, 0, 0 },
	effort = { 0.145, -0.003, -0.007, -0.023, -0.002 },
	disappointed = { 0.16, 0.002, 0.013, -0.004, -0.009 },
	satisfied = { 0.115, 0.003, 0.001, -0.018, 0.014 },
	protest = { -0.06, 0.015, 0.011, -0.029, -0.003 },
}

-- Neutral complexion sheets. UVs follow the face in head space and the
-- reusable sheets are independent of skin colour, shirt and replay.
local sheets, personal = {}, {}
-- Generate a single neutral pigment mask per client. Keep these coordinates in
-- sync with the curved facial UV chart. Highlights still come from the scene.
local pigment
local function skinMask(size)
	if pigment then
		return pigment
	end
	local mask = buffer.create(size * size * 2)
	for j = 0, size - 1 do
		local y = (0.5 - (j + 0.5) / size) * 0.86
		local under = math.exp(-((y + 0.055) / 0.029) ^ 2)
		local arch = math.exp(-((y - 0.017) / 0.040) ^ 2)
		local nose = math.exp(-((y + 0.145) / 0.047) ^ 2)
		local chin = math.exp(-((y + 0.29) / 0.021) ^ 2)
		for i = 0, size - 1 do
			local x = math.abs(((i + 0.5) / size - 0.5) * 0.8)
			local orbit = math.exp(-((x - 0.108) / 0.077) ^ 2)
			local crease = math.clamp(1 - math.abs(x - 0.075 + 0.44 * (y + 0.16)) * 54, 0, 1)
				* math.clamp(1 - math.abs(y + 0.197) * 18, 0, 1)
			local warmth = nose * math.max(0, 1 - x * 10) + 0.56 * orbit * under
			local shade = orbit * (22 * arch + 19 * under)
				+ 10 * crease
				+ 13 * chin * math.max(0, 1 - x * 11)
				+ 14 * math.clamp((x - 0.205) * 8, 0, 1)
			local offset = (j * size + i) * 2
			local mottling = math.noise(41 * x, 32 * y, 1.67)
			buffer.writeu8(mask, offset, shade + 5 + 6 * mottling)
			buffer.writeu8(mask, offset + 1, math.max(0, 20 * warmth + 6 * mottling))
		end
	end
	pigment = mask
	return mask
end
-- A close fade is stubble in the skin chart. No separate rim around
-- the ear, no radial displacement on the temples or the nape.
local function closeFade(style)
	local w, h = 344, 224
	local size = Vector2.new(w, h)
	local sheet = Assets:CreateEditableImage({ Size = size })
	if not sheet then
		return nil
	end
	local data = buffer.create(w * h * 4)
	local mask = skinMask(208)
	local rng = Random.new(573)
	for i = 0, w - 1 do
		local a = (i + 0.5) * math.pi / w
		local side = math.clamp((a - 0.79) / 0.32, 0, 1)
		local nape = math.clamp((a - 1.6) / 1.28, 0, 1)
		local temple = math.clamp((a - 0.92) / 0.093, 0, 1)
		local line = 0.170 + 0.007 * math.sin(5 * a) - 0.103 * temple - 0.013 * side - 0.208 * nape
		local spread = 0.017 + 0.142 * side + 0.124 * nape
		if style ~= -5 then
			line = 0.197 + 0.012 * math.sin(5 * a) - 0.168 * temple - 0.197 * nape
			spread = 0.033 + 0.111 * side + 0.078 * nape
		end
		-- Measured in the cylindrical skin chart. The growth line climbs
		-- towards the ear while the skin under the chin fades out.
		local density = if style == -8 then 1.1 elseif style == -5 then 0.67 elseif style == -6 then 0.21 else 0
		local edge = -0.323 + 0.117 * math.clamp((a - 0.26) / 1.07, 0, 1)
		local chin = -0.343 + 0.066 * math.clamp((a - 0.19) / 1.13, 0, 1)
		local u = math.clamp(math.floor(104 + math.sin(math.min(a, 1.56)) * 76), 0, 207)
		for j = 0, h - 1 do
			local y = (0.5 - (j + 0.5) / h) * 0.86
			local grain = rng:NextNumber()
			local f = math.clamp((y - line + 0.007 * (grain - 0.5)) / spread, 0, 1)
			local d = if style == -7 then 0 else f * f * (3 - 2 * f)
			local k = 2 * (208 * math.floor(j * 208 / h) + u)
			-- The lowermost rows map to the entire throat. Suppress the
			-- portrait's high-frequency detail before the UV compression.
			local falloff = math.clamp((y + 0.352) * 14, 0, 1)
			falloff = falloff * falloff * (3 - 2 * falloff)
			local skin = 244 + falloff * (7 - buffer.readu8(mask, k) - 6 * (grain - 0.5))
			local warm = 2 + falloff * (buffer.readu8(mask, k + 1) - 2)
			local fine = math.noise(0.38 * i, 0.41 * j, 19)
			-- Pigment and pores live on the skin, never on a lighting plane.
			if y < 0.21 and y > -0.31 and a < 1.6 then
				local x = math.sin(a) * 0.304
				local blush = math.exp(-((x - 0.15) / 0.085) ^ 2 - ((y + 0.119) / 0.076) ^ 2)
				local lid = math.exp(-((x - 0.103) / 0.066) ^ 2 - ((y + 0.057) / 0.024) ^ 2)
				local beard = math.clamp((-y - 0.195 + 0.13 * x) * 10, 0, 1)
				local patches = math.noise(i * 0.103, j * 0.122, 4)
				local pores = 7 * fine + 3 * patches - 12 * grain ^ 10
				local gate = math.clamp((1.6 - a) * 1.42, 0, 1)
					* math.clamp((y + 0.31) * 12, 0, 1)
					* math.clamp((0.21 - y) * 8, 0, 1)
				gate = gate * gate * (3 - 2 * gate)
				skin -= gate * (beard * (4 + 9 * grain ^ 4) + lid * 10 - pores)
				warm = math.clamp(warm + gate * (blush * (8 + 5 * patches) + lid * 3), 0, 30)
			end
			if density > 0 and y < -0.152 and y > -0.39 and a < 1.53 then
				local lower = math.clamp((y - chin) / 0.035, 0, 1)
				lower = lower * lower * (3 - 2 * lower)
				local upper = math.clamp((edge + 0.066 - y) / 0.085, 0, 1)
				local hairs = lower * upper * math.clamp((1.53 - a) * 3.2, 0, 1)
				local moustache = math.exp(-((y + 0.196 + 0.037 * a) / 0.017) ^ 2)
					* math.clamp((0.36 - a) * 8, 0, 1)
				local strength = density * math.max(hairs, 0.51 * moustache)
				-- Stop the dots above the compressed underside of the chin.
				-- Retain a continuous low-frequency tone below it.
				local dots = math.clamp((y + 0.323) * 30, 0, 1)
				skin -= strength * (24 + (84 * grain ^ 5 + 19 * fine) * dots)
				warm = math.max(0, warm - strength * 6)
			end
			local shade = math.clamp(
				skin * (1 - d)
					+ d * (if style == -5 then 32 + 46 * grain + 41 * fine else 29 + 21 * grain + 29 * fine)
					- 250 * d * (1 - d) * (grain - 0.45),
				12,
				255
			)
			local o = 4 * (i + j * w)
			buffer.writeu8(data, o, shade)
			buffer.writeu8(data, o + 1, math.min(255, shade * (1 + 0.33 * d) - warm * (1 - d)))
			buffer.writeu8(data, o + 2, math.min(255, shade * (1 + 0.59 * d) - 0.75 * warm * (1 - d)))
			buffer.writeu8(data, o + 3, 255)
		end
	end
	sheet:WritePixelsBuffer(Vector2.zero, size, data)
	return sheet
end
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

-- Shared by the pilot's opaque groom (overlay) and its fine tapered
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

local function makePlate(style)
	if style <= -5 then
		return closeFade(style)
	end
	if style == -2 then
		local size = Vector2.new(8, 8)
		local image = Assets:CreateEditableImage({ Size = size })
		if image then
			image:DrawRectangle(Vector2.zero, size, Color3.new(1, 1, 1), 0, Enum.ImageCombineType.Overwrite)
		end
		return image
	end
	local facial = if style >= 4 then (style - 4) % 4 else style
	local moustache = if style >= 4 then math.floor((style - 4) / 4) % 3 else (if style > 0 then 2 else 0)
	local mark = if style >= 4 then math.floor((style - 4) / 12) else 0
	local fibers = style == -1 or style == -3 or style == -4
	local w, h =
		if style == -1 then 896 elseif fibers then 512 else 208,
		if style == -1 then 192 elseif fibers then 128 else 208
	local size = Vector2.new(w, if fibers then h * 2 else h)
	local sheet = Assets:CreateEditableImage({ Size = size })
	if not sheet then
		return false
	end
	local data = buffer.create(w * size.Y * 4)
	local mask = if not fibers then skinMask(w) else nil
	local rng = Random.new(1140 + style)
	local function edge(q)
		return math.clamp(q, 0, 1)
	end
	for j = 0, h - 1 do
		local y = (0.5 - (j + 0.5) / h) * 0.86
		for i = 0, w - 1 do
			local signed = ((i + 0.5) / w - 0.5) * 0.8
			local x = math.abs(signed)
			local grain = rng:NextNumber()
			local shade = 249 + 6 * grain
			local warm = 0
			if j < 10 and (style == -1 or style == -3) then
				-- Neutral roots for the scalp blend on graded cuts.
				shade = 249 + 6 * grain
			elseif style == -4 then
				shade = 186 + 62 * grain + 62 * math.noise(i * 0.5, j * 0.4, 9)
			elseif style == -3 then
				-- Short irregular waves instead of long parallel fibres on
				-- coiled hair. One shared chart regardless of haircut or tint.
				local arc = math.noise(i * 0.115, j * 0.18, 7.83)
				local bend = math.noise(i * 0.043, j * 0.061, 4.35)
				shade = 178
					+ 32 * grain
					+ 58 * math.cos(arc * 11 + bend * 8)
					+ 51 * bend
					+ 44 * arc
					+ 22 * math.sin(2.91 * i + 13 * arc + j * 0.41)
			elseif style == -1 then
				-- The atlas runs along the groom. Break up both the widths
				-- and the sheen of fibres without sampling noise per frame.
				local drift = math.noise(0.022 * i, 0.012 * j, 5.41)
				local u = i + 5.3 * drift + 0.94 * math.sin(0.08 * j + 0.065 * i)
				local group = math.noise(u * 0.088, j * 0.019, 0.41)
				local filament = math.noise(0.56 * u, j * 0.016, 4.7)
				local glint = math.max(0, filament + 0.43 * group)
				local thread = math.sin(2.83 * u + 0.9 * drift + 0.016 * j)
				local crossing = math.noise((i - 0.18 * j) * 0.43, j * 0.016, 6.21)
				local sheen = math.max(0, math.cos(j * 0.081 + group * 2.7 + drift * 4))
				local occlusion = math.max(0, -group - 0.12) * 47
				shade = 184
					+ 62 * group
					+ 128 * filament
					+ 15 * grain
					+ 41 * thread
					+ 46 * math.sin(i * 1.53 + 2.8 * drift + j * 0.017)
					+ 33 * crossing
					+ (25 + 36 * sheen) * glint
					- occlusion
			elseif y < 0.08 then
				local blush = edge(1 - ((x - 0.158) / 0.105) ^ 2 - ((y + 0.113) / 0.072) ^ 2)
				warm = blush * (9 + 6 * grain)
				if facial > 0 or moustache > 0 then
					local beard = edge((-0.307 + 1.84 * x * x - y) * 25)
					local temple = edge((x - 0.268) * 41) * edge((-y - 0.025) * 16)
					local stache = edge((0.025 - math.abs(y + 0.192 + 0.43 * x)) * 94)
						* edge((0.086 - x) * 72)
						* (0.74 + math.min(0.26, x * 11))
					local chin = edge((0.047 - x) * 48) * edge((-0.273 - y) * 58)
					local jaw = math.max(beard, temple, chin)
					if facial == 3 then
						jaw *= edge((0.117 - x) * 28)
					end
					local beardShade = if facial == 0
						then 0
						elseif facial == 1 then 24 + grain ^ 5 * 64
						else 54 + grain ^ 2 * 74
					local lipShade = if moustache == 0
						then 0
						elseif moustache == 1 then 34 + grain ^ 2 * 60
						else 78 + grain ^ 2 * 79
					shade -= math.max(jaw * beardShade, stache * lipShade) * edge((0.357 - x) * 21)
				end
				if (mark == 1 or mark == 4) and grain > 0.938 then
					shade -= edge(1 - ((x - 0.142) / 0.121) ^ 2 - ((y + 0.096) / 0.058) ^ 2) * 72
				end
				if mark == 2 or mark == 4 then
					shade -= edge(1 - ((signed - 0.163) / 0.009) ^ 2 - ((y + 0.143) / 0.008) ^ 2) * 118
				elseif mark == 3 then
					local line = edge(1 - math.abs(y + 0.093) * 23)
						* edge(1 - math.abs(signed + 0.155 + 0.46 * (y + 0.093)) * 170)
					warm += line * 48
					shade -= line * 24
				end
			end
			local offset = (j * w + i) * 4
			if mask then
				shade -= buffer.readu8(mask, offset / 2) + 5 * (1 - grain)
				warm += buffer.readu8(mask, offset / 2 + 1)
			end
			shade = math.clamp(shade, warm + 1, 255)
			buffer.writeu8(data, offset, shade)
			buffer.writeu8(data, offset + 1, shade - warm)
			buffer.writeu8(data, offset + 2, shade - warm * 0.82)
			buffer.writeu8(data, offset + 3, 255)
		end
	end
	if fibers then
		paintCombs(data, w, h, style)
	end
	sheet:WritePixelsBuffer(Vector2.zero, size, data)
	return sheet
end
local roughness = {}
local portraitSkin = require(game:GetService("ReplicatedStorage").PleinAxe.PortraitSkin)
local function portraitMaterial(sheet, style)
	local group = if style == -2 then "fabric" elseif style < 0 and style > -5 then "hair" else "face"
	if not roughness[group] then
		local side = if group == "face" then 64 else 8
		local size = Vector2.new(side, side)
		local map = Assets:CreateEditableImage({ Size = size })
		if map then
			-- Neutral roughness maps shared by every complexion. Let the
			-- floodlights pick out the bridge and cheekbones as the head turns.
			local pixels = buffer.create(side * side * 4)
			for j = 0, side - 1 do
				local y = (0.5 - (j + 0.5) / side) * 0.86
				for i = 0, side - 1 do
					local x = math.abs((i + 0.5) / side - 0.5) * 0.8
					local value = if group == "hair" then 248 elseif group == "fabric" then 244 else 199
					if group == "face" then
						local bridge = math.exp(-(x / 0.048) ^ 2 - ((y + 0.092) / 0.101) ^ 2)
						local cheek = math.exp(-((x - 0.168) / 0.065) ^ 2 - ((y + 0.081) / 0.036) ^ 2)
						local brow = math.exp(-(x / 0.18) ^ 2 - ((y - 0.086) / 0.06) ^ 2)
						value -= math.floor(
							53 * bridge + 44 * cheek + 36 * brow + math.noise(i * 0.7, j * 0.65, 7.2) * 12
						)
					end
					buffer.writeu32(pixels, 4 * (j * side + i), 0xff000000 + value * 65793)
				end
			end
			map:WritePixelsBuffer(Vector2.zero, size, pixels)
			roughness[group] = map
		end
	end
	return Assets:CreateSurfaceAppearanceAsync({
		ColorMap = Content.fromObject(sheet),
		RoughnessMap = if roughness[group] then Content.fromObject(roughness[group]) else nil,
	})
end
local function dress(part, style)
	local record = sheets[style]
	if not record then
		record = { waiting = { part } }
		sheets[style] = record
		if style >= 4 then
			table.insert(personal, style)
			while #personal > 8 and not sheets[personal[1]].waiting do
				sheets[table.remove(personal, 1)] = nil
			end
		end
		task.defer(function()
			local ok, template = pcall(function()
				if style == -13 then
					local mat, atlas = cropMaterial(paintCombs)
					record.sheet = atlas
					return mat
				end
				local sheet = makePlate(style)
				if sheet then
					record.sheet = sheet
					return portraitMaterial(sheet, style)
				end
				return nil
			end)
			local queue = record.waiting
			record.waiting = nil
			if ok and template then
				record.material = template
				for _, mesh in queue do
					if mesh.Parent then
						dress(mesh, style)
					end
				end
			end
		end)
	elseif record.waiting then
		table.insert(record.waiting, part)
	elseif record.material then
		local combs = style == -1 or style == -3 or style == -4 or style == -13
		if
			part.Name ~= "Fibres"
			and style ~= -13
			and (combs or part:GetAttribute("VertexPigment") or part:GetAttribute("CareerScalp"))
		then
			part.TextureContent = Content.fromObject(record.sheet)
			part:SetAttribute(if combs then "HairFibers" else "Complexion", style)
			return
		end
		local material = record.material:Clone()
		if combs then
			material.AlphaMode = if part.Name == "Fibres"
				then Enum.AlphaMode.Transparency
				else Enum.AlphaMode.Overlay
		end
		material.Color = part.Color
		local previous = part:FindFirstChildOfClass("SurfaceAppearance")
		if previous then
			previous:Destroy()
		end
		material.Parent = part
		if style == -13 and part.Name == "Fibres" then
			part.LocalTransparencyModifier = 0
		end
		if style ~= -2 then
			part:SetAttribute(if combs then "HairFibers" else "Complexion", if style == -13 then -1 else style)
		end
	end
end

function Face.finishSkin(part)
	dress(part, -2)
end

local faces = setmetatable({}, { __mode = "k" })
local function data(head)
	local value = faces[head]
	if value then
		return value
	end
	local seed = head:GetAttribute("FaceSeed")
	local expression = head:FindFirstChild("Expression")
	local lines = head:FindFirstChild("Paupières et lèvres")
	if not (seed and expression and lines) then
		return nil
	end
	local model = head:FindFirstAncestorOfClass("Model")
	local scale = factor * (if model then model:GetScale() else 1)
	local bones = {}
	for _, part in { expression, lines } do
		for _, bone in part.Base:GetChildren() do
			local name = bone.Name
			bones[name] = bones[name] or {}
			table.insert(bones[name], bone)
		end
	end
	value = {
		bones = bones,
		seed = seed,
		scale = scale,
		opening = head:GetAttribute("Opening") or 1,
		pose = table.clone(poses.focus),
		gaze = Vector3.zero,
		detail = expression,
	}
	faces[head] = value
	return value
end

local function move(face, name, offset)
	if face[name] == offset then
		return
	end
	face[name] = offset
	local frame = CFrame.new(offset * face.scale)
	for _, bone in face.bones[name] do
		bone.Transform = frame
	end
end
local function smooth(value: number): number
	local t = math.clamp(value, 0, 1)
	return t * t * (3 - 2 * t)
end

local function blink(clock: number, seed: number): number
	local period = 2.8 + (seed % 17) * 0.105
	local offset = clock + (seed % 37) * 0.17
	local cycle = math.floor(offset / period)
	local t = offset % period - 0.62 - 0.31 * math.sin(cycle * 1.7)
	return if t < 0.059 then smooth(t / 0.059) else 1 - smooth((t - 0.059) / 0.108)
end

function Face.expression(head: BasePart, mood: string?)
	local valid = if mood and poses[mood] then mood else "focus"
	if head:GetAttribute("FaceExpression") ~= valid then
		head:SetAttribute("FaceExpression", valid)
	end
end

function Face.step(head, clock, dt, worldTarget, still)
	local face = data(head)
	if not face or face.detail.Transparency == 1 then
		return
	end
	Motion.step(face, head, clock, dt, still)
	local target = poses[head:GetAttribute("FaceExpression")] or poses.focus
	local p = face.pose
	if target ~= face.last or face.changed or still ~= face.still then
		face.last, face.changed, face.still = target, false, still
		local weight = if still then 1 else 1 - math.exp(-16 * dt)
		for i, y in target do
			p[i] += (y - p[i]) * weight
			if math.abs(p[i] - y) > 0.0001 then
				face.changed = true
			end
		end
	end
	local shut = if still then 0 else blink(clock, face.seed)
	-- Only the relaxed pose has a breathing cycle. Action expressions
	-- interpolate from the actual resting pose, including its last offsets.
	local seed = face.seed
	local phase = clock + (seed % 89) * 0.141
	local relax = if still
		then 0
		else (face.relax or 0) + ((if target == poses.focus then 1 else 0) - (face.relax or 0)) * (1 - math.exp(
			-11 * dt
		))
	face.relax = relax
	local breath = smooth(0.42 + 0.55 * math.sin(phase * (1.42 + 0.034 * (seed % 9)))) * relax
	local lift = smooth(0.5 + 0.51 * math.sin(phase * 0.86) + 0.22 * math.sin(phase * 2.13)) * relax
	move(face, "Arc", v(0, p[2] + lift * 0.0026, 0))
	move(face, "Interne", v(0, p[3] + lift * 0.0014 - shut * 0.0007, 0))
	move(face, "Levre", v(0, p[4] - breath * 0.00235, 0))
	move(face, "Sourire", v(0, p[5] + lift * 0.0022, 0))

	-- Irregular fixation holds, seeded in absolute time for scrubbing.
	local gaze = Vector3.zero
	if not still then
		local beat = math.floor(phase * (0.62 + 0.041 * (seed % 10)) + 0.185 * math.sin(phase * 1.94))
		local fixation = beat * 2.399 + seed % 53
		gaze = v(0.0061 * math.sin(fixation) * math.cos(beat * 0.83), 0.0025 * math.sin(fixation * 1.38), 0)
	end
	if worldTarget and not still then
		local q = head.CFrame:PointToObjectSpace(worldTarget)
		if q.Magnitude > 0.1 and -q.Z > 0.15 * q.Magnitude then
			gaze = v(math.clamp(q.Unit.X * 0.021, -0.013, 0.013), math.clamp(q.Unit.Y * 0.012, -0.005, 0.005), 0)
		end
	end
	face.gaze = if still or (face.gaze - gaze).Magnitude < 0.00002
		then gaze
		else face.gaze:Lerp(gaze, 1 - math.exp(-32 * dt))
	local aperture = p[1] - face.gaze.Y * 4.5
	local lid = aperture + (1 - aperture) * shut
	if face.lid ~= lid then
		move(face, "Haut", v(0, -lid * 0.0195 * face.opening, 0))
		move(face, "Bas", v(0, lid * 0.0135 * face.opening, 0))
		face.lid = lid
	end
	-- Put the catchlight behind both lids for the closed part of a blink.
	local closed = smooth((shut - 0.32) / 0.50)
	move(face, "Regard", face.gaze * (1 - closed) + v(0, 0, 0.016 * closed))
end

local function animated(head, t, label, key, draw, tint)
	local targets = setmetatable({}, {
		__index = function()
			return head
		end,
	})
	local part = Tailor.fit(
		head,
		head,
		"portrait/" .. key .. (if key == "skin" then t.lidKey or t.variant else t.lineKey or t.variant),
		label,
		function(g)
			draw(g, t, factor)
			if t.pilot267 and key == "skin" then
				portraitSkin.unwrap(g, t, factor)
			end
		end,
		tint,
		Enum.Material.SmoothPlastic,
		1,
		nil,
		targets
	)
	part.CastShadow = false
	-- Keep the vertex palette (pupils, brows, whiskers and lip contours).
	-- A colour map here would replace those colours with a flat material.
	if t.pilot267 and key == "skin" then
		portraitSkin.apply(part, true, t.pilotCrop and t.hairRoots)
	elseif t.contour then
		require(script.Parent.CharacterMesh).matte(part)
	elseif t.sculpt then
		part.Material = Enum.Material.Plastic
	end
	part:SetAttribute("PortraitLayer", true)
	return part
end
local function faceSeed(number, name)
	local identity = number
	for i = 1, #name do
		identity = (identity * 33 + string.byte(name, i)) % 65521
	end
	return identity
end

local function facialHair(identity, variant)
	return if variant == 2 or variant == 7
		then 2
		elseif identity % 5 == 1 then 3
		elseif variant == 1 or identity % 3 == 0 then 1
		else 0
end

function Face.startingDesign(profile)
	local hash = faceSeed(profile.number, profile.name)
	local d = require(script.Parent.PlayerDesign).defaults(hash)
	d.beard = 1 + facialHair(hash, d.base)
	d.stache = if d.beard > 1 then 3 else 1
	d.iris = ({ 1, 2, 4, 5 })[(d.base - 1) % 4 + 1]
	return d
end
-- The studio and match variants share the same face but have different
-- hair rigs. Keep the reference scalp rows if the head is reused before
-- the second hair rig is built. No mesh or actor is retained here.
local referenceScalp, referenceKey
function Face.make(model, torso, actor, driversOnly, portrait)
	local skin, hair = actor.skin, actor.hair
	local plan = actor.hairStyle
	local number = if type(plan) == "number" then actor.number or 0 else actor.index or actor.number or 0
	local identity = faceSeed(number, actor.name or "")
	local style = if portrait
		then portrait.cut
		elseif type(plan) == "number" and plan >= 1 and plan <= 120 and plan % 1 == 0 then plan
		else (identity % 8) + 1
	model:SetAttribute("HairStyle", style)
	local d = actor.morph
	local traits = Geometry.clubHead(identity, d, portrait)
	if not portrait and d then
		-- Career players use the same jaw, eyelid and beard geometry as the roster.
		-- Include the palette in the key for vertex-coloured features only.
		traits.sculpt = true
		traits.fuzz, traits.stache = d.beard, d.stache
		traits.whisker = hair:Lerp(Color3.fromRGB(28, 21, 21), 0.34)
		traits.fade = traits.whisker:Lerp(skin, 0.42)
		traits.lineKey ..= "/career/" .. d.beard .. d.stache .. hair:ToHex() .. skin:ToHex()
	end
	if not portrait and d and d.hairLift and d.hairLift ~= 11 then
		traits.profileLift = (d.hairLift - 11) * 0.006
		traits.hairKey ..= "/lift" .. d.hairLift
	end
	if not portrait and d then
		Hair.configure(style, traits, d)
	end
	traits.complexion = skin
	-- Changing just the haircut in the gallery must not replace the face
	-- or stamp this crop's shaved roots on a different hairstyle.
	traits.pilotCrop = traits.pilot267 and traits.flow and traits.flow.pilot
	if traits.sections then
		traits.key ..= "/beard/" .. traits.fuzz
	end
	traits.lineKey = (traits.lineKey or tostring(traits.variant)) .. "/@" .. skin:ToHex()
	local variant = traits.variant
	if portrait then
		model:SetAttribute("FaceShape", traits.surfaceKey)
	end

	local beard = if d then d.beard - 1 else facialHair(identity, variant)
	if not portrait then
		model:SetAttribute("FaceShape", variant)
	end
	model:SetAttribute("BeardStyle", beard)
	local head = Instance.new("Part")
	head.Name = "Tête"
	if traits.sculptId then
		head:SetAttribute("SculptId", traits.sculptId)
	elseif traits.sections then
		head:SetAttribute("SculptId", portrait.uid)
	end
	head:SetAttribute("IntegratedNeck", traits.contour ~= nil)
	head:SetAttribute("Opening", traits.open)
	head.Size = v(0.557 * traits.cheek, 0.83, 0.775) * factor
	head.Color = skin
	head.CFrame = torso.CFrame * CFrame.new(0, 0.64, 0) * require(script.Parent.AthletePose).HeadOffset
	head.Transparency, head.CastShadow = 1, false
	head.Anchored, head.CanQuery, head.CanTouch, head.CanCollide = true, false, false, false
	head.Parent = model
	Face.expression(head, "focus")
	if driversOnly then
		return head
	end
	if (traits.sections or traits.tune) and not actor.hideHair then
		local roots = Hair.roots(style, traits)
		if roots then
			-- Hair and scalp now share a single hairline. Colour the shaved part of
			-- the actual head, including the distant mesh, before adding locks.
			traits.hairRoots = roots
			local shaved = traits.fitHair and traits.fitHair.category == "0"
			traits.rootStrength = if shaved then 0.075 elseif style == 13 then 0.68 else 0.98
			local function channel(base, tint)
				return math.clamp(tint / math.max(base, 0.06), 0.025, 0.97)
			end
			local rootsColor = (traits.tune and traits.tune.root) or hair
			traits.rootTone = Color3.new(
				channel(skin.R, rootsColor.R),
				channel(skin.G, rootsColor.G),
				channel(skin.B, rootsColor.B)
			)
			local suffix = "/roots/"
				.. style
				.. "/"
				.. hair:ToHex()
				.. skin:ToHex()
				.. "/"
				.. (traits.profileLift or 0)
			traits.surfaceKey ..= suffix
		end
	end
	if traits.contour and not traits.sections and (actor.hideHair or style ~= traits.contour.cut) then
		traits.bare = true
		traits.surfaceKey ..= "/bare"
		traits.key ..= "/bare"
	end
	local collar = if traits.contour then { BaseCou = torso } else nil
	local dye = traits.tune and traits.hairRoots
	local surface = Tailor.fit(
		head,
		head,
		"facial/" .. (traits.surfaceKey or variant) .. (if dye then "/salon/" .. skin:ToHex() else ""),
		"Visage sculpté",
		function(g)
			Geometry.build(g, traits, factor)
			if traits.pilot267 then
				referenceScalp, referenceKey = traits.scalpShell, traits.surfaceKey
				portraitSkin.unwrap(g, traits, factor)
			end
			if dye then
				-- A colour map masks the vertex fade. Keep the editor atlas for
				-- facial marks, with the complexion in the mesh itself.
				for _, point in g.points do
					local c = point.shade
					if typeof(c) == "Color3" then
						point.shade = Color3.new(c.R * skin.R, c.G * skin.G, c.B * skin.B)
					end
				end
			end
		end,
		skin,
		Enum.Material.SmoothPlastic,
		1,
		nil,
		collar
	)
	surface:SetAttribute("PortraitLayer", true)
	if dye then
		local mat = surface:FindFirstChildOfClass("SurfaceAppearance")
		if mat then
			mat:Destroy()
		end
		surface.Color = Color3.new(1, 1, 1)
		surface.Material = Enum.Material.Fabric
		surface:SetAttribute("CareerScalp", true)
	end
	if traits.sections then
		surface:SetAttribute("VertexPigment", true)
		-- The pilot overlays sparse root and pore pigment. Preserve the
		-- main complexion on the vertices even when the atlas is unavailable.
		surface:SetAttribute("Complexion", -9 - beard)
		portraitSkin.apply(surface, traits.pilot267, traits.pilotCrop and traits.hairRoots)
	else
		dress(
			surface,
			if collar
					and not traits.bare
					and style == 57
				then -5
				elseif collar and not traits.bare then (if style == 106
					then -7
					elseif style == 99 then -8
					else -6)
				elseif d then 4 + beard + 4 * (d.stache - 1) + 12 * (d.marks - 1)
				else beard
		)
	end
	animated(head, traits, "Paupières et lèvres", "skin", Geometry.relief, skin)
	animated(head, traits, "Expression", "features", Geometry.features, Color3.new(1, 1, 1))
	-- The face animates even when the editor hides the haircut.
	head:SetAttribute("FaceSeed", identity)
	local hue = hair:Lerp(Color3.fromRGB(54, 39, 30), 0.08)
	if style == 57 or style == 34 or (style >= 17 and style <= 32) or style == 99 then
		hue = hair:Lerp(skin, if traits.sections then 0.038 elseif style == 57 then 0.245 else 0.123)
	elseif style == 106 then
		hue = hair:Lerp(Color3.fromRGB(105, 86, 71), 0.39)
	elseif portrait and style == 13 then
		hue = skin:Lerp(
			hair,
			if traits.fitHair and traits.fitHair.category == "0"
				then 0.06
				elseif traits.sections then 0.86
				else 0.24
		)
	end
	local dir = if (if d then d.base else identity) % 2 == 0 then 1 else -1
	if actor.hideHair then
		return head
	end
	if actor.gear and actor.gear.band > 1 then
		Hair.band(head, style, factor, traits, actor.gear.band, actor.accent)
	end
	local groom = traits.contour and traits.contour.cut == style
	if groom and style ~= 106 then
		hue = hair
	end
	if traits.pilot267 and traits.surfaceKey == referenceKey then
		traits.scalpShell = referenceScalp
	end
	local cut, combs = Hair.make(head, hue, style, dir, factor, false, traits, actor.matchKit)
	cut:SetAttribute("PortraitLayer", true)
	local curled = style == 4 or style == 10 or style == 11 or style == 99 or (style >= 57 and style <= 80)
	if groom then
		local mat = cut:FindFirstChildOfClass("SurfaceAppearance")
		if mat then
			mat:Destroy()
		end
		cut.Material = Enum.Material.Fabric
		cut:SetAttribute("VertexPigment", true)
	end
	local fibreChart = if traits.pilotCrop
		then -13
		elseif traits.flow and traits.flow.crop then -3
		elseif traits.flow then -1
		elseif style == 13 or style == 24 or (curled and groom) then -4
		elseif curled then -3
		else -1
	dress(cut, fibreChart)
	if combs then
		if traits.pilotCrop then
			-- Never expose the untextured ribbon while the cutout is being built.
			combs.LocalTransparencyModifier = 1
			combs.Color = hair:Lerp(Color3.fromRGB(62, 49, 42), 0.19)
		end
		dress(combs, fibreChart)
	end
	if actor.matchKit then
		local remote = Tailor.fit(
			head,
			head,
			"distant/" .. (traits.surfaceKey or traits.key or variant),
			"Visage distant",
			function(g)
				Geometry.build(g, traits, factor, true)
			end,
			skin,
			Enum.Material.SmoothPlastic,
			1,
			nil,
			collar
		)
		local crop = Hair.make(head, hue:Lerp(Color3.new(), 0.14), style, dir, factor, true, traits, true)
		remote:SetAttribute("BroadcastLayer", true)
		crop:SetAttribute("BroadcastLayer", true)
	end
	return head
end
return table.freeze(Face)
