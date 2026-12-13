local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.PleinAxe.AcademyCatalog)
local Preferences = require(ReplicatedStorage.PleinAxe.Preferences)
local ManagerCareer = require(script.Parent.ManagerCareer)
local PlayerCareer = require(script.Parent.PlayerCareer)

local function progress(stored)
	-- A missing key on an existing save predates first-match onboarding.
	if not stored then
		return 0
	end
	local value = stored.introStep
	if value == nil then
		return #Catalog.Intro
	end
	return if type(value) == "number" and value == value
		then math.clamp(math.floor(value), 0, #Catalog.Intro)
		else 0
end

local grades = { bronze = 1, silver = 2, gold = 3 }
local retryDelays = { 0, 0.6, 1.8 }
local saveDelay, recoveryDelay = 1.2, 15
local settingsGroups = { bindings = true }
local teamGroups = { plans = true }

local function validRecord(record)
	if type(record) ~= "table" or type(record.medal) ~= "string" or type(record.time) ~= "number" then
		return nil
	end
	local medal = string.lower(record.medal)
	return if grades[medal] and record.time > 0 and record.time < 600 then medal else nil
end

local function mergeRecords(dest, source)
	if type(source) ~= "table" then
		return
	end
	for _, drill in Catalog.Drills do
		local value = source[drill.id]
		local medal = validRecord(value)
		if medal then
			local old = dest[drill.id]
			local oldMedal = validRecord(old)
			if
				not oldMedal
				or grades[medal] > grades[oldMedal]
				or (medal == oldMedal and value.time < old.time)
			then
				dest[drill.id] = { medal = medal, time = value.time }
			end
		end
	end
end

local function equal(a, b): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for key, value in a do
		if not equal(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

local function asTable(value)
	return if type(value) == "table" then value else {}
end

local function applyChanges(latest, previous, current, groups)
	local result = table.clone(asTable(latest))
	for key, value in previous do
		if current[key] == nil then
			result[key] = if groups and groups[key] then applyChanges(result[key], asTable(value), {}) else nil
		end
	end
	for key, value in current do
		if not equal(previous[key], value) then
			result[key] = if groups and groups[key]
				then applyChanges(result[key], asTable(previous[key]), value)
				else value
		end
	end
	return result
end

local function new(store, readOptions)
	local profiles = {}
	local active = {}
	local closing = false

	local function setCareer(profile, career)
		profile.career = career
		profile.careerSnapshot = if career then ManagerCareer.snapshot(career) else nil
		profile.careerRevision = (profile.careerRevision or 0) + 1
	end

	local function setPlayerCareer(profile, career, displayName)
		profile.playerCareer = career
		profile.playerCareerName = displayName
		profile.playerCareerSnapshot = if career then PlayerCareer.snapshot(career, displayName) else nil
		profile.playerCareerRevision = (profile.playerCareerRevision or 0) + 1
	end

	local function clearReleased(userId, profile)
		if store and profile.released and active[userId] == profile then
			active[userId] = nil
		end
	end

	local function queueSave(userId, profile, delay)
		if not store or closing or profile.saveQueued or profile.saving then
			return
		end
		profile.saveQueued = true
		task.delay(delay, function()
			if active[userId] == profile then
				profile.saveQueued = false
				profiles.save(userId)
			end
		end)
	end

	local function beginLoad(userId, profile)
		profile.preferenceStatus = "loading"
		task.spawn(function()
			for _, delay in retryDelays do
				if delay > 0 then
					task.wait(delay)
				end
				if active[userId] ~= profile then
					return
				end
				local ok, stored = pcall(store.GetAsync, store, tostring(userId), readOptions)
				if ok and (stored == nil or type(stored) == "table") then
					profile.savedIntro = progress(stored)
					profile.introStep = math.max(profile.savedIntro, profile.introStep)
					stored = stored or {}
					local records = {}
					mergeRecords(records, stored.drills)
					mergeRecords(profile.academy, records)
					profile.savedAcademy = records
					local preferences = Preferences.sanitize(stored)
					profile.preferences, profile.savedPreferences = preferences, preferences
					setCareer(profile, ManagerCareer.load(stored.manager))
					profile.savedCareer = profile.career
					profile.storedCareer = if profile.career then stored.manager else nil
					local playerCareer = PlayerCareer.load(stored.playerCareer)
					local displayName = if playerCareer
						then PlayerCareer.publicName(playerCareer.identity.name, userId)
						else nil
					setPlayerCareer(profile, playerCareer, displayName)
					profile.savedPlayerCareer = playerCareer
					profile.storedPlayerCareer = if playerCareer then stored.playerCareer else nil
					profile.preferenceStatus, profile.preferenceRevision = "ready", 1
					profile.persistence = "clean"
					if profile.introStep ~= profile.savedIntro or not equal(profile.academy, records) then
						profile.persistence = "dirty"
						queueSave(userId, profile, saveDelay)
					end
					return
				end
			end
			profile.preferenceStatus, profile.persistence = "unavailable", "unavailable"
			profile.nextLoad = os.clock() + recoveryDelay
		end)
	end

	function profiles.get(userId: number)
		local profile = active[userId]
		if profile then
			if
				not profile.released
				and profile.preferenceStatus == "unavailable"
				and os.clock() >= profile.nextLoad
			then
				beginLoad(userId, profile)
			end
			return profile
		end
		profile = {
			introStep = 0,
			academy = {},
			matches = { played = 0, wins = 0, draws = 0, losses = 0, goals = 0 },
			preferenceStatus = if store then "loading" else "ready",
			preferenceRevision = if store then 0 else 1,
			persistence = if store then "loading" else "local",
			preferences = if store then nil else Preferences.defaults(),
		}
		active[userId] = profile
		if store then
			beginLoad(userId, profile)
		end
		return profile
	end

	function profiles.join(userId: number)
		local profile = profiles.get(userId)
		profile.released = false
		if profile.preferenceStatus == "unavailable" and os.clock() >= profile.nextLoad then
			beginLoad(userId, profile)
		end
		return profile
	end

	function profiles.checkpoint(userId, completed)
		local profile = profiles.get(userId)
		if completed <= profile.introStep or completed > #Catalog.Intro then
			return
		end
		profile.introStep = completed
		if store and profile.preferenceStatus == "ready" then
			profile.persistence = "dirty"
			queueSave(userId, profile, saveDelay)
		end
	end

	function profiles.updatePreferences(userId: number, candidate)
		local profile = profiles.get(userId)
		if profile.preferenceStatus ~= "ready" or profile.released or closing or type(candidate) ~= "table" then
			return false, profile
		end
		local patch = Preferences.patch(candidate)
		if not patch.settings and not patch.team then
			return false, profile
		end
		local previous = profile.preferences
		local current = { settings = patch.settings or previous.settings, team = patch.team or previous.team }
		if not equal(current, previous) then
			profile.preferences = current
			profile.preferenceRevision += 1
			if store then
				profile.persistence = "dirty"
				queueSave(userId, profile, saveDelay)
			end
		end
		return true, profile
	end

	function profiles.updateCareer(userId: number, career)
		local profile = profiles.get(userId)
		if not career or profile.preferenceStatus ~= "ready" or profile.released or closing then
			return false
		end
		setCareer(profile, career)
		if store then
			profile.persistence = "dirty"
			queueSave(userId, profile, saveDelay)
		end
		return true
	end

	function profiles.updatePlayerCareer(userId: number, career, displayName)
		local profile = profiles.get(userId)
		if not career or profile.preferenceStatus ~= "ready" or profile.released or closing then
			return false
		end
		setPlayerCareer(profile, career, displayName or profile.playerCareerName)
		if store then
			profile.persistence = "dirty"
			queueSave(userId, profile, saveDelay)
		end
		return true
	end

	function profiles.save(userId: number): boolean
		local profile = active[userId]
		if not store or not profile then
			return true
		end
		while active[userId] == profile and (profile.preferenceStatus == "loading" or profile.saving) do
			task.wait()
		end
		if active[userId] ~= profile then
			return true
		end
		if profile.preferenceStatus ~= "ready" then
			if next(profile.academy) == nil then
				clearReleased(userId, profile)
			end
			return false
		end

		local function pending()
			return profile.introStep ~= profile.savedIntro
				or not equal(profile.preferences, profile.savedPreferences)
				or not equal(profile.academy, profile.savedAcademy)
				or profile.career ~= profile.savedCareer
				or profile.playerCareer ~= profile.savedPlayerCareer
		end
		if not pending() then
			profile.persistence = "clean"
			clearReleased(userId, profile)
			return true
		end

		profile.saving = true
		local saved = false
		for _, delay in retryDelays do
			if delay > 0 then
				task.wait(delay)
			end
			local checkpoint = profile.introStep
			local previous, current = profile.savedPreferences, profile.preferences
			local records = {}
			mergeRecords(records, profile.academy)
			local recordChanged = not equal(records, profile.savedAcademy)
			local settingsChanged = not equal(previous.settings, current.settings)
			local teamChanged = not equal(previous.team, current.team)
			local career, savedCareer = profile.career, profile.savedCareer
			local careerChanged = career ~= savedCareer
			-- A valid older snapshot can acquire defaults when loaded. UpdateAsync must compare
			-- against the snapshot read from storage to distinguish migration from a competing write.
			local previousManager = profile.storedCareer
			local nextManager = if careerChanged then ManagerCareer.serialize(career) else nil
			local playerCareer, savedPlayerCareer = profile.playerCareer, profile.savedPlayerCareer
			local playerCareerChanged = playerCareer ~= savedPlayerCareer
			local previousPlayer = profile.storedPlayerCareer
			local nextPlayer = if playerCareerChanged then PlayerCareer.serialize(playerCareer) else nil
			local ok, committed = pcall(store.UpdateAsync, store, tostring(userId), function(stored, keyInfo)
				if stored ~= nil and type(stored) ~= "table" then
					return nil
				end
				local updated = table.clone(stored or {})
				updated.introStep = math.max(progress(stored), checkpoint)
				if recordChanged then
					updated.drills = table.clone(asTable(updated.drills))
					mergeRecords(updated.drills, records)
				end
				if settingsChanged then
					updated.settings =
						applyChanges(updated.settings, previous.settings, current.settings, settingsGroups)
				end
				if teamChanged then
					local latest = Preferences.patch({ team = asTable(updated.team) }).team
					local team = applyChanges(latest, previous.team, current.team, teamGroups)
					-- The selected club's plan supplies these fields when loading.
					team.lineup, team.instructions = nil, nil
					updated.team = team
				end
				if careerChanged and equal(updated.manager, previousManager) then
					updated.manager = nextManager
				end
				if playerCareerChanged and equal(updated.playerCareer, previousPlayer) then
					updated.playerCareer = nextPlayer
				end
				if keyInfo then
					return updated, keyInfo:GetUserIds(), keyInfo:GetMetadata()
				end
				return updated
			end)
			if ok then
				profile.savedIntro = checkpoint
				if type(committed) == "table" then
					if careerChanged then
						if not equal(committed.manager, nextManager) then
							career = ManagerCareer.load(committed.manager)
							setCareer(profile, career)
						end
						profile.savedCareer = career
						profile.storedCareer = if career then committed.manager else nil
					end
					if playerCareerChanged then
						if not equal(committed.playerCareer, nextPlayer) then
							playerCareer = PlayerCareer.load(committed.playerCareer)
							local displayName = if playerCareer
								then PlayerCareer.publicName(playerCareer.identity.name, userId)
								else nil
							setPlayerCareer(profile, playerCareer, displayName)
						end
						profile.savedPlayerCareer = playerCareer
						profile.storedPlayerCareer = if playerCareer then committed.playerCareer else nil
					end
					profile.savedPreferences, profile.savedAcademy = current, records
					saved = true
				end
				break
			end
		end
		profile.saving = false
		if pending() then
			profile.persistence = if saved then "dirty" else "unavailable"
			queueSave(userId, profile, if saved then saveDelay else recoveryDelay)
		else
			profile.persistence = "clean"
			clearReleased(userId, profile)
		end
		return saved
	end

	function profiles.release(userId: number)
		local profile = active[userId]
		if profile then
			profile.released = true
			return profiles.save(userId)
		end
		return true
	end

	function profiles.flushAll()
		closing = true
		local remaining = 0
		for userId in table.clone(active) do
			remaining += 1
			task.spawn(function()
				profiles.save(userId)
				remaining -= 1
			end)
		end
		while remaining > 0 do
			task.wait()
		end
	end

	return profiles
end

local store, readOptions
if game.PlaceId ~= 0 and not RunService:IsStudio() then
	store = DataStoreService:GetDataStore("PleinAxeAcademy1")
	readOptions = Instance.new("DataStoreGetOptions")
	readOptions.UseCache = false
end
local Profiles = new(store, readOptions)
Profiles.new = new

return Profiles
