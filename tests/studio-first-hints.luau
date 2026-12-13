-- Client module test, no spoofing of actual hardware availability.
local shared = game.ReplicatedStorage.PleinAxe
local settings = require(shared.Preferences).defaults().settings
local Controls = require(shared.Controls)
local catalog = require(shared.AcademyCatalog)
local client = game.Players.LocalPlayer.PlayerScripts.PleinAxeClient
local Guide = require(client.FirstCoach)
local Touch = require(client.TouchActions)
local labels = {}
local checks = 0
for _, family in { "Xbox", "PlayStation", "keyboard", "mouse", "touch" } do
	local device = if family == "Xbox" or family == "PlayStation" then "gamepad" else family
	settings.glyphFamily = family
	local keys = {}
	for i, id in catalog.Intro do
		local d = { intro = true, lesson = id, lessonIndex = i, received = true }
		local title, tip, key = Guide.instruction(d, settings, device, false)
		assert(#title > 0 and #tip > 0 and key ~= "—" and key ~= "", family .. " " .. id)
		keys[id] = key
		checks += 1
		if device == "touch" and i < 10 then
			local buttons = Touch.resolve({ phase = "Playing", academy = d }, 0)
			local slot = (
				{ sprint = 5, short_pass = 1, through = 4, shoot = 2, switch = 1, press = 4, standing = 2 }
			)[id]
			if slot then
				assert(Touch.title(buttons, buttons[slot]) == key, id .. " : incohérence tactile")
				checks += 1
			end
		end
	end
	if device ~= "touch" then
		assert(
			keys.shoot == keys.standing
				and keys.press == (if device == "gamepad" then keys.short_pass else keys.through),
			"Contexte " .. family
		)
	end
	labels[family] = keys
end
settings.pcMode = 3
assert(Controls.assign(settings, "keyboard", "shoot", "U"))
local _, _, bound = Guide.instruction({ lesson = "standing" }, settings, "keyboard", true)
assert(bound == "U", "Le tacle suit la réattribution du tir")
return game.HttpService:JSONEncode({ checks = checks + 5, keys = labels, rebind = bound })
