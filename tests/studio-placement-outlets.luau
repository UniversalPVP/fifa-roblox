-- Execute in the Server DataModel of a PLEIN AXE playtest.
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Match = require(Server.Match)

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

local dt = Constants.Match.Step
local X, Z = Vector3.xAxis, Vector3.zAxis

match:start(options)
match:clearScene()
local results = { outlets = 0, passed = 0, targets = {} }
for i = 1, 5 do
	match.phase = "Playing"
	match:resetPositions()
	local p = -95 * X - 7 * Z
	for _, a in match.actors do
		if not a.keeper then
			a.pos = Vector3.new(math.clamp(a.pos.X * 0.72 + p.X * 0.50, -94, 95), 0, a.pos.Z * 0.84 + p.Z * 0.17)
		end
	end
	match.home[1].pos = p + X * 4
	match.ball:reset(p)
	match:queueRestart("GoalKick", "H", p, 0.65)
	local r = match.restart
	match.time = r.readyAt + 1.23
	match:action("pass", 0.57, r.taker.face, 2)
	local tr = nil
	for _ = 1, 129 do
		match:step(dt)
		if match.ball.lastTouch and match.ball.lastTouch ~= r.taker and not tr then
			tr = match.ball.lastTouch
			results.targets[i] = tr.id
			if tr.side == r.side then
				results.outlets += 1
			end
		end
	end
	if tr and tr.side == r.side and match.phase == "Playing" then
		results.passed += 1
	end
end
footballers:Destroy()
ballPart:Destroy()
return results
