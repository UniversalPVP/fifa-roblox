local TweenService = game:GetService("TweenService")

local Travel = {}
Travel.__index = Travel

-- Routes in building coordinates. Each list leads back to the central concourse.
local v = Vector3.new
local junction = v(0, 3.45, 69.55)
local portal = v(0, 3.55, 45)
local touchline = v(8.7, 4.65, 36.9)
local outside = { touchline, portal, junction }
local tunnel = { portal, junction }
local corridor = { junction }
local rooms = {}
for _, x in { -34.5, 0, 35 } do
	rooms[x] = { v(x, 3.65, 76.1), v(x, 3.55, 73), v(x, 3.45, 69.55), junction }
end

local function sector(p)
	if p.Z < 36.9 then
		return outside
	elseif p.Z < 45 then
		return tunnel
	elseif p.Z < 66 then
		return corridor
	elseif p.Z < 72.9 then
		return nil
	end
	return rooms[if p.X < -18.5 then -34.5 elseif p.X > 17.5 then 35 else 0]
end

local function route(start, finish)
	local a, b = sector(start), sector(finish)
	local points = { start }
	local function add(p)
		local previous = points[#points]
		-- Keep the lane free for the stretching player and the runner behind him.
		-- Pass outside it in either direction, including when reversing mid-route.
		if (previous.Z - 11) * (p.Z - 11) < 0 then
			local crossing = previous:Lerp(p, (11 - previous.Z) / (p.Z - previous.Z))
			if crossing.X < 7.8 then
				table.insert(points, v(7.8, math.max(5.3, crossing.Y), 11))
			end
		end
		if (p - points[#points]).Magnitude > 0.02 then
			table.insert(points, p)
		end
	end
	if a ~= b then
		local i, j = if a then #a else 0, if b then #b else 0
		local shared
		while i > 0 and j > 0 and a[i] == b[j] do
			shared = a[i]
			i -= 1
			j -= 1
		end
		-- An eye already in the hallway can move directly along it to any door.
		if not b and a and #a == 4 then
			i -= 1
		end
		if not a and b and #b == 4 then
			j -= 1
		end
		for k = 1, i do
			add(a[k])
		end
		if shared then
			add(shared)
		end
		for k = j, 1, -1 do
			add(b[k])
		end
	end
	add(finish)
	return points
end

local function track(points)
	local samples = { { point = points[1], distance = 0 } }
	local length = 0
	local function append(p)
		local delta = (p - samples[#samples].point).Magnitude
		if delta > 0.0001 then
			length += delta
			table.insert(samples, { point = p, distance = length })
		end
	end
	for i = 2, #points - 1 do
		local p = points[i]
		local incoming, outgoing = p - points[i - 1], points[i + 1] - p
		local radius = math.min(2.0, incoming.Magnitude * 0.4, outgoing.Magnitude * 0.4)
		local first, last = p - incoming.Unit * radius, p + outgoing.Unit * radius
		append(first)
		for step = 1, 8 do
			local t = step / 8
			append(first:Lerp(p, t):Lerp(p:Lerp(last, t), t))
		end
	end
	append(points[#points])
	return samples, length
end

local function at(samples, distance)
	for i = 2, #samples do
		local b = samples[i]
		if distance <= b.distance then
			local a = samples[i - 1]
			return a.point:Lerp(b.point, (distance - a.distance) / (b.distance - a.distance))
		end
	end
	return samples[#samples].point
end

local function ease(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function Travel.new(origin)
	return setmetatable({ origin = origin, progress = Instance.new("NumberValue") }, Travel)
end

function Travel:cancel()
	if self.tween then
		self.tween:Cancel()
		self.tween:Destroy()
		self.tween = nil
	end
end

function Travel:start(frame, fov, focus, destination, reframing)
	self:cancel()
	self.frame, self.fov = frame, fov
	self.focusDistance = (focus - frame.Position).Magnitude
	self.samples, self.length = track(route(frame.Position - self.origin, destination.Position - self.origin))
	local duration = if reframing and self.length < 10
		then math.clamp(0.135 + self.length / 135, 0.17, 0.24)
		else math.clamp(0.20 + self.length / 158, 0.23, 0.92)
	self.progress.Value = 0
	self.elapsed, self.duration = 0, duration
	self.tween =
		TweenService:Create(self.progress, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Value = 1 })
	self.tween:Play()
end

function Travel:sample(target, fov, focus, dt)
	-- A long render must not skip the whole approach or dump the missed
	-- time into the next frame. The page and lens read this same sample.
	self.elapsed = math.min(self.duration * self.progress.Value, self.elapsed + math.min(dt, 0.05))
	local t =
		TweenService:GetValue(self.elapsed / self.duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	self.fraction = t
	if t >= 1 then
		self:cancel()
		return target, fov, focus
	end
	local distance = self.length * t
	local p = at(self.samples, distance)
	-- Centre the tangent on a point slightly ahead, smoothing both sides
	-- of each bend instead of snapping as the camera passes the door.
	local ahead = at(self.samples, math.min(self.length, distance + 7))
	local behind = at(self.samples, math.max(0, distance - 3.5))
	local heading = ahead - behind
	local arrival = ease((t - 0.57) / 0.43)
	local rotation = self.frame.Rotation
	if self.length > 15 and heading.X * heading.X + heading.Z * heading.Z > 0.0001 then
		local guide = CFrame.lookAt(Vector3.zero, heading)
		rotation = rotation:Lerp(guide, ease(t / 0.30))
	end
	rotation = rotation:Lerp(target.Rotation, if self.length > 15 then arrival else ease(t))
	-- The landing composition may change subtly with ambient motion or a window resize.
	local last = self.samples[#self.samples].point + self.origin
	local eye = p + self.origin + (target.Position - last) * t
	local frame = CFrame.lookAt(eye, eye + rotation.LookVector)
	local focusDistance = self.focusDistance + ((focus - target.Position).Magnitude - self.focusDistance) * t
	return frame, self.fov + (fov - self.fov) * t, eye + frame.LookVector * focusDistance
end

return Travel
