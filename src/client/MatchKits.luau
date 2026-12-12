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
				-- Match the chest number orientation used by the menu.
				if trim.Name == "Numéro poitrine" then
					local pitch, yaw, roll = offset:ToOrientation()
					offset = CFrame.new(-offset.X, offset.Y, offset.Z) * CFrame.fromOrientation(pitch, -yaw, -roll)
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
	-- Keep the character's render cluster separate from its neighbours.
	-- No humanoid navigation, animation state machine or name display.
	local group = Instance.new("Humanoid")
	group.Name = "Rendu"
	group.EvaluateStateMachine = false
	group.RequiresNeck = false
	group.BreakJointsOnDeath = false
	group.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	group.Parent = model
	Skeleton.update(model)
	model:SetAttribute("KitReady", true)
	rig.model:Destroy()
end

function MatchKits.bind()
	local preparing, active, order = {}, {}, {}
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
			active[model] = true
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

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		-- The rig is animated at 30 Hz. Update the soft joint inserts
		-- locally so their bone transforms need no extra network traffic.
		elapsed += dt
		if elapsed >= 1 / 30 then
			elapsed %= 1 / 30
			for model in active do
				Skeleton.update(model)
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
				preparing[model], active[model] = nil, true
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
