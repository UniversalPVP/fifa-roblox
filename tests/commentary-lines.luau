return function(Lines)
	local checks = 0
	local function check(condition, message: string)
		assert(condition, message)
		checks += 1
	end

	local first = {
		NextInteger = function(_, lower)
			return lower
		end,
	}
	local kinds = {
		"Kickoff",
		"Halftime",
		"Fulltime",
		"Through",
		"Counter",
		"Shot",
		"Dribble",
		"Goal",
		"Save",
		"Foul",
		"Card",
		"Offside",
		"Substitution",
		"Miss",
		"Post",
		"Score",
	}
	for _, kind in kinds do
		local group = assert(Lines.variants[kind], kind)
		local texts = {}
		for _, line in group do
			assert(
				#line.text > 7 and #line.text <= 168 and not texts[line.text],
				`Texte de {kind} invalide ou répété`
			)
			assert(line.voice == "play" or line.voice == "analysis", `Voix inconnue pour {kind}`)
			texts[line.text] = true
		end
		local a = Lines.choose({ kind = kind }, nil, nil, first)
		local b = Lines.choose({ kind = kind }, nil, a.id, first)
		check(#group >= 3 and a.id ~= b.id, `Variantes distinctes successives pour {kind}`)
	end

	local cases = {
		{ { kind = "Goal", outcome = "Equalizer", late = true }, "Goal.LateEqualizer", "high" },
		{ { kind = "Goal", outcome = "Lead", late = true }, "Goal.LateLead", "high" },
		{ { kind = "Goal", ownGoal = true }, "Goal.OwnGoal" },
		{ { kind = "Fulltime", outcome = "Draw" }, "Fulltime.Draw" },
		{ { kind = "Save", outcome = "Parry", intensity = 3 }, "Save.Spectacular", "high" },
		{ { kind = "Save", outcome = "Catch", intensity = 1 }, "Save.Catch" },
		{ { kind = "Shot", outcome = "shoot", intensity = 3 }, "Shot.Dangerous", "high" },
		{ { kind = "Card", outcome = "Red" }, "Card.Red" },
		{ { kind = "Card", outcome = "Yellow" }, "Card.Yellow" },
		{ { kind = "Miss", outcome = "Wide" }, "Miss.Wide" },
		{ { kind = "Miss", outcome = "High" }, "Miss.High" },
		{ { kind = "Score", outcome = "Reduce" }, "Score.Reduce" },
	}
	for _, case in cases do
		local choice = Lines.choose(case[1], nil, nil, first)
		local expectedPrefix = case[2] .. "."
		check(
			choice.id:sub(1, #expectedPrefix) == expectedPrefix and (not case[3] or choice.energy == case[3]),
			`Contexte et énergie pour {case[2]}`
		)
	end

	local analyst = Lines.choose({ kind = "Counter" }, nil, nil, first, function(line)
		return line.voice == "analysis"
	end)
	local fallback = Lines.choose(
		{ kind = "Shot", outcome = "shoot", intensity = 3 },
		nil,
		nil,
		first,
		function(line)
			return line.voice == "analysis"
		end
	)
	check(analyst.voice == "analysis" and analyst.energy == "steady", "Filtre pour alterner les deux voix")
	check(
		fallback.id:sub(1, 5) == "Shot." and fallback.voice == "analysis",
		"Retour à une variante sobre disponible"
	)
	check(
		not Lines.choose({ kind = "Unknown" }, nil, nil, first),
		"Un événement inconnu n’invente pas de commentaire"
	)
	return checks
end
