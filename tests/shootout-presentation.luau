return function(MatchAudio, CrowdMotion)
	local calls = {}
	local audio = setmetatable({
		inMatch = true,
		react = function(_, kind, side, hold)
			table.insert(calls, { kind, side, hold })
		end,
	}, MatchAudio)
	local crowd = CrowdMotion.new({})
	local state = {
		mode = "Match",
		phase = "Shootout",
		event = 41,
		score = { 0, 0 },
		cue = "goal",
		shootout = { stage = "Result", side = "A" },
	}

	local function present()
		audio:observe(state)
		crowd:react(state)
	end

	present()
	assert(
		#calls == 1 and calls[1][1] == "Goal" and calls[1][2] == "A" and calls[1][3] < 2,
		"Une réussite de l’équipe visiteuse déclenche une clameur courte"
	)
	assert(crowd.reactionKind == "Goal" and crowd.reactSide == "A", "La tribune visiteuse réagit à son but")

	present()
	assert(#calls == 1, "Un résultat répété ne doit pas rejouer le son")

	state.event, state.cue, state.shootout.stage = 42, "whistle", "Aim"
	present()
	assert(#calls == 1, "Le signal de préparation ne déclenche pas la clameur")

	state.event, state.cue, state.shootout.stage = 43, "save", "Result"
	present()
	assert(#calls == 2 and calls[2][1] == "Save", "L’arrêt déclenche ses applaudissements")
	assert(
		crowd.reactionKind == "Save" and crowd.reactSide == "H",
		"Les supporters fêtent l’arrêt de leur gardien"
	)

	state.event, state.cue, state.shootout.side = 44, "goal", "H"
	present()
	assert(#calls == 3 and calls[3][1] == "Goal" and crowd.reactSide == "H", "La réussite suivante est annoncée")

	state.event, state.cue, state.phase, state.shootout.winner = 45, "whistle", "Fulltime", "A"
	present()
	assert(#calls == 4 and calls[4][1] == "Arrival", "La fin de la séance a son signal")
	assert(
		crowd.reactionKind == "Fulltime" and crowd.reactSide == "A",
		"La fin de match suit le vainqueur de la séance, même si les derniers supporters actifs sont adverses"
	)

	return 6
end
