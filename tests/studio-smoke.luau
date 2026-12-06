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
match.stoppageSeconds = 92
advance(1)
check("deux minutes additionnelles annoncées", match.phase == "Playing" and match:snapshot().addedTime == 120)
match.clock = 2819.98
advance(1)
check("mi-temps à la fin du temps additionnel", match.phase == "Halftime" and match.clock == 2820)
match:pause()
local time = match.time
advance(5)
check("pause sans avance de simulation", match.phase == "Paused" and match.time == time)
match:resume()
advance(272)
check(
	"inversion des côtés en deuxième mi-temps",
	match.half == 2
		and match.attackDir("H") == -1
		and match.home[1].base.X > 0
		and match.clock == 2700
		and match:snapshot().addedTime == 0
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

match:pause()
local roster = match:snapshot().substitutions
local substitute
for _, actor in roster.bench do
	if not actor.keeper then
		substitute = actor
		break
	end
end
local starter = match.home[4]
check(
	"banc de cinq et incompatibilité gardien / joueur de champ",
	#roster.bench == 5 and not match.substitutions:request(match, match.home[1].id, substitute.id)
)
check(
	"demande de remplacement en pause",
	match.substitutions:request(match, starter.id, substitute.id)
		and #match:snapshot().substitutions.pending == 1
		and footballers:FindFirstChild(starter.id) ~= nil
)
check(
	"annulation et nouvelle demande",
	match.substitutions:cancel(match, starter.id)
		and #match:snapshot().substitutions.pending == 0
		and match.substitutions:request(match, starter.id, substitute.id)
)
match:resume()
match:beginRestart()
check(
	"le remplaçant entre à la reprise et occupe le même poste",
	#footballers:GetChildren() == 22
		and match.home[4].id == substitute.id
		and match.home[4].role == starter.role
		and footballers:FindFirstChild(starter.id) == nil
		and footballers:FindFirstChild(substitute.id) ~= nil
)
match:pause()
check(
	"un joueur sorti ne peut pas revenir",
	not match.substitutions:request(match, match.home[4].id, starter.id)
		and match:snapshot().substitutions.remaining == 4
)

local cup = table.clone(options)
cup.overtime = true
match:start(cup)
advance(71)
match.clock, match.half = 5399.98, 2
advance(1)
check("égalité en coupe à 90 minutes", match.phase == "Halftime" and match.message == "Prolongations")
advance(273)
check("première période de prolongation", match.half == 3 and match.clock == 5400 and match.attackDir("H") == 1)
advance(72)
match.clock = 6299.98
advance(1)
check("mi-temps des prolongations", match.phase == "Halftime" and match.clock == 6300)
advance(273)
check("seconde période de prolongation", match.half == 4 and match.clock == 6300 and match.attackDir("H") == -1)
advance(72)
match.clock = 7199.98
advance(1)
check(
	"égalité après prolongation déclenche les tirs au but",
	match.phase == "Shootout" and match:snapshot().shootout ~= nil
)
local shootout = match.shootout
check(
	"le tireur humain ouvre la séance",
	shootout.side == "H" and shootout.stage == "Aim" and shootout.taker == match.selected
)
match:action("shoot", 0.9, Vector3.new(0.8, 0, 0.6), 2)
check("frappe physique lancée pendant la séance", shootout.stage == "Flight" and match.ball.vel.X > 0)
advance(174)
check(
	"la tentative est comptabilisée séparément du score du match",
	#shootout.attempts[1] == 1 and match.score[1] == 0 and match.score[2] == 0 and shootout.side == "A"
)
shootout.attempts = { { true, true, true, true, true }, { true, true, true, true, true } }
shootout.score = { 5, 5 }
shootout.side = "H"
shootout:prepare(match)
shootout:result(match, true, "But", "goal")
check("la mort subite attend la réponse adverse", shootout.winner == nil)
shootout.side = "A"
shootout:prepare(match)
shootout:result(match, false, "Manqué", "whistle")
advance(81)
check(
	"la mort subite livre un vainqueur et le résultat",
	shootout.winner == "H"
		and match.phase == "Fulltime"
		and match:snapshot().shootout.score[1] == 6
		and match:snapshot().shootout.score[2] == 5
)

match:start(cup)
advance(71)
match.clock, match.half, match.score[1] = 5399.98, 2, 1
advance(1)
check("un match de coupe gagné à 90 minutes se termine", match.phase == "Fulltime" and match.score[1] == 1)

footballers:Destroy()
ballPart:Destroy()
return passed
