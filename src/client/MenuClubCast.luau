local FootballerModel = require(game:GetService("ReplicatedStorage").PleinAxe.FootballerModel)
local Venue = require(script.Parent.MenuVenue)
local Architecture = require(script.Parent.MenuArchitecture)
local Gallery = require(script.Parent.MenuClubGallery)

local Cast = {}
Cast.__index = Cast

local function mark(position, yaw, name)
	return {
		position = Venue.origin + position,
		facing = CFrame.new(Venue.origin + position) * CFrame.Angles(0, yaw, 0),
		name = name,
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
		Architecture.light(lamp, Enum.NormalId.Front, Color3.fromRGB(255, 235, 213), 3.2, 15, 98, false)
	end
	return setmetatable({
		venue = venue,
		group = {
			mark(Gallery.presentation + Vector3.new(-3.12, -0.29, -0.55), -0.21, "Équipe · gauche"),
			mark(Gallery.presentation, -0.12, "Équipe · centre"),
			mark(Gallery.presentation + Vector3.new(3.12, -0.29, -0.63), 0.12, "Équipe · droite"),
		},
		career = mark(Vector3.new(35.6, 0.015, 85.65), -0.15, "Joueur carrière"),
		elapsed = 0,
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
end

function Cast:update(dt, localEye, still)
	self.elapsed += dt
	if self.elapsed < 1 / 24 then
		return
	end
	self.elapsed %= 1 / 24
	local groupVisible = localEye.Z > 66 and math.abs(localEye.X) < 19
	local lockerVisible = localEye.Z > 66 and localEye.X > 18
	local function update(marking, visible, phase)
		if not visible or not marking.actor then
			if marking.rig and marking.rig.model.Parent then
				marking.rig.model.Parent = nil
			end
			return
		end
		local rig = marking.rig
		if not rig then
			rig = FootballerModel.new(marking.actor)
			rig.model.Name = marking.name
			FootballerModel.prepareDisplay(rig)
			marking.rig = rig
		end
		if not still or not marking.still or not rig.model.Parent then
			FootballerModel.stand(rig, marking.facing, if still then 0 else time() + phase)
		end
		marking.still = still
		if not rig.model.Parent then
			rig.model.Parent = self.venue
		end
	end
	for i, marking in self.group do
		update(marking, groupVisible, i * 1.71)
	end
	update(self.career, lockerVisible, 0)
end

function Cast:destroy()
	for _, marking in self.group do
		retire(marking)
	end
	retire(self.career)
end

return Cast
