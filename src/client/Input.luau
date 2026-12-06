local UIS = game:GetService("UserInputService")

local Input = {}
Input.__index = Input

local key = Enum.KeyCode
local kind = Enum.UserInputType
local keys = {
	[key.E] = "pass",
	[key.R] = "through",
	[key.F] = "cross",
	[key.Space] = "shoot",
	[key.X] = "finesse",
	[key.C] = "lob",
	[key.V] = "tackle",
	[key.B] = "slide",
	[key.Tab] = "switch",
	[key.L] = "switch",
	[key.H] = "press",
	[key.T] = "keeper",
	[key.G] = "call",
	[key.Y] = "feint",
	[key.ButtonX] = "pass",
	[key.ButtonY] = "through",
	[key.ButtonA] = "cross",
	[key.ButtonB] = "shoot",
	[key.ButtonR1] = "switch",
	[key.ButtonL3] = "tackle",
	[key.ButtonR3] = "slide",
	[key.DPadUp] = "keeper",
	[key.DPadRight] = "press",
	[key.DPadDown] = "call",
	[key.DPadLeft] = "feint",
}

local charged = {
	pass = true,
	through = true,
	cross = true,
	shoot = true,
	finesse = true,
	lob = true,
}

local aimStick = key.Thumbstick2

local function deadzone(vector)
	local magnitude = vector.Magnitude
	if magnitude <= 0.18 then
		return Vector2.zero
	end
	return vector.Unit * (math.min(magnitude, 1) - 0.18) / 0.82
end

local function mouseKind(input)
	return input.UserInputType == kind.MouseButton1 or input.UserInputType == kind.MouseButton2
end

function Input.new(camera, send, getState, getSettings, togglePause)
	local self = setmetatable({
		camera = camera,
		send = send,
		getState = getState,
		getSettings = getSettings,
		togglePause = togglePause,
		held = {},
		charging = {},
		stick = Vector2.zero,
		aim = Vector2.zero,
		touchStick = Vector2.zero,
		touchSprint = false,
		touchProtect = false,
		lastMove = Vector3.zero,
		lastSprint = false,
		lastProtect = false,
		lastAim = Vector3.zero,
		elapsed = 0,
	}, Input)
	UIS.InputBegan:Connect(function(input, processed)
		self:beginInput(input, processed)
	end)
	UIS.InputEnded:Connect(function(input)
		self:endInput(input)
	end)
	UIS.InputChanged:Connect(function(input)
		if input.KeyCode == key.Thumbstick1 then
			self.stick = deadzone(Vector2.new(input.Position.X, input.Position.Y))
		elseif input.KeyCode == aimStick then
			self.aim = deadzone(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	UIS.WindowFocusReleased:Connect(function()
		self:clear()
	end)
	return self
end

function Input:clear()
	table.clear(self.held)
	table.clear(self.charging)
	self.stick = Vector2.zero
	self.aim = Vector2.zero
	self.touchStick = Vector2.zero
	self.touchSprint = false
	self.touchProtect = false
	self.lastAim = Vector3.zero
end

function Input:active()
	local phase = self.getState().phase
	return phase == "Playing" or phase == "Kickoff" or phase == "Restart" or phase == "Shootout"
end

function Input:screenMove()
	local held = self.held
	local layout = self.getSettings().layout
	local left = held[key.Left] or (layout ~= "QWERTY" and held[key.Q]) or (layout ~= "AZERTY" and held[key.A])
	local up = held[key.Up] or (layout ~= "QWERTY" and held[key.Z]) or (layout ~= "AZERTY" and held[key.W])
	local right = held[key.Right] or held[key.D]
	local down = held[key.Down] or held[key.S]
	local motion = Vector2.new((right and 1 or 0) - (left and 1 or 0), (up and 1 or 0) - (down and 1 or 0))
	if self.stick.Magnitude > motion.Magnitude then
		motion = self.stick
	end
	if self.touchStick.Magnitude > motion.Magnitude then
		motion = self.touchStick
	end
	return motion.Magnitude > 1 and motion.Unit or motion
end

function Input:modifier()
	return self.held[key.ButtonL1] == true
end

function Input:actionFor(input)
	local code = input.KeyCode
	local state = self.getState()
	if state.phase == "Shootout" and state.shootout and state.shootout.side == "A" then
		if
			code == key.Space
			or code == key.ButtonB
			or code == key.ButtonA
			or input.UserInputType == kind.MouseButton1
		then
			return "keeper"
		end
	end
	if code == key.ButtonB then
		if self:modifier() then
			return "finesse"
		end
		return self.getState().possession == "A" and "slide" or "shoot"
	elseif code == key.ButtonA then
		if self:modifier() then
			return "lob"
		end
		return self.getState().possession == "A" and "tackle" or "cross"
	elseif input.UserInputType == kind.MouseButton1 then
		return self.getState().possession == "A" and "tackle" or "shoot"
	elseif input.UserInputType == kind.MouseButton2 then
		return "pass"
	end
	return keys[code]
end

function Input:action(name, power, pointer)
	if not self:active() then
		return
	end
	local aim = self.camera:worldDirection(self.aim.Magnitude > 0 and self.aim or self:screenMove())
	if pointer and self.getSettings().mouseAim then
		local model = self.camera:getModel(self.getState().selected)
		local point = Vector2.new(pointer.X, pointer.Y)
		aim = self.camera:aimAt(point, model and model.PrimaryPart and model.PrimaryPart.Position)
	end
	local assist = self.getSettings().assist or 2
	if aim.Magnitude < 0.05 and assist == 1 and name ~= "switch" then
		aim = self.lastAim
	end
	self.send("Action", {
		name = name,
		power = power,
		x = aim.X,
		z = aim.Z,
		assist = assist,
	})
end

function Input:begin(name, identifier, pointer)
	if not self:active() then
		return
	end
	local state = self.getState()
	if name == "shoot" and state.phase == "Shootout" and state.shootout and state.shootout.side == "A" then
		name = "keeper"
	end
	if charged[name] then
		self.charging[identifier] = { name = name, start = os.clock(), pointer = pointer }
	else
		self:action(name, 0, pointer)
	end
end

function Input:finish(identifier, pointer)
	local charge = self.charging[identifier]
	self.charging[identifier] = nil
	if charge then
		local power = math.clamp((os.clock() - charge.start) / 0.9, 0.2, 1)
		self:action(charge.name, power, pointer or charge.pointer)
	end
end

function Input:beginInput(input, processed)
	if UIS:GetFocusedTextBox() then
		return
	end
	local code = input.KeyCode
	if code == key.P or code == key.ButtonStart or code == key.ButtonSelect then
		self.togglePause()
		return
	end
	if processed and not (self:active() and code == key.Tab) then
		return
	end
	self.held[code] = true
	local name = self:actionFor(input)
	if name then
		local mouse = mouseKind(input)
		self:begin(name, mouse and input.UserInputType or code, mouse and UIS:GetMouseLocation() or nil)
	end
end

function Input:endInput(input)
	local code = input.KeyCode
	self.held[code] = nil
	local mouse = mouseKind(input)
	self:finish(mouse and input.UserInputType or code, mouse and UIS:GetMouseLocation() or nil)
end

function Input:power()
	local best = 0
	for _, charge in self.charging do
		best = math.max(best, math.clamp((os.clock() - charge.start) / 0.9, 0.03, 1))
	end
	return best
end

function Input:update(dt)
	self.elapsed += dt
	local active = self:active()
	local held = self.held
	local movement = active and self.camera:worldDirection(self:screenMove()) or Vector3.zero
	if movement.Magnitude > 0.05 then
		self.lastAim = movement
	end
	local sprint = active
		and (held[key.LeftShift] or held[key.RightShift] or held[key.ButtonR2] or self.touchSprint) == true
	local protect = active
		and (held[key.LeftControl] or held[key.RightControl] or held[key.ButtonL2] or self.touchProtect)
			== true
	local changed = (movement - self.lastMove).Magnitude > 0.02
		or sprint ~= self.lastSprint
		or protect ~= self.lastProtect
	if (changed and self.elapsed >= 0.035) or (active and self.elapsed >= 0.11) then
		self.elapsed = 0
		self.lastMove = movement
		self.lastSprint = sprint
		self.lastProtect = protect
		self.send("Move", { x = movement.X, z = movement.Z, sprint = sprint, protect = protect })
	end
end

return Input
