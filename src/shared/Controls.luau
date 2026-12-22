local Controls = {}
-- Roblox sends US physical KeyCodes. Store and display the letters printed on the keyboard.
local UIS = game:GetService("UserInputService")
local client = game:GetService("RunService"):IsClient()
local azerty = client and UIS:GetStringForKeyCode(Enum.KeyCode.W):upper() == "Z"
local swapped = { W = "Z", Z = "W", Q = "A", A = "Q", M = "Semicolon", Semicolon = "M" }

function Controls.letter(code, french)
	local useFrench = if french == nil then azerty else french
	return if useFrench then swapped[code] or code else code
end

function Controls.layout(settings)
	if settings.layout == "AZERTY" or settings.layout == "QWERTY" then
		return settings.layout
	end
	return if azerty then "AZERTY" else "QWERTY"
end

-- Used by gameplay and by the controls preview. A binding is a pair, not two
-- independent keys. Direct defensive shortcuts can coexist with these pairs.
Controls.pcDefence =
	table.freeze({ pass = "intercept", shoot = "tackle", cross = "slide", through = "press", call = "keeper" })
Controls.padDefence = table.freeze({ pass = "press", shoot = "tackle", cross = "slide", through = "keeper" })
Controls.zones = table.freeze({ 4, 9, 14, 19, 25 })
local powers = { 1.55, 1.24, 1, 0.8, 0.64 }
function Controls.response(vector, dead, sensitivity)
	local magnitude = vector.Magnitude
	if magnitude <= dead then
		return vector * 0
	end
	local level = (math.min(1, magnitude) - dead) / (1 - dead)
	return vector.Unit * (level ^ (powers[sensitivity or 3] or 1))
end
function Controls.stick(settings, vector, move)
	local index = if move then settings.moveDeadzone else settings.aimDeadzone
	return Controls.response(vector, (Controls.zones[index or 3] or 14) / 100, settings.sensitivity)
end
function Controls.assistance(settings, action)
	if action == "shoot" or action == "lob" or action == "finesse" then
		return settings.shotAssist or settings.assist or 2
	end
	return settings.assist or 2
end

local touchLabels = {
	move = "Joystick",
	sprint = "Sprint",
	pass = "Passe",
	shoot = "Tir",
	through = "Prof.",
	cross = "Centre",
	switch = "Changer",
	tackle = "Tacle",
	slide = "Glissé",
	press = "Pressing",
	keeper = "Pressing ↑",
	finesse = "Tir ↓",
	lob = "Tir ↑",
	call = "Prof. ↑",
	protect = "Sprint ↓",
	feint = "Sprint ↔",
	clear = "Centre ↓",
}

local rows = { keyboard = {}, gamepad = {}, mouse = {} }
local byDevice = { keyboard = {}, gamepad = {}, mouse = {} }
local function add(devices, category, id, label, description, editable)
	local row =
		{ id = id, label = label, description = description, category = category, editable = editable ~= false }
	for _, device in devices do
		table.insert(rows[device], row)
		byDevice[device][id] = row
	end
end

local all, pad, keys = { "keyboard", "gamepad", "mouse" }, { "gamepad" }, { "keyboard" }
local movement, attack, defence, skills = "Déplacements", "Attaque", "Défense", "Gestes techniques"
add(keys, movement, "walk", "Marcher", "Maintiens avec une direction pour marcher à petits pas. Relâche pour courir.")
add(keys, movement, "moveUp", "Avancer", "Déplace ton joueur vers le haut de l’écran.")
add(keys, movement, "moveDown", "Reculer", "Déplace ton joueur vers le bas de l’écran.")
add(keys, movement, "moveLeft", "Aller à gauche", "Déplace ton joueur vers la gauche de l’écran.")
add(keys, movement, "moveRight", "Aller à droite", "Déplace ton joueur vers la droite de l’écran.")
add(pad, movement, "moveStick", "Déplacement", "Incline le stick pour choisir la direction et doser la foulée.")
add(
	pad,
	movement,
	"aimStick",
	"Visée directionnelle",
	"Incline doucement ou garde le stick orienté pendant que tu doses une passe, un centre ou un tir."
)
add(
	all,
	movement,
	"sprint",
	"Sprint",
	"Maintiens la commande pour accélérer. Le sprint coûte de l’endurance et allonge les touches de balle."
)
add(
	all,
	movement,
	"protect",
	"Protection / cadrage",
	"Protège le ballon ou cadre le porteur. Sur coup franc, maintiens et vise latéralement pour régler l’effet."
)

add(
	all,
	attack,
	"pass",
	"Passe au sol / pressing",
	"Appuie brièvement pour jouer près, maintiens pour viser plus loin. En défense, demande le pressing."
)
add(
	all,
	attack,
	"through",
	"Profondeur / sortie du gardien",
	"Vise devant le partenaire qui démarre. En défense, fais sortir ton gardien."
)
add(
	all,
	attack,
	"cross",
	"Centre / tacle glissé",
	"Vise un partenaire et maintiens pour allonger la passe aérienne. En défense, tacle glissé."
)
add(
	all,
	attack,
	"shoot",
	"Tir / tacle debout",
	"Maintiens puis relâche pour frapper. En défense, attaque le ballon à courte distance."
)
add(
	all,
	attack,
	"finesse",
	"Tir placé",
	"Privilégie la précision et la courbe. À la manette, maintiens le modificateur de frappe avant le tir."
)
add(
	all,
	attack,
	"lob",
	"Tir piqué",
	"Soulève le ballon au-dessus du gardien. À la manette, maintiens la touche de changement avant de tirer."
)
add(
	all,
	attack,
	"modifier",
	"Modificateur de frappe",
	"Maintiens avant le tir pour placer la balle. À la manette, ce bouton appelle aussi le pressing en défense."
)
add(
	all,
	attack,
	"call",
	"Appel de balle",
	"Déclenche un appel ou demande le ballon en carrière. Sur coup franc, change de technique de frappe."
)

add(
	all,
	defence,
	"switch",
	"Changer de joueur",
	"Sélectionne le coéquipier indiqué par le petit losange, même pendant un déplacement."
)
add(
	pad,
	defence,
	"directionSwitch",
	"Changement directionnel",
	"Sans le ballon, pousse vivement le stick vers un coéquipier puis recentre-le.",
	false
)
add(
	all,
	defence,
	"tackle",
	"Tacle debout direct",
	"Attaque le ballon à courte distance. Interviens de face ou de côté."
)
add(
	all,
	defence,
	"slide",
	"Tacle glissé direct",
	"Tends la jambe vers le ballon. Attends d’être à portée pour éviter un tacle tardif."
)
add(
	all,
	defence,
	"press",
	"Pressing d’un partenaire",
	"Concentre un partenaire sur le porteur pendant que tu couvres la passe."
)
add(
	all,
	defence,
	"keeper",
	"Sortie du gardien directe",
	"Fais fermer l’angle au gardien. Aux tirs au but, oriente sa réaction."
)
add(all, defence, "clear", "Dégagement", "Éloigne le ballon du danger avec une frappe longue.")

add(
	all,
	skills,
	"feint",
	"Feinte directionnelle",
	"Avec le ballon, vise l’avant pour feinter, un côté pour rouler, une diagonale pour enjamber, ou l’arrière pour ramener le ballon."
)
add(
	pad,
	skills,
	"skillStick",
	"Gestes au stick",
	"Avec le ballon, pousse vivement le stick, puis recentre-le avant le geste suivant.",
	false
)
add(
	pad,
	skills,
	"skillModifier",
	"Modificateur de gestes",
	"Facultatif. Si tu l’assignes, maintiens-le avant le geste. Sans lui, le stick reste disponible pour la visée sur toute sa course."
)
add(
	all,
	skills,
	"sole",
	"Arrêt semelle",
	"Arrête le ballon sous le pied, même si tu tiens une direction de déplacement."
)
add(
	all,
	skills,
	"closeDribble",
	"Conduite serrée",
	"Maintiens la protection en conduisant pour ralentir et garder le ballon près des pieds.",
	false
)
add(all, "Match", "pause", "Pause et reprise", "Ouvre la pause du match ou reprends la rencontre.")

add(
	{ "keyboard", "mouse" },
	defence,
	"intercept",
	"Interception directe",
	"Coupe la trajectoire de la passe sans tacler. Le ballon doit être à portée."
)
-- PC uses the same finger for complementary actions. Pad and touch retain their own pairs.
local pcLabels = {
	shoot = { "Tir / tacle debout", "Vise dans le but et relâche pour tirer. En défense, tacle à portée." },
	cross = {
		"Centre / tacle glissé",
		"Vise la zone de réception du centre. En défense, glisse vers le ballon.",
	},
	finesse = { "Tir placé", "Enroule la frappe pour contourner le gardien." },
	lob = { "Tir piqué", "Lève la balle au-dessus du gardien quand il sort." },
	modifier = {
		"Modificateur de frappe",
		"Maintiens avec le tir pour placer la balle ou avec le centre pour la piquer.",
	},
	feint = { "Feinte directionnelle", "Vise de côté pour rouler le ballon ou en diagonale pour l’enjamber." },
	pass = { "Passe / interception", "Dose la passe en maintenant. En défense, coupe la trajectoire du ballon." },
	through = {
		"Profondeur / pressing",
		"Vise la course d’un partenaire. Sans le ballon, envoie un coéquipier au pressing.",
	},
	call = {
		"Appel / sortie gardien",
		"Lance un appel. En défense, fais sortir le gardien. Sur coup franc, change de technique.",
	},
	protect = {
		"Dribble serré / contenir",
		"Maintiens pour conduire de près ou contenir le porteur. Sur coup franc, règle l’effet.",
	},
	switch = { "Changer de joueur", "Sans ballon, sélectionne le partenaire marqué du losange." },
}
for _, device in { "keyboard", "mouse" } do
	for i, row in rows[device] do
		local copy = pcLabels[row.id]
		if copy then
			local item = table.clone(row)
			item.label, item.description = copy[1], copy[2]
			rows[device][i], byDevice[device][row.id] = item, item
		end
	end
end

local keyboard = {
	moveUp = "W",
	walk = "Z",
	moveDown = "S",
	moveLeft = "A",
	moveRight = "D",
	pass = "C",
	shoot = "X",
	through = "E",
	cross = "Q",
	call = "R",
	protect = "F",
	sprint = "LeftShift",
	switch = "Space",
	finesse = "G",
	lob = "V",
	clear = "K",
	tackle = "B",
	slide = "N",
	press = "H",
	keeper = "T",
	intercept = "LeftControl",
	feint = "Y",
	sole = "J",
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
	keeper = "DPadUp",
	call = "DPadDown",
	sole = "ButtonR3",
	modifier = "ButtonR1",
	pause = "ButtonSelect",
}
local mouse = { pass = "MouseButton2", shoot = "MouseButton1", cross = "MouseButton3" }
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
	intercept = { "RightControl" },
	switch = { "Tab", "L" },
}
local gamepadAliases = {
	press = { "DPadRight" },
	feint = { "DPadLeft" },
	tackle = { "ButtonL3" },
}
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
	ButtonSelect = "Affichage / Pavé tactile",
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
	local row = byDevice[device] and byDevice[device][action]
	return row ~= nil and row.editable
end

local function analog(action)
	return action == "moveStick" or action == "aimStick"
end

local function validCode(device, action, code): (boolean, string?)
	if not known(device, action) then
		return false, "Commande inconnue."
	end
	if device == "gamepad" then
		if code == "ButtonStart" then
			return false, "Menu / Options est réservé au menu Roblox."
		end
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
	return true, nil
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

local function defaultCode(settings, device, action): string?
	if device == "gamepad" then
		return gamepad[action]
	end
	if device == "mouse" then
		return mouse[action]
	end
	if device == "keyboard" then
		if Controls.layout(settings) == "AZERTY" then
			if action == "walk" then
				return "W"
			elseif action == "moveUp" then
				return "Z"
			elseif action == "moveLeft" then
				return "Q"
			elseif action == "cross" then
				return "A"
			end
		end
		return keyboard[action]
	end
	return nil
end

function Controls.get(settings, device: string, action: string): string?
	local custom = override(settings, device, action)
	if custom ~= nil then
		return if custom == false then nil else custom
	end
	local code = defaultCode(settings, device, action)
	local profile = settings.bindings and settings.bindings[device]
	if code and profile then
		for _, assigned in profile do
			if assigned == code then
				if analog(action) then
					return if code == "Thumbstick1" then "Thumbstick2" else "Thumbstick1"
				end
				return nil
			end
		end
	end
	return code
end

local gamepadChords = {
	finesse = { "modifier", "shoot" },
	lob = { "switch", "shoot" },
	press = { "modifier" },
}

function Controls.usesChord(settings, device: string, action: string): boolean
	return device == "gamepad" and gamepadChords[action] ~= nil and override(settings, device, action) == nil
end

function Controls.glyphs(settings, device: string, action: string): (string?, string?, string?)
	if action == "closeDribble" then
		return Controls.glyphs(settings, device, "protect")
	elseif action == "directionSwitch" then
		return Controls.get(settings, device, "aimStick")
	elseif action == "celebrate" then
		return Controls.get(settings, device, "sole") or Controls.get(settings, device, "shoot")
	end
	local code = Controls.get(settings, device, action)
	if not code then
		if device == "gamepad" and override(settings, device, action) == nil then
			if action == "skillStick" or action == "feint" then
				local stick = Controls.get(settings, device, "aimStick")
				local modifier = Controls.get(settings, device, "skillModifier")
				if modifier and stick then
					return modifier, stick, "+"
				end
				return stick
			end
			if Controls.usesChord(settings, device, action) then
				local chord = gamepadChords[action]
				local modifier = Controls.get(settings, device, chord[1])
				local shot = if chord[2] then Controls.get(settings, device, chord[2]) else nil
				if modifier and shot then
					return modifier, shot, "+"
				elseif modifier and not chord[2] then
					return modifier
				end
			end
		end
		local aliases = if device == "gamepad"
			then gamepadAliases
			elseif device == "keyboard" then keyboardAliases
			else {}
		for _, alias in aliases[action] or {} do
			if Controls.resolve(settings, device, alias) == action then
				return alias
			end
		end
		return nil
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
		local touchAction = if action == "closeDribble"
			then "protect"
			elseif action == "celebrate" then "feint"
			else action
		return touchLabels[touchAction] or "—"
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
		if row.editable and Controls.get(settings, device, row.id) == code then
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
	return nil
end

function Controls.assign(settings, device: string, action: string, code: string): (boolean, string?)
	local valid, problem = validCode(device, action, code)
	if not valid then
		return false, problem
	end
	local previous = Controls.get(settings, device, action)
	local profile = profileFor(settings, device)
	if previous == code then
		profile[action] = code
		return true, nil
	end
	for _, row in rows[device] do
		if row.editable and row.id ~= action and Controls.get(settings, device, row.id) == code then
			profile[row.id] = previous or false
			break
		end
	end
	profile[action] = code
	return true, nil
end

function Controls.restoreProfile(settings, device: string, profile)
	local restored, claimed = {}, {}
	for _, row in rows[device] or {} do
		local code = profile[row.id]
		if code == false and row.editable and not analog(row.id) then
			restored[row.id] = false
		elseif
			type(code) == "string"
			and #code <= 32
			and not claimed[code]
			and validCode(device, row.id, code)
		then
			restored[row.id], claimed[code] = code, true
		end
	end
	if next(restored) ~= nil then
		settings.bindings[device] = restored
	end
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
