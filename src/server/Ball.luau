local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)

local Field, Tune = Constants.Field, Constants.Ball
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

local function sweepCircle(ax: number, ay: number, bx: number, by: number, radius: number): number?
	local dx, dy = bx - ax, by - ay
	local distanceToRadius = ax * ax + ay * ay - radius * radius
	if distanceToRadius <= 0 then
		return 0
	end
	local dot = ax * dx + ay * dy
	local lengthSquared = dx * dx + dy * dy
	if dot >= 0 or lengthSquared < 0.000001 then
		return nil
	end
	local discriminant = dot * dot - lengthSquared * distanceToRadius
	if discriminant < 0 then
		return nil
	end
	local hit = (-dot - math.sqrt(discriminant)) / lengthSquared
	return if hit <= 1 then hit else nil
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
			local t = sweepCircle(previous.X - x, previous.Z - z, point.X - x, point.Z - z, thickness)
			if t and t < nearest then
				local at = previous:Lerp(point, t)
				local toward = Math.unit(Vector3.new(at.X - x, 0, at.Z - z), Vector3.xAxis * -side)
				if at.Y <= Field.GoalHeight + Radius * 0.2 and velocity:Dot(toward) < 0 then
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
		rotation = CFrame.identity,
		owner = nil,
		lastTouch = nil,
		blockedActor = nil,
		freeUntil = 0,
		catchUntil = 0,
		touchAt = 0,
		touchTime = -math.huge,
		resetCount = 0,
		contactSequence = 0,
	}, Ball)
end

function Ball:reset(point: Vector3)
	self.resetCount += 1
	self.pos = Vector3.new(point.X, Radius, point.Z)
	self.vel = Vector3.zero
	self.spin = 0
	self.rotation = CFrame.identity
	self.owner, self.lastTouch, self.blockedActor = nil, nil, nil
	self.preparingHeader = nil
	self.freeUntil, self.catchUntil, self.touchAt = 0, 0, 0
	self.touchTime = -math.huge
end

function Ball:take(actor, time: number, caught: boolean?)
	self.owner = actor
	self.lastTouch = actor
	self.catchUntil = if caught then time + 1.15 else 0
	self.touchAt = time
	self.spin *= 0.4
end

function Ball:release(actor, velocity: Vector3, time: number, spin: number?)
	self.owner = nil
	self.lastTouch = actor
	self.blockedActor = actor
	self.freeUntil = time + 0.29
	self.catchUntil = 0
	self.vel = velocity
	self.spin = spin or 0
end

function Ball:kick(
	actor,
	kind: string,
	power: number,
	direction: Vector3,
	time: number,
	contactKind: string?,
	curveSide: number?
): boolean
	local profile = kicks[kind]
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
	self:release(actor, planar * speed + Vector3.yAxis * lift, time, bend * (curveSide or footSign))
	self.touchTime = time
	self:recordContact(contactKind or (if shotContact[kind] then "shoot" else "pass"), actor)
	return true
end

function Ball:groundPassCharge(actor, kind: string, target: Vector3, arrivalSpeed: number): number
	local profile = kicks[kind]
	local offset = Math.planar(target - self.pos)
	local technique = 0.84 + actor.stats.power * 0.25
	local retained = math.clamp(self.vel:Dot(Math.unit(offset)), 0, 32) * 0.09
	-- Rolling resistance removes friction × distance from the initial speed.
	local impulse = (arrivalSpeed + Tune.Friction * offset.Magnitude - retained) * Tune.Mass / technique
	return math.clamp((impulse - profile.forward) / (profile.charged - profile.forward), 0.06, 1)
end

function Ball:render(part: BasePart, displayPosition: Vector3?)
	part.CFrame = CFrame.new(displayPosition or self.pos) * self.rotation
	if self.renderedContact ~= self.contactSequence then
		part:SetAttribute("ContactKind", self.contactKind)
		part:SetAttribute("ContactPosition", self.contactPosition)
		part:SetAttribute("ContactActor", self.contactActor)
		part:SetAttribute("ContactSequence", self.contactSequence)
		self.renderedContact = self.contactSequence
	end
end

function Ball:recordContact(kind: string, actor, position: Vector3?)
	self.contactKind = kind
	self.contactPosition = position or self.pos
	self.contactActor = actor and actor.id
	self.contactSequence += 1
end

function Ball:footContact(actor, kind: string, time: number, point: Vector3)
	local preferred = if actor.foot == "G" or actor.foot == "Left" then -1 else 1
	local right = Vector3.new(-actor.face.Z, 0, actor.face.X)
	local offset = (point - actor.pos):Dot(right)
	local last = actor.ballContact
	local foot = if math.abs(offset) > 0.23
		then math.sign(offset)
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

function Ball:moveFree(dt: number)
	local horizontal = Math.planar(self.vel)
	local grounded = self.pos.Y <= Radius + 0.012 and self.vel.Y <= 0.001
	local rolling = horizontal * math.exp(-(if grounded then Tune.Friction else Tune.Drag) * dt)
	if grounded and rolling.Magnitude < Tune.StopSpeed then
		rolling = Vector3.zero
	elseif not grounded and horizontal.Magnitude > 0.1 then
		local lateral = Vector3.new(-horizontal.Z, 0, horizontal.X).Unit
		rolling += lateral * (self.spin * dt * math.min(horizontal.Magnitude / 44, 1))
	end
	self.vel = rolling + Vector3.yAxis * (if grounded then 0 else self.vel.Y - Tune.Gravity * dt)
	self.spin *= math.exp(-(if grounded then 3.2 else 1.03) * dt)
end

function Ball:moveOwned(time: number, dt: number)
	local owner = self.owner
	if owner.sentOff then
		self.owner = nil
		return
	end
	if self.catchUntil > time then
		local desired = owner.pos + owner.face * 0.89 + Vector3.yAxis * 2.82
		local targetVelocity = owner.vel + Math.limit((desired - self.pos) * 12, 45)
		self.vel = self.vel:Lerp(targetVelocity, 1 - math.exp(-22 * dt))
		return
	end
	local offset = Math.planar(self.pos - owner.pos)
	local gap = offset.Magnitude
	if gap > Tune.LooseDistance then
		self.owner = nil
		return
	end
	local speed = owner.vel.Magnitude
	if gap > Tune.TouchReach + speed * 0.040 or self.pos.Y > Tune.ControlHeight then
		return
	end
	local rolling = Math.planar(self.vel)
	local direction = if speed >= 2.0 then Math.unit(owner.vel, owner.face) else owner.face
	local correcting = rolling.Magnitude > 4
		and (
			(speed > 3 and direction:Dot(rolling.Unit) < 0.52)
			or (rolling.Magnitude > speed + 6 and offset:Dot(rolling) > 0)
		)
	if time < self.touchAt and (not correcting or time - self.touchTime < Tune.QuickTouchInterval) then
		return
	end
	local stride = math.clamp(speed / 25, 0, 1)
	local cadence = 0.24 + stride * 0.092 - owner.stats.dribble * 0.052
	local reach = if owner.protect then 0.64 + stride * 0.34 else Tune.CarryLead + stride * Tune.SprintLead
	if correcting then
		cadence *= 0.80
		reach *= 0.85
	end
	local target = owner.pos + owner.vel * (cadence * 0.96) + direction * reach
	local delta = Math.planar(target - self.pos)
	local travel = (1 - math.exp(-Tune.Friction * cadence)) / Tune.Friction
	local targetVelocity = delta / travel
	local change = targetVelocity - rolling
	self.touchAt = time + cadence
	if change.Magnitude > 0.74 then
		local limit = 15 + speed * 0.43 + owner.stats.dribble * 3
		self.vel += Math.limit(change, limit * (if correcting then 1.18 else 1))
		self:footContact(owner, "dribble", time, self.pos)
	end
end

function Ball:frameCollision(previous: Vector3, point: Vector3, dt: number): Vector3
	local time, center, normal = firstFrameHit(previous, point, self.vel)
	if not center then
		return point
	end
	self.vel -= normal * self.vel:Dot(normal) * (1 + Tune.PostRestitution)
	self.vel *= 0.91
	self.spin *= 0.53
	local contact = center + normal * (Radius + Tune.PostRadius + 0.008)
	self:recordContact("post", nil, contact)
	return contact + self.vel * (dt * (1 - time))
end

function Ball:ground(point: Vector3, previous: Vector3?, dt: number?): Vector3
	if point.Y >= Radius then
		return point
	end
	local landing = Vector3.new(point.X, Radius, point.Z)
	if self.vel.Y < -1.75 then
		local remaining = 0
		if previous and dt and previous.Y >= Radius then
			local fraction = (previous.Y - Radius) / (previous.Y - point.Y)
			local at = previous:Lerp(point, fraction)
			landing = Vector3.new(at.X, Radius, at.Z)
			remaining = dt * (1 - fraction)
		end
		if self.vel.Y < -Tune.AudibleBounceSpeed then
			self:recordContact("bounce", nil, landing)
		end
		self.vel = Math.planar(self.vel) * Tune.PitchImpactGrip - Vector3.yAxis * self.vel.Y * Tune.Bounce
		return landing + self.vel * remaining
	end
	self.vel = Math.planar(self.vel)
	return landing
end

function Ball:playerCollision(actors, previous: Vector3, time: number, dt: number)
	if self.catchUntil > time or math.min(self.pos.Y, previous.Y) > Tune.BodyHeight + Radius then
		return nil
	end
	local owner = self.owner
	local closestTime, closestDistance = math.huge, math.huge
	local receiver, impact, axis, canTrap, actorVelocity
	local speed = self.vel.Magnitude
	for _, actor in actors do
		if
			actor.sentOff
			or actor == self.preparingHeader
			or (owner and (actor.side == owner.side or actor.pendingTackle))
			or (actor == self.blockedActor and time < self.freeUntil)
		then
			continue
		end
		local feet = actor.pos
		local velocity = actor.vel or Vector3.zero
		local start = previous - feet + velocity * dt
		local finish = self.pos - feet
		local bodyRadius = if self.pos.Y < 1.45 then 0.57 else 0.73
		local control = math.min(self.pos.Y, previous.Y) <= Tune.ControlHeight
			and speed < 35 + actor.stats.dribble * 19
		local reach = if control then Tune.ControlRadius else bodyRadius + Radius
		local hit = sweepCircle(start.X, start.Z, finish.X, finish.Z, reach)
		if hit and control and previous.Y + (self.pos.Y - previous.Y) * hit > Tune.ControlHeight then
			-- A descending ball may cross receiving height after reaching the player's feet.
			local landingAt = if self.pos.Y <= Tune.ControlHeight
				then (previous.Y - Tune.ControlHeight) / (previous.Y - self.pos.Y)
				else nil
			if landingAt and Math.planar(start:Lerp(finish, landingAt)).Magnitude <= reach then
				hit = landingAt
			else
				control = false
				hit = sweepCircle(start.X, start.Z, finish.X, finish.Z, bodyRadius + Radius)
			end
		end
		if not hit then
			continue
		end
		local point = previous:Lerp(self.pos, hit)
		local relative = start:Lerp(finish, hit)
		local gap = Math.planar(finish).Magnitude
		if point.Y > Tune.BodyHeight + Radius or (control and point.Y > Tune.ControlHeight) then
			continue
		end
		if owner then
			local support = Math.planar(point - owner.pos).Magnitude
			if support <= (if owner.protect then 1.75 else 1.22) or (control and gap + 0.42 >= support) then
				continue
			end
		end
		if hit < closestTime or (hit == closestTime and gap < closestDistance) then
			closestTime, closestDistance = hit, gap
			receiver, impact, canTrap, actorVelocity = actor, point, control, velocity
			axis = Math.unit(Math.planar(relative), -Math.unit(Math.planar(self.vel - velocity), actor.face))
		end
	end
	if not receiver then
		return nil
	end
	local relativeVelocity = self.vel - actorVelocity
	local approach = relativeVelocity:Dot(axis)
	if canTrap then
		local retained = 0.24 + (1 - receiver.stats.dribble) * 0.19
		self.vel = actorVelocity + Math.planar(relativeVelocity) * retained
		self.pos = self:ground(impact + self.vel * (dt * (1 - closestTime)))
		self:take(receiver, time)
		self.touchAt = time + Tune.ControlSettleTime
		self:footContact(receiver, "receive", time, impact)
		return receiver
	elseif approach < 0 then
		local rebound = (relativeVelocity - axis * approach * 1.29) * 0.74
		local lift = math.min(-approach * 0.035, 2.7)
		local velocity = actorVelocity + rebound + Vector3.yAxis * lift
		self:release(receiver, velocity, time, self.spin * 0.34)
		self.pos = self:ground(impact + axis * 0.015 + velocity * (dt * (1 - closestTime)))
		self.touchTime = time
		self:recordContact("deflection", receiver, impact)
	end
	return nil
end

function Ball:roll(previous: Vector3)
	local distance = Math.planar(self.pos - previous)
	if distance.Magnitude > 0.002 then
		local axis = Vector3.new(distance.Z, 0, -distance.X).Unit
		local rotation = distance.Magnitude / Radius
		local rate = if self.pos.Y <= Radius + 0.045 then 1 else 0.21
		self.rotation = CFrame.fromAxisAngle(axis, rotation * rate) * self.rotation
	end
end

function Ball:step(actors, time: number, dt: number)
	local previous = self.pos
	self:moveFree(dt)
	if self.owner then
		self:moveOwned(time, dt)
	end
	self.pos = self:ground(self:frameCollision(previous, previous + self.vel * dt, dt), previous, dt)
	local collected = self:playerCollision(actors, previous, time, dt)
	self:roll(previous)
	return previous, collected
end

function Ball:stepGoal(side: number, _time: number, dt: number)
	local previous = self.pos
	self:moveFree(dt)
	local point = previous + self.vel * dt
	local netDepth = Field.GoalDepth or 6.5
	local depth = point.X * side - Field.HalfLength
	if depth > Radius then
		local width = Field.GoalHalfWidth - Radius
		local maxDepth = netDepth - Radius
		local roof = Field.GoalHeight - math.clamp(depth / netDepth, 0, 1) * 1.3 - Radius
		if depth >= maxDepth and self.vel.X * side > 0 then
			if self.netContact ~= self.resetCount then
				self.netContact = self.resetCount
				self:recordContact("net", nil, point)
			end
			self.vel = Vector3.new(-self.vel.X * 0.055, self.vel.Y * 0.24, self.vel.Z * 0.24)
			point = Vector3.new((Field.HalfLength + maxDepth) * side, point.Y, point.Z)
		end
		if math.abs(point.Z) > width and point.Z * self.vel.Z > 0 then
			self.vel = Vector3.new(self.vel.X * 0.42, self.vel.Y * 0.28, -self.vel.Z * 0.095)
			point = Vector3.new(point.X, point.Y, math.sign(point.Z) * width)
		end
		if point.Y > roof then
			self.vel = Vector3.new(self.vel.X * 0.63, math.min(self.vel.Y, 0) - 0.45, self.vel.Z * 0.63)
			point = Vector3.new(point.X, roof, point.Z)
		end
	end
	self.pos = self:ground(point)
	self:roll(previous)
end

return Ball
