-- Local fabric only. The pole and the skinned hem never move a physical body.
local Mesh = require(script.Parent.VenueMesh)
local V, C, A, R = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local Fabric = {}
local flags = {}
local segments = 7
local function pattern(g)
	g.axes = {}
	local before
	local amber, lemon = R(240, 110, 29), R(255, 215, 73)
	for i = 0, segments do
		local x = i * 1.14 / segments
		if i > 0 then
			g.arm = "L" .. i
			g.axes[g.arm] = V(x, 0, 0)
		end
		local nextRow = { g:vertex(V(x, -0.36, 0)), g:vertex(V(x, 0, 0.008)), g:vertex(V(x, 0.36, 0)) }
		if before then
			for r = 1, 2 do
				local color = if (r == 1) == (i <= 3) then lemon else amber
				g:tri(before[r], nextRow[r], nextRow[r + 1], color)
				g:tri(before[r], nextRow[r + 1], before[r + 1], color)
			end
		end
		before = nextRow
	end
end
function Fabric.install(arena)
	local shape = Mesh:bake("Fanion tissé", pattern)
	table.clear(flags)
	for _, item in arena.Pelouse:GetChildren() do
		if item.Name == "Drapeau de corner" then
			local p = item.Position
			local base = C(p.X - 0.46, 3.43, p.Z) * A(0, -0.34 * math.sign(p.Z), 0)
			local part = Mesh.put(shape, arena.Pelouse, base)
			part.DoubleSided, part.Material = true, Enum.Material.SmoothPlastic
			local links = {}
			for i = 1, segments do
				links[i] = part.Fixe["L" .. i]
			end
			table.insert(flags, { p = base.Position, links = links, phase = p.X * 0.17 + p.Z * 0.07 })
			item.LocalTransparencyModifier = 1
		end
	end
end
function Fabric.new()
	return setmetatable({ elapsed = 0, shirts = {}, moving = false }, { __index = Fabric })
end
function Fabric:reset()
	if not self.moving then
		return
	end
	self.moving = false
	for _, flag in flags do
		for _, bone in flag.links do
			bone.Transform = CFrame.identity
		end
	end
	for _, item in self.shirts do
		if item.bone then
			item.bone.Transform = CFrame.identity
		end
	end
	table.clear(self.shirts)
end
function Fabric:step(dt, roster, ball, quality)
	self.elapsed += dt
	if self.elapsed < 1 / 35 then
		return
	end
	local step = self.elapsed
	self.elapsed = 0
	self.moving = true
	local t = workspace:GetServerTimeNow() % 3600
	local wind = 0.63 + 0.22 * math.sin(1.62 * t) + 0.15 * math.cos(3.57 * t)
	for _, flag in flags do
		local nearby = if ball then math.max(0, 1 - (ball.Position - flag.p).Magnitude / 7) else 0
		local phase = flag.phase + t * 7.6
		local dy, dz, dx = 0, 0, 0
		for i, joint in flag.links do
			local u = i / segments
			local yaw = (0.24 + 0.46 * wind + nearby * 0.26) * math.sin(phase - u * 5.7)
				+ 0.28 * math.sin(t * 1.57 + flag.phase)
			local pitch = -0.42 * (1 - wind) + 0.14 * math.sin(phase * 0.7 - u * 4.2)
			local len = 1.14 / segments
			dx += len * (math.cos(yaw) * math.cos(pitch) - 1)
			dy += len * math.sin(pitch)
			dz += len * math.sin(yaw) * math.cos(pitch)
			joint.Transform = C(dx, dy, dz) * A(u * math.sin(phase - u * 4) * 0.22, 0, 0)
		end
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local breeze = workspace.GlobalWind
	if breeze.Magnitude < 0.5 then
		breeze = Vector3.zero
	end
	local blend = 1 - math.exp(-14 * step)
	-- A subpixel fold is redundant in a wide TV shot.
	local reach = if quality == 3 then 155 else math.min(155, 32 / math.tan(math.rad(camera.FieldOfView) * 0.5))
	for model in roster do
		local root = model.PrimaryPart
		local item = self.shirts[model]
		if not root or (root.Position - eye).Magnitude > reach then
			if item then
				item.bone.Transform = CFrame.identity
				self.shirts[model] = nil
			end
			continue
		end
		if not item then
			local jersey = model:FindFirstChild("Maillot sculpté")
			local base = jersey and jersey:FindFirstChild("Base")
			local hem = base and base:FindFirstChild("Ourlet")
			if not hem then
				continue
			end
			item = {
				bone = hem,
				last = root.Position,
				velocity = Vector3.zero,
				heading = root.CFrame.LookVector,
				phase = root.Position.X,
			}
			self.shirts[model] = item
		end
		-- Filter replication jitter. A set-piece reset is not a gust.
		local frame = root.CFrame
		local heading = frame.LookVector
		local velocity = (frame.Position - item.last) / step
		item.last = frame.Position
		if step > 0.18 or velocity.Magnitude > 52 then
			item.velocity, item.heading = Vector3.zero, heading
			item.bone.Transform = CFrame.identity
			continue
		end
		local turn = math.clamp(item.heading:Cross(heading).Y / (step * 7), -1, 1)
		item.heading = heading
		local inertia = frame:VectorToObjectSpace(velocity - item.velocity)
		item.velocity = item.velocity:Lerp(velocity, blend)
		local stride = math.clamp(item.velocity.Magnitude / 19, 0, 1)
		local gust = frame:VectorToObjectSpace(breeze) * wind / 26
		local wave = t * (6 + stride * 6) + item.phase
		local lag = math.clamp((inertia.X / 14) - gust.X, -1, 1)
		local trail = math.clamp((-inertia.Z / 13) + gust.Z, -1, 1)
		local jump = math.clamp(item.velocity.Y / 8, -1, 1)
		local tilt = math.clamp(heading.Y, -0.5, 0.5)
		local rise = 0.005 + stride * (0.012 + 0.009 * math.sin(wave)) + 0.014 * math.abs(jump)
		local target = C(
			-0.018 * lag + 0.009 * stride * math.sin(wave * 0.67),
			rise,
			0.014 * stride + 0.014 * trail
		) * A(0.034 * tilt - 0.032 * stride + 0.022 * jump, -turn * 0.066, 0.016 * math.sin(wave) + lag * 0.035)
		item.bone.Transform = item.bone.Transform:Lerp(target, blend)
	end
end
return Fabric
