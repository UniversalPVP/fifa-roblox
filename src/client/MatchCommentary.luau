local SoundService = game:GetService("SoundService")

local Commentary = {}
Commentary.__index = Commentary

local gain = { 0, 0.45, 0.85 }
local lines = {
	kickoff = { "C’est parti au stade du Méridien.", "Le coup d’envoi est donné." },
	halftime = {
		"L’arbitre renvoie les deux équipes aux vestiaires.",
		"La première période s’arrête ici.",
	},
	fulltime = { "C’est terminé au stade du Méridien.", "L’arbitre siffle la fin du match." },
	goal = { "But ! Cette frappe finit au fond !", "Le ballon est au fond ! Quel mouvement !" },
	lateGoal = {
		"Quel but dans les dernières minutes ! Le match bascule !",
		"Au bout du match, le but qui change tout !",
	},
	save = { "Le gardien était bien placé.", "Belle intervention du gardien." },
	post = { "Le montant repousse la frappe !", "C’est le poteau qui sauve la défense !" },
	shot = { "Il tente sa chance.", "La frappe est partie." },
	through = {
		"Il cherche son partenaire dans le dos de la défense.",
		"Bonne lecture de l’appel en profondeur.",
	},
	switch = { "Le jeu s’ouvre sur l’autre côté.", "Ils renversent le jeu et ouvrent de l’espace." },
	cross = { "Le ballon arrive dans la surface.", "Le centre cherche un appel devant le but." },
	pass = { "Ils font circuler pour trouver l’ouverture.", "Le porteur trouve un partenaire disponible." },
	skill = { "Un appui rapide pour changer de direction.", "Le geste technique lui donne un peu d’espace." },
	foul = { "L’arbitre sanctionne le contact.", "Il y aura coup franc après ce contact." },
	card = { "L’arbitre sort le carton.", "Le geste est sanctionné d’un carton." },
	offside = { "Le drapeau est levé. Le départ était trop tôt.", "Hors-jeu, l’assistant avait la ligne." },
	penalty = { "L’arbitre désigne le point de penalty.", "Un penalty à suivre, c’est un moment important." },
	sub = { "Un nouveau joueur va entrer.", "Le banc apporte du changement." },
	closing = { "Il reste peu de temps pour faire la différence.", "On entre dans les dernières minutes." },
}

function Commentary.new(settings)
	local group = Instance.new("Folder")
	group.Name, group.Parent = "PleinAxeCommentaires", SoundService
	local audio = Instance.new("AudioTextToSpeech")
	audio.Name, audio.AutoLocalize, audio.Parent = "Commentaire", false, group
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = group
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance, wire.Parent = audio, output, group
	return setmetatable({
		settings = settings,
		voice = audio,
		event = -1,
		phase = "Menu",
		priority = 0,
		serial = 0,
		lastAt = -math.huge,
		variants = {},
	}, Commentary)
end

function Commentary:play(key: string, priority: number)
	local now = os.clock()
	if now - self.lastAt < (if priority >= 4 then 2 else 7) and priority <= self.priority then
		return
	end
	self.lastAt, self.priority = now, priority
	self.serial += 1
	local serial = self.serial
	local phrases = lines[key]
	local variant = (self.variants[key] or 0) % #phrases + 1
	self.variants[key] = variant
	local voice = self.voice
	voice:Pause()
	voice.VoiceId = if priority >= 3 or serial % 2 == 1 then "401" else "402"
	voice.Speed = if priority >= 4 then 1.18 else 1.05
	voice.Text = phrases[variant]
	task.spawn(function()
		local ok = pcall(function()
			voice:LoadAsync()
		end)
		if ok and voice.IsLoaded and self.serial == serial and gain[self.settings.commentary or 2] > 0 then
			voice.TimePosition = 0
			voice:Play()
		end
	end)
end

function Commentary:update(state)
	local previous, newEvent = self.phase, state.event ~= self.event
	self.phase, self.event = state.phase, state.event
	self.voice.Volume = gain[self.settings.commentary or 2]
	if state.phase == "Menu" or state.phase == "Paused" or state.mode ~= "Match" or self.voice.Volume == 0 then
		if not self.quiet then
			self.serial += 1
			self.voice:Pause()
		end
		if state.phase == "Menu" then
			self.closing = false
			self.lastAt, self.priority = -math.huge, 0
		end
		self.quiet = true
		return
	end
	self.quiet = false
	local phase, cue = state.phase, state.cue
	if state.substitutionId and state.substitutionId ~= self.substitutionId then
		self.substitutionId = state.substitutionId
		self:play("sub", 2)
	end
	if phase ~= previous then
		if phase == "Kickoff" and (state.clock or 0) == 0 then
			self:play("kickoff", 3)
		elseif phase == "Halftime" then
			self:play("halftime", 4)
		elseif phase == "Fulltime" then
			self:play("fulltime", 4)
		elseif phase == "Goal" then
			local score = state.score
			local tight = score and math.abs(score[1] - score[2]) <= 1
			self:play(if (state.clock or 0) >= 5000 and tight then "lateGoal" else "goal", 5)
		end
	end
	local decision = state.decision
	if decision and decision.id ~= self.lastDecision then
		self.lastDecision = decision.id
		if decision.kind ~= "Advantage" then
			self:play(
				if decision.card
					then "card"
					elseif decision.kind == "Offside" then "offside"
					elseif decision.kind == "Penalty" then "penalty"
					else "foul",
				3
			)
		end
	elseif phase == "Playing" and not self.closing and (state.clock or 0) >= 5100 then
		self.closing = true
		self:play("closing", 3)
	elseif newEvent and phase == "Playing" then
		if cue == "save" or cue == "skill" or cue == "sub" then
			self:play(cue, if cue == "save" then 3 else 1)
		elseif cue == "shoot" then
			self:play("shot", 1)
		elseif cue == "pass" then
			local kind = state.kickCue
			self:play(if kind == "through" or kind == "cross" or kind == "switch" then kind else "pass", 1)
		end
	end
end

function Commentary:contact(ball, state)
	if self.quiet or state.phase ~= "Playing" or not ball then
		return
	end
	local sequence = ball:GetAttribute("ContactSequence")
	if sequence ~= self.contactSequence then
		self.contactSequence = sequence
		if ball:GetAttribute("ContactKind") == "post" then
			self:play("post", 3)
		end
	end
end

return Commentary
