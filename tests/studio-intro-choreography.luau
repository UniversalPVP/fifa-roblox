-- Server DataModel. Pure poses and virtual lens projections, no live match writes.
local Constants = require(game.ReplicatedStorage.PleinAxe.Constants)
local Scenes = require(game.ServerScriptService.PleinAxeServer.MatchScenes)
local Camera = require(game.StarterPlayer.StarterPlayerScripts.PleinAxeClient.MatchSceneCamera)
local reduced = game:GetService("GuiService").ReducedMotionEnabled
local tune = Constants.Cinematics
local players, home, models = {}, {}, {}
for lane = -1, 1, 2 do
	for index = 1, 11 do
		local pos = Vector3.new(lane * (104 - index * 8), 0, (index % 3 - 1) * 32)
		if index == 1 then
			pos = Vector3.new(lane * 99, 0, 0)
		elseif lane < 0 and index == 11 then
			pos = Vector3.new(-1.35, 0, 0)
		elseif lane < 0 and index == 10 then
			pos = Vector3.new(-8, 0, 6)
		end
		local actor = {
			id = #players + 1,
			index = index,
			side = if lane < 0 then "H" else "A",
			pos = pos,
			original = pos,
			keeper = index == 1,
			face = Vector3.xAxis * -lane,
		}
		table.insert(players, actor)
		if lane < 0 then
			table.insert(home, actor)
		end
		models[actor.id] = { PrimaryPart = { Position = pos } }
	end
end
local lens = {
	getModel = function(_, id)
		return models[id]
	end,
}
local ref = Vector3.new(-8, 0, -11) -- Officials:targets, first home kick
local checks = { poses = 0, frames = 0, nearest = math.huge, topSpeed = 0, maxError = 0, cuts = 0, clearance = math.huge }
local hz = 60
for id = 1, 4 do
	local flank = if id % 2 == 1 then 6 else -6
	home[10].pos = Vector3.new(-8, 0, flank)
	home[10].original = home[10].pos
	local scene = {
		id = id,
		at = 0,
		duration = tune.IntroTime,
		kind = "Intro",
		restart = { taker = home[11] },
		actorId = home[11].id,
	}
	Scenes.planIntro(scene, home)
	assert(scene.partner == home[10] and scene.variant == id, "Partenaire ou variante incohérent")
	local previous, motion = {}, {}
	local stage, lastKey
	local sequence, shots, fixed = {}, {}, {}
	for step = 0, math.floor(tune.IntroTime * hz) do
		local t = step / hz
		local snapshot = Scenes.snapshot(scene, t)
		if stage ~= snapshot.stage then
			table.insert(sequence, snapshot.stage)
		end
		local jump = stage and stage ~= snapshot.stage and (snapshot.stage == "Lineup" or snapshot.stage == "Kickoff")
		if jump then
			checks.cuts += 1
		end
		for i, actor in players do
			local pos, face, velocity, pose = Scenes.pose(scene, actor, t)
			assert(actor.pos == actor.original and math.abs(face.Magnitude - 1) < 0.0001, "Placement tactique modifié")
			assert(pose and pose.lookWeight >= 0 and pose.lookWeight <= 1, "Regard hors limites")
			if snapshot.stage == "Kickoff" then
				assert(pos == actor.pos and velocity.Magnitude == 0, "Le joueur doit être à son poste")
			elseif snapshot.stage == "Lineup" or snapshot.stage == "Break" then
				checks.clearance = math.min(checks.clearance, (pos - ref).Magnitude)
				assert(pos.Magnitude > 4, "Trajectoire à travers le ballon central")
			end
			if previous[i] and not jump then
				local measured = (pos - previous[i]) * hz
				local errorSpeed = (measured - (motion[i] + velocity) / 2).Magnitude
				checks.maxError = math.max(checks.maxError, errorSpeed)
				assert(errorSpeed < 0.025, "Foulée en désaccord avec la vitesse")
			end
			if pos.Z < -Constants.Field.HalfWidth then
				assert(pos.Z > -108 and math.abs(pos.X) < 5, "Sortie de l’allée du tunnel")
			end
			for j = 1, i - 1 do
				checks.nearest = math.min(checks.nearest, (pos - previous[j]).Magnitude)
			end
			checks.poses += 1
			checks.topSpeed = math.max(checks.topSpeed, velocity.Magnitude)
			models[i].PrimaryPart.Position = pos
			previous[i], motion[i] = pos, velocity
		end
		-- Simulate a delayed visual from the other side of the halfway
		-- line. The first frame must already be on the correct camera side.
		if snapshot.stage == "Kickoff" and jump then
			models[home[10].id].PrimaryPart.Position = Vector3.new(-8, 0, -flank)
		end
		for _, aspect in { 16 / 9, 4 / 3, 9 / 16 } do
			local eye, target, fov, key = Camera.frame(lens, { phase = "Kickoff", scene = snapshot }, aspect)
			if reduced and snapshot.stage ~= "Kickoff" then
				assert(key and fov < 65, "Terrain vide en mode réduit")
				local slot = key .. tostring(aspect)
				local prior = fixed[slot]
				if prior then
					assert((eye - prior.eye).Magnitude == 0 and (target - prior.target).Magnitude == 0 and fov == prior.fov,
						"Mouvement de caméra en mode réduit")
				end
				fixed[slot] = { eye = eye, target = target, fov = fov }
				if snapshot.stage == "Lineup" or snapshot.stage == "Break" then
					assert(eye.Z < tune.LineupZ and target.Z == tune.LineupZ, "Mauvais côté de la ligne")
				else
					assert(eye.Z > models[1].PrimaryPart.Position.Z and target.Z <= -Constants.Field.HalfWidth,
						"Les capitaines ont dépassé la caméra")
				end
				shots[key] = true
				checks.frames += 1
			elseif not reduced and t < tune.IntroTime - tune.IntroTVLead then
				assert(key and (target - eye).Magnitude > 3 and fov >= 25 and fov < 65, "Caméra invalide")
				if jump then
					assert(key ~= lastKey, "L’ellipse doit aussi couper la caméra")
				end
				if snapshot.stage == "Tunnel" then
					assert(eye.Y < 7 and math.abs(eye.X) < 6 and target.Z < eye.Z, "Caméra hors du tunnel")
				elseif snapshot.stage == "Lineup" then
					assert(eye.Z > ref.Z + 1 and eye.Z < target.Z, "Arbitre devant la composition")
				elseif snapshot.stage == "Kickoff" then
					assert(snapshot.partnerZ == flank and eye.Z * flank < 0, "Contrechamp intempestif à l’engagement")
				end
				if aspect == 16 / 9 then
					shots[key] = true
				end
				checks.frames += 1
			else
				assert(not key, "La vue TV doit revenir avant la reprise")
			end
			if aspect == 9 / 16 then
				lastKey = key
			end
		end
		stage = snapshot.stage
	end
	assert(table.concat(sequence, "/") == "Stadium/Tunnel/Walkout/Lineup/Break/Kickoff", "Montage incomplet")
	local count = 0
	for _ in shots do
		count += 1
	end
	assert(count == (if reduced then 3 else 7), "Nombre de plans incorrect")
end
assert(checks.clearance > 4, "Obstacle sur la sortie des joueurs vers leurs postes")
assert(checks.cuts == 8 and checks.nearest > 2 and checks.topSpeed < 16, "Ellipse, espacement ou vitesse incorrects")
return checks
