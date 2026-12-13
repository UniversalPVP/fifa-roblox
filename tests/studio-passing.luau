-- Run on a local Studio server. Controlled fixtures use a separate Match and the real step loop.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local Constants = require(game.ReplicatedStorage.PleinAxe.Constants)
local dt = Constants.Match.Step
local folder = Instance.new("Folder")
local ballPart = Instance.new("Part")
local match = Match.new({ footballers = folder, ball = ballPart })
match:start({
	home = 1,
	away = 2,
	homeKit = 2,
	awayKit = 1,
	formation = "4-3-3",
	tactic = "Balanced",
	mode = "Match",
	width = 2,
	depth = 2,
	press = 2,
	duration = 1,
	difficulty = 2,
})
local ball = match.ball
local function vec(x, z)
	return Vector3.new(x, 0, z or 0)
end
local function round(v)
	return math.round(v * 100) / 100
end
local function advance(n)
	for _ = 1, n do
		match:step(dt)
	end
end
local passer, near, far, defender = match.home[11], match.home[10], match.home[9], match.away[4]
local function setup()
	match:clearInput()
	match:cancelKick()
	match.phase, match.scene, match.restart, match.offside, match.reception = "Playing", nil, nil, nil, nil
	match.aiTime, match.time, match.clock = 30, 5, 120
	match.random = Random.new(462)
	for i, a in match.actors do
		a.pos = vec(-78 + 5 * i, 53)
		a.face, a.vel, a.intent = Vector3.xAxis, Vector3.zero, Vector3.zero
		a.kickAt, a.stunUntil, a.actionEnd, a.sprint, a.jockey, a.protect, a.stamina =
			0, 0, nil, false, false, false, 1
		a.actionStart, a.actionContact, a.pendingTackle, a.lookAt, a.slideUntil = nil, nil, nil, nil, nil
	end
	match.away[1].pos, match.away[2].pos = vec(99), vec(91, 44)
	passer.pos = Vector3.zero
	ball:reset(vec(0.93))
	ball:take(passer, match.time)
	match:select(passer)
end
local results = {}
local function play(label, kind, power, axis, assist, intercept)
	match:action(kind, power, axis or Vector3.xAxis, assist or 2)
	local n = 0
	repeat
		advance(1)
		n += 1
	until not match.pendingKick or n > 15
	assert(ball.lastTouch == passer and not ball.owner, label .. " non partie")
	local flight = match.reception
	local r = {
		target = flight and flight.target and flight.target.id or "-",
		speed = round(ball.vel.Magnitude),
		angle = round(math.deg(math.atan2(ball.vel.Z, ball.vel.X))),
		height = 0,
	}
	results[label] = r
	for tick = 1, 135 do
		if intercept and (tick - 1) % 8 == 0 then
			match.ai:think(match, Constants.Match.AIInterval)
			for _, a in match.actors do
				if a ~= defender and a ~= match.selected then
					a.intent = Vector3.zero
				end
			end
		end
		advance(1)
		r.height = math.max(r.height, round(ball.pos.Y))
		r.t = round(tick * dt)
		if ball.owner or match.phase ~= "Playing" or ball.lastTouch ~= passer then
			break
		end
	end
	r.owner = ball.owner and ball.owner.id or "-"
	r.x, r.z = round(ball.pos.X), round(ball.pos.Z)
	r.defence = round(defender.pos.Z)
	if ball.owner then
		local receiver = ball.owner
		r.relative = round((ball.vel - receiver.vel).Magnitude)
		advance(8)
		r.held = ball.owner == receiver
	end
	return r
end
for _, d in { 8, 21, 36, 49 } do
	for _, p in { 0.16, 0.86 } do
		setup()
		near.pos = vec(d, 0)
		play("feet" .. d .. "p" .. math.round(100 * p), "pass", p)
	end
end
for _, p in { 0.16, 0.84 } do
	setup()
	near.pos, far.pos = vec(12, 2.4), vec(32, -2.5)
	play("choice" .. math.round(100 * p), "pass", p)
end
setup()
near.pos, far.pos, defender.pos = vec(21, 0), vec(21, -7), vec(11, 0)
play("screen", "pass", 0.32)
setup()
near.pos, far.pos = vec(13, 0), vec(25, 6)
far.vel, far.intent = vec(12), vec(1)
play("run", "through", 0.55)
for _, sign in { -1, 1 } do
	setup()
	near.pos, near.vel, near.intent = vec(26, 3 * sign), vec(0, 10 * sign), vec(0, sign)
	play("moving" .. sign, "pass", 0.33, vec(26, 3 * sign).Unit)
	setup()
	near.pos, near.vel, near.intent = vec(25, 6 * sign), vec(10, 4 * sign), vec(1, 0.4).Unit
	play("through" .. sign, "through", 0.48, vec(25, 6 * sign).Unit)
end
for level = 1, 3 do
	setup()
	near.pos = vec(24, 7)
	play("assistance" .. level, "pass", 0.34, vec(1), level)
end
setup()
near.pos = vec(12, 34)
play("space", "pass", 0.40, vec(1))
setup()
near.pos = vec(49, 12)
play("aerial", "cross", 0.64, vec(49, 12).Unit)
for _, z in { 0, 3, 3.8, 11 } do
	setup()
	near.pos, defender.pos = vec(32), vec(16, z)
	defender.face = vec(0, -1)
	play("block" .. z, "pass", 0.38, vec(1), 2, true)
end
setup()
near.pos = vec(10)
play("chip", "cross", 0.35, vec(1))
setup()
near.pos, far.pos = vec(13), vec(36)
play("aligned", "pass", 0.84, vec(1))
setup()
near.pos, far.pos = vec(21, 6), vec(27)
for i = 3, 11 do
	match.away[i].pos = vec(-i * 4, 42)
end
match.away[2].pos = vec(24, 16)
play("onside", "pass", 0.60, vec(1))
setup()
near.pos, far.pos = vec(19), vec(19, -16)
match:action("pass", 0.3, vec(1), 2)
advance(3)
local incoming = 0
while not ball.owner and ball.pos.X < 11 and incoming < 65 do
	advance(1)
	incoming += 1
end
match:action("pass", 0.25, vec(0, -1), 2)
local chain = { queued = match.nextKick ~= nil }
local hit = 0
for tick = 1, 65 do
	advance(1)
	if ball.lastTouch == near and not ball.owner and hit == 0 then
		hit = tick
	end
	if ball.owner == far then
		break
	end
end
chain.releasedAt = hit
chain.completed = ball.owner == far
results.chain = chain
-- Move away from the flight with a fresh command. An unattended ball must
-- keep the same path even if the player changes course.
setup()
near.pos = vec(35)
match:action("pass", 0.46, vec(1), 2)
advance(3)
local loose = ball.new()
loose.pos, loose.vel, loose.spin, loose.aerialRoll = ball.pos, ball.vel, ball.spin, ball.aerialRoll
local maxError = 0
for _ = 1, 52 do
	match.input, match.inputAt = vec(0, -1), match.time
	advance(1)
	loose:step({}, match.time, dt)
	maxError = math.max(maxError, (ball.pos - loose.pos).Magnitude)
end
results.free = { error = maxError, moved = round(near.pos.Z), loose = not ball.owner }
setup()
near.pos = vec(24)
match:action("pass", 0.29, vec(1), 2)
advance(3)
for _ = 1, 50 do
	if (ball.pos - near.pos).Magnitude < 10 then
		break
	end
	advance(1)
end
match:action("pass", 0.36, vec(-1), 2)
local ordered = match.nextKick ~= nil
defender.pos = ball.pos + vec(2.2)
advance(25)
results.denied = {
	ordered = ordered,
	cleared = not match.pendingKick and not match.nextKick,
	intercepted = ball.owner == defender,
}
local grid = {}
local lanes = {}
local main = results
results = grid
for _, d in { 10, 17, 25, 32, 41, 49, 54, 64, 70 } do
	for _, p in { 0.18, 0.52, 0.86 } do
		for _, kind in { "cross", "through", "pass" } do
			setup()
			near.pos = vec(d, 0)
			play(kind .. d .. "p" .. math.floor(p * 100), kind, p)
		end
	end
end
results = lanes
for _, x in { 11, 16, 19, 23, 26 } do
	for _, z in { 2, 2.4, 2.8, 3, 3.2, 3.5, 3.8, 4, 4.4, 5, 6, 7, 9 } do
		setup()
		near.pos, defender.pos = vec(32), vec(x, z)
		defender.face = vec(0, -1)
		play(x .. "z" .. z, "pass", 0.38, vec(1), 2, true)
	end
end
local function summary(records)
	local counts = { attempts = 0, targeted = 0, held = 0, intercepted = 0 }
	for _, r in records do
		counts.attempts += 1
		if r.target ~= "-" then
			counts.targeted += 1
			if r.held and r.target == r.owner then
				counts.held += 1
			end
		end
		if r.owner == defender.id then
			counts.intercepted += 1
		end
	end
	return counts
end
results = main
results.delivery = summary(grid)
results.interceptions = summary(lanes)
folder:Destroy()
ballPart:Destroy()
if Constants.Passing then
	assert(
		results.choice16.owner == near.id and results.choice84.owner == far.id and results.aligned.owner == far.id,
		"Échelonnement"
	)
	assert(results.onside.owner == near.id and results.screen.owner == far.id, "Lignes de passe")
	assert(results.space.target == "-" and math.abs(results.space.angle) < 2, "Direction libre")
	assert(
		results.assistance1.angle < results.assistance2.angle
			and results.assistance2.angle < results.assistance3.angle,
		"Assistance"
	)
	assert(
		results.feet36p86.t < results.feet36p16.t and results.feet49p86.held and results.feet49p16.target == "-",
		"Dosage"
	)
	assert(
		results.moving1.held and results["moving-1"].held and results.run.owner == far.id and results.run.x > 30,
		"Appels"
	)
	assert(
		results.through1.x > 30
			and results["through-1"].x > 30
			and results.through1.held
			and results["through-1"].held,
		"Profondeur"
	)
	assert(results.block3.owner == defender.id and results.block11.owner == near.id, "Anticipation")
	assert(
		results.aerial.held and results.chip.held and results.aerial.height > results.chip.height,
		"Réception aérienne"
	)
	assert(
		chain.queued
			and chain.completed
			and hit > 0
			and results.denied.ordered
			and results.denied.intercepted
			and results.denied.cleared,
		"Relais"
	)
	assert(
		results.free.loose and results.free.moved < -5 and maxError < 0.001,
		"Le ballon ne suit pas le partenaire"
	)
	assert(
		results.delivery.targeted >= 55 and results.delivery.held == results.delivery.targeted,
		"Réceptions sans opposition"
	)
end
return results
