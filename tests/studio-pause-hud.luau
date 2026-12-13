-- Studio Client. Start from active quick play with keyboard and mouse.
-- Leave replay and set pieces before starting. This test resumes without making a substitution.
local ui = game:GetService("Players").LocalPlayer.PlayerGui.PleinAxe
local input = game:GetService("UserInputService"):CreateVirtualInput()
local gui = game:GetService("GuiService")
local hud, panel = ui.Match, ui.Interruption
local samples = 0

local function verify(paused)
	local untilTime = os.clock() + 0.30
	repeat
		game:GetService("RunService").RenderStepped:Wait()
		assert(
			panel.Visible == paused and hud.Visible ~= paused and not ui.Menu.Visible,
			"Affichage concurrent ou absent"
		)
		samples += 1
	until os.clock() >= untilTime
end

local function press(k)
	input:SendKey(true, k, false)
	task.wait(0.08)
	input:SendKey(false, k, false)
	task.wait(0.42)
end

local function click(name)
	for _, b in panel:GetDescendants() do
		if b.Name == name and b:IsA("GuiButton") then
			local p = b.AbsolutePosition + b.AbsoluteSize / 2 + gui:GetGuiInset()
			input:SendMousePosition(p)
			task.wait(0.08)
			input:SendMouseButton(p, Enum.UserInputType.MouseButton1, true, 0)
			task.wait(0.05)
			input:SendMouseButton(p, Enum.UserInputType.MouseButton1, false, 0)
			task.wait(0.45)
			return
		end
	end
	error("Bouton absent " .. name)
end

verify(false)
press(Enum.KeyCode.P)
verify(true)
click("Remplacements")
assert(panel.Remplacements.Visible, "Feuille de changement absente")
verify(true)
press(Enum.KeyCode.Backspace)
assert(not panel.Remplacements.Visible, "Feuille non refermée")
verify(true)
click("Continuer")
verify(false)
return { samples = samples, resumed = hud.Visible }
