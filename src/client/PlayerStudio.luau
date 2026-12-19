local Shared = game.ReplicatedStorage.PleinAxe
local Config = require(Shared.Config)
local D = require(Shared.PlayerDesign)
local Equipment = require(Shared.PlayerEquipment)
local groups = table.clone(D.groups)
table.insert(groups, { "Équipement", Equipment.fields })
table.insert(groups, {
	"Coupes",
	{
		D.volume,
		groups[6][2][1],
		groups[6][2][2],
	},
})
local filters = {
	{ "Toutes", 1, 120 },
	{ "Courtes", 17, 32, 1, 5, 13 },
	{ "Ondulées", 33, 40, 14 },
	{ "Franges", 41, 48, 12 },
	{ "Raies", 49, 55, 2, 15 },
	{ "Boucles", 57, 64, 4, 10 },
	{ "Crépues", 65, 72 },
	{ "Afros", 73, 80, 11 },
	{ "Vanilles", 81, 88 },
	{ "Nattes", 89, 96, 7 },
	{ "Locks", 97, 104, 9, 16 },
	{ "Attachées", 105, 120, 8 },
	{ "Longues", 113, 120, 9, 56 },
}
local Face = require(Shared.FootballerFace)
local headOrigin = (CFrame.new(0, 0.64, 0) * require(Shared.AthletePose).HeadOffset):Inverse()
local tailoring = #groups + 1
table.insert(groups, { "Tenue", Equipment.tailoring })
table.insert(groups, { "Anatomie", D.anatomy })
local function kitPage(i)
	return i == 9 or i == tailoring
end
local I = require(Shared.PlayerIdentity)
local Model = require(Shared.FootballerModel)
local P = require(script.Parent.MenuPalette)
local Grid = require(script.Parent.MenuGrid)
local Look = require(script.Parent.PlayerStudioStyle)
local Style = require(script.Parent.CareerStyle)
local Icons = require(script.Parent.MenuIcons)
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local Gui = game:GetService("GuiService")

local Studio = {}
Studio.__index = Studio
local external = { hair = I.Hairs, skin = I.Skins, hairStyle = I.Hairstyles, bodyBuild = I.Builds }
local outfits = { "Domicile", "Extérieur", "Entraînement", "Alternative", "Gardien" }
local gestures = {
	{ "Au repos", "Rest" },
	{ "Étirement", "Stretch" },
	{ "Maillot", "Shirt" },
	{ "Regard", "Look" },
	{
		"Appuis",
		"Settle",
	},
}
local iris = { 0x2e1f14, 0x663d1e, 0x8b652b, 0x47774f, 0x3c709f, 0x7e959a }
local templates = {
	{ "Finisseur", 2, 4, 2, 1, 1, 15, 14, 15, 14, 12, 3, 3, 3 },
	{ "Ailier", 6, 5, 1, 4, 2, 6, 7, 9, 8, 7, 2, 1, 2 },
	{ "Sentinelle", 5, 3, 3, 6, 3, 18, 16, 17, 18, 15, 4, 2, 4 },
	{ "Meneur", 1, 2, 4, 2, 1, 10, 9, 10, 8, 10, 1, 1, 5 },
}
local sculpts = {
	{ 6, 14, 17, 15, 13, 16, 8, 14, 10, 9, 14, 13, 15, 12, 14, 17, 14, 12, 10, 15 },
	{ 12, 7, 5, 9, 8, 8, 14, 9, 13, 15, 8, 10, 9, 10, 7, 6, 15, 16, 14, 12 },
	{ 17, 16, 18, 12, 7, 15, 9, 17, 10, 11, 16, 9, 11, 16, 13, 18, 10, 6, 11, 6 },
	{ 9, 11, 8, 17, 14, 12, 11, 6, 11, 13, 6, 16, 13, 7, 16, 10, 8, 13, 8, 16 },
}
local function currentFields(self)
	return if self.detail then D.detail[self.group] else groups[self.group][2]
end
local function readable(d, field, n)
	local key = field[1]
	if key == "height" then
		return D.cm(d) .. " cm"
	end
	if key == "mass" then
		return D.kg(d) .. " kg"
	end
	if field.tint then
		if n == 1 then
			return if key == "hairStreak" then "Sans mèches" else "Naturelles"
		end
		return if n == 9 then "Platine" else I.Hairs[n - 1][1]
	end
	local options = field[3] or external[key]
	if options then
		local item = options[n]
		return if type(item) == "table" then item[1] else item
	end
	return tostring((n - 1) * 5)
end

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

function Studio:filterCuts(index)
	self.cutFilter = index
	local range = filters[index]
	self.cuts = {}
	for i = range[2], range[3] do
		table.insert(self.cuts, i)
	end
	for i = 4, #range do
		table.insert(self.cuts, range[i])
	end
end

function Studio:thumbnails()
	local visible = self.open and self.group == 10 and not self.detail
	self.filter.Visible = visible
	if visible then
		local selected = self.ui.draft.hairStyle
		if not table.find(self.cuts, selected) then
			self:filterCuts(1)
		end
		self.filter.Text = filters[self.cutFilter][1] .. "  ›"
	end
	for i, item in self.samples do
		item.button.Visible = visible
		if not visible then
			if item.model then
				item.model:Destroy()
				item.model = nil
				item.key = nil
			end
			continue
		end
		local identity = self.ui.draft
		local cut = self.cuts[(table.find(self.cuts, identity.hairStyle) - 1 + i - 3) % #self.cuts + 1]
		local key = table.concat({ cut, identity.skin, identity.hair, identity.design or "" }, "/")
		item.cut = cut
		item.button:SetAttribute("MenuButtonSelected", cut == identity.hairStyle)
		if key == item.key then
			continue
		end
		if item.model then
			item.model:Destroy()
		end
		item.key = key
		local m = Instance.new("Model")
		m.Parent = item.display
		item.model = m
		local actor = I.actor(identity)
		actor.hairStyle = cut
		actor.morph = table.clone(self.values)
		Face.make(m, { CFrame = headOrigin }, actor, false)
	end
end

function Studio:refresh()
	local d = self.values
	local page = currentFields(self)
	local width = self.width
	self.actions[4].Text = if self.comparing then "Après" else "Avant"
	self.actions[5].Text = if self.bare then "Coiffure" else "Visage nu"
	self.actions[1].TextColor3 = if #self.undo > 0 then P.paper else P.muted
	self.actions[2].TextColor3 = if #self.redo > 0 then P.text or P.signal else P.muted
	for i, tab in self.tabs do
		tab:SetAttribute("MenuButtonSelected", i == self.group)
		tab.BackgroundTransparency = if i == self.group then 0 else 1
		tab.BackgroundColor3 = P.turf
		tab.TextColor3 = if i == self.group then P.signal else P.muted
	end
	for i, row in self.rows do
		local field = page[i]
		for _, widget in { row.label, row.value, row.minus, row.plus, row.track, row.line } do
			widget.Visible = field ~= nil
		end
		if not field then
			row.swatch.Visible = false
			continue
		end
		local key = field[1]
		local n = if field.external
			then self.ui.draft[key]
			elseif kitPage(self.group) then self.gear[key]
			else d[key]
		local t = (n - 1) / (field.max - 1)
		if self.group == 10 and key == "hairStyle" and table.find(self.cuts, n) then
			t = (table.find(self.cuts, n) - 1) / math.max(1, #self.cuts - 1)
		end
		row.label.Text = field[2]
		row.value.Text = readable(d, field, n)
		row.value.TextSize = if #row.value.Text > 15 then 13 else 15
		row.fill.Size = UDim2.fromScale(t, 1)
		row.dot.Position = UDim2.fromScale(t, 0.5)
		local swatch = if field.tint
			then I.hairTint(n)
			elseif key == "iris" then Color3.fromHex(string.format("%06x", iris[n]))
			elseif key == "hair" or key == "skin" then external[key][n][2]
			else nil
		row.swatch.Visible = swatch ~= nil
		if swatch then
			row.swatch.BackgroundColor3 = swatch
		end
	end
	self:thumbnails()
	local a, b = D.trade(d, self.ui.draft.bodyBuild)
	local function signed(n)
		return if n == 0 then "0" else string.format("%+.1f", n * 100)
	end
	local extra = D.detail[self.group] ~= nil
	self.details.Visible = extra
	self.details.Text = if self.detail
		then "Réglages de base"
		elseif self.group == 6 then "Teintes et texture  ›"
		elseif self.group == 10 then "Coupe et dégradé  ›"
		else "Détails du visage  ›"
	self.details:SetAttribute("MenuButtonSelected", self.detail)
	self.info.Size = UDim2.fromOffset(width - 48, 20)
	self.info.Text = if self.group == 6
		then (if self.detail
			then "Les teintes naturelles suivent la couleur de base."
			else "Ouvre « Teintes et texture » pour colorer les mèches.")
		elseif self.group == 10 then (if self.detail
			then "Passe de profil pour ajuster les côtés et le dégradé."
			else "Filtre à gauche   ·   Choisis une coupe ou fais défiler le curseur.")
		elseif extra then (if self.detail
			then "Tourne le joueur pour vérifier le relief."
			else "Glisse sur le joueur pour le tourner.")
		elseif kitPage(self.group) then "Ces choix suivent ton joueur. Les couleurs dépendent du club."
		elseif self.group == 12 then "Ces proportions changent la silhouette sans modifier les statistiques."
		elseif self.group >= 7 then string.format(
			"Force %s    Agilité %s    Vitesse %s    Accél. %s",
			signed(a),
			signed(-a),
			signed(b),
			signed(-b)
		)
		else "Glisse pour tourner ou incliner le joueur. Les flèches pivotent de 45°."
	self.kit.Text = outfits[self.outfit]
	self.action.Text = gestures[self.gesture][1]
	self.preset.Text = self.template and templates[self.template][1] .. "  ›" or "Modèles  ›"
	self.zoom.Text = if self.view.zoom >= 0.86
		then "Visage"
		elseif self.view.zoom < 0.12 then "En pied"
		else "Buste"
	self.info.TextSize = if width < 600 then 13 else 14
end

function Studio:snapshot()
	return { draft = table.clone(self.ui.draft), values = table.clone(self.values), gear = table.clone(self.gear) }
end
function Studio:restore(undo)
	local from = if undo then self.undo else self.redo
	if #from == 0 then
		return
	end
	self:releasePointer()
	local state = table.remove(from)
	table.insert(if undo then self.redo else self.undo, self:snapshot())
	self.ui.draft, self.values, self.gear = state.draft, state.values, state.gear
	self.template = nil
	self:request(true, true)
end
function Studio:zone()
	for _, f in currentFields(self) do
		local k = f[1]
		if f.external then
			self.ui.draft[k] = self.initial.draft[k]
		elseif kitPage(self.group) then
			self.gear[k] = self.initial.gear[k]
		else
			self.values[k] = self.initial.values[k]
		end
	end
	self:request(true)
end
function Studio:request(force, restoring)
	if not self.open then
		return
	end
	if not restoring and not (self.drag and self.drag.recorded) then
		table.insert(self.undo, self.previous)
		if #self.undo > 50 then
			table.remove(self.undo, 1)
		end
		table.clear(self.redo)
		if self.drag then
			self.drag.recorded = true
		end
	end
	self.comparing = false
	self.changed = true
	self.ui.draft.equipment = Equipment.encode(self.gear)
	self.ui.draft.design = D.encode(self.values)
	self.previous = self:snapshot()
	self:refresh()
	if self.nextFrame and not force then
		return
	end
	if self.nextFrame then
		task.cancel(self.nextFrame)
		self.nextFrame = nil
	end
	local delayTime = math.max(0, 0.045 - (os.clock() - (self.rendered or 0)))
	local function draw()
		self.nextFrame = nil
		if self.open and self.ui.active then
			self.rendered = os.clock()
			self.ui:renderPreview()
		end
	end
	if force or delayTime <= 0 then
		draw()
	else
		self.nextFrame = task.delay(delayTime, draw)
	end
end

function Studio:change(i, step, point)
	if not self.open or not self.ui:canAct() then
		return
	end
	local f = currentFields(self)[i]
	local dest = if f.external then self.ui.draft elseif kitPage(self.group) then self.gear else self.values
	local old = dest[f[1]]
	local value = if point
		then math.round(point * (f.max - 1)) + 1
		elseif f[3] or f.external or f.tint then (old - 1 + step) % f.max + 1
		else math.clamp(old + step, 1, f.max)
	if self.group == 10 and f[1] == "hairStyle" then
		local p = table.find(self.cuts, old) or 1
		value = if point
			then self.cuts[1 + math.round(point * (#self.cuts - 1))]
			else self.cuts[(p - 1 + step) % #self.cuts + 1]
	end
	if value == old then
		return
	end
	self.template = nil
	dest[f[1]] = value
	self:request()
end

function Studio:section(i, detail)
	self:releasePointer()
	self.panel.CanvasPosition = Vector2.zero
	self.detail = detail == true and D.detail[i] ~= nil
	self.group = i
	self.view.zoom = if (i >= 7 and i <= 9) or i >= tailoring then 0 else 0.97
	self:refresh()
	if self.fade then
		self.fade:Cancel()
	end
	if not Gui.ReducedMotionEnabled then
		self.list.Position = UDim2.fromOffset(0, self.listY + 8)
		self.fade = Tween:Create(
			self.list,
			TweenInfo.new(0.145, Enum.EasingStyle.Quad),
			{ Position = UDim2.fromOffset(0, self.listY) }
		)
		self.fade:Play()
	end
end

function Studio:applyTemplate()
	self.template = (self.template or 0) % #templates + 1
	local t = templates[self.template]
	local a = self.ui.draft
	a.skin, a.hair, a.hairStyle, a.bodyBuild = t[3], t[4], t[5], t[6]
	local d = D.defaults(t[2] - 1)
	d.height, d.mass, d.muscle, d.shoulder, d.jaw = t[7], t[8], t[9], t[10], t[11]
	d.beard, d.stache, d.iris = t[12], t[13], t[14]
	for i, field in D.relief do
		d[field[1]] = sculpts[self.template][i]
	end
	self.values = d
	self:request(true)
end
function Studio:random()
	self.template = nil
	self.values = D.roll(self.rng)
	for k, o in external do
		self.ui.draft[k] = self.rng:NextInteger(1, #o)
	end
	self:request(true)
end
function Studio:reset()
	self.template = nil
	local default = I.defaults()
	for k in external do
		self.ui.draft[k] = default[k]
	end
	self.gear = Equipment.decode("11111")
	self.values = D.defaults()
	self:request(true)
end

function Studio:start()
	if self.open or not self.ui:canAct() then
		return
	end
	local ui = self.ui
	self.backup = table.clone(ui.draft)
	self.gear = Equipment.decode(ui.draft.equipment) or Equipment.decode("11111")
	self.values = D.decode(ui.draft.design) or Model.startingDesign(ui.draft)
	self.undo, self.redo, self.comparing, self.bare = {}, {}, false, false
	self.initial = self:snapshot()
	self.previous = self.initial
	self.changed = false
	self.gesture, self.outfit, self.template = 1, 1, nil
	self.view = { angle = 0, rotation = 0, zoom = 0, distance = 0, elevation = 0, pitch = 0, motion = "Rest" }
	self.open = true
	self:section(1)
	ui.draft.design = D.encode(self.values)
	ui.previewKey = nil
	self.panel.CanvasPosition = Vector2.zero
	ui:render(true, self.tabs[1])
end

function Studio:releasePointer()
	if self.open and self.nextFrame and self.drag and self.drag.row then
		self:request(true)
	end
	self.drag = nil
	self.panel.ScrollingEnabled = self.panel.Size.Y.Offset < 488
end

function Studio:stop(commit)
	if not self.open then
		return
	end
	local ui = self.ui
	self.open = false
	self:thumbnails()
	self:releasePointer()
	if self.nextFrame then
		task.cancel(self.nextFrame)
		self.nextFrame = nil
	end
	if not commit or not self.changed then
		ui.draft = self.backup
	else
		ui.notice = if ui.career
			then "Apparence modifiée. Sauvegarde le joueur pour la conserver."
			else "Apparence appliquée. Crée ta carrière pour la conserver."
	end
	self.backup = nil
	ui.previewKey = nil
	ui:render(true, ui.studioButton)
end

function Studio:decorate(actor)
	actor.fitting = self.view
	if self.bare then
		local d = D.decode(actor.design) or Model.startingDesign(actor)
		d.beard, d.stache = 1, 1
		actor.hideHair = true
		actor.design = D.encode(d)
	end
	actor.kit = if self.outfit == 4 then 3 elseif self.outfit == 2 then 2 else 1
	actor.keeper = self.outfit == 5
	actor.color, actor.accent = Config.kitColors(self.ui.clubs[actor.clubIndex], actor.kit, actor.keeper)
	if self.outfit == 3 then
		actor.color, actor.accent = Color3.fromRGB(14, 69, 60), Color3.fromRGB(183, 246, 111)
	end
end

function Studio:layout(compact, column, y, height)
	self.width, self.compact = column, compact
	local place = self.place
	place(self.panel, 0, y, column, height)
	place(self.backdrop, 0, y, column, height)
	local phone = UIS.TouchEnabled and (compact or height < 488)
	local cols, pitch = if phone then 4 else 6, if phone then 51 else 40
	self.listY = 16 + math.ceil(#self.tabs / cols) * pitch
	local extra = self.listY - 96
	local footer = extra + (if phone then 68 else 0)
	local canvas = 488 + footer
	self.panel.CanvasSize = UDim2.fromOffset(column, canvas)
	self.panel.ScrollingEnabled = height < canvas
	self.panel.ScrollBarThickness = if height < canvas then 4 else 0
	local inner = column - 48
	self.tabRule.Position = UDim2.fromOffset(24, self.listY - 6)
	for i, tab in self.tabs do
		local slot = (inner + 6) / cols
		place(tab, 24 + (i - 1) % cols * slot, 12 + ((i - 1) // cols) * pitch, slot - 6, pitch - 6)
		tab.TextSize = if phone then 17 elseif slot < 90 or (slot < 125 and i == 9) then 12 else 15
	end
	if self.fade then
		self.fade:Cancel()
	end
	place(self.list, 0, self.listY, column, 253)
	for i, r in self.rows do
		local top = (i - 1) * 48
		place(r.label, 24, top, 168, 42)
		place(r.minus, 184, top + 3, 34, 36)
		place(r.track, 226, top + 1, inner - 376, 40)
		place(r.plus, column - 190, top + 3, 34, 36)
		place(r.swatch, column - 147, top + 13, 16, 16)
		place(r.value, column - 152, top, 128, 42)
		place(r.line, 24, top + 46, inner, 1)
	end
	place(self.filter, 24, extra + 252, 118, 65)
	local w = (inner - 124) / 5
	for i, item in self.samples do
		place(item.button, 148 + (i - 1) * w, extra + 245, w - 5, 81)
	end
	place(self.info, 24, extra + 334, inner, 20)
	-- The detail switch stays next to the heading when the five sliders scroll.
	place(self.details, column - 204, 7, 180, 42)
	self.details.TextSize = if compact then 16 else 15
	self.ui.heading.TextSize = if compact then 32 else Grid.titleSize
	local count = if phone then 4 else #self.actions
	local step = (inner + 6) / count
	for i, b in self.actions do
		place(
			b,
			24 + (i - 1) % count * step,
			extra + 358 + ((i - 1) // count) * 50,
			step - 6,
			if phone then 44 else 31
		)
		b.TextSize = if phone then 17 elseif step < 72 then 11 else 13
	end
	local small = (inner - 16) / 3
	for i, b in { self.preset, self.dice, self.default } do
		place(b, 24 + (i - 1) * (small + 8), footer + 395, small, 34)
	end
	place(self.cancel, 24, footer + 435, inner * 0.34, 42)
	place(self.done, 32 + inner * 0.34, footer + 435, inner * 0.66 - 8, 42)
	Look.layout(self, compact, self.ui.previewPanel.Size.X.Offset)
	self:placePreview(self.open)
	if self.open then
		self:refresh()
	end
end

-- Keep the short mobile aperture near the optical axis. The off-axis edge of a
-- wide lens would otherwise stretch a full-height athlete beyond the mask.
function Studio:placePreview(visible)
	if self.compact then
		local stage = self.ui.previewStage
		stage.Position = UDim2.fromOffset(if visible then self.width - 210 else 24, 0)
		stage.Size = UDim2.fromOffset(if visible then 204 else 172, 160)
	end
end

function Studio:toggle(visible)
	self:placePreview(visible)
	self.details.Visible = visible and D.detail[self.group] ~= nil
	self.panel.Visible, self.tools.Visible = visible, visible
	self.backdrop.Visible = visible
	self.ui.previewPanel.FiletSuperieur.Visible = not visible
	self.ui.previewPanel.Repere.Visible = not visible
	self.ui.previewInfo.Visible = not visible
	self.ui.previewStage.Active = visible
end

function Studio.new(ui, parent, widgets)
	local button, frame, label, place = widgets.button, widgets.frame, widgets.label, widgets.place
	local backdrop = frame(parent, "FondAtelier", P.pine, 0.065)
	local panel = widgets.page(parent, "Atelier")
	local self = setmetatable(
		{ panel = panel, backdrop = backdrop, ui = ui, place = place, rows = {}, tabs = {}, rng = Random.new() },
		Studio
	)
	self.list = frame(panel, "Reglages", P.pine, 1)
	self.tools = frame(ui.previewPanel, "Cadrage", P.pine, 1)
	self.bar = frame(self.tools, "Optique", P.pine, 0.08)
	for i, group in groups do
		self.tabs[i] = button(panel, "Categorie" .. i, group[1], function()
			self:section(i)
		end, false, "row")
	end
	local function move(point)
		local drag = self.drag
		if not drag then
			return
		end
		if drag.row then
			local bar = self.rows[drag.row].lineBar
			self:change(
				drag.row,
				0,
				math.clamp((point.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
			)
		else
			local delta = point - drag.start
			self.view.angle = drag.yaw + delta.X / math.max(1, ui.previewStage.AbsoluteSize.X) * math.pi * 1.6
			self.view.elevation =
				math.clamp(drag.pitch + delta.Y / math.max(1, ui.previewStage.AbsoluteSize.Y) * 0.55, -0.25, 0.25)
		end
	end
	local function capture(gui, i)
		gui.InputBegan:Connect(function(input)
			if not self.open or not isPointer(input) or self.drag then
				return
			end
			self.drag = {
				row = i,
				input = input,
				start = input.Position,
				yaw = self.view.angle,
				pitch = self.view.elevation,
			}
			if i and input.UserInputType == Enum.UserInputType.Touch then
				self.panel.ScrollingEnabled = false
			end
			move(input.Position)
		end)
	end
	for i = 1, 5 do
		local row = {}
		self.rows[i] = row
		local list = self.list
		row.label = label(list, "Nom" .. i, "", 15, P.paper, true)
		row.value = label(list, "Valeur" .. i, "", 14, P.signal, true)
		row.value.TextXAlignment = Enum.TextXAlignment.Right
		row.minus = button(list, "Moins" .. i, "", function()
			self:change(i, -1)
		end)
		row.plus = button(list, "Plus" .. i, "", function()
			self:change(i, 1)
		end)
		Icons.center(row.minus, "ChevronLeft", 17, P.paper)
		Icons.center(row.plus, "ChevronRight", 17, P.paper)
		row.track = frame(list, "Curseur" .. i, P.pine, 1)
		row.track.Active = true
		row.lineBar = frame(row.track, "Rail", P.rule, 0.22)
		row.lineBar.Position = UDim2.new(0, 7, 0.5, -2)
		row.lineBar.Size = UDim2.new(1, -14, 0, 4)
		row.fill = frame(row.lineBar, "Jauge", P.signal, 0)
		row.dot = frame(row.lineBar, "Poignee", P.paper, 0)
		row.dot.Size = UDim2.fromOffset(13, 16)
		row.dot.AnchorPoint = Vector2.new(0.5, 0.5)
		Style.round(row.dot, 4)
		row.swatch = frame(list, "Teinte" .. i, P.paper, 0)
		Style.round(row.swatch, 8)
		row.line = frame(list, "Filet" .. i, P.rule, 0.79)
		capture(row.track, i)
	end
	self.samples = {}
	self:filterCuts(1)
	self.filter = button(panel, "FiltreCoupe", "Toutes", function()
		self:filterCuts(self.cutFilter % #filters + 1)
		self.ui.draft.hairStyle = self.cuts[1]
		self:request(true)
	end, false, "row")
	for i = 1, 5 do
		local item = {}
		item.button = button(panel, "Exemple" .. i, "", function()
			if item.cut and self.ui.draft.hairStyle ~= item.cut then
				self.ui.draft.hairStyle = item.cut
				self:request(true)
			end
		end, false, "row")
		local display = Instance.new("ViewportFrame")
		item.display = display
		display.Size = UDim2.fromScale(1, 1)
		display.BackgroundTransparency = 1
		display.LightDirection = Vector3.new(0.45, -0.75, 0.65)
		display.Ambient = Color3.fromRGB(182, 182, 193)
		display.Parent = item.button
		local cam = Instance.new("Camera")
		cam.FieldOfView = 22
		cam.CFrame = CFrame.lookAt(Vector3.new(-0.6, 0.18, -2.16), Vector3.new(0, 0.05, 0))
		cam.Parent = display
		display.CurrentCamera = cam
		self.samples[i] = item
	end
	self.info = label(panel, "Conseil", "", 14, P.muted, false)
	self.details = button(parent, "Relief", "Détails du visage  ›", function()
		self:section(self.group, not self.detail)
	end, false, "row")
	self.details.Visible = false
	self.actions = {}
	local function control(title, fn)
		table.insert(self.actions, button(panel, "Outil" .. (#self.actions + 1), title, fn, false, "row"))
	end
	control("Défaire", function()
		self:restore(true)
	end)
	control("Refaire", function()
		self:restore(false)
	end)
	control("Zone ↺", function()
		self:zone()
	end)
	control("Avant", function()
		self.comparing = not self.comparing
		self:refresh()
		self.ui:renderPreview()
	end)
	control("Masquer", function()
		self.bare = not self.bare
		self:refresh()
		self.ui:renderPreview()
	end)
	for i, title in { "Face", "Profil", "Dos" } do
		control(title, function()
			self.view.angle = (i - 1) * math.pi * 0.5
		end)
	end
	self.preset = button(panel, "Modele", "Modèles", function()
		self:applyTemplate()
	end)
	self.dice = button(panel, "Hasard", "Aléatoire", function()
		self:random()
	end)
	self.default = button(panel, "Defaut", "Réinitialiser", function()
		self:reset()
	end)
	self.cancel = button(panel, "Annuler", "Retour", function()
		self:stop(false)
	end)
	self.done = button(panel, "Appliquer", "Appliquer à ma fiche", function()
		self:stop(true)
	end, true)
	local function zoom(delta)
		self.view.zoom = math.clamp(self.view.zoom + delta, 0, 1)
		self:refresh()
	end
	local tools = self.tools
	self.left = button(tools, "Gauche", "−45°", function()
		self.view.angle -= math.pi / 4
	end)
	self.right = button(tools, "Droite", "+45°", function()
		self.view.angle += math.pi / 4
	end)
	self.into = button(tools, "ZoomPlus", "+", function()
		zoom(0.2)
	end)
	self.out = button(tools, "ZoomMoins", "−", function()
		zoom(-0.2)
	end)
	self.zoom = button(tools, "Zoom", "Visage", function()
		self.view.zoom = if self.view.zoom > 0.84 then 0 elseif self.view.zoom < 0.12 then 0.57 else 0.97
		self.view.elevation = 0
		self:refresh()
	end)
	self.kit = button(tools, "Tenue", "Domicile", function()
		self.outfit = self.outfit % #outfits + 1
		if self.view.zoom > 0.84 then
			self.view.zoom = 0.67
		end
		self:refresh()
		self.ui:renderPreview()
	end)
	self.action = button(tools, "Geste", "Au repos", function()
		self.gesture = self.gesture % #gestures + 1
		self.view.motion = gestures[self.gesture][2]
		self.view.zoom = 0
		self:refresh()
	end)
	Look.build(self, frame)
	capture(ui.previewStage, nil)
	ui.previewStage.InputChanged:Connect(function(input)
		if self.open and input.UserInputType == Enum.UserInputType.MouseWheel then
			zoom(input.Position.Z * 0.08)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		local drag = self.drag
		if
			drag
			and (
				input == drag.input
				or (
					drag.input.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseMovement
				)
			)
		then
			move(input.Position)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if
			self.drag
			and (
				input == self.drag.input
				or (
					input.UserInputType == Enum.UserInputType.MouseButton1
					and self.drag.input.UserInputType == input.UserInputType
				)
			)
		then
			-- A last mouse move and release can share one render frame.
			if input.UserInputState == Enum.UserInputState.End and self.drag.row then
				move(input.Position)
			end
			self:releasePointer()
		end
	end)
	UIS.WindowFocusReleased:Connect(function()
		self:releasePointer()
	end)
	return self
end
return table.freeze(Studio)
