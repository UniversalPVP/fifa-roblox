local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Controls = require(Shared:WaitForChild("Controls"))

local Input = {}
Input.__index = Input

local key = Enum.KeyCode
local kind = Enum.UserInputType
local chargeTime = {
	pass = 0.60,
	through = 0.77,
	cross = 0.86,
	shoot = 0.86,
	finesse = 0.86,
	lob = 0.86,
	clear = 0.72,
}
local direct =
	{ tackle = true, slide = true, switch = true, press = true, keeper = true, call = true, feint = true }
local defending = { pass = "press", shoot = "tackle", cross = "slide", through = "keeper" }
local penaltyShots = { shoot = true, finesse = true, lob = true }
local penaltySaves = { keeper = true, tackle = true, slide = true }
local setPieces = {
	Kickoff = true,
	GoalKick = true,
	ThrowIn = true,
	Corner = true,
	FreeKick = true,
	Penalty = true,
	Restart = true,
}
local academyEnd = { Complete = true, Completed = true, Result = true, Finished = true }

local function deadzone(vector)
	local magnitude = vector.Magnitude
	if magnitude <= 0.17 then
		return Vector2.zero
	end
	return vector.Unit * (math.min(magnitude, 1) - 0.17) / 0.83
end

local function mouseKind(input): boolean
	return input.UserInputType == kind.MouseButton1 or input.UserInputType == kind.MouseButton2
end

local function deviceFor(input): string?
	local inputType = input.UserInputType
	if inputType == kind.Keyboard then
		return "keyboard"
	end
	if string.sub(inputType.Name, 1, 7) == "Gamepad" then
		return "gamepad"
	end
	return nil
end

local function chargeContext(state)
	if state.shootout then
		return state.phase, state.shootout.side, state.shootout.stage
	end
	if state.restart then
		return state.phase, state.restart.takerId, state.restart.kind
	end
	return state.phase, state.selected, nil
end

function Input.new(camera, send, getState, getSettings, togglePause)
	local self = setmetatable({
		camera = camera,
		send = send,
		getState = getState,
		getSettings = getSettings,
		togglePause = togglePause,
		buttons = {},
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
		self:changeInput(input)
	end)
	UIS.WindowFocusReleased:Connect(function()
		self:clear()
	end)
	UIS.GamepadDisconnected:Connect(function()
		self:clear()
	end)
	return self
end

function Input:clear()
	table.clear(self.buttons)
	table.clear(self.held)
	table.clear(self.charging)
	self.stick = Vector2.zero
	self.aim = Vector2.zero
	self.touchStick = Vector2.zero
	self.touchSprint = false
	self.touchProtect = false
	self.lastAim = Vector3.zero
end

function Input:beginRebind(device: string, action: string, callback): boolean
	if not table.find({ "keyboard", "gamepad" }, device) or type(callback) ~= "function" then
		return false
	end
	self:cancelRebind()
	self:clear()
	self.capture = { device = device, action = action, callback = callback }
	return true
end

function Input:cancelRebind()
	local capture = self.capture
	if capture then
		self.capture = nil
		capture.callback(false, "Modification annulée.")
	end
end

function Input:completeRebind(code: string, unassign: boolean?)
	local capture = self.capture
	self.capture = nil
	local settings = self.getSettings()
	local success, message
	if unassign then
		success, message = Controls.unassign(settings, capture.device, capture.action)
	else
		success, message = Controls.assign(settings, capture.device, capture.action, code)
	end
	capture.callback(success, message)
end

function Input:active(): boolean
	local state = self.getState()
	if state.isHost == false or self.capture or (state.academy and academyEnd[state.academy.phase]) then
		return false
	end
	return state.phase == "Playing" or state.phase == "Shootout" or setPieces[state.phase] == true
end

function Input:canAct(name: string): boolean
	if not self:active() then
		return false
	end
	local state = self.getState()
	if setPieces[state.phase] then
		local restart = state.restart
		if not restart or not (restart.canTake and restart.ready) then
			return false
		end
		return if state.phase == "Penalty" then penaltyShots[name] == true else chargeTime[name] ~= nil
	end
	if state.phase == "Shootout" then
		local shootout = state.shootout
		return shootout ~= nil
			and (
				(shootout.side == "H" and shootout.stage == "Aim" and penaltyShots[name] == true)
				or (shootout.side == "A" and shootout.stage == "Flight" and penaltySaves[name] == true)
			)
	end
	return true
end

function Input:isHeld(action: string): boolean
	return (self.held[action] or 0) > 0
end

function Input:screenMove(): Vector2
	local motion = Vector2.new(
		(if self:isHeld("moveRight") then 1 else 0) - (if self:isHeld("moveLeft") then 1 else 0),
		(if self:isHeld("moveUp") then 1 else 0) - (if self:isHeld("moveDown") then 1 else 0)
	)
	if self.stick.Magnitude > motion.Magnitude then
		motion = self.stick
	end
	if self.touchStick.Magnitude > motion.Magnitude then
		motion = self.touchStick
	end
	return if motion.Magnitude > 1 then motion.Unit else motion
end

function Input:visualAim(): Vector3
	local aim = self.camera:worldDirection(if self.aim.Magnitude > 0.08 then self.aim else self:screenMove())
	return if aim.Magnitude > 0.05 then aim else self.lastAim
end

function Input:context(name: string): string
	local state = self.getState()
	if state.phase == "Shootout" and state.shootout and state.shootout.side == "A" then
		return if name == "shoot" or name == "pass" or name == "through" or name == "cross" then "keeper" else name
	end
	if state.phase == "Playing" and state.possession == "A" then
		return defending[name] or name
	end
	if self:isHeld("modifier") then
		if name == "shoot" then
			return "finesse"
		elseif name == "cross" then
			return "lob"
		end
	end
	return name
end

function Input:action(name: string, power: number, pointer)
	if not self:canAct(name) then
		return
	end
	local aim = self.camera:worldDirection(if self.aim.Magnitude > 0.08 then self.aim else self:screenMove())
	if pointer and self.getSettings().mouseAim then
		local model = self.camera:getModel(self.getState().selected)
		local point = Vector2.new(pointer.X, pointer.Y)
		aim = self.camera:aimAt(point, model and model.PrimaryPart and model.PrimaryPart.Position)
	end
	local assist = self.getSettings().assist or 2
	if aim.Magnitude < 0.05 and assist == 1 and name ~= "switch" then
		aim = self.lastAim
	end
	if aim.Magnitude > 1 then
		aim = aim.Unit
	end
	self.send("Action", { name = name, power = power, x = aim.X, z = aim.Z, assist = assist })
end

function Input:begin(name: string, identifier, pointer)
	name = self:context(name)
	if not self:canAct(name) then
		return
	end
	local duration = chargeTime[name]
	if duration then
		local phase, actor, stage = chargeContext(self.getState())
		self.charging[identifier] = {
			name = name,
			start = os.clock(),
			duration = duration,
			pointer = pointer,
			phase = phase,
			actor = actor,
			stage = stage,
		}
	elseif direct[name] then
		self:action(name, 0, pointer)
	end
end

function Input:finish(identifier, pointer)
	local charge = self.charging[identifier]
	self.charging[identifier] = nil
	if not charge then
		return
	end
	local phase, actor, stage = chargeContext(self.getState())
	if charge.phase ~= phase or charge.actor ~= actor or charge.stage ~= stage then
		return
	end
	local power = math.clamp((os.clock() - charge.start) / charge.duration, 0.16, 1)
	self:action(charge.name, power, pointer or charge.pointer)
end

function Input:beginInput(input, processed)
	local device = deviceFor(input)
	local code = input.KeyCode
	local capture = self.capture
	if capture then
		if code == key.Escape then
			self:cancelRebind()
		elseif code == key.Delete then
			self:completeRebind(code.Name, true)
		elseif device == capture.device and capture.action ~= "moveStick" and capture.action ~= "aimStick" then
			self:completeRebind(code.Name)
		end
		return
	end
	if UIS:GetFocusedTextBox() then
		return
	end
	local name = if device then Controls.resolve(self.getSettings(), device, code.Name) else nil
	if name == "pause" then
		if self.getState().isHost ~= false then
			self.togglePause()
		end
		return
	end
	if not self:active() then
		return
	end
	if
		processed
		and not (name == "switch" and code == key.Tab)
		and not (name and device == "gamepad" and GuiService.SelectedObject == nil)
	then
		return
	end
	if mouseKind(input) and self.getSettings().mouseEnabled ~= false then
		local mouseAction = if input.UserInputType == kind.MouseButton1 then "shoot" else "pass"
		self:begin(mouseAction, input.UserInputType, UIS:GetMouseLocation())
	elseif name and not self.buttons[code] then
		self.buttons[code] = name
		self.held[name] = (self.held[name] or 0) + 1
		self:begin(name, code)
	end
end

function Input:endInput(input)
	local code = input.KeyCode
	local action = self.buttons[code]
	if action then
		self.buttons[code] = nil
		self.held[action] -= 1
	end
	local mouse = mouseKind(input)
	self:finish(if mouse then input.UserInputType else code, if mouse then UIS:GetMouseLocation() else nil)
end

function Input:changeInput(input)
	local code = input.KeyCode
	if code ~= key.Thumbstick1 and code ~= key.Thumbstick2 then
		return
	end
	local vector = Vector2.new(input.Position.X, input.Position.Y)
	local capture = self.capture
	if capture then
		if
			capture.device == "gamepad"
			and (capture.action == "moveStick" or capture.action == "aimStick")
			and vector.Magnitude >= 0.72
		then
			self:completeRebind(code.Name)
		end
		return
	end
	local settings = self.getSettings()
	if Controls.get(settings, "gamepad", "moveStick") == code.Name then
		self.stick = deadzone(vector)
	elseif Controls.get(settings, "gamepad", "aimStick") == code.Name then
		self.aim = deadzone(vector)
	end
end

function Input:power(): number
	local phase, actor, stage = chargeContext(self.getState())
	local best = 0
	for _, charge in self.charging do
		if
			charge.phase == phase
			and charge.actor == actor
			and charge.stage == stage
			and self:canAct(charge.name)
		then
			best = math.max(best, math.clamp((os.clock() - charge.start) / charge.duration, 0.03, 1))
		end
	end
	return best
end

function Input:update(dt: number)
	self.elapsed += dt
	local state = self.getState()
	local active = self:active()
	local world = if active then self.camera:worldDirection(self:screenMove()) else Vector3.zero
	if world.Magnitude > 0.05 then
		self.lastAim = world
	end
	local liveMovement = active
		and (
			state.phase == "Playing"
			or (state.phase == "Shootout" and state.shootout and state.shootout.side == "A")
		)
	local movement = if liveMovement then world else Vector3.zero
	local sprint = liveMovement and (self:isHeld("sprint") or self.touchSprint) == true or false
	local protect = liveMovement and (self:isHeld("protect") or self.touchProtect) == true or false
	local changed = (movement - self.lastMove).Magnitude > 0.02
		or sprint ~= self.lastSprint
		or protect ~= self.lastProtect
	if (changed and self.elapsed >= 0.035) or (liveMovement and self.elapsed >= 0.11) then
		self.elapsed = 0
		self.lastMove, self.lastSprint, self.lastProtect = movement, sprint, protect
		self.send("Move", { x = movement.X, z = movement.Z, sprint = sprint, protect = protect })
	end
end

return Input
