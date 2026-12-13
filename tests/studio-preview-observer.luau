-- Studio Play Solo only. Mount as a temporary LocalScript to observe the running
-- module on a shaped connection. Call the unmodified method, then remove the tap.
local player = game:GetService("Players").LocalPlayer
local playback = require(player.PlayerScripts.PleinAxeClient.MotionPlayback)
local original = playback.preview
local observed, maxLead, beforeAck, withBall, reconciled, acks = 0, 0, 0, 0, 0, 0
local last, peak
local firstMs, ackMs
playback.preview = function(self, state, dt, replaying)
	original(self, state, dt, replaying)
	if not self.epoch or not self.pending then
		return
	end
	local request = self.pending
	if request.seq ~= last then
		last, peak = request.seq, 0
	end
	local size = self.lead.Magnitude
	maxLead = math.max(maxLead, size)
	if size > 0.01 then
		observed += 1
		if state.ownerId == state.selected then
			withBall += 1
		end
		if self.ack < request.seq and request.direction.Magnitude > 0.2 then
			beforeAck += 1
			if not firstMs then
				firstMs = math.round((os.clock() - request.start) * 1000)
			end
		end
	end
	if self.ack >= request.seq and peak > 0.1 then
		acks += 1
		if not ackMs then
			ackMs = math.round((os.clock() - request.start) * 1000)
		end
		if size < 0.03 then
			reconciled += 1
		end
	end
	peak = math.max(peak, size)
end
task.wait(11)
playback.preview = original
script:SetAttribute(
	"Result",
	game:GetService("HttpService"):JSONEncode({
		observed = observed,
		firstPreviewMs = firstMs,
		firstAckMs = ackMs,
		maxLead = maxLead,
		framesAwaitingAck = beforeAck,
		withBall = withBall,
		reconciled = reconciled,
		confirmedFrames = acks,
	})
)
