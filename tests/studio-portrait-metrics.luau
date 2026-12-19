-- Studio sweep, server in Play. Front widths from the skull before ear
-- geometry is added. Distances are in cheek-width units, not probabilities.
local S = game.ReplicatedStorage.PleinAxe
local G, W, P = require(S.FootballerFaceGeometry), require(S.GarmentMesh), require(S.ClubPortraits)
local function measure(uid)
	local p = assert(P.get(uid))
	local t = G.clubHead(1, p.morph, p)
	t.complexion = p.skin
	local g = W.new()
	local f = 0.638
	G.build(g, t, f, false)
	local points = g.points
	local eye = g.warp(Vector3.new(0, t.y, 0) * f).Y
	local mouth = g.warp(Vector3.new(0, t.lip, 0) * f).Y
	local chin = points[52 * 8 + 1].p.Y
	local h = eye - chin
	local function width(y)
		local left, right = 0, 0
		for j = 1, 52 do
			for i = j, 52 * 38, 52 do
				local a, b = points[i].p, points[i + 52].p
				if a.Y <= y and b.Y > y then
					local q = a:Lerp(b, (y - a.Y) / (b.Y - a.Y))
					if q.Z < 0.064 then
						left = math.min(left, q.X)
						right = math.max(right, q.X)
					end
					break
				end
			end
		end
		return right - left
	end
	local w = math.max(width(eye), width(eye - h * 0.1), width(eye - h * 0.2), width(eye - h * 0.3))
	local tip = points[52 * 23 + 1].p
	local chinZ, bridge, lip = 0, -1, 0
	for i = 1, 52 * 38, 52 do
		local q = points[i].p
		local y = (eye - q.Y) / h
		if y > 0.17 and y < 0.53 and q.Z < tip.Z then
			tip = q
		end
		if y > 0.78 and y < 0.98 then
			chinZ = math.min(chinZ, q.Z)
		end
		if y > -0.078 and y < 0.079 then
			bridge = math.max(bridge, q.Z)
		end
		if y > 0.54 and y < 0.69 then
			lip = math.min(lip, q.Z)
		end
	end
	local function front(x, y)
		return g.warp(Vector3.new(x, y, 0) * f).X
	end
	local a = t.span * 0.455
	local wing = t.ala * 0.047 + 0.019 * (t.flare or 1)
	assert(w > 0.2 and bridge > -0.4 and h > 0 and tip.Z < 0 and chinZ < 0, uid)
	local values = {
		h,
		2 * front(t.eye, t.y),
		front(t.eye + a, t.y) - front(t.eye - a, t.y),
		2 * front(wing, -0.145),
		2 * front(t.mouth * (0.50 + (t.contour.cornerWidth or 0)), t.lip),
		eye - tip.Y,
		eye - mouth,
		width(eye - 0.45 * h),
		width(eye - 0.65 * h),
		width(eye - 0.80 * h),
		width(eye - 0.90 * h),
		bridge - tip.Z,
		bridge - chinZ,
		bridge - lip,
	}
	for i, q in values do
		values[i] = math.round(10000 * q / w)
	end
	for _, q in { w, t.open, t.full, t.tilt, t.arch, t.contour.neck } do
		table.insert(values, math.round(q * 10000))
	end
	return uid .. "," .. table.concat(values, ",")
end
local keys = {}
for uid in P.catalogue() do
	table.insert(keys, uid)
end
table.sort(keys)
local dir = Instance.new("Folder")
dir.Name = "Sections260"
dir.Parent = workspace
local chunk = {}
for i, id in keys do
	table.insert(chunk, measure(id))
	if i % 80 == 0 or i == #keys then
		dir:SetAttribute("B" .. math.ceil(i / 80), table.concat(chunk, "\n"))
		chunk = {}
		dir:SetAttribute("Count", i)
	end
	if i % 5 == 0 then
		task.wait()
	end
end
return #keys
