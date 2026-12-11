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
	retire(self.career)
	self.career.actor = actor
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

function Cast:update(dt, localEye, still)
	self.elapsed += dt
	self.sincePose += dt
	if self.elapsed < 1 / 24 then
		return
	end
	local step = math.min(self.sincePose, 0.15)
	self.sincePose = 0
	self.elapsed %= 1 / 24
	local groupVisible = localEye.Z > 66 and math.abs(localEye.X) < 19
	local lockerVisible = localEye.Z > 66 and localEye.X > 18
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
	-- Spread first entry into the gallery over several poses. Show the portrait first.
	local created = false
	local function update(marking, visible, index, scene, actors)
		if not visible or not marking.actor then
			if marking.rig and marking.rig.model.Parent then
				marking.rig.model.Parent = nil
			end
			return
		end
		local rig = marking.rig
		if not rig then
			if created and not still then
				return
			end
			created = true
			rig = FootballerModel.new(marking.actor)
			rig.model.Name = marking.name
			FootballerModel.prepareDisplay(rig)
			marking.rig = rig
		end
		if not still or not marking.still or not rig.model.Parent then
			if still and not marking.still then
				marking.motion:rest()
			end
			local target, attention, hand, nod = conversation(scene, index, actors)
			marking.motion:pose(rig, marking.facing, step, still, nil, target, attention, hand, nod)
		end
		marking.still = still
		if not rig.model.Parent then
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
