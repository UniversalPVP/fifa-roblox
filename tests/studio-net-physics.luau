-- Run on the Studio server. Uses independent balls, never the active match.
local shared = game:GetService("ReplicatedStorage").PleinAxe
local Ball = require(game:GetService("ServerScriptService").PleinAxeServer.Ball)
local constants = require(shared.Constants)
local net = require(shared.GoalNet)
local field, tune, dt = constants.Field, constants.Ball, constants.Match.Step
local v = Vector3.new
local b = Ball.new()
local function shot(side, speed, z, lateral, height, lift)
	b:reset(Vector3.zero)
	b.pos = v(side * (field.HalfLength + tune.Radius + 0.001), height, z)
	b.vel = v(side * speed, lift, lateral)
	local first
	for i = 1, math.ceil(1.55 / dt) do
		b:stepGoal(side, i * dt, dt)
		if b.pocket then
			first = first or b.pocket
			assert(b.pocket == first, "Un seul impact par but")
		end
	end
	assert(first and net.pulse(first.age) == 0, "Le filet revient au repos")
	assert(first.velocity:Dot(first.normal) < 0 and first.normal:Dot(first.delta) < 0, "Direction de la poche")
	assert(b.pos.Y >= tune.Radius - 0.001, "Pelouse")
	assert(math.abs(first.at.X) > field.HalfLength, "Impact derrière la ligne")
	b:reset(Vector3.zero)
	assert(not b.pocket, "Réinitialisation de la poche")
	return first
end
for _, side in { -1, 1 } do
	local low = shot(side, 45, 0, 0, 4, 0)
	local fast = shot(side, 99, 0, 0, 4, 0)
	assert(fast.delta.Magnitude > 1.8 * low.delta.Magnitude and fast.delta.X * side > 0, "Force et sens")
	assert(
		math.abs(math.abs(fast.at.X) + fast.at.Y * net.slope - field.HalfLength - field.GoalDepth) < 0.01,
		"Profondeur du fond"
	)
	assert(shot(side, 71, 10, 37, 2, 0).normal.Z < -0.99, "Joue droite")
	assert(shot(side, 80, -10, -35, 2, 0).normal.Z > 0.99, "Joue gauche")
	assert(shot(side, 69, 0, 0, 6.6, 22).normal.Y < -0.95, "Toit")
end
assert(net.pulse(0) == 0 and net.pulse(0.108) > 0.98 and net.pulse(0.30) < 0, "Amortissement")
local function bounce(spin)
	b:release(nil, v(25, -19, 0), 0, spin)
	b:land()
	assert(
		b.vel.Y > 0 and b.vel.Y < 19 and math.abs(b.pos.Y - tune.Radius) < 0.0001 and b.vel.X < 25,
		"Énergie au rebond"
	)
	return b.vel.Z
end
assert(bounce(-18) * bounce(18) < 0, "Effet latéral")
local actor = { vel = Vector3.zero, pos = Vector3.zero, face = Vector3.xAxis }
b:reset(v(3, 0, 0))
b:take(actor, 0)
b:moveOwned(1, dt)
assert(not b.owner and b.vel.Magnitude == 0, "Pas de rappel à distance")
return true
