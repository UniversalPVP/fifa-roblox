local shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local profiles = require(shared.LegendProfiles)
local geometry = require(shared.FootballerModel)
local tailor = require(shared.FootballerSkeleton)
local museum = {}

-- Match the exhibition kit to the side featured in its season reference.
-- In a friendly, Config supplies the host colours and badge to all guests.
local exhibitionTeam = {
	[2005] = 18,
	[2000] = 41,
	[1970] = 46,
	[1986] = 47,
	[1997] = 23,
	[2004] = 11,
	[1974] = 138,
	[1999] = 12,
	[1994] = 44,
	[1992] = 138,
}

function museum.build(model, record)
	local kit = profiles.kits[record.uid]
	geometry.sculpture({
		id = "Millésime" .. record.year,
		name = record.name,
		number = kit.number,
		color = kit.color,
		accent = kit.accent,
		clubIndex = exhibitionTeam[record.year],
		kit = 1,
		foot = "D",
		previewLook = profiles.looks[record.uid],
	}, model)
end

function museum.fit(model)
	-- Apply the initial clothing fit after asynchronous mesh assignment.
	tailor.update(model)
end

function museum.frame(camera, model, view)
	local head = model:FindFirstChild("Tête")
	if not head then
		return
	end
	local scale = model:GetScale()
	local target = head.Position - Vector3.yAxis * (0.095 * scale)
	local height = (if view == 3 then 1.36 elseif view == 2 then 1.18 else 1.04) * scale
	local angle = if view == 2 then 40 elseif view == 3 then 87 else 0
	if view == 4 then
		target = Vector3.yAxis * (head.Position.Y + 0.39 * scale) * 0.5
		height = (target.Y + 0.12 * scale) * 2
		angle = 12
	end
	if view == 3 then
		target += Vector3.new(0, 0, if model.Name == "Millésime2005" then 0.092 else 0.036) * scale
	end
	local distance = 0.5 * height / math.tan(math.rad(camera.FieldOfView / 2))
	local facing = Vector3.new(math.sin(math.rad(angle)), 0.02, -math.cos(math.rad(angle))).Unit
	camera.CFrame = CFrame.lookAt(target + facing * distance, target)
end

return table.freeze(museum)
