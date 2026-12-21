local Palette = require(script.Parent.MenuPalette)
local Icons = require(script.Parent.MenuIcons)
local museum = require(script.Parent.LegendSculptures)
local records = require(game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe").LegendYears)
local data, traits = records.data, records.traits
local archive = {}
archive.__index = archive

function archive:clear()
	self.request += 1
	self.pending = nil
	if self.model then
		self.model:Destroy()
		self.model = nil
	end
end

function archive:frame(which)
	self.view = which
	for i, item in self.angles do
		item:SetAttribute("MenuButtonSelected", i == which)
		item.Marque.Visible = i == which
	end
	if self.model then
		museum.frame(self.camera, self.model, which)
	end
end

-- Selection can change while a mesh is being prepared. Keep at most one
-- construction in flight, skipping intermediate clicks and obsolete results.
function archive:build()
	if self.busy then
		return
	end
	self.busy = true
	task.defer(function()
		while self.pending and self.root.Parent do
			local index, request = self.pending, self.request
			self.pending = nil
			local model = Instance.new("Model")
			local ok, err = pcall(museum.build, model, data[index])
			-- A first build returns before the local editable meshes have been
			-- applied. Never present the untextured temporary volumes.
			local deadline = os.clock() + 12
			while ok and request == self.request and (model:GetAttribute("SculptPending") or 0) > 0 do
				if os.clock() >= deadline then
					break
				end
				task.wait()
			end
			if ok and model:FindFirstChild("Volume de secours", true) then
				ok, err = false, "Maillages incomplets"
			end
			if ok and request == self.request then
				ok, err = pcall(museum.fit, model)
			end
			if request ~= self.request or not self.root.Parent then
				model:Destroy()
			elseif not ok then
				model:Destroy()
				self.status.Text = "Modèle indisponible"
				warn("Sculpture", data[index].name, err)
			else
				self.model = model
				self:frame(self.view)
				model.Parent = self.viewport
				self.status.Visible = false
			end
		end
		self.busy = false
	end)
end

function archive:select(index)
	if self.current == index and self.model then
		return
	end
	self:clear()
	self.current = index
	local record = data[index]
	for i, choice in self.choices do
		choice:SetAttribute("MenuButtonSelected", index == i)
		choice.Nom.TextColor3 = if index == i then Palette.signal else Palette.paper
		choice.Repere.Visible = index == i
	end
	self.name.Text = record.name
	self.year.Text = tostring(record.year)
	self.mean.Text = string.format("Moyenne   %d ÷ %d", record.total, #traits)
	self.role.Text = record.country .. "    /    " .. record.role
	self.grade.Text = tostring(record.grade)
	self.style.Text, self.text.Text = record.style, record.text
	self.count.Text = string.format("COLLECTION    %02d / %02d", index, #data)
	for i, attr in self.stats do
		attr.value.Text = tostring(record.traits[i])
		attr.fill.Size = UDim2.fromScale(record.traits[i] / 100, 1)
	end
	self.status.Text, self.status.Visible = "Préparation du modèle…", true
	self.pending = index
	self:build()
end

function archive.new(root, frame, label, button, back, play)
	local self =
		setmetatable({ choices = {}, stats = {}, current = 1, request = 0, view = 1, angles = {} }, archive)
	local function line(host, key, text, x, y, w, h, size, color, font)
		local item = label(host, key, text, x, y, w, h, size, color or Palette.paper, true)
		item.FontFace = font or Palette.label
		item.Interactable = false
		return item
	end
	local green, paper, muted = Palette.signal, Palette.paper, Palette.muted
	local display, mono = Palette.headline, Palette.readout
	self.root = root
	self.title = line(root, "Titre", "Légendes", 24, 5, 392, 54, 38, paper, display)
	self.count = line(root, "Numero", "", 386, 14, 340, 38, 16, green, mono)
	self.play = button(root, "Jouer", "Jouer avec le onze", 646, 12, 268, 40, true, function()
		play(data[self.current].slot)
	end)
	self.back = button(root, "Retour", "Retour", 936, 12, 156, 40, false, back)
	Icons.edge(self.back, "ArrowLeft", 18, muted, true)
	self.previous = button(root, "Precedent", "‹  Précédent", 260, 278, 172, 58, false, function()
		self:select((self.current - 2) % #data + 1)
	end)
	self.next = button(root, "Suivant", "Suivant  ›", 448, 278, 172, 58, false, function()
		self:select(self.current % #data + 1)
	end)
	self.previous.TextSize, self.next.TextSize = 21, 21
	self.rule = frame(root, "Filet", 24, 66, 1068, 1, Palette.rule, 0.5)
	for i, record in data do
		local item = button(root, "Fiche" .. i, "", 0, 0, 316, 42, false, function()
			self:select(i)
		end)
		local strip = frame(item, "Repere", 0, 6, 3, 30, green)
		strip.Interactable = false
		line(item, "Index", string.format("%02d", i), 14, 0, 36, 42, 14, muted, mono)
		line(item, "Nom", record.name, 52, 0, 204, 42, 18)
		local note = line(item, "Note", tostring(record.grade), 0, 0, 42, 42, 16, muted, mono)
		note.Position = UDim2.new(1, -50, 0, 0)
		self.choices[i] = item
	end
	self.art = frame(root, "Atelier", 0, 0, 312, 376, Palette.slate)
	local gradient = Instance.new("UIGradient")
	self.art.BackgroundColor3 = Color3.new(1, 1, 1)
	gradient.Rotation = 78
	gradient.Color = ColorSequence.new(Color3.fromRGB(68, 96, 93), Color3.fromRGB(13, 30, 30))
	gradient.Parent = self.art
	local viewport = Instance.new("ViewportFrame")
	viewport.Name, viewport.BackgroundTransparency = "Sculpture", 1
	viewport.Interactable = false
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(143, 149, 157)
	viewport.LightColor = Color3.fromRGB(244, 224, 207)
	viewport.LightDirection = Vector3.new(-0.49, -0.75, 0.87).Unit
	local camera = Instance.new("Camera")
	camera.FieldOfView, camera.Parent = 23, viewport
	viewport.CurrentCamera, viewport.Parent = camera, self.art
	self.viewport, self.camera = viewport, camera
	self.status = line(self.art, "État", "", 0, 0, 10, 10, 15, paper)
	self.status.Size = UDim2.fromScale(1, 1)
	self.status.TextXAlignment = Enum.TextXAlignment.Center
	self.year = line(self.art, "Année", "", 10, 7, 85, 24, 17, paper, mono)
	for i, text in { "Face", "3/4", "Profil", "En pied" } do
		local b = button(root, "Vue" .. i, text, 0, 0, 68, 40, false, function()
			self:frame(i)
		end)
		local mark = frame(b, "Marque", 0, 0, 20, 2, Palette.signal)
		mark.AnchorPoint = Vector2.new(0.5, 1)
		mark.Position = UDim2.new(0.5, 0, 1, -3)
		mark.Interactable = false
		self.angles[i] = b
	end
	self:frame(1)
	root.Destroying:Once(function()
		self:clear()
	end)
	self.detail = frame(root, "Analyse", 0, 0, 388, 462, Palette.pine, 1)
	local d = self.detail
	self.role = line(d, "Poste", "", 0, 0, 388, 28, 17, green)
	self.name = line(d, "Nom", "", 0, 26, 388, 60, 35, paper, display)
	self.name.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize, limit.Parent = 35, self.name
	self.grade = line(d, "Note", "", 0, 87, 126, 69, 60, green, display)
	line(d, "Echelle", "/ 100", 133, 103, 114, 42, 22, muted, mono)
	self.style = line(d, "Signature", "", 0, 174, 388, 30, 21, paper, display)
	self.text = line(d, "Description", "", 0, 212, 382, 76, 17, muted)
	self.text.Font = Enum.Font.BuilderSans
	self.text.TextWrapped, self.text.TextYAlignment = true, Enum.TextYAlignment.Top
	self.metrics = frame(d, "Capacites", 0, 300, 385, 158, Palette.pine, 1)
	for i, key in traits do
		local row = frame(self.metrics, "Ligne" .. i, 0, 0, 179, 32, Palette.pine, 1)
		local caption = line(row, "Trait" .. i, key, 0, 0, 116, 22, 16, paper)
		local value = line(row, "Valeur" .. i, "", 123, 0, 56, 22, 17, green, mono)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local rail = frame(row, "Jauge" .. i, 0, 26, 179, 3, Palette.slate)
		local fill = frame(rail, "Niveau", 0, 0, 1, 3, green)
		self.stats[i] = { value = value, fill = fill, row = row, caption = caption }
	end
	self.mean = line(d, "Moyenne", "", 210, 108, 182, 30, 16, muted)
	self.scale = Instance.new("UIScale")
	self.scale.Parent = d
	self:layout(false)
	return self
end

function archive:layout(narrow, phone)
	self.previous.Visible, self.next.Visible = phone == true, phone == true
	self.play.Position = if phone
		then UDim2.fromOffset(414, 278)
		elseif narrow then UDim2.fromOffset(181, 12)
		else UDim2.fromOffset(646, 12)
	self.play.Size = if phone
		then UDim2.fromOffset(218, 58)
		elseif narrow then UDim2.fromOffset(218, 40)
		else UDim2.fromOffset(268, 40)
	self.play.TextSize = if phone then 19 else 17
	if phone then
		self.previous.Text, self.next.Text = "‹", "›"
		self.previous.TextSize, self.next.TextSize = 32, 32
		self.previous.Size, self.next.Size = UDim2.fromOffset(68, 58), UDim2.fromOffset(68, 58)
		self.next.Position = UDim2.fromOffset(337, 278)
	end
	self.count.Visible = not narrow or phone == true
	self.title.Size = UDim2.fromOffset(if narrow then 155 else 344, 54)
	self.rule.Visible, self.title.Visible = not phone, not phone
	for _, item in self.choices do
		item.Visible = not phone
	end
	for i, row in self.stats do
		row.row.Position = if phone
			then UDim2.fromOffset(0, (i - 1) * 42)
			else UDim2.fromOffset((i - 1) % 2 * 200, math.floor((i - 1) / 2) * 44)
		row.caption.TextSize = if phone then 20 else 16
		row.value.TextSize = if phone then 20 else 17
	end
	self.back.Size = UDim2.fromOffset(156, if phone then 52 else 40)
	self.back.TextSize = if phone then 20 else 15
	self.mean.Position = UDim2.fromOffset(if phone then 198 else 208, if phone then 75 else 108)
	self.metrics.Position = if phone then UDim2.fromOffset(430, 60) else UDim2.fromOffset(0, 300)
	self.text.TextSize = if phone then 20 else 17
	self.text.Position = UDim2.fromOffset(0, if phone then 164 else 212)
	self.text.Size = UDim2.fromOffset(382, if phone then 102 else 76)
	self.style.Position = UDim2.fromOffset(0, if phone then 126 else 174)
	self.grade.Position = UDim2.fromOffset(0, if phone then 62 else 87)
	self.grade.TextSize = if phone then 44 else 60
	self.detail.Echelle.Position = UDim2.fromOffset(133, if phone then 75 else 103)
	self.name.Position = UDim2.fromOffset(0, if phone then 16 else 26)
	local function align(x, y, w, compact)
		local columns, gap = if compact then 2 else 4, 4
		local width = (w + gap) / columns
		for i, b in self.angles do
			b.Size = UDim2.fromOffset(width - gap, if compact then 38 else 45)
			b.Position = UDim2.fromOffset(x + (i - 1) % columns * width, y + math.floor((i - 1) / columns) * 41)
			b.TextSize = if compact then 16 else 14
		end
	end
	if phone then
		self.root.Size = UDim2.fromOffset(910, 356)
		self.back.Position = UDim2.fromOffset(730, 7)
		self.count.Position, self.count.TextSize = UDim2.fromOffset(26, 3), 16
		self.art.Position, self.art.Size = UDim2.fromOffset(25, 41), UDim2.fromOffset(209, 235)
		align(25, 277, 209, true)
		self.detail.Position, self.scale.Scale = UDim2.fromOffset(260, 10), 1
		return
	end
	local w = if narrow then 580 else 1116
	self.root.Size = UDim2.fromOffset(w, if narrow then 740 else 580)
	self.title.TextSize = if narrow then 27 else 38
	self.back.Position = UDim2.fromOffset(w - 172, 12)
	self.count.Position = UDim2.fromOffset(if narrow then 204 else 386, 14)
	self.count.TextSize = if narrow then 13 else 16
	self.rule.Size = UDim2.fromOffset(w - 48, 1)
	for i, choice in self.choices do
		local j = i - 1
		choice.Position = if narrow
			then UDim2.fromOffset(24 + 270 * (j % 2), 466 + 50 * math.floor(j / 2))
			else UDim2.fromOffset(24, 86 + j * 47)
		choice.Size = UDim2.fromOffset(if narrow then 262 else 316, 42)
		choice.Nom.TextSize = if narrow then 16 else 18
		choice.Nom.Position = UDim2.fromOffset(if narrow then 44 else 52, 0)
	end
	local ax, ay = if narrow then 24 else 370, if narrow then 80 else 90
	local aw, ah = if narrow then 214 else 304, if narrow then 275 else 390
	self.art.Position, self.art.Size = UDim2.fromOffset(ax, ay), UDim2.fromOffset(aw, ah)
	align(ax, ay + ah + 7, aw, narrow)
	self.scale.Scale = if narrow then 0.79 else 1
	self.detail.Position = UDim2.fromOffset(if narrow then 254 else 706, if narrow then 76 else 84)
end

return archive
