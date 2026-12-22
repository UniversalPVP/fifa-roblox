-- Optional full take comparison, Studio server, paused Play Solo only.
-- Run studio-motion-camera on the client after this; change id to 1..21.
-- This is the performer without the simulated ball. No gameplay resampling.
local id = 2
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer(), "Run from the Studio server")
assert(#game.Players:GetPlayers() == 1 and id >= 1 and id <= 21, "Solo playtest and take 1 to 21 required")
local shared = game.ReplicatedStorage.PleinAxe
local Pack = require(shared.SoccerPack)
local Pose = require(shared.AthletePose)
local source = Instance.new("Folder")
source.Name = "StrideQA287"
local endFrame = math.round(Pack.length(id) * 60)
source:SetAttribute("Full", endFrame)
source:SetAttribute("Source", id)
local s, f = {}, {}
local zero = Vector3.zero
local ankleOffset = Vector3.new(0, 0.13, 0.14)
local function look(up, across)
	local r = across - up * up:Dot(across)
	if r.Magnitude < 0.08 then
		r = up:Cross(Vector3.zAxis)
	end
	return CFrame.fromMatrix(zero, r.Unit, up)
end
local heading = if id == 2 or id == 12 or id >= 20 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
for frame = 0, endFrame do
	Pack.at(id, frame / 60, false, s)
	local root = heading:VectorToWorldSpace(s.hip)
	local rotation = heading * s.torso
	local across = rotation.RightVector
	local torso = rotation + root - rotation.UpVector * Pose.HipY
	f[1] = torso
	f[6] = CFrame.new(root.X, 0.02, root.Z) * CFrame.Angles(0, 0, math.pi / 2)
	f[15] = CFrame.new(torso * Vector3.new(0, 0.64, 0))
		* look(heading:VectorToWorldSpace(s.up), across)
		* Pose.HeadOffset
	local floor = math.huge
	for i = 1, 2 do
		local side = 2 * i - 3
		local u, l, h = Pose.arm(torso, side, 0, 0.15, 0.27)
		f[i + 1], f[i + 10], f[i + 12] = Pack.upper(s, heading, torso, side, u, l, h, 1)
		local hip = torso * Vector3.new(side * Pose.HipX, Pose.HipY, 0)
		local thigh = heading:VectorToWorldSpace(if i == 1 then s.leftKnee else s.rightKnee)
		local shin = heading:VectorToWorldSpace(if i == 1 then s.leftShin else s.rightShin)
		local toe = heading:VectorToWorldSpace(if i == 1 then s.leftToe else s.rightToe)
		local knee = hip + thigh * Pose.UpperLeg
		local ankle = knee + shin * Pose.LowerLeg
		local shoe = look(-toe, across) * CFrame.Angles(0.39 - math.pi / 2, 0, 0)
		f[i + 3] = look(-thigh, across) + (hip + knee) * 0.5
		f[i + 6] = look(-shin, across) + (knee + ankle) * 0.5
		f[i + 8] = shoe + ankle - shoe:VectorToWorldSpace(ankleOffset)
		floor = math.min(
			floor,
			knee.Y - 0.145,
			f[i + 8].Y - Pose.BootHeight * math.abs(shoe.UpVector.Y) - 0.32 * math.abs(shoe.LookVector.Y)
		)
	end
	local raise = Vector3.yAxis * math.max(-floor, 0)
	f[16] = CFrame.new(0, -12, 0)
	local chunks = {}
	for i, cf in f do
		local pose = if i == 6 then cf else cf + raise
		chunks[i] = string.pack("<ffffffffffff", pose:GetComponents())
	end
	local item = Instance.new("StringValue")
	item.Name = "full" .. frame
	item:SetAttribute("Index", if id >= 15 and id <= 17 then 1 else 8)
	item:SetAttribute("Expression", "focus")
	item.Value = string.gsub(table.concat(chunks), ".", function(x)
		return string.format("%02x", string.byte(x))
	end)
	item.Parent = source
	if frame % 120 == 0 then
		task.wait()
	end
end
local old = game.ReplicatedStorage:FindFirstChild(source.Name)
if old then
	old:Destroy()
end
source.Parent = game.ReplicatedStorage
return { id = id, frames = endFrame + 1 }
