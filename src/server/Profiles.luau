local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.PleinAxe.AcademyCatalog)
local Profiles = {}
local active = {}
local store = if game.PlaceId ~= 0 and not RunService:IsStudio()
	then DataStoreService:GetDataStore("PleinAxeAcademy1")
	else nil
local grades = { bronze = 1, silver = 2, gold = 3 }

local function rank(medal)
	return if type(medal) == "string" then grades[string.lower(medal)] else nil
end

local function merge(dest, source)
	if type(source) ~= "table" then
		return
	end
	for _, drill in Catalog.Drills do
		local value = source[drill.id]
		if type(value) ~= "table" or type(value.time) ~= "number" or not (value.time > 0 and value.time < 600) then
			continue
		end
		local grade = rank(value.medal)
		if not grade then
			continue
		end
		local old = dest[drill.id]
		local oldGrade = old and rank(old.medal)
		if not oldGrade or grade > oldGrade or (grade == oldGrade and value.time < old.time) then
			dest[drill.id] = { medal = value.medal, time = value.time }
		end
	end
end

function Profiles.get(userId: number)
	local profile = active[userId]
	if profile then
		return profile
	end
	profile = { academy = {}, matches = { played = 0, wins = 0, draws = 0, losses = 0, goals = 0 } }
	active[userId] = profile
	if store then
		task.spawn(function()
			local ok, data = pcall(function()
				return store:GetAsync(tostring(userId))
			end)
			if ok and type(data) == "table" then
				merge(profile.academy, data.drills)
			end
		end)
	end
	return profile
end

function Profiles.save(userId: number)
	local profile = active[userId]
	if not store or not profile or next(profile.academy) == nil or profile.saving then
		return
	end
	local attempt = {}
	merge(attempt, profile.academy)
	profile.saving = true
	pcall(function()
		store:UpdateAsync(tostring(userId), function(stored)
			local drills = {}
			if type(stored) == "table" then
				merge(drills, stored.drills)
			end
			merge(drills, attempt)
			return { drills = drills }
		end)
	end)
	profile.saving = false
end

return Profiles
