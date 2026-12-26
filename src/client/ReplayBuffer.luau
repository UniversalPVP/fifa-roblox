local ReplayBuffer = {}
ReplayBuffer.__index = ReplayBuffer

local transformBytes = 18
local angleScale = 32767 / math.pi

function ReplayBuffer.new(rate: number, historySeconds: number, rigLimit: number, poseLimit: number)
	local capacity = math.ceil(rate * historySeconds) + 2
	local stateOffset = (1 + rigLimit * poseLimit) * transformBytes
	local frameBytes = stateOffset + rigLimit * 7
	local data = buffer.create(frameBytes * capacity)
	return setmetatable({
		capacity = capacity,
		count = 0,
		head = 0,
		bytes = buffer.len(data),
		data = data,
		times = table.create(capacity),
		resets = table.create(capacity),
		poseLimit = poseLimit,
		stateOffset = stateOffset,
		rigLimit = rigLimit,
		frameBytes = frameBytes,
	}, ReplayBuffer)
end

-- Six signed bytes per jersey. Only the small hem displacement is independent
-- of the recorded pose. The sleeve, glove and short bones use limb rotations.
local function quantize(value, scale)
	return math.clamp(math.round(value * scale), -127, 127)
end

function ReplayBuffer:writeHem(frame, slot, cf)
	local offset = (frame - 1) * self.frameBytes + self.stateOffset + self.rigLimit + (slot - 1) * 6
	local rx, ry, rz = cf:ToOrientation()
	buffer.writei8(self.data, offset, quantize(cf.X, 2000))
	buffer.writei8(self.data, offset + 1, quantize(cf.Y, 2000))
	buffer.writei8(self.data, offset + 2, quantize(cf.Z, 2000))
	buffer.writei8(self.data, offset + 3, quantize(rx, 1000))
	buffer.writei8(self.data, offset + 4, quantize(ry, 1000))
	buffer.writei8(self.data, offset + 5, quantize(rz, 1000))
end

function ReplayBuffer:readHem(frame, slot)
	local o = (frame - 1) * self.frameBytes + self.stateOffset + self.rigLimit + (slot - 1) * 6
	local b = self.data
	return CFrame.fromOrientation(
		buffer.readi8(b, o + 3) * 0.001,
		buffer.readi8(b, o + 4) * 0.001,
		buffer.readi8(b, o + 5) * 0.001
	) + Vector3.new(buffer.readi8(b, o), buffer.readi8(b, o + 1), buffer.readi8(b, o + 2)) * 0.0005
end

function ReplayBuffer:reset()
	self.count, self.head = 0, 0
end

function ReplayBuffer:frameIndex(index: number): number
	return (self.head - self.count + index - 1) % self.capacity + 1
end

function ReplayBuffer:beginFrame(time: number, reset: number?): number
	local frame = self.head % self.capacity + 1
	self.head, self.count = frame, math.min(self.count + 1, self.capacity)
	self.times[frame] = time
	self.resets[frame] = reset
	buffer.fill(self.data, (frame - 1) * self.frameBytes + self.stateOffset, 0, self.rigLimit * 7)
	return frame
end

-- Even a reset a few centimetres away starts a new trajectory. Do not
-- connect the two clips just because the apparent speed was plausible.
function ReplayBuffer:adjacent(first: number, second: number): boolean
	local dt = self.times[second] - self.times[first]
	if dt <= 0 or dt > 0.32 or self.resets[first] ~= self.resets[second] then
		return false
	end
	local distance = (self:readPosition(second, 0, 0) - self:readPosition(first, 0, 0)).Magnitude
	return distance <= math.max(12, 185 * dt)
end

-- The server point is the ball centre when the *whole* ball crossed.
-- Confirm that this exact plane is on the recorded trajectory, going into
-- the correct net, rather than inventing the missing last few metres.
function ReplayBuffer:crossing(first, last, point, at, postRoll)
	local side = math.sign(point.X)
	local line = math.abs(point.X)
	local previous = first
	local before = self:readPosition(first, 0, 0)
	while previous ~= last do
		local index = previous % self.capacity + 1
		local after = self:readPosition(index, 0, 0)
		if before.X * side <= line and after.X * side > line then
			local t = (point.X - before.X) / (after.X - before.X)
			local time = self.times[previous] + t * (self.times[index] - self.times[previous])
			if
				time >= at - 0.23
				and time <= at + postRoll
				and (before:Lerp(after, t) - point).Magnitude <= 1.5
			then
				return time
			end
		end
		previous, before = index, after
	end
	return nil
end

function ReplayBuffer:oldestTime(): number?
	return if self.count > 0 then self.times[self:frameIndex(1)] else nil
end

function ReplayBuffer:latestTime(): number?
	return if self.count > 0 then self.times[self.head] else nil
end

function ReplayBuffer:transformOffset(frame: number, slot: number, pose: number): number
	local transform = if slot == 0 then 0 else (slot - 1) * self.poseLimit + pose
	return (frame - 1) * self.frameBytes + transform * transformBytes
end

-- A sample occupies 18 bytes. Angles use signed units of pi/32767.
function ReplayBuffer:writeTransform(frame: number, slot: number, pose: number, transform: CFrame)
	local offset, data = self:transformOffset(frame, slot, pose), self.data
	local rx, ry, rz = transform:ToOrientation()
	buffer.writef32(data, offset, transform.X)
	buffer.writef32(data, offset + 4, transform.Y)
	buffer.writef32(data, offset + 8, transform.Z)
	buffer.writei16(data, offset + 12, math.round(rx * angleScale))
	buffer.writei16(data, offset + 14, math.round(ry * angleScale))
	buffer.writei16(data, offset + 16, math.round(rz * angleScale))
end

function ReplayBuffer:readTransform(frame: number, slot: number, pose: number): CFrame
	local offset, data = self:transformOffset(frame, slot, pose), self.data
	local position = Vector3.new(
		buffer.readf32(data, offset),
		buffer.readf32(data, offset + 4),
		buffer.readf32(data, offset + 8)
	)
	return CFrame.fromOrientation(
		buffer.readi16(data, offset + 12) / angleScale,
		buffer.readi16(data, offset + 14) / angleScale,
		buffer.readi16(data, offset + 16) / angleScale
	) + position
end

function ReplayBuffer:readPosition(frame: number, slot: number, pose: number): Vector3
	local offset, data = self:transformOffset(frame, slot, pose), self.data
	return Vector3.new(
		buffer.readf32(data, offset),
		buffer.readf32(data, offset + 4),
		buffer.readf32(data, offset + 8)
	)
end

function ReplayBuffer:setRigState(frame: number, slot: number, state: number)
	buffer.writeu8(self.data, (frame - 1) * self.frameBytes + self.stateOffset + slot - 1, state)
end

function ReplayBuffer:rigState(frame: number, slot: number): number
	return buffer.readu8(self.data, (frame - 1) * self.frameBytes + self.stateOffset + slot - 1)
end

function ReplayBuffer:bracket(time: number): (number?, number?, number)
	if self.count == 0 then
		return nil, nil, 0
	end
	local lo, hi = 1, self.count
	while hi - lo > 1 do
		local middle = math.floor((lo + hi) / 2)
		if self.times[self:frameIndex(middle)] <= time then
			lo = middle
		else
			hi = middle
		end
	end
	local left, right = self:frameIndex(lo), self:frameIndex(hi)
	local start, finish = self.times[left], self.times[right]
	local alpha = if finish > start then math.clamp((time - start) / (finish - start), 0, 1) else 0
	return left, right, alpha
end

return ReplayBuffer
