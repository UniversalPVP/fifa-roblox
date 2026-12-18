-- Original two-panel shirt atlas. The centre-front is seen along +Z and
-- centre-back along -Z. Positive print X always points to the viewer's right.
local AssetService = game:GetService("AssetService")
local Crest = require(script.Parent.ClubCrest)
local Config = require(script.Parent.Config)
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

local function polygon(buf, paths, x, y, unit, color)
	local spans = {}
	for _, path in paths do
		local x0, y0 = x + path[#path - 1] * unit, y + path[#path] * unit
		for i = 1, #path, 2 do
			local x1, y1 = x + path[i] * unit, y + path[i + 1] * unit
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
		for j = 1, #row - 1, 2 do
			for u = math.ceil(row[j] - 0.5), math.ceil(row[j + 1] - 0.5) - 1 do
				buffer.writeu32(buf, (r * W + u) * 4, color)
			end
		end
	end
end

-- Original compact capitals. Each column encodes seven rows, top bit at the baseline.
local alphabet = {
	A = { 126, 9, 9, 9, 126 },
	B = { 127, 73, 73, 73, 54 },
	C = { 62, 65, 65, 65, 34 },
	D = { 127, 65, 65, 65, 62 },
	E = { 127, 73, 73, 73, 65 },
	F = { 127, 9, 9, 9, 1 },
	G = { 62, 65, 73, 73, 122 },
	H = { 127, 8, 8, 8, 127 },
	I = { 65, 127, 65 },
	J = { 32, 64, 65, 63 },
	K = { 127, 8, 20, 34, 65 },
	L = { 127, 64, 64, 64 },
	M = { 127, 2, 12, 2, 127 },
	N = { 127, 4, 8, 16, 127 },
	O = { 62, 65, 65, 65, 62 },
	P = { 127, 9, 9, 9, 6 },
	Q = { 62, 65, 81, 33, 94 },
	R = { 127, 9, 25, 41, 70 },
	S = { 38, 73, 73, 73, 50 },
	T = { 1, 1, 127, 1, 1 },
	U = { 63, 64, 64, 64, 63 },
	V = { 31, 32, 64, 32, 31 },
	W = { 127, 32, 24, 32, 127 },
	X = { 99, 20, 8, 20, 99 },
	Y = { 3, 4, 120, 4, 3 },
	Z = { 97, 81, 73, 69, 67 },
	["-"] = { 8, 8, 8 },
	["'"] = { 3 },
}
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
	local last = (name or ""):match("%S+$") or ""
	return (last:gsub(utf8.charpattern, latin):upper():gsub("[^A-Z'%-]", "")):sub(1, 18)
end

local function lettering(buf, name, plate)
	local width = -1
	for i = 1, #name do
		width += #alphabet[name:sub(i, i)] + 1
	end
	if width < 1 then
		return
	end
	local step = math.min(2.4, 111 / width)
	local start = 384 - width * step / 2
	local column = 0
	for i = 1, #name do
		local glyph = alphabet[name:sub(i, i)]
		for _, bits in glyph do
			local x = math.round(start + column * step)
			local edge = math.round(start + (column + 1) * step)
			local y = 65 + math.round(4 * (1 - ((x - 384) / 56) ^ 2))
			for j = 0, 6 do
				if bit32.btest(bits, 2 ^ j) then
					for r = y + 2 * j, y + 2 * j + 1 do
						for u = x, edge - 1 do
							buffer.writeu32(buf, 4 * (r * W + u), plate.print)
						end
					end
				end
			end
			column += 1
		end
		column += 1
	end
end

local function master(shirt, accent, design)
	local buf = buffer.create(W * H * 4)
	local dark = shirt:Lerp(ink, 0.31)
	local bright = shirt:Lerp(accent, 0.24)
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
	for _, cx in { 128, 384 } do
		for _, s in { -1, 1 } do
			polygon(buf, { { 0, 0, 19, 0, 24, 115, 14, 211, 0, 211 } }, cx + s * 96 - 12, 31, 1, seam)
			for i = 0, 12 do
				local left = cx + s * (22 + i * 5)
				local slope = if design % 2 == 0 then -15 else s * 12
				polygon(
					buf,
					{ { 0, 0, 1.3, 0, 1.3 + slope, 57, slope, 57 } },
					left,
					137,
					1,
					rgba(shirt:Lerp(ink, 0.11))
				)
			end
		end
	end
	-- Side insets follow the silhouette instead of disappearing beyond the UV chart.
	for _, cx in { 128, 384 } do
		for _, s in { -1, 1 } do
			local panel = { { s * 66, 0, s * 92, 0, s * 92, 138, s * 65, 138, s * 58, 104 } }
			polygon(buf, panel, cx, 94, 1, seam)
			polygon(
				buf,
				{ { s * 66, 0, s * 68, 0, s * 60, 104, s * 67, 139, s * 65, 139, s * 58, 104 } },
				cx,
				94,
				1,
				secondary
			)
			polygon(buf, { { s * 34, 0, s * 36, 0, s * 82, 15, s * 82, 19 } }, cx, 34, 1, secondary)
		end
	end
	if design == 5 then
		for j = 0, 8 do
			polygon(
				buf,
				{ { 0, 23, 112, 0, 112, 7, 0, 30 } },
				72,
				95 + 12 * j,
				1,
				if j % 3 == 0 then seam else rgba(bright)
			)
		end
	elseif design > 100 and design % 5 == 1 then
		polygon(buf, { { 0, 0, 20, 0, 142, 163, 120, 163 } }, 56, 58, 1, rgba(shirt:Lerp(accent, 0.72)))
	elseif design > 100 and design % 5 == 2 then
		for j = 0, 5 do
			polygon(buf, { { 0, 0, 148, 0, 148, 12, 0, 12 } }, 54, 65 + j * 27, 1, rgba(shirt:Lerp(accent, 0.55)))
		end
	elseif design > 100 and design % 5 == 3 then
		polygon(buf, { { 0, 0, 74, 0, 74, 177, 0, 177 } }, 128, 55, 1, rgba(shirt:Lerp(accent, 0.48)))
	elseif design > 100 and design % 5 == 4 then
		for j = -2, 2 do
			polygon(buf, { { 0, 0, 12, 0, 12, 173, 0, 173 } }, 122 + j * 28, 55, 1, rgba(shirt:Lerp(accent, 0.60)))
		end
	elseif design == 2 or design == 4 then
		for j = -2, 2 do
			polygon(buf, { { 0, 0, 11, 0, 11, 176, 0, 176 } }, 123 + j * 24, 55, 1, rgba(shirt:Lerp(ink, 0.12)))
		end
	end
	-- Keep the raised shoulder yoke, vent perforations and twin-needle seams on the team master.
	-- The number and name are the only stamps reprinted per player.
	local piping = rgba(shirt:Lerp(accent, 0.42))
	local inset = rgba(shirt:Lerp(ink, 0.19))
	local vent = rgba(shirt:Lerp(ink, 0.35))
	for _, cx in { 128, 384 } do
		for _, side in { -1, 1 } do
			polygon(
				buf,
				{ { side * 26, 19, side * 86, 20, side * 86, 77, side * 63, 67, side * 38, 42 } },
				cx,
				0,
				1,
				inset
			)
			polygon(buf, { { side * 29, 23, side * 88, 42, side * 88, 47, side * 34, 30 } }, cx, 0, 1, secondary)
			polygon(buf, { { side * 31, 31, side * 70, 71, side * 68, 71, side * 31, 34 } }, cx, 0, 1, piping)
			for y = 111, 202, 4 do
				local x = cx + side * (70 - math.floor((y - 111) / 15))
				for i = 0, 3 do
					buffer.writeu32(buf, (y * W + x + side * (i * 3 + y % 3)) * 4, vent)
				end
			end
		end
		for _, y in { 229, 232 } do
			for x = cx - 65, cx + 65, 3 do
				buffer.writeu32(buf, (y * W + x) * 4, inset)
			end
		end
	end
	local mid = rgba(bright)
	for _, s in { -1, 1 } do
		local rise = if design % 3 == 0 then -s * 34 else 32
		polygon(
			buf,
			{ { 0, 0, s * 78, -rise, s * 78, 17 - rise, 0, 17 } },
			128,
			119,
			1,
			rgba(shirt:Lerp(ink, 0.17))
		)
		polygon(buf, { { 0, 0, s * 78, -rise, s * 78, 2 - rise, 0, 2 } }, 128, 113, 1, mid)
	end
	-- Shoulder piping, club shield and our split PA insignia.
	if design ~= 0 then
		local club = Config.Clubs[design - 100]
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
		for i = -2, 2 do
			polygon(buf, { { 0, 4, 2, 0, 5, 0, 3, 4 } }, 382 + 7 * i, 48, 1, print)
		end
		polygon(buf, { { 0, 0, 20, 0, 20, 8, 0, 8 } }, 169, 218, 1, seam)
		polygon(buf, { { 0, 0, 9, 0, 9, 2, 0, 2 } }, 171, 221, 1, secondary)
	end
	-- The unused valley between torso charts holds both leg markings.
	local bottom = shirt:Lerp(Color3.fromRGB(20, 34, 41), 0.66)
	local fill = rgba(bottom)
	for y = 8, 238 do
		for x = 237, 275 do
			buffer.writeu32(buf, (y * W + x) * 4, fill)
		end
	end
	local club = Config.Clubs[design - 100]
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
	for i, c in { base, secondary, seam, print, rgba(shirt:Lerp(Color3.fromRGB(20, 34, 41), 0.66)) } do
		for y = 248, 255 do
			for x = i * 10 - 5, i * 10 + 5 do
				buffer.writeu32(buf, (y * W + x) * 4, c)
			end
		end
	end
	return { pixels = buf, print = print, border = rgba(shirt:Lerp(ink, 0.57)) }
end

function Print.uv(p, chart)
	if chart == "front" then
		return Vector2.new((128 - p.X * 196) / W, (134 - p.Y * 170) / H)
	end
	if chart == "back" then
		return Vector2.new((384 + p.X * 196) / W, (134 - p.Y * 170) / H)
	end
	return Vector2.new(10 * chart / W, 252 / H)
end

function Print.pixels(shirt, accent, design, number, name)
	local key = shirt:ToHex() .. accent:ToHex() .. "/" .. design
	local plate = plates[key]
	if not plate then
		plate = master(shirt, accent, design)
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
		lettering(out, Print.surname(name), plate)
		stamp(128, 136, 1.58)
		stamp(384, 139, 3.86)
		stamp(256, 68, 0.82, rgba(paper))
	end
	return out
end

local function apply(part, shirt, accent)
	local design = part:GetAttribute("PrintDesign")
	if not design then
		return
	end
	local number = part:GetAttribute("PrintNumber")
	local name = part:GetAttribute("PrintName") or ""
	local key = shirt:ToHex() .. accent:ToHex() .. "/" .. design .. "/" .. number .. "/" .. name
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
	texture:WritePixelsBuffer(Vector2.zero, size, Print.pixels(shirt, accent, design, number, name))
	part.TextureContent = Content.fromObject(texture)
	local shorts = part.Parent:FindFirstChild("Short à empiècements")
	if shorts then
		shorts.TextureContent = part.TextureContent
	end
	part:SetAttribute("PrintKey", key)
end
local warned = false
function Print.apply(part, shirt, accent)
	local ok, message = pcall(apply, part, shirt, accent)
	if not ok then
		part.TextureContent = Content.none
		part:SetAttribute("PrintKey", nil)
		if not warned then
			warn("Impression du maillot", message)
			warned = true
		end
	end
end
return table.freeze(Print)
