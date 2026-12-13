-- Studio Client. Detached fixtures only. Does not send commands to the live server.
local shared = game.ReplicatedStorage.PleinAxe
local Codec = require(shared.MotionCodec)
local Playback = require(game.Players.LocalPlayer.PlayerScripts.PleinAxeClient.MotionPlayback)
local Tune = require(shared.Constants).Network
local packet = buffer.create(Codec.Header + Codec.Group * Codec.Stride)
assert(buffer.len(packet) < 1000, "Limite du canal")
local rng = Random.new(230)
local worst, rotation = 0, 0
local function pose(n)
	return CFrame.fromOrientation(
		rng:NextNumber(-1.57, 1.57),
		rng:NextNumber(-math.pi, math.pi),
		rng:NextNumber(-math.pi, math.pi)
	) + rng:NextUnitVector() * n
end
local v = { frames = {}, motors = {}, motionId = 65535 }
local out = {}
for _ = 1, 64 do
	v.frames[1], v.frames[6] = pose(130), pose(120)
	table.clear(v.motors)
	for _, joint in require(shared.FootballerSkeleton).joints do
		local a, b = joint[1], joint[2]
		local attach = CFrame.new(joint[4])
		v.frames[b] = v.frames[a] * pose(0.85) * attach:Inverse()
		table.insert(v.motors, { a, b, false, attach })
	end
	local i = Codec.Header + (Codec.Group - 1) * Codec.Stride
	Codec.packRig(packet, i, v)
	assert(buffer.readu16(packet, i) == v.motionId, "Identifiant du modèle")
	Codec.unpackRig(packet, i, out)
	for _, link in v.motors do
		out[link[2]] = out[link[1]] * out[link[2]] * link[4]:Inverse()
	end
	for j = 1, 15 do
		worst = math.max(worst, (out[j].Position - v.frames[j].Position).Magnitude)
		local _, angle = v.frames[j]:ToObjectSpace(out[j]):ToAxisAngle()
		rotation = math.max(rotation, math.abs(angle))
	end
end
assert(worst < 0.01 and rotation < 0.002, "Quantification")
local emit
local remote = { OnClientEvent = {
	Connect = function(_, f)
		emit = f
	end,
} }
local view = Playback.new(remote)
local state = { motionEpoch = 22, selected = "H01", isHost = true }
view:state(state)
local arena = Instance.new("Folder")
arena.Parent = workspace
local group = Instance.new("Folder")
group.Name, group.Parent = "Footballers", arena
local ball = Instance.new("Part")
ball.Anchored, ball.Transparency, ball.CanCollide = true, 1, false
ball.Name, ball.Parent = "Ball", arena
view.arena = arena
local function send(epoch, seq, x, reset, lane)
	buffer.writeu8(packet, 0, lane or 0)
	buffer.writeu32(packet, 1, epoch)
	buffer.writeu32(packet, 5, seq)
	buffer.writef64(packet, 9, 10 + seq / Tune.PoseHz)
	Codec.write(packet, 17, CFrame.new(x, 1, 0), Codec.World)
	buffer.writeu16(packet, 35, reset or 0)
	emit(packet)
end
send(21, 8, 90)
assert(not view.latest, "Ancienne phase")
send(22, 1, 0)
send(22, 3, 2)
send(22, 2, 70)
send(22, 3, 70)
assert(view.ball.count == 2 and view.groups[0] == 3, "Paquet tardif ou dupliqué")
-- Start one sample behind and advance three display frames through the missing sample.
for _ = 1, 3 do
	view:draw(1 / 60)
end
assert(ball.Position.X > 0 and ball.Position.X < 2, "Interpolation")
send(22, 4, 3, 0, 1)
assert(view.ball.count == 3, "Perte du premier groupe")
send(22, 5, -67, 1)
view:draw(0.016)
assert(ball.Position.X == -67 and view.ball.count == 1, "Téléportation de remise en jeu")
local input = { x = 1, z = 0 }
view:command("Move", input, state)
local first = view.pending.seq
view:command("Move", input, state)
assert(view.pending.seq == first and input.seq > first, "Relance sur maintien")
view:command("Move", { x = 0, z = 0 }, state)
assert(view.pending.direction == Vector3.zero, "Fin de la course")
view.arrival = os.clock() - Tune.Stale - 1
view:draw(0.016)
assert(view.stalled, "Données périmées")
view:state({ phase = "Paused" })
send(22, 6, 40)
assert(not view.latest and not view.pending and not next(view.tracks), "Nettoyage à la pause")
arena:Destroy()
return {
	poses = 64 * 15,
	packetBytes = buffer.len(packet),
	worstStud = worst,
	maxRadians = rotation,
	epochs = true,
	stale = true,
}
