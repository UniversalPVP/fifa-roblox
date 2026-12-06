local Pilot = {}
Pilot.__index = Pilot

local function keyboardDirection(direction)
	if direction.Magnitude < 0.001 then
		return Vector3.zero
	end
	local octant = math.round(math.atan2(direction.Z, direction.X) * 4 / math.pi) * math.pi / 4
	return Vector3.new(math.cos(octant), 0, math.sin(octant))
end

function Pilot:move(direction, sprint, protect)
	local magnitude = direction.Magnitude
	if self.keyboard then
		-- Tap rather than hold when the pilot wants to move less than a full step.
		self.match.input = if magnitude >= 1 or self.tick % 12 < math.round(magnitude * 12)
			then keyboardDirection(direction)
			else Vector3.zero
	else
		self.match.input = if magnitude > 1 then direction / magnitude else direction
	end
	self.match.inputAt = self.match.time
	self.match.sprint = sprint == true
	self.match.protect = protect == true
end

function Pilot:towards(point, origin)
	local delta = point - (origin or self.match.selected.pos)
	local flat = Vector3.new(delta.X, 0, delta.Z)
	return if flat.Magnitude > 0.001 then flat.Unit else Vector3.zero
end

function Pilot:act(name, power, direction, assist)
	if not self.ready or self.match.time < self.nextAction then
		return
	end
	self.nextAction = self.match.time + 0.12
	self.actions += 1
	local aim = if self.keyboard and direction then keyboardDirection(direction) else direction
	self.match:action(name, power or 0.16, aim or self.match.selected.face, assist or 2)
end

local function play(dependencies, item, control)
	local options = {
		home = dependencies.home or 1,
		away = dependencies.away or 2,
		homeKit = 1,
		awayKit = 2,
		difficulty = 2,
		duration = 2,
		formation = "4-3-3",
		tactic = "Balanced",
		width = 2,
		depth = 2,
		press = 2,
		mode = "Academy",
		drill = item.id,
	}
	local match = dependencies.Match.new(dependencies.arena)
	match:start(options)
	local seed = dependencies.seed or 2026
	match.random = Random.new(seed)
	local drill = assert(match.academy, "Exercice introuvable après le lancement : " .. item.id)
	local step = dependencies.Constants.Match.Step
	local pilot = setmetatable({
		match = match,
		constants = dependencies.Constants,
		keyboard = dependencies.keyboard == true,
		nextAction = 0,
		actions = 0,
	}, Pilot)
	local previousSetup
	local feedback = {}
	local previousFeedback
	for tick = 1, math.ceil(((item.limit or 90) + 12) / step) do
		if drill.phase ~= "Active" then
			break
		end
		local restart = match.restart
		pilot.tick = tick
		pilot.ready = not restart or (restart.side == "H" and match.time >= restart.readyAt)
		pilot.age = match.time - drill.setupAt
		local fresh = drill.setupAt ~= previousSetup
		previousSetup = drill.setupAt
		if drill:isActive() then
			pilot:move(Vector3.zero)
			control(pilot, drill, fresh)
		end
		match:step(step)
		if drill.feedback ~= previousFeedback then
			if drill.feedback ~= "" then
				feedback[drill.feedback] = (feedback[drill.feedback] or 0) + 1
			end
			previousFeedback = drill.feedback
		end
		if dependencies.yieldFrame and tick % 300 == 0 then
			dependencies.yieldFrame()
		end
	end
	local result = match:snapshot().academy
	local passed = result.phase == "Completed" and result.progress == item.target
	if result.tutorial then
		passed = passed and result.record == nil and result.medal == nil and match.clock == 0
	else
		passed = passed
			and result.medal ~= nil
			and result.record ~= nil
			and result.record.time > 0
			and result.record.medal == result.medal
	end
	if passed then
		match:start(options) -- La même transition que Recommencer.
		local retry = match:snapshot().academy
		passed = retry.phase == "Active"
			and retry.progress == 0
			and retry.faults == 0
			and (if result.tutorial then retry.lessonIndex == 1 else retry.record.time == result.record.time)
	end
	match:menu()
	local menu = match:snapshot()
	passed = passed and menu.phase == "Menu" and menu.academy == nil and #match.actors == 22
	return {
		id = item.id,
		passed = passed,
		phase = result.phase,
		progress = result.progress,
		target = item.target,
		medal = result.medal,
		elapsed = result.elapsed,
		faults = result.faults,
		actions = pilot.actions,
		feedback = feedback,
	}
end

local function tutorialPilot(pilots)
	return function(p, drill, fresh)
		local lesson = drill.lesson.id
		if lesson == "movement" or lesson == "sprint" then
			p:move(p:towards(drill.zone), lesson == "sprint")
		elseif lesson == "carry" then
			local offset = drill.zone - p.match.selected.pos
			local settled = offset.Magnitude < 2.4
			p:move(if settled then Vector3.zero else offset, false, settled)
		elseif lesson == "feint" then
			if fresh then
				p:act("feint", 0, Vector3.zAxis)
			end
		elseif lesson == "switch" then
			if fresh then
				p:act("switch", 0, Vector3.zero)
			end
		elseif lesson == "short_pass" and fresh and drill.faults == 0 then
			p:act("shoot", 0.3, Vector3.xAxis) -- A mistaken shot must return the player to the pass.
		else
			pilots[lesson](p, drill, fresh)
		end
	end
end

return function(dependencies)
	local results, passed = {}, 0
	for _, item in dependencies.Catalog.Drills do
		if dependencies.drill and dependencies.drill ~= item.id then
			continue
		end
		local control = assert(dependencies.pilots[item.id], "Pilote manquant pour " .. item.id)
		local result = play(dependencies, item, control)
		table.insert(results, result)
		passed += if result.passed then 1 else 0
		print(
			string.format(
				"%s | %s %d/%d | %s | %.2fs | %d fautes | %d commandes",
				result.id,
				result.phase,
				result.progress,
				result.target,
				result.medal or "—",
				result.elapsed,
				result.faults,
				result.actions
			)
		)
		if not result.passed then
			for message, count in result.feedback do
				print(string.format("  %d × %s", count, message))
			end
		end
		if dependencies.yieldFrame then
			dependencies.yieldFrame()
		end
	end
	if #results > 0 then
		print(
			string.format(
				"%d/%d exercices terminés, avec médaille, relance et retour au centre.",
				passed,
				#results
			)
		)
	end
	if not dependencies.drill or dependencies.drill == dependencies.Catalog.TutorialId then
		local tutorial = play(dependencies, dependencies.Catalog.Tutorial, tutorialPilot(dependencies.pilots))
		print(
			string.format(
				"Tutoriel | %s %d/%d | %.2fs",
				tutorial.phase,
				tutorial.progress,
				tutorial.target,
				tutorial.elapsed
			)
		)
		if not tutorial.passed then
			for message, count in tutorial.feedback do
				print(string.format("  %d × %s", count, message))
			end
		end
		assert(tutorial.passed, "Tutoriel guidé incomplet")
	else
		assert(#results > 0, "Aucun exercice sélectionné")
	end
	return { passed = passed, results = results }
end
