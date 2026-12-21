-- The two fictional invitation XIs have their own sporting profiles, independent
-- of the club lending its kit. The 115-point scale is for the overall only.
local profiles = {}
local roles = { "GB", "DG", "DC", "DC", "DD", "MDC", "MC", "MC", "AG", "BU", "AD" }
local specialist = {
	GB = { "keeping", "diving", "handling", "reactions", "positioning", "distribution" },
	DC = { "defense", "tackle", "interception", "positioning", "strength", "anticipation" },
	DG = { "tackle", "speed", "stamina", "interception", "crossing", "positioning" },
	MDC = { "interception", "anticipation", "tackle", "stamina", "shortPass", "positioning" },
	MC = { "shortPass", "longPass", "control", "dribble", "passing", "anticipation" },
	AG = { "speed", "acceleration", "agility", "control", "dribble", "crossing" },
	BU = { "shooting", "power", "positioning", "control", "acceleration", "balance" },
}
specialist.DD, specialist.AD = specialist.DG, specialist.AG

local physical = { "speed", "acceleration", "agility", "balance", "stamina", "strength", "jump" }
local technique = { "passing", "shortPass", "longPass", "crossing", "control", "dribble", "shooting", "power" }
local reading = { "defense", "tackle", "interception", "anticipation", "positioning", "reactions" }
local keeper = { "keeping", "diving", "handling", "distribution" }

local function fill(stats, keys, values)
	assert(#keys == #values, "Incomplete retro skill group")
	for i, key in keys do
		stats[key] = values[i] / 100
	end
end

local function player(uid, age, foot, archetype, form, body, ball, play, gloves)
	local stats = {}
	fill(stats, physical, body)
	fill(stats, technique, ball)
	fill(stats, reading, play)
	fill(stats, keeper, gloves or { 9, 8, 10, ball[1] })

	local role = roles[tonumber(string.sub(uid, -2))]
	local keys = specialist[role]
	local total = 0
	for _, key in keys do
		total += stats[key]
	end
	profiles[uid] = table.freeze({
		age = age,
		foot = foot,
		archetype = archetype,
		form = form,
		rating = math.round(115 * total / #keys),
		stats = table.freeze(stats),
	})
end

-- Each group follows the columns above: physical, technique, reading, goalkeeping.
-- 90: direct wing play, a powerful striker and a keeper who holds his line.
-- stylua: ignore start
player("V90-01",32,"D","Gardien de ligne",93, {59,68,85,80,74,89,95}, {76,80,84,38,78,44,23,82}, {53,48,64,96,98,100}, {99,100,98,84})
player("V90-02",25,"G","Piston offensif",90, {99,98,94,92,98,76,80}, {89,91,88,98,92,95,78,95}, {83,86,86,87,91,90})
player("V90-03",29,"G","Libéro relanceur",92, {82,78,82,87,89,90,93}, {96,95,99,82,93,82,73,93}, {95,93,98,99,99,94})
player("V90-04",28,"D","Stoppeur",89, {88,83,75,84,87,100,99}, {79,85,77,52,80,69,55,89}, {99,100,95,91,95,90})
player("V90-05",30,"D","Latéral prudent",88, {89,92,84,88,95,84,87}, {86,91,85,83,88,81,62,81}, {98,98,99,98,99,92})
player("V90-06",27,"D","Sentinelle",94, {84,90,89,95,98,92,81}, {92,95,94,75,93,86,69,84}, {97,99,100,99,98,95})
player("V90-07",26,"G","Meneur en retrait",93, {78,83,90,92,88,82,77}, {99,99,100,96,98,92,86,93}, {73,75,81,99,96,97})
player("V90-08",25,"D","Relayeur",91, {92,94,93,94,100,83,79}, {91,96,87,86,94,91,84,89}, {85,86,92,93,93,95})
player("V90-09",24,"D","Ailier intérieur",90, {96,99,99,98,87,69,71}, {89,94,80,85,99,100,95,87}, {44,48,54,94,96,97})
player("V90-10",27,"D","Finisseur puissant",96, {95,99,87,100,87,97,96}, {85,91,72,65,99,93,100,100}, {44,43,51,98,100,99})
player("V90-11",28,"D","Ailier de ligne",91, {95,93,90,87,96,82,84}, {93,92,95,100,94,92,83,92}, {66,65,68,89,92,92})

-- 00: a sweeper-keeper, a compact midfield and forwards who link up.
player("V00-01",30,"G","Gardien libéro",92, {81,84,89,84,86,91,94}, {92,94,98,63,90,71,35,91}, {71,73,81,99,95,95}, {95,94,93,100})
player("V00-02",27,"G","Latéral créateur",93, {94,94,89,90,96,80,77}, {96,97,97,96,92,90,79,87}, {89,88,95,94,94,92})
player("V00-03",29,"D","Défenseur de couverture",95, {95,93,87,90,89,94,91}, {90,94,88,64,91,82,58,85}, {99,97,100,100,99,98})
player("V00-04",27,"G","Relanceur",90, {84,86,84,85,86,91,95}, {96,97,98,81,94,83,70,89}, {93,94,96,97,96,96})
player("V00-05",24,"D","Piston de rupture",88, {98,99,96,93,100,75,73}, {87,90,85,90,94,96,75,85}, {85,90,86,88,89,92})
player("V00-06",30,"D","Récupérateur",92, {87,88,80,90,100,98,94}, {86,92,87,78,88,80,76,98}, {97,100,97,95,97,95})
player("V00-07",26,"D","Meneur libre",96, {91,95,98,97,86,74,71}, {100,100,99,94,100,100,94,93}, {56,55,67,99,97,98})
player("V00-08",28,"G","Organisateur",91, {81,80,87,92,96,83,84}, {97,98,99,92,95,86,76,88}, {87,90,95,99,98,94})
player("V00-09",23,"G","Dribbleur",94, {99,100,100,99,89,72,81}, {89,94,82,94,98,100,89,88}, {53,49,65,93,96,99})
player("V00-10",29,"D","Pivot remiseur",93, {86,87,83,97,89,100,100}, {92,97,86,71,99,88,98,99}, {54,50,59,96,99,98})
player("V00-11",25,"G","Ailier buteur",91, {95,99,96,94,94,79,83}, {90,94,87,84,96,97,97,95}, {56,58,66,95,98,96})
-- stylua: ignore end

return table.freeze(profiles)
