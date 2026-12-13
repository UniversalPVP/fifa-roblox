-- Fixed slots shared by the overlay and input router. No text is used as an action ID.
local Shared = game.ReplicatedStorage.PleinAxe
local Constants = require(Shared.Constants)
local Catalog = require(Shared.AcademyCatalog)
local Career = require(script.Parent.CareerControls)
local Actions = {}
local attack = { "pass", "shoot", "cross", "through", "sprint" }
local defence = { "switch", "tackle", "slide", "press", "sprint" }
local loose = { "switch", "intercept", "slide", "press", "sprint" }
local calls = { "call", "askShot", "askCross", "askThrough", "sprint" }
local keeper = { "pass", "clear", "cross", "through", "sprint" }
local spot = { "finesse", "shoot", "lob" }
local save = { [2] = "keeper" }
local restart = { "pass", "shoot", "cross", "through" }
local throwIn = { "pass", nil, "cross", "through" }
local careerDefence = { "protect", "tackle", "slide", "press", "sprint" }
local kickoff = { "pass", "clear", nil, "through" }
local indirect = { "pass", "clear", "cross", "through" }
local idle = {}
-- During guided training the exercise determines the buttons. The parked ball
-- can belong to a dummy opponent even when the lesson only teaches movement.
local run = { [5] = "sprint" }
local drills = {
	movement = idle,
	sprint = run,
	carry = run,
	slalom = run,
	shield = run,
	jockey = run,
	intercept = run,
	switch = { "switch" },
	standing = { [2] = "tackle", [5] = "sprint" },
	sliding = { [3] = "slide", [5] = "sprint" },
}
local guided = { receive = run, shoot = { [2] = "shoot" }, press = { [4] = "press" } }
local lessons = {
	short_pass = { "pass" },
	through = { [4] = "through" },
	cross = { [3] = "cross" },
	precision = { [2] = "shoot" },
	power_shot = { [2] = "shoot" },
	feint = run,
}
Actions.labels = {
	pass = "Passe",
	shoot = "Tir",
	through = "Prof.",
	cross = "Centre",
	sprint = "Sprint",
	switch = "Changer",
	tackle = "Tacle",
	slide = "Glissé",
	press = "Pressing",
	intercept = "Couper",
	finesse = "Placé",
	lob = "Piqué",
	clear = "Dégager",
	keeper = "Gardien",
	call = "Appel",
	protect = "Dribble",
	feint = "Feinte",
	askShot = "Tir",
	askCross = "Centre",
	askThrough = "Prof.",
}
local charges =
	{ pass = true, through = true, cross = true, shoot = true, clear = true, lob = true, finesse = true }
function Actions.charged(action)
	return charges[action] == true
end
function Actions.resolve(state, distance)
	local penalty = state.penaltyFlight
	local rest = state.restart
	local shootout = state.shootout
	if state.isHost == false then
		return idle
	end
	if shootout or penalty or (rest and rest.kind == "Penalty") then
		local defending = (shootout and shootout.side == "A")
			or (penalty and penalty.defending)
			or (rest and rest.aim and rest.aim.defending)
		return if defending then save else spot
	end
	if rest then
		if not rest.canTake then
			return idle
		end
		if rest.kind == "Kickoff" then
			return kickoff
		end
		if rest.kind == "Offside" or rest.kind == "GoalKick" then
			return indirect
		end
		return if rest.kind == "Touch" then throwIn else restart
	end
	if state.phase ~= "Playing" then
		return idle
	end
	if Career.available(state) then
		return calls
	end
	local drill = state.academy
	if drill and drill.intro and drill.lesson ~= "freedom" then
		return guided[drill.lesson] or drills[drill.lesson] or lessons[drill.lesson] or idle
	elseif drill then
		local item = if drill.tutorial then Catalog.Tutorial.steps[drill.lessonIndex] else nil
		local name = if item then item.id else drill.id
		local set = drills[name] or (if item then lessons[name] else nil)
		if set then
			return set
		end
	end
	if (state.possession or state.lastSide) == "A" then
		if state.isPlayerCareer then
			return careerDefence
		end
		if not state.ownerId and distance <= Constants.Desktop.InterceptionRange then
			return loose
		end
		return defence
	end
	if state.ownerId and state.ownerId == state.selected and state.selected == "H01" then
		return keeper
	end
	return attack
end
function Actions.title(set, action)
	if set == save then
		return "Plonger"
	end
	if set == calls and action ~= "sprint" then
		return if action == "call" then "Passe" else Actions.labels[action]
	end
	return Actions.labels[action]
end
function Actions.hint(set, action)
	if set == calls and action ~= "sprint" then
		return "DEMANDER"
	end
	if set == attack and action == "shoot" then
		return "↑  ↓"
	end
	if set == attack and action == "cross" then
		return "↓"
	end
	if set == attack and action == "through" then
		return "↑"
	end
	if action == "press" then
		return "↑"
	end
	if action == "sprint" then
		return if set == run then "" else "↓"
	end
	return ""
end
function Actions.swipe(base, delta, attacking)
	if math.abs(delta.X) > math.abs(delta.Y) then
		if base == "sprint" and attacking then
			return "feint"
		end
	elseif base == "sprint" and delta.Y > 0 then
		return "protect"
	elseif base == "shoot" then
		return if delta.Y < 0 then "lob" else "finesse"
	elseif base == "through" and delta.Y < 0 then
		return "call"
	elseif base == "cross" and delta.Y > 0 then
		return "clear"
	elseif base == "press" and delta.Y < 0 then
		return "keeper"
	end
	return base
end
return Actions
