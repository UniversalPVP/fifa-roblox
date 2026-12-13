-- Isolated movement sequences, 60 Hz. No change to the live teams.
local Shared = game.ReplicatedStorage.PleinAxe
local Server = game.ServerScriptService.PleinAxeServer
local Constants = require(Shared.Constants)
local Config = require(Shared.Config)
local Footballers = require(Server.Footballers)
local Ball = require(Server.Ball)
local dt = Constants.Match.Step
local function actor(template)
	local a = table.clone(template)
	a.pos, a.face, a.vel, a.intent = Vector3.zero, Vector3.xAxis, Vector3.zero, Vector3.xAxis
	a.stamina, a.matchPace = 1, Constants.Player.MatchPace
	return a
end
local function direction(degrees)
	local rad = math.rad(degrees)
	return Vector3.new(math.cos(rad), 0, math.sin(rad))
end
local sample = Config.newTeam("H", 1, 1, "4-3-3")[11]
local results = {}
local function steer(angle, speed, sprint)
	local a = actor(sample)
	a.sprint, a.intent = sprint, Vector3.xAxis * speed
	for i = 1, 90 do
		Footballers.move(a, dt, i * dt)
	end
	a.intent = direction(angle) * speed
	local record = {}
	for i = 1, 30 do
		Footballers.move(a, dt, (i + 90) * dt)
		local heading = math.deg(math.atan2(a.vel.Z, a.vel.X))
		if i == 1 then
			record.initial = heading
		end
		if i == 6 then
			record.at100 = heading
		end
		if i == 18 then
			record.at300 = heading
		end
		if not record.t90 and heading >= angle * 0.9 then
			record.t90 = i * dt
		end
	end
	return record
end
results.walk = steer(5, 0.28, false)
results.run = steer(5, 1, false)
results.sprint = steer(5, 1, true)
results.wide = steer(35, 1, true)
local function lift(carry)
	local a = actor(sample)
	a.sprint = true
	for i = 1, 90 do
		Footballers.move(a, dt, i * dt, carry)
	end
	local peak = a.vel.X
	local running = Footballers.runSpeed(a)
	local target = Footballers.runSpeed(a)
		* (
			if carry
				then 1 - Constants.Player.ControlCost - (1 - a.stats.dribble) * Constants.Player.TechniqueCost
				else 1
		)
	local record = { peak = peak, target = target }
	local last = 0
	for i = 1, 40 do
		a.sprint = false
		local prior = a.vel.X
		Footballers.move(a, dt, (i + 90) * dt, carry)
		local delta = prior - a.vel.X
		if i > 1 then
			record.maxJump = math.max(record.maxJump or 0, math.abs(delta - last) / dt)
		end
		last = delta
		if i == 6 then
			record.at100 = a.vel.X
		end
		if not record.release and a.vel.X <= target * Footballers.runSpeed(a) / running + 0.15 then
			record.release = i * dt
		end
	end
	return record
end
results.lift = lift(false)
results.liftBall = lift(true)

local function slalom(template, angle, period, sprint)
	local a = actor(template)
	local b = Ball.new()
	b:reset(Vector3.new(0.94, 0, 0))
	b:take(a, 0)
	local largest, behind, contacts = 0, 0, 0
	for i = 1, 190 do
		local part = math.floor((i - 60) / period)
		a.sprint = part < 0 or sprint or part % 3 == 0
		a.intent = if i < 60 then Vector3.xAxis else direction((if part % 2 == 0 then 1 else -1) * angle)
		Footballers.move(a, dt, i * dt, b.owner == a)
		local seq = b.contactSequence
		b:step({}, i * dt, dt)
		if b.owner ~= a then
			return false, largest, behind, contacts
		end
		local gap = b.pos - a.pos
		largest = math.max(largest, Vector3.new(gap.X, 0, gap.Z).Magnitude)
		if a.vel.Magnitude > 4 and gap:Dot(a.vel.Unit) < -0.15 then
			behind += 1
		end
		if seq ~= b.contactSequence then
			contacts += 1
		end
	end
	return true, largest, behind, contacts
end
local cuts = { cases = 0, lost = 0, worst = 0, behind = 0, contacts = 0 }
for club = 1, 4 do
	local roster = Config.newTeam("H", club, 1, "4-3-3")
	for _, n in { 2, 6, 9, 11 } do
		for _, angle in { 15, 30, 45, 65 } do
			for _, period in { 11, 18, 26, 38 } do
				for _, sprint in { true, false } do
					local kept, gap, back, contacts = slalom(roster[n], angle, period, sprint)
					cuts.cases += 1
					if not kept then
						cuts.lost += 1
					end
					cuts.worst = math.max(cuts.worst, gap)
					cuts.behind += back
					cuts.contacts += contacts
				end
			end
		end
	end
end
results.slalom = cuts
local function diagonal(carry)
	local a = actor(sample)
	a.sprint = true
	local b = Ball.new()
	b:reset(Vector3.new(0.94, 0, 0))
	if carry then
		b:take(a, 0)
	end
	local distance, start, velocity = 0, nil, 0
	for tick = 1, 126 do
		a.intent = if tick <= 60 then direction(22.5) elseif tick % 2 == 1 then Vector3.xAxis else direction(45)
		Footballers.move(a, dt, tick * dt, b.owner == a)
		if carry then
			b:step({}, tick * dt, dt)
		end
		if tick == 66 then
			start = a.pos
		end
		if tick > 66 then
			velocity += a.vel.Magnitude / 60
		end
	end
	distance = (a.pos - start).Magnitude
	return { distance = distance, speed = velocity, kept = not carry or b.owner == a }
end
results.diagonal = diagonal(false)
results.diagonalBall = diagonal(true)
local touches = { met = 0, kept = 0, largest = 0, behind = 0 }
for _, run in { 0, 6, 12, 16 } do
	for _, angle in { 0, 45, 90, 135, 180, -45, -90, -135 } do
		for _, speed in { 15, 25, 33 } do
			local a = actor(sample)
			a.vel = Vector3.xAxis * run
			a.sprint = run > 12
			local b = Ball.new()
			b:reset(direction(angle) * 1.45)
			b.vel = a.vel - direction(angle) * speed
			-- Deliberately isolate the trap after a legitimate collection.
			b:resolvePlayer(a, direction(angle), true, a.vel, 0)
			touches.met += 1
			for i = 1, 36 do
				Footballers.move(a, dt, i * dt, b.owner == a)
				b:step({}, i * dt, dt)
				if b.owner ~= a then
					break
				end
				local delta = b.pos - a.pos
				if delta.X < -0.15 then
					touches.behind += 1
				end
				touches.largest = math.max(touches.largest, Vector3.new(delta.X, 0, delta.Z).Magnitude)
			end
			if b.owner == a then
				touches.kept += 1
			end
		end
	end
end
results.traps = touches
local function marking(angle)
	local a = actor(sample)
	a.jockey = true
	a.intent = direction(angle)
	for i = 1, 120 do
		a.lookAt = Vector3.xAxis
		Footballers.move(a, dt, i * dt)
	end
	return a.vel.Magnitude
end
results.jockey = { forward = marking(0), left = marking(-90), right = marking(90), back = marking(180) }
-- Allow a baseline recording with the previous place.
if Constants.Player.SteeringResponse then
	assert(results.run.initial > 0 and results.run.initial < 3 and results.run.at100 > 4, "Réponse progressive")
	for _, release in { results.lift, results.liftBall } do
		assert(release.release and release.release < 0.4 and release.maxJump < 10, "Sortie de sprint")
	end
	assert(
		cuts.lost == 0 and results.diagonalBall.kept and results.diagonal.speed > results.diagonalBall.speed,
		"Conduite en diagonale"
	)
	assert(touches.kept == touches.met, "Contrôles en mouvement")
	local m = results.jockey
	assert(m.forward > m.left and m.left > m.back and math.abs(m.left - m.right) < 0.001, "Placement défensif")
end
return results
