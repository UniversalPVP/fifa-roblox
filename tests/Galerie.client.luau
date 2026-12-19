-- Offline art review. Uses exactly the same mesh factory and team selection as the game.
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local root = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Config = require(root.Config)
local Portraits = require(root.ClubPortraits)
local Model = require(root.FootballerModel)
local Face = require(root.FootballerFace)

local json = game:GetService("HttpService")
local actors, found, drafts = {}, {}, {}
for line in require(root.Parent:WaitForChild("Directory")):gmatch("[^\n\r]+") do
	local uid, c, n, role, num, exists = unpack(line:split("|"))
	local team, slot = tonumber(c), tonumber(n)
	local club = Config.Clubs[team]
	-- The directory describes the reference photo. For playable entries
	-- the name, position and shirt must all come from the same game slot.
	local player = if slot > 0 then Config.player(team, slot) else nil
	local title = if player
		then player.name
		else (Config.LocalPortraitNames and Config.LocalPortraitNames[uid]) or "Réserve " .. uid
	if player then
		role, num = player.role, tostring(slot)
	end
	local row =
		{ uid = uid, team = team, slot = slot, title = title, number = num, role = role, exists = exists == "1" }
	row.tags = string.lower(
		table.concat({ uid, club.name, club.code, title, role, if row.exists then "modèle" else "original" }, " ")
	)
	table.insert(actors, row)
end
-- Positions without an entry in the local photo directory also have a
-- dedicated design and can be inspected like any other roster player.
for team, club in Config.Clubs do
	for slot = 1, 26 do
		local uid = Portraits.key(team * 100 + slot)
		if uid and uid:sub(1, 1) == "R" then
			local p = Config.player(team, slot)
			local role = p.role
			table.insert(actors, {
				uid = uid,
				team = team,
				slot = slot,
				title = p.name,
				number = tostring(slot),
				role = role,
				tags = string.lower(table.concat({ uid, club.name, club.code, p.name, role, "original" }, " ")),
			})
		end
	end
end
found = actors
local rgb, v = Color3.fromRGB, Vector3.new
local scene = Instance.new("Folder")
scene.Parent = workspace
scene.Name = "Collection"
local function surface(position, size, color)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.Material, p.Color = Enum.Material.SmoothPlastic, color
	p.Size, p.Position = size, position
	p.Parent = scene
	return p
end
local function lamp(position, power, color)
	local p = surface(position, v(0.1, 0.1, 0.1), color)
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Brightness, l.Color, l.Range = power, color, 11
	l.Parent = p
end
Lighting.GlobalShadows = true
Lighting.ClockTime, Lighting.Brightness = 13.8, 1.35
Lighting.Ambient, Lighting.OutdoorAmbient = rgb(120, 127, 144), rgb(137, 146, 157)
surface(v(0, 40, 6), v(100, 50, 0.2), rgb(31, 71, 78))
surface(v(0, 39.9, 0), v(75, 0.2, 48), rgb(35, 59, 61))
lamp(v(2.4, 45.1, -3.3), 0.75, rgb(255, 244, 234))
lamp(v(-2, 44.9, 1.9), 1.85, rgb(181, 228, 255))
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
camera.FieldOfView = 22

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "Galerie", false, true
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local fade = Instance.new("Frame")
fade.BackgroundColor3, fade.BorderSizePixel = rgb(4, 17, 20), 0
fade.Size = UDim2.fromScale(1, 1)
fade.Parent = gui
local grad = Instance.new("UIGradient")
grad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.29, 0.085),
	NumberSequenceKeypoint.new(0.61, 1),
	NumberSequenceKeypoint.new(1, 1),
})
grad.Parent = fade

local mint, white, muted = rgb(102, 248, 161), rgb(248, 251, 249), rgb(186, 212, 208)
local function textRow(caption, x, y, width, h, color, callback)
	local row = Instance.new(if callback then "TextButton" else "TextLabel")
	row.Position, row.Size = UDim2.fromScale(x, y), UDim2.fromScale(width, h)
	row.BackgroundColor3, row.BackgroundTransparency = rgb(16, 54, 55), if callback then 0.14 else 1
	row.BorderSizePixel = 0
	row.Text, row.TextColor3, row.TextScaled = caption, color, true
	row.Font = if h > 0.05 then Enum.Font.GothamBlack else Enum.Font.GothamMedium
	row.TextXAlignment = if callback then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	row.Parent = gui
	if callback then
		local pad = Instance.new("UIPadding")
		pad.Parent = row
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0.28, 0), UDim.new(0.28, 0)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = row
		row.Activated:Connect(callback)
	end
	return row
end

textRow("PLEIN AXE    /    ATELIER", 0.045, 0.093, 0.32, 0.034, white)
local function entry(y, h)
	local t = Instance.new("TextBox")
	t.Position, t.Size = UDim2.fromScale(0.045, y), UDim2.fromScale(0.34, h)
	t.BackgroundColor3, t.TextColor3, t.PlaceholderColor3 = rgb(19, 47, 50), white, muted
	t.Font, t.BorderSizePixel = Enum.Font.GothamMedium, 0
	local function fit()
		t.TextSize = math.clamp(math.min(camera.ViewportSize.Y * 0.022, camera.ViewportSize.X * 0.014), 12, 25)
	end
	fit()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	t.ClearTextOnFocus, t.Text = false, ""
	t.Parent = gui
	return t
end
local search = entry(0.149, 0.056)
search.Name = "Recherche"
search.PlaceholderText = "Nom du jeu, équipe ou identifiant  ·  Entrée"
local count = textRow("", 0.045, 0.23, 0.365, 0.024, mint)
local name = textRow("", 0.044, 0.267, 0.36, 0.065, white)
local club = textRow("", 0.045, 0.344, 0.36, 0.031, muted)
local status = textRow("", 0.045, 0.902, 0.38, 0.027, muted)
local rig, angle, full, index, revision, shown, field, baseOnly, bare = nil, 0, false, 1, 0, 0, 1, false, false
local fields = require(root.PortraitData.Fields)
fields = table.clone(fields)
table.insert(fields, 1, "cut")
table.insert(fields, "beard")
table.insert(fields, "stache")
table.insert(fields, "iris")
local labels = {
	"Coupe",
	"Crâne",
	"Hauteur",
	"Front",
	"Arcades",
	"Yeux",
	"Écart",
	"Ouverture",
	"Inclinaison",
	"Nez",
	"Arête",
	"Pointe",
	"Oreilles",
	"Angle",
	"Mâchoire",
	"Menton",
	"Pommettes",
	"Bouche",
	"Lèvres",
	"Arc",
	"Sourcils",
	"Orbites",
	"Pente",
	"Asymétrie",
	"Mandibule",
	"Tempes",
	"Épaules",
	"Muscles",
	"Gabarit",
	"Masse",
	"Taille",
	"Cou",
	"Hauteur coupe",
	"Raie",
	"Barbe",
	"Moustache",
	"Iris",
}
for _, item in require(root.PlayerDesign).relief do
	if not table.find(fields, item[1]) then
		table.insert(fields, item[1])
		table.insert(labels, item[2])
	end
end
local maxima = { cut = 120, beard = 4, stache = 3, iris = 6 }
local function button(label, y, i, n, fn)
	local w = 0.345 / n
	local b = textRow(label, 0.045 + (i - 1) * w, y, w - 0.005, 0.053, white, fn)
	b.Name = label
	return b
end
local export = entry(0.835, 0.048)
export.PlaceholderText = "Export de la retouche individuelle"
export.TextEditable = false
local parameter, compare, mask
local function current()
	local row = found[index]
	if not row then
		return
	end
	if not drafts[row.uid] then
		drafts[row.uid] = { patch = {}, undo = {}, redo = {} }
	end
	return drafts[row.uid], Portraits.get(row.uid)
end
local function value(d, ref, k)
	return d.patch[k] or (if k == "cut" then ref.cut else ref.morph[k])
end
local function refresh(editOnly)
	local row = found[index]
	local d, ref = current()
	if editOnly ~= true then
		revision += 1
		gui:SetAttribute("Index", revision)
	end
	compare.Text = if baseOnly then "Après" else "Avant"
	mask.Text = if bare then "Restaurer" else "Visage nu"
	parameter.Text = if d then labels[field] .. "   ·   " .. value(d, ref, fields[field]) else "—"
	count.Text = if row
		then ("%d / %d    ·    %s    ·    %s"):format(index, #found, row.uid, row.role)
		else "Aucun résultat"
	name.Text = if row then row.title else "Recherche"
	club.Text = if row
		then Config.Clubs[row.team].name .. "   /   " .. (if row.slot > 0
			then "N° " .. row.number
			else "Hors des 26")
		else "Efface le filtre pour tout afficher"
	status.Text = if not d
		then "Sans modèle de référence"
		elseif baseOnly then "Comparaison   /   Original"
		elseif next(d.patch) then "Retouche locale   ·   Exporter pour la conserver"
		elseif ref.source == "O" then "Création originale   ·   Sans référence photo"
		elseif ref.source == "S" then "Étude de silhouette   ·   Photo partielle"
		else "Glisse pour tourner   ·   Espace pour zoomer"
	export.Text = ""
end
local function change(step)
	index = (index - 1 + step) % math.max(#found, 1) + 1
	baseOnly = false
	refresh()
end
search.FocusLost:Connect(function()
	local q = search.Text:lower():match("^%s*(.-)%s*$")
	found = {}
	for _, row in actors do
		if row.tags:find(q, 1, true) then
			table.insert(found, row)
		end
	end
	index = 1
	change(0)
end)
local function modify(step)
	local d, ref = current()
	if not d then
		return
	end
	local k = fields[field]
	local n = math.clamp(math.round(value(d, ref, k) + step), 1, maxima[k] or 21)
	if step ~= 0 and value(d, ref, k) == n then
		return
	end
	table.insert(d.undo, table.clone(d.patch))
	table.clear(d.redo)
	if step == 0 then
		table.clear(d.patch)
	else
		d.patch[k] = n
	end
	baseOnly = false
	refresh()
end
local function history(undo)
	local d = current()
	if not d then
		return
	end
	local from, to = if undo then d.undo else d.redo, if undo then d.redo else d.undo
	if #from == 0 then
		return
	end
	table.insert(to, d.patch)
	d.patch = table.remove(from)
	baseOnly = false
	refresh()
end
button("Précédent", 0.399, 1, 3, function()
	change(-1)
end)
button("Suivant", 0.399, 2, 3, function()
	change(1)
end)
local zoom
local function toggle()
	full = not full
	zoom.Text = if full then "Visage" else "En pied"
end
zoom = button("En pied", 0.399, 3, 3, toggle)
for i, title in { "Face", "Profil", "Dos" } do
	button(title, 0.465, i, 4, function()
		angle = (i - 1) * math.pi / 2
	end)
end
mask = button("Visage nu", 0.465, 4, 4, function()
	bare = not bare
	refresh()
end)
for i, title in { "Coupe", "Yeux", "Nez", "Visage", "Corps" } do
	button(title, 0.554, i, 5, function()
		field = ({ 1, 6, 10, 15, 27 })[i]
		refresh(true)
	end)
end
button("‹", 0.619, 1, 5, function()
	field = (field - 2) % #fields + 1
	refresh(true)
end)
parameter = button("Réglage", 0.619, 2, 5, function()
	field = field % #fields + 1
	refresh(true)
end)
parameter.Size = UDim2.fromScale(0.133, 0.053)
parameter.TextColor3 = mint
button("−", 0.619, 4, 5, function()
	modify(-1)
end)
button("+", 0.619, 5, 5, function()
	modify(1)
end)
button("Annuler", 0.684, 1, 4, function()
	history(true)
end)
button("Rétablir", 0.684, 2, 4, function()
	history(false)
end)
compare = button("Avant", 0.684, 3, 4, function()
	baseOnly = not baseOnly
	refresh()
end)
button("Effacer", 0.684, 4, 4, function()
	modify(0)
end)
button("Réglage suivant   ›", 0.749, 1, 2, function()
	field = field % #fields + 1
	refresh(true)
end)
button("Exporter", 0.749, 2, 2, function()
	local d = current()
	if not d then
		return
	end
	export.Text = json:JSONEncode({ id = found[index].uid, values = d.patch })
	export:CaptureFocus()
	export.CursorPosition = #export.Text + 1
	export.SelectionStart = 1
	status.Text = "Copie ce code dans Enregistrer-retouche.ps1"
end).TextColor3 =
	mint
local pointer, lastX
Input.InputBegan:Connect(function(i, used)
	if used then
		return
	end
	if i.KeyCode == Enum.KeyCode.Right then
		change(1)
	elseif i.KeyCode == Enum.KeyCode.Left then
		change(-1)
	elseif i.KeyCode == Enum.KeyCode.Space then
		toggle()
	elseif i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		pointer, lastX = i, i.Position.X
	end
end)
Input.InputChanged:Connect(function(i)
	if pointer and (pointer == i or i.UserInputType == Enum.UserInputType.MouseMovement) then
		angle += (i.Position.X - lastX) * 0.009
		lastX = i.Position.X
	end
end)
Input.InputEnded:Connect(function(i)
	if pointer == i then
		pointer = nil
	end
end)
local base = CFrame.new(0, 40, 0)
local distance, low = 3.8, 0.22
Run.RenderStepped:Connect(function(dt)
	if not rig then
		return
	end
	local alpha = 1 - math.exp(-dt * 13)
	local ratio = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local height = rig.head.Position.Y - 40
	local d = if full then (height + 0.42) * 2.93 else 3.8
	distance += (d * math.max(1, 1.38 / math.max(0.1, ratio)) - distance) * alpha
	low += ((if full then (height - 0.32) * 0.5 else 0.22) - low) * alpha
	Model.stand(rig, base * CFrame.Angles(0, angle, 0), time())
	Face.step(rig.head, time(), dt)
	local target = v(0.080 * ratio * distance, 40 + height - low, 0)
	camera.CFrame = CFrame.lookAt(target - v(0, -0.17, distance), target)
	camera.Focus = CFrame.new(target)
end)
-- Finish one bake at a time. Never expose a partly loaded portrait on rapid navigation.

change(0)
while gui.Parent do
	if shown == revision then
		gui:GetAttributeChangedSignal("Index"):Wait()
	end
	local ticket = revision
	local row = found[index]
	local d, ref = current()
	if not d then
		if rig then
			rig.model:Destroy()
			rig = nil
		end
		shown = ticket
		continue
	end
	local slot = if row.slot > 0 then row.slot elseif row.role == "GB" then 1 else 10
	local actor = if slot <= 11
		then Config.newTeam("H", row.team, 1, "4-3-3")[slot]
		else Config.newBench("H", row.team, 1)[slot - 11]
	local look = table.clone(ref)
	look.morph = table.clone(ref.morph)
	-- Presence of baseMorph selects the editable contour rig. The initial
	-- view, comparison and undo must show the exact in-match portrait.
	if not baseOnly then
		for k, n in d.patch do
			local original = ref.morph[k]
			if k ~= "cut" and n ~= original then
				look.baseMorph = ref.morph
			end
			if k == "cut" then
				look.cut = n
			else
				look.morph[k] = n
			end
		end
	end
	if bare then
		look.morph.beard, look.morph.stache = 1, 1
	end
	actor.hideHair, actor.previewLook, actor.portraitId = bare, look, row.uid
	actor.name, actor.number = row.title, tonumber(row.number) or actor.number
	local nextRig = Model.new(actor)
	Model.prepareDisplay(nextRig)
	Model.stand(nextRig, CFrame.new(0, 140, 0), 0)
	nextRig.model.Parent = scene
	local deadline = time() + 5
	repeat
		task.wait()
	until ticket ~= revision or (nextRig.model:GetAttribute("SculptPending") or 0) == 0 or time() > deadline
	if ticket ~= revision then
		nextRig.model:Destroy()
	else
		if rig then
			rig.model:Destroy()
		end
		rig, shown = nextRig, ticket
		Model.stand(rig, base * CFrame.Angles(0, angle, 0), time())
		gui:SetAttribute("Ready", row.uid)
	end
end
