-- Run after visiting the gallery. Conversations continue while the camera moves;
-- the second exchange does not necessarily involve the same pair or the same hands.
local menu = game.Players.LocalPlayer.PlayerGui.PleinAxe.Menu
local venue = workspace.PleinAxeAccueil
local tab = menu.Ecran.Navigation.Tactics
local input = game.UserInputService:CreateVirtualInput()
local pt = game.GuiService:GetGuiInset() + tab.AbsolutePosition + tab.AbsoluteSize / 2
input:SendMousePosition(pt)
task.wait(0.08)
input:SendMouseButton(pt, Enum.UserInputType.MouseButton1, true, 1)
task.wait(0.08)
input:SendMouseButton(pt, Enum.UserInputType.MouseButton1, false, 1)
task.wait(0.26)
assert(menu.Ecran.Contenu.Tactics.Visible, "Galerie inactive")
local players = {}
for _, name in { "gauche", "centre", "droite" } do
	local model = venue:WaitForChild("Équipe · " .. name, 5)
	assert(model, "Joueur absent · " .. name)
	table.insert(players, model)
end

local function looksAt(a, b)
	local head = a["Tête"]
	return head.CFrame.LookVector:Dot((b["Tête"].Position - head.Position).Unit)
end

local function handForward(a, b)
	local root = a.Root.CFrame
	local side = if root:PointToObjectSpace(b.Root.Position).X > 0 then "Main droit" else "Main gauche"
	return root:PointToObjectSpace(a[side].Position).Z < -0.41
end

local start = os.clock()
local first, listener, when
while os.clock() - start < 24 do
	game:GetService("RunService").Heartbeat:Wait()
	local now = os.clock()
	if when and now - when > 4.5 then
		first, listener, when = nil, nil, nil
	end
	for _, a in players do
		for _, b in players do
			if a == b or looksAt(a, b) < 0.70 or looksAt(b, a) < 0.70 then
				continue
			end
			if not when and handForward(a, b) then
				first, listener, when = a, b, now
			elseif first == a and listener == b and now - when > 0.6 and handForward(b, a) then
				return { first = first.Name, second = listener.Name, reply = now - when, elapsed = now - start }
			end
		end
	end
end
error("Aucun dialogue complet entre les trois joueurs")
