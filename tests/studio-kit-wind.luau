-- Isolated shirt driven in Studio with deterministic movement, outside the live roster.
local Fabric = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.PitchFabric)
local saved = workspace.GlobalWind
local root = Instance.new("Part")
local model = Instance.new("Model")
root.Parent = model
model.PrimaryPart = root
local top = Instance.new("MeshPart")
top.Name = "Maillot sculpté"
top.Parent = model
local base = Instance.new("Bone")
base.Name = "Base"
base.Parent = top
local hem = Instance.new("Bone")
hem.Name = "Ourlet"
hem.Parent = base
local origin = workspace.CurrentCamera.CFrame.Position
local set = { [model] = true }
local function run()
	local f = Fabric.new()
	local function move(velocity, angle)
		root.CFrame = CFrame.new(root.Position + velocity / 30) * CFrame.Angles(0, angle or 0, 0)
		f:step(1 / 30, set, nil, 3)
		return hem.Transform
	end
	root.Position = origin
	workspace.GlobalWind = Vector3.zero
	local calm = move(Vector3.zero)
	workspace.GlobalWind = Vector3.xAxis * 20
	for _ = 1, 18 do
		move(Vector3.zero)
	end
	local wind = hem.Transform.X
	workspace.GlobalWind = Vector3.zero
	for _ = 1, 22 do
		move(Vector3.new(0, 0, -18))
	end
	local sprint = hem.Transform
	local brake = move(Vector3.zero)
	local turn = move(Vector3.yAxis * 8, 0.65)
	local reset = move(Vector3.xAxis * 500)
	assert(math.abs(calm.X) < 0.0001 and wind > 0.002, "Vent absent")
	assert(sprint.Z > 0.009 and brake.Z < sprint.Z and math.abs(turn.LookVector.X) > 0.01, "Inertie absente")
	assert(reset == CFrame.identity, "Déplacement discontinu")
	f:reset()
	return { wind = wind, run = sprint.Z, brake = brake.Z, twist = turn.LookVector.X, reset = true }
end
local ok, result = pcall(run)
workspace.GlobalWind = saved
model:Destroy()
assert(ok, tostring(result))
return result
