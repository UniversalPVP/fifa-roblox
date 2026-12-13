-- Studio Client, from a quick match at kickoff, after dismissing the introduction.
-- Apply the network preset separately and allow ping and replication to settle first.
local stats = game:GetService("Stats")
local run = game:GetService("RunService")
local net = game.ReplicatedStorage.PleinAxe.Net
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local arena = workspace.PleinAxeArena
local ball = arena.Ball
local perf = stats.PerformanceStats
local function press(k, down)
	virtual:SendKey(down, Enum.KeyCode[k], false)
end
local function summarize(t)
	if #t == 0 then
		return { count = 0 }
	end
	table.sort(t)
	local sum = 0
	for _, v in t do
		sum += v
	end
	local function r(x)
		return math.round(x * 1000) / 1000
	end
	return { count = #t, avg = r(sum / #t), min = r(t[1]), p95 = r(t[math.ceil(#t * 0.95)]), max = r(t[#t]) }
end
local phase, selected
local ages, gaps, frames, ping, rx, tx, cpu, gpu, physics = {}, {}, {}, {}, {}, {}, {}, {}, {}
local steps, batches, drops, missing, byPhase = 0, 0, 0, 0, {}
local seq
local function mark(i)
	if seq and i > seq + 1 then
		missing += i - seq - 1
	end
	if seq and i <= seq then
		drops += 1
	end
	seq = math.max(seq or 0, i)
end
local packets = net:FindFirstChild("Motion")
local wire = if packets
	then packets.OnClientEvent:Connect(function(data)
		if typeof(data) == "buffer" then
			batches += 1
			if buffer.readu8(data, 0) == 0 then
				mark(buffer.readu32(data, 5))
			end
		end
	end)
	else nil
local conn = net.State.OnClientEvent:Connect(function(state)
	phase, selected = state.phase, state.selected
	if state.sentAt then
		table.insert(ages, (workspace:GetServerTimeNow() - state.sentAt) * 1000)
	end
end)
press("E", true)
task.wait(0.085)
press("E", false)
task.wait(0.68)
local before = stats:GetTotalMemoryUsageMb()
local last = ball.Position
local stand = 0
local live = 0
local elapsed = 0
local nextStat = 0
local stable = 0
local actor
local previous
local held = false
local lastPulse = 0
local frozen = 0
local movingFrames = 0
repeat
	local dt = run.RenderStepped:Wait()
	elapsed += dt
	local pulse = math.floor(elapsed / 0.85)
	if pulse ~= lastPulse then
		if held then
			press(held, false)
		end
		held = if pulse % 2 == 1 then "D" else "A"
		press(held, true)
		lastPulse = pulse
	end
	table.insert(frames, dt * 1000)
	if elapsed >= nextStat then
		nextStat = elapsed + 0.12
		table.insert(ping, perf.Ping:GetValue())
		table.insert(rx, perf.NetworkReceived:GetValue())
		table.insert(tx, perf.NetworkSent:GetValue())
		table.insert(cpu, stats.RenderCPUFrameTime * 1000)
		table.insert(gpu, stats.RenderGPUFrameTime * 1000)
		table.insert(physics, stats.PhysicsStepTime * 1000)
	end
	byPhase[phase or "?"] = (byPhase[phase or "?"] or 0) + 1
	local pos = ball.Position
	if phase == "Playing" then
		live += dt
		steps += 1
		stand += dt
		local delta = (pos - last).Magnitude
		if delta > 0.001 then
			if delta < 4 and stand < 0.24 then
				table.insert(gaps, stand * 1000)
			end
			stand = 0
			movingFrames += 1
		end
		local root = selected and arena.Footballers:FindFirstChild(selected)
		root = root and root.PrimaryPart
		if root and root == actor then
			stable += 1
			if (previous - root.Position).Magnitude < 0.0001 then
				frozen += 1
			end
		end
		actor, previous = root, root and root.Position
	else
		stand = 0
		actor = nil
	end
	last = pos
until elapsed >= 7
if held then
	press(held, false)
end
conn:Disconnect()
if wire then
	wire:Disconnect()
end
return {
	elapsed = elapsed,
	view = tostring(workspace.CurrentCamera.ViewportSize),
	live = live,
	byPhase = byPhase,
	fps = #frames / elapsed,
	frameMs = summarize(frames),
	pingMs = summarize(ping),
	recvKBs = summarize(rx),
	sendKBs = summarize(tx),
	stateAgeMs = summarize(ages),
	ballGapMs = summarize(gaps),
	selectedSame = stable,
	selectedStill = frozen,
	playingFrames = steps,
	ballChanged = movingFrames,
	cpu = summarize(cpu),
	gpu = summarize(gpu),
	physics = summarize(physics),
	memory = before,
	receivedPackets = batches,
	skippedFrames = missing,
	oldFrames = drops,
}
