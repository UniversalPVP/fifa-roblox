local Shared = game:GetService("ReplicatedStorage"):WaitForChild("PleinAxe")
local Constants = require(Shared.Constants)
local Math = require(Shared.FieldMath)

local Field, Tune = Constants.Field, Constants.Ball
local Radius = Tune.Radius
local Ball = {}
Ball.__index = Ball

local kicks = {
	pass = { 34, 60, 2.4, 0.66 },
	through = { 41, 79, 3.2, 0.73 },
	cross = { 33, 72, 24, 0.79 },
	shoot = { 56, 117, 10, 0.62 },
	finesse = { 48, 96, 14, 0.70 },
	lob = { 38, 68, 32, 0.71 },
	clear = { 58, 103, 30, 0.45 },
	throw = { 28, 57, 16, 0.86 },
}

local function segmentNearest(from: Vector3, to: Vector3, point: Vector3)
	local delta = to - from
	local square = delta:Dot(delta)
	if square < 0.000001 then
		return from
	end
	return from + delta * math.clamp((point - from):Dot(delta) / square, 0, 1)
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
	}, Ball)
end

function Ball:reset(point: Vector3)
	self.pos = Vector3.new(point.X, Radius, point.Z)
	self.vel = Vector3.zero
	self.spin = 0
	self.rotation = CFrame.identity
	self.owner = nil
	self.lastTouch = nil
	self.blockedActor = nil
	self.freeUntil = 0
	self.catchUntil = 0
end

function Ball:take(actor, time: number, caught: boolean?)
	self.owner = actor
	self.lastTouch = actor
	self.catchUntil = if caught then time + 1.15 else 0
	self.spin = 0
end

function Ball:release(actor, velocity: Vector3, time: number, spin: number?)
	self.owner = nil
	self.lastTouch = actor
	self.blockedActor = actor
	self.freeUntil = time + 0.35
	self.catchUntil = 0
	self.vel = velocity
	self.spin = spin or 0
end

function Ball:kick(actor, kind: string, power: number, direction: Vector3, time: number)
	local tune = kicks[kind]
	if not tune then
		return false
	end
	local planar = Math.unit(Math.planar(direction), actor.face)
	local scale = 0.83 + actor.stats.power * 0.25
	local speed = (tune[1] + (tune[2] - tune[1]) * power) * scale
	local lift = tune[3] * (0.56 + power * tune[4])
	local bend = if kind == "finesse" then 14 elseif kind == "cross" then 8 else 0
	local sign = if actor.foot == "G" or actor.foot == "Left" then -1 else 1
	self:release(actor, planar * speed + Vector3.yAxis * lift, time, bend * sign)
	return true
end

function Ball:render(part: BasePart)
	part.CFrame = CFrame.new(self.pos) * self.rotation
end

function Ball:moveOwned(time: number, dt: number)
	local owner = self.owner
	local speed = owner.vel.Magnitude
	local carrierOffset = if owner.protect then 1.2 else 1.66 + speed * 0.036
	local desired = owner.pos + owner.face * carrierOffset + Vector3.yAxis * Radius
	if self.catchUntil > time then
		desired = owner.pos + owner.face * 1.1 + Vector3.yAxis * 3.05
	end
	local spring = Tune.ControlSpring * (0.8 + owner.stats.dribble * 0.37)
	local acceleration = (desired - self.pos) * spring + (owner.vel - self.vel) * Tune.ControlDamping
	self.vel += acceleration * dt
end

function Ball:moveFree(dt: number)
	local horizontal = Math.planar(self.vel)
	local grounded = self.pos.Y <= Radius + 0.08 and self.vel.Y <= 0.5
	local newHorizontal = horizontal * math.exp(-(if grounded then Tune.Friction else Tune.Drag) * dt)
	if horizontal.Magnitude > 0.1 and not grounded then
		local lateral = Vector3.new(-horizontal.Z, 0, horizontal.X).Unit
		newHorizontal += lateral * self.spin * dt * math.min(horizontal.Magnitude / 38, 1)
	end
	self.vel = newHorizontal + Vector3.yAxis * (self.vel.Y - Tune.Gravity * dt)
	self.spin *= math.exp(-0.75 * dt)
end

function Ball:frameCollision(previous: Vector3, point: Vector3): Vector3
	local contact = Radius + Tune.PostRadius
	for _, side in { -1, 1 } do
		local x = side * Field.HalfLength
		if math.abs(point.X - x) <= contact + 2.5 then
			local previousProjected = Vector3.new(previous.X, 0, previous.Z)
			local nextProjected = Vector3.new(point.X, 0, point.Z)
			for _, wing in { -1, 1 } do
				local post = Vector3.new(x, 0, wing * Field.GoalHalfWidth)
				local closest = segmentNearest(previousProjected, nextProjected, post)
				if (closest - post).Magnitude < contact and point.Y <= Field.GoalHeight + 0.15 then
					local normal = Math.unit(closest - post, Vector3.new(-side, 0, 0))
					local approach = self.vel:Dot(normal)
					if approach < 0 then
						self.vel -= normal * approach * 1.7
						point = post + normal * (contact + 0.03) + Vector3.yAxis * point.Y
					end
				end
			end
			if math.abs(point.Z) <= Field.GoalHalfWidth + 0.12 then
				local bar = Vector3.new(x, Field.GoalHeight, 0)
				local closest =
					segmentNearest(Vector3.new(previous.X, previous.Y, 0), Vector3.new(point.X, point.Y, 0), bar)
				if (closest - bar).Magnitude < contact then
					local normal = Math.unit(closest - bar, Vector3.new(-side, 0, 0))
					local approach = self.vel:Dot(normal)
					if approach < 0 then
						self.vel -= normal * approach * 1.7
						point = bar + normal * (contact + 0.03) + Vector3.zAxis * point.Z
					end
				end
			end
		end
	end
	return point
end

function Ball:playerCollision(actors, previous: Vector3, time: number)
	if self.owner or self.pos.Y > 6.6 then
		return nil
	end
	local speed = self.vel.Magnitude
	local nearest, impact
	local bestDistance = math.huge
	for _, actor in actors do
		if not actor.sentOff and (actor ~= self.blockedActor or time >= self.freeUntil) then
			local height = math.clamp(self.pos.Y, Radius, 4.65)
			local center = actor.pos + Vector3.yAxis * height
			local point = segmentNearest(previous, self.pos, center)
			local distance = (point - center).Magnitude
			local reach = if self.pos.Y < 2.8 and speed < 63 then Tune.ControlRadius else 1.75
			if distance < math.min(reach, bestDistance) then
				bestDistance = distance
				nearest, impact = actor, point
			end
		end
	end
	if not nearest then
		return nil
	end
	if self.pos.Y < 2.8 and speed < 47 + nearest.stats.dribble * 18 then
		self:take(nearest, time)
		return nearest
	end
	local normal = Math.unit(Math.planar(impact - nearest.pos), -Math.unit(Math.planar(self.vel), nearest.face))
	local approach = self.vel:Dot(normal)
	if approach < 0 then
		local velocity = (self.vel - 1.3 * approach * normal) * 0.62 + Vector3.yAxis * 3
		self:release(nearest, velocity, time)
		self.pos = nearest.pos + normal * 2.05 + Vector3.yAxis * self.pos.Y
	end
	return nil
end

function Ball:step(actors, time: number, dt: number)
	local previous = self.pos
	if self.owner then
		self:moveOwned(time, dt)
	else
		self:moveFree(dt)
	end
	local point = self:frameCollision(previous, previous + self.vel * dt)
	if point.Y < Radius then
		point = Vector3.new(point.X, Radius, point.Z)
		local rebound = if self.vel.Y < -4 then -self.vel.Y * Tune.Bounce else 0
		self.vel = Vector3.new(self.vel.X, rebound, self.vel.Z)
	end
	self.pos = point
	local distance = Math.planar(point - previous)
	if distance.Magnitude > 0.002 then
		local axis = Vector3.new(distance.Z, 0, -distance.X).Unit
		self.rotation = CFrame.fromAxisAngle(axis, distance.Magnitude / Radius) * self.rotation
	end
	return previous, self:playerCollision(actors, previous, time)
end

return Ball
