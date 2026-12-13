local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("PleinAxe")
local Constants = require(Shared:WaitForChild("Constants"))
local Controls = require(Shared:WaitForChild("Controls"))
local Math = require(Shared:WaitForChild("FieldMath"))
local CareerControls = require(script.Parent.CareerControls)

local Pointer = require(script.Parent.PointerAim)
local PC = Constants.Desktop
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
	intercept = true,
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
local pcDefence = { pass = "intercept", shoot = "tackle", cross = "slide", through = "press", call = "keeper" }
local function desktop(device)
	return device == "mouse" or device == "keyboard"
end
local function useCursor(settings)
	return (settings.pcMode or PC.Hybrid) ~= PC.Keys and UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end
local function against(state)
	return (state.possession or state.lastSide) == "A"
end
local function validCharge(charge, state)
	return charge.turn == nil or charge.turn == state.controlTurn
end
local function pressure(charge)
	local ratio = math.clamp((os.clock() - charge.start) / charge.duration, 0, 1)
	return 0.12 + 0.88 * ratio ^ 1.16
end
local penaltyShots = { shoot = true, finesse = true, lob = true }
local penaltySaves = { keeper = true, tackle = true, slide = true }
local techniques = {
	{ name = "Straight", shot = "shoot" },
	{ name = "Curl", shot = "finesse" },
	{ name = "Drive", shot = "shoot" },
	{ name = "Chip", shot = "lob" },
}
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

local function aimingContext(state)
	local restart = state.restart
	if restart and restart.ready and restart.canTake and restart.aim and state.phase == restart.kind then
		return "reprise/" .. tostring(restart.id),
			restart.kind,
			restart.aim.facing,
			restart.aim.runup or restart.aim.windup
	end
	local shootout = state.shootout
	if state.phase == "Shootout" and shootout and shootout.side == "H" and shootout.stage == "Aim" then
		return "séance", "Penalty", Vector3.xAxis, shootout.runup
	end
	return nil
end

local function defendingPenalty(state): boolean
	local restart = state.restart
	return (
		state.phase == "Penalty"
		and restart
		and restart.ready
		and restart.aim
		and restart.aim.defending == true
	)
		or (state.phase == "Playing" and state.penaltyFlight and state.penaltyFlight.defending == true)
		or false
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
	if self.resetTouch then
		self.resetTouch()
	end
	self.lastAim = Vector3.zero
	self.cursorArmed = false
	self.pointerPoint = nil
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
	if defendingPenalty(state) then
		return state.phase == "Playing" and penaltySaves[name] == true
	end
	if setPieces[state.phase] then
		local restart = state.restart
		if not restart or not (restart.canTake and restart.ready) then
			return false
		end
		if restart.aim and (restart.aim.runup or restart.aim.windup) then
			return false
		end
		return if state.phase == "Penalty" then penaltyShots[name] == true else chargeTime[name] ~= nil
	end
	if state.phase == "Shootout" then
		local shootout = state.shootout
		return shootout ~= nil
			and (
				(
					shootout.side == "H"
					and shootout.stage == "Aim"
					and not shootout.runup
					and penaltyShots[name] == true
				) or (shootout.side == "A" and shootout.stage == "Flight" and penaltySaves[name] == true)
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
	if self.pointerDirection then
		return self.pointerDirection
	end
	local aim = self:rawAim()
	return if aim.Magnitude > 0.05 then aim else self.lastAim
end

function Input:aimingPiece()
	local state = self.getState()
	local id, phase, facing, locked = aimingContext(state)
	if not id then
		if state.phase ~= "Paused" then
			self.pieceAim = nil
		end
		return nil
	end
	local piece = self.pieceAim
	if not piece or piece.id ~= id then
		piece = { id = id, phase = phase, facing = facing, lateral = 0, technique = 1 }
		self.pieceAim = piece
	end
	piece.locked = locked
	return piece
end

local function pieceDirection(piece): Vector3
	if piece.phase == "FreeKick" then
		return Math.freeKickAim(piece.facing, piece.lateral)
	end
	local right = Vector3.new(-piece.facing.Z, 0, piece.facing.X)
	return right * piece.lateral
end

local function pieceSpin(piece, technique): number
	return piece.spin or (if technique == "Curl" then 0.65 else 0)
end

function Input:cycleSetPieceTechnique(step: number?): boolean
	local piece = self:aimingPiece()
	if not piece or piece.phase ~= "FreeKick" then
		return false
	end
	if not piece.locked and self:active() then
		local direction = step or (if self:isHeld("protect") or self.touchProtect then -1 else 1)
		piece.technique = (piece.technique + direction - 1) % #techniques + 1
	end
	return true
end

function Input:adjustSetPieceSpin(delta: number)
	local piece = self:aimingPiece()
	if piece and piece.phase == "FreeKick" and not piece.locked and self:active() then
		piece.spin = math.clamp(pieceSpin(piece, techniques[piece.technique].name) + delta, -1, 1)
	end
end

function Input:setPiecePreview()
	local piece = self:aimingPiece()
	if not piece then
		return nil
	end
	if piece.locked and piece.release then
		return piece.release
	end
	local technique = techniques[piece.technique].name
	local shot = "shoot"
	for _, charge in self.charging do
		technique, shot = charge.technique or technique, charge.name
		break
	end
	return {
		direction = pieceDirection(piece),
		power = self:power(),
		spin = pieceSpin(piece, technique),
		technique = technique,
		kind = shot,
	}
end

function Input:updateSetPiece(dt: number)
	local piece = self:aimingPiece()
	if not piece or piece.locked or not self:active() then
		return
	end
	local viewAim = if self.aim.Magnitude > 0.08 then self.aim else self:screenMove()
	local lateral = viewAim.X
	local tuning = Constants.SetPiece
	if
		piece.phase == "FreeKick"
		and (self:isHeld("protect") or self.touchProtect)
		and math.abs(lateral) > 0.05
	then
		self:adjustSetPieceSpin(lateral * dt * tuning.SpinRate)
	elseif useCursor(self.getSettings()) then
		local ball = self.camera:getBall()
		if ball then
			piece.lateral = Pointer.piece(piece, ball, UIS:GetMouseLocation()) or piece.lateral
		end
	elseif math.abs(lateral) > 0.05 then
		piece.lateral = math.clamp(piece.lateral + lateral * dt * tuning.AimRate, -1, 1)
	end
end

function Input:context(name: string, device: string?, source): string
	local state = self.getState()
	if state.phase == "Goal" and (name == "shoot" or name == "feint" or name == "sole") then
		return "celebrate"
	end
	if
		defendingPenalty(state) or (state.phase == "Shootout" and state.shootout and state.shootout.side == "A")
	then
		return if name == "shoot" or name == "pass" or name == "through" or name == "cross" then "keeper" else name
	end
	-- TouchPad has already resolved the slot using the snapshot at finger down.
	if device == "touch" then
		return name
	end
	if state.phase == "Playing" and desktop(device) and against(state) then
		return pcDefence[name] or name
	elseif state.phase == "Playing" and state.possession == "A" then
		return defending[name] or name
	end
	local request = CareerControls.byBinding[name]
	if request and CareerControls.available(state) then
		return request.action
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

function Input:action(name: string, power: number, pointer, wanted: Vector3?, technique: string?)
	if name == "sole" then
		name, wanted = "feint", Vector3.zero
	end
	if not self:canAct(name) then
		return
	end
	local piece = self:aimingPiece()
	local aim = wanted or (if piece then pieceDirection(piece) else self:rawAim())
	local settings, state = self.getSettings(), self.getState()
	local assist = settings.assist or 2
	local point
	if
		pointer
		and not wanted
		and (not piece or (piece.phase == "FreeKick" and Constants.Passing.Range[name]))
		and useCursor(settings)
		and (chargeTime[name] or name == "feint" or name == "slide" or name == "tackle")
	then
		local hit, axis = Pointer.resolve(self.camera, state, pointer, name, assist)
		if hit then
			aim = axis
			if chargeTime[name] then
				point = hit
			end
		end
	end
	if
		aim.Magnitude < 0.05
		and not piece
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
	local spin = if piece and technique then pieceSpin(piece, technique) else nil
	if piece and penaltyShots[name] then
		piece.release = { direction = aim, power = power, technique = technique, spin = spin or 0, kind = name }
	end
	self.send("Action", {
		name = name,
		cursor = point,
		actor = state.selected,
		turn = if state.phase == "Playing" then state.controlTurn else nil,
		phase = state.phase,
		power = power,
		x = aim.X,
		z = aim.Z,
		assist = assist,
		curve = spin,
		style = if technique == "Drive" then "Drive" else nil,
	})
end

function Input:begin(name: string, identifier, pointer, device: string?, source)
	if name == "call" and self:cycleSetPieceTechnique() then
		return
	end
	local pc = desktop(device)
	if pc and name == "switch" and self.getState().ownerId == self.getState().selected then
		return
	end
	name = self:context(name, device, source)
	if not self:canAct(name) then
		return
	end
	local duration = chargeTime[name]
	if duration then
		local state = self.getState()
		if state.phase == "Playing" then
			duration = Constants.Passing.ChargeTime[name] or duration
		end
		local piece = self:aimingPiece()
		if piece and next(self.charging) then
			return
		end
		local technique
		if piece and piece.phase == "FreeKick" and penaltyShots[name] then
			local selected = techniques[piece.technique]
			technique = if name == "finesse" then "Curl" elseif name == "lob" then "Chip" else selected.name
			if name == "shoot" then
				name = selected.shot
			end
		end
		local phase, actor, stage = chargeContext(self.getState())
		self.charging[identifier] = {
			desktop = pc,
			turn = if state.phase == "Playing" then state.controlTurn else nil,
			name = name,
			start = os.clock(),
			duration = duration,
			pointer = pointer,
			phase = phase,
			actor = actor,
			stage = stage,
			technique = technique,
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
	if
		not validCharge(charge, self.getState())
		or charge.phase ~= phase
		or charge.actor ~= actor
		or charge.stage ~= stage
	then
		return
	end
	local power = if charge.desktop
		then pressure(charge)
		else math.clamp((os.clock() - charge.start) / charge.duration, 0.16, 1)
	if charge.desktop and useCursor(self.getSettings()) then
		pointer = UIS:GetMouseLocation()
	end
	self:action(charge.name, power, pointer or charge.pointer, nil, charge.technique)
end

function Input:beginInput(input, processed)
	if self.launchLocked or GuiService.MenuIsOpen then
		return
	end
	local device = deviceFor(input)
	local code = input.KeyCode
	local printed = if device == "keyboard" then Controls.letter(code.Name) else code.Name
	local capture = self.capture
	if capture then
		if code == key.Escape then
			self:cancelRebind()
		elseif code == key.Delete then
			self:completeRebind(code.Name, true)
		elseif device == "gamepad" and code == key.ButtonB then
			capture.cancelPad = os.clock()
		elseif device == capture.device and capture.action ~= "moveStick" and capture.action ~= "aimStick" then
			self:completeRebind(if device == "mouse" then input.UserInputType.Name else printed)
		end
		return
	end
	if UIS:GetFocusedTextBox() or self.navigate(input, processed) then
		return
	end
	if (code == key.Return or code == key.KeypadEnter or code == key.ButtonB) and self.skipDecision(code) then
		return
	end
	local settings = self.getSettings()
	local binding = if device == "mouse" then input.UserInputType.Name else printed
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
	if not name or (device == "mouse" and settings.pcMode == PC.Keys) then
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
		-- LB is a lob modifier only in attack. In defence use the press edge.
		if
			state.phase == "Playing"
			and state.possession == "A"
			and not state.academy
			and self:canAct("switch")
		then
			self.switchTap = nil
			self:action("switch", 0, nil, Vector3.zero)
		else
			self.switchTap =
				{ source = source, start = os.clock(), phase = state.phase, selected = state.selected }
		end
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
		local pointer = if desktop(device) and useCursor(settings) then UIS:GetMouseLocation() else nil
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
	if input.UserInputType == kind.MouseMovement and self.getState().phase == "Playing" then
		self.cursorArmed = true
	end
	if self.launchLocked then
		return
	end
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
			not validCharge(charge, self.getState())
			or charge.phase ~= phase
			or charge.actor ~= actor
			or charge.stage ~= stage
			or not self:canAct(charge.name)
		then
			self.charging[identifier] = nil
		else
			best = math.max(
				best,
				if charge.desktop
					then pressure(charge)
					else math.clamp((os.clock() - charge.start) / charge.duration, 0.03, 1)
			)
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
	self.pointerPoint, self.pointerDirection, self.pointerKind = nil, nil, nil
	local settings = self.getSettings()
	if
		active
		and (state.phase == "Playing" or state.restart and state.restart.ready and state.restart.canTake)
		and not self:aimingPiece()
		and useCursor(settings)
		and not state.penaltyFlight
	then
		local screen = UIS:GetMouseLocation()
		local action
		for _, charge in self.charging do
			if charge.desktop then
				action = charge.name
				break
			end
		end
		if action or settings.pcMode == PC.Mouse or state.ownerId == state.selected then
			local point, axis, hit, origin =
				Pointer.resolve(self.camera, state, screen, action, settings.assist or 2)
			if point then
				self.pointerDirection = axis
				if action then
					self.pointerPoint, self.pointerKind = point, hit
				end
				if
					settings.pcMode == PC.Mouse
					and self.cursorArmed
					and screenMove.Magnitude == 0
					and state.phase == "Playing"
				then
					world = Pointer.move(
						if action then Pointer.project(workspace.CurrentCamera, screen) or point else point,
						origin
					)
				end
			end
		end
	elseif not active then
		self.cursorArmed = false
	end
	if active then
		local aim = if self.aim.Magnitude > 0.08 then self.camera:worldDirection(self.aim) else world
		if aim.Magnitude > 0.05 then
			self.lastAim = aim
		end
	end
	local liveMovement = active
		and (
			state.phase == "Playing"
			or defendingPenalty(state)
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
	local edge = immediate
		or moving ~= wasMoving
		or flagsChanged
		or (moving and wasMoving and movement:Dot(self.lastMove) < 0)
	local now = os.clock()
	local elapsed = now - self.moveSentAt
	if
		(changed and (edge or elapsed >= moveInterval))
		or ((moving or sprint or protect) and elapsed >= keepAliveInterval)
	then
		self:sendMove(movement, sprint, protect, now)
	end
end

function Input:update(dt: number)
	if self.launchLocked then
		return
	end
	self:updateSetPiece(math.min(dt or 0, 0.08))
	self:updateMovement()
end

return Input
