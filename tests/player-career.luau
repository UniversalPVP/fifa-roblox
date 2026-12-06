return function(Career, Identity)
	local draft = Identity.defaults(2)
	draft.name, draft.position, draft.foot = "  Maël  Arven ", "BU", "G"
	draft.number, draft.hairStyle = 27, 4
	local identity = assert(Identity.validate(draft))
	assert(identity.name == "Maël Arven" and identity.club == 2 and identity.foot == "G", "normalized identity")
	assert(not Identity.cleanName("123") and not Identity.cleanName(string.rep("a", 30)), "invalid names")
	local initial = Career.new(identity)
	local first = assert(Career.nextFixture(initial))
	assert(first.opponent ~= identity.club and not Career.newSeason(initial), "initial calendar")
	assert(
		not Career.upgrade(initial, "pace") and not Career.finish(initial, nil, { 0, 0 }, {}),
		"no free progression"
	)
	assert(not Career.finish(initial, "unknown", { 3, 0 }, {}), "wrong fixture")

	local progress = assert(Career.finish(initial, first.id, { 1, 1 }, {
		goals = 1,
		passes = 4,
		shots = 2,
		minutes = 90,
		rating = 7.2,
	}))
	assert(progress.matches == 1 and progress.objectives == 1, "match and objective")
	assert(progress.last.xp == 194 and progress.last.rating == 72, "XP and rating")
	assert(progress.totals.minutes == 90 and progress.totals.goals == 1, "career totals")
	assert(not Career.finish(progress, first.id, { 1, 1 }, {}) and initial.matches == 0, "fixture replay")
	local snapshot = Career.snapshot(progress, identity.name)
	assert(snapshot.level == 2 and snapshot.points == 1 and snapshot.schedule.round == 2, "visible advancement")
	progress = assert(Career.upgrade(progress, "pace"))
	assert(not Career.upgrade(progress, "passing") and not Career.upgrade(progress, "unlisted"), "upgrade limits")
	assert(Career.startingPlayer(progress, identity.name).boosts.pace > 0, "applied ability")

	local appearance = table.clone(identity)
	appearance.hairStyle, appearance.number, appearance.bodyBuild = 5, 33, 3
	progress = assert(Career.updateIdentity(progress, appearance))
	local restored = assert(Career.load(Career.serialize(progress)))
	assert(restored.matches == 1 and restored.xp == 194 and restored.last.rating == 72, "progress reload")
	assert(restored.identity.name == "Maël Arven" and restored.identity.foot == "G", "identity reload")
	assert(
		restored.identity.hairStyle == 5
			and restored.identity.number == 33
			and restored.identity.bodyBuild == 3
			and restored.upgrades.pace == 1,
		"edit reload"
	)
	assert(Career.startingPlayer(restored, identity.name).bodyBuild == 3, "use the saved build in match")
	local legacy = Career.serialize(restored)
	legacy.identity = table.clone(legacy.identity)
	legacy.identity.bodyBuild = nil
	assert(assert(Career.load(legacy)).identity.bodyBuild == 1, "legacy career keeps the default build")
	legacy.identity.bodyBuild = 99
	assert(not Career.load(legacy), "invalid build")
	assert(Career.snapshot(restored, nil).identity.name == Identity.FallbackName, "unavailable public name")
	local corrupt = Career.serialize(restored)
	corrupt.matches = 7
	assert(not Career.load(corrupt), "invalid match count")
	corrupt.matches, corrupt.upgrades = 1, { pace = 3 }
	assert(not Career.load(corrupt), "invalid upgrade balance")

	while Career.nextFixture(restored) do
		local nextFixture = Career.nextFixture(restored)
		restored = assert(Career.finish(restored, nextFixture.id, { 0, 0 }, { minutes = 90 }))
	end
	local secondSeason = assert(Career.newSeason(restored))
	assert(
		secondSeason.schedule.season == 2 and secondSeason.matches == 6 and secondSeason.upgrades.pace == 1,
		"season transition"
	)
	assert(Career.load(Career.serialize(secondSeason)))
	return true
end
