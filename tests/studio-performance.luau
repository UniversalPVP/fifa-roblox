-- Run from Studio (client) once the camera and venue have settled, without a recorder or profilers.
local stats = game:GetService("Stats")
local run = game:GetService("RunService")
local net = game:GetService("ReplicatedStorage").PleinAxe.Net
local seconds = 10
local function round(n)
	return math.round(n * 1000) / 1000
end
local function summary(values)
	table.sort(values)
	local size, sum = #values, 0
	for _, v in values do
		sum += v
	end
	return {
		mean = round(sum / size),
		median = round(values[math.ceil(size * 0.5)]),
		p95 = round(values[math.ceil(size * 0.95)]),
		p99 = round(values[math.ceil(size * 0.99)]),
		max = round(values[size]),
	}
end
local keys = {
	"RenderCPUFrameTime",
	"RenderGPUFrameTime",
	"HeartbeatTime",
	"PhysicsStepTime",
	"SceneDrawcallCount",
	"SceneTriangleCount",
	"ShadowsDrawcallCount",
	"ShadowsTriangleCount",
	"UI2DDrawcallCount",
	"UI3DDrawcallCount",
	"DataReceiveKbps",
	"DataSendKbps",
	"ContactsCount",
	"MovingPrimitivesCount",
	"PrimitivesCount",
	"InstanceCount",
}
local samples, phases, frames = {}, {}, {}
for _, name in keys do
	samples[name] = {}
end
local count, over20, over33, elapsed = 0, 0, 0, 0
local conn = net.State.OnClientEvent:Connect(function(state)
	count += 1
	phases[state.phase] = (phases[state.phase] or 0) + 1
end)
local initial = stats:GetTotalMemoryUsageMb()
run.PreRender:Wait()
repeat
	local dt = run.PreRender:Wait()
	elapsed += dt
	table.insert(frames, dt * 1000)
	if dt > 0.020 then
		over20 += 1
	end
	if dt > 1 / 30 then
		over33 += 1
	end
	if #frames % 6 == 1 then
		for i, name in keys do
			table.insert(samples[name], stats[name] * (if i <= 4 then 1000 else 1))
		end
	end
until elapsed >= seconds
conn:Disconnect()
local out = {
	frames = #frames,
	elapsed = round(elapsed),
	fps = round(#frames / elapsed),
	over20 = over20,
	over33 = over33,
	intervalMs = summary(frames),
	phases = phases,
	snapshots = count,
	memoryStart = round(initial),
	memoryEnd = round(stats:GetTotalMemoryUsageMb()),
	viewport = tostring(workspace.CurrentCamera.ViewportSize),
}
for name, values in samples do
	out[name] = summary(values)
end
local tags = {}
for _, tag in Enum.DeveloperMemoryTag:GetEnumItems() do
	local ok, v = pcall(function()
		return stats:GetMemoryUsageMbForTag(tag)
	end)
	if ok and v > 0 then
		tags[tag.Name] = round(v)
	end
end
out.memoryTags = tags
return out
