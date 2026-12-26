-- Studio, server. Sample the actual pose path and card prop in an isolated
-- match. No mutation of the ongoing quick match or its event stream.
local Server = game.ServerScriptService.PleinAxeServer
local Match = require(Server.Match)
local MatchScenes = require(Server.MatchScenes)
local dt = require(game.ReplicatedStorage.PleinAxe.Constants).Match.Step
local root = Instance.new("Folder")
local pitch = Instance.new("Folder")
local ball = Instance.new("Part")
pitch.Parent, ball.Parent = root, root
local X = Vector3.xAxis
local match = Match.new({ model = root, footballers = pitch, ball = ball })
local function reset()
	match:start({
		home = 1,
		away = 2,
		homeKit = 2,
		awayKit = 1,
		formation = "4-4-2",
		tactic = "Balanced",
		mode = "Match",
		width = 2,
		depth = 2,
		press = 2,
		duration = 1,
		difficulty = 2,
		presentation = true,
	})
	match:clearScene()
	match.phase, match.restart, match.periodStarted = "Playing", nil, true
	match.aiTime = match.time + 12
	for i, a in match.actors do
		a.pos = Vector3.new(-42 + i, 0, -36 + i * 3)
		a.face = if a.side == "H" then X else -X
	end
	return match.home[11], match.away[3]
end
local results = {}
local function exercise()
	for emote, take in { Fist = 12, Arms = 13, Jump = 14, Salute = 0 } do
		local player = reset()
		player.pos = X * 80
		local origin = player.pos
		match.ball.lastTouch = player
		match:goal("H", X * 105)
		local scene = match.scene
		assert(not scene.pair and match:chooseCelebration(scene.id, emote), "celebration")
		local previous
		local row = { low = math.huge, high = -math.huge, step = 0, frames = 0, hand = -math.huge, turn = 0 }
		for _ = 1, math.floor(scene.duration / dt) do
			match:step(dt)
			match:render(nil, true)
			local _, _, _, pose = MatchScenes.goalPose(scene, player, match.time)
			if pose and (pose.soccerScene or pose.brow) then
				assert((pose.soccerScene or 0) == take and player.pos == origin, "wrong clip or tactical root")
				local f = player.visual.frames
				if take == 0 and pose.brow > 0.97 then
					local palm = f[if pose.mirror == 1 then 14 else 13]
					row.browDistance = math.min(row.browDistance or math.huge, (palm.Position - f[15].Position).Magnitude)
				end
				local y = f[1].Y / (player.visual.scale or 1)
				row.low, row.high = math.min(row.low, y), math.max(row.high, y)
				row.hand = math.max(row.hand, f[14].Y - f[1].Y, f[13].Y - f[1].Y)
				row.frames += 1
				for j, cf in f do
					assert(cf.Position.Magnitude < 200, "invalid position")
					if previous and j ~= 6 then
						row.step = math.max(row.step, (previous[j].Position - cf.Position).Magnitude)
						local _, r = previous[j]:ToObjectSpace(cf):ToAxisAngle()
						if math.deg(math.abs(r)) > row.turn then
							row.turn, row.limb, row.at = math.deg(math.abs(r)), j, row.frames
						end
					end
				end
				assert(f[9].Y > 0 and f[10].Y > 0, "shoe centre below ground")
				previous = table.clone(f)
			end
		end
		assert(row.frames > 130 and row.hand > 0.38, emote .. " missing")
		assert(row.turn < 55 and row.step < 0.45,
			string.format("%s discontinuity %.2f° @%d [%d] step %.3f", emote, row.turn, row.at, row.limb, row.step))
		if take == 0 then
			assert(row.browDistance and row.browDistance < 0.78, "missing brow salute")
		end
		if take == 12 then
			assert(row.low < 1.88, "knees")
		end
		if take == 14 then
			assert(row.high > 2.76, "jump")
		end
		results[emote] = row
		task.wait()
	end
	for _, case in { { "Yellow", 1, "Y", 20 }, { "Red", 2, "YR", 21 }, { "Red", 0, "R", 21 } } do
		local victim, offender = reset()
		victim.pos, offender.pos = X * 4, X * 2
		offender.cards = case[2]
		local decision = match:newDecision("FreeKick", "H", victim.pos, offender, victim, case[1], true, 2)
		match:stopForDecision(decision)
		local center = match.officials.center
		local seen, peak, frames = "", -math.huge, 0
		local prior = ""
		for _ = 1, math.ceil(decision.duration / dt) + 4 do
			match:step(dt)
			match:render(nil, true)
			local signal = ""
			if center.cardTake then
				assert(center.cardTake.id == case[4], "wrong take")
				frames += 1
			end
			if center.card.Transparency == 0 then
				signal = if center.card.Color.G > 0.6 then "Y" else "R"
				local f = center.visual.frames
				peak = math.max(peak, f[14].Y - f[1].Y)
				if signal ~= prior then
					seen ..= signal
				end
			end
			prior = signal
		end
		assert(not center.cardTake and center.card.Transparency == 1 and frames > 45, "persistent card")
		assert(peak > 0.65 and seen == case[3], "presentation " .. seen .. " peak " .. peak)
		assert(offender.cards == case[2], "discipline altered")
		results[seen] = { frames = frames, height = peak }
		task.wait()
	end
end
local ok, err = pcall(exercise)
root:Destroy()
assert(ok, tostring(err))
return results
