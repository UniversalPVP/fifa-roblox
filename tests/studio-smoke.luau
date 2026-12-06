-- Execute in the Server DataModel of a PLEIN AXE playtest.
local Server = game:GetService("ServerScriptService"):WaitForChild("PleinAxeServer")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Config = require(Shared.Config)
local Ball = require(Server.Ball)
local Footballers = require(Server.Footballers)
local Match = require(Server.Match)
local MatchScenes = require(Server.MatchScenes)
local RefereeReactions = require(Server.RefereeReactions)
local Restarts = require(Server.Restarts)
local Rules = require(Server.Rules)
local field, radius = Constants.Field, Constants.Ball.Radius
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

local function completeWindup()
	local kick = assert(match.pendingKick, "Une frappe préparée est attendue")
	advance(math.ceil((kick.at - match.time) / Constants.Match.Step - 0.00001))
end

local function reachReady()
	local restart = assert(match.restart, "Reprise attendue")
	for _ = 1, math.ceil(12 / Constants.Match.Step) do
		if match.restart ~= restart or match.time >= restart.readyAt then
			break
		end
		advance(1)
	end
	assert(match.restart == restart, "La remise en jeu doit rester réservée après l’autorisation")
	assert(match.time >= restart.readyAt, "La remise en jeu doit devenir disponible")
	return restart
end

local function takeReady()
	local restart = reachReady()
	if restart.side == "A" then
		advance(math.ceil((restart.autoAt - match.time) / Constants.Match.Step) + 1)
	else
		local move, power = Restarts.defaultKick(restart)
		match:action(if move == "throw" then "pass" else move, power, restart.taker.face, 2)
	end
	assert(match.restart == restart and match.ball.vel.Magnitude == 0, "La reprise attend le contact")
	completeWindup()
	assert(match.phase == "Playing" and match.restart == nil, "La frappe doit libérer le ballon")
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
local firstTaker = match.restart.taker
check(
	"le coup d’envoi est réservé au tireur domicile",
	firstTaker == match.selected and match.ball.owner == nil
)
check("frappe avant autorisation refusée", not match:performKick(firstTaker, "pass", 0.6, Vector3.xAxis))
takeReady()
check(
	"le premier véritable contact ouvre le jeu",
	match.ball.lastTouch == firstTaker and match.ball.vel.Magnitude > 0
)
local player = match.selected
local old = player.pos
match.input, match.inputAt, match.sprint = Vector3.xAxis, match.time, true
advance(15)
check("déplacement et endurance", player.pos.X > old.X + 0.6 and player.stamina < 1)

local teammate = match.home[8]
if teammate == player then
	teammate = match.home[9]
end
teammate.pos, teammate.vel = player.pos + Vector3.new(10, 0, 3), Vector3.zero
match.ball:reset(player.pos + Vector3.xAxis)
match.ball:take(player, match.time)
check("passe validée", match:performKick(player, "pass", 0.35, Vector3.xAxis, teammate, 3))
check("une seconde commande ne double pas la frappe", not match:performKick(player, "pass", 0.35, Vector3.xAxis))
local beforePass = match.event
advance(Constants.Match.PassWindupTicks - 1)
check(
	"la passe conserve le ballon et la sélection pendant l’armement",
	match.ball.owner == player
		and match.selected == player
		and match.event == beforePass
		and player.action == "pass"
)
completeWindup()
check("passage du contrôle au destinataire", match.selected == teammate and match.ball.owner == nil)
check(
	"le son et la pose suivent le contact",
	match.cue == "pass"
		and match.event == beforePass + 1
		and match.ball.contactKind == "pass"
		and match.ball.contactActor == player.id
		and (match.ball.contactPosition - player.actionBall).Magnitude < 0.00001
		and math.abs(match.ball.touchTime - (player.actionStart + player.actionContact)) < 0.00001
)
match:changePlayer((player.pos - teammate.pos).Unit)
check("changement manuel", match.selected ~= teammate)

do
	local players = Instance.new("Folder")
	local placeBall = Instance.new("Part")
	local sample = Match.new({ footballers = players, ball = placeBall })
	local current, trailing, runner, wide = sample.home[2], sample.home[3], sample.home[4], sample.home[5]
	sample.phase = "Playing"
	sample:select(current)
	current.pos = Vector3.zero
	trailing.pos = Vector3.new(-6, 0, 0)
	runner.pos = Vector3.new(12, 0, 3)
	wide.pos = Vector3.new(0, 0, -13)
	for _, actor in sample.home do
		actor.vel = Vector3.zero
		actor.sentOff = actor ~= current and actor ~= trailing and actor ~= runner and actor ~= wide
	end
	sample.ball:reset(Vector3.zero)
	sample.ball.vel = 32 * Vector3.xAxis
	check(
		"le marqueur vise l’intercepteur plus rapide que le joueur proche du ballon",
		sample:snapshot().nextSelected == runner.id
	)
	runner.pos, trailing.pos = trailing.pos, runner.pos
	sample:action("switch", 0, Vector3.zero, 2)
	check("le changement neutre prend le joueur affiché", sample.selected == runner)
	sample:select(current)
	sample:action("switch", 0, -Vector3.zAxis, 2)
	check("la direction choisit un joueur dans son secteur", sample.selected == wide)
	sample:select(current)
	wide.sentOff = true
	sample:action("switch", 0, -Vector3.zAxis, 2)
	check("une direction sans cible valide ne change pas de joueur", sample.selected == current)
	sample.ball:take(trailing, sample.time)
	check("l’équipier qui a le ballon est prioritaire", sample:snapshot().nextSelected == trailing.id)
	sample.phase = "Paused"
	sample:action("switch", 0, Vector3.zero, 2)
	check(
		"la pause retire le repère et interdit le changement",
		not sample:snapshot().nextSelected and sample.selected == current
	)
	players:Destroy()
	placeBall:Destroy()
end

local eligible = match.home[2]
local advanced = match.home[11]
local offsidePasser = match.home[4]
offsidePasser.pos = Vector3.new(12, 0, 0)
eligible.pos = Vector3.new(20, 0, 0)
advanced.pos = Vector3.new(70, 0, 0)
for _, opponent in match.away do
	opponent.pos = Vector3.new(if opponent.keeper then 97 else 51, 0, opponent.pos.Z)
end
local marked = Rules.offsideList(offsidePasser, match.home, match.away, 12, 1)
check("ligne du hors-jeu au départ de la passe", marked[advanced] and not marked[eligible])
local penalty, spot = Rules.foulRestart(Vector3.new(94, 0, 38), 1)
local freeKick = Rules.foulRestart(Vector3.new(94, 0, 44), 1)
check("limites latérales du penalty", penalty == "Penalty" and spot.X == 83 and freeKick == "FreeKick")

local keeper = match.home[1]
keeper.pos, keeper.face = Vector3.new(-field.HalfLength + 5, 0, 0), Vector3.xAxis
match.ball:reset(keeper.pos + Vector3.xAxis * 6)
match.ball:release(match.away[11], -Vector3.xAxis * 25, match.time)
match.ball.touchTime = match.time - 1
match.shotSide = "A"
match.aiTime = match.time + 0.4
advance(25)
check(
	"ballon capté par le gardien",
	match.ball.owner == keeper and match.stats.saves[1] == 1 and keeper.action == "saveLow"
)

match.offside = nil
match.ball.owner = nil
match.ball.pos, match.ball.vel = Vector3.new(field.HalfLength + radius - 0.1, radius, 0), Vector3.new(102, 0, 0)
advance(1)
check("but et score", match.phase == "Goal" and match.score[1] == 1)
advance(math.ceil((match.phaseAt - match.time) / Constants.Match.Step) + 1)
check("coup d’envoi après but", match.phase == "Kickoff" and match.restart.side == "A")
takeReady()

match.ball.owner = nil
match.ball.pos, match.ball.vel = Vector3.new(40, radius, field.HalfWidth + radius - 0.1), Vector3.new(0, 0, 70)
match.ball.lastTouch = match.away[7]
advance(1)
check(
	"touche remise à l’adversaire du dernier contact",
	match.phase == "ThrowIn" and match.restart.kind == "Touch" and match.restart.side == "H"
)
local corner, cornerSide = Rules.boundary(
	Vector3.new(field.HalfLength, radius, 23),
	Vector3.new(field.HalfLength + radius + 1, radius, 23),
	"A",
	"H"
)
local goalKick, goalKickSide = Rules.boundary(
	Vector3.new(field.HalfLength, radius, 23),
	Vector3.new(field.HalfLength + radius + 1, radius, 23),
	"H",
	"H"
)
check(
	"corner et six mètres",
	corner == "Corner" and cornerSide == "H" and goalKick == "GoalKick" and goalKickSide == "A"
)

takeReady()
match.clock = 2699.98
match.stoppageSeconds = 92
advance(1)
check("deux minutes additionnelles annoncées", match.phase == "Playing" and match:snapshot().addedTime == 120)
match.clock = 2819.98
match:queueRestart("Touch", "H", Vector3.new(12, 0, field.HalfWidth), 1.1)
advance(1)
check("le pas réel d’une touche ne traverse pas prématurément la limite", match.phase == "ThrowIn")
advance(1)
check(
	"mi-temps pendant une touche à la fin du temps additionnel",
	match.phase == "Halftime" and match.clock == 2820 and match.restart == nil
)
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
takeReady()
match.clock = 5399.98
advance(1)
check("fin du match", match.phase == "Fulltime" and match.clock == 5400)
match:menu()
match:start(options)
check(
	"relance sans redémarrage du serveur",
	match.phase == "Kickoff" and match.score[1] == 0 and #footballers:GetChildren() == 22
)
takeReady()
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
check(
	"la réception amortie conserve le pied et le point réellement touchés",
	receiver.receiveContact
		and receiver.receiveContact.kind == "receive"
		and math.abs(receiver.receiveContact.foot) == 1
		and receiver.receiveContact.position.Y <= Constants.Ball.ControlHeight
)
local attacker = match.away[11]
local defender = match.home[2]
attacker.face = -Vector3.xAxis
attacker.pos = Vector3.new(-86, 0, 24)
match.ball:reset(attacker.pos + attacker.face)
match.ball:take(attacker, match.time)
local distant = match.home[3]
distant.pos, distant.face = attacker.pos + Vector3.xAxis * 7, -Vector3.xAxis
assert(match:performTackle(distant, true))
advance(Constants.Match.SlidingTackleWindupTicks)
check(
	"une glissade hors de portée laisse jouer sans faute",
	match.ball.owner == attacker and match.stats.fouls[1] == 0
)
defender.pos, defender.face = attacker.pos + Vector3.xAxis * 3, -Vector3.xAxis
check(
	"le tacle amorce son geste avant tout contact",
	match:performTackle(defender, true) and match.phase == "Playing" and defender.cards == 0
)
advance(Constants.Match.SlidingTackleWindupTicks)
check(
	"tacle par derrière sanctionné d’un penalty et d’un jaune",
	match.phase == "Penalty"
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
takeReady()
match.clock, match.half = 5399.98, 2
advance(1)
check("égalité en coupe à 90 minutes", match.phase == "Halftime" and match.message == "Prolongations")
advance(273)
check("première période de prolongation", match.half == 3 and match.clock == 5400 and match.attackDir("H") == 1)
takeReady()
match.clock = 6299.98
advance(1)
check("mi-temps des prolongations", match.phase == "Halftime" and match.clock == 6300)
advance(273)
check("seconde période de prolongation", match.half == 4 and match.clock == 6300 and match.attackDir("H") == -1)
takeReady()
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
local strikeEvent = match.event
advance(Constants.SetPiece.PenaltyRunupTicks - 1)
check(
	"le ballon immobile attend le contact du tireur",
	match.ball.vel.Magnitude == 0 and match.event == strikeEvent
)
advance(1)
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
takeReady()
match.clock, match.half, match.score[1] = 5399.98, 2, 1
advance(1)
check("un match de coupe gagné à 90 minutes se termine", match.phase == "Fulltime" and match.score[1] == 1)

match:start(options)
local restartScenarios = {
	{ kind = "Kickoff", phase = "Kickoff", point = Vector3.zero, action = "pass" },
	{ kind = "GoalKick", phase = "GoalKick", point = Vector3.new(-field.HalfLength + 7, 0, 7), action = "clear" },
	{ kind = "Touch", phase = "ThrowIn", point = Vector3.new(19, 0, field.HalfWidth), action = "pass" },
	{
		kind = "Corner",
		phase = "Corner",
		point = Vector3.new(field.HalfLength - 1, 0, -field.HalfWidth + 1),
		action = "cross",
	},
	{ kind = "FreeKick", phase = "FreeKick", point = Vector3.new(56, 0, 9), action = "shoot" },
	{ kind = "Offside", phase = "FreeKick", point = Vector3.new(-26, 0, 8), action = "pass" },
	{
		kind = "Penalty",
		phase = "Penalty",
		point = Vector3.new(field.HalfLength - field.PenaltyDistance, 0, 0),
		action = "shoot",
	},
}
local areaFront = field.HalfLength - field.PenaltyDepth
for _, scenario in restartScenarios do
	local name = scenario.kind
	local point = scenario.point
	for index, athlete in match.away do
		athlete.pos = point + Vector3.new(0, 0, (index - 6) * 0.21)
	end
	match:queueRestart(name, "H", point, 0.2)
	local state = match:snapshot()
	check(
		name .. " possède une phase et un tireur désigné",
		state.phase == scenario.phase
			and state.restart.canTake
			and not state.restart.ready
			and state.restart.takerId == match.selected.id
	)
	local restart = reachReady()
	check(
		name .. " reste fermé après autorisation",
		match:snapshot().restart.ready and match.ball.vel.Magnitude == 0 and match.ball.owner == nil
	)
	for _, athlete in match.actors do
		if athlete == restart.taker then
			continue
		end
		local distance = (athlete.pos - point).Magnitude
		if name == "Kickoff" then
			assert(athlete.pos.X * match.attackDir(athlete.side) <= 0, "Joueur dans la moitié adverse")
			assert(athlete.side == "H" or distance >= field.CenterCircleRadius, "Adversaire dans le rond central")
		elseif name == "Penalty" then
			if athlete == match.away[1] then
				assert(
					math.abs(athlete.pos.X - field.HalfLength) < 0.5 and athlete.pos.Z == 0,
					"Gardien hors de la ligne"
				)
			else
				assert(
					athlete.pos.X < areaFront and distance >= field.CenterCircleRadius,
					"Joueur trop près du penalty"
				)
			end
		elseif athlete.side == "A" then
			if name == "GoalKick" then
				assert(
					-athlete.pos.X < areaFront or math.abs(athlete.pos.Z) > field.PenaltyHalfWidth,
					"Adversaire dans la surface au six mètres"
				)
			else
				local minimum = if name == "Touch"
					then Constants.Match.ThrowInDistance
					else field.CenterCircleRadius
				assert(distance >= minimum, "Adversaire trop près de la remise en jeu")
			end
		end
	end
	local opponent = match.away[5]
	local originalPosition = opponent.pos
	local originalBall = match.ball.pos
	check(
		name .. " interdit toute intervention adverse",
		not match:performKick(opponent, scenario.action, 1, Vector3.xAxis)
			and not match:performTackle(opponent, true)
			and not match:performSave(match.away[1], true)
	)
	match.input, match.inputAt, match.sprint = Vector3.xAxis, match.time, true
	opponent.intent, opponent.sprint = point - opponent.pos, true
	advance(180)
	check(
		name .. " préserve les positions et le ballon pendant l’attente",
		match.restart == restart
			and (opponent.pos - originalPosition).Magnitude < 0.001
			and (match.ball.pos - originalBall).Magnitude < 0.001
			and match.ball.owner == nil
	)
	match:action(scenario.action, 0.55, restart.taker.face, 2)
	completeWindup()
	check(
		name .. " libère le ballon après la bonne action",
		match.phase == "Playing"
			and match.restart == nil
			and match.ball.lastTouch == restart.taker
			and match.ball.vel.Magnitude > 0
	)
end

match:queueRestart("Penalty", "H", Vector3.new(field.HalfLength - field.PenaltyDistance, 0, 0), 0.15)
local timed = reachReady()
match:action("pass", 1, Vector3.xAxis, 2)
check("une passe ne remplace pas un penalty", match.restart == timed and match.ball.vel.Magnitude == 0)
match:pause()
local pausedAt = match.time
advance(120)
check("la pause suspend le délai de reprise automatique", match.time == pausedAt and match.restart == timed)
match:resume()
local deadline = timed.autoAt + (Constants.SetPiece.PenaltyRunupTicks + 2) * Constants.Match.Step
while match.restart == timed and match.time < deadline do
	advance(1)
end
check(
	"le délai expire sur un tir autorisé sans laisser intervenir l’adversaire",
	match.restart == nil and match.phase == "Playing" and match.ball.lastTouch == timed.taker
)

local movement = table.clone(options)
movement.mode, movement.drill = "Academy", "movement"
match:start(movement)
check(
	"académie isolée du match et du chronomètre",
	#match.actors == 1
		and #footballers:GetChildren() == 1
		and match:snapshot().academy.id == "movement"
		and match.phase == "Playing"
)
for _ = 1, 600 do
	if match.academy.phase ~= "Active" then
		break
	end
	local offset = match.academy.zone - match.selected.pos
	match.input, match.inputAt = if offset.Magnitude > 0.001 then offset.Unit else Vector3.zero, match.time
	advance(1)
end
local result = match:snapshot().academy
check(
	"parcours physique terminé avec une médaille et un record",
	result.phase == "Completed"
		and result.progress == result.target
		and result.medal == "gold"
		and result.record.time > 0
		and match.clock == 0
)
local recordTime = result.record.time
match:start(movement)
local retry = match:snapshot().academy
check(
	"relance d’exercice avec progression remise à zéro et record conservé",
	retry.phase == "Active" and retry.progress == 0 and retry.record.time == recordTime
)

local free = table.clone(options)
free.mode, free.drill = "FreeArena", "free"
match:start(free)
check(
	"arène libre avec un seul élève et un gardien",
	match:snapshot().academy.free
		and #match.actors == 2
		and match.away[1].keeper
		and #footballers:GetChildren() == 2
)
advance(180)
check("arène libre sans limite de temps", match:snapshot().academy.remaining == nil and match.clock == 0)
match:menu()
check(
	"retour au menu avec effectif complet",
	match.phase == "Menu"
		and #footballers:GetChildren() == 22
		and match:snapshot().records.movement.time == recordTime
)

local passing = table.clone(options)
passing.mode, passing.drill = "Academy", "short_pass"
match:start(passing)
for _ = 1, match.academy.definition.target do
	local direction = (match.academy.partner.pos - match.ball.pos).Unit
	match:action("pass", 0.63, direction, 3)
	advance(115)
end
check(
	"l’exercice de passe valide les réceptions réelles",
	match.academy.phase == "Completed" and match.academy.progress == 3 and match:snapshot().academy.record ~= nil
)

local shooting = table.clone(options)
shooting.mode, shooting.drill = "Academy", "power_shot"
match:start(shooting)
match:action("shoot", 0.95, Vector3.xAxis, 2)
completeWindup()
check(
	"un tir trop chargé ne valide pas l’exercice de dosage",
	match.academy.faults == 1 and match.academy.progress == 0
)
advance(55)
for _ = 1, match.academy.definition.target do
	local goal = Vector3.new(field.HalfLength, 0, match.academy.goalZ * 1.6)
	match:action("shoot", 0.59, (goal - match.ball.pos).Unit, 1)
	advance(110)
end
check("jeu de tirs dosés et visés terminé", match.academy.phase == "Completed" and match.academy.progress == 2)

local defense = table.clone(options)
defense.mode, defense.drill = "Academy", "shield"
match:start(defense)
local shield = match.academy
local rival = shield.rival
local start = rival.pos
match.ball:reset(start - Vector3.xAxis * 6)
advance(18)
check(
	"le défenseur poursuit le ballon libre à l’opposé du joueur",
	rival.pos.X < start.X - 1 and (shield.lead.pos - rival.pos).Magnitude > (shield.lead.pos - start).Magnitude
)
advance(50)
check("le défenseur reprend le ballon libre et la tentative se réinitialise", shield.faults == 1)
match:start(defense)
for _ = 1, 330 do
	match.inputAt, match.protect = match.time, true
	advance(1)
end
check(
	"la protection compte trois secondes et se termine sans quitter le rond",
	match.academy.phase == "Completed" and match:snapshot().academy.held == 3
)

defense.drill = "sliding"
match:start(defense)
local sliding = match.academy
for _ = 1, 2 do
	sliding.lead.pos = sliding.rival.pos - sliding.rival.face * 3
	match:action("slide", 0, sliding.rival.face, 2)
	advance(Constants.Match.SlidingTackleWindupTicks + 52)
end
check(
	"deux tacles fautifs n’expulsent pas le seul joueur de l’exercice",
	sliding.faults == 2 and match.selected == sliding.lead and not sliding.lead.sentOff
)
sliding.lead.pos = sliding.rival.pos + sliding.rival.face * 3.2
match.ball.pos = sliding.rival.pos + sliding.rival.face + Vector3.yAxis * radius
match:action("slide", 0, -sliding.rival.face, 2)
advance(Constants.Match.SlidingTackleWindupTicks)
check("le tacle glissé correct valide la tentative après deux fautes", sliding.progress == 1)

defense.drill = "intercept"
match:start(defense)
match.ball:reset(match.selected.pos)
match.ball:take(match.selected, match.time)
advance(1)
check("une récupération avant la passe ne compte pas comme interception", match.academy.faults == 1)
match:start(defense)
for _ = 1, 295 do
	local delta = match.academy.zone - match.selected.pos
	match.input, match.inputAt = if delta.Magnitude > 0.6 then delta.Unit else Vector3.zero, match.time
	advance(1)
	if match.academy.progress > 0 then
		break
	end
end
check("le placement sur la trajectoire intercepte la passe réellement jouée", match.academy.progress == 1)

passing.drill = "through"
match:start(passing)
local through = match.academy
local runner = through.expectedReceiver
match.ball.pos = runner.pos + Vector3.yAxis * radius
through.flight = { started = match.time - 0.3, start = match.ball.pos, peak = 0 }
through:checkFlight(match, match.ball.pos, nil, nil, nil, runner)
check("une passe en profondeur reçue avant le cercle est refusée", through.faults == 1 and through.progress == 0)
advance(55)
match.ball.pos = through.zone + Vector3.yAxis * radius
through.flight = { started = match.time - 0.3, start = match.ball.pos, peak = 0 }
through:checkFlight(match, match.ball.pos, nil, nil, nil, runner)
check("une passe en profondeur reçue dans le cercle avance l’exercice", through.progress == 1)

passing.drill = "cross"
match:start(passing)
local crossing = match.academy
crossing.flight = { started = match.time - 0.3, start = crossing.lead.pos, peak = 8 }
match.ball.pos = crossing.zone + Vector3.yAxis * 7.8
match.ball.vel = -Vector3.yAxis * 8
crossing:checkFlight(match, crossing.zone + Vector3.yAxis * 8, nil, nil, nil, nil)
check("un centre qui survole le cercle ne valide pas la cible", crossing.progress == 0 and not crossing.nextAt)
match.ball.pos = crossing.zone + Vector3.yAxis * 1.15
crossing:checkFlight(match, crossing.zone + Vector3.yAxis * 1.3, nil, nil, nil, nil)
check("un centre qui retombe dans le cercle valide la cible", crossing.progress == 1)

defense.drill = "slalom"
match:start(defense)
local slalom = match.academy
local post = slalom.zone + Vector3.zAxis * Constants.Academy.GatePost
slalom.lead.pos = post
match.ball:reset(post)
match.ball:take(slalom.lead, match.time)
advance(1)
check(
	"un plot du portique touché compte comme faute, sans progresser",
	slalom.faults == 1 and slalom.progress == 0
)
slalom.lead.pos = slalom.zone
match.ball:reset(slalom.zone)
match.ball:take(slalom.lead, match.time)
advance(1)
check("le joueur et le ballon dans le portique valident le passage", slalom.progress == 1)
local previousGate = slalom.lead.pos
match.ball:reset(slalom.lead.pos + Vector3.zAxis * 20)
advance(1)
check(
	"un ballon détaché dans le slalom déclenche une consigne de récupération",
	slalom.feedback:find("Récupère")
)
advance(245)
check(
	"un ballon immobilisé loin du parcours relance au portique déjà franchi",
	slalom.progress == 1
		and slalom.faults == 2
		and (slalom.lead.pos - previousGate).Magnitude < 0.1
		and match.ball.owner == slalom.lead
)

defense.drill = "switch"
match:start(defense)
match:action("switch", 0, Vector3.zero, 2)
check(
	"un changement sans direction ne valide pas l’exercice",
	match.academy.progress == 0 and match.academy.faults == 1
)

defense.drill = "penalty"
match:start(defense)
local penaltyDrill = match.academy
penaltyDrill.beganAt = match.time - penaltyDrill.definition.limit
advance(1)
check(
	"le temps limite termine aussi une leçon en attente d’une reprise",
	penaltyDrill.phase == "Failed" and match:snapshot().academy.remaining == 0 and not match.restart
)

local lineup = table.clone(options)
lineup.lineup = { 12, 13, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
lineup.instructions = { ["13"] = "Stay", ["9"] = "Run" }
match:start(lineup)
check(
	"composition appliquée avec gardien du banc et consignes individuelles",
	#match.actors == 22
		and match.home[1].id == "H12"
		and match.home[1].keeper
		and match.home[2].id == "H13"
		and match.home[2].instruction == "Stay"
		and match.home[9].instruction == "Run"
)
lineup.lineup[3] = 13
match:start(lineup)
check(
	"composition incohérente refusée sans perdre de joueur",
	#match.actors == 22 and match.home[1].id == "H01" and match.home[2].id == "H02"
)

match.time = match.restart.readyAt
local taker = match.restart.taker
match:performKick(taker, "pass", 0.4, Vector3.xAxis)
completeWindup()
local striker = match.home[9]
match.ball:reset(striker.pos)
match.ball.pos = striker.pos + Vector3.new(0.7, 3.38, 0)
check("la tête s’arme sur le ballon à bonne hauteur", match:performKick(striker, "shoot", 0.55, Vector3.xAxis))
completeWindup()
check(
	"une frappe sur un ballon à hauteur de tête produit une tête",
	striker.action == "header" and match.ball.vel.X > 15
)

local interrupted = match.home[4]
match.ball:reset(interrupted.pos + interrupted.face)
match.ball:take(interrupted, match.time)
check(
	"une frappe peut être préparée balle au pied",
	match:performKick(interrupted, "shoot", 0.50, Vector3.xAxis)
)
match.ball:take(match.away[3], match.time)
advance(1)
check("la perte du ballon annule la frappe préparée", match.pendingKick == nil and interrupted.actionEnd == nil)

local physical = Ball.new()
local dt = Constants.Match.Step
local actor = match.home[5]
actor.face, actor.pos, actor.vel = Vector3.xAxis, Vector3.zero, Vector3.zero
physical:reset(Vector3.zero)
physical:kick(actor, "pass", 0.1, Vector3.xAxis, 0)
local soft = physical.vel.X
physical:reset(Vector3.zero)
physical:kick(actor, "pass", 0.9, Vector3.xAxis, 0)
local strong = physical.vel.X
physical:step({}, dt, dt)
check(
	"dosage de passe et ralentissement progressif",
	strong > soft and physical.vel.X < strong and physical.vel.X > soft and physical.pos.Y < radius + 0.15
)

physical:reset(Vector3.zero)
physical.pos = Vector3.new(0, 5, 0)
local rebound
for frame = 1, 120 do
	physical:step({}, frame * dt, dt)
	if physical.vel.Y > 0 then
		rebound = physical.vel.Y
		break
	end
end
check("rebond amorti sur la pelouse", rebound and rebound > 0 and rebound < 9)

physical:reset(Vector3.new(field.HalfLength - 2, 0, field.GoalHalfWidth))
physical.vel = Vector3.xAxis * 100
for frame = 1, 4 do
	physical:step({}, frame * dt, dt)
end
check("collision du poteau à grande vitesse", physical.vel.X < 0 and physical.pos.X < field.HalfLength)
physical:render(ballPart)
local postSequence = ballPart:GetAttribute("ContactSequence")
check("le poteau expose un impact distinct", ballPart:GetAttribute("ContactKind") == "post" and postSequence > 0)

physical:reset(Vector3.new(field.HalfLength + radius + 0.1, 0, 0))
physical:render(ballPart)
check(
	"réinitialiser le ballon ne déclenche aucun impact",
	ballPart:GetAttribute("ContactSequence") == postSequence
)
physical.vel = Vector3.xAxis * 100
for frame = 1, 25 do
	physical:stepGoal(1, frame * dt, dt)
end
check(
	"ballon amorti dans le filet sans remise en jeu",
	physical.vel.Magnitude < 8
		and physical.pos.X > field.HalfLength
		and physical.pos.X <= field.HalfLength + field.GoalDepth
)

local function dribble(speed: number)
	actor.pos, actor.vel = Vector3.zero, Vector3.xAxis * speed
	physical:reset(Vector3.xAxis)
	physical:take(actor, 0)
	local touches, sum, oldTouch = 0, 0, physical.touchTime
	for frame = 1, 120 do
		actor.pos += actor.vel * dt
		physical:step({}, frame * dt, dt)
		if oldTouch ~= physical.touchTime then
			touches, oldTouch = touches + 1, physical.touchTime
		end
		sum += (physical.pos - actor.pos).Magnitude
	end
	return touches, sum / 120
end
local walkingTouches, walkingGap = dribble(8)
local sprintingTouches, sprintingGap = dribble(23)
check(
	"conduite par touches espacées et ballon plus éloigné au sprint",
	walkingTouches > 3
		and walkingTouches < 16
		and sprintingTouches > 3
		and sprintingTouches < 16
		and sprintingGap > walkingGap + 0.3
)

actor.pos, actor.vel = Vector3.zero, Vector3.zAxis * 8
physical:reset(Vector3.xAxis * 2)
physical:take(actor, 0)
physical.vel = Vector3.xAxis * 16
physical.touchTime, physical.touchAt = 0, 0.28
physical:step({}, Constants.Ball.QuickTouchInterval * 0.9, dt)
check("un virage respecte un intervalle entre les touches", physical.touchTime == 0)
physical:step({}, Constants.Ball.QuickTouchInterval * 1.1, dt)
check("un virage serré déclenche une touche correctrice", physical.touchTime > 0 and physical.vel.Z > 1)

do
	local career = table.clone(options)
	career.formation, career.duration = "4-3-3", 1
	career.playerCareer = {
		name = "Lina Guérin",
		number = 13,
		position = "DC",
		foot = "G",
		hairStyle = 5,
		skin = Color3.fromRGB(180, 118, 80),
		hair = Color3.fromRGB(39, 26, 21),
		boosts = { pace = 0.07, shooting = 0.04, passing = 0.06, dribble = 0.03, defense = 0.05 },
	}
	local recordsBefore = match.matchRecords.played
	match:start(career)
	local fixed = assert(match.playerCareerActor, "Le joueur de carrière doit être titulaire")
	local standard = Config.newTeam("H", career.home, career.homeKit, career.formation)[fixed.index]
	check(
		"la carrière installe le profil au poste et au pied choisis",
		match.selected == fixed
			and fixed.role == career.playerCareer.position
			and fixed.name == career.playerCareer.name
			and fixed.foot == "G"
			and fixed.number == 13
			and fixed.skin == career.playerCareer.skin
			and fixed.hair == career.playerCareer.hair
			and fixed.hairStyle == 5
			and #match.home == 11
	)
	local boosts = career.playerCareer.boosts
	check(
		"les cinq améliorations de carrière s’appliquent aux caractéristiques",
		fixed.stats.speed == math.min(0.98, standard.stats.speed + boosts.pace)
			and fixed.stats.acceleration == math.min(0.98, standard.stats.acceleration + boosts.pace)
			and fixed.stats.shooting == math.min(0.98, standard.stats.shooting + boosts.shooting)
			and fixed.stats.passing == math.min(0.98, standard.stats.passing + boosts.passing)
			and fixed.stats.dribble == math.min(0.98, standard.stats.dribble + boosts.dribble)
			and fixed.stats.defense == math.min(0.98, standard.stats.defense + boosts.defense)
	)
	local jerseyCount = 0
	for _, squad in { match.home, match.substitutions.H.bench } do
		for _, athlete in squad do
			jerseyCount += if athlete.number == fixed.number then 1 else 0
		end
	end
	check("le numéro de carrière reste unique dans l’effectif", jerseyCount == 1)
	local opening = reachReady()
	check(
		"le joueur reste sélectionné hors du coup d’envoi",
		opening.taker ~= fixed and match.selected == fixed
	)
	match:action("pass", 0.5, Vector3.xAxis, 2)
	check("une commande du joueur ne détourne pas la reprise d’un coéquipier", match.pendingKick == nil)
	for _ = 1, 120 do
		if match.phase == "Playing" then
			break
		end
		advance(1)
	end
	check(
		"l’IA donne le coup d’envoi à la place du joueur de carrière",
		match.phase == "Playing" and match.ball.lastTouch == opening.taker and match.selected == fixed
	)
	match:action("switch", 0, Vector3.zAxis, 2)
	match:pause()
	local benchPlayer = match.substitutions.H.bench[2]
	check(
		"le joueur de carrière ne peut pas être remplacé",
		not match.substitutions:request(match, fixed.id, benchPlayer.id)
			and match:snapshot().substitutions == nil
			and match.selected == fixed
	)
	match:resume()
	match.input, match.inputAt = Vector3.zAxis, match.time
	advance(18)
	local teammateMoved = false
	for _, athlete in match.home do
		teammateMoved = teammateMoved or (athlete ~= fixed and athlete.intent.Magnitude > 0)
	end
	check(
		"le joueur conserve son déplacement tandis que ses coéquipiers jouent",
		teammateMoved and fixed.vel.Z > 1
	)

	match.aiTime = match.time + 5
	match:clearInput()
	for _, athlete in match.actors do
		local depth = if athlete.side == "H" then -52 + athlete.index * 4 else 96 + athlete.index * 0.30
		athlete.pos = Vector3.new(depth, 0, if athlete.side == "H" then -42 else 44)
		athlete.vel, athlete.intent = Vector3.zero, Vector3.zero
	end
	local careerReceiver = match.home[10]
	fixed.pos, fixed.face = Vector3.new(78, 0, 0), Vector3.xAxis
	careerReceiver.pos, careerReceiver.face = Vector3.new(91, 0, 0), Vector3.xAxis
	local carrier = match.away[7]
	carrier.pos, carrier.face = Vector3.new(80.5, 0, 0), -Vector3.xAxis
	match.ball:reset(carrier.pos + carrier.face)
	match.ball:take(carrier, match.time)
	match:action("tackle", 0, Vector3.xAxis, 2)
	advance(Constants.Match.StandingTackleWindupTicks)
	check(
		"le tacle qui récupère le ballon compte pour son auteur",
		match.ball.owner == fixed
			and match.playerCareerStats.tackles == 1
			and match.ball.contactKind == "tackle"
			and match.ball.contactActor == fixed.id
			and (match.ball.contactPosition - fixed.actionBall).Magnitude < 0.00001
	)
	carrier.pos = Vector3.new(-24, 0, 44)
	match.ball:reset(fixed.pos + Vector3.xAxis)
	match.ball:take(fixed, match.time)
	match:action("pass", 0.37, Vector3.xAxis, 3)
	completeWindup()
	advance(43)
	check(
		"la réception d’une passe ne déplace pas le contrôle et compte pour la carrière",
		match.ball.owner == careerReceiver and match.selected == fixed and match.playerCareerStats.passes == 1
	)
	assert(match:performKick(careerReceiver, "shoot", 0.66, Vector3.xAxis), "Le coéquipier doit pouvoir tirer")
	completeWindup()
	advance(38)
	check("la passe vers le buteur compte comme passe décisive", match.playerCareerStats.assists == 1)
	check("le tir d’un coéquipier reste exclu des tirs du joueur", match.playerCareerStats.shots == 0)

	careerReceiver.pos += Vector3.zAxis * 20
	-- Keep the scoring fixture ahead of any legal wall. This case measures career attribution.
	match:queueRestart("FreeKick", "H", Vector3.new(88, 0, 0), 0.3)
	local direct = reachReady()
	check(
		"le joueur tire lui-même sa propre remise en jeu",
		direct.taker == fixed and match:snapshot().restart.canTake
	)
	match:action("shoot", 0.70, Vector3.xAxis, 3)
	completeWindup()
	advance(45)
	check(
		"le tir et le but du joueur figurent dans son bilan",
		match.playerCareerStats.shots == 1 and match.playerCareerStats.goals == 1
	)

	local sawBreak, sawSecondHalf = false, false
	for _ = 1, 9000 do
		assert(match.selected == fixed and table.find(match.home, fixed), "Le joueur doit rester contrôlé")
		sawBreak = sawBreak or match.phase == "Halftime"
		sawSecondHalf = sawSecondHalf or (match.half == 2 and match.phase == "Playing")
		if match.phase == "Fulltime" then
			break
		end
		advance(1)
	end
	local summary = match:snapshot().playerCareerMatch
	check(
		"la carrière garde le même joueur et enregistre son bilan à la fin des deux périodes",
		sawBreak
			and sawSecondHalf
			and match.phase == "Fulltime"
			and match.selected == fixed
			and summary.minutes >= 90
			and summary.rating > 6
			and match.matchRecords.played == recordsBefore
	)
	match:menu()
	check(
		"le menu libère le contrôle fixe et efface le bilan courant",
		match.phase == "Menu" and not match.playerCareerActor and not match:snapshot().playerCareerMatch
	)
end

local function decisionSetup()
	match:start(options)
	match.phase, match.restart = "Playing", nil
	match.aiTime = math.huge
	for index, footballer in match.actors do
		footballer.pos = Vector3.new(-75 + (index % 10) * 5, 0, if footballer.side == "H" then 29 else -30)
		footballer.vel, footballer.intent = Vector3.zero, Vector3.zero
	end
	return match.home[11], match.away[11]
end

local function placeContact(fouledPlayer, challenger, origin, offset, protect, running)
	fouledPlayer.pos, fouledPlayer.face, fouledPlayer.protect = origin, Vector3.xAxis, protect
	fouledPlayer.vel = if running then Vector3.xAxis * 11 else Vector3.zero
	challenger.pos, challenger.face =
		origin + Vector3.xAxis * offset, if offset > 0 then -Vector3.xAxis else Vector3.xAxis
	challenger.actionDirection = challenger.face
	match.ball:reset(origin + Vector3.xAxis * 0.6)
	match.ball:take(fouledPlayer, match.time)
end

do
	local fouledPlayer, challenger = decisionSetup()
	placeContact(fouledPlayer, challenger, Vector3.new(10, 0, 0), 2.25, false, false)
	check(
		"un tacle régulier récupère le ballon sans séquence ni sifflet",
		match:resolveTackle(challenger, false)
			and match.ball.owner == challenger
			and not match.decision
			and not match.restart
			and match.stats.fouls[2] == 0
	)
end

do
	local fouledPlayer, challenger = decisionSetup()
	local point = Vector3.new(10, 0, 0)
	placeContact(fouledPlayer, challenger, point, -1.65, true, false)
	check(
		"faute debout et coup franc capturent les joueurs concernés avant replacement",
		match:resolveTackle(challenger, false)
			and match.decision.kind == "FreeKick"
			and match.decision.victim == fouledPlayer
			and math.abs(match.decision.positions[challenger].pos.X - 8.35) < 0.001
			and (match.restart.point - point).Magnitude < 0.001
			and not match.decision.card
			and match.cue == nil
	)
	local event, decisionId, readyAt = match.event, match.decision.id, match.restart.readyAt
	advance(math.floor(Constants.Match.DecisionWhistleTime / Constants.Match.Step))
	check("la présentation s’amorce avant le sifflet", match.event == event and match.cue == nil)
	advance(1)
	check(
		"un seul événement siffle à l’instant du geste",
		match.event == event + 1 and match.cue == "whistle" and match.decision.id == decisionId
	)
	advance(30)
	check(
		"le carton et le délai de reprise ne sont pas rejoués",
		match.event == event + 1 and match.restart.readyAt == readyAt
	)
	takeReady()
	check("le coup franc reprend selon le délai serveur", not match.decision and match.phase == "Playing")
end

do
	local fouledPlayer, challenger = decisionSetup()
	local point = Vector3.new(10, 0, 0)
	placeContact(fouledPlayer, challenger, point, -1.65, true, false)
	match.decisionId = (3 - challenger.index) % 5
	assert(match:resolveTackle(challenger, false))
	local decision, restart = match.decision, match.restart
	local referee = point + 2 * Vector3.zAxis
	check("les contestations occasionnelles sont liées à la faute", decision.exchange and not decision.card)
	check(
		"une décision ne peut pas être passée au début du signal",
		not match:skipDecision(decision.id) and not match:skipDecision(decision.id + 1)
	)
	local a = RefereeReactions.sample(decision, challenger, decision.at + 0.79, match.phase, referee)
	local b = RefereeReactions.sample(decision, fouledPlayer, decision.at + 1.44, match.phase, referee)
	local origin, facing = RefereeReactions.blocking(
		decision,
		challenger,
		decision.at + 1.44,
		decision.offenderPoint,
		challenger.face
	)
	check(
		"les joueurs contestent, puis achèvent la prise de distance en laissant l’arbitre intervenir",
		a
			and b
			and a.arm > 0.35
			and b.counterArm > 0.35
			and (origin - decision.offenderPoint).Magnitude > 0.8
			and facing:Dot(Vector3.xAxis) > 0.95
	)
	local whistles = match.event
	advance(math.ceil(1.48 / Constants.Match.Step))
	local readyAt, wait = restart.readyAt, restart.autoAt - restart.readyAt
	local clock, elapsedTime, ballPosition = match.clock, match.time, match.ball.pos
	check(
		"passer la scène raccourcit le placement sans avancer le chrono, la balle ou les sanctions",
		match:skipDecision(decision.id)
			and not match:skipDecision(decision.id)
			and not match.decision
			and match.restart == restart
			and match.ball.pos == ballPosition
			and match.clock == clock
			and match.time == elapsedTime
			and match.event == whistles + 1
			and restart.readyAt < readyAt
			and math.abs(restart.autoAt - restart.readyAt - wait) < 0.00001
	)
	takeReady()
	check(
		"le coup franc passé et saisi reprend avec la même équipe",
		match.phase == "Playing" and match.ball.lastTouch.side == decision.side
	)
end

do
	local fouledPlayer, challenger = decisionSetup()
	challenger.pos, challenger.face, challenger.actionDirection = Vector3.zero, Vector3.xAxis, Vector3.xAxis
	challenger.cards, challenger.vel = 1, Vector3.xAxis * (Constants.Tackle.RecklessSpeed + 2)
	fouledPlayer.pos, fouledPlayer.face = Vector3.new(1.15, 0, 0), -Vector3.xAxis
	match.ball:reset(Vector3.new(2.42, 0, 0))
	match.ball:take(fouledPlayer, match.time)
	assert(match:resolveTackle(challenger, true))
	local decision = match.decision
	local model = challenger.visual.model
	local pose = RefereeReactions.sample(decision, challenger, decision.at + 1.16, match.phase, Vector3.zAxis)
	check(
		"le joueur est exclu des règles immédiatement et son modèle réagit au carton",
		decision.card == "Red"
			and challenger.sentOff
			and model.Parent ~= nil
			and RefereeReactions.stage(decision, 1.16) == "Card"
			and pose
			and pose.arm > 0.12
	)
	advance(math.ceil(decision.duration / Constants.Match.Step))
	check(
		"le modèle expulsé quitte le terrain une seule fois après la scène",
		not match.decision and model.Parent == nil
	)
end

do
	local fouledPlayer, challenger = decisionSetup()
	local point = Vector3.new(11, 0, 0)
	placeContact(fouledPlayer, challenger, point, -1.65, true, true)
	local event = match.event
	check(
		"l’avantage garde la possession et ne siffle pas",
		match:resolveTackle(challenger, false)
			and match.decision.kind == "Advantage"
			and match.phase == "Playing"
			and match.ball.owner == fouledPlayer
			and match.event == event
			and match.stats.fouls[2] == 1
	)
	match.ball:take(challenger, match.time)
	check(
		"l’avantage perdu revient à la faute initiale sans compter une seconde faute",
		match:resolveAdvantage(nil, nil)
			and (match.restart.point - point).Magnitude < 0.001
			and match.decision.kind == "FreeKick"
			and match.stats.fouls[2] == 1
	)
	local nextAttacker, nextDefender = decisionSetup()
	placeContact(nextAttacker, nextDefender, point, -1.65, true, true)
	assert(match:resolveTackle(nextDefender, false))
	match.ball.pos += Vector3.xAxis * 5
	match.time += Constants.Match.AdvantageTime + 0.02
	match:updateDecision()
	check(
		"l’avantage obtenu se termine en laissant jouer",
		not match:resolveAdvantage(nil, nil)
			and not match.advantage
			and not match.restart
			and not match.decision
			and match.phase == "Playing"
	)
end

do
	local offsidePasserQA = decisionSetup()
	local offsideReceiverQA = match.home[10]
	offsidePasserQA.pos, offsideReceiverQA.pos = Vector3.new(26, 0, 0), Vector3.new(48, 0, 0)
	match.away[1].pos, match.away[2].pos = Vector3.new(98, 0, 0), Vector3.new(42, 0, -13)
	match.ball:reset(offsidePasserQA.pos + Vector3.xAxis)
	match.ball:take(offsidePasserQA, match.time)
	assert(match:performKick(offsidePasserQA, "pass", 0.4, Vector3.xAxis, offsideReceiverQA, 1))
	completeWindup()
	check(
		"la ligne de hors-jeu provient de la passe réellement jouée",
		match.offside.line == 42 and match.offside.marked[offsideReceiverQA]
	)
	match:collected(offsideReceiverQA)
	check(
		"le hors-jeu indique l’équipe et le sens de la reprise",
		match.decision.kind == "Offside"
			and match.decision.offsideLine == 42
			and match.decision.direction == -1
			and match.decision.assistantSide == 1
			and match.restart.side == "A"
	)
	local event = match.event
	advance(16)
	check(
		"le hors-jeu siffle une seule fois après la levée du drapeau",
		match.event == event + 1 and match.cue == "whistle"
	)
end

do
	local clockTune = Constants.Match
	local step = clockTune.Step
	local activeRate = clockTune.HalfSeconds * 2 / (options.duration * 60)
	local function nearClock(expected: number): boolean
		return math.abs(match.clock - expected) < 0.00001
	end

	match:start(options)
	local opening = reachReady()
	check(
		"la présentation d’ouverture ne consomme aucun temps de match",
		nearClock(0) and not match.periodStarted
	)
	match:action("pass", 0.32, opening.taker.face, 2)
	completeWindup()
	check(
		"le premier coup d’envoi démarre au contact sans saut d’horloge",
		nearClock(0) and match.periodStarted
	)
	advance(1)
	check("le premier pas actif cumule seulement le rythme habituel", nearClock(step * activeRate))

	for _, kind in { "Touch", "Corner" } do
		match:start(options)
		takeReady()
		match.clock, match.stoppageSeconds = 120, 0
		match.ball.owner = nil
		match.ball.lastTouch = match.away[7]
		if kind == "Touch" then
			match.ball.pos = Vector3.new(30, radius, field.HalfWidth + radius - 0.1)
			match.ball.vel = Vector3.zAxis * 60
		else
			match.ball.pos = Vector3.new(field.HalfLength + radius - 0.1, radius, 27)
			match.ball.vel = Vector3.xAxis * 60
		end
		advance(1)
		local deadBall = assert(match.restart, "Franchissement attendu pour " .. kind)
		local firstTime, firstClock = match.time, match.clock
		local selectedTaker = deadBall.taker
		local uniqueBall = match.ball
		check(kind .. " arrête au franchissement de la ligne", deadBall.kind == kind and deadBall.side == "H")
		advance(210)
		local pausedClock, pausedTime = match.clock, match.time
		match:pause()
		advance(120)
		check(
			kind .. " conserve le chrono et le tireur pendant la pause",
			nearClock(pausedClock)
				and match.time == pausedTime
				and match.restart == deadBall
				and deadBall.taker == selectedTaker
		)
		match:resume()
		advance(390)
		check(
			kind .. " fait avancer le chronomètre de dix secondes réelles",
			nearClock(firstClock + 10)
				and math.abs(match.time - firstTime - 10) < 0.00001
				and math.abs(match.stoppageSeconds - 10) < 0.00001
		)
		check(
			kind .. " garde un seul ballon et la même attribution",
			match.restart == deadBall
				and match.ball == uniqueBall
				and match.ball.owner == nil
				and deadBall.taker == selectedTaker
				and match:snapshot().restart.ready
		)
		local move, charge = Restarts.defaultKick(deadBall)
		check(
			kind .. " interdit la frappe d’un joueur adverse",
			not match:performKick(match.away[3], move, charge, selectedTaker.face)
		)
		match:action(move, charge, selectedTaker.face, 2)
		local prepared = assert(match.pendingKick, "Frappe préparée attendue")
		check(
			kind .. " refuse une commande en double pendant la préparation",
			not match:performKick(selectedTaker, move, charge, selectedTaker.face)
				and match.pendingKick == prepared
				and match.ball.owner == nil
		)
		local startClock = match.clock
		local armTime = prepared.at - match.time
		completeWindup()
		check(
			kind .. " accélère seulement après le contact sans rattrapage",
			nearClock(startClock + armTime)
				and match.phase == "Playing"
				and match.restart == nil
				and match.ball.lastTouch == selectedTaker
		)
		local releaseClock = match.clock
		advance(1)
		check(kind .. " reprend ensuite le rythme du jeu actif", nearClock(releaseClock + step * activeRate))
	end

	match:start(options)
	takeReady()
	match.clock = 300
	match:goal("H", Vector3.new(field.HalfLength, 0, 0))
	advance(60)
	check("la célébration avance aussi à la seconde réelle", match.phase == "Goal" and nearClock(301))
	while match.phase == "Goal" do
		advance(1)
	end
	local kickoffClock = match.clock
	advance(30)
	check(
		"la remise au centre après but conserve la seconde réelle",
		match.phase == "Kickoff" and nearClock(kickoffClock + 0.5)
	)

	local function startCornerForComparison()
		match:start(options)
		match.clock, match.periodStarted = 180, true
		match.ball.pos = Vector3.new(field.HalfLength - 7, radius, field.HalfWidth - 10)
		match:queueRestart("Corner", "H", Vector3.new(field.HalfLength - 1, 0, field.HalfWidth - 1), 1.1)
		return assert(match.restart, "Corner attendu pour la comparaison")
	end

	local watched = startCornerForComparison()
	reachReady()
	local settledClock = match.clock
	local settledBall = match.ball.pos
	local settledPositions = {}
	for index, athlete in match.actors do
		settledPositions[index] = athlete.pos
	end
	local skipped = startCornerForComparison()
	local restartId = match:snapshot().restart.id
	check(
		"le passage d’un corner exige l’identifiant courant et un début réel",
		not match:skipPreparation(restartId)
	)
	advance(math.ceil(0.2 / step))
	check("le passage refuse un identifiant périmé", not match:skipPreparation(restartId - 1))
	local skipClock, skipTime, readyWithoutSkip = match.clock, match.time, skipped.readyAt
	check(
		"passer la préparation raccourcit le délai sans avancer le chronomètre",
		match:skipPreparation(restartId)
			and nearClock(skipClock)
			and match.time == skipTime
			and skipped.readyAt < readyWithoutSkip
	)
	reachReady()
	local positionsAgree = true
	for index, athlete in match.actors do
		positionsAgree = positionsAgree and (athlete.pos - settledPositions[index]).Magnitude < 0.001
	end
	check(
		"le corner passé garde le ballon, le tireur et le placement de la reprise regardée",
		positionsAgree
			and (match.ball.pos - settledBall).Magnitude < 0.001
			and skipped.side == watched.side
			and skipped.taker.id == watched.taker.id
			and match.ball.owner == nil
			and match.clock < settledClock
			and nearClock(skipClock + match.time - skipTime)
	)
	takeReady()
	check(
		"un passage périmé ne peut pas rejouer le corner",
		not match:skipPreparation(restartId)
			and match.phase == "Playing"
			and match.restart == nil
			and match.ball.lastTouch == skipped.taker
	)
end

do
	match:start(options)
	match.phase, match.restart = "Playing", nil
	local sweeper = match.home[1]
	local opposing = match.away[11]
	local goalX = -field.HalfLength
	sweeper.pos, sweeper.face = Vector3.new(goalX + 4, 0, 0), -Vector3.xAxis
	match.ball:reset(sweeper.pos - Vector3.xAxis * 2)
	match.ai:faceKeeper(match, sweeper)
	check(
		"le gardien continue de regarder le terrain quand le ballon passe derrière lui",
		sweeper.lookAt.X > 0.99
	)
	sweeper.face = Vector3.xAxis

	local boxLine = goalX + field.PenaltyDepth
	sweeper.pos = Vector3.new(boxLine - 0.4, 0, 0)
	match.ball:reset(Vector3.new(boxLine + 0.2, 0, 0))
	check("le gardien ne prend pas à la main hors de sa surface", not match:performSave(sweeper, true))

	sweeper.pos = Vector3.new(goalX + 4, 0, 0)
	match.ball:reset(sweeper.pos + Vector3.xAxis * 12)
	match.ball:release(opposing, -Vector3.xAxis * 64, match.time)
	match.ball.touchTime = match.time
	local contact = match.ball.contactSequence
	match.ai:reactKeepers(match)
	check("le gardien observe un temps de réaction sur une frappe proche", match.ball.contactSequence == contact)
	match.aiTime = match.time + 1
	advance(26)
	check(
		"un tir au ras du sol déclenche un arrêt bas et une seule déviation",
		match.ball.contactSequence == contact + 1
			and match.ball.contactKind == "save"
			and sweeper.action == "saveLow"
			and match.ball.vel.X > 0
	)

	for _, lateral in { -1, 1 } do
		advance(60)
		sweeper.pos, sweeper.vel = Vector3.new(goalX + 6, 0, 0), Vector3.zero
		sweeper.face = Vector3.xAxis
		local point = sweeper.pos + Vector3.new(10.4, 2.3, 3.2 * lateral)
		match.ball:reset(point)
		match.ball.pos = point
		match.ball:release(opposing, Vector3.new(-49, 12, 0), match.time)
		match.ball.touchTime = match.time - 1
		match.aiTime = match.time + 2
		advance(23)
		check(
			if lateral < 0 then "le plongeon haut se fait à gauche" else "le plongeon haut se fait à droite",
			sweeper.action == (if lateral < 0 then "diveHighLeft" else "diveHighRight")
				and match.ball.contactKind == "save"
				and match.ball.contactActor == sweeper.id
		)
	end
end

do
	match:start(options)
	match.phase, match.restart = "Playing", nil
	local footballer, provider = match.home[10], match.home[9]
	match.selected, match.playerCareerActor = footballer, footballer
	for index, opponent in match.away do
		opponent.pos = Vector3.new(92 - index * 0.5, 0, 40)
	end
	for _, entry in
		{
			{ "pass", Vector3.new(12, 0, 0), Vector3.new(26, 0, 5), Vector3.zero },
			{ "through", Vector3.new(32, 0, 0), Vector3.new(52, 0, 6), Vector3.xAxis * 6 },
			{ "cross", Vector3.new(68, 0, 33), Vector3.new(82, 0, 6), Vector3.xAxis * 2 },
			{ "shoot", Vector3.new(83, 0, 0), Vector3.new(72, 0, -13), Vector3.zero },
		}
	do
		local kind, origin, destination, velocity = entry[1], entry[2], entry[3], entry[4]
		match:cancelKick()
		provider.pos, footballer.pos, footballer.vel = origin, destination, velocity
		match.ball:reset(origin)
		match.ball:take(provider, match.time)
		match.careerRequest = { kind = kind, at = match.time, untilTime = match.time + 2.1 }
		match.ai:think(match, Constants.Match.AIInterval)
		match.time += 0.62
		match.ai:think(match, Constants.Match.AIInterval)
		local kick = match.pendingKick
		check(
			"les coéquipiers évaluent une demande de carrière jouable (" .. kind .. ")",
			kick ~= nil
				and kick.kind == kind
				and (kind == "shoot" or kick.target == footballer)
				and match.careerRequest == nil
		)
	end
end

do
	match:start(options)
	match.phase, match.restart = "Playing", nil
	local defending = match.away[1]
	local cornerSpot = Vector3.new(field.HalfLength, 0, field.HalfWidth)
	match:queueRestart("Corner", "H", cornerSpot, 0.5)
	check(
		"le gardien de coin couvre son premier poteau et regarde le tireur",
		defending.pos.X > field.HalfLength - 7
			and defending.pos.Z > 0
			and defending.face:Dot((cornerSpot - defending.pos).Unit) > 0.99
	)
	local freeKickSpot = Vector3.new(72, 0, 9)
	match:queueRestart("FreeKick", "H", freeKickSpot, 0.5)
	local wall = 0
	for _, playerInWall in match.away do
		local distance = (playerInWall.pos - freeKickSpot).Magnitude
		if distance >= field.CenterCircleRadius and distance < field.CenterCircleRadius + 0.92 then
			wall += 1
		end
	end
	check(
		"à portée directe le mur se forme et le gardien couvre le côté opposé",
		wall >= 4 and defending.pos.Z < 0 and defending.face:Dot((freeKickSpot - defending.pos).Unit) > 0.99
	)
end

do
	local point = Vector3.new(72, 0, 9)
	local facing = (Vector3.new(field.HalfLength, 0, 0) - point).Unit
	local wanted = Math.freeKickAim(facing, 0.48)
	local function setup()
		match:start(options)
		match:queueRestart("FreeKick", "H", point, 0.3)
		return reachReady()
	end

	local restart = setup()
	check("le mur axial aligne cinq joueurs à distance réglementaire", #restart.wall == 5)
	for _, blocker in restart.wall do
		assert((blocker.pos - point).Magnitude >= field.CenterCircleRadius, "Un joueur du mur est trop proche")
	end
	local first, last = restart.wall[1].pos, restart.wall[#restart.wall].pos
	local wallSegment = last - first
	local intruder = if match.home[5] == restart.taker then match.home[4] else match.home[5]
	intruder.pos = first:Lerp(last, 0.5)
	Restarts.arrange(match, restart)
	local clear = true
	for _, attackingPlayer in match.home do
		local along =
			math.clamp((attackingPlayer.pos - first):Dot(wallSegment) / wallSegment:Dot(wallSegment), 0, 1)
		if
			attackingPlayer ~= restart.taker
			and (attackingPlayer.pos - (first + wallSegment * along)).Magnitude
				< Constants.SetPiece.FreeKick.WallAttackerClearance
		then
			clear = false
		end
	end
	check("les attaquants laissent un espace réglementaire devant le mur", clear)
	check(
		"la visée du coup franc est réversible et bornée",
		math.abs(Math.freeKickLateral(facing, wanted) - 0.48) < 0.0001
	)
	local startRunup = restart.taker.pos
	local stationary = match.ball.pos
	match:action("finesse", 0.66, wanted, 2, -0.75)
	local pending = assert(match.pendingKick, "Une course d’élan doit précéder la frappe")
	advance(math.floor((pending.at - match.time) / Constants.Match.Step * 0.65))
	check(
		"le tireur avance avant le contact en conservant la balle immobile",
		match.restart == restart
			and match.ball.pos == stationary
			and (restart.taker.pos - startRunup).Magnitude > 1
	)
	completeWindup()
	local curl = match.ball.spin
	check(
		"la courbe du coup franc suit l’effet choisi indépendamment de la direction",
		match.restart == nil and curl < -15 and Math.freeKickLateral(facing, match.ball.vel) > 0.30
	)
	local blocker = restart.wall[1]
	check(
		"le mur décolle seulement après la frappe puis retombe",
		blocker.wallJumpAt ~= nil
			and Math.freeKickWallLift(blocker.wallJumpAt, blocker.wallJumpAt + 0.2) > 0.8
			and Math.freeKickWallLift(blocker.wallJumpAt, blocker.wallJumpAt + 0.5) == 0
	)

	setup()
	match:action("finesse", 0.66, wanted, 2, 0.75)
	completeWindup()
	check("le sens de rotation peut être inversé sans changer la visée", match.ball.spin > 15)

	setup()
	match:action("shoot", 0.66, wanted, 2, 0, "Drive")
	completeWindup()
	local driven, drivenSpeed = match.ball.vel.Y, Math.planar(match.ball.vel).Magnitude
	setup()
	match:action("lob", 0.66, wanted, 2, 0)
	completeWindup()
	check(
		"la frappe rasante est plus rapide et la frappe levée gagne en hauteur",
		driven < 2.5 and match.ball.vel.Y > 18 and drivenSpeed > Math.planar(match.ball.vel).Magnitude + 20
	)

	local probe = Ball.new()
	local wallPlayer = { pos = Vector3.zero, face = -Vector3.xAxis, side = "A", stats = { dribble = 0.4 } }
	probe:reset(Vector3.new(-3, 0, 0))
	local lowFinish = Vector3.new(2, radius, 0)
	local speed = Vector3.xAxis * 100
	local standingHit = probe:playerHit({ wallPlayer }, lowFinish, speed, 1.20, 0.05, 1.25)
	wallPlayer.wallJumpAt = 1
	local jumpingHit = probe:playerHit({ wallPlayer }, lowFinish, speed, 1.20, 0.05, 1.25)
	local high = Constants.Ball.BodyHeight + radius + 0.24
	probe.pos = Vector3.new(-3, high, 0)
	local jumpingHighHit = probe:playerHit({ wallPlayer }, Vector3.new(2, high, 0), speed, 1.20, 0.05, 1.25)
	check(
		"le saut du mur laisse passer sous les pieds et peut intercepter plus haut",
		standingHit == wallPlayer and jumpingHit == nil and jumpingHighHit == wallPlayer
	)
end

do
	local carrier, tackler = decisionSetup()
	tackler.pos, tackler.face, tackler.actionDirection = Vector3.zero, Vector3.xAxis, Vector3.xAxis
	carrier.pos, carrier.face = Vector3.new(2.15, 0, 0), -Vector3.xAxis
	match.ball:reset(Vector3.new(3.9, 0, 0))
	match.ball:take(carrier, match.time)
	check(
		"un contact glissé frontal peu appuyé donne un coup franc sans carton",
		match:resolveTackle(tackler, true)
			and match.restart.kind == "FreeKick"
			and match.decision.card == nil
			and tackler.cards == 0
	)

	local nextCarrier, fastTackler = decisionSetup()
	fastTackler.pos, fastTackler.face, fastTackler.actionDirection = Vector3.zero, Vector3.xAxis, Vector3.xAxis
	fastTackler.vel = Vector3.xAxis * (Constants.Tackle.RecklessSpeed + 2)
	nextCarrier.pos, nextCarrier.face = Vector3.new(1.15, 0, 0), -Vector3.xAxis
	match.ball:reset(Vector3.new(2.42, 0, 0))
	match.ball:take(nextCarrier, match.time)
	check(
		"le glissé rapide frontal qui heurte les jambes avant le ballon à portée est sanctionné",
		match:resolveTackle(fastTackler, true)
			and match.restart.kind == "FreeKick"
			and match.decision.card == "Yellow"
			and fastTackler.cards == 1
	)

	local _, lateTackler = decisionSetup()
	lateTackler.pos, lateTackler.face, lateTackler.actionDirection = Vector3.zero, Vector3.xAxis, Vector3.xAxis
	local sideBall = Vector3.new(1.05, radius, 1.19)
	check(
		"la trajectoire d’un ballon traversant le couloir est distinguée de sa seule position finale",
		Rules.tackleContact(lateTackler, nil, sideBall, false) == "miss"
			and Rules.tackleContact(lateTackler, nil, sideBall, false, { ball = Vector3.new(1.05, 0, -0.15) })
				== "clean"
	)
	match.ball:reset(sideBall)
	local sequenceBefore = match.ball.contactSequence
	assert(match:performTackle(lateTackler, true), "Le glissé doit commencer.")
	check("le même geste n’est pas déclenché deux fois", not match:performTackle(lateTackler, false))
	local pending = lateTackler.pendingTackle
	match.time = pending.at
	match.ball.pos += Vector3.zAxis * 0.5
	match:stepTackles()
	check("une glissade manquée garde une courte fenêtre de contact", lateTackler.pendingTackle == pending)
	match.time += Constants.Match.Step
	match.ball.pos = Vector3.new(1.18, radius, 0.26)
	match:stepTackles()
	check(
		"le glissé dévie une balle libre tardive une seule fois sans la coller au joueur",
		not lateTackler.pendingTackle
			and match.ball.contactSequence == sequenceBefore + 1
			and match.ball.contactKind == "tackle"
			and not match.ball.owner
			and match.ball.vel.X > 10
			and match.phase == "Playing"
	)
	match:stepTackles()
	check(
		"le même contact ne se répète pas à l’image suivante",
		match.ball.contactSequence == sequenceBefore + 1
	)

	local goalkeeper = match.home[1]
	match.ball:reset(lateTackler.pos + Vector3.xAxis)
	match.ball:take(goalkeeper, match.time, true)
	check(
		"un ballon que le gardien tient dans les mains est protégé",
		not match:resolveTackle(lateTackler, true) and match.ball.owner == goalkeeper
	)
end

do
	local carrier, challenger = decisionSetup()
	challenger.pos, challenger.actionDirection = Vector3.zero, Vector3.xAxis
	carrier.pos, carrier.face = Vector3.new(2.5, 0, 1.45), Vector3.xAxis
	local contact = Rules.tackleContact(challenger, carrier, Vector3.new(4, radius, 1.45), true)
	check("le glissé dans l’espace à côté du porteur ne constitue pas une faute", contact == "miss")
	carrier.pos, carrier.face = Vector3.new(2.3, 0, 0), Vector3.xAxis
	contact = Rules.tackleContact(challenger, carrier, Vector3.new(1.65, radius, 0), true)
	check("le glissé atteint d’abord le ballon malgré l’angle arrière", contact == "clean")

	for _, trial in
		{
			{ Vector3.zero, "soleStop" },
			{ -Vector3.xAxis, "dragBack" },
			{ Vector3.zAxis, "rollOver" },
			{ (Vector3.xAxis + Vector3.zAxis).Unit, "stepOver" },
			{ Vector3.xAxis, "feint" },
		}
	do
		carrier.pos, carrier.face = Vector3.new(-10, 0, 0), Vector3.xAxis
		carrier.feintAt, carrier.actionEnd = nil, nil
		carrier.vel = Vector3.xAxis * 6
		match.ball:reset(carrier.pos + Vector3.xAxis)
		match.ball:take(carrier, match.time)
		match.ball.vel = Vector3.xAxis * 8
		local sequence = match.ball.contactSequence
		match:performFeint(carrier, trial[1])
		match:stepFeint(carrier)
		assert(carrier.action == trial[2] and sequence == match.ball.contactSequence, "Préparation sans contact")
		match.time = carrier.pendingFeint.at
		match:stepFeint(carrier)
		check(
			trial[2] .. " donne une seule impulsion au contact",
			match.ball.contactSequence == sequence + 1
				and match.ball.contactKind == "dribble"
				and match.ball.owner == carrier
				and (
					if trial[2] == "soleStop"
						then match.ball.vel.Magnitude < 2
						else match.ball.vel:Dot(trial[1]) > 2
				)
		)
	end

	carrier.feintAt = nil
	match.ball:reset(carrier.pos + Vector3.xAxis)
	match.ball:take(carrier, match.time)
	match:performFeint(carrier, Vector3.zAxis)
	local lostContact = carrier.pendingFeint.at
	local lastTouch = match.ball.contactSequence
	match.ball:take(challenger, match.time)
	match.time = lostContact
	match:stepFeint(carrier)
	check(
		"perdre le ballon pendant la feinte annule le geste au contact",
		match.ball.owner == challenger and match.ball.contactSequence == lastTouch
	)

	local rising = Ball.new()
	rising.pos = Vector3.new(0, radius + 0.42, 0)
	rising.vel = Vector3.new(20, -15, 0)
	local gravity, drag = Constants.Ball.Gravity, Constants.Ball.Drag
	local landing = (math.sqrt(15 ^ 2 + 2 * gravity * 0.42) - 15) / gravity
	local contactX = 20 * (1 - math.exp(-drag * landing)) / drag
	rising:step({}, 0.055, 0.055)
	check(
		"le rebond restitue le reste du pas après le point d’impact",
		rising.contactKind == "bounce"
			and math.abs(rising.contactPosition.X - contactX) < 0.001
			and rising.pos.Y > radius
			and rising.pos.X > rising.contactPosition.X
	)

	match:queueRestart("Penalty", "H", Vector3.new(field.HalfLength - field.PenaltyDistance, 0, 0), 0.3)
	local penaltyRestart = reachReady()
	match.time = penaltyRestart.readyAt + Constants.SetPiece.PenaltyPeriod / 2
	match:action("shoot", 0.55, Vector3.xAxis, 2)
	check(
		"le serveur évalue le tir dans la fenêtre verte d’après son heure de départ",
		match.pendingKick and match.pendingKick.placementPulse < 0.001 and match.ball.vel.Magnitude == 0
	)
	local perfect = match.pendingKick.penalty
	local locked = match:snapshot().restart.aim
	check(
		"le timing vert et la direction restent verrouillés pendant la course",
		locked.runup
			and locked.grade == "Perfect"
			and locked.pulse == perfect.pulse
			and locked.direction == perfect.direction
	)
	match:cancelKick()
	match.time = penaltyRestart.readyAt + Constants.SetPiece.PenaltyPeriod
	local previousRandom = match.random
	match.random = {
		NextNumber = function(_, lower, upper)
			return (lower + upper) * 0.5
		end,
	}
	match:action("shoot", 0.96, Vector3.new(0, 0, 0.73), 2)
	match.random = previousRandom
	local mistimed = match.pendingKick.penalty
	check(
		"un tir puissant mal synchronisé utilise la fenêtre de dispersion",
		mistimed.grade == "Off"
			and mistimed.velocity.Magnitude > perfect.velocity.Magnitude
			and mistimed.direction.Z > 0.22
	)
	match:cancelKick()
	match:queueRestart("Penalty", "A", Vector3.new(-field.HalfLength + field.PenaltyDistance, 0, 0), 0.15)
	local defending = reachReady()
	check(
		"le gardien local est sélectionné pour le penalty adverse",
		match:penaltyDefender() == match.home[1] and match:snapshot().restart.aim.defending
	)
	match.input, match.inputAt = Vector3.zAxis, match.time
	local line = match.home[1].pos.X
	advance(8)
	check(
		"le gardien garde sa ligne pendant son déplacement latéral",
		match.home[1].pos.X == line and match.home[1].pos.Z > 0.6
	)
	match.time = defending.autoAt
	advance(Constants.SetPiece.PenaltyRunupTicks + 2)
	local flight = match:snapshot().penaltyFlight
	check(
		"la défense du penalty reste active jusqu'au premier contact",
		flight and flight.defending and flight.keeperId == match.home[1].id and flight.facing.X < 0
	)
	match.ball:recordContact("post", nil)
	check("le premier rebond rend les commandes et la caméra au match", match:snapshot().penaltyFlight == nil)
end

do
	local movementProbe = Config.newTeam("H", 1, 1, "4-3-3")[6]
	movementProbe.matchPace = Constants.Player.MatchPace
	movementProbe.pos, movementProbe.vel, movementProbe.face = Vector3.zero, Vector3.zero, Vector3.xAxis
	movementProbe.intent, movementProbe.stamina = Vector3.xAxis * 0.22, 0.58
	local normalStride = table.clone(movementProbe)
	movementProbe.sprint = true
	for tick = 1, 45 do
		Footballers.move(movementProbe, dt, tick * dt)
		Footballers.move(normalStride, dt, tick * dt)
	end
	check(
		"une faible inclinaison avec le sprint tenu conserve la marche et récupère l’endurance",
		(movementProbe.vel - normalStride.vel).Magnitude < 0.001
			and math.abs(movementProbe.stamina - normalStride.stamina) < 0.001
			and movementProbe.stamina > 0.58
	)

	movementProbe.pos, movementProbe.vel = Vector3.zero, Vector3.xAxis * 21
	movementProbe.intent, movementProbe.sprint = Vector3.zAxis, false
	for tick = 1, 18 do
		Footballers.move(movementProbe, dt, tick * dt)
	end
	check(
		"le virage réduit l’élan latéral sans annuler le changement de direction",
		movementProbe.pos.X > 1 and movementProbe.pos.X < 4.25 and movementProbe.vel.Z > 6
	)

	movementProbe.pos, movementProbe.vel = Vector3.zero, Vector3.xAxis * 21
	movementProbe.intent = -Vector3.xAxis
	Footballers.move(movementProbe, dt, dt)
	local firstBrakingStep = 21 - movementProbe.vel.X
	for tick = 2, 36 do
		Footballers.move(movementProbe, dt, tick * dt)
	end
	check(
		"un demi-tour freine dès le premier pas avant la reprise de vitesse",
		firstBrakingStep > 0.8 and firstBrakingStep < 1.4 and movementProbe.vel.X < -8
	)
end

do
	local celebrationOptions = table.clone(options)
	celebrationOptions.presentation = true
	local function stageGoal(side)
		match:start(celebrationOptions)
		match.restart, match.phase = nil, "Playing"
		match.ball.lastTouch = match:team(side)[8]
		match:goal(side, Vector3.new(field.HalfLength, 1, 0))
		return assert(match:snapshot().goalCelebration, "Célébration attendue")
	end

	for _, style in { "Arms", "Fist", "Jump", "Salute" } do
		local goal = stageGoal("H")
		local score = match.score[1]
		local expires = match.phaseAt
		check(
			"une ancienne scène ne déclenche pas la célébration " .. style,
			not match:chooseCelebration(goal.id - 1, style) and not match:chooseCelebration(goal.id, "inconnue")
		)
		check(
			"la célébration " .. style .. " anime le buteur une seule fois",
			match:chooseCelebration(goal.id, style)
				and match.goalScorer.action == Constants.Celebration.Poses[style].action
				and not match:chooseCelebration(goal.id, "Fist")
				and match.score[1] == score
				and match.phaseAt == expires
		)
	end
	local opponentGoal = stageGoal("A")
	check(
		"le choix de l'emote est réservé à un buteur local",
		not opponentGoal.canChoose and not match:chooseCelebration(opponentGoal.id, "Jump")
	)
	local endingGoal = stageGoal("H")
	advance(math.ceil((endingGoal.duration - Constants.Celebration.MinimumRemaining + 0.1) / Constants.Match.Step))
	check(
		"le menu de célébration expire avant la fin de la scène",
		not match:chooseCelebration(endingGoal.id, "Arms")
	)
	check("le passage du but emprunte la même reprise", match:skipScene(endingGoal.id))
	advance(1)
	check(
		"passer la célébration conserve le score et le coup d’envoi adverse",
		match.phase == "Kickoff" and match.restart.side == "A" and match.score[1] == 1
	)

	match:start(options)
	takeReady()
	local shooter = match.home[8]
	shooter.pos, shooter.face = Vector3.new(field.HalfLength - 19, 0, 0), Vector3.xAxis
	match.ball:reset(shooter.pos + Vector3.xAxis)
	match.ball:take(shooter, match.time)
	assert(match:performKick(shooter, "shoot", 0.56, shooter.face, nil, 2))
	completeWindup()
	match.ball.pos = Vector3.new(field.HalfLength + radius - 0.04, radius, field.GoalHalfWidth + 3)
	match.ball.vel = Vector3.xAxis * 60
	advance(1)
	local miss = match:snapshot().missReaction
	check(
		"une frappe qui sort près du montant produit une réaction sans modifier la décision",
		miss
			and miss.cause == "Wide"
			and miss.actorId == shooter.id
			and match.phase == "GoalKick"
			and match.restart.side == "A"
	)
	local restart = match.restart
	local point = match.ball.pos
	check(
		"passer une réaction ne change ni la remise en jeu ni le ballon",
		match:skipScene(miss.id) and match.restart == restart and match.ball.pos == point
	)
end

do
	local featured = table.clone(options)
	featured.presentation = true
	local scenes = Constants.Cinematics
	match:start(featured)
	local entry = assert(match:snapshot().scene, "La scène d’entrée doit être présente")
	local kickoff, initialTime = match.restart, match.time
	local openingPose, _, stride = MatchScenes.pose(match.scene, match.home[2], initialTime + 1)
	check(
		"entrée des équipes en file depuis le tunnel avant la composition",
		entry.kind == "Intro"
			and entry.stage == "Walkout"
			and entry.skippable
			and not match:snapshot().restart.ready
			and openingPose.Z < -60
			and stride.Z > 7
	)
	advance(math.ceil((scenes.WalkoutTime + 0.21) / dt))
	local lineupPose, facing = MatchScenes.pose(match.scene, match.home[2], match.time)
	check(
		"présentation de la composition face aux tribunes",
		match:snapshot().scene.stage == "Lineup" and lineupPose.Z == scenes.LineupZ and facing.Z == -1
	)
	advance(math.ceil((scenes.LineupTime - (match.time - initialTime) + 0.12) / dt))
	check(
		"le dernier plan montre les joueurs à leur poste avant le coup d’envoi",
		match:snapshot().scene.stage == "Kickoff"
	)
	local placed = kickoff.taker.pos
	check(
		"passer l’entrée garde un seul coup d’envoi et le même tireur",
		match:skipScene(entry.id)
			and not match:skipScene(entry.id)
			and match.restart == kickoff
			and kickoff.taker.pos == placed
			and match.clock == 0
			and match.ball.vel == Vector3.zero
			and match:snapshot().restart.ready
	)
	takeReady()
	check("le coup d’envoi après passage mène au jeu actif", match.phase == "Playing" and not match.scene)

	match.clock = match:nominalLimit()
	check("la mi-temps ouvre une scène", match:checkClock() and match:snapshot().scene.kind == "Halftime")
	local breakLeader = match.home[5]
	local walkOff = MatchScenes.pose(match.scene, breakLeader, match.time + 1.65)
	local halfClock = match.clock
	check("le joueur se replie sans déplacer le placement du prochain engagement", walkOff.Z < breakLeader.pos.Z)
	check(
		"passer la mi-temps n’avance pas le chrono",
		match:skipScene(match.scene.id) and match.clock == halfClock
	)
	advance(1)
	check("la seconde période garde le coup d’envoi adverse", match.half == 2 and match.restart.side == "A")

	match:queueRestart("FreeKick", "H", Vector3.new(77, 0, 3), 0.58)
	match:pause()
	local out = match.home[4]
	local replacement = match:snapshot().substitutions.bench[2]
	assert(match.substitutions:request(match, out.id, replacement.id), "Le remplacement doit être accepté")
	local readyAt, autoAt = match.restart.readyAt, match.restart.autoAt
	match:resume()
	local change = assert(match:snapshot().scene, "La scène de remplacement doit être présente")
	check(
		"remplacement présenté depuis la ligne avec les deux joueurs visibles",
		change.kind == "Substitution"
			and change.otherId == out.id
			and change.actorId == replacement.id
			and #change.changes == 1
			and change.point.Z == -field.HalfWidth
			and footballers:FindFirstChild(out.id) ~= nil
			and footballers:FindFirstChild(replacement.id) ~= nil
			and match.home[4].id == replacement.id
	)
	match:action("shoot", 0.7, Vector3.xAxis, 2)
	check(
		"le remplacement ne libère ni la balle ni le sortant avant sa sortie",
		not match.pendingKick
			and not match:snapshot().restart.ready
			and match:skipScene(change.id)
			and not match:skipScene(change.id)
			and not footballers:FindFirstChild(out.id)
			and match.restart.readyAt == readyAt
			and match.restart.autoAt == autoAt
	)
	takeReady()

	match.score, match.clock = { 2, 1 }, match:nominalLimit()
	check(
		"le coup de sifflet final ouvre la scène du vainqueur",
		match:checkClock() and match:snapshot().scene.side == "H"
	)
	local _, _, _, winningPose = MatchScenes.pose(match.scene, match.home[4], match.time + 0.89)
	local _, _, _, losingPose = MatchScenes.pose(match.scene, match.away[4], match.time + 0.89)
	local recorded, finalClock = match.matchRecords.played, match.clock
	check(
		"vainqueur et perdant jouent deux poses distinctes",
		winningPose.mood == "satisfied" and losingPose.mood == "disappointed" and winningPose.arm > losingPose.arm
	)
	check("passer la fin de match laisse le résultat accessible", match:skipScene(match.scene.id))
	advance(math.ceil((scenes.FulltimeTime + 0.5) / dt))
	check(
		"la fin ne rejoue ni le résultat ni le chrono",
		match.phase == "Fulltime"
			and match.score[1] == 2
			and match.score[2] == 1
			and match.clock == finalClock
			and match.matchRecords.played == recorded
			and not match.scene
	)
	match:menu()
	check("revenir au menu efface la scène et la reprise", not match:snapshot().scene and not match.restart)
end

do
	local featured = table.clone(options)
	featured.presentation = true
	local function replaySetup()
		match:start(featured)
		match:clearScene()
		match.phase, match.restart, match.periodStarted = "Playing", nil, true
		match.aiTime, match.selectionLock = match.time + 10, match.time + 10
		for idx, member in match.actors do
			member.pos = Vector3.new(-38 + (idx % 11) * 7.1, 0, if member.side == "H" then 35 else -34)
			member.vel, member.intent = Vector3.zero, Vector3.zero
		end
		return match.home[11], match.away[11], match.home[1]
	end

	local function strike(shooter, point, velocity)
		local ball = match.ball
		ball:reset(point)
		ball.pos = point
		ball:release(shooter, velocity, match.time)
		ball.touchTime = match.time
		ball:recordContact("shoot", shooter)
		match.shotSide = shooter.side
		match.shotReaction = {
			actor = shooter,
			attack = match.attackDir(shooter.side),
			time = match.time,
			sequence = ball.contactSequence,
			reset = ball.resetCount,
		}
	end

	local scorer = replaySetup()
	local shotPoint = Vector3.new(85.5, radius, 3.5)
	local shotVelocity = Vector3.new(78, 4.8, 0)
	strike(scorer, shotPoint, shotVelocity)
	advance(24)
	local goal = assert(match:snapshot().replay, "Le but physique doit marquer un replay")
	check(
		"le franchissement de ligne marque un replay de but avant la fin de la célébration",
		match.score[1] == 1
			and goal.kind == "Goal"
			and goal.actorId == scorer.id
			and not goal.ready
			and goal.fullScreen
	)
	local regularRestartAt = match.phaseAt
	local periodClock = match.clock
	local ticksToReady = math.ceil((Constants.Celebration.SceneDuration - goal.age + 0.06) / dt)
	advance(ticksToReady)
	local playback = assert(match:snapshot().replay, "Le replay du but doit survivre à la célébration")
	check(
		"le replay de but est disponible après la célébration avec un identifiant stable",
		playback.id == goal.id and playback.ready and playback.availableFor > 2 and not match.scene
	)
	check(
		"pendant le replay, l’horloge d’arrêt et la date du coup d’envoi ne changent pas de régime",
		match.phaseAt == regularRestartAt and math.abs(match.clock - periodClock - ticksToReady * dt) < 0.0001
	)
	advance(math.ceil((regularRestartAt - match.time) / dt) + 1)
	check(
		"la lecture disparaît au coup d’envoi adverse avec le même score",
		match.restart and match.restart.side == "A" and match.score[1] == 1 and not match:snapshot().replay
	)
	match:menu()
	check("le retour au menu efface le replay et la reprise", not match:snapshot().replay and not match.restart)

	scorer = replaySetup()
	strike(scorer, Vector3.new(85.5, radius, field.GoalHalfWidth), shotVelocity)
	advance(24)
	local woodwork = assert(match:snapshot().replay, "Un véritable impact sur le montant doit être retenu")
	check(
		"le montant est rejoué en incrustation pendant le rebond sans bloquer le jeu",
		woodwork.kind == "Post"
			and woodwork.ready
			and not woodwork.fullScreen
			and woodwork.actorId == scorer.id
			and math.abs(woodwork.point.Z - field.GoalHalfWidth) < 0.1
			and match.phase == "Playing"
			and match.ball.vel.X < 0
	)
	local postClock = match.clock
	advance(5)
	check(
		"l’incrustation laisse le ballon poursuivre sa trajectoire et l’horloge avancer",
		match.phase == "Playing" and match.clock > postClock + 0.12 and match:snapshot().replay.id == woodwork.id
	)
	match.ball.lastTouch = scorer
	match:goal("H", shotPoint)
	check(
		"un but qui suit le montant supplante le replay de l’impact",
		match:snapshot().replay.kind == "Goal" and match:snapshot().replay.id > woodwork.id
	)

	scorer = replaySetup()
	strike(scorer, Vector3.new(85.5, radius, field.GoalHalfWidth + 1.65), shotVelocity)
	advance(24)
	local chance = assert(match:snapshot().replay, "Le tir près du poteau doit être retenu")
	local restart = assert(match.restart, "Le six mètres doit rester disponible")
	check(
		"une frappe de peu à côté garde le six mètres adverse pendant le replay",
		chance.kind == "Chance" and not chance.fullScreen and restart.kind == "GoalKick" and restart.side == "A"
	)
	local goalKickTime = restart.autoAt
	advance(6)
	check(
		"le replay ne décale pas la prise du six mètres",
		match.restart == restart and restart.autoAt == goalKickTime
	)
	advance(math.ceil(Constants.Replay.LiveWindow / dt) + 1)
	check(
		"le replay d’une occasion expire sans changer le score ni avancer la reprise",
		not match:snapshot().replay
			and match.score[1] == 0
			and (match.restart == restart or (match.phase == "Playing" and match.time >= goalKickTime))
	)

	scorer = replaySetup()
	strike(scorer, Vector3.new(85.5, radius, field.GoalHalfWidth + 16), shotVelocity)
	advance(24)
	check("un tir largement dévissé ne déclenche pas de replay", not match:snapshot().replay and match.restart)

	local _, shooter, goalkeeper = replaySetup()
	goalkeeper.pos, goalkeeper.face = Vector3.new(-99, 0, 0), Vector3.xAxis
	strike(shooter, Vector3.new(-86, 2.4, 3.2), Vector3.new(-53, 12, 0))
	advance(28)
	local save = assert(match:snapshot().replay, "Le plongeon avec déviation doit être retenu")
	check(
		"le plongeon du gardien lance un replay du vrai contact et laisse le jeu actif",
		save.kind == "Save"
			and save.actorId == goalkeeper.id
			and save.otherId == shooter.id
			and match.stats.saves[1] == 1
			and match.phase == "Playing"
			and not match.restart
	)
	_, shooter, goalkeeper = replaySetup()
	goalkeeper.pos, goalkeeper.face = Vector3.new(-99, 0, 0), Vector3.xAxis
	strike(shooter, Vector3.new(-87, radius, 0), -Vector3.xAxis * 46)
	advance(28)
	check(
		"un arrêt bas de routine ne déclenche pas de replay",
		match.stats.saves[1] == 1 and not match:snapshot().replay
	)

	local victim, tackler = replaySetup()
	local contact = Vector3.new(22, 0, -6.5)
	tackler.pos, tackler.face, tackler.actionDirection = contact, Vector3.xAxis, Vector3.xAxis
	tackler.vel = Vector3.xAxis * (Constants.Tackle.RecklessSpeed + 2)
	victim.pos, victim.face = contact + Vector3.xAxis * 1.15, -Vector3.xAxis
	match.ball:reset(contact + Vector3.xAxis * 2.42)
	match.ball:take(victim, match.time)
	assert(match:resolveTackle(tackler, true))
	local foul = assert(match:snapshot().replay, "Une faute avec carton doit être retenue")
	check(
		"la faute avec carton montre l’auteur et la victime sans changer la décision",
		foul.kind == "Foul"
			and foul.actorId == tackler.id
			and foul.otherId == victim.id
			and match.decision.card == "Yellow"
			and match.restart.kind == "FreeKick"
			and match.restart.side == "H"
	)
	local sameRestart = match.restart
	local foulsBefore = match.stats.fouls[2]
	advance(math.ceil(Constants.Replay.LiveWindow / dt) + 1)
	check(
		"la fin de l’incrustation conserve le coup franc et la faute n’est comptée qu’une fois",
		not match:snapshot().replay and match.restart == sameRestart and match.stats.fouls[2] == foulsBefore
	)

	victim, tackler = replaySetup()
	tackler.pos, tackler.face, tackler.actionDirection = contact, Vector3.xAxis, Vector3.xAxis
	victim.pos, victim.face = contact + Vector3.xAxis * 2.15, -Vector3.xAxis
	match.ball:reset(contact + Vector3.xAxis * 3.9)
	match.ball:take(victim, match.time)
	assert(match:resolveTackle(tackler, true))
	check(
		"un coup franc sans sanction importante ne lance pas de replay",
		match.decision.card == nil and not match:snapshot().replay
	)
end

do
	local televised = table.clone(options)
	televised.presentation = true
	local function announcement(kind: string)
		local events = match:snapshot().commentary or {}
		for i = #events, 1, -1 do
			if events[i].kind == kind then
				return events[i]
			end
		end
		return nil
	end

	local function stage()
		match:start(televised)
		match:clearScene()
		match.phase, match.restart, match.periodStarted = "Playing", nil, true
		match.aiTime, match.selectionLock = match.time + 10, match.time + 10
		for index, member in match.actors do
			member.pos = Vector3.new(-42 + (index % 11) * 7.1, 0, if member.side == "H" then 35 else -34)
			member.vel, member.intent = Vector3.zero, Vector3.zero
		end
		return match.home[11], match.away[11]
	end

	local function placeBall(member, position)
		member.pos, member.face = position, Vector3.xAxis * match.attackDir(member.side)
		match.ball:reset(position + member.face)
		match.ball:take(member, match.time)
	end

	match:start(televised)
	local opening = reachReady()
	check("le commentaire de début attend que le ballon soit joué", announcement("Kickoff") == nil)
	match:action("pass", 0.32, opening.taker.face, 2)
	completeWindup()
	local kickOffLine = assert(announcement("Kickoff"), "Annonce du premier contact attendue")
	check(
		"le premier engagement fournit le contexte de début de match",
		kickOffLine.outcome == "Opening" and kickOffLine.side == "H" and kickOffLine.clock == 0
	)
	local kickOffEvents = match:snapshot().commentary
	advance(15)
	check(
		"l’annonce du coup d’envoi garde le même identifiant entre deux snapshots",
		announcement("Kickoff").id == kickOffLine.id and #kickOffEvents == 1
	)

	local scorer = stage()
	placeBall(scorer, Vector3.new(83, 0, 3.5))
	assert(match:performKick(scorer, "shoot", 0.48, Vector3.xAxis, nil, 2))
	check("l'armement d’un tir ne déclenche pas la voix avant le contact", announcement("Shot") == nil)
	completeWindup()
	local shotLine = assert(announcement("Shot"), "Annonce de la frappe attendue")
	check(
		"la frappe confirmée nomme la personne qui tire",
		shotLine.player == scorer.name and shotLine.side == "H"
	)
	advance(42)
	local goalLine = assert(announcement("Goal"), "Annonce du but physique attendue")
	local scoreLine = assert(announcement("Score"), "Annonce de l’évolution du score attendue")
	check(
		"but et score confirment l’ouverture et le nom du buteur",
		goalLine.outcome == "Opener"
			and goalLine.player == scorer.name
			and goalLine.intensity > shotLine.intensity
			and scoreLine.homeScore == 1
			and scoreLine.awayScore == 0
			and scoreLine.id > goalLine.id
	)
	local newestId = scoreLine.id
	match.score = { 1, 2 }
	match.half, match.clock = 2, 5160
	match.ball.lastTouch = scorer
	match:goal("H", Vector3.new(field.HalfLength, radius, 0))
	local equalizer = assert(announcement("Goal"), "Annonce de l’égalisation attendue")
	check(
		"une égalisation tardive est identifiée à son vrai score",
		equalizer.id > newestId
			and equalizer.outcome == "Equalizer"
			and equalizer.late
			and equalizer.homeScore == 2
			and equalizer.awayScore == 2
	)
	match:finish()
	local finalAnnouncement = assert(announcement("Fulltime"), "Annonce de la fin de match attendue")
	check(
		"le résultat parlé contient le score nul final",
		finalAnnouncement.outcome == "Draw"
			and finalAnnouncement.homeScore == 2
			and finalAnnouncement.awayScore == 2
			and finalAnnouncement.side == nil
	)
	match:menu()
	check("le retour au menu efface les commentaires de la rencontre", not announcement("Fulltime"))

	local midfieldPasser = stage()
	local runnerInSpace = match.home[10]
	placeBall(midfieldPasser, Vector3.new(13, 0, 0))
	match:select(midfieldPasser, 3)
	runnerInSpace.pos, runnerInSpace.face = Vector3.new(31, 0, 0), -Vector3.xAxis
	match.away[1].pos = Vector3.new(95, 0, 0)
	match.away[2].pos = Vector3.new(48, 0, 24)
	assert(match:performKick(midfieldPasser, "through", 0.14, Vector3.xAxis, runnerInSpace, 3))
	completeWindup()
	check("une passe en profondeur n’est pas annoncée avant d’arriver", announcement("Through") == nil)
	advance(60)
	local throughLine =
		assert(announcement("Through"), "Annonce de la passe en profondeur réceptionnée attendue")
	check(
		"la passe décisive dans l’espace reconnaît le passeur et le receveur",
		throughLine.player == midfieldPasser.name
			and throughLine.other == runnerInSpace.name
			and throughLine.side == "H"
	)

	local carrier = stage()
	placeBall(carrier, Vector3.new(35, 0, 0))
	match:performFeint(carrier, Vector3.zAxis)
	local feint = assert(carrier.pendingFeint, "Un dribble doit se préparer")
	check("le geste technique n’est commenté qu’après le contact", announcement("Dribble") == nil)
	match.time = feint.at
	match:stepFeint(carrier)
	local dribbleLine = assert(announcement("Dribble"), "Annonce du geste réussi attendue")
	check(
		"la feinte réussie reconnaît le porteur",
		dribbleLine.player == carrier.name and match.ball.owner == carrier
	)

	stage()
	local breakingPlayer, dispossessed = match.home[10], match.away[10]
	local recovery = Vector3.new(-32, 0, 5)
	placeBall(dispossessed, recovery)
	match:collected(dispossessed)
	advance(1)
	breakingPlayer.pos, breakingPlayer.face = recovery, Vector3.xAxis
	match.ball:take(breakingPlayer, match.time)
	match:collected(breakingPlayer)
	advance(1)
	check("une récupération seule ne suffit pas pour annoncer un contre", announcement("Counter") == nil)
	breakingPlayer.pos = Vector3.new(12, 0, 5)
	match.ball.pos = breakingPlayer.pos + Vector3.xAxis
	advance(3)
	local counterLine = assert(announcement("Counter"), "Annonce du contre au franchissement de la ligne médiane")
	check("la contre-attaque est attribuée à l’équipe qui récupère et progresse", counterLine.side == "H")

	local _, shooter = stage()
	local divingKeeper = match.home[1]
	divingKeeper.pos, divingKeeper.face = Vector3.new(-99, 0, 0), Vector3.xAxis
	match.ball:reset(Vector3.new(-86, 2.4, 3.2))
	match.ball:release(shooter, Vector3.new(-53, 12, 0), match.time)
	match.shotSide = shooter.side
	advance(28)
	local saveLine = assert(announcement("Save"), "Annonce du véritable arrêt attendue")
	check(
		"le plongeon confirme le nom du gardien et la parade",
		saveLine.player == divingKeeper.name and saveLine.outcome == "Parry"
	)

	local victim, tackler = stage()
	local collision = Vector3.new(22, 0, -6.5)
	tackler.pos, tackler.face, tackler.actionDirection = collision, Vector3.xAxis, Vector3.xAxis
	tackler.vel = Vector3.xAxis * (Constants.Tackle.RecklessSpeed + 2)
	victim.pos, victim.face = collision + Vector3.xAxis * 1.15, -Vector3.xAxis
	match.ball:reset(collision + Vector3.xAxis * 2.42)
	match.ball:take(victim, match.time)
	assert(match:resolveTackle(tackler, true))
	local foul = assert(announcement("Foul"), "Annonce de la faute sifflée attendue")
	local caution = assert(announcement("Card"), "Annonce du carton jaune attendue")
	check(
		"les commentaires de la faute et du carton décrivent la même décision",
		foul.outcome == "FreeKick"
			and foul.player == tackler.name
			and foul.other == victim.name
			and caution.outcome == "Yellow"
			and caution.player == tackler.name
			and caution.id > foul.id
	)

	stage()
	match:queueRestart("FreeKick", "H", Vector3.new(62, 0, 8), 0.8)
	match:pause()
	local leaving = match.home[4]
	local entering = match:snapshot().substitutions.bench[2]
	assert(match.substitutions:request(match, leaving.id, entering.id))
	check("la demande seule n’annonce pas un remplacement", announcement("Substitution") == nil)
	match:resume()
	local changes = assert(announcement("Substitution"), "Annonce du remplacement réellement effectué attendue")
	check(
		"le remplacement nomme le joueur entrant et le sortant",
		changes.player == entering.name and changes.other == leaving.name and changes.count == 1
	)

	local wideShooter = stage()
	local kickPoint = Vector3.new(85.5, radius, field.GoalHalfWidth + 1.65)
	match.ball:reset(kickPoint)
	match.ball:release(wideShooter, Vector3.new(78, 4.8, 0), match.time)
	match.ball:recordContact("shoot", wideShooter)
	match.shotReaction = {
		actor = wideShooter,
		attack = 1,
		time = match.time,
		sequence = match.ball.contactSequence,
		reset = match.ball.resetCount,
	}
	advance(24)
	local missed = assert(announcement("Miss"), "Annonce de l’occasion manquée attendue")
	check(
		"l’occasion manquée annonce un vrai tir à côté sans créer de but",
		missed.player == wideShooter.name and missed.outcome == "Wide" and match.restart.kind == "GoalKick"
	)
	local postShooter = stage()
	local postPoint = Vector3.new(85.5, radius, field.GoalHalfWidth)
	match.ball:reset(postPoint)
	match.ball:release(postShooter, Vector3.new(78, 3.5, 0), match.time)
	advance(24)
	local postLine = assert(announcement("Post"), "Annonce de la frappe sur le montant attendue")
	check(
		"le poteau est annoncé sans modifier le score",
		postLine.player == postShooter.name and match.score[1] == 0
	)

	stage()
	match.score, match.clock = { 1, 0 }, match:nominalLimit()
	assert(match:checkClock())
	local breakAnnouncement = assert(announcement("Halftime"), "Annonce de la pause attendue")
	check(
		"la mi-temps parle du score de la première période",
		breakAnnouncement.homeScore == 1 and breakAnnouncement.awayScore == 0 and match.phase == "Halftime"
	)

	stage()
	for index = 1, 12 do
		match.commentary:emit(match, "Score", 1, { homeScore = index, awayScore = 0 })
	end
	local window = match:snapshot().commentary
	check(
		"une rafale d’événements garde seulement huit annonces récentes et ordonnées",
		#window == 8 and window[1].homeScore == 5 and window[8].id - window[1].id == 7
	)
	window[8].homeScore = 0
	check("un snapshot ne modifie pas les données d’annonce", announcement("Score").homeScore == 12)
	local lastAnnouncementId = window[8].id
	match.time += 6.1
	check("les annonces obsolètes expirent avant d’atteindre le client", not match:snapshot().commentary)
	match:menu()
	match:start(televised)
	takeReady()
	check(
		"une nouvelle rencontre garde des identifiants monotones",
		announcement("Kickoff").id > lastAnnouncementId
	)

	local silent = table.clone(televised)
	silent.mode, silent.drill = "Academy", "power_shot"
	match:start(silent)
	match:action("shoot", 0.6, Vector3.xAxis, 2)
	completeWindup()
	check("l’exercice de tir reste libre de commentaires de match", not match:snapshot().commentary)
	match:menu()
end

footballers:Destroy()
ballPart:Destroy()
return passed
