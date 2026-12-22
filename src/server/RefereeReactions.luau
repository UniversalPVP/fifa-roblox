local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Math = require(Shared.FieldMath)
local Constants = require(Shared.Constants)
local Tune = Constants.Match

local RefereeReactions = {}

local neutral = table.freeze({
	extension = 0,
	tuck = 0,
	ground = 0,
	braceHand = 0,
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
			pitch = -0.255,
			extension = 0.31,
			tuck = 0.14,
			roll = -0.33,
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
		{
			pitch = 0.08,
			roll = 0.15,
			extension = -0.08,
			tuck = -0.08,
			rise = -0.16,
			brace = 0.39,
			arm = -0.18,
			counterArm = 0.38,
			spread = 0.24,
		},
	},
	{ 1, neutral },
}
local fall = {
	{
		0.16,
		{
			pitch = 0.11,
			extension = 0.50,
			tuck = 0.19,
			ground = 0.31,
			roll = 0.46,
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
			pitch = 0.29,
			extension = 1.27,
			tuck = 0.37,
			ground = 1,
			braceHand = 1,
			roll = 1.29,
			rise = -1.61,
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
			pitch = 0.20,
			extension = 1.01,
			tuck = 0.25,
			ground = 0.96,
			braceHand = 0.98,
			roll = 1.09,
			rise = -1.44,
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
			pitch = -0.39,
			extension = 0.47,
			tuck = 0.29,
			ground = 0.40,
			braceHand = 0.22,
			roll = 0.33,
			rise = -0.77,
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
-- A nearby teammate lowers both hands to calm the offender. The short
-- second downward beat answers the appeal without delaying the whistle.
local calm = {
	{ 0.20, { arm = 1.28, counterArm = 1.10, flex = 0.23, spread = 0.26, pitch = 0.04, headPitch = -0.11 } },
	{ 0.37, { arm = 0.82, counterArm = 0.72, flex = 0.08, spread = 0.25, headPitch = 0.09 } },
	{ 0.53, { arm = 1.14, counterArm = 1.05, flex = 0.20, spread = 0.21, headPitch = -0.03 } },
	{ 0.72, { arm = 0.62, counterArm = 0.45, spread = 0.19, headPitch = 0.10 } },
	{ 1, neutral },
}
local acknowledge = {
	{ 0.26, { arm = 1.82, counterArm = 0.12, spread = 0.13, flex = 0.32, headPitch = 0.17 } },
	{ 0.49, { arm = 1.95, counterArm = 0.12, spread = 0.18, flex = 0.37, headPitch = 0.04 } },
	{ 0.74, { arm = 0.68, spread = 0.12, headPitch = 0.21 } },
	{ 1, neutral },
}
local pointing = {
	{ 0.20, { arm = 0.98, counterArm = 0.28, spread = 0.41, flex = 0.14, headPitch = 0.16 } },
	{ 0.42, { arm = 1.57, counterArm = 0.38, spread = 0.25, flex = 0.12, headPitch = 0.03 } },
	{ 0.63, { arm = 0.78, counterArm = 0.57, spread = 0.38, flex = 0.41, headYaw = -0.13 } },
	{ 0.80, { arm = 0.33, counterArm = 0.39, spread = 0.24, flex = 0.34, headYaw = 0.10 } },
	{ 1, neutral },
}
local retreat = {
	{ 0.19, { arm = 1.28, counterArm = 1.11, spread = 0.44, flex = 0.44, pitch = -0.15, rise = -0.06 } },
	{ 0.48, { arm = 0.82, counterArm = 0.80, spread = 0.39, flex = 0.40, pitch = -0.11, headYaw = -0.13 } },
	{ 0.76, { arm = 0.21, counterArm = 0.15, spread = 0.18, headPitch = 0.13 } },
	{ 1, neutral },
}
local dismiss = {
	{ 0.20, { arm = 0.76, counterArm = 0.43, spread = 0.37, flex = 0.41, headPitch = -0.18 } },
	{ 0.47, { arm = 0.49, counterArm = 0.35, spread = 0.27, flex = 0.38, headYaw = -0.18, pitch = -0.08 } },
	{ 0.71, { arm = 0.19, counterArm = 0.24, spread = 0.12, headPitch = 0.29, pitch = 0.11 } },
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

local function slope(x, duration)
	local phase = math.clamp(x / duration, 0, 1)
	return 6 * phase * (1 - phase) / duration
end

local function positionOf(decision, actor)
	local recorded = decision.positions and decision.positions[actor]
	return recorded and recorded.pos or actor.pos
end

function RefereeReactions.stage(decision, age: number): string
	if decision.kind == "Advantage" then
		return "Advantage"
	elseif decision.kind == "Offside" then
		return if age < 0.64 then "Flag" else "Signal"
	elseif age <= Tune.DecisionWhistleTime + 0.10 then
		return "Whistle"
	elseif decision.slide and age < 0.53 then
		return "Contact"
	elseif decision.exchange and age >= 0.54 and age < 1.06 then
		return "Appeal"
	elseif decision.exchange and age >= 1.06 and age < 1.71 then
		return "Settle"
	elseif
		decision.card
		and age < decision.duration - 0.15
		and (
			age >= 0.95
			or (
				decision.card == "Red"
				and decision.offender
				and (decision.offender.cards or 0) >= 2
				and age >= 0.55
			)
		)
	then
		return "Card"
	elseif decision.warning and age >= Tune.DecisionWarningTime and age < 1.45 then
		return "Warning"
	elseif decision.offender and decision.style ~= 2 and age > 0.37 and age < 1.02 then
		return "Appeal"
	end
	return "Signal"
end

-- This blocking moves the presentation rig only. The taker, restart and ball
-- remain at their already validated locations in the simulation.
function RefereeReactions.blocking(
	decision,
	actor,
	time: number,
	position: Vector3,
	face: Vector3,
	velocity: Vector3?
)
	velocity = velocity or Vector3.zero
	if not decision or not decision.exchange or not (actor == decision.victim or actor == decision.offender) then
		return position, face, velocity
	end
	local age = time - decision.at
	local entry, exit = smooth((age - 0.49) / 0.31), smooth((1.91 - age) / 0.31)
	local weight = entry * exit
	if weight <= 0 then
		return position, face, velocity
	end
	local first, second = decision.victimPoint, decision.offenderPoint
	local axis = Math.unit(Math.planar(second - first), Vector3.zAxis)
	local center = first:Lerp(second, 0.5)
	local side = if actor == decision.offender then 1 else -1
	local spread = 1.44 + smooth((age - 1.09) / 0.57) * 1.36
	local target = center + axis * (side * spread)
	local weightRate = slope(age - 0.49, 0.31) * exit - slope(1.91 - age, 0.31) * entry
	local targetVelocity = axis * (side * 1.36 * slope(age - 1.09, 0.57))
	return position:Lerp(target, weight),
		Math.unit(face:Lerp(axis * -side, weight), axis * -side),
		velocity:Lerp(targetVelocity, weight) + (target - position) * weightRate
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
	if
		not decision
		or (actor.sentOff and actor ~= decision.offender)
		or phase == "Menu"
		or phase == "Fulltime"
		or phase == "Halftime"
	then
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
		if decision.card == "Red" and age > 0.88 then
			return sampleProfile(
				dismiss,
				0.88,
				1.24,
				age,
				duration,
				mirror,
				"disappointed",
				officialPosition or spot
			)
		end
		if decision.exchange and age < 1.10 and decision.victim then
			local look = positionOf(decision, decision.victim)
			return sampleProfile(exchange, start, 1.10 - start, age, duration, mirror, "protest", look)
		end
		if decision.exchange then
			return sampleProfile(retreat, 1.10, 0.86, age, duration, mirror, "protest", officialPosition or spot)
		end
		if decision.card == "Yellow" and (style == 2 or style == 4) then
			return sampleProfile(
				acknowledge,
				start,
				1.35,
				age,
				duration,
				mirror,
				"focus",
				officialPosition or spot
			)
		end
		local profile = if style == 1
			then headShake
			elseif style == 2 then watch
			elseif style == 3 then openHands
			else pointing
		local mood = if profile == watch then "focus" else "protest"
		local look = if profile == pointing and age < 0.62 then decision.restartPoint else officialPosition or spot
		return sampleProfile(
			profile,
			start,
			if decision.card then 1.28 else 1.02,
			age,
			duration,
			mirror,
			mood,
			look
		)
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
				positionOf(decision, decision.offender):Lerp(officialPosition or spot, smooth((age - 1.08) / 0.24))
			if age < 1.13 then
				return sampleProfile(pointing, 0.59, 0.54, age, duration, -mirror, "protest", look)
			end
			return sampleProfile(retreat, 1.13, 0.82, age, duration, -mirror, "focus", look)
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
	if actor == decision.calming and decision.offender then
		return sampleProfile(
			calm,
			0.31,
			1.18,
			age,
			duration,
			mirror,
			"focus",
			positionOf(decision, decision.offender)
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
