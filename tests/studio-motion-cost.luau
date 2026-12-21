-- Studio Play Solo. In a quick match, run on the server for pose cost,
-- then separately on the client for the frame intervals. Keep the 22 players.
if game:GetService("RunService"):IsClient() then
	local run = game:GetService("RunService")
	local times = {}
	local p = workspace.PleinAxeArena.Footballers
	local a = 0
	local n = 0
	for _, d in p:GetDescendants() do
		if d:IsA("Animator") then
			a += 1
			n += #d:GetPlayingAnimationTracks()
		end
	end
	for _ = 1, 360 do
		table.insert(times, run.RenderStepped:Wait() * 1000)
	end
	table.sort(times)
	return {
		n = #p:GetChildren(),
		median = times[180],
		p95 = times[342],
		p99 = times[357],
		peak = times[360],
		animators = a,
		tracks = n,
	}
end
local Shared = game.ReplicatedStorage.PleinAxe
local Config = require(Shared.Config)
local Arena = require(game.ServerScriptService.PleinAxeServer.Arena)
local list = {}
local folder = Instance.new("Folder")
for i, side in { "H", "A" } do
	for _, a in Config.newTeam(side, i, if i == 1 then 1 else -1, "4-3-3") do
		table.insert(list, Arena.spawnFootballer({ footballers = folder }, a))
	end
end
local v = Vector3.new(12, 0, 0)
local m = { stream = true, velocity = v }
local times = {}
for i = 1, 420 do
	local pos = v * (i / 60)
	local start = os.clock()
	for _, rig in list do
		Arena.pose(rig, pos, Vector3.xAxis, 12, i / 60, nil, nil, m)
	end
	if i > 30 then
		table.insert(times, 1000 * (os.clock() - start))
	end
end
table.sort(times)
folder:Destroy()
return { n = #times, players = #list, median = times[195], p95 = times[371], p99 = times[387] }
