-- Downlink only. Gameplay reads match.actors and match.ball, never the display parts.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Codec = require(Shared.MotionCodec)
local Tune = require(Shared.Constants).Network
local Motion = {}
Motion.__index = Motion

function Motion.new(remote)
	return setmetatable({ remote = remote, serial = 0, sequence = 0, roster = {} }, Motion)
end

function Motion:sync(match)
	local active = match.phase == "Playing" and match.mode == "Match" and not match.nextVisual
	if active and not self.epoch then
		self.serial += 1
		self.epoch = self.serial
		self.sequence, self.accum, self.refresh, self.ack = 0, 1 / Tune.PoseHz, 0, 0
		self.lastSimTime = nil
	elseif not active and self.epoch then
		self.epoch = nil
		table.clear(self.roster)
	end
	return self.epoch
end

function Motion:update(match, dt)
	self.accum += dt
	self.refresh += dt
	local interval = 1 / Tune.PoseHz
	if match.time == self.lastSimTime or self.accum + 0.00001 < interval then
		return
	end
	-- A slow frame produces a single fresh pose, never a burst of old poses.
	self.lastSimTime = match.time
	self.accum = math.max(0, self.accum - interval) % interval
	local key = self.refresh >= Tune.Refresh or self.sequence == 0
	if key then
		self.refresh = 0
	end
	match:render(nil, not key)
	self.sequence += 1
	local list = self.roster
	table.clear(list)
	for _, actor in match.actors do
		if actor.visual and not actor.sentOff then
			table.insert(list, actor.visual)
		end
	end
	local stamp = workspace:GetServerTimeNow()
	local selected = match.selected
	local focus = if selected and selected.visual then selected.visual.motionId else 0
	for first = 1, #list, Codec.Group do
		local length = math.min(Codec.Group, #list - first + 1)
		local packet = buffer.create(Codec.Header + length * Codec.Stride)
		buffer.writeu8(packet, 0, (first - 1) / Codec.Group)
		buffer.writeu32(packet, 1, self.epoch)
		buffer.writeu32(packet, 5, self.sequence)
		buffer.writef64(packet, 9, stamp)
		-- Repeat the small ball sample so one dropped group cannot stall the ball.
		Codec.write(packet, 17, match.displayBall, Codec.World)
		buffer.writeu32(packet, 29, self.ack)
		buffer.writeu16(packet, 33, focus)
		buffer.writeu16(packet, 35, match.ball.resetCount % 65536)
		for j = 0, length - 1 do
			Codec.packRig(packet, Codec.Header + j * Codec.Stride, list[first + j])
		end
		self.remote:FireAllClients(packet)
	end
end

return Motion
