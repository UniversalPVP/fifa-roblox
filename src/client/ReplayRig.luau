local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Skeleton = require(Shared.FootballerSkeleton)
local Face = require(Shared.FootballerFace)

local ReplayRig = {}
local expressions = { "focus", "effort", "disappointed", "satisfied", "protest" }
local expressionIds = { focus = 1, effort = 2, disappointed = 3, satisfied = 4, protest = 5 }
local yellow = Color3.fromRGB(255, 222, 42)
local red = Color3.fromRGB(239, 51, 56)

function ReplayRig.poses(model: Model, limit: number)
	local poses = table.create(limit)
	for _, part in model:GetChildren() do
		local index = part:GetAttribute("PoseIndex")
		if part:IsA("BasePart") and type(index) == "number" and index >= 1 and index <= limit then
			poses[index] = part
		end
	end
	return poses
end

function ReplayRig.track(model: Model, slot: number, limit: number)
	local poses = ReplayRig.poses(model, limit)
	if not poses[1] then
		return nil
	end
	return {
		model = model,
		name = model.Name,
		slot = slot,
		poses = poses,
		head = poses[15],
		card = model:FindFirstChild("Carton disciplinaire"),
		whistle = model:FindFirstChild("Sifflet"),
	}
end

function ReplayRig.state(track): number
	local state = track.head and expressionIds[track.head:GetAttribute("FaceExpression")] or 1
	if track.card and track.card.Transparency < 0.5 then
		state += if track.card.Color.G < 0.5 then 32 else 16
	end
	if track.whistle and track.whistle.Transparency < 0.5 then
		state += 8
	end
	return state
end

local function isolate(clone: Instance)
	if clone:IsA("BasePart") then
		clone.Anchored, clone.CanCollide, clone.CanTouch, clone.CanQuery = true, false, false, false
		clone.LocalTransparencyModifier = 0
	end
	for _, item in clone:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, false, false, false
			item.LocalTransparencyModifier = 0
		elseif
			item:IsA("BillboardGui")
			or item:IsA("BaseScript")
			or item:IsA("Sound")
			or item:IsA("ParticleEmitter")
			or item:IsA("Trail")
		then
			item:Destroy()
		end
	end
end

-- Flatten welded trims and the ball shell onto the recorded driver transforms.
local function bindDetails(clone: Instance, scene, drivers)
	local attachment, welds = {}, {}
	for _, link in clone:GetDescendants() do
		if link:IsA("WeldConstraint") then
			if link.Part0 and link.Part1 then
				attachment[link.Part1] = link.Part0
			end
			table.insert(welds, link)
		end
	end
	for _, link in welds do
		local detail, driver = link.Part1, link.Part0
		local root = driver
		while root and not drivers[root] do
			root = attachment[root]
		end
		if detail and root and not drivers[detail] then
			local index = #scene.parts + 1
			scene.parts[index] = detail
			table.insert(scene.details, { index, drivers[root], root.CFrame:ToObjectSpace(detail.CFrame) })
		end
		link:Destroy()
	end
end

function ReplayRig.cloneBall(source: BasePart, scene)
	local ball = source:Clone()
	if not ball then
		return nil
	end
	isolate(ball)
	scene.parts[1] = ball
	bindDetails(ball, scene, { [ball] = 1 })
	-- A BasePart pivot does not carry its now-unwelded panels.
	for _, part in scene.parts do
		part.CFrame = CFrame.new(0, -510, 0)
	end
	ball.Parent = scene.folder
	return ball
end

-- Subpixel stitching and studs account for hundreds of independent drawables
-- in a 375 px inset. Keep the silhouettes, names/numbers and all face drivers.
local fineDetails = {
	["Crampon moulé"] = true,
	["Lacet tissé"] = true,
	["Fil de l’écusson"] = true,
	["Reflet"] = true,
	["Conque"] = true,
	["Narine"] = true,
}

function ReplayRig.clone(source, scene, limit: number)
	local model = source.model:Clone()
	if not model then
		return nil
	end
	Skeleton.detach(model)
	if not scene.event.fullScreen then
		for _, part in model:GetChildren() do
			if fineDetails[part.Name] then
				part:Destroy()
			end
		end
	end
	isolate(model)
	local driverParts = ReplayRig.poses(model, limit)
	local drivers, indices = {}, table.create(limit)
	for pose, part in driverParts do
		local index = #scene.parts + 1
		scene.parts[index] = part
		drivers[part], indices[pose] = index, index
	end
	bindDetails(model, scene, drivers)
	model:PivotTo(CFrame.new(0, -510, 0))
	Skeleton.update(model)
	model.Parent = scene.folder
	return {
		model = model,
		slot = source.slot,
		name = source.name,
		indices = indices,
		head = driverParts[15],
		card = model:FindFirstChild("Carton disciplinaire"),
		whistle = model:FindFirstChild("Sifflet"),
	}
end

function ReplayRig.applyDetails(scene)
	local frames = scene.transforms
	for _, link in scene.details do
		frames[link[1]] = frames[link[2]] * link[3]
	end
end

function ReplayRig.animate(rig, state: number, time: number, dt: number, ball: Vector3, showFace: boolean)
	Skeleton.update(rig.model)
	if rig.currentState ~= state then
		rig.currentState = state
		if rig.head then
			Face.expression(rig.head, expressions[bit32.band(state, 7)])
		end
		if rig.card then
			local cardState = bit32.band(state, 48)
			rig.card.Transparency = if cardState == 0 then 1 else 0
			if cardState ~= 0 then
				rig.card.Color = if cardState == 32 then red else yellow
			end
			if rig.whistle then
				rig.whistle.Transparency = if bit32.btest(state, 8) then 0 else 1
			end
		end
	end
	if showFace and rig.head and state > 0 then
		Face.step(rig.head, time, dt, ball)
	end
end

return ReplayRig
