-- Client. Sample the shared texture boundaries, including the lowest hem
-- positions of loose shirts with an extended waist and wide shoulders.
local S = game.ReplicatedStorage.PleinAxe
local Print = require(S.ShirtPrint)
local count = 0
for _, chart in { "front", "back" } do
	for x = -56, 56 do
		for y = -80, 66 do
			local uv = Print.uv(Vector3.new(x / 100, y / 100, 0), chart)
			local px, py = uv.X * 512, uv.Y * 256
			assert(py >= 4 and py <= 243, "Le bord du maillot déborde sur les échantillons de couleur")
			assert(
				if chart == "front" then px >= 4 and px <= 231 else px >= 281 and px <= 508,
				"Recouvrement du short"
			)
			count += 1
		end
	end
end
local shirt, trim = Color3.fromRGB(28, 66, 167), Color3.fromRGB(242, 179, 73)
local jerseys = 0
for _, design in { 0, 5, 101, 102, 103, 104, 105 } do
	local buf = Print.pixels(shirt, trim, design, 88, "Le Guen")
	for i = 1, 5 do
		local uv = Print.uv(Vector3.zero, i)
		local offset = 4 * (math.floor(uv.Y * 256) * 512 + math.floor(uv.X * 512))
		local color = buffer.readu32(buf, offset)
		for col = -6, 6 do
			for row = -3, 3 do
				assert(
					buffer.readu32(buf, offset + 4 * (row * 512 + col)) == color,
					"Couleur parasite du col ou de la manche"
				)
			end
		end
	end
	jerseys += 1
end
return { samples = count, styles = jerseys, swatches = 5 * jerseys }
