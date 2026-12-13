-- Resolve intent once, at contact. Only players can adjust their path afterwards.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local FootballAI = require(script.Parent.FootballAI)
local Rules = require(script.Parent.Rules)
local Tune, Field = Constants.Passing, Constants.Field
local flat, unit = Math.planar, Math.unit
local Passing = {}

local function inField(p)
	return Math.point(
		math.clamp(p.X, 1 - Field.HalfLength, Field.HalfLength - 1),
		math.clamp(p.Z, 1 - Field.HalfWidth, Field.HalfWidth - 1)
	)
end

local function laneRisk(start, offset, defenders, duration, aerial)
	local length2 = math.max(0.01, offset:Dot(offset))
	local risk = 0
	for _, d in defenders do
		if d.sentOff then
			continue
		end
		local rel = d.pos - start
		local t = math.clamp(rel:Dot(offset) / length2, 0, 1)
		if t < 0.035 or (aerial and t < 0.80) then
			continue
		end
		local future = rel + d.vel * math.min(0.43, duration * t)
		local along = math.clamp(future:Dot(offset) / length2, 0.02, 1)
		local gap = (future - offset * along).Magnitude
		local reach = Constants.Ball.ControlRadius
			+ math.min(3.2, duration * along * 4)
				* ((d.stats.interception or d.stats.reactions) * 0.6 + d.stats.reactions * 0.4)
		risk = math.max(risk, math.clamp((reach + 1.6 - gap) / reach, 0, 1))
	end
	return risk
end

function Passing.pick(ctx, actor, kind, axis, strength, assist)
	local team, defenders = ctx:team(actor.side), ctx:team(Rules.other(actor.side))
	local attack = ctx.attackDir(actor.side)
	local ball = flat(ctx.ball.pos)
	local marked = Rules.offsideList(actor, team, defenders, ball.X, attack)
	local through, aerial = kind == "through", kind == "cross"
	local range = Tune.Range[kind] + strength * Tune.ExtraRange[kind]
	local preferred = if aerial
		then 20 + strength * 42
		elseif through then 17 + strength * 31
		else 10 + strength * 30
	local best, highest = nil, -math.huge
	for _, mate in team do
		if mate == actor or mate.sentOff or mate.keeperPlay or (mate.stunUntil or 0) > ctx.time then
			continue
		end
		local offset = flat(mate.pos - actor.pos)
		local distance = offset.Magnitude
		if distance < 2.8 or distance > range then
			continue
		end
		local duration = math.min(1.35, distance / (if aerial then 48 else 27 + distance * 0.44))
		local alignment = axis:Dot(offset.Unit)
		local run = math.clamp(mate.vel:Dot(axis) / 14, 0, 1)
		local ahead = unit(offset + mate.vel * math.min(0.50, duration)):Dot(axis)
		local fit = math.max(alignment, ahead - 0.014)
		if fit < Tune.Cone[assist] or alignment < 0.32 then
			continue
		end
		local risk = laneRisk(ball, flat(mate.pos - ball), defenders, duration, aerial)
		local score = fit * (if assist == 1 then 122 else 91) - math.abs(distance - preferred) * 0.55
		score -= risk * (if assist == 1 then 5 else 14)
		if mate.keeper then
			score -= 13
		end
		if marked[mate] then
			score -= 23
		end
		if through then
			score += run * 10 + math.clamp(offset.X * attack, -18, 18) * 0.28
		end
		if score > highest then
			best, highest = mate, score
		end
	end
	return best
end

-- Pass into the runner's stride, leaving enough time to accelerate from rest.
local function destination(ctx, mate, kind, strength, axis)
	local start = flat(ctx.ball.pos)
	local through = kind == "through"
	local aerial = kind == "cross"
	local function estimate(distance)
		if aerial then
			return math.clamp(distance / 48, 0.5, 1.52)
		end
		local arrival = Tune.ArrivalSpeed
			+ strength * Tune.ChargedArrival
			+ (if through then Tune.ThroughArrival else 0)
		return math.log(1 + Constants.Ball.Friction * distance / arrival) / Constants.Ball.Friction
	end
	local heading = unit(mate.pos - start, axis)
	local forward = Vector3.xAxis * ctx.attackDir(mate.side)
	local run = unit(mate.vel, heading)
	local path = unit(heading * 0.39 + forward * 0.25 + axis * 0.12 + run * 0.48, heading)
	-- Once a runner has committed, the run matters more than a coarse eight-way aim.
	local commitment = math.clamp((mate.vel.Magnitude - 2) / 6, 0, 1) * math.clamp(run:Dot(heading) * 1.5, 0, 1)
	path = unit(path:Lerp(run, commitment * 0.82), heading)
	local point = mate.pos
	local time = 0
	for _ = 1, 3 do
		time = estimate((point - start).Magnitude)
		local lead = mate.vel * (math.min(time, 1.12) * (if aerial then 0.65 else 0.73))
		if through then
			local speed = math.max(0, mate.vel:Dot(path))
			local advance = math.min(Tune.LeadLimit, time * (speed * 0.63 + math.min(7, time * 10) + strength * 5))
			lead = path * advance
		end
		point = inField(mate.pos + lead)
	end
	if (through or (not aerial and strength > 0.55)) and (point - start).Magnitude > 5 then
		-- Lead around a nearer runner instead of asking the ball to pass through him.
		local delta = point - start
		local normal = Vector3.new(-delta.Z, 0, delta.X).Unit
		local correction = 0
		for _, other in ctx:team(mate.side) do
			if other == mate or other == ctx.selected or other.sentOff then
				continue
			end
			local t = (other.pos - start):Dot(delta) / delta:Dot(delta)
			if t < 0.21 or t > 0.86 then
				continue
			end
			local width = (other.pos - start + other.vel * math.min(t * time, 0.4)):Dot(normal)
			if math.abs(width) < Tune.SideClearance then
				local offset = (Tune.SideClearance - math.abs(width)) / t
				if offset > math.abs(correction) then
					correction = if width > 0 then -offset else offset
				end
			end
		end
		point = inField(point + normal * math.clamp(correction, -3.6, 3.6))
	end
	return point, time
end

-- A cursor carries distance as well as a heading. Do not select a nearer
-- player merely because they share the same sight line as the intended receiver.
local function pointed(ctx, kick, axis, strength, assist)
	local kind, actor = kick.kind, kick.actor
	local start = flat(ctx.ball.pos)
	local requested = inField(flat(kick.cursor))
	local range = Tune.Range[kind] + strength * Tune.ExtraRange[kind]
	local goal = inField(start + Math.limit(requested - start, range))
	local offset = goal - start
	local along = unit(offset, axis)
	local reach = Constants.Desktop.SnapRadius[assist]
	local best, cost = nil, math.huge
	for _, mate in ctx:team(actor.side) do
		if mate == actor or mate.sentOff or mate.keeperPlay or (mate.stunUntil or 0) > ctx.time then
			continue
		end
		local delta = mate.pos - start
		if delta.Magnitude < 2.6 or delta.Magnitude > range + reach or unit(delta):Dot(along) < 0.35 then
			continue
		end
		local gap = (mate.pos - requested).Magnitude
		local moving = mate.pos + mate.vel * math.min(0.68, offset.Magnitude / 43)
		local projected = (moving - requested).Magnitude
		local score = math.min(gap, projected + 0.85)
		if score < reach and score < cost then
			best, cost = mate, score
		end
	end
	local duration = math.clamp(offset.Magnitude / 40, 0.08, 1.52)
	if best then
		local lead, time = destination(ctx, best, kind, strength, along)
		local factor = Tune.Correction[assist] * math.clamp(1 - cost / (reach * 1.25), 0.15, 1)
		goal = goal:Lerp(lead, factor)
		duration = time
	end
	return best, goal, duration, along
end

function Passing.prepare(ctx, kick)
	local axis, actor, kind = kick.direction, kick.actor, kick.kind
	local assist = kick.assist or 2
	local strength = math.clamp(kick.power, 0, 1)
	local target, goal, duration
	if kick.cursor then
		target, goal, duration, axis = pointed(ctx, kick, axis, strength, assist)
	else
		target = Passing.pick(ctx, actor, kind, axis, strength, assist)
		if not target then
			return nil, axis, strength
		end
		goal, duration = destination(ctx, target, kind, strength, axis)
	end
	local point = goal
	local charge, profile
	if kind == "cross" and (goal - ctx.ball.pos).Magnitude < Tune.ChipRange then
		profile, duration = ctx.ball:shortChip(actor, goal, strength)
		charge = strength
	elseif kind == "cross" then
		charge, point, duration = FootballAI.aerialDelivery(ctx.ai.passProbe, actor, ctx.ball, {
			kind = kind,
			point = goal - unit(flat(goal - ctx.ball.pos)) * math.min(2.7, (goal - ctx.ball.pos).Magnitude * 0.05),
		})
		charge = math.clamp(charge + (strength - 0.5) * 0.028, 0, 1)
		duration += 0.06
	else
		charge, profile = ctx.ball:drivenPass(actor, kind, goal, strength)
	end
	local aim = unit(flat(point - ctx.ball.pos), axis)
	local direction = if kick.cursor then aim else unit(axis:Lerp(aim, Tune.Correction[assist]), axis)
	return target, direction, charge, profile, duration, flat(goal - ctx.ball.pos).Magnitude
end

function Passing.track(ctx, flight, duration, kind, assist, distance)
	local ball = ctx.ball
	local target = flight.target
	if not target or target.keeper or not duration then
		return
	end
	-- Recompute the meeting time from the actual impulse. A tired runner
	-- may have hit the power ceiling, in which case the receiver checks back.
	if kind ~= "cross" and distance then
		local low, high = 0, 1.65
		for _ = 1, 9 do
			local t = (low + high) * 0.5
			if flat(FootballAI.projectBall(ball, t) - ball.pos).Magnitude < distance then
				low = t
			else
				high = t
			end
		end
		duration = (low + high) * 0.5
	end
	local point = flat(FootballAI.projectBall(ball, duration))
	if (point - target.pos).Magnitude > duration * 23 + 1.4 then
		return
	end
	flight.point = point
	flight.arrive = ctx.time + duration
	flight.kind = kind
	flight.assist = assist
	flight.input = ctx.input
	flight.sequence = ball.contactSequence
end

function Passing.approach(ctx, actor)
	local f = ctx.reception
	local ball = ctx.ball
	if
		not f
		or f.target ~= actor
		or not f.arrive
		or ball.owner
		or ball.passFrom ~= f.from
		or ball.lastTouch ~= f.from
		or ctx.time > f.arrive + Tune.ReceiverMargin
		or (ball.contactSequence ~= f.sequence and ball.contactKind ~= "bounce")
		or actor.jockey
		or actor.keeper
		or (actor.stunUntil or 0) > ctx.time
	then
		return
	end
	local remaining = math.max(0.04, f.arrive - ctx.time)
	local input = actor.intent
	if input.Magnitude < 0.10 then
		f.input = Vector3.zero
	end
	if not ctx.nextKick and input.Magnitude > 0.16 and (input - f.input).Magnitude > 0.36 then
		f.override = true
	end
	if f.override or (f.assist == 1 and input.Magnitude > 0.16) then
		return
	end
	local delta = f.point - actor.pos
	local incoming = flat(ball.pos - actor.pos)
	if incoming:Dot(ball.vel) > 0 and incoming.Magnitude > 2 then
		return
	end
	if delta.Magnitude > remaining * 24 + 2.6 then
		return
	end
	local radius = if f.kind == "through" then 0.15 else 0.48
	local urgency = math.clamp((delta.Magnitude - radius) / math.max(1.6, remaining * 12), 0, 1)
	actor.intent = unit(delta) * urgency
	actor.sprint = urgency > 0.86 and delta.Magnitude > 3.1
	if remaining < 0.23 and (f.kind == "cross" or actor.vel.Magnitude < 4) then
		actor.lookAt = unit(incoming, actor.face)
	end
end

return Passing
