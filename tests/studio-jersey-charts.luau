-- Client. Sample the shared texture boundaries, including the lowest hem
-- positions of loose shirts with an extended waist and wide shoulders.
local S = game.ReplicatedStorage.PleinAxe
local Print = require(S.ShirtPrint)
local C = require(S.Config)
local Crest = require(S.ClubCrest)
local Livery = require(S.KitLivery)
assert(
	Print.surname("Prince Martur Jr.") == "MARTUR" and Print.surname("Kevin Pierri Jr.") == "PIERRI",
	"Suffixe de joueur"
)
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
	for i = 1, 7 do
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
local teams, printed = 0, 0
for id, club in C.Clubs do
	teams += 1
	for kit = 1, 3 do
		for _, keeper in { false, true } do
			local base, trimColor = C.kitColors(club, kit, keeper)
			local style = Livery.palette(id, kit, keeper, base, trimColor)
			assert(if keeper then style == "keeper" else style ~= "plain", "Tenue sans dessin")
		end
	end
	-- Compare the two badges in the final player atlas to the club image.
	if id <= 4 or id == 17 or id == 18 or id == 41 or id == 144 then
		-- An edge blended over the fabric depends on the fabric colour.
		-- Only compare inks which give identical results on black and white.
		local badges = { { 157, 65, 25 }, { 248, 157, 17 } }
		for _, badge in badges do
			local size = badge[3]
			local dark, light = buffer.create(size * size * 4), buffer.create(size * size * 4)
			buffer.fill(light, 0, 255)
			Crest.draw(dark, size, 0, 0, size, id)
			Crest.draw(light, size, 0, 0, size, id)
			badge[4], badge[5] = dark, light
		end
		for _, keeper in { false, true } do
			for kit = 1, 3 do
				local base, trimColor = C.kitColors(club, kit, keeper)
				local plate = Print.pixels(base, trimColor, Print.design(id, keeper), 88, "D’Ávila", kit)
				for _, badge in badges do
					local left, top, size, dark, light = table.unpack(badge)
					local covered = 0
					for y = top, top + size - 1 do
						for x = left, left + size - 1 do
							local i = (512 * y + x) * 4
							local j = ((y - top) * size + x - left) * 4
							local pixel = buffer.readu32(dark, j)
							if pixel ~= 0 and pixel == buffer.readu32(light, j) then
								assert(buffer.readu32(plate, i) == pixel, "Écusson recouvert " .. club.code)
								covered += 1
							end
						end
					end
					assert(covered > size, "Écusson manquant")
				end
				printed += 1
			end
		end
		task.wait()
	end
end
return { samples = count, styles = jerseys, swatches = 7 * jerseys, teams = teams, printed = printed }
