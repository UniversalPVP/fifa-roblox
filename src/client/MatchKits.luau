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
			parts[index] = part
			count += 1
		end
	end
	return if count == 15 then parts else nil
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
	-- The authoritative Motor6D rig must not acquire a client Humanoid.
	-- Its rigid head/boots would render ahead of the skinned jersey during replication.
	Skeleton.update(model)
	model:SetAttribute("KitReady", true)
	rig.model:Destroy()
end

-- Keep the contact shadow, silhouette and all close-up detail. Only small
-- shadow casters are dropped at TV distances, with hysteresis at each cut.
local function watch(model, seed)
	local items = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.CastShadow and part.Transparency < 1 then
			local core = (
				part:GetAttribute("RelativeSocket")
				and part.Name ~= "Sourcil"
				and part.Name ~= "Cou sculpté"
			)
				or part.Name == "Coiffure"
				or part.Name == "Visage sculpté"
			table.insert(items, { part, core and 2 or 1 })
			part:SetAttribute("MatchCaster", true)
		end
	end
	return { root = model.PrimaryPart, casters = items, level = 0, offset = seed }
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

local function skin(active, settings, state, sample)
	local view = workspace.CurrentCamera
	if not view then
		return
	end
	local frame, size = view.CFrame, view.ViewportSize
	local slope = math.tan(math.rad(view.FieldOfView) * 0.5)
	local aspect = size.X / math.max(1, size.Y)
	local quality = settings.quality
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
		shadows(item, level)
		item.far = far
		local stride = if protected or not far or quality == 3 then 2 elseif quality == 2 then 3 else 4
		local due = math.floor((sample + item.offset) / stride)
		if visible and (item.sample ~= due or item.stride ~= stride or not item.visible) then
			item.sample, item.stride = due, stride
			Skeleton.update(model)
		end
		item.visible = visible
	end
end

function MatchKits.bind(settings, current)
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

	local elapsed, sample = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt * 60
		local ticks = math.floor(elapsed)
		if ticks > 0 then
			elapsed -= ticks
			sample += ticks
			local state, replaying = current()
			if next(active) and state.phase ~= "Paused" and state.phase ~= "Menu" and not replaying then
				debug.profilebegin("PleinAxe Skin")
				skin(active, settings, state, sample)
				debug.profileend()
			end
		end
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
					job.rig = FootballerModel.new(FootballerModel.appearance(model))
					debug.profileend()
					built += 1
				end
			end
			if job.rig and placed < 2 and (job.rig.model:GetAttribute("SculptPending") or 0) == 0 then
				debug.profilebegin("PleinAxe Kit Mount")
				mount(model, job.rig, job.parts)
				preparing[model] = nil
				activate(model)
				debug.profileend()
				placed += 1
			end
			if (built == 2 and placed == 2) or os.clock() - began >= 0.003 then
				break
			end
		end
		table.clear(order)
	end)
end

return MatchKits
