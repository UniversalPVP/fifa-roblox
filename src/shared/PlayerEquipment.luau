-- Kept separate from the body code. Missing equipment is a legacy profile.
local E = {}
E.fields = {
	{ "boots", "Crampons", { "Carbone", "Citron", "Ivoire", "Corail", "Altitude" } },
	{ "guard", "Protège-tibias", { "Compact", "Renforcé", "Maintien" } },
	{ "layer", "Sous-maillot", { "Sans", "Ton sur ton", "Anthracite", "Blanc" } },
	{ "band", "Bandeau", { "Sans", "Blanc", "Noir", "Club" } },
	{ "tape", "Poignets", { "Sans", "Gauche", "Droit", "Les deux", "Bracelets" } },
}
-- Preserve the first five digits exactly for existing career profiles.
E.tailoring = {
	{ "fit", "Coupe du maillot", { "Standard", "Ajustée", "Ample" } },
	{ "collar", "Col", { "Du club", "Rond", "En V", "Officier" } },
	{ "sleeve", "Manches", { "Classiques", "Courtes", "Au coude" } },
	{ "shorts", "Longueur du short", { "Standard", "Court", "Long" } },
	{ "socks", "Chaussettes", { "Classiques", "Basses", "Hautes" } },
}
local all = table.clone(E.fields)
for _, f in E.tailoring do
	table.insert(all, f)
end
for _, f in all do
	f.max = #f[3]
end

function E.decode(code)
	if type(code) ~= "string" or (#code ~= #E.fields and #code ~= #all) then
		return nil
	end
	local values = {}
	for i, f in all do
		local index = if i <= #code then code:byte(i) - 48 else 1
		if index < 1 or index > f.max then
			return nil
		end
		values[f[1]] = index
	end
	return values
end

function E.encode(values)
	local code = {}
	local custom = false
	for i, f in all do
		local n = values[f[1]]
		if i > #E.fields then
			if n == nil then
				n = 1
			end
			custom = custom or n ~= 1
		end
		if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > f.max then
			return nil
		end
		code[i] = string.char(48 + n)
	end
	return table.concat(code, "", 1, if custom then #all else #E.fields)
end

function E.forPlayer(actor, seed)
	local selected = E.decode(actor.equipment)
	if selected then
		return selected
	end
	if actor.official or actor.hairStyle or not actor.index then
		return E.decode("11111")
	end
	local i = actor.index + (actor.clubIndex or 1) * 7
	return {
		-- Stable personal cuts, independent of the team colours.
		fit = ({ 1, 2, 1, 3, 2, 1 })[seed % 6 + 1],
		collar = 1,
		sleeve = if actor.keeper then 3 else ({ 1, 1, 2, 1, 3 })[math.floor(seed / 7) % 5 + 1],
		shorts = ({ 1, 2, 1, 3, 1 })[math.floor(seed / 31) % 5 + 1],
		socks = ({ 1, 1, 2, 1, 3, 3 })[math.floor(seed / 59) % 6 + 1],
		boots = seed % 5 + 1,
		guard = i % 3 + 1,
		layer = if i % 5 == 0 then 2 else 1,
		band = if i % 9 == 0 then 2 + seed % 3 else 1,
		tape = if i % 3 == 0 then 2 + seed % 4 else 1,
	}
end
return table.freeze(E)
