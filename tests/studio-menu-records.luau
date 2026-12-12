-- Run as a temporary client LocalScript in Play Solo on a local Studio profile.
-- Use the live list and restore the old snapshot before the next render.
local player = game.Players.LocalPlayer
local client = player.PlayerScripts.PleinAxeClient
local render = game:GetService("RunService").RenderStepped
local ui = require(client.Interface)
local display
local original = ui.updateFrame
ui.updateFrame = function(self, ...)
	ui.updateFrame = original
	display = self.academyView
	return original(self, ...)
end
render:Wait()
render:Wait()
ui.updateFrame = original
assert(
	display and player.PlayerGui.PleinAxe.Menu.Ecran.Pied.Profil.Text:find("locale"),
	"Profil local Studio requis"
)
local saved = display.records
local refresh = display.onRefresh
local count = 0
local function run()
	display.onRefresh = function()
		count += 1
	end
	display:updateMenu({})
	count = 0
	local id = display.selected.id
	for _ = 1, 120 do
		display:updateMenu({})
	end
	assert(count == 0 and display.drillRecord.Text == "Aucun record", "Liste vide instable")
	display:updateMenu({ [id] = { medal = "silver", time = 6.5 } })
	assert(
		count == 1 and display.drillRecord.Text:find("Argent") and display.drillRecord.Text:find("6.5", 1, true),
		"Premier record absent"
	)
	for _ = 1, 120 do
		display:updateMenu({ [id] = { medal = "silver", time = 6.5 } })
	end
	assert(count == 1, "Actualisation superflue")
	display:updateMenu({ [id] = { medal = "silver", time = 6.3 } })
	assert(count == 2 and display.drillRecord.Text:find("6.3", 1, true), "Temps inchangé")
	display:updateMenu({ [id] = { medal = "gold", time = 6.3 } })
	assert(count == 3 and display.drillRecord.Text:find("Or"), "Médaille inchangée")
	display:updateMenu({})
	assert(
		count == 4 and display.drillRecord.Text == "Aucun record" and display.progress.Text:find("0 / 23", 1, true),
		"Ancien record toujours présent"
	)
end
local ok, result = xpcall(run, debug.traceback)
display.onRefresh = refresh
display.records = saved
display:refresh()
assert(ok, result)
return { refreshes = count, unchanged = 240 }
