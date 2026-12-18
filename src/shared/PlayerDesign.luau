-- Fixed, bounded and versioned. Every numeric field is an integer step.
-- Skin, hair colour, haircut and body build retain their existing profile fields.
local Design = {}
local groups = {
	{
		"Visage",
		{
			{
				"base",
				"Structure",
				{ "Ovale", "Carrée", "Longue", "Douce", "Large", "Fine", "Anguleuse", "Ronde" },
			},
			{ "skull", "Largeur du crâne" },
			{ "heightHead", "Hauteur du crâne" },
			{ "forehead", "Largeur du front" },
			{ "browHeight", "Hauteur du front" },
		},
	},
	{
		"Regard",
		{
			{ "eyeSize", "Taille des yeux" },
			{ "spacing", "Écartement" },
			{ "tilt", "Inclinaison" },
			{ "opening", "Ouverture" },
			{ "iris", "Couleur", { "Ébène", "Marron", "Noisette", "Vert", "Bleu", "Gris" } },
		},
	},
	{
		"Profil",
		{
			{ "bridge", "Arête du nez" },
			{ "nose", "Largeur du nez" },
			{ "tip", "Pointe du nez" },
			{ "ear", "Taille des oreilles" },
			{ "earTilt", "Décollement" },
		},
	},
	{
		"Contours",
		{
			{ "jaw", "Mâchoire" },
			{ "chin", "Menton" },
			{ "cheek", "Pommettes" },
			{ "mouth", "Largeur de bouche" },
			{ "lips", "Volume des lèvres" },
		},
	},
	{
		"Peau",
		{
			{ "skin", "Teint" },
			{ "tone", "Nuance" },
			{
				"marks",
				"Détail",
				{ "Naturel", "Taches de rousseur", "Grain de beauté", "Cicatrice", "Taches et grain" },
			},
			{ "brows", "Épaisseur des sourcils" },
			{ "arch", "Arc des sourcils" },
		},
	},
	{
		"Cheveux",
		{
			{ "hairStyle", "Coupe" },
			{ "hair", "Couleur" },
			{ "beard", "Barbe", { "Rasé", "Trois jours", "Courte", "Bouc" } },
			{ "stache", "Moustache", { "Aucune", "Fine", "Fournie" } },
			{ "browColor", "Sourcils", { "Naturels", "Noirs", "Bruns", "Châtains", "Blonds", "Roux" } },
		},
	},
	{
		"Corps",
		{
			{ "height", "Taille" },
			{ "mass", "Poids" },
			{ "bodyBuild", "Gabarit" },
			{ "girth", "Corpulence" },
			{ "muscle", "Musculature" },
		},
	},
	{
		"Allure",
		{
			{ "shoulder", "Largeur des épaules" },
			{ "arm", "Longueur des bras" },
			{ "leg", "Rapport cuisse / mollet" },
			{ "lean", "Posture du buste" },
			{ "stance", "Port des bras" },
		},
	},
}
Design.groups = groups
local external = { hair = 7, skin = 7, bodyBuild = 3, hairStyle = 120 }
local fields = {}
for _, group in groups do
	for _, field in group[2] do
		local key = field[1]
		field.max = external[key] or (if field[3] then #field[3] else 21)
		field.external = external[key] ~= nil
		if not field.external then
			table.insert(fields, field)
		end
	end
end

-- Keep the original field order and the short v1/v2 forms for unchanged saves.
Design.anatomy = {
	{ "neckSize", "Épaisseur du cou" },
	{ "ribcage", "Volume du torse" },
	{ "upper", "Volume des bras" },
	{ "quads", "Tour de cuisse" },
	{ "calves", "Mollets" },
}
for _, f in Design.anatomy do
	f.max = 21
end
-- Ordered independently of the original pages. Older profiles retain their
-- short form until one of these relief controls is moved away from neutral.
Design.detail = {
	{
		{ "slope", "Pente du front" },
		{ "temple", "Tempes" },
		{ "jawline", "Angle de mâchoire" },
		{ "lowerFace", "Hauteur du bas" },
		{ "asym", "Asymétrie" },
	},
	{
		{ "orbit", "Profondeur" },
		{ "eyeLevel", "Hauteur des yeux" },
		{ "lidFold", "Pli de paupière" },
		{ "irisSize", "Taille de l’iris" },
		{ "browLevel", "Hauteur sourcils" },
	},
	{
		{ "nasalRoot", "Largeur de l’arête" },
		{ "noseLength", "Longueur du nez" },
		{ "projection", "Relief de la pointe" },
		{ "flare", "Narines" },
		{ "convexity", "Courbe de l’arête" },
	},
	{
		{ "chinWidth", "Largeur du menton" },
		{ "cheekLevel", "Haut des joues" },
		{ "hollow", "Creux des joues" },
		{ "mouthLevel", "Hauteur de bouche" },
		{ "bow", "Arc des lèvres" },
	},
}
local relief = {}
for _, page in Design.detail do
	for _, field in page do
		field.max = 21
		table.insert(relief, field)
	end
end
Design.relief = relief
local function customized(values, list)
	local changed = false
	for _, f in list do
		local n = values[f[1]]
		if n ~= nil then
			if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > f.max then
				return nil
			end
			changed = changed or n ~= 11
		end
	end
	return changed
end
function Design.encode(values)
	local lift = if values.hairLift == nil then 11 else values.hairLift
	if type(lift) ~= "number" or lift % 1 ~= 0 or lift < 1 or lift > 21 then
		return nil
	end
	local sculpt, facial = customized(values, Design.anatomy), customized(values, relief)
	if sculpt == nil or facial == nil then
		return nil
	end
	local parts = { if facial then "4" elseif sculpt then "3" elseif lift == 11 then "1" else "2" }
	for _, f in fields do
		local n = values[f[1]]
		if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > f.max then
			return nil
		end
		table.insert(parts, string.char(64 + n))
	end
	if facial or sculpt or lift ~= 11 then
		table.insert(parts, string.char(64 + lift))
	end
	if facial or sculpt then
		for _, f in Design.anatomy do
			table.insert(parts, string.char(64 + (values[f[1]] or 11)))
		end
	end
	if facial then
		for _, f in relief do
			table.insert(parts, string.char(64 + (values[f[1]] or 11)))
		end
	end
	return table.concat(parts)
end

function Design.decode(code)
	if type(code) ~= "string" then
		return nil
	end
	local v = code:sub(1, 1)
	if
		not (
			(v == "1" and #code == #fields + 1)
			or (v == "2" and #code == #fields + 2)
			or (v == "3" and #code == #fields + 2 + #Design.anatomy)
			or (v == "4" and #code == #fields + 2 + #Design.anatomy + #relief)
		)
	then
		return nil
	end
	local lift = if v == "1" then 11 else string.byte(code, #fields + 2) - 64
	if lift < 1 or lift > 21 then
		return nil
	end
	local result = { hairLift = lift }
	for i, f in Design.anatomy do
		local n = if v == "3" or v == "4" then string.byte(code, #fields + 2 + i) - 64 else 11
		if n < 1 or n > f.max then
			return nil
		end
		result[f[1]] = n
	end
	for i, f in relief do
		local n = if v == "4" then string.byte(code, #fields + 2 + #Design.anatomy + i) - 64 else 11
		if n < 1 or n > f.max then
			return nil
		end
		result[f[1]] = n
	end
	for i, f in fields do
		local n = string.byte(code, i + 1) - 64
		if n < 1 or n > f.max then
			return nil
		end
		result[f[1]] = n
	end
	return result
end

function Design.defaults(seed)
	local values = { hairLift = 11 }
	for _, f in relief do
		values[f[1]] = 11
	end
	for _, f in Design.anatomy do
		values[f[1]] = 11
	end
	for _, f in fields do
		values[f[1]] = if f[3] then 1 else 11
	end
	values.base = (seed or 0) % 8 + 1
	values.iris = 2
	return values
end

function Design.roll(rng)
	local values = { hairLift = 11 }
	for _, f in relief do
		values[f[1]] = rng:NextInteger(1, 11) + rng:NextInteger(0, 10)
	end
	for _, f in Design.anatomy do
		values[f[1]] = rng:NextInteger(1, 11) + rng:NextInteger(0, 10)
	end
	for _, f in fields do
		values[f[1]] = if f[3] then rng:NextInteger(1, f.max) else rng:NextInteger(1, 11) + rng:NextInteger(0, 10)
	end
	return values
end

function Design.cm(d)
	return 160 + d.height * 2
end
function Design.kg(d)
	local meters = Design.cm(d) / 100
	return math.round((18.5 + 0.5 * d.mass) * meters * meters)
end

local function unit(x)
	return (x - 11) / 10
end
function Design.body(d, build)
	local base = if build == 3 then 0.045 elseif build == 2 then -0.045 else 0
	local buildWidth = base + unit(d.mass) * 0.041 + unit(d.girth) * 0.057
	local breadth = math.clamp(1 + buildWidth, 0.89, 1.12)
	local shoulder = math.clamp(breadth + 0.09 * unit(d.shoulder) + 0.027 * unit(d.muscle), 0.87, 1.17)
	return {
		scale = Design.cm(d) / 182,
		breadth = breadth,
		chest = shoulder,
		width = math.clamp(breadth + unit(d.muscle) * 0.076, 0.87, 1.14),
		shoulder = (shoulder - 1) * 0.37,
		arm = unit(d.arm) * 0.048,
		leg = unit(d.leg) * 0.043,
		lean = -unit(d.lean) * 0.067,
		stance = unit(d.stance) * 0.054,
	}
end

-- Equal transfers, never a budget of unopposed bonuses. Only the server
-- applies them to the club's own stats, once, after normal career training.
function Design.trade(d, build)
	local base = if build == 3 then 1 elseif build == 2 then -1 else 0
	local power = 0.010 * unit(d.mass)
		+ 0.007 * unit(d.muscle)
		+ 0.004 * unit(d.girth)
		+ 0.003 * base
		+ 0.002 * unit(d.shoulder)
	local stride = 0.016 * unit(d.height) + 0.004 * unit(d.leg)
	return math.round(power * 1000) / 1000, math.round(stride * 1000) / 1000
end

function Design.apply(stats, d, build)
	local function pair(a, b, value)
		local shift = math.clamp(
			value,
			math.max(0.04 - stats[a], stats[b] - 0.98),
			math.min(0.98 - stats[a], stats[b] - 0.04)
		)
		stats[a] += shift
		stats[b] -= shift
	end
	local power, stride = Design.trade(d, build)
	pair("strength", "agility", power)
	pair("speed", "acceleration", stride)
end

-- Cache keys omit unrelated edits so moving a body slider never bakes a head.
function Design.key(d, keys)
	local parts = {}
	for _, name in keys do
		table.insert(
			parts,
			if d.photo then string.format("%03d", math.round(d[name] * 10)) else string.char(64 + d[name])
		)
	end
	return table.concat(parts)
end
return table.freeze(Design)
