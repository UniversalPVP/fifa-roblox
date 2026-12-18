-- Client. Run on a settled Match page, after each change of form factor.
local gui = game.Players.LocalPlayer.PlayerGui.PleinAxe
local play = assert(gui:FindFirstChild("AvantMatch", true)).Jouer
local config = play.Parent.Configurer
local panel = gui:FindFirstChild("Navigation", true)
if not (panel and panel:FindFirstChild("PlayerCareer")) then
	for _, p in gui:GetDescendants() do
		if p.Name == "Navigation" and p:FindFirstChild("PlayerCareer") then
			panel = p
			break
		end
	end
end
assert(
	gui.Enabled and gui.Menu.Visible and panel and panel.Visible and play.Parent.Parent.Visible,
	"Accueil requis"
)
local function overlaps(a, b)
	local p, q = a.AbsolutePosition, b.AbsolutePosition
	local x, y = p + a.AbsoluteSize, q + b.AbsoluteSize
	return math.min(x.X, y.X) - math.max(p.X, q.X) > 1 and math.min(x.Y, y.Y) - math.max(p.Y, q.Y) > 1
end
local seen = { play, config }
local dock = panel.AbsoluteSize.X > panel.AbsoluteSize.Y
local result =
	{ bottom = dock, viewport = tostring(workspace.CurrentCamera.ViewportSize), selected = 0, count = 0 }
for _, id in { "Match", "Career", "PlayerCareer", "Tactics", "Academy", "Settings" } do
	local b = panel[id]
	local p = b.AbsolutePosition - gui.AbsolutePosition
	assert(b.Visible and b.Interactable and b.Libelle.TextFits, id)
	assert(
		p.X >= -1
			and p.Y >= -1
			and p.X + b.AbsoluteSize.X <= gui.AbsoluteSize.X + 1
			and p.Y + b.AbsoluteSize.Y <= gui.AbsoluteSize.Y + 1,
		id
	)
	if b.OngletActif.Visible then
		result.selected += 1
	end
	if dock then
		assert(b.AbsoluteSize.Y >= 48, id)
	end
	for _, a in seen do
		assert(not overlaps(a, b), a.Name .. " / " .. id)
	end
	table.insert(seen, b)
	result.count += 1
end
assert(result.selected == 1 and not overlaps(play, config), "Sélection ou recouvrement")
assert(play.Libelle.TextFits and config.Libelle.TextFits, "Libellé tronqué")
result.tabSize = tostring(panel.Match.AbsoluteSize)
result.actionSize = tostring(play.AbsoluteSize)
return result
