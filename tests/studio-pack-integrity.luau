-- Studio Play Solo, server. Check every frame including the ends, not just
-- the part of each sequence used at the current gameplay speed.
local Pack = require(game.ReplicatedStorage.PleinAxe.SoccerPack)
local counts =
	{ 356, 542, 204, 1383, 1230, 1240, 478, 271, 267, 633, 525, 209, 212, 191, 431, 263, 535, 375, 508, 173, 344 }
local result = { frames = 0, clips = 0, mirrors = 0, peak = 0 }
for id, n in counts do
	assert(math.abs(Pack.length(id) * 60 - n + 1) < 0.0001, "Length " .. id)
	local s, m = {}, {}
	for i = 1, n do
		Pack.at(id, (i - 1) / 60, false, s)
		assert(s.id == id and math.abs(s.frame - i) < 0.00001, "Wrong frame")
		for _, v in
			{
				s.leftKnee,
				s.leftShin,
				s.rightKnee,
				s.rightShin,
				s.lArm,
				s.rArm,
				s.lFore,
				s.rFore,
				s.lGrip,
				s.rGrip,
				s.up,
				s.torso.RightVector,
			}
		do
			assert(math.abs(v.Magnitude - 1) < 0.0001, "Axis in take " .. id)
		end
		assert(s.left.Magnitude <= 1.761 and s.right.Magnitude <= 1.761 and s.hip.Magnitude < 32, "Leg or hip scale")
		if i % 10 == 1 or i == n then
			Pack.at(id, (i - 1) / 60, true, m)
			local d = (m.left - s.right * Vector3.new(-1, 1, 1)).Magnitude
			assert(d < 0.0001, "Mirror take " .. id)
			result.peak = math.max(result.peak, d)
			result.mirrors += 1
		end
		result.frames += 1
	end
	result.clips += 1
end
return result
