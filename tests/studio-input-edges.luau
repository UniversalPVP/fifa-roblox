-- Studio Client. Feed button edges through Input without adding persistent connections.
local Input = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.Input)
local state = { phase = "Playing", selected = "H11", possession = "A" }
local log = {}
local function no()
	return false
end
local input = setmetatable({
	held = {},
	buttons = {},
	charging = {},
	stick = Vector2.zero,
	aim = Vector2.zero,
	touchStick = Vector2.zero,
	lastAim = Vector3.zero,
	camera = {
		worldDirection = function(_, p)
			return Vector3.new(p.X, 0, -p.Y)
		end,
	},
	getState = function()
		return state
	end,
	getSettings = function()
		return {}
	end,
	navigate = no,
	skipDecision = no,
	send = function(name, info)
		if name == "Action" then
			table.insert(log, info.name)
		end
	end,
}, Input)
local function key(button, down)
	local data = { UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode[button] }
	if down then
		input:beginInput(data, false)
	else
		input:endInput(data)
	end
end
key("ButtonL1", true)
assert(log[1] == "switch", "LB doit changer de joueur dès la pression en défense")
key("ButtonB", true)
key("ButtonB", false)
key("ButtonL1", false)
assert(#log == 2 and log[2] == "tackle", "Un seul changement, suivi du tacle")
state.possession = "H"
key("ButtonL1", true)
key("ButtonB", true)
key("ButtonB", false)
key("ButtonL1", false)
assert(#log == 3 and log[3] == "lob", "Préserver le lob en attaque")
key("ButtonL1", true)
key("ButtonL1", false)
assert(#log == 4 and log[4] == "switch", "Appui bref en attaque")
return table.concat(log, ", ")
