local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Net = require(Shared.GoalNet)
local Constants = require(Shared.Constants)
local Mesh = require(script.Parent.VenueMesh)
local C, R = CFrame.new, Color3.fromRGB
local Weave = {}
local width, height, depth = 12, 5, 3
local cloth = R(237, 237, 226)
local function point(x, y, z)
	return Net.point(2 * x / width - 1, y / height, z / depth)
end
local function pin(g, x, y, z)
	if y == 0 or z == 0 or (y == height and (x == 0 or x == width)) then
		return "Fixe"
	end
	local name = string.format("N%02d%d%d", x, y, z)
	g.axes[name] = g.axes[name] or point(x, y, z)
	return name
end
-- Each cord follows the same welded control lattice, including the two seams
-- at the rear. Only intermediate strands need two bone weights.
local function bind(g, x, y, z)
	local a, b, c = math.floor(x), math.floor(y), math.floor(z)
	local blend = x - a + y - b + z - c
	local start = pin(g, a, b, c)
	if blend < 0.0001 then
		return start
	end
	local finish = pin(g, math.ceil(x), math.ceil(y), math.ceil(z))
	if start == finish then
		return start
	end
	return { keys = { start, finish }, weights = { 1 - blend, blend } }
end
local function bake(g)
	g.axes = {}
	local function weave(rows, steps, at)
		for j = 0, rows do
			local prev
			for i = 0, steps do
				local x, y, z = at(j, i)
				local p = point(x, y, z)
				local direction = if i < steps
					then (point(at(j, i + 1)) - p).Unit
					else (p - point(at(j, i - 1))).Unit
				local side = direction:Cross(if math.abs(direction.Y) < 0.8 then Vector3.yAxis else Vector3.xAxis).Unit
					* 0.019
				local across = direction:Cross(side)
				g.arm = bind(g, x, y, z)
				local row = { g:vertex(p - side), g:vertex(p + side), g:vertex(p - across), g:vertex(p + across) }
				if prev then
					for q = 1, 3, 2 do
						g:tri(prev[q], row[q], row[q + 1], cloth)
						g:tri(prev[q], row[q + 1], prev[q + 1], cloth)
					end
				end
				prev = row
			end
		end
	end
	weave(width * 4, height, function(j, i)
		return j / 4, i, depth
	end)
	weave(height * 3, width, function(j, i)
		return i, j / 3, depth
	end)
	weave(width * 4, depth, function(j, i)
		return j / 4, height, i
	end)
	weave(depth * 5, width, function(j, i)
		return i, height, j / 5
	end)
	for _, edge in { 0, width } do
		weave(depth * 5, height, function(j, i)
			return edge, i, j / 5
		end)
		weave(height * 3, depth, function(j, i)
			return edge, j / 3, i
		end)
	end
end
local goals = {}
function Weave.mount(goal, side)
	local frame = Net.frame(side)
	local template = Mesh:bake("Résille tendue", bake)
	local panel = Mesh.put(template, goal, frame)
	panel.DoubleSided = true
	local nodes = {}
	for name, pivot in template.axes do
		local y = pivot.Y
		local tension = math.min(1, 0.28 + y * 0.3, pivot.Z * 0.56)
		table.insert(nodes, { joint = panel.Fixe[name], point = pivot, tension = tension })
	end
	goals[side] = { nodes = nodes, frame = frame }
end
local moving
local function rest()
	if not moving then
		return
	end
	for _, p in moving.nodes do
		p.joint.Transform = CFrame.identity
	end
	moving = nil
end
function Weave.update(hit, age)
	if not hit or age < 0 or age >= Constants.Ball.NetDuration then
		rest()
		return
	end
	local goal = goals[math.sign(hit.at.X)]
	if not goal then
		return
	end
	if not moving or moving.hit ~= hit then
		rest()
		local center = goal.frame:PointToObjectSpace(hit.at)
		local impulse = goal.frame:VectorToObjectSpace(Net.impulse(hit.velocity, hit.normal))
		local radius = 2.06 + math.min(1, impulse.Magnitude) * 0.68
		moving = { hit = hit, nodes = {} }
		for _, node in goal.nodes do
			local d = (node.point - center).Magnitude
			if d < radius * 2.7 then
				local strength = math.exp(-(d / radius) ^ 2) * node.tension
				table.insert(moving.nodes, { joint = node.joint, delay = d * 0.013, delta = impulse * strength })
			end
		end
	end
	for _, node in moving.nodes do
		local u = (age - node.delay) * Constants.Ball.NetDuration / (Constants.Ball.NetDuration - node.delay)
		node.joint.Transform = C(node.delta * Net.pulse(u))
	end
end
return Weave
