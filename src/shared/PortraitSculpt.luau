-- Convert hand-authored measurements into the local head cross sections and hair parameters.
local Design = require(script.Parent.PlayerDesign)
local cuts = {
	b = 13,
	["1"] = 19,
	["2"] = 57,
	["3"] = 65,
	["4"] = 74,
	["5"] = 43,
	["6"] = 35,
	["7"] = 34,
	["8"] = 73,
	["9"] = 52,
	m = 49,
	f = 46,
	w = 72,
	d = 84,
	t = 99,
	p = 90,
	q = 90,
	r = 107,
	k = 107,
	l = 103,
}
local eyes = { "36241D", "543A29", "705339", "576546", "566B75", "58646D" }
local function sculpt(
	id,
	label,
	nation,
	cm,
	kg,
	skin,
	hair,
	iris,
	style,
	length,
	volume,
	sweep,
	fade,
	beard,
	stache,
	arch,
	head,
	jaw,
	chin,
	cheek,
	eye,
	span,
	nose,
	mouth,
	lips,
	details
)
	local d = Design.defaults()
	d.photo = true
	d.hairLift, d.hairPart = math.clamp(11 + math.round((volume - 100) / 5), 5, 17), 11 + math.round(sweep / 14)
	d.heightHead, d.lowerFace, d.jaw, d.jawline, d.chin, d.cheek =
		head, math.floor((head + 11) / 2), jaw, jaw, chin, cheek
	d.skull, d.chinWidth, d.neck =
		math.round((cheek + jaw) / 2), math.round((jaw + chin) / 2), math.clamp(kg - 65, 8, 16)
	d.mouth, d.lips, d.eyeSize, d.spacing, d.nose, d.bridge =
		mouth, lips, eye, span, nose, math.round(20 - nose * 0.8)
	d.ear, d.brows, d.opening, d.iris =
		math.round(6 + head * 0.46), math.round(10 + arch * 0.48), math.round(0.6 * eye + 4), iris
	d.arch, d.beard, d.stache, d.orbit = 11 + arch, beard, stache, math.round(7 + head * 0.36)
	d.height, d.mass, d.muscle =
		math.clamp(math.round((cm - 160) / 2), 1, 21), math.clamp(kg - 63, 5, 20), math.clamp(kg - 62, 9, 16)
	if details then
		for k, value in details.face do
			d[k] = value
		end
	end
	local function encode(x)
		return string.char(65 + math.clamp(math.round(x), -20, 20))
	end
	local body = encode((kg - 76) * 0.56)
	local data = { string.format("AP%03d%02d", cm, kg), body, body, encode(jaw - 11), encode(cheek - 11) }
	for _, v in
		{ 11, 12, d.skull, d.skull, cheek, cheek, cheek, math.round((cheek + jaw) / 2), jaw, jaw, jaw, chin, chin }
	do
		table.insert(data, encode(2 * (v - 11)))
	end
	-- Lift the zygoma, soften the hollow of the cheek and the eye sockets.
	for i = 0, 14 do
		for j = 0, 7 do
			local function bump(a, b)
				return math.exp(-((i - a) ^ 2 * 0.44 + (j - b) ^ 2 * 0.63))
			end
			local z = (cheek - 7) * bump(7, 5)
				- (head - 7) * bump(9, 5)
				+ (nose - 9) * bump(6, 1)
				- (eye - 6) * bump(4, 4)
				+ (chin - 11) * bump(12, 1)
			table.insert(data, encode(if i == 0 or i == 14 or j == 7 then 0 else z))
		end
	end
	local tint = Color3.fromHex(hair)
	local whisker = tint:Lerp(Color3.fromRGB(42, 29, 25), 0.38)
	local shape = {
		head - 5,
		eye - 11,
		span - 2,
		nose - 10,
		mouth - 1,
		2,
		1,
		cheek - 11,
		jaw - 11,
		chin - 11,
		2,
		lips - 10,
		lips - 5,
		eye - 10,
		arch - 2,
		1,
	}
	local study = {
		skin = skin,
		hair = hair,
		cut = cuts[style],
		iris = eyes[iris],
		ink = whisker:ToHex(),
		weight = 92 + 2 * arch,
		arch = arch,
		rouge = 1,
		beard = beard,
		stache = stache,
		whisker = whisker:ToHex(),
		soft = ({ 0, 0.42, 0.9 })[stache],
		shadow = ({ 0, 0.23, 0.81, 0.45 })[beard],
		lengthBeard = ({ 0, 0.002, 0.018, 0.009 })[beard],
		soul = if beard == 4 then 0.75 else 0.27,
		join = if beard == 3 then 0.64 else 0,
	}
	local recipe = {
		uid = id,
		roster = true,
		previous = cuts[style],
		target = cuts[style],
		style = style,
		length = length,
		volume = volume,
		width = 99 + (cheek - 11),
		front = 96 + arch,
		opening = 46 + arch * 3,
		fade = fade,
		color = hair,
		tips = "",
		sweep = sweep,
		rows = 9 + arch % 4,
		density = 98,
		long = (style == "q" or style == "d" or style == "t") and length > 100,
		close = style == "b" and length <= 62,
		band = style == "l" and sweep > 0,
	}
	local section = table.concat(data)
	if details then
		for k, value in details.hair do
			recipe[k] = value
		end
	end
	assert(#section == 144 and recipe.target, id)
	return table.freeze({
		uid = id,
		name = label,
		nation = nation,
		section = section,
		sculpture = if details then details.sculpture else nil,
		skin = Color3.fromHex(skin),
		hair = tint,
		cut = cuts[style],
		beard = whisker,
		source = "A",
		morph = table.freeze(d),
		recipe = table.freeze(recipe),
		study = table.freeze(study),
		shape = table.freeze(shape),
	})
end

return sculpt
