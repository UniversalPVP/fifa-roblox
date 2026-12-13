-- Run on the Studio server. No AI, collisions or changes to the current match.
local Shared = game.ReplicatedStorage.PleinAxe
local Server = game.ServerScriptService.PleinAxeServer
local Constants = require(Shared.Constants)
local Config = require(Shared.Config)
local Footballers = require(Server.Footballers)
local Ball = require(Server.Ball)
local dt = Constants.Match.Step
local function run(template, carrying, sprint, angle, cut, strength, hold)
	local a = table.clone(template)
	a.pos, a.face, a.vel = Vector3.zero, Vector3.xAxis, Vector3.zero
	a.stamina, a.matchPace = 1, Constants.Player.MatchPace
	local b = Ball.new()
	b:reset(Vector3.new(0.94, 0, 0))
	if carrying then
		b:take(a, 0)
	end
	local dir = if angle == 0
		then Vector3.zero
		else Vector3.new(math.cos(math.rad(angle)), 0, math.sin(math.rad(angle)))
	local r = { peak = 0, contacts = 0, kept = true, lead = 0, before = 0, overrun = 0, peakGap = 0, step = 0 }
	local start, previous
	local history = {}
	for i = 1, cut + 54 do
		a.intent = if i <= cut then Vector3.xAxis * strength else dir
		a.sprint = (hold or i <= cut) and sprint
		previous = a.vel
		Footballers.move(a, dt, i * dt, b.owner == a)
		if carrying then
			local seq = b.contactSequence
			b:step({}, i * dt, dt)
			if not b.owner then
				r.kept = false
			end
			if i <= cut and b.contactSequence > seq then
				r.contacts += 1
			end
			local delta = b.pos - a.pos
			local dist = Vector3.new(delta.X, 0, delta.Z).Magnitude
			r.peakGap = math.max(r.peakGap, dist)
			if i > cut - 30 and i <= cut then
				r.lead += delta.X / 30
			end
			if i <= cut then
				r.before = math.max(r.before, dist)
			end
		end
		if i <= cut then
			local speed = a.vel.Magnitude
			history[i] = speed
			r.peak = math.max(r.peak, speed)
			if i == 1 then
				r.step = speed
			end
			if i == 6 then
				r.speed100 = speed
			end
			if i == 18 then
				r.speed300 = speed
			end
			if i == cut then
				start = a.pos
			end
		else
			r.overrun = math.max(r.overrun, a.pos.X - start.X)
			if i == cut + 1 then
				r.response = (a.vel - previous).Magnitude
				r.lateral = a.vel.Z
			end
			if not r.cross and a.vel.X < 0.01 then
				r.cross = (i - cut) * dt
			end
			if i == cut + 18 then
				r.at300 = a.vel:Dot(dir)
			end
			if i == cut + 36 then
				r.at600 = a.vel:Dot(dir)
			end
		end
	end
	for i, v in history do
		if v >= 0.9 * r.peak then
			r.t90 = i * dt
			break
		end
	end
	return r
end
local actor = Config.newTeam("H", 1, 1, "4-3-3")[11]
local data = {}
for _, carry in { true, false } do
	local prefix = if carry then "ball" else "free"
	for _, angle in { 0, 90, 135, 180 } do
		data[prefix .. angle] = run(actor, carry, true, angle, 90, 1)
	end
	data[prefix .. "Run"] = run(actor, carry, false, 0, 90, 1)
	data[prefix .. "Walk"] = run(actor, carry, false, 0, 90, 0.28)
end
local function sweep(angles, hold)
	local cases, lost, maximum = 0, 0, 0
	local worst
	for club = 1, 4 do
		local team = Config.newTeam("H", club, 1, "4-3-3")
		for _, index in { 2, 6, 9, 11 } do
			for _, angle in angles do
				for i = 60, 77 do
					local result = run(team[index], true, true, angle, i, 1, hold)
					cases += 1
					if not result.kept then
						lost += 1
					end
					if maximum < result.peakGap then
						maximum = result.peakGap
						worst = { club = club, index = index, angle = angle, tick = i }
					end
				end
			end
		end
	end
	return { cases = cases, lost = lost, maximum = maximum, worst = worst }
end
data.cuts = sweep({ 0, 45, 90, 135, 180, -90, -165 }, false)
data.held = sweep({ 15, 30, 45, 60, 75, 90, 115, 135, 155, 180, -135, -60 }, true)
if Footballers.runSpeed then
	assert(data.cuts.lost == 0 and data.held.lost == 0, "Perte sans adversaire")
	assert(data.free0.t90 > data.freeRun.t90 and data.free0.t90 < 0.7, "Accélération en sprint")
	assert(
		data.free180.cross < 0.40 and data.free180.response > 0.8 and data.free180.at600 > 8,
		"Réponse à l’inversion"
	)
	assert(data.free135.lateral > 0 and data.ball135.lateral > 0, "Appui à contre-sens")
	assert(data.free0.peak > data.ball0.peak and data.ball0.peak > data.ballRun.peak, "Vitesses avec ballon")
	assert(data.ballWalk.lead < data.ballRun.lead and data.ballRun.lead < data.ball0.lead, "Longueur de touche")
	assert(data.ball0.contacts < data.ballRun.contacts, "Cadence de conduite")
end
return data
