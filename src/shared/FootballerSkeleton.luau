local Pose = require(script.Parent.AthletePose)
local Skeleton = {}
local handles = setmetatable({}, { __mode = "k" })

-- The pelvis is a virtual joint in the motion stream. Its axis is recoverable
-- from the two ball sockets, including interpolated and replayed poses.
local function hips(link, frames)
	local width
	if
		not frames
		and link.leftMotor
		and link.leftMotor.Parent
		and link.leftMotor.Enabled
		and link.rightMotor
		and link.rightMotor.Parent
		and link.rightMotor.Enabled
	then
		width = link.rightMotor.C0.Position - link.leftMotor.C0.Position
	else
		local chest = if frames then frames[1] else link.chest.CFrame
		local l = if frames then frames[4] else link.left.CFrame
		local r = if frames then frames[5] else link.right.CFrame
		local span = r.Position - l.Position + (r.UpVector - l.UpVector) * link.half
		width = chest:VectorToObjectSpace(span)
	end
	if width.Magnitude < 0.01 then
		return CFrame.identity
	end
	local axis = width.Unit
	local forward = Vector3.new(axis.Z, 0, -axis.X)
	if forward.Magnitude < 0.05 then
		return CFrame.identity
	end
	local back = -forward.Unit
	return CFrame.fromMatrix(Vector3.zero, axis, back:Cross(axis), back)
end

-- A seam has one driver and often two bones (full bend and half bend).
-- Bind them together once, regardless of the order in which the bones arrived.
-- Limit sharing to the same mesh and pivot so a differently fitted layer
-- never inherits another layer's width.
local function bind(links, first, parent, child, bone, scale)
	local pivot = bone:GetAttribute("FitPivot")
	local half = bone:GetAttribute("HalfRotation")
	for i = first, #links do
		local link = links[i]
		if link.child == child and link.pivot == pivot then
			if half and not link.flex then
				link.flex = bone
				return
			elseif not half and not link.full then
				link.full = bone
				return
			end
		end
	end
	local joint = child:FindFirstChildWhichIsA("Motor6D")
	local inverse = not joint or joint.Part0 ~= parent
	if inverse then
		joint = parent:FindFirstChildWhichIsA("Motor6D")
		if joint and joint.Part0 ~= child then
			joint = nil
		end
	end
	local index = child:GetAttribute("PoseIndex")
	local length = if pivot and index and index <= 3 then Pose.UpperArm else Pose.UpperLeg
	table.insert(links, {
		parent = parent,
		child = child,
		parentIndex = parent:GetAttribute("PoseIndex"),
		childIndex = index,
		full = if half then nil else bone,
		flex = if half then bone else nil,
		joint = joint,
		inverse = inverse,
		pivot = pivot,
		offset = if pivot then pivot * scale else nil,
		reach = length * 0.5 * scale,
	})
end

function Skeleton.update(model, poses)
	local links = handles[model]
	if not links then
		links = {}
		local scale = model:GetAttribute("RigScale") or 1
		local surfaces = model:GetChildren()
		-- Portraits travel with the head for LOD swaps and replays.
		-- Include both skinned collars once when binding this rig.
		local head = model:FindFirstChild("Tête")
		if head then
			for _, layer in head:GetChildren() do
				if layer:GetAttribute("RelativeSocket") then
					table.insert(surfaces, layer)
				end
			end
		end
		for _, part in surfaces do
			local socket = part:GetAttribute("RelativeSocket")
			if not socket then
				continue
			end
			local parent = model:FindFirstChild(socket)
			local first = #links + 1
			for _, bone in part.Base:GetChildren() do
				local child = model:FindFirstChild(bone:GetAttribute("RelativeLimb"))
				if parent and bone.Name == "Bassin" then
					local left = model:FindFirstChild(part.Base.Gauche:GetAttribute("RelativeLimb"))
					local right = model:FindFirstChild(part.Base.Droite:GetAttribute("RelativeLimb"))
					if left and right then
						links.pelvis = {
							bone = bone,
							chest = parent,
							left = left,
							right = right,
							half = scale * Pose.UpperLeg * 0.5,
							leftMotor = left:FindFirstChildWhichIsA("Motor6D"),
							rightMotor = right:FindFirstChildWhichIsA("Motor6D"),
						}
					end
				elseif parent and child and child ~= parent then
					bind(links, first, parent, child, bone, scale)
				end
			end
		end
		handles[model] = links
	end
	local belt = links.pelvis
	if belt then
		local rotation = hips(belt, poses)
		if not belt.last or not belt.last:FuzzyEq(rotation, 0.0005) then
			belt.last = rotation
			belt.bone.Transform = rotation
		end
	end
	for i = 1, #links do
		local link = links[i]
		local delta
		local joint, offset = link.joint, link.offset
		if not poses and joint and joint.Parent and joint.Enabled then
			local frame = joint.C0
			delta = frame.Rotation
			if link.inverse then
				delta = delta:Inverse()
			end
			if offset then
				delta += frame.Position - offset
			end
		else
			local a = if poses then poses[link.parentIndex] else link.parent.CFrame
			local b = if poses then poses[link.childIndex] else link.child.CFrame
			local localFrame = a:ToObjectSpace(b)
			delta = if offset then localFrame + (localFrame.UpVector * link.reach - offset) else localFrame.Rotation
		end
		if link.full and (not link.last or not link.last:FuzzyEq(delta, 0.0005)) then
			link.last = delta
			link.full.Transform = delta
		end
		if link.flex then
			-- Lerp halves the displacement of the fitted pivot as well.
			local bend = delta:Lerp(CFrame.identity, 0.5)
			if not link.lastBend or not link.lastBend:FuzzyEq(bend, 0.0005) then
				link.lastBend = bend
				link.flex.Transform = bend
			end
		end
	end
end

local joints = {
	{ 1, 15, "Cou", -Pose.HeadOffset.Position },
	{ 1, 2, "Épaule gauche", Vector3.new(0, Pose.UpperArm * 0.5, 0) },
	{ 1, 3, "Épaule droite", Vector3.new(0, Pose.UpperArm * 0.5, 0) },
	{ 2, 11, "Coude gauche", Vector3.new(0, Pose.LowerArm * 0.5, 0) },
	{ 3, 12, "Coude droit", Vector3.new(0, Pose.LowerArm * 0.5, 0) },
	{ 11, 13, "Poignet gauche", Pose.Wrist },
	{ 12, 14, "Poignet droit", Pose.Wrist },
	{ 1, 4, "Hanche gauche", Vector3.new(0, Pose.UpperLeg * 0.5, 0) },
	{ 1, 5, "Hanche droite", Vector3.new(0, Pose.UpperLeg * 0.5, 0) },
	{ 4, 7, "Genou gauche", Vector3.new(0, Pose.LowerLeg * 0.5, 0) },
	{ 5, 8, "Genou droit", Vector3.new(0, Pose.LowerLeg * 0.5, 0) },
	{ 7, 9, "Cheville gauche", Vector3.new(0, 0.13, 0.14) },
	{ 8, 10, "Cheville droite", Vector3.new(0, 0.13, 0.14) },
}

Skeleton.joints = table.freeze(joints)
function Skeleton.rig(visual)
	for index, part in visual.parts do
		part:SetAttribute("PoseIndex", index)
	end
	local links = {}
	for _, entry in joints do
		local parent, child = visual.parts[entry[1]], visual.parts[entry[2]]
		local motor = Instance.new("Motor6D")
		motor.Name, motor.Part0, motor.Part1 = entry[3], parent, child
		motor.C1 = CFrame.new(entry[4] * visual.scale)
		motor.C0 = parent.CFrame:ToObjectSpace(child.CFrame * motor.C1)
		motor.Parent = child
		child.Anchored, child.Massless = false, true
		-- C1 is the immutable attachment. The rig owns C0 exclusively.
		table.insert(links, { entry[1], entry[2], motor, motor.C1, motor.C0 })
	end
	visual.motors = links
end

function Skeleton.detach(model)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute("PoseIndex") then
			part.Anchored = true
			local joint = part:FindFirstChildWhichIsA("Motor6D")
			if joint then
				joint:Destroy()
			end
		end
	end
end

function Skeleton.move(visual)
	local frames = visual.frames
	visual.root.CFrame = frames[1]
	if not visual.shadowFrame or not visual.shadowFrame:FuzzyEq(frames[6], 0.001) then
		visual.parts[6].CFrame = frames[6]
		visual.shadowFrame = frames[6]
	end
	for _, link in visual.motors do
		local joint = link[3]
		local frame = frames[link[1]]:ToObjectSpace(frames[link[2]] * link[4])
		if not link[5]:FuzzyEq(frame, 0.0015) then
			link[5] = frame
			joint.C0 = frame
		end
	end
	-- Server drivers have no local skinned surfaces.
	if not visual.driversOnly then
		Skeleton.update(visual.model, frames)
	end
end

return table.freeze(Skeleton)
