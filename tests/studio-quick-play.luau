-- Run in Studio's Server DataModel. No changes to the live match or profile.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local step = require(game.ReplicatedStorage.PleinAxe.Constants).Match.Step
local folder = Instance.new("Folder")
local ballPart = Instance.new("Part")
local match = Match.new({ footballers = folder, ball = ballPart })
local function advance(frames)
	for _ = 1, frames do
		match:step(step)
	end
end
match:start({
	home = 1,
	away = 2,
	homeKit = 2,
	awayKit = 1,
	formation = "4-3-3",
	tactic = "Attack",
	mode = "Match",
	width = 3,
	depth = 2,
	press = 1,
	duration = 1,
	difficulty = 2,
})
local ball = match.ball
local taker = match.restart.taker
advance(math.ceil((match.restart.readyAt - match.time) / step) + 1)
match:action("pass", 0, Vector3.zero, 2)
advance(38)
assert(
	match.phase == "Playing" and ball.owner and ball.owner ~= taker and ball.owner == match.selected,
	"Une passe courte doit atteindre le soutien au centre"
)
local receiver, from = match.home[11], match.home[10]
local function feed(x, speed)
	match:clearInput()
	match:cancelKick()
	match.aiTime = match.time + 4
	for i, a in match.actors do
		a.pos = Vector3.new(-70 + 5 * i, 0, 45)
		a.face, a.vel, a.intent = Vector3.xAxis, Vector3.zero, Vector3.zero
		a.kickAt, a.stunUntil, a.actionEnd = 0, 0, nil
	end
	receiver.pos, from.pos = Vector3.zero, Vector3.xAxis * 17
	ball:reset(Vector3.new(x, 0, 0))
	ball:release(from, -Vector3.xAxis * speed, match.time, 0)
	match.reception = { from = from, target = receiver, side = "H", untilTime = match.time + 3 }
	match:select(receiver, 2)
end
for _, kind in { "pass", "shoot" } do
	feed(5.5, 26)
	match:action(kind, 0.45, Vector3.xAxis, 2)
	assert(match.nextKick and not match.pendingKick, kind .. " doit attendre")
	advance(17)
	assert(
		not match.nextKick and ball.lastTouch == receiver and not ball.owner and ball.vel.X > 10,
		kind .. " doit partir une seule fois"
	)
end
for _, cancel in { "expiry", "switch", "reset", "intercept" } do
	feed(8.7, 22)
	match:action("shoot", 0.6, Vector3.xAxis, 2)
	assert(match.nextKick, "Ordre anticipé absent avant " .. cancel)
	if cancel == "switch" then
		match:select(from, 1)
	elseif cancel == "reset" then
		ball:reset(Vector3.xAxis * 2)
	elseif cancel == "intercept" then
		ball:take(match.away[2], match.time)
	end
	advance(14)
	assert(not match.nextKick and not match.pendingKick and (receiver.kickAt or 0) <= match.time, cancel)
end
folder:Destroy()
ballPart:Destroy()
return "Engagement court, deux frappes en première intention et quatre annulations vérifiés"
