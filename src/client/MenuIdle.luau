local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Pose = require(Shared.AthletePose)
local Face = require(Shared.FootballerFace)
local Skeleton = require(Shared.FootballerSkeleton)
local KeepUps = require(script.Parent.MenuKeepUps)
local Pack = require(Shared.SoccerPack)

local Idle = {}
Idle.__index = Idle
local v = Vector3.new
-- Leave time either side of the juggling sequence to step off the ball and
-- come back to the cover stance. Never stretch the timing of the contacts.
local settleTime = KeepUps.settleTime
local duration = { Shirt = 3.2, Stretch = 4.7, Look = 3.8, Settle = 3.0, Bounce = 2.8 }
local first = { Pitch = "KeepUps", Locker = "Shirt", Warmup = "Stretch", Gallery = "Look" }

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function window(t, begin, peak, release, finish)
	return smooth((t - begin) / (peak - begin)) * (1 - smooth((t - release) / (finish - release)))
end

function Idle.new(role, seed)
	local random = Random.new(seed)
	return setmetatable({
		random = random,
		role = role,
		bag = {},
		time = 0,
		wait = if role == "Pitch" then 4.2 else random:NextNumber(1.0, 2.8),
		nextAction = first[role],
		side = 1,
		elapsed = 0,
		tempo = 1,
		phase = random:NextNumber(0, 7),
		breathRate = random:NextNumber(1.38, 1.77),
		weight = 0,
		previousWeight = 0,
		nextWeight = 0.6,
		transferAt = 0,
		nextTransfer = random:NextNumber(2.4, 4.4),
	}, Idle)
end

function Idle:rest()
	self.lastAction, self.action, self.elapsed = self.action or self.lastAction, nil, 0
	self.watchPitch, self.watchYaw = nil, nil
	self.wait = self.random:NextNumber(1.3, 2.9)
	self.previousWeight, self.weight, self.transferAt = 0, 0, self.time
end

-- Reconstruct the neck around its socket after the recorded torso has been
-- fitted. The performer has no ball track and sometimes looks away. The eyes
-- take the final few degrees and follow each tap faster than the neck does.
local function watchBall(idle, torso, head, ball, weight, dt)
	local socket = torso * v(0, 0.64, 0)
	local to = ball - socket
	local pitch = math.atan2(to.Y, math.sqrt(to.X * to.X + to.Z * to.Z))
	local yaw = -math.atan2(to.X, math.max(0.25, -to.Z) + 0.22)
	local chest = math.asin(math.clamp(torso.LookVector.Y, -1, 1))
	pitch = math.clamp(pitch * 0.78, math.max(-0.96, chest - 0.78), 0.10)
	yaw = math.clamp(yaw, -0.46, 0.46)
	local alpha = if dt > 0 then 1 - math.exp(-dt * 14) else 1
	local oldPitch, oldYaw = idle.watchPitch or pitch, idle.watchYaw or yaw
	idle.watchPitch = oldPitch + (pitch - oldPitch) * alpha
	idle.watchYaw = oldYaw + (yaw - oldYaw) * alpha
	local roll = math.clamp(head.RightVector.Y * 0.38, -0.08, 0.08)
	local follow = CFrame.fromOrientation(idle.watchPitch, idle.watchYaw, roll)
	return CFrame.new(socket) * head.Rotation:Lerp(follow, weight) * Pose.HeadOffset
end

local function draw(random, bag, previous)
	local index = random:NextInteger(1, #bag)
	if bag[index] == previous and #bag > 1 then
		index = index % #bag + 1
	end
	return table.remove(bag, index)
end

function Idle:nextRoutine()
	if not self.routines or #self.routines == 0 then
		self.routines = {}
		-- Show each of the three recordings before moving to the next
		-- series from the same performer.
		local start = self.round or 1
		for i = start, start + 2 do
			table.insert(self.routines, i)
		end
		self.round = (start + 2) % KeepUps.count + 1
	end
	-- Keep the opening demonstration stable, shuffle subsequent takes.
	self.routine = if not self.routine
		then table.remove(self.routines, 1)
		else draw(self.random, self.routines, self.routine)
end

function Idle:advance(dt)
	self.time += dt
	if self.time >= self.nextTransfer then
		self.previousWeight = self.weight
		self.nextWeight = (if self.nextWeight > 0 then -1 else 1) * self.random:NextNumber(0.35, 0.98)
		self.transferAt = self.time
		self.nextTransfer = self.time + self.random:NextNumber(2.8, 5.2)
	end
	self.weight = self.previousWeight
		+ (self.nextWeight - self.previousWeight) * smooth((self.time - self.transferAt) / 1.05)
	if self.action then
		self.elapsed += dt * self.tempo
		local length = if self.action == "KeepUps"
			then KeepUps.durationFor(self.routine) + 2 * settleTime
			else duration[self.action]
		if self.elapsed >= length then
			self.lastAction, self.action = self.action, nil
			self.wait = self.random:NextNumber(1.1, 3.8)
		end
	else
		self.wait -= dt
		if self.wait <= 0 then
			if self.nextAction then
				self.action, self.nextAction = self.nextAction, nil
			else
				if #self.bag == 0 then
					self.bag = { "Shirt", "Stretch", "Look", "Settle" }
					if self.role == "Pitch" then
						table.insert(self.bag, "KeepUps")
					elseif self.role == "Warmup" then
						table.insert(self.bag, "Bounce")
					end
				end
				self.action = draw(self.random, self.bag, self.lastAction)
			end
			if self.action == "KeepUps" then
				self:nextRoutine()
			end
			self.side = if self.random:NextInteger(0, 1) == 1 then 1 else -1
			self.elapsed, self.tempo =
				0, if self.action == "KeepUps" then 1 else self.random:NextNumber(0.92, 1.07)
		end
	end
end

function Idle:pose(rig, facing, dt, still, ball, partner, attention, speaking, nod)
	if not still then
		self:advance(dt)
	end
	local body = rig.body
	local time = if still then 0 else self.time
	local action = if still then nil else self.action
	local t, side = self.elapsed, self.side
	if rig.previewMotion then
		action = if rig.previewMotion == "Rest" then nil else rig.previewMotion
		t = time % 5.15
		side = 1
	end
	local social = if still then 0 else attention or 0
	local talk, agree = (speaking or 0) * social, (nod or 0) * social
	local solo = 1 - social
	local shirt = if action == "Shirt" then window(t, 0, 0.85, 2.10, 3.16) * solo else 0
	local tug = if shirt > 0 then window(t, 0.91, 1.40, 1.62, 2.18) else 0
	local stretch = if action == "Stretch" then window(t, 0, 1.32, 3.26, 4.65) * solo else 0
	local look = if action == "Look" then window(t, 0, 0.88, 2.68, 3.78) * solo else 0
	local settle = if action == "Settle" then window(t, 0, 0.90, 1.81, 2.98) * solo else 0
	local breath = math.sin(time * self.breathRate + self.phase + 0.14 * math.sin(time * 0.37))
	local shift = if still then 0 elseif rig.previewMotion then 0.26 * math.sin(time * 0.82) else self.weight
	local left, right = KeepUps.stance(-1), KeepUps.stance(1)
	local lift, bend = 0, 0
	if action == "Bounce" then
		-- Two short jumps on the practice pitch. Compress on the ground,
		-- transfer the same vertical displacement to both feet and pelvis.
		local a = math.clamp((t - 0.63) / 0.35, 0, 1)
		local b = math.clamp((t - 1.29) / 0.29, 0, 1)
		lift = 0.68 * a * (1 - a) + 0.48 * b * (1 - b)
		bend = window(t, 0.12, 0.46, 0.49, 0.63)
			+ window(t, 0.98, 1.12, 1.15, 1.29)
			+ window(t, 1.58, 1.77, 1.86, 2.53) * 0.82
		shift *= 1 - window(t, 0, 0.4, 1.91, 2.73)
		left += Vector3.yAxis * lift
		right += Vector3.yAxis * lift
	end
	local tracking, attentionBall, ballPoint = 0, 0, nil
	local capture, strength, leftPitch, rightPitch
	local leftYaw, rightYaw
	local cover, lead = 0, rig.preferredLeg or 1
	if ball then
		local clock = if action == "KeepUps" then t - settleTime else -settleTime
		local radius = ball.Size.Y * 0.5 / rig.scale
		local p, spin, load, roll
		local length = KeepUps.durationFor(self.routine)
		left, right, p, spin, load, capture, strength, leftPitch, rightPitch, roll, leftYaw, rightYaw =
			KeepUps.sample(math.clamp(clock, 0, length), radius, lead, self.routine, self.juggling)
		if capture then
			self.juggling = capture
		end
		tracking = window(clock, 0, 0.65, length - 0.48, length)
		-- Look down before lifting the sole. Follow the rolling ball until
		-- it is stopped and the boot has come back onto it.
		attentionBall = window(clock, -settleTime + 0.04, -0.31, length + 0.38, length + settleTime)
		cover = 1 - window(clock, -settleTime, -0.36, length + 0.24, length + settleTime)
		if cover > 0 then
			-- Lift vertically above the leather before bringing the toe forward.
			local planted = KeepUps.stance(lead)
			local top = p + v(0, radius + Pose.BootHeight - 0.017, 0.06)
			local shoe = planted:Lerp(top, smooth((cover - 0.23) / 0.77))
			shoe = v(
				shoe.X,
				planted.Y + (top.Y - planted.Y) * smooth(cover / 0.71) + 0.12 * math.sin(math.pi * cover),
				shoe.Z
			)
			if lead == 1 then
				right = shoe
			else
				left = shoe
			end
			shift = shift * (1 - 0.88 * cover) - lead * 0.87 * cover
		end
		shift = shift * (1 - tracking) + load * tracking
		ballPoint = p
		if action == "KeepUps" or self.parkedRig ~= rig or self.parkedAt ~= facing then
			ball.CFrame = facing
				* CFrame.new(p * rig.scale)
				* CFrame.Angles(0, 0, roll)
				* CFrame.Angles(spin + 0.24, -0.32, 0.17)
			self.parkedRig = if action == "KeepUps" then nil else rig
			self.parkedAt = facing
		end
	end
	local toward = if partner then facing:PointToObjectSpace(partner) else Vector3.zero
	-- Maintain a readable three-quarter view on the small squad portrait.
	local limit = if self.role == "Gallery" then 1.03 else 1.32
	local turn = -math.clamp(math.atan2(toward.X, -toward.Z), -limit, limit) * social
	local torso = CFrame.new(
		0.12 * shift + side * stretch * 0.025 - lead * cover * 0.064,
		Pose.Height
			+ 0.064 * (1 - tracking)
			+ breath * 0.012
			- shirt * 0.047
			- tracking * 0.10
			+ lift
			- bend * 0.16,
		-shirt * 0.035
	) * CFrame.Angles(
		-0.037 + (if body then body.lean else 0) + breath * 0.022 - shirt * 0.10 - tracking * 0.08 - bend * 0.11,
		turn * 0.37 + shift * 0.054 + side * (look * 0.12 + stretch * 0.15) - cover * 0.10,
		-shift * 0.046 + side * stretch * 0.075
	)
	if capture then
		-- Reference the support ankle instead of replaying the recorded
		-- translation across the presentation area.
		local support = capture.left:Lerp(capture.right, (shift + 1) * 0.5)
		-- Let the support correction reach zero with a flat tangent
		-- while both boots are grounded.
		local weight = shift * shift
		local lateral = shift * (0.35 - Pose.HipX) - 0.048 * math.tanh(4 * support.X) * weight
		local height = math.clamp(capture.hip.Y + 0.79, 2.36, 2.62)
		local forward = -0.056 * math.tanh(5 * support.Z) * weight
		local target = v(lateral, height, forward)
		torso += (target - torso.Position) * strength
		-- Keep the measured shoulder turn and weight transfer. Bias the
		-- thorax forward over the work area instead of bending only the neck.
		local incline = -0.14 - capture.torso.LookVector.Y * 0.58
		torso = Pack.chest(capture, CFrame.Angles(incline, 0, 0), torso, strength)
	end
	-- Lower the pelvis before the two-bone solver reaches its limit, so planted boots stay still.
	local drop = math.max(
		Pose.supportDrop(torso, CFrame.identity, -1, left),
		Pose.supportDrop(torso, CFrame.identity, 1, right)
	)
	torso -= Vector3.yAxis * drop
	local function world(frame)
		return facing * Pose.scaleFrame(frame, Vector3.zero, rig.scale)
	end
	rig.root.CFrame = world(torso)
	local scan = if still
		then 0
		else math.tanh(2.4 * math.sin(time * 0.81 + self.phase)) * (1 - math.max(tracking, social, look))
	local neck = CFrame.Angles(
		0.030
			- shirt * 0.34
			- agree * 0.15
			+ breath * 0.012
			- 0.032 * scan * scan
			- cover * 0.078,
		turn * 0.59
			+ (0.094 - cover * 0.048) * scan
			+ side * look * 0.41
			- shift * 0.075
			+ cover * 0.078,
		side * stretch * 0.12 + shift * 0.028
	)
	local head = torso * CFrame.new(0, 0.64, 0) * neck * Pose.HeadOffset
	if capture then
		head = Pack.head(capture, CFrame.identity, torso, head, strength * 0.53)
	end
	if ballPoint and attentionBall > 0 then
		head = watchBall(self, torso, head, ballPoint, attentionBall, dt)
	else
		self.watchPitch, self.watchYaw = nil, nil
	end
	rig.head.CFrame = world(head)
	for i, sign in { -1, 1 } do
		local balance = tracking * (0.5 + 0.5 * sign * shift)
		local upper, lower, palm = Pose.arm(
			torso,
			sign,
			-0.088
				+ sign * shift * 0.069
				+ breath * 0.032
				+ balance * 0.11
				+ cover * 0.086
				+ 1.18 * lift
				- bend * 0.23,
			0.161
				+ (if body then body.stance else 0)
				+ tracking * 0.085
				+ balance * 0.23
				+ settle * 0.05
				+ cover * 0.038,
			0.279 + sign * shift * 0.089 + balance * 0.32 + settle * 0.14 + lift * 1.42 + bend * 0.09
		)
		-- The supporting arm settles against the waist. Blend out before reaching
		-- across the chest so neither gesture steals the wrist from the other.
		if sign == -lead and cover > 0 then
			local width = rig.breadth or 1
			local hand = v(sign * (0.454 * width - (if body then body.shoulder else 0)), -0.405, -0.255)
			local pose = cover * (1 - math.max(shirt, stretch)) * (0.975 + 0.018 * breath)
			upper, lower, palm = Pose.reachHand(torso, sign, torso * hand, pose, upper, lower, palm)
		end
		local target, weight
		if shirt > 0 then
			target = v(sign * (0.33 + tug * 0.035), -0.39 - tug * 0.105, -0.325 - tug * 0.065)
			weight = shirt * (if sign == side then 1 else 0.62)
		elseif stretch > 0 then
			target = if sign == side then v(-side * 0.12, 0.27, -0.43) else v(side * 0.28, 0.055, -0.56)
			weight = stretch
		end
		if target then
			upper, lower, palm = Pose.reachHand(torso, sign, torso * target, weight, upper, lower, palm)
		end
		if talk > 0 and sign == (if toward.X >= 0 then 1 else -1) then
			local gesture = v(sign * 0.77, -0.05 + talk * 0.10, -0.49)
			upper, lower, palm = Pose.reachHand(torso, sign, torso * gesture, talk, upper, lower, palm)
		end
		if capture then
			upper, lower, palm = Pack.upper(capture, CFrame.identity, torso, sign, upper, lower, palm, strength)
		end
		upper, lower, palm = Pose.fitArm(body, torso, sign, upper, lower, palm)
		rig.arms[i].CFrame, rig.forearms[i].CFrame, rig.hands[i].CFrame = world(upper), world(lower), world(palm)
		local heel = if sign == -side then settle * 0.075 * (1 - cover) else 0
		heel += (if sign < 0 then leftPitch else rightPitch) or 0
		local toeAngle = (if sign < 0 then leftYaw else rightYaw) or -0.09
		local thigh, shin, boot =
			Pose.leg(torso, CFrame.identity, sign, if sign == -1 then left else right, heel, toeAngle, nil, body)
		rig.legs[i].CFrame, rig.shins[i].CFrame, rig.boots[i].CFrame = world(thigh), world(shin), world(boot)
	end
	for _, link in rig.displayDetails do
		if link.part.Parent then
			link.part.CFrame = link.driver.CFrame * link.offset
		end
	end
	if tug > 0 or rig.hemExtended then
		local jersey = rig.jersey or rig.model:FindFirstChild("Maillot sculpté")
		if jersey then
			rig.jersey, rig.jerseySize = jersey, rig.jerseySize or jersey.Size
			local extension = rig.jerseySize.Y * 0.035 * tug * shirt
			jersey.Size = rig.jerseySize + Vector3.yAxis * extension
			-- The collar stays at its original height while the hem follows the hand.
			jersey.CFrame *= CFrame.new(0, -extension * 0.5, 0)
			rig.hemExtended = extension > 0
		end
	end
	Skeleton.update(rig.model)
	local relaxed = (ball and cover > 0.55 and look < 0.45 and attentionBall <= 0.1)
		or (self.role == "Gallery" and social == 0)
		or (self.role == "Locker" and not rig.previewMotion)
	Face.expression(rig.head, if social > 0.45 then "satisfied" elseif relaxed then "portrait" else "focus")
	local target = if social > 0.15 then partner elseif attentionBall > 0.1 and ball then ball.Position else nil
	if relaxed and workspace.CurrentCamera and shirt < 0.15 and look < 0.15 and stretch < 0.15 then
		target = workspace.CurrentCamera.CFrame.Position
	end
	Face.step(rig.head, time + self.phase, dt, target, still)
end

return Idle
