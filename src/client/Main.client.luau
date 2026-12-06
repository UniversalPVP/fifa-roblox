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
local net = resources:WaitForChild("Net")
local command = net:WaitForChild("Command")
local incoming = net:WaitForChild("State")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

local settings = {
	view = 1,
	zoom = 2,
	assist = 2,
	layout = "Auto",
	audio = 3,
	quality = 2,
	mouseAim = true,
}

local signals = {
	pass = { "action_jump_land.mp3", 1.7, 0.26 },
	shoot = { "action_jump_land.mp3", 0.95, 0.52 },
	save = { "action_jump_land.mp3", 1.2, 0.36 },
	whistle = { "volume_slider.ogg", 1.72, 0.44 },
	goal = { "volume_slider.ogg", 1.04, 0.69 },
}
local audioFolder = Instance.new("Folder")
audioFolder.Name = "PleinAxeAudio"
audioFolder.Parent = SoundService
local sounds = {}
for name, data in signals do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxasset://sounds/" .. data[1]
	sound.PlaybackSpeed = data[2]
	sound.Parent = audioFolder
	sounds[name] = sound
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
local camera = Camera.new()
local function send(name, data)
	command:FireServer(name, data)
end
local interface = Interface.new(playerGui, config, send, camera, settings)
interface:updateState(state)
local input = Input.new(camera, send, function()
	return state
end, function()
	return settings
end, function()
	interface:togglePause()
end)
interface:bindTouch(input)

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
	camera:update(dt, state.phase, state.selected)
	input:update(dt)
	interface:updateFrame(input:power())
end)

send("Ready")
