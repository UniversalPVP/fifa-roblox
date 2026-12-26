local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Skeleton = require(Shared.FootballerSkeleton)
local Face = require(Shared.FootballerFace)

local ReplayRig = {}
local expressions = { "focus", "effort", "disappointed", "satisfied", "protest", "windup" }
local expressionIds = { focus = 1, effort = 2, disappointed = 3, satisfied = 4, protest = 5, windup = 6 }
local yellow = Color3.fromRGB(255, 222, 42)
local red = Color3.fromRGB(239, 51, 56)

function ReplayRig.hem(model)
	local top = model:FindFirstChild("Maillot sculpté")
	local base = top and top:FindFirstChild("Base")
	return base and base:FindFirstChild("Ourlet")
end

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
	-- A partial track would otherwise be kept for the whole match. The
	-- missing anchors would subsequently decode as an identity at (0,0,0).
	for index = 1, 15 do
		if not poses[index] then
			return nil
		end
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

local function isolate(clone: Instance, hidden: boolean?, keepWelds: boolean?)
	if clone:IsA("BasePart") then
		clone.Anchored, clone.CanCollide, clone.CanTouch, clone.CanQuery = true, false, false, false
		clone.LocalTransparencyModifier = 0
	end
	for _, item in clone:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = not keepWelds or item:GetAttribute("PoseIndex") ~= nil
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			item.LocalTransparencyModifier = if hidden then 1 else 0
			-- A close-up can be cloned from an actor outside the broadcast view.
			if item:GetAttribute("MatchCaster") then
				item.CastShadow = keepWelds == true
			end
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
	isolate(ball, false, scene.event.fullScreen)
	scene.parts[1] = ball
	if scene.event.fullScreen then
		-- Before entering Workspace the welds are inactive. Move the entire
		-- shell by the same offset to preserve its rest shape.
		local delta = CFrame.new(0, -320, 0) * ball.CFrame:Inverse()
		for _, panel in ball:GetDescendants() do
			if panel:IsA("BasePart") then
				panel.CFrame = delta * panel.CFrame
			end
		end
		ball.CFrame = delta * ball.CFrame
	else
		bindDetails(ball, scene, { [ball] = 1 })
		for _, part in scene.parts do
			part.CFrame = CFrame.new(0, -510, 0)
		end
	end
	scene.ballEnd, scene.ballDetails = #scene.parts, #scene.details
	ball.Parent = scene.folder
	return ball
end

-- Only in the 375 x 209 inset. A typical player is 25–55 pixels tall.
-- Keep shirt printing baked into the body UVs, even at inset size.
function ReplayRig.clone(source, scene, limit: number)
	if not source.model.Parent or not source.model:GetAttribute("KitReady") then
		return nil
	end
	local model = source.model:Clone()
	if not model then
		return nil
	end
	model:RemoveTag("PleinAxeMatchRig")
	local driverParts = ReplayRig.poses(model, limit)
	for index = 1, 15 do
		if not driverParts[index] then
			model:Destroy()
			return nil
		end
	end
	Skeleton.detach(model)
	local face = model:FindFirstChild("Tête")
	if face and face:FindFirstChild("Visage distant") then
		for _, feature in face:GetChildren() do
			local high = feature:GetAttribute("PortraitLayer")
			if high or feature:GetAttribute("BroadcastLayer") then
				if (high == true) == (scene.event.fullScreen == true) then
					feature.Transparency = 0
				else
					feature:Destroy()
				end
			end
		end
	end
	-- Only these locally animated copies need separate render clusters.
	if scene.event.fullScreen then
		local group = Instance.new("Humanoid")
		group.Name = "Rendu"
		group.EvaluateStateMachine = false
		group.RequiresNeck = false
		group.BreakJointsOnDeath = false
		group.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		group.Parent = model
	end
	if not scene.event.fullScreen then
		for _, part in model:GetChildren() do
			if part.Name == "Parement" then
				part:Destroy()
			end
		end
	end
	isolate(model, not scene.event.fullScreen, scene.event.fullScreen)
	local drivers, indices = {}, table.create(limit)
	local start, firstLink = #scene.parts + 1, #scene.details + 1
	for pose, part in driverParts do
		local index = #scene.parts + 1
		scene.parts[index] = part
		drivers[part], indices[pose] = index, index
	end
	-- A hidden near mesh can be parked far from its driver. Read the rest
	-- offset recorded at mount, never reconstruct it from a distant frame.
	if not scene.event.fullScreen then
		bindDetails(model, scene, drivers)
	elseif face and drivers[face] then
		for _, layer in face:GetChildren() do
			local offset = layer:GetAttribute("PortraitBind")
			if offset and not layer:FindFirstChildOfClass("WeldConstraint") then
				layer.Anchored = true
				layer.CFrame = face.CFrame * offset
				local index = #scene.parts + 1
				scene.parts[index] = layer
				table.insert(scene.details, { index, drivers[face], offset })
			end
		end
	end
	-- Do not put twenty skinned assemblies into the same renderer cluster.
	-- Returning a single actor there would invalidate all the neighbours.
	local slot = #scene.rigs
	local parking = if scene.doubles
		then CFrame.new((slot % 5 - 2) * 192, -320, (math.floor(slot / 5) - 2) * 192)
		else CFrame.new(0, -510, 0)
	model:PivotTo(parking)
	if scene.doubles then
		for i = start, #scene.parts do
			scene.parked[i] = scene.parts[i].CFrame
		end
	end
	Skeleton.update(model)
	model.Parent = scene.doubles or scene.folder
	return {
		model = model,
		slot = source.slot,
		hem = ReplayRig.hem(model),
		name = source.name,
		indices = indices,
		pose = table.create(15),
		onScreen = false,
		first = start,
		last = #scene.parts,
		firstLink = firstLink,
		lastLink = #scene.details,
		head = if scene.event.fullScreen then driverParts[15] else nil,
		card = model:FindFirstChild("Carton disciplinaire"),
		whistle = model:FindFirstChild("Sifflet"),
	}
end

function ReplayRig.applyDetails(scene, first, last)
	local frames = scene.transforms
	for i = first, last do
		local link = scene.details[i]
		frames[link[1]] = frames[link[2]] * link[3]
	end
end

function ReplayRig.animate(rig, state: number, time: number, dt: number, ball: Vector3, showFace: boolean)
	Skeleton.update(rig.model, rig.pose)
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
