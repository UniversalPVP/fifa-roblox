local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Pose = require(Shared.AthletePose)
local Pack = require(Shared.SoccerPack)

local KeepUps = {}
local v = Vector3.new
local scoopAt, releaseAt = 0.65, 1.12
local settle = 1.18
local restYaw, tapYaw = -0.09, 0.055
-- Signed source frames at rising toe contacts, 60 Hz. Negative is left.
-- The takes include resets, walks to retrieve the ball and false starts.
-- Keep each uninterrupted run together, including changes of support.
local routines = {
	{ id = 4, hits = { -87, -130, -165, -212, -252, 279, 325, 371, 410 } },
	{ id = 5, hits = { 512, 555, 600, 645, 684, -711, -756, -796 } },
	{ id = 6, hits = { -150, -198, -245, 278, 319, 356, 402 } },
	{ id = 4, hits = { -499, -542, -587, -631, -679, -725, 752, 789, 824, 857 } },
	{ id = 5, hits = { -10, -60, -110, -163, 198, 241, 276, 312, -342, -377, -419 } },
	{ id = 6, hits = { -562, -600, -644, -685, 720, 758, 796 } },
	{ id = 4, hits = { -980, -1018, -1058, -1103, -1138, 1165, 1203, 1243, 1280 } },
	{ id = 5, hits = { 926, 960, 1004 } },
	{ id = 6, hits = { -965, -1001, -1048, -1081, 1115, 1148, 1188 } },
}
KeepUps.count = #routines
KeepUps.settleTime = settle

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function KeepUps.stance(side)
	return v(side * 0.35, Pose.BootHeight, if side > 0 then -0.11 else 0.09)
end

local function finish(hits)
	return releaseAt + (math.abs(hits[#hits]) - math.abs(hits[1])) / 60
end

function KeepUps.durationFor(index)
	return finish(routines[index or 1].hits) + 1.32
end

-- Translate both captured ankles together so the loaded sole stays on the grass.
-- Preserve the actual height differential and the direction of the rising instep.
local function boot(sample, side)
	local ankle = if side < 0 then sample.left else sample.right
	local planted = if side < 0 then sample.right else sample.left
	local toe = if side < 0 then sample.leftToe else sample.rightToe
	local height = math.clamp((ankle.Y - planted.Y) * 0.85 + 0.035, 0.032, 1.12)
	local pitch = math.clamp((toe.Y + 0.32) * 0.55, -0.15, 0.30) * smooth(height / 0.15)
	-- The captured ankle is relative to its own hip. In the fixed menu
	-- stance the pelvis already shifts towards the other foot. Let the
	-- instep converge under the ball and open it back up on the way down.
	local swing = smooth((height - 0.025) / 0.17)
	local lane = 0.128 + 0.048 * math.tanh(4 * side * ankle.X)
	local lateral = 0.30 + (lane - 0.30) * swing
	local reach = math.clamp(-ankle.Z * 0.78 + 0.13, 0.09, 1.07)
	return v(side * lateral, Pose.BootHeight + height, -reach), pitch
end

local function instep(point, pitch, side, radius)
	local rotation = CFrame.Angles(pitch, tapYaw * side, 0)
	return point + rotation * v(0, 0.068 + radius, -0.201)
end

local function take(routine, frame, mirror, output)
	return Pack.at(routine.id, math.max(0, frame - 1) / 60, mirror, output)
end

-- Compute the ball endpoints once from the same retargeted samples used to
-- animate the player. A different scale changes the radius in actor space.
local function endpoints(routine, sign, radius)
	local saved = routine[sign]
	if saved and saved.radius == radius then
		return saved
	end
	local contacts = { radius = radius }
	for i, hit in routine.hits do
		local side = math.sign(hit) * sign
		local sample = take(routine, math.abs(hit), sign < 0)
		local point, pitch = boot(sample, side)
		contacts[i] = { point = point, pitch = pitch, side = side, center = instep(point, pitch, side, radius) }
	end
	routine[sign] = contacts
	return contacts
end

local function approach(side, radius)
	return v(side * 0.38, Pose.BootHeight, -0.76 + radius + 0.321)
end

-- No ball was recorded in the source FBX. Insert the scoop and cushion
-- outside the uninterrupted captured taps. Keep the sphere on the boot.
local function rollOntoBoot(u, contact, radius)
	local s = smooth(u)
	local pivot = approach(contact.side, radius)
	local shoe = pivot:Lerp(contact.point, s)
	local angle = math.pi * 0.5 * s
	local toe = v(0, radius - Pose.BootHeight, -0.321):Lerp(v(0, 0.068, -0.201), s)
	local turn = CFrame.Angles(contact.pitch * s, tapYaw * contact.side * s, 0)
	return shoe, contact.pitch * s, shoe + turn * (toe + v(0, math.sin(angle), -math.cos(angle)) * radius)
end

function KeepUps.sample(t, radius, lead, index, output)
	local routine = routines[index or 1]
	local hits = routine.hits
	local first, last = math.abs(hits[1]), math.abs(hits[#hits])
	local endTime = finish(hits)
	local sign = lead * math.sign(hits[1])
	local side, load, pitch, rollAngle = lead, 0, 0, 0
	local yaw = tapYaw
	local ball = v(lead * 0.38, radius, -0.76)
	local shoe = KeepUps.stance(lead)
	local frame = first + (t - releaseAt) * 60
	local weight = smooth((t - 0.24) / 0.74) * (1 - smooth((t - endTime) / 0.76))
	local sample = if weight > 0
		then take(routine, math.clamp(frame, first - 36, last + 32), sign < 0, output)
		else nil
	if t < scoopAt then
		local u = smooth((t - 0.15) / (scoopAt - 0.15))
		shoe = shoe:Lerp(approach(lead, radius), u) + Vector3.yAxis * (math.sin(math.pi * u) * 0.09)
		yaw = restYaw * (1 - u)
		load = -lead * u
	else
		local contacts = endpoints(routine, sign, radius)
		if t < releaseAt then
			local u = (t - scoopAt) / (releaseAt - scoopAt)
			shoe, pitch, ball = rollOntoBoot(u, contacts[1], radius)
			yaw = tapYaw * smooth(u)
			load = -lead
		elseif t < endTime then
			for i = 1, #hits - 1 do
				local a, b = math.abs(hits[i]), math.abs(hits[i + 1])
				if frame < b or i == #hits - 1 then
					local u = math.clamp((frame - a) / (b - a), 0, 1)
					local from, to = contacts[i], contacts[i + 1]
					local transfer = smooth((u - 0.14) / 0.72)
					load = -from.side + (from.side - to.side) * transfer
					side = if u < 0.5 then from.side else to.side
					shoe, pitch = boot(sample, side)
					if from.side ~= to.side then
						-- Land with the support foot's angle. A grounded boot
						-- must not swivel when the other foot plays the ball.
						local swing = smooth(math.abs(2 * u - 1))
						shoe = KeepUps.stance(side):Lerp(shoe, swing)
						pitch *= swing
						yaw = restYaw + (tapYaw - restYaw) * swing
					end
					local seconds = (b - a) / 60
					local arc = 9.5 * seconds * seconds * u * (1 - u)
					ball = from.center:Lerp(to.center, u) + Vector3.yAxis * arc
					break
				end
			end
		else
			local down = t - endTime
			local landing = contacts[#hits]
			side = landing.side
			shoe, pitch, ball = rollOntoBoot(1 - down / 0.50, landing, radius)
			local recover = smooth((down - 0.50) / 0.62)
			yaw = tapYaw * smooth(1 - down / 0.50) + restYaw * recover
			if side ~= lead then
				-- The instep carries the ball inward before it touches the turf.
				-- Carry velocity at release equals the initial rolling velocity.
				local carry = 0.19 * math.min(1, down / 0.50) ^ 3.75
				local u = math.clamp((down - 0.50) / 0.8, 0, 1)
				local roll = 0.57 * u * (2 - u)
				ball += v(lead * (carry + roll), 0, 0)
				shoe += v(lead * (carry + 0.1 * math.sin(math.pi * u)), 0, 0)
				rollAngle = lead * (0.57 * smooth(down / 0.50) - roll) / radius
			end
			shoe = shoe:Lerp(KeepUps.stance(side), recover) + Vector3.yAxis * math.sin(recover * math.pi) * 0.07
			load = -side * (1 - recover)
		end
	end
	local spin = math.pi * 2 * (#hits - 1) * smooth((t - scoopAt) / (endTime + 0.5 - scoopAt))
	local left = if side < 0 then shoe else KeepUps.stance(-1)
	local right = if side > 0 then shoe else KeepUps.stance(1)
	return left,
		right,
		ball,
		spin,
		load,
		sample,
		weight,
		if side < 0 then pitch else 0,
		if side > 0 then pitch else 0,
		rollAngle,
		if side < 0 then yaw else restYaw,
		if side > 0 then yaw else restYaw
end

return KeepUps
