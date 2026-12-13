-- Client. Run in a settled match outside timing samples and replays.
-- Verify the fast path against world-space rotations on independent copies.
local Skeleton = require(game:GetService("ReplicatedStorage").PleinAxe.FootballerSkeleton)
local arena = workspace.PleinAxeArena
local count, near, medium, far, errorMax = 0, 0, 0, 0, 0
for _, actor in arena.Footballers:GetChildren() do
	local clone = actor:Clone()
	Skeleton.update(clone)
	local casters, enabled = 0, 0
	for _, part in clone:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("MatchCaster") then
			casters += 1
			if part.CastShadow then
				enabled += 1
			end
		end
		local socket = part:GetAttribute("RelativeSocket")
		if socket then
			local parent = clone:FindFirstChild(socket)
			for _, bone in part.Base:GetChildren() do
				local child = clone:FindFirstChild(bone:GetAttribute("RelativeLimb"))
				if parent and child and child ~= parent then
					local expected = parent.CFrame.Rotation:ToObjectSpace(child.CFrame.Rotation)
					local _, angle = expected:ToObjectSpace(bone.Transform):ToAxisAngle()
					errorMax = math.max(errorMax, math.abs(angle))
					count += 1
				end
			end
		end
	end
	assert(casters > 0, actor.Name .. " missing shadows")
	if enabled == 0 then
		far += 1
	elseif enabled < casters then
		medium += 1
	else
		near += 1
	end
	clone:Destroy()
end
assert(near + medium + far == 22 and count >= 200, "Effectif incomplet")
assert(errorMax < 0.005, "Rotation incorrecte " .. tostring(errorMax))
return { full = near, primary = medium, contact = far, links = count, maxRadians = errorMax }
