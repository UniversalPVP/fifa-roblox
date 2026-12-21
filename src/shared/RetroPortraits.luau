-- Two fictional invitational XIs. The sections describe an original
-- silhouette and a small continuous surface field, not a reskinned roster ID.
local Design = require(script.Parent.PlayerDesign)
local retro = {}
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
local function player(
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
	lips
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
	assert(#section == 144 and recipe.target and not retro[id], id)
	retro[id] = table.freeze({
		uid = id,
		name = label,
		nation = nation,
		section = section,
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
-- stylua: ignore start
-- Name, origin, stature, pigments and groom followed by the facial landmarks.
player("V90-01","René Vallois","France",191,86,"D29A77","523524",5,"8",122,115,40,"classic",1,3,2,16,15,12,12,10,12,12,13,9)
player("V90-02","Tito Veras","Brésil",174,72,"995C3E","261914",1,"3",92,110,15,"lowTaper",1,1,4,9,12,10,14,12,10,15,14,15)
player("V90-03","Joris Dalm","Pays-Bas",189,84,"D59F7B","A47745",6,"m",112,113,-32,"classic",2,2,3,15,15,10,10,11,13,10,11,9)
player("V90-04","Sékou Navel","Sénégal",186,82,"734634","191313",1,"b",52,90,4,"classic",4,3,3,15,13,11,13,12,15,16,14,17)
player("V90-05","Arno Luceri","Italie",180,73,"C78D68","312219",2,"l",130,101,-28,"classic",2,1,4,13,14,14,10,9,11,9,13,10)
player("V90-06","Mauro Brial","Argentine",178,76,"C09677","2A201D",3,"4",116,113,13,"classic",1,3,5,10,13,10,16,13,9,11,14,10)
player("V90-07","Eliott Sablon","France",184,76,"B67F5E","30221D",2,"7",112,105,82,"classic",1,1,4,14,10,14,11,8,13,11,11,10)
player("V90-08","Dante Solari","Uruguay",175,71,"D29E79","392921",4,"9",135,112,-45,"classic",2,2,2,13,8,12,15,11,9,9,14,12)
player("V90-09","Rico Valmar","Espagne",173,68,"BD8060","211919",2,"w",113,105,32,"classic",4,2,5,14,10,10,9,13,11,9,11,10)
player("V90-10","Ama Diallo","Sénégal",186,83,"814830","1E1513",1,"q",116,105,22,"lowTaper",2,3,2,14,14,12,12,10,13,14,15,14)
player("V90-11","Sven Volker","Allemagne",181,74,"DAA180","B28B60",5,"f",112,106,65,"classic",1,1,3,10,15,12,11,9,13,11,12,8)
player("V00-01","Elias Torven","Suède",194,88,"D4A485","7B5639",4,"k",109,97,-47,"classic",3,3,3,16,13,15,10,11,9,10,13,8)
player("V00-02","Ismaïl Rami","Maroc",178,70,"BD8158","211A18",2,"1",64,91,-8,"lowFade",2,2,3,11,10,10,14,14,11,11,13,13)
player("V00-03","Benoît Morestel","France",188,84,"B07958","2B1F17",3,"5",79,92,55,"midFade",2,1,4,13,16,14,12,11,10,12,14,11)
player("V00-04","Iago Paredal","Espagne",187,81,"D39975","633D2B",2,"l",124,93,33,"classic",2,2,4,15,12,11,14,10,13,9,14,9)
player("V00-05","Raúl Cortésa","Mexique",174,71,"AD7356","261916",2,"6",79,93,75,"lowTaper",4,3,4,9,12,13,13,9,12,12,11,13)
player("V00-06","Martin Keel","Angleterre",182,78,"DBA381","784029",5,"b",59,95,-5,"classic",1,1,2,13,13,9,11,9,11,13,9,8)
player("V00-07","Sol Nery","Brésil",176,70,"97583E","241A17",1,"p",98,101,33,"lowTaper",4,2,6,11,13,11,14,12,11,16,13,15)
player("V00-08","Tomaso Doria","Italie",179,74,"D19772","422A22",3,"m",112,107,48,"classic",1,1,5,12,11,11,10,10,14,11,11,11)
player("V00-09","Nilo Ventura","Portugal",174,70,"BC805B","30211C",3,"8",99,99,-53,"lowTaper",2,2,2,14,9,12,15,13,12,12,15,10)
player("V00-10","Karl Dalen","Pays-Bas",188,82,"704431","211815",2,"t",119,113,-18,"classic",4,2,3,13,15,11,14,10,13,16,16,16)
player("V00-11","Kei Okura","Japon",177,70,"CF9873","553522",2,"w",107,108,38,"classic",2,2,2,11,10,14,12,8,13,10,12,11)
-- stylua: ignore end
return table.freeze(retro)
