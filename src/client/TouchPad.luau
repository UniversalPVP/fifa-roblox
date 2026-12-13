local Controls = require(game.ReplicatedStorage.PleinAxe.Controls)
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Player = require(game.ReplicatedStorage.PleinAxe.Constants).Player
local Actions = require(script.Parent.TouchActions)
local Layout = require(script.Parent.TouchLayout)
local Air = require(script.Parent.OnAir)

-- One pad per local player. Three independent contacts: direction, sprint and ball action.
local Pad = {}
local function xy(input)
	return Vector2.new(input.Position.X, input.Position.Y)
end
local function disc(parent, name, diameter, button)
	local f = Instance.new(if button then "TextButton" else "Frame")
	f.Name = name
	f.Size = UDim2.fromOffset(diameter, diameter)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = Air.base
	f.BorderSizePixel = 0
	f.Selectable = false
	if button then
		f.Text = ""
		f.AutoButtonColor = false
	end
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = f
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Air.paper
	rim.Transparency = 0.44
	rim.Thickness = 1.35
	rim.Parent = f
	f.Parent = parent
	return f, rim
end
local function label(parent, name, sz)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Text = ""
	t.Size = UDim2.new(1, -2, 0, sz + 4)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.TextSize = sz
	t.FontFace = Air.bold
	t.TextColor3 = Air.paper
	t.TextStrokeTransparency = 0.63
	t.Interactable = false
	t.Parent = parent
	return t
end
local function area(parent, name)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f.Name = name
	f.Parent = parent
	return f
end
function Pad:layout(view)
	if self.view and self.view ~= view and self.root.Visible then
		self:reset()
		self.input:updateMovement()
	end
	local layout = Layout.compute(view, self.settings)
	self.metrics = layout
	for i, b in self.buttons do
		local spec = Layout.slot(self.settings, i)
		b.view.Position = UDim2.fromOffset(spec[1], spec[2])
		b.view.Size = UDim2.fromOffset(spec[3], spec[3])
	end
	self.view = view
	self.scale.Scale = layout.scale
	self.pad.Position = UDim2.new(1, -layout.right, 1, -layout.bottom)
	self.thumb.Size = UDim2.fromOffset(layout.stick, layout.stick)
	self.thumb.Position = UDim2.new(0, layout.left, 1, -layout.stickBottom)
	self.thumb.BackgroundTransparency = 1 - layout.opacity * 0.63
	self.knob.BackgroundTransparency = 1 - layout.opacity * 0.95
	self.set = nil
end
function Pad:paint(index, action, near, down)
	local b = self.buttons[index]
	local f = b.view
	local accent = down or near or index == 2
	local hint = if down then "" else Actions.hint(self.set, action)
	local title = Actions.title(self.set, action)
	if action == "protect" and self.defending then
		title = "Contenir"
	end
	b.text.Text = title
	b.text.TextSize = if #title >= 8 then 12 elseif #title >= 6 then 13 elseif index == 2 then 18 else 15
	b.text.Position = UDim2.new(0.5, 0, 0.5, if hint == "" then 0 else -5)
	b.text.TextColor3 = if down then Air.base else Air.paper
	b.text.TextStrokeTransparency = if down then 1 else 0.63
	b.hint.Text = hint
	b.hint.Position = UDim2.new(0.5, 0, 0.5, 11)
	b.hint.TextColor3 = Air.key
	b.hint.TextSize = if #hint > 7 then 8 else 12
	b.rim.Color = if accent then Air.key else Air.paper
	b.rim.Transparency = if accent then 0.03 else 0.39
	b.rim.Thickness = if accent then 2 else 1.15
	f.BackgroundColor3 = if down then Air.key elseif index == 2 then Air.raised else Air.base
	f.BackgroundTransparency = 1 - (if down then 0.9 else self.metrics.opacity)
	if b.down ~= down then
		b.down = down
		if b.tween then
			b.tween:Cancel()
		end
		local size = if down then 0.92 else 1
		if GuiService.ReducedMotionEnabled then
			b.scale.Scale = size
		else
			b.tween = TweenService:Create(b.scale, TweenInfo.new(0.072, Enum.EasingStyle.Quad), { Scale = size })
			b.tween:Play()
		end
	end
end
local function valid(order, state)
	return order.phase == state.phase
		and order.player == state.selected
		and order.turn == state.controlTurn
		and order.restart == (state.restart and state.restart.id)
		and order.stage == (state.shootout and state.shootout.stage)
		and order.ask == (state.playerCareerRequestCanAsk == true)
		and order.lesson == (state.academy and state.academy.lessonIndex)
end
function Pad:drop(o)
	self.input.charging[o.id] = nil
	self.orders[o.id] = nil
	self.buttons[o.slot].order = nil
	if self.kick == o then
		self.kick = nil
	end
	if o.slot == 5 or o.base == "protect" then
		self.input.touchSprint, self.input.touchProtect = false, false
		self.input:updateMovement(true)
	end
	self.dirty = true
end
function Pad:reset()
	self.stickId = nil
	self.knob.Position = UDim2.fromScale(0.5, 0.5)
	self.input.touchStick = Vector2.zero
	for _, o in self.orders do
		self:drop(o)
	end
	self.set = nil
end
function Pad:update(state, shown)
	if not shown then
		if self.root.Visible then
			self.root.Visible = false
			self:reset()
			self.input:updateMovement()
		end
		return
	end
	self.root.Visible = true
	for _, o in self.orders do
		if not valid(o, state) then
			self:drop(o)
		end
	end
	local now = os.clock()
	if self.lastState == state and not self.dirty and self.set and now < self.nextUpdate then
		return
	end
	self.nextUpdate, self.lastState = now + 0.085, state
	local distance = math.huge
	local defending = (state.possession or state.lastSide) == "A"
	if defending and state.phase == "Playing" then
		local model = self.input.camera:getModel(state.selected)
		local ball = self.input.camera:getBall()
		if model and model.PrimaryPart and ball then
			local d = ball.Position - model.PrimaryPart.Position
			distance = Vector2.new(d.X, d.Z).Magnitude
		end
	end
	local set = Actions.resolve(state, distance)
	local reach = if distance <= Player.StandingReach then 2 elseif distance <= Player.SlidingReach then 3 else 0
	if not self.dirty and self.set == set and self.reach == reach and self.defending == defending then
		return
	end
	self.dirty = false
	self.set, self.reach, self.defending = set, reach, defending
	for index, b in self.buttons do
		local action = if b.order then b.order.action else set[index]
		b.view.Visible = action ~= nil
		if action then
			self:paint(index, action, index == reach, b.order ~= nil)
		end
	end
end
function Pad:stick(point)
	local size = self.thumb.AbsoluteSize.X
	if size <= 0 then
		return
	end
	local raw = (point - self.thumb.AbsolutePosition - self.thumb.AbsoluteSize * 0.5) / (size * 0.34)
	local delta = Controls.response(raw, 0.105, self.settings.sensitivity)
	self.knob.Position = UDim2.fromScale(0.5 + delta.X * 0.305, 0.5 + delta.Y * 0.305)
	self.input.touchStick = Vector2.new(delta.X, -delta.Y)
	self.input:updateMovement()
end
function Pad:begin(slot, id, point)
	local input = self.input
	if not self.root.Visible or not input:active() or self.orders[id] or self.stickId == id then
		return
	end
	if slot == 0 then
		if self.stickId then
			return
		end
		self.stickId = id
		self:stick(point)
		return
	end
	local state = input.getState()
	self:update(state, true)
	local button = self.buttons[slot]
	local action = self.set[slot]
	if
		not action
		or button.order
		or (slot ~= 5 and self.kick)
		or (action == "protect" and self.buttons[5].order)
		or (slot == 5 and self.kick and self.kick.base == "protect")
	then
		return
	end
	local center = button.view.AbsolutePosition + button.view.AbsoluteSize * 0.5
	if (point - center).Magnitude > button.view.AbsoluteSize.X * 0.54 then
		return
	end
	if slot ~= 5 and not input:canAct(action) then
		return
	end
	local o = {
		id = id,
		slot = slot,
		at = point,
		base = action,
		action = action,
		phase = state.phase,
		turn = state.controlTurn,
		player = state.selected,
		restart = state.restart and state.restart.id,
		stage = state.shootout and state.shootout.stage,
		ask = state.playerCareerRequestCanAsk == true,
		lesson = state.academy and state.academy.lessonIndex,
		attacking = state.ownerId == state.selected,
		canSwipe = state.phase == "Playing" and not state.penaltyFlight,
	}
	self.orders[id], button.order = o, o
	if slot == 5 then
		input.touchSprint = true
		input:updateMovement(true)
	else
		self.kick = o
		if action == "protect" then
			input.touchProtect = true
			input:updateMovement(true)
			o.sent = true
		elseif Actions.charged(action) then
			input:begin(action, id, nil, "touch")
			if not input.charging[id] then
				self:drop(o)
				return
			end
		elseif action ~= "press" then
			-- Immediate edges for switching, tackling, keeper dives and requests.
			input:begin(action, id, nil, "touch")
			o.sent = true
		end
	end
	self:paint(slot, action, false, true)
end
function Pad:move(id, point)
	if id == self.stickId then
		self:stick(point)
		return
	end
	local o = self.orders[id]
	if not o or o.sent or not o.canSwipe or o.action ~= o.base then
		return
	end
	local state = self.input.getState()
	if not valid(o, state) then
		self:drop(o)
		return
	end
	local delta = point - o.at
	if delta.Magnitude < math.max(19, self.metrics.scale * 26) then
		return
	end
	local nextAction = Actions.swipe(o.base, delta, o.attacking)
	if nextAction == o.base then
		return
	end
	o.action = nextAction
	local input = self.input
	if o.slot == 5 then
		input.touchSprint = false
		input.touchProtect = nextAction == "protect"
		input:updateMovement(true)
		if nextAction == "feint" then
			input:action("feint", 0, nil, input.camera:worldDirection(Vector2.new(math.sign(delta.X), 0)))
			o.sent = true
		end
	elseif input.charging[id] then
		if Actions.charged(nextAction) then
			input.charging[id].name = nextAction
		else
			input.charging[id] = nil
		end
	end
	self:paint(o.slot, nextAction, false, true)
end
function Pad:finish(id, point, cancelled)
	local input = self.input
	if self.stickId == id then
		self.stickId = nil
		self.knob.Position = UDim2.fromScale(0.5, 0.5)
		input.touchStick = Vector2.zero
		input:updateMovement(true)
		return
	end
	local o = self.orders[id]
	if not o then
		return
	end
	if not cancelled and valid(o, input.getState()) and input:active() then
		self:move(id, point)
		if not o.sent and o.slot ~= 5 then
			if Actions.charged(o.action) then
				input:finish(id)
			else
				input:begin(o.action, id, nil, "touch")
			end
		end
	end
	self:drop(o)
	self:update(input.getState(), self.root.Visible)
end

local function connect(view, slot)
	view.InputBegan:Connect(function(gesture)
		if gesture.UserInputType == Enum.UserInputType.Touch then
			Pad:begin(slot, gesture, xy(gesture))
		end
	end)
end
function Pad:bind(parent, input, settings)
	self.input, self.settings = input, settings
	self.buttons, self.orders = {}, {}
	local root = area(parent, "Tactile")
	root.ZIndex, root.Visible = 6, false
	self.root = root
	local pad = area(root, "Actions")
	pad.Size = UDim2.fromOffset(226, 164)
	pad.AnchorPoint = Vector2.one
	self.pad = pad
	self.scale = Instance.new("UIScale")
	self.scale.Parent = pad
	for index, spec in Layout.slots do
		local f, rim = disc(pad, "Action" .. index, spec[3], true)
		f.Position = UDim2.fromOffset(spec[1], spec[2])
		local b = {
			view = f,
			rim = rim,
			text = label(f, "Libelle", 14),
			hint = label(f, "Geste", 11),
			scale = Instance.new("UIScale"),
			down = false,
		}
		b.scale.Parent = f
		self.buttons[index] = b
		connect(f, index)
	end
	local thumb, rim = disc(root, "Joystick", 116, true)
	thumb.AnchorPoint = Vector2.new(0, 1)
	rim.Transparency = 0.58
	self.thumb = thumb
	local track, outline = disc(thumb, "Course", 70, false)
	track.Position = UDim2.fromScale(0.5, 0.5)
	track.Size = UDim2.fromScale(0.66, 0.66)
	track.BackgroundTransparency, outline.Transparency = 1, 0.81
	local knob, edge = disc(thumb, "Poignee", 40, false)
	knob.Size = UDim2.fromScale(0.365, 0.365)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.BackgroundColor3 = Air.paper
	edge.Transparency = 0.18
	self.knob = knob
	connect(thumb, 0)
	input.resetTouch = function()
		self:reset()
	end
	UIS.TouchMoved:Connect(function(t)
		if self.stickId == t or self.orders[t] then
			self:move(t, xy(t))
		end
	end)
	UIS.TouchEnded:Connect(function(t)
		if self.stickId == t or self.orders[t] then
			self:finish(t, xy(t), t.UserInputState == Enum.UserInputState.Cancel)
		end
	end)
	self:layout(workspace.CurrentCamera.ViewportSize)
	return root
end
return Pad
