-- PLEIN AXE estimates for each historical season. The first six values are
-- the marks shown in the gallery. The other fifteen complete the same player.
local profiles = {}
local overview = { "speed", "shooting", "passing", "dribble", "defense", "stamina" }
local technique = { "shortPass", "longPass", "crossing", "control", "power" }
local body = { "acceleration", "agility", "balance", "strength", "jump" }
local reading = { "positioning", "anticipation", "interception", "tackle", "reactions" }
local count = #overview + #technique + #body + #reading

local function fill(stats, keys, values)
	assert(#values == #keys, "Incomplete legend skill group")
	local total = 0
	for i, key in keys do
		local n = values[i]
		assert(not stats[key] and n % 1 == 0 and n >= 0 and n <= 100, "Invalid legend skill " .. key)
		stats[key] = n / 100
		total += n
	end
	return total
end

local function player(year, age, foot, archetype, form, traits, ball, physical, play)
	assert(not profiles[year], "Duplicate legend season")
	local stats = {}
	local subtotal = fill(stats, overview, traits)
	local total = subtotal + fill(stats, technique, ball) + fill(stats, body, physical) + fill(stats, reading, play)
	local rating = math.round(total / count)
	assert(rating == math.round(subtotal / #overview), "Legend summary and match disagree for " .. year)

	-- Standard outfield defaults required by the simulation. None count twice.
	stats.keeping, stats.diving, stats.handling, stats.distribution = 0.09, 0.08, 0.10, stats.passing
	profiles[year] = table.freeze({
		age = age,
		foot = foot,
		archetype = archetype,
		form = form,
		traits = table.freeze(traits),
		traitsTotal = subtotal,
		rating = rating,
		ratingTotal = total,
		ratingCount = count,
		stats = table.freeze(stats),
	})
end

-- Groups follow the columns above, in the same order as the detailed pages.
-- stylua: ignore start
-- Ronaldinho
player(2005, 25, "D", "Meneur créatif", 98,
	{ 93, 94, 98, 100, 39, 81 }, { 97, 95, 93, 100, 92 }, { 97, 99, 94, 79, 71 }, { 90, 95, 36, 26, 96 })
-- Zinédine Zidane
player(2000, 28, "D", "Maître du tempo", 99,
	{ 85, 94, 100, 99, 72, 90 }, { 100, 99, 88, 100, 93 }, { 82, 90, 98, 90, 85 }, { 92, 99, 75, 63, 97 })
-- Pelé
player(1970, 29, "D", "Second attaquant", 99,
	{ 98, 100, 95, 98, 53, 91 }, { 96, 91, 85, 99, 97 }, { 98, 97, 96, 90, 100 }, { 100, 99, 51, 43, 99 })
-- Diego Maradona
player(1986, 25, "G", "Meneur libre", 100,
	{ 96, 97, 99, 100, 46, 83 }, { 99, 97, 96, 100, 96 }, { 100, 100, 100, 84, 66 }, { 97, 99, 40, 34, 100 })
-- Ronaldo Nazário
player(1997, 20, "D", "Finisseur explosif", 99,
	{ 100, 100, 84, 99, 35, 92 }, { 91, 74, 71, 99, 99 }, { 100, 99, 96, 96, 87 }, { 99, 98, 37, 28, 100 })
-- Thierry Henry
player(2004, 26, "D", "Attaquant intérieur", 98,
	{ 100, 98, 88, 96, 47, 86 }, { 91, 84, 88, 97, 95 }, { 99, 94, 91, 87, 83 }, { 99, 99, 49, 39, 98 })
-- Johan Cruyff
player(1974, 27, "D", "Attaquant libre", 99,
	{ 94, 96, 98, 99, 59, 79 }, { 99, 97, 93, 99, 91 }, { 99, 100, 98, 67, 76 }, { 100, 100, 59, 48, 99 })
-- David Beckham
player(1999, 24, "D", "Passeur de couloir", 97,
	{ 83, 91, 100, 87, 73, 84 }, { 94, 100, 100, 91, 94 }, { 80, 80, 83, 75, 70 }, { 92, 96, 76, 68, 93 })
-- Paolo Maldini
player(1994, 26, "D", "Défenseur de couverture", 99,
	{ 91, 61, 88, 84, 100, 94 }, { 83, 79, 80, 81, 63 }, { 86, 75, 82, 86, 87 }, { 99, 100, 100, 100, 95 })
-- Ronald Koeman
player(1992, 29, "D", "Libéro relanceur", 98,
	{ 79, 94, 96, 81, 97, 91 }, { 93, 100, 78, 86, 100 }, { 70, 71, 82, 96, 92 }, { 97, 99, 98, 96, 94 })
-- stylua: ignore end

return table.freeze(profiles)
