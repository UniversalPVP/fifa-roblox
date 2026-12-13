local Config = require(script.Parent.Config)

local Rules = {}
Rules.MatchesPerSeason = (Config.LeagueSize - 1) * 2
Rules.XPPerLevel = 100
Rules.MaxMatchXP = 270
Rules.MaxMatchStat = 999
Rules.MaxUpgrade = 5
Rules.GainPerUpgrade = 0.045
Rules.Abilities = table.freeze({
	{ "pace", "Vitesse" },
	{ "shooting", "Tir" },
	{ "passing", "Passe" },
	{ "dribble", "Dribble" },
	{ "defense", "Défense" },
})
Rules.Stats = table.freeze({ "goals", "assists", "passes", "shots", "tackles", "minutes" })

local objectives = {
	DC = { key = "tackles", target = 1, caption = "Réaliser un tacle réussi" },
	MC = { key = "passes", target = 2, caption = "Réussir deux passes" },
	AG = { key = "passes", target = 2, caption = "Réussir deux passes" },
	AD = { key = "passes", target = 2, caption = "Réussir deux passes" },
	BU = { key = "shots", target = 1, caption = "Tenter un tir" },
}

function Rules.objective(position)
	return objectives[position] or objectives.MC
end

function Rules.abilityLabel(stat)
	for _, ability in Rules.Abilities do
		if ability[1] == stat then
			return ability[2]
		end
	end
	return nil
end

function Rules.level(xp)
	return 1 + xp // Rules.XPPerLevel
end

function Rules.points(xp, upgrades)
	local available = xp // Rules.XPPerLevel
	for _, invested in upgrades do
		available -= invested
	end
	return available
end

function Rules.matchXP(performance, score, objective)
	local result = if score[1] > score[2] then 25 elseif score[1] == score[2] then 12 else 0
	local contributions = math.min(60, performance.goals * 24 + performance.assists * 16)
	local actions = math.min(30, performance.passes * 5 + performance.shots * 4 + performance.tackles * 6)
	return 105 + result + contributions + actions + (if objective then 25 else 0)
end

return table.freeze(Rules)
