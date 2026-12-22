local Config = require(script.Parent.Config)
local Controls = require(script.Parent.Controls)
local QuickSquad = require(script.Parent.QuickSquad)

local Preferences = {}

local settingsDefaults = table.freeze({
	view = 1,
	zoom = 2,
	lens = 3,
	height = 2,
	assist = 2,
	shotAssist = 2,
	sensitivity = 3,
	moveDeadzone = 3,
	aimDeadzone = 3,
	touchOrder = "12345",
	layout = "Auto",
	glyphFamily = "Auto",
	music = 2,
	sound = 3,
	ambience = 2,
	quality = 2,
	pcMode = 1,
	touchSize = 2,
	touchPosition = 2,
	touchOpacity = 2,
	coach = true,
	replay = true,
	hideControllerTip = false,
})
local teamDefaults = table.freeze({
	home = 1,
	away = 2,
	homeKit = 1,
	awayKit = 1,
	formation = "4-3-3",
	tactic = "Balanced",
	width = 2,
	depth = 2,
	press = 2,
	difficulty = 2,
	duration = 4,
	overtime = false,
})
local levelLimits = {
	view = 3,
	zoom = 3,
	lens = 5,
	height = 3,
	assist = 3,
	shotAssist = 3,
	sensitivity = 5,
	moveDeadzone = 5,
	aimDeadzone = 5,
	pcMode = 3,
	touchSize = 3,
	touchPosition = 5,
	touchOpacity = 3,
	music = 3,
	sound = 3,
	ambience = 3,
	quality = 3,
}
local teamLimits = {
	home = #Config.Clubs,
	away = #Config.Clubs,
	homeKit = 3,
	awayKit = 3,
	width = 3,
	depth = 3,
	press = 3,
	difficulty = 3,
}
local layouts = { Auto = true, AZERTY = true, QWERTY = true }
local glyphFamilies = { Auto = true, Xbox = true, PlayStation = true }
local tactics = { Balanced = true, Attack = true, Defend = true }
local notes = { Balanced = true, Stay = true, Run = true, Mark = true }
local durations = { [1] = true, [2] = true, [4] = true, [6] = true }
local lineupDefaults, keepers = {}, {}

for index, member in Config.newTeam("H", teamDefaults.home, teamDefaults.homeKit, teamDefaults.formation) do
	lineupDefaults[index] = member.number
	keepers[member.number] = member.keeper
end
for _, member in Config.newBench("H", teamDefaults.home, teamDefaults.homeKit) do
	keepers[member.number] = member.keeper
end

local function integer(value, maximum)
	return type(value) == "number" and value >= 1 and value <= maximum and value % 1 == 0
end

local function option(value, choices, fallback)
	return if type(value) == "string" and choices[value] then value else fallback
end

local function applyBindings(settings, bindings)
	if type(bindings) ~= "table" then
		return
	end
	for _, device in { "keyboard", "gamepad", "mouse" } do
		local profile = bindings[device]
		if type(profile) ~= "table" then
			continue
		end
		Controls.restoreProfile(settings, device, profile)
	end
end

function Preferences.resetControls(settings)
	for _, field in
		{
			"layout",
			"glyphFamily",
			"pcMode",
			"touchSize",
			"touchPosition",
			"touchOpacity",
			"touchOrder",
			"assist",
			"shotAssist",
			"sensitivity",
			"moveDeadzone",
			"aimDeadzone",
		}
	do
		settings[field] = settingsDefaults[field]
	end
	settings.bindings = {}
end

local function sanitizeSettings(raw)
	local settings = table.clone(settingsDefaults)
	settings.bindings = {}
	if type(raw) ~= "table" then
		return settings
	end
	for key, maximum in levelLimits do
		if integer(raw[key], maximum) then
			settings[key] = raw[key]
		end
	end
	if not integer(raw.shotAssist, 3) then
		settings.shotAssist = settings.assist
	end
	local order = raw.touchOrder
	if
		type(order) == "string"
		and #order == 5
		and order:find("1")
		and order:find("2")
		and order:find("3")
		and order:find("4")
		and order:find("5")
	then
		settings.touchOrder = order
	end
	-- The former single volume setting affected both signals and the crowd.
	if integer(raw.audio, 3) then
		if not integer(raw.sound, 3) then
			settings.sound = raw.audio
		end
		if not integer(raw.ambience, 3) then
			settings.ambience = raw.audio
		end
	end
	for _, key in { "coach", "replay", "hideControllerTip" } do
		if type(raw[key]) == "boolean" then
			settings[key] = raw[key]
		end
	end
	settings.layout = option(raw.layout, layouts, settings.layout)
	settings.glyphFamily = option(raw.glyphFamily, glyphFamilies, settings.glyphFamily)
	applyBindings(settings, raw.bindings)
	return settings
end

local function sanitizeLineup(raw)
	if type(raw) ~= "table" or #raw ~= #lineupDefaults then
		return table.clone(lineupDefaults)
	end
	local lineup, listed = {}, {}
	for index = 1, #lineupDefaults do
		local number = raw[index]
		if not integer(number, Config.SquadSize) or keepers[number] ~= (index == 1) or listed[number] then
			return table.clone(lineupDefaults)
		end
		lineup[index], listed[number] = number, true
	end
	return lineup
end

local function sanitizeInstructions(raw)
	local instructions = {}
	if type(raw) ~= "table" then
		return instructions
	end
	for number = 1, Config.SquadSize do
		local key = tostring(number)
		local note = raw[key]
		if keepers[number] == false and type(note) == "string" and notes[note] then
			instructions[key] = note
		end
	end
	return instructions
end

local function sanitizePlan(raw)
	return {
		lineup = sanitizeLineup(raw.lineup),
		instructions = sanitizeInstructions(raw.instructions),
	}
end

local function sanitizeTeam(raw)
	local source = if type(raw) == "table" then raw else {}
	local team = table.clone(teamDefaults)
	for key, maximum in teamLimits do
		if integer(source[key], maximum) then
			team[key] = source[key]
		end
	end
	if team.home == team.away and team.homeKit == team.awayKit then
		team.awayKit = team.homeKit % 2 + 1
	end
	if type(source.duration) == "number" and durations[source.duration] then
		team.duration = source.duration
	end
	team.formation = option(source.formation, Config.Formations, team.formation)
	team.tactic = option(source.tactic, tactics, team.tactic)
	team.overtime = source.overtime == true
	team.quickSquad = QuickSquad.copy(Config, source.quickSquad)
	if team.quickSquad then
		team.quickActive = source.quickActive == true
		local rawPlan = if type(source.quickPlan) == "table" then source.quickPlan else {}
		team.quickPlan = sanitizePlan(rawPlan)
		team.quickPlan.formation = option(rawPlan.formation, Config.Formations, team.formation)
	end
	team.plans = {}
	if type(source.plans) == "table" then
		for club = 1, #Config.Clubs do
			local key = tostring(club)
			local plan = source.plans[key] or source.plans[club]
			if type(plan) == "table" then
				team.plans[key] = sanitizePlan(plan)
			end
		end
	end
	local home = tostring(team.home)
	local active = team.plans[home]
	team.lineup = sanitizeLineup(source.lineup or (active and active.lineup))
	team.instructions = sanitizeInstructions(source.instructions or (active and active.instructions))
	team.plans[home] = { lineup = table.clone(team.lineup), instructions = table.clone(team.instructions) }
	return team
end

-- A patch replaces each section it includes. Missing sections are left to the caller.
function Preferences.patch(raw)
	local result = {}
	if type(raw) == "table" then
		if type(raw.settings) == "table" then
			result.settings = sanitizeSettings(raw.settings)
		end
		if type(raw.team) == "table" then
			result.team = sanitizeTeam(raw.team)
		end
	end
	return result
end

function Preferences.defaults()
	return { settings = sanitizeSettings(nil), team = sanitizeTeam(nil) }
end

function Preferences.sanitize(raw)
	local parsed = Preferences.patch(raw)
	return {
		settings = parsed.settings or sanitizeSettings(nil),
		team = parsed.team or sanitizeTeam(nil),
	}
end

return table.freeze(Preferences)
