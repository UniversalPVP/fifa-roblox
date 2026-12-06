-- Execute in the Server DataModel of a PLEIN AXE playtest.
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Match = require(Server.Match)
local Rules = require(Server.Rules)
local footballers = Instance.new("Folder")
local ballPart = Instance.new("Part")
local match = Match.new({ footballers = footballers, ball = ballPart })
local passed = {}

local function check(name: string, value)
	assert(value, name)
	table.insert(passed, name)
end

local function advance(count: number)
	for _ = 1, count do
		match:step(1 / 60)
	end
end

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
	difficulty = 2,
}
match:start(options)
check("22 joueurs au coup d’envoi", #footballers:GetChildren() == 22 and match.phase == "Kickoff")
advance(71)
check("possession domicile au coup d’envoi", match.phase == "Playing" and match.ball.owner == match.selected)
local player = match.selected
local old = player.pos
match.input, match.inputAt, match.sprint = Vector3.xAxis, match.time, true
advance(15)
check("déplacement et endurance", player.pos.X > old.X + 0.6 and player.stamina < 1)

local teammate = match.home[8]
teammate.pos, teammate.vel = player.pos + Vector3.new(10, 0, 3), Vector3.zero
check("passe validée", match:performKick(player, "pass", 0.35, Vector3.xAxis, teammate, 3))
check("passage du contrôle au destinataire", match.selected == teammate and match.ball.owner == nil)
match:changePlayer(Vector3.zAxis)
check("changement manuel", match.selected ~= teammate)

match.liveRestart = nil
local eligible = match.home[2]
local advanced = match.home[11]
player.pos = Vector3.new(12, 0, 0)
eligible.pos = Vector3.new(20, 0, 0)
advanced.pos = Vector3.new(70, 0, 0)
for _, opponent in match.away do
	opponent.pos = Vector3.new(if opponent.keeper then 97 else 51, 0, opponent.pos.Z)
end
local marked = Rules.offsideList(player, match.home, match.away, 12, 1)
check("ligne du hors-jeu au départ de la passe", marked[advanced] and not marked[eligible])
local penalty, spot = Rules.foulRestart(Vector3.new(94, 0, 38), 1)
local freeKick = Rules.foulRestart(Vector3.new(94, 0, 44), 1)
check("limites latérales du penalty", penalty == "Penalty" and spot.X == 83 and freeKick == "FreeKick")

local keeper = match.home[1]
match.ball.pos = keeper.pos + Vector3.new(5, 2, 0)
match.ball.vel = Vector3.new(-38, 0, 0)
match.shotSide = "A"
check(
	"ballon capté par le gardien",
	match:performSave(keeper, true) and match.ball.owner == keeper and match.stats.saves[1] == 1
)

match.offside = nil
match.ball.owner = nil
match.ball.pos, match.ball.vel = Vector3.new(105.5, 1.05, 0), Vector3.new(102, 0, 0)
advance(1)
check("but et score", match.phase == "Goal" and match.score[1] == 1)
advance(160)
check("coup d’envoi après but", match.phase == "Kickoff" and match.restart.side == "A")
advance(72)

match.ball.owner = nil
match.ball.pos, match.ball.vel = Vector3.new(40, 1.05, 68.7), Vector3.new(0, 0, 70)
match.ball.lastTouch = match.away[7]
advance(1)
check(
	"touche remise à l’adversaire du dernier contact",
	match.phase == "Restart" and match.restart.kind == "Touch" and match.restart.side == "H"
)
local corner, cornerSide = Rules.boundary(Vector3.new(105, 1.05, 23), Vector3.new(107, 1.05, 23), "A", "H")
local goalKick, goalKickSide = Rules.boundary(Vector3.new(105, 1.05, 23), Vector3.new(107, 1.05, 23), "H", "H")
check(
	"corner et six mètres",
	corner == "Corner" and cornerSide == "H" and goalKick == "GoalKick" and goalKickSide == "A"
)

advance(68)
match.clock = 2699.98
advance(1)
check("mi-temps au chronomètre", match.phase == "Halftime" and match.clock == 2700)
match:pause()
local time = match.time
advance(5)
check("pause sans avance de simulation", match.phase == "Paused" and match.time == time)
match:resume()
advance(272)
check(
	"inversion des côtés en deuxième mi-temps",
	match.half == 2 and match.attackDir("H") == -1 and match.home[1].base.X > 0
)
advance(75)
match.clock = 5399.98
advance(1)
check("fin du match", match.phase == "Fulltime" and match.clock == 5400)
match:menu()
match:start(options)
check(
	"relance sans redémarrage du serveur",
	match.phase == "Kickoff" and match.score[1] == 0 and #footballers:GetChildren() == 22
)
advance(71)
local passer, receiver = match.selected, match.home[2]
match.aiTime = match.time + 5
for _, actor in match.actors do
	actor.pos = Vector3.new(if actor.side == "H" then -48 else 68, 0, (actor.index - 6) * 7)
	actor.vel, actor.intent = Vector3.zero, Vector3.zero
end
passer.pos, passer.face = Vector3.new(10, 0, 0), Vector3.xAxis
receiver.pos, receiver.vel, receiver.intent = Vector3.new(21, 0, 5), Vector3.zero, Vector3.zero
match.ball:reset(Vector3.new(11.55, 0, 0))
match.ball:take(passer, match.time)
check(
	"passe assistée jouée vers un receveur",
	match:performKick(passer, "pass", 0.32, Vector3.xAxis, receiver, 2)
)
advance(54)
check(
	"réception comptée après déplacement effectif du ballon",
	match.ball.owner == receiver and match.stats.passes[1] == 1
)
local attacker = match.away[11]
local defender = match.home[2]
attacker.face = -Vector3.xAxis
attacker.pos = Vector3.new(-86, 0, 24)
defender.pos, defender.face = attacker.pos + Vector3.xAxis * 3, -Vector3.xAxis
match.ball:take(attacker, match.time)
check(
	"tacle par derrière sanctionné d’un penalty et d’un jaune",
	match:performTackle(defender, true)
		and match.restart.kind == "Penalty"
		and defender.cards == 1
		and match.stats.fouls[1] == 1
)

footballers:Destroy()
ballPart:Destroy()
return passed
