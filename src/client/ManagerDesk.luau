-- Shared descriptions and comparisons. Every recommendation uses the current squads.
local Desk = {}
local tips = {
	Technique = "Fermez l’axe et forcez les passes vers la touche.",
	Impact = "Évitez les duels dos au but. Jouez en une touche.",
	Vitesse = "Gardez un défenseur en couverture sur les contres.",
	Placement = "Écartez le jeu pour étirer le bloc adverse.",
	Pressing = "Libérez un joueur sur l’aile pour sortir du pressing.",
	Percussion = "Doublez le marquage sur les côtés.",
	Possession = "Coupez les lignes de passe au milieu.",
	Couloirs = "Protégez les ailes pour éviter les centres.",
}
function Desk.report(config, opponent, moves)
	local other = config.Clubs[opponent]
	local star = config.player(opponent, 2, moves)
	for i = 3, 11 do
		local p = config.player(opponent, i, moves)
		if p.rating > star.rating then
			star = p
		end
	end
	return star.name .. "   ·   " .. config.RoleNames[star.role] .. "   ·   " .. star.archetype,
		tips[other.style] or other.motto
end

function Desk.cash(amount)
	return (string.format("%.1f M€", amount / 10):gsub("%.", ","))
end
function Desk.recruit(config, career, slot, mode)
	local own = config.player(career.club, slot, career.moves)
	local best, bestScore = nil, -math.huge
	for _, id in config.ClubIds do
		if id == career.club then
			continue
		end
		local p = config.player(id, slot, career.moves)
		local cost = config.fee(own, p)
		if cost > career.budget or p.role ~= own.role then
			continue
		end
		if mode == 2 and p.age > 23 then
			continue
		end
		if mode == 3 and cost > math.floor(career.budget * 0.15) then
			continue
		end
		local quality = if mode == 2 then p.potential * 100 + p.rating else p.rating * 100 + p.potential
		local score = quality * 100000 - cost
		if score > bestScore then
			best, bestScore = id, score
		end
	end
	return best
end

-- Compare the two players on skills that actually matter in this role. Keep the
-- best strength and the largest trade-off, or a second strength if none is lost.
local keys = {
	GB = { "reactions", "handling", "diving", "distribution", "positioning" },
	DC = { "tackle", "interception", "strength", "anticipation", "positioning" },
	DG = { "speed", "crossing", "tackle", "stamina", "interception" },
	MDC = { "interception", "anticipation", "shortPass", "strength", "tackle" },
	MC = { "shortPass", "longPass", "control", "stamina", "anticipation" },
	AG = { "dribble", "speed", "crossing", "control", "shooting" },
	BU = { "shooting", "power", "positioning", "control", "acceleration" },
}
keys.DD, keys.AD = keys.DG, keys.AG
local labels = {
	shooting = "Finition",
	power = "Frappe",
	shortPass = "Passe courte",
	longPass = "Passe longue",
	crossing = "Centres",
	control = "Contrôle",
	speed = "Vitesse",
	dribble = "Dribble",
	strength = "Force",
	stamina = "Endurance",
	anticipation = "Anticipation",
	tackle = "Tacle",
	interception = "Interception",
	positioning = "Placement",
	reactions = "Réflexes",
	handling = "Prise de balle",
	diving = "Plongeon",
	distribution = "Relance",
	acceleration = "Accélération",
}
function Desk.compare(a, b)
	local differences = {}
	for order, key in keys[a.role] do
		local from, to = math.round(a.stats[key] * 100), math.round(b.stats[key] * 100)
		if from ~= to then
			table.insert(
				differences,
				{ label = labels[key], from = from, to = to, delta = to - from, order = order }
			)
		end
	end
	if #differences == 0 then
		return "Qualités clés équivalentes"
	end
	table.sort(differences, function(x, y)
		return if x.delta == y.delta then x.order < y.order else x.delta > y.delta
	end)
	local function describe(item)
		return string.format("%s  %d → %d", item.label, item.from, item.to)
	end
	if #differences == 1 then
		return describe(differences[1])
	end
	local last = differences[#differences]
	if differences[1].delta < 0 then
		return describe(last) .. "    ·    " .. describe(differences[#differences - 1])
	end
	return describe(differences[1]) .. "    ·    " .. describe(if last.delta < 0 then last else differences[2])
end
return Desk
