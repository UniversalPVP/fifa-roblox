-- Temporary LocalScript under PlayerScripts in Play Solo only. Start in active play after the kickoff pass.
-- Simulates loss at the playback boundary, not on the reliable state/input channels.
assert(game:GetService("RunService"):IsStudio())
local scripts = game:GetService("Players").LocalPlayer.PlayerScripts
local playback = require(scripts.PleinAxeClient.MotionPlayback)
local receive = playback.receive
local seen, dropped, interrupted = 0, 0, 0
local result = {}
local mute = false
local current
local function active()
	local count = 0
	if current then
		for _, t in current.tracks do
			if t.driven then
				count += 1
			end
		end
	end
	return count
end
playback.receive = function(self, data)
	current = self
	if mute then
		interrupted += 1
		return
	end
	seen += 1
	-- Rotate the position of missing packets across all five groups.
	if seen % 50 == 20 + math.floor(seen / 50) % 5 then
		dropped += 1
		return
	end
	receive(self, data)
end
local ok, err = pcall(function()
	task.wait(2.5)
	result.before = active()
	assert(current, "Donner le coup d’envoi avant ce test")
	local epoch = current.epoch
	mute = true
	task.wait(0.44)
	result.inactive = active()
	result.stale = current.stalled
	mute = false
	task.wait(1.5)
	result.after = active()
	result.sameEpoch = current.epoch == epoch
end)
playback.receive = receive
assert(ok, tostring(err))
result.interrupted, result.dropped, result.received = interrupted, dropped, seen
script:SetAttribute("Result", game:GetService("HttpService"):JSONEncode(result))
assert(
	result.before == 22 and result.after == 22 and result.sameEpoch,
	"Pilotage des 22 joueurs après la coupure"
)
assert(result.inactive == 0 and result.stale and interrupted > 0 and dropped > 0, "Passage en mode de secours")
