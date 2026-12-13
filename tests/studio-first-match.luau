-- Run in Studio's Server DataModel. A separate match avoids editing the local player's profile.
local server = game.ServerScriptService.PleinAxeServer
local shared = game.ReplicatedStorage.PleinAxe
local Catalog = require(shared.AcademyCatalog)
local Match = require(server.Match)
local folder = Instance.new("Folder")
local ball = Instance.new("Part")
local m = Match.new({ footballers = folder, ball = ball })
local checked = 0
local function check(value, note)
	assert(value, note)
	checked += 1
end
local function advance(n)
	for _ = 1, n do
		m:step(1 / 60)
	end
end
local function open(step)
	m:start({
		mode = "Academy",
		drill = Catalog.IntroId,
		mandatory = true,
		introProgress = step,
		home = 1,
		away = 2,
		homeKit = 2,
		awayKit = 1,
		formation = "4-4-2",
		tactic = "Attack",
		width = 3,
		depth = 2,
		press = 1,
		duration = 1,
		difficulty = 1,
	})
	return m.academy
end
for i, id in Catalog.Intro do
	local first = open(i - 1)
	check(first.lesson == id and first.progress == i - 1, id .. " : reprise")
	check(#m.actors == 8 and #folder:GetChildren() == 8, id .. " : effectif")
	local entry = first:tempo(m)
	advance(17)
	local slow = first:tempo(m)
	advance(473)
	check(first:isActive() and first.progress == i - 1, id .. " : attente sans validation")
	check(first.helped and first:tempo(m) == 1, id .. " : sortie du ralenti")
	if i > 2 and i < 10 then
		check(entry == 1 and slow < 0.7, id .. " : entrée au ralenti")
	end
	check(first:snapshot().mandatory, id .. " : accès protégé")
	if id == "receive" then
		check(m.ball.owner == m.selected and first.received, "contrôle de la remise de l’IA")
	end
	if id == "freedom" then
		check(first.played == 0 and m.ball.owner == m.selected, "aucun décompte ou tacle avant le premier geste")
	end
	if id == "short_pass" then
		m:action("shoot", 0.6, Vector3.xAxis, 3)
		check(not m.pendingKick, "tir interdit lors de la passe")
		m:action("pass", 0.35, -Vector3.xAxis, 1, nil, nil, Vector3.new(29, 0, 9))
		advance(335)
		check(first.progress == 3 and first.tries > 0 and m.ball.owner == m.selected, "perte sans régression")
	end
end
-- Follow the actual run into both gates. A held direction must not lose a
-- movement tick or carry the receiver past the incoming feed.
local course = open(0)
local cut = course.cut
for _ = 1, 130 do
	m.input, m.inputAt, m.sprint = Vector3.xAxis, m.time, course.progress >= 1
	advance(1)
	if course.progress == 2 then
		break
	end
	check(not course.nextAt, "course continue après la première porte")
end
check(course.progress == 2 and course.nextAt, "deux portes franchies")
local x, speed = m.selected.pos.X, m.selected.vel.Magnitude
advance(4)
check(m.selected.pos.X > x and m.selected.vel.Magnitude < speed, "le joueur freine pendant la transition")
for _ = 1, 200 do
	m.input, m.inputAt, m.sprint = Vector3.xAxis, m.time, true
	advance(1)
	if course.received then
		break
	end
end
check(course.received and course.cut == cut and course.faults == 0, "réception sans coupure")
course:finish(false, "Essai")
check(course:snapshot().reframe and course.cut == cut, "fondu avant le changement de plan")
advance(150)
check(course.cut == cut + 1 and course.progress == 2 and course.faults == 1, "une seule coupe sur nouvel essai")
local duel = open(6)
m:action("switch", 0, Vector3.zero, 2)
advance(76)
check(duel.progress == 7, "changement du joueur")
m:action("press", 0, Vector3.zero, 2)
check(duel.progress == 7, "attend l’arrivée du presseur")
advance(240)
check(duel.progress == 8, "presseur arrivé")
local last = open(9)
m:action("pass", 0.21, Vector3.new(1, 0, -1).Unit, 3, nil, nil, Vector3.new(82, 0, -10))
advance(100)
check(last.contribution and last.progress == 9, "vraie passe, mini-match encore actif")
advance(1100)
check(last.done and last.progress == 10, "fin de partie")
m:menu()
check(not m.academy and m.phase == "Menu" and #m.actors == 22, "retour à onze contre onze")
folder:Destroy()
ball:Destroy()
return game.HttpService:JSONEncode({ checks = checked, checkpoints = #Catalog.Intro })
