-- The local positive Z of each stand points outwards. The tunnel is at the north touchline.
local Constants = require(script.Parent.Constants)
local f, s = Constants.Field, Constants.Stadium
local x, z = f.HalfLength + 20, f.HalfWidth + 18
local long, short = 9, 6
local ends = long * s.Bay / 2
local half = z - (x - ends)
local edge = 2 * half / short
local Plan = { x = x, z = z, ends = ends, half = half, stands = {}, corners = {} }
local function section(name, frame, count, width, side, covered, tunnel)
	table.insert(Plan.stands, {
		name = name,
		frame = frame,
		count = count,
		width = width,
		length = count * width,
		side = side,
		covered = covered,
		tunnel = tunnel,
	})
end
section("Tribune Nord", CFrame.new(0, 0, -z) * CFrame.Angles(0, math.pi, 0), long, s.Bay, "H", true, true)
section("Virage Ouest", CFrame.new(-x, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), short, edge, "H", true, false)
section("Virage Est", CFrame.new(x, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), short, edge, "A", true, false)
section("Tribune Sud", CFrame.new(0, 0, z), long, s.Bay, "H", false, false)
for _, i in { -1, 1 } do
	for _, j in { -1, 1 } do
		local pos = Vector3.new((ends + x) * 0.5 * i, 0, (half + z) * 0.5 * j)
		table.insert(Plan.corners, CFrame.lookAt(pos, pos - Vector3.new(i, 0, j)))
	end
end
function Plan.place(stand, index)
	return stand.frame * CFrame.new((index - (stand.count + 1) * 0.5) * stand.width, 0, 0)
end
function Plan.rows(id, i, bay)
	if id == 5 then
		return 0
	end
	if id == 1 then
		if i == 1 and bay >= 2 and bay <= 8 and bay ~= 5 then
			return 5
		end
		if i == 4 and bay >= 4 and bay <= 6 then
			return 3
		end
		return 0
	end
	if id == 2 and i == 4 then
		return s.Rows
	end
	return s.Rows + s.Upper + (if id == 4 then s.CrownRows else 0)
end
function Plan.row(row)
	if row > s.Rows + s.Upper then
		local r = row - s.Rows - s.Upper - 1
		return s.CrownDeck + r * s.Rise, s.Back + (r + 0.5) * s.Tread
	end
	if row > s.Rows then
		return s.UpperDeck + (row - s.Rows - 1) * s.Rise, s.UpperStart + (row - s.Rows - 0.5) * s.Tread
	end
	return s.First + (row - 1) * s.Rise, (row - 0.5) * s.Tread
end
function Plan.isPortal(stand, bay)
	return stand.tunnel and bay == (stand.count + 1) / 2
end
return table.freeze(Plan)
