local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")

local Camera = require(script.Parent.Camera)
local Input = require(script.Parent.Input)
local Interface = require(script.Parent.Interface)

local resources = ReplicatedStorage:WaitForChild("PleinAxe")
local config = require(resources:WaitForChild("Config"))
local Preferences = require(resources:WaitForChild("Preferences"))
local net = resources:WaitForChild("Net")
local command = net:WaitForChild("Command")
local incoming = net:WaitForChild("State")
local profile = net:WaitForChild("Profile")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

local defaults = Preferences.defaults()
local settings = defaults.settings

local signals = {
	pass = { "rbxassetid://9119322076", 1.14, 0.29 },
	shoot = { "rbxassetid://9119327493", 1.04, 0.52 },
	save = { "rbxassetid://9119322076", 0.86, 0.34 },
	whistle = { "rbxassetid://9117260246", 1.08, 0.37 },
	goal = { "rbxassetid://242796405", 1, 0.56 },
	ui = { "rbxasset://sounds/volume_slider.ogg", 1.25, 0.13 },
}
local audioFolder = Instance.new("Folder")
audioFolder.Name = "PleinAxeAudio"
audioFolder.Parent = SoundService
local sounds = {}
for name, data in signals do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = data[1]
	sound.PlaybackSpeed = data[2]
	sound.Parent = audioFolder
	sounds[name] = sound
end

local crowd = Instance.new("Sound")
crowd.Name = "Tribunes"
crowd.SoundId = "rbxassetid://1847279317"
crowd.Looped, crowd.Volume = true, 0
crowd.Parent = audioFolder

local crowdLift = 0
local function mixCrowd(state, camera, dt)
	local gain = ({ 0, 0.42, 0.75 })[settings.audio] or 0.75
	crowdLift *= math.exp(-dt * 1.15)
	local target = 0
	if gain > 0 and state.mode == "Match" and state.phase ~= "Menu" then
		if not crowd.IsPlaying then
			crowd:Play()
		end
		local ball = camera:getBall()
		local chance = if ball and state.phase == "Playing"
			then math.clamp((math.abs(ball.Position.X) - 48) / 57, 0, 1)
			else 0
		target = (0.105 + chance * 0.12 + crowdLift) * gain
		if state.phase == "Paused" or state.phase == "Halftime" then
			target *= 0.36
		end
	end
	crowd.Volume += (target - crowd.Volume) * (1 - math.exp(-dt * 3.2))
	if target == 0 and crowd.Volume < 0.003 and crowd.IsPlaying then
		crowd:Stop()
	end
end

local function playCue(name)
	local sound = sounds[name]
	local gain = ({ 0, 0.42, 0.75 })[settings.audio] or 0.75
	if gain > 0 and sound then
		sound.Volume = signals[name][3] * gain
		sound.TimePosition = 0
		SoundService:PlayLocalSound(sound)
	end
end

local state = { phase = "Menu" }
settings.uiCue = function()
	playCue("ui")
end
local camera = Camera.new()
local function send(name, data)
	command:FireServer(name, data)
end
local profileLoaded = false
local interface = Interface.new(playerGui, config, send, camera, settings, defaults.team, function(changes)
	if profileLoaded then
		profile:FireServer("Write", Preferences.patch(changes))
	end
end)
interface:updateState(state)
local input = Input.new(camera, send, function()
	return state
end, function()
	return settings
end, function()
	interface:togglePause()
end)
interface:bindTouch(input)

profile.OnClientEvent:Connect(function(verb, status, snapshot)
	if verb == "Load" and not profileLoaded then
		if snapshot then
			interface:restorePreferences(Preferences.sanitize(snapshot))
			profileLoaded = true
		end
		interface:setProfileStatus(status, profileLoaded)
	elseif verb == "Status" and profileLoaded then
		interface:setProfileStatus(status, true)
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
	state = update
	if resetInput then
		input:clear()
	end
	if update.event ~= nil and update.event ~= lastEvent then
		if update.phase ~= "Menu" then
			playCue(update.cue)
			if update.cue == "goal" then
				crowdLift = 0.22
			elseif update.cue == "save" then
				crowdLift = math.max(crowdLift, 0.10)
			end
		end
		lastEvent = update.event
	end
	interface:updateState(state)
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

RunService:BindToRenderStep("PleinAxe", Enum.RenderPriority.Camera.Value + 2, function(dt)
	camera:update(dt, state.phase, state.selected, state.mode, state)
	mixCrowd(state, camera, dt)
	input:update(dt)
	interface:updateFrame(input:power(), dt)
end)

send("Ready")
