-- Play Solo, client. Compare the rendered frames with the camera's independent viewport projection.
local g = game.Players.LocalPlayer.PlayerGui
local gui = g["RepèresJoueurs"]
local teams = workspace.PleinAxeArena.Footballers
local run = game:GetService("RunService")
local last
local con = game.ReplicatedStorage.PleinAxe.Net.State.OnClientEvent:Connect(function(s)
	last = s
end)
local results = {
	view = tostring(workspace.CurrentCamera.ViewportSize),
	controlled = 0,
	next = 0,
	maxX = 0,
	minGap = math.huge,
	maxGap = 0,
}
local function sample(name, field, id)
	local f = gui[name]
	if not f.Visible or not id then
		return
	end
	local actor = teams:FindFirstChild(id)
	local head = actor and actor:FindFirstChild("Tête")
	if not head then
		return
	end
	local point, onScreen = workspace.CurrentCamera:WorldToViewportPoint(head.Position)
	if not onScreen then
		return
	end
	local bottom = f.AbsolutePosition + f.AbsoluteSize * Vector2.new(0.5, 1) - g.PleinAxe.AbsolutePosition
	results[field] += 1
	results.maxX = math.max(results.maxX, math.abs(point.X - bottom.X))
	results.minGap = math.min(results.minGap, point.Y - bottom.Y)
	results.maxGap = math.max(results.maxGap, point.Y - bottom.Y)
end
run:BindToRenderStep("QAProjections", Enum.RenderPriority.Last.Value + 90, function()
	if not last then
		return
	end
	sample("JoueurContrôlé", "controlled", last.selected)
	sample("ProchainJoueur", "next", last.nextSelected)
end)
for _ = 1, 70 do
	run.RenderStepped:Wait()
end
run:UnbindFromRenderStep("QAProjections")
con:Disconnect()
results.ok = results.controlled > 0 and results.maxX < 1 and results.minGap > 0
if results.minGap == math.huge then
	results.minGap = nil
end
return game.HttpService:JSONEncode(results)
