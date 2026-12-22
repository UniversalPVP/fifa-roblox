-- Panel layouts follow the permanent club IDs, including the two national ranges.
-- Each row covers four teams. The second item chooses the shorts; the optional
-- third is a separate sleeve panel. Away and cup strips retain the club pattern.
local livery = {}
local white = Color3.fromRGB(247, 248, 243)
local navy = Color3.fromRGB(21, 31, 51)
local black = Color3.fromRGB(21, 24, 31)
local function light(c)
	return c.R * 0.30 + c.G * 0.58 + c.B * 0.12 > 0.60
end
local function contrast(c)
	return if light(c) then navy else white
end

-- stylua: ignore start
local home = {
	-- France
	{ "coast", white }, { "bars", black }, { "v", navy }, { "river", "base" },
	{ "shoulder", white, white }, { "halves", navy }, { "pin", "base" }, { "hoops", white },
	-- England
	{ "sails", white }, { "pin", "base" }, { "shoulder", white, white }, { "yoke", white },
	{ "bars", black }, { "wide", white }, { "shoulder", white, "trim" }, { "rails", black },
	-- Spain
	{ "royal", white }, { "rails", "base" }, { "bars", white }, { "wide", navy },
	-- Italy
	{ "wide", white }, { "coast", white }, { "rails", black }, { "bars", black },
	-- Germany
	{ "diamonds", "base" }, { "lightning", black }, { "yoke", black }, { "pin", white },
	-- Brazil
	{ "hoops", white }, { "v", white }, { "royal", white }, { "rails", black },
	-- Argentina
	{ "belt", "base" }, { "sash", black }, { "wide", white }, { "yoke", navy },
	-- Japan
	{ "sails", white }, { "halves", black }, { "diamonds", navy }, { "v", white },
	-- National sides 41–48
	{ "yoke", white }, { "royal", navy }, { "diamonds", navy }, { "pin", white },
	{ "v", black }, { "yoke", Color3.fromRGB(31, 66, 158) }, { "wide", black }, { "lightning", white },
	-- Spain, Italy, Germany
	{ "bars", black }, { "coast", white }, { "hoops", "base" }, { "sails", white },
	{ "pin", black }, { "belt", "base" }, { "cross", "base" }, { "coast", white },
	{ "diamonds", white }, { "lightning", black }, { "yoke", white }, { "sails", "base" },
	-- Brazil, Argentina, Japan
	{ "hoops", black }, { "v", black }, { "rails", "base" }, { "belt", white },
	{ "bars", navy }, { "wide", white }, { "yoke", navy }, { "rails", "base" },
	{ "rails", black }, { "sash", navy }, { "diamonds", "base" }, { "coast", white },
	-- Portugal
	{ "royal", white }, { "wide", "base" }, { "shoulder", white, white }, { "bars", black },
	{ "pin", black }, { "rails", white }, { "sails", "base" }, { "halves", white },
	-- Netherlands
	{ "centre", white }, { "halves", black }, { "bars", black }, { "sash", white },
	{ "rails", white }, { "sails", black }, { "wide", "base" }, { "hoops", white },
	-- Belgium
	{ "diamonds", white }, { "bars", black }, { "royal", white }, { "v", "base" },
	{ "lightning", black }, { "wide", "base" }, { "pin", white }, { "sash", navy },
	-- Turkey
	{ "halves", "base" }, { "bars", black }, { "wide", "base" }, { "rails", "base" },
	{ "hoops", white }, { "wide", "base" }, { "pin", navy }, { "rails", white },
	-- Morocco
	{ "royal", "base" }, { "rails", black }, { "yoke", white }, { "wide", "base" },
	{ "sails", black }, { "bars", white }, { "halves", "base" }, { "rails", "base" },
	-- Senegal
	{ "v", "base" }, { "pin", white }, { "belt", "base" }, { "diamonds", white },
	{ "wide", "base" }, { "sails", "base" }, { "bars", white }, { "yoke", "base" },
	-- Mexico
	{ "v", navy }, { "rails", navy }, { "bars", navy }, { "sash", "base" },
	{ "diamonds", white }, { "royal", "base" }, { "lightning", black }, { "sails", white },
	-- United States
	{ "coast", navy }, { "royal", black }, { "belt", "base" }, { "sails", navy },
	{ "bars", black }, { "pin", "base" }, { "shoulder", "trim", "trim" }, { "lightning", "base" },
	-- National sides 137–144
	{ "sash", "base" }, { "sails", black }, { "diamonds", black }, { "belt", "base" },
	{ "pin", "trim" }, { "v", white }, { "lightning", white }, { "yoke", navy },
	-- Guest clubs in permanent GuestClubs order, starting at Riyadh.
	{ "royal", "trim" }, { "shoulder", "base" }, { "diamonds", white }, { "belt", "base" },
	{ "v", "base" }, { "pin", white }, { "yoke", "base" }, { "sails", white },
	{ "lightning", white }, { "bars", black }, { "coast", black }, { "rails", black },
	{ "diamonds", white }, { "pin", white }, { "yoke", "base" }, { "belt", white },
	{ "hoops", white }, { "bars", black }, { "v", black }, { "shoulder", white },
	{ "bars", black }, { "rails", white }, { "wide", white }, { "pin", "base" },
	{ "sails", "base" }, { "bars", "base" }, { "royal", white }, { "yoke", black },
	{ "shoulder", white }, { "diamonds", "base" }, { "bars", black }, { "rails", black },
	{ "pin", white }, { "belt", white }, { "diamonds", "base" }, { "bars", black },
	{ "coast", black }, { "shoulder", white }, { "bars", white }, { "sash", white },
	{ "royal", "base" }, { "rails", black }, { "halves", "base" }, { "pin", white },
	{ "sash", white }, { "bars", "base" }, { "wide", white }, { "royal", "base" },
	{ "coast", white }, { "diamonds", white }, { "rails", white }, { "wide", black },
	{ "bars", black }, { "bars", black }, { "wide", "base" }, { "halves", "base" },
	{ "yoke", white }, { "halves", "base" }, { "shoulder", white }, { "coast", white },
	{ "bars", black }, { "rails", black }, { "wide", black }, { "diamonds", "base" },
	{ "sails", white }, { "bars", "base" }, { "pin", black }, { "halves", black },
	{ "cross", white }, { "hoops", white }, { "royal", "base" }, { "v", "base" },
	{ "bars", black }, { "yoke", white }, { "belt", white }, { "hoops", black },
	{ "royal", white }, { "rails", "base" }, { "coast", white }, { "bars", white },
	{ "wide", black }, { "bars", "trim" }, { "lightning", "base" }, { "hoops", white },
	{ "pin", white }, { "yoke", white }, { "sash", "base" }, { "sails", white },
	{ "rails", "base" }, { "shoulder", "base" },
}
-- stylua: ignore end

function livery.palette(id, kit, keeper, shirt, trim)
	local spec = home[id]
	if keeper or not spec then
		return if keeper then "keeper" else "plain", shirt:Lerp(navy, 0.61), shirt, trim
	end
	local style, bottom, sleeve = spec[1], spec[2], spec[3]
	if kit == 2 then
		-- Change the scale and value of the weave on the travel strip.
		return style, shirt:Lerp(navy, 0.075), shirt, shirt:Lerp(trim, 0.39)
	elseif kit == 3 then
		local alternate = if style == "wide" or style == "bars"
			then "pin"
			elseif style == "sash" or style == "sails" then "lightning"
			elseif style == "halves" or style == "belt" then "v"
			else "diamonds"
		return alternate, shirt:Lerp(navy, 0.25), shirt, shirt:Lerp(trim, 0.52)
	end
	return style,
		if bottom == "trim" then trim elseif bottom == "base" then shirt else bottom,
		if sleeve == "trim" then trim else sleeve or shirt,
		trim
end

-- Draw within the UV islands only. One pass per team and kit, shared by
-- every player. Keep the centre back clear for the individually printed name.
function livery.paint(style, base, trim, draw)
	local tone = base:Lerp(trim, 0.22)
	local line = base:Lerp(trim, 0.56)
	local function band(x, width, color)
		draw({ x, 34, x + width, 34, x + width, 241, x, 241 }, color)
		-- Continue the stripes beneath the dorsal number but not through it.
		draw({ x, 199, x + width, 199, x + width, 241, x, 241 }, color, true)
	end
	local function v(y, depth, width, color)
		draw({ -70, y, 0, y + depth, 70, y, 70, y + width, 0, y + depth + width, -70, y + width }, color)
	end
	local function hoop(y, width, color)
		draw({ -70, y, 70, y, 70, y + width, -70, y + width }, color)
	end

	if style == "river" then
		-- Two banks and a tapered channel, offset at the hip.
		for _, sign in { -1, 1 } do
			local x = 20 * sign
			draw({ x, 33, x + 2 * sign, 33, x - 8 + 2 * sign, 241, x - 8, 241 }, contrast(base))
		end
		draw({ -14, 33, 14, 33, 10, 124, -13, 184, -6, 130 }, trim)
		draw({ -19, 205, 8, 143, 4, 240, -22, 240 }, trim)
	elseif style == "coast" then
		for i = 0, 4 do
			local y = 113 + 22 * i
			draw({ -66, y, -16, y + 9, 33, y - 6, 65, y, 65, y + 3, 33, y - 3, -16, y + 13, -66, y + 3 }, tone)
		end
		for _, s in { -1, 1 } do
			draw({ 26 * s, 31, 69 * s, 58, 60 * s, 60, 22 * s, 36 }, trim)
			draw({ 70 * s, 93, 73 * s, 228, 51 * s, 240, 62 * s, 182 }, trim)
			draw({ 63 * s, 146, 55 * s, 195, 59 * s, 148 }, line)
		end
	elseif style == "wide" or style == "bars" or style == "rails" then
		local pitch = if style == "wide" then 46 elseif style == "bars" then 31 else 39
		local width = if style == "wide" then 21 elseif style == "bars" then 14 else 15
		for index = -2, 2 do
			local x = pitch * index - math.floor(width / 2)
			if math.abs(index * pitch) <= 64 then
				band(x, width, trim)
				if style == "rails" then
					band(x + width + 3, 2, trim)
				elseif style == "wide" then
					band(x - 2, 2, line)
				end
			end
		end
	elseif style == "centre" then
		band(-33, 66, trim)
		band(-27, 2, line)
		band(25, 2, line)
	elseif style == "pin" or style == "royal" then
		for i = -4, 4 do
			band(i * 15, if style == "pin" then 2 else 1, tone)
		end
		if style == "royal" then
			for _, s in { -1, 1 } do
				draw({ s * 28, 33, s * 65, 53, s * 72, 219, s * 61, 190, s * 61, 56, s * 24, 36 }, trim)
				draw({ s * 46, 52, s * 57, 57, s * 58, 104, s * 54, 60 }, line)
			end
		end
	elseif style == "v" or style == "keeper" then
		for i = 0, 4 do
			v(81 + 21 * i, 33, if i == 0 then 11 else 4, if i == 0 and style == "v" then trim else tone)
		end
		v(74, 33, 3, line)
	elseif style == "belt" or style == "hoops" then
		if style == "belt" then
			hoop(102, 3, line)
			hoop(109, 39, trim)
			hoop(152, 3, line)
		else
			for i = 0, 4 do
				hoop(49 + 39 * i, 16, trim)
				hoop(68 + 39 * i, 2, line)
			end
		end
	elseif style == "sash" or style == "lightning" then
		if style == "sash" then
			draw({ -70, 41, -48, 41, 69, 187, 69, 224, -70, 72 }, trim)
			draw({ -39, 43, -35, 43, 69, 169, 69, 176 }, line)
		else
			for i = 0, 2 do
				local y = i * 27
				draw(
					{ -69, 107 + y, 11, 72 + y, -4, 95 + y, 69, 66 + y, 69, 72 + y, -17, 107 + y, -3, 85 + y, -69, 116 + y },
					if i == 0 then line else tone
				)
			end
		end
	elseif style == "halves" then
		draw({ 0, 33, 83, 33, 83, 241, 0, 241 }, trim)
		band(-5, 2, line)
		band(3, 2, tone)
	elseif style == "diamonds" then
		for i = -2, 2 do
			for j = 0, 3 do
				local x, y = 27 * i, 69 + j * 43
				draw({ x - 13, y, x, y - 20, x + 13, y, x, y - 11 }, tone)
				draw({ x - 13, y, x, y + 20, x + 13, y, x, y + 17 }, tone)
			end
		end
	elseif style == "sails" then
		for i = 0, 3 do
			local y = 16 * i
			draw({ -68, 153 + y, 69, 64 + y, 41, 93 + y, -68, 161 + y }, if i == 0 then line else tone)
		end
	elseif style == "shoulder" or style == "yoke" then
		for _, s in { -1, 1 } do
			draw({ 23 * s, 32, 75 * s, 32, 79 * s, 131, 56 * s, 56 }, if style == "shoulder" then trim else tone)
			draw({ 20 * s, 33, 56 * s, 58, 50 * s, 58, 20 * s, 37 }, trim)
		end
		v(163, 26, 4, tone)
		v(175, 26, 2, tone)
	elseif style == "cross" then
		band(-11, 22, trim)
		hoop(95, 22, trim)
	end
end

livery.contrast = contrast
return table.freeze(livery)
