local FootballGesture = {}

local neutral = table.freeze({
	pitch = 0,
	rise = 0,
	yaw = 0,
	roll = 0,
	advance = 0,
	headYaw = 0,
	leg = 0,
	lift = 0,
	across = 0,
	trailing = 0,
	ankle = 0,
	arm = 0,
	raise = 0,
	brace = 0,
	support = 0,
})

local pass = {
	length = 0.34,
	peak = 0.05,
	footContact = true,
	prepare = { leg = -0.21, lift = 0.14, yaw = -0.14, brace = 0.52, support = 0.72, ankle = 0.17 },
	impact = {
		pitch = -0.10,
		rise = -0.17,
		yaw = 0.12,
		advance = 0.22,
		leg = 0.69,
		arm = 0.21,
		brace = 0.72,
		support = 1,
	},
	follow = {
		pitch = -0.07,
		yaw = 0.23,
		leg = 0.52,
		lift = 0.15,
		across = -0.16,
		ankle = 0.22,
		arm = 0.18,
		brace = 0.62,
		support = 0.8,
	},
}

local shoot = {
	length = 0.42,
	peak = 0.083,
	footContact = true,
	prepare = {
		pitch = 0.12,
		rise = -0.13,
		yaw = -0.36,
		headYaw = 0.17,
		roll = -0.11,
		leg = -0.60,
		lift = 0.30,
		ankle = -0.26,
		arm = -0.38,
		raise = 0.19,
		brace = 0.70,
		support = 0.92,
	},
	impact = {
		pitch = -0.27,
		rise = -0.21,
		yaw = 0.20,
		roll = 0.12,
		advance = 0.28,
		leg = 0.95,
		lift = 0.06,
		ankle = -0.08,
		arm = 0.45,
		raise = 0.21,
		brace = 0.90,
		support = 1,
	},
	follow = {
		pitch = -0.37,
		rise = -0.17,
		yaw = 0.43,
		headYaw = -0.15,
		roll = 0.15,
		advance = 0.23,
		leg = 0.70,
		lift = 0.32,
		across = -0.25,
		ankle = 0.18,
		arm = 0.36,
		raise = 0.14,
		brace = 0.82,
		support = 0.74,
	},
}

local gestures = {
	pass = pass,
	through = pass,
	shoot = shoot,
	shot = shoot,
	clear = shoot,
	cross = shoot,
	finesse = shoot,
	lob = {
		length = 0.40,
		peak = 0.083,
		footContact = true,
		prepare = { leg = -0.30, lift = 0.10, yaw = -0.13, pitch = 0.16, support = 0.78, brace = 0.56 },
		impact = { leg = 0.72, ankle = 0.29, pitch = 0.10, roll = 0.11, support = 1, brace = 0.77 },
		follow = { leg = 0.55, lift = 0.31, ankle = 0.29, yaw = 0.16, arm = 0.3, support = 0.72, brace = 0.65 },
	},
	tackle = {
		length = 0.38,
		peak = 0.073,
		footContact = true,
		prepare = {
			pitch = -0.09,
			rise = -0.19,
			leg = -0.10,
			yaw = -0.12,
			arm = 0.18,
			brace = 0.61,
			support = 0.72,
		},
		impact = {
			pitch = -0.29,
			rise = -0.32,
			roll = 0.10,
			advance = 0.40,
			leg = 1.14,
			lift = 0.05,
			arm = 0.27,
			brace = 0.92,
			support = 1,
		},
		follow = {
			pitch = -0.23,
			rise = -0.24,
			yaw = 0.10,
			advance = 0.23,
			leg = 0.40,
			lift = 0.07,
			arm = 0.12,
			brace = 0.70,
			support = 0.76,
		},
	},
	slide = {
		length = 0.63,
		peak = 0.12,
		footContact = true,
		prepare = {
			pitch = -0.31,
			rise = -0.38,
			yaw = -0.17,
			roll = 0.25,
			leg = 0.30,
			trailing = -0.15,
			arm = -0.13,
			brace = 0.82,
			support = 0.4,
		},
		impact = {
			pitch = 0.37,
			rise = -1.11,
			yaw = -0.27,
			roll = 0.52,
			leg = 1.32,
			across = 0.19,
			trailing = -0.32,
			ankle = 0.14,
			arm = -0.32,
			raise = 0.30,
			brace = 1,
		},
		follow = {
			pitch = 0.44,
			rise = -0.92,
			yaw = -0.18,
			roll = 0.48,
			leg = 1.02,
			across = 0.14,
			trailing = -0.30,
			arm = -0.29,
			raise = 0.21,
			brace = 0.99,
		},
	},
	throw = {
		length = 0.41,
		peak = 0.067,
		prepare = { pitch = 0.24, raise = 1, brace = 0.60 },
		impact = { pitch = -0.15, raise = 1.22, brace = 0.74 },
		follow = { pitch = -0.19, raise = 0.73, brace = 0.53 },
	},
	header = {
		length = 0.39,
		peak = 0.067,
		prepare = { pitch = 0.17, rise = -0.20, raise = 0.21, brace = 0.67 },
		impact = { pitch = -0.34, rise = 0.47, leg = 0.12, raise = 0.37, brace = 0.79 },
		follow = { pitch = -0.21, rise = 0.31, raise = 0.28, brace = 0.64 },
	},
	save = {
		length = 0.47,
		peak = 0.12,
		prepare = { rise = -0.15, roll = 0.20, raise = 0.27, brace = 0.65 },
		impact = { pitch = 0.12, rise = -0.38, arm = -0.29, roll = 0.62, raise = 0.72, brace = 1 },
		follow = { rise = -0.32, roll = 0.52, raise = 0.63, brace = 0.85 },
	},
	dive = {
		length = 0.61,
		peak = 0.16,
		prepare = { rise = -0.21, roll = 0.26, raise = 0.31, brace = 0.71 },
		impact = { pitch = 0.13, rise = -0.62, arm = -0.36, roll = 0.88, raise = 0.88, brace = 1 },
		follow = { rise = -0.67, roll = 0.73, raise = 0.65, brace = 0.91 },
	},
	celebrate = {
		length = 0.88,
		peak = 0.29,
		prepare = { rise = -0.13, raise = 0.29, brace = 0.50 },
		impact = { pitch = -0.09, rise = 0.48, raise = 0.83, brace = 0.70 },
		follow = { rise = 0.04, raise = 0.68, brace = 0.53 },
	},
	feint = {
		length = 0.36,
		peak = 0.10,
		prepare = { yaw = -0.16, roll = 0.13, brace = 0.38 },
		impact = { pitch = -0.10, rise = -0.19, leg = 0.25, arm = 0.26, roll = -0.29, brace = 0.55 },
		follow = { pitch = -0.16, roll = -0.13, leg = 0.18, brace = 0.40 },
	},
}

local function smooth(alpha: number): number
	alpha = math.clamp(alpha, 0, 1)
	return alpha * alpha * (3 - 2 * alpha)
end

function FootballGesture.sample(
	action: string?,
	elapsed: number,
	duration: number?,
	contactTime: number?,
	side: number
)
	local gesture = if action then gestures[action] else nil
	if not gesture or elapsed <= 0 then
		return neutral, 0
	end
	local length = math.max(0.06, duration or gesture.length)
	if elapsed >= length then
		return neutral, 0
	end
	local impact = math.clamp(contactTime or gesture.peak, 0.015, length - 0.015)
	local preload = impact * 0.47
	local recovery = impact + (length - impact) * (if action == "slide" then 0.36 else 0.25)
	local from, to, start, finish
	if elapsed < preload then
		from, to, start, finish = neutral, gesture.prepare, 0, preload
	elseif elapsed < impact then
		from, to, start, finish = gesture.prepare, gesture.impact, preload, impact
	elseif elapsed < recovery then
		from, to, start, finish = gesture.impact, gesture.follow, impact, recovery
	else
		from, to, start, finish = gesture.follow, neutral, recovery, length
	end
	local alpha = smooth((elapsed - start) / (finish - start))
	local pose = {}
	for channel in neutral do
		local first = from[channel] or 0
		pose[channel] = first + ((to[channel] or 0) - first) * alpha
	end
	pose.yaw *= side
	pose.headYaw *= side
	pose.roll *= side
	-- Keep the contact readable if the fixed step falls between two render samples.
	local contact = if gesture.footContact
		then smooth((elapsed - impact + 0.021) / 0.021) * (1 - smooth((elapsed - impact - 0.024) / 0.049))
		else 0
	return pose, contact
end

return table.freeze(FootballGesture)
