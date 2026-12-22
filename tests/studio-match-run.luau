-- Client in Studio, from Match rapide > Configurer, before launching the match.
-- Exercises the actual inputs. No command remote, clock edit, position edit or goal trigger.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsClient(), "Client Play Solo")
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local net = game.ReplicatedStorage.PleinAxe.Net
local marker = Instance.new("Folder")
assert(not workspace:FindFirstChild("MatchQA289"), "Observation déjà en cours")
marker.Name = "MatchQA289"
marker.Parent = workspace
local held = {}
local function key(name, wanted)
	if (held[name] ~= nil) ~= wanted then
		virtual:SendKey(wanted, Enum.KeyCode[name], false)
		held[name] = if wanted then true else nil
	end
end
local function release()
	for name in held do
		key(name, false)
	end
end
local started, last, state
local driveAt, lastAction, charge, releaseAt = 0, -2, nil, 0
local data = { phases = {}, strikes = {}, inputs = {}, contacts = {}, min = 100, max = 0, active = 0, frames = 0 }
data.spikes = {}
local phaseAt
local samples = {}
local connections = {}
local ball
local function elapsed()
	return math.round((os.clock() - started) * 100) / 100
end
local function record()
	local kind = ball:GetAttribute("ContactKind") or "other"
	data.contacts[kind] = (data.contacts[kind] or 0) + 1
	if kind == "shoot" then
		local item = {
			at = elapsed(),
			id = ball:GetAttribute("ContactActor"),
			speed = ball:GetAttribute("ContactSpeed"),
			clock = state.clock,
		}
		table.insert(data.strikes, item)
		marker:SetAttribute("Shots", #data.strikes)
	end
end
local function finish(reason)
	for _, conn in connections do
		conn:Disconnect()
	end
	release()
	data.endReason = reason
	data.duration = if started then elapsed() else 0
	data.score = state and state.score
	data.stats = state and state.stats
	table.sort(samples)
	local n = #samples
	if n > 0 then
		data.client = {
			n = n,
			median = samples[math.ceil(0.5 * n)],
			p95 = samples[math.ceil(0.95 * n)],
			p99 = samples[math.ceil(0.99 * n)],
			peak = samples[n],
		}
	end
	marker:SetAttribute("Result", game.HttpService:JSONEncode(data))
end
connections[1] = net.State.OnClientEvent:Connect(function(s)
	if not started and s.phase == "Menu" then
		return
	end
	local arena = workspace:FindFirstChild("PleinAxeArena")
	if not arena or not arena:FindFirstChild("Ball") then
		return
	end
	if not started then
		started = os.clock()
		ball = arena.Ball
		table.insert(connections, ball:GetAttributeChangedSignal("ContactSequence"):Connect(record))
	end
	state = s
	if s.phase ~= last then
		table.insert(
			data.phases,
			{ at = elapsed(), phase = s.phase, half = s.half, clock = s.clock, score = s.score }
		)
		phaseAt = os.clock()
		last = s.phase
		marker:SetAttribute("Phase", last)
	end
	marker:SetAttribute("Clock", s.clock)
	marker:SetAttribute("Seconds", elapsed())
	marker:SetAttribute("Owner", s.ownerId or "-")
	marker:SetAttribute("Selected", s.selected or "-")
	marker:SetAttribute("Possession", s.possession or "-")
	marker:SetAttribute("Score", table.concat(s.score, "-"))
	if s.phase == "Playing" then
		local n = #arena.Footballers:GetChildren()
		data.min = math.min(data.min, n)
		data.max = math.max(data.max, n)
		data.active += 1
	end
	if s.phase == "Fulltime" or s.phase == "Menu" then
		finish(s.phase)
	end
end)
local function press(k, t, now)
	charge = k
	lastAction = now
	releaseAt = now + t
	key(k, true)
	data.inputs[k] = (data.inputs[k] or 0) + 1
end
connections[2] = run.RenderStepped:Connect(function(dt)
	if not state then
		return
	end
	data.frames += 1
	if state.phase == "Playing" and not marker:GetAttribute("Recording") and not marker:GetAttribute("Probe") then
		table.insert(samples, dt * 1000)
		if dt > 0.04 and #data.spikes < 100 then
			local ui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("PleinAxeReplayUI")
			local screen = ui and ui:FindFirstChild("PleinEcran")
			table.insert(
				data.spikes,
				{
					at = elapsed(),
					clock = state.clock,
					dtMs = dt * 1000,
					phaseAge = os.clock() - phaseAt,
					prior = data.phases[#data.phases - 1] and data.phases[#data.phases - 1].phase,
					replay = screen and screen.Visible,
				}
			)
		end
	end
	local now = os.clock()
	if now - started > 510 then
		finish("Timeout")
		return
	end
	if now < driveAt then
		return
	end
	driveAt = now + 0.045
	if charge and now >= releaseAt then
		key(charge, false)
		charge = nil
	end
	if state.phase ~= "Playing" then
		key("LeftShift", false)
		key("D", false)
		key("A", false)
		key("W", false)
		key("S", false)
		local r = state.restart
		if not charge and r and r.side == "H" and r.ready and now - lastAction > 1 then
			if r.kind == "Penalty" or r.kind == "FreeKick" then
				press("X", 0.37, now)
			else
				press("C", 0.12, now)
			end
		end
		return
	end
	local model = workspace.PleinAxeArena.Footballers:FindFirstChild(state.selected or "")
	if not model or not model.PrimaryPart then
		return
	end
	local p = model.PrimaryPart.Position
	local dir = if state.half == 1 then 1 else -1
	local own = state.ownerId == state.selected
	local delta = if own then Vector3.new(105 * dir, 0, 0) - p else ball.Position - p
	local screen = workspace.CurrentCamera.CFrame:VectorToObjectSpace(delta)
	key("D", screen.X > 1.3)
	key("A", screen.X < -1.3)
	key("W", screen.Z < -2.5)
	key("S", screen.Z > 2.5)
	key("LeftShift", delta.Magnitude > 7)
	if not charge and now - lastAction > 0.95 then
		if own and p.X * dir > 56 then
			press("X", 0.37, now)
		elseif own and p.X * dir < -4 then
			press("E", 0.29, now)
		elseif state.possession == "A" and delta.Magnitude < 3 then
			press("X", 0.08, now)
		end
	end
end)
return "Observation prête"
