-- Runs inside a disposable copy of FootballerFaceGeometry. Samples the
-- actual ring functions, fairing, jaw displacement, lid and mouth margins.
-- No camera calibration, lighting, texture generation, expression or skinning.
function G.project272(t, f)
	local g = { points = {}, rows = {} }
	function g:axis() end
	function g:cap() end
	function g:sew() end
	function g:ring(n, fn)
		assert(n == 52)
		local row = {}
		for _, j in probeColumns do
			local pos, shade = fn(2 * math.pi * j / n)
			table.insert(self.points, { p = pos, shade = shade })
			table.insert(row, #self.points)
		end
		table.insert(self.rows, row)
		return row
	end
	G.custom(g, t, f)
	mandible(g, t, f, false)
	local function point(x, y)
		return g.warp(v(x, y, 0) * f)
	end
	local function eye(s, u)
		local x, y = palpebralArc(t, s, u)
		return point(x, y)
	end
	local function lip(u)
		local x, y = lips(t, u)
		return point(x, y)
	end
	local lo, li, ri, ro = eye(-1, -1), eye(-1, 1), eye(1, -1), eye(1, 1)
	local line = (lo.Y + li.Y + ri.Y + ro.Y) * 0.25
	local cheek, chin = 0, 0
	for _, row in g.rows do
		local p = g.points[row[1]].p
		if p.Z < -0.10 then
			chin = math.min(chin, p.Y)
		end
		for _, idx in row do
			local q = g.points[idx].p
			if q.Y > line - 0.075 then
				cheek = math.max(cheek, q.X)
			end
		end
	end
	assert(chin < -0.1 and cheek > 0.095)
	local breadth = 2 * cheek
	local function widthAt(level)
		local y = line - (line - chin) * level
		local width = 0
		for j = 1, #probeColumns do
			local prev
			for _, row in g.rows do
				local p = g.points[row[j]].p
				if prev and prev.Y <= y and p.Y > y then
					local b = (y - prev.Y) / (p.Y - prev.Y)
					local q = prev + (p - prev) * b
					-- The lower silhouette intersects the neck. Use the
					-- forward edge there, avoiding the neck width.
					if level < 0.65 or q.Z < 0.06 - (level - 0.65) * 0.55 then
						width = math.max(width, q.X)
					end
				end
				prev = p
			end
		end
		return width / cheek
	end
	local n = t.nasolabial
	local nose = point(n.wing + 0.88 * n.wingRadius, -0.143 - t.length - n.slope)
	local tip = point(0, -n.tipHeight - t.length)
	local x, y, _, top, bottom = palpebralArc(t, 1, 0)
	local opening = point(x, y + 0.0195 * t.open * top).Y - point(x, y - 0.0135 * t.open * bottom).Y
	local upper, lower = 0, 0
	for _, u in { -0.25, 0, 0.25 } do
		local a, b = lips(t, u)
		upper += point(a, b + lipHeight(t, u, true)).Y - point(a, b).Y
		lower += point(a, b).Y - point(a, b - lipHeight(t, u, false)).Y
	end
	return {
		eyeSpacing = (ri.X + ro.X - li.X - lo.X) * 0.5 / breadth,
		eyeWidth = (li.X - lo.X + ro.X - ri.X) * 0.5 / breadth,
		eyeToChin = (line - chin) / breadth,
		opening = opening / breadth,
		noseWidth = 2 * nose.X / breadth,
		noseY = (line - tip.Y) / breadth,
		mouthWidth = (lip(1).X - lip(-1).X) / breadth,
		mouthY = (line - lip(0).Y) / breadth,
		upper = upper / (3 * breadth),
		lower = lower / (3 * breadth),
		jaw45 = widthAt(0.45),
		jaw65 = widthAt(0.65),
		jaw80 = widthAt(0.80),
	}
end
