local Constants = {
	Field = table.freeze({
		HalfLength = 105,
		HalfWidth = 68,
		GoalHalfWidth = 11.5,
		GoalHeight = 8,
		PenaltyDepth = 32,
		PenaltyHalfWidth = 40.3,
		PenaltyDistance = 22,
	}),
	Ball = table.freeze({
		Radius = 1.05,
		PostRadius = 0.32,
		Gravity = 57,
		Friction = 1.36,
		Drag = 0.17,
		Bounce = 0.43,
		ControlRadius = 3.45,
		ControlSpring = 33,
		ControlDamping = 8.5,
	}),
	Player = table.freeze({ StandingReach = 5.2, SlidingReach = 8.1, InputTimeout = 0.38, MaxInputHz = 36 }),
	Match = table.freeze({
		Step = 1 / 60,
		AIInterval = 1 / 8,
		SnapshotInterval = 1 / 12,
		HalfSeconds = 2700,
		ExtraHalfSeconds = 900,
		MaxAddedTime = 6 * 60,
		PenaltySetupLimit = 8,
		PenaltyFlightLimit = 2.5,
	}),
}

return table.freeze(Constants)
