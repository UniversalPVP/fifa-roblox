local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Ball = require(Server.Ball)
local Rules = require(Server.Rules)

local field, tune, dt = Constants.Field, Constants.Ball, Constants.Match.Step
local ball = Ball.new()
local time = 0
local player = {
	id = "H01",
	side = "H",
	face = Vector3.xAxis,
	vel = Vector3.zero,
	pos = Vector3.zero,
	stats = { power = 0.72, dribble = 0.69 },
}
local defender = {
	id = "A01",
	side = "A",
	face = -Vector3.xAxis,
	vel = Vector3.zero,
	pos = Vector3.zero,
	stats = { dribble = 0.60 },
}
local function close(first: number, second: number): boolean
	return math.abs(first - second) < 0.0001
end

local function step(actors, interval: number?)
	local duration = interval or dt
	time += duration
	return ball:step(actors or {}, time, duration, Rules.boundary, "H")
end

local bend
for _, sign in { -1, 1 } do
	ball:reset(Vector3.zero)
	ball:kick(player, "cross", 0.65, Vector3.xAxis, time, "pass", sign)
	local speed = Math.planar(ball.vel).Magnitude
	for _ = 1, 35 do
		step()
	end
	assert(ball.pos.Y > 2.5 and ball.pos.Z * sign > 0.36, "Le centre courbe dans le sens demandé")
	assert(
		close(Math.planar(ball.vel).Magnitude, speed * math.exp(-tune.Drag * 35 * dt)),
		"L’effet ne crée pas de vitesse"
	)
	assert(not bend or close(ball.pos.Z, -bend), "La courbe est symétrique")
	bend = ball.pos.Z
end

for _, sign in { -1, 1 } do
	ball:reset(Vector3.new((field.HalfLength - 1.45) * sign, 0, field.GoalHalfWidth))
	ball.vel = Vector3.xAxis * (108 * sign)
	local _, _, kind = step()
	assert(not kind and ball.vel.X * sign < -45, "Le poteau précède la sortie")
end
ball:reset(Vector3.new(field.HalfLength - 1.45, 0, 0))
ball.pos += Vector3.yAxis * (field.GoalHeight - tune.Radius)
ball.vel = Vector3.xAxis * 108
local _, _, crossbarOutcome = step()
assert(not crossbarOutcome and ball.vel.X < -45, "La transversale précède la sortie")

ball:reset(Vector3.new(field.HalfLength - 1.55, 0, 0))
ball:release(player, Vector3.xAxis * 120, time)
defender.pos = Vector3.new(field.HalfLength + 1.7, 0, 0)
local _, collected, goal, side, edge = step({ defender })
assert(
	goal == "Goal" and side == "H" and not collected and ball.lastTouch == player,
	"But avant un contact derrière la ligne"
)
assert(
	close(edge.X, field.HalfLength + tune.Radius) and close(ball.pos.X, edge.X),
	"Tout le ballon a franchi la ligne"
)

ball:reset(Vector3.new(field.HalfLength - 1.38, 0, 16))
ball:release(player, Vector3.xAxis * 100, time)
defender.pos = Vector3.new(field.HalfLength - 0.67, 0, 15.23)
local _, _, corner, attacking = step({ defender }, 2 * dt)
assert(corner == "Corner" and attacking == "H" and ball.lastTouch == defender, "Déviation avant la ligne de but")

ball:reset(Vector3.new(field.HalfLength - 1.25, 0, 0))
ball.pos += Vector3.yAxis * 0.014
ball:release(player, Vector3.new(125, -11, 0), time)
local _, _, bouncedGoal = step()
assert(
	bouncedGoal == "Goal" and ball.pos.Y > tune.Radius and ball.vel.Y > 0,
	"Le rebond précède le but dans le même pas"
)

for _, sign in { -1, 1 } do
	ball:reset(Vector3.new((field.HalfLength + tune.Radius + 0.19) * sign, 0, 0))
	ball.pos += Vector3.yAxis * (1.20 - tune.Radius)
	ball.vel = Vector3.xAxis * (96 * sign)
	for _ = 1, 100 do
		time += dt
		ball:stepGoal(sign, time, dt)
		assert(ball.pos.X * sign <= field.HalfLength + field.GoalDepth, "Le filet arrête le ballon")
	end
	assert(ball.pos.X * sign >= field.HalfLength and math.abs(ball.vel.X) < 3, "Le filet amortit le rebond")
end

return true
