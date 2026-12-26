-- Build match clothing from the same local templates as the menu. The
-- authoritative rig (including the boots, shadow and face state) stays put.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local FootballerModel = require(Shared.FootballerModel)
local Skeleton = require(Shared.FootballerSkeleton)

local MatchKits = {}
local tag = "PleinAxeMatchRig"

local function drivers(model)
	local parts = table.create(15)
	local count = 0
	for _, part in model:GetChildren() do
		local index = part:GetAttribute("PoseIndex")
		if index then
			if not part:IsA("BasePart") or index < 1 or index > 15 or parts[index] then
				return nil
			end
			parts[index] = part
			count += 1
		end
	end
	if count ~= 15 or model.PrimaryPart ~= parts[1] then
		return nil
	end
	-- A model and its 15 anchors can arrive before the motor references.
	-- Do not bind a permanent skin cache to a half-replicated rig.
	for _, link in Skeleton.joints do
		local motor = parts[link[2]]:FindFirstChildWhichIsA("Motor6D")
		if not motor or motor.Part0 ~= parts[link[1]] or motor.Part1 ~= parts[link[2]] then
			return nil
		end
	end
	return parts
end

local function mount(model, rig, parts)
	-- The temporary model is already scaled. Rebase the welds in rest
	-- space before inserting the details into an animated assembly.
	for _, link in rig.model:GetDescendants() do
		if link:IsA("WeldConstraint") and link.Part0 and link.Part1 then
			local base, trim = link.Part0, link.Part1
			local index = base:GetAttribute("PoseIndex")
			if index then
				local target = parts[index]
				local offset = base.CFrame:ToObjectSpace(trim.CFrame)
				if trim:GetAttribute("PortraitLayer") then
					trim:SetAttribute("PortraitBind", offset)
				end
				link.Part0 = nil
				trim.CFrame = target.CFrame * offset
				local proxy = trim:FindFirstChild("Volume de secours")
				if proxy then
					proxy.CFrame = trim.CFrame
				end
				link.Part0 = target
				trim.Parent = if base == rig.head then parts[15] else model
			end
		end
	end
	parts[15]:SetAttribute("FaceSeed", rig.head:GetAttribute("FaceSeed"))
	parts[15]:SetAttribute("Opening", rig.head:GetAttribute("Opening"))
	-- The authoritative Motor6D rig must not acquire a client Humanoid.
	-- Its rigid head/boots would render ahead of the skinned jersey during replication.
	Skeleton.update(model)
	rig.model:Destroy()
end

-- Switch between complete heads, never individual eyes. LocalTransparencyModifier
-- remains exclusively available for hiding the live rig during a replay.
local function detail(item, portrait)
	if portrait == item.portrait then
		return
	end
	item.portrait = portrait
	for _, part in item.close do
		part.Transparency = if portrait then 0 else 1
	end
	for _, part in item.wide do
		part.Transparency = if portrait then 1 else 0
	end
end
local function watch(model, seed)
	local items, close, wide = {}, {}, {}
	for _, part in model:GetDescendants() do
		if part:GetAttribute("PortraitLayer") then
			table.insert(close, part)
		elseif part:GetAttribute("BroadcastLayer") then
			table.insert(wide, part)
		end
		if part:IsA("BasePart") and part.CastShadow and part.Transparency < 1 then
			local core = (part:GetAttribute("RelativeSocket") and part.Name ~= "Cou sculpté")
				or part.Parent.Name == "Tête"
			table.insert(items, { part, core and 2 or 1 })
			part:SetAttribute("MatchCaster", true)
		end
	end
	local item =
		{ root = model.PrimaryPart, casters = items, level = 0, offset = seed, close = close, wide = wide }
	local extra = model:FindFirstChild("Tête") and model["Tête"]:FindFirstChild("Fibres")
	item.canSwitch = #close == (if extra then 5 else 4) and #wide == 2
	if item.canSwitch then
		for _, group in { close, wide } do
			for _, part in group do
				if part:FindFirstChild("Volume de secours") then
					item.canSwitch = false
				end
			end
		end
	end
	if item.canSwitch then
		-- The layers have millimetre clearances. Their welded assemblies can
		-- render at different interpolated offsets even when the underlying
		-- CFrames agree. Reuse the display rig's rigid head-space binding.
		-- Keep the two distant parts welded so the wide view has no extra work.
		item.head = model:FindFirstChild("Tête")
		item.bind = table.create(#close)
		for i, layer in close do
			local offset = layer:GetAttribute("PortraitBind") or item.head.CFrame:ToObjectSpace(layer.CFrame)
			local link = layer:FindFirstChildOfClass("WeldConstraint")
			if link then
				link:Destroy()
			end
			layer.Anchored = true
			layer.CFrame = item.head.CFrame * offset
			item.bind[i] = offset
		end
		-- A kit can also arrive under a paused or replay camera.
		detail(item, false)
	else
		for _, part in wide do
			part:Destroy()
		end
	end
	return item
end

local function shadows(item, level)
	if level == item.level then
		return
	end
	item.level = level
	for _, entry in item.casters do
		local cast = entry[2] > level
		if entry[1].CastShadow ~= cast then
			entry[1].CastShadow = cast
		end
	end
end

local function alignPortrait(item, layers, transforms)
	local pose = item.head.CFrame
	if pose == item.lastPose then
		return
	end
	item.lastPose = pose
	for i, layer in item.close do
		local j = #layers + 1
		layers[j] = layer
		transforms[j] = pose * item.bind[i]
	end
end

local function skin(active, settings, state, sample, poses, layers, transforms, cut)
	local view = workspace.CurrentCamera
	if not view then
		return
	end
	local frame, size = view.CFrame, view.ViewportSize
	local slope = math.tan(math.rad(view.FieldOfView) * 0.5)
	local aspect = size.X / math.max(1, size.Y)
	local quality = settings.quality
	local revealed = false
	for model, item in active do
		local root = item.root or model.PrimaryPart
		if not root then
			continue
		end
		item.root = root
		local point = frame:PointToObjectSpace(root.Position)
		local depth = -point.Z
		local half = math.max(0, depth) * slope
		local visible = depth > -6 and math.abs(point.Y) < half + 7 and math.abs(point.X) < half * aspect + 7
		local protected = model.Name == state.selected or model.Name == state.ownerId
		-- Use apparent size, so zooming, replays and a narrow field of view
		-- still receive full deformation even at a long camera distance.
		local far = half > (if quality == 1 then 23 else 34) + (if item.far then -2 else 2)
		local level = 0
		if not protected and quality < 3 then
			-- At 1080p these cuts leave the authored contact shadow on
			-- silhouettes below about 46 px (balanced) or 80 px (low).
			local contactAt = if quality == 1 then 28 else 49
			local trimAt = if quality == 1 then 14 else 21
			if half > contactAt + (if item.level == 2 then -2 else 2) then
				level = 2
			elseif half > trimAt + (if item.level > 0 then -2 else 2) then
				level = 1
			end
		end
		if item.canSwitch then
			local pixels = size.Y * 0.27 / math.max(half, 0.01)
			local threshold = if quality == 1 then 29 elseif quality == 2 then 23 else 19
			local close = visible and pixels > threshold + (if item.portrait then -2 else 2)
			revealed = revealed or (close and not item.portrait)
			detail(item, close)
			if item.portrait then
				alignPortrait(item, layers, transforms)
			end
		end
		shadows(item, level)
		item.far = far
		local stride = if item.portrait or protected
			then 1
			elseif not far or quality == 3 then 2
			elseif quality == 2 then 3
			else 4
		local due = math.floor((sample + item.offset) / stride)
		if
			visible and (cut or item.portrait or item.sample ~= due or item.stride ~= stride or not item.visible)
		then
			item.sample, item.stride = due, stride
			Skeleton.update(model, poses[model])
		end
		item.visible = visible
	end
	return revealed
end

function MatchKits.bind(settings, current, poses, updateFaces)
	local preparing, active, order = {}, {}, {}
	local seed = 0
	local function activate(model)
		seed += 1
		active[model] = watch(model, seed)
	end
	local function earlier(a, b)
		return preparing[a].rank < preparing[b].rank
	end
	local function enqueue(model)
		local group = model.Parent
		-- Replay copies carry the original tags as well.
		if not group or (group.Name ~= "Footballers" and group.Name ~= "Officiels") then
			return
		end
		if not model:GetAttribute("KitReady") then
			preparing[model] = { rank = model:GetAttribute("Look_index") or 0 }
		else
			activate(model)
		end
	end
	local function retire(model)
		local job = preparing[model]
		if job and job.rig then
			job.rig.model:Destroy()
		end
		preparing[model], active[model] = nil, nil
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(enqueue)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(retire)
	for _, model in CollectionService:GetTagged(tag) do
		enqueue(model)
	end

	RunService.Heartbeat:Connect(function()
		if not next(preparing) then
			return
		end
		-- Spend spare time between arrivals, without batching all 25 mounts
		-- when the last shared template becomes ready.
		local began = os.clock()
		local built, placed = 0, 0
		-- Replication may deliver several players together. Keep the front
		-- rows first, but don't block on a pending glove or face template.
		table.clear(order)
		for model in preparing do
			table.insert(order, model)
		end
		table.sort(order, earlier)
		for _, model in order do
			local job = preparing[model]
			if not model.Parent then
				retire(model)
				continue
			end
			if not job.rig and built < 2 then
				job.parts = drivers(model)
				if job.parts then
					debug.profilebegin("PleinAxe Kit Build")
					local actor = FootballerModel.appearance(model)
					actor.matchKit = true
					job.rig = FootballerModel.new(actor)
					debug.profileend()
					built += 1
				end
			end
			if job.rig and placed < 2 and (job.rig.model:GetAttribute("SculptPending") or 0) == 0 then
				debug.profilebegin("PleinAxe Kit Mount")
				mount(model, job.rig, job.parts)
				preparing[model] = nil
				activate(model)
				model:SetAttribute("KitReady", true)
				debug.profileend()
				placed += 1
			end
			if (built == 2 and placed == 2) or os.clock() - began >= 0.003 then
				break
			end
		end
		table.clear(order)
	end)
	-- Invoked directly after the motion upload. A heartbeat-driven sleeve
	-- can trail the shoulder by several frames on a high-refresh display.
	local elapsed = 0
	local layers, transforms = {}, {}
	local previousPhase, previousStage, previousScene
	local resume = true
	RunService:BindToRenderStep("PleinAxeFit", Enum.RenderPriority.Last.Value + 15, function(dt)
		local state, replaying = current()
		debug.profilebegin("PleinAxe Skin")
		local phase, scene = state.phase, state.scene
		local stage = scene and scene.stage
		local id = scene and scene.id
		local cut = resume or phase ~= previousPhase or stage ~= previousStage or id ~= previousScene
		previousPhase, previousStage, previousScene = phase, stage, id
		local revealed = false
		if state.phase == "Preparing" or state.coverLate then
			-- The camera is facing the stands. Mount already placed the
			-- skeleton at rest. Force a full refresh on the first visible cut.
			resume = true
		elseif state.phase == "Paused" or state.phase == "Menu" or replaying then
			resume = true
			-- The live pose buffer drains even behind a paused or replay
			-- camera. Its last samples must carry any visible faces with it.
			for _, item in active do
				if item.portrait and item.head.Parent then
					alignPortrait(item, layers, transforms)
				end
			end
		elseif next(active) then
			elapsed += dt * 60
			revealed = skin(active, settings, state, math.floor(elapsed), poses, layers, transforms, cut)
			resume = false
		end
		if #layers > 0 then
			workspace:BulkMoveTo(layers, transforms, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(layers)
			table.clear(transforms)
		end
		debug.profileend()
		if updateFaces and not replaying then
			updateFaces(dt, revealed or (cut and not resume))
		end
	end)
end

return MatchKits
