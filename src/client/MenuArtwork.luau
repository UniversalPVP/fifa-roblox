local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

local MenuArtwork = {}

function MenuArtwork.attach(label: ImageLabel)
	-- The illustration is packaged with the place. Leave the stadium backdrop visible if the device has no image budget.
	task.defer(function()
		local source = require(script.Parent.MatchArtworkPixels)
		local size = Vector2.new(source.width, source.height)
		local allowed, artwork = pcall(AssetService.CreateEditableImage, AssetService, { Size = size })
		if not allowed or not artwork then
			return
		end

		local encoded = EncodingService:Base64Decode(buffer.fromstring(table.concat(source.chunks)))
		local packed = EncodingService:DecompressBuffer(encoded, Enum.CompressionAlgorithm.Zstd)
		local pixelCount = source.width * source.height
		local pixels = buffer.create(pixelCount * 4)
		for index = 0, pixelCount - 1 do
			local color = buffer.readu16(packed, index * 2)
			local r = bit32.rshift(color, 11) * 255 // 31
			local g = bit32.extract(color, 5, 6) * 255 // 63
			local b = bit32.band(color, 31) * 255 // 31
			buffer.writeu32(pixels, index * 4, bit32.bor(0xff000000, r, bit32.lshift(g, 8), bit32.lshift(b, 16)))
		end
		artwork:WritePixelsBuffer(Vector2.zero, size, pixels)
		label.ImageContent = Content.fromObject(artwork)
		label.Destroying:Once(function()
			artwork:Destroy()
		end)
	end)
end

return MenuArtwork
