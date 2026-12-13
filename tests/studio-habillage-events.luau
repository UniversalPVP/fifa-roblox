-- Client, Play Solo. Render uncommon contexts in disposable HUDs, without changing the match.
local player = game.Players.LocalPlayer
local modules = player.PlayerScripts.PleinAxeClient
local config = require(game.ReplicatedStorage.PleinAxe.Config)
local air = require(modules.OnAir)
local root = Instance.new("ScreenGui")
root.Name = "TestHabillage"
root.IgnoreGuiInset = true
root.Parent = player.PlayerGui
local function noAction() end
local hud = require(modules.MatchHud).new(root, 11, noAction)
local scene = require(modules.MatchSceneView).new(player.PlayerGui, config, noAction)
local function check()
	local view = workspace.CurrentCamera.ViewportSize
	local state =
		{ home = 3, away = 4, clock = 7201, half = 4, addedTime = 240, score = { 11, 12 }, phase = "Playing" }
	local result = { viewport = tostring(view), checks = 0, issues = {} }
	hud:resize(view)
	hud.root.Visible = true
	local function verify(context, parent)
		task.wait(0.23)
		for _, label in parent:GetDescendants() do
			if not label:IsA("TextLabel") or label.Text == "" then
				continue
			end
			local visible = true
			local current = label
			while current:IsA("GuiObject") do
				visible = visible and current.Visible
				current = current.Parent
			end
			if not visible then
				continue
			end
			result.checks += 1
			if not label.TextFits then
				table.insert(result.issues, context .. "/" .. label.Name)
			end
		end
	end
	local function score()
		hud:updateScore(
			state,
			state.score,
			config.Clubs[3],
			config.Clubs[4],
			config.Clubs[3].color,
			config.Clubs[4].color
		)
	end
	score()
	assert(
		hud.period.Text == "P2" and hud.clock.Text == "120:01" and hud.addedText.Text == "+4",
		"Horloge de prolongation"
	)
	assert(air.minute(7201, 4) == "120+1′", "Minute du but en temps additionnel")
	verify("prolongation", hud.ticker)
	local attempts = { true, true, false, true, false, true }
	state.phase = "Shootout"
	state.shootout = { stage = "Aim", score = { 4, 4 }, attempts = { attempts, attempts }, seconds = 8 }
	score()
	assert(
		hud.period.Text == "TÀB" and hud.shootoutStrip.Visible and not hud.added.Visible,
		"Transition vers les tirs au but"
	)
	verify("séance", hud.ticker)
	hud.root.Visible = false
	state.shootout = nil
	local change = { outName = "Ismaël Dorval", inName = "Noé Lavène" }
	for n, kind in { "Substitution", "Goal", "Miss", "Fulltime" } do
		state.scene = {
			id = n,
			kind = kind,
			changes = { change, change },
			displayName = "Ismaël Dorval",
			side = "A",
			skippable = true,
		}
		state.phase = kind
		scene:present(state)
		scene:update(view, {})
		verify(kind, scene.gui)
	end
	return result
end
local ok, result = pcall(check)
root:Destroy()
scene.gui:Destroy()
assert(ok, tostring(result))
return game.HttpService:JSONEncode(result)
