local Shared = game.ReplicatedStorage.PleinAxe
local Server = game.ServerScriptService.PleinAxeServer
local Constants = require(Shared.Constants)
local Config = require(Shared.Config)
local Footballers = require(Server.Footballers)
local Ball = require(Server.Ball)
local dt = Constants.Match.Step
local results = {}
for _, angle in { 0, 90, 135, 180 } do
	local kept = 0
	local worst, back, stop = 0, 0, 0
	for s = 60, 77 do
		local a = Config.newTeam("H", 1, 1, "4-3-3")[11]
		a.pos, a.face, a.vel, a.stamina, a.matchPace =
			Vector3.zero, Vector3.xAxis, Vector3.zero, 1, Constants.Player.MatchPace
		local b = Ball.new()
		b:reset(Vector3.new(0.94, 0, 0))
		b:take(a, 0)
		local d = if angle == 0
			then Vector3.zero
			else Vector3.new(math.cos(math.rad(angle)), 0, -math.sin(math.rad(angle)))
		local peak = 0
		local loss = false
		local turned = false
		local start
		for i = 1, s + 45 do
			a.sprint = i <= s
			a.intent = if i <= s then Vector3.xAxis else d
			Footballers.move(a, dt, i * dt, b.owner == a)
			b:step({}, i * dt, dt)
			if i == s then
				start = a.pos
			end
			if i > s then
				local gap = (b.pos - a.pos).Magnitude
				peak = math.max(gap, peak)
				if not b.owner then
					loss = true
				end
				if not turned and a.vel.X < 0.01 then
					turned = true
					back = math.max(back, (i - s) * dt)
					stop = math.max(stop, (a.pos - start).X)
				end
			end
		end
		if not loss then
			kept += 1
		end
		worst = math.max(worst, peak)
	end
	assert(kept == 18, "Perte en terrain libre")
	results[tostring(angle)] = { peak = worst, kept = kept, stop = stop, back = back }
end
return results
