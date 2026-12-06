local SoundService = game:GetService("SoundService")

local Lines = require(script.Parent.CommentaryLines)

local Commentary = {}
Commentary.__index = Commentary

local levels = { 0, 0.65, 1.05 }
local voices = { play = "401", analysis = "402" }
local delivery = {
	quiet = { speed = 0.98, volume = 0.89 },
	steady = { speed = 1.03, volume = 1.00 },
	high = { speed = 1.10, volume = 1.16 },
}
local rules = {
	Kickoff = { priority = 7, life = 5, gap = 18 },
	Halftime = { priority = 7, life = 6, gap = 12 },
	Fulltime = { priority = 12, life = 8, gap = 12 },
	Through = { priority = 4, life = 3, gap = 9 },
	Counter = { priority = 4, life = 3, gap = 10 },
	Shot = { priority = 3, life = 2.4, gap = 8 },
	Dribble = { priority = 2, life = 2.7, gap = 11 },
	Goal = { priority = 10, life = 6, gap = 0 },
	Score = { priority = 5, life = 7.5, gap = 9 },
	Save = { priority = 5, life = 4, gap = 5 },
	Foul = { priority = 4, life = 4.5, gap = 8 },
	Card = { priority = 7, life = 5, gap = 5 },
	Offside = { priority = 4, life = 4, gap = 7 },
	Substitution = { priority = 4, life = 5.5, gap = 6 },
	Miss = { priority = 5, life = 4, gap = 6 },
	Post = { priority = 6, life = 4, gap = 4 },
}
local live = { Through = true, Counter = true, Shot = true, Dribble = true, Save = true, Miss = true, Post = true }
local windowSeconds, phraseCacheSize, queueSize = 60, 32, 4

local function wire(parent, source, target): Wire
	local connection = Instance.new("Wire")
	connection.SourceInstance, connection.TargetInstance, connection.Parent = source, target, parent
	return connection
end

function Commentary.new(settings)
	local group = Instance.new("Folder")
	group.Name, group.Parent = "PleinAxeCommentaires", SoundService
	local output = Instance.new("AudioDeviceOutput")
	output.Name, output.Parent = "Sortie", group
	local bus = Instance.new("AudioFader")
	bus.Name, bus.Volume, bus.Parent = "Volume", 0, group
	wire(group, bus, output)
	local input = Instance.new("Wire")
	input.Name, input.TargetInstance, input.Parent = "Parole", bus, group
	return setmetatable({
		settings = settings,
		group = group,
		bus = bus,
		input = input,
		queue = {},
		cache = {},
		requests = {},
		lastKind = {},
		lastVariant = {},
		random = Random.new(),
		seen = 0,
		nextAt = 0,
		nextTick = 0,
	}, Commentary)
end

function Commentary:stop(now: number)
	local playing = self.playing
	if playing then
		playing.connection:Disconnect()
		playing.clip.voice:Pause()
		self.input.SourceInstance = nil
		self.playing = nil
	end
	self.waiting = nil
	self.nextAt = now + 0.14
end

local function outranks(left, right): boolean
	if left.priority ~= right.priority then
		return left.priority > right.priority
	end
	return left.event.id > right.event.id
end

function Commentary:queueEvent(event, now: number)
	local kind = event.kind
	local rule = rules[kind]
	if not rule then
		return
	end
	local life = rule.life - (event.age or 0)
	if life < 0.18 or now - (self.lastKind[kind] or -math.huge) < rule.gap then
		return
	end
	local priority = rule.priority
	if kind == "Save" and event.intensity == 3 then
		priority = 7
	elseif kind == "Shot" and event.intensity == 3 then
		priority = 4
	elseif (kind == "Card" and event.outcome == "Red") or (kind == "Foul" and event.outcome == "Penalty") then
		priority = 8
	end
	local queue = self.queue
	if kind == "Fulltime" then
		table.clear(queue)
	end
	for index = #queue, 1, -1 do
		local previous = queue[index].event
		local sameMoment = math.abs(event.at - previous.at) < 0.95
		if
			previous.kind == kind
			or ((kind == "Fulltime" or kind == "Halftime") and live[previous.kind])
			or (kind == "Goal" and (live[previous.kind] or previous.kind == "Score"))
			or (sameMoment and kind == "Card" and previous.kind == "Foul" and previous.outcome ~= "Penalty")
			or (sameMoment and (kind == "Save" or kind == "Post" or kind == "Miss") and previous.kind == "Shot")
		then
			table.remove(queue, index)
		end
	end
	-- Let the result of a quick shot take priority over a call that only announces the attempt.
	local hold = if kind == "Shot" then math.max(0, 0.48 - (event.age or 0)) else 0
	table.insert(queue, { event = event, priority = priority, untilTime = now + life, ready = now + hold })
	table.sort(queue, outranks)
	if #queue > queueSize then
		table.remove(queue)
	end
end

function Commentary:update(state)
	local now = os.clock()
	self.inMatch = state.mode == "Match" and state.phase ~= "Menu"
	self.paused = state.phase == "Paused"
	if not self.inMatch then
		table.clear(self.lastKind)
	end
	if state.commentary then
		for _, event in state.commentary do
			if event.id > self.seen then
				self.seen = event.id
				if self.inMatch and not self.paused and self.settings.commentary ~= 1 then
					self:queueEvent(event, now)
				end
			end
		end
	end
end

function Commentary:budget(priority: number, now: number): boolean
	local requests = self.requests
	while requests[1] and now - requests[1] >= windowSeconds do
		table.remove(requests, 1)
	end
	-- Keep synthesis slots available for decisive events. Buffered lines consume no slot.
	local limit = if priority >= 12 then 6 elseif priority >= 7 then 5 elseif priority >= 4 then 4 else 3
	return #requests < limit and (not requests[#requests] or now - requests[#requests] >= 0.30)
end

function Commentary:pruneCache()
	local count, oldest, age = 0, nil, math.huge
	for id, clip in self.cache do
		count += 1
		if clip.loaded and clip.usedAt < age and (not self.playing or self.playing.clip ~= clip) then
			oldest, age = id, clip.usedAt
		end
	end
	if count >= phraseCacheSize and oldest then
		self.cache[oldest].voice:Destroy()
		self.cache[oldest] = nil
	end
end

function Commentary:synthesize(line, now: number)
	self:pruneCache()
	local voice = Instance.new("AudioTextToSpeech")
	local tone = delivery[line.energy] or delivery.steady
	voice.Name, voice.AutoLocalize, voice.VoiceId = line.id, false, voices[line.voice] or voices.play
	voice.Text, voice.Speed, voice.Volume = line.text, tone.speed, tone.volume
	voice.Parent = self.group
	local clip = { voice = voice, usedAt = now, loaded = false }
	self.cache[line.id] = clip
	table.insert(self.requests, now)
	task.spawn(function()
		local ok, status = pcall(voice.LoadAsync, voice)
		clip.loaded = ok and status == Enum.AssetFetchStatus.Success and voice.IsLoaded
		if not clip.loaded then
			self.cache[line.id] = nil
			voice:Destroy()
			if self.waiting and self.waiting.clip == clip then
				self.waiting = nil
			end
		end
	end)
	return clip
end

function Commentary:play(entry, now: number)
	local clip, id = entry.clip, entry.line.id
	local voice = clip.voice
	self.input.SourceInstance = voice
	voice.TimePosition = 0
	self.lastKind[entry.event.kind], self.lastVariant[entry.event.kind] = now, id
	clip.usedAt = now
	self.playing = {
		clip = clip,
		entry = entry,
		started = now,
		connection = voice.Ended:Once(function()
			self.input.SourceInstance = nil
			self.playing = nil
			self.nextAt = os.clock() + 0.17
		end),
	}
	voice:Play()
end

function Commentary:tick()
	local now = os.clock()
	if now < self.nextTick then
		return
	end
	self.nextTick = now + 0.04
	local volume = levels[self.settings.commentary or 2] or levels[2]
	if self.volume ~= volume then
		self.volume = volume
		self.bus.Volume = volume
	end
	if volume == 0 or not self.inMatch or self.paused then
		if self.playing or self.waiting then
			self:stop(now)
		end
		table.clear(self.queue)
		return
	end
	local queue = self.queue
	while queue[1] and queue[1].untilTime <= now do
		table.remove(queue, 1)
	end
	local nextEntry, playing, waiting = queue[1], self.playing, self.waiting
	if playing then
		local priority = playing.entry.priority
		local canInterrupt = nextEntry and nextEntry.priority >= 8 and nextEntry.priority > priority + 1
		if canInterrupt or now - playing.started > math.max(3, playing.clip.voice.TimeLength + 1) then
			self:stop(now)
		end
		return
	end
	if waiting then
		if waiting.untilTime <= now or (nextEntry and outranks(nextEntry, waiting)) then
			self.waiting = nil
		elseif waiting.clip.loaded and waiting.clip.voice.IsLoaded and now >= self.nextAt then
			self.waiting = nil
			self:play(waiting, now)
			return
		else
			return
		end
	end
	if not nextEntry or now < self.nextAt or now < nextEntry.ready then
		return
	end
	table.remove(queue, 1)
	local mayLoad = self:budget(nextEntry.priority, now)
	local function loaded(choice): boolean
		local clip = self.cache[choice.id]
		return clip ~= nil and clip.loaded and clip.voice.IsLoaded
	end
	local category = nextEntry.event.kind
	local previous = self.lastVariant[category]
	local line
	if mayLoad and #self.requests < 3 then
		line = Lines.choose(nextEntry.event, nil, previous, self.random)
	else
		line = Lines.choose(nextEntry.event, nil, previous, self.random, loaded)
		if mayLoad and (not line or line.id == previous) then
			line = Lines.choose(nextEntry.event, nil, previous, self.random) or line
		end
	end
	if not line then
		return
	end
	local clip = self.cache[line.id]
	if clip and clip.loaded and not clip.voice.IsLoaded then
		clip.voice:Destroy()
		self.cache[line.id], clip = nil, nil
	end
	if not clip then
		clip = self:synthesize(line, now)
	end
	nextEntry.line, nextEntry.clip = line, clip
	if clip.loaded then
		self:play(nextEntry, now)
	else
		self.waiting = nextEntry
	end
end

return Commentary
