local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Opening = require(game:GetService("ReplicatedFirst"):WaitForChild("PleinAxe"):WaitForChild("Opening"))
Opening:boot()
local Launch = require(script.Parent.Launch)
local Camera = require(script.Parent.Camera)
local CrowdMotion = require(script.Parent.CrowdMotion)
local Input = require(script.Parent.Input)
local Interface = require(script.Parent.Interface)
local MatchAudio = require(script.Parent.MatchAudio)
local MatchSceneView = require(script.Parent.MatchSceneView)
local MatchFaces = require(script.Parent.MatchFaces)
local MatchKits = require(script.Parent.MatchKits)
local PitchEffects = require(script.Parent.PitchEffects)
local PlayerIndicators = require(script.Parent.PlayerIndicators)
local ReplayView = require(script.Parent.ReplayView)
local SetPieceHUD = require(script.Parent.SetPieceHUD)

local resources = ReplicatedStorage:WaitForChild("PleinAxe")
local config = require(resources:WaitForChild("Config"))
local Constants = require(resources:WaitForChild("Constants"))
local Preferences = require(resources:WaitForChild("Preferences"))
local net = resources:WaitForChild("Net")
local command = net:WaitForChild("Command")
local motion = require(script.Parent.MotionPlayback).new(net:WaitForChild("Motion"))
local incoming = net:WaitForChild("State")
local profile = net:WaitForChild("Profile")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

-- MenuIdle, AthletePose and the match skeleton have been required by the view modules.
-- Motion is procedural. There are no remote Animation tracks to fetch.
Opening:mark("motion")
local StadiumScenery = require(script.Parent.StadiumScenery)
local Venues = require(resources.Venues)
local defaults = Preferences.defaults()
-- Start with the actual default venue. Building the generic bowl first was
-- throwing away a whole set of stands on the most common first fixture.
StadiumScenery.start(config.Clubs[defaults.team.home].venue)
local settings = defaults.settings
local audio = MatchAudio.new(settings, Constants, function(name, ok)
	Opening:mark(name, ok)
end)
local effects = PitchEffects.new(audio, settings, Constants)
local faces = MatchFaces.new()
local setPiece = SetPieceHUD.new(playerGui, settings)
local indicators = PlayerIndicators.new(playerGui)
local crowd = CrowdMotion.new(settings)

local state = { phase = "Menu" }
settings.uiCue = function(kind, source)
	audio:ui(kind, source)
end
local camera = Camera.new()
camera.liveFrames = motion.worlds
camera.replay.liveFrames = motion.worlds
MatchKits.bind(settings, function()
	return state, camera.replaying
end, motion.worlds, function(dt, cut)
	debug.profilebegin("PleinAxe Faces")
	faces:update(state, camera, dt, cut)
	debug.profileend()
end)
local replayView = ReplayView.new(playerGui, function()
	camera.replay:skip()
end)
local launch
local function send(name, data)
	if launch and not launch:request(name, data, state) then
		return
	end
	motion:command(name, data, state)
	-- Run the training title before the server starts timing the exercise.
	if name == "Start" and data.mode ~= "Match" and not game:GetService("GuiService").ReducedMotionEnabled then
		local requested = launch.begin
		task.delay(0.38, function()
			if launch.pending == name and launch.begin == requested then
				command:FireServer(name, data)
			end
		end)
	else
		command:FireServer(name, data)
	end
	if name == "Start" or name == "CareerPlay" or name == "PlayerPlay" then
		audio:prepareReferee()
	end
end
local skippedGoal
camera.replay.onSkip = function(id)
	if
		state.isHost ~= false
		and state.phase == "Goal"
		and state.replay
		and state.replay.id == id
		and skippedGoal ~= id
	then
		skippedGoal = id
		send("SkipReplay", { id = id })
	end
end
local cinematics = MatchSceneView.new(playerGui, config, send)
local profileLoaded = false
local interface = Interface.new(playerGui, config, send, camera, settings, defaults.team, function(changes)
	if profileLoaded then
		profile:FireServer("Write", Preferences.patch(changes))
	end
end)
debug.profilebegin("PleinAxe State")
interface:updateState(state)
debug.profileend()
local input = Input.new(camera, send, function()
	return state
end, function()
	return settings
end, function()
	interface:togglePause()
end, function(code)
	return ((code ~= Enum.KeyCode.ButtonB or camera.replaying) and camera.replay:skip())
		or cinematics:skip(code == Enum.KeyCode.ButtonB and state.phase == "Playing")
		or interface.decisions:skip()
end, function(control, processed)
	return cinematics:handle(control)
		or ReplayView.handle(control, camera.playback, camera.replay)
		or interface:navigationInput(control, processed)
end)
interface:bindTouch(input)
launch = Launch.new(interface, input, audio)

profile.OnClientEvent:Connect(function(verb, status, snapshot)
	if verb == "Load" and not profileLoaded then
		if snapshot then
			interface:restorePreferences(Preferences.sanitize(snapshot))
			profileLoaded = true
		end
		interface:setProfileStatus(status, profileLoaded)
		launch:loaded(profileLoaded)
	elseif verb == "Status" and profileLoaded then
		interface:setProfileStatus(status, true)
	elseif verb == "PlayerCareerNotice" and type(status) == "string" then
		if launch.pending == "PlayerNew" then
			launch:reveal()
		end
		interface.playerCareer:notify(status)
	end
end)
task.spawn(function()
	while not profileLoaded do
		profile:FireServer("Read")
		task.wait(0.8)
	end
end)

local lastEvent
incoming.OnClientEvent:Connect(function(update)
	if type(update) ~= "table" or type(update.phase) ~= "string" then
		return
	end
	local resetInput = update.phase ~= state.phase
		and (update.phase == "Menu" or update.phase == "Paused" or update.phase == "Fulltime")
	if state.phase == "Menu" and update.phase ~= "Menu" then
		audio:prepareReferee()
	end
	state = update
	motion:state(update)
	if state.phase ~= "Goal" then
		skippedGoal = nil
	end
	local event = state.replay
	-- Do not leave an empty replay window after a disable, missed sample or pause.
	if
		event
		and event.fullScreen
		and event.ready
		and (
			not camera.replayEnabled
			or (
				not camera.replay.render
				and not camera.replay.pending
				and event.availableFor > 0.42
				and event.duration - event.availableFor > 0.25
			)
		)
	then
		camera.replay.onSkip(event.id)
	end
	local venue = Venues.list[state.venue or 2]
	state.venueVolume, state.venueEnergy, state.venueName =
		venue.volume,
		venue.energy,
		if state.groundClub then config.Clubs[state.groundClub].stadium else venue.title
	launch:state(state)
	audio:observe(state)
	cinematics:present(state)
	setPiece:onState(update)
	if resetInput then
		input:clear()
	end
	if update.event ~= nil and update.event ~= lastEvent then
		if update.phase ~= "Menu" then
			audio:match(update.cue)
		end
		lastEvent = update.event
	end
	interface:updateState(state)
	StadiumScenery.select(if state.phase == "Menu" then nil else state.venue, state)
end)

task.spawn(function()
	for _, type in ipairs({ Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health }) do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(type, false)
		end)
	end
	local playerScripts = player:WaitForChild("PlayerScripts")
	local playerModule = playerScripts:WaitForChild("PlayerModule", 12)
	if playerModule then
		pcall(function()
			require(playerModule):GetControls():Disable()
		end)
	end
end)

RunService.Heartbeat:Connect(function()
	camera.replay:prepareNext()
	local pending = camera.replay.pending
	if pending and not pending.event.fullScreen then
		replayView:prepareField(camera.arena, pending.event)
	end
end)

-- Read the final camera and displayed pose after prediction and animation.
RunService:BindToRenderStep("PleinAxeSelection", Enum.RenderPriority.Last.Value + 80, function()
	debug.profilebegin("PleinAxe Selection")
	indicators:update(state, camera)
	debug.profileend()
end)
-- Evaluate occlusion after broadcast, replay, and any cinematic corrections.
RunService:BindToRenderStep("PleinAxeToitures", Enum.RenderPriority.Last.Value + 60, function()
	debug.profilebegin("PleinAxe Roof")
	StadiumScenery.update(workspace.CurrentCamera)
	debug.profileend()
end)
RunService:BindToRenderStep("PleinAxe", Enum.RenderPriority.Camera.Value + 2, function(dt)
	debug.profilebegin("PleinAxe Motion")
	motion:draw(dt)
	debug.profileend()
	camera:update(
		dt,
		state.phase,
		state.selected,
		state.mode,
		state,
		interface.decisions.current,
		interface.decisions.currentPreparation,
		replayView.world
	)
	motion:preview(state, dt, camera.replaying)
	audio:decision(interface.decisions.current, Constants.Match.DecisionWarningTime)
	debug.profilebegin("PleinAxe Audio")
	audio:update(state, camera, dt)
	debug.profileend()
	debug.profilebegin("PleinAxe Public")
	crowd:update(state, dt)
	debug.profileend()
	debug.profilebegin("PleinAxe Pitch")
	effects:update(state, camera, dt)
	debug.profileend()
	input:update(dt)
	setPiece:update(camera:getBall(), input, camera.replaying or interface.decisions.current ~= nil)
	debug.profilebegin("PleinAxe HUD")
	interface:updateFrame(input:power(), dt)
	debug.profileend()
	launch:update(state)
	local view = workspace.CurrentCamera
	if view then
		cinematics:update(view.ViewportSize, settings)
		replayView:update(
			view.ViewportSize,
			camera.arena,
			camera.playback,
			camera.replayAngle,
			settings,
			dt,
			camera.replay.pending
		)
		if camera.playback then
			if camera.replaying then
				camera.replay:draw(view, view.ViewportSize.X / math.max(1, view.ViewportSize.Y))
			else
				camera.replay:draw(replayView.camera, replayView.aspect)
			end
		end
	end
end)

send("Ready")
