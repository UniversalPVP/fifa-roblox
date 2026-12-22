-- Studio server, paused local match. Pose solver sampled at actual ground speeds.
-- Run studio-motion-camera on the client to compare at normal speed and half speed.
local shared = game.ReplicatedStorage.PleinAxe
local srv = game.ServerScriptService.PleinAxeServer
local Pose = require(shared.AthletePose)
local Arena = require(srv.Arena)
local Model = require(shared.FootballerModel)
local Config = require(shared.Config)
local actor = Config.newTeam("H", 1, 1, "4-3-3")[8]
local rig = Model.new(actor, true)
local folder = Instance.new("Folder")
folder.Name = "StrideQA287"
folder:SetAttribute("Gait", true)
local results = {}
local travel = -Vector3.zAxis
local position, last = Vector3.zero, {}
local previous = 0
local function blend(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function exercise()
	for tick = 0, 510 do
		local speed = 3.2 * blend((tick - 15) / 24)
			+ 8.8 * blend((tick - 164) / 45)
			+ 7.5 * blend((tick - 278) / 29)
			- 19.5 * blend((tick - 411) / 44)
		position += travel * ((speed + previous) / 120)
		previous = speed
		Arena.pose(rig, position, travel, speed, tick / 60, nil, nil, { stream = true, velocity = travel * speed })
		local f = rig.frames
		local stage = if tick >= 50 and tick < 164
			then "Walk"
			elseif tick >= 217 and tick < 278 then "Run"
			elseif tick >= 321 and tick < 410 then "Sprint"
			else "Transition"
		local r = results[stage]
			or {
				samples = 0,
				contacts = 0,
				slip = 0,
				heel = 0,
				knee = 0,
				swing = 0,
				twist = 0,
				lateral = 0,
				step = 0,
				vertical = 0,
				sockets = 0,
				loops = {},
			}
		local s = rig.strideCapture
		if s and s.weight > 0 then
			r.loops[s.loop or tostring(s.id)] = true
		end
		r.samples += 1
		local hips = {}
		for i = 1, 2 do
			local leg, shin, boot = f[i + 3], f[i + 6], f[i + 8]
			local foot = rig.feet[i]
			local v = boot.Position
			local p = last[i]
			local height = v.Y / rig.scale
			hips[i] = leg * Vector3.new(0, Pose.UpperLeg * rig.scale / 2, 0)
			local knee = hips[i] - leg.UpVector * ((Pose.UpperLeg + (rig.body and rig.body.leg or 0)) * rig.scale)
			local center = shin
				* Vector3.new(0, (Pose.LowerLeg / 2 - (rig.body and rig.body.leg or 0)) * rig.scale, 0)
			r.sockets = math.max(r.sockets, (knee - center).Magnitude)
			r.knee = math.max(r.knee, math.deg(math.acos(math.clamp(leg.UpVector:Dot(shin.UpVector), -1, 1))))
			r.heel = math.max(r.heel, height - Pose.BootHeight)
			r.lateral = math.max(r.lateral, math.abs(v.X))
			r.swing = math.max(r.swing, math.abs((v - position).Z))
			if p then
				if p.pin and foot.planted then
					r.slip = math.max(r.slip, (p.boot - v).Magnitude)
				end
				r.step = math.max(r.step, (v - p.boot).Magnitude)
				r.vertical = math.max(r.vertical, math.abs(f[1].Y - p.height))
			end
			if foot.landing then
				r.contacts += 1
			end
			last[i] = { pin = foot.planted, boot = v, height = f[1].Y }
		end
		local axis = (hips[2] - hips[1]).Unit
		r.twist = math.max(r.twist, math.deg(math.acos(math.clamp(axis:Dot(f[1].RightVector), -1, 1))))
		results[stage] = r
		local chunks = {}
		for i, cf in f do
			chunks[i] = string.pack("<ffffffffffff", cf:GetComponents())
		end
		chunks[16] = string.pack("<ffffffffffff", CFrame.new(0, -12, 0):GetComponents())
		local item = Instance.new("StringValue")
		item.Name = "gait" .. tick
		item:SetAttribute("Index", 8)
		item:SetAttribute("Expression", rig.expression)
		item.Value = string.gsub(table.concat(chunks), ".", function(x)
			return string.format("%02x", string.byte(x))
		end)
		item.Parent = folder
		if tick % 120 == 0 then
			task.wait()
		end
	end
end
local ok, err = pcall(exercise)
rig.model:Destroy()
assert(ok, tostring(err))
local old = game.ReplicatedStorage:FindFirstChild(folder.Name)
if old then
	old:Destroy()
end
folder.Parent = game.ReplicatedStorage
return results
