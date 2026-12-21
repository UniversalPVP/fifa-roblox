-- QA only. Run on the Studio server in a paused local quick match, then run
-- studio-motion-camera.luau on the client. Never part of the Rojo place.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local C = require(game.ReplicatedStorage.PleinAxe.Constants)
local dt = C.Match.Step
local folder, part = Instance.new("Folder"), Instance.new("Part")
local v = Vector3.new
local shelf = Instance.new("Folder")
shelf.Name = "PoseQA285"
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
	local results = { follow = {} }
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
	for i = 0, 189 do
		match.input, match.inputAt, match.sprint = if i >= 30 then aim else Vector3.zero, match.time, i >= 55
		if i == 127 then
			match:action("shoot", 0.86, aim, 2)
			assert(match.pendingKick, "Pas de tir")
		end
		match:step(dt)
		match:render(nil, true)
		capture("run", actor, i, ref)
		if i >= 131 and i <= 135 then
			local f = actor.visual.frames
			local boot = f[if (actor.actionFoot or actor.visual.preferredLeg) == 1 then 10 else 9]
			table.insert(results.follow, (boot.Position - f[1].Position):Dot(aim))
		end
		if i == 131 then
			results.shot = {
				contact = ball.contactKind,
				speed = ball.vel.Magnitude,
				foot = actor.actionFoot or actor.visual.preferredLeg,
				frame = i,
			}
			assert(ball.contactKind == "shoot" and not ball.owner, "Frappe absente")
		end
	end
	-- Pulling the striking foot towards the old ball position made it recoil
	-- relative to the hips while the runner continued forward.
	assert(
		results.follow[3] > results.follow[1] and results.follow[5] > results.follow[3],
		"Pied freiné après le tir"
	)
	setup()
	match:queueRestart("Touch", "H", v(19, 0, C.Field.HalfWidth), 1.1)
	local restart = match.restart
	local thrower = restart.taker
	local basis = CFrame.lookAt(thrower.pos, thrower.pos + thrower.face)
	local ticks = 0
	while not match:restartReady() and ticks < 720 do
		match:step(dt)
		match:render(nil, true)
		ticks += 1
		if restart.readyAt - match.time <= 1.05 then
			capture("throw", thrower, math.round((match.time - restart.readyAt) / dt), basis)
		end
	end
	assert(match:restartReady(), "Remise indisponible")
	match:action("pass", 0.35, thrower.face, 2)
	assert(match.pendingKick.kind == "throw", "Pas de touche")
	for i = 1, 47 do
		match:step(dt)
		match:render(nil, true)
		capture("throw", thrower, i, basis)
		if i == 10 then
			results.throw =
				{ contact = ball.contactKind, speed = ball.vel.Magnitude, id = thrower.index, frame = i }
		end
	end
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
