local Shared = game:GetService("ReplicatedStorage").PleinAxe
local FootballerModel = require(Shared.FootballerModel)
local Config = require(Shared.Config)
local Idle = require(script.Parent.MenuIdle)
local Venue = require(script.Parent.MenuVenue)
local Architecture = require(script.Parent.MenuArchitecture)
local Gallery = require(script.Parent.MenuClubGallery)

local Cast = {}
Cast.__index = Cast

local function mark(position, yaw, name, role, seed)
	return {
		position = Venue.origin + position,
		facing = CFrame.new(Venue.origin + position) * CFrame.Angles(0, yaw, 0),
		name = name,
		motion = Idle.new(role, seed),
	}
end

function Cast.new(venue)
	for _, x in { -2.0, 35.6 } do
		local aim = CFrame.lookAt(Vector3.new(x + 2.4, 7.12, 81.1), Vector3.new(x, 3.25, 86))
		local lamp = Architecture.part(
			venue,
			"Éclairage portrait",
			Vector3.new(1.45, 0.20, 0.34),
			aim,
			Architecture.colors.metal,
			Enum.Material.Metal
		)
		Architecture.light(lamp, Enum.NormalId.Front, Color3.fromRGB(255, 235, 213), 2.15, 15, 98, false)
	end
	return setmetatable({
		venue = venue,
		group = {
			mark(
				Gallery.presentation + Vector3.new(-3.12, -0.29, -0.55),
				-0.21,
				"Équipe · gauche",
				"Gallery",
				73
			),
			mark(Gallery.presentation, -0.12, "Équipe · centre", "Gallery", 151),
			mark(
				Gallery.presentation + Vector3.new(3.12, -0.29, -0.63),
				0.12,
				"Équipe · droite",
				"Gallery",
				239
			),
		},
		career = mark(Vector3.new(35.6, 0.015, 85.65), -0.15, "Joueur carrière", "Locker", 95),
		mate = mark(Vector3.new(39.2, 0.015, 86.8), 0.54, "Partenaire au vestiaire", "Warmup", 303),
		galleryTalk = { clock = -1.55, first = 1, second = 2, random = Random.new(81) },
		lockerTalk = { clock = -6.8, first = 2, second = 1, random = Random.new(409) },
		elapsed = 0,
		sincePose = 0,
	}, Cast)
end

local function retire(marking)
	if marking.pending then
		marking.pending.model:Destroy()
		marking.pending = nil
	end
	if marking.rig then
		marking.rig.model:Destroy()
		marking.rig = nil
	end
end

function Cast:lineup(roster, order, number)
	local slot = table.find(order, number) or 1
	local start = math.min(slot - (slot - 1) % 3, #order - 2)
	for i, marking in self.group do
		local actor = roster[order[start + i - 1]]
		if marking.actor ~= actor then
			retire(marking)
			marking.actor = actor
		end
	end
	self.selected = self.group[slot - start + 1]
end

function Cast:identity(actor)
	local lead = self.career
	-- Retain the single in-flight sculpt during drags. A new request replaces only the queued target.
	if lead.pending and (not actor.fitting or actor.fitting ~= lead.actor.fitting) then
		lead.pending.model:Destroy()
		lead.pending = nil
	end
	lead.refresh = true
	lead.actor = actor
	local number = if actor.number == 8 then 6 else 8
	if not self.mate.actor or self.mate.actor.clubIndex ~= actor.clubIndex or self.mate.actor.number ~= number then
		retire(self.mate)
		self.mate.actor = Config.newTeam("H", actor.clubIndex, 1, "4-3-3")[number]
	end
end

-- One clock for both partners: an opening remark, an acknowledgement, a reply, then a pause.
local function exchange(scene, dt, count)
	scene.clock += dt
	if scene.clock >= 5.7 then
		scene.clock = -scene.random:NextNumber(5.8, 10.3)
		scene.first = scene.second
		scene.second = (scene.first - 1 + scene.random:NextInteger(1, count - 1)) % count + 1
	end
end

local function cue(t, first, last)
	return math.sin(math.pi * math.clamp((t - first) / (last - first), 0, 1)) ^ 2
end

local function conversation(scene, index, actors)
	local t = scene.clock
	local opening = scene.first == index
	if t <= 0 or (not opening and index ~= scene.second) then
		return nil, 0, 0, 0
	end
	local peer = actors[if opening then scene.second else scene.first]
	local weight = math.min(math.clamp(t / 0.78, 0, 1), math.clamp((5.7 - t) / 0.95, 0, 1))
	weight = weight * weight * (3 - 2 * weight)
	local hand = if opening then cue(t, 0.55, 2.45) else cue(t, 2.69, 4.65)
	local nod = if opening then cue(t, 3.74, 4.40) else cue(t, 1.77, 2.40)
	return peer.position + Vector3.yAxis * 3.70, weight, hand, nod
end

local function prepare(marking)
	if not marking.actor or (marking.rig and not marking.refresh) then
		return false
	end
	-- Let update present an intermediate mesh while subsequent slider values coalesce.
	if marking.pending then
		return true
	end
	local rig = FootballerModel.new(marking.actor)
	rig.model.Name = marking.name
	FootballerModel.prepareDisplay(rig)
	marking.refresh = nil
	if marking.rig then
		marking.pending = rig
	else
		marking.rig = rig
	end
	return true
end

-- Start as soon as the route is confirmed. Prepare one actor per heartbeat
-- outside the rendered tree, prioritising the selected portrait. No work for
-- a room that the camera merely crosses on its way to another destination.
function Cast:prepareNext(shot)
	if shot == "Locker" then
		return prepare(self.career) or prepare(self.mate)
	elseif shot == "Gallery" then
		if self.selected and prepare(self.selected) then
			return true
		end
		for _, marking in self.group do
			if prepare(marking) then
				return true
			end
		end
	end
	return false
end

function Cast:update(dt, localEye, still, shot)
	self.elapsed += dt
	self.sincePose += dt
	local interval = if not still and (shot == "Locker" or shot == "Gallery") then 1 / 60 else 1 / 24
	if self.elapsed < interval then
		return
	end
	local step = math.min(self.sincePose, 0.15)
	self.sincePose = 0
	self.elapsed %= interval
	-- Start submitting portraits before the camera reaches their door. Keep
	-- the outgoing cast visible until it is no longer in the field of view.
	local groupVisible = (shot == "Gallery" and localEye.Z > 42)
		or (self.groupVisible and localEye.Z > 66 and math.abs(localEye.X) < 19)
	local lockerVisible = (shot == "Locker" and localEye.Z > 42)
		or (self.lockerVisible and localEye.Z > 66 and localEye.X > 18)
	self.groupVisible, self.lockerVisible = groupVisible, lockerVisible
	if still and not self.still then
		self.galleryTalk.clock, self.lockerTalk.clock = -2.0, -3.2
	end
	self.still = still
	if groupVisible and not still then
		exchange(self.galleryTalk, step, #self.group)
	end
	if lockerVisible and not still and self.career.actor then
		exchange(self.lockerTalk, step, 2)
	end
	-- Spread the first GPU uploads, not only the Lua work, across frames.
	local mounted = false
	local function update(marking, visible, index, scene, actors)
		if not visible or not marking.actor then
			if marking.rig and marking.rig.model.Parent then
				marking.rig.model.Parent = nil
			end
			return
		end
		-- Keep the previous pose on screen until every surface of the new fit is ready.
		if marking.pending and (marking.pending.model:GetAttribute("SculptPending") or 0) == 0 then
			marking.rig.model:Destroy()
			marking.rig, marking.pending = marking.pending, nil
		end
		local rig = marking.rig
		if
			not rig
			or (
				not rig.model.Parent
				and ((mounted and not still) or (rig.model:GetAttribute("SculptPending") or 0) > 0)
			)
		then
			return
		end
		local view = marking.actor.fitting
		if view or not still or not marking.still or not rig.model.Parent then
			if still and not marking.still then
				marking.motion:rest()
			end
			local target, attention, hand, nod = conversation(scene, index, actors)
			local facing = marking.facing
			if view then
				target, attention, hand, nod = nil, 0, 0, 0
				facing = CFrame.new(marking.position) * CFrame.Angles(0, view.rotation, 0)
				if rig.previewMotion ~= view.motion then
					if marking.motion.previewMotion ~= view.motion then
						marking.motion.time = 0
					end
					marking.motion.previewMotion = view.motion
					rig.previewMotion = view.motion
				end
			end
			marking.motion:pose(
				rig,
				facing,
				step,
				still and not (view and view.motion ~= "Rest"),
				nil,
				target,
				attention,
				hand,
				nod
			)
		end
		marking.still = still
		if not rig.model.Parent then
			mounted = true
			rig.model.Parent = self.venue
		end
	end
	local first = table.find(self.group, self.selected) or 2
	for offset = 0, #self.group - 1 do
		local i = (first + offset - 1) % #self.group + 1
		update(self.group[i], groupVisible, i, self.galleryTalk, self.group)
	end
	local locker = { self.career, self.mate }
	for i, marking in locker do
		update(marking, lockerVisible, i, self.lockerTalk, locker)
	end
end

function Cast:destroy()
	for _, marking in self.group do
		retire(marking)
	end
	retire(self.career)
	retire(self.mate)
end

return Cast
