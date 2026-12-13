-- Studio Client, after ServerStorage.PitchSample:Fire("Run",1,60,0,0,0,0.1) in a local test copy.
local virtual = game:GetService("UserInputService"):CreateVirtualInput()
local render = game:GetService("RunService").RenderStepped
local a = workspace.PleinAxeArena
local b, h = a.Ball, a.Footballers.H11
local axis
for _, p in h:GetChildren() do
	if p:GetAttribute("PoseIndex") == 6 then
		axis = p
	end
end
local p = axis.Position
local initial = p
local data = { move = 0, total = 0, maxJump = 0, ball = 0, frames = 0, dribble = 0 }
local frames = {}
local seq = b:GetAttribute("ContactSequence")
local last = b.Position
local sent, flip = os.clock(), nil
local maxX = initial.X
local st = 0
local function key(k, down)
	virtual:SendKey(down, Enum.KeyCode[k], false)
end
key("D", true)
while os.clock() - sent < 3.12 do
	local dt = render:Wait()
	local t = os.clock() - sent
	if st == 0 and t >= 0.57 then
		st = 1
		key("LeftShift", true)
	elseif st == 1 and t >= 1.72 then
		st = 2
		key("LeftShift", false)
		key("D", false)
		key("A", true)
		flip = os.clock()
	elseif st == 2 and t >= 2.61 then
		st = 3
		key("A", false)
		data.stopStart = axis.Position.X
	end
	local x = axis.Position
	if x.X > initial.X + 0.015 and not data.start then
		data.start = t * 1000
	end
	if st == 2 and x.X < p.X - 0.005 and not data.reverse then
		data.reverse = (os.clock() - flip) * 1000
	end
	if st == 2 then
		maxX = math.max(maxX, x.X)
	end
	if st == 1 or st == 0 and t > 0.14 then
		data.frames += 1
		data.total += dt
		table.insert(frames, dt * 1000)
		if (x - p).Magnitude > 0.001 then
			data.move += 1
		end
		if (last - b.Position).Magnitude > 0.001 then
			data.ball += 1
		end
		data.maxJump = math.max(data.maxJump, (x - p).Magnitude)
	end
	if b:GetAttribute("ContactSequence") ~= seq then
		seq = b:GetAttribute("ContactSequence")
		if b:GetAttribute("ContactKind") == "dribble" then
			data.dribble += 1
		end
	end
	p, last = x, b.Position
end
data.stopDist = data.stopStart - p.X
data.x = maxX - initial.X
table.sort(frames)
data.p95 = frames[math.ceil(#frames * 0.95)]
data.hz = data.move / data.total
data.ballHz = data.ball / data.total
return data
