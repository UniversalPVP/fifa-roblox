-- Execute in the Server DataModel of a PLEIN AXE playtest.
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Match = require(Server.Match)
local Restarts = require(Server.Restarts)
local footballers = Instance.new("Folder")
local ballPart = Instance.new("Part")
local match = Match.new({ footballers = footballers, ball = ballPart })
local options = {
	home = 1,
	away = 2,
	homeKit = 2,
	awayKit = 1,
	formation = "4-4-2",
	tactic = "Attack",
	mode = "Match",
	width = 3,
	depth = 2,
	press = 1,
	duration = 1,
	presentation = true,
	difficulty = 2,
}

local X, Z = Vector3.xAxis, Vector3.zAxis

match:start(options)
match:clearScene()
local results = {}
for key, p in
	{
		Corner = X * 104 + Z * 67.1,
		FreeKick = X * 70,
		Touch = X * 31 + Z * 68,
		GoalKick = -X * 95 + Z * 7,
		Offside = -X * 58 + Z * 18,
	}
do
	match:resetPositions()
	match.ball:reset(p)
	match:queueRestart(key, "H", p, 0.46)
	local r = match.restart
	local minGap = 999
	local maxSpeed = 0
	local pair
	for i = 0, 30 do
		local t = match.time + (r.readyAt - match.time) * i / 30
		local positions = {}
		for j, a in match.actors do
			local pos, _, vel = Restarts.actorPose(r, a, t)
			maxSpeed = math.max(maxSpeed, vel and vel.Magnitude or 0)
			pos = pos or a.pos
			for k, other in positions do
				local dist = (pos - other).Magnitude
				if dist < minGap then
					minGap, pair = dist, { j, k, i }
				end
			end
			positions[j] = pos
		end
	end
	results[key] = { minimumGap = minGap, maximumSpeed = maxSpeed, pair = pair }
end
footballers:Destroy()
ballPart:Destroy()
return results
