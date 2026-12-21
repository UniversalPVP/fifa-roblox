-- Run on the Studio server. Isolated regulation-size pitch and real 60 Hz
-- match steps. Outfield players hold the fixture's starting lines between AI decisions.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local Constants = require(game.ReplicatedStorage.PleinAxe.Constants)
local dt, pitch = Constants.Match.Step, Constants.Field
local folder = Instance.new("Folder")
local part = Instance.new("Part")
local sim = Match.new({ footballers = folder, ball = part })
local function pt(depth, z, height)
	return Vector3.new(pitch.HalfLength - depth, height or 0, z or 0)
end
local function round(x)
	return math.round(x * 100) / 100
end
local function setup(level)
	sim:start({
		home = 1,
		away = 2,
		homeKit = 1,
		awayKit = 2,
		formation = "4-3-3",
		tactic = "Balanced",
		mode = "Match",
		width = 2,
		depth = 2,
		press = 2,
		difficulty = level or 2,
		duration = 4,
	})
	sim.time, sim.phase, sim.periodStarted, sim.clock = 10, "Playing", true, 65
	sim.restart, sim.scene, sim.shotSide, sim.offside, sim.reception = nil, nil, nil, nil, nil
	sim.selectionLock, sim.aiTime = 20, 50
	sim.random = Random.new(931)
	sim:clearInput()
	for i, a in sim.actors do
		a.pos = pt(73 + i * 3, if a.side == "A" then -38 else 38)
		a.intent, a.face, a.vel = Vector3.zero, Vector3.xAxis * sim.attackDir(a.side), Vector3.zero
		a.actionEnd, a.actionStart, a.keeperPlay, a.saveAt, a.lookAt = nil, nil, nil, nil, nil
	end
	local keeper, opponent = sim.away[1], sim.home[11]
	keeper.pos, keeper.face = pt(6), -Vector3.xAxis
	sim.home[1].pos = pt(205)
	sim:select(opponent, 5)
	local b = sim.ball
	b:reset(pt(28))
	return keeper, opponent, b
end
local function think()
	sim.ai:think(sim, Constants.Match.AIInterval)
	for _, a in sim.actors do
		if not a.keeper then
			a.intent, a.sprint = Vector3.zero, false
		end
	end
end
local function run(ticks, keep, b)
	local start = sim.time
	local r = { saves = 0, style = "-", peakDepth = 0, lowDepth = 100, recovery = false }
	local previous = b.contactSequence
	for i = 1, ticks do
		if i % 8 == 1 then
			think()
		end
		sim:step(dt)
		local depth = pitch.HalfLength - keep.pos.X
		r.peakDepth = math.max(r.peakDepth, round(depth))
		r.lowDepth = math.min(r.lowDepth, round(depth))
		if keep.keeperPlay and not r.start then
			r.style = keep.keeperPlay.style
			r.punch = keep.keeperPlay.punch
			r.start = round(sim.time - start)
		elseif r.start and not keep.keeperPlay then
			r.recovery = true
		end
		if b.contactSequence ~= previous then
			previous = b.contactSequence
			if b.contactKind == "save" then
				r.saves += 1
				r.when = round(sim.time - start)
				r.caught = b.owner == keep
				r.zOut = round(b.vel.Z)
			elseif b.contactKind == "deflection" then
				r.deflection = b.contactActor
				r.deflectionHeight = round(b.pos.Y)
			elseif b.contactKind == "bounce" then
				r.bounce = true
			elseif b.contactActor == keep.id and b.contactKind == "pass" then
				r.release = keep.action
				r.releaseAt = round(sim.time - start)
				r.clearZ = round(b.vel.Z)
				r.kickSpace = round((keep.pos - sim.home[11].pos).Magnitude)
			end
		end
		if sim.phase ~= "Playing" then
			break
		end
	end
	r.depth, r.z, r.phase = round(pitch.HalfLength - keep.pos.X), round(keep.pos.Z), sim.phase
	r.owner = b.owner and b.owner.id or "-"
	return r
end
local result = {}
local function position(label, depth, z, cover, runner)
	local g, o, b = setup()
	o.pos = pt(depth + 1, z)
	b:reset(pt(depth, z))
	b:take(o, sim.time)
	b.touchAt = sim.time + 6
	if cover then
		sim.away[4].pos = pt(depth - 3, z * 0.85)
	end
	if runner then
		sim.home[9].pos = pt(9, -5)
	end
	result[label] = run(72, g, b)
end
do
	local g, o, b = setup()
	o.pos = pt(11, 2)
	b:reset(pt(10, 2))
	b:take(o, sim.time)
	b.touchAt = sim.time + 6
	result.escape = run(157, g, b)
end
position("close", 9, 0)
position("open", 18, 1)
position("screened", 18, 1, true)
position("wing", 12, 24)
position("cutback", 12, 24, false, true)
position("mirror", 12, -24)
position("far", 121, 18)
do
	local g, o, b = setup()
	o.pos = pt(118, 12)
	b:reset(pt(117, 12))
	b:take(o, sim.time)
	b.touchAt = sim.time + 12
	run(160, g, b)
	local low, high, peak = g.pos.Z, g.pos.Z, 0
	for i = 1, 300 do
		if i % 8 == 1 then
			think()
		end
		sim:step(dt)
		low = math.min(low, g.pos.Z)
		high = math.max(high, g.pos.Z)
		peak = math.max(peak, g.vel.Magnitude)
	end
	result.watch = { width = round(high - low), peak = round(peak) }
end
local function launch(label, depth, z, y, vx, vz, vy, kind, level, support)
	local g, o, b = setup(level)
	local start = pt(depth, z, y)
	b:reset(start)
	b.pos = start
	local from = if kind == "back" then sim.away[3] else o
	b:release(from, Vector3.new(vx, vy, vz), sim.time)
	b.touchTime = sim.time
	b:recordContact(if kind == "shot" then "shoot" else "pass", from)
	if kind == "shot" then
		sim.shotSide = "H"
	end
	if support then
		sim.home[8].pos = pt(if label == "traffic" or label == "punch" then 9 else 14, support)
	end
	result[label] = run(96, g, b)
end
for _, name in { "afterJump", "afterCross" } do
	local g, o, b = setup()
	sim.away[2].pos = pt(27, 10)
	local cross = name == "afterCross"
	local origin = if cross then pt(10, 24, 2.3) else pt(20, 0, 3.3)
	b:reset(origin)
	b.pos = origin
	b:release(o, if cross then Vector3.new(3, 14, -40) else Vector3.new(53, 9, 0), sim.time)
	b.touchTime = sim.time
	b:recordContact(if cross then "pass" else "shoot", o)
	if not cross then
		sim.shotSide = "H"
	end
	result[name] = run(185, g, b)
end
launch("centre", 22, 0, 0.26, 58, 0, 0, "shot")
launch("wide", 19, 9, 0.26, 72, 0, 0, "shot")
launch("lowLeft", 21, -3.9, 0.26, 55, 0, 0, "shot")
launch("lowRight", 21, 3.9, 0.26, 55, 0, 0, "shot")
launch("hand", 20, 0, 3.3, 53, 0, 9, "shot")
launch("top", 23, 0, 2.7, 56, 0, 16.5, "shot")
launch("postHigh", 24, 9, 2.7, 64, 0, 16, "shot")
-- Identical bounce on either side of FootballAI's handling limit (at most 56).
launch("skid", 22, 1, 1.52, 57, 0, -1, "shot")
launch("skidHeld", 22, 1, 1.52, 51, 0, -1, "shot")
launch("break", 28, 3, 0.26, 25, 0, 0, "pass")
launch("cross", 10, 24, 2.3, 3, -40, 14, "pass")
launch("punch", 10, 24, 2.9, 3, -40, 16.5, "pass", 2, 1)
launch("traffic", 10, 24, 2.9, 3, -40, 16.5, "pass", 2, 2)
launch("inswing", 16, -26, 1, 14, 43, 17, "pass")
launch("overhit", 26, 24, 2.3, 2, -40, 17, "pass")
launch("back", 19, 0, 0.26, 34, 0, 0, "back")
launch("backBounce", 21, 1, 1.9, 39, 0, -3, "back")
launch("danger", 20, 2, 0.26, 69, 0, 0, "shot", 2, 7)
for _, crowded in { false, true } do
	local g, _, b = setup()
	sim.away[2].pos = pt(27, 10)
	if crowded then
		sim.home[9].pos = pt(18, 6)
	end
	b:reset(g.pos - Vector3.xAxis * 0.67)
	b.pos += Vector3.yAxis * 2.30
	b:take(g, sim.time, true)
	result[if crowded then "clear" else "outlet"] = run(140, g, b)
end
local trials = {}
for level = 1, 3 do
	local n = { tries = 0, saved = 0, goals = 0, held = 0, attempted = 0 }
	for _, speed in { 50, 66, 79 } do
		for _, z in { -8, -5, -3, 0, 3, 5, 8 } do
			local g, o, b = setup(level)
			b:reset(pt(24, z))
			b:release(o, Vector3.xAxis * speed, sim.time)
			b.touchTime = sim.time
			b:recordContact("shoot", o)
			sim.shotSide = "H"
			local row = run(56, g, b)
			n.tries += 1
			n.saved += row.saves
			if row.phase == "Goal" then
				n.goals += 1
			end
			if row.caught then
				n.held += 1
			end
			if row.start then
				n.attempted += 1
			end
		end
	end
	trials[tostring(level)] = n
end
result.trials = trials
folder:Destroy()
part:Destroy()
-- The identical protocol can also be used on the pre-change place for comparison.
if Constants.Keeper.ScanPeriod then
	assert(
		result.escape.caught and result.escape.release == "keeperPunt" and result.escape.kickSpace > 4.0,
		"clear the striker"
	)
	for _, row in { result.afterCross, result.afterJump } do
		assert(
			row.caught and row.release == "keeperThrow" and row.owner == "A02" and not row.deflection,
			"keeper distribution after save"
		)
	end
	assert(result.open.depth > result.screened.depth + 2, "one on one")
	assert(result.close.caught and result.close.style == "smother" and result.close.recovery, "smother")
	assert(math.abs(result.wing.z + result.mirror.z) < 0.25 and result.cutback.z < result.wing.z - 0.8, "angle")
	assert(result.watch.width > 0.3 and result.watch.peak < 2, "scan")
	assert(
		result.lowLeft.saves == 1 and result.lowRight.saves == 1 and result.lowRight.style ~= result.lowLeft.style,
		"dive"
	)
	assert(result.lowLeft.start > 0.07 and result.lowLeft.recovery and result.lowRight.recovery, "timing")
	assert(
		result.skid.bounce
			and result.skid.saves == 1
			and not result.skid.caught
			and result.skid.zOut > 0
			and result.skid.recovery,
		"hard bounce must be parried wide"
	)
	assert(result.skidHeld.bounce and result.skidHeld.saves == 1 and result.skidHeld.caught, "bounce catch")
	assert(result.hand.caught and result.hand.style == "saveJump" and not result.top.caught, "high ball")
	assert(result.cross.caught and not result.overhit.start and result.inswing.caught, "cross")
	assert(result.punch.punch and result.punch.saves == 1 and not result.punch.caught, "punch")
	assert(result.traffic.deflection == "H08" and result.traffic.saves == 0, "deflected ball")
	assert(result.danger.zOut < 0 and result.danger.saves == 1, "safe parry")
	assert(
		not result.back.start and not result.backBounce.start and result.backBounce.release == "keeperClear",
		"backpass"
	)
	assert(result.outlet.release == "keeperThrow" and result.outlet.owner == "A02", "outlet")
	assert(result.clear.release == "keeperPunt" and result.clear.phase == "Playing", "clearance")
	for _, row in trials do
		assert(row.goals > 0 and row.saved > 0 and row.saved + row.goals <= row.tries, "shot distribution")
	end
end
return result
