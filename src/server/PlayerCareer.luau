local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage.PleinAxe
local Identity = require(Shared.PlayerIdentity)
local Rules = require(Shared.PlayerCareerRules)
local Schedule = require(script.Parent.ManagerCareer)

local PlayerCareer = {}
local saveVersion = 1
local maximumXp = 10000000
local maximumTotal = 10000000

local function integer(value, maximum)
	return type(value) == "number" and value >= 0 and value <= maximum and value % 1 == 0
end

local function cleanTotals(raw, maximum)
	local totals = {}
	for _, key in Rules.Stats do
		local count = type(raw) == "table" and raw[key]
		totals[key] = if integer(count, maximum) then count else 0
	end
	return totals
end

function PlayerCareer.publicName(name, userId)
	if RunService:IsStudio() and game.PlaceId == 0 then
		return name
	end
	local ok, result = pcall(function()
		return TextService:FilterStringAsync(name, userId):GetNonChatStringForBroadcastAsync()
	end)
	return if ok then Identity.cleanName(result) else nil
end

function PlayerCareer.new(identity)
	return {
		identity = identity,
		schedule = Schedule.new(identity.club),
		xp = 0,
		matches = 0,
		objectives = 0,
		totals = cleanTotals(nil, 0),
		upgrades = {},
	}
end

function PlayerCareer.load(raw)
	if
		type(raw) ~= "table"
		or raw.version ~= saveVersion
		or not integer(raw.xp, maximumXp)
		or not integer(raw.matches, maximumTotal)
		or not integer(raw.objectives, raw.matches)
		or type(raw.upgrades) ~= "table"
		or type(raw.totals) ~= "table"
	then
		return nil
	end
	local identity, schedule = Identity.validate(raw.identity), Schedule.load(raw.schedule)
	if not identity or not schedule or identity.club ~= schedule.club then
		return nil
	end
	if raw.matches ~= (schedule.season - 1) * Rules.MatchesPerSeason + #schedule.results then
		return nil
	end
	local upgrades = {}
	for _, ability in Rules.Abilities do
		local value = raw.upgrades[ability[1]] or 0
		if not integer(value, Rules.MaxUpgrade) then
			return nil
		end
		upgrades[ability[1]] = if value > 0 then value else nil
	end
	if Rules.points(raw.xp, upgrades) < 0 then
		return nil
	end
	local last
	if type(raw.last) == "table" and integer(raw.last.xp, Rules.MaxMatchXP) then
		last = {
			performance = cleanTotals(raw.last.performance, Rules.MaxMatchStat),
			xp = raw.last.xp,
			objective = raw.last.objective == true,
			rating = if integer(raw.last.rating, 100) then raw.last.rating else nil,
		}
	end
	return {
		identity = identity,
		schedule = schedule,
		xp = raw.xp,
		matches = raw.matches,
		objectives = raw.objectives,
		totals = cleanTotals(raw.totals, maximumTotal),
		upgrades = upgrades,
		last = last,
	}
end

function PlayerCareer.serialize(career)
	return {
		version = saveVersion,
		identity = career.identity,
		schedule = Schedule.serialize(career.schedule),
		xp = career.xp,
		matches = career.matches,
		objectives = career.objectives,
		totals = career.totals,
		upgrades = career.upgrades,
		last = career.last,
	}
end

function PlayerCareer.snapshot(career, displayName)
	local snapshot = table.clone(career)
	snapshot.identity = table.clone(career.identity)
	snapshot.identity.name = displayName or Identity.FallbackName
	snapshot.schedule = Schedule.snapshot(career.schedule)
	snapshot.level = Rules.level(career.xp)
	snapshot.points = Rules.points(career.xp, career.upgrades)
	return snapshot
end

function PlayerCareer.nextFixture(career)
	return Schedule.nextFixture(career.schedule)
end

function PlayerCareer.startingPlayer(career, displayName)
	local actor = Identity.actor(career.identity)
	actor.name = displayName or Identity.FallbackName
	actor.boosts = {}
	for stat, points in career.upgrades do
		actor.boosts[stat] = points * Rules.GainPerUpgrade
	end
	return actor
end

function PlayerCareer.updateIdentity(career, identity)
	if career.identity.club ~= identity.club then
		return nil
	end
	local nextCareer = table.clone(career)
	nextCareer.identity = identity
	return nextCareer
end

function PlayerCareer.upgrade(career, stat)
	if not Rules.abilityLabel(stat) or Rules.points(career.xp, career.upgrades) <= 0 then
		return nil
	end
	local current = career.upgrades[stat] or 0
	if current >= Rules.MaxUpgrade then
		return nil
	end
	local nextCareer = table.clone(career)
	nextCareer.upgrades = table.clone(career.upgrades)
	nextCareer.upgrades[stat] = current + 1
	return nextCareer
end

function PlayerCareer.finish(career, fixtureId, score, stats)
	if type(fixtureId) ~= "string" or type(score) ~= "table" then
		return nil
	end
	local schedule = Schedule.advance(career.schedule, fixtureId, score[1], score[2])
	if not schedule then
		return nil
	end
	local match = cleanTotals(stats, Rules.MaxMatchStat)
	match.goals = math.min(match.goals, score[1])
	match.assists = math.min(match.assists, score[1] - match.goals)
	local objective = Rules.objective(career.identity.position)
	local achieved = match[objective.key] >= objective.target
	local xp = Rules.matchXP(match, score, achieved)
	local nextCareer = table.clone(career)
	nextCareer.schedule = schedule
	nextCareer.xp = math.min(maximumXp, nextCareer.xp + xp)
	nextCareer.matches += 1
	nextCareer.objectives += if achieved then 1 else 0
	nextCareer.totals = table.clone(career.totals)
	for stat, count in match do
		nextCareer.totals[stat] = math.min(maximumTotal, nextCareer.totals[stat] + count)
	end
	local rating = type(stats) == "table" and stats.rating
	nextCareer.last = {
		performance = match,
		xp = xp,
		objective = achieved,
		rating = if type(rating) == "number"
				and rating >= 0
				and rating <= 10
			then math.round(rating * 10)
			else nil,
	}
	return nextCareer
end

function PlayerCareer.newSeason(career)
	local schedule = Schedule.newSeason(career.schedule)
	if not schedule then
		return nil
	end
	local nextCareer = table.clone(career)
	nextCareer.schedule = schedule
	return nextCareer
end

return table.freeze(PlayerCareer)
