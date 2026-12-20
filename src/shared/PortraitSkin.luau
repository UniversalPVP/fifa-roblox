local Assets = game:GetService("AssetService")
local matte = require(script.Parent.CharacterMesh).matte
local atlas

-- A single strand chart for dark tapers. Each meridian has a different
-- pair of real scalp heights. Map only the shaded interval onto the shared
-- chart, reconnecting monotonically to the face, collar and crown.
local clipGuide = require(script.Parent.ScalpBlend).roots(require(script.Parent.HairProfiles).get("J1004725"))
local function remap(y, line, width, lo, span)
	local start = math.min(line, lo) - 0.07
	if y <= start or y >= 0.414 then
		return y
	end
	if y < line then
		return start + (y - start) * (lo - start) / (line - start)
	end
	if y <= line + width then
		return lo + (y - line) * span / width
	end
	return 0.414 - (0.414 - y) * (0.414 - lo - span) / (0.414 - line - width)
end

-- The main head is a stack of meridians, denser around the nose. Keep
-- their sampling all the way through the fade. Split UVs, not vertices,
-- along the back of the neck. Each ear uses a clear patch below the jaw.
local tau = 2 * math.pi
local function latitude(y)
	return math.clamp(0.397 - (math.max(y, -0.364) + math.min(0, y + 0.364) * 0.46) * 0.925, 0.008, 0.986)
end

local function unwrap(g, t, f)
	local origin = t.offset or Vector3.zero
	local uv = {}
	if g.earStart then
		local cols = (g.earStart - 1) / #g.latitudes
		local guides = {}
		if t.clipTexture then
			for i = 0, cols - 1 do
				local theta = i / cols * tau
				local a = theta - 0.61 * math.sin(theta)
				local line, width = t.hairRoots(a)
				local low, span = clipGuide(a)
				guides[i] = { line, math.clamp(width, 0.012, 0.395 - line), low, span }
			end
		end
		for i = 1, g.earStart - 1 do
			local p = g.points[i].p
			local turn = ((i - 1) / cols + 0.5) % 1
			local y = g.latitudes[math.ceil(i / cols)]
			local guide = guides[(i - 1) % cols]
			if guide then
				y = remap(y, guide[1], guide[2], guide[3], guide[4])
			end
			uv[p] = Vector2.new(turn, latitude(y))
		end
	end
	g.project = function(p, chart)
		local q = p / f - origin
		if chart == "pole" then
			return Vector2.new(0.31 + q.X * 0.47, 0.89 + q.Z * 0.22)
		end
		if chart == "auricle" then
			return Vector2.new(
				0.091 + math.clamp(q.Z * 0.36, -0.06, 0.06),
				0.827 - math.clamp(q.Y * 0.41, -0.085, 0.085)
			)
		end
		local a = uv[p]
		if not a then
			-- Mobile islands (upper/lower lids and lip vermilion).
			local stretch = if g.lipBorders then g.lipBorders[p] or 0 else 0
			return Vector2.new(0.5 + 1.14 * q.X, latitude(q.Y + stretch))
		end
		if chart == "nape" and a.X < 0.5 then
			return a + Vector2.xAxis
		end
		return a
	end
	for _, tri in g.faces do
		if not g.earStart then
			tri[4] = "expression"
		elseif tri[4] == nil then
			tri[4] = "pole"
		elseif tri[1] >= g.earStart then
			tri[4] = "auricle"
		else
			local a, b, c = uv[g.points[tri[1]].p].X, uv[g.points[tri[2]].p].X, uv[g.points[tri[3]].p].X
			tri[4] = if math.max(a, b, c) - math.min(a, b, c) > 0.5 then "nape" else "complexion"
		end
	end
end

local function bell(x)
	return math.exp(-x * x)
end

-- Alpha is coverage over the pigments baked into the animated mesh.
-- No transparent geometry or second skin. One atlas is reused in replays.
local function makeReference(cache, roots)
	local w, h = 896, 480
	local step = w * 4
	local field = buffer.create(step * h)
	local gloss = buffer.create(step * h)
	local pigment = buffer.create(step * h)
	local random = Random.new(4725268)
	local function tint(k, red, green, blue, a)
		if a > buffer.readu8(pigment, k + 3) then
			buffer.writeu32(pigment, k, red + 256 * green + 65536 * blue + 16777216 * math.floor(a))
		end
	end
	local function checkpoint()
		if os.clock() - cache.slice > 0.002 then
			task.wait()
			cache.slice = os.clock()
		end
	end
	cache.slice = os.clock()
	local lines, spans, xs = table.create(w), table.create(w), table.create(w)
	for i = 0, w - 1 do
		local theta = ((i + 0.5) / w - 0.5) * tau
		local a = theta - 0.61 * math.sin(theta)
		xs[i] = math.abs(theta) / 7.08
		if roots then
			lines[i], spans[i] = roots(a % tau)
		end
	end
	for j = 0, h - 1 do
		local y = (0.397 - (j + 0.5) / h) / 0.925
		local brow = bell((y - 0.104) / 0.078)
		local eye = bell((y + 0.011) / 0.044)
		local alar = bell((y + 0.119) / 0.075)
		local mouth = bell((y + 0.224) / 0.046)
		local chin = bell((y + 0.31) / 0.063)
		local bottom = math.clamp((0.405 + y) * 11, 0, 1)
		for i = 0, w - 1 do
			local k = j * step + i * 4
			local x = xs[i]
			local mid = bell(x / 0.183)
			local lid = eye * bell((x - 0.12) / 0.072)
			local lip = mouth * bell(x / 0.112)
			local cheek = alar * bell((x - 0.163) / 0.071)
			local nose = alar * bell(x / 0.066)
			local flush = math.noise(i * 0.044, j * 0.042, 8.75)
			local blot = math.noise(i * 0.117, j * 0.135, 1.34)
			local skin = bottom * (1 - 0.95 * lid - 0.89 * lip)
			local r = 217
				+ 12 * blot
				+ 11 * flush
				- (nose * 42 + mid * (brow * 26 + chin * 14) + lip * 23 + lid * 18 + cheek * 12) * bottom
			local warm = skin * (9 * cheek + 7 * nose + flush * 19 + blot * 11)
			if warm > 0 then
				tint(k, 183, 68, 32, warm)
			else
				tint(k, 76, 45, 34, -warm * 0.61)
			end
			local ridges = math.noise(i * 0.335, j * 0.36, 5.1)
			local height = skin * (blot * 0.049 + ridges * 0.041)
			if skin > 0.21 and y < 0.24 then
				-- Scattered openings with locally varying diameter and a
				-- shallow rim. Keep eyelids and lip edges nearly smooth.
				local pore = math.noise(i * 0.461, j * 0.524, 2.77) + blot * 0.145
				local core = math.clamp((pore - 0.237) * 2.65, 0, 1)
				local depth = core * skin * (0.62 + 0.35 * nose + 0.19 * cheek)
				height += math.max(0, 0.036 - 0.33 * math.abs(pore - 0.21)) * skin - depth * 0.114
				tint(k, 40, 16, 14, depth * 33)
				r += depth * 26
			end
			buffer.writef32(field, k, height)
			buffer.writeu32(gloss, k, 0xff000000 + math.floor(math.clamp(r, 151, 244)) * 65793)
		end
		checkpoint()
	end
	-- Group the finer changes of colour on the cheeks, away from moving
	-- islands. A few faint spots irregular in shape and size.
	for _ = 1, 104 do
		local side = if random:NextNumber() < 0.5 then -1 else 1
		local x0 = w * (0.5 + random:NextNumber(0.103, 0.294) * side)
		local y0 = h * latitude(random:NextNumber(-0.174, -0.041))
		local size = random:NextNumber(0.55, 1.79)
		local strength = random:NextNumber(10, 52)
		for y = math.floor(y0) - 3, math.floor(y0) + 3 do
			for x = math.floor(x0) - 3, math.floor(x0) + 3 do
				local d = ((x - x0) ^ 2 * 0.9 + (y - y0) ^ 2) / size ^ 2
				tint(y * step + x * 4, 64, 27, 18, strength * math.exp(-d))
			end
		end
	end
	-- Same pores and unpainted skin for light hair and bald heads.
	local unshaved = buffer.create(step * h)
	buffer.copy(unshaved, 0, pigment)
	-- Each pin hair follows the actual clipper guide, then fans out
	-- towards the ear. Wrap individual hairs over the posterior seam.
	if roots then
		for i = 0, w - 1 do
			local temple = math.clamp((xs[i] - 0.18) * 14, 0, 1)
			local width = spans[i]
			local low = lines[i]
			local count = math.ceil(width * h * (0.68 + 0.27 * temple))
			local tilt = 0.56 * math.sin(2 * tau * i / w + 0.9) + 0.25 * math.sin(i * 0.067)
			for _ = 1, count do
				local u = random:NextNumber() ^ 0.80
				local y = low + width * u
				local x0 = i + random:NextNumber(-0.5, 0.5)
				local y0 = latitude(y) * h
				local amount = math.clamp((u + 0.018) * 2.67, 0, 1)
				local strand = random:NextNumber(0.53, 1.1) * (0.78 + 1.65 * u)
				local lum = random:NextInteger(12, 44)
				local opacity = amount * random:NextNumber(75, 181)
				local dir = tilt + random:NextNumber(-0.62, 0.62)
				for s = 0, math.ceil(strand) do
					local t = s / strand
					local x = x0 + s * dir
					local y1 = math.floor(y0 + s)
					if y1 < 0 or y1 >= h then
						continue
					end
					for j = math.floor(x), math.floor(x) + 1 do
						local k = y1 * step + (j % w) * 4
						local coverage = math.max(0, 1 - math.abs(x - j)) * (1 - 0.65 * t * t)
						tint(k, lum, math.floor(lum * 0.79), math.floor(lum * 0.68), opacity * coverage)
						buffer.writef32(field, k, buffer.readf32(field, k) + 0.08 * coverage * amount)
					end
				end
			end
			if i % 12 == 0 then
				checkpoint()
			end
		end
	end
	local relief = buffer.create(step * h)
	for j = 0, h - 1 do
		for i = 0, w - 1 do
			local k = j * step + i * 4
			local dx = buffer.readf32(field, j * step + ((i - 1) % w) * 4)
				- buffer.readf32(field, j * step + ((i + 1) % w) * 4)
			local dy = if j == 0 or j == h - 1
				then 0
				else buffer.readf32(field, k + step) - buffer.readf32(field, k - step)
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
		checkpoint()
	end
	local size = Vector2.new(w, h)
	local function map(data)
		local img = Assets:CreateEditableImage({ Size = size })
		if not img then
			return nil
		end
		table.insert(cache.images, img)
		img:WritePixelsBuffer(Vector2.zero, size, data)
		checkpoint()
		return Content.fromObject(img)
	end
	local color = map(pigment)
	if not color then
		return nil
	end
	local rough = map(gloss)
	local normal = if rough then map(relief) else nil
	local template =
		Assets:CreateSurfaceAppearanceAsync({ ColorMap = color, RoughnessMap = rough, NormalMap = normal })
	template.AlphaMode = Enum.AlphaMode.Overlay
	local plainColor = map(unshaved)
	if plainColor then
		cache.plain = Assets:CreateSurfaceAppearanceAsync({
			ColorMap = plainColor,
			RoughnessMap = rough,
			NormalMap = normal,
		})
		cache.plain.AlphaMode = Enum.AlphaMode.Overlay
	end
	return template
end

local function applyDermis(dermis, part)
	local previous = part:FindFirstChildOfClass("SurfaceAppearance")
	if not part.Parent or not previous then
		return
	end
	local template = if part:GetAttribute("SkinChart") == "plain" then dermis.plain else dermis.template
	if not template then
		return
	end
	local material = template:Clone()
	material.Color = part.Color
	previous:Destroy()
	material.Parent = part
	part:SetAttribute("PigmentOverlay", material.ColorMapContent ~= Content.none)
	part:SetAttribute("MicroNormal", material.NormalMapContent ~= Content.none)
	part:SetAttribute("SkinRelief", material.RoughnessMapContent ~= Content.none)
end

local function portraitSkin(part, traits)
	-- The approved crop remains byte-for-byte independent of the order
	-- in which other players load. No per-player texture allocation.
	local roots = if traits.pilotCrop then traits.hairRoots elseif traits.clipTexture then clipGuide else nil
	local key = if not roots then "plain" elseif traits.pilotCrop then "reference" else "taper"
	part:SetAttribute("SkinChart", key)
	local dermis = atlas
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
	atlas = dermis
	task.defer(function()
		local ok, template = pcall(makeReference, dermis, clipGuide)
		local pending = dermis.waiting
		dermis.waiting = nil
		if not ok or not template then
			for _, image in dermis.images do
				image:Destroy()
			end
			table.clear(dermis.images)
			atlas = nil
			return
		end
		dermis.template = template
		for _, mesh in pending do
			applyDermis(dermis, mesh)
		end
	end)
end

return { apply = portraitSkin, unwrap = unwrap }
