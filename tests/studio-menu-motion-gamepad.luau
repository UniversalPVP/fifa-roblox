-- Run as a temporary LocalScript under PlayerScripts in Play Solo, on Match.
-- It must share the game's ModuleScript cache to exercise the live menu handler.
-- This does not emulate a hardware connection or Roblox's native A-button dispatch.
local player = game.Players.LocalPlayer
local client = player.PlayerScripts.PleinAxeClient
local interface = require(client.Interface)
local navigation = require(client.MenuNavigation)
local render = game:GetService("RunService").RenderStepped
local gui = game:GetService("GuiService")
local ui
local update = interface.updateFrame
interface.updateFrame = function(self, ...)
	interface.updateFrame = update
	ui = self
	return update(self, ...)
end
render:Wait()
render:Wait()
interface.updateFrame = update
assert(ui and ui.menu.Visible and ui.menuPage == "Match", "Exécuter le LocalScript depuis Match rapide")
local checks = 0
local function check(ok, message)
	assert(ok, message)
	checks += 1
end
local function press(code)
	ui:navigationInput({ UserInputType = Enum.UserInputType.Gamepad1, KeyCode = code }, false)
	render:Wait()
	render:Wait()
end
local function section(name)
	check(ui.menuPage == name and ui.pages[name].Visible and gui.SelectedObject == ui.tabs[name], name)
end
press(Enum.KeyCode.ButtonR1)
section("Career")
press(Enum.KeyCode.ButtonR1)
section("PlayerCareer")
local began = os.clock()
while ui.menuContent.GroupTransparency > 0 and os.clock() - began < 0.4 do
	render:Wait()
end
local readDelay = os.clock() - began
check(ui.menuContent.GroupTransparency == 0 and ui.menuScene.showcase, "Le vestiaire attend la caméra")
press(Enum.KeyCode.ButtonR1)
section("Tactics")
press(Enum.KeyCode.ButtonL1)
section("PlayerCareer")
press(Enum.KeyCode.ButtonL1)
section("Career")
press(Enum.KeyCode.ButtonL1)
section("Match")
navigation.activate(gui.SelectedObject)
render:Wait()
check(gui.SelectedObject == ui.pageEntry.Match, "Focus du contenu")
press(Enum.KeyCode.ButtonB)
section("Match")
task.wait(0.26)
check(not ui.pageMotion.exit.Visible and ui.menuContent.GroupTransparency == 0, "Couche résiduelle")
return { checks = checks, secondsAfterFocus = readDelay }
