local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local MatchAudio = {}
MatchAudio.__index = MatchAudio

local levelGain = { 0, 0.48, 1 }
local interfaceCue = "rbxasset://sounds/volume_slider.ogg"
local stadiumBed = "rbxassetid://1847279317"
local stadiumMusic = "rbxassetid://9042040977"
local uiSpecs = {
	hover = { speed = 1.24, volume = 0.057, low = -7, mid = -1, high = -10, passive = true },
	focus = { speed = 1.24, volume = 0.057, low = -7, mid = -1, high = -10, passive = true },
	confirm = { speed = 1.06, volume = 0.112, low = -2, mid = 2, high = -6, passive = false },
	back = { speed = 0.77, volume = 0.095, low = 1, mid = -3, high = -14, passive = false },
}
local cueSpecs = {
	pass = { "rbxassetid://9119322076", 1.14, 0.29 },
	shoot = { "rbxassetid://9119327493", 1.04, 0.52 },
	save = { "rbxassetid://9119322076", 0.86, 0.34 },
	whistle = { "rbxassetid://9117260246", 1.08, 0.37 },
	goal = { "rbxassetid://242796405", 1, 0.48 },
	bounce = { "rbxassetid://9119322076", 1.36, 0.04 },
	post = { "rbxassetid://9119322076", 1.62, 0.12 },
	deflection = { "rbxassetid://9119322076", 0.93, 0.10 },
	net = { "rbxassetid://9119322076", 0.73, 0.055 },
	dribble = { "rbxassetid://9119322076", 1.41, 0.075 },
	receive = { "rbxassetid://9119322076", 1.07, 0.13 },
	tackle = { "rbxassetid://9119322076", 0.98, 0.20 },
}
local worldCues = { save = true, whistle = true, goal = true }
local physicalContact = { bounce = true, post = true, deflection = true, net = true }
local playerContact = { dribble = true, receive = true, pass = true, shoot = true, tackle = true }

local function sound(parent, group, name, id, speed, volume): Sound
	local track = Instance.new("Sound")
	track.Name, track.SoundId, track.PlaybackSpeed, track.Volume = name, id, speed, volume
	track.SoundGroup = group
	track.Parent = parent
	return track
end

local function makeGroup(name): SoundGroup
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Parent = SoundService
	return group
end

local function equalize(track: Sound, low: number, mid: number, high: number)
	local filter = Instance.new("EqualizerSoundEffect")
	filter.LowGain, filter.MidGain, filter.HighGain = low, mid, high
	filter.Parent = track
end

local function gain(value, default): number
	return levelGain[value or default] or levelGain[default]
end

local function mix(track: Sound, target: number, dt: number, speed: number)
	if target > 0 and not track.Playing then
		track:Play()
	end
	track.Volume += (target - track.Volume) * (1 - math.exp(-dt * speed))
	if target == 0 and track.Volume < 0.002 then
		track.Volume = 0
		if track.Playing then
			track:Stop()
		end
	end
end

local function play(track: Sound)
	track.TimePosition = 0
	track:Play()
end

local function makeRefereeVoice(folder: Folder): AudioTextToSpeech
	local voice = Instance.new("AudioTextToSpeech")
	voice.Name, voice.Text, voice.VoiceId = "RappelArbitre", "Attention.", "401"
	voice.AutoLocalize, voice.Speed = false, 1.18
	voice.Parent = folder
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "SortieArbitre"
	output.Parent = folder
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = voice, output
	wire.Parent = output
	task.spawn(function()
		pcall(function()
			voice:LoadAsync()
		end)
	end)
	return voice
end

function MatchAudio.new(settings)
	local folder = Instance.new("Folder")
	folder.Name = "PleinAxeAudio"
	folder.Parent = SoundService
	local musicGroup = makeGroup("PleinAxeMusique")
	local soundGroup = makeGroup("PleinAxeEffets")
	local ambienceGroup = makeGroup("PleinAxeAmbiance")
	local sounds = {}
	for name, data in cueSpecs do
		sounds[name] =
			sound(folder, if name == "goal" then ambienceGroup else soundGroup, name, data[1], data[2], data[3])
	end
	for name, spec in uiSpecs do
		local voice = sound(folder, soundGroup, name, interfaceCue, spec.speed, spec.volume)
		equalize(voice, spec.low, spec.mid, spec.high)
		sounds[name] = voice
	end
	local crowd = sound(folder, ambienceGroup, "Tribunes", stadiumBed, 1, 0)
	local trainingBed = sound(folder, ambienceGroup, "AmbianceCentre", stadiumBed, 0.91, 0)
	local music = sound(folder, musicGroup, "MusiqueAccueil", stadiumMusic, 1, 0)
	crowd.Looped, trainingBed.Looped, music.Looped = true, true, true
	-- The distant stands stay behind the menu music, even at full ambience volume.
	equalize(trainingBed, -4, -7, -21)
	local steps = {}
	for index = 1, 2 do
		local step =
			sound(folder, soundGroup, "Pas" .. index, "rbxasset://sounds/action_footsteps_plastic.mp3", 1.08, 0)
		step.PlaybackRegionsEnabled = true
		step.PlaybackRegion = NumberRange.new(0, 0.15)
		equalize(step, 1, -3, -13)
		steps[index] = step
	end
	local self = setmetatable({
		settings = settings,
		sounds = sounds,
		crowd = crowd,
		trainingBed = trainingBed,
		music = music,
		steps = steps,
		musicGroup = musicGroup,
		soundGroup = soundGroup,
		ambienceGroup = ambienceGroup,
		lift = 0,
		stepIndex = 2,
		lastPassive = -math.huge,
		lastAction = -math.huge,
		lastWorld = -math.huge,
		lastContact = -math.huge,
		lastBallCollision = -math.huge,
		lastStep = -math.huge,
		refereeVoice = makeRefereeVoice(folder),
	}, MatchAudio)
	self:levels()
	task.spawn(function()
		ContentProvider:PreloadAsync({ sounds.hover, sounds.pass, sounds.shoot, steps[1], trainingBed, music })
	end)
	return self
end

function MatchAudio:decision(decision, warningTime: number)
	local voice = self.refereeVoice
	if not decision or not decision.warning then
		if self.refereeSpeaking then
			voice:Pause()
			self.refereeSpeaking = false
		end
		return
	end
	voice.Volume = 0.22 * gain(self.settings.sound, 3)
	local afterSignal = decision.age - warningTime
	if self.lastWarning ~= decision.id and voice.IsLoaded and afterSignal >= 0 and afterSignal < 0.25 then
		self.lastWarning, self.refereeSpeaking = decision.id, true
		voice.TimePosition = 0
		voice:Play()
	end
end

function MatchAudio:levels()
	local settings = self.settings
	self.musicGroup.Volume = gain(settings.music, 2)
	self.soundGroup.Volume = gain(settings.sound, 3)
	self.ambienceGroup.Volume = gain(settings.ambience, 2)
end

function MatchAudio:ui(name: string?, source)
	local cue = name or "confirm"
	local spec = uiSpecs[cue]
	if not spec or gain(self.settings.sound, 3) == 0 then
		return
	end
	local now = os.clock()
	if spec.passive then
		if
			now - self.lastAction < 0.19
			or now - self.lastPassive < 0.105
			or (source ~= nil and source == self.lastSource and now - self.lastPassive < 0.23)
		then
			return
		end
		self.lastPassive, self.lastSource = now, source
	else
		if cue == self.lastActionCue and now - self.lastAction < 0.08 then
			return
		end
		self.lastAction, self.lastActionCue = now, cue
	end
	if self.uiVoice then
		self.uiVoice:Stop()
	end
	self:levels()
	self.uiVoice = self.sounds[cue]
	play(self.uiVoice)
end

function MatchAudio:match(cue: string?, matchMode: boolean)
	if not cue or not worldCues[cue] then
		return
	end
	self:levels()
	if cue == "goal" then
		if matchMode then
			self.lift = 0.22
			if self.ambienceGroup.Volume > 0 then
				play(self.sounds.goal)
			end
		end
	else
		if cue == "save" and matchMode then
			self.lift = math.max(self.lift, 0.11)
		end
		self.lastWorld = os.clock()
		if self.soundGroup.Volume > 0 then
			play(self.sounds[cue])
		end
	end
end

function MatchAudio:contact(kind: string, weight: number)
	local now = os.clock()
	if gain(self.settings.sound, 3) == 0 then
		return
	end
	if physicalContact[kind] then
		if now - self.lastBallCollision < 0.12 or (kind ~= "post" and now - self.lastWorld < 0.11) then
			return
		end
		self.lastBallCollision = now
	elseif playerContact[kind] then
		if now - self.lastContact < 0.038 then
			return
		end
		self.lastContact, self.lastWorld = now, now
	else
		return
	end
	local cue = self.sounds[kind]
	cue.Volume = cueSpecs[kind][3] * math.clamp(weight, 0, 1)
	play(cue)
end

function MatchAudio:step(weight: number, side: number, impact: number)
	local now = os.clock()
	if now - self.lastStep < 0.085 or gain(self.settings.sound, 3) == 0 then
		return
	end
	self.lastStep = now
	self.stepIndex = 3 - self.stepIndex
	local foot = self.steps[self.stepIndex]
	foot.PlaybackSpeed = 1.03 + impact * 0.14 + side * 0.048
	foot.Volume = (0.046 + impact * 0.06) * weight
	play(foot)
end

function MatchAudio:update(state, camera, dt: number)
	self:levels()
	self.lift *= math.exp(-dt * 1.25)
	local phase = state.phase
	local menu = phase == "Menu"
	local matchMode = state.mode == "Match"
	local target = 0
	local ambience = self.ambienceGroup.Volume > 0
	if ambience and matchMode and not menu then
		local ball = camera:getBall()
		local chance = if ball and phase == "Playing"
			then math.clamp((math.abs(ball.Position.X) - 48) / 57, 0, 1)
			else 0
		target = 0.105 + chance * 0.12 + self.lift
		local score = state.score
		if phase == "Playing" and score and (state.clock or 0) > 4500 then
			local margin = math.abs(score[1] - score[2])
			if margin <= 1 then
				target += 0.035 + chance * 0.04
			end
		elseif phase == "Kickoff" and (state.clock or 0) == 0 then
			target += 0.035
		end
		if phase == "Paused" or phase == "Halftime" or phase == "Fulltime" then
			target *= 0.36
		end
	end
	mix(self.crowd, target, dt, 3.2)
	mix(self.trainingBed, if menu and ambience then 0.065 else 0, dt, if menu then 3.2 else 4.8)
	mix(self.music, if menu and self.musicGroup.Volume > 0 then 0.15 else 0, dt, if menu then 2.6 else 5.2)
	if menu then
		self.lift = 0
	end
end

return MatchAudio
