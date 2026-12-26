local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local MatchAudio = {}
MatchAudio.__index = MatchAudio

local levelGain = { 0, 0.48, 1 }
local interfaceCue = "rbxasset://sounds/volume_slider.ogg"
local stadiumBed = "rbxassetid://1847279317"
local stadiumMusic = "rbxassetid://9042040977"
local uiSpecs = {
	hover = { speed = 1.48, volume = 0.052, low = -10, mid = -3, high = -13, passive = true },
	focus = { speed = 1.28, volume = 0.065, low = -8, mid = 0, high = -12, passive = true },
	confirm = { speed = 1.06, volume = 0.125, low = 2, mid = 1, high = -8, passive = false },
	back = { speed = 0.75, volume = 0.095, low = 1, mid = -4, high = -16, passive = false },
}
local cueSpecs = {
	pass = { "rbxassetid://9119322076", 1.14, 0.29 },
	shoot = { "rbxassetid://9119327493", 1.04, 0.52 },
	save = { "rbxassetid://9119335569", 1.08, 0.34 },
	whistle = { "rbxassetid://9117260246", 1.08, 0.37 },
	goal = { "rbxassetid://242796405", 1, 0.48 },
	bounce = { "rbxassetid://9119319842", 1.08, 0.18 },
	post = { "rbxassetid://9116763770", 1.16, 0.47 },
	deflection = { "rbxassetid://9119322076", 0.93, 0.13 },
	net = { "rbxassetid://9119352030", 1.14, 0.46 },
	dribble = { "rbxassetid://9119322076", 1.41, 0.075 },
	receive = { "rbxassetid://9119322076", 1.07, 0.13 },
	tackle = { "rbxassetid://9119331890", 1, 0.24 },
}
local worldCues = { save = true, whistle = true }
local physicalContact = { bounce = true, post = true, deflection = true, net = true }
local playerContact = { dribble = true, receive = true, pass = true, shoot = true, tackle = true }
local matchSetPieces = { Corner = true, FreeKick = true, Penalty = true }
local footstepIds = { "rbxassetid://7003103812", "rbxassetid://7003103879" }
local crowdReaction = {
	Goal = { priority = 3, lift = 0.17, volume = 0.60, sound = "goal" },
	Save = { priority = 1, lift = 0.07, volume = 0.35, sound = "applause" },
	Chance = { priority = 2, lift = 0.10, volume = 0.72, sound = "gasp" },
	Post = { priority = 2, lift = 0.13, volume = 0.83, sound = "gasp" },
	Arrival = { priority = 1, lift = 0.05, volume = 0.51, sound = "applause" },
}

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
	if target == 0 and not track.Playing and track.Volume == 0 then
		return
	end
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
	track:Play()
	track.TimePosition = if track.PlaybackRegionsEnabled then track.PlaybackRegion.Min else 0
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

function MatchAudio.new(settings, constants, milestone)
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
	sounds.applause = sound(folder, ambienceGroup, "Applaudissements", "rbxassetid://9114682955", 1.08, 0)
	sounds.gasp = sound(folder, ambienceGroup, "Occasion", "rbxassetid://9114010280", 1, 0)
	sounds.applause.PlaybackRegionsEnabled, sounds.applause.PlaybackRegion = true, NumberRange.new(0.10, 3.2)
	sounds.gasp.PlaybackRegionsEnabled, sounds.gasp.PlaybackRegion = true, NumberRange.new(0.06, 3.2)
	local crowd = sound(folder, ambienceGroup, "Tribunes", stadiumBed, 1, 0)
	local chant = sound(folder, ambienceGroup, "Chants", "rbxassetid://1839963987", 1, 0)
	local trainingBed = sound(folder, ambienceGroup, "AmbianceCentre", stadiumBed, 0.91, 0)
	local music = sound(folder, musicGroup, "MusiqueAccueil", stadiumMusic, 1, 0)
	crowd.Looped, trainingBed.Looped, music.Looped = true, true, true
	-- The distant stands stay behind the menu music, even at full ambience volume.
	equalize(trainingBed, -4, -7, -21)
	equalize(crowd, 0, -2, -8)
	equalize(chant, -4, 0, -10)
	equalize(sounds.net, 2, 1, -2)
	local steps = {}
	for index = 1, 2 do
		local step = sound(folder, soundGroup, "Pas" .. index, footstepIds[index], 1.08, 0)
		step.PlaybackRegionsEnabled, step.PlaybackRegion = true, NumberRange.new(0, 0.43)
		equalize(step, 4, 5, -4)
		steps[index] = step
	end
	local self = setmetatable({
		settings = settings,
		field = constants.Field,
		halfSeconds = constants.Match.HalfSeconds,
		random = Random.new(),
		sounds = sounds,
		crowd = crowd,
		chant = chant,
		trainingBed = trainingBed,
		music = music,
		steps = steps,
		musicGroup = musicGroup,
		soundGroup = soundGroup,
		ambienceGroup = ambienceGroup,
		lift = 0,
		nextChant = math.huge,
		chantUntil = 0,
		priorityUntil = -math.huge,
		reactionPriority = 0,
		lastPassive = -math.huge,
		lastAction = -math.huge,
		lastWorld = -math.huge,
		lastContact = -math.huge,
		lastBallCollision = -math.huge,
		lastImpact = {},
		lastStep = -math.huge,
		folder = folder,
	}, MatchAudio)
	self:levels()
	-- Only these three distinct sounds are used on arrival. Resolve each
	-- once so one unavailable optional sound cannot hold up the whole mix.
	for name, track in { ui = sounds.hover, ambient = trainingBed, music = music } do
		task.spawn(function()
			local ok = pcall(function()
				ContentProvider:PreloadAsync({ track })
			end)
			if milestone then
				milestone(name, ok and track.IsLoaded)
			end
		end)
	end
	return self
end

function MatchAudio:preparePitch()
	if self.preparedPitch then
		return
	end
	self.preparedPitch = true
	task.defer(function()
		local tracks = {}
		local seen = { [interfaceCue] = true, [stadiumBed] = true, [stadiumMusic] = true }
		for _, track in self.folder:GetChildren() do
			if track:IsA("Sound") and not seen[track.SoundId] then
				seen[track.SoundId] = true
				if not track.IsLoaded then
					table.insert(tracks, track)
				end
			end
		end
		if #tracks > 0 then
			pcall(function()
				ContentProvider:PreloadAsync(tracks)
			end)
		end
	end)
end

-- Voice synthesis belongs to match preparation, not the first menu frame.
-- Reuse the same graph on later matches and for clients joining in progress.
function MatchAudio:prepareReferee()
	if not self.refereeVoice then
		self.refereeVoice = makeRefereeVoice(self.folder)
	end
end

function MatchAudio:decision(decision, warningTime: number)
	local voice = self.refereeVoice
	if not voice then
		return
	end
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
	if
		self.musicLevel ~= settings.music
		or self.soundLevel ~= settings.sound
		or self.ambienceLevel ~= settings.ambience
	then
		self.musicLevel, self.soundLevel, self.ambienceLevel = settings.music, settings.sound, settings.ambience
		self.musicGroup.Volume = gain(settings.music, 2)
		self.soundGroup.Volume = gain(settings.sound, 3)
		self.ambienceGroup.Volume = gain(settings.ambience, 2)
	end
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
		if cue == self.lastActionCue and now - self.lastAction < 0.12 then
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

function MatchAudio:match(cue: string?)
	if not cue or not worldCues[cue] then
		return
	end
	self:levels()
	self.lastWorld = os.clock()
	if self.soundGroup.Volume > 0 then
		play(self.sounds[cue])
	end
end

function MatchAudio:react(kind: string, side: string?, hold: number?)
	local spec = crowdReaction[kind]
	local now = os.clock()
	if now < self.priorityUntil and spec.priority <= self.reactionPriority then
		return
	end
	self.priorityUntil = now + (hold or (if kind == "Goal" then 3.2 else 1.55))
	self.reactionPriority = spec.priority
	local awayGoal = kind == "Goal" and side == "A"
	self.lift = math.max(self.lift, spec.lift * (if awayGoal then 0.65 else 1))
	self.chantUntil = 0
	self.nextChant = math.max(self.nextChant, now + 7)
	if gain(self.settings.ambience, 2) == 0 then
		return
	end
	if self.reaction then
		self.reaction:Stop()
	end
	local track = self.sounds[spec.sound]
	track.PlaybackSpeed = if awayGoal then 0.91 else self.random:NextNumber(0.97, 1.06)
	track.Volume = spec.volume * (self.venueVolume or 1) * (if awayGoal then 0.64 else 1)
	self.reaction = track
	play(track)
end

function MatchAudio:observe(state)
	self.venueVolume = state.venueVolume or 1
	local previous = self.phase
	self.phase = state.phase
	if state.mode ~= "Match" or state.phase == "Menu" or self.launch ~= state.launchId then
		self.launch = state.launchId
		self.inMatch = false
		self.arriving = state.mode == "Match" and state.phase ~= "Menu"
		self.lastReplay, self.lastMiss, self.lastGoal = nil, nil, nil
		self.lastShootoutEvent = nil
		self.lift, self.chantUntil = 0, 0
		self.priorityUntil = -math.huge
		if self.reaction then
			self.reaction:Stop()
			self.reaction = nil
		end
		if not self.arriving then
			return
		end
	end
	if state.phase == "Preparing" then
		self.arriving = true
		return
	end
	if not self.inMatch then
		self.inMatch = true
		self.nextChant = os.clock() + 8
	end
	if state.phase == "Paused" then
		self.chantUntil = 0
		if self.reaction then
			self.reaction:Stop()
		end
		return
	end
	local replay = state.replay
	local miss = state.missReaction
	local newReplay = replay and self.lastReplay ~= replay.id
	local newMiss = miss and self.lastMiss ~= miss.id
	if replay then
		self.lastReplay = replay.id
	end
	if miss then
		self.lastMiss = miss.id
	end
	local goalCount = if state.score then state.score[1] + state.score[2] else state.event
	if state.phase == "Goal" and goalCount ~= self.lastGoal then
		self.lastGoal = goalCount
		local score = state.goalCelebration or replay or state.scene
		self:react("Goal", score and score.side)
	elseif
		state.phase == "Shootout"
		and state.shootout
		and state.shootout.stage == "Result"
		and state.event ~= self.lastShootoutEvent
	then
		self.lastShootoutEvent = state.event
		if state.cue == "goal" or state.cue == "save" then
			-- The next attempt can be resolved before a regular goal's celebration ends.
			self:react(if state.cue == "goal" then "Goal" else "Save", state.shootout.side, 1.25)
		end
	elseif newReplay and replay.kind ~= "Goal" and crowdReaction[replay.kind] then
		self:react(replay.kind, replay.side)
	elseif newMiss then
		self:react(if miss.cause == "Post" then "Post" elseif miss.cause == "Saved" then "Save" else "Chance")
	elseif state.phase == "Kickoff" and (self.arriving or previous == "Menu")
		and (not state.scene or state.scene.stage == "Walkout") then
		self.arriving = false
		self:react("Arrival")
	elseif state.phase == "Fulltime" and previous ~= "Fulltime" then
		self:react("Arrival")
	elseif state.phase == "Playing" then
		self.arriving = false
	end
end

function MatchAudio:contact(kind: string, weight: number, speed: number)
	local now = os.clock()
	if gain(self.settings.sound, 3) == 0 then
		return
	end
	if physicalContact[kind] then
		local distinct = kind == "net" or kind == "post"
		if distinct then
			if now - (self.lastImpact[kind] or -math.huge) < 0.34 then
				return
			end
			self.lastImpact[kind] = now
		elseif now - self.lastBallCollision < 0.13 or now - self.lastWorld < 0.085 then
			return
		end
		self.lastBallCollision = now
	elseif playerContact[kind] then
		if now - self.lastContact < 0.038 then
			-- A first-time strike can follow a soft trap in the same render frame.
			if
				(kind ~= "pass" and kind ~= "shoot")
				or (self.lastTouchKind ~= "receive" and self.lastTouchKind ~= "dribble")
			then
				return
			end
			self.sounds[self.lastTouchKind]:Stop()
		end
		self.lastTouchKind = kind
		self.lastContact, self.lastWorld = now, now
	else
		return
	end
	local cue = self.sounds[kind]
	local spec = cueSpecs[kind]
	local force = math.clamp(
		speed
			/ (
				if kind == "bounce"
					then 30
					elseif kind == "shoot" or kind == "net" or kind == "post" then 85
					else 44
			),
		0,
		1
	)
	cue.Volume = spec[3] * math.clamp(weight, 0, 1) * (0.50 + 0.50 * force)
	cue.PlaybackSpeed = spec[2] * (0.87 + force * 0.13 + self.random:NextNumber(0, 0.12))
	play(cue)
end

function MatchAudio:step(weight: number, side: number, impact: number)
	local now = os.clock()
	if now - self.lastStep < 0.085 or gain(self.settings.sound, 3) == 0 then
		return
	end
	self.lastStep = now
	local index = if side < 0 then 1 else 2
	local foot = self.steps[index]
	foot.PlaybackSpeed = 1.12 + impact * 0.30 + side * 0.035 + self.random:NextNumber(-0.09, 0.09)
	foot.Volume = (0.40 + impact * 0.68) * weight * (if index == 2 then 1.55 else 1)
	play(foot)
end

function MatchAudio:update(state, camera, dt: number)
	self:levels()
	self.lift *= math.exp(-dt * 0.88)
	local phase = state.phase
	local menu = phase == "Menu"
	local matchMode = state.mode == "Match"
	local target, chantTarget = 0, 0
	local ambience = self.ambienceGroup.Volume > 0
	if ambience and matchMode and not menu then
		local ball = camera:getBall()
		local danger = 0
		if ball and (phase == "Playing" or matchSetPieces[phase]) then
			local position = ball.Position
			local advance = math.abs(position.X)
			if state.possession then
				local attack = if (state.half or 1) % 2 == 1 then 1 else -1
				advance = position.X * attack * (if state.possession == "H" then 1 else -1)
			end
			local length = self.field.HalfLength
			local depth = math.clamp((advance / length - 0.43) / 0.57, 0, 1)
			local central = 1 - math.clamp(math.abs(position.Z) / self.field.HalfWidth, 0, 1) * 0.66
			danger = depth * central
		end
		local score = state.score
		local margin = if score then score[1] - score[2] else 0
		local closeFinish = math.abs(margin) <= 1 and (state.clock or 0) >= self.halfSeconds * 1.7
		local momentum = danger * (if state.possession == "A" then 0.80 else 1)
		target = 0.12 + self.lift + momentum * 0.16 + (if closeFinish then 0.045 else 0)
		if margin <= -2 then
			target -= 0.026
		end
		if phase == "Paused" or phase == "Halftime" or phase == "Fulltime" then
			target *= 0.36
		end
		local now = os.clock()
		if
			phase == "Playing"
			and (state.venueVolume or 1) > 0.45
			and self.chant.IsLoaded
			and self.chant.TimeLength > 8
		then
			if now >= self.nextChant and now >= self.priorityUntil then
				local duration = self.random:NextNumber(4.5, 6.3)
				self.chant:Play()
				self.chant.TimePosition = self.random:NextNumber(1.8, self.chant.TimeLength - duration - 0.8)
				self.chantUntil = now + duration
				self.nextChant = now + self.random:NextNumber(15, 23)
			end
			if now < self.chantUntil then
				chantTarget = math.clamp(0.105 + momentum * 0.068 + margin * 0.016, 0.065, 0.23)
			end
		end
	end
	mix(self.crowd, target * (state.venueVolume or 1), dt, 3.2)
	mix(self.chant, chantTarget * (state.venueVolume or 1), dt, if chantTarget == 0 then 4.5 else 2.8)
	mix(
		self.trainingBed,
		if menu and ambience then 0.065 elseif ambience and not matchMode then 0.036 else 0,
		dt,
		if menu then 3.2 else 4.8
	)
	mix(self.music, if menu and self.musicGroup.Volume > 0 then 0.15 else 0, dt, if menu then 2.6 else 5.2)
end

return MatchAudio
