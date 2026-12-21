local Pose = require(game:GetService("ReplicatedStorage").PleinAxe.AthletePose)

local KeepUps = {}
local v = Vector3.new
local scoopAt, releaseAt = 0.65, 1.12
-- Side is relative to the preferred foot. Each arc ends at the starting
-- point of the next one, including when a player uses the same boot twice.
local routines = {
	{
		{ side = -1, time = 0.71, lift = 0.69 },
		{ side = 1, time = 0.81, lift = 0.90 },
		{ side = -1, time = 0.69, lift = 0.64 },
		{ side = 1, time = 0.76, lift = 0.79 },
	},
	{
		{ side = 1, time = 0.49, lift = 0.33 },
		{ side = 1, time = 0.57, lift = 0.45 },
		{ side = -1, time = 0.78, lift = 0.83 },
		{ side = 1, time = 0.62, lift = 0.53 },
	},
	{
		{ side = -1, time = 0.68, lift = 0.63 },
		{ side = 1, time = 0.92, lift = 1.13, thigh = true },
		{ side = -1, time = 0.87, lift = 1.02 },
		{ side = 1, time = 0.68, lift = 0.63 },
	},
}
local lengths = {}
for index, routine in routines do
	local length = releaseAt
	for _, arc in routine do
		length += arc.time
	end
	lengths[index] = length
end
KeepUps.count = #routines
KeepUps.settleTime = 1.18

function KeepUps.durationFor(index)
	return lengths[index or 1] + 1.12
end

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function KeepUps.stance(side)
	return v(side * 0.35, Pose.BootHeight, if side > 0 then -0.11 else 0.09)
end

local function scoop(u, lead, radius)
	local toeHeight = radius - Pose.BootHeight
	local s = smooth(u)
	local angle = s * math.pi * 0.5
	local shoe = v(lead * 0.38, Pose.BootHeight + 0.31 * s, -0.53 + radius * (1 - s))
	local ball = shoe + v(0, toeHeight, -0.23) + v(0, math.sin(angle), -math.cos(angle)) * radius
	return shoe, ball
end

local function strike(side, thigh)
	return if thigh then v(side * 0.34, 0.914, -0.43) else v(side * 0.38, Pose.BootHeight + 0.31, -0.53)
end

local function lift(side, reach, thigh)
	local rest = KeepUps.stance(side)
	return rest:Lerp(strike(side, thigh), reach) + Vector3.yAxis * (math.sin(reach * math.pi) * 0.095)
end

local function contact(side, thigh, radius)
	if thigh then
		return v(side * 0.19, 2.025 + radius, -0.665)
	end
	return strike(side, false) + v(0, 2 * radius - Pose.BootHeight, -0.23)
end

-- Times, feet and ball share the same contact points in the unscaled actor frame.
function KeepUps.sample(t, radius, lead, index)
	local flightsEnd = lengths[index or 1]
	local ground = v(lead * 0.38, radius, -0.76)
	local active, other, ball, load = KeepUps.stance(lead), KeepUps.stance(-lead), ground, 0
	if t < scoopAt then
		local u = smooth((t - 0.15) / (scoopAt - 0.15))
		active = active:Lerp(scoop(0, lead, radius), u) + Vector3.yAxis * math.sin(u * math.pi) * 0.10
		load = u
	elseif t < releaseAt then
		active, ball = scoop((t - scoopAt) / (releaseAt - scoopAt), lead, radius)
		load = 1
	elseif t < flightsEnd then
		local start = releaseAt
		local departing, thigh = lead, false
		for _, arc in routines[index or 1] do
			local arriving = arc.side * lead
			if t < start + arc.time then
				local u = math.clamp((t - start) / arc.time, 0, 1)
				local follow = math.sin(math.pi * math.min(u / 0.32, 1)) ^ 2
				if departing == arriving then
					-- The ankle stays off the ground during the quick instep taps.
					local dip = math.sin(u * math.pi) ^ 2
					active = strike(lead, false) + v(0, -0.17, 0.11) * dip + v(0, 0.065, -0.021) * follow
				else
					local from = lift(departing, 1 - smooth((u - 0.04) / 0.46), thigh)
					from += v(0, if thigh then 0.038 else 0.10, -0.055) * follow
					local to = lift(arriving, smooth((u - 0.50) / 0.50), arc.thigh)
					if departing == lead then
						active, other = from, to
					else
						active, other = to, from
					end
				end
				-- A few frames of compression at the instep keep a sampled contact visible.
				local edge = math.min(u, 1 - u)
				local flight = u
				if edge < 0.085 then
					local s = edge / 0.085
					local cushion = 0.085 * s * s * (2 - s)
					flight = if u < 0.5 then cushion else 1 - cushion
				end
				ball = contact(departing, thigh, radius):Lerp(contact(arriving, arc.thigh, radius), flight)
					+ Vector3.yAxis * (4 * arc.lift * flight * (1 - flight))
				load = (departing + (arriving - departing) * smooth((u - 0.18) / 0.64)) * lead
				break
			end
			start += arc.time
			departing, thigh = arriving, arc.thigh == true
		end
	else
		local down = t - flightsEnd
		active, ball = scoop(1 - down / 0.52, lead, radius)
		local recover = smooth((down - 0.52) / 0.49)
		active = active:Lerp(KeepUps.stance(lead), recover) + Vector3.yAxis * math.sin(recover * math.pi) * 0.085
		load = 1 - recover
	end
	local spin = math.pi * 4 * smooth((t - scoopAt) / (flightsEnd + 0.52 - scoopAt))
	return if lead == -1 then active else other, if lead == 1 then active else other, ball, spin, -lead * load
end

return KeepUps
