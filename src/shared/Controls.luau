local Controls = {}

Controls.TouchPages = {
	{
		{ "Passe", "pass" },
		{ "Tir", "shoot" },
		{ "Changer", "switch" },
		{ "Profond.", "through" },
		{ "Centre", "cross" },
		{ "Tacle", "tackle" },
	},
	{
		{ "Placé", "finesse" },
		{ "Piqué", "lob" },
		{ "Glissé", "slide" },
		{ "Pressing", "press" },
		{ "Gardien", "keeper" },
		{ "Feinte", "feint" },
	},
	{ { "Appel", "call" }, { "Protéger", "protect" } },
}
local touchLabels = { move = "Joystick", sprint = "Sprint" }
local touchPages = {}
for page, buttons in Controls.TouchPages do
	for _, spec in buttons do
		touchLabels[spec[2]], touchPages[spec[2]] = spec[1], page
	end
end

function Controls.touchPage(action: string): number?
	return touchPages[action]
end

local keyboardRows = {
	{ id = "moveUp", label = "Avancer" },
	{ id = "moveDown", label = "Reculer" },
	{ id = "moveLeft", label = "Aller à gauche" },
	{ id = "moveRight", label = "Aller à droite" },
}
local gamepadRows = {
	{ id = "moveStick", label = "Déplacement" },
	{ id = "aimStick", label = "Visée directionnelle" },
}
local buttonRows = {
	{ id = "pass", label = "Passe courte / pressing" },
	{ id = "shoot", label = "Tir / tacle debout" },
	{ id = "through", label = "Passe en profondeur / sortie du gardien" },
	{ id = "cross", label = "Centre / tacle glissé" },
	{ id = "sprint", label = "Sprint" },
	{ id = "switch", label = "Changement de joueur" },
	{ id = "protect", label = "Protection / déplacement défensif" },
	{ id = "finesse", label = "Tir placé" },
	{ id = "lob", label = "Tir piqué" },
	{ id = "clear", label = "Dégagement" },
	{ id = "tackle", label = "Tacle debout direct" },
	{ id = "slide", label = "Tacle glissé direct" },
	{ id = "press", label = "Pressing direct" },
	{ id = "keeper", label = "Gardien direct" },
	{ id = "call", label = "Appel de balle" },
	{ id = "feint", label = "Feinte" },
	{ id = "modifier", label = "Modificateur de frappe" },
	{ id = "pause", label = "Pause et reprise" },
}
for _, row in buttonRows do
	table.insert(keyboardRows, row)
	table.insert(gamepadRows, row)
end

local mouseRows = {}
local keyboardOnly = { sprint = true, switch = true, protect = true, modifier = true, pause = true }
for _, row in buttonRows do
	if not keyboardOnly[row.id] then
		table.insert(mouseRows, row)
	end
end
local rows = { keyboard = keyboardRows, gamepad = gamepadRows, mouse = mouseRows }
local keyboard = {
	moveUp = "W",
	moveDown = "S",
	moveLeft = "A",
	moveRight = "D",
	pass = "E",
	shoot = "Space",
	through = "R",
	cross = "F",
	sprint = "LeftShift",
	switch = "Tab",
	protect = "LeftControl",
	finesse = "X",
	lob = "C",
	clear = "K",
	tackle = "V",
	slide = "B",
	press = "H",
	keeper = "T",
	call = "G",
	feint = "Y",
	modifier = "LeftAlt",
	pause = "P",
}
local gamepad = {
	moveStick = "Thumbstick1",
	aimStick = "Thumbstick2",
	pass = "ButtonA",
	shoot = "ButtonB",
	through = "ButtonY",
	cross = "ButtonX",
	sprint = "ButtonR2",
	switch = "ButtonL1",
	protect = "ButtonL2",
	tackle = "ButtonL3",
	slide = "ButtonR3",
	press = "DPadRight",
	keeper = "DPadUp",
	call = "DPadDown",
	feint = "DPadLeft",
	modifier = "ButtonR1",
	pause = "ButtonStart",
}
local mouse = { pass = "MouseButton2", shoot = "MouseButton1" }
local mouseLabels = {
	MouseButton1 = "Clic gauche",
	MouseButton2 = "Clic droit",
	MouseButton3 = "Clic molette",
}
local keyboardAliases = {
	moveUp = { "Up" },
	moveDown = { "Down" },
	moveLeft = { "Left" },
	moveRight = { "Right" },
	sprint = { "RightShift" },
	protect = { "RightControl" },
	switch = { "L" },
}
local gamepadAliases = { pause = { "ButtonSelect" } }
local padLabels = {
	ButtonA = "A / Croix",
	ButtonB = "B / Rond",
	ButtonX = "X / Carré",
	ButtonY = "Y / Triangle",
	ButtonL1 = "LB / L1",
	ButtonL2 = "LT / L2",
	ButtonL3 = "LS / L3",
	ButtonR1 = "RB / R1",
	ButtonR2 = "RT / R2",
	ButtonR3 = "RS / R3",
	ButtonStart = "Menu / Options",
	ButtonSelect = "Affichage / Create",
	DPadLeft = "Croix gauche",
	DPadRight = "Croix droite",
	DPadUp = "Croix haut",
	DPadDown = "Croix bas",
	Thumbstick1 = "Stick gauche",
	Thumbstick2 = "Stick droit",
}
local keyLabels = {
	Space = "Espace",
	Tab = "Tabulation",
	LeftShift = "Maj gauche",
	RightShift = "Maj droite",
	LeftControl = "Ctrl gauche",
	RightControl = "Ctrl droit",
	LeftAlt = "Alt gauche",
	RightAlt = "Alt droit",
	Return = "Entrée",
	Backspace = "Retour arrière",
	Up = "Flèche haut",
	Down = "Flèche bas",
	Left = "Flèche gauche",
	Right = "Flèche droite",
}
local keyCodes = {}
for _, item in Enum.KeyCode:GetEnumItems() do
	keyCodes[item.Name] = true
end

local function known(device, action)
	for _, row in rows[device] or {} do
		if row.id == action then
			return true
		end
	end
	return false
end

local function analog(action)
	return action == "moveStick" or action == "aimStick"
end

local function override(settings, device, action)
	local bindings = settings.bindings
	local profile = bindings and bindings[device]
	return if profile then profile[action] else nil
end

local function profileFor(settings, device)
	settings.bindings = settings.bindings or {}
	settings.bindings[device] = settings.bindings[device] or {}
	return settings.bindings[device]
end

function Controls.actions(device: string)
	return rows[device] or {}
end

function Controls.get(settings, device: string, action: string): string?
	local custom = override(settings, device, action)
	if custom ~= nil then
		return if custom == false then nil else custom
	end
	if device == "gamepad" then
		return gamepad[action]
	end
	if device == "mouse" then
		return mouse[action]
	end
	if device == "keyboard" then
		if settings.layout == "AZERTY" then
			if action == "moveUp" then
				return "Z"
			elseif action == "moveLeft" then
				return "Q"
			end
		end
		return keyboard[action]
	end
	return nil
end

function Controls.glyphs(settings, device: string, action: string): (string?, string?, string?)
	local code = Controls.get(settings, device, action)
	if not code then
		if
			device == "gamepad"
			and override(settings, device, action) == nil
			and (action == "finesse" or action == "lob")
		then
			local modifier = Controls.get(settings, device, "modifier")
			local shot = Controls.get(settings, device, if action == "finesse" then "shoot" else "cross")
			if modifier and shot then
				return modifier, shot, "+"
			end
		end
		return nil
	end
	if device == "keyboard" and settings.layout == "Auto" and override(settings, device, action) == nil then
		local alternate = if action == "moveUp" then "Z" elseif action == "moveLeft" then "Q" else nil
		if alternate and Controls.resolve(settings, device, alternate) == action then
			return alternate, code, "/"
		end
	end
	return code
end

function Controls.codeLabel(device: string, code: string): string
	return (
		if device == "gamepad"
			then padLabels[code]
			elseif device == "mouse" then mouseLabels[code]
			else keyLabels[code]
	) or code
end

function Controls.label(settings, device: string, action: string): string
	if device == "touch" then
		return touchLabels[action] or "—"
	end
	local code, alternate, separator = Controls.glyphs(settings, device, action)
	if not code then
		return "—"
	end
	local caption = Controls.codeLabel(device, code)
	return if alternate
		then caption .. " " .. separator .. " " .. Controls.codeLabel(device, alternate)
		else caption
end

function Controls.resolve(settings, device: string, code: string): string?
	for _, row in rows[device] or {} do
		if Controls.get(settings, device, row.id) == code then
			return row.id
		end
	end
	local aliases = if device == "gamepad"
		then gamepadAliases
		elseif device == "keyboard" then keyboardAliases
		else {}
	for action, codes in aliases do
		if override(settings, device, action) == nil and table.find(codes, code) then
			return action
		end
	end
	if device == "keyboard" and (settings.layout == "Auto" or settings.layout == nil) then
		local action = if code == "Q" then "moveLeft" elseif code == "Z" then "moveUp" else nil
		if action and override(settings, device, action) == nil then
			return action
		end
	end
	return nil
end

function Controls.assign(settings, device: string, action: string, code: string): (boolean, string?)
	if not known(device, action) then
		return false, "Commande inconnue."
	end
	if device == "gamepad" then
		if not padLabels[code] then
			return false, "Utilise une touche de la manette."
		end
		if analog(action) ~= (code == "Thumbstick1" or code == "Thumbstick2") then
			return false, if analog(action) then "Incline un stick." else "Appuie sur un bouton."
		end
	elseif device == "mouse" then
		if not mouseLabels[code] then
			return false, "Clique avec un bouton de la souris."
		end
	elseif code == "Unknown" or code == "Escape" or padLabels[code] or not keyCodes[code] then
		return false, "Choisis une autre touche."
	end
	local previous = Controls.get(settings, device, action)
	if previous == code then
		return true, nil
	end
	local profile = profileFor(settings, device)
	for _, row in rows[device] do
		if row.id ~= action and Controls.get(settings, device, row.id) == code then
			profile[row.id] = previous or false
			break
		end
	end
	profile[action] = code
	return true, nil
end

function Controls.unassign(settings, device: string, action: string): (boolean, string?)
	if not known(device, action) or analog(action) then
		return false, "Cette commande doit rester assignée."
	end
	profileFor(settings, device)[action] = false
	return true, nil
end

function Controls.reset(settings, device: string?)
	if device and rows[device] then
		profileFor(settings, device)
		settings.bindings[device] = nil
	elseif not device then
		settings.bindings = nil
	end
end

function Controls.preset(settings, layout: string): boolean
	if layout ~= "AZERTY" and layout ~= "QWERTY" and layout ~= "Auto" then
		return false
	end
	settings.layout = layout
	Controls.reset(settings, "keyboard")
	return true
end

return Controls
