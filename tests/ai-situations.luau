local options = {
	home = 1,
	away = 2,
	homeKit = 1,
	awayKit = 2,
	difficulty = 3,
	duration = 4,
	formation = "4-3-3",
	tactic = "Balanced",
	width = 2,
	depth = 2,
	press = 2,
	mode = "Match",
}

return function(dependencies)
	local Match, AI = dependencies.Match, dependencies.FootballAI
	local dt = dependencies.Constants.Match.Step
	local thinkInterval = dependencies.Constants.Match.AIInterval
	local results, failures = {}, {}

	local function check(name, condition)
		if condition then
			table.insert(results, name)
		else
			table.insert(failures, name)
		end
	end

	local function newSituation(half)
		local match = Match.new(dependencies.arena)
		match:start(options)
		match.ai = AI.new(4127)
		match.random = Random.new(8161)
		match.phase, match.restart = "Playing", nil
		match.periodStarted, match.half = true, half or 1
		local direction = match.attackDir("A")
		for i, actor in match.actors do
			local ownDirection = match.attackDir(actor.side)
			local farSide = if i % 2 == 0 then -1 else 1
			actor.pos = if actor.keeper
				then Vector3.new(-99 * ownDirection, 0, 0)
				else Vector3.new((-51 + 4 * (i % 7)) * direction, 0, farSide * (47 + i % 11))
			if match.half == 2 then
				actor.base *= -1
			end
			actor.face = Vector3.xAxis * ownDirection
		end
		match.selectionLock = math.huge
		return match, direction
	end

	local function place(actor, dir, x, z, vx, vz)
		actor.pos = Vector3.new(dir * x, 0, z)
		actor.vel = Vector3.new(dir * (vx or 0), 0, vz or 0)
		return actor
	end

	local function give(match, actor)
		match.ball:reset(actor.pos + actor.face * 0.94)
		match.ball:take(actor, match.time)
	end

	local function steps(match, time, stop)
		for _ = 1, math.ceil(time / dt) do
			match:step(dt)
			if stop and stop() then
				break
			end
		end
	end

	local function firstKick(match, actor)
		local released
		local release = match.releaseKick
		function match:releaseKick(kick)
			local success = release(self, kick)
			if success and not released and kick.actor == actor then
				released = kick
				released.targetWasOffside = self.offside and kick.target and self.offside.marked[kick.target]
			end
			return success
		end
		steps(match, 1.25, function()
			return released ~= nil
		end)
		return released
	end

	local function describe(kick)
		return if kick
			then kick.kind .. " → " .. (kick.target and kick.target.id or "sans cible")
			else "conduite"
	end

	local function received(match, kick, deadline)
		local reception = match.reception
		local count = match.stats.passes[2]
		if not kick or not reception or reception.from ~= kick.actor then
			return false
		end
		steps(match, deadline, function()
			return match.reception ~= reception
		end)
		return match.stats.passes[2] > count and match.ball.owner == kick.target
	end

	local function depthRun(half, block, offside)
		local match, dir = newSituation(half)
		local playmaker = place(match.away[7], dir, 29, -7, 4)
		local striker = place(match.away[10], dir, if offside then 74 else 48, 1, 10)
		place(match.away[8], dir, 21, -25)
		place(match.home[3], dir, 66, -13)
		place(match.home[4], dir, 66, 17)
		place(match.home[5], dir, 51, 24)
		if block then
			place(match.home[6], dir, 38, -7, 0, 7)
			place(match.home[7], dir, 45, 0)
		end
		give(match, playmaker)
		return match, playmaker, striker, dir
	end

	for _, half in { 1, 2 } do
		local match, playmaker, striker, dir = depthRun(half, false, false)
		local kick = firstKick(match, playmaker)
		check(
			string.format("profondeur vers le BU lancé et en jeu, période %d (%s)", half, describe(kick)),
			kick and kick.kind == "through" and kick.target == striker
		)
		check(
			"passe en profondeur jouée devant le receveur",
			kick and kick.plannedPass and (kick.plannedPass.X - striker.pos.X) * dir > 2
		)
		if half == 1 then
			check("passe dans la course réceptionnée par le BU", received(match, kick, 2.2))
		end
	end
	do
		local match, playmaker, striker = depthRun(1, false, true)
		local kick = firstKick(match, playmaker)
		check(
			"le passeur écarte le BU tant qu'il est hors-jeu (" .. describe(kick) .. ")",
			not kick or kick.target ~= striker or not kick.targetWasOffside
		)
	end
	do
		local match, playmaker, striker = depthRun(1, true, false)
		local kick = firstKick(match, playmaker)
		check(
			"la fermeture du couloir empêche la profondeur forcée (" .. describe(kick) .. ")",
			not kick or kick.kind ~= "through" or kick.target ~= striker
		)
	end
	do
		local match, dir = newSituation()
		local winger = place(match.away[9], dir, 80, 37, 6)
		local striker = place(match.away[10], dir, 87, 0, 5)
		place(match.away[8], dir, 61, 48)
		place(match.home[3], dir, 94, 12)
		place(match.home[4], dir, 81, -17)
		place(match.home[5], dir, 75, 43)
		give(match, winger)
		local kick = firstKick(match, winger)
		check(
			"centre vers le BU dans la surface (" .. describe(kick) .. ")",
			kick and kick.kind == "cross" and kick.target == striker
		)
		check("centre récupéré par le BU dans la surface", received(match, kick, 2.8))
	end
	local function wingSwitch(blocked)
		local match, dir = newSituation()
		local winger = place(match.away[9], dir, 41, 32, 2)
		local farWinger = place(match.away[11], dir, 51, -29, 1)
		place(match.home[3], dir, 64, 21)
		place(match.home[4], dir, 61, 7)
		place(match.home[5], dir, 48, 39)
		place(match.home[6], dir, if blocked then 41 else 34, if blocked then 23 else 24)
		place(match.home[7], dir, 35, 38)
		give(match, winger)
		return match, winger, farWinger
	end
	do
		local match, winger, farWinger = wingSwitch(false)
		local kick = firstKick(match, winger)
		check(
			"renversement vers l'ailier dégagé face à un bloc décalé (" .. describe(kick) .. ")",
			kick and kick.kind == "lob" and kick.target == farWinger
		)
		check("renversement récupéré par l'ailier de l'autre côté du terrain", received(match, kick, 3.2))
	end
	do
		local match, winger = wingSwitch(true)
		local kick = firstKick(match, winger)
		check(
			"le renversement attend que le couloir de départ soit dégagé (" .. describe(kick) .. ")",
			not kick or kick.kind ~= "lob" or received(match, kick, 3.2)
		)
	end
	do
		local match, dir = newSituation()
		local striker = place(match.away[10], dir, 88, 0)
		place(match.home[1], dir, 101, 5, 0, 3)
		place(match.home[3], dir, 82, 16)
		place(match.home[4], dir, 84, -19)
		give(match, striker)
		local kick = firstKick(match, striker)
		check(
			"prise de tir sur une ouverture dans la surface (" .. describe(kick) .. ")",
			kick and kick.kind == "shoot" and match.stats.shots[2] == 1
		)
	end
	do
		local match, dir = newSituation()
		local playmaker = place(match.away[7], dir, 28, 0)
		local striker = place(match.away[10], dir, 40, 7)
		local centerBack = place(match.away[3], dir, -8, 16)
		place(match.away[8], dir, 32, -9)
		place(match.away[9], dir, 40, 47)
		place(match.away[11], dir, 34, -43)
		place(match.home[3], dir, 59, 27)
		place(match.home[4], dir, 58, -22)
		give(match, playmaker)
		match.ai:think(match, thinkInterval)
		local strikerAdvance = striker.intent.X * dir
		check(
			string.format("le BU attaque l'espace devant une défense haute (axe %.2f)", strikerAdvance),
			strikerAdvance > 0.55 and striker.sprint
		)
		check("le DC conserve la couverture de la contre-attaque", centerBack.intent.X * dir < 0.2)
	end
	do
		local match, dir = newSituation()
		local ownBall = place(match.home[8], dir, -14, 7, 4)
		local winner = place(match.away[7], dir, -9, 7, 4)
		local striker = place(match.away[10], dir, 8, 3, 1)
		place(match.away[8], dir, -3, 19)
		place(match.home[3], dir, 43, -15, -3)
		place(match.home[4], dir, 43, 16, -3)
		give(match, ownBall)
		match.ai:think(match, thinkInterval)
		match.time += thinkInterval
		-- Change control in open play and preserve the ball's reset counter.
		match.ball.pos = winner.pos + winner.face * 0.94 + Vector3.yAxis * dependencies.Constants.Ball.Radius
		match.ball:take(winner, match.time)
		match.ai:think(match, thinkInterval)
		check("transition offensive détectée à la récupération", match.ai.counterSide == "A")
		local advance = striker.intent.X * dir
		check(
			string.format("appel vertical dès la récupération (axe %.2f)", advance),
			advance > 0.6 and striker.sprint
		)
		local kick = firstKick(match, winner)
		check(
			"la contre-attaque cherche rapidement le BU devant le ballon (" .. describe(kick) .. ")",
			kick and (kick.kind == "through" or kick.kind == "pass") and kick.target == striker
		)
	end
	do
		local function advancingShape(score, clock)
			local match, dir = newSituation()
			match.score, match.clock = score, clock
			local carrier = place(match.away[7], dir, 14, -1)
			local centerBack = place(match.away[3], dir, -42, -18)
			local winger = place(match.away[11], dir, 31, -42)
			place(match.home[3], dir, 67, -11)
			place(match.home[4], dir, 69, 13)
			give(match, carrier)
			match.ai:think(match, thinkInterval)
			return winger.intent.X * dir, centerBack.intent.X * dir
		end
		local losingWing, losingBack = advancingShape({ 1, 0 }, 5100)
		local leadingWing, leadingBack = advancingShape({ 0, 1 }, 5100)
		check(
			"équipe menée en fin de match plus haute",
			losingWing > leadingWing + 0.12 or losingBack > leadingBack + 0.12
		)
		local earlyLosing = advancingShape({ 1, 0 }, 500)
		local earlyLeading = advancingShape({ 0, 1 }, 500)
		check("pas d'urgence tardive dès la première période", math.abs(earlyLosing - earlyLeading) < 0.03)
	end
	do
		local match, dir = newSituation()
		local sender = place(match.home[6], dir, 14, -11)
		place(match.away[7], dir, 13, -16, 5)
		local inLane = place(match.away[8], dir, -12, -6.5, -4)
		match.ball:reset(sender.pos + Vector3.xAxis * -dir)
		match.ball:release(sender, Vector3.new(-54 * dir, 0, 4), match.time)
		match.ai:think(match, thinkInterval)
		local sideways = inLane.intent.Z
		check(
			string.format(
				"le joueur libre anticipe la trajectoire du ballon (axes %.2f, %.2f)",
				inLane.intent.X * dir,
				sideways
			),
			sideways < -0.25 and inLane.intent.X * dir < 0.5
		)
		steps(match, 1.2, function()
			return match.ball.owner == inLane
		end)
		check("le joueur placé sur la trajectoire intercepte en jeu", match.ball.owner == inLane)
	end
	do
		local match, dir = newSituation()
		local carrier = place(match.home[8], dir, -19, 12, -4)
		local intended = place(match.home[10], dir, -50, 8, -5)
		local secondThreat = place(match.home[9], dir, -57, -13, -5)
		local pressure = place(match.away[6], dir, -22, 12)
		local screen = place(match.away[7], dir, -30, 19)
		local rightBack = place(match.away[3], dir, -53, 13)
		local leftBack = place(match.away[4], dir, -57, -16)
		rightBack.instruction = "Mark"
		give(match, carrier)
		match.ai:think(match, thinkInterval)
		check("premier défenseur au pressing sur le porteur", pressure.intent.X * dir > 0.1)
		check(
			"deuxième défenseur sur la ligne de passe",
			screen.intent.X * dir < 0 and screen.intent.Z < -0.30 and not screen.pendingTackle
		)
		local marks = match.ai.memory
		check(
			"deux menaces couvertes par deux défenseurs",
			marks[rightBack].mark == intended and marks[leftBack].mark == secondThreat
		)
		local assigned = {}
		for _, actor in match.away do
			local rival = marks[actor].mark
			if rival then
				check("marquage attribué une seule fois à " .. rival.id, not assigned[rival])
				assigned[rival] = true
			end
		end
	end

	for _, result in results do
		print(result)
	end
	assert(#failures == 0, "AI situation failures:\n" .. table.concat(failures, "\n"))
	return results
end
