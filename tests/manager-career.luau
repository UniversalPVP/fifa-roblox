return function(ManagerCareer)
	local engine = ManagerCareer
	local first = assert(engine.new(1, 15007))
	assert(engine.new(0) == nil and engine.new(1, math.huge) == nil, "invalid career creation")
	local schedule = engine.snapshot(first)
	assert(#schedule.standings == 4 and #schedule.fixtures == 12 and schedule.totalRounds == 6, "league size")
	assert(engine.newSeason(first) == nil and schedule.next.opponent ~= first.club, "initial career fixture")
	local homeFixtures, dateClubs = {}, {}
	for _, fixture in schedule.fixtures do
		assert(fixture.home ~= fixture.away, "clubs cannot play themselves")
		local key = tostring(fixture.home) .. "/" .. tostring(fixture.away)
		assert(not homeFixtures[key], "each pair must meet once at home and once away")
		homeFixtures[key] = true
		local clubs = dateClubs[fixture.round] or {}
		assert(not clubs[fixture.home] and not clubs[fixture.away], "one match per club per round")
		clubs[fixture.home], clubs[fixture.away] = true, true
		dateClubs[fixture.round] = clubs
	end

	local nextFixture = engine.nextFixture(first)
	assert(engine.advance(first, "fake-fixture", 3, 0) == nil, "unknown fixture was accepted")
	assert(engine.advance(first, nextFixture.id, -1, 0) == nil, "negative score was accepted")
	assert(engine.advance(first, nil, 1, 0) == nil, "explicit score without a fixture was accepted")
	local played = assert(engine.advance(first, nextFixture.id, 3, 0))
	assert(engine.advance(played, nextFixture.id, 2, 0) == nil, "the same fixture cannot be recorded twice")
	assert(#first.results == 0 and #played.results == 1, "advancing mutated the source career")
	local simulated = engine.snapshot(assert(engine.advance(first)))
	local rounded = engine.snapshot(played)
	assert(rounded.lastResult.played and not simulated.lastResult.played, "result origin")
	for _, fixture in rounded.fixtures do
		if fixture.round == 1 and not fixture.opponent then
			local index = table.find(rounded.fixtures, fixture)
			local other = simulated.fixtures[index]
			assert(
				fixture.homeGoals == other.homeGoals and fixture.awayGoals == other.awayGoals,
				"other fixture changed"
			)
		end
	end

	local career = played
	local awayChecked = false
	while engine.nextFixture(career) do
		local next = engine.nextFixture(career)
		if not awayChecked and not next.clubAtHome then
			career = assert(engine.advance(career, next.id, 5, 2))
			local result = engine.snapshot(career).lastResult
			assert(
				result.away == career.club and result.awayGoals == 5 and result.homeGoals == 2,
				"away score orientation"
			)
			awayChecked = true
		else
			local one = engine.advance(career)
			local two = engine.advance(assert(engine.load(engine.serialize(career))))
			local a, b = engine.snapshot(one).lastResult, engine.snapshot(two).lastResult
			assert(a.homeGoals == b.homeGoals and a.awayGoals == b.awayGoals, "deterministic after restoring save")
			career = one
		end
	end
	local final = engine.snapshot(career)
	assert(
		awayChecked and final.complete and not final.next and engine.advance(career) == nil,
		"season is incomplete"
	)
	local goalsFor, goalsAgainst, wins, losses = 0, 0, 0, 0
	for _, row in final.standings do
		assert(row.played == 6 and row.played == row.wins + row.draws + row.losses, "match totals")
		assert(row.points == row.wins * 3 + row.draws, "points total")
		assert(row.difference == row.goalsFor - row.goalsAgainst, "goal difference")
		goalsFor += row.goalsFor
		goalsAgainst += row.goalsAgainst
		wins += row.wins
		losses += row.losses
	end
	assert(goalsFor == goalsAgainst and wins == losses, "league results must balance")
	local save = engine.serialize(career)
	local restored = assert(engine.load(save))
	for index, fixture in engine.snapshot(restored).fixtures do
		local expected = final.fixtures[index]
		assert(
			fixture.homeGoals == expected.homeGoals and fixture.awayGoals == expected.awayGoals,
			"scores changed on restore"
		)
	end
	save.results[1].otherScores = {}
	assert(
		engine.load(save) == nil and engine.snapshot(career).complete,
		"corrupt save or mutation of live career"
	)
	local nextSeason = assert(engine.newSeason(restored))
	local firstRound = engine.snapshot(assert(engine.load(engine.serialize(nextSeason))))
	assert(
		firstRound.season == 2 and firstRound.round == 1 and not firstRound.complete,
		"next season initialization"
	)
	assert(
		firstRound.history[1].champion == final.standings[1].club
			and firstRound.history[1].position == final.position,
		"season history was not retained"
	)
	for _, row in firstRound.standings do
		assert(row.played == 0 and row.points == 0, "new season must start with an empty table")
	end
	return true
end
