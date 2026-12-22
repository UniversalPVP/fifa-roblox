-- QA only. Run on the Studio server in a paused local quick match, then run
-- studio-motion-camera.luau on the client. Never part of the Rojo place.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local C = require(game.ReplicatedStorage.PleinAxe.Constants)
local dt = C.Match.Step
local folder, part = Instance.new("Folder"), Instance.new("Part")
local v = Vector3.new
local shelf = Instance.new("Folder")
shelf.Name = "StrideQA287"
local function exercise()
	local match = Match.new({ footballers = folder, ball = part })
	match:start({
		home = 1,
		away = 2,
		homeKit = 2,
		awayKit = 1,
		formation = "4-3-3",
		tactic = "Balanced",
		mode = "Match",
		width = 2,
		depth = 2,
		press = 2,
		duration = 1,
		difficulty = 2,
	})
	assert(#folder:GetChildren() == 22, "Effectif incomplet")
	match.random = Random.new(285)
	local ball = match.ball
	local results = { contacts = {}, clips = {}, minFacing = 1, near = 100, far = 0 }
	local function setup()
		match:clearInput()
		match:cancelKick()
		match.phase, match.scene, match.restart = "Playing", nil, nil
		match.reception, match.offside, match.shotReaction = nil, nil, nil
		match.clock, match.aiTime = 120, match.time + 30
		for i, a in match.actors do
			a.pos, a.face, a.vel, a.intent = v(-78 + 5 * i, 0, 48), Vector3.xAxis, Vector3.zero, Vector3.zero
			a.kickAt, a.stunUntil, a.sprint, a.jockey, a.protect = 0, 0, false, false, false
			a.actionStart, a.actionContact, a.actionEnd, a.lookAt, a.pendingTackle = nil, nil, nil, nil, nil
		end
		match.home[1].pos, match.away[1].pos = v(-99, 0, 0), v(99, 0, 0)
	end

	local function capture(label, actor, frame, reference)
		local rig = actor.visual
		local item = Instance.new("StringValue")
		item.Name = label .. frame
		item:SetAttribute("Index", actor.index)
		item:SetAttribute("Expression", rig.expression)
		local chunks = {}
		local function pack(cf)
			table.insert(chunks, string.pack("<ffffffffffff", reference:ToObjectSpace(cf):GetComponents()))
		end
		for _, cf in rig.frames do
			pack(cf)
		end
		pack(match.displayBall)
		-- Server to local Studio preview only, no live remotes.
		item.Value = string.gsub(table.concat(chunks), ".", function(x)
			return string.format("%02x", string.byte(x))
		end)
		item.Parent = shelf
	end
	setup()
	local actor = match.home[8]
	local aim = Vector3.xAxis
	actor.pos, actor.face = v(20, 0, 0), aim
	match:select(actor)
	ball:reset(actor.pos + aim * 0.94 + v(0, 0, 0.27))
	ball:take(actor, match.time)
	local ref = CFrame.lookAt(actor.pos, actor.pos + aim)
	local rival = match.away[4]
	rival.pos, rival.face = actor.pos + aim * 4.9, -aim
	local last
	for i = 0, 218 do
		match.input, match.inputAt, match.protect =
			if i >= 24 and i < 187 then -aim else Vector3.zero, match.time, i < 187
		rival.intent, rival.lookAt, rival.jockey =
			if (actor.pos - rival.pos).Magnitude > 5 then -aim * 0.49 else Vector3.zero, -aim, true
		match:step(dt)
		match:render(nil, true)
		capture("back", actor, i, ref)
		capture("opponent", rival, i, ref)
		local record = actor.ballContact
		local delta = ball.pos - actor.pos
		if i >= 40 and i < 187 then
			results.minFacing = math.min(results.minFacing, actor.face:Dot(aim))
			results.near = math.min(results.near, delta:Dot(aim))
			results.far = math.max(results.far, delta.Magnitude)
			if not results.lost and ball.owner ~= actor then
				results.lost = i
			end
		end
		if record and record ~= last and record.kind == "dribble" then
			local f = actor.visual.frames
			local gap = (f[if record.foot < 0 then 9 else 10].Position - record.position).Magnitude
			table.insert(results.contacts, { i, record.foot, math.round(gap * 1000) / 1000 })
			last = record
		end
		local c = actor.visual.strideCapture
		if c and c.weight > 0.15 then
			results.clips[tostring(c.id)] = true
		end
	end
	results.back = (v(20, 0, 0) - actor.pos):Dot(aim)
	setup()
	actor.pos, actor.face = v(20, 0, 0), aim
	match:select(actor)
	ball:reset(actor.pos + aim * 0.94 + v(0, 0, 0.27))
	ball:take(actor, match.time)
	for i = 0, 200 do
		match.input, match.inputAt, match.sprint =
			if i >= 16 and i < 162 then aim else Vector3.zero, match.time, i >= 80 and i < 162
		match:step(dt)
		match:render(nil, true)
		capture("run", actor, i, ref)
		local c = actor.visual.strideCapture
		if c and c.weight > 0.15 then
			results.clips[tostring(c.id)] = true
		end
	end
	results.run = (actor.pos - v(20, 0, 0)):Dot(aim)
	-- Defend sideways and retreat on both flanks, independently of attack.
	local Arena = require(Server.Arena)
	for _, sign in { -1, 1 } do
		for i = 1, 130 do
			local lateral = i <= 65
			local vel = if lateral then Vector3.zAxis * sign * 6 else -aim * 5
			rival.pos += vel * dt
			Arena.pose(
				rival.visual,
				rival.pos,
				aim,
				vel.Magnitude,
				match.time + i * dt,
				nil,
				nil,
				{ stream = true, velocity = vel, jockey = true }
			)
			local cursor = rival.visual.strideCapture
			if cursor and cursor.weight > 0.5 then
				results.clips[tostring(cursor.id)] = true
			end
			if i == 54 or i == 126 then
				assert(cursor and cursor.id == (if lateral then 19 else 18), "Defensive capture")
			end
		end
	end
	for _, id in { 1, 2, 3, 18, 19 } do
		assert(results.clips[tostring(id)], "Missing take " .. id)
	end
	assert(
		not results.lost and results.minFacing > 0.96 and results.near > 0.35 and results.far < 1.32,
		"Facing / possession"
	)
	local pulls, side = 0, 0
	for _, row in results.contacts do
		if row[1] >= 33 and row[1] < 187 then
			assert(row[2] ~= side and math.abs(row[3] - 0.40) < 0.075, "Sole out of reach or wrong foot")
			pulls += 1
			side = row[2]
		end
	end
	assert(pulls >= 5 and results.run > 30 and results.back > 7, "Control sequence")
	results.pulls = pulls
	return results
end
local ok, result = pcall(exercise)
folder:Destroy()
part:Destroy()
assert(ok, tostring(result))
local old = game.ReplicatedStorage:FindFirstChild(shelf.Name)
if old then
	old:Destroy()
end
shelf.Parent = game.ReplicatedStorage
return result
