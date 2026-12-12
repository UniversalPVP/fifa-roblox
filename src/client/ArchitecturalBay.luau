-- A framed opening in a wall bay. Coordinates are measured across the facade,
-- up the storey and into the reveal. No wall surface continues behind the glass.
local R = Color3.fromRGB
local sash, sill, shade = R(40, 52, 60), R(176, 178, 168), R(52, 61, 64)
local glass = { R(50, 74, 89), R(73, 98, 110), R(92, 112, 123), R(61, 83, 98) }
local function plane(g, p, x0, x1, y0, y1, d, color)
	if x1 - x0 > 0.001 and y1 - y0 > 0.001 then
		g:face(p(x0, y0, d), p(x0, y1, d), p(x1, y1, d), p(x1, y0, d), color)
	end
end
local function opening(g, p, w, h, style, wall, depth, seed)
	local door = style == "Porte"
	local ribbon = style == "Bureau"
	local split = if door then 2 elseif ribbon then 3 else 2
	local a = math.min(w * 0.17, if ribbon then 0.28 elseif door then 0.51 else 0.92)
	local b = if door then 0.06 elseif ribbon then 0.55 else 1.26
	local c = h - (if door then 0.58 elseif ribbon then 0.59 else 1.04)
	local function tile(l, r, lo, hi, z, color)
		plane(g, p, l, r, lo, hi, z, color)
	end
	tile(0, w, 0, b, 0, wall)
	tile(0, a, b, c, 0, wall)
	tile(w - a, w, b, c, 0, wall)
	tile(0, w, c, h, 0, wall)
	-- Four returns and a stepped frame, with an outward-draining sill.
	local function ring(x, y, t, z)
		return { p(x, y, z), p(x, t, z), p(w - x, t, z), p(w - x, y, z) }
	end
	local last = ring(a, b, c, 0)
	local function rebate(nextRing, side, lintel, base)
		for i = 1, 4 do
			local j = i % 4 + 1
			g:face(
				last[i],
				last[j],
				nextRing[j],
				nextRing[i],
				if i == 2 then lintel elseif i == 4 then base else side
			)
		end
		last = nextRing
	end
	rebate(ring(a, b + 0.06, c, depth - 0.18), wall:Lerp(shade, 0.32), shade, sill)
	rebate(ring(a + 0.14, b + 0.18, c - 0.14, depth - 0.18), sash, sash, sash)
	rebate(ring(a + 0.14, b + 0.18, c - 0.14, depth), shade, shade, sash)
	local width = (w - 2 * a - 0.28) / split
	local line = if door then c - 1.42 else b + (c - b) * 0.68
	for k = 1, split do
		local x = a + 0.14 + (k - 1) * width
		local y = if door then b + 0.54 else b + 0.18
		local tone = glass[(seed + k) % #glass + 1]
		tile(x, x + width, y, line - 0.05, depth, tone)
		tile(x, x + width, line + 0.05, c - 0.14, depth, tone:Lerp(sill, 0.23))
		g:bar(p(x, line, depth - 0.04), p(x + width, line, depth - 0.04), 0.13, sash, 0.116)
		if k > 1 then
			g:bar(p(x, b + 0.14, depth - 0.12), p(x, c - 0.08, depth - 0.12), 0.122, sash)
		end
		if door then
			tile(x, x + width, b + 0.18, y, depth, sash)
			local edge = if k == 1 then x + width - 0.27 else x + 0.27
			g:bar(p(edge, 2.38, depth - 0.19), p(edge, 3.69, depth - 0.19), 0.088, sill)
		end
	end
end
return table.freeze({ opening = opening, plane = plane })
