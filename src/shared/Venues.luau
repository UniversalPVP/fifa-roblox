-- Stable ids are the only venue data sent with a match snapshot.
local Venues = {}
Venues.list = table.freeze({
	{
		name = "Parc des Saules",
		title = "PARC DES SAULES",
		time = 9.4,
		volume = 0.29,
		energy = 0.42,
		brightness = 2.16,
		exposure = 0.05,
	},
	{
		name = "Méridien",
		title = "STADE DU MÉRIDIEN",
		time = 15.95,
		volume = 0.84,
		energy = 0.86,
		brightness = 2.3,
		exposure = 0.13,
	},
	{
		name = "Les Docks",
		title = "ARÉNA DES DOCKS",
		time = 17.64,
		volume = 1,
		energy = 1,
		brightness = 2.64,
		exposure = 0.14,
	},
	{
		name = "La Couronne",
		title = "LA COURONNE",
		time = 21.15,
		volume = 1.18,
		energy = 1.18,
		brightness = 1.63,
		exposure = 0.19,
	},
	{
		name = "Les Rives",
		title = "CENTRE DES RIVES",
		time = 18.83,
		volume = 0,
		energy = 0,
		brightness = 1.8,
		exposure = 0.21,
	},
})
local order = { 2, 3, 1, 4 }
function Venues.quick(mode, cup, preferred, rotation)
	if mode ~= "Match" then
		return 5, rotation
	end
	if type(preferred) == "number" and preferred % 1 == 0 and preferred >= 1 and preferred <= 4 then
		return preferred, rotation
	end
	if cup then
		return 4, rotation
	end
	return order[rotation + 1], (rotation + 1) % #order
end
function Venues.career(season, round, clubs)
	local rounds = 2 * (clubs - 1)
	if round >= rounds then
		return 4
	end
	local progress = (round - 1) / rounds
	-- Later seasons bring the big nights forward, even in a longer league.
	if season >= 4 then
		return if progress < 0.5 then 3 else 4
	elseif season == 3 then
		return if progress < 1 / 6 then 2 elseif progress < 2 / 3 then 3 else 4
	end
	local tier = if progress < 1 / 3 then 1 elseif progress < 2 / 3 then 2 else 3
	return math.min(3, tier + math.min(season - 1, 1))
end
return table.freeze(Venues)
