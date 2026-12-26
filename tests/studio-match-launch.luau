-- Play Solo client. Sample the live viewport with real menu clicks and no recording.
local player = game.Players.LocalPlayer
local menu = player.PlayerGui.PleinAxe.Menu.Ecran
local camera = workspace.CurrentCamera
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local render = game:GetService("RunService").RenderStepped
local function click(button)
	local point = game.GuiService:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize / 2
	virtual:SendMousePosition(point)
	render:Wait()
	virtual:SendMouseButton(point, Enum.UserInputType.MouseButton1, true, 1)
	render:Wait()
	virtual:SendMouseButton(point, Enum.UserInputType.MouseButton1, false, 1)
end
-- Start on Match rapide in a new Play Solo session with an idle menu.
assert(menu.Parent.Visible and menu.Contenu.Match.Visible, "Ouvrir Match rapide avant la mesure")
-- Optional test controls on workspace (client only). Set SkipShot to
-- Stadium/Tunnel/Walkout/Lineup/Break/Kickoff or nil for an uncut take.
local gui = player.PlayerGui.PleinAxeLaunch
local net = game.ReplicatedStorage.PleinAxe.Net
local arena = workspace.PleinAxeArena
local skip = workspace:GetAttribute("SkipShot")
local marks, frames, changes, poses = {}, {}, {}, {}
local ready, stage, started, launched = 0, nil, nil, nil
local state, skipSent, hidden = {}, false, 0
local function clock()
	return math.round((os.clock() - started) * 1000)
end
local function mark(key)
	marks[key] = marks[key] or clock()
end
local function begin()
	started = started or os.clock()
end
local pressed = menu.Contenu.Match.AvantMatch.Jouer.Activated:Connect(begin)
local signal = gui:GetAttributeChangedSignal("Stage"):Connect(function()
	if gui:GetAttribute("Stage") == "Transition" then
		begin()
		mark("transition")
	end
end)
local incoming = net.State.OnClientEvent:Connect(function(nextState)
	if not started or nextState.phase == "Menu" then
		return
	end
	state = nextState
	launched = launched or state.launchId
	mark("confirmed")
	if state.squadStaged then
		mark("staged")
	end
	if state.scene then
		mark(state.scene.stage or state.scene.kind)
		if state.scene.skippable then
			mark("skippable")
		end
	elseif state.restart and state.restart.ready then
		mark("legal")
		if skipSent then
			mark("ack")
		end
	elseif state.phase == "Playing" then
		mark("playing")
	end
end)
local function complete(model)
	if
		not model:GetAttribute("KitReady")
		or not model.PrimaryPart
		or not model:FindFirstChild("Tête")
		or not model:FindFirstChild("Maillot sculpté")
		or not model:FindFirstChild("Short à empiècements")
		or not model:FindFirstChild("Crampon gauche")
		or not model:FindFirstChild("Crampon droit")
		or (model:GetAttribute("SculptPending") or 0) > 0
	then
		return false
	end
	local found = {}
	for _, part in model:GetChildren() do
		local id = part:GetAttribute("PoseIndex")
		if id and part:IsA("BasePart") then
			found[id] = true
		end
	end
	for i = 1, 15 do
		if not found[i] then
			return false
		end
	end
	return (model["Tête"].Position - model.PrimaryPart.Position).Magnitude < 4
end
local function run()
	click(menu.Contenu.Match.AvantMatch.Jouer)
	begin()
	local lastPoll = -1
	repeat
		local dt = render:Wait()
		local now = clock()
		table.insert(frames, math.round(dt * 10000))
		if not menu.Parent.Visible then
			mark("exit")
		end
		if state.launchId and state.launchId ~= launched then
			error("Autre génération de joueurs")
		end
		if launched and not marks.dressed and now > lastPoll then
			lastPoll = now + 30
			local ids, count = {}, 0
			ready = 0
			for _, actor in arena.Footballers:GetChildren() do
				local id = actor:GetAttribute("MotionId")
				if actor:GetAttribute("LaunchId") == launched and id and not ids[id] then
					ids[id] = true
					count += 1
					if not poses[actor] and complete(actor) then
						poses[actor] = true
					end
					if poses[actor] then
						ready += 1
					end
				end
			end
			if count == 22 then
				mark("squad")
			end
			if ready > 0 then
				mark("firstKit")
			end
			if ready == 22 then
				mark("dressed")
			end
		end
		local field = arena:FindFirstChild("Enceinte")
		if field and state.venue and field:GetAttribute("Id") == state.venue then
			mark("venue")
		end
		local cover = gui:GetAttribute("Stage")
		local scene = state.scene
		local current = scene and scene.stage or state.phase or "Menu"
		local key = current .. "/" .. cover
		if key ~= stage then
			stage = key
			table.insert(changes, { now, current, cover, ready, #frames })
		end
		if cover == "Fade" then
			mark("fade")
		end
		if cover == "Hidden" then
			mark("shown")
			if camera.CameraType == Enum.CameraType.Scriptable then
				mark("camera")
			end
			if scene then
				mark("visible_" .. current)
				if
					skip
					and not skipSent
					and scene.skippable
					and current == skip
					and now - marks["visible_" .. current] >= 340
				then
					skipSent = true
					mark("skip")
					virtual:SendKey(true, Enum.KeyCode.Return, false)
					task.defer(function()
						virtual:SendKey(false, Enum.KeyCode.Return, false)
					end)
				end
			elseif marks.legal or marks.playing then
				mark("control")
			end
		elseif scene and scene.kind == "Intro" then
			hidden += dt
		end
	until marks.control or clock() > 55000
end
local ok, failure = pcall(run)
pressed:Disconnect()
signal:Disconnect()
incoming:Disconnect()
local report = {
	marks = marks,
	events = changes,
	frames = frames,
	ready = ready,
	hiddenMs = math.round(hidden * 1000),
	launch = launched,
	venue = state.venue,
	home = state.home,
	away = state.away,
	size = tostring(camera.ViewportSize),
}
local json = game.HttpService:JSONEncode(report)
workspace:SetAttribute("LaunchReport", json)
local summary = game.HttpService:JSONEncode({ marks, changes, ready, report.hiddenMs })
assert(ok, tostring(failure) .. summary)
assert(marks.exit and marks.squad and marks.dressed and marks.camera and marks.control and marks.legal, summary)
assert(hidden == 0 and marks.shown <= marks.legal and marks.dressed <= (marks.Stadium or marks.legal), summary)
assert(not skip or (marks.skip and marks.ack and marks.ack - marks.skip < 1000), summary)
assert(not marks.Stadium or marks.visible_Stadium, summary)
return summary
