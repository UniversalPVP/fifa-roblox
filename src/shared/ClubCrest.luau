-- Artwork shared by the interface and the shirt printer. Decode only the teams on screen.
local encoding = game:GetService("EncodingService")
local Crest = { size = 96 }
local cache, queue, prints = {}, {}, {}
function Crest.pixels(id)
	if not cache[id] then
		local page = require(script.Parent.CrestPages[string.format("P%02d", math.ceil(id / 12))])
		local data = encoding:Base64Decode(buffer.fromstring(page[(id - 1) % 12 + 1]))
		local rgba = encoding:DecompressBuffer(data, Enum.CompressionAlgorithm.Zstd)
		assert(buffer.len(rgba) == Crest.size ^ 2 * 4, "Taille du blason invalide")
		if #queue >= 12 then
			local old = table.remove(queue, 1)
			cache[old], prints[old] = nil, nil
		end
		table.insert(queue, id)
		cache[id] = rgba
	end
	return cache[id]
end

-- Keep shirt and shorts close to the badge in the menus. Sample four
-- quadrants in premultiplied colour once per team and print size.
local function reduce(src, size)
	local dst = buffer.create(size * size * 4)
	local step = Crest.size / size
	local lo, hi = {}, {}
	for i = 0, size - 1 do
		lo[i], hi[i] = math.floor((i + 0.25) * step), math.floor((i + 0.75) * step)
	end
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local r, g, b, sum = 0, 0, 0, 0
			for i = 0, 3 do
				local u, v = if i % 2 == 0 then lo[x] else hi[x], if i < 2 then lo[y] else hi[y]
				local j = (v * Crest.size + u) * 4
				local a = buffer.readu8(src, j + 3)
				r += a * buffer.readu8(src, j)
				g += a * buffer.readu8(src, j + 1)
				b += a * buffer.readu8(src, j + 2)
				sum += a
			end
			local j = (y * size + x) * 4
			buffer.writeu8(dst, j, math.round(r / 1020))
			buffer.writeu8(dst, j + 1, math.round(g / 1020))
			buffer.writeu8(dst, j + 2, math.round(b / 1020))
			buffer.writeu8(dst, j + 3, math.round(sum / 4))
		end
	end
	return dst
end

function Crest.draw(buf, stride, left, top, size, id)
	local src = Crest.pixels(id)
	local sizes = prints[id] or {}
	prints[id] = sizes
	local stamp = sizes[size] or reduce(src, size)
	sizes[size] = stamp
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local i = (y * size + x) * 4
			local a = buffer.readu8(stamp, i + 3)
			local pos = ((top + y) * stride + left + x) * 4
			if a == 255 then
				buffer.writeu32(buf, pos, buffer.readu32(stamp, i))
			elseif a > 0 then
				-- The printed fabric is opaque, including the shorts atlas.
				for k = 0, 2 do
					local paper = buffer.readu8(buf, pos + k)
					local channel = buffer.readu8(stamp, i + k) + math.round(paper * (255 - a) / 255)
					buffer.writeu8(buf, pos + k, math.min(255, channel))
				end
				buffer.writeu8(buf, pos + 3, 255)
			end
		end
	end
end
return Crest
