-- Photo archive. No record is a roster ID or a match option.
-- The six attributes are editorial estimates on 100, the edition grade is on 115.
local Palette = require(script.Parent.MenuPalette)
local Icons = require(script.Parent.MenuIcons)
local encoder = game:GetService("EncodingService")
local assets = game:GetService("AssetService")
local archive = {}
archive.__index = archive
local data = {
	{
		name = "Ronaldinho",
		country = "Brésil",
		role = "Meneur offensif",
		grade = 114,
		style = "L’art du contre-pied",
		text = "Il ralentit devant le défenseur, feinte du regard et libère la passe dans le dos du latéral.",
		traits = { 93, 94, 98, 100, 39, 81 },
	},
	{
		name = "Zinédine Zidane",
		country = "France",
		role = "Meneur de jeu",
		grade = 115,
		style = "Maître du tempo",
		text = "Son premier contrôle ouvre le jeu. Une rotation suffit pour effacer le pressing et renverser vers l’aile libre.",
		traits = { 85, 94, 100, 99, 72, 90 },
	},
	{
		name = "Pelé",
		country = "Brésil",
		role = "Second attaquant",
		grade = 115,
		style = "Les deux pieds et la tête",
		text = "Il décroche pour lancer le une-deux, puis surgit devant le but. Sa détente fait la différence sur les centres.",
		traits = { 98, 100, 95, 98, 53, 91 },
	},
	{
		name = "Diego Maradona",
		country = "Argentine",
		role = "Meneur offensif",
		grade = 115,
		style = "La conduite courte",
		text = "Ballon collé au gauche, il change d’appui au dernier instant. Quand deux adversaires sortent, il glisse la passe.",
		traits = { 96, 97, 99, 100, 46, 83 },
	},
	{
		name = "Ronaldo Nazário",
		country = "Brésil",
		role = "Avant-centre",
		grade = 115,
		style = "L’explosivité",
		text = "Sur les premiers mètres, il attaque l’intervalle à pleine vitesse. Face au gardien, il peut encore changer de pied.",
		traits = { 100, 100, 84, 99, 35, 92 },
	},
	{
		name = "Thierry Henry",
		country = "France",
		role = "Attaquant",
		grade = 112,
		style = "L’appel en diagonale",
		text = "Il part à gauche, accélère entre deux défenseurs et ouvre son pied droit pour chercher le petit filet opposé.",
		traits = { 100, 98, 88, 96, 47, 86 },
	},
	{
		name = "Johan Cruyff",
		country = "Pays-Bas",
		role = "Attaquant libre",
		grade = 114,
		style = "Le mouvement permanent",
		text = "Il quitte la pointe pour créer un surnombre. Une feinte de frappe et un crochet derrière la jambe rouvrent le couloir.",
		traits = { 94, 96, 98, 99, 59, 79 },
	},
	{
		name = "David Beckham",
		country = "Angleterre",
		role = "Milieu droit",
		grade = 109,
		style = "La passe brossée",
		text = "Depuis le côté droit, il enroule ses centres entre gardien et défense. Sur coup franc, il contourne le mur.",
		traits = { 83, 91, 100, 87, 73, 84 },
	},
	{
		name = "Paolo Maldini",
		country = "Italie",
		role = "Défenseur",
		grade = 114,
		style = "La lecture du duel",
		text = "Il ferme la ligne de passe, guide l’attaquant vers la touche et choisit le moment où le ballon quitte le pied.",
		traits = { 91, 61, 88, 84, 100, 94 },
	},
	{
		name = "Ronald Koeman",
		country = "Pays-Bas",
		role = "Défenseur central",
		grade = 110,
		style = "La relance longue",
		text = "Depuis l’axe, il trouve l’ailier par une longue diagonale. À distance, sa frappe puissante menace sur coup franc.",
		traits = { 79, 94, 96, 81, 97, 91 },
	},
}
local traits = { "Vitesse", "Frappe", "Passes", "Dribble", "Défense", "Physique" }

function archive:clear()
	self.photo.ImageContent = Content.none
	self.photo.Visible = false
	if self.image then
		self.image:Destroy()
		self.image = nil
	end
end

function archive:select(index)
	if self.current == index and self.image then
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
	self.role.Text = record.country .. "    /    " .. record.role
	self.grade.Text = tostring(record.grade)
	self.style.Text, self.text.Text = record.style, record.text
	self.count.Text = string.format("COLLECTION    %02d / %02d", index, #data)
	for i, attr in self.stats do
		attr.value.Text = tostring(record.traits[i])
		attr.fill.Size = UDim2.fromScale(record.traits[i] / 100, 1)
	end
	-- A single, lazily decoded still. No per-frame work or streamed URL.
	local ok, err = pcall(function()
		local source = require(script.Parent.ArchivePhotos["Archive" .. index])
		assert(source.title == record.name, "Erreur de correspondance du portrait")
		local pixels = encoder:DecompressBuffer(
			encoder:Base64Decode(buffer.fromstring(source.data)),
			Enum.CompressionAlgorithm.Zstd
		)
		self.image = assert(assets:CreateEditableImage({ Size = source.size }), "Image indisponible")
		self.image:WritePixelsBuffer(Vector2.zero, source.size, pixels)
		-- Keep the top of the original composition on tall press photos.
		self.photo.ImageRectSize =
			Vector2.new(source.size.X, math.min(source.size.Y, math.round(source.size.X * 1.28)))
		self.photo.ImageContent = Content.fromObject(self.image)
		self.photo.Visible = true
		self.credit.Text = source.credit
	end)
	if not ok then
		self:clear()
		self.credit.Text = "Photographie indisponible"
		warn("Archives PLEIN AXE", index, err)
	end
end

function archive.new(root, frame, label, button, back)
	local self = setmetatable({ choices = {}, stats = {}, current = 1 }, archive)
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
	self.art = frame(root, "Photographie", 0, 0, 312, 376, Palette.slate)
	local photo = Instance.new("ImageLabel")
	photo.Name = "Archive"
	photo.BackgroundTransparency = 1
	photo.ScaleType = Enum.ScaleType.Crop
	photo.Size = UDim2.fromScale(1, 1)
	photo.Parent = self.art
	self.photo = photo
	self.credit = line(root, "Auteur", "", 0, 0, 338, 24, 14, muted)
	self.source = line(root, "Provenance", "Wikimedia Commons  ·  Vue recadrée", 0, 0, 338, 24, 14, muted)
	self.detail = frame(root, "Analyse", 0, 0, 388, 462, Palette.pine, 1)
	local d = self.detail
	self.role = line(d, "Poste", "", 0, 0, 388, 28, 17, green)
	self.name = line(d, "Nom", "", 0, 26, 388, 60, 35, paper, display)
	self.name.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize, limit.Parent = 35, self.name
	self.grade = line(d, "Note", "", 0, 87, 126, 69, 60, green, display)
	line(d, "Echelle", "/ 115", 133, 103, 114, 42, 22, muted, mono)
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
	line(d, "Echelles", "Notes PLEIN AXE   /   Attributs sur 100", 0, 434, 388, 24, 14, muted)
	self.scale = Instance.new("UIScale")
	self.scale.Parent = d
	self:layout(false)
	return self
end

function archive:layout(narrow, phone)
	self.previous.Visible, self.next.Visible = phone == true, phone == true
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
	self.detail.Echelles.Visible = not phone
	self.metrics.Position = if phone then UDim2.fromOffset(430, 60) else UDim2.fromOffset(0, 300)
	self.text.TextSize = if phone then 20 else 17
	self.text.Position = UDim2.fromOffset(0, if phone then 164 else 212)
	self.text.Size = UDim2.fromOffset(382, if phone then 102 else 76)
	self.style.Position = UDim2.fromOffset(0, if phone then 126 else 174)
	self.grade.Position = UDim2.fromOffset(0, if phone then 62 else 87)
	self.grade.TextSize = if phone then 44 else 60
	self.detail.Echelle.Position = UDim2.fromOffset(133, if phone then 75 else 103)
	self.name.Position = UDim2.fromOffset(0, if phone then 16 else 26)
	self.credit.TextWrapped = true
	if phone then
		self.root.Size = UDim2.fromOffset(910, 356)
		self.back.Position = UDim2.fromOffset(730, 7)
		self.count.Position, self.count.TextSize = UDim2.fromOffset(26, 3), 16
		self.art.Position, self.art.Size = UDim2.fromOffset(25, 41), UDim2.fromOffset(209, 235)
		self.credit.Position, self.credit.Size = UDim2.fromOffset(25, 278), UDim2.fromOffset(217, 42)
		self.source.Position, self.source.TextSize = UDim2.fromOffset(25, 317), 12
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
	self.credit.Position = UDim2.fromOffset(ax, ay + ah + 8)
	self.source.Position = UDim2.fromOffset(ax, ay + ah + (if narrow then 51 else 32))
	self.credit.Size = UDim2.fromOffset(if narrow then aw else 332, if narrow then 42 else 24)
	self.source.TextSize = if narrow then 12 else 14
	self.scale.Scale = if narrow then 0.79 else 1
	self.detail.Position = UDim2.fromOffset(if narrow then 254 else 706, if narrow then 76 else 84)
end

return archive
