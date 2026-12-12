-- Shared rest surface. Local X runs along the bar, Z into the goal.
local constants = require(script.Parent.Constants)
local f, t = constants.Field, constants.Ball
local Net = {}
local V = Vector3.new
Net.slope = t.NetInset / (f.GoalHeight - t.NetDrop)
Net.roof = t.NetDrop / (f.GoalDepth - t.NetInset)
function Net.frame(side)
	return CFrame.new(f.HalfLength * side, 0, 0) * CFrame.Angles(0, side * math.pi / 2, 0)
end
function Net.point(u, v, k)
	return V(u * f.GoalHalfWidth, v * (f.GoalHeight - k * t.NetDrop), k * (f.GoalDepth - v * t.NetInset))
end
-- First positive lobe pushes the mesh out. Tension then takes up the slack.
function Net.pulse(age)
	if age <= 0 or age >= t.NetDuration then
		return 0
	end
	local tail = math.max(age - 0.108, 0)
	local lobe = if age < 0.108 then math.sin(age * 14.5444) else math.cos(tail * 14)
	return lobe * math.exp(-tail * 4.85) * (1 - (age / t.NetDuration) ^ 2)
end
function Net.impulse(velocity, normal)
	local strike = math.max(0, -velocity:Dot(normal))
	local tangent = velocity + normal * strike
	local force = t.NetStretch * math.clamp((strike + 0.15 * tangent.Magnitude) / 97, 0, 1.26)
	return (-normal + tangent / math.max(60, strike) * 0.25).Unit * force
end
return table.freeze(Net)
