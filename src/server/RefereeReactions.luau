local RefereeReactions = {}

local neutral = table.freeze({
	pitch = 0,
	roll = 0,
	rise = 0,
	advance = 0,
	brace = 0,
	headYaw = 0,
	headRoll = 0,
	headPitch = 0,
	arm = 0,
	counterArm = 0,
	spread = 0,
	flex = 0,
})
RefereeReactions.Neutral = neutral

-- End every reaction at the underlying match pose so the next restart has no pose to clear.
local stumble = {
	{
		0.21,
		{
			pitch = -0.29,
			roll = -0.39,
			rise = -0.29,
			advance = 0.17,
			brace = 0.62,
			arm = 0.63,
			counterArm = -0.08,
			spread = 0.37,
			headPitch = 0.21,
		},
	},
	{
		0.46,
		{ pitch = 0.11, roll = 0.19, rise = -0.18, brace = 0.39, arm = -0.18, counterArm = 0.38, spread = 0.24 },
	},
	{ 1, neutral },
}
local fall = {
	{
		0.16,
		{
			pitch = 0.19,
			roll = 0.53,
			rise = -0.54,
			advance = 0.21,
			brace = 0.79,
			arm = 0.65,
			counterArm = 0.30,
			spread = 0.38,
			headPitch = -0.11,
		},
	},
	{
		0.40,
		{
			pitch = 0.37,
			roll = 1.17,
			rise = -1.32,
			advance = 0.18,
			brace = 0.96,
			arm = 0.44,
			counterArm = 0.59,
			spread = 0.29,
			flex = 0.43,
			headRoll = -0.23,
		},
	},
	{
		0.54,
		{
			pitch = 0.25,
			roll = 0.97,
			rise = -1.18,
			brace = 0.89,
			arm = 0.64,
			counterArm = 0.39,
			spread = 0.24,
			flex = 0.38,
			headRoll = -0.21,
		},
	},
	{
		0.76,
		{
			pitch = -0.31,
			roll = 0.37,
			rise = -0.53,
			advance = 0.12,
			brace = 0.74,
			arm = 0.34,
			counterArm = 0.63,
			spread = 0.15,
			flex = 0.37,
			headPitch = 0.15,
		},
	},
	{ 1, neutral },
}
local openHands = {
	{
		0.24,
		{
			pitch = 0.08,
			roll = -0.09,
			arm = 1.26,
			counterArm = 1.17,
			spread = 0.53,
			flex = 0.36,
			headPitch = 0.09,
		},
	},
	{
		0.57,
		{
			pitch = 0.11,
			roll = -0.05,
			arm = 1.05,
			counterArm = 0.85,
			spread = 0.51,
			flex = 0.34,
			headPitch = 0.06,
		},
	},
	{ 0.79, { pitch = 0.02, roll = 0.04, arm = 0.39, counterArm = 0.16, spread = 0.14, flex = 0.11 } },
	{ 1, neutral },
}
local headShake = {
	{
		0.22,
		{
			pitch = 0.06,
			headYaw = 0.27,
			headRoll = -0.10,
			arm = 0.36,
			counterArm = 0.17,
			spread = 0.26,
			flex = 0.14,
		},
	},
	{
		0.43,
		{
			pitch = -0.02,
			headYaw = -0.23,
			headRoll = 0.11,
			arm = 0.47,
			counterArm = 0.23,
			spread = 0.21,
			flex = 0.20,
		},
	},
	{ 0.64, { pitch = 0.02, headYaw = 0.16, headRoll = -0.07, arm = 0.20, spread = 0.12 } },
	{ 1, neutral },
}
local exchange = {
	{
		0.22,
		{
			pitch = -0.09,
			roll = 0.08,
			arm = 1.28,
			counterArm = 0.29,
			spread = 0.26,
			flex = 0.37,
			headPitch = -0.19,
		},
	},
	{
		0.45,
		{
			pitch = -0.10,
			roll = 0.08,
			arm = 0.91,
			counterArm = 0.30,
			spread = 0.31,
			flex = 0.40,
			headPitch = -0.08,
		},
	},
	{
		0.65,
		{
			pitch = 0.04,
			roll = -0.08,
			arm = 0.69,
			counterArm = 0.12,
			spread = 0.21,
			flex = 0.19,
			headPitch = 0.05,
		},
	},
	{ 1, neutral },
}
local offside = {
	{
		0.27,
		{
			pitch = 0.08,
			roll = -0.05,
			arm = 0.87,
			counterArm = 0.30,
			spread = 0.28,
			flex = 0.38,
			headPitch = 0.08,
		},
	},
	{
		0.55,
		{
			pitch = -0.07,
			headYaw = -0.11,
			arm = 0.52,
			counterArm = 0.13,
			spread = 0.20,
			flex = 0.18,
			headPitch = -0.19,
		},
	},
	{ 0.78, { pitch = -0.04, headYaw = 0.07, arm = 0.16, spread = 0.07, headPitch = -0.09 } },
	{ 1, neutral },
}
local watch = {
	{ 0.27, { pitch = 0.03, roll = 0.03, arm = 0.15, spread = 0.08, flex = 0.06, headPitch = 0.07 } },
	{ 0.59, { roll = 0.01, arm = 0.08, spread = 0.05, headPitch = 0.04 } },
	{ 1, neutral },
}

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function positionOf(decision, actor)
	local recorded = decision.positions and decision.positions[actor]
	return recorded and recorded.pos or actor.pos
end

local function sampleProfile(profile, start, duration, age, endAt, mirror, mood, lookAt)
	local length = math.min(duration, endAt - start)
	local progress = (age - start) / math.max(length, 0.01)
	if progress <= 0 or progress >= 1 then
		return nil
	end

	local before, after = { 0, neutral }, profile[#profile]
	for _, frame in profile do
		if progress <= frame[1] then
			after = frame
			break
		end
		before = frame
	end
	local mix = smooth((progress - before[1]) / (after[1] - before[1]))
	local reaction = {
		mirror = mirror,
		lookAt = lookAt,
		lookWeight = smooth(progress * 7) * smooth((1 - progress) * 4),
		mood = if progress > 0.08 and progress < 0.88 then mood else nil,
	}
	for channel in neutral do
		local first = before[2][channel] or 0
		reaction[channel] = first + ((after[2][channel] or 0) - first) * mix
	end
	return reaction
end

function RefereeReactions.sample(decision, actor, time: number, phase: string, officialPosition: Vector3?)
	if not decision or actor.sentOff or phase == "Menu" or phase == "Fulltime" or phase == "Halftime" then
		return nil
	end
	local age, duration = time - decision.at, decision.duration
	if age <= 0 or age >= duration then
		return nil
	end
	local style = decision.style or 0
	local spot = decision.contactPoint or decision.point
	local mirror = if (style + (actor.index or 1)) % 2 == 0 then 1 else -1
	local direction = decision.contactDirection
	if direction and actor == decision.victim then
		local lateral = actor.face.Z * direction.X - actor.face.X * direction.Z
		if math.abs(lateral) > 0.2 then
			mirror = math.sign(lateral)
		end
	end

	if decision.kind == "Advantage" then
		-- The ball is still live. Only the player who felt the contact reacts.
		return if phase == "Playing" and actor == decision.victim
			then sampleProfile(stumble, 0, 0.54, age, duration, mirror, "effort", nil)
			else nil
	end
	if phase ~= "FreeKick" and phase ~= "Penalty" then
		return nil
	end
	if actor == decision.offender then
		if decision.kind == "Offside" then
			return sampleProfile(
				offside,
				0.11,
				0.88,
				age,
				duration,
				mirror,
				"disappointed",
				officialPosition or spot
			)
		end
		local start = if decision.slide then 0.40 else 0.16
		if decision.exchange and age < 0.91 and decision.victim then
			local look = positionOf(decision, decision.victim)
			return sampleProfile(exchange, start, 0.91 - start, age, duration, mirror, "protest", look)
		end
		if decision.exchange then
			return sampleProfile(headShake, 0.91, 0.50, age, duration, mirror, "protest", officialPosition or spot)
		end
		local profile = if style % 3 == 0 then watch elseif style % 3 == 1 then headShake else openHands
		local mood = if profile == watch then "focus" else "protest"
		return sampleProfile(profile, start, 0.91, age, duration, mirror, mood, officialPosition or spot)
	end
	if actor == decision.victim then
		if decision.recalled then
			return sampleProfile(watch, 0.08, 0.72, age, duration, mirror, "focus", officialPosition or spot)
		end
		local moved = (positionOf(decision, actor) - actor.pos).Magnitude
		local falls = decision.slide and style % 3 ~= 0 and not decision.exchange and moved < 4.5
		local reaction = sampleProfile(
			if falls then fall else stumble,
			0,
			if falls then 1.24 else 0.59,
			age,
			duration,
			mirror,
			"effort",
			nil
		)
		if reaction then
			return reaction
		end
		if decision.exchange and decision.offender then
			local look =
				positionOf(decision, decision.offender):Lerp(officialPosition or spot, smooth((age - 0.90) / 0.24))
			return sampleProfile(exchange, 0.59, 0.76, age, duration, -mirror, "protest", look)
		end
		return sampleProfile(
			watch,
			if falls then 1.24 else 0.59,
			0.48,
			age,
			duration,
			mirror,
			"focus",
			officialPosition or spot
		)
	end
	if
		actor.keeper
		or ((actor.index or 1) + style) % 4 ~= 0
		or (positionOf(decision, actor) - spot).Magnitude > 11
	then
		return nil
	end
	return sampleProfile(watch, 0.19, 0.92, age, duration, mirror, "focus", officialPosition or spot)
end

return table.freeze(RefereeReactions)
