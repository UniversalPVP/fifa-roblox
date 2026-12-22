-- Studio client. Use the actual keyboard edge handlers without sending to a live Match.
local Controls = require(game.ReplicatedStorage.PleinAxe.Controls)
local Input = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.Input)
local state = { phase = "Playing", selected = "H08", possession = "A" }
local settings = {}
local steps = {}
local function no()
	return false
end
local input = setmetatable({
	held = {},
	buttons = {},
	charging = {},
	lastMove = Vector3.zero,
	lastAim = Vector3.zero,
	moveSentAt = 0,
	lastProtect = false,
	lastSprint = false,
	stick = Vector2.zero,
	aim = Vector2.zero,
	touchStick = Vector2.zero,
	camera = {
		worldDirection = function(_, p)
			return Vector3.new(p.X, 0, -p.Y)
		end,
	},
	getState = function()
		return state
	end,
	getSettings = function()
		return settings
	end,
	navigate = no,
	skipDecision = no,
	send = function(name, d)
		assert(name == "Move", "Commande inattendue " .. name)
		table.insert(steps, { length = Vector2.new(d.x, d.z).Magnitude, sprint = d.sprint })
	end,
}, Input)
local function key(button, down, length, sprint)
	local data = { UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode[button] }
	if down then
		input:beginInput(data, false)
	else
		input:endInput(data)
	end
	assert(math.abs(input.lastMove.Magnitude - length) < 0.0001 and input.lastSprint == sprint, button)
	if length > 0 then
		assert(math.abs(input.lastAim.Magnitude - 1) < 0.0001, "La marche a réduit la visée")
	end
end
for _, layout in { "AZERTY", "QWERTY" } do
	local prefs = { layout = layout }
	local french = layout == "AZERTY"
	assert(Controls.resolve(prefs, "keyboard", Controls.letter("Z", french)) == "walk", "Marche " .. layout)
	assert(Controls.resolve(prefs, "keyboard", Controls.letter("W", french)) == "moveUp", "Avancer " .. layout)
end
key("D", true, 1, false)
key("Z", true, 0.235, false)
key("W", true, 0.235, false)
key("LeftShift", true, 1, true)
key("LeftShift", false, 0.235, false)
key("Z", false, 1, false)
key("W", false, 1, false)
key("D", false, 0, false)
settings.bindings = { keyboard = { walk = "U" } }
assert(Controls.resolve(settings, "keyboard", Controls.letter("Z")) ~= "walk", "Ancienne touche encore affectée")
key("U", true, 0, false)
key("W", true, 0.235, false)
key("U", false, 1, false)
key("W", false, 0, false)
input.stick = Vector2.new(0, 0.27)
input:updateMovement(true)
assert(math.abs(input.lastMove.Magnitude - 0.27) < 0.0001, "Amplitude du stick altérée")
return { layout = Controls.layout(settings), transmitted = steps }
