-- Start from a fresh Play session before the first visit to the gallery or locker room.
-- Play Solo client. Observe the actual posed models and ball without advancing their clocks.
local player = game.Players.LocalPlayer
local menu = player.PlayerGui.PleinAxe.Menu
local venue = workspace.PleinAxeAccueil
local rail = menu.Ecran.Navigation
local input = game.UserInputService:CreateVirtualInput()
local function click(button)
	local p = game.GuiService:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize / 2
	input:SendMousePosition(p)
	task.wait()
	input:SendMouseButton(p, Enum.UserInputType.MouseButton1, true, 1)
	task.wait()
	input:SendMouseButton(p, Enum.UserInputType.MouseButton1, false, 1)
end
local function sample(seconds, callback)
	local start = os.clock()
	while os.clock() - start < seconds do
		game:GetService("RunService").Heartbeat:Wait()
		if callback(os.clock() - start) then
			break
		end
	end
end
local function bootDistance(boot, center)
	local p = boot.CFrame:PointToObjectSpace(center)
	local half = boot.Size * 0.5
	return (p - Vector3.new(
		math.clamp(p.X, -half.X, half.X),
		math.clamp(p.Y, -half.Y, half.Y),
		math.clamp(p.Z, -half.Z, half.Z)
	)).Magnitude
end

assert(menu.Visible and menu.Ecran.Contenu.Match.Visible, "Démarrer sur Match rapide")
local hero = venue:WaitForChild("Joueur de présentation")
local ball = venue["Ballon de présentation"]
local warmup = venue:WaitForChild("Joueur aux étirements")
local jogger = venue:WaitForChild("Joueur à l’échauffement")
local jogStart = jogger.Root.Position
local jogDistance = 0
local left, right = hero["Crampon gauche"], hero["Crampon droit"]
local radius = ball.Size.Y * 0.5
-- The ball can still be on the ground while one boot is already
-- scooping it. Only record a reference when BOTH boots are at rest.
local scene = require(player.PlayerScripts.PleinAxeClient.MenuVenue)
local keepUps = require(player.PlayerScripts.PleinAxeClient.MenuKeepUps)
local ground = scene.origin + scene.playerPosition
local pose = CFrame.lookAt(ground, ground + Vector3.new(0.45, 0, -1))
local scale = hero:GetAttribute("RigScale")
local homeL, homeR = pose * (keepUps.stance(-1) * scale), pose * (keepUps.stance(1) * scale)
local rest, active, finished, peaks, direction = nil, false, false, 0, 0
local last, contact, side, turns = nil, nil, nil, {}
local apex, support, supportError = 0, 0, 0
sample(95, function()
	-- The player can complete a whole number of laps during the idle sequence.
	jogDistance = math.max(jogDistance, (jogger.Root.Position - jogStart).Magnitude)
	local y = ball.Position.Y
	if
		not rest
		and y <= radius + 0.04
		and (left.Position - homeL).Magnitude < 0.02
		and (right.Position - homeR).Magnitude < 0.02
	then
		rest = { ball = ball.CFrame, feet = { left.Position, right.Position } }
	end
	if not rest then
		return
	end
	active = active or y > radius + 0.62 * scale
	local delta = if last then y - last else 0
	if active then
		apex = math.max(apex, y)
		support = math.max(support, math.min(left.Position.Y, right.Position.Y))
		supportError = math.max(
			supportError,
			math.min((left.Position - rest.feet[1]).Magnitude, (right.Position - rest.feet[2]).Magnitude)
		)
		if delta > 0.002 and direction == -1 and last > radius + 0.18 * scale then
			table.insert(turns, { side = side, clearance = contact - radius })
		elseif delta < -0.002 and direction == 1 and last > radius + 0.62 * scale then
			peaks += 1
		end
		if y <= rest.ball.Y + 0.002 and peaks > 0 then
			finished = true
			return true
		end
	end
	if math.abs(delta) > 0.002 then
		direction = math.sign(delta)
	end
	local a, b = bootDistance(left, ball.Position), bootDistance(right, ball.Position)
	side, contact = if a < b then "G" else "D", math.min(a, b)
	last = y
end)
assert(
	finished and peaks == #turns + 1 and peaks >= 2,
	string.format("Série incomplète (%d pics / %d touches)", peaks, #turns)
)
-- Each pattern is the observed boot order BETWEEN the scoop and cushion.
-- The first character denotes the preferred boot, which may be mirrored.
local preferred = if hero:GetAttribute("PreferredFoot") == "G"
		or hero:GetAttribute("PreferredFoot") == "Left"
	then "G"
	else "D"
local pattern = ""
for _, turn in turns do
	assert(math.abs(turn.clearance) < 0.21, "Contact éloigné du " .. turn.side .. " " .. turn.clearance)
	pattern ..= if turn.side == preferred then "P" else "A"
end
local known = { "PPPPAAA", "PPPPAA", "PPAAA", "PPPPPAAA", "PPPAAAAPP", "PPPAA", "P" }
assert(table.find(known, pattern), "Ordre des touches " .. pattern)
assert(
	support < 0.24 and supportError < 0.12,
	string.format("Pied d’appui mobile (hauteur %.3f, dérive %.3f)", support, supportError)
)
task.wait(0.9)
assert((ball.Position - rest.ball.Position).Magnitude < 0.02, "Ballon au repos")
assert(jogDistance > 2 and warmup ~= jogger, "Atelier de terrain")

local function faces(a, b)
	local axis = b["Tête"].Position - a["Tête"].Position
	return a["Tête"].CFrame.LookVector:Dot(axis.Unit)
end
click(rail.Tactics)
local bothFace, firstGesture, response = 0, nil, nil
local a = venue:WaitForChild("Équipe · gauche", 8)
local b = venue:WaitForChild("Équipe · centre", 8)
sample(8, function(t)
	bothFace = math.max(bothFace, math.min(faces(a, b), faces(b, a)))
	if faces(a, b) > 0.68 and faces(b, a) > 0.68 then
		if a.Root.CFrame:PointToObjectSpace(a["Main droit"].Position).Z < -0.41 and not firstGesture then
			firstGesture = t
		end
		if
			firstGesture
			and t > firstGesture + 0.6
			and b.Root.CFrame:PointToObjectSpace(b["Main gauche"].Position).Z < -0.41
		then
			response = t
		end
	end
end)
assert(bothFace > 0.7 and firstGesture and response, "Échange de regards et de gestes")
click(rail.PlayerCareer)
local career = venue:WaitForChild("Joueur carrière", 8)
local mate = venue:WaitForChild("Partenaire au vestiaire", 8)
local hem, lockerGaze = math.huge, 0
local jersey = career["Maillot sculpté"]
local length, extension = jersey.Size.Y, 0
sample(13, function()
	extension = math.max(extension, jersey.Size.Y - length)
	for _, spec in { { "Main gauche", -1 }, { "Main droit", 1 } } do
		local hand = career.Root.CFrame:PointToObjectSpace(career[spec[1]].Position)
			/ career:GetAttribute("RigScale")
		hem = math.min(hem, (hand - Vector3.new(spec[2] * 0.36, -0.46, -0.37)).Magnitude)
	end
	lockerGaze = math.max(lockerGaze, math.min(faces(career, mate), faces(mate, career)))
end)
assert(hem < 0.16 and lockerGaze > 0.7, "Geste au maillot et échange au vestiaire")
assert(
	extension > 0.015 and math.abs(jersey.Size.Y - length) < 0.005,
	"Le tissu doit suivre le geste puis reprendre sa taille"
)
assert(mate:GetAttribute("Number") ~= career:GetAttribute("Number"), "Numéro du partenaire")
click(rail.Match)
task.wait(4)
return {
	peaks = peaks,
	contacts = turns,
	height = apex,
	plantedDrift = supportError,
	plantedHeight = support,
	jogDistance = jogDistance,
	gaze = bothFace,
	answerAfter = response - firstGesture,
	hem = hem,
	jerseyExtension = extension,
	lockerGaze = lockerGaze,
}
