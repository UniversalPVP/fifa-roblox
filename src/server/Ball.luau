local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)

local Net = require(Shared.GoalNet)
local Field, Tune = Constants.Field, Constants.Ball
local FreeKick = Constants.SetPiece.FreeKick
local Radius = Tune.Radius
local Ball = {}
Ball.__index = Ball

-- Kick impulses in kg·stud/s, calibrated for a 0.43 kg ball.
local kicks = {
	pass = { forward = 10.2, charged = 21.5, lift = 0.12, loft = 0.86 },
	through = { forward = 14.8, charged = 31.0, lift = 0.37, loft = 1.47 },
	cross = { forward = 13.3, charged = 29.5, lift = 6.0, loft = 11.6, curve = 9 },
	shoot = { forward = 23.2, charged = 47.0, lift = 2.15, loft = 5.4 },
	finesse = { forward = 20.0, charged = 38.0, lift = 2.6, loft = 5.9, curve = 13 },
	lob = { forward = 13.9, charged = 25.2, lift = 7.3, loft = 13.0 },
	clear = { forward = 24.0, charged = 44.0, lift = 7.0, loft = 13.5 },
	throw = { forward = 10.8, charged = 23.0, lift = 5.2, loft = 9.0 },
	header = { forward = 11.6, charged = 27.1, lift = 0.8, loft = 2.6 },
}

local shotContact = { shoot = true, finesse = true, lob = true }

local function sweepCircle(ax: number, ay: number, bx: number, by: number, radius: number): (number?, number?)
	local dx, dy = bx - ax, by - ay
	local distanceToRadius = ax * ax + ay * ay - radius * radius
	local dot = ax * dx + ay * dy
	local lengthSquared = dx * dx + dy * dy
	if lengthSquared < 0.000001 then
		if distanceToRadius <= 0 then
			return 0, 1
		end
		return nil, nil
	end
	local discriminant = dot * dot - lengthSquared * distanceToRadius
	if discriminant < 0 then
		return nil, nil
	end
	local root = math.sqrt(discriminant)
	local enter, leave = (-dot - root) / lengthSquared, (-dot + root) / lengthSquared
	if leave < 0 or enter > 1 then
		return nil, nil
	end
	return math.max(0, enter), math.min(1, leave)
end

local function cylinderHit(start: Vector3, finish: Vector3, radius: number, bottom: number, top: number): number?
	local hit, leave = sweepCircle(start.X, start.Z, finish.X, finish.Z, radius)
	if hit == nil then
		return nil
	end
	local dy = finish.Y - start.Y
	if math.abs(dy) < 0.000001 then
		return if start.Y >= bottom and start.Y <= top then hit else nil
	end
	local one, two = (bottom - start.Y) / dy, (top - start.Y) / dy
	hit = math.max(hit, math.min(one, two))
	return if hit <= math.min(leave :: number, math.max(one, two)) then hit else nil
end

local function firstFrameHit(previous: Vector3, point: Vector3, velocity: Vector3)
	local nearest, contact, normal = math.huge, nil, nil
	local thickness = Radius + Tune.PostRadius
	for _, side in { -1, 1 } do
		local x = side * Field.HalfLength
		if math.min(previous.X, point.X) > x + thickness or math.max(previous.X, point.X) < x - thickness then
			continue
		end
		for _, wing in { -1, 1 } do
			local z = wing * Field.GoalHalfWidth
			local origin = Vector3.new(x, 0, z)
			local t = cylinderHit(previous - origin, point - origin, thickness, 0, Field.GoalHeight)
			if t and t < nearest then
				local at = previous:Lerp(point, t)
				local toward = Math.unit(Vector3.new(at.X - x, 0, at.Z - z), Vector3.xAxis * -side)
				if velocity:Dot(toward) < 0 then
					nearest, contact, normal = t, Vector3.new(x, at.Y, z), toward
				end
			end
		end
		local height = Field.GoalHeight
		local t = sweepCircle(previous.X - x, previous.Y - height, point.X - x, point.Y - height, thickness)
		if t and t < nearest then
			local at = previous:Lerp(point, t)
			local toward = Math.unit(Vector3.new(at.X - x, at.Y - height, 0), Vector3.xAxis * -side)
			if math.abs(at.Z) <= Field.GoalHalfWidth and velocity:Dot(toward) < 0 then
				nearest, contact, normal = t, Vector3.new(x, height, at.Z), toward
			end
		end
	end
	return nearest, contact, normal
end

function Ball.new()
	return setmetatable({
		pos = Vector3.new(0, Radius, 0),
		vel = Vector3.zero,
		spin = 0,
		aerialRoll = Vector3.zero,
		rotation = CFrame.identity,
		owner = nil,
		lastTouch = nil,
		blockedActor = nil,
		freeUntil = 0,
		catchUntil = 0,
		touchAt = 0,
		touchTime = -math.huge,
		resetCount = 0,
		controlTurn = 0,
		contactSequence = 0,
	}, Ball)
end

function Ball:reset(point: Vector3)
	self.resetCount += 1
	self.controlTurn += 1
	self.pocket = nil
	self.touchLeg = nil
	self.pos = Vector3.new(point.X, Radius, point.Z)
	self.vel = Vector3.zero
	self.spin = 0
	self.aerialRoll = Vector3.zero
	self.rotation = CFrame.identity
	self.owner, self.lastTouch, self.blockedActor = nil, nil, nil
	self.preparingHeader = nil
	self.passFrom, self.noHandsSide = nil, nil
	self.freeUntil, self.catchUntil, self.touchAt = 0, 0, 0
	self.touchTime = -math.huge
end

local function possession(ball, actor)
	if not ball.lastTouch or ball.lastTouch.side ~= actor.side then
		ball.controlTurn += 1
	end
	ball.lastTouch = actor
end

function Ball:take(actor, time: number, caught: boolean?)
	self.owner = actor
	self.passFrom = nil
	self.touchLeg = nil
	possession(self, actor)
	self.catchUntil = if caught then time + Constants.Keeper.ControlTime else 0
	self.touchAt = time
	self.spin *= 0.4
end

function Ball:release(actor, velocity: Vector3, time: number, spin: number?)
	self.owner = nil
	self.passFrom, self.noHandsSide = nil, nil
	possession(self, actor)
	self.blockedActor = actor
	self.freeUntil = time + 0.29
	self.catchUntil = 0
	self.vel = velocity
	self.spin = spin or 0
	self.aerialRoll = Vector3.new(velocity.Z, 0, -velocity.X) * (Tune.AirRollScale / Radius)
end

function Ball:kick(
	actor,
	kind: string,
	power: number,
	direction: Vector3,
	time: number,
	contactKind: string?,
	curveSide: number?,
	launchProfile,
	shotPoint: Vector3?
): boolean
	local profile = launchProfile or kicks[kind]
	if not profile then
		return false
	end
	local planar = Math.unit(Math.planar(direction), actor.face)
	local charge = math.clamp(power, 0, 1)
	local technique = 0.84 + actor.stats.power * 0.25
	local forwardImpulse = (profile.forward + (profile.charged - profile.forward) * charge) * technique
	local liftImpulse = profile.lift + (profile.loft - profile.lift) * charge
	local retained = math.clamp(self.vel:Dot(planar), 0, 32) * 0.09
	local bend = (profile.curve or 0) * (0.63 + 0.62 * charge)
	local footSign = if actor.foot == "G" or actor.foot == "Left" then -1 else 1
	local speed = forwardImpulse / Tune.Mass + retained
	local lift = liftImpulse / Tune.Mass
	if shotPoint and kind == "shoot" then
		-- Change only the elevation of the impulse. Speed budget, drag, contact,
		-- accuracy, rebounds and the subsequent flight all remain server-side.
		local range = Math.planar(shotPoint - self.pos).Magnitude
		local speed2 = speed * speed + lift * lift
		local dy = math.clamp(shotPoint.Y, Radius, Field.GoalHeight - Radius) - self.pos.Y
		local ceiling = math.sqrt(speed2) * Constants.Desktop.ShotPitchLimit
		for _ = 1, 5 do
			local travel = -math.log(math.max(0.01, 1 - range * Tune.Drag / speed)) / Tune.Drag
			if travel < 0.015 then
				break
			end
			lift = math.clamp(dy / travel + 0.5 * Tune.Gravity * travel, 0, ceiling)
			speed = math.sqrt(speed2 - lift * lift)
		end
	end
	self:release(actor, planar * speed + Vector3.yAxis * lift, time, bend * (curveSide or footSign))
	self.touchTime = time
	self:recordContact(contactKind or (if shotContact[kind] then "shoot" else "pass"), actor)
	return true
end

-- A short keeper distribution should skip just before the receiver. Solve
-- for the first bounce from the actual hand at release, using trajectory's
-- horizontal drag. Keep all later contacts in the regular ball simulation.
function Ball:keeperThrow(actor, target, fallback)
	local offset = Math.planar(target - self.pos)
	local heading = Math.unit(offset, fallback)
	local length = offset.Magnitude
	if length < 3 or length > Constants.Keeper.OutletRange + 6 or heading:Dot(fallback) < 0.80 then
		return nil, fallback
	end
	local bounce = length - math.min(Constants.Keeper.ThrowShort, length * 0.29)
	local flight = math.clamp(0.23 + bounce * 0.017, 0.28, 0.88)
	local speed = math.clamp(bounce * Tune.Drag / (1 - math.exp(-Tune.Drag * flight)), 8, 43)
	local lift = (Radius - self.pos.Y) / flight + 0.5 * Tune.Gravity * flight
	local retained = math.clamp(self.vel:Dot(heading), 0, 32) * 0.09
	local impulse = (speed - retained) * Tune.Mass / (0.84 + actor.stats.power * 0.25)
	return { forward = impulse, charged = impulse, lift = lift * Tune.Mass, loft = lift * Tune.Mass }, heading
end

-- A driven pass has a lower launch angle than a free kick. Its first landing
-- stays below the bounce threshold, so the rolling distance is predictable.
local driven = { forward = 6.9, charged = 37, lift = 0.16, loft = 0.53 }
function Ball:groundPassCharge(actor, kind: string, target: Vector3, arrivalSpeed: number, profileOverride): number
	local profile = profileOverride or kicks[kind]
	local offset = Math.planar(target - self.pos)
	local technique = 0.84 + actor.stats.power * 0.25
	local retained = math.clamp(self.vel:Dot(Math.unit(offset)), 0, 32) * 0.09
	-- Rolling resistance removes friction × distance from the initial speed.
	local impulse = (arrivalSpeed + Tune.Friction * offset.Magnitude - retained) * Tune.Mass / technique
	return math.clamp((impulse - profile.forward) / (profile.charged - profile.forward), 0.06, 1)
end

function Ball:drivenPass(actor, kind, target, strength)
	local spec = Constants.Passing
	local extra = if kind == "through" then spec.ThroughArrival else 0
	local distance = Math.planar(target - self.pos).Magnitude
	local touch = spec.ArrivalSpeed + extra + strength * spec.ChargedArrival + math.min(distance * 0.085, 3.8)
	local ceiling = (
		spec.MaxSpeed
		+ (if kind == "through" then spec.ThroughBoost else 0)
		+ strength * spec.ExtraSpeed
	) * (0.91 + 0.12 * actor.stats.power)
	-- The first few centimetres of flight lose less speed than rolling.
	local arrival = math.min(touch, ceiling - Tune.Friction * distance)
	local charge = self:groundPassCharge(actor, kind, target, arrival, driven)
	local airborne = 2 * (driven.lift + (driven.loft - driven.lift) * charge) / (Tune.Mass * Tune.Gravity)
	local launch = arrival + Tune.Friction * distance
	local gain = launch * airborne * (Tune.Friction - Tune.Drag)
	return self:groundPassCharge(actor, kind, target, arrival - gain, driven), driven
end

-- A full crossing impulse would fly past a nearby player even at minimum charge.
function Ball:shortChip(actor, point, strength)
	local delta = Math.planar(point - self.pos)
	local duration = math.clamp(math.sqrt(delta.Magnitude) * (0.14 - 0.027 * strength), 0.27, 0.58)
	local retained = math.clamp(self.vel:Dot(Math.unit(delta)), 0, 32) * 0.09
	local speed = delta.Magnitude * Tune.Drag / (1 - math.exp(-Tune.Drag * duration))
	local impulse = math.max(0, speed - retained) * Tune.Mass / (0.84 + actor.stats.power * 0.25)
	local lift = math.max(0, 0.5 * Tune.Gravity * duration + (Radius - self.pos.Y) / duration) * Tune.Mass
	return { forward = impulse, charged = impulse, lift = lift, loft = lift }, duration
end

function Ball:render(part: BasePart, displayPosition: Vector3?, stream: boolean?)
	-- The centre of the ball follows the flexing pocket briefly after the law
	-- of the game has already registered the goal. The scoring plane never moves.
	local point = displayPosition or self.pos
	local pocket = self.pocket
	if pocket and not displayPosition and pocket.age < 0.24 then
		-- While the first wave is taut, keep the normal component near the strings.
		-- Tangential motion is free, even on a grazing shot.
		local stretch = math.max(0, Net.pulse(pocket.age - 0.012))
		local clearance = math.max(0, (point - pocket.at):Dot(pocket.normal) - Radius)
		local hold = math.min(clearance, 0.82) * stretch * stretch
		point += pocket.delta * (stretch * pocket.weight) - pocket.normal * hold
		point = Vector3.new(point.X, math.max(Radius, point.Y), point.Z)
	end
	local displayFrame = CFrame.new(point) * self.rotation
	if not stream then
		part.CFrame = displayFrame
	end
	if self.wood and self.lastWood ~= self.wood then
		self.lastWood = self.wood
		part:SetAttribute("FrameHit", self.wood.point)
		part:SetAttribute("FrameSpeed", self.wood.speed)
		part:SetAttribute("FrameSequence", self.wood.id)
	end
	if pocket and self.lastPocket ~= pocket then
		self.lastPocket = pocket
		part:SetAttribute("NetAge", pocket.age)
		part:SetAttribute("NetHit", pocket.at)
		part:SetAttribute("NetIncoming", pocket.velocity)
		part:SetAttribute("NetNormal", pocket.normal)
		part:SetAttribute("NetSequence", pocket.id)
	end
	if self.renderedReset ~= self.resetCount then
		self.renderedReset = self.resetCount
		part:SetAttribute("BallReset", self.resetCount)
	end
	if self.renderedContact ~= self.contactSequence then
		part:SetAttribute("ContactKind", self.contactKind)
		part:SetAttribute("ContactPosition", self.contactPosition)
		part:SetAttribute("ContactActor", self.contactActor)
		part:SetAttribute("ContactSpeed", self.contactSpeed)
		part:SetAttribute("ContactSequence", self.contactSequence)
		self.renderedContact = self.contactSequence
	end
	return displayFrame
end

function Ball:recordContact(kind: string, actor, position: Vector3?)
	-- The turf and the frame are not new players. A deliberate return still
	-- has to be played with the feet after a bounce.
	if actor then
		self.noHandsSide = if kind == "pass" and actor.action ~= "header" then actor.side else nil
	end
	self.contactKind = kind
	self.contactPosition = position or self.pos
	self.contactActor = actor and actor.id
	self.contactSpeed = self.vel.Magnitude
	self.contactSequence += 1
end

function Ball:footContact(actor, kind: string, time: number, point: Vector3, chosenFoot: number?)
	local preferred = if actor.foot == "G" or actor.foot == "Left" then -1 else 1
	local right = Vector3.new(-actor.face.Z, 0, actor.face.X)
	local offset = (point - actor.pos):Dot(right)
	local last = actor.ballContact
	local foot = if chosenFoot == -1 or chosenFoot == 1
		then chosenFoot
		elseif math.abs(offset) > 0.23 then math.sign(offset)
		elseif kind == "dribble" and last and last.kind == "dribble" then -last.foot
		else preferred
	local contact = { kind = kind, time = time, position = point, foot = foot, reset = self.resetCount }
	actor.ballContact = contact
	if kind == "receive" then
		actor.receiveContact = contact
	end
	self.touchTime = time
	self:recordContact(kind, actor, point)
end

function Ball:moveOwned(time: number, dt: number)
	local owner = self.owner
	if owner.sentOff then
		self.owner = nil
		return
	end
	if self.catchUntil > time then
		local desired = owner.keeperHoldPoint or owner.pos + owner.face * 0.68 + Vector3.yAxis * 2.56
		self.vel = (desired - self.pos) * ((1 - math.exp(-23 * dt)) / dt)
		return
	end
	local offset = Math.planar(self.pos - owner.pos)
	local gap = offset.Magnitude
	if gap > Tune.LooseDistance or self.pos.Y > Tune.ControlHeight + 0.35 then
		self.owner = nil
		return
	end
	local speed = owner.vel.Magnitude
	local rolling = Math.planar(self.vel)
	if gap > Tune.CarryReach + 0.4 and time >= self.touchAt and offset:Dot(rolling - owner.vel) >= 0 then
		self.owner = nil
		return
	end
	if gap > Tune.TouchReach + speed * 0.040 or self.pos.Y > Tune.ControlHeight then
		return
	end
	-- A sole roll pulls the ball in the direction of travel while keeping
	-- it on the defender's side of the player's feet. Use short impulses,
	-- never attach it to the player. A touch out of reach is still lost.
	if owner.protect and owner.retreatAt == time and not owner.pendingFeint
		and not owner.brakeTarget and speed <= Constants.Player.RetreatSpeed + 0.1 then
		if time < self.touchAt and time - self.touchTime < 0.098 then return end
		if time < self.touchAt and gap < Tune.SoleReach + 0.22 then return end
		if gap > Tune.CarryReach or self.pos.Y > Radius + 0.09 then return end
		local front = owner.face
		local right = Vector3.new(-front.Z, 0, front.X)
		local side = offset:Dot(right)
		local foot = if math.abs(side) > 0.13 then math.sign(side) else self.touchLeg or 1
		local cadence = Tune.SoleInterval + 0.032 * (1 - owner.stats.dribble)
		local target = owner.pos + owner.vel * cadence + front * Tune.SoleReach - right * (foot * 0.205)
		local travel = (1 - math.exp(-Tune.Friction * cadence)) / Tune.Friction
		local change = Math.planar(target - self.pos) / travel - rolling
		self.touchAt = time + cadence
		if change.Magnitude > 0.18 then
			self.vel += Math.limit(change, 8.5)
			self.touchLeg = -foot
			self:footContact(owner, "dribble", time, self.pos, foot)
		end
		return
	end
	local direction = if speed >= 2.0 then Math.unit(owner.vel, owner.face) else owner.face
	local rollingSpeed = rolling.Magnitude
	local braking = owner.brakeTarget ~= nil
	-- When a cut starts just after the previous touch, the runner can already
	-- be facing the new line while the rolling ball still leaves the boot.
	local lateralRoll = math.abs(direction.X * rolling.Z - direction.Z * rolling.X)
	local cutting = speed > 3
		and lateralRoll > 3.5
		and (offset + (rolling - owner.vel) * Tune.CutLookahead).Magnitude > Tune.CarryReach - Tune.CutMargin
	-- A second cut can leave the first dribble travelling behind the
	-- player's new line even when it is still within tackling distance.
	local underfoot = speed > 2.5 and offset:Dot(direction) < 0.30 and rolling:Dot(direction) < speed
	local correcting = braking
		or underfoot
		or cutting
		or rollingSpeed > 4
			and ((speed > 3 and direction:Dot(rolling.Unit) < 0.52) or (rollingSpeed > speed + 6 and offset:Dot(
				rolling
			) > 0))
	local minTime = if braking and rollingSpeed > speed - 3
		then Tune.BrakeTouchInterval
		elseif braking then Tune.BrakeLookahead
		else Tune.QuickTouchInterval
	if time < self.touchAt and (not correcting or time - self.touchTime < minTime) then
		return
	end
	local stride = math.clamp(speed / Tune.StrideSpeed, 0, 1)
	local sprint = math.clamp((speed - Tune.StrideSpeed + 2) / (Tune.ReachSpeed - Tune.StrideSpeed + 2), 0, 1)
	-- Do not apply a fresh impulse to a ball already beyond boot range.
	if gap > Tune.CarryReach + 0.20 * stride then
		if rollingSpeed > speed and offset:Dot(rolling - owner.vel) > 0 then
			self.owner = nil
		end
		return
	end
	local cadence = 0.218 + stride * 0.048 + sprint * 0.063 - owner.stats.dribble * 0.051
	local reach = if owner.protect
		then 0.60 + stride * 0.28
		else Tune.CarryLead + stride * Tune.RunLead + sprint * Tune.SprintLead
	if correcting then
		cadence *= 0.80
		reach *= 0.85
	end
	local right = Vector3.new(-direction.Z, 0, direction.X)
	local offsetSide = offset:Dot(right)
	local preferred = if owner.foot == "G" or owner.foot == "Left" then -1 else 1
	local foot = if math.abs(offsetSide) > 0.18 then math.sign(offsetSide) else self.touchLeg or preferred
	local side = if owner.protect or underfoot then foot else -foot
	local cross = if underfoot
		then foot * 0.35
		elseif correcting then 0
		else side * Tune.TouchOffset * math.min(speed / 7, 1)
	local target = owner.pos + owner.vel * (cadence * 0.98) + direction * reach + right * cross
	if braking then
		-- A sole touch leads the projected stopping point instead of the old sprint.
		-- No correction is applied between contacts or outside normal boot range.
		cadence = Tune.BrakeLookahead
		local desired = owner.brakeTarget
		local accel = owner.deceleration
		local stopTime = math.min(cadence, (desired - owner.vel).Magnitude / math.max(1, accel.Magnitude))
		local predicted = owner.vel + accel * stopTime
		local advance = owner.vel * stopTime + accel * (0.5 * stopTime ^ 2) + predicted * (cadence - stopTime)
		local guide = if desired.Magnitude < 0.3 then direction else Math.unit(desired, direction)
		local reversing = direction:Dot(guide) < -0.7
		local lateral = if reversing
			then (if math.abs(offsetSide) > 0.1 then math.sign(offsetSide) else -(owner.turnSide or 1)) * 0.64
			else foot * 0.24
		target = owner.pos + advance + guide * 0.72 + right * lateral
	elseif owner.launch then
		-- Steer the next impulse toward a new line on the first step out of a turn.
		local intent = owner.intent
		local turn = if intent and intent.Magnitude > 0.2
			then math.clamp(1 - intent.Unit:Dot(direction), 0, 1)
			else 0
		local anticipation = math.min(cadence, 0.16 + 0.07 * turn)
		target += Math.limit(owner.launch * (0.5 * anticipation ^ 2), 0.60 + turn * 0.28)
	end
	local delta = Math.planar(target - self.pos)
	local travel = (1 - math.exp(-Tune.Friction * cadence)) / Tune.Friction
	local targetVelocity = delta / travel
	local change = targetVelocity - rolling
	self.touchAt = time + cadence
	if change.Magnitude > 0.74 then
		local limit = 15 + speed * 0.43 + owner.stats.dribble * 3
		-- A close touch can brake the roll before a turn. A longer touch carries more momentum.
		local receding = gap > Tune.CarryLead + 0.9 and rolling:Dot(offset) > rollingSpeed * gap * 0.57
		if receding then
			limit *= 0.85
		end
		self.vel += Math.limit(change, limit * (if correcting then 1.18 else 1))
		self.touchLeg = side
		self:footContact(owner, "dribble", time, self.pos, foot)
	end
end

local function landingDelay(position: Vector3, velocity: Vector3): number
	local rise = math.max(0, position.Y - Radius)
	return (velocity.Y + math.sqrt(velocity.Y ^ 2 + 2 * Tune.Gravity * rise)) / Tune.Gravity
end

local function trajectory(
	position: Vector3,
	velocity: Vector3,
	spin: number,
	dt: number,
	grounded: boolean,
	held: boolean
)
	if held then
		return position + velocity * dt, velocity
	end
	local horizontal = Math.planar(velocity)
	local resistance = if grounded then Tune.Friction else Tune.Drag
	local retention = math.exp(-resistance * dt)
	local travel = (1 - retention) / resistance
	local offset, newHorizontal = horizontal * travel, horizontal * retention
	if not grounded and math.abs(spin) > 0.02 and horizontal.Magnitude > 0.1 then
		local speed = horizontal.Magnitude
		local lateral = Vector3.new(-horizontal.Z, 0, horizontal.X)
		local integratedSpin = spin * (1 - math.exp(-Tune.AirSpinDamping * dt)) / Tune.AirSpinDamping
		local turn = integratedSpin / math.max(speed, 44)
		local halfTurn = turn * 0.5
		-- The curve turns momentum without creating extra speed. Use the arc midpoint for displacement.
		offset = (horizontal * math.cos(halfTurn) + lateral * math.sin(halfTurn)) * travel
		newHorizontal = (horizontal * math.cos(turn) + lateral * math.sin(turn)) * retention
	end
	if grounded then
		return Vector3.new(position.X + offset.X, Radius, position.Z + offset.Z),
			if newHorizontal.Magnitude < Tune.StopSpeed then Vector3.zero else newHorizontal
	end
	local height = position.Y + dt * (velocity.Y - 0.5 * Tune.Gravity * dt)
	return Vector3.new(position.X + offset.X, height, position.Z + offset.Z),
		newHorizontal + Vector3.yAxis * (velocity.Y - Tune.Gravity * dt)
end

function Ball:advance(position: Vector3, velocity: Vector3, dt: number, grounded: boolean, held: boolean)
	local previous = self.pos
	self.pos, self.vel = position, velocity
	local spinDamping = if grounded then Tune.GroundSpinDamping else Tune.AirSpinDamping
	local spin = self.spin
	self.spin *= math.exp(-spinDamping * dt)
	local angular
	if grounded then
		local distance = Math.planar(position - previous)
		-- Avoid backwards aliasing of fast rolling panels between network samples.
		local rotation = Vector3.new(distance.Z, 0, -distance.X) / Radius
		angular = Math.limit(rotation, 44 * dt) + Vector3.yAxis * (spin * dt)
		self.aerialRoll = Vector3.new(velocity.Z, 0, -velocity.X) * (Tune.AirRollScale / Radius)
	elseif held then
		self.aerialRoll = Vector3.zero
		return
	else
		angular = (Math.limit(self.aerialRoll, 49) - Vector3.yAxis * (spin * 1.6)) * dt
		self.aerialRoll *= math.exp(-Tune.AirSpinDamping * 0.55 * dt)
	end
	local angle = angular.Magnitude
	if angle > 0.0002 then
		self.rotation = CFrame.fromAxisAngle(angular / angle, angle) * self.rotation
	end
end

function Ball:land()
	self.pos = Vector3.new(self.pos.X, Radius, self.pos.Z)
	local speed = -self.vel.Y
	if speed < Tune.MinimumBounceSpeed then
		self.vel = Math.planar(self.vel)
		return
	end
	if speed > Tune.AudibleBounceSpeed then
		self:recordContact("bounce", nil)
	end
	local horizontal = Math.planar(self.vel)
	local grip = math.clamp(speed / 19, 0, 1)
	local roll = self.aerialRoll:Cross(Vector3.yAxis) * Radius
	local slip = Math.limit(roll - horizontal, horizontal.Magnitude * 0.52)
	local skid = horizontal:Cross(Vector3.yAxis) * math.clamp(self.spin * 0.0024, -0.047, 0.047)
	local retained = horizontal * (Tune.PitchImpactGrip + 0.049 * (1 - grip))
		+ slip * (Tune.SpinGrip * grip)
		+ skid * grip
	local bounce = Tune.Bounce * (1.08 - 0.18 * grip)
	self.vel = retained + Vector3.yAxis * (speed * bounce)
	self.aerialRoll = self.aerialRoll:Lerp(Vector3.new(retained.Z, 0, -retained.X) / Radius, 0.32 * grip + 0.18)
	self.spin *= 0.55
end

function Ball:playerHit(actors, finish: Vector3, velocity: Vector3, at: number, duration: number, frameEnd: number)
	local previous = self.pos
	local owner = self.owner
	if
		self.catchUntil > at
		or math.min(finish.Y, previous.Y) > Tune.BodyHeight + Radius + FreeKick.WallJumpHeight
	then
		return nil
	end
	local closestTime, closestDistance = math.huge, math.huge
	local receiver, axis, canTrap, actorVelocity
	local minX, maxX = math.min(previous.X, finish.X), math.max(previous.X, finish.X)
	local minZ, maxZ = math.min(previous.Z, finish.Z), math.max(previous.Z, finish.Z)
	for _, actor in actors do
		if
			actor.sentOff
			or actor == self.preparingHeader
			or (owner and (actor.side == owner.side or actor.pendingTackle))
			or (actor == self.blockedActor and at < self.freeUntil)
		then
			continue
		end
		local feet = actor.pos
		local actorMotion = actor.vel or Vector3.zero
		local margin = Tune.ControlRadius + actorMotion.Magnitude * math.max(0, frameEnd - at)
		if
			feet.X < minX - margin
			or feet.X > maxX + margin
			or feet.Z < minZ - margin
			or feet.Z > maxZ + margin
		then
			continue
		end
		local lift = if actor.wallJumpAt then Math.freeKickWallLift(actor.wallJumpAt, at) else 0
		local nextLift = if actor.wallJumpAt then Math.freeKickWallLift(actor.wallJumpAt, at + duration) else 0
		local rise = (nextLift - lift) / math.max(0.00001, duration)
		local startingFeet = feet - actorMotion * math.max(0, frameEnd - at) + Vector3.yAxis * lift
		local start = previous - startingFeet
		local ending = finish - startingFeet - actorMotion * duration - Vector3.yAxis * (nextLift - lift)
		local relativeVelocity = velocity - actorMotion - Vector3.yAxis * rise
		local bodyTime = cylinderHit(start, ending, 0.57 + Radius, 0, 1.45)
		local torsoTime = cylinderHit(start, ending, 0.73 + Radius, 1.45, Tune.BodyHeight + Radius)
		if torsoTime and (bodyTime == nil or torsoTime < bodyTime) then
			bodyTime = torsoTime
		end

		local dribble = actor.stats.control or actor.stats.dribble
		local controlTime
		local vertical = relativeVelocity.Y
		if
			lift == 0
			and nextLift == 0
			and not actor.keeperPlay
			and Math.planar(relativeVelocity).Magnitude < 34 + dribble * 19
			and vertical < 13
			and vertical > -18 - 7 * dribble
		then
			local approachFacing = Math.unit(Math.planar(start)):Dot(actor.face)
			local reach = Tune.ControlRadius * (if approachFacing < -0.5 then 0.79 else 1)
			local thigh = vertical < -3 and approachFacing > 0.12
			local height = Tune.ControlHeight
				+ (if thigh then Tune.ThighReceptionMargin + ((actor.stats.jump or 0.7) - 0.7) * 0.4 else 0)
			controlTime = cylinderHit(start, ending, reach, 0, height)
		end
		local trapping = controlTime ~= nil and (bodyTime == nil or controlTime <= bodyTime)
		local hit = if trapping then controlTime else bodyTime
		if hit == nil then
			continue
		end
		local relative = start:Lerp(ending, hit)
		local gap = Math.planar(relative).Magnitude
		local normal = Math.unit(Math.planar(relative), -Math.unit(Math.planar(relativeVelocity), actor.face))
		if not trapping and relativeVelocity:Dot(normal) >= 0 then
			continue
		end
		if owner then
			local position = previous:Lerp(finish, hit)
			local ownerFeet = owner.pos - owner.vel * math.max(0, frameEnd - at - duration * hit)
			local support = Math.planar(position - ownerFeet).Magnitude
			local shielding = if owner.protect then 1.76 else 1.20
			if support <= shielding or (trapping and gap + 0.38 >= support) then
				continue
			end
		end
		if hit < closestTime or (hit == closestTime and gap < closestDistance) then
			closestTime, closestDistance = hit, gap
			receiver, axis, canTrap, actorVelocity = actor, normal, trapping, actorMotion
		end
	end
	return receiver, closestTime, axis, canTrap, actorVelocity
end

function Ball:resolvePlayer(receiver, axis: Vector3, trapping: boolean, actorVelocity: Vector3, time: number)
	local relativeVelocity = self.vel - actorVelocity
	if trapping then
		local technique = receiver.stats.control or receiver.stats.dribble
		local cushioned = self.passFrom and self.passFrom.side == receiver.side and self.passFrom ~= receiver
		local retained = if cushioned then 0.13 + (1 - technique) * 0.20 else 0.22 + (1 - technique) * 0.21
		local carried = actorVelocity + Math.planar(relativeVelocity) * retained
		-- Cushion across the incoming line toward the next stride. A runner
		-- can open the instep on a pass from behind, never before contact.
		local intent = receiver.intent
		if intent and intent.Magnitude > 0.15 and not receiver.keeper and not receiver.protect then
			local heading = intent.Unit
			local stride = math.clamp(actorVelocity:Dot(heading) / Tune.FirstTouchSpeed, 0, 1)
			local trailing =
				math.clamp(-Math.planar(self.pos - receiver.pos):Dot(heading) / Tune.ControlRadius, 0, 1)
			local guide = Tune.FirstTouchPush * technique * stride * (0.32 + 0.68 * trailing)
			local right = Vector3.new(-heading.Z, 0, heading.X)
			local side = (self.pos - receiver.pos):Dot(right)
			local foot = if math.abs(side) > 0.1
				then math.sign(side)
				elseif receiver.foot == "G" or receiver.foot == "Left" then -1
				else 1
			carried += (heading + right * foot * (0.48 * trailing)) * guide
		end
		self.vel = carried + Vector3.yAxis * math.min(relativeVelocity.Y * 0.18, 0)
		self:take(receiver, time)
		self.touchAt = time + (if cushioned then Constants.Passing.CushionTime else Tune.ControlSettleTime)
		self:footContact(receiver, "receive", time, self.pos)
		return receiver
	end
	local impact = self.pos
	local approach = relativeVelocity:Dot(axis)
	local tangent = relativeVelocity - axis * approach
	local rebound = tangent * Tune.BodyTangentialGrip - axis * (approach * Tune.BodyRestitution)
	local lift = math.min(math.max(-approach, 0) * 0.037, 2.6)
	local velocity = actorVelocity + rebound + Vector3.yAxis * lift
	self:release(receiver, velocity, time, self.spin * 0.34)
	self.pos += axis * Tune.ImpactSkin
	self.touchTime = time
	self:recordContact("deflection", receiver, impact)
	return nil
end

local function netHit(from: Vector3, to: Vector3, side: number)
	local depth = Field.GoalDepth
	local back, width = Field.HalfLength + depth - Radius, Field.GoalHalfWidth - Radius
	local slope = Net.roof
	local beforeDepth, afterDepth = from.X * side - Field.HalfLength, to.X * side - Field.HalfLength
	local fromRoof = from.Y + beforeDepth * slope
	local toRoof = to.Y + afterDepth * slope
	local roof = Field.GoalHeight - Radius * math.sqrt(1 + slope * slope)
	local nearest, normal = math.huge, nil
	local function test(before, after, surface, axis)
		if after > surface and after > before then
			local fraction = math.max(0, (surface - before) / (after - before))
			local netDepth = beforeDepth + (afterDepth - beforeDepth) * fraction
			if fraction < nearest and netDepth >= Radius - Tune.ImpactSkin then
				nearest, normal = fraction, axis
			end
		end
	end
	local lean = Net.slope
	test(
		from.X * side + from.Y * lean,
		to.X * side + to.Y * lean,
		back - Radius * (math.sqrt(1 + lean * lean) - 1),
		Vector3.new(-side, -lean, 0).Unit
	)
	test(from.Z, to.Z, width, -Vector3.zAxis)
	test(-from.Z, -to.Z, width, Vector3.zAxis)
	test(fromRoof, toRoof, roof, Math.unit(Vector3.new(-side * slope, -1, 0)))
	return nearest, normal
end

function Ball:resolveNet(normal: Vector3)
	if self.netContact ~= self.resetCount then
		self.netContact = self.resetCount
		self:recordContact("net", nil)
		local at = self.pos - normal * Radius
		local incidence = Net.impulse(self.vel, normal)
		self.pocket = {
			at = at,
			velocity = self.vel,
			normal = normal,
			delta = incidence,
			age = 0,
			id = self.contactSequence,
			weight = math.clamp(at.Y / 1.82, 0.10, 0.83)
				* math.clamp((math.abs(at.X) - Field.HalfLength) / 2, 0, 1),
		}
	end
	local toward = self.vel:Dot(normal)
	local tangent = self.vel - normal * toward
	self.vel = tangent * 0.31 + normal * (math.max(0, -toward) * 0.058)
	self.spin *= 0.22
	self.aerialRoll *= 0.30
	self.pos += normal * Tune.ImpactSkin
end

function Ball:advanceFlight(actors, time: number, dt: number, boundary, rightAttack: string?, netSide: number?)
	local collected
	local remaining = dt
	local contacts = 0
	while remaining > 0.000001 and contacts < Tune.MaximumImpacts do
		local at = time - remaining
		local held = self.owner ~= nil and self.catchUntil > time
		local grounded = not held and self.pos.Y <= Radius + 0.00001 and self.vel.Y <= 0.001
		if grounded and self.vel.Y < -Tune.MinimumBounceSpeed then
			self:land()
			grounded = false
		end
		local duration, grounds = remaining, false
		if not held and not grounded then
			local landing = landingDelay(self.pos, self.vel)
			if landing <= remaining then
				duration, grounds = landing, true
			end
		end
		local previous = self.pos
		local finish, incoming = trajectory(previous, self.vel, self.spin, duration, grounded, held)
		local hit, frame, normal = math.huge, nil, nil
		if netSide then
			hit, normal = netHit(previous, finish, netSide)
		elseif not held then
			hit, frame, normal = firstFrameHit(previous, finish, incoming)
		end
		local receiver, trap, actorMotion
		if actors and not held then
			local actor, fraction, axis, control, motion =
				self:playerHit(actors, finish, incoming, at, duration, time)
			if actor and fraction < hit then
				hit, frame, normal = fraction, nil, axis
				receiver, trap, actorMotion = actor, control, motion
			end
		end
		local elapsed = duration * math.min(1, hit)
		local position, velocity = finish, incoming
		if hit < math.huge then
			position, velocity = trajectory(previous, self.vel, self.spin, elapsed, grounded, held)
		end
		if boundary then
			local last = self.lastTouch and self.lastTouch.side
			local kind, side, point = boundary(previous, position, last, rightAttack)
			if kind then
				local lateral = kind == "Touch"
				local start = if lateral then previous.Z else previous.X
				local finishAxis = if lateral then position.Z else position.X
				local distance = (if lateral then Field.HalfWidth else Field.HalfLength) + Radius
				local line = math.sign(finishAxis) * distance
				if math.abs(finishAxis - start) > 0.00001 then
					elapsed *= math.clamp((line - start) / (finishAxis - start), 0, 1)
					position, velocity = trajectory(previous, self.vel, self.spin, elapsed, grounded, held)
					position = if lateral
						then Vector3.new(position.X, position.Y, line)
						else Vector3.new(line, position.Y, position.Z)
				end
				self:advance(position, velocity, elapsed, grounded, held)
				return nil, kind, side, point
			end
		end
		self:advance(position, velocity, elapsed, grounded, held)
		remaining -= elapsed
		if receiver then
			collected = self:resolvePlayer(receiver, normal, trap, actorMotion, time - remaining) or collected
		elseif frame then
			local incidence = self.vel
			local strength = math.max(0, -incidence:Dot(normal))
			local slip = self.aerialRoll:Cross(normal) * Radius
			self.vel -= normal * self.vel:Dot(normal) * (1 + Tune.PostRestitution)
			self.vel += Math.limit(slip * Tune.SpinTransfer, strength * 0.044)
			self.vel *= 0.91
			self.spin *= 0.53
			self.aerialRoll = self.aerialRoll * 0.49 + normal:Cross(incidence) * 0.12 / Radius
			self.pos = frame + normal * (Radius + Tune.PostRadius + Tune.ImpactSkin)
			self.passFrom = nil
			self:recordContact("post", nil)
			self.wood = { point = frame, speed = strength, id = self.contactSequence }
		elseif normal and netSide then
			self:resolveNet(normal)
		elseif grounds then
			self:land()
		else
			break
		end
		contacts += 1
	end
	return collected, nil, nil, nil
end

function Ball:step(actors, time: number, dt: number, boundary, rightAttack: string?)
	local previous = self.pos
	if self.owner then
		self:moveOwned(time, dt)
	end
	local collected, kind, side, point = self:advanceFlight(actors, time, dt, boundary, rightAttack)
	return previous, collected, kind, side, point
end

function Ball:stepGoal(side: number, time: number, dt: number)
	if self.pocket then
		self.pocket.age += dt
	end
	self:advanceFlight(nil, time, dt, nil, nil, side)
end

return Ball
