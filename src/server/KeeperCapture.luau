-- Anderson Rohr, Soccer 05. These cues use original Rokoko FBX indices
-- (T-pose = 0). SoccerPack omits that pose, so t=0 is source frame 1.
local Pack = require(game:GetService("ReplicatedStorage").PleinAxe.SoccerPack)
local KeeperCapture = {}

-- Each clip includes a long spell waiting for the shot. Begin at the load
-- and preserve the landing, without delaying a save or moving its root.
-- 15: both hands converge overhead on the left. 16: right-hand deflection.
-- 17: both palms gather down by the right shin and lift back to the body.
local overhead = { id = 15, side = -1, load = 282, hit = 316, settle = 349 }
local parry = { id = 16, side = 1, load = 173, hit = 194, settle = 235 }
local collect = { id = 17, side = 1, load = 397, hit = 431, settle = 514 }
local byAction = {
	save = parry,
	saveHigh = parry,
	saveJump = overhead,
	diveHighLeft = overhead,
	diveHighRight = overhead,
	saveLow = collect,
	smother = collect,
	diveLeft = collect,
	diveRight = collect,
}

local function smooth(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

function KeeperCapture.sample(visual, action, age, motion, gestureFoot, reach)
	local clip = byAction[action]
	local cursor = visual.keeperCapture
	if cursor then
		cursor.weight = 0
	end
	if not clip or not motion or not age or age <= 0 then
		return nil, 0
	end
	local contact, duration = motion.contactTime, motion.actionDuration
	if not contact or not duration or contact <= 0 or duration <= contact or age >= duration then
		return nil, 0
	end

	-- A punch is decided by the save plan. Never select a different clip
	-- from the rebound or the ball's new height after a deflection.
	if motion.keeperPunch and clip == overhead then
		clip = parry
	end
	local side = motion.actionFoot or gestureFoot
	local mirror = side ~= nil and side ~= 0 and side ~= clip.side
	local before = math.min(clip.hit - clip.load, contact * 120)
	local recovery = duration - contact
	local after = math.min(clip.settle - clip.hit, recovery * 120)
	-- A monotone Hermite segment on either side keeps a common glove
	-- speed through the save even when the approach has to run faster.
	local incoming, outgoing = before / contact, after / recovery
	local slope = 2 * incoming * outgoing / (incoming + outgoing)
	local frame
	if age < contact then
		-- Very short reaction times enter later in the reach rather than
		-- cramming the full preparatory shuffle into the first two ticks.
		local t = age / contact
		frame = clip.hit - before * (1 - t) + contact * (slope - incoming) * t * t * (t - 1)
	else
		local t = (age - contact) / recovery
		frame = clip.hit + after * t + recovery * (slope - outgoing) * t * (1 - t) ^ 2
	end
	local entry = smooth(age / math.min(0.115, contact * 0.82))
	local exit = smooth((duration - age) / ((duration - contact) * 0.54))
	-- Preserve the game's two-hand chest catch and the pushing arm during
	-- the return from a dive. The glove solver still has final authority.
	local strength = if action == "save" then 0.46 elseif clip == collect then 0.75 else 0.84
	local weight = entry * exit * strength * (1 - (reach or 0) * 0.16)
	local sample = Pack.at(clip.id, (frame - 1) / 60, mirror, cursor)
	visual.keeperCapture = sample
	sample.weight = weight
	return sample, weight
end

return table.freeze(KeeperCapture)
