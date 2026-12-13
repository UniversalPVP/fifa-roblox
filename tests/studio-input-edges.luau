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
		getModel = function()
			return nil
		end,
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
-- Exercise the device bindings without hardware. Simulate elapsed charge time
-- to avoid the client frame rate affecting the comparison.
local inputTypes = Enum.UserInputType
local tested = 0
local last
input.send = function(name, data)
	if name == "Action" then
		tested += 1
		last = data
	end
end
local function press(device, button, action)
	local data = { UserInputType = inputTypes[device], KeyCode = Enum.KeyCode[button] }
	for _, duration in { 0.055, 0.37 } do
		local before = tested
		input:beginInput(data, false)
		local _, charge = next(input.charging)
		assert(charge and charge.name == action, button)
		charge.start = os.clock() - duration
		input:endInput(data)
		assert(tested == before + 1 and last.name == action and not next(input.charging), device .. " " .. button)
		if duration < 0.1 then
			assert(last.power < 0.2, "Appui court")
		else
			assert(last.power > 0.43 and last.power < 0.78, "Appui long")
		end
	end
end
for _, pair in { { "ButtonA", "pass" }, { "ButtonY", "through" }, { "ButtonX", "cross" } } do
	press("Gamepad1", pair[1], pair[2])
end
for _, pair in { { "C", "pass" }, { "E", "through" }, { "Q", "cross" } } do
	press("Keyboard", pair[1], pair[2])
end
press("MouseButton2", "Unknown", "pass")
press("MouseButton3", "Unknown", "cross")
key("ButtonA", true)
state.selected = "H09"
key("ButtonA", false)
assert(tested == 16 and not next(input.charging), "Une charge ne doit pas suivre un changement de joueur")
return table.concat(log, ", ") .. " + " .. tested .. " commandes de passe et annulation au changement de joueur"
