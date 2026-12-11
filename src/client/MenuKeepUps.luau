local Pose = require(game:GetService("ReplicatedStorage").PleinAxe.AthletePose)

local KeepUps = {}
local v = Vector3.new
local durations = { 0.71, 0.81, 0.69, 0.76 }
local heights = { 0.69, 0.90, 0.64, 0.79 }
local scoopAt, releaseAt = 0.65, 1.12
local flightsEnd = releaseAt
for _, duration in durations do
	flightsEnd += duration
end
KeepUps.duration = flightsEnd + 1.12

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function KeepUps.stance(side)
	return v(side * 0.35, Pose.BootHeight, if side > 0 then -0.11 else 0.09)
end

-- Times, feet and ball share the same contact points in the unscaled actor frame.
function KeepUps.sample(t, radius, lead)
	local ground = v(lead * 0.38, radius, -0.76)
	local toeHeight = radius - Pose.BootHeight
	local function scoop(u)
		local angle = smooth(u) * math.pi * 0.5
		local shoe = v(lead * 0.38, Pose.BootHeight + 0.31 * smooth(u), -0.53 + radius - radius * smooth(u))
		local ball = shoe + v(0, toeHeight, -0.23) + v(0, math.sin(angle), -math.cos(angle)) * radius
		return shoe, ball
	end
	local function strike(side)
		return v(side * 0.38, Pose.BootHeight + 0.31, -0.53)
	end
	local function lift(side, reach)
		local rest = KeepUps.stance(side)
		return rest:Lerp(strike(side), reach) + Vector3.yAxis * (math.sin(reach * math.pi) * 0.095)
	end
	local active, other, ball, load = KeepUps.stance(lead), KeepUps.stance(-lead), ground, 0
	if t < scoopAt then
		local u = smooth((t - 0.15) / (scoopAt - 0.15))
		active = active:Lerp(scoop(0), u) + Vector3.yAxis * math.sin(u * math.pi) * 0.10
		load = u
	elseif t < releaseAt then
		active, ball = scoop((t - scoopAt) / (releaseAt - scoopAt))
		load = 1
	elseif t < flightsEnd then
		local start = releaseAt
		for i, duration in durations do
			if t < start + duration then
				local u = math.clamp((t - start) / duration, 0, 1)
				local departing = if i % 2 == 1 then lead else -lead
				local from = lift(departing, 1 - smooth((u - 0.04) / 0.46))
				local follow = math.sin(math.pi * math.min(u / 0.32, 1)) ^ 2
				from += v(0, 0.10, -0.055) * follow
				local to = lift(-departing, smooth((u - 0.44) / 0.56))
				if departing == lead then
					active, other = from, to
				else
					active, other = to, from
				end
				local top = v(0, toeHeight + radius, -0.23)
				-- A few frames of compression at the instep keep a sampled contact visible.
				local edge = math.min(u, 1 - u)
				local flight = u
				if edge < 0.085 then
					local s = edge / 0.085
					local cushion = 0.085 * s * s * (2 - s)
					flight = if u < 0.5 then cushion else 1 - cushion
				end
				ball = strike(departing):Lerp(strike(-departing), flight)
					+ top
					+ Vector3.yAxis * (4 * heights[i] * flight * (1 - flight))
				load = (if departing == lead then 1 else -1) * (1 - 2 * smooth((u - 0.18) / 0.64))
				break
			end
			start += duration
		end
	else
		local down = t - flightsEnd
		active, ball = scoop(1 - down / 0.52)
		local recover = smooth((down - 0.52) / 0.49)
		active = active:Lerp(KeepUps.stance(lead), recover) + Vector3.yAxis * math.sin(recover * math.pi) * 0.085
		load = 1 - recover
	end
	local spin = math.pi * 4 * smooth((t - scoopAt) / (flightsEnd + 0.52 - scoopAt))
	return if lead == -1 then active else other, if lead == 1 then active else other, ball, spin, -lead * load
end

return KeepUps
