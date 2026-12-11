local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Navigation = require(script.Parent.MenuNavigation)

type Device = "mouse" | "keyboard" | "gamepad" | "touch"
type Observer = (boolean, boolean, string?) -> ()

local deviceChanged = Instance.new("BindableEvent")
local Interaction = { deviceChanged = deviceChanged.Event }
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local preferred = UserInputService.PreferredInput
local device: Device = if preferred == Enum.PreferredInput.Gamepad
	then "gamepad"
	elseif preferred == Enum.PreferredInput.Touch then "touch"
	else "mouse"
local observers: { [GuiButton]: { Observer } } = {}
local hot: GuiButton?
local hotDevice: Device?
local visibilityConnections: { RBXScriptConnection } = {}
local refreshQueued = false
local function guiPointer(): Vector2
	local inset = GuiService:GetGuiInset()
	return UserInputService:GetMouseLocation() - inset
end

local pointerPosition = guiPointer()
local mouseAnchor = pointerPosition

local function report(button: GuiButton?, hovered: boolean, focused: boolean, reason: string?)
	local callbacks = if button then observers[button] else nil
	if callbacks then
		for _, callback in callbacks do
			callback(hovered, focused, reason)
		end
	end
end

local function pointerButton(): GuiButton?
	for _, gui in playerGui:GetGuiObjectsAtPosition(pointerPosition.X, pointerPosition.Y) do
		if gui:IsA("GuiButton") and observers[gui] and Navigation.isAvailable(gui) then
			return gui
		end
	end
	return nil
end

local refresh
local function queueRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	task.defer(function()
		refreshQueued = false
		refresh()
	end)
end

refresh = function()
	local selected = GuiService.SelectedObject
	local target: GuiButton?
	if device == "mouse" then
		target = pointerButton()
	elseif device ~= "touch" and selected and selected:IsA("GuiButton") and Navigation.canFocus(selected) then
		target = if observers[selected] then selected else nil
	end
	if target == hot and device == hotDevice then
		return
	end
	local old = hot
	local pointerExit = old and device == "mouse" and hotDevice == device and Navigation.isAvailable(old)
	hot, hotDevice = target, device
	for _, connection in visibilityConnections do
		connection:Disconnect()
	end
	table.clear(visibilityConnections)
	report(old, false, false, if pointerExit then "leave" else "clear")
	if not target then
		return
	end
	table.insert(visibilityConnections, target.AncestryChanged:Connect(queueRefresh))
	table.insert(visibilityConnections, target:GetPropertyChangedSignal("Selectable"):Connect(queueRefresh))
	local ancestor: Instance? = target
	while ancestor do
		if ancestor:IsA("GuiObject") then
			table.insert(visibilityConnections, ancestor:GetPropertyChangedSignal("Visible"):Connect(queueRefresh))
			table.insert(
				visibilityConnections,
				ancestor:GetPropertyChangedSignal("Interactable"):Connect(queueRefresh)
			)
		elseif ancestor:IsA("LayerCollector") then
			table.insert(visibilityConnections, ancestor:GetPropertyChangedSignal("Enabled"):Connect(queueRefresh))
			break
		end
		ancestor = ancestor.Parent
	end
	local pointer = device == "mouse"
	report(target, pointer, not pointer, if pointer then "hover" else "focus")
end

local function setDevice(nextDevice: Device)
	if device == nextDevice then
		return
	end
	device = nextDevice
	mouseAnchor = pointerPosition
	refresh()
	deviceChanged:Fire(device)
end

function Interaction.getDevice(): Device
	return device
end

function Interaction.useInput(input: InputObject)
	local kind = input.UserInputType
	if Navigation.isGamepad(kind) then
		setDevice("gamepad")
	elseif kind == Enum.UserInputType.Keyboard then
		setDevice("keyboard")
	elseif kind == Enum.UserInputType.Touch then
		setDevice("touch")
	elseif
		kind == Enum.UserInputType.MouseButton1
		or kind == Enum.UserInputType.MouseButton2
		or kind == Enum.UserInputType.MouseButton3
		or kind == Enum.UserInputType.MouseWheel
	then
		pointerPosition = guiPointer()
		setDevice("mouse")
		queueRefresh()
	end
end

function Interaction.observe(button: GuiButton, callback: Observer)
	local callbacks = observers[button]
	if not callbacks then
		callbacks = {}
		observers[button] = callbacks
		button.MouseEnter:Connect(queueRefresh)
		button.MouseLeave:Connect(queueRefresh)
		button.SelectionGained:Connect(queueRefresh)
		button.SelectionLost:Connect(queueRefresh)
		button.Destroying:Once(function()
			observers[button] = nil
			queueRefresh()
		end)
	end
	table.insert(callbacks, callback)
	local hovered = hot == button and device == "mouse"
	callback(hovered, hot == button and not hovered, nil)
	queueRefresh()
end

function Interaction.tint(
	button: GuiButton,
	property: string,
	idle: Color3,
	highlight: Color3,
	focusTint: boolean?
)
	local tween: Tween?
	local timing = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Interaction.observe(button, function(hovered, focused, reason)
		if tween then
			tween:Cancel()
			tween = nil
		end
		local color = if hovered or (focusTint and focused) then highlight else idle
		if reason == nil or reason == "clear" or GuiService.ReducedMotionEnabled then
			button[property] = color
		else
			tween = TweenService:Create(button, timing, { [property] = color })
			tween:Play()
		end
	end)
	button.Destroying:Once(function()
		if tween then
			tween:Cancel()
		end
	end)
end

GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(queueRefresh)
UserInputService.InputBegan:Connect(Interaction.useInput)
UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		pointerPosition = guiPointer()
		if device == "mouse" then
			queueRefresh()
		elseif (pointerPosition - mouseAnchor).Magnitude >= 4 then
			setDevice("mouse")
		end
	elseif
		input.UserInputType == Enum.UserInputType.MouseWheel
		or (
			(input.KeyCode == Enum.KeyCode.Thumbstick1 or input.KeyCode == Enum.KeyCode.Thumbstick2)
			and input.Position.Magnitude >= 0.6
		)
	then
		Interaction.useInput(input)
	end
end)

return Interaction
