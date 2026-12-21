-- Studio Play, client, after selecting one of the ten sculptures.
local v = game.Players.LocalPlayer.PlayerGui:FindFirstChild("Sculpture", true)
local ui = v.Parent.Parent
local d = ui.Analyse
assert(ui.Visible, "Ouvrir Match rapide > Configurer > Légendes")
local untilTime = os.clock() + 13
while not v:FindFirstChildOfClass("Model") and os.clock() < untilTime do
	task.wait(0.06)
end
local models = 0
for _, child in v:GetChildren() do
	if child:IsA("Model") then
		models += 1
	end
end
assert(models == 1, "Une seule sculpture")
local m = assert(v:FindFirstChildOfClass("Model"), "Modèle absent " .. d.Nom.Text)
assert(m:GetAttribute("DisplayName") == d.Nom.Text, "Mauvais joueur")
local total, parts, active = 0, 0, 0
for i = 1, 6 do
	total += tonumber(d:FindFirstChild("Valeur" .. i, true).Text)
end
assert(math.round(total / 6) == tonumber(d.Note.Text), "Note")
local text = {}
for _, p in ui:GetDescendants() do
	if
		p:IsA("TextLabel")
		and p.Parent.Visible
		and not p.TextFits
		and p.Text ~= ""
		and p.Visible
		and p.AbsoluteSize.X > 0
	then
		table.insert(text, p.Name)
	end
	if p:IsA("GuiButton") and p.Name:match("^Fiche%d+$") and p.Repere.Visible then
		active += 1
	end
end
assert(active == 1, "Sélection")
for _, p in m:GetDescendants() do
	if p:IsA("MeshPart") then
		parts += 1
	end
	assert(not p:IsA("Motor6D") and not p:IsA("Animator") and p.Name ~= "Volume de secours", "Modèle")
	if p:IsA("BasePart") then
		assert(p.Anchored, "Ancrage")
	end
end
assert(parts > 15, "Corps incomplet")
return game.HttpService:JSONEncode({
	name = d.Nom.Text,
	year = v.Parent["Année"].Text,
	parts = parts,
	note = tonumber(d.Note.Text),
	sum = total,
	overflow = text,
})
