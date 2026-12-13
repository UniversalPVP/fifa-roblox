-- Six escutcheons × eight devices. Normalized coordinates shared by the kit and menu.
local Crest = {}
local function rgba(c)
	return 4278190080 + math.round(c.R * 255) + 256 * math.round(c.G * 255) + 65536 * math.round(c.B * 255)
end
local function boundary(shape, x, y)
	local a, b = math.abs(x), math.abs(y)
	if shape == 0 then
		return math.max(a, b, a * 0.54 + y * 0.90)
	end
	if shape == 1 then
		return math.sqrt(x * x + y * y)
	end
	if shape == 2 then
		return math.max(a * 0.7 + b * 0.87, a * 1.1)
	end
	if shape == 3 then
		return math.max(a, b, 0.71 * (a + b))
	end
	if shape == 4 then
		return math.max(math.sqrt(x * x + math.max(y, 0) ^ 2), -y)
	end
	return math.max(a * 0.36 - y * 0.81, b, a + 0.24 * y)
end
local function motif(mark, x, y)
	local a = math.abs(x)
	if mark == 0 then
		return math.abs(y - a * 0.95 + 0.32) < 0.155 or (a < 0.125 and y > 0.16)
	elseif mark == 1 then
		return a < 0.119 or math.abs(y + 0.1) < 0.114
	elseif mark == 2 then
		return math.abs(a - 0.28) < 0.102 and math.abs(y) < 0.54 or a < 0.08 and math.abs(y) < 0.36
	elseif mark == 3 then
		return math.abs(x + 0.73 * y) < 0.154 or math.abs(x - 0.73 * y) < 0.154
	elseif mark == 4 then
		return a < 0.55
			and (math.abs(y + 0.02) < 0.082 or math.abs(y - 0.32) < 0.082 or math.abs(y + 0.32) < 0.082)
	elseif mark == 5 then
		return math.abs(x + y * 0.69) < 0.19 or math.abs(x + y * 0.69 - 0.43) < 0.055
	elseif mark == 6 then
		return a < 0.54 and y < 0.39 and (y > 0.18 or y > math.min(a * 1.38 - 0.42, 0.32 - a * 1.36))
	else
		return (x * x + y * y < 0.32 and x * x + y * y > 0.135) or x * x + y * y < 0.03
	end
end
function Crest.draw(buf, stride, left, top, size, id, c, trim)
	local shape, mark = (id - 1) % 6, math.floor((id - 1) / 6) % 8
	local white = Color3.fromRGB(253, 249, 226)
	local dark = Color3.fromRGB(10, 25, 32)
	local base, edge = rgba(c), rgba(trim)
	local light = c.R * 0.299 + c.G * 0.587 + c.B * 0.114 > 0.56
	local fg, bg = rgba(if light then dark else white), rgba(if light then white else dark)
	for v = 0, size - 1 do
		local y = ((v + 0.5) / size - 0.5) * 2.12
		for u = 0, size - 1 do
			local x = ((u + 0.5) / size - 0.5) * 2.30
			local d = boundary(shape, x, y)
			if d <= 1 then
				local color = if d > 0.93
					then fg
					elseif d > 0.85 then bg
					elseif d > 0.74 then edge
					elseif motif(mark, x, y) then fg
					else base
				buffer.writeu32(buf, ((top + v) * stride + left + u) * 4, color)
			end
		end
	end
end
return Crest
