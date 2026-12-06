local Mesh = require(script.Parent.CharacterMesh)

local Skeleton = {}
local handles = setmetatable({}, { __mode = "k" })
local ZERO = CFrame.identity

local profiles = {
	shoulder = { 0.163, 0.151, 0.159 },
	elbow = { 0.110, 0.117, 0.155 },
	hip = { 0.202, 0.191, 0.221 },
	knee = { 0.124, 0.126, 0.185 },
	ankle = { 0.080, 0.087, 0.107 },
}

function Skeleton.join(model, socket, limb, label, style, joint, width, material, color, kitTint)
	local shape = profiles[style]
	local radius, depth, half = shape[1], shape[2], shape[3]
	local part = Mesh.create(
		"joint/" .. style,
		model,
		label,
		Vector3.new(radius * width * 2, half * 2, depth * 2),
		joint,
		color,
		material,
		function(mesh)
			local upper = mesh:AddBone({ Name = "Appui", CFrame = ZERO, Virtual = false })
			local lower = mesh:AddBone({ Name = "Flexion", ParentId = upper, CFrame = ZERO, Virtual = false })
			local radii = { 0.54, 0.85, 0.98, 1, 0.97, 0.85, 0.53 }
			local weights = { 1, 0.94, 0.76, 0.50, 0.24, 0.06, 0 }
			Mesh.surface(
				mesh,
				#radii,
				16,
				function(row, angle)
					local ring = radii[row]
					local y = ((row - 1) / (#radii - 1) * 2 - 1) * half
					return Vector3.new(math.cos(angle) * radius * ring, y, math.sin(angle) * depth * ring)
				end,
				nil,
				function(vertex, row)
					local weight = weights[row]
					mesh:SetVertexBones(vertex, { upper, lower })
					mesh:SetVertexBoneWeights(vertex, { 1 - weight, weight })
				end
			)
		end
	)
	part.Anchored, part.Massless, part.CastShadow = false, true, false
	part:SetAttribute("RelativeLimb", limb.Name)
	part:SetAttribute("RelativeSocket", socket.Name)
	if kitTint then
		part:SetAttribute("KitTint", kitTint)
		local fallback = part:FindFirstChild("Volume de secours")
		if fallback then
			fallback:SetAttribute("KitTint", kitTint)
		end
	end
	local link = Instance.new("WeldConstraint")
	link.Part0, link.Part1, link.Parent = socket, part, part
	local support = Instance.new("Bone")
	support.Name, support.Parent = "Appui", part
	local articulation = Instance.new("Bone")
	articulation.Name, articulation.Parent = "Flexion", support
end

function Skeleton.update(model, poses)
	local links = handles[model]
	if not links then
		links = {}
		for _, part in model:GetChildren() do
			local limbName = part:GetAttribute("RelativeLimb")
			if limbName then
				local weld = part:FindFirstChildWhichIsA("WeldConstraint")
				local socketName = part:GetAttribute("RelativeSocket")
				local socket = if weld then weld.Part0 else model:FindFirstChild(socketName or "")
				local limb = model:FindFirstChild(limbName)
				if socket and limb then
					table.insert(links, {
						socket,
						limb,
						part.Appui.Flexion,
						socket:GetAttribute("PoseIndex"),
						limb:GetAttribute("PoseIndex"),
					})
				end
			end
		end
		handles[model] = links
	end
	for _, link in links do
		local parent, child, bone = link[1], link[2], link[3]
		local a = if poses then poses[link[4]] else parent.CFrame
		local b = if poses then poses[link[5]] else child.CFrame
		local difference = a.Rotation:ToObjectSpace(b.Rotation)
		if not bone.CFrame:FuzzyEq(difference, 0.0015) then
			bone.CFrame = difference
		end
	end
end

local joints = {
	{ 1, 15, "Cou", Vector3.new(0, -0.38, 0) },
	{ 1, 2, "Épaule gauche", Vector3.new(0, 0.245, 0) },
	{ 1, 3, "Épaule droite", Vector3.new(0, 0.245, 0) },
	{ 2, 11, "Coude gauche", Vector3.new(0, 0.23, 0) },
	{ 3, 12, "Coude droit", Vector3.new(0, 0.23, 0) },
	{ 11, 13, "Poignet gauche", Vector3.new(0, 0.08, 0.012) },
	{ 12, 14, "Poignet droit", Vector3.new(0, 0.08, 0.012) },
	{ 1, 4, "Hanche gauche", Vector3.new(0, 0.41, 0) },
	{ 1, 5, "Hanche droite", Vector3.new(0, 0.41, 0) },
	{ 4, 7, "Genou gauche", Vector3.new(0, 0.47, 0) },
	{ 5, 8, "Genou droit", Vector3.new(0, 0.47, 0) },
	{ 7, 9, "Cheville gauche", Vector3.new(0, 0.13, 0.14) },
	{ 8, 10, "Cheville droite", Vector3.new(0, 0.13, 0.14) },
}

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
		table.insert(links, { entry[1], entry[2], motor })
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
	visual.parts[6].CFrame = frames[6]
	for _, link in visual.motors do
		local joint = link[3]
		local frame = frames[link[1]]:ToObjectSpace(frames[link[2]] * joint.C1)
		if not joint.C0:FuzzyEq(frame, 0.0015) then
			joint.C0 = frame
		end
	end
	Skeleton.update(visual.model, frames)
end

return table.freeze(Skeleton)
