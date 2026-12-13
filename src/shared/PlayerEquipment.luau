-- Kept separate from the body code. Missing equipment is a legacy profile.
local E = {}
E.fields = {
	{ "boots", "Crampons", { "Carbone", "Citron", "Ivoire", "Corail", "Altitude" } },
	{ "guard", "Protège-tibias", { "Compact", "Renforcé", "Maintien" } },
	{ "layer", "Sous-maillot", { "Sans", "Ton sur ton", "Anthracite", "Blanc" } },
	{ "band", "Bandeau", { "Sans", "Blanc", "Noir", "Club" } },
	{ "tape", "Poignets", { "Sans", "Gauche", "Droit", "Les deux", "Bracelets" } },
}
for _, f in E.fields do
	f.max = #f[3]
end

function E.decode(code)
	if type(code) ~= "string" or #code ~= #E.fields then
		return nil
	end
	local values = {}
	for i, f in E.fields do
		local index = code:byte(i) - 48
		if index < 1 or index > f.max then
			return nil
		end
		values[f[1]] = index
	end
	return values
end

function E.encode(values)
	local code = {}
	for _, f in E.fields do
		table.insert(code, tostring(values[f[1]]))
	end
	return table.concat(code)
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
		boots = seed % 5 + 1,
		guard = i % 3 + 1,
		layer = if i % 5 == 0 then 2 else 1,
		band = if i % 9 == 0 then 2 + seed % 3 else 1,
		tape = if i % 3 == 0 then 2 + seed % 4 else 1,
	}
end
return table.freeze(E)
