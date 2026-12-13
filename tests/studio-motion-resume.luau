-- Play Solo client. Start at kickoff. Check stale movement across pause/resume.
local net = game.ReplicatedStorage.PleinAxe.Net
local ui = game.Players.LocalPlayer.PlayerGui.PleinAxe
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local function key(k)
	virtual:SendKey(true, k, false)
	task.wait(0.1)
	virtual:SendKey(false, k, false)
end
key(Enum.KeyCode.E)
task.wait(0.8)
local old = net.State.OnClientEvent:Wait().motionEpoch
assert(old, "Engagement sans trame de jeu")
key(Enum.KeyCode.P)
task.wait(0.95)
local button = ui.Interruption:FindFirstChild("Continuer", true)
local p = game.GuiService:GetGuiInset() + button.AbsolutePosition + button.AbsoluteSize * 0.5
virtual:SendMousePosition(p)
task.wait(0.08)
virtual:SendMouseButton(p, Enum.UserInputType.MouseButton1, true, 1)
task.wait(0.08)
virtual:SendMouseButton(p, Enum.UserInputType.MouseButton1, false, 1)
task.wait(0.85)
local epoch = net.State.OnClientEvent:Wait().motionEpoch
assert(epoch and old ~= epoch, "Numéro de période inchangé")
local latest, count = 0, 0
local conn = net.Motion.OnClientEvent:Connect(function(packet)
	if buffer.readu32(packet, 1) == epoch then
		latest = buffer.readu32(packet, 29)
		count += 1
	end
end)
local function move(id, n, x)
	net.Command:FireServer("Move", { epoch = id, seq = n, x = x, z = 0 })
	task.wait(0.09)
end
move(old, 1005, 1)
move(epoch, 1004.5, 1)
move(epoch, 1003, 0 / 0)
task.wait(0.2)
local rejected = latest < 1000 and count > 0
move(epoch, 1001, 0)
task.wait(0.18)
local confirmed = latest
move(epoch, 1000, 1)
task.wait(0.2)
conn:Disconnect()
assert(rejected and confirmed == 1001 and latest == confirmed, "Mouvement périmé ou invalide pris en compte")
return { previous = old, current = epoch, confirmed = confirmed, packets = count, rejected = rejected }
