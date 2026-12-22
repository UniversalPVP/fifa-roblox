-- Play Solo, server. Isolated keeper plans use the match's actual pose solver.
local Server = game.ServerScriptService.PleinAxeServer
local Shared = game.ReplicatedStorage.PleinAxe
local Config = require(Shared.Config)
local C = require(Shared.Constants)
local Pose = require(Shared.AthletePose)
local Arena = require(Server.Arena)
local Goalkeeper = require(Server.Goalkeeper)
local Capture = require(Server.KeeperCapture)
local cases = {
	-- Height, lateral gap, smother, punch, take, marker, source side
	{ 4.1, 0.22, false, false, 15, 316, -1 },
	{ 3.2, 2.45, false, false, 15, 316, -1 },
	{ 3.2, 2.45, false, true, 16, 194, 1 },
	{ 2.8, 0.25, false, false, 16, 194, 1 },
	{ 2.05, 0.25, false, false, 16, 194, 1 },
	{ 0.59, 2.4, false, false, 17, 431, 1 },
	{ 0.59, 0.18, false, false, 17, 431, 1 },
	{ 0.52, 0.26, true, false, 17, 431, 1 },
}
local folder = Instance.new("Folder")
local stats = { cases = 0, sampled = 0, markerError = 0, wrist = 0, gaps = {} }
local function trial(a, visual, row, sign)
	local h, across, smother, punch, id, frame, original = table.unpack(row)
	a.pos, a.face, a.vel = Vector3.new(-96, 0, 0), Vector3.xAxis, Vector3.zero
	visual.locomotion = nil
	local target = a.pos + Vector3.new(1.05, h, across * sign)
	local plan = assert(Goalkeeper.plan(a, target, 1, smother), "Unreachable planned save")
	plan.punch = punch
	local dt = C.Match.Step
	local contact = dt * 10
	Goalkeeper.begin(a, plan, 0, contact, {})
	local name = plan.style .. (if punch then "Punch" else "")
	local m = {
		actionFoot = plan.side,
		ballPosition = target,
		actionDuration = plan.duration,
		contactTime = contact,
		keeperPunch = punch,
		stream = true,
	}
	-- Check timing at both lead-time extremes, independently of display cadence.
	local scratch = {}
	for _, lead in { C.Keeper.MinimumLead, C.Keeper.MaximumLead } do
		m.contactTime = lead
		local last = 0
		for _, t in { lead / 2, lead, lead + 0.03, plan.duration - 0.015 } do
			local s, w = Capture.sample(scratch, plan.style, t, m, plan.side, 1)
			assert(s and s.id == id and s.frame > last and w > 0 and w <= 1, name)
			if t == lead then
				assert(math.abs(s.frame - frame) < 0.001, name)
			end
			last = s.frame
		end
		assert(not Capture.sample(scratch, "keeperThrow", lead, m, plan.side, 1), "Distribution treated as a save")
		assert(scratch.keeperCapture.weight == 0, "Stale keeper pose")
	end
	m.contactTime = contact
	local prev = 0
	for tick = 0, math.ceil(plan.duration / dt) do
		local t = tick * dt
		local active = Goalkeeper.move(a, plan, t, dt)
		m.velocity = a.vel
		Arena.pose(visual, a.pos, a.face, a.vel.Magnitude, t, if active then plan.style else nil, t, m)
		local sample = visual.keeperCapture
		if not active or tick == 0 then
			assert(not sample or sample.weight == 0, "Residual motion")
			continue
		end
		assert(sample and sample.id == id and sample.frame > prev, name)
		assert(sample.mirror == (original ~= sign) and sample.weight > 0, name)
		prev = sample.frame
		stats.sampled += 1
		local f = visual.frames
		for i = 1, 2 do
			local wrist = f[10 + i] * Vector3.new(0, -Pose.LowerArm * visual.scale / 2, 0)
			local pin = f[12 + i] * (Pose.Wrist * visual.scale)
			assert((wrist - pin).Magnitude < 0.001, "Wrist " .. name)
			stats.wrist = math.max(stats.wrist, (wrist - pin).Magnitude)
		end
		if tick == 10 then
			local hand = f[if sign == -1 then 13 else 14]
			local inside = hand * Vector3.new(-sign * visual.palmPad * visual.scale, 0, 0)
			local gap = math.abs((inside - target).Magnitude - C.Ball.Radius)
			stats.gaps[name] = math.max(stats.gaps[name] or 0, gap)
			stats.markerError = math.max(stats.markerError, math.abs(sample.frame - frame))
			assert(math.abs(sample.frame - frame) < 0.001 and sample.weight > 0.3, name)
			stats.cases += 1
		end
	end
end
local ok, err = pcall(function()
	local keeper = Config.newTeam("H", 1, 1, "4-3-3")[1]
	local visual = Arena.spawnFootballer({ footballers = folder }, keeper)
	keeper.visual = visual
	for _, row in cases do
		for _, sign in { -1, 1 } do
			trial(keeper, visual, row, sign)
		end
	end
	assert(stats.cases == #cases * 2, "Incomplete keeper cases")
end)
folder:Destroy()
assert(ok, tostring(err))
return stats
