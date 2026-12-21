-- Play Solo, client, starting on Match rapide. Uses real clicks on the rendered menu.
local player = game:GetService("Players").LocalPlayer
local menu = player.PlayerGui.PleinAxe.Menu
local rail, pages = menu.Ecran.Navigation, menu.Ecran.Contenu
local input = game:GetService("UserInputService"):CreateVirtualInput()
local gui = game:GetService("GuiService")
local camera = workspace.CurrentCamera
local venue = workspace.PleinAxeAccueil
local origin = require(player.PlayerScripts.PleinAxeClient.MenuVenue).origin
local checks = 0
local function check(ok, message)
	assert(ok, message)
	checks += 1
end
local function hover(button)
	local p = gui:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize / 2
	input:SendMousePosition(p)
	return p
end
local function click(button)
	local p = hover(button)
	task.wait()
	input:SendMouseButton(p, Enum.UserInputType.MouseButton1, true, 1)
	task.wait()
	input:SendMouseButton(p, Enum.UserInputType.MouseButton1, false, 1)
	task.wait()
end
local function eye()
	return camera.CFrame.Position - origin
end
local function insidePortrait(model, aperture)
	local point, visible = camera:WorldToViewportPoint(model["Tête"].Position)
	local offset = Vector2.new(point.X, point.Y) - (aperture.AbsolutePosition - menu.ArrierePlan.AbsolutePosition)
	return visible
		and offset.X > 0
		and offset.Y > 0
		and offset.X < aperture.AbsoluteSize.X
		and offset.Y < aperture.AbsoluteSize.Y
end

check(pages.Match.Visible and camera.CameraType == Enum.CameraType.Scriptable, "Accueil en caméra libre")
local first = eye()
hover(rail.Tactics)
task.wait(0.55)
check(pages.Match.Visible and (eye() - first).Magnitude < 0.6, "Le survol a déplacé la caméra")
click(rail.Tactics)
local bypass, tunnel, gallery, group, steps = false, false, false, false, 0
local closeup = false
local clearance = math.huge
local previous = eye()
local deadline = os.clock() + 7.4
while os.clock() < deadline do
	local dt = game:GetService("RunService").Heartbeat:Wait()
	local p = eye()
	clearance = math.min(
		clearance,
		Vector2.new(p.X + 1.6, p.Z - 21).Magnitude - 3.35,
		Vector2.new(p.X - 1.45, p.Z - 14.4).Magnitude
	)
	if p.Z > 32 and p.Z < 36 then
		assert(p.X > 4.7 or p.Y > 5, "Passage à travers le filet")
		bypass = true
	elseif p.Z > 47 and p.Z < 63 then
		assert(math.abs(p.X) < 7, "Sortie du tunnel")
		tunnel = true
	elseif p.Z > 74 and p.Z < 77 then
		gallery = true
		group = group or (venue:FindFirstChild("Équipe · centre") ~= nil and pages.GroupTransparency > 0.90)
	end
	if gallery and p.Z > 80 and camera.FieldOfView < 43 and pages.GroupTransparency > 0.9 then
		closeup = true
	end
	if (p - previous).Magnitude > 0.1 then
		steps += 1
	end
	assert((p - previous).Magnitude < math.max(12, dt * 155), "Saut de caméra")
	previous = p
end
check(steps > 15 and bypass and tunnel and gallery, "Parcours du terrain à la galerie incomplet")
check(clearance > 1.8, "La caméra traverse la boucle d’échauffement")
check(group, "Plan de groupe absent")
check(closeup, "Portrait cinématique du joueur sélectionné")
local teamPage = pages.Tactics
local portrait = teamPage:FindFirstChild("Portrait", true)
local card = teamPage:FindFirstChild("CarteJoueur", true)
local function displayed()
	for _, name in { "Équipe · gauche", "Équipe · centre", "Équipe · droite" } do
		local actor = venue:FindFirstChild(name)
		if actor and actor:GetAttribute("DisplayName") == card.Nom.Text then
			return actor
		end
	end
	return nil
end
local initial = displayed()
check(initial and insidePortrait(initial, portrait), "Portrait initial")
local old = eye()
click(teamPage:FindFirstChild("Joueur14", true))
task.wait(1.45)
local sub = displayed()
check(
	sub and sub ~= initial and sub:GetAttribute("Number") == 14 and insidePortrait(sub, portrait),
	"Remplaçant cadré"
)
check((eye() - old).Magnitude > 0.8, "Travelling entre les joueurs")

click(rail.PlayerCareer)
task.wait(4.2)
local career = venue:FindFirstChild("Joueur carrière")
local window = pages.PlayerCareer.Joueur.Apercu
check(pages.PlayerCareer.Visible and career and insidePortrait(career, window), "Personnage dans le vestiaire")
check(career:GetAttribute("DisplayName") == pages.PlayerCareer.Joueur.Identite.Nom.Text, "Identité de carrière")
local movedFrom = eye()
click(rail.Academy)
task.wait(0.39)
local interrupted = eye()
click(rail.Career)
check((eye() - interrupted).Magnitude < 6 and (interrupted - movedFrom).Magnitude > 0.5, "Interruption sans coupe")
task.wait(3.9)
check(pages.Career.Visible and eye().X < -30 and eye().Z > 74, "Salle tactique après interruption")
click(rail.Settings)
task.wait(2.6)
check(
	pages.Settings.Visible and eye().Z > 66 and eye().Z < 72 and game.Lighting.CalmeCoursive.Size > 4,
	"Coursive et flou"
)
click(rail.Academy)
task.wait(3.8)
check(
	pages.Academy.Visible and eye().Z < -16 and game.Lighting.CalmeCoursive.Size < 0.1,
	"Vue du terrain et netteté"
)
click(rail.Match)
task.wait(2)
check(
	pages.Match.Visible and eye().Z < -7 and venue:FindFirstChild("Ballon de présentation"),
	"Retour au joueur et au ballon"
)
return { checks = checks, movingFrames = steps, clearance = clearance }
