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
		prepare = { rise = -0.17, raise = 0.27, brace = 0.65 },
		impact = { pitch = -0.22, rise = -0.30, raise = 0.62, brace = 1 },
		follow = { pitch = -0.10, rise = -0.18, raise = 0.44, brace = 0.74 },
	},
	saveLow = {
		length = 0.50,
		peak = 0.08,
		prepare = { pitch = -0.26, rise = -0.28, raise = 0.16, brace = 0.71 },
		impact = { pitch = -0.56, rise = -0.81, advance = 0.19, raise = 0.22, brace = 1 },
		follow = { pitch = -0.36, rise = -0.54, advance = 0.10, raise = 0.30, brace = 0.94 },
	},
	saveHigh = {
		length = 0.53,
		peak = 0.09,
		prepare = { rise = -0.19, raise = 0.53, brace = 0.64 },
		impact = { pitch = 0.18, rise = 0.48, leg = 0.11, lift = 0.16, raise = 1.21, brace = 1 },
		follow = { pitch = 0.06, rise = 0.22, raise = 0.72, brace = 0.84 },
	},
	dive = {
		length = 0.61,
		peak = 0.16,
		prepare = { rise = -0.21, roll = 0.26, raise = 0.31, brace = 0.71 },
		impact = { pitch = 0.13, rise = -0.67, arm = -0.36, roll = 1.04, raise = 0.88, brace = 1 },
		follow = { rise = -0.71, roll = 0.79, raise = 0.65, brace = 0.91 },
	},
	diveHigh = {
		length = 0.63,
		peak = 0.12,
		prepare = { rise = -0.18, roll = 0.19, raise = 0.50, brace = 0.69 },
		impact = { pitch = 0.16, rise = 0.30, roll = 0.92, raise = 1.16, lift = 0.12, brace = 1 },
		follow = { rise = -0.39, roll = 0.78, raise = 0.66, brace = 0.92 },
	},
	celebrate = {
		length = 0.88,
		peak = 0.29,
		prepare = { rise = -0.13, raise = 0.29, brace = 0.50 },
		impact = { pitch = -0.09, rise = 0.48, raise = 0.83, brace = 0.70 },
		follow = { rise = 0.04, raise = 0.68, brace = 0.53 },
	},
	victoryArms = {
		length = 1.10,
		peak = 0.32,
		prepare = { rise = -0.08, arm = 0.16, raise = 0.42, yaw = 0.14 },
		impact = { pitch = -0.14, rise = 0.29, arm = 0.56, raise = 0.75, yaw = -0.23 },
		follow = { raise = 0.63, arm = 0.40, yaw = 0.18, brace = 0.21 },
	},
	fistPump = {
		length = 1.05,
		peak = 0.37,
		prepare = { pitch = 0.13, rise = -0.23, arm = -0.31, roll = -0.17, brace = 0.58 },
		impact = { pitch = -0.13, rise = 0.31, arm = 0.62, roll = 0.17, raise = 0.84 },
		follow = { yaw = -0.20, rise = -0.17, raise = 0.32, arm = 0.39 },
	},
	feint = {
		length = 0.36,
		peak = 0.10,
		footContact = true,
		prepare = { yaw = -0.20, roll = 0.22, brace = 0.38, support = 0.58 },
		impact = {
			pitch = -0.10,
			rise = -0.19,
			leg = 0.25,
			arm = 0.26,
			roll = -0.29,
			brace = 0.55,
			support = 0.79,
		},
		follow = { pitch = -0.16, roll = -0.13, leg = 0.18, brace = 0.40, support = 0.48 },
	},
	dragBack = {
		length = 0.44,
		peak = 0.13,
		footContact = true,
		prepare = { pitch = 0.21, rise = -0.10, leg = 0.35, lift = 0.35, brace = 0.55, support = 0.72 },
		impact = {
			pitch = -0.05,
			rise = -0.12,
			leg = 0.49,
			lift = 0.25,
			ankle = -0.22,
			brace = 0.65,
			support = 0.85,
		},
		follow = { yaw = 0.34, rise = -0.14, leg = -0.32, arm = 0.33, brace = 0.44, support = 0.68 },
	},
	rollOver = {
		length = 0.38,
		peak = 0.12,
		footContact = true,
		prepare = { yaw = -0.28, roll = 0.21, across = -0.24, lift = 0.32, brace = 0.44, support = 0.65 },
		impact = {
			yaw = 0.21,
			roll = -0.30,
			leg = 0.32,
			lift = 0.25,
			across = 0.21,
			arm = -0.25,
			brace = 0.53,
			support = 0.82,
		},
		follow = { yaw = 0.36, leg = 0.10, across = 0.43, arm = 0.24, brace = 0.37, support = 0.51 },
	},
	stepOver = {
		length = 0.44,
		peak = 0.20,
		footContact = true,
		prepare = {
			yaw = -0.45,
			roll = 0.26,
			leg = 0.40,
			lift = 0.43,
			across = -0.29,
			brace = 0.59,
			support = 0.76,
		},
		impact = { yaw = 0.29, leg = 0.48, across = 0.48, pitch = -0.17, brace = 0.63, support = 0.87 },
		follow = { yaw = 0.27, leg = 0.28, across = 0.15, arm = 0.28, brace = 0.42, support = 0.56 },
	},
	soleStop = {
		length = 0.39,
		peak = 0.10,
		footContact = true,
		prepare = {
			pitch = -0.16,
			rise = -0.12,
			leg = 0.47,
			lift = 0.37,
			ankle = -0.20,
			brace = 0.60,
			support = 0.77,
		},
		impact = { pitch = 0.13, leg = 0.43, lift = 0.18, ankle = -0.25, brace = 0.75, support = 0.92 },
		follow = { pitch = 0.05, leg = 0.12, brace = 0.44, support = 0.60 },
	},
}

local function smooth(alpha: number): number
	alpha = math.clamp(alpha, 0, 1)
	return alpha * alpha * (3 - 2 * alpha)
end

local diveAliases = {
	diveLeft = { name = "dive", side = 1 },
	diveRight = { name = "dive", side = -1 },
	diveHighLeft = { name = "diveHigh", side = 1 },
	diveHighRight = { name = "diveHigh", side = -1 },
}

function FootballGesture.sample(
	action: string?,
	elapsed: number,
	duration: number?,
	contactTime: number?,
	side: number
)
	local dive = action and diveAliases[action]
	local gesture = if dive then gestures[dive.name] elseif action then gestures[action] else nil
	side = if dive then dive.side else side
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
