local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)
local Footballers = require(script.Parent.Footballers)

local Field, Tune, Ball = Constants.Field, Constants.Keeper, Constants.Ball
local Goalkeeper = {}

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function Goalkeeper.inArea(point: Vector3, direction: number): boolean
	local depth = point.X * direction
	return depth >= -Field.HalfLength - Ball.Radius
		and depth <= -Field.HalfLength + Field.PenaltyDepth
		and math.abs(point.Z) <= Field.PenaltyHalfWidth
end

function Goalkeeper.facing(actor, direction: number): Vector3
	local forward = Vector3.xAxis * direction
	return if actor.face:Dot(forward) >= 0.55 then actor.face else forward
end

function Goalkeeper.reaction(actor, level)
	return level.reaction * (1.04 - actor.stats.reactions * 0.64)
end

function Goalkeeper.backpass(actor, ball)
	return not ball.owner
		and (
			ball.noHandsSide == actor.side
			or (
				ball.lastTouch
				and ball.lastTouch ~= actor
				and ball.lastTouch.side == actor.side
				and ball.contactKind == "pass"
				and ball.lastTouch.action ~= "header"
			)
		)
end

function Goalkeeper.plan(actor, point: Vector3, direction: number, smother: boolean?, modifier: number?)
	if not Goalkeeper.inArea(point, direction) or point.Y > Tune.MaximumBallHeight then
		return nil
	end
	if not Goalkeeper.inArea(actor.pos, direction) then
		return nil
	end
	local face = Goalkeeper.facing(actor, direction)
	local right = Vector3.new(-face.Z, 0, face.X)
	local gap = point - actor.pos
	local across = gap:Dot(right)
	local ahead = gap:Dot(face)
	local stretch = math.clamp((point.Y - Tune.JumpReach) / Tune.HighStretch, 0, 1)
	local reach = if smother
		then Tune.SmotherReach
		else Tune.DiveReach
			* (1 + ((actor.stats and actor.stats.diving or 0.8) - 0.8) * 0.21)
			* (modifier or 1)
			* (1 - stretch * 0.58)
	if smother and (point.Y > 1.16 or ahead < 0.12) then
		return nil
	end
	if
		ahead < -0.57
		or ahead > (if smother then reach else 2.65)
		or across * across + (ahead * 0.52) ^ 2 > reach * reach
	then
		return nil
	end
	local side = if across < 0 then -1 else 1
	local flank = if side < 0 then "Left" else "Right"
	local dive = math.abs(across) > Tune.CentralReach
	local high = point.Y >= Tune.HighBall
	local style = if smother
		then "smother"
		elseif dive then (if high then "diveHigh" else "dive") .. flank
		elseif point.Y > 3.43 then "saveJump"
		elseif high then "saveHigh"
		elseif point.Y < 1.12 then "saveLow"
		else "save"
	local shift = right * (across * (if dive then 0.70 elseif smother then 0.51 else 0.43))
		+ face * math.clamp(ahead * (if smother then 0.66 else 0.39), -0.18, 1.68)
	return {
		point = point,
		face = face,
		side = side,
		style = style,
		shift = shift,
		smother = smother,
		dive = dive,
		duration = if smother
			then 0.89
			elseif dive then (if high then 0.94 else 0.86)
			elseif style == "saveJump" then 0.76
			elseif style == "saveLow" then 0.58
			else 0.51,
	}
end

function Goalkeeper.begin(actor, plan, time: number, lead: number, ball)
	plan.start, plan.contact, plan.origin = time, time + lead, actor.pos
	plan.entry = Math.limit(actor.vel or Vector3.zero, 10)
	plan.reset, plan.touch = ball.resetCount, ball.contactSequence
	plan.owner = ball.owner
	plan.from = ball.lastTouch
	actor.keeperPlay = plan
	actor.saveAt = time + math.max(plan.duration, if plan.dive or plan.smother then Tune.Recovery else lead + 0.41)
	Footballers.action(actor, plan.style, time, plan.duration, lead, plan.face)
	actor.actionFoot, actor.actionBall = plan.side, plan.point
end

function Goalkeeper.move(actor, plan, time: number, dt: number): boolean
	local elapsed = time - plan.start
	if elapsed >= plan.duration or actor.actionStart ~= plan.start then
		actor.keeperPlay = nil
		if actor.actionStart == plan.start then
			actor.vel = Vector3.zero
		end
		return false
	end
	local lead = plan.contact - plan.start
	-- Hermite takeoff retains the last shuffle and reaches the exact planned
	-- intercept. Carry a little speed through contact, then settle on the grass.
	local u = math.clamp(elapsed / math.max(0.01, lead), 0, 1)
	local airborne = plan.dive or plan.smother
	local outgoing = if airborne then Math.limit(plan.shift * (0.39 / math.max(lead, 0.01)), 5) else Vector3.zero
	local drive = plan.shift * smooth(u)
		+ plan.entry * (lead * u * (1 - u) ^ 2)
		- outgoing * (lead * u * u * (1 - u))
	local coast = math.clamp((elapsed - lead) / 0.21, 0, 1)
	local target = plan.origin + drive + outgoing * (0.21 * coast * (1 - 0.5 * coast))
	target = Math.point(
		math.clamp(target.X, -Field.HalfLength + 0.08, Field.HalfLength - 0.08),
		math.clamp(target.Z, -Field.PenaltyHalfWidth - 1, Field.PenaltyHalfWidth + 1)
	)
	actor.vel, actor.pos, actor.face = (target - actor.pos) / dt, target, plan.face
	actor.intent, actor.lookAt = Vector3.zero, nil
	return true
end

function Goalkeeper.contact(plan, actor, ball, time: number, direction: number): boolean
	if
		plan.attempted
		or time + Constants.Match.Step < plan.contact
		or plan.reset ~= ball.resetCount
		or (plan.touch ~= ball.contactSequence and not (plan.from == ball.lastTouch and (ball.contactKind == "bounce" or (plan.smother and plan.owner and ball.contactKind == "dribble"))))
		or ball.owner ~= plan.owner
	then
		return false
	end
	if time > plan.contact + Tune.ContactWindow then
		plan.attempted = true
		return false
	end
	local point = ball.pos
	local localGap = point - actor.pos
	local ahead = localGap:Dot(plan.face)
	local side = localGap:Dot(Vector3.new(-plan.face.Z, 0, plan.face.X))
	return Goalkeeper.inArea(point, direction)
		and point.Y <= Tune.MaximumBallHeight + 0.08
		and (point - plan.point).Magnitude <= Tune.ContactError
		and ahead > -0.86
		and ahead < 1.8
		and math.abs(side) <= (if plan.dive then 2.14 else 1.65)
end

function Goalkeeper.carryPoint(actor, time: number): Vector3
	local standing = actor.pos + actor.face * 0.68 + Vector3.yAxis * 2.56
	local plan = actor.keeperPlay
	if not plan or not plan.caught then
		return standing
	end
	local grounded = plan.dive or plan.smother
	local height = if grounded then 0.71 elseif plan.style == "saveLow" then 1.08 else 2.45
	local cradle = actor.pos + plan.face * (if grounded then 1.02 else 0.69) + Vector3.yAxis * height
	local grip = plan.gripAt or plan.contact
	local gather = if plan.style == "saveJump" then 0.23 else Tune.HandReset
	local recoverAt = plan.contact + (if grounded then 0.35 else 0.16)
	local rise = smooth((time - recoverAt) / math.max(0.16, plan.start + plan.duration - recoverAt))
	return plan.caught:Lerp(cradle:Lerp(standing, rise), smooth((time - grip) / gather))
end

return table.freeze(Goalkeeper)
