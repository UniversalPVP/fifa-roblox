local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Tune = require(Shared.Constants).Animation
local FootballGesture = {}

local neutral = table.freeze({
	pitch = 0,
	rise = 0,
	yaw = 0,
	roll = 0,
	advance = 0,
	headYaw = 0,
	headPitch = 0,
	leg = 0,
	lift = 0,
	trailingLift = 0,
	across = 0,
	trailing = 0,
	ankle = 0,
	arm = 0,
	raise = 0,
	rightArm = 0,
	leftArm = 0,
	spread = 0,
	flex = 0,
	rightFlex = 0,
	brace = 0,
	support = 0,
})

local pass = {
	length = 0.31,
	recovery = 0.32,
	peak = 0.05,
	footContact = true,
	prepare = {
		leg = -0.12,
		lift = 0.11,
		yaw = -0.06,
		pitch = -0.045,
		roll = -0.072,
		brace = 0.48,
		support = 0.64,
		ankle = 0.12,
		arm = -0.08,
		spread = 0.07,
	},
	impact = {
		pitch = -0.10,
		rise = -0.105,
		roll = -0.056,
		spread = 0.16,
		headYaw = -0.07,
		yaw = 0.10,
		advance = 0.14,
		leg = 0.69,
		arm = 0.21,
		brace = 0.72,
		support = 1,
	},
	follow = {
		pitch = -0.07,
		yaw = 0.18,
		leg = 0.78,
		spread = 0.13,
		roll = 0.045,
		headYaw = -0.106,
		lift = 0.21,
		across = -0.10,
		ankle = 0.22,
		arm = 0.18,
		brace = 0.49,
		support = 0.45,
	},
}

local shoot = {
	length = 0.42,
	recovery = 0.31,
	peak = 0.083,
	footContact = true,
	prepare = {
		pitch = 0.12,
		rise = -0.13,
		yaw = -0.18,
		spread = 0.15,
		headYaw = 0.12,
		roll = -0.11,
		leg = -0.39,
		lift = 0.26,
		ankle = -0.26,
		arm = -0.38,
		raise = 0.19,
		brace = 0.70,
		support = 0.92,
	},
	impact = {
		pitch = -0.205,
		rise = -0.15,
		yaw = 0.135,
		headYaw = -0.095,
		spread = 0.25,
		roll = 0.055,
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
		pitch = -0.26,
		rise = -0.14,
		yaw = 0.41,
		spread = 0.145,
		flex = 0.24,
		headYaw = -0.19,
		roll = 0.15,
		advance = 0.23,
		leg = 1.03,
		lift = 0.45,
		across = -0.25,
		ankle = 0.18,
		arm = 0.36,
		raise = 0.14,
		brace = 0.71,
		support = 0.48,
	},
}

-- Independent curves, keeping the real command's contact time.
local function technique(base, prep, impact, follow)
	local result = table.clone(base)
	for k, overrides in { prepare = prep, impact = impact, follow = follow } do
		result[k] = table.clone(base[k])
		for channel, value in overrides do
			result[k][channel] = value
		end
	end
	return result
end

local function freeKickGesture(preparation: number, prepare, impact, follow)
	local result = { length = 0.88, peak = 0.58, footContact = true, preparation = preparation }
	for phase, changes in { prepare = prepare, impact = impact, follow = follow } do
		local values = table.clone(shoot[phase])
		for channel, value in changes do
			values[channel] = value
		end
		result[phase] = values
	end
	return result
end

local gestures = {
	pass = pass,
	through = technique(
		pass,
		{ leg = -0.21, lift = 0.15 },
		{ advance = 0.18, yaw = 0.14, leg = 0.86 },
		{ leg = 0.98, lift = 0.29, yaw = 0.26, ankle = -0.07 }
	),
	shoot = shoot,
	shot = shoot,
	clear = shoot,
	cross = technique(
		shoot,
		{ pitch = 0.09, roll = -0.16, yaw = -0.19 },
		{ pitch = 0.055, roll = -0.14, ankle = 0.19, spread = 0.25 },
		{ yaw = 0.48, leg = 0.83, across = -0.36, pitch = -0.094, lift = 0.54 }
	),
	finesse = technique(
		shoot,
		{ leg = -0.29, across = 0.14, yaw = -0.26 },
		{ roll = -0.062, ankle = 0.08, leg = 0.82 },
		{ leg = 0.78, across = -0.45, yaw = 0.51, roll = 0.12, headYaw = -0.26 }
	),
	freeKickStraight = freeKickGesture(0.61, {}, {}, {}),
	freeKickCurl = freeKickGesture(
		0.54,
		{ yaw = -0.48, roll = -0.20, arm = -0.52, across = -0.19 },
		{ yaw = 0.40, roll = 0.15, across = 0.11, ankle = 0.12 },
		{ yaw = 0.60, across = 0.36, lift = 0.37 }
	),
	freeKickDrive = freeKickGesture(
		0.63,
		{ pitch = -0.02, rise = -0.17, leg = -0.71, lift = 0.22 },
		{ pitch = -0.36, advance = 0.32, leg = 1.06, lift = 0.015, ankle = -0.27 },
		{ pitch = -0.44, advance = 0.32, lift = 0.24, across = -0.14 }
	),
	freeKickChip = freeKickGesture(
		0.57,
		{ pitch = 0.20, leg = -0.34, lift = 0.10, ankle = 0.13 },
		{ pitch = 0.02, leg = 0.74, lift = 0.08, ankle = 0.33, arm = 0.33 },
		{ pitch = 0.04, leg = 0.57, lift = 0.39, ankle = 0.28, across = 0.10 }
	),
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
			pitch = -0.245,
			rise = -0.275,
			spread = 0.21,
			headPitch = 0.12,
			roll = 0.10,
			advance = 0.285,
			leg = 1.03,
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
			pitch = -0.16,
			rise = -0.44,
			yaw = -0.17,
			roll = 0.25,
			leg = 0.30,
			trailing = -0.15,
			arm = -0.13,
			brace = 0.82,
			support = 0.4,
		},
		impact = {
			pitch = 0.24,
			spread = 0.26,
			headPitch = -0.18,
			rise = -1.05,
			yaw = -0.27,
			roll = 0.52,
			leg = 1.52,
			across = 0.19,
			trailing = -0.32,
			ankle = 0.14,
			arm = -0.32,
			raise = 0.30,
			brace = 1,
		},
		follow = {
			pitch = 0.41,
			headPitch = -0.18,
			flex = 0.16,
			spread = 0.29,
			rise = -1.48,
			yaw = -0.18,
			roll = 0.48,
			leg = 1.94,
			across = 0.14,
			trailing = -0.44,
			arm = -0.29,
			raise = 0.21,
			brace = 0.99,
		},
		recovery = 0.32,
		plant = {
			pitch = -0.40,
			rise = -0.85,
			roll = 0.24,
			yaw = 0.21,
			leg = 0.61,
			lift = 0.09,
			trailing = -0.38,
			headPitch = 0.11,
			arm = 0.18,
			brace = 0.86,
			spread = 0.25,
			flex = 0.18,
		},
	},
	throw = {
		length = 0.41,
		peak = 0.167,
		recovery = 0.40,
		prepare = { pitch = 0.145, raise = 1.39, brace = 0.68, headPitch = -0.14 },
		impact = { pitch = -0.078, raise = 1.12, brace = 0.74, flex = -0.16, headPitch = 0.085 },
		follow = { pitch = -0.17, raise = 0.76, brace = 0.49, headPitch = 0.12 },
	},
	header = {
		length = 0.39,
		peak = 0.067,
		prepare = { pitch = 0.15, rise = -0.24, raise = 0.21, spread = 0.18, brace = 0.67 },
		impact = { pitch = -0.34, rise = 0.47, leg = 0.12, raise = 0.37, brace = 0.79 },
		follow = { pitch = -0.21, rise = 0.18, raise = 0.28, brace = 0.76 },
		plant = { pitch = -0.17, rise = -0.19, leg = 0.13, spread = 0.21, brace = 0.58 },
	},
	save = {
		length = 0.47,
		peak = 0.12,
		prepare = { pitch = -0.15, rise = -0.27, raise = 0.35, brace = 0.74 },
		impact = { pitch = -0.31, rise = -0.46, advance = 0.25, raise = 0.80, brace = 1 },
		follow = { pitch = -0.18, rise = -0.35, advance = 0.17, raise = 0.59, brace = 0.85 },
	},
	saveLow = {
		length = 0.50,
		peak = 0.08,
		prepare = { pitch = -0.31, rise = -0.48, raise = 0.14, spread = 0.085, brace = 0.77 },
		impact = { pitch = -0.81, rise = -1.27, advance = 0.38, arm = 0.38, raise = 0.23, brace = 1 },
		follow = {
			pitch = -0.72,
			rise = -1.27,
			advance = 0.31,
			trailing = -0.39,
			leg = 0.18,
			headPitch = 0.18,
			brace = 1,
		},
		plant = {
			pitch = -0.36,
			rise = -0.62,
			advance = 0.15,
			leg = 0.12,
			trailing = -0.17,
			flex = 0.26,
			brace = 0.79,
		},
	},
	saveHigh = {
		length = 0.53,
		peak = 0.09,
		prepare = { rise = -0.22, raise = 0.53, brace = 0.74 },
		impact = { pitch = -0.08, rise = 0.08, headPitch = 0.13, raise = 1.18, brace = 1 },
		follow = { pitch = -0.07, rise = -0.15, raise = 0.74, brace = 0.88 },
	},
	saveJump = {
		length = 0.81,
		peak = 0.16,
		prepare = { pitch = -0.24, rise = -0.40, raise = 0.44, brace = 0.88 },
		impact = {
			pitch = 0.065,
			rise = 0.72,
			lift = 0.37,
			leg = 0.42,
			trailing = -0.22,
			headPitch = 0.17,
			trailingLift = 0.08,
			raise = 1.37,
			brace = 1,
		},
		recovery = 0.41,
		follow = { pitch = -0.24, rise = -0.31, leg = 0.12, trailing = -0.12, raise = 0.62, brace = 1 },
		plant = { pitch = -0.17, rise = -0.18, leg = 0.06, raise = 0.33, flex = 0.23, brace = 0.77 },
	},
	dive = {
		length = 0.61,
		peak = 0.16,
		prepare = { pitch = -0.18, rise = -0.35, roll = 0.045, yaw = -0.08, raise = 0.38, brace = 0.85 },
		impact = {
			pitch = -0.21,
			rise = -1.19,
			leg = 0.20,
			trailing = -0.31,
			roll = 1.09,
			headPitch = 0.085,
			yaw = 0.12,
			raise = 1.04,
			brace = 1,
		},
		recovery = 0.31,
		follow = {
			pitch = -0.15,
			rise = -1.72,
			roll = 1.34,
			leg = 0.33,
			trailing = -0.22,
			raise = 0.43,
			brace = 1,
		},
		plant = {
			pitch = -0.50,
			rise = -1.05,
			roll = 0.46,
			yaw = 0.22,
			leg = 0.36,
			trailing = -0.27,
			flex = 0.28,
			brace = 0.89,
		},
	},
	diveHigh = {
		length = 0.63,
		peak = 0.12,
		prepare = { pitch = -0.14, rise = -0.35, roll = 0.055, yaw = -0.09, raise = 0.56, brace = 0.82 },
		impact = {
			pitch = -0.09,
			rise = 0.62,
			roll = 1.03,
			yaw = 0.13,
			raise = 1.22,
			headPitch = 0.16,
			lift = 0.34,
			trailing = -0.32,
			leg = 0.21,
			brace = 1,
		},
		recovery = 0.45,
		follow = {
			pitch = -0.18,
			rise = -1.58,
			roll = 1.29,
			leg = 0.32,
			trailing = -0.25,
			raise = 0.52,
			brace = 1,
		},
		plant = {
			pitch = -0.47,
			rise = -0.96,
			roll = 0.47,
			yaw = 0.19,
			leg = 0.37,
			trailing = -0.24,
			flex = 0.34,
			brace = 0.91,
		},
	},
	smother = {
		length = 0.92,
		peak = 0.18,
		prepare = { pitch = -0.24, rise = -0.41, advance = 0.17, brace = 0.83 },
		impact = { pitch = -1.02, rise = -1.42, advance = 0.52, roll = 0.12, raise = 0.64, brace = 1 },
		recovery = 0.30,
		follow = {
			pitch = -1.08,
			rise = -1.67,
			advance = 0.47,
			roll = 0.35,
			trailing = -0.45,
			raise = 0.37,
			brace = 1,
		},
		plant = {
			pitch = -0.61,
			rise = -1.03,
			advance = 0.21,
			roll = 0.19,
			leg = 0.29,
			trailing = -0.35,
			flex = 0.35,
			brace = 0.91,
		},
	},
	keeperThrow = {
		length = 0.74,
		peak = 0.38,
		prepare = {
			pitch = 0.26,
			yaw = -0.51,
			roll = -0.09,
			leg = -0.22,
			rise = -0.13,
			raise = 0.72,
			brace = 0.68,
			support = 0.48,
		},
		impact = {
			pitch = -0.32,
			yaw = 0.19,
			advance = 0.20,
			arm = -0.55,
			raise = 0.97,
			spread = 0.17,
			headYaw = -0.13,
			brace = 0.83,
		},
		follow = {
			pitch = -0.39,
			yaw = 0.44,
			roll = 0.11,
			leg = 0.31,
			arm = -0.49,
			headYaw = -0.22,
			raise = 0.55,
			brace = 0.58,
		},
	},
	keeperPunt = {
		length = 0.74,
		peak = 0.38,
		footContact = true,
		prepare = {
			pitch = 0.18,
			yaw = -0.21,
			leg = -0.63,
			roll = -0.11,
			spread = 0.19,
			lift = 0.25,
			raise = 0.38,
			brace = 0.68,
			support = 0.86,
		},
		impact = {
			pitch = -0.14,
			leg = 0.98,
			lift = 0.29,
			ankle = -0.15,
			arm = 0.40,
			brace = 0.87,
			support = 0.98,
		},
		follow = {
			pitch = -0.08,
			yaw = 0.37,
			roll = 0.12,
			spread = 0.24,
			leg = 0.94,
			lift = 0.62,
			arm = 0.57,
			brace = 0.64,
			support = 0.79,
		},
	},
	keeperClear = {
		length = 0.74,
		peak = 0.24,
		footContact = true,
		prepare = {
			pitch = 0.14,
			yaw = -0.24,
			rise = -0.08,
			leg = -0.61,
			lift = 0.22,
			raise = 0.15,
			brace = 0.62,
			support = 0.84,
		},
		impact = {
			pitch = -0.18,
			leg = 0.84,
			lift = 0.12,
			ankle = -0.16,
			yaw = 0.29,
			brace = 0.94,
			support = 0.99,
		},
		follow = {
			pitch = -0.065,
			leg = 0.82,
			lift = 0.52,
			spread = 0.17,
			roll = 0.085,
			yaw = 0.45,
			brace = 0.73,
			support = 0.83,
		},
	},
	celebrate = {
		length = 0.88,
		peak = 0.29,
		prepare = { rise = -0.13, raise = 0.29, brace = 0.50 },
		impact = { pitch = -0.09, rise = 0.48, raise = 0.83, brace = 0.70 },
		follow = { rise = 0.04, raise = 0.68, brace = 0.53 },
	},
	victoryArms = {
		length = 1.55,
		peak = 0.39,
		prepare = { pitch = 0.14, arm = 0.14, spread = 0.28, yaw = 0.19, headPitch = 0.05 },
		impact = { pitch = -0.14, headPitch = -0.13, spread = 1.24, yaw = -0.20, roll = -0.13, flex = -0.14 },
		follow = { pitch = -0.10, spread = 1.08, yaw = 0.16, roll = 0.14, rightArm = 0.28, leftArm = -0.21 },
		recovery = 0.56,
	},
	fistPump = {
		length = 1.36,
		peak = 0.43,
		prepare = { pitch = 0.23, rise = -0.18, rightArm = 0.65, rightFlex = 0.58, yaw = -0.26, brace = 0.58 },
		impact = { pitch = -0.20, rightArm = 2.45, leftArm = -0.49, roll = 0.16, rightFlex = 0.66, spread = 0.15 },
		follow = {
			pitch = 0.20,
			yaw = 0.28,
			rise = -0.14,
			rightArm = 1.02,
			rightFlex = 0.90,
			leftArm = 0.25,
			brace = 0.71,
		},
		recovery = 0.51,
	},
	celebrationJump = {
		length = 1.27,
		peak = 0.48,
		prepare = { pitch = 0.27, rise = -0.27, rightArm = -0.48, leftArm = -0.57, brace = 0.85 },
		impact = {
			pitch = -0.15,
			rise = 0.66,
			rightArm = 2.71,
			leftArm = 2.57,
			spread = 0.31,
			lift = 0.28,
			trailingLift = 0.16,
			leg = 0.26,
			trailing = -0.16,
			brace = 1,
			roll = 0.12,
		},
		follow = { pitch = 0.25, rise = -0.24, rightArm = 0.98, leftArm = 0.65, brace = 0.86, headPitch = -0.18 },
		recovery = 0.40,
	},
	celebrationSalute = {
		length = 1.52,
		peak = 0.41,
		prepare = { rightArm = 0.91, yaw = -0.14, rightFlex = 0.29, headYaw = 0.16, roll = -0.09 },
		impact = {
			rightArm = 1.88,
			rightFlex = 0.76,
			leftArm = -0.21,
			pitch = -0.08,
			yaw = 0.11,
			flex = 0.14,
			headPitch = -0.06,
		},
		follow = { rightArm = 1.84, rightFlex = 0.71, headYaw = -0.26, leftArm = 0.28, roll = 0.08, pitch = -0.02 },
		recovery = 0.66,
	},
	celebrationJoin = {
		length = 1.15,
		peak = 0.44,
		prepare = { leftArm = 0.31, rightArm = 0.18, pitch = 0.12 },
		impact = { spread = 0.34, rightArm = 1.54, leftArm = 1.34, flex = 0.20, pitch = -0.16, headPitch = -0.13 },
		follow = { rightArm = 0.96, leftArm = 0.64, spread = 0.27, yaw = 0.17 },
	},
	missHands = {
		length = 1.14,
		peak = 0.36,
		prepare = { pitch = -0.18, headPitch = -0.16, raise = 0.56, flex = 0.13 },
		impact = {
			pitch = 0.12,
			rise = -0.13,
			rightArm = 1.73,
			leftArm = 1.67,
			flex = 0.81,
			spread = 0.23,
			headPitch = 0.17,
		},
		follow = { pitch = 0.25, rise = -0.13, rightArm = 1.22, leftArm = 1.19, flex = 0.72, headPitch = 0.29 },
		recovery = 0.57,
	},
	missBow = {
		length = 1.14,
		peak = 0.34,
		prepare = { headPitch = -0.17, rightArm = 0.35, leftArm = 0.35, spread = 0.33 },
		impact = {
			pitch = 0.33,
			rise = -0.19,
			yaw = 0.12,
			headPitch = 0.49,
			rightArm = 0.39,
			leftArm = 0.48,
			spread = 0.23,
		},
		follow = { pitch = 0.31, rise = -0.13, headPitch = 0.34, headYaw = 0.18, rightArm = 0.14, leftArm = 0.12 },
		recovery = 0.55,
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
	penaltyDrive = {
		length = 0.87,
		peak = 0.55,
		preparation = 0.56,
		footContact = true,
		prepare = {
			pitch = 0.20,
			rise = -0.15,
			yaw = -0.37,
			roll = -0.14,
			leg = -0.56,
			lift = 0.25,
			arm = -0.35,
			support = 0.93,
		},
		impact = {
			pitch = -0.23,
			yaw = 0.28,
			leg = 0.96,
			ankle = -0.16,
			advance = 0.22,
			arm = 0.34,
			brace = 0.90,
			support = 1,
		},
		follow = { pitch = -0.29, yaw = 0.42, leg = 0.72, lift = 0.30, across = -0.22, arm = 0.34, support = 0.65 },
	},
	penaltySideFoot = {
		length = 0.87,
		peak = 0.55,
		preparation = 0.59,
		footContact = true,
		prepare = {
			yaw = -0.30,
			rise = -0.11,
			leg = -0.27,
			across = 0.20,
			lift = 0.13,
			ankle = 0.27,
			arm = -0.21,
			support = 0.91,
		},
		impact = {
			pitch = -0.11,
			yaw = 0.28,
			leg = 0.77,
			across = -0.17,
			ankle = 0.33,
			arm = 0.19,
			brace = 0.74,
			support = 1,
		},
		follow = { yaw = 0.40, leg = 0.53, across = -0.25, lift = 0.12, arm = 0.19, support = 0.67 },
	},
	penaltyChip = {
		length = 0.87,
		peak = 0.55,
		preparation = 0.64,
		footContact = true,
		prepare = {
			pitch = 0.18,
			yaw = -0.13,
			leg = -0.19,
			lift = 0.12,
			ankle = 0.12,
			arm = -0.18,
			support = 0.87,
		},
		impact = {
			pitch = 0.06,
			yaw = 0.11,
			leg = 0.57,
			ankle = 0.37,
			lift = 0.12,
			arm = 0.21,
			brace = 0.66,
			support = 0.95,
		},
		follow = { pitch = -0.04, yaw = 0.17, leg = 0.39, lift = 0.27, ankle = 0.30, arm = 0.16, support = 0.66 },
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
local gloveActions = {
	save = true,
	saveLow = true,
	saveHigh = true,
	saveJump = true,
	smother = true,
	keeperThrow = true,
}

function FootballGesture.keeperReach(action: string?, elapsed: number, contact: number?): (number, boolean)
	local dive = action and diveAliases[action] ~= nil
	if not dive and not (action and gloveActions[action]) then
		return 0, false
	end
	local impact = contact or 0.15
	return smooth((elapsed - impact * 0.28) / math.max(0.026, impact * 0.72)) * (1 - smooth(
		(elapsed - impact - 0.031) / 0.19
	)),
		dive == true
end

function FootballGesture.sample(
	action: string?,
	elapsed: number,
	duration: number?,
	contactTime: number?,
	side: number,
	power: number?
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
	local preparation = impact * (gesture.preparation or 0)
	if elapsed <= preparation then
		return neutral, 0
	end
	local prepRatio = if dive
			or action == "saveJump"
			or action == "smother"
		then 0.27
		elseif gesture.footContact then 0.32
		else 0.42
	local preload = preparation + (impact - preparation) * prepRatio
	local recovery = impact
		+ (length - impact)
			* (gesture.recovery or (if dive or action == "smother"
				then 0.55
				elseif action == "slide" then 0.36
				else 0.25))
	local from, to, start, finish
	if elapsed < preload then
		from, to, start, finish = neutral, gesture.prepare, preparation, preload
	elseif elapsed < impact then
		from, to, start, finish = gesture.prepare, gesture.impact, preload, impact
	elseif elapsed < recovery then
		from, to, start, finish = gesture.impact, gesture.follow, impact, recovery
	elseif gesture.plant then
		local push = recovery + (length - recovery) * 0.51
		if elapsed < push then
			from, to, start, finish = gesture.follow, gesture.plant, recovery, push
		else
			from, to, start, finish = gesture.plant, neutral, push, length
		end
	else
		from, to, start, finish = gesture.follow, neutral, recovery, length
	end
	local progress = (elapsed - start) / (finish - start)
	local alpha = smooth(progress)
	-- Avoid a full stop at the ball. Carry the velocity of monotonic
	-- channels across impact without overshooting any key pose.
	local entering = to == gesture.impact
	local leaving = from == gesture.impact
	local pose = {}
	for channel in neutral do
		local first = from[channel] or 0
		local last = to[channel] or 0
		local value = first + (last - first) * alpha
		if entering or leaving then
			local peak = gesture.impact[channel] or 0
			local before = (peak - (gesture.prepare[channel] or 0)) / (impact - preload)
			local after = ((gesture.follow[channel] or 0) - peak) / (recovery - impact)
			if before * after > 0 then
				local slope = 2 * before * after / (before + after)
				local factor = if entering then progress ^ 2 * (progress - 1) else progress * (progress - 1) ^ 2
				value += slope * factor * (finish - start)
			end
		end
		pose[channel] = value
	end
	if power and gesture.footContact then
		local effort = 0.80 + 0.29 * power
		pose.arm *= effort
		pose.leg *= effort
		pose.lift *= effort
		pose.yaw *= effort
		pose.spread *= effort
	end
	pose.yaw *= side
	pose.headYaw *= side
	pose.roll *= side
	-- Keep the contact readable if the fixed step falls between two render samples.
	-- A strike must sweep through the ball. A full contact plateau used to
	-- erase the first five frames of captured follow-through, especially on
	-- kicks from a stationary ball. Keep the trap/pass envelopes independent.
	local striking = gesture == shoot or action == "finesse" or action == "lob" or action == "cross"
		or (gesture.footContact and gesture.preparation ~= nil)
	local reachTime = math.clamp(impact - preload, 0.023, if striking then 0.062 else 0.094)
	local hold = if striking then 0 else 0.018
	local release = if striking then 0.045 else 0.060
	local contact = if gesture.footContact
		then smooth((elapsed - impact + reachTime) / reachTime) * (1 - smooth((elapsed - impact - hold) / release))
		else 0
	return pose, contact
end

-- Preserve the residual weight of a cancelled or chained action. Cache one
-- pose per visual, never the pose of another actor. Do not shift the new
-- contact in time, and do not mirror the previous leg onto an opposite kick.
function FootballGesture.transition(state, action, age, foot, pose, contact, impact)
	if state.gestureId and (state.gestureId ~= action or age + 0.001 < state.previousAge) then
		local last = state.previousPose
		if last and last.brace > 0.065 then
			state.exitPose, state.exitFoot, state.exitAt = last, state.previousFoot, state.time - state.elapsed
		end
	end
	state.gestureId, state.previousAge = action, age
	local residual = state.exitPose
	if residual then
		local elapsed = state.time - state.exitAt
		local blend = 1 - smooth(elapsed / Tune.ReleaseBlend)
		if action and impact then
			blend *= 1 - smooth(age / math.max(0.01, impact))
		end
		if blend <= 0.001 then
			state.exitPose = nil
		else
			if pose == neutral then
				pose = table.clone(neutral)
			end
			if not action then
				foot = state.exitFoot
			end
			for channel in neutral do
				local leg = channel == "leg"
					or channel == "across"
					or channel == "lift"
					or channel == "ankle"
					or channel == "support"
				local original = if foot ~= state.exitFoot and leg then 0 else residual[channel]
				pose[channel] += (original - pose[channel]) * blend * (1 - contact)
			end
		end
	end
	state.previousPose, state.previousFoot = if action then pose else nil, foot
	return pose, foot
end

return table.freeze(FootballGesture)
