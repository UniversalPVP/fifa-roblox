local profiler = game:GetService("ScriptProfilerService")
local player = game.Players.LocalPlayer
local data
local conn = profiler.OnNewData:Connect(function(p, raw)
	if p == player then
		data = raw
	end
end)
local count, other = 0, 0
local net = game:GetService("ReplicatedStorage").PleinAxe.Net
local log = if player
	then net.State.OnClientEvent:Connect(function(st)
		if st.phase == "Playing" then
			count += 1
		else
			other += 1
		end
	end)
	else nil
if player then
	profiler:ClientStart(player, 4000)
else
	profiler:ServerStart(4000)
end
task.wait(3)
if player then
	profiler:ClientStop(player)
	profiler:ClientRequestData(player)
else
	profiler:ServerStop()
	profiler:ServerRequestData()
end
local start = os.clock()
while not data and os.clock() - start < 2 do
	task.wait()
end
conn:Disconnect()
if log then
	log:Disconnect()
end
if not data then
	return "empty"
end
local d = profiler:DeserializeJSON(data)
local total = {}
for _, f in d.Functions do
	if f.Source and f.Source:find("PleinAxe") then
		table.insert(total, {
			name = f.Source:match("[^.]+$") .. "." .. (f.Name or "") .. "@" .. tostring(f.Line),
			us = math.round(f.TotalDuration * 1000000),
		})
	end
end
table.sort(total, function(a, b)
	return a.us > b.us
end)
while #total > 22 do
	table.remove(total)
end
return { active = count, others = other, inclusive = total, ms = d.SessionEndTime - d.SessionStartTime }
