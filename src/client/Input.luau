local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Constants = require(Shared:WaitForChild("Constants"))
local Controls = require(Shared:WaitForChild("Controls"))

local Input = {}
Input.__index = Input

local key = Enum.KeyCode
local kind = Enum.UserInputType
local moveInterval = 1 / Constants.Player.MaxInputHz
local keepAliveInterval = Constants.Player.InputTimeout / 3
local stickDeadzone = 0.14
local stickFlickStart, stickFlickThreshold, stickFlickWindow = 0.26, 0.78, 0.20
local switchTapWindow = 0.36
local movementButtons = {
	moveUp = true,
	moveDown = true,
	moveLeft = true,
	moveRight = true,
	sprint = true,
	protect = true,
}
local chargeTime = {
	pass = 0.60,
	through = 0.77,
	cross = 0.86,
	shoot = 0.86,
	finesse = 0.86,
	lob = 0.86,
	clear = 0.72,
}
local direct = {
	tackle = true,
	slide = true,
	switch = true,
	press = true,
	keeper = true,
	call = true,
	feint = true,
	sole = true,
	askThrough = true,
	askCross = true,
	askShot = true,
	celebrate = true,
}
local defending = { pass = "press", shoot = "tackle", cross = "slide", through = "keeper" }
local careerRequests = { pass = "call", shoot = "askShot", cross = "askCross", through = "askThrough" }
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
local function deadzone(vector)
	local magnitude = vector.Magnitude
	if magnitude <= stickDeadzone then
		return Vector2.zero
	end
	return vector.Unit * (math.min(magnitude, 1) - stickDeadzone) / (1 - stickDeadzone)
end

local function mouseKind(input): boolean
	local inputType = input.UserInputType
	return inputType == kind.MouseButton1 or inputType == kind.MouseButton2 or inputType == kind.MouseButton3
end

local function deviceFor(input): string?
	local inputType = input.UserInputType
	if inputType == kind.Keyboard then
		return "keyboard"
	end
	if mouseKind(input) then
		return "mouse"
	end
	if string.sub(inputType.Name, 1, 7) == "Gamepad" then
		return "gamepad"
	end
	return nil
end

local function buttonIdentifier(input): string
	return input.UserInputType.Name .. "/" .. input.KeyCode.Name
end

local function academyResult(state): boolean
	return state.academy ~= nil and state.academy.phase ~= "Active"
end

local function chargeContext(state)
	if state.shootout then
		return state.phase, state.shootout.side, state.shootout.stage
	end
	if state.restart then
		return state.phase, state.restart.takerId, state.restart.id or state.restart.kind
	end
	if state.academy then
		local academy = state.academy
		local attempt = string.format("%s/%d/%d", academy.id, academy.progress, academy.faults)
		return state.phase, state.selected, attempt
	end
	return state.phase, state.selected, nil
end

function Input.new(camera, send, getState, getSettings, togglePause, skipDecision, navigate)
	local self = setmetatable({
		camera = camera,
		send = send,
		getState = getState,
		getSettings = getSettings,
		togglePause = togglePause,
		skipDecision = skipDecision,
		navigate = navigate,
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
		moveSentAt = -math.huge,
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
	GuiService.MenuOpened:Connect(function()
		self:clear()
	end)
	UIS.TextBoxFocused:Connect(function()
		self:clear()
	end)
	UIS.GamepadDisconnected:Connect(function(gamepad)
		self:disconnectGamepad(gamepad)
	end)
	return self
end

function Input:clear()
	table.clear(self.buttons)
	table.clear(self.held)
	table.clear(self.charging)
	self.stick = Vector2.zero
	self.aim = Vector2.zero
	self.stickSource, self.aimSource = nil, nil
	self.stickFlick, self.switchTap = nil, nil
	self.touchStick = Vector2.zero
	self.touchSprint = false
	self.touchProtect = false
	self.lastAim = Vector3.zero
	if self.lastMove.Magnitude > 0 or self.lastSprint or self.lastProtect then
		self:sendMove(Vector3.zero, false, false, os.clock())
	end
end

function Input:releaseButton(identifier: string): string?
	local button = self.buttons[identifier]
	if not button then
		return nil
	end
	self.buttons[identifier] = nil
	self.held[button.action] -= 1
	return button.action
end

function Input:disconnectGamepad(gamepad)
	for identifier, button in self.buttons do
		if button.source == gamepad then
			self:releaseButton(identifier)
			self.charging[identifier] = nil
		end
	end
	if self.stickSource == gamepad then
		self.stick, self.stickSource = Vector2.zero, nil
	end
	if self.aimSource == gamepad then
		self.aim, self.aimSource = Vector2.zero, nil
	end
	if self.stickFlick and self.stickFlick.source == gamepad then
		self.stickFlick = nil
	end
	if self.switchTap and self.switchTap.source == gamepad then
		self.switchTap = nil
	end
	self:updateMovement(true)
end

function Input:beginRebind(device: string, action: string, callback): boolean
	if not table.find({ "keyboard", "gamepad", "mouse" }, device) or type(callback) ~= "function" then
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
	local settings = self.getSettings()
	local success, message
	if unassign then
		success, message = Controls.unassign(settings, capture.device, capture.action)
	else
		success, message = Controls.assign(settings, capture.device, capture.action, code)
	end
	if success then
		self.capture = nil
	end
	capture.callback(success, message)
end

function Input:active(): boolean
	local state = self.getState()
	if
		state.isHost == false
		or self.capture
		or GuiService.MenuIsOpen
		or UIS:GetFocusedTextBox()
		or academyResult(state)
		or (state.academy and state.academy.resetIn ~= nil)
	then
		return false
	end
	return state.phase == "Playing"
		or (state.phase == "Goal" and state.canCelebrate == true)
		or state.phase == "Shootout"
		or setPieces[state.phase] == true
end

function Input:canAct(name: string): boolean
	if not self:active() then
		return false
	end
	local state = self.getState()
	if state.phase == "Goal" then
		return name == "celebrate"
	end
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

function Input:rawAim(): Vector3
	return self.camera:worldDirection(if self.aim.Magnitude > 0.08 then self.aim else self:screenMove())
end

function Input:visualAim(): Vector3
	local aim = self:rawAim()
	return if aim.Magnitude > 0.05 then aim else self.lastAim
end

function Input:context(name: string, device: string?, source): string
	local state = self.getState()
	if state.phase == "Goal" and (name == "shoot" or name == "feint" or name == "sole") then
		return "celebrate"
	end
	if state.phase == "Shootout" and state.shootout and state.shootout.side == "A" then
		return if name == "shoot" or name == "pass" or name == "through" or name == "cross" then "keeper" else name
	end
	if state.phase == "Playing" and state.possession == "A" then
		return defending[name] or name
	end
	if
		state.phase == "Playing"
		and state.isPlayerCareer
		and state.possession == "H"
		and state.ownerId ~= state.selected
	then
		return careerRequests[name] or name
	end
	if device == "gamepad" then
		local settings = self.getSettings()
		if name == "shoot" then
			local tap = self.switchTap
			if tap and tap.source == source and Controls.usesChord(settings, device, "lob") then
				tap.used = true
				return "lob"
			end
			if self:isHeld("modifier") and Controls.usesChord(settings, device, "finesse") then
				return "finesse"
			end
		end
	elseif self:isHeld("modifier") then
		if name == "shoot" then
			return "finesse"
		elseif name == "cross" then
			return "lob"
		end
	end
	return name
end

function Input:action(name: string, power: number, pointer, wanted: Vector3?)
	if name == "sole" then
		name, wanted = "feint", Vector3.zero
	end
	if not self:canAct(name) then
		return
	end
	local aim = wanted or self:rawAim()
	if not wanted and pointer and self.getSettings().mouseAim then
		local model = self.camera:getModel(self.getState().selected)
		local point = Vector2.new(pointer.X, pointer.Y)
		aim = self.camera:aimAt(point, model and model.PrimaryPart and model.PrimaryPart.Position)
	end
	local assist = self.getSettings().assist or 2
	if
		aim.Magnitude < 0.05
		and assist == 1
		and name ~= "switch"
		and name ~= "feint"
		and not self.getState().restart
	then
		aim = self.lastAim
	end
	if aim.Magnitude > 1 then
		aim = aim.Unit
	end
	self.send("Action", { name = name, power = power, x = aim.X, z = aim.Z, assist = assist })
end

function Input:begin(name: string, identifier, pointer, device: string?, source)
	name = self:context(name, device, source)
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
		local academy = self.getState().academy
		local neutralSwitch = name == "switch" and (not academy or academy.id ~= "switch")
		self:action(name, 0, pointer, if neutralSwitch then Vector3.zero else nil)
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
	if GuiService.MenuIsOpen then
		return
	end
	local device = deviceFor(input)
	local code = input.KeyCode
	local capture = self.capture
	if capture then
		if code == key.Escape then
			self:cancelRebind()
		elseif code == key.Delete then
			self:completeRebind(code.Name, true)
		elseif device == "gamepad" and code == key.ButtonB then
			capture.cancelPad = os.clock()
		elseif device == capture.device and capture.action ~= "moveStick" and capture.action ~= "aimStick" then
			self:completeRebind(if device == "mouse" then input.UserInputType.Name else code.Name)
		end
		return
	end
	if UIS:GetFocusedTextBox() or self.navigate(input, processed) then
		return
	end
	if (code == key.Return or code == key.ButtonB) and self.skipDecision() then
		return
	end
	local settings = self.getSettings()
	local binding = if device == "mouse" then input.UserInputType.Name else code.Name
	local name = if device then Controls.resolve(settings, device, binding) else nil
	if name == "pause" then
		local state = self.getState()
		if state.isHost ~= false and not academyResult(state) then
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
	if not name or (device == "mouse" and settings.mouseEnabled == false) then
		return
	end
	local identifier = buttonIdentifier(input)
	if self.buttons[identifier] then
		return
	end
	local source = input.UserInputType
	self.buttons[identifier] = { action = name, source = source }
	self.held[name] = (self.held[name] or 0) + 1
	if movementButtons[name] then
		self:updateMovement(true)
	elseif device == "gamepad" and name == "switch" then
		local state = self.getState()
		self.switchTap = { source = source, start = os.clock(), phase = state.phase, selected = state.selected }
	elseif device == "gamepad" and name == "modifier" then
		local state = self.getState()
		if
			state.phase == "Playing"
			and state.possession == "A"
			and Controls.usesChord(settings, device, "press")
		then
			self:begin("press", identifier, nil, device, source)
		end
	else
		local pointer = if device == "mouse" then UIS:GetMouseLocation() else nil
		self:begin(name, identifier, pointer, device, source)
	end
end

function Input:endInput(input)
	local capture = self.capture
	if capture and input.KeyCode == key.ButtonB and capture.cancelPad then
		local elapsed = os.clock() - capture.cancelPad
		capture.cancelPad = nil
		if elapsed >= 0.55 then
			self:cancelRebind()
		elseif capture.device == "gamepad" and capture.action ~= "moveStick" and capture.action ~= "aimStick" then
			self:completeRebind("ButtonB")
		end
		return
	end
	if input.KeyCode == key.Thumbstick1 or input.KeyCode == key.Thumbstick2 then
		self:changeInput(input, true)
		return
	end
	local identifier = buttonIdentifier(input)
	local action = self:releaseButton(identifier)
	local tap = self.switchTap
	if action == "switch" and tap and input.UserInputType == tap.source then
		self.switchTap = nil
		local state = self.getState()
		if
			not tap.used
			and os.clock() - tap.start <= switchTapWindow
			and state.phase == tap.phase
			and state.selected == tap.selected
		then
			self:action("switch", 0, nil, Vector3.zero)
		end
	elseif action and movementButtons[action] then
		self:updateMovement(true)
	else
		self:finish(identifier, if mouseKind(input) then UIS:GetMouseLocation() else nil)
	end
end

function Input:aimGesture(source, direction: Vector2, magnitude: number)
	local flick = self.stickFlick
	if magnitude <= stickFlickStart then
		if flick and flick.source == source then
			self.stickFlick = nil
		end
		return
	end
	local now = os.clock()
	if not flick or flick.source ~= source then
		flick = { source = source, start = now }
		self.stickFlick = flick
	end
	if flick.used or magnitude < stickFlickThreshold then
		return
	end
	flick.used = true
	local state = self.getState()
	if
		now - flick.start > stickFlickWindow
		or next(self.charging)
		or state.phase ~= "Playing"
		or state.restart
	then
		return
	end
	local aim = self.camera:worldDirection(direction)
	if state.selected and state.ownerId == state.selected then
		local settings = self.getSettings()
		if not Controls.get(settings, "gamepad", "skillModifier") or self:isHeld("skillModifier") then
			self:action("feint", 0, nil, aim)
		end
	elseif
		state.nextSelected
		and (not state.academy or state.academy.id == "switch" or state.academy.lesson == "switch")
	then
		if self.switchTap then
			self.switchTap.used = true
		end
		self:action("switch", 0, nil, aim)
	end
end

function Input:changeInput(input, released: boolean?)
	local code = input.KeyCode
	if code ~= key.Thumbstick1 and code ~= key.Thumbstick2 then
		return
	end
	local vector = if released then Vector2.zero else Vector2.new(input.Position.X, input.Position.Y)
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
	if not self:active() then
		if self.stickSource == input.UserInputType then
			self.stick, self.stickSource = Vector2.zero, nil
		end
		if self.aimSource == input.UserInputType then
			self.aim, self.aimSource, self.stickFlick = Vector2.zero, nil, nil
		end
		return
	end
	local settings = self.getSettings()
	local source = input.UserInputType
	local direction = deadzone(vector)
	if Controls.get(settings, "gamepad", "moveStick") == code.Name then
		if direction.Magnitude > 0 or self.stickSource == source then
			self.stick, self.stickSource = direction, source
			self:updateMovement()
		end
	elseif Controls.get(settings, "gamepad", "aimStick") == code.Name then
		self:aimGesture(source, direction, vector.Magnitude)
		if direction.Magnitude > 0 or self.aimSource == source then
			self.aim, self.aimSource = direction, source
			self:updateMovement()
		end
	end
end

function Input:power(): number
	if next(self.charging) == nil then
		return 0
	end
	local phase, actor, stage = chargeContext(self.getState())
	local best = 0
	for identifier, charge in self.charging do
		if
			charge.phase ~= phase
			or charge.actor ~= actor
			or charge.stage ~= stage
			or not self:canAct(charge.name)
		then
			self.charging[identifier] = nil
		else
			best = math.max(best, math.clamp((os.clock() - charge.start) / charge.duration, 0.03, 1))
		end
	end
	return best
end

function Input:sendMove(movement: Vector3, sprint: boolean, protect: boolean, now: number)
	self.moveSentAt = now
	self.lastMove, self.lastSprint, self.lastProtect = movement, sprint, protect
	self.send("Move", { x = movement.X, z = movement.Z, sprint = sprint, protect = protect })
end

function Input:updateMovement(immediate: boolean?)
	local state = self.getState()
	local active = self:active()
	local screenMove = if active then self:screenMove() else Vector2.zero
	local world = self.camera:worldDirection(screenMove)
	if active then
		local aim = if self.aim.Magnitude > 0.08 then self.camera:worldDirection(self.aim) else world
		if aim.Magnitude > 0.05 then
			self.lastAim = aim
		end
	end
	local liveMovement = active
		and (
			state.phase == "Playing"
			or (state.phase == "Shootout" and state.shootout and state.shootout.side == "A")
		)
	local movement = if liveMovement then world else Vector3.zero
	local sprint = liveMovement and (self:isHeld("sprint") or self.touchSprint) == true or false
	local protect = liveMovement and (self:isHeld("protect") or self.touchProtect) == true or false
	local moving = movement.Magnitude > 0
	local wasMoving = self.lastMove.Magnitude > 0
	local stopped = wasMoving and not moving
	local flagsChanged = sprint ~= self.lastSprint or protect ~= self.lastProtect
	local changed = stopped or (movement - self.lastMove).Magnitude > 0.02 or flagsChanged
	local edge = immediate or moving ~= wasMoving or flagsChanged
	local now = os.clock()
	local elapsed = now - self.moveSentAt
	if
		(changed and (edge or elapsed >= moveInterval))
		or ((moving or sprint or protect) and elapsed >= keepAliveInterval)
	then
		self:sendMove(movement, sprint, protect, now)
	end
end

function Input:update()
	self:updateMovement()
end

return Input
