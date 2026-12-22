-- Original two-panel shirt atlas. The centre-front is seen along +Z and
-- centre-back along -Z. Positive print X always points to the viewer's right.
local AssetService = game:GetService("AssetService")
local Crest = require(script.Parent.ClubCrest)
local Config = require(script.Parent.Config)
local Livery = require(script.Parent.KitLivery)
local Print = {}
local W, H = 512, 256
local paper = Color3.fromRGB(248, 250, 242)
local ink = Color3.fromRGB(14, 22, 38)
local plates, order = {}, {}

-- Outlines on a 12 by 20 grid. Second and third paths are counters.
local figures = {
	[0] = { { 2, 0, 10, 0, 12, 2, 12, 18, 10, 20, 2, 20, 0, 18, 0, 2 }, { 3.5, 3, 8.5, 3, 8.5, 17, 3.5, 17 } },
	[1] = { { 0, 3, 5, 0, 9, 0, 9, 17, 12, 17, 12, 20, 1, 20, 1, 17, 5, 17, 5, 4, 0, 7 } },
	[2] = {
		{
			0,
			2,
			2,
			0,
			10,
			0,
			12,
			2,
			12,
			8,
			3.6,
			15,
			3.6,
			17,
			12,
			17,
			12,
			20,
			0,
			20,
			0,
			13,
			8.4,
			6.6,
			8.4,
			3,
			3.6,
			3,
			3.6,
			6,
			0,
			6,
		},
	},
	[3] = {
		{
			0,
			2,
			2,
			0,
			10,
			0,
			12,
			2,
			12,
			8,
			10,
			10,
			12,
			12,
			12,
			18,
			10,
			20,
			2,
			20,
			0,
			18,
			0,
			15,
			3.6,
			15,
			3.6,
			17,
			8.4,
			17,
			8.4,
			11.5,
			4,
			11.5,
			4,
			8.5,
			8.4,
			8.5,
			8.4,
			3,
			3.6,
			3,
			3.6,
			5,
			0,
			5,
		},
	},
	[4] = {
		{ 6, 0, 11, 0, 11, 12, 12, 12, 12, 15, 11, 15, 11, 20, 7.5, 20, 7.5, 15, 0, 15, 0, 12 },
		{
			3.5,
			12,
			7.5,
			12,
			7.5,
			4,
		},
	},
	[5] = {
		{
			0,
			0,
			12,
			0,
			12,
			3,
			3.5,
			3,
			3.5,
			8,
			10,
			8,
			12,
			10,
			12,
			18,
			10,
			20,
			2,
			20,
			0,
			18,
			0,
			15,
			3.6,
			15,
			3.6,
			17,
			8.4,
			17,
			8.4,
			11,
			0,
			11,
		},
	},
	[6] = {
		{
			0,
			2,
			2,
			0,
			10,
			0,
			12,
			2,
			12,
			5,
			8.5,
			5,
			8.5,
			3,
			3.5,
			3,
			3.5,
			8,
			10,
			8,
			12,
			10,
			12,
			18,
			10,
			20,
			2,
			20,
			0,
			18,
		},
		{ 3.5, 11, 8.5, 11, 8.5, 17, 3.5, 17 },
	},
	[7] = { { 0, 0, 12, 0, 12, 3, 6, 20, 2, 20, 8, 3, 3.5, 3, 3.5, 6, 0, 6 } },
	[8] = {
		{ 0, 2, 2, 0, 10, 0, 12, 2, 12, 8, 10, 10, 12, 12, 12, 18, 10, 20, 2, 20, 0, 18, 0, 12, 2, 10, 0, 8 },
		{ 3.5, 3, 8.5, 3, 8.5, 8.5, 3.5, 8.5 },
		{ 3.5, 11.5, 8.5, 11.5, 8.5, 17, 3.5, 17 },
	},
	[9] = {
		{
			0,
			2,
			2,
			0,
			10,
			0,
			12,
			2,
			12,
			18,
			10,
			20,
			2,
			20,
			0,
			18,
			0,
			15,
			3.5,
			15,
			3.5,
			17,
			8.5,
			17,
			8.5,
			12,
			2,
			12,
			0,
			10,
		},
		{ 3.5, 3, 8.5, 3, 8.5, 9, 3.5, 9 },
	},
}
local function rgba(c)
	return 4278190080 + math.round(c.R * 255) + 256 * math.round(c.G * 255) + 65536 * math.round(c.B * 255)
end

local function polygon(buf, paths, x, y, unit, color, outline, heightScale)
	local sy = heightScale or unit
	local spans = {}
	for _, path in paths do
		local x0, y0 = x + path[#path - 1] * unit, y + path[#path] * sy
		for i = 1, #path, 2 do
			local x1, y1 = x + path[i] * unit, y + path[i + 1] * sy
			for r = math.ceil(math.min(y0, y1) - 0.5), math.ceil(math.max(y0, y1) - 0.5) - 1 do
				local row = spans[r] or {}
				spans[r] = row
				table.insert(row, x0 + (x1 - x0) * (r + 0.5 - y0) / (y1 - y0))
			end
			x0, y0 = x1, y1
		end
	end
	for r, row in spans do
		table.sort(row)
		if outline then
			for j = 1, #row - 1, 2 do
				for u = math.ceil(row[j] - 0.5) - 1, math.ceil(row[j + 1] - 0.5) do
					local index = (r * W + u) * 4
					buffer.writeu32(buf, index - W * 4, outline)
					buffer.writeu32(buf, index + W * 4, outline)
					buffer.writeu32(buf, index, outline)
				end
			end
		end
	end
	for r, row in spans do
		for j = 1, #row - 1, 2 do
			for u = math.ceil(row[j] - 0.5), math.ceil(row[j + 1] - 0.5) - 1 do
				buffer.writeu32(buf, (r * W + u) * 4, color)
			end
		end
	end
end

-- The chest and the label on the back use the same bespoke outlines as
-- the crests. Shear and widths are precomputed once for each glyph.
local alphabet = require(script.Parent.KitLetters)
local glyphs = {}
local function glyph(key, outlines)
	local width, slanted = 0, {}
	for i, path in outlines do
		local outline = table.create(#path)
		for j = 1, #path, 2 do
			local x, y = path[j], path[j + 1]
			width = math.max(width, x)
			outline[j], outline[j + 1] = x + (8 - y) * 0.15, y
		end
		slanted[i] = outline
	end
	glyphs[key] = { width = width, regular = outlines, italic = slanted }
end
for key, paths in alphabet do
	glyph(key, paths)
end
glyph("-", { { 0, 7, 8, 7, 8, 10, 0, 10 } })
glyph("'", { { 0, 5, 1, 0, 4, 0, 2, 5 } })

local function lettering(buf, name, plate, edge)
	local front = edge ~= nil
	local spacing = if front then 3 else 2
	local width = -spacing
	for i = 1, #name do
		width += glyphs[name:sub(i, i)].width + spacing
	end
	if width <= 0 then
		return
	end
	local scale = if front then math.min(88 / width, 1.65) else math.min(111 / width, 0.94)
	local center = if front then 128 else 384
	local x = center - width * scale / 2
	for i = 1, #name do
		local letter = glyphs[name:sub(i, i)]
		if front then
			polygon(buf, letter.italic, x, 114, scale, plate, edge)
		else
			local t = (x + letter.width * scale / 2 - center) / 56
			polygon(buf, letter.regular, x, 68 - 4 * t * t, scale, plate, nil, 0.93)
		end
		x += (letter.width + spacing) * scale
	end
end

local latin = {}
for key, chars in
	{
		A = "ÀÂÄÁÃÅàâäáãåĀāĄąĂă",
		E = "ÉÈÊËéèêëĚěĒēĘęĖė",
		I = "ÎÏÌÍîïìíİıĪī",
		O = "ÔÖÒÓÕôöòóõØøŐőŌō",
		U = "ÙÛÜÚùûüúŮůŰűŪū",
		Y = "ŸÿÝý",
		C = "ÇçČčĆćĈĉĊċ",
		D = "ĐđÐðĎď",
		G = "ĞğĢģĜĝĠġ",
		H = "ĤĥĦħ",
		J = "Ĵĵ",
		K = "Ķķ",
		L = "ŁłĽľĹĺĻļ",
		R = "ŘřŔŕŖŗ",
		S = "ŠšŞşŚśŜŝȘș",
		SS = "ß",
		T = "ŤťŢţȚț",
		W = "Ŵŵ",
		Z = "ŽžŹźŻż",
		TH = "Þþ",
		N = "ÑñŃńŇňŅņ",
		OE = "Œœ",
		AE = "Ææ",
		["'"] = "’",
	}
do
	for _, c in utf8.codes(chars) do
		latin[utf8.char(c)] = key
	end
end
function Print.surname(name)
	local stem = (name or ""):gsub("%s+[Jj][Rr]%.?%s*$", "")
	local last = stem:match("%S+%s*$") or ""
	return (last:gsub(utf8.charpattern, latin):upper():gsub("[^A-Z'%-]", "")):sub(1, 18)
end

-- No team crest on a neutral training kit. Keeper plates carry the club
-- badge too, with a different fabric and their own colour scheme.
-- Disjoint namespaces even with more than 200 teams in the catalog.
local outfield, keeper = 100, 100 + #Config.Clubs
function Print.design(club, isKeeper)
	if not club then
		return if isKeeper then 5 else 1
	end
	return (if isKeeper then keeper else outfield) + club
end

local function master(shirt, accent, design, kit)
	local buf = buffer.create(W * H * 4)
	local dark = shirt:Lerp(ink, 0.31)
	local gloves = design == 5 or design > keeper
	local club = Config.Clubs[design - (if gloves then keeper else outfield)]
	local style, bottom, sleeves, trim = Livery.palette(if club then club.id else nil, kit, gloves, shirt, accent)
	local high = shirt.R * 0.30 + shirt.G * 0.58 + shirt.B * 0.12 > 0.63
	local print = rgba(if high then ink else paper)
	local secondary = rgba(accent)
	local base = rgba(shirt)
	local weave = { base, rgba(shirt:Lerp(ink, 0.045)), rgba(shirt:Lerp(paper, 0.024)), base }
	local seam = rgba(dark)
	-- A small jacquard repeat, duplicated in native memory before printing.
	for y = 0, 3 do
		for x = 0, 7 do
			buffer.writeu32(buf, (y * W + x) * 4, weave[(x + y * 3) % 4 + 1])
		end
		for x = 8, W - 1, 8 do
			buffer.copy(buf, (y * W + x) * 4, buf, y * W * 4, 32)
		end
	end
	for y = 4, H - 1, 4 do
		buffer.copy(buf, y * W * 4, buf, 0, W * 16)
	end
	-- Keep this panel outside the lettering on the back of the shirt.
	for _, cx in { 128, 384 } do
		for _, s in { -1, 1 } do
			polygon(
				buf,
				{ { s * 63, 89, s * 91, 89, s * 91, 240, s * 73, 240, s * 59, 166 } },
				cx,
				0,
				1,
				rgba(shirt:Lerp(ink, 0.17))
			)
		end
	end
	Livery.paint(style, shirt, trim, function(path, pigment, back)
		polygon(buf, { path }, if back then 384 else 128, 0, 1, rgba(pigment))
	end)
	-- Low-contrast raglan seams. The colour and the cuff identify the
	-- club without a second graphic drawn through the numeral or badges.
	local stitch = rgba(shirt:Lerp(ink, 0.14))
	for _, cx in { 128, 384 } do
		for _, s in { -1, 1 } do
			polygon(
				buf,
				{ { s * 35, 34, s * 38, 34, s * 57, 52, s * 67, 80, s * 65, 80, s * 55, 54 } },
				cx,
				0,
				1,
				stitch
			)
		end
		for x = cx - 65, cx + 65, 3 do
			buffer.writeu32(buf, (234 * W + x) * 4, stitch)
		end
	end
	local code = if club and not club.national then club.code else nil
	if design ~= 0 then
		if club then
			Crest.draw(buf, W, 157, 65, 25, club.id)
		else
			local shield = {
				{ 0, 1, 11, 0, 22, 1, 21, 15, 17, 20, 11, 24, 5, 20, 1, 15 },
				{
					2,
					3,
					11,
					2,
					20,
					3,
					19,
					14,
					16,
					18,
					11,
					21,
					6,
					18,
					3,
					14,
				},
			}
			polygon(buf, shield, 158, 66, 0.96, print)
			polygon(buf, { { 0, 12, 6, 0, 10, 0, 4, 12 }, { 6, 12, 11, 3, 13, 12 } }, 162, 71, 1, secondary)
		end
		polygon(
			buf,
			{ { 0, 10, 5, 1, 10, 1, 5, 10 }, { 8, 10, 13, 1, 18, 1, 13, 10 }, { 15, 10, 20, 2, 23, 10 } },
			76,
			71,
			0.92,
			print
		)
		polygon(buf, { { 0, 0, 12, 0, 10, 3, 0, 3 } }, 77, 87, 1, secondary)
		polygon(buf, { { 0, 4, 3, 0, 6, 0, 3, 4 }, { 5, 4, 8, 0, 11, 0, 8, 4 } }, 378, 48, 1, print)
		polygon(buf, { { 0, 0, 20, 0, 20, 8, 0, 8 } }, 169, 218, 1, seam)
		polygon(buf, { { 0, 0, 9, 0, 9, 2, 0, 2 } }, 171, 221, 1, secondary)
	end
	if code and code:match("^[A-Z]+$") then
		lettering(buf, code, print, if high then rgba(paper) else rgba(ink))
	else
		code = nil
	end
	-- The unused valley between torso charts holds both leg markings.
	local fill = rgba(bottom)
	for y = 8, 238 do
		for x = 237, 275 do
			buffer.writeu32(buf, (y * W + x) * 4, fill)
		end
	end
	if club then
		Crest.draw(buf, W, 248, 157, 17, club.id)
	elseif design == 5 then
		polygon(
			buf,
			{ { 0, 1, 16, 1, 14, 13, 8, 17, 2, 13 }, { 2, 3, 14, 3, 12, 12, 8, 15, 4, 12 } },
			248,
			157,
			1,
			rgba(paper)
		)
	end
	-- Reserved texels for the sock-like knit bands of the sleeves and collar.
	for i, c in
		{ base, secondary, seam, print, fill, rgba(sleeves), rgba(if sleeves == accent then shirt else accent) }
	do
		for y = 248, 255 do
			for x = i * 16 - 7, i * 16 + 7 do
				buffer.writeu32(buf, (y * W + x) * 4, c)
			end
		end
	end
	return {
		pixels = buf,
		print = print,
		code = code,
		leg = rgba(Livery.contrast(bottom)),
		border = rgba(shirt:Lerp(ink, 0.57)),
	}
end

function Print.uv(p, chart)
	if chart == "front" or chart == "back" then
		-- Cap both panels before the shorts strip (237..275) and before
		-- the constant-colour cuff swatches. Long hems can pass y=256.
		local x = math.clamp(p.X * 196, -100, 100)
		local y = math.clamp(134 - p.Y * 170, 6, 242)
		return Vector2.new((if chart == "front" then 128 - x else 384 + x) / W, y / H)
	end
	return Vector2.new(16 * chart / W, 252 / H)
end

function Print.pixels(shirt, accent, design, number, name, kit)
	kit = kit or 1
	local key = shirt:ToHex() .. accent:ToHex() .. "/" .. design .. "/" .. kit
	local plate = plates[key]
	if not plate then
		plate = master(shirt, accent, design, kit)
		if #order >= 6 then
			plates[table.remove(order, 1)] = nil
		end
		plates[key] = plate
		table.insert(order, key)
	end
	local out = buffer.create(W * H * 4)
	buffer.copy(out, 0, plate.pixels)
	if design ~= 0 then
		local str = tostring(number)
		local function stamp(cx, cy, unit, pigment)
			for i = 1, #str do
				local digit = figures[tonumber(str:sub(i, i))]
				if not digit then
					continue
				end
				local x = cx + ((i - (#str + 1) * 0.5) * 15 - 6) * unit
				local y = cy - 10 * unit
				polygon(out, digit, x + 1, y + 1, unit, plate.border)
				polygon(out, digit, x, y, unit, pigment or plate.print)
			end
		end
		lettering(out, Print.surname(name), plate.print)
		if not plate.code then
			stamp(128, 129, 1.24)
		end
		stamp(384, 139, 3.53)
		stamp(256, 68, 0.82, plate.leg)
	end
	return out
end

local function apply(part, shirt, accent, bake)
	local design = part:GetAttribute("PrintDesign")
	if not design then
		return
	end
	local number = part:GetAttribute("PrintNumber")
	local name = part:GetAttribute("PrintName") or ""
	local kit = part:GetAttribute("PrintKit") or 1
	local key = shirt:ToHex() .. accent:ToHex() .. "/" .. design .. "/" .. kit .. "/" .. number .. "/" .. name
	part.Color = shirt
	if part:GetAttribute("PrintKey") == key and part.TextureContent ~= Content.none then
		return
	end
	-- Reuse the pixel plate, never a texture from a destroyed preview rig.
	-- Studio can still read its pixels while rendering a black shirt on the next rig.
	local size = Vector2.new(W, H)
	local texture = AssetService:CreateEditableImage({ Size = size })
	if not texture then
		error("Budget des images dynamiques épuisé")
	end
	texture:WritePixelsBuffer(Vector2.zero, size, Print.pixels(shirt, accent, design, number, name, kit))
	local content = Content.fromObject(texture)
	if bake then
		-- A match strip is static. Retaining 25 editable 512 x 256 images
		-- can exhaust the same budget used by the face and body builders.
		local ok, status, frozen = pcall(AssetService.CreateDataModelContentAsync, AssetService, content)
		if not part.Parent then
			texture:Destroy()
			return
		end
		if ok and status == Enum.CreateContentResult.Success and frozen ~= Content.none then
			content = frozen
			texture:Destroy()
		end
	end
	part.TextureContent = content
	local shorts = part.Parent:FindFirstChild("Short à empiècements")
	if shorts then
		shorts.TextureContent = part.TextureContent
	end
	part:SetAttribute("PrintKey", key)
end
local warned = false
function Print.apply(part, shirt, accent, bake)
	local ok, message = pcall(apply, part, shirt, accent, bake)
	if not ok then
		part.TextureContent = Content.none
		part:SetAttribute("PrintKey", nil)
		if not warned then
			warn("Impression du maillot", message)
			warned = true
		end
	end
end

-- Only the match loader uses this queue. Keep previews synchronous, and
-- prevent MatchKits from mounting a shirt until both pieces share its atlas.
local queue, writers = {}, 0
local function writeKits()
	while #queue > 0 do
		local nextKit = table.remove(queue, 1)
		local model, part = nextKit[1], nextKit[2]
		if part.Parent == model then
			Print.apply(part, nextKit[3], nextKit[4], true)
		end
		model:SetAttribute("SculptPending", math.max(0, (model:GetAttribute("SculptPending") or 1) - 1))
	end
	writers -= 1
end

function Print.match(model, part, shirt, accent)
	model:SetAttribute("SculptPending", (model:GetAttribute("SculptPending") or 0) + 1)
	table.insert(queue, { model, part, shirt, accent })
	if writers < 2 then
		writers += 1
		task.defer(writeKits)
	end
end
return table.freeze(Print)
