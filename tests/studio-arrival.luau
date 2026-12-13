-- Play Solo client on an empty profile. Run before clicking the recommendation.
-- Test on the ordinary project or on the local copy of build-profile-studio.ps1.
local gui = game.Players.LocalPlayer:WaitForChild("PlayerGui")
local launch = gui:WaitForChild("PleinAxeLaunch", 10)
local deadline = os.clock() + 9
repeat
	task.wait()
until launch:GetAttribute("Stage") == "Tip" or os.clock() > deadline
assert(launch.Enabled and launch:GetAttribute("Stage") == "Tip", "Missing welcome")
local shell = launch.Pelouse.Affiche
local menu = gui.PleinAxe.Menu
assert(not menu.Interactable and not game.GuiService.SelectedObject, "Focus behind welcome")
assert(not shell.Logo.Visible and not shell.Chargement.Visible and shell.Conseil.Visible, "Panels overlap")
local count, total = launch:GetAttribute("Resolved"), launch:GetAttribute("Total")
local bar = shell.Chargement.Barre["Réalisé"]
assert(math.abs(bar.Size.X.Scale - count / total) < 1e-5, "Progress out of sync")
local message = shell.Conseil.Message
assert(
	message.TextFits and message.Text:find("Le clavier et la souris restent entièrement compatibles.", 1, true),
	"Truncated message"
)
local choice = shell.Conseil.Masquer
local proceed = shell.Conseil.Continuer
assert(proceed.AbsolutePosition.X + proceed.AbsoluteSize.X < choice.AbsolutePosition.X, "Touch targets overlap")
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local function press(key)
	virtual:SendKey(true, key, false)
	task.wait(0.06)
	virtual:SendKey(false, key, false)
	task.wait(0.18)
end
press(Enum.KeyCode.DPadRight)
press(Enum.KeyCode.ButtonA)
assert(choice:GetAttribute("Checked") and launch.Enabled, "DPad and ButtonA")
press(Enum.KeyCode.Return)
assert(not choice:GetAttribute("Checked") and launch.Enabled, "Return toggles the checkbox")
press(Enum.KeyCode.Space)
assert(choice:GetAttribute("Checked"), "Space toggles the checkbox")
press(Enum.KeyCode.Left)
press(Enum.KeyCode.Return)
task.wait(0.28)
assert(launch.Enabled and launch:GetAttribute("Stage") == "Transition", "No handoff to the pitch")
deadline = os.clock() + 8
local guide
repeat
	task.wait()
	guide = gui.PleinAxe:FindFirstChild("PremierePartie", true)
until (not launch.Enabled and guide and guide.Visible) or os.clock() > deadline
assert(
	launch:GetAttribute("Stage") == "Hidden" and not menu.Visible and guide and guide.Visible,
	"First lesson missing"
)
assert(workspace.CurrentCamera:FindFirstChild("ReperesApprentissage"), "Missing gate")
return {
	enteredPitch = true,
	arrival = launch:GetAttribute("ArrivalTime"),
	resolved = count,
	total = total,
	deferred = launch:GetAttribute("Deferred"),
	dismissed = true,
}
