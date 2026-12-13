-- Studio Client, from Kickoff after the intro. This is a separate run from the FPS benchmark.
local net = game.ReplicatedStorage.PleinAxe.Net
local ui = game.Players.LocalPlayer.PlayerGui.PleinAxe
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local arena = workspace.PleinAxeArena
local run = game:GetService("RunService")
local phase, epoch, selected, owner
local step = net.State.OnClientEvent:Connect(function(state)
	phase, epoch, selected, owner = state.phase, state.motionEpoch, state.selected, state.ownerId
end)
local function key(k, d)
	virtual:SendKey(true, k, false)
	task.wait(d or 0.1)
	virtual:SendKey(false, k, false)
end
local seen, largest, acked, lastSequence = 0, 0, 0, 0
local at
local ackMs
local frames = net.Motion.OnClientEvent:Connect(function(packet)
	seen += 1
	largest = math.max(largest, buffer.len(packet))
	local sequence = buffer.readu32(packet, 5)
	if buffer.readu32(packet, 1) ~= epoch or sequence <= lastSequence then
		return
	end
	lastSequence = sequence
	acked = math.max(acked, buffer.readu32(packet, 29))
	if at and not ackMs and acked > 0 then
		ackMs = math.round((os.clock() - at) * 1000)
	end
end)
local function count()
	local disabled, enabled, bad = 0, 0, 0
	for _, model in arena.Footballers:GetChildren() do
		for _, part in model:GetChildren() do
			local joint = part:FindFirstChildWhichIsA("Motor6D")
			if not joint then
				continue
			end
			if joint.Enabled then
				enabled += 1
			else
				disabled += 1
			end
			if part.Anchored == joint.Enabled or (part.Position - model.PrimaryPart.Position).Magnitude > 5 then
				bad += 1
			end
		end
	end
	return disabled, enabled, bad
end
local function runTest()
	key(Enum.KeyCode.C)
	task.wait(1.05)
	assert(phase == "Playing" and epoch, "Engagement")
	local first = epoch
	local id = selected
	local model = arena.Footballers:FindFirstChild(id)
	local start = model.PrimaryPart.Position
	local free = owner ~= id
	at = os.clock()
	virtual:SendKey(true, Enum.KeyCode.D, false)
	local firstVisible
	-- Compare the same press duration at 60 FPS and at higher render rates.
	repeat
		run.RenderStepped:Wait()
		if not firstVisible and (model.PrimaryPart.Position - start).Magnitude > 0.08 then
			firstVisible = math.round((os.clock() - at) * 1000)
		end
	until os.clock() - at >= 0.64
	virtual:SendKey(false, Enum.KeyCode.D, false)
	task.wait(0.38)
	local before, _, bad = count()
	assert(
		before == 286 and bad == 0,
		string.format("Pilotage de %d/286 articulations, %d invalides en phase %s", before, bad, tostring(phase))
	)
	assert(ackMs and seen > 0 and largest <= 1000, "Confirmation de mouvement")
	key(Enum.KeyCode.P)
	task.wait(0.83)
	local paused, enabled, badPause = count()
	assert(ui.Interruption.Visible and phase == "Paused" and epoch == nil, "Arrêt du flux en pause")
	assert(paused == 0 and enabled == 286 and badPause == 0, "Restitution des articulations")
	local n = seen
	task.wait(0.4)
	assert(seen == n, "Trafic inutile à l’arrêt")
	local button = ui.Interruption:FindFirstChild("Continuer", true)
	local p = game.GuiService:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize * 0.5
	virtual:SendMousePosition(p)
	task.wait(0.08)
	virtual:SendMouseButton(p, Enum.UserInputType.MouseButton1, true, 1)
	task.wait(0.08)
	virtual:SendMouseButton(p, Enum.UserInputType.MouseButton1, false, 1)
	task.wait(1)
	local resumed, _, badResume = count()
	assert(
		ui.Match.Visible and phase == "Playing" and epoch ~= first and epoch ~= nil,
		"Nouvelle période de diffusion"
	)
	assert(resumed == 286 and badResume == 0 and seen > n, "Restauration des articulations")
	return {
		live = before,
		paused = enabled,
		resumed = resumed,
		pausePackets = 0,
		packets = seen,
		bytes = largest,
		ackMs = ackMs,
		firstDisplacementMs = firstVisible,
		offBall = free,
	}
end
local ok, result = pcall(runTest)
step:Disconnect()
frames:Disconnect()
assert(ok, tostring(result))
return result
