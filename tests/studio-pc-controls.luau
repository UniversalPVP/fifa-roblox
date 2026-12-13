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
local Shared = game.ReplicatedStorage.PleinAxe
local Controls = require(Shared.Controls)
local Preferences = require(Shared.Preferences)
local Passing = require(Server.Passing)
local results = {}
local settings = Preferences.defaults().settings
assert(settings.pcMode == Constants.Desktop.Hybrid, "Mode hybride par défaut")
for _, layout in { "AZERTY", "QWERTY" } do
	assert(Controls.preset(settings, layout), "Profil " .. layout)
	for code, action in
		{
			W = "moveUp",
			A = "moveLeft",
			D = "moveRight",
			S = "moveDown",
			Q = "cross",
			E = "through",
			R = "call",
			F = "protect",
			LeftShift = "sprint",
			Space = "switch",
			C = "pass",
			X = "shoot",
		}
	do
		assert(
			Controls.resolve(settings, "keyboard", Controls.letter(code, layout == "AZERTY")) == action,
			layout .. " " .. code
		)
	end
	for code, action in { MouseButton1 = "shoot", MouseButton2 = "pass", MouseButton3 = "cross" } do
		assert(Controls.resolve(settings, "mouse", code) == action, "Clic " .. code)
	end
	results[layout] = true
end
settings.pcMode = 2
assert(Controls.assign(settings, "keyboard", "pass", "D"))
assert(Controls.assign(settings, "mouse", "pass", "MouseButton1"))
local saved = Preferences.sanitize({ settings = settings }).settings
assert(saved.pcMode == 2 and Controls.resolve(saved, "mouse", "MouseButton2") == "shoot", "Permutation souris")
assert(
	Controls.resolve(saved, "keyboard", "D") == "pass" and Controls.resolve(saved, "keyboard", "C") == "moveRight",
	"Permutation clavier"
)
assert(
	Preferences.sanitize({ settings = { mouseAim = false } }).settings.pcMode == 1,
	"Migration des préférences"
)
results.remap = true
setup()
near.pos, far.pos = vec(11), vec(29)
assert(match:getTarget(passer, "pass", Vector3.xAxis, far.pos, 2) == far, "Destinataire sur engagement")
local function target(point, assist, expect)
	local player, aim = Passing.prepare(
		match,
		{ actor = passer, kind = "pass", cursor = point, power = 0.34, assist = assist, direction = Vector3.xAxis }
	)
	assert(player == expect, tostring(point) .. " " .. tostring(player and player.id))
	return player and player.id or tostring(aim)
end
results.near = target(near.pos, 2, near)
results.far = target(far.pos, 2, far)
results.light = target(vec(29, 3), 1, nil)
results.standard = target(vec(29, 3), 2, far)
results.strong = target(vec(29, 6), 3, far)
results.space = target(vec(-13, 10), 3, nil)
far.pos = vec(46)
results.limit = target(vec(82), 3, nil)
local turn = ball.controlTurn
ball:release(passer, vec(20), match.time)
ball:take(near, match.time)
assert(turn == ball.controlTurn, "Continuité de la passe")
ball:take(defender, match.time)
ball:take(passer, match.time)
assert(turn + 2 == ball.controlTurn, "Perte puis reprise")
results.turns = ball.controlTurn - turn
local function cut(cutLane)
	setup()
	defender.pos = vec(-11, 2.7)
	ball:reset(vec(-7, 2.7))
	ball:release(defender, vec(18), match.time)
	if cutLane then
		match:action("intercept", 0, Vector3.zero, 2)
		assert(match.interception and not ball.owner and not passer.pendingTackle, "Interception sans tacle")
	end
	local steps = 0
	repeat
		advance(1)
		steps += 1
	until ball.owner or steps >= math.ceil(0.72 / dt)
	return { owner = ball.owner and ball.owner.id or "-", moved = round(passer.pos.Z), frames = steps }
end
results.noInput = cut(false)
results.intercept = cut(true)
-- Independent of the aiming overlay. Compare real trajectories through both
-- goal planes without a goalkeeper, dispersion from Match or an extra impulse.
results.goalPlanes = {}
for _, side in { -1, 1 } do
	for _, dz in { -6, 6 } do
		for _, height in { 1.1, 5.6 } do
			local goal = Vector3.new(side * Constants.Field.HalfLength, height, dz)
			local origin = vec(goal.X - side * 24, 3)
			local axis = (goal - origin).Unit
			ball:reset(origin)
			ball:kick(passer, "shoot", 0.62, axis, match.time)
			local budget = ball.vel.Magnitude
			ball:reset(origin)
			ball:kick(passer, "shoot", 0.62, axis, match.time, nil, nil, nil, goal)
			assert(math.abs(ball.vel.Magnitude - budget) < 0.001, "Vitesse initiale modifiée")
			local crossing
			for i = 1, 90 do
				local prev = ball.pos
				ball:advanceFlight(nil, match.time + i * dt, dt)
				if (ball.pos.X - goal.X) * side >= 0 then
					crossing = prev:Lerp(ball.pos, (goal.X - prev.X) / (ball.pos.X - prev.X))
					break
				end
			end
			assert(
				crossing and math.abs(crossing.Y - height) < 0.08 and math.abs(crossing.Z - dz) < 0.4,
				tostring(goal) .. " -> " .. tostring(crossing)
			)
			table.insert(
				results.goalPlanes,
				{ side = side, z = dz, y = height, measuredZ = crossing.Z, measuredY = crossing.Y, speed = budget }
			)
		end
	end
end
folder:Destroy()
ballPart:Destroy()
assert(results.intercept.owner == passer.id and results.noInput.owner == "-", game.HttpService:JSONEncode(results))
return game.HttpService:JSONEncode(results)
