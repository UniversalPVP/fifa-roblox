-- Studio client. Enter FreeArena through the Academy page and wait for the player.
local run = game:GetService("RunService")
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local net = game.ReplicatedStorage.PleinAxe.Net
local field = workspace.PleinAxeArena
local ball = field.Ball
local first = net.State.OnClientEvent:Wait()
assert(first.mode == "FreeArena" and first.ownerId == first.selected, "Commencer en arène libre avec le ballon")
local actor = field.Footballers[first.selected]
local anchor = actor:FindFirstChild("Ombre de contact") or actor.PrimaryPart
local function flat(p)
	return Vector3.new(p.X, 0, p.Z)
end
local all = {}
local total, owned, contacts = 0, 0, 0
local connection = net.State.OnClientEvent:Connect(function(state)
	total += 1
	if state.ownerId == first.selected then
		owned += 1
	end
end)
local tap = ball:GetAttributeChangedSignal("ContactSequence"):Connect(function()
	if ball:GetAttribute("ContactKind") == "dribble" then
		contacts += 1
	end
end)
local function key(k, down)
	virtual:SendKey(down, Enum.KeyCode[k], false)
end
local function leg(id, duration, release, press)
	local start = flat(anchor.Position)
	local time = os.clock()
	for _, k in release do
		key(k, false)
	end
	for _, k in press do
		key(k, true)
	end
	local maxGap, elapsed, frames = 0, 0, 0
	local response
	local offset
	repeat
		run.RenderStepped:Wait()
		elapsed = os.clock() - time
		frames += 1
		local now = flat(anchor.Position)
		offset = now - start
		if not response and offset.Magnitude > 0.08 then
			response = math.round(elapsed * 1000)
		end
		maxGap = math.max(maxGap, (flat(ball.Position) - now).Magnitude)
	until elapsed >= duration
	all[id] = {
		x = offset.X,
		z = offset.Z,
		peakGap = maxGap,
		elapsed = elapsed,
		frames = frames,
		firstDisplacementMs = response,
	}
end
leg("run", 0.85, {}, { "S" })
leg("sprint", 1.20, {}, { "LeftShift" })
leg("stop", 0.58, { "S", "LeftShift" }, {})
leg("restart", 1, {}, { "W", "LeftShift" })
leg("cut", 0.86, { "W", "LeftShift" }, { "A" })
leg("reverse", 0.96, { "A" }, { "D" })
leg("rest", 0.58, { "D" }, {})
connection:Disconnect()
tap:Disconnect()
return { stages = all, stats = total, owned = owned, dribbles = contacts }
