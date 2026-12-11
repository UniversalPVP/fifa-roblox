-- Play Solo, client, from Match rapide. Sample the live GUI after actual input events.
local player = game.Players.LocalPlayer
local menu = player.PlayerGui.PleinAxe.Menu
local base = menu.Ecran
local pages, exit, rail = base.Contenu, base.SortieRubrique, base.Navigation
local location = base.Entete.Lieu
local blur = game.Lighting.CalmeCoursive
local gui = game:GetService("GuiService")
local render = game:GetService("RunService").RenderStepped
local input = game:GetService("UserInputService"):CreateVirtualInput()
local canUse = require(player.PlayerScripts.PleinAxeClient.MenuNavigation).isAvailable
local checks = 0
local function check(ok, message)
	assert(ok, message)
	checks += 1
end
local function click(button)
	local p = gui:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize / 2
	input:SendMousePosition(p)
	render:Wait()
	input:SendMouseButton(p, Enum.UserInputType.MouseButton1, true, 1)
	render:Wait()
	input:SendMouseButton(p, Enum.UserInputType.MouseButton1, false, 1)
	render:Wait()
end
local function key(code)
	input:SendKey(true, code, false)
	render:Wait()
	input:SendKey(false, code, false)
	render:Wait()
end
local function between(value)
	return value > 0.001 and value < 0.999
end
local frames = { entry = 0, exit = 0, title = 0, blur = 0, moving = 0 }
local eye = workspace.CurrentCamera.CFrame.Position
local function sample()
	local camera = workspace.CurrentCamera.CFrame.Position
	if between(pages.GroupTransparency) then
		frames.entry += 1
		if (camera - eye).Magnitude > 0.002 then
			frames.moving += 1
		end
	end
	eye = camera
	if exit.Visible and between(exit.GroupTransparency) then
		frames.exit += 1
	end
	if between(location.TextTransparency) then
		frames.title += 1
	end
	if blur.Enabled and blur.Size > 0.1 then
		frames.blur += 1
	end
end
check(pages.Match.Visible and not gui.ReducedMotionEnabled, "Commencer sur Match rapide, animations activées")
local observer = render:Connect(sample)
click(rail.Settings)
local retired = exit:FindFirstChild("Match")
check(rail.Settings.OngletActif.Visible and pages.Settings.Visible, "Nouvelle destination active")
check(retired and not canUse(retired:FindFirstChild("Configurer", true)), "Ancienne action encore disponible")
task.wait(0.35)
observer:Disconnect()
for kind, count in frames do
	check(count > 0, "Aucune image intermédiaire pour " .. kind)
end
check(not exit.Visible and not pages.Match.Visible and pages.Settings.Position.Y.Offset == 0, "Fin du fondu")
click(pages.Settings:FindFirstChild("Modifier", true))
task.wait(0.23)
check(pages.Controls.Visible and location.TextTransparency == 0, "Le nom du même lieu a clignoté")
key(Enum.KeyCode.Backspace)
task.wait(0.20)
check(pages.Settings.Visible and gui.SelectedObject == pages.Settings.Panneau.Modifier, "Retour et focus")
click(rail.Tactics)
render:Wait()
check(pages.GroupTransparency > 0.9, "La fiche masque le plan de groupe")
click(rail.Career)
click(rail.Academy)
click(rail.Career)
click(rail.Match)
task.wait(0.36)
check(pages.Match.Visible and not exit.Visible, "Interruption ou inversion")
local visible = 0
for _, layer in pages:GetChildren() do
	if layer:IsA("Frame") and layer.Visible then
		visible += 1
	end
end
check(visible == 1 and pages.GroupTransparency == 0 and location.Text == "CENTRE DU MÉRIDIEN", "État final")
task.wait(1.3)
check(not blur.Enabled and blur.Size == 0, "Flou résiduel")
check(
	pages.Match.Visible and not exit.Visible and pages.GroupTransparency == 0 and location.TextTransparency == 0,
	"Un ancien fondu a repris"
)
return { checks = checks, frames = frames }
