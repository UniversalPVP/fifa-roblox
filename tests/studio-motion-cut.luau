-- Play Solo client, loaded quick match (Kickoff, Paused or Playing), outside FPS measurements.
-- Synchronous: fixture and camera are restored before the next image. No remote is fired.
assert(game:GetService("RunService"):IsStudio())
local scripts = game.Players.LocalPlayer.PlayerScripts.PleinAxeClient
local shared = game.ReplicatedStorage.PleinAxe
local Playback = require(scripts.MotionPlayback)
local ReplayRig = require(scripts.ReplayRig)
local Codec = require(shared.MotionCodec)
local Skeleton = require(shared.FootballerSkeleton)
local original = assert(workspace.PleinAxeArena.Footballers:FindFirstChild("H11"), "Match requis")
local view = workspace.CurrentCamera
local oldCamera, oldFov = view.CFrame, view.FieldOfView
local fixture = Instance.new("Folder")
fixture.Name = "Sonde de coupe"
fixture.Parent = workspace
local signal = Instance.new("BindableEvent")
local function exercise()
	local players = Instance.new("Folder")
	players.Name, players.Parent = "Footballers", fixture
	local model = original:Clone()
	model:RemoveTag("PleinAxeMatchRig")
	model:SetAttribute("MotionId", 42)
	model:SetAttribute("LaunchId", 7)
	for _, item in model:GetChildren() do
		if not item:GetAttribute("PoseIndex") then
			item:Destroy()
		else
			for _, child in item:GetChildren() do
				if not child:IsA("Motor6D") then
					child:Destroy()
				end
			end
			item.Transparency = 1
		end
	end
	model.Parent = players
	local source = assert(ReplayRig.track(model, 1, 15))
	local pose = { motionId = 42, frames = {}, motors = {} }
	local base = source.poses[1].CFrame
	for index, part in source.poses do
		pose.frames[index] = base:ToObjectSpace(part.CFrame)
	end
	for _, link in Skeleton.joints do
		local motor = source.poses[link[2]]:FindFirstChildWhichIsA("Motor6D")
		table.insert(pose.motors, { link[1], link[2], motor, motor.C1 })
	end
	local relative = table.clone(pose.frames)
	local motion = Playback.new({ OnClientEvent = signal.Event })
	motion:state({ motionEpoch = 5, launchId = 7 })
	motion.arena = fixture
	local packet = buffer.create(Codec.Header + Codec.Stride)
	buffer.writeu32(packet, 1, 5)
	local function move(seq)
		local stamp = 10 + seq / 30
		buffer.writeu32(packet, 5, seq)
		buffer.writef64(packet, 9, stamp)
		local root = CFrame.new(seq * 0.6, 2.4, 0) * CFrame.Angles(0, seq * 0.23, 0)
		for i, cf in relative do
			pose.frames[i] = root * cf
		end
		Codec.packRig(packet, Codec.Header, pose)
		motion:receive(packet)
		motion.cursor = stamp
		motion:draw(0)
	end
	local result = { cuts = 0, anchors = 0, joints = 0, maxError = 0, maxSocket = 0 }
	local function check(track)
		for index, part in track.parts do
			result.anchors += 1
			result.maxError = math.max(result.maxError, (track.world[index].Position - part.Position).Magnitude)
			assert(part.CFrame:FuzzyEq(track.world[index], 0.0001), "Retard " .. part.Name)
		end
		local sample = track.samples[track.head]
		for _, link in Skeleton.joints do
			local child = link[2]
			local p = track.parts[link[1]].CFrame * sample[child]
			local q = track.parts[child].CFrame * track.motors[child].C1
			result.joints += 1
			result.maxSocket = math.max(result.maxSocket, (p.Position - q.Position).Magnitude)
		end
	end
	view.FieldOfView = 25
	local away = CFrame.new(100, 2.4, 10)
	view.CFrame = away
	move(1)
	local track = assert(motion.tracks[42], "Piste de mouvement manquante")
	check(track)
	for i = 2, 4 do
		view.CFrame = away
		move(i)
		assert(not track.parts[15].CFrame:FuzzyEq(track.world[15], 0.01), "Test sans économie hors champ")
		view.CFrame = CFrame.new(i * 0.6, 2.4, 4)
		if i == 3 then
			motion:preview({}, 1 / 60, true)
			assert(not track.parts[15].CFrame:FuzzyEq(track.world[15], 0.01), "Replay non isolé")
		end
		motion:preview({}, 1 / 60, false)
		check(track)
		result.cuts += 1
	end
	view.CFrame = away
	track.parts[1].CFrame += Vector3.xAxis
	move(5)
	check(track)
	assert(result.maxSocket < 0.0001, "Dérive des raccords")
	motion:state({ motionEpoch = 5, launchId = 8 })
	assert(not next(motion.worlds) and not next(motion.tracks), "Anciennes poses")
	for _, motor in track.motors do
		assert(motor.Enabled and not motor.Part1.Anchored, "Retour moteur")
	end
	track.parts[15]:Destroy()
	assert(not ReplayRig.track(model, 1, 15), "Enregistrement de squelette incomplet")
	return result
end
local ok, result = pcall(exercise)
fixture:Destroy()
signal:Destroy()
view.CFrame, view.FieldOfView = oldCamera, oldFov
assert(ok, tostring(result))
return result
