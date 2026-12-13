return function(ReplayBuffer, tune)
	local checks = 0
	local function check(condition, message: string)
		assert(condition, message)
		checks += 1
	end

	local recording = ReplayBuffer.new(24, 1, 3, 5)
	local bytes, capacity = recording.bytes, recording.capacity
	check(capacity == 26 and bytes == 8034, "Taille fixe du tampon de test")
	check(recording:oldestTime() == nil and recording:latestTime() == nil, "Tampon vide")

	local first = recording:beginFrame(0)
	local fold = CFrame.fromOrientation(0.031, -0.052, 0.012) + Vector3.new(-0.02, 0.011, 0.019)
	recording:writeHem(first, 3, fold)
	local captured = recording:readHem(first, 3)
	check(
		(captured.Position - fold.Position).Magnitude < 0.0005
			and captured.LookVector:Dot(fold.LookVector) > 0.99999,
		"Ourlet quantifié"
	)
	check(recording:readHem(first, 1) == CFrame.identity, "Ourlets indépendants")
	local pose = CFrame.fromOrientation(0.47, -2.2, 2.84) + Vector3.new(12.125, 3.25, -5.75)
	recording:writeTransform(first, 0, 0, pose)
	recording:writeTransform(first, 3, 5, pose + Vector3.xAxis)
	recording:setRigState(first, 3, 37)
	local ball = recording:readTransform(first, 0, 0)
	local arm = recording:readTransform(first, 3, 5)
	local x, y, z = arm:ToOrientation()
	check(ball.X == 12.125 and ball.Y == 3.25 and ball.Z == -5.75 and arm.X == 13.125, "Balle et membre séparés")
	check(
		math.abs(x - 0.47) < 0.00006 and math.abs(y + 2.2) < 0.00006 and math.abs(z - 2.84) < 0.00006,
		"Orientation quantifiée"
	)
	check(recording:rigState(first, 3) == 37 and recording:rigState(first, 2) == 0, "État de pose par joueur")
	local older, newer, alpha = recording:bracket(0.5)
	check(older == first and newer == first and alpha == 0, "Un seul échantillon reste interpolable")

	for i = 1, capacity + 9 do
		local slot = recording:beginFrame(i / 24)
		recording:writeTransform(slot, 0, 0, CFrame.fromOrientation(0, 0, 0) + Vector3.xAxis * i)
	end
	check(
		recording.count == capacity and recording.bytes == bytes,
		"La mémoire ne croît pas lorsque le tampon tourne"
	)
	check(
		recording:oldestTime() == 10 / 24 and recording:latestTime() == 35 / 24,
		"Les anciens échantillons sont remplacés"
	)
	check(
		recording:rigState(first, 3) == 0,
		"L’état du joueur sortant est effacé quand une case est réutilisée"
	)
	older, newer, alpha = recording:bracket(23.5 / 24)
	check(
		recording:readTransform(older, 0, 0).X == 23
			and recording:readTransform(newer, 0, 0).X == 24
			and math.abs(alpha - 0.5) < 0.0001,
		"Interpolation chronologique après rebouclage"
	)
	local _, _, outsideAlpha = recording:bracket(-1)
	check(outsideAlpha == 0, "La lecture est bornée à l’échantillon le plus ancien")
	_, _, outsideAlpha = recording:bracket(10)
	check(outsideAlpha == 1, "La lecture est bornée à l’échantillon le plus récent")
	recording:reset()
	check(
		recording.count == 0 and not recording:oldestTime() and recording.bytes == bytes,
		"Le tampon est réutilisable"
	)

	local production = ReplayBuffer.new(tune.Rate, tune.HistorySeconds, tune.MaxRigs, tune.MaxPoseParts)
	check(
		production.capacity >= tune.Rate * tune.HistorySeconds and production.bytes < 2 * 1024 * 1024,
		"Budget maximal du tampon de match"
	)
	return checks, production.capacity, production.bytes
end
