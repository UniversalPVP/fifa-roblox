-- Artwork shared by the interface and the shirt printer. Decode only the teams on screen.
local encoding = game:GetService("EncodingService")
local Crest = { size = 96 }
local cache, queue = {}, {}
function Crest.pixels(id)
	if not cache[id] then
		local page = require(script.Parent.CrestPages[string.format("P%02d", math.ceil(id / 12))])
		local data = encoding:Base64Decode(buffer.fromstring(page[(id - 1) % 12 + 1]))
		local rgba = encoding:DecompressBuffer(data, Enum.CompressionAlgorithm.Zstd)
		assert(buffer.len(rgba) == Crest.size ^ 2 * 4, "Taille du blason invalide")
		if #queue >= 12 then
			cache[table.remove(queue, 1)] = nil
		end
		table.insert(queue, id)
		cache[id] = rgba
	end
	return cache[id]
end

function Crest.draw(buf, stride, left, top, size, id)
	local src = Crest.pixels(id)
	local ratio = Crest.size / size
	for y = 0, size - 1 do
		local line = math.floor((y + 0.5) * ratio) * Crest.size
		for x = 0, size - 1 do
			local rgba = buffer.readu32(src, (line + math.floor((x + 0.5) * ratio)) * 4)
			if rgba >= 0x80000000 then
				buffer.writeu32(buf, ((top + y) * stride + left + x) * 4, bit32.bor(rgba, 0xff000000))
			end
		end
	end
end
return Crest
